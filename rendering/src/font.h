// The font registry. All calls need text_mutex().
#pragma once
#include "modules/skunicode/include/SkUnicode.h"
#include "internal.h"
#include "modules/skparagraph/include/FontCollection.h"

namespace fonts {
sk_sp<skia::textlayout::FontCollection> collection();
// The family name that makes SkParagraph pick exactly this face.
SkString exact_family(int face);
int emoji_face();  // -1 if there is none
// The font of glyphs that a layout drew with this typeface at `drawn` points, for text whose font has `size` points.
// The same arguments give the same object.
const SrFont *drawn_font(const SkTypeface *t, float drawn, const SrFont &wanted);
uint32_t face_id(int face);  // of its typeface
int text_face(int32_t character, double weight, bool italic);  // that draws it, but not as an emoji; -1 if there is none
}

// ICU, with iOS's line breaks around quotation marks between wide characters (unicode.cpp).
sk_sp<SkUnicode> unicode();
// Before an opening quotation mark, or after a closing one.
bool breaks_at_quote(char32_t before, char32_t quote, char32_t after);
