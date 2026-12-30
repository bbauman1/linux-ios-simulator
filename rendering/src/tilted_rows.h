#pragma once
#include "internal.h"
#include "include/core/SkDrawable.h"

// A picture whose edge is clear, tilted in perspective: `matrix` leads from its pixels to those of the recording, and all of `part` lies in
// front of the eye. Each pixel comes from four. Null if it is of another kind.
sk_sp<SkDrawable> tilted_rows(sk_sp<SkImage>, const SkIRect &part, const SkMatrix &matrix);
