// The font registry. All calls need text_mutex().
#pragma once
#include "internal.h"
#include "modules/skparagraph/include/FontCollection.h"

namespace fonts {
sk_sp<skia::textlayout::FontCollection> collection();
// The family name that makes SkParagraph pick exactly this face.
SkString exact_family(int face);
int emoji_face();  // -1 if there is none
}
