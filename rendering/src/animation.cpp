// Animation timing and interpolation.
#include "layer.h"

#include <algorithm>

namespace {
double bezier(const std::array<double, 4> &c, double x) {
    if (x <= 0) return 0;
    if (x >= 1) return 1;
    auto f = [](double a, double b, double t) { return ((1 + 3 * a - 3 * b) * t + (3 * b - 6 * a)) * t * t + 3 * a * t; };
    double lo = 0, hi = 1, t = x;
    for (int i = 0; i < 50; i++) {
        double v = f(c[0], c[2], t);
        if (std::fabs(v - x) < 1e-7) break;
        (v < x ? lo : hi) = t;
        t = (lo + hi) / 2;
    }
    return f(c[1], c[3], t);
}

// Distance left to the target, starting at 1. `v` is the initial velocity
// towards the target, in whole distances per second.
double spring_offset(double m, double k, double c, double v, double t) {
    double w = std::sqrt(k / m), z = c / (2 * std::sqrt(k * m));
    if (z < 1) {
        double wd = w * std::sqrt(1 - z * z);
        return std::exp(-z * w * t) * (std::cos(wd * t) + (z * w - v) / wd * std::sin(wd * t));
    }
    if (z - 1 < 1e-9) return std::exp(-w * t) * (1 + (w - v) * t);
    double s = w * std::sqrt(z * z - 1), a = -z * w + s, b = -z * w - s;
    double q = (-v - b) / (a - b);
    return q * std::exp(a * t) + (1 - q) * std::exp(b * t);
}

using M16 = std::array<double, 16>;  // row vectors: p' = p * M
M16 mul(const M16 &a, const M16 &b) {
    M16 r{};
    for (int i = 0; i < 4; i++) for (int j = 0; j < 4; j++) for (int k = 0; k < 4; k++) r[i * 4 + j] += a[i * 4 + k] * b[k * 4 + j];
    return r;
}
M16 identity() { return {1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1}; }
M16 m16(const Values &v) { M16 m; std::copy_n(v.begin(), 16, m.begin()); return m; }

// scale, shear, rotation (quaternion), translation, then perspective m34.
struct Parts { double s[3], shear[3], q[4], t[3], persp; };

bool decompose(M16 m, Parts &p) {
    p.persp = 0;
    int big = 0;
    for (int i = 1; i < 3; i++) if (std::fabs(m[i * 4 + 2]) > std::fabs(m[big * 4 + 2])) big = i;
    if (std::fabs(m[big * 4 + 2]) > 1e-9) p.persp = m[big * 4 + 3] / m[big * 4 + 2];
    for (int i = 0; i < 4; i++) m[i * 4 + 3] -= p.persp * m[i * 4 + 2];
    if (std::fabs(m[3]) > 1e-7 || std::fabs(m[7]) > 1e-7 || std::fabs(m[11]) > 1e-7 || std::fabs(m[15] - 1) > 1e-7) return false;
    for (int i = 0; i < 3; i++) p.t[i] = m[12 + i];
    double r[3][3];
    for (int i = 0; i < 3; i++) for (int j = 0; j < 3; j++) r[i][j] = m[i * 4 + j];
    auto dot = [&](int a, int b) { return r[a][0] * r[b][0] + r[a][1] * r[b][1] + r[a][2] * r[b][2]; };
    auto norm = [&](int a) { double n = std::sqrt(dot(a, a)); if (n > 1e-12) for (double &x : r[a]) x /= n; return n; };
    p.s[0] = norm(0);
    p.shear[0] = dot(0, 1);
    for (int j = 0; j < 3; j++) r[1][j] -= p.shear[0] * r[0][j];
    p.s[1] = norm(1);
    p.shear[1] = dot(0, 2);
    for (int j = 0; j < 3; j++) r[2][j] -= p.shear[1] * r[0][j];
    p.shear[2] = dot(1, 2);
    for (int j = 0; j < 3; j++) r[2][j] -= p.shear[2] * r[1][j];
    p.s[2] = norm(2);
    if (p.s[0] < 1e-12 || p.s[1] < 1e-12 || p.s[2] < 1e-12) return false;
    double det = r[0][0] * (r[1][1] * r[2][2] - r[1][2] * r[2][1]) - r[0][1] * (r[1][0] * r[2][2] - r[1][2] * r[2][0]) +
                 r[0][2] * (r[1][0] * r[2][1] - r[1][1] * r[2][0]);
    if (det < 0) {  // a mirror: put it in the x scale
        p.s[0] = -p.s[0];
        for (double &x : r[0]) x = -x;
        p.shear[0] = -p.shear[0];
        p.shear[1] = -p.shear[1];
    }
    double tr = r[0][0] + r[1][1] + r[2][2];
    // Quaternion of the row-vector rotation matrix.
    if (tr > 0) {
        double s = std::sqrt(tr + 1) * 2;
        p.q[3] = s / 4; p.q[0] = (r[1][2] - r[2][1]) / s; p.q[1] = (r[2][0] - r[0][2]) / s; p.q[2] = (r[0][1] - r[1][0]) / s;
    } else {
        int i = r[1][1] > r[0][0] ? 1 : 0;
        if (r[2][2] > r[i][i]) i = 2;
        int j = (i + 1) % 3, k = (i + 2) % 3;
        double s = std::sqrt(std::max(0.0, r[i][i] - r[j][j] - r[k][k] + 1)) * 2;
        p.q[i] = s / 4; p.q[3] = (r[j][k] - r[k][j]) / s; p.q[j] = (r[i][j] + r[j][i]) / s; p.q[k] = (r[i][k] + r[k][i]) / s;
    }
    return true;
}
M16 compose(const Parts &p) {
    double x = p.q[0], y = p.q[1], z = p.q[2], w = p.q[3];
    double r[3][3] = {{1 - 2 * (y * y + z * z), 2 * (x * y + z * w), 2 * (x * z - y * w)},
                      {2 * (x * y - z * w), 1 - 2 * (x * x + z * z), 2 * (y * z + x * w)},
                      {2 * (x * z + y * w), 2 * (y * z - x * w), 1 - 2 * (x * x + y * y)}};
    M16 m = identity();
    for (int j = 0; j < 3; j++) {
        m[j] = p.s[0] * r[0][j];
        m[4 + j] = p.shear[0] * r[0][j] + p.s[1] * r[1][j];
        m[8 + j] = p.shear[1] * r[0][j] + p.shear[2] * r[1][j] + p.s[2] * r[2][j];
        m[12 + j] = p.t[j];
    }
    for (int i = 0; i < 4; i++) m[i * 4 + 3] += p.persp * m[i * 4 + 2];
    return m;
}

Values mix_transform(const Values &a, const Values &b, double u) {
    Parts p, q;
    Values out(16);
    if (!decompose(m16(a), p) || !decompose(m16(b), q)) {
        for (int i = 0; i < 16; i++) out[i] = a[i] + (b[i] - a[i]) * u;
        return out;
    }
    Parts r;
    auto mix = [&](double x, double y) { return x + (y - x) * u; };
    for (int i = 0; i < 3; i++) { r.s[i] = mix(p.s[i], q.s[i]); r.shear[i] = mix(p.shear[i], q.shear[i]); r.t[i] = mix(p.t[i], q.t[i]); }
    r.persp = mix(p.persp, q.persp);
    double d = 0;
    for (int i = 0; i < 4; i++) d += p.q[i] * q.q[i];
    double sign = d < 0 ? -1 : 1, th = std::acos(std::min(1.0, std::fabs(d)));
    double wa = th < 1e-6 ? 1 - u : std::sin((1 - u) * th) / std::sin(th), wb = th < 1e-6 ? u : std::sin(u * th) / std::sin(th);
    for (int i = 0; i < 4; i++) r.q[i] = wa * p.q[i] + sign * wb * q.q[i];
    M16 m = compose(r);
    return Values(m.begin(), m.end());
}

bool is_transform(int p) { return p == SR_TRANSFORM || p == SR_SUBLAYER_TRANSFORM || p == SR_INSTANCE_TRANSFORM; }
bool is_discrete(int p) {
    switch (p) {
        case SR_HIDDEN: case SR_MASKS_TO_BOUNDS: case SR_DOUBLE_SIDED: case SR_CORNER_MASK: case SR_CORNER_CURVE:
        case SR_CONTENTS_GRAVITY: case SR_CONTENTS_FILTER: case SR_BLEND_MODE: case SR_BACKGROUND_BLEND_MODE: case SR_GRADIENT_TYPE:
        case SR_FILL_EVEN_ODD: case SR_LINE_CAP: case SR_LINE_JOIN: return true;
    }
    return false;
}
Values mix(int prop, const Values &a, const Values &b, double u) {
    if (a.size() != b.size() || is_discrete(prop)) return u < 1 ? a : b;
    if (is_transform(prop)) return mix_transform(a, b, u);
    Values r(a.size());
    for (size_t i = 0; i < a.size(); i++) r[i] = a[i] + (b[i] - a[i]) * u;
    return r;
}
}  // namespace

bool SrAnimation::progress(double time, double *out) const {
    double t = local(time);
    if (t < 0) {
        if (!(fill & SR_FILL_BACKWARDS)) return false;
        t = 0;
    }
    if (t >= active()) {
        if (!(fill & SR_FILL_FORWARDS)) return false;
        t = active();
        double left = cycle() > 0 ? std::fmod(t, cycle()) : 0;
        if (left < 1e-9 || cycle() - left < 1e-9) { *out = autoreverses ? 0 : 1; return true; }
    }
    if (!(duration > 0)) { *out = 1; return true; }
    t = std::fmod(t, cycle());
    if (t > duration) t = 2 * duration - t;
    *out = t / duration;
    return true;
}

bool SrAnimation::evaluate(double p, Values *v, SkPath *out_path) const {
    if (keys.empty()) return false;
    if (spring) p = 1 - spring_offset(mass, stiffness, damping, velocity, p * duration);
    else if (auto it = timing.find(-1); it != timing.end()) p = bezier(it->second, p);
    size_t n = keys.size(), i = 0;
    while (i + 2 < n && p >= keys[i + 1].time) i++;
    if (n == 1) { *v = keys[0].values; *out_path = keys[0].path; return true; }
    const Key &a = keys[i], &b = keys[i + 1];
    double span = b.time - a.time, u = span > 0 ? (p - a.time) / span : p >= b.time;
    if (!spring && !(p > 1 || p < 0)) u = std::clamp(u, 0.0, 1.0);
    if (auto it = timing.find((int)i); it != timing.end()) u = bezier(it->second, u);
    if (mode == SR_CALC_DISCRETE) u = u >= 1 ? 1 : 0;
    if (property == SR_KEY_PATH) {
        if (u <= 0 || u >= 1 || !a.path.isInterpolatable(b.path)) *out_path = u < 1 ? a.path : b.path;
        else *out_path = b.path.makeInterpolate(a.path, (float)(1 - u));
        return true;
    }
    if (mode == SR_CALC_CUBIC && !is_transform(property) && a.values.size() == b.values.size()) {
        const Values &p0 = keys[i ? i - 1 : 0].values, &p3 = keys[std::min(i + 2, n - 1)].values;
        if (p0.size() == a.values.size() && p3.size() == a.values.size()) {
            v->resize(a.values.size());
            for (size_t k = 0; k < v->size(); k++) {
                double w = p0[k], x = a.values[k], y = b.values[k], z = p3[k];
                (*v)[k] = x + 0.5 * u * (y - w + u * (2 * w - 5 * x + 4 * y - z + u * (3 * (x - y) + z - w)));
            }
            return true;
        }
    }
    *v = mix(property, a.values, b.values, u);
    return true;
}

Presentation::Presentation(const SrLayer *l, double time) : layer(l), path(l->path) {
    if (std::isnan(time) || l->animations.empty()) return;
    time = sr_layer_convert_time(l, time);
    for (auto &a : l->animations) {
        double p;
        Values v;
        SkPath sp;
        if (!a->progress(time, &p) || !a->evaluate(p, &v, &sp)) continue;
        int k = a->property;
        if (k == SR_KEY_PATH) { path = sp; continue; }
        if (k < SR_LAYER_PROPERTY_COUNT) {
            const Values &base = get(k);
            if (a->additive && base.size() == v.size()) {
                if (is_transform(k)) { M16 m = mul(m16(v), m16(base)); v.assign(m.begin(), m.end()); }
                else for (size_t i = 0; i < v.size(); i++) v[i] += base[i];
            }
            if (!property_count(k) || (int)v.size() == property_count(k)) changed[k] = std::move(v);
            continue;
        }
        if (v.empty()) continue;
        const bool sublayers = k >= SR_KEY_SUBLAYERS_ROTATION_X && k <= SR_KEY_SUBLAYERS_TRANSLATION_Y;
        const int whole = sublayers ? SR_SUBLAYER_TRANSFORM : SR_TRANSFORM;
        if (sublayers) k -= SR_KEY_SUBLAYERS_ROTATION_X - SR_KEY_ROTATION_X;
        auto part = [&](int prop, int at) {
            Values b = get(prop);
            for (size_t i = 0; i < v.size() && at + i < b.size(); i++) b[at + i] = a->additive ? b[at + i] + v[i] : v[i];
            changed[prop] = std::move(b);
        };
        switch (k) {
            case SR_KEY_POSITION_X: part(SR_POSITION, 0); continue;
            case SR_KEY_POSITION_Y: part(SR_POSITION, 1); continue;
            case SR_KEY_BOUNDS_ORIGIN: part(SR_BOUNDS, 0); continue;
            case SR_KEY_BOUNDS_SIZE: part(SR_BOUNDS, 2); continue;
            case SR_KEY_TRANSLATION_X: part(whole, 12); continue;
            case SR_KEY_TRANSLATION_Y: part(whole, 13); continue;
        }
        M16 m = m16(get(whole));
        double x = v[0];
        if (k == SR_KEY_SCALE || k == SR_KEY_SCALE_X || k == SR_KEY_SCALE_Y) {
            // Replace the scale of the axis, keeping its direction.
            for (int row = 0; row < 2; row++) {
                if ((k == SR_KEY_SCALE_X && row) || (k == SR_KEY_SCALE_Y && !row)) continue;
                double *r = &m[row * 4], n = std::sqrt(r[0] * r[0] + r[1] * r[1] + r[2] * r[2]);
                double to = a->additive ? n + x : x;
                if (n > 1e-9) for (int i = 0; i < 4; i++) r[i] *= to / n;
                else r[row] = to;
            }
        } else {
            // Replaces the turn around that axis rather than adding to it.
            if (!a->additive) x -= sr_transform_angle(m.data(), k == SR_KEY_ROTATION_X ? 0 : k == SR_KEY_ROTATION_Y ? 1 : 2);
            const double c = std::cos(x), s = std::sin(x);
            M16 r = identity();
            if (k == SR_KEY_ROTATION_X) { r[5] = c; r[6] = s; r[9] = -s; r[10] = c; }
            else if (k == SR_KEY_ROTATION_Y) { r[0] = c; r[2] = -s; r[8] = s; r[10] = c; }
            else { r[0] = c; r[1] = s; r[4] = -s; r[5] = c; }
            m = mul(r, m);
        }
        changed[whole] = Values(m.begin(), m.end());
    }
}

// -------------------------------------------------------------------- API
double sr_transform_angle(const double *m, int axis) {
    if (axis == 2) return std::atan2(m[1], m[0]);
    // Half a turn around y turns x and z over.
    const bool over = m[0] < 0 && m[10] < 0;
    if (axis == 0) return over ? std::atan2(-m[6], -m[10]) : std::atan2(m[6], m[10]);
    return std::atan2(-m[2], over ? -std::hypot(m[0], m[1]) : std::hypot(m[0], m[1]));
}
SrAnimation *sr_animation_create(SrLayerProperty p, double duration) {
    auto *a = new SrAnimation;
    a->property = p;
    a->duration = std::max(0.0, duration);
    return a;
}
void sr_animation_add_keyframe(SrAnimation *a, double t, const double *v, int32_t n) {
    if (a && v && n > 0) a->keys.push_back({t, Values(v, v + n), {}});
}
void sr_animation_add_path(SrAnimation *a, double t, const SrPath *p) { if (a && p) a->keys.push_back({t, {}, p->path()}); }
void sr_animation_set_timing(SrAnimation *a, int32_t seg, double x1, double y1, double x2, double y2) {
    if (a) a->timing[seg] = {std::clamp(x1, 0.0, 1.0), y1, std::clamp(x2, 0.0, 1.0), y2};
}
void sr_animation_set_spring(SrAnimation *a, double m, double k, double c, double v) {
    if (!a || !(m > 0) || !(k > 0) || !(c >= 0)) return;
    a->spring = true;
    a->mass = m; a->stiffness = k; a->damping = c; a->velocity = v;
}
double sr_spring_settling_duration(double m, double k, double c, double v) {
    if (!(m > 0) || !(k > 0)) return 0;
    if (!(c > 0)) return INFINITY;
    // When the envelope drops below a thousandth of the distance.
    double w = std::sqrt(k / m), z = c / (2 * std::sqrt(k * m));
    if (z < 1) {
        double wd = w * std::sqrt(1 - z * z), b = (z * w - v) / wd;
        return std::max(0.0, std::log(1000 * std::sqrt(1 + b * b)) / (z * w));
    }
    double hi = 1;
    while (hi < 1e4 && std::fabs(spring_offset(m, k, c, v, hi)) > 1e-3) hi *= 2;
    double lo = hi / 2;
    if (hi == 1) lo = 0;
    for (int i = 0; i < 40; i++) { double t = (lo + hi) / 2; (std::fabs(spring_offset(m, k, c, v, t)) > 1e-3 ? lo : hi) = t; }
    return hi;
}
void sr_animation_set_calculation_mode(SrAnimation *a, SrCalculationMode m) { if (a) a->mode = m; }
void sr_animation_set_repeat(SrAnimation *a, double n, bool rev) { if (a) { a->repeat = n > 0 ? n : 1; a->autoreverses = rev; } }
void sr_animation_set_speed(SrAnimation *a, double speed, double offset) { if (a) { a->speed = speed; a->offset = offset; } }
void sr_animation_set_fill_mode(SrAnimation *a, SrFillMode f, bool removed) { if (a) { a->fill = f; a->removed = removed; } }
void sr_animation_set_additive(SrAnimation *a, bool v) { if (a) a->additive = v; }
void sr_animation_set_completion(SrAnimation *a, SrAnimationCompletion f, void *user) { if (a) { a->completion = f; a->user = user; } }

static void complete(const Ref<SrAnimation> &a, bool finished) {
    if (a->done) return;
    a->done = true;
    if (a->completion) a->completion(a->user, finished);
}
void sr_layer_add_animation(SrLayer *l, SrAnimation *a, const char *key, double begin) {
    if (!l || !a) return;
    Ref<SrAnimation> keep(a);
    if (key) sr_layer_remove_animation(l, key);
    a->key = key ? key : "";
    a->begin = begin;
    a->done = false;
    l->animations.push_back(keep);
    changed(l, SrLayer::ANIMATIONS);
}
void sr_animation_delay(SrAnimation *a, double seconds) { if (a) a->begin += seconds; }
void sr_layer_remove_animation(SrLayer *l, const char *key) {
    if (!l || !key) return;
    for (size_t i = 0; i < l->animations.size(); i++) {
        if (l->animations[i]->key != key) continue;
        auto a = l->animations[i];
        l->animations.erase(l->animations.begin() + (long)i);
        changed(l, SrLayer::ANIMATIONS);
        complete(a, false);
        return;
    }
}
void sr_layer_remove_all_animations(SrLayer *l) {
    if (!l || l->animations.empty()) return;
    auto all = std::move(l->animations);
    l->animations.clear();
    changed(l, SrLayer::ANIMATIONS);
    for (auto &a : all) complete(a, false);
}
bool sr_layer_has_animation(const SrLayer *l, const char *key) {
    return l && key && std::any_of(l->animations.begin(), l->animations.end(), [&](auto &a) { return a->key == key; });
}

static bool tick(SrLayer *l, double time, std::vector<Ref<SrAnimation>> &ended) {
    bool live = false;
    auto &v = l->animations;
    const double local = v.empty() ? 0 : sr_layer_convert_time(l, time);
    for (size_t i = 0; i < v.size();) {
        auto a = v[i];
        if (!a->finished(local)) { live = true; i++; continue; }
        if (!a->done) ended.push_back(a);
        if (a->removed) { v.erase(v.begin() + (long)i); changed(l, SrLayer::ANIMATIONS); } else i++;
    }
    for (auto &c : l->children) live |= tick(c.get(), time, ended);
    if (l->mask) live |= tick(l->mask.get(), time, ended);
    return live;
}
bool sr_layer_tick(SrLayer *root, double time) {
    if (!root) return false;
    Ref<SrLayer> keep(root);
    std::vector<Ref<SrAnimation>> ended;
    bool live = tick(root, time, ended);
    // Completions may change the tree or start animations.
    for (auto &a : ended) complete(a, true);
    return live || tree_animating(root);
}
double sr_layer_convert_time(const SrLayer *l, double time) {
    if (!l) return time;
    time = sr_layer_convert_time(l->parent ? l->parent : l->masked, time);
    return (time - l->props[SR_BEGIN_TIME][0]) * l->props[SR_SPEED][0] + l->props[SR_TIME_OFFSET][0];
}
bool tree_animating(const SrLayer *l, bool moving_only, int portals) {
    if (moving_only && (l->props[SR_SPEED][0] == 0 || (portals == 0 && stays_hidden(l)))) return false;
    for (auto &a : l->animations) if (!a->done) return true;
    for (auto &c : l->children) if (tree_animating(c.get(), moving_only, portals)) return true;
    if (l->portal && portals < 3 && tree_animating(seen_through(l), moving_only, portals + 1)) return true;
    return l->mask && tree_animating(l->mask.get(), moving_only, portals);
}
