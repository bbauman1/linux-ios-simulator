// Skia turns any clip with rounded corners into a mask, also where the drawing sees only its straight middle, and draws layers
// through a mask one pixel at a time. A page with round corners is drawn in strips (see frame.cpp), most of which see no corner.
// A clip that doesn't cut anything off there is left out. The linker sends Skia's own calls here (--wrap).
#include "include/core/SkClipOp.h"
#include "include/core/SkPath.h"
#include "include/core/SkRRect.h"
#include "src/core/SkRasterClip.h"

#define OP_RECT _ZN12SkRasterClip2opERK6SkRectRK8SkMatrix8SkClipOpb
#define OP_RRECT _ZN12SkRasterClip2opERK7SkRRectRK8SkMatrix8SkClipOpb
#define OP_PATH _ZN12SkRasterClip2opERK6SkPathRK8SkMatrix8SkClipOpb
#define JOIN(a, b) a##b
#define NAME(a, b) JOIN(a, b)

// Whether everything in `seen` lies inside the path: none of its lines and curves comes near, and one point is inside.
static bool holds(const SkPath &path, const SkMatrix &matrix, const SkIRect &seen) {
    if (path.isInverseFillType() || !matrix.isScaleTranslate() || path.countVerbs() > 200) return false;
    const SkRect r = SkRect::Make(seen);
    if (!matrix.mapRect(path.getBounds()).contains(r)) return false;
    auto near = [&](const SkPoint *p, int count) {
        SkPoint q[4];
        matrix.mapPoints({q, (size_t)count}, {p, (size_t)count});
        float left = q[0].fX, top = q[0].fY, right = left, bottom = top;
        for (int i = 1; i < count; i++) {
            left = std::min(left, q[i].fX), right = std::max(right, q[i].fX);
            top = std::min(top, q[i].fY), bottom = std::max(bottom, q[i].fY);
        }
        return left < r.fRight && right > r.fLeft && top < r.fBottom && bottom > r.fTop;
    };
    SkPath::Iter iter(path, true);
    while (auto rec = iter.next()) {
        if (rec->fVerb != SkPathVerb::kMove && rec->fVerb != SkPathVerb::kClose && near(rec->fPoints.data(), (int)rec->fPoints.size())) return false;
    }
    SkMatrix back;
    if (!matrix.invert(&back)) return false;
    const SkPoint middle = back.mapPoint(r.center());
    return path.contains(middle.fX, middle.fY);
}

extern "C" {
bool NAME(__real_, OP_RECT)(SkRasterClip *, const SkRect &, const SkMatrix &, SkClipOp, bool);
bool NAME(__real_, OP_RRECT)(SkRasterClip *, const SkRRect &, const SkMatrix &, SkClipOp, bool);
bool NAME(__real_, OP_PATH)(SkRasterClip *, const SkPath &, const SkMatrix &, SkClipOp, bool);

bool NAME(__wrap_, OP_RECT)(SkRasterClip *clip, const SkRect &rect, const SkMatrix &m, SkClipOp op, bool smooth) {
    if (op == SkClipOp::kIntersect && !clip->isEmpty() && m.isScaleTranslate() && m.mapRect(rect).contains(SkRect::Make(clip->getBounds()))) return true;
    return NAME(__real_, OP_RECT)(clip, rect, m, op, smooth);
}
bool NAME(__wrap_, OP_RRECT)(SkRasterClip *clip, const SkRRect &rect, const SkMatrix &m, SkClipOp op, bool smooth) {
    if (op == SkClipOp::kIntersect && !clip->isEmpty() && holds(SkPath::RRect(rect), m, clip->getBounds())) return true;
    return NAME(__real_, OP_RRECT)(clip, rect, m, op, smooth);
}
bool NAME(__wrap_, OP_PATH)(SkRasterClip *clip, const SkPath &path, const SkMatrix &m, SkClipOp op, bool smooth) {
    if (op == SkClipOp::kIntersect && !clip->isEmpty() && holds(path, m, clip->getBounds())) return true;
    return NAME(__real_, OP_PATH)(clip, path, m, op, smooth);
}
}
