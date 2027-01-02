// Object lifetime and paths.
#include "internal.h"

#include "include/core/SkPathUtils.h"
#include "include/core/SkRRect.h"
#include "include/effects/SkDashPathEffect.h"
#include "include/effects/SkTrimPathEffect.h"
#include "include/pathops/SkPathOps.h"

#include <algorithm>

int32_t sr_version(void) { return SR_VERSION; }
void *sr_retain(void *o) { return retained(static_cast<SrObject *>(o)); }
void sr_release(void *o) { released(static_cast<SrObject *>(o)); }

namespace {
constexpr double kPi = 3.14159265358979323846;
float deg(double r) { return (float)(r * 180 / kPi); }

SrPath *wrap(const SkPath &p) {
    auto *r = new SrPath;
    r->b = SkPathBuilder(p);
    return r;
}

// A corner as offsets from the rect's corner, in units of the radius, going
// from the horizontal edge to the vertical one: cubic, line, cubic, cubic.
struct Corner { SkPoint p[11]; };
// Fitted to the radius 30 square in Apple's screenshots of test-apps/02-canvas
// (0.03 px RMS error at 3x, the same on iOS 18.0 and 27.2, UIKit and SwiftUI).
const Corner kContinuous = {{{1.52866f, 0},
    {1.036f, 0.0069f}, {0.849f, 0.0097f}, {0.648f, 0.0727f},
    {0.648f, 0.0727f},
    {0.3812f, 0.1571f}, {0.1571f, 0.3812f}, {0.0727f, 0.648f},
    {0.0097f, 0.849f}, {0.0069f, 1.036f}, {0, 1.52866f}}};
// Fitted to the antialiased edge of the square in test-apps/01-hello-uikit
// (radius 24 at 3x, 0.02 px RMS error). It predicts the button's corners
// (radius 12) in the same screenshot to 0.03 px.
const Corner kUIKit = {{{1.4839f, 0},
    {1.0868f, 0.0094f}, {0.8297f, 0.0013f}, {0.5998f, 0.0898f},
    {0.5998f, 0.0898f},
    {0.3792f, 0.1719f}, {0.1719f, 0.3792f}, {0.0898f, 0.5998f},
    {0.0013f, 0.8297f}, {0.0094f, 1.0868f}, {0, 1.4839f}}};

// The same segments fitted to a quarter circle, for blending when a side is
// too short for the continuous shape.
Corner circular_corner() {
    auto at = [](double a) { return SkPoint{(float)(1 - std::sin(a)), (float)(1 - std::cos(a))}; };
    auto arc = [&](double a, double b, SkPoint *out) {
        double k = 4.0 / 3 * std::tan((b - a) / 4);
        SkPoint p = at(a), q = at(b);
        out[0] = {(float)(p.x() - k * std::cos(a)), (float)(p.y() + k * std::sin(a))};
        out[1] = {(float)(q.x() + k * std::cos(b)), (float)(q.y() - k * std::sin(b))};
        out[2] = q;
    };
    Corner c;
    double a1 = std::atan2(0.33006573, 0.934504), a2 = std::atan2(0.36850601, 0.925089);
    c.p[0] = at(0);
    arc(0, a1, c.p + 1);
    c.p[4] = at(a2);
    arc(a2, kPi / 2 - a1, c.p + 5);
    arc(kPi / 2 - a1, kPi / 2, c.p + 8);
    return c;
}
}  // namespace

SkPath for_filling(const SkPath &p) {
    if (!(p.getSegmentMasks() & (SkPath::kConic_SegmentMask | SkPath::kCubic_SegmentMask))) return p;
    SkPathBuilder b(p.getFillType());
    b.incReserve(p.countPoints() * 4, p.countVerbs() * 4, 0);
    auto cubic = [&](SkPoint p0, SkPoint p1, SkPoint p2, SkPoint p3) {
        for (int left = 4; left > 1; left--) {  // cut off the first 1/left of what remains
            const float t = 1.0f / left;
            auto mix = [t](SkPoint u, SkPoint v) { return u + (v - u) * t; };
            SkPoint a = mix(p0, p1), m = mix(p1, p2), c = mix(p2, p3), am = mix(a, m), mc = mix(m, c), mid = mix(am, mc);
            b.cubicTo(a, am, mid);
            p0 = mid; p1 = mc; p2 = c;
        }
        b.cubicTo(p1, p2, p3);
    };
    SkPath::RawIter it(p);  // the plain one adds a line back to the start before each close
    while (auto r = it.next()) {
        auto q = r->fPoints;
        switch (r->fVerb) {
            case SkPathVerb::kMove: b.moveTo(q[0]); break;
            case SkPathVerb::kLine: b.lineTo(q[1]); break;
            case SkPathVerb::kQuad: b.quadTo(q[1], q[2]); break;
            case SkPathVerb::kCubic: cubic(q[0], q[1], q[2], q[3]); break;
            case SkPathVerb::kClose: b.close(); break;
            case SkPathVerb::kConic: {
                const float w = r->conicWeight(), k = 4 * w / (3 * (1 + w));
                cubic(q[0], q[0] + (q[1] - q[0]) * k, q[2] + (q[1] - q[2]) * k, q[2]);
            }
        }
    }
    return b.detach();
}

// UIBezierPath's rounded rect, point for point as test-apps/path-probe recorded it on iOS 18.0. It starts after the top
// left corner, isn't closed, and jumps to half circles as soon as the short side has no space for the easing.
static void add_bezier_path_rect(SkPathBuilder &b, const SkRect &r, double radius, uint32_t mask) {
    const float half = std::min(r.width(), r.height()) / 2, given = std::min((float)radius, half), full = 1.528665f;
    const bool short_x = r.width() / 2 < full * given, short_y = r.height() / 2 < full * given;
    const float R = short_x || short_y ? half : given;
    // Offsets from the corner in units of the radius, from the edge the corner starts on.
    static const SkPoint usual[] = {{1.088493f, 0}, {0.868407f, 0}, {0.631494f, 0.074911f}, {0.372824f, 0.16906f}, {0.16906f, 0.372824f},
                                    {0.074911f, 0.631494f}, {0, 0.868407f}, {0, 1.088493f}, {0, full}};
    static const SkPoint from_long[] = {{1.069742f, 0}, {0.849656f, 0}, {0.612744f, 0.074912f}, {0.244858f, 0.20881f}, {0, 0.558504f}, {0, 0.95f}, {0, 1}, {0, 1}, {0, 1}};
    static const SkPoint to_long[] = {{1, 0}, {1, 0}, {1, 0}, {0.558504f, 0}, {0.20881f, 0.244858f}, {0.074912f, 0.612744f}, {0, 0.849656f}, {0, 1.069742f}, {0, 1.509914f}};
    const float w = 0.5522847f;
    static const SkPoint circle[] = {{1, 0}, {1, 0}, {1, 0}, {1 - w, 0}, {0, 1 - w}, {0, 1}, {0, 1}, {0, 1}, {0, 1}};
    auto corner = [&](SkPoint at, SkVector in, SkVector out, uint32_t bit) {  // `in` points back along the edge before, `out` along the next
        if (!(mask & bit)) { b.lineTo(at); return; }
        const bool from_x = in.y() == 0, both = short_x && short_y, starts_long = from_x ? short_y : short_x;
        const SkPoint *t = both ? circle : !short_x && !short_y ? usual : starts_long ? from_long : to_long;
        auto pt = [&](SkPoint o) { return at + in * (o.x() * R) + out * (o.y() * R); };
        b.lineTo(both ? pt({1, 0}) : t == to_long ? pt({1, 0}) : at + in * (full * given));
        b.cubicTo(pt(t[0]), pt(t[1]), pt(t[2]));
        b.lineTo(pt(t == to_long ? SkPoint{0.95f, 0} : t[2]));
        b.cubicTo(pt(t[3]), pt(t[4]), pt(t[5])).cubicTo(pt(t[6]), pt(t[7]), pt(t[8]));
    };
    const SkPoint start = {r.fLeft + (!(mask & SR_CORNER_TOP_LEFT) ? 0 : short_x ? R : full * given), r.fTop};
    b.moveTo(start);
    corner({r.fRight, r.fTop}, {-1, 0}, {0, 1}, SR_CORNER_TOP_RIGHT);
    corner({r.fRight, r.fBottom}, {0, -1}, {-1, 0}, SR_CORNER_BOTTOM_RIGHT);
    corner({r.fLeft, r.fBottom}, {1, 0}, {0, -1}, SR_CORNER_BOTTOM_LEFT);
    corner({r.fLeft, r.fTop}, {0, 1}, {1, 0}, SR_CORNER_TOP_LEFT);
    b.lineTo(start);
}

void add_corner_rect(SkPathBuilder &b, const SkRect &r, double radius, uint32_t mask, int curve) {
    double half = std::min(r.width(), r.height()) / 2;
    radius = std::min(radius, half);
    mask &= SR_CORNER_ALL;
    if (!(radius > 0) || !mask) { b.addRect(r); return; }
    if (curve == SR_CORNER_BEZIER_PATH) { add_bezier_path_rect(b, r, radius, mask); return; }
    // How far each edge can ease into the curve. 1: a full semicircle, no space.
    const double along_x = r.width() / 2 / radius, along_y = r.height() / 2 / radius;
    if ((curve != SR_CORNER_CONTINUOUS && curve != SR_CORNER_UIKIT) || std::max(along_x, along_y) <= 1.0001) {
        SkVector rad = {(float)radius, (float)radius}, none = {0, 0};
        SkVector radii[4] = {mask & SR_CORNER_TOP_LEFT ? rad : none, mask & SR_CORNER_TOP_RIGHT ? rad : none,
                             mask & SR_CORNER_BOTTOM_RIGHT ? rad : none, mask & SR_CORNER_BOTTOM_LEFT ? rad : none};
        SkRRect rr;
        rr.setRectRadii(r, radii);
        b.addRRect(rr);
        return;
    }
    static const Corner circle = circular_corner();
    const Corner &smooth = curve == SR_CORNER_UIKIT ? kUIKit : kContinuous;
    auto ease = [&](double room) { return (float)std::clamp((room - 1) / (smooth.p[0].x() - 1), 0.0, 1.0); };
    const float ux = ease(along_x), uy = ease(along_y);
    SkPoint c[11];
    for (int i = 0; i < 11; i++) {
        const float u = i < 6 ? ux : uy;  // the first half belongs to the horizontal edge
        c[i] = (circle.p[i] * (1 - u) + smooth.p[i] * u) * (float)radius;
    }

    // Clockwise from the top right. Each corner is the table, mirrored.
    auto corner = [&](SkPoint at, float sx, float sy, bool from_horizontal, bool on, bool first) {
        auto pt = [&](int i) { return SkPoint{at.x() + sx * c[i].x(), at.y() + sy * c[i].y()}; };
        SkPoint start = !on ? at : pt(from_horizontal ? 0 : 10);
        if (first) b.moveTo(start); else b.lineTo(start);
        if (!on) return;
        if (from_horizontal) {
            b.cubicTo(pt(1), pt(2), pt(3)).lineTo(pt(4)).cubicTo(pt(5), pt(6), pt(7)).cubicTo(pt(8), pt(9), pt(10));
        } else {
            b.cubicTo(pt(9), pt(8), pt(7)).cubicTo(pt(6), pt(5), pt(4)).lineTo(pt(3)).cubicTo(pt(2), pt(1), pt(0));
        }
    };
    corner({r.fRight, r.fTop}, -1, 1, true, mask & SR_CORNER_TOP_RIGHT, true);
    corner({r.fRight, r.fBottom}, -1, -1, false, mask & SR_CORNER_BOTTOM_RIGHT, false);
    corner({r.fLeft, r.fBottom}, 1, -1, true, mask & SR_CORNER_BOTTOM_LEFT, false);
    corner({r.fLeft, r.fTop}, 1, 1, false, mask & SR_CORNER_TOP_LEFT, false);
    b.close();
}

void configure_stroke(SkPaint &p, double width, int cap, int join, double miter) {
    p.setStyle(SkPaint::kStroke_Style);
    p.setStrokeWidth((float)width);
    p.setStrokeCap(cap == SR_CAP_ROUND ? SkPaint::kRound_Cap : cap == SR_CAP_SQUARE ? SkPaint::kSquare_Cap : SkPaint::kButt_Cap);
    p.setStrokeJoin(join == SR_JOIN_ROUND ? SkPaint::kRound_Join : join == SR_JOIN_BEVEL ? SkPaint::kBevel_Join : SkPaint::kMiter_Join);
    p.setStrokeMiter((float)miter);
}

sk_sp<SkPathEffect> dash_effect(const double *lengths, int count, double phase) {
    if (!lengths || count <= 0) return nullptr;
    std::vector<float> v;
    double sum = 0;
    // Core Graphics repeats an odd pattern; Skia needs an even count.
    for (int pass = 0; pass < (count % 2 ? 2 : 1); pass++)
        for (int i = 0; i < count; i++) { v.push_back((float)std::max(0.0, lengths[i])); sum += v.back(); }
    return sum > 0 ? SkDashPathEffect::Make(v, (float)phase) : nullptr;
}

SrPath *sr_path_create(void) { return new SrPath; }
SrPath *sr_path_copy(const SrPath *p) {
    auto *r = new SrPath;
    if (p) r->b = p->b;
    return r;
}
SrPath *sr_path_copy_transformed(const SrPath *p, SrAffine t) {
    auto *r = sr_path_copy(p);
    r->b.transform(sk(t));
    return r;
}
void sr_path_move(SrPath *p, double x, double y) { if (p) p->b.moveTo((float)x, (float)y); }
void sr_path_line(SrPath *p, double x, double y) { if (p) p->b.lineTo((float)x, (float)y); }
void sr_path_quad(SrPath *p, double cx, double cy, double x, double y) {
    if (p) p->b.quadTo((float)cx, (float)cy, (float)x, (float)y);
}
void sr_path_cubic(SrPath *p, double ax, double ay, double bx, double by, double x, double y) {
    if (p) p->b.cubicTo((float)ax, (float)ay, (float)bx, (float)by, (float)x, (float)y);
}
void sr_path_close(SrPath *p) { if (p) p->b.close(); }
void sr_path_add_rect(SrPath *p, SrRect r) { if (p) p->b.addRect(sk(r)); }
void sr_path_add_ellipse(SrPath *p, SrRect r) { if (p) p->b.addOval(sk(r)); }
void sr_path_add_rounded_rect(SrPath *p, SrRect r, double rx, double ry) {
    if (!p) return;
    // From the middle of the right side, as Core Graphics does. The lines stay when they have no length. Dashes and trimming show it.
    const SkRect k = sk(r).makeSorted();
    const float x = std::clamp((float)rx, 0.f, k.width() / 2), y = std::clamp((float)ry, 0.f, k.height() / 2), w = SK_ScalarRoot2Over2;
    if (!(x > 0) || !(y > 0)) { p->b.addRect(k); return; }
    p->b.moveTo(k.fRight, k.centerY());
    p->b.lineTo(k.fRight, k.fBottom - y).conicTo({k.fRight, k.fBottom}, {k.fRight - x, k.fBottom}, w);
    p->b.lineTo(k.fLeft + x, k.fBottom).conicTo({k.fLeft, k.fBottom}, {k.fLeft, k.fBottom - y}, w);
    p->b.lineTo(k.fLeft, k.fTop + y).conicTo({k.fLeft, k.fTop}, {k.fLeft + x, k.fTop}, w);
    p->b.lineTo(k.fRight - x, k.fTop).conicTo({k.fRight, k.fTop}, {k.fRight, k.fTop + y}, w);
    p->b.close();
}
void sr_path_add_corner_rect(SrPath *p, SrRect r, double radius, uint32_t mask, SrCornerCurve curve) {
    if (p) add_corner_rect(p->b, sk(r), radius, mask, curve);
}
void sr_path_add_arc(SrPath *p, SrPoint c, double radius, double start, double end, bool clockwise) {
    if (!p || !(radius >= 0) || !std::isfinite(start) || !std::isfinite(end)) return;
    const double full = 2 * kPi;
    double sweep = end - start;
    if (clockwise) { if (sweep < 0) sweep = std::fmod(sweep, full) + full; sweep = std::min(sweep, full); }
    else { if (sweep > 0) sweep = std::fmod(sweep, full) - full; sweep = std::max(sweep, -full); }
    SkRect oval = SkRect::MakeLTRB((float)(c.x - radius), (float)(c.y - radius), (float)(c.x + radius), (float)(c.y + radius));
    // Halves, because Skia treats a 360 degree sweep as nothing.
    p->b.arcTo(oval, deg(start), deg(sweep / 2), p->b.isEmpty());
    p->b.arcTo(oval, deg(start + sweep / 2), deg(sweep / 2), false);
}
void sr_path_add_arc_to(SrPath *p, SrPoint a, SrPoint b, double radius) { if (p) p->b.arcTo(sk(a), sk(b), (float)radius); }
void sr_path_add_path(SrPath *p, const SrPath *o, SrAffine t) { if (p && o) p->b.addPath(o->path(), sk(t)); }
bool sr_path_is_empty(const SrPath *p) { return !p || p->b.isEmpty(); }
bool sr_path_equal(const SrPath *a, const SrPath *b) { return a == b || (a && b && a->b == b->b); }
bool sr_path_current_point(const SrPath *p, SrPoint *out) {
    auto last = p ? p->b.getLastPt() : std::nullopt;
    if (!last) return false;
    if (out) *out = {last->x(), last->y()};
    return true;
}
SrRect sr_path_bounds(const SrPath *p) { return p ? sr(p->path().computeTightBounds()) : SrRect{}; }
SrRect sr_path_control_bounds(const SrPath *p) { return p ? sr(p->path().getBounds()) : SrRect{}; }
bool sr_path_contains(const SrPath *p, SrPoint pt, bool even_odd) {
    return p && p->path(even_odd).contains((float)pt.x, (float)pt.y);
}
SrPath *sr_path_copy_stroked(const SrPath *p, double width, SrLineCap cap, SrLineJoin join, double miter) {
    if (!p) return new SrPath;
    SkPaint paint;
    configure_stroke(paint, width, cap, join, miter);
    return wrap(skpathutils::FillPathWithPaint(p->drawn(), paint));
}
static SrPath *with_effect(const SrPath *p, sk_sp<SkPathEffect> effect) {
    if (!p || !effect) return sr_path_copy(p);
    // A hairline stroke leaves the outline alone, so only the effect applies.
    SkPaint paint;
    paint.setStyle(SkPaint::kStroke_Style);
    paint.setPathEffect(std::move(effect));
    return wrap(skpathutils::FillPathWithPaint(p->path(), paint));
}
SrPath *sr_path_copy_dashed(const SrPath *p, double phase, const double *lengths, int32_t n) {
    return with_effect(p, dash_effect(lengths, n, phase));
}
SrPath *sr_path_copy_trimmed(const SrPath *p, double a, double b) {
    a = std::clamp(a, 0.0, 1.0);
    b = std::clamp(b, 0.0, 1.0);
    if (a >= b) return new SrPath;
    if (a == 0 && b == 1) return sr_path_copy(p);
    return with_effect(p, SkTrimPathEffect::Make((float)a, (float)b));
}
SrPath *sr_path_copy_op(const SrPath *a, const SrPath *b, SrPathOp op) { return sr_path_copy_op_rule(a, b, op, false); }
SrPath *sr_path_copy_op_rule(const SrPath *a, const SrPath *b, SrPathOp op, bool even_odd) {
    static const SkPathOp ops[] = {kUnion_SkPathOp, kIntersect_SkPathOp, kDifference_SkPathOp, kXOR_SkPathOp};
    if ((unsigned)op > SR_OP_XOR) return new SrPath;
    SkPath p = a ? a->path(even_odd) : SkPath(), q = b ? b->path(even_odd) : SkPath();
    // Skia takes points as the same that are closer than a fixed distance, so a shape in a unit square would fall apart.
    SkRect box = p.getBounds();
    box.join(q.getBounds());
    const float size = std::max(box.width(), box.height()), k = size > 0 && size < 512 ? std::exp2(std::ceil(std::log2(512 / size))) : 1;
    if (k != 1) p = p.makeTransform(SkMatrix::Scale(k, k)), q = q.makeTransform(SkMatrix::Scale(k, k));
    auto r = Op(p, q, ops[op]);
    if (!r) return new SrPath;
    auto w = AsWinding(*r);  // results use even-odd; callers fill with winding
    return wrap((w ? *w : *r).makeTransform(SkMatrix::Scale(1 / k, 1 / k)));
}
void sr_path_visit(const SrPath *p, SrPathVisitor visit, void *user) {
    if (!p || !visit) return;
    SkPath path = p->path();
    SkPath::RawIter it(path);
    while (auto rec = it.next()) {
        SrPoint pts[3];
        auto put = [&](int i, SkPoint q) { pts[i] = {q.x(), q.y()}; };
        auto s = rec->fPoints;
        switch (rec->fVerb) {
            case SkPathVerb::kMove: put(0, s[0]); visit(user, SR_PATH_MOVE, pts); break;
            case SkPathVerb::kLine: put(0, s[1]); visit(user, SR_PATH_LINE, pts); break;
            case SkPathVerb::kQuad: put(0, s[1]); put(1, s[2]); visit(user, SR_PATH_QUAD, pts); break;
            case SkPathVerb::kConic: {
                // Core Graphics has no conics (circular arcs) and uses cubics, one for up to a quarter turn.
                const float w = rec->conicWeight(), k = 4 * w / (3 * (1 + w));
                put(0, s[0] + (s[1] - s[0]) * k); put(1, s[2] + (s[1] - s[2]) * k); put(2, s[2]);
                visit(user, SR_PATH_CUBIC, pts);
                break;
            }
            case SkPathVerb::kCubic:
                for (int i = 0; i < 3; i++) put(i, s[i + 1]);
                visit(user, SR_PATH_CUBIC, pts);
                break;
            case SkPathVerb::kClose: visit(user, SR_PATH_CLOSE, pts); break;
        }
    }
}
