// The motion of symbol effects. All numbers are measured from clips of Apple's simulator (test-apps/*-effects-*).
#include "simsymbols.h"

#include <math.h>
#include <string.h>

#define STAGGER 0.05       // seconds between the layers of a symbol
#define PAUSE 1.0          // between plays, if the app doesn't say
#define DIM 0.3            // opacity of a part that is off
#define SLOT (1.0 / 3)     // each step of variable color

static double clamp(double x) { return x < 0 ? 0 : x > 1 ? 1 : x; }
static double ease(double x) { return (1 - cos(M_PI * clamp(x))) / 2; }
static double mix(double a, double b, double t) { return a + (b - a) * t; }

void sim_symbol_rest(SimSymbolMotion *motions, int32_t count) {
    for (int i = 0; i < count; i++) motions[i] = (SimSymbolMotion){.a = 1, .d = 1, .opacity = 1, .drawn = 1};
}

typedef struct { double at, value; } Key;
static double play(const Key *keys, int count, double t) {
    if (t <= keys[0].at) return keys[0].value;
    for (int i = 1; i < count; i++)
        if (t < keys[i].at) return mix(keys[i - 1].value, keys[i].value, ease((t - keys[i - 1].at) / (keys[i].at - keys[i - 1].at)));
    return keys[count - 1].value;
}
#define PLAY(keys, t) play(keys, sizeof keys / sizeof *keys, t)

// y of a cubic Bezier curve at x, as in CSS.
static double bezier(double x, double x1, double y1, double x2, double y2) {
    if (x <= 0 || x >= 1) return clamp(x);
    double low = 0, high = 1, t = x;
    for (int i = 0; i < 24; i++) {
        t = (low + high) / 2;
        double u = 1 - t;
        if (3 * u * u * t * x1 + 3 * u * t * t * x2 + t * t * t < x) low = t; else high = t;
    }
    double u = 1 - t;
    return 3 * u * u * t * y1 + 3 * u * t * t * y2 + t * t * t;
}

// Moves a piece after what already moves it: first the size and the turn around the middle, then the shift.
static void apply(SimSymbolMotion *m, SimSymbolPoint middle, double scale, double degrees, double dx, double dy) {
    double r = degrees * M_PI / 180, c = scale * cos(r), s = scale * sin(r);
    double x = middle.x - c * middle.x + s * middle.y + dx, y = middle.y - s * middle.x - c * middle.y + dy;
    SimSymbolMotion n = *m;
    n.a = c * m->a - s * m->b; n.b = s * m->a + c * m->b;
    n.c = c * m->c - s * m->d; n.d = s * m->c + c * m->d;
    n.x = c * m->x - s * m->y + x; n.y = s * m->x + c * m->y + y;
    *m = n;
}

static SimSymbolPoint middle_of(const SimSymbol *symbol) {
    SimSymbolLayout l = sim_symbol_layout(symbol, symbol->impl.size);
    return (SimSymbolPoint){l.ink_x + l.ink_width / 2, l.ink_y + l.ink_height / 2};
}

// When a piece starts, counted in layers. They move from the front to the back. Drawing goes by the parts of a variable value, as the
// waves of wifi, and then from the back to the front: a ring before the sign in it.
static int turn_of(const SimSymbol *symbol, bool colored, int32_t index, int32_t count, bool drawing) {
    SimSymbolPiece mine = sim_symbol_piece(symbol, colored, index);
    int turn = 0;
    // The sheets of a stack fill from the bottom, and the last one lies in front.
    const bool stacked = !drawing && count > 1 && sim_symbol_is_stack(symbol);
    for (int i = 0; i < count; i++) {
        SimSymbolPiece other = sim_symbol_piece(symbol, colored, i);
        if (drawing ? other.step < mine.step || (other.step == mine.step && other.layer > mine.layer)
                    : other.layer < mine.layer || (other.layer == mine.layer && (stacked ? other.step > mine.step : other.step < mine.step))) turn++;
    }
    return turn;
}

// How a symbol comes and goes. `way`: 1 up, -1 down; the size it has when it is gone.
static double show(SimSymbolMotion *m, SimSymbolPoint middle, double t, int way) {
    double q = ease(t / 0.21);
    apply(m, middle, 1 + way * 0.25 * pow(1 - q, 2.2), 0, 0, 0);
    m->opacity *= q;
    return 0.21;
}
static double hide(SimSymbolMotion *m, SimSymbolPoint middle, double t, int way) {
    double x = clamp(t / 0.13);
    apply(m, middle, 1 + way * 0.23 * x, 0, 0, 0);
    m->opacity *= pow(1 - x, 1.7);
    return 0.13;
}

static double line_time(double length) { return 0.15 + 0.16 * length; }

// Draws a piece, or takes it away. Pieces that aren't lines fade.
static double draw(SimSymbolMotion *m, SimSymbolPoint middle, double t, double length, bool away, bool reversed) {
    if (length <= 0) return away ? hide(m, middle, t, -1) : show(m, middle, t, -1);
    double all = line_time(length), x = clamp(t / all), part;
    if (away) { part = 1 - (pow(x, 1.5) + ease(x)) / 2; m->from_end = !reversed; }
    else part = 1 - pow(1 - x, 2.3);
    m->drawn *= part;
    if (part <= 0) m->opacity = 0;
    return all;
}

static bool draw_all(const SimSymbol *symbol, bool colored, const SimSymbolEffect *e, double t, bool away, SimSymbolMotion *motions) {
    int32_t count = sim_symbol_piece_count(symbol, colored);
    SimSymbolPoint middle = middle_of(symbol);
    double lengths[SIM_SYMBOL_MOST_PIECES], start[SIM_SYMBOL_MOST_PIECES], end = 0;
    int turns[SIM_SYMBOL_MOST_PIECES];
    for (int i = 0; i < count; i++) {
        lengths[i] = sim_symbol_line_length(symbol, colored, i);
        turns[i] = turn_of(symbol, colored, i, count, true);
    }
    for (int i = 0; i < count; i++) {
        start[i] = e->scope == SIM_EFFECT_BY_LAYER ? turns[i] * STAGGER : 0;
        if (e->scope == SIM_EFFECT_ONE_BY_ONE)
            for (int j = 0; j < count; j++)
                if (turns[j] < turns[i]) start[i] += lengths[j] > 0 ? line_time(lengths[j]) : 0.15;
        end = fmax(end, start[i] + draw(&motions[i], middle, t - start[i], lengths[i], away, e->reverses));
    }
    return t < end;
}

// The angle of a symbol that keeps turning: it takes 2.5 seconds for the first round, 2 for the next ones and 2.5 for the last.
static double first_round(double t) { double x = t / 2.5; return 360 * (1.75 * x * x - 0.75 * x * x * x); }
static double turning(double t, double stopped, bool *moves) {
    *moves = true;
    double last = INFINITY;  // when the last round starts
    if (stopped >= 0) last = 2.5 + 2 * ceil(fmax(0, stopped - 2.5) / 2);
    if (t < 2.5) return first_round(t);
    if (t < last) return 360 + 180 * (t - 2.5);
    double rest = last + 2.5 - t;
    *moves = rest > 0;
    return rest > 0 ? 360 - first_round(rest) : 0;
}

// The opacities of variable color. `steps` parts light up one after the other, in slots of a third of a second.
static bool color(const SimSymbolEffect *e, double t, double stopped, double *of, int steps) {
    const double off = e->hides_inactive ? 0 : DIM;
    for (int k = 0; k < steps; k++) of[k] = 1;
    double slot = t / SLOT;
    if (slot < 0) return true;
    // From dark to dark, without the slot in which all of them fade at first.
    int cycle = e->reverses ? 2 * (steps - 1) : steps + (e->cumulative ? 3 : 2);
    if (cycle < 1) cycle = 1;
    double end = INFINITY;
    if (e->count > 0) end = 1 + e->count * cycle;
    if (stopped >= 0) end = fmin(end, 1 + cycle * ceil(fmax(0, stopped / SLOT - 1) / cycle));
    if (slot >= end) {
        double q = e->reverses ? ease(slot - end) : 1;  // going back and forth ends by fading in
        for (int k = 0; k < steps; k++) of[k] = mix(off, 1, q);
        return q < 1;
    }
    if (slot < 1) {
        for (int k = 0; k < steps; k++) of[k] = mix(1, off, ease(slot));
        return true;
    }
    double at = fmod(slot - 1, cycle), x = at - floor(at);
    int now = (int)at;
    for (int k = 0; k < steps; k++) {
        double lit = 0;
        if (e->reverses) {
            // `head` goes from the first part to the last and back; the one it leaves fades while the next one lights up.
            int from = now < steps ? now : cycle - now, to = now + 1 < steps ? now + 1 : cycle - now - 1;
            if (e->cumulative) lit = to > from ? (k <= from ? 1 : k == to ? ease(x) : 0) : (k <= to ? 1 : k == from ? 1 - ease(x) : 0);
            else lit = k == to ? ease(x) : k == from ? 1 - ease(x) : 0;
        } else if (e->cumulative) {
            lit = now < k ? 0 : now == k ? ease(x) : now <= steps ? 1 : now == steps + 1 ? 1 - ease(x) : 0;
        } else {
            lit = now == k ? ease(x) : now == k + 1 ? 1 - ease(x) : 0;
        }
        of[k] = mix(off, 1, lit);
    }
    return true;
}

// Whether a symbol plays at `t`, for effects with pauses; sets the time since the start of that play.
static bool plays(const SimSymbolEffect *e, double t, double stopped, double length, double *since) {
    double pause = e->delay >= 0 ? e->delay : PAUSE, period = length + pause;
    double n = t < 0 ? 0 : floor(t / period), most = e->count > 0 ? e->count : INFINITY;
    if (stopped >= 0) most = fmin(most, floor(stopped / period) + 1);  // what has started ends
    *since = n < most ? t - n * period : length;
    return n < most - 1 || (n < most && *since < length);
}

bool sim_symbol_effect_at(const SimSymbol *symbol, bool colored, const SimSymbolEffect *e, double time, double stopped, SimSymbolMotion *motions) {
    static const Key bounce[] = {{0, 0}, {0.2, 1}, {0.42, -0.36}, {0.67, 0}};
    static const Key bounce_down[] = {{0, 0}, {0.2, -1}, {0.42, 0.42}, {0.67, 0}};
    static const Key wiggle[] = {{0, 0}, {0.145, 1}, {0.312, -0.67}, {0.482, 0.51}, {0.665, -0.4}, {0.9, 0}};
    static const Key swing[] = {{0, 0}, {0.145, 1}, {0.312, -0.8}, {0.482, 0.61}, {0.665, -0.48}, {0.9, 0}};
    const int32_t count = sim_symbol_piece_count(symbol, colored);
    const SimSymbolPoint middle = middle_of(symbol);
    const double speed = e->speed > 0 ? e->speed : 1, size = symbol->impl.size;
    const bool whole = e->scope == SIM_EFFECT_WHOLE_SYMBOL;
    double t = time * speed, end = stopped >= 0 ? stopped * speed : -1;
    bool moves = false;

    if (e->kind == SIM_EFFECT_DRAW_ON || e->kind == SIM_EFFECT_DRAW_OFF) {
        if (end < 0) return draw_all(symbol, colored, e, t, true, motions);
        return draw_all(symbol, colored, e, t - end, false, motions);
    }
    if (e->kind == SIM_EFFECT_VARIABLE_COLOR) {
        if (symbol->variable_steps < 1 || symbol->variable_steps == 100) return false;
        double of[SIM_SYMBOL_MOST_PIECES];
        int steps = symbol->variable_steps < SIM_SYMBOL_MOST_PIECES ? symbol->variable_steps : SIM_SYMBOL_MOST_PIECES;
        moves = color(e, t, end, of, steps);
        for (int i = 0; i < count; i++) {
            int step = sim_symbol_piece(symbol, colored, i).step;
            motions[i].ignores_value = true;
            if (step > 0 && step <= steps) motions[i].opacity *= of[step - 1];
        }
        return moves;
    }
    for (int i = 0; i < count; i++) {
        SimSymbolMotion *m = &motions[i];
        const double late = whole || count == 1 ? 0 : STAGGER * turn_of(symbol, colored, i, count, false), latest = whole ? 0 : STAGGER * (count - 1);
        double u, x;
        switch (e->kind) {
        case SIM_EFFECT_APPEAR: case SIM_EFFECT_DISAPPEAR: {
            bool comes = (e->kind == SIM_EFFECT_APPEAR) == (end < 0);
            int way = e->direction == SIM_EFFECT_UP ? 1 : -1;
            u = end < 0 ? t : t - end;
            // The layer in front comes first and goes last.
            double all = comes ? show(m, middle, u - late, way) : hide(m, middle, u - (latest - late), way);
            moves |= u < all + latest;
            break;
        }
        case SIM_EFFECT_SCALE: {
            double q = end < 0 ? ease(t / 0.21) : ease(end / 0.21) * (1 - ease((t - end) / 0.25));
            apply(m, middle, e->direction == SIM_EFFECT_DOWN ? 1 - 0.5 * q * q : 1 + 0.25 * q, 0, 0, 0);
            moves = end < 0 ? t < 0.21 : t - end < 0.25;
            break;
        }
        case SIM_EFFECT_BOUNCE:
            moves |= plays(e, t, end, 0.72 + latest, &u);
            apply(m, middle, 1 + 0.25 * (e->direction == SIM_EFFECT_DOWN ? PLAY(bounce_down, u - late) : PLAY(bounce, u - late)), 0, 0, 0);
            break;
        case SIM_EFFECT_WIGGLE: {
            moves |= plays(e, t, end, 0.97, &u);
            if (e->direction == SIM_EFFECT_CLOCKWISE || e->direction == SIM_EFFECT_COUNTERCLOCKWISE) {
                apply(m, middle, 1, (e->direction == SIM_EFFECT_CLOCKWISE ? 10 : -10) * PLAY(swing, u), 0, 0);
                break;
            }
            double r = (e->direction == SIM_EFFECT_ANGLE ? e->angle : e->direction == SIM_EFFECT_LEFT ? 180
                        : e->direction == SIM_EFFECT_UP ? -90 : e->direction == SIM_EFFECT_DOWN ? 90 : 0) * M_PI / 180;
            x = 0.06 * size * PLAY(wiggle, u);
            apply(m, middle, 1, 0, x * cos(r), x * sin(r));
            break;
        }
        case SIM_EFFECT_BREATHE: case SIM_EFFECT_PULSE: {
            const double period = e->kind == SIM_EFFECT_PULSE ? 2 : 3, pause = e->delay > 0 ? e->delay : 0;
            // They end where a round ends.
            double rounds = e->count > 0 ? e->count : INFINITY, n = floor(t / (period + pause));
            if (end >= 0) rounds = fmin(rounds, ceil(end / (period + pause)));
            moves = n < rounds;
            u = t - n * (period + pause);
            x = moves && u < period && t > 0 ? (1 - cos(2 * M_PI * u / period)) / 2 : 0;
            if (e->kind == SIM_EFFECT_BREATHE) apply(m, middle, 1 + 0.2 * x, 0, 0, 0);
            if (!e->plain) m->opacity *= 1 - (1 - DIM) * x;
            break;
        }
        case SIM_EFFECT_ROTATE: {
            const double way = e->direction == SIM_EFFECT_COUNTERCLOCKWISE ? -1 : 1;
            if (e->count > 0 || e->delay >= 0) {
                moves = plays(e, t, end, 2, &u);
                x = 360 * bezier(u / 2, 0.265, 0.358, 0.29, 1);
            } else x = turning(fmax(0, t), end, &moves);
            apply(m, middle, 1, way * x, 0, 0);
            break;
        }
        default: break;
        }
    }
    return moves;
}

// The name without what may differ between two symbols of which most stays: `a.badge.x.y` is `a`, `a.slash.fill` is `a.fill`.
static void base_of(const char *name, const char *change, char *out, size_t room) {
    out[0] = 0;
    size_t length = strlen(name), size = strlen(change);
    const char *at = strstr(name, change);
    if (!at) { if (length < room) memcpy(out, name, length + 1); return; }
    size_t before = (size_t)(at - name);
    bool filled = length > 5 && strcmp(name + length - 5, ".fill") == 0 && before + size <= length - 5;
    if (before + 6 >= room) return;
    memcpy(out, name, before);
    out[before] = 0;
    if (filled) strcat(out, ".fill");
}
static bool has(const char *name, const char *part) {
    const char *at = strstr(name, part);
    size_t size = strlen(part);
    return at && (at[size] == 0 || at[size] == '.');
}

bool sim_symbol_replace_at(const SimSymbol *old, const SimSymbol *new_, bool colored, const char *const names[2],
                           SimSymbolReplaceStyle style, double speed, double time, SimSymbolMotion *old_motions, SimSymbolMotion *new_motions) {
    const int32_t olds = sim_symbol_piece_count(old, colored), news = sim_symbol_piece_count(new_, colored);
    sim_symbol_rest(old_motions, olds);
    sim_symbol_rest(new_motions, news);
    const double t = time * (speed > 0 ? speed : 1);
    // What the front layer of each does alone, while the rest stays.
    if (names && names[0] && names[1] && strcmp(names[0], names[1]) != 0) {
        char a[128], b[128];
        for (int slash = 0; slash < 2; slash++) {
            const char *part = slash ? ".slash" : ".badge";
            bool had = has(names[0], part), has_ = has(names[1], part);
            if (!had && !has_) continue;
            base_of(names[0], part, a, sizeof a);
            base_of(names[1], part, b, sizeof b);
            if (!a[0] || strcmp(a, b) != 0 || (had && old->layer_count < 2) || (has_ && new_->layer_count < 2)) continue;
            // The rest of the two differs only in the gap around the badge or the slash. The one with a gap shows while there is one.
            bool shows_old = had && (!has_ || t < 0.215);
            double after = had && has_ ? 0.215 : 0, end = 0;
            for (int i = 0; i < olds; i++) {
                bool front = had && sim_symbol_piece(old, colored, i).layer == 0;
                if (!front) { old_motions[i].opacity = shows_old ? 1 : 0; continue; }
                if (slash) {
                    double all = line_time(sim_symbol_line_length(old, colored, i));
                    draw(&old_motions[i], middle_of(old), t, sim_symbol_line_length(old, colored, i), true, true);
                    end = fmax(end, all);
                    continue;
                }
                double q = ease(t / 0.21);
                SimSymbolPoint m = sim_symbol_piece_middle(old, colored, i);
                apply(&old_motions[i], m, 1 - 0.5 * q * q, 0, 0, 0);
                if (!has_) old_motions[i].opacity = pow(1 - clamp(t / 0.21), 1.7);
                else if (t >= 0.215) old_motions[i].opacity = 0;
                end = fmax(end, 0.21);
            }
            if (!has_ && t >= end) for (int i = 0; i < olds; i++) old_motions[i].opacity = 0;
            for (int i = 0; i < news; i++) {
                bool front = has_ && sim_symbol_piece(new_, colored, i).layer == 0;
                if (!front) { new_motions[i].opacity = has_ ? !shows_old : t >= end; continue; }
                if (slash) {
                    end = fmax(end, after + draw(&new_motions[i], middle_of(new_), t - after, sim_symbol_line_length(new_, colored, i), false, false));
                    continue;
                }
                double q = ease((t - after) / 0.25);
                apply(&new_motions[i], sim_symbol_piece_middle(new_, colored, i), 1 - 0.5 * (1 - q) * (1 - q), 0, 0, 0);
                if (t < after) new_motions[i].opacity = 0;
                else if (!had) new_motions[i].opacity = q;
                end = fmax(end, after + 0.25);
            }
            return t < end;
        }
    }
    const SimSymbolPoint from = middle_of(old), to = middle_of(new_);
    double before = 1, after = 1, leaves = 1, comes = 1, end = 0.465;
    if (style == SIM_REPLACE_DOWN_UP) {
        double q = ease(t / 0.21), r = ease((t - 0.215) / 0.25);
        before = 1 - 0.5 * q * q; after = 1 - 0.5 * (1 - r) * (1 - r);
        leaves = t < 0.215; comes = !leaves;
    } else if (style == SIM_REPLACE_UP_UP) {
        double q = ease(t / 0.26);
        before = 1 + 0.25 * q; leaves = 1 - q;
        after = 0.5 + 0.5 * ease((t - 0.15) / 0.32); comes = ease((t - 0.05) / 0.44);
        end = 0.49;
    } else {
        double q = ease(t / 0.21);
        after = 1 - 0.5 * pow(1 - q, 2.5); comes = q; leaves = 0;
        end = 0.21;
    }
    if (t >= end) leaves = 0;
    for (int i = 0; i < olds; i++) { apply(&old_motions[i], from, before, 0, 0, 0); old_motions[i].opacity = leaves; }
    for (int i = 0; i < news; i++) { apply(&new_motions[i], to, after, 0, 0, 0); new_motions[i].opacity = comes; }
    return t < end;
}
