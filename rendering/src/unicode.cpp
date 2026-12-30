// Skia's ICU, with iOS's line breaks around quotation marks in Chinese text. Unicode's rules never break next to “ and ”,
// because they can't tell which one opens. Between two wide characters it is clear.
#include "font.h"

#include "modules/skunicode/include/SkUnicode_icu.h"

#include <unicode/uchar.h>
#include <unicode/utf8.h>

namespace {
bool wide(UChar32 c) {
    int w = u_getIntPropertyValue(c, UCHAR_EAST_ASIAN_WIDTH);
    return w == U_EA_WIDE || w == U_EA_FULLWIDTH;
}
bool opens(UChar32 c) { return c == 0x201C || c == 0x2018; }
bool closes(UChar32 c) { return c == 0x201D || c == 0x2019; }

class Unicode final : public SkUnicode {
public:
    explicit Unicode(sk_sp<SkUnicode> u) : u(std::move(u)) {}
    SkString toUpper(const SkString &s) override { return u->toUpper(s); }
    SkString toUpper(const SkString &s, const char *l) override { return u->toUpper(s, l); }
#define SAME(name) bool name(SkUnichar c) override { return u->name(c); }
    SAME(isControl) SAME(isWhitespace) SAME(isSpace) SAME(isTabulation) SAME(isHardBreak) SAME(isDefaultIgnorable) SAME(isEmoji)
    SAME(isEmojiComponent) SAME(isEmojiModifierBase) SAME(isEmojiModifier) SAME(isRegionalIndicator) SAME(isIdeographic)
#undef SAME
    std::unique_ptr<SkBidiIterator> makeBidiIterator(const uint16_t t[], int n, SkBidiIterator::Direction d) override { return u->makeBidiIterator(t, n, d); }
    std::unique_ptr<SkBidiIterator> makeBidiIterator(const char t[], int n, SkBidiIterator::Direction d) override { return u->makeBidiIterator(t, n, d); }
    std::unique_ptr<SkBreakIterator> makeBreakIterator(const char l[], BreakType t) override { return u->makeBreakIterator(l, t); }
    std::unique_ptr<SkBreakIterator> makeBreakIterator(BreakType t) override { return u->makeBreakIterator(t); }
    bool getBidiRegions(const char t[], int n, TextDirection d, std::vector<BidiRegion> *r) override { return u->getBidiRegions(t, n, d, r); }
    bool getWords(const char t[], int n, const char *l, std::vector<Position> *r) override { return u->getWords(t, n, l, r); }
    bool getUtf8Words(const char t[], int n, const char *l, std::vector<Position> *r) override { return u->getUtf8Words(t, n, l, r); }
    bool getSentences(const char t[], int n, const char *l, std::vector<Position> *r) override { return u->getSentences(t, n, l, r); }
    bool computeCodeUnitFlags(char t[], int n, bool tabs, skia_private::TArray<CodeUnitFlags, true> *r) override {
        if (!u->computeCodeUnitFlags(t, n, tabs, r)) return false;
        UChar32 before = 0, c = 0;  // the two characters before `next`
        for (int32_t i = 0, at = 0, next_at = 0; i < n; ) {
            UChar32 next;
            next_at = i;
            U8_NEXT(t, i, n, next);
            if (breaks_at_quote(before, c, next)) {
                auto &flags = (*r)[opens(c) ? at : next_at];
                flags = (CodeUnitFlags)(flags | CodeUnitFlags::kSoftLineBreakBefore);
            }
            before = c, c = next, at = next_at;
        }
        return true;
    }
    bool computeCodeUnitFlags(char16_t t[], int n, bool tabs, skia_private::TArray<CodeUnitFlags, true> *r) override { return u->computeCodeUnitFlags(t, n, tabs, r); }
    void reorderVisual(const BidiLevel l[], int n, int32_t out[]) override { u->reorderVisual(l, n, out); }

private:
    sk_sp<SkUnicode> u;
};
}  // namespace

bool breaks_at_quote(char32_t before, char32_t quote, char32_t after) {
    if ((!opens(quote) && !closes(quote)) || !wide(before) || !wide(after)) return false;
    // Not after an opening bracket, and not before punctuation or a small letter that can't start a line.
    int a = u_getIntPropertyValue(before, UCHAR_LINE_BREAK), b = u_getIntPropertyValue(after, UCHAR_LINE_BREAK);
    if (opens(quote)) return a != U_LB_OPEN_PUNCTUATION;
    return b == U_LB_IDEOGRAPHIC || b == U_LB_OPEN_PUNCTUATION || b == U_LB_H2 || b == U_LB_H3;
}
sk_sp<SkUnicode> unicode() {
    static auto *u = new sk_sp<SkUnicode>(sk_make_sp<Unicode>(SkUnicodes::ICU::Make()));
    return *u;
}
