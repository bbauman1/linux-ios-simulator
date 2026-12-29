// Liquid Glass, drawn straight into pixels. See glass.cpp.
#pragma once
#include "internal.h"

#include "include/core/SkBitmap.h"

struct GlassShape {
    SkRect rect;       // device pixels
    float radius = 0;  // device pixels
    float low = 0;     // the same for the bottom corners
    bool turned = false;  // a square standing on its corner, inside rect
    bool operator==(const GlassShape &) const = default;
};
struct GlassStyle {
    int kind = 0;      // SR_GLASS_*
    bool dark = false;
    SkColor4f tint{0, 0, 0, 0};
    float scale = 1;   // device pixels per point
    float merge = 0;   // points; shapes closer than about half of this flow together
    bool operator==(const GlassStyle &) const = default;
};

// What is worth keeping between frames: the lens map, which depends only on
// the shapes, and the last picture, which is reused while the backdrop stays the same.
struct GlassCache {
    struct Data;
    std::unique_ptr<Data> data;
    float luminance = -1;  // average brightness behind the glass, 0...1; -1 before the first frame
    GlassCache();
    ~GlassCache();
};

// Draws glass over what `canvas` already holds. The canvas may be clipped; its
// matrix is ignored. Returns false when the pixels cannot be read.
SkColor4f plain_glass(const GlassStyle &, float alpha);  // for when it does
bool draw_glass(SkCanvas *, const std::vector<GlassShape> &, const GlassStyle &, float alpha, GlassCache &);
