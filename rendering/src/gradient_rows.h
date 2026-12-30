#pragma once
#include "internal.h"
#include "include/core/SkDrawable.h"

bool is_row_gradient(const SkPaint &);
// False if it has to be drawn as usual. The canvas's matrix leads to pixels. `screen`: the part of a recording that is seen.
bool draw_gradient_rows(SkCanvas *, const SkRect &, const SkPaint &, const SkIRect &screen);
bool is_rows(const SkDrawable *);
uint64_t rows_key(const SkDrawable *);  // of its colours
