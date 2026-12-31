#include "SIMSolver.h"
#include <algorithm>
#include <cmath>
#include <functional>
#include <limits>
#include <map>
#include <vector>

namespace {
const double kEps = 1e-8;
bool Zero(double v) { return std::fabs(v) < kEps; }

struct Cell { int32_t symbol; double k; };
bool Before(const Cell &c, int32_t s) { return c.symbol < s; }

// basic = constant + sum(coefficient * symbol), the cells in the order of their symbols
struct Row {
  double constant = 0;
  std::vector<Cell> cells;
  void add(int32_t s, double k) {
    auto it = std::lower_bound(cells.begin(), cells.end(), s, Before);
    if (it == cells.end() || it->symbol != s) { if (!Zero(k)) cells.insert(it, {s, k}); return; }
    it->k += k;
    if (Zero(it->k)) cells.erase(it);
  }
  // Calls came(symbol) for each symbol that wasn't in this row.
  template <class F> void add(const Row &r, double k, F came) {
    static thread_local std::vector<Cell> sum;
    constant += r.constant * k;
    sum.clear();
    auto a = cells.begin(), end = cells.end();
    for (const Cell &c : r.cells) {
      while (a != end && a->symbol < c.symbol) sum.push_back(*a++);
      double more = c.k * k;
      if (a != end && a->symbol == c.symbol) {
        more += a++->k;
        if (!Zero(more)) sum.push_back({c.symbol, more});
      } else if (!Zero(more)) {
        sum.push_back({c.symbol, more});
        came(c.symbol);
      }
    }
    sum.insert(sum.end(), a, end);
    cells.assign(sum.begin(), sum.end());
  }
  void add(const Row &r, double k) { add(r, k, [](int32_t) {}); }
  double coef(int32_t s) const { auto it = std::lower_bound(cells.begin(), cells.end(), s, Before); return it == cells.end() || it->symbol != s ? 0 : it->k; }
  void drop(int32_t s) { auto it = std::lower_bound(cells.begin(), cells.end(), s, Before); if (it != cells.end() && it->symbol == s) cells.erase(it); }
  // From 0 = row, or from `basic` = row once -basic is added: make s the subject.
  void solveFor(int32_t s) {
    double k = -1 / coef(s);
    drop(s);
    constant *= k;
    for (auto &c : cells) c.k *= k;
  }
  template <class F> void substitute(int32_t s, const Row &r, F came) {
    double k = coef(s);
    if (k == 0) return;
    drop(s);
    add(r, k, came);
  }
  void substitute(int32_t s, const Row &r) { substitute(s, r, [](int32_t) {}); }
};
enum Kind : char { External, Slack, Error, Dummy };
}  // namespace

struct SIMSolver {
  std::vector<Kind> kinds;
  std::vector<Row> rows;                    // by basic symbol
  std::vector<char> basic;                  // whether the symbol has a row
  std::vector<std::vector<int32_t>> users;  // by symbol: the rows it is in, and some that it was in
  std::vector<int32_t> seen, saved;         // by symbol, see stamp
  int32_t stamp = 0, changes = 0;
  std::map<double, Row, std::greater<double>> objectives;  // by priority, highest first

  int32_t symbol(Kind k) {
    kinds.push_back(k); rows.emplace_back(); basic.push_back(0); users.emplace_back(); seen.push_back(0); saved.push_back(0);
    return (int32_t)kinds.size() - 1;
  }
  bool pivotable(int32_t s) const { return kinds[s] == Slack || kinds[s] == Error; }

  // What addArtificial changes, so that it can be taken back.
  struct Undo { int32_t s; bool basic; Row row; };
  std::vector<Undo> undo;
  int32_t undoing = 0;  // the stamp of the change that can be taken back
  void save(int32_t s) {
    if (!undoing || saved[s] == undoing) return;
    saved[s] = undoing;
    undo.push_back({s, (bool)basic[s], basic[s] ? rows[s] : Row()});
  }
  void put(int32_t s, Row r) {
    save(s);
    if (kinds[s] != External) for (auto &c : r.cells) users[c.symbol].push_back(s);
    rows[s] = std::move(r);
    basic[s] = 1;
  }
  Row take(int32_t s) { save(s); basic[s] = 0; Row r = std::move(rows[s]); rows[s] = Row(); return r; }
  // The rows with this symbol, in order.
  std::vector<int32_t> &with(int32_t s) {
    auto &u = users[s];
    std::sort(u.begin(), u.end());
    u.erase(std::unique(u.begin(), u.end()), u.end());
    u.erase(std::remove_if(u.begin(), u.end(), [&](int32_t r) { return !basic[r] || rows[r].coef(s) == 0; }), u.end());
    return u;
  }
  // Places and sizes may take any value, so they never decide what gives way, and in a long column each place depends on all sizes
  // above it. So their rows stay as they are, which still holds, until fresh() is asked for one.
  void substitute(int32_t s, const Row &r, Row *extra = nullptr) {
    for (int32_t p : with(s)) { save(p); rows[p].substitute(s, r, [&](int32_t came) { users[came].push_back(p); }); }
    users[s].clear();
    for (auto &p : objectives) p.second.substitute(s, r);
    if (extra) extra->substitute(s, r);
  }
  // The row of a place or size, in symbols that have none themselves.
  const Row &fresh(int32_t s) {
    Row &r = rows[s];
    if (kinds[s] == External) for (size_t i = 0; i < r.cells.size();) {
      const int32_t in = r.cells[i].symbol;
      if (!basic[in]) { i++; continue; }
      r.substitute(in, fresh(in));
      i = 0;
    }
    return r;
  }
  // Once all is solved. Symbols without a row are 0.
  std::vector<double> values;
  double value(int32_t s) {
    if (!basic[s]) return 0;
    if (kinds[s] != External) return rows[s].constant;
    if (values.size() < rows.size()) values.resize(rows.size(), NAN);
    if (!std::isnan(values[s])) return values[s];
    double v = rows[s].constant;
    for (auto &c : rows[s].cells) if (basic[c.symbol]) v += c.k * value(c.symbol);
    return values[s] = v;
  }
  // Row with the smallest ratio; ties go to the lowest symbol so it can't cycle.
  int32_t leaving(int32_t entering) {
    int32_t best = -1;
    double ratio = std::numeric_limits<double>::max();
    for (int32_t p : with(entering)) {
      if (kinds[p] == External) continue;
      double k = rows[p].coef(entering);
      if (k >= -kEps) continue;
      double r = -rows[p].constant / k;
      if (r < ratio - kEps) { ratio = r; best = p; }
    }
    return best;
  }
  bool pivot(int32_t entering, Row *extra = nullptr) {
    int32_t out = leaving(entering);
    if (out < 0) return false;
    Row r = take(out);
    r.add(out, -1);
    r.solveFor(entering);
    substitute(entering, r, extra);
    put(entering, std::move(r));
    return true;
  }
  void minimise(Row &objective) {
    for (;;) {
      int32_t in = -1;
      for (auto &c : objective.cells) if (kinds[c.symbol] != Dummy && c.k < -kEps) { in = c.symbol; break; }
      if (in < 0 || !pivot(in, &objective)) return;
    }
  }
  // A symbol may enter only if that improves its first non-zero objective.
  void minimiseAll() {
    for (;;) {
      int32_t in = -1;
      stamp++;
      for (auto &o : objectives) {
        for (auto &c : o.second.cells) {
          if (kinds[c.symbol] == Dummy || Zero(c.k)) continue;
          if (seen[c.symbol] == stamp) continue;
          seen[c.symbol] = stamp;
          if (c.k < 0) { in = c.symbol; break; }
        }
        if (in >= 0) break;
      }
      if (in < 0 || !pivot(in)) return;
    }
  }
  bool addArtificial(const Row &row) {
    int32_t art = symbol(Slack);
    put(art, row);
    Row objective = row;
    minimise(objective);
    bool ok = std::fabs(objective.constant) < 1e-6;
    if (basic[art]) {
      Row r = take(art);
      if (!r.cells.empty()) {
        int32_t in = -1;
        for (auto &c : r.cells) if (pivotable(c.symbol)) { in = c.symbol; break; }
        if (in < 0) return ok;  // only dummies are left: it repeats what is known, or can't hold
        r.add(art, -1);
        r.solveFor(in);
        substitute(in, r);
        put(in, std::move(r));
      }
    }
    for (int32_t p : with(art)) { save(p); rows[p].drop(art); }
    for (auto &p : objectives) p.second.drop(art);
    return ok;
  }
  bool add(const SIMTerm *terms, int n, double constant, SIMRelation rel, double priority) {
    values.clear();
    bool required = priority >= 1000;
    Row row;
    row.constant = constant;
    for (int i = 0; i < n; i++) {
      if (basic[terms[i].var]) row.add(fresh(terms[i].var), terms[i].coef);
      else row.add(terms[i].var, terms[i].coef);
    }
    int32_t a = -1, b = -1;
    if (rel != SIM_EQ) {
      double k = rel == SIM_LE ? 1 : -1;
      row.add(a = symbol(Slack), k);
      if (!required) { row.add(b = symbol(Error), -k); objectives[priority].add(b, 1); }
    } else if (required) {
      row.add(a = symbol(Dummy), 1);
    } else {
      row.add(a = symbol(Error), -1);
      row.add(b = symbol(Error), 1);
      objectives[priority].add(a, 1);
      objectives[priority].add(b, 1);
    }
    if (row.constant < 0) { row.constant = -row.constant; for (auto &c : row.cells) c.k = -c.k; }

    int32_t subject = -1;
    bool allDummies = true;
    for (auto &c : row.cells) {
      // The last view follows from the others, so when nothing says where a column of views goes, the first one stays at 0, as on iOS.
      // A view's four variables come one after another.
      if (kinds[c.symbol] == External && (subject < 0 || c.symbol - subject >= 4)) subject = c.symbol;
      if (kinds[c.symbol] != Dummy) allDummies = false;
    }
    if (subject < 0 && a >= 0 && pivotable(a) && row.coef(a) < 0) subject = a;
    if (subject < 0 && b >= 0 && pivotable(b) && row.coef(b) < 0) subject = b;
    if (subject < 0 && allDummies) {
      if (std::fabs(row.constant) > 1e-6) return false;
      return true;  // says nothing new
    }
    if (subject >= 0) {
      row.solveFor(subject);
      substitute(subject, row);
      put(subject, std::move(row));
      return true;
    }
    auto savedObjectives = objectives;
    undoing = ++changes;
    bool ok = addArtificial(row);
    undoing = 0;
    if (!ok) {
      for (auto &u : undo) { if (u.basic) put(u.s, std::move(u.row)); else take(u.s); }
      objectives.swap(savedObjectives);
    }
    undo.clear();
    return ok;
  }
};

SIMSolver *SIMSolverCreate(void) { return new SIMSolver; }
void SIMSolverFree(SIMSolver *s) { delete s; }
int32_t SIMSolverNewVariable(SIMSolver *s) { return s->symbol(External); }
bool SIMSolverAdd(SIMSolver *s, const SIMTerm *t, int n, double c, SIMRelation r, double p) { return s->add(t, n, c, r, p); }
void SIMSolverSolve(SIMSolver *s) { s->values.clear(); s->minimiseAll(); }
double SIMSolverValue(SIMSolver *s, int32_t v) { return s->value(v); }
