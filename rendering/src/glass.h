// Liquid Glass, drawn straight into pixels. See glass.cpp.
#pragma once
#include "internal.h"
#include <atomic>

#include "include/core/SkBitmap.h"

struct GlassShape {
    SkRect rect;       // device pixels
    float radius = 0;  // device pixels
    float low = 0;     // the same for the bottom corners
    bool turned = false;  // a square standing on its corner, inside rect
    bool eased = false;   // a capsule whose round ends ease into the long sides, as in the bars of iOS 27
    SkPath outline{};     // any other shape, in device pixels from the corner of `rect`; empty for the ones above
};
// The shape for a popover's arrow, next to that of the popover itself. `at` is where it points along the side.
inline GlassShape glass_arrow(const SkRect &r, int side, SkPoint at, float height, float scale) {
    const float reach = (height + 0.8f) * scale;  // its tip is rounded off
    const float x = side == 4 ? r.fLeft : side == 8 ? r.fRight : at.x(), y = side == 1 ? r.fTop : side == 2 ? r.fBottom : at.y();
    return {SkRect::MakeLTRB(x - reach, y - reach, x + reach, y + reach), 3 * scale, 3 * scale, true};
}
struct GlassStyle {
    int kind = 0;      // SR_GLASS_*
    bool dark = false;
    SkColor4f tint{0, 0, 0, 0};
    float scale = 1;   // device pixels per point
    float merge = 0;   // points; shapes closer than about half of this flow together
    int light = 0;     // SR_GLASS_*_LIGHT
    float blur = 0;    // device pixels, of the finished glass
    bool operator==(const GlassStyle &) const = default;
};

// What is worth keeping between frames: the lens map, which depends only on
// the shapes, and the last picture, which is reused while the backdrop stays the same.
struct GlassCache {
    struct Data;
    std::unique_ptr<Data> data;
    std::atomic<bool> busy = false;  // a frame is drawing with it
    std::atomic<float> luminance = -1;  // average brightness behind the glass, 0...1; -1 before the first frame
    GlassCache();
    ~GlassCache();
};

// Draws glass over what `canvas` already holds. The canvas may be clipped; its
// matrix is ignored. Returns false when the pixels cannot be read.
SkColor4f plain_glass(const GlassStyle &, float alpha);  // for when it does
constexpr float kGlassReach = 60;  // points around a shape that its glass reads or draws in
bool draw_glass(SkCanvas *, const std::vector<GlassShape> &, const GlassStyle &, float alpha, GlassCache &);
