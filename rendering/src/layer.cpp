// The layer tree: properties, geometry, compositing and the surface.
#include "layer.h"
#include "frame.h"
#include "tilted_rows.h"

#include "include/effects/SkBlenders.h"
#include "include/core/SkBlender.h"
#include "include/core/SkBlurTypes.h"
#include "include/core/SkMaskFilter.h"
#include "include/effects/SkImageFilters.h"
#include "include/effects/SkTrimPathEffect.h"

#include <utility>
#include <algorithm>
#include <cstdio>

std::atomic<uint64_t> g_tree_version{1};

namespace {
struct Default { int count; Values value; };
const Values kIdentity = {1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1};
const Values kBlack = {0, 0, 0, 1}, kClear = {0, 0, 0, 0}, kUnit = {0, 0, 1, 1};

const std::array<Default, SR_LAYER_PROPERTY_COUNT> &defaults() {
    static const auto *table = [] {
        auto *d = new std::array<Default, SR_LAYER_PROPERTY_COUNT>;
        for (auto &x : *d) x = {1, {0}};  // most are a single number, 0
        auto set = [&](int p, Values v) { int n = (int)v.size(); (*d)[p] = {n, std::move(v)}; };
        set(SR_BOUNDS, kClear);
        set(SR_POSITION, {0, 0});
        set(SR_ANCHOR_POINT, {0.5, 0.5});
        set(SR_TRANSFORM, kIdentity);
        set(SR_SUBLAYER_TRANSFORM, kIdentity);
        for (int p : {SR_OPACITY, SR_DOUBLE_SIDED, SR_CONTENTS_FILTER, SR_BACKDROP_SATURATION, SR_STROKE_END, SR_LINE_WIDTH, SR_SPEED}) set(p, {1});
        set(SR_BACKGROUND_COLOR, kClear);
        set(SR_CORNER_MASK, {15});
        set(SR_BORDER_COLOR, kBlack);
        set(SR_SHADOW_COLOR, kBlack);
        set(SR_SHADOW_OFFSET, {0, -3});
        set(SR_SHADOW_RADIUS, {3});
        set(SR_CONTENTS_RECT, kUnit);
        set(SR_CONTENTS_CENTER, kUnit);
        set(SR_CONTENTS_TINT, kClear);
        set(SR_CONTENTS_MULTIPLY, {1, 1, 1, 1});
        for (int p : {SR_COLOR_MATRIX, SR_BACKDROP_COLOR_MATRIX}) set(p, {1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0});
        set(SR_GRADIENT_START, {0.5, 0});
        set(SR_GRADIENT_END, {0.5, 1});
        set(SR_FILL_COLOR, kBlack);
        set(SR_STROKE_COLOR, kClear);
        set(SR_MITER_LIMIT, {10});
        set(SR_EDGE_ANTIALIASING, {1});
        set(SR_MATERIAL, Values(sizeof(SrMaterial) / sizeof(double), 0));
        set(SR_GLASS_TINT, kClear);
        set(SR_GLASS_BOTTOM_RADIUS, {-1});
        set(SR_GLASS_ARROW, {0, 0, 0});
        set(SR_INSTANCE_COUNT, {1});
        set(SR_INSTANCE_TRANSFORM, kIdentity);
        set(SR_INSTANCE_COLOR, {1, 1, 1, 1});
        set(SR_INSTANCE_COLOR_OFFSETS, {0, 0, 0, 0});
        for (int p : {SR_GRADIENT_COLORS, SR_GRADIENT_LOCATIONS, SR_LINE_DASH_PATTERN}) (*d)[p] = {0, {}};
        return d;
    }();
    return *table;
}
bool valid(int p) { return p >= 0 && p < SR_LAYER_PROPERTY_COUNT; }

// ---------------------------------------------------------------- geometry
SkM44 m44(const Values &v) {
    float f[16];
    for (int i = 0; i < 16; i++) f[i] = (float)v[i];
    return SkM44::ColMajor(f);  // row-vector rows are column-vector columns
}
// Maps the layer's bounds coordinates to its parent's. Core Animation
// flattens every layer into its parent's plane, so z ends as 0.
SkM44 to_parent(const Presentation &p, const Presentation *parent) {
    SkRect b = p.bounds();
    auto &pos = p.get(SR_POSITION), &anchor = p.get(SR_ANCHOR_POINT);
    SkM44 m;
    if (parent && parent->get(SR_SUBLAYER_TRANSFORM) != kIdentity) {
        SkRect pb = parent->bounds();
        auto &pa = parent->get(SR_ANCHOR_POINT);
        float ax = pb.x() + (float)pa[0] * pb.width(), ay = pb.y() + (float)pa[1] * pb.height();
        const float az = (float)parent->num(SR_ANCHOR_Z);
        m = SkM44::Translate(ax, ay, az) * m44(parent->get(SR_SUBLAYER_TRANSFORM)) * SkM44::Translate(-ax, -ay, -az);
    }
    m.preConcat(SkM44::Translate((float)pos[0], (float)pos[1], (float)p.num(SR_Z_POSITION)));
    if (p.get(SR_TRANSFORM) != kIdentity) m.preConcat(m44(p.get(SR_TRANSFORM)));
    m.preConcat(SkM44::Translate(-(b.x() + (float)anchor[0] * b.width()), -(b.y() + (float)anchor[1] * b.height()), -(float)p.num(SR_ANCHOR_Z)));
    m.setRow(2, {0, 0, 1, 0});
    return m;
}
SkMatrix to_root(const SrLayer *l, double time) {
    SkMatrix total;
    Presentation p(l, time);
    for (;;) {
        if (!l->parent) { total.postConcat(to_parent(p, nullptr).asM33()); return total; }
        Presentation q(l->parent, time);
        total.postConcat(to_parent(p, &q).asM33());
        p = std::move(q);
        l = l->parent;
    }
}
std::vector<SrLayer *> in_z_order(const SrLayer *l, double time) {
    std::vector<SrLayer *> v;
    bool sorted = true;
    std::vector<double> z;
    for (auto &c : l->children) {
        v.push_back(c.get());
        z.push_back(c->animations.empty() ? c->props[SR_Z_POSITION][0] : Presentation(c.get(), time).num(SR_Z_POSITION));
        if (z.size() > 1 && z.back() < z[z.size() - 2]) sorted = false;
    }
    if (sorted) return v;
    std::vector<size_t> order(v.size());
    for (size_t i = 0; i < order.size(); i++) order[i] = i;
    std::stable_sort(order.begin(), order.end(), [&](size_t a, size_t b) { return z[a] < z[b]; });
    std::vector<SrLayer *> r;
    for (size_t i : order) r.push_back(v[i]);
    return r;
}

// ----------------------------------------------------------------- drawing
bool clear(const SrColor &c) { return !(c.a > 0); }

struct Renderer {
    SkCanvas *canvas;
    double time;
    const Frame *frame = nullptr;  // set if the canvas is a frame's
    bool waits = frame != nullptr;  // what reads the pixels behind it is noted, and drawn once they are there
    bool in_glass_container = false;
    mutable int portals = 0;  // how many we are inside of; they may lead to each other
    // Opacity of the layers around that did not get a group of their own, because glass inside a group cannot see the screen.
    float fade = 1;

    static SkPath shape(const Presentation &p, double inset = 0) {
        SkPathBuilder b;
        SkRect r = p.bounds().makeInset((float)inset, (float)inset);
        if (r.width() <= 0 || r.height() <= 0) return SkPath();
        add_corner_rect(b, r, std::max(0.0, p.num(SR_CORNER_RADIUS) - inset), (uint32_t)p.num(SR_CORNER_MASK), (int)p.num(SR_CORNER_CURVE));
        return b.detach();
    }
    void clip_to_shape(const Presentation &p) {
        if (p.num(SR_CORNER_RADIUS) > 0) canvas->clipPath(for_filling(shape(p)), true);
        else canvas->clipRect(p.bounds(), true);
    }
    void fill_shape(const Presentation &p, SkPaint &paint) {
        paint.setAntiAlias(p.num(SR_CORNER_RADIUS) > 0 || p.num(SR_EDGE_ANTIALIASING));
        if (p.num(SR_CORNER_RADIUS) > 0) canvas->drawPath(for_filling(shape(p)), paint);
        else canvas->drawRect(p.bounds(), paint);
    }

    // Everything this layer draws, sublayers included, in its own coordinates.
    static int copies(const Presentation &p) { return (int)std::clamp(p.num(SR_INSTANCE_COUNT), 0.0, 10000.0); }
    // Calls `work` with each copy's number and place, while `time` is what the copy shows.
    template <class Work> void each_copy(const SrLayer *l, const Presentation &p, const Work &work) {
        const int n = copies(p);
        if (n == 1) { work(0, SkM44()); return; }
        const double now = time, rate = sr_layer_convert_time(l, now + 1) - sr_layer_convert_time(l, now), delay = rate > 0 ? p.num(SR_INSTANCE_DELAY) / rate : 0;
        const SkPoint c = p.bounds().center();
        const SkM44 step = m44(p.get(SR_INSTANCE_TRANSFORM));
        SkM44 sum;
        for (int i = 0; i < n; i++, sum.postConcat(step)) {
            time = now - i * delay;
            SkM44 m = SkM44::Translate(c.x(), c.y()) * sum * SkM44::Translate(-c.x(), -c.y());
            m.setRow(2, {0, 0, 1, 0});
            work(i, m);
        }
        time = now;
    }
    void join_children(SkRect &r, const SrLayer *l, const Presentation &p, const SkM44 &copy) {
        for (auto &c : l->children) {
            Presentation q(c.get(), time);
            if (q.num(SR_HIDDEN) || q.num(SR_OPACITY) <= 0) continue;
            SkM44 m = copy * to_parent(q, &p);
            if (m.row(3) != SkV4{0, 0, 0, 1}) r = SkRect::MakeLTRB(-1e6f, -1e6f, 1e6f, 1e6f);
            else r.join(m.asM33().mapRect(extent(c.get(), q)));
        }
    }
    SkRect extent(const SrLayer *l, const Presentation &p) {
        SkRect r = p.bounds();
        if (!p.num(SR_MASKS_TO_BOUNDS)) {
            if (l->kind == SR_LAYER_SHAPE && !p.path.isEmpty()) {
                float w = (float)(p.num(SR_LINE_WIDTH) * std::max(1.0, p.num(SR_MITER_LIMIT)));
                r.join(p.path.getBounds().makeOutset(w, w));
            }
            if (l->image) r.join(image_rect(l, p));
            if (l->portal && portals < 3) {
                portals++;
                r.join(portal_place(l, p).mapRect(extent(l->portal, portal_values(l))));
                portals--;
            }
            each_copy(l, p, [&](int, const SkM44 &copy) { join_children(r, l, p, copy); });
            if (p.num(SR_SHADOW_OPACITY) > 0) {
                auto &o = p.get(SR_SHADOW_OFFSET);
                float s = (float)p.num(SR_SHADOW_RADIUS) * 3 + 1;
                SkRect from = r;
                if (l->has_shadow_path) from.join(l->shadow_path.getBounds());
                r.join(from.makeOffset((float)o[0], (float)o[1]).makeOutset(s, s));
            }
        }
        float blur = (float)p.num(SR_BLUR_RADIUS) * 3;
        return r.makeOutset(blur + 1, blur + 1);
    }

    // What the source of a portal looks like in it: there even if it is faded out itself.
    Presentation portal_values(const SrLayer *l) const {
        Presentation q(l->portal, time);
        if (!(l->portal_flags & SR_PORTAL_MATCHES_OPACITY)) q.changed[SR_OPACITY] = {1};
        return q;
    }
    // From the source's coordinates to the portal's.
    SkMatrix portal_place(const SrLayer *l, const Presentation &p) const {
        const SrLayer *s = l->portal;
        if (l->portal_flags & SR_PORTAL_MATCHES_POSITION) {
            SkMatrix back;
            if (!to_root(l, time).invert(&back)) return SkMatrix::Scale(0, 0);
            return back * to_root(s, time);
        }
        const SkRect from = Presentation(s, time).bounds(), to = p.bounds();
        return SkMatrix::Translate(to.x() - from.x(), to.y() - from.y());
    }
    void draw_portal(const SrLayer *l, const Presentation &p) {
        if (portals >= 3) return;
        portals++;
        canvas->save();
        canvas->concat(portal_place(l, p));
        draw_layer(l->portal, portal_values(l));
        canvas->restore();
        portals--;
    }

    static SkRect image_rect(const SrLayer *l, const Presentation &p) {
        SkRect b = p.bounds();
        auto &cr = p.get(SR_CONTENTS_RECT);
        double w = l->image->image->width() / l->image->scale * cr[2], h = l->image->image->height() / l->image->scale * cr[3];
        int g = (int)p.num(SR_CONTENTS_GRAVITY);
        if (g == SR_GRAVITY_RESIZE || !(w > 0) || !(h > 0)) return b;
        if (g == SR_GRAVITY_RESIZE_ASPECT || g == SR_GRAVITY_RESIZE_ASPECT_FILL) {
            double sx = b.width() / w, sy = b.height() / h, s = g == SR_GRAVITY_RESIZE_ASPECT ? std::min(sx, sy) : std::max(sx, sy);
            w *= s;
            h *= s;
            g = SR_GRAVITY_CENTER;
        }
        double x = b.centerX() - w / 2, y = b.centerY() - h / 2;
        if (g == SR_GRAVITY_LEFT || g == SR_GRAVITY_TOP_LEFT || g == SR_GRAVITY_BOTTOM_LEFT) x = b.fLeft;
        if (g == SR_GRAVITY_RIGHT || g == SR_GRAVITY_TOP_RIGHT || g == SR_GRAVITY_BOTTOM_RIGHT) x = b.fRight - w;
        if (g == SR_GRAVITY_TOP || g == SR_GRAVITY_TOP_LEFT || g == SR_GRAVITY_TOP_RIGHT) y = b.fTop;
        if (g == SR_GRAVITY_BOTTOM || g == SR_GRAVITY_BOTTOM_LEFT || g == SR_GRAVITY_BOTTOM_RIGHT) y = b.fBottom - h;
        return SkRect::MakeXYWH((float)x, (float)y, (float)w, (float)h);
    }

    void draw_contents(const SrLayer *l, const Presentation &p, float alpha) {
        SrColor tint = p.color(SR_CONTENTS_TINT);
        SrColor times = p.color(SR_CONTENTS_MULTIPLY);
        if (tint.r == 1 && tint.g == 1 && tint.b == 1 && tint.a == 1 && !clear(times)) std::swap(tint, times);  // the same in one step
        SkPaint paint;
        paint.setAntiAlias(true);
        paint.setAlphaf(alpha);
        paint.setBlendMode(one_drawing);
        if (!clear(tint)) paint.setColorFilter(tint_filter(sk(tint)));
        bool multiplied = times.r != 1 || times.g != 1 || times.b != 1 || times.a != 1;
        if (multiplied) paint.setColorFilter(SkColorFilters::Blend(sk(times), nullptr, SkBlendMode::kModulate)->makeComposed(paint.refColorFilter()));
        if (l->picture) {
            canvas->save();
            canvas->clipRect(p.bounds(), true);
            if (alpha < 1 || !clear(tint) || multiplied || l->picture->erases) {
                canvas->saveLayer(nullptr, &paint);
                if (l->picture->live) l->picture->draw(canvas); else l->picture->picture->playback(canvas);
                canvas->restore();
            }
            else l->picture->draw(canvas);
            canvas->restore();
            return;
        }
        if (!l->image) return;
        const SkImage *img = l->image->image.get();
        auto &cr = p.get(SR_CONTENTS_RECT), &cc = p.get(SR_CONTENTS_CENTER);
        float w = (float)img->width(), h = (float)img->height();
        SkRect src = SkRect::MakeXYWH((float)cr[0] * w, (float)cr[1] * h, (float)cr[2] * w, (float)cr[3] * h);
        SkRect dst = image_rect(l, p);
        const int filter = (int)p.num(SR_CONTENTS_FILTER);
        auto smp = sampling(filter == SR_FILTER_LINEAR ? SR_FILTER_BILINEAR : filter);
        if (cc != kUnit) {
            double pw = src.width() / l->image->scale, ph = src.height() / l->image->scale;
            double caps[4] = {cc[0] * pw, cc[1] * ph, (1 - cc[0] - cc[2]) * pw, (1 - cc[1] - cc[3]) * ph};
            draw_nine(canvas, img, src, caps, l->image->scale, dst, smp, paint, p.num(SR_CONTENTS_TILED) != 0, frame && !frame->records());
        } else if (src == SkRect::Make(img->bounds())) {
            draw_image(canvas, img, dst, smp, paint, frame && !frame->records());
        } else {
            draw_image_part(canvas, img, src, dst, smp, paint, frame && !frame->records());
        }
    }
    // Half a turn and half a turn back leave a slant of 1e-16, and nothing that looks for upright pictures would find one.
    static void straighten(SkCanvas *canvas) {
        SkM44 m = canvas->getLocalToDevice();
        float most = 0;
        for (int i = 0; i < 4; i++) most = std::max(most, std::fabs(m.rc(i / 2, i % 2)));
        bool any = false;
        for (int i = 0; i < 4; i++) if (float v = std::fabs(m.rc(i / 2, i % 2)); v > 0 && v < most * 1e-6f) m.setRC(i / 2, i % 2, 0), any = true;
        if (any) canvas->setMatrix(m);
    }
    void draw_gradient(const Presentation &p, float alpha) {
        auto &c = p.get(SR_GRADIENT_COLORS), &loc = p.get(SR_GRADIENT_LOCATIONS), &a = p.get(SR_GRADIENT_START), &b = p.get(SR_GRADIENT_END);
        int n = (int)(c.size() / 4), type = (int)p.num(SR_GRADIENT_TYPE);
        if (!n) return;
        std::vector<SrColor> colors(n);
        for (int i = 0; i < n; i++) colors[i] = {c[4 * i], c[4 * i + 1], c[4 * i + 2], c[4 * i + 3]};
        SkRect r = p.bounds();
        // Work in unit coordinates so that radial gradients stretch with the
        // layer, as CAGradientLayer's do.
        SkMatrix unit = SkMatrix::Translate(r.x(), r.y()) * SkMatrix::Scale(r.width(), r.height());
        SkPoint p0 = {(float)a[0], (float)a[1]}, p1 = {(float)b[0], (float)b[1]};
        double r0 = 0, r1 = 0;
        SkMatrix local = unit;
        if (type == SR_GRADIENT_LINEAR) {
            // Isolines stay perpendicular to the axis on screen.
            p0 = unit.mapPoint(p0);
            p1 = unit.mapPoint(p1);
            local = SkMatrix::I();
        } else if (type == SR_GRADIENT_RADIAL) {
            // `end` is the corner of the ellipse's box.
            local = unit * SkMatrix::Translate(p0.x(), p0.y()) * SkMatrix::Scale(std::fabs(p1.x() - p0.x()), std::fabs(p1.y() - p0.y()));
            p0 = p1 = {0, 0};
            r1 = 1;
        } else {
            p0 = unit.mapPoint(p0);
            p1 = unit.mapPoint(p1);
            r0 = std::atan2(p1.y() - p0.y(), p1.x() - p0.x());
            local = SkMatrix::I();
        }
        auto shader = gradient_shader(type, colors.data(), (int)loc.size() == n ? loc.data() : nullptr, n, p0, r0, p1, r1,
                                      SR_GRADIENT_DRAW_BEFORE | SR_GRADIENT_DRAW_AFTER, &local);
        SkPaint paint;
        paint.setAlphaf(alpha);
        paint.setBlendMode(one_drawing);
        paint.setShader(std::move(shader));
        fill_shape(p, paint);
    }
    void draw_shape(const Presentation &p, float alpha) {
        if (p.path.isEmpty()) return;
        SkPaint paint;
        paint.setAntiAlias(true);
        if (SrColor f = p.color(SR_FILL_COLOR); !clear(f)) {
            f.a *= alpha;
            paint.setColor4f(sk(f));
            SkPathBuilder b(p.path);
            b.setFillType(p.num(SR_FILL_EVEN_ODD) ? SkPathFillType::kEvenOdd : SkPathFillType::kWinding);
            canvas->drawPath(for_filling(b.detach()), paint);
        }
        double start = std::clamp(p.num(SR_STROKE_START), 0.0, 1.0), end = std::clamp(p.num(SR_STROKE_END), 0.0, 1.0);
        SrColor s = p.color(SR_STROKE_COLOR);
        if (clear(s) || p.num(SR_LINE_WIDTH) <= 0 || start >= end) return;
        s.a *= alpha;
        paint.setColor4f(sk(s));
        configure_stroke(paint, p.num(SR_LINE_WIDTH), (int)p.num(SR_LINE_CAP), (int)p.num(SR_LINE_JOIN), p.num(SR_MITER_LIMIT));
        sk_sp<SkPathEffect> effect;
        if (start > 0 || end < 1) effect = SkTrimPathEffect::Make((float)start, (float)end);
        auto &d = p.get(SR_LINE_DASH_PATTERN);
        if (auto dash = dash_effect(d.data(), (int)d.size(), p.num(SR_LINE_DASH_PHASE)))
            effect = effect ? SkPathEffect::MakeCompose(dash, effect) : dash;
        paint.setPathEffect(std::move(effect));
        canvas->drawPath(for_filling(p.path), paint);
    }
    void draw_border(const Presentation &p, float alpha) {
        double w = p.num(SR_BORDER_WIDTH);
        SrColor c = p.color(SR_BORDER_COLOR);
        if (w <= 0 || clear(c)) return;
        SkPathBuilder ring(shape(p));
        ring.addPath(shape(p, w));
        ring.setFillType(SkPathFillType::kEvenOdd);
        SkPaint paint;
        paint.setAntiAlias(true);
        c.a *= alpha;
        paint.setColor4f(sk(c));
        canvas->drawPath(ring.detach(), paint);
    }
    bool turns() const { return (frame || canvas->getSurface()) && canvas->getLocalToDeviceAs3x3().isSimilarity(); }
    static uint64_t material_key(const Values &v, float alpha) {
        uint64_t key = live_key({alpha});
        for (double x : v) key = live_key({x}, key);
        return key;
    }
    void draw_backdrop(const SrLayer *l, const Presentation &p, float alpha) {
        if (auto &v = p.get(SR_MATERIAL); v != defaults()[SR_MATERIAL].value) {
            SrMaterial m;
            std::copy(v.begin(), v.end(), (double *)&m);
            canvas->save();
            clip_to_shape(p);
            if (waits) draw_reading(canvas, p.bounds().makeOutset(1, 1), [m, area = p.bounds(), alpha](SkCanvas *c) { draw_material(c, m, part_on_screen(c, area), alpha); }, material_key(v, alpha), nullptr, p.bounds(), Plain{p.bounds(), plain_material(m, alpha)});
            else draw_material(canvas, m, part_on_screen(canvas, p.bounds()), alpha);
            canvas->restore();
        }
        double blur = p.num(SR_BACKDROP_BLUR_RADIUS), sat = p.num(SR_BACKDROP_SATURATION);
        const auto &colours = p.get(SR_BACKDROP_COLOR_MATRIX);
        const bool recolours = colours != defaults()[SR_BACKDROP_COLOR_MATRIX].value;
        if (blur <= 0 && sat == 1 && !recolours) return;
        sk_sp<SkImageFilter> f, blurred;
        std::vector<float> matrices;
        auto recolor = [&](const double *m) {
            f = SkImageFilters::ColorFilter(matrix_filter(m), f);
            matrices.insert(matrices.end(), m, m + 20);
        };
        if (blur > 0) f = blurred = variable_blur((float)blur, l->blur_mask ? l->blur_mask->image.ready() : nullptr, p.bounds(), true);
        if (sat != 1) {
            const double r = 0.2126 * (1 - sat), g = 0.7152 * (1 - sat), b = 0.0722 * (1 - sat);
            const double m[20] = {r + sat, g, b, 0, 0, r, g + sat, b, 0, 0, r, g, b + sat, 0, 0, 0, 0, 0, 1, 0};
            recolor(m);
        }
        if (recolours) recolor(colours.data());
        canvas->save();
        clip_to_shape(p);
        auto draw = [f, blurred, matrices, b = p.bounds(), alpha](SkCanvas *c) {
            if (draw_blurred_backdrop(c, blurred.get(), matrices, b, alpha)) return;
            // The filter already holds the scene, so replace rather than blend.
            SkPaint src;
            if (alpha < 1) src.setAlphaf(alpha); else src.setBlendMode(SkBlendMode::kSrc);
            c->saveLayer(SkCanvas::SaveLayerRec(&b, &src, f.get(), 0));
            c->restore();
        };
        uint64_t key = live_key({alpha, blur, (double)(l->blur_mask && l->blur_mask->image ? l->blur_mask->image->uniqueID() : 0)}, 2);
        for (float x : matrices) key = live_key({x}, key);
        if (waits) draw_reading(canvas, p.bounds().makeOutset(1, 1), draw, key, nullptr, p.bounds()); else draw(canvas);
        canvas->restore();
    }

    // ---- glass
    struct Glass { GlassStyle style; float alpha; std::vector<GlassShape> shapes; std::vector<SkRRect> plain; };
    static bool is_lens(const Presentation &p) { const int kind = (int)p.num(SR_GLASS); return kind == SR_GLASS_LENS || kind == SR_GLASS_LENS_BELOW; }
    static float opacity_of(const Presentation &p) { return (float)std::clamp(p.num(SR_OPACITY), 0.0, 1.0); }
    // How many pixels a point is, in the middle of a layer
    static float scale_of(const SkMatrix &m, const SkRect &r) {
        if (m.isScaleTranslate()) return std::sqrt(std::fabs(m.getScaleX() * m.getScaleY()));
        const SkPoint c = r.center(), o = m.mapPoint(c), x = m.mapPoint({c.x() + 1, c.y()}) - o, y = m.mapPoint({c.x(), c.y() + 1}) - o;
        // Rounded, so that what only turns keeps its look.
        return std::max(0.25f, std::round(std::max(x.length(), y.length()) * 16) / 16);
    }
    // Adds this layer's glass to the group with the same style. `m` maps the layer to the device.
    static void add_glass(std::vector<Glass> &groups, const Presentation &p, const SkMatrix &m, float spacing, float alpha) {
        SkRect r = m.mapRect(p.bounds());
        if (r.isEmpty()) return;
        // Turned or tilted, it is an outline like any other.
        SkPath outline;
        if (!m.isScaleTranslate()) {
            outline = shape(p).makeTransform(m);
            r = outline.computeTightBounds();
            if (!r.isFinite() || r.width() < 1 || r.height() < 1) return;
            outline = outline.makeOffset(-r.left(), -r.top());
        }
        const float scale = scale_of(m, p.bounds());
        SrColor t = p.color(SR_GLASS_TINT);
        GlassStyle s{(int)p.num(SR_GLASS), p.num(SR_GLASS_DARK) != 0, sk(t), scale, spacing};
        Glass *g = nullptr;
        for (auto &x : groups) if (x.style == s && x.alpha == alpha) g = &x;
        if (!g) { groups.push_back({s, alpha, {}, {}}); g = &groups.back(); }
        const float radius = (float)p.num(SR_CORNER_RADIUS) * scale, low = (float)p.num(SR_GLASS_BOTTOM_RADIUS) * scale;
        if (!outline.isEmpty()) { g->shapes.push_back({r, 0, 0, false, false, outline}); return; }
        g->shapes.push_back({r, radius, low < 0 ? radius : low, false, p.num(SR_CORNER_CURVE) == SR_CORNER_CONTINUOUS});
        if (auto &a = p.get(SR_GLASS_ARROW); a[0] > 0 && a[2] > 0) {
            g->shapes.push_back(glass_arrow(r, (int)a[0], m.mapPoint({(float)a[1], (float)a[1]}), (float)a[2], scale));
        }
    }
    void collect_glass(std::vector<Glass> &groups, const SrLayer *l, const Presentation &p, const SkMatrix &m, float spacing, float alpha) {
        for (auto &c : l->children) {
            Presentation q(c.get(), time);
            if (q.num(SR_HIDDEN) || q.num(SR_OPACITY) <= 0 || q.num(SR_GLASS_SPACING) > 0) continue;
            SkMatrix n = m * to_parent(q, &p).asM33();
            if (q.num(SR_GLASS) && !is_lens(q)) add_glass(groups, q, n, spacing, alpha * opacity_of(q));
            collect_glass(groups, c.get(), q, n, spacing, alpha * opacity_of(q));
        }
    }
    bool holds_glass(const SrLayer *l) const {
        for (auto &c : l->children) {
            Presentation q(c.get(), time);
            if (!q.num(SR_HIDDEN) && (q.num(SR_GLASS) || holds_glass(c.get()))) return true;
        }
        return false;
    }
    static bool has_backdrop(const Presentation &p) {
        return p.get(SR_MATERIAL) != defaults()[SR_MATERIAL].value || p.num(SR_BACKDROP_BLUR_RADIUS) > 0 || p.num(SR_BACKDROP_SATURATION) != 1 ||
               p.get(SR_BACKDROP_COLOR_MATRIX) != defaults()[SR_BACKDROP_COLOR_MATRIX].value || p.num(SR_COLOR_MATRIX_BEHIND);
    }
    bool holds_backdrop(const SrLayer *l) const {
        for (auto &c : l->children) {
            Presentation q(c.get(), time);
            if (!q.num(SR_HIDDEN) && q.num(SR_OPACITY) > 0 && (has_backdrop(q) || holds_backdrop(c.get()))) return true;
        }
        return false;
    }
    // The outlines of the backdrops in a layer, in its own coordinates.
    void add_backdrops(const SrLayer *l, const Presentation &p, const SkMatrix &at, SkPathBuilder *out) const {
        if (has_backdrop(p)) out->addPath(shape(p).makeTransform(at));
        for (auto &c : l->children) {
            const Presentation q(c.get(), time);
            if (!q.num(SR_HIDDEN) && q.num(SR_OPACITY) > 0) add_backdrops(c.get(), q, at * to_parent(q, &p).asM33(), out);
        }
    }
    // False if nothing of the layer can be seen. Apps keep such layers with a mask, as places for what is shown only at times.
    bool draws(const SrLayer *l, const Presentation &p) const {
        if (l->image || l->picture || l->portal || l->kind != SR_LAYER_PLAIN || !clear(p.color(SR_BACKGROUND_COLOR)) || p.num(SR_BORDER_WIDTH) > 0 || p.num(SR_GLASS) ||
            p.num(SR_GLASS_SPACING) > 0 || has_backdrop(p)) return true;
        // A shadow with a path of its own needs nothing that casts it.
        if (l->has_shadow_path && p.num(SR_SHADOW_OPACITY) > 0 && !p.num(SR_MASKS_TO_BOUNDS) && !clear(p.color(SR_SHADOW_COLOR))) return true;
        for (auto &c : l->children) {
            const Presentation q(c.get(), time);
            if (!q.num(SR_HIDDEN) && q.num(SR_OPACITY) > 0 && draws(c.get(), q)) return true;
        }
        return false;
    }
    void draw_glass_groups(const SrLayer *l, const std::vector<Glass> &groups) {
        for (size_t i = 0; i < groups.size(); i++) {
            // The shapes count in the pixels of the frame. `canvas` can hold just a part of it, and its matrix says which.
            auto &kept = l->glass[(int)i];
            if (!kept) kept = std::make_shared<GlassCache>();
            auto draw = [given = groups[i], kept](SkCanvas *canvas) {
                Glass g = given;
                const SkMatrix part = canvas->getLocalToDeviceAs3x3();
                for (auto &s : g.shapes) s.rect.offset(part.getTranslateX(), part.getTranslateY());
                if (draw_glass(canvas, g.shapes, g.style, g.alpha, *kept)) return;
                // The pixels behind are out of reach: a plain fill in glass's average colour.
                SkPaint paint;
                paint.setAntiAlias(true);
                paint.setColor4f(plain_glass(g.style, g.alpha));
                canvas->save();
                canvas->resetMatrix();
                for (auto &s : g.shapes) {
                    if (s.outline.isEmpty()) canvas->drawRoundRect(s.rect, s.radius, s.radius, paint);
                    else canvas->drawPath(s.outline.makeOffset(s.rect.left(), s.rect.top()), paint);
                }
                canvas->restore();
            };
            SkRect area = SkRect::MakeEmpty();
            for (auto &s : groups[i].shapes) area.join(s.rect);
            area.outset(kGlassReach * groups[i].style.scale, kGlassReach * groups[i].style.scale);
            canvas->save();
            canvas->resetMatrix();
            const GlassStyle &s = groups[i].style;
            uint64_t key = live_key({(double)s.kind, (double)s.dark, s.tint.fR, s.tint.fG, s.tint.fB, s.tint.fA, s.scale, s.merge, groups[i].alpha});
            auto near = [](double v) { return std::round(v * 32); };
            for (auto &g : groups[i].shapes)
                key = live_key({near(g.rect.left() - area.left()), near(g.rect.top() - area.top()), near(g.rect.width()), near(g.rect.height()), g.radius, g.low, (double)g.turned, (double)g.eased}, key);
            for (auto &g : groups[i].shapes) for (const SkPoint &q : g.outline.points()) key = live_key({near(q.x()), near(q.y())}, key);
            if (frame) draw_reading(canvas, area, draw, key, kept.get()); else draw(canvas);
            canvas->restore();
        }
    }
    void draw_own_glass(const SrLayer *l, const Presentation &p) {
        SkMatrix m = canvas->getLocalToDeviceAs3x3();
        const float alpha = opacity_of(p) * fade;
        if (p.num(SR_GLASS_SPACING) > 0) {
            std::vector<Glass> groups;
            if (p.num(SR_GLASS)) add_glass(groups, p, m, (float)p.num(SR_GLASS_SPACING), alpha);
            collect_glass(groups, l, p, m, (float)p.num(SR_GLASS_SPACING), alpha);
            draw_glass_groups(l, groups);
        } else if (p.num(SR_GLASS)) {
            if (m.isScaleTranslate() || !is_lens(p)) {
                if (in_glass_container && !is_lens(p)) return;  // drawn with its container; a lens bends what is drawn before it
                std::vector<Glass> one;
                add_glass(one, p, m, 0, alpha);
                draw_glass_groups(l, one);
            } else {
                SkPaint paint;
                paint.setAntiAlias(true);
                GlassStyle s{(int)p.num(SR_GLASS), p.num(SR_GLASS_DARK) != 0, sk(p.color(SR_GLASS_TINT)), 1, 0};
                paint.setColor4f(plain_glass(s, alpha));
                canvas->drawPath(shape(p), paint);
            }
        }
    }

    // The outline that casts the shadow, when it is simple enough to blur
    // directly instead of rendering the layer twice.
    bool simple_shadow(const SrLayer *l, const Presentation &p, SkPath *out) {
        if (l->has_shadow_path) { *out = l->shadow_path; return true; }
        if (p.color(SR_BACKGROUND_COLOR).a < 1 || l->kind == SR_LAYER_SHAPE || l->portal || copies(p) != 1) return false;
        SkRect b = p.bounds();
        if (l->image && !b.makeOutset(0.01f, 0.01f).contains(image_rect(l, p))) return false;
        for (auto &c : l->children) {
            Presentation q(c.get(), time);
            if (q.num(SR_HIDDEN) || q.num(SR_OPACITY) <= 0) continue;
            SkM44 m = to_parent(q, &p);
            if (m.row(3) != SkV4{0, 0, 0, 1}) return false;
            // extent() pads by one point for antialiasing.
            if (!b.makeOutset(1.01f, 1.01f).contains(m.asM33().mapRect(extent(c.get(), q)))) return false;
            if (p.num(SR_CORNER_RADIUS) > 0 && !q.num(SR_MASKS_TO_BOUNDS) && !clear(q.color(SR_BACKGROUND_COLOR))) {
                // An opaque child could cover the rounded corners.
                float r = (float)p.num(SR_CORNER_RADIUS) * 0.3f;
                if (!b.makeInset(r, r).contains(m.asM33().mapRect(q.bounds()))) return false;
            }
        }
        *out = shape(p);
        return true;
    }
    // A layer that sees what is behind it can't be drawn apart to find its shadow, so its outline casts one.
    bool backdrop_shadow(const SrLayer *l, const Presentation &p, SkPath *out) {
        if (!has_backdrop(p) && !holds_backdrop(l)) return false;
        SkPathBuilder b;
        add_backdrops(l, p, SkMatrix::I(), &b);
        *out = b.detach();
        return true;
    }

    void draw_children(const SrLayer *l, const Presentation &p) {
        const auto order = in_z_order(l, time);
        // A layer that cuts its siblings needs them in a group of their own. What comes after it stays out, so that glass
        // there still sees the screen.
        size_t grouped = 0;
        for (size_t i = 0; i < order.size(); i++) {
            Presentation q(order[i], time);
            if ((int)q.num(SR_BLEND_MODE) == SR_BLEND_CUT_SIBLINGS && !q.num(SR_HIDDEN) && q.num(SR_OPACITY) > 0) grouped = i + 1;
        }
        if (grouped) canvas->saveLayer(nullptr, nullptr);
        for (size_t i = 0; i < order.size(); i++) {
            draw(order[i], &p);
            if (i + 1 == grouped) canvas->restore();
        }
    }
    void draw_body(const SrLayer *l, const Presentation &p, float alpha) {
        if (SrColor c = p.color(SR_BACKGROUND_COLOR); !clear(c)) {
            SkPaint paint;
            c.a *= alpha;
            paint.setColor4f(sk(c));
            paint.setBlendMode(one_drawing);
            const int own = (int)p.num(SR_BACKGROUND_BLEND_MODE);
            if (own != SR_BLEND_NORMAL) {
                // A blend of our own can take a layer as large as the clip.
                canvas->save();
                canvas->clipRect(p.bounds().makeOutset(1, 1));
                set_blend(paint, own);
            }
            fill_shape(p, paint);
            if (own != SR_BLEND_NORMAL) canvas->restore();
        }
        bool clips = p.num(SR_MASKS_TO_BOUNDS) != 0;
        if (clips) { canvas->save(); clip_to_shape(p); }
        if (l->kind == SR_LAYER_GRADIENT) draw_gradient(p, alpha);
        if (l->kind == SR_LAYER_SHAPE) draw_shape(p, alpha);
        draw_contents(l, p, alpha);
        if (l->portal) draw_portal(l, p);
        if (!l->children.empty()) each_copy(l, p, [&](int i, const SkM44 &place) {
            if (copies(p) == 1 && p.get(SR_INSTANCE_COLOR) == defaults()[SR_INSTANCE_COLOR].value) { draw_children(l, p); return; }
            auto &color = p.get(SR_INSTANCE_COLOR), &more = p.get(SR_INSTANCE_COLOR_OFFSETS);
            double m[20] = {};
            bool white = true;
            for (int k = 0; k < 4; k++) white &= (m[6 * k] = std::clamp(color[k] + i * more[k], 0.0, 1.0)) == 1;
            if (m[18] <= 0) return;
            canvas->save();
            canvas->concat(place);
            SkPaint paint;
            paint.setColorFilter(matrix_filter(m));
            if (!white) {
                SkRect held = SkRect::MakeEmpty();
                join_children(held, l, p, SkM44());
                canvas->saveLayer(&held, &paint);
            }
            draw_children(l, p);
            canvas->restoreToCount(canvas->getSaveCount() - (white ? 1 : 2));
        });
        if (clips) canvas->restore();
        draw_border(p, alpha);
    }

    // What a mask is made of, where it needs no layer of its own.
    enum class Mask { none, shape, paint, any };
    // `shape`: solid inside an outline, which then clips. Where that covers pixels in part, drawings over each other would let colours
    // of the lower ones through, so it is for a layer that is `single`, or for edges that are the edges of pixels. `paint`: one gradient or picture, whose edges are the edges of pixels.
    Mask kind_of_mask(const SrLayer *l, bool single, SkPath *outline, bool *smooth) {
        if (!l->mask) return Mask::none;
        const SrLayer *m = l->mask.get();
        const Presentation q(m, time);
        const bool filled = m->kind == SR_LAYER_SHAPE;
        if (q.num(SR_HIDDEN) || q.num(SR_OPACITY) < 1 || !m->children.empty() || m->picture || m->portal || m->mask || q.num(SR_SHADOW_OPACITY) > 0 || q.num(SR_BORDER_WIDTH) > 0 ||
            q.num(SR_BLUR_RADIUS) > 0 || q.num(SR_BACKDROP_BLUR_RADIUS) > 0 || q.num(SR_MATERIAL) || q.num(SR_GLASS) || q.num(SR_BLEND_MODE) != SR_BLEND_NORMAL ||
            q.get(SR_COLOR_MATRIX) != defaults()[SR_COLOR_MATRIX].value || (filled && q.num(SR_MASKS_TO_BOUNDS))) return Mask::any;
        const SkM44 place = to_parent(q, nullptr);
        if (place.row(3) != SkV4{0, 0, 0, 1}) return Mask::any;
        const SkMatrix at = place.asM33();
        const SkMatrix pixels = canvas->getLocalToDeviceAs3x3() * at;
        auto on_pixels = [&](const SkRect &r) {
            if (!pixels.isScaleTranslate() || (!frame && canvas->imageInfo().colorType() == kUnknown_SkColorType)) return false;
            const SkRect d = pixels.mapRect(r);
            for (float v : {d.fLeft, d.fTop, d.fRight, d.fBottom}) if (std::fabs(v - std::round(v)) > .01f) return false;
            return true;
        };
        const float back = (float)q.color(SR_BACKGROUND_COLOR).a;
        if (back >= 1 && !filled) {
            if (!single && (q.num(SR_CORNER_RADIUS) > 0 || !on_pixels(q.bounds()))) return Mask::any;
            *smooth = q.num(SR_CORNER_RADIUS) > 0 || q.num(SR_EDGE_ANTIALIASING);
            *outline = (q.num(SR_CORNER_RADIUS) > 0 ? for_filling(shape(q)) : SkPath::Rect(q.bounds())).makeTransform(at);
            return Mask::shape;
        }
        if (back > 0) return Mask::any;
        if (filled) {
            if (m->image || q.color(SR_FILL_COLOR).a < 1 || (!clear(q.color(SR_STROKE_COLOR)) && q.num(SR_LINE_WIDTH) > 0)) return Mask::any;
            SkPathBuilder b(q.path);
            b.setFillType(q.num(SR_FILL_EVEN_ODD) ? SkPathFillType::kEvenOdd : SkPathFillType::kWinding);
            *outline = for_filling(b.detach()).makeTransform(at);
            *smooth = true;
            if (SkRect r; !single && !(q.path.isRect(&r) && on_pixels(r))) return Mask::any;
            return Mask::shape;
        }
        if (!on_pixels(q.bounds()) || q.num(SR_CORNER_RADIUS) > 0 || bool(m->image) == (m->kind == SR_LAYER_GRADIENT)) return Mask::any;
        if (m->image && (q.get(SR_CONTENTS_RECT) != kUnit || q.get(SR_CONTENTS_CENTER) != kUnit || image_rect(m, q) != q.bounds())) return Mask::any;
        *outline = SkPath::Rect(at.mapRect(q.bounds()));
        *smooth = false;
        return Mask::paint;
    }
    static bool blends_edges(int blend) { return blend == SR_BLEND_MULTIPLY || blend == SR_BLEND_SCREEN || (blend >= SR_BLEND_OVERLAY && blend <= SR_BLEND_EXCLUSION); }
    SkBlendMode one_drawing = SkBlendMode::kSrcOver;  // how draw_gradient and draw_contents draw

    // Draws in the layer's own coordinates; the canvas is already placed.
    void draw_layer(const SrLayer *l, const Presentation &p) {
        float opacity = opacity_of(p) * fade;
        // Before any group starts, because a group begins empty.
        if (p.num(SR_GLASS) || p.num(SR_GLASS_SPACING) > 0) draw_own_glass(l, p);
        bool container = in_glass_container;
        if (p.num(SR_GLASS_SPACING) > 0) in_glass_container = true;
        bool shadow = p.num(SR_SHADOW_OPACITY) > 0 && !p.num(SR_MASKS_TO_BOUNDS) && !clear(p.color(SR_SHADOW_COLOR));
        double blur = p.num(SR_BLUR_RADIUS);
        bool matrix = p.get(SR_COLOR_MATRIX) != defaults()[SR_COLOR_MATRIX].value;
        const bool behind = p.num(SR_COLOR_MATRIX_BEHIND) != 0;
        if (behind && !matrix) return;
        int blend = (int)p.num(SR_BLEND_MODE);
        // One drawing operation can carry the opacity itself.
        int parts = !clear(p.color(SR_BACKGROUND_COLOR)) + (l->image || l->picture) + (p.num(SR_BORDER_WIDTH) > 0) +
                    (l->kind == SR_LAYER_GRADIENT) + 2 * (l->kind == SR_LAYER_SHAPE) + 2 * (!l->children.empty() || l->portal) + 2 * shadow;
        SkPath outline;
        bool smooth = false;
        if (l->mask && !draws(l, p)) { in_glass_container = container; return; }
        const Mask mask = kind_of_mask(l, parts <= 1, &outline, &smooth);
        const bool masked = mask == Mask::paint || mask == Mask::any;
        if (mask == Mask::shape || mask == Mask::paint) canvas->save(), canvas->clipPath(outline, smooth);
        // And its blend mode, where a pixel that is covered in part can be drawn as a fainter one.
        const bool blends = parts == 1 && l->kind != SR_LAYER_SHAPE && !l->picture && p.get(SR_CONTENTS_CENTER) == kUnit && !masked && blur <= 0 && !matrix && !shadow && blends_edges(blend) &&
                            p.num(SR_BORDER_WIDTH) <= 0 && !p.num(SR_GLASS) && !p.num(SR_MATERIAL) && p.num(SR_BACKDROP_BLUR_RADIUS) <= 0 && p.num(SR_BACKDROP_SATURATION) == 1 &&
                            p.get(SR_BACKDROP_COLOR_MATRIX) == defaults()[SR_BACKDROP_COLOR_MATRIX].value;
        if (blends) { SkPaint paint; set_blend(paint, blend); one_drawing = *paint.asBlendMode(); blend = SR_BLEND_NORMAL; }
        bool group = (opacity < 1 && parts > 1) || blend != SR_BLEND_NORMAL || blur > 0 || matrix || masked;
        // Inside a group there is no backdrop to see, so a fade draws it first.
        bool early = group && !masked && blur <= 0 && !matrix && blend == SR_BLEND_NORMAL;
        // With glass further inside, everything fades by itself.
        if (early && holds_glass(l)) group = early = false;
        // With a backdrop further inside, the group begins as a copy of what is behind it. Then the two are mixed.
        const bool see = early && holds_backdrop(l);
        if (see) early = false;
        // Behind a mask, the group begins as such a copy too. The mask cuts it, and it goes back over what it was copied from.
        const bool copies_behind = masked && blur <= 0 && !matrix && blend == SR_BLEND_NORMAL && (has_backdrop(p) || holds_backdrop(l) || p.num(SR_GLASS) || holds_glass(l));
        const float around = fade;
        fade = group ? 1 : opacity;
        if (early) draw_backdrop(l, p, opacity);
        if (group) {
            SkPaint paint;
            paint.setAlphaf(opacity);
            set_blend(paint, blend);
            // A layer has no color, so a frame finds the opacity there (see begin_fade).
            if (see) paint.setColor4f({opacity, 0, 0, 1}), paint.setBlender(SkBlenders::Arithmetic(0, opacity, 1 - opacity, 0, false));
            sk_sp<SkImageFilter> f;
            if (behind) paint.setBlender(behind_blender(p.get(SR_COLOR_MATRIX).data()));
            else if (matrix) f = SkImageFilters::ColorFilter(matrix_filter(p.get(SR_COLOR_MATRIX).data()), nullptr);
            if (blur > 0) f = l->blur_mask ? variable_blur((float)blur, l->blur_mask->image, p.bounds(), false, f) : soft_blur((float)blur, turns(), f);
            paint.setImageFilter(std::move(f));
            SkRect b = extent(l, p);
            // Skia takes a blender of its own kind to change everything it can reach.
            if (!paint.asBlendMode()) canvas->clipRect(b);
            canvas->saveLayer(SkCanvas::SaveLayerRec(&b, &paint, see || copies_behind ? (SkCanvas::SaveLayerFlags)SkCanvas::kInitWithPrevious_SaveLayerFlag : 0));
            opacity = 1;
        }
        if (!early) draw_backdrop(l, p, opacity);
        SkPath cast;
        if (shadow) {
            SrColor c = p.color(SR_SHADOW_COLOR);
            c.a *= std::clamp(p.num(SR_SHADOW_OPACITY), 0.0, 1.0) * opacity;
            auto &o = p.get(SR_SHADOW_OFFSET);
            float sigma = (float)std::max(0.0, p.num(SR_SHADOW_RADIUS));
            if (simple_shadow(l, p, &cast) || backdrop_shadow(l, p, &cast)) {
                SkPaint paint;
                paint.setAntiAlias(true);
                paint.setColor4f(sk(c));
                // Skia looks no more than 128 pixels past the clip, which cuts wide blurs off. And for large shapes its blur is slow.
                const SkMatrix m = canvas->getLocalToDeviceAs3x3();
                const float area = std::fabs(m.getScaleX() * m.getScaleY() - m.getSkewX() * m.getSkewY());
                const bool wide = 3 * sigma * std::sqrt(area) > 128 || (sigma > 0 && area * cast.getBounds().width() * cast.getBounds().height() > 500000);
                const bool large = wide || area * cast.getBounds().width() * cast.getBounds().height() > 40000;
                if (sigma > 0 && !wide) paint.setMaskFilter(SkMaskFilter::MakeBlur(kNormal_SkBlurStyle, sigma));
                canvas->save();
                canvas->translate((float)o[0], (float)o[1]);
                SkRect hidden = SkRect::MakeEmpty();  // by the layer itself
                if (opacity >= 1 && p.color(SR_BACKGROUND_COLOR).a >= 1 && l->kind != SR_LAYER_SHAPE) {
                    const float in = 1 + 0.3f * (float)p.num(SR_CORNER_RADIUS);
                    hidden = p.bounds().makeInset(in, in).makeOffset(-(float)o[0], -(float)o[1]);
                }
                if ((!large && m.isScaleTranslate()) || sigma * std::sqrt(area) < 8 || !coarse_shadow(canvas, cast, sigma, sk(c), hidden)) {
                    if (wide) {
                        SkPaint soft;
                        soft.setImageFilter(soft_blur(sigma, turns()));
                        const SkRect b = cast.getBounds().makeOutset(1, 1);
                        canvas->saveLayer(&b, &soft);
                    }
                    canvas->drawPath(cast, paint);
                    if (wide) canvas->restore();
                }
                canvas->restore();
                shadow = false;
            } else {
                SkPaint paint;
                paint.setImageFilter(soft_shadow({(float)o[0], (float)o[1]}, sigma, sk(c), turns()));
                SkRect b = extent(l, p);
                canvas->saveLayer(&b, &paint);
            }
        }
        draw_body(l, p, opacity);
        one_drawing = SkBlendMode::kSrcOver;
        if (shadow) canvas->restore();
        if (mask == Mask::paint) {
            const Presentation q(l->mask.get(), time);
            canvas->save();
            canvas->concat(to_parent(q, nullptr));
            one_drawing = SkBlendMode::kDstIn;
            if (l->mask->image) draw_contents(l->mask.get(), q, 1); else draw_gradient(q, 1);
            one_drawing = SkBlendMode::kSrcOver;
            canvas->restore();
        }
        if (mask == Mask::any) {
            SkPaint in;
            in.setBlendMode(SkBlendMode::kDstIn);
            canvas->saveLayer(nullptr, &in);
            draw(l->mask.get(), nullptr);
            canvas->restore();
        }
        if (group) canvas->restore();
        if (mask == Mask::shape || mask == Mask::paint) canvas->restore();
        in_glass_container = container;
        fade = around;
    }

    void draw(const SrLayer *l, const Presentation *parent) {
        Presentation p(l, time);
        if (p.num(SR_HIDDEN) || p.num(SR_OPACITY) <= 0) return;
        if (!portals && l->only_there) return;
        canvas->save();
        canvas->concat(to_parent(p, parent));
        straighten(canvas);
        bool visible = true;
        if (!p.num(SR_DOUBLE_SIDED)) {
            SkMatrix m = canvas->getLocalToDeviceAs3x3();
            SkPoint q[3] = {{0, 0}, {1, 0}, {0, 1}};
            m.mapPoints(q);
            SkVector a = q[1] - q[0], b = q[2] - q[0];
            visible = a.x() * b.y() - a.y() * b.x() > 0;
        }
        // Off-screen content that clips itself costs nothing.
        if (visible && p.num(SR_MASKS_TO_BOUNDS) && p.num(SR_BLUR_RADIUS) <= 0) visible = !(frame ? frame->rejects(p.bounds()) : canvas->quickReject(p.bounds()));
        if (visible) draw_layer(l, p);
        canvas->restore();
    }
};
}  // namespace

int property_count(int p) { return valid(p) ? defaults()[p].count : 0; }

SrLayer::SrLayer() { for (int i = 0; i < SR_LAYER_PROPERTY_COUNT; i++) props[i] = defaults()[i].value; }
static void set_only_there(SrLayer *source) {
    if (source->is_copy) return;
    const bool now = std::any_of(source->shown_in.begin(), source->shown_in.end(), [](SrLayer *p) { return p->portal_flags & SR_PORTAL_HIDES_SOURCE; });
    if (std::exchange(source->only_there, now) != now) changed(source, SrLayer::LINKS);
}
SrLayer::~SrLayer() {
    for (auto &c : children) if (c->parent == this) c->parent = nullptr;
    if (mask && mask->masked == this) mask->masked = nullptr;
    if (portal) { std::erase(portal->shown_in, this); set_only_there(portal); note_portal(this, false); }
    for (SrLayer *l : shown_in) { l->portal = nullptr; changed(l, LINKS); note_portal(l, false); }
    if (copy) {
        std::lock_guard<std::recursive_mutex> hold(committed_lock());
        copy = {};
    }
}

SrLayer *sr_layer_create(SrLayerKind kind) {
    auto *l = new SrLayer;
    l->kind = kind;
    return l;
}
void sr_layer_set(SrLayer *l, SrLayerProperty p, const double *v, int32_t n) {
    if (!l || !valid(p) || n < 0 || (n && !v)) return;
    int want = property_count(p);
    if ((want && n != want) || (p == SR_GRADIENT_COLORS && n % 4)) return;
    for (int i = 0; i < n; i++) if (!std::isfinite(v[i])) return;
    auto &cur = l->props[p];
    if ((int)cur.size() == n && std::equal(v, v + n, cur.begin())) return;
    cur.assign(v, v + n);
    changed_property(l, p);
}
static int32_t give(const Values &v, double *out, int32_t cap) {
    if (out) std::copy_n(v.begin(), std::min((size_t)std::max(0, cap), v.size()), out);
    return (int32_t)v.size();
}
int32_t sr_layer_get(const SrLayer *l, SrLayerProperty p, double *out, int32_t cap) { return l && valid(p) ? give(l->props[p], out, cap) : 0; }
int32_t sr_layer_get_presentation(const SrLayer *l, SrLayerProperty p, double time, double *out, int32_t cap) {
    return l && valid(p) ? give(Presentation(l, time).get(p), out, cap) : 0;
}
void sr_layer_set_image(SrLayer *l, const SrImage *i) {
    if (!l || (l->image.get() == i && !l->picture)) return;
    l->image = Ref<SrImage>(i);
    l->picture = {};
    changed(l, SrLayer::CONTENTS);
}
void sr_layer_set_picture(SrLayer *l, const SrPicture *p) {
    if (!l || (l->picture.get() == p && !l->image)) return;
    l->picture = Ref<SrPicture>(p && p->picture ? p : nullptr);
    l->image = {};
    changed(l, SrLayer::CONTENTS);
}
void sr_layer_set_path(SrLayer *l, const SrPath *p) {
    if (!l) return;
    l->path = p ? p->path() : SkPath();
    changed(l, SrLayer::PATHS);
}
void sr_layer_set_shadow_path(SrLayer *l, const SrPath *p) {
    if (!l) return;
    l->has_shadow_path = p != nullptr;
    l->shadow_path = p ? p->drawn() : SkPath();
    changed(l, SrLayer::PATHS);
}
void sr_layer_set_portal(SrLayer *l, SrLayer *source, int flags) {
    if (!l || source == l || (l->portal == source && l->portal_flags == flags)) return;
    if (SrLayer *old = std::exchange(l->portal, nullptr)) { std::erase(old->shown_in, l); set_only_there(old); }
    l->portal = source;
    l->portal_flags = flags;
    if (source) { source->shown_in.push_back(l); set_only_there(source); }
    note_portal(l, source);
    changed(l, SrLayer::LINKS);
}
void sr_layer_set_blur_mask(SrLayer *l, const SrImage *i) {
    if (!l || l->blur_mask.get() == i) return;
    l->blur_mask = Ref<SrImage>(i);
    changed(l, SrLayer::CONTENTS);
}
void sr_layer_set_mask(SrLayer *l, SrLayer *mask) {
    if (!l || l->mask.get() == mask || mask == l) return;
    if (l->mask && l->mask->masked == l) l->mask->masked = nullptr;
    l->mask = Ref<SrLayer>(mask);
    if (mask) mask->masked = l;
    changed(l, SrLayer::LINKS);
}
void sr_layer_set_user_data(SrLayer *l, void *u) { if (l) l->user = u; }
void *sr_layer_get_user_data(const SrLayer *l) { return l ? l->user : nullptr; }
void sr_layer_set_name(SrLayer *l, const char *n) { if (l) l->name = n ? n : ""; }

void sr_layer_remove_from_parent(SrLayer *l) {
    if (!l || !l->parent) return;
    auto &v = l->parent->children;
    changed(l->parent, SrLayer::CHILDREN);
    l->parent = nullptr;
    v.erase(std::find_if(v.begin(), v.end(), [&](auto &c) { return c.get() == l; }));  // may free l
}
void sr_layer_insert(SrLayer *parent, SrLayer *child, int32_t index) {
    if (!parent || !child) return;
    for (SrLayer *a = parent; a; a = a->parent) if (a == child) return;  // would make a cycle
    Ref<SrLayer> keep(child);
    sr_layer_remove_from_parent(child);
    auto &v = parent->children;
    size_t at = index < 0 || (size_t)index > v.size() ? v.size() : (size_t)index;
    v.insert(v.begin() + (long)at, keep);
    child->parent = parent;
    changed(parent, SrLayer::CHILDREN);
}
SrLayer *sr_layer_parent(const SrLayer *l) { return l ? l->parent : nullptr; }
int32_t sr_layer_child_count(const SrLayer *l) { return l ? (int32_t)l->children.size() : 0; }
SrLayer *sr_layer_child(const SrLayer *l, int32_t i) { return l && i >= 0 && i < (int)l->children.size() ? l->children[(size_t)i].get() : nullptr; }

bool sr_layer_convert_point(const SrLayer *from, const SrLayer *to, SrPoint pt, double time, SrPoint *out) {
    SkPoint q = sk(pt);
    if (from) q = to_root(from, time).mapPoint(q);
    if (to) {
        auto inv = to_root(to, time).invert();
        if (!inv) return false;
        q = inv->mapPoint(q);
    }
    if (out) *out = {q.x(), q.y()};
    return true;
}
static SrLayer *hit(SrLayer *l, const Presentation *parent, SkPoint at, double time) {
    Presentation p(l, time);
    if (p.num(SR_HIDDEN)) return nullptr;
    auto inv = to_parent(p, parent).asM33().invert();
    if (!inv) return nullptr;
    SkPoint q = inv->mapPoint(at);
    SkRect b = p.bounds();
    bool inside = q.x() >= b.fLeft && q.x() < b.fRight && q.y() >= b.fTop && q.y() < b.fBottom;
    if (p.num(SR_MASKS_TO_BOUNDS) && !inside) return nullptr;
    auto order = in_z_order(l, time);
    for (size_t i = order.size(); i-- > 0;) if (auto *h = hit(order[i], &p, q, time)) return h;
    return inside ? l : nullptr;
}
double sr_layer_glass_luminance(const SrLayer *l) {
    if (!l) return -1;
    double sum = 0;
    int n = 0;
    std::lock_guard<std::recursive_mutex> hold(committed_lock());
    if (l->copy && !l->copy->glass.empty()) l = l->copy.get();
    for (auto &[i, g] : l->glass) if (const float v = g->luminance; v >= 0) { sum += v; n++; }
    return n ? sum / n : -1;
}
SrLayer *sr_layer_hit_test(SrLayer *l, SrPoint p, double time) {
    if (!l) return nullptr;
    if (!l->parent) return hit(l, nullptr, sk(p), time);
    Presentation parent(l->parent, time);
    return hit(l, &parent, sk(p), time);
}

static bool has_glass(const SrLayer *l, double time) {
    if (Presentation(l, time).num(SR_GLASS)) return true;
    for (auto &c : l->children) if (has_glass(c.get(), time)) return true;
    return false;
}
static bool reads_behind(const SrLayer *l, double time) {
    if (l->picture && l->picture->live) return true;
    const Presentation p(l, time);
    for (auto k : {SR_MATERIAL, SR_BACKDROP_BLUR_RADIUS, SR_BACKDROP_SATURATION, SR_BACKDROP_COLOR_MATRIX}) if (p.get(k) != defaults()[k].value) return true;
    for (auto &c : l->children) if (reads_behind(c.get(), time)) return true;
    return false;
}
void sr_layer_render(SrLayer *l, SrContext *c, double time) {
    SkCanvas *canvas = context_canvas(c);
    if (!l || !canvas) return;
    if (!context_frame(c) && has_glass(l, time)) {
        std::shared_ptr<SrLayer> kept(retained(l), sr_release);
        if (context_draw_live(c, [=](SkCanvas *live) {
            Renderer{live, time}.draw_layer(kept.get(), Presentation(kept.get(), time));
        })) return;
    }
    const Frame *frame = context_frame(c);
    const bool waits = frame || (reads_behind(l, time) && context_waits(c));
    canvas->save();
    Renderer{canvas, time, frame, waits}.draw_layer(l, Presentation(l, time));
    canvas->restore();
}

static void json(std::string &s, const SrLayer *l, const Presentation *parent, const SkMatrix &outer, double time) {
    static const char *kinds[] = {"layer", "gradient", "shape"};
    Presentation p(l, time);
    SkMatrix m = outer * to_parent(p, parent).asM33();
    SkRect r = m.mapRect(p.bounds());
    char buf[256];
    std::snprintf(buf, sizeof buf, "{\"kind\":\"%s\",\"frame\":[%.10g,%.10g,%.10g,%.10g],\"opacity\":%.10g,\"hidden\":%s", kinds[l->kind],
                  std::round(r.x() * 1000.0) / 1000, std::round(r.y() * 1000.0) / 1000, std::round(r.width() * 1000.0) / 1000,
                  std::round(r.height() * 1000.0) / 1000, p.num(SR_OPACITY), p.num(SR_HIDDEN) ? "true" : "false");
    s += buf;
    if (!l->name.empty()) {
        s += ",\"name\":\"";
        for (unsigned char c : l->name) {
            if (c == '"' || c == '\\') { s += '\\'; s += (char)c; }
            else if (c < 0x20) { std::snprintf(buf, sizeof buf, "\\u%04x", c); s += buf; }
            else s += (char)c;
        }
        s += '"';
    }
    if (!l->children.empty()) {
        s += ",\"children\":[";
        for (size_t i = 0; i < l->children.size(); i++) { if (i) s += ','; json(s, l->children[i].get(), &p, m, time); }
        s += ']';
    }
    s += '}';
}
void sr_layer_write_json(const SrLayer *root, double time, SrDataWriter write, void *user) {
    if (!root || !write) return;
    std::string s;
    json(s, root, nullptr, SkMatrix::I(), time);
    write(user, s.data(), s.size());
}

// ----------------------------------------------------------------- surface
struct SrSurface : SrObject {
    sk_sp<SkSurface> surface, next;  // next: what the next frame is drawn on, if another
    double scale = 1;
    const SrLayer *last_root = nullptr;
    uint64_t version = 0;
    bool animating = false;
    // Whether the last frame drew pictures near their places, so that it is drawn again even if nothing changes
    std::shared_ptr<bool> settle = std::make_shared<bool>(false);
    mutable bool busy = false;  // the last frame may still be on its way
    void wait() const { if (busy) sr_drawing_wait(); busy = false; }
    ~SrSurface() override { wait(); }
    double last_time = 0;
    SkColor4f background{};
    bool carries = false;     // draws from the copy of the tree, see sr_surface_carry_on
    Ref<SrLayer> committed;
};
SrSurface *sr_surface_create(double w, double h, double scale) {
    if (!(scale > 0)) return nullptr;
    auto s = make_surface((int)std::lround(w * scale), (int)std::lround(h * scale));
    if (!s) return nullptr;
    auto *r = new SrSurface;
    r->surface = std::move(s);
    r->scale = scale;
    return r;
}
bool sr_surface_set_pixels(SrSurface *s, void *pixels, int64_t stride) {
    if (!s) return false;
    const int w = s->surface->width(), h = s->surface->height();
    auto next = pixels ? surface_on(pixels, w, h, stride) : make_surface(w, h);
    if (!next) return false;
    s->next = std::move(next);
    return true;
}
// `done`: drawn on another thread, which then calls it.
static void draw_frame(SrSurface *s, const SrLayer *root, double time, bool same, bool later, SrDone done, void *user) {
    const uint64_t moved = g_moved_pictures;
    if (s->next) s->surface = std::move(s->next);
    const int width = s->surface->width(), height = s->surface->height();
    auto trace = later ? nullptr : trace_frame(width, height);
    auto frame = later ? Frame::make_recording(width, height) : Frame::make(s->surface, true);
    SkCanvas *c = frame->canvas();
    c->clear(s->background);
    c->save();
    c->scale((float)s->scale, (float)s->scale);
    if (root) Renderer{c, time, frame.get()}.draw(root, nullptr);
    c->restore();
    if (later) {
        // Drawing it a second time is enough, so then nobody asks.
        s->settle = std::make_shared<bool>(false);
        s->busy = true;
        draw_later(s->surface, frame->finish_recording(), true, same ? nullptr : s->settle, done, user);
    } else {
        if (SkPixmap p; s->surface->peekPixels(&p)) sr_pixels_stay(p.addr(), 0);
        frame->flush();
        *s->settle = !same && g_moved_pictures != moved;
    }
    s->last_time = time;
}
static bool render(SrSurface *s, SrLayer *root, double time, SrColor background, bool later, SrDone done, void *user) {
    if (!s) return false;
    s->wait();
    uint64_t version = g_tree_version;
    bool animating = root && tree_animating(root, true);
    const bool same = s->version == version && s->last_root == root && s->background == sk(background) &&
        ((!animating && !s->animating) || s->last_time == time);
    if (same && !*s->settle) return false;
    s->version = version;
    s->last_root = root;
    s->animating = animating;
    s->background = sk(background);
    if (s->carries) {
        std::lock_guard<std::recursive_mutex> hold(committed_lock());
        s->committed = Ref<SrLayer>(root ? commit(root) : nullptr);
        draw_frame(s, s->committed.get(), time, same, later, done, user);
    } else draw_frame(s, root, time, same, later, done, user);
    return true;
}
bool sr_surface_carry_on(SrSurface *s, double time, SrDone done, void *user) {
    if (!s) return false;
    s->carries = true;
    if (!s->committed) return false;
    s->wait();
    std::lock_guard<std::recursive_mutex> hold(committed_lock());
    const bool moving = moves(s->committed.get(), time), same = !moving && !s->animating;
    if (same && !*s->settle) return false;
    s->animating = moving;
    draw_frame(s, s->committed.get(), time, same, true, done, user);
    return true;
}
bool sr_surface_render(SrSurface *s, SrLayer *root, double time, SrColor background) { return render(s, root, time, background, false, nullptr, nullptr); }
bool sr_surface_render_start(SrSurface *s, SrLayer *root, double time, SrColor background, SrDone done, void *user) { return render(s, root, time, background, true, done, user); }
int32_t sr_surface_pixel_width(const SrSurface *s) { return s ? s->surface->width() : 0; }
int32_t sr_surface_pixel_height(const SrSurface *s) { return s ? s->surface->height() : 0; }
const void *sr_surface_pixels(const SrSurface *s, int64_t *stride) {
    SkPixmap p;
    if (!s) return nullptr;
    s->wait();
    if (!s->surface->peekPixels(&p)) return nullptr;
    if (stride) *stride = (int64_t)p.rowBytes();
    return p.addr();
}
SrImage *sr_surface_copy_image(const SrSurface *s) {
    if (!s) return nullptr;
    s->wait();
    return wrap_image(s->surface->makeImageSnapshot(), s->scale);
}
bool sr_surface_write_png(const SrSurface *s, const char *path) {
    if (!s || !path) return false;
    s->wait();
    struct Out { FILE *f; bool ok; } out = {std::fopen(path, "wb"), false};
    if (!out.f) return false;
    encode_image(s->surface->makeImageSnapshot().get(), -1, [](void *u, const void *d, size_t n) {
        auto *o = (Out *)u;
        o->ok = std::fwrite(d, 1, n, o->f) == n;
    }, &out);
    return (std::fclose(out.f) == 0) && out.ok;
}
