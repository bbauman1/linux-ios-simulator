#pragma once
#include "internal.h"
#include "include/core/SkDrawable.h"

// A picture whose edge is clear, tilted in perspective: `matrix` leads from its pixels to those of the recording, and all of `part` lies in
// front of the eye. Each pixel comes from four. Null if it is of another kind.
sk_sp<SkDrawable> tilted_rows(sk_sp<SkImage>, const SkIRect &part, const SkMatrix &matrix);

// The soft shadow of a shape, worked out once with a quarter of `sigma` as the size of a pixel, and then only turned and scaled. `hidden` is
// what something solid covers afterwards. False if the shape is too large for that.
bool coarse_shadow(SkCanvas *, const SkPath &, float sigma, SkColor4f, const SkRect &hidden);
