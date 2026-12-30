#include "SIMSolver.h"
#include <cmath>
#include <functional>
#include <limits>
#include <map>
#include <vector>

namespace {
const double kEps = 1e-8;
bool Zero(double v) { return std::fabs(v) < kEps; }

// basic = constant + sum(coefficient * symbol)
struct Row {
  double constant = 0;
  std::map<int32_t, double> cells;
  void add(int32_t s, double k) {
    auto it = cells.emplace(s, 0).first;
    it->second += k;
    if (Zero(it->second)) cells.erase(it);
  }
  void add(const Row &r, double k) {
    constant += r.constant * k;
    for (auto &c : r.cells) add(c.first, c.second * k);
  }
  double coef(int32_t s) const { auto it = cells.find(s); return it == cells.end() ? 0 : it->second; }
  // From 0 = row, or from `basic` = row once -basic is added: make s the subject.
  void solveFor(int32_t s) {
    double k = -1 / coef(s);
    cells.erase(s);
    constant *= k;
    for (auto &c : cells) c.second *= k;
  }
  void substitute(int32_t s, const Row &r) {
    double k = coef(s);
    if (k == 0) return;
    cells.erase(s);
    add(r, k);
  }
};
enum Kind : char { External, Slack, Error, Dummy };
}  // namespace

struct SIMSolver {
  std::vector<Kind> kinds;
  std::map<int32_t, Row> rows;                              // by basic symbol
  std::map<double, Row, std::greater<double>> objectives;  // by priority, highest first

  int32_t symbol(Kind k) { kinds.push_back(k); return (int32_t)kinds.size() - 1; }
  bool pivotable(int32_t s) const { return kinds[s] == Slack || kinds[s] == Error; }

  void substitute(int32_t s, const Row &r, Row *extra = nullptr) {
    for (auto &p : rows) p.second.substitute(s, r);
    for (auto &p : objectives) p.second.substitute(s, r);
    if (extra) extra->substitute(s, r);
  }
  // Row with the smallest ratio; ties go to the lowest symbol so it can't cycle.
  int32_t leaving(int32_t entering) const {
    int32_t best = -1;
    double ratio = std::numeric_limits<double>::max();
    for (auto &p : rows) {
      if (kinds[p.first] == External) continue;
      double k = p.second.coef(entering);
      if (k >= -kEps) continue;
      double r = -p.second.constant / k;
      if (r < ratio - kEps) { ratio = r; best = p.first; }
    }
    return best;
  }
  bool pivot(int32_t entering, Row *extra = nullptr) {
    int32_t out = leaving(entering);
    if (out < 0) return false;
    Row r = rows[out];
    rows.erase(out);
    r.add(out, -1);
    r.solveFor(entering);
    substitute(entering, r, extra);
    rows[entering] = r;
    return true;
  }
  void minimise(Row &objective) {
    for (;;) {
      int32_t in = -1;
      for (auto &c : objective.cells) if (kinds[c.first] != Dummy && c.second < -kEps) { in = c.first; break; }
      if (in < 0 || !pivot(in, &objective)) return;
    }
  }
  // A symbol may enter only if that improves its first non-zero objective.
  void minimiseAll() {
    for (;;) {
      int32_t in = -1;
      std::map<int32_t, bool> seen;
      for (auto &o : objectives) {
        for (auto &c : o.second.cells) {
          if (kinds[c.first] == Dummy || Zero(c.second)) continue;
          if (seen.emplace(c.first, true).second && c.second < 0) { in = c.first; break; }
        }
        if (in >= 0) break;
      }
      if (in < 0 || !pivot(in)) return;
    }
  }
  bool addArtificial(const Row &row) {
    int32_t art = symbol(Slack);
    rows[art] = row;
    Row objective = row;
    minimise(objective);
    bool ok = std::fabs(objective.constant) < 1e-6;
    auto it = rows.find(art);
    if (it != rows.end()) {
      Row r = it->second;
      rows.erase(it);
      if (!r.cells.empty()) {
        int32_t in = -1;
        for (auto &c : r.cells) if (pivotable(c.first)) { in = c.first; break; }
        if (in < 0) return ok;  // only dummies are left: it repeats what is known, or can't hold
        r.add(art, -1);
        r.solveFor(in);
        substitute(in, r);
        rows[in] = r;
      }
    }
    for (auto &p : rows) p.second.cells.erase(art);
    for (auto &p : objectives) p.second.cells.erase(art);
    return ok;
  }
  bool add(const SIMTerm *terms, int n, double constant, SIMRelation rel, double priority) {
    bool required = priority >= 1000;
    Row row;
    row.constant = constant;
    for (int i = 0; i < n; i++) {
      auto it = rows.find(terms[i].var);
      if (it != rows.end()) row.add(it->second, terms[i].coef);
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
    if (row.constant < 0) { row.constant = -row.constant; for (auto &c : row.cells) c.second = -c.second; }

    int32_t subject = -1;
    bool allDummies = true;
    for (auto &c : row.cells) {
      // The last view follows from the others, so when nothing says where a column of views goes, the first one stays at 0, as on iOS.
      // A view's four variables come one after another.
      if (kinds[c.first] == External && (subject < 0 || c.first - subject >= 4)) subject = c.first;
      if (kinds[c.first] != Dummy) allDummies = false;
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
      rows[subject] = row;
      return true;
    }
    auto savedRows = rows;
    auto savedObjectives = objectives;
    if (addArtificial(row)) return true;
    rows.swap(savedRows);
    objectives.swap(savedObjectives);
    return false;
  }
};

SIMSolver *SIMSolverCreate(void) { return new SIMSolver; }
void SIMSolverFree(SIMSolver *s) { delete s; }
int32_t SIMSolverNewVariable(SIMSolver *s) { return s->symbol(External); }
bool SIMSolverAdd(SIMSolver *s, const SIMTerm *t, int n, double c, SIMRelation r, double p) { return s->add(t, n, c, r, p); }
void SIMSolverSolve(SIMSolver *s) { s->minimiseAll(); }
double SIMSolverValue(const SIMSolver *s, int32_t v) { auto it = s->rows.find(v); return it == s->rows.end() ? 0 : it->second.constant; }
