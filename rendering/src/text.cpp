// Text layout. SkParagraph shapes, breaks and orders the text; vertical
// placement is ours, because iOS line metrics and spacing differ from CSS.
#include "font.h"

#include "include/core/SkBlurTypes.h"
#include "include/core/SkColorFilter.h"
#include "include/core/SkPicture.h"
#include "include/core/SkMaskFilter.h"
#include "modules/skparagraph/include/ParagraphBuilder.h"
#include "modules/skparagraph/include/ParagraphPainter.h"
#include "modules/skunicode/include/SkUnicode_icu.h"

#include <unicode/ubidi.h>
#include <unicode/ubrk.h>
#include <unicode/uchar.h>
#include <unicode/utf16.h>

#include <algorithm>

namespace tl = skia::textlayout;
using Lock = std::lock_guard<std::recursive_mutex>;

namespace {
struct Run {
    std::u16string text;
    SrTextAttributes a{};
    Ref<SrFont> font;
    bool attachment = false;
    SrRect box{};
    Ref<SrImage> image;
    Ref<SrPicture> picture;
    SrSize picture_size{};
    bool tinted = false;  // with a.color
};
// A run is cut where characters need different treatment.
enum class Kind { other, digit, emoji };
struct Span { size_t start, end; Kind kind; };
// Apple's emoji are drawn larger than the text around them. This is how much
// larger Noto's must be to take the same width.
constexpr double kEmojiScale = 1.077;
std::vector<Span> spans(const std::u16string &t, bool digits) {
    std::vector<Span> out;
    auto add = [&](size_t a, size_t b, Kind k) {
        if (!out.empty() && out.back().kind == k) out.back().end = b;
        else out.push_back({a, b, k});
    };
    bool plain = std::all_of(t.begin(), t.end(), [](char16_t c) { return c < 0x200D; });
    UErrorCode e = U_ZERO_ERROR;
    UBreakIterator *it = plain ? nullptr : ubrk_open(UBRK_CHARACTER, "en", t.data(), (int32_t)t.size(), &e);
    for (size_t at = 0, end; at < t.size(); at = end) {
        end = at + 1;
        if (it && U_SUCCESS(e)) { int32_t n = ubrk_following(it, (int32_t)at); end = n == UBRK_DONE ? t.size() : (size_t)n; }
        UChar32 c;
        size_t i = at;
        U16_NEXT(t.data(), i, end, c);
        bool emoji = u_hasBinaryProperty(c, UCHAR_EMOJI_PRESENTATION);
        // Text symbols become emoji with a variation selector or skin tone.
        if (!emoji && end > i && u_hasBinaryProperty(c, UCHAR_EMOJI))
            for (size_t k = i; k < end; k++) emoji |= t[k] == 0xFE0F || t[k] == 0x200D || t[k] == 0xD83C;
        if (i < end && t[i] == 0xFE0E) emoji = false;
        add(at, end, emoji ? Kind::emoji : digits && c >= '0' && c <= '9' ? Kind::digit : Kind::other);
    }
    ubrk_close(it);
    return out;
}
std::u16string utf16(const char *s, size_t n) {
    std::u16string r;
    r.reserve(n);
    const char *p = s, *end = s + n;
    while (p < end) {
        unsigned char c = *p++;
        uint32_t u = 0xFFFD;
        int more = c < 0x80 ? 0 : (c >> 5) == 6 ? 1 : (c >> 4) == 14 ? 2 : (c >> 3) == 30 ? 3 : -1;
        if (more == 0) u = c;
        else if (more > 0 && end - p >= more) {
            uint32_t v = c & (0x3F >> more);
            int i = 0;
            for (; i < more && (p[i] & 0xC0) == 0x80; i++) v = v << 6 | (p[i] & 0x3F);
            static const uint32_t least[] = {0, 0x80, 0x800, 0x10000};
            if (i == more && v >= least[more] && v <= 0x10FFFF && (v & 0xFFFFF800) != 0xD800) { u = v; p += more; }
        }
        if (u >= 0x10000) { u -= 0x10000; r += (char16_t)(0xD800 + (u >> 10)); r += (char16_t)(0xDC00 + (u & 0x3FF)); }
        else r += (char16_t)u;
    }
    return r;
}
struct Line {
    int64_t start, end;        // UTF-16, end includes a newline
    double sk_baseline, sk_top, sk_bottom;
    double left, width;
    double top, height, baseline, ascent, descent;
    bool newline;
};
sk_sp<SkUnicode> unicode() {
    static auto *u = new sk_sp<SkUnicode>(SkUnicodes::ICU::Make());
    return *u;
}
}  // namespace

struct SrText : SrObject {
    std::vector<Run> runs;
    int64_t length() const {
        int64_t n = 0;
        for (auto &r : runs) n += r.text.size();
        return n;
    }
};

struct SrTextLayout : SrObject {
    std::vector<Run> runs;  // as laid out, possibly with a middle cut out
    std::u16string text;
    SrParagraphStyle style{};
    std::unique_ptr<tl::Paragraph> para;
    std::vector<Line> lines;
    double width = 0, height = 0, min_width = 0, ideal_width = 0;
    bool truncated = false, rtl = false;
    // Truncation replaces [cut, cut + cut_len) of the original
    // by one ellipsis.
    int64_t cut = 0, cut_len = 0, original_length = 0;

    int64_t to_laid_out(int64_t i) const {
        i = std::clamp<int64_t>(i, 0, original_length);
        return !cut_len || i <= cut ? i : i < cut + cut_len ? cut : i - cut_len + 1;
    }
    int64_t to_original(int64_t i) const { return !cut_len || i <= cut ? i : i - 1 + cut_len; }

    void set_runs(std::vector<Run> r) {
        runs = std::move(r);
        text.clear();
        for (auto &x : runs) text += x.text;
    }
    void build(int max_lines);
    void place(double max_width);
    const Line *line_at_y(double y) const {
        for (auto &l : lines) if (y < l.top + l.height) return &l;
        return lines.empty() ? nullptr : &lines.back();
    }
    const Line *line_of(int64_t i) const {
        for (auto &l : lines) if (i < l.end) return &l;
        return lines.empty() ? nullptr : &lines.back();
    }
    const Line *line_by_sk_y(double y) const {  // of a rect's centre
        for (auto &l : lines) if (y < l.sk_bottom) return &l;
        return lines.empty() ? nullptr : &lines.back();
    }
};

void SrTextLayout::build(int max_lines) {
    tl::ParagraphStyle ps;
    ps.setApplyRoundingHack(false);
    ps.turnHintingOff();
    ps.setFakeMissingFontStyles(false);
    static const tl::TextAlign aligns[] = {tl::TextAlign::kLeft, tl::TextAlign::kCenter, tl::TextAlign::kRight, tl::TextAlign::kJustify, tl::TextAlign::kStart};
    ps.setTextAlign((unsigned)style.align <= SR_ALIGN_NATURAL ? aligns[style.align] : tl::TextAlign::kStart);
    ps.setTextDirection(rtl ? tl::TextDirection::kRtl : tl::TextDirection::kLtr);
    if (max_lines > 0) ps.setMaxLines(max_lines);

    std::vector<tl::TextStyle> styles;
    for (auto &r : runs) {
        tl::TextStyle s;
        s.setFontFamilies({fonts::exact_family(r.font->face)});
        s.setFontStyle(r.font->typeface->fontStyle());
        s.setFontSize((float)(r.font->size * r.font->draw_scale));
        s.setFontHinting(SkFontHinting::kNone);
        s.setSubpixel(true);
        s.setFontEdging(SkFont::Edging::kAntiAlias);
        s.setLetterSpacing((float)(r.a.kern + r.font->tracking));
        s.setBaselineShift((float)-r.a.baseline_offset);
        SkPaint fg;
        fg.setAntiAlias(true);
        fg.setColor4f(sk(r.a.color));
        s.setColor(sk(r.a.color).toSkColor());
        s.setForegroundPaint(fg);
        if (r.a.background.a > 0) { SkPaint bg; bg.setColor4f(sk(r.a.background)); s.setBackgroundPaint(bg); }
        if (r.a.underline || r.a.strikethrough) {
            s.setDecoration((tl::TextDecoration)((r.a.underline ? tl::kUnderline : 0) | (r.a.strikethrough ? tl::kLineThrough : 0)));
            s.setDecorationMode(tl::kGaps);
            int kind = r.a.underline ? r.a.underline : r.a.strikethrough;
            s.setDecorationStyle(kind == SR_LINE_DOUBLE ? tl::kDouble : kind == SR_LINE_DOTTED ? tl::kDotted : kind == SR_LINE_DASHED ? tl::kDashed : tl::kSolid);
            SrColor c = r.a.underline ? r.a.underline_color : r.a.strikethrough_color;
            s.setDecorationColor(sk(c.a > 0 ? c : r.a.color).toSkColor());
        }
        if (r.a.shadow_color.a > 0)
            s.addShadow(tl::TextShadow(sk(r.a.shadow_color).toSkColor(), {(float)r.a.shadow_offset.width, (float)r.a.shadow_offset.height}, r.a.shadow_blur / 2));
        styles.push_back(std::move(s));
    }
    if (!styles.empty()) ps.setTextStyle(styles[0]);
    const int emoji = fonts::emoji_face();
    auto b = tl::ParagraphBuilder::make(ps, fonts::collection(), unicode());
    for (size_t i = 0; i < runs.size(); i++) {
        b->pushStyle(styles[i]);
        if (runs[i].attachment)
            b->addPlaceholder({(float)runs[i].box.size.width, (float)runs[i].box.size.height, tl::PlaceholderAlignment::kBaseline, tl::TextBaseline::kAlphabetic, 0});
        else {
            // Digits have their own spacing. Styles that differ only in spacing
            // are still shaped together, so kerning is not affected.
            auto &t = runs[i].text;
            const SrFont &f = *runs[i].font.get();
            for (auto &x : spans(t, f.equal_digits || f.tracking != f.digit_tracking)) {
                tl::TextStyle s = styles[i];
                if (x.kind == Kind::digit) {
                    s.setLetterSpacing((float)(runs[i].a.kern + f.digit_tracking));
                    if (f.equal_digits) s.addFontFeature(SkString("tnum"), 1);
                } else if (x.kind == Kind::emoji && emoji >= 0) {
                    s.setFontFamilies({fonts::exact_family(emoji), fonts::exact_family(f.face)});
                    s.setFontSize((float)(f.size * kEmojiScale));
                    s.setLetterSpacing((float)runs[i].a.kern);
                }
                b->pushStyle(s);
                b->addText(t.substr(x.start, x.end - x.start));
                b->pop();
            }
        }
        b->pop();
    }
    para = b->Build();
}

// Breaks lines for the width, then stacks them by iOS rules.
void SrTextLayout::place(double max_width) {
    if (std::isfinite(max_width)) {
        para->layout((float)(max_width + 0.01));  // so a measured width fits itself
    } else {
        para->layout(SK_ScalarInfinity);
        // Alignment needs a real width.
        para->layout(std::ceil(para->getMaxIntrinsicWidth()) + 1);
        double longest = 0;
        std::vector<tl::LineMetrics> ms;
        para->getLineMetrics(ms);
        for (auto &m : ms) longest = std::max(longest, m.fWidth);
        if (style.align != SR_ALIGN_LEFT || rtl) para->layout((float)(longest + 0.01));
    }
    lines.clear();
    std::vector<tl::LineMetrics> ms;
    para->getLineMetrics(ms);
    if (ms.empty()) ms.emplace_back();  // empty text still has a line, for the caret
    double y = 0;
    width = 0;
    for (size_t i = 0; i < ms.size(); i++) {
        auto &m = ms[i];
        Line l{};
        l.start = (int64_t)m.fStartIndex;
        l.end = i + 1 < ms.size() ? (int64_t)ms[i + 1].fStartIndex : std::max((int64_t)m.fEndIncludingNewline, (int64_t)m.fEndIndex);
        l.newline = m.fHardBreak && l.end > l.start && l.end <= (int64_t)text.size() && text[l.end - 1] == u'\n';
        l.sk_baseline = m.fBaseline;
        if (!text.empty()) {
            l.sk_top = m.fBaseline - m.fAscent;
            l.sk_bottom = m.fBaseline + m.fDescent;
        }
        l.left = m.fLeft;
        l.width = m.fWidth;
        double asc = 0, desc = 0, lead = 0;
        int64_t at = 0;
        bool any = false;
        auto use = [&](const Run &r) {
            if (r.attachment) {
                asc = std::max(asc, -r.box.origin.y);
                desc = std::max(desc, r.box.origin.y + r.box.size.height);
            } else {
                auto &f = r.font->metrics;
                asc = std::max(asc, f.ascent + r.a.baseline_offset);
                desc = std::max(desc, f.descent - r.a.baseline_offset);
                lead = std::max(lead, f.leading);
            }
            any = true;
        };
        for (auto &r : runs) {
            int64_t end = at + (int64_t)r.text.size();
            if (at < l.end && end > l.start) use(r);
            at = end;
        }
        if (!any && !runs.empty()) use(runs.back());  // the empty line after a final newline
        double h = asc + desc + lead;
        if (style.line_height_multiple > 0) h *= style.line_height_multiple;
        if (style.min_line_height > 0) h = std::max(h, style.min_line_height);
        if (style.max_line_height > 0) h = std::min(h, style.max_line_height);
        l.ascent = asc;
        l.descent = desc;
        l.top = y;
        l.height = h;
        l.baseline = y + h - desc - lead;  // extra height goes above the text
        y += h;
        if (i + 1 < ms.size()) y += style.line_spacing + (l.newline ? style.paragraph_spacing : 0);
        width = std::max(width, l.width);
        lines.push_back(l);
    }
    height = text.empty() ? 0 : y;
    min_width = para->getMinIntrinsicWidth();
    ideal_width = para->getMaxIntrinsicWidth();
}

// ------------------------------------------------------------------ build
SrTextAttributes sr_text_attributes_default(void) {
    SrTextAttributes a{};
    a.color = {0, 0, 0, 1};
    return a;
}
SrText *sr_text_create(void) { return new SrText; }
static Ref<SrFont> default_font() {
    static auto *f = new Ref<SrFont>(Ref<SrFont>::adopt(sr_font_create("system", 17, 400, false)));
    return *f;
}
void sr_text_append(SrText *t, const char *s, size_t n, const SrTextAttributes *a) {
    if (!t || !s || !n) return;
    Run r;
    r.text = utf16(s, n);
    r.a = a ? *a : sr_text_attributes_default();
    r.font = r.a.font ? Ref<SrFont>(r.a.font) : default_font();
    r.a.font = nullptr;
    t->runs.push_back(std::move(r));
}
void sr_text_append_attachment(SrText *t, SrRect box, const SrImage *image) {
    if (!t) return;
    Run r;
    r.text = u"\uFFFC";
    r.a = sr_text_attributes_default();
    r.font = default_font();
    r.attachment = true;
    r.box = box;
    r.image = Ref<SrImage>(image);
    t->runs.push_back(std::move(r));
}
void sr_text_append_picture(SrText *t, SrRect box, const SrPicture *p, SrSize size, const SrColor *tint) {
    if (!t) return;
    sr_text_append_attachment(t, box, nullptr);
    Run &r = t->runs.back();
    if (p && p->picture && size.width > 0 && size.height > 0) r.picture = Ref<SrPicture>(p);
    r.picture_size = size;
    if (tint) { r.tinted = true; r.a.color = *tint; }
}
int64_t sr_text_length(const SrText *t) { return t ? t->length() : 0; }
SrParagraphStyle sr_paragraph_style_default(void) {
    SrParagraphStyle s{};
    s.align = SR_ALIGN_NATURAL;
    return s;
}

// The runs with [cut, cut + len) replaced by an ellipsis styled like its start.
static std::vector<Run> cut_runs(const std::vector<Run> &runs, int64_t cut, int64_t len) {
    std::vector<Run> out;
    int64_t at = 0;
    bool placed = false;
    for (auto &r : runs) {
        int64_t n = (int64_t)r.text.size(), a = std::clamp(cut - at, (int64_t)0, n), b = std::clamp(cut + len - at, (int64_t)0, n);
        if (a == b) { out.push_back(r); at += n; continue; }
        auto piece = [&](std::u16string s) { if (!s.empty()) { Run x = r; x.text = std::move(s); out.push_back(std::move(x)); } };
        if (a > 0) piece(r.text.substr(0, a));
        if (!placed) { Run e = r; e.attachment = false; e.image = {}; e.picture = {}; e.text = u"\u2026"; out.push_back(std::move(e)); placed = true; }
        if (b < n) piece(r.text.substr(b));
        at += n;
    }
    return out;
}
static std::vector<int32_t> grapheme_breaks(const std::u16string &s) {
    std::vector<int32_t> v;
    UErrorCode e = U_ZERO_ERROR;
    UBreakIterator *it = ubrk_open(UBRK_CHARACTER, "en", s.data(), (int32_t)s.size(), &e);
    if (U_SUCCESS(e)) for (int32_t i = ubrk_first(it); i != UBRK_DONE; i = ubrk_next(it)) v.push_back(i);
    ubrk_close(it);
    return v;
}

SrTextLayout *sr_text_layout_create(const SrText *t, const SrParagraphStyle *style) {
    Lock lock(text_mutex());
    auto *l = new SrTextLayout;
    l->style = style ? *style : sr_paragraph_style_default();
    auto &s = l->style;
    if (t) l->set_runs(t->runs);
    l->original_length = (int64_t)l->text.size();
    l->rtl = s.direction == SR_DIRECTION_RTL ||
             (s.direction == SR_DIRECTION_NATURAL && ubidi_getBaseDirection(l->text.data(), (int32_t)l->text.size()) == UBIDI_RTL);
    const double inf = INFINITY;
    double w = s.max_width > 0 ? s.max_width : inf, h = s.max_height > 0 ? s.max_height : inf;
    int max_lines = std::max(0, s.max_lines);
    bool tail = s.line_break == SR_BREAK_TRUNCATE_TAIL, mid = s.line_break == SR_BREAK_TRUNCATE_HEAD || s.line_break == SR_BREAK_TRUNCATE_MIDDLE;
    if (l->runs.empty()) {  // an empty layout still has a caret
        Run r;
        r.font = default_font();
        r.a = sr_text_attributes_default();
        l->runs.push_back(std::move(r));
        l->build(0);
        l->place(w);
        l->width = 0;
        return l;
    }
    if (s.line_break == SR_BREAK_CLIP && max_lines == 1) w = inf;

    l->build(max_lines);
    l->place(w);
    if (std::isfinite(h) && l->height > h + 0.01) {
        int fit = 0;
        for (auto &line : l->lines) if (line.top + line.height <= h + 0.01) fit++;
        fit = std::max(1, fit);
        if (fit < (int)l->lines.size()) {
            max_lines = fit;
            l->build(max_lines);
            l->place(w);
        }
    }
    l->truncated = max_lines > 0 && l->para->didExceedMaxLines();
    const double min_width = l->min_width, ideal_width = l->ideal_width;
    if (l->truncated && tail) {
        // Keep as many characters of the last line as fit with an ellipsis.
        const std::vector<Run> full = l->runs;
        auto breaks = grapheme_breaks(l->text);
        const Line last = l->lines.back();
        auto index = [&](int64_t at) { return (int)(std::lower_bound(breaks.begin(), breaks.end(), at) - breaks.begin()); };
        // SkParagraph wrapped the line by word, so part of the next word may
        // fit too. A line that ends in a newline keeps nothing after it.
        int lo = index(last.start), hi = last.newline ? index(last.end - 1) : index(last.end);
        auto attempt = [&](int keep) {
            l->cut = breaks[keep];
            l->cut_len = l->original_length - l->cut;
            l->set_runs(cut_runs(full, l->cut, l->cut_len));
            l->build(max_lines);
            l->place(w);
            return !l->para->didExceedMaxLines();
        };
        const int end = (int)breaks.size() - 2;  // at least one character goes
        hi = std::min(hi, end);
        for (int step = 4; !last.newline && hi < end && attempt(hi); step *= 2) { lo = hi; hi = std::min(end, hi + step); }
        while (lo < hi) {
            int m = (lo + hi + 1) / 2;
            if (attempt(m)) lo = m; else hi = m - 1;
        }
        attempt(lo);
    }
    if (l->truncated && mid) {
        // Remove as little as possible: from the start, or around the middle
        // of the last line.
        const std::vector<Run> full = l->runs;
        auto breaks = grapheme_breaks(l->text);
        int n = (int)breaks.size() - 1, first = 0;
        while (first < n && breaks[first] < l->lines.back().start) first++;
        int span = n - first, lo = 1, hi = span;
        auto attempt = [&](int removed) {
            int from = s.line_break == SR_BREAK_TRUNCATE_HEAD ? first : first + (span - removed + 1) / 2;
            l->cut = breaks[from];
            l->cut_len = breaks[from + removed] - breaks[from];
            l->set_runs(cut_runs(full, l->cut, l->cut_len));
            l->build(max_lines);
            l->place(w);
            return !l->para->didExceedMaxLines();
        };
        while (lo < hi) {
            int m = (lo + hi) / 2;
            if (attempt(m)) hi = m; else lo = m + 1;
        }
        if (span > 0) attempt(lo);
    }
    l->min_width = min_width;
    l->ideal_width = ideal_width;
    return l;
}

// ---------------------------------------------------------------- queries
SrSize sr_text_layout_size(const SrTextLayout *l) { return l ? SrSize{l->width, l->height} : SrSize{}; }
double sr_text_layout_min_width(const SrTextLayout *l) { return l ? l->min_width : 0; }
double sr_text_layout_ideal_width(const SrTextLayout *l) { return l ? l->ideal_width : 0; }
bool sr_text_layout_is_truncated(const SrTextLayout *l) { return l && l->truncated; }
int32_t sr_text_layout_line_count(const SrTextLayout *l) { return l && l->original_length ? (int32_t)l->lines.size() : 0; }
bool sr_text_layout_line(const SrTextLayout *l, int32_t i, SrTextLine *out) {
    if (!l || !out || i < 0 || i >= (int)l->lines.size()) return false;
    auto &x = l->lines[i];
    int64_t a = l->to_original(x.start), b = i + 1 < (int)l->lines.size() ? l->to_original(x.end) : l->truncated && !l->cut_len ? x.end : l->style.line_break == SR_BREAK_TRUNCATE_TAIL && l->cut_len ? l->cut : l->original_length;
    *out = {{{x.left, x.top}, {x.width, x.height}}, x.baseline, x.ascent, x.descent, {a, b - a}};
    return true;
}
int64_t sr_text_layout_index_at(const SrTextLayout *l, SrPoint p) {
    if (!l || !l->original_length) return 0;
    Lock lock(text_mutex());
    const Line *line = l->line_at_y(p.y);
    if (!line) return 0;
    int64_t i = l->para->getGlyphPositionAtCoordinate((float)p.x, (float)((line->sk_top + line->sk_bottom) / 2)).position;
    // Stay on the tapped line, before its newline.
    i = std::clamp(i, line->start, std::max(line->start, line->end - (line->newline ? 1 : 0)));
    return std::min(l->to_original(i), l->original_length);
}
SrRect sr_text_layout_caret(const SrTextLayout *l, int64_t index) {
    if (!l) return {};
    Lock lock(text_mutex());
    int64_t i = l->to_laid_out(index), n = (int64_t)l->text.size();
    const Line *line = l->line_of(i);
    if (!line) return {};
    double x = l->rtl ? line->left + line->width : line->left;
    auto edge = [&](int64_t a, bool leading) {
        auto boxes = l->para->getRectsForRange((unsigned)a, (unsigned)a + 1, tl::RectHeightStyle::kTight, tl::RectWidthStyle::kTight);
        if (boxes.empty()) return false;
        auto &b = leading ? boxes.front() : boxes.back();
        bool ltr = b.direction == tl::TextDirection::kLtr;
        x = ltr == leading ? b.rect.fLeft : b.rect.fRight;
        return true;
    };
    bool newline_here = i < n && l->text[i] == u'\n';
    if (!(i < n && !newline_here && edge(i, true)) && i > line->start) {
        int64_t prev = i - 1;
        if (prev > line->start && (l->text[prev] & 0xFC00) == 0xDC00) prev--;
        edge(prev, false);
    }
    return {{x, line->baseline - line->ascent}, {0, line->ascent + line->descent}};
}
int32_t sr_text_layout_rects(const SrTextLayout *l, SrRange r, SrRect *out, int32_t cap) {
    if (!l || r.length <= 0 || !l->original_length) return 0;
    Lock lock(text_mutex());
    int64_t a = l->to_laid_out(r.location), b = l->to_laid_out(r.location + r.length);
    if (b <= a) return 0;
    auto boxes = l->para->getRectsForRange((unsigned)a, (unsigned)b, tl::RectHeightStyle::kTight, tl::RectWidthStyle::kTight);
    int32_t n = 0;
    for (auto &box : boxes) {
        const Line *line = l->line_by_sk_y(box.rect.centerY());
        SrRect q = {{box.rect.fLeft, line->top}, {box.rect.width(), line->height}};
        // One attachment reports its own box.
        if (r.length == 1) {
            int64_t at = 0;
            for (auto &run : l->runs) {
                if (run.attachment && at == a) { q.origin.y = line->baseline + run.box.origin.y; q.size.height = run.box.size.height; }
                at += (int64_t)run.text.size();
            }
        }
        if (out && n < cap) out[n] = q;
        n++;
    }
    return n;
}
SrRange sr_text_layout_word_at(const SrTextLayout *l, int64_t index) {
    if (!l || !l->original_length) return {};
    Lock lock(text_mutex());
    int64_t i = std::min(l->to_laid_out(index), (int64_t)l->text.size() - 1);
    auto w = l->para->getWordBoundary((unsigned)i);
    int64_t a = l->to_original((int64_t)w.start), b = l->to_original((int64_t)w.end);
    return {a, b - a};
}

// ---------------------------------------------------------------- drawing
namespace {
// Moves what SkParagraph paints from its own line positions to ours.
class Painter : public tl::ParagraphPainter {
public:
    Painter(SkCanvas *c, const SrTextLayout *l, float alpha) : c_(c), l_(l), alpha_(alpha) {}
    void drawTextBlob(const sk_sp<SkTextBlob> &b, float x, float y, const SkPaintOrID &p) override {
        c_->drawTextBlob(b, x, baseline(y), faded(std::get<SkPaint>(p)));
    }
    void drawTextShadow(const sk_sp<SkTextBlob> &b, float x, float y, SkColor color, float sigma) override {
        SkPaint p;
        p.setAntiAlias(true);
        p.setColor(color);
        if (sigma > 0) p.setMaskFilter(SkMaskFilter::MakeBlur(kNormal_SkBlurStyle, sigma, false));
        c_->drawTextBlob(b, x, baseline(y), faded(p));
    }
    void drawRect(const SkRect &r, const SkPaintOrID &p) override {  // run backgrounds
        const Line *l = l_->line_by_sk_y(r.centerY());
        c_->drawRect({r.fLeft, (float)l->top, r.fRight, (float)(l->top + l->height)}, faded(std::get<SkPaint>(p)));
    }
    void drawFilledRect(const SkRect &r, const DecorationStyle &d) override {
        SkPaint p = d.skPaint();
        p.setStroke(false);
        c_->drawRect(r.makeOffset(0, shift(r.centerY())), faded(p));
    }
    void drawPath(const SkPath &path, const DecorationStyle &d) override {
        float dy = shift(path.getBounds().centerY());
        c_->save();
        c_->translate(0, dy);
        c_->drawPath(path, faded(d.skPaint()));
        c_->restore();
    }
    void drawLine(float x0, float y0, float x1, float y1, const DecorationStyle &d) override {
        float dy = shift(y0);
        c_->drawLine(x0, y0 + dy, x1, y1 + dy, faded(d.skPaint()));
    }
    void clipRect(const SkRect &r) override { c_->clipRect({r.fLeft, -1e6f, r.fRight, 1e6f}); }
    void translate(float dx, float dy) override { c_->translate(dx, dy); }
    void save() override { c_->save(); }
    void restore() override { c_->restore(); }
private:
    // SkParagraph floors the baseline (raised or lowered by the run's offset) to
    // a whole point. Finds which line and offset gave `y`, and undoes that.
    float baseline(float y) const {
        double best = 1e18, to = y;
        for (auto &l : l_->lines) for (auto &r : l_->runs) {
            double dist = std::fabs(std::floor(l.sk_baseline - r.a.baseline_offset) - y);
            if (dist < best) { best = dist; to = l.baseline - r.a.baseline_offset; }
        }
        return (float)to;
    }
    // Offset of the line whose baseline is nearest.
    float shift(float y) const {
        double best = 1e18, d = 0;
        for (auto &l : l_->lines) {
            double dist = std::fabs(l.sk_baseline - y);
            if (dist < best) { best = dist; d = l.baseline - l.sk_baseline; }
        }
        return (float)d;
    }
    SkPaint faded(SkPaint p) const { p.setAlphaf(p.getAlphaf() * alpha_); return p; }
    SkCanvas *c_;
    const SrTextLayout *l_;
    float alpha_;
};
}  // namespace

void draw_text(SkCanvas *c, const SrTextLayout *l, SkPoint origin, float alpha) {
    if (!l || !l->original_length) return;
    Lock lock(text_mutex());
    c->save();
    c->translate(origin.x(), origin.y());
    Painter painter(c, l, alpha);
    l->para->paint(&painter, 0, 0);
    int64_t at = 0;
    for (auto &r : l->runs) {
        if (r.attachment && (r.image || r.picture)) {
            auto boxes = l->para->getRectsForRange((unsigned)at, (unsigned)at + 1, tl::RectHeightStyle::kTight, tl::RectWidthStyle::kTight);
            if (!boxes.empty()) {
                const Line *line = l->line_of(at);
                SkRect d = SkRect::MakeXYWH(boxes[0].rect.fLeft, (float)(line->baseline + r.box.origin.y), (float)r.box.size.width, (float)r.box.size.height);
                SkPaint p;
                p.setAlphaf(alpha);
                if (r.image) c->drawImageRect(r.image->image, d, sampling(SR_FILTER_LINEAR), &p);
                else {
                    if (r.tinted) p.setColorFilter(SkColorFilters::Blend(sk(r.a.color), nullptr, SkBlendMode::kSrcIn));
                    c->save();
                    c->clipRect(d, true);
                    c->translate(d.x(), d.y());
                    c->scale((float)(r.box.size.width / r.picture_size.width), (float)(r.box.size.height / r.picture_size.height));
                    c->drawPicture(r.picture->picture, nullptr, &p);
                    c->restore();
                }
            }
        }
        at += (int64_t)r.text.size();
    }
    c->restore();
}
