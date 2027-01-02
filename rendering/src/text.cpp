// Text layout. SkParagraph shapes, breaks and orders the text; vertical
// placement is ours, because iOS line metrics and spacing differ from CSS.
#include "font.h"
#include "hyphen.h"

#include "include/core/SkBlurTypes.h"
#include "include/core/SkColorFilter.h"
#include "include/core/SkPicture.h"
#include "include/core/SkMaskFilter.h"
#include "include/effects/SkDashPathEffect.h"
#include "modules/skparagraph/include/ParagraphBuilder.h"
#include "modules/skparagraph/include/ParagraphPainter.h"

#include <unicode/ubidi.h>
#include <unicode/ubrk.h>
#include <unicode/uchar.h>
#include <unicode/uscript.h>
#include <unicode/utf16.h>

#include <algorithm>
#include <map>
#include <string>
#include <unordered_map>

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
enum class Kind { other, digit, emoji, tab, foreign, symbol, pair };  // pair: a t before another t
struct Span { size_t start, end; Kind kind; UScriptCode script; };
// The fonts that stand in for Apple's in other scripts differ in size, spacing
// and height above the line. These bring them close, at the four sizes that
// test-apps/text-probe measures. Fitted by scripts/fit-scripts.py.
struct ScriptFit { UScriptCode script; int weight; double scale[2], shift[2], spacing[4]; };  // text and display cut; ems, positive is down
const double kScriptSizes[] = {13, 17, 22, 34};
const ScriptFit kScripts[] = {
#include "system_scripts.inc"
};
UScriptCode script_of(UChar32 c) {
    UErrorCode e = U_ZERO_ERROR;
    UScriptCode s = uscript_getScript(c, &e);
    if (U_FAILURE(e)) return USCRIPT_COMMON;
    if (s == USCRIPT_KATAKANA) return USCRIPT_HIRAGANA;
    if (s == USCRIPT_BOPOMOFO || (s <= USCRIPT_INHERITED && c >= 0x3000 && c < 0xFFF0)) return USCRIPT_HAN;
    return s;
}
bool script_fit(UScriptCode script, double size, double weight, double *scale, double *shift, double *spacing) {
    const ScriptFit *a = nullptr, *b = nullptr;
    for (auto &f : kScripts) if (f.script == script) { if (!a) a = &f; b = &f; }
    if (!a) return false;
    const double w = a == b ? 0 : std::clamp((weight - a->weight) / (b->weight - a->weight), 0.0, 1.0);
    const int cut = size >= 20, i = cut ? 2 : 0;
    const double u = std::clamp((size - kScriptSizes[i]) / (kScriptSizes[i + 1] - kScriptSizes[i]), 0.0, 1.0);
    auto mix = [&](double x, double y) { return x + (y - x) * w; };
    *scale = mix(a->scale[cut], b->scale[cut]);
    *shift = mix(a->shift[cut], b->shift[cut]) * size;
    *spacing = (mix(a->spacing[i], b->spacing[i]) * (1 - u) + mix(a->spacing[i + 1], b->spacing[i + 1]) * u) * size;
    return true;
}
// Apple's emoji are wider than the text size, by an amount that depends on it.
// These are iOS's widths, in points. Noto's are 1.245 em wide.
double emoji_font_size(double size) {
    static const double t[][2] = {{12, 17}, {13, 19}, {15, 21}, {17, 23}, {20, 25}, {22, 26}, {28, 32}, {34, 38}};
    const int n = (int)std::size(t);
    double w = size + 4;
    if (size <= t[0][0]) w = size * t[0][1] / t[0][0];
    else for (int i = 1; i < n; i++) if (size <= t[i][0]) {
        w = t[i - 1][1] + (t[i][1] - t[i - 1][1]) * (size - t[i - 1][0]) / (t[i][0] - t[i - 1][0]);
        break;
    }
    return w / 1.245;
}
// With `face`, letters it doesn't have are set apart, as `foreign`.
std::vector<Span> spans(const std::u16string &t, bool digits, const SkTypeface *face) {
    std::vector<Span> out;
    auto add = [&](size_t a, size_t b, Kind k, UScriptCode script) {
        if (!out.empty() && out.back().kind == k && out.back().script == script && k != Kind::tab && k != Kind::symbol) out.back().end = b;
        else out.push_back({a, b, k, script});
    };
    bool plain = std::all_of(t.begin(), t.end(), [](char16_t c) { return c < 0x300; });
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
        const bool lacking = face && c >= 0x250 && !u_isUWhiteSpace(c) && !u_iscntrl(c) && !face->unicharToGlyph(c);
        // iOS prefers the emoji for signs its text font lacks.
        const bool as_text = i < end && t[i] == 0xFE0E;
        emoji = !as_text && (emoji || (lacking && u_hasBinaryProperty(c, UCHAR_EMOJI)));
        const bool greek = face && c >= 0x370 && c < 0x400;
        add(at, end, c == '\t' ? Kind::tab : emoji ? Kind::emoji : digits && c >= '0' && c <= '9' ? Kind::digit :
                     lacking ? as_text ? Kind::symbol : Kind::foreign : face && c == 't' && end < t.size() && t[end] == 't' ? Kind::pair : Kind::other,
            !emoji && (lacking || greek) ? script_of(c) : USCRIPT_COMMON);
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
    int piece;
};
// Paragraph settings with their own copy of the tab stops.
struct Format {
    int64_t start, end;
    SrParagraphFormat f;
    std::vector<SrTabStop> tabs;
};
struct Hyphenation { int64_t start, end; double factor; };
const char16_t kSoftHyphen = 0xAD;
// What a line shows after its own text: a hyphen, or more text on a second
// line that is never drawn, so that SkParagraph treats the first as one that
// wraps (it doesn't stretch the last line of justified text).
struct Tail { bool hyphen = false, wraps = false; };
// Text laid out by one SkParagraph. Usually that is all of it. With paragraph
// formats or tabs each paragraph has its own, and its first line another when
// it is indented differently.
struct Piece {
    std::shared_ptr<tl::Paragraph> para;  // laid out; other layouts can have the same one
    int64_t start = 0, end = 0;  // UTF-16, without a final newline
    double x = 0;
    bool rtl = false;
};
}  // namespace

struct SrText : SrObject {
    std::vector<Run> runs;
    std::vector<Format> formats;
    std::vector<Hyphenation> hyphens;
    int64_t length() const {
        int64_t n = 0;
        for (auto &r : runs) n += r.text.size();
        return n;
    }
};

struct SrTextLayout : SrObject {
    std::vector<Run> runs;  // as laid out, possibly with a middle cut out
    std::u16string text;
    std::vector<int64_t> starts;  // of the runs
    SrParagraphStyle style{};
    std::vector<Format> formats;  // indices in the original text
    std::vector<Hyphenation> hyphens;
    std::vector<Piece> pieces;
    std::vector<Line> lines;
    double width = 0, height = 0, min_width = 0, ideal_width = 0;
    // How far below the baseline a font sits, by typeface and size.
    mutable std::map<std::pair<uint32_t, float>, double> lowered;
    bool truncated = false, exceeded = false;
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
        starts.clear();
        for (auto &x : runs) starts.push_back((int64_t)text.size()), text += x.text;
    }
    // Breaks lines for the width, then stacks them by iOS rules. Sets `exceeded`
    // when there is more text than `max_lines` lines hold.
    void arrange(int max_lines, double max_width);
    const Piece &piece(const Line &l) const { return pieces[l.piece]; }
    std::vector<tl::TextBox> boxes(const Piece &p, int64_t a, int64_t b) const {
        a = std::max(a, p.start); b = std::min(b, p.end);
        if (a >= b) return {};
        auto r = p.para->getRectsForRange((unsigned)(a - p.start), (unsigned)(b - p.start), tl::RectHeightStyle::kTight, tl::RectWidthStyle::kTight);
        for (auto &x : r) x.rect.offset((float)p.x, 0);
        return r;
    }
    const Line *line_at_y(double y) const {
        for (auto &l : lines) if (y < l.top + l.height) return &l;
        return lines.empty() ? nullptr : &lines.back();
    }
    const Line *line_of(int64_t i) const {
        for (auto &l : lines) if (i < l.end) return &l;
        return lines.empty() ? nullptr : &lines.back();
    }
    const Line *line_by_sk_y(const Piece &p, double y) const {  // of a rect's centre
        const Line *last = nullptr;
        for (auto &l : lines) if (&pieces[l.piece] == &p) { last = &l; if (y < l.sk_bottom) break; }
        return last;
    }
private:
    const Format *format_at(int64_t i) const {
        i = to_original(i);
        const Format *found = nullptr;
        for (auto &f : formats) if (i >= f.start && i < f.end) found = &f;  // the latest wins
        return found;
    }
    double hyphenation_at(int64_t i) const {
        i = to_original(i);
        double factor = 0;
        for (auto &h : hyphens) if (i >= h.start && i < h.end) factor = h.factor;
        return factor;
    }
    SrParagraphFormat defaults() const {
        SrParagraphFormat f{};
        f.align = style.align; f.direction = style.direction;
        f.line_spacing = style.line_spacing; f.line_height_multiple = style.line_height_multiple;
        f.min_line_height = style.min_line_height; f.max_line_height = style.max_line_height;
        f.paragraph_spacing = style.paragraph_spacing;
        return f;
    }
    Piece build(int64_t from, int64_t to, SrTextAlign align, bool rtl, int max_lines, const std::map<int64_t, double> &tabs, Tail tail = {}) const;
    Piece kept(int64_t from, int64_t to, SrTextAlign align, bool rtl, double room) const;
    std::map<int64_t, double> tab_widths(int64_t from, int64_t to, const SrParagraphFormat &f, bool rtl, double indent, double room) const;
    int64_t line_end(int64_t from, int64_t to, double room, bool rtl, const SrParagraphFormat &f, double indent, double factor, bool *hyphen) const;
    int64_t fitting(int64_t from, int64_t to, double room, bool rtl) const;
    void stack(int piece, const SrParagraphFormat &f, int64_t end, double &y);
    void arrange_paragraphs(int max_lines, double max_width, bool natural);
};

static bool is_rtl(const std::u16string &text, int64_t from, int64_t to, SrTextDirection d) {
    return d == SR_DIRECTION_RTL || (d == SR_DIRECTION_NATURAL && ubidi_getBaseDirection(text.data() + from, (int32_t)(to - from)) == UBIDI_RTL);
}

// As in UIKit, text only starts at the right by itself when its paragraph asks
// for that direction, not because its letters are Arabic or Hebrew.
static SrTextAlign aligned(SrTextAlign a, SrTextDirection d) { return a == SR_ALIGN_NATURAL && d == SR_DIRECTION_NATURAL ? SR_ALIGN_LEFT : a; }

constexpr float kOutlined = 1000;
constexpr int64_t kLong = 2000;  // letters
Piece SrTextLayout::build(int64_t from, int64_t to, SrTextAlign align, bool rtl, int max_lines, const std::map<int64_t, double> &tabs, Tail tail) const {
    Piece piece;
    piece.start = from; piece.end = to; piece.rtl = rtl;
    tl::ParagraphStyle ps;
    ps.setApplyRoundingHack(false);
    ps.turnHintingOff();
    ps.setFakeMissingFontStyles(false);
    static const tl::TextAlign aligns[] = {tl::TextAlign::kLeft, tl::TextAlign::kCenter, tl::TextAlign::kRight, tl::TextAlign::kJustify, tl::TextAlign::kStart};
    ps.setTextAlign((unsigned)align <= SR_ALIGN_NATURAL ? aligns[align] : tl::TextAlign::kStart);
    ps.setTextDirection(rtl ? tl::TextDirection::kRtl : tl::TextDirection::kLtr);
    if (max_lines > 0) ps.setMaxLines(max_lines);

    std::vector<tl::TextStyle> styles;
    for (size_t i = 0; i < runs.size(); i++) {
        const Run &r = runs[i];
        tl::TextStyle s;
        if (i > 0 && i < starts.size() && (starts[i] >= to || starts[i] + (int64_t)r.text.size() <= from)) { styles.push_back(s); continue; }  // not in it
        s.setFontFamilies({fonts::exact_family(r.font->face)});
        // Our stand-in for SF Mono joins signs such as -> and != into one. Apple's has nothing of the kind.
        if (r.font->family == "system-mono") s.addFontFeature(SkString("calt"), 0);
        for (auto &f : r.font->features) s.addFontFeature(SkString(f.first), f.second);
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
        // Filled letters don't use the miter limit, so it tells the painter which run has an outline.
        if (r.a.stroke_width) fg.setStrokeMiter(kOutlined + (float)i);
        s.setForegroundPaint(fg);
        if (r.a.background.a > 0) { SkPaint bg; bg.setColor4f(sk(r.a.background)); s.setBackgroundPaint(bg); }
        if (r.a.underline) {  // draw_strikethrough does the other line
            s.setDecoration(tl::kUnderline);
            s.setDecorationMode(tl::kGaps);
            // The painter puts the pattern into dashed lines.
            s.setDecorationStyle(r.a.underline == SR_LINE_DOUBLE ? tl::kDouble : r.a.underline >= SR_LINE_DOTTED ? tl::kDashed : tl::kSolid);
            s.setDecorationColor(sk(r.a.underline_color.a > 0 ? r.a.underline_color : r.a.color).toSkColor());
        }
        if (r.a.shadow_color.a > 0)
            s.addShadow(tl::TextShadow(sk(r.a.shadow_color).toSkColor(), {(float)r.a.shadow_offset.width, (float)r.a.shadow_offset.height}, r.a.shadow_blur / 2));
        styles.push_back(std::move(s));
    }
    if (!styles.empty()) ps.setTextStyle(styles[0]);
    const int emoji = fonts::emoji_face();
    auto b = tl::ParagraphBuilder::make(ps, fonts::collection(), unicode());
    int64_t at = 0;
    for (size_t i = 0; i < runs.size(); at += (int64_t)runs[i].text.size(), i++) {
        const int64_t size = (int64_t)runs[i].text.size(), a = std::clamp(from - at, (int64_t)0, size), z = std::clamp(to - at, (int64_t)0, size);
        if (a >= z) continue;
        b->pushStyle(styles[i]);
        if (runs[i].attachment)
            b->addPlaceholder({(float)runs[i].box.size.width, (float)runs[i].box.size.height, tl::PlaceholderAlignment::kBaseline, tl::TextBaseline::kAlphabetic, 0});
        else {
            // Digits have their own spacing. Styles that differ only in spacing
            // are still shaped together, so kerning is not affected.
            const std::u16string t = runs[i].text.substr((size_t)a, (size_t)(z - a));
            const SrFont &f = *runs[i].font.get();
            for (auto &x : spans(t, f.equal_digits || f.tracking != f.digit_tracking, f.tracking || f.draw_scale != 1 ? f.typeface.get() : nullptr)) {
                if (x.kind == Kind::tab) {
                    auto w = tabs.find(at + a + (int64_t)x.start);
                    b->addPlaceholder({w == tabs.end() ? 0.f : (float)w->second, 1, tl::PlaceholderAlignment::kBaseline, tl::TextBaseline::kAlphabetic, 0});
                    continue;
                }
                tl::TextStyle s = styles[i];
                if (x.kind == Kind::digit) {
                    s.setLetterSpacing((float)(runs[i].a.kern + f.digit_tracking));
                    if (f.equal_digits) s.addFontFeature(SkString("tnum"), 1);
                } else if (x.kind == Kind::pair) {
                    // Inter's touch. San Francisco's don't: strings with a double t are this much wider on iOS.
                    const double heavy = std::clamp((f.weight - 400) / 300.0, 0.0, 1.0);
                    s.setLetterSpacing((float)(runs[i].a.kern + f.tracking + f.size * (f.size < 20 ? 0.024 : 0.041 - 0.018 * heavy)));
                } else if (x.kind == Kind::emoji && emoji >= 0) {
                    s.setFontFamilies({fonts::exact_family(emoji), fonts::exact_family(f.face)});
                    s.setFontSize((float)(emoji_font_size(f.size)));
                    s.setLetterSpacing((float)runs[i].a.kern);
                } else if (x.kind == Kind::foreign || x.kind == Kind::symbol) {
                    // Another font draws these. The spacing and scale that make ours look like Apple's are not for it.
                    s.setFontSize((float)f.size);
                    s.setLetterSpacing((float)runs[i].a.kern);
                    // Left to itself, SkParagraph takes the emoji for a sign that has one, such as ✈, and can split joined
                    // letters from their marks.
                    UChar32 c;
                    U16_GET(t.data(), 0, x.start, x.end, c);
                    const int face = fonts::text_face(c, f.weight, f.italic);
                    if (face >= 0) s.setFontFamilies({fonts::exact_family(face), fonts::exact_family(f.face)});
                    double scale, shift, spacing;
                    if (script_fit(x.script, f.size, f.weight, &scale, &shift, &spacing)) {
                        s.setFontSize((float)(f.size * scale));
                        s.setLetterSpacing((float)(runs[i].a.kern + spacing));
                        if (face >= 0) lowered[{fonts::face_id(face), s.getFontSize()}] = shift;
                    }
                } else if (x.script == USCRIPT_GREEK) {  // in our font, but wider than Apple's
                    double scale, shift, spacing;
                    if (script_fit(x.script, f.size, f.weight, &scale, &shift, &spacing)) s.setLetterSpacing((float)(runs[i].a.kern + f.tracking + spacing));
                }
                b->pushStyle(s);
                b->addText(t.substr(x.start, x.end - x.start));
                b->pop();
            }
        }
        if (tail.hyphen && z == to - at && !runs[i].attachment) b->addText(std::u16string(u"-"));
        if (tail.wraps && z == to - at) {
            b->addText(std::u16string(u" "));
            b->addPlaceholder({1e6f, 1, tl::PlaceholderAlignment::kBaseline, tl::TextBaseline::kAlphabetic, 0});
        }
        b->pop();
    }
    piece.para = b->Build();
    return piece;
}

// A paragraph of a long text, laid out. While somebody types, all others stay the same and are taken from here.
Piece SrTextLayout::kept(int64_t from, int64_t to, SrTextAlign align, bool rtl, double room) const {
    struct Kept { std::shared_ptr<tl::Paragraph> para; std::map<std::pair<uint32_t, float>, double> lowered; std::vector<Ref<SrFont>> fonts; uint64_t used; };
    static auto *all = new std::unordered_map<std::string, Kept>;  // under the lock of all text
    static uint64_t now = 0;
    std::string key;
    std::vector<Ref<SrFont>> fonts;
    auto add = [&](const auto &v) { key.append((const char *)&v, sizeof v); };
    add(align), add(rtl), add(room), add(from == to ? 0 : 1), add(font_changes());
    size_t i = std::upper_bound(starts.begin(), starts.end(), from) - starts.begin();
    for (i = i ? i - 1 : 0; i < runs.size() && (starts[i] < to || (from == to && fonts.empty())); i++) {
        const Run &r = runs[i];
        const int64_t a = std::max(from, starts[i]) - starts[i], b = std::min(to - starts[i], (int64_t)r.text.size());
        if (a >= b && from != to) continue;
        // An outline names its run, and a picture isn't text.
        if (r.attachment || r.a.stroke_width) { Piece p = build(from, to, align, rtl, 0, {}); p.para->layout((float)room); return p; }
        const auto &t = r.a;
        add(r.font.get()), add(b - a), add(t.color), add(t.background), add(t.kern), add(t.baseline_offset), add(t.underline), add(t.underline_color), add(t.strikethrough),
        add(t.strikethrough_color), add(t.shadow_color), add(t.shadow_offset), add(t.shadow_blur);
        if (a < b) key.append((const char *)(r.text.data() + a), (size_t)(b - a) * 2);
        fonts.push_back(r.font);
    }
    now++;
    if (auto f = all->find(key); f != all->end()) {
        f->second.used = now;
        lowered.insert(f->second.lowered.begin(), f->second.lowered.end());
        Piece p;
        p.para = f->second.para, p.start = from, p.end = to, p.rtl = rtl;
        return p;
    }
    if (all->size() >= 2000) {  // the older half goes
        std::vector<uint64_t> used;
        for (auto &[k, v] : *all) used.push_back(v.used);
        std::nth_element(used.begin(), used.begin() + used.size() / 2, used.end());
        std::erase_if(*all, [&](const auto &x) { return x.second.used < used[used.size() / 2]; });
    }
    std::map<std::pair<uint32_t, float>, double> before;
    std::swap(before, lowered);
    Piece p = build(from, to, align, rtl, 0, {});
    p.para->layout((float)room);
    (*all)[key] = {p.para, lowered, std::move(fonts), now};
    lowered.insert(before.begin(), before.end());
    return p;
}

// How wide each tab in the range must be to reach its stop.
std::map<int64_t, double> SrTextLayout::tab_widths(int64_t from, int64_t to, const SrParagraphFormat &f, bool rtl, double indent, double room) const {
    std::map<int64_t, double> widths;
    for (int64_t i = from; i < to && widths.size() < 256; i++) if (text[(size_t)i] == u'\t') widths[i] = 0;
    for (auto it = widths.begin(); it != widths.end(); ++it) {
        Piece p = build(from, to, rtl ? SR_ALIGN_RIGHT : SR_ALIGN_LEFT, rtl, 0, widths);
        p.para->layout((float)room);
        auto b = boxes(p, it->first, it->first + 1);
        if (b.empty()) continue;
        const double x = indent + (rtl ? room - b[0].rect.fRight : b[0].rect.fLeft);
        const SrTabStop *stop = nullptr;
        for (int i = 0; i < f.tab_count; i++) if (f.tabs[i].location > x + 0.01 && (!stop || f.tabs[i].location < stop->location)) stop = &f.tabs[i];
        const double every = f.default_tab_interval > 0 ? f.default_tab_interval : 28;
        double w = (stop ? stop->location : (std::floor((x + 0.01) / every) + 1) * every) - x;
        if (stop && (stop->align == SR_ALIGN_CENTER || stop->align == SR_ALIGN_RIGHT)) {
            // Text up to the next tab is centred on the stop, or ends there.
            auto next = std::next(it);
            Piece after = build(it->first + 1, next == widths.end() ? to : next->first, SR_ALIGN_LEFT, rtl, 0, {});
            after.para->layout(SK_ScalarInfinity);
            w = std::max(0.0, w - after.para->getMaxIntrinsicWidth() / (stop->align == SR_ALIGN_CENTER ? 2 : 1));
        }
        it->second = w;
    }
    return widths;
}

// Where a line that may be hyphenated ends, and whether it gets a hyphen there.
int64_t SrTextLayout::line_end(int64_t from, int64_t to, double room, bool rtl, const SrParagraphFormat &f, double indent, double factor, bool *hyphen) const {
    *hyphen = false;
    // First as if there were no hyphens. Only enough text for the line is laid out.
    int64_t end = to;
    double filled = 0;
    for (int64_t some = 256;; some *= 4) {
        const int64_t stop = std::min(to, from + some);
        Piece p = build(from, stop, SR_ALIGN_LEFT, rtl, 3, tab_widths(from, stop, f, rtl, indent, room));
        p.para->layout((float)room);
        std::vector<tl::LineMetrics> ms;
        p.para->getLineMetrics(ms);
        if (stop < to && ms.size() < 3) continue;
        if (ms.size() > 1) { end = from + (int64_t)ms[1].fStartIndex; filled = ms[0].fWidth; }
        break;
    }
    if (end >= to) return to;
    // The word after the break, or the one it divides.
    auto letter = [&](int64_t i) { return i >= from && i < to && (u_isalpha(text[i]) || text[i] == kSoftHyphen || (u_charType(text[i]) == U_NON_SPACING_MARK)); };
    int64_t a = end;
    const bool soft = text[end - 1] == kSoftHyphen;
    const bool divided = letter(end - 1) && letter(end);
    if (divided || soft) while (letter(a - 1)) a--;
    else while (a < to && !letter(a) && !u_isUWhiteSpace(text[a])) a++;  // an opening quote or bracket
    int64_t b = a;
    while (letter(b)) b++;
    const std::u16string word = text.substr((size_t)a, (size_t)(b - a));
    std::vector<int64_t> points;
    if (word.find(kSoftHyphen) != word.npos) {  // the author has said where
        for (int64_t i = a + 1; i <= b; i++) if (text[i - 1] == kSoftHyphen && i < to) points.push_back(i);
    } else if (factor > 0 && !rtl && (divided || filled < factor * room)) {
        for (int i : hyphen::points(word)) points.push_back(a + i);
    }
    for (size_t i = points.size(); i-- > 0;) {
        if (points[i] <= from) break;
        Piece p = build(from, points[i], SR_ALIGN_LEFT, rtl, 0, tab_widths(from, points[i], f, rtl, indent, room), {true, false});
        p.para->layout(SK_ScalarInfinity);
        if (p.para->getMaxIntrinsicWidth() <= room + 0.01) { *hyphen = true; return points[i]; }
    }
    return soft && a > from ? a : end;  // no room for the hyphen
}

// Where a line has to end that breaks between any two characters.
int64_t SrTextLayout::fitting(int64_t from, int64_t to, double room, bool rtl) const {
    std::vector<int64_t> ends;
    UErrorCode e = U_ZERO_ERROR;
    UBreakIterator *it = ubrk_open(UBRK_CHARACTER, "en", text.data() + from, (int32_t)(to - from), &e);
    if (U_FAILURE(e)) return to;
    auto fits = [&](size_t count) {
        while (ends.size() < count) {
            int32_t n = ubrk_next(it);
            if (n == UBRK_DONE) break;
            ends.push_back(from + n);
        }
        if (ends.size() < count) return false;
        Piece p = build(from, ends[count - 1], SR_ALIGN_LEFT, rtl, 0, {});
        p.para->layout(SK_ScalarInfinity);
        return p.para->getMaxIntrinsicWidth() <= room + 0.01;
    };
    size_t low = 1, high = 16;
    while (fits(high)) { low = high; high *= 2; }
    high = std::min(high, ends.size() + 1);
    while (low + 1 < high) { size_t mid = (low + high) / 2; (fits(mid) ? low : high) = mid; }
    ubrk_close(it);
    return ends.empty() ? to : ends[std::min(low, ends.size()) - 1];
}

// Adds the lines of a piece below those already there. `end` is where the
// piece's last line ends, after any newline.
void SrTextLayout::stack(int index, const SrParagraphFormat &f, int64_t end, double &y) {
    const Piece &p = pieces[index];
    std::vector<tl::LineMetrics> ms;
    p.para->getLineMetrics(ms);
    if (ms.empty()) ms.emplace_back();  // empty text still has a line, for the caret
    // After a final newline comes an empty line. SkParagraph gives it that newline, which ends the line before.
    if (ms.size() > 1 && p.end > p.start && text[(size_t)p.end - 1] == u'\n' && !p.para->didExceedMaxLines()) ms.back().fStartIndex = ms.back().fEndIndex = ms.back().fEndIncludingNewline = (size_t)(p.end - p.start);
    for (size_t i = 0; i < ms.size(); i++) {
        auto &m = ms[i];
        Line l{};
        l.piece = index;
        l.start = p.start + (int64_t)m.fStartIndex;
        l.end = i + 1 < ms.size() ? p.start + (int64_t)ms[i + 1].fStartIndex
              : end > p.end ? end : std::min(p.end, p.start + std::max((int64_t)m.fEndIncludingNewline, (int64_t)m.fEndIndex));
        l.newline = l.end > l.start && l.end <= (int64_t)text.size() && text[l.end - 1] == u'\n';
        l.sk_baseline = m.fBaseline;
        if (p.end > p.start) {
            l.sk_top = m.fBaseline - m.fAscent;
            l.sk_bottom = m.fBaseline + m.fDescent;
        }
        l.left = p.x + m.fLeft;
        l.width = m.fWidth;
        double asc = 0, desc = 0, lead = 0;
        bool any = false;
        auto use = [&](const Run &r) {
            if (r.attachment) {
                asc = std::max(asc, -r.box.origin.y);
                desc = std::max(desc, r.box.origin.y + r.box.size.height);
            } else {
                auto &o = r.font->metrics;
                // Raised or lowered text makes room on its side, and keeps what it has on the other (measured in SwiftUI).
                asc = std::max(asc, o.ascent + std::max(r.a.baseline_offset, 0.0));
                desc = std::max(desc, o.descent - std::min(r.a.baseline_offset, 0.0));
                lead = std::max(lead, o.leading);
            }
            any = true;
        };
        for (size_t i = std::max<ptrdiff_t>(0, std::upper_bound(starts.begin(), starts.end(), l.start) - starts.begin() - 1); i < starts.size() && starts[i] < l.end; i++)
            if (starts[i] + (int64_t)runs[i].text.size() > l.start) use(runs[i]);
        if (!any && !runs.empty()) use(runs.back());  // the empty line after a final newline
        double h = asc + desc + lead;
        if (f.line_height_multiple > 0) h *= f.line_height_multiple;
        if (f.min_line_height > 0) h = std::max(h, f.min_line_height);
        if (f.max_line_height > 0) h = std::min(h, f.max_line_height);
        l.ascent = asc;
        l.descent = desc;
        l.top = y;
        l.height = h;
        l.baseline = y + h - desc - lead;  // extra height goes above the text
        height = y + h;
        y = height + f.line_spacing + (l.newline ? f.paragraph_spacing : 0);
        lines.push_back(l);
    }
}

void SrTextLayout::arrange(int max_lines, double max_width) {
    // A long text by its paragraphs, so that a change in one leaves the others as they are
    if ((int64_t)text.size() > kLong && std::isfinite(max_width) && text.find(u'\n') != text.npos) {
        arrange_paragraphs(0, max_width + 0.01, false);
        if (max_lines <= 0 || (int)lines.size() <= max_lines) return;
    }
    if (!formats.empty() || !hyphens.empty() || text.find(kSoftHyphen) != text.npos || style.line_break == SR_BREAK_CHAR_WRAP || text.find(u'\t') != text.npos ||
        (style.align == SR_ALIGN_JUSTIFIED && style.direction == SR_DIRECTION_NATURAL && is_rtl(text, 0, (int64_t)text.size(), style.direction))) {
        if (std::isfinite(max_width)) return arrange_paragraphs(max_lines, max_width + 0.01, false);
        // Alignment needs a real width.
        arrange_paragraphs(max_lines, 1e5, true);
        return arrange_paragraphs(max_lines, width + 0.01, false);
    }
    pieces.clear();
    lines.clear();
    pieces.push_back(build(0, (int64_t)text.size(), aligned(style.align, style.direction), is_rtl(text, 0, (int64_t)text.size(), style.direction), max_lines, {}));
    auto &para = pieces[0].para;
    if (std::isfinite(max_width)) {
        para->layout((float)(max_width + 0.01));  // so a measured width fits itself
    } else {
        para->layout(SK_ScalarInfinity);
        para->layout(std::ceil(para->getMaxIntrinsicWidth()) + 1);
        double longest = 0;
        std::vector<tl::LineMetrics> ms;
        para->getLineMetrics(ms);
        for (auto &m : ms) longest = std::max(longest, m.fWidth);
        if (style.align != SR_ALIGN_LEFT || pieces[0].rtl) para->layout((float)(longest + 0.01));
    }
    double y = 0;
    stack(0, defaults(), (int64_t)text.size(), y);
    width = 0;
    for (auto &l : lines) width = std::max(width, l.width);
    if (text.empty()) height = 0;
    min_width = para->getMinIntrinsicWidth();
    ideal_width = para->getMaxIntrinsicWidth();
    exceeded = max_lines > 0 && para->didExceedMaxLines();
}

// `natural` puts every line at the leading edge, to find how wide the text is.
void SrTextLayout::arrange_paragraphs(int max_lines, double max_width, bool natural) {
    pieces.clear();
    lines.clear();
    exceeded = false;
    width = height = min_width = ideal_width = 0;
    double y = 0;
    const int64_t n = (int64_t)text.size();
    for (int64_t start = 0, end; start <= n; start = end) {
        const size_t newline = text.find(u'\n', (size_t)start);
        const int64_t stop = newline == text.npos ? n : (int64_t)newline;
        end = newline == text.npos ? n + 1 : stop + 1;
        int left = max_lines > 0 ? max_lines - (int)lines.size() : 0;
        if (max_lines > 0 && left <= 0) { exceeded = true; return; }
        // The empty paragraph after a final newline looks like the one before it.
        const Format *own = format_at(start < n ? start : std::max((int64_t)0, n - 1));
        const SrParagraphFormat f = own ? own->f : defaults();
        const bool rtl = is_rtl(text, start, stop, f.direction);
        // Without a direction of its own, justified right-to-left text ends at the left, where iOS puts natural text.
        const bool ends_left = !natural && rtl && f.align == SR_ALIGN_JUSTIFIED && f.direction == SR_DIRECTION_NATURAL;
        const SrTextAlign align = natural ? rtl ? SR_ALIGN_RIGHT : SR_ALIGN_LEFT : aligned(f.align, f.direction);
        const double trailing = f.tail_indent > 0 ? std::min(f.tail_indent, max_width) : max_width + f.tail_indent;
        if (start > 0) y += f.paragraph_spacing_before;
        auto put = [&](int64_t a, int64_t b, double indent, int limit, Tail tail = {}) -> Piece & {
            const double room = std::max(0.01, trailing - indent);
            if (limit == 0 && !tail.hyphen && !tail.wraps && (int64_t)text.size() > kLong && std::find(text.begin() + a, text.begin() + b, u'\t') == text.begin() + b) {
                Piece p = kept(a, b, align, rtl, room);
                p.x = rtl ? max_width - trailing : indent;
                pieces.push_back(std::move(p));
                return pieces.back();
            }
            Piece p = build(a, b, ends_left && b == stop && limit == 1 ? SR_ALIGN_LEFT : align, rtl, limit, tab_widths(a, b, f, rtl, indent, room), tail);
            p.para->layout((float)room);
            p.x = rtl ? max_width - trailing : indent;
            pieces.push_back(std::move(p));
            return pieces.back();
        };
        auto measure = [&](double indent, size_t first_line) {
            const double after = natural && f.tail_indent < 0 ? -f.tail_indent : 0;
            for (size_t i = first_line; i < lines.size(); i++) width = std::max(width, indent + lines[i].width + after);
        };
        size_t first_line = lines.size();
        const double factor = hyphenation_at(start);
        const bool by_character = style.line_break == SR_BREAK_CHAR_WRAP;
        const bool soft = std::find(text.begin() + start, text.begin() + stop, kSoftHyphen) != text.begin() + stop;
        if (stop > start && (by_character || factor > 0 || soft)) {
            if (!by_character) {
                Piece whole = build(start, stop, SR_ALIGN_LEFT, rtl, 0, {});
                whole.para->layout(SK_ScalarInfinity);
                min_width = std::max(min_width, std::max(f.first_line_indent, f.head_indent) + whole.para->getMinIntrinsicWidth());
                ideal_width = std::max(ideal_width, f.first_line_indent + whole.para->getMaxIntrinsicWidth());
            }
            double indent = f.first_line_indent;
            for (int64_t a = start; a < stop; indent = f.head_indent) {
                if (max_lines > 0 && (int)lines.size() >= max_lines) { exceeded = true; return; }
                const double room = std::max(0.01, trailing - indent);
                bool hyphen = false;
                const int64_t b = by_character ? fitting(a, stop, room, rtl) : line_end(a, stop, room, rtl, f, indent, factor, &hyphen);
                Piece &p = put(a, b, indent, 1, {hyphen, b < stop && !(by_character && align != SR_ALIGN_JUSTIFIED)});
                if (by_character) {
                    min_width = std::max(min_width, indent + p.para->getMinIntrinsicWidth());
                    if (align != SR_ALIGN_JUSTIFIED) ideal_width = std::max(ideal_width, indent + p.para->getMaxIntrinsicWidth());
                }
                const size_t line = lines.size();
                stack((int)pieces.size() - 1, f, b < stop ? b : std::min(end, n), y);
                measure(indent, line);
                a = b;
            }
            continue;
        }
        const bool split = f.first_line_indent != f.head_indent;
        Piece &p = put(start, stop, f.first_line_indent, split ? 0 : left);
        min_width = std::max(min_width, std::max(f.first_line_indent, f.head_indent) + p.para->getMinIntrinsicWidth());
        ideal_width = std::max(ideal_width, f.first_line_indent + p.para->getMaxIntrinsicWidth());
        std::vector<tl::LineMetrics> ms;
        if (split) p.para->getLineMetrics(ms);
        const int64_t rest = ms.size() > 1 ? start + (int64_t)ms[1].fStartIndex : stop;
        if (rest < stop) {
            pieces.pop_back();
            put(start, rest, f.first_line_indent, 1, {false, true});
            stack((int)pieces.size() - 1, f, rest, y);
            measure(f.first_line_indent, first_line);
            if (left == 1) { exceeded = true; return; }
            first_line = lines.size();
            put(rest, stop, f.head_indent, left ? left - 1 : 0);
        }
        if (ends_left && !pieces.back().para->didExceedMaxLines()) {
            const int64_t from = pieces.back().start;
            const double indent = rest < stop ? f.head_indent : f.first_line_indent;
            pieces.back().para->getLineMetrics(ms);
            const int count = (int)ms.size();
            const int64_t last = count > 1 ? from + (int64_t)ms.back().fStartIndex : from;
            pieces.pop_back();
            if (last > from) {
                put(from, last, indent, count - 1, {false, true});
                stack((int)pieces.size() - 1, f, last, y);
                measure(indent, first_line);
                first_line = lines.size();
            }
            put(last, stop, last > start ? f.head_indent : indent, 1);
        }
        stack((int)pieces.size() - 1, f, std::min(end, n), y);
        measure(rest < stop ? f.head_indent : f.first_line_indent, first_line);
        if (max_lines > 0 && pieces.back().para->didExceedMaxLines()) { exceeded = true; return; }
    }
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
SrParagraphFormat sr_paragraph_format_default(void) {
    SrParagraphFormat f{};
    f.align = SR_ALIGN_NATURAL;
    return f;
}
void sr_text_set_paragraph_format(SrText *t, SrRange r, const SrParagraphFormat *f) {
    if (!t || !f || r.length <= 0) return;
    Format x{r.location, r.location + r.length, *f, {}};
    if (f->tabs && f->tab_count > 0) x.tabs.assign(f->tabs, f->tabs + f->tab_count);
    t->formats.push_back(std::move(x));
}
void sr_text_set_hyphenation(SrText *t, SrRange r, double factor) {
    if (t && r.length > 0) t->hyphens.push_back({r.location, r.location + r.length, std::clamp(factor, 0.0, 1.0)});
}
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

static SrTextLayout *laid_out(const SrText *t, const SrParagraphStyle *style) {
    auto *l = new SrTextLayout;
    l->style = style ? *style : sr_paragraph_style_default();
    auto &s = l->style;
    if (t) {
        l->set_runs(t->runs);
        l->formats = t->formats;
        l->hyphens = t->hyphens;
        for (auto &f : l->formats) { f.f.tabs = f.tabs.data(); f.f.tab_count = (int32_t)f.tabs.size(); }
    }
    l->original_length = (int64_t)l->text.size();
    const double inf = INFINITY;
    double w = s.max_width > 0 ? s.max_width : inf, h = s.max_height > 0 ? s.max_height : inf;
    int max_lines = std::max(0, s.max_lines);
    bool tail = s.line_break == SR_BREAK_TRUNCATE_TAIL, mid = s.line_break == SR_BREAK_TRUNCATE_HEAD || s.line_break == SR_BREAK_TRUNCATE_MIDDLE;
    if (l->runs.empty()) {  // an empty layout still has a caret
        Run r;
        r.font = default_font();
        r.a = sr_text_attributes_default();
        l->runs.push_back(std::move(r));
        l->arrange(0, w);
        l->width = 0;
        return l;
    }
    const double room = w;
    if (s.line_break == SR_BREAK_CLIP && max_lines == 1) w = inf;

    l->arrange(max_lines, w);
    // A line that is not cut off still stands in the middle or at the right.
    if (std::isinf(w) && std::isfinite(room) && l->width <= room) l->arrange(max_lines, w = room);
    if (std::isfinite(h) && l->height > h + 0.01) {
        int fit = 0;
        for (auto &line : l->lines) if (line.top + line.height <= h + 0.01) fit++;
        fit = std::max(1, fit);
        if (fit < (int)l->lines.size()) {
            max_lines = fit;
            l->arrange(max_lines, w);
        }
    }
    l->truncated = l->exceeded;
    const double min_width = l->min_width, ideal_width = l->ideal_width;
    // The dots stand right beside a letter: spaces next to the cut go with it, but none of the lines above.
    auto tighten = [&](const std::vector<Run> &full, const std::u16string &text, int64_t first) {
        const int64_t cut = l->cut, len = l->cut_len;
        int64_t from = cut, to = cut + len;
        while (from > first && (text[from - 1] == ' ' || text[from - 1] == 0xa0)) from--;
        while (to < l->original_length && (text[to] == ' ' || text[to] == 0xa0)) to++;
        if (from == cut && to == cut + len) return;
        auto place = [&](int64_t a, int64_t n) {
            l->cut = a, l->cut_len = n;
            l->set_runs(cut_runs(full, a, n));
            l->arrange(max_lines, w);
            return !l->exceeded;
        };
        if (!place(from, to - from)) place(cut, len);
    };
    if (l->truncated && tail) {
        // Keep as many characters of the last line as fit with an ellipsis.
        const std::vector<Run> full = l->runs;
        const std::u16string whole = l->text;
        auto breaks = grapheme_breaks(whole);
        const Line last = l->lines.back();
        auto index = [&](int64_t at) { return (int)(std::lower_bound(breaks.begin(), breaks.end(), at) - breaks.begin()); };
        // SkParagraph wrapped the line by word, so part of the next word may
        // fit too. A line that ends in a newline keeps nothing after it.
        int lo = index(last.start), hi = last.newline ? index(last.end - 1) : index(last.end);
        auto attempt = [&](int keep) {
            l->cut = breaks[keep];
            l->cut_len = l->original_length - l->cut;
            l->set_runs(cut_runs(full, l->cut, l->cut_len));
            l->arrange(max_lines, w);
            return !l->exceeded;
        };
        const int end = (int)breaks.size() - 2;  // at least one character goes
        hi = std::min(hi, end);
        for (int step = 4; !last.newline && hi < end && attempt(hi); step *= 2) { lo = hi; hi = std::min(end, hi + step); }
        while (lo < hi) {
            int m = (lo + hi + 1) / 2;
            if (attempt(m)) lo = m; else hi = m - 1;
        }
        attempt(lo);
        tighten(full, whole, last.start);
    }
    if (l->truncated && mid) {
        // Remove as little as possible: from the start, or around the middle
        // of the last line.
        const std::vector<Run> full = l->runs;
        const std::u16string whole = l->text;
        auto breaks = grapheme_breaks(whole);
        int n = (int)breaks.size() - 1, first = 0;
        while (first < n && breaks[first] < l->lines.back().start) first++;
        int span = n - first, lo = 1, hi = span;
        auto attempt = [&](int removed) {
            int from = s.line_break == SR_BREAK_TRUNCATE_HEAD ? first : first + (span - removed + 1) / 2;
            l->cut = breaks[from];
            l->cut_len = breaks[from + removed] - breaks[from];
            l->set_runs(cut_runs(full, l->cut, l->cut_len));
            l->arrange(max_lines, w);
            return !l->exceeded;
        };
        while (lo < hi) {
            int m = (lo + hi) / 2;
            if (attempt(m)) hi = m; else lo = m + 1;
        }
        if (span > 0) attempt(lo), tighten(full, whole, breaks[first]);
    }
    l->min_width = min_width;
    l->ideal_width = ideal_width;
    return l;
}

// Labels are measured, placed and drawn one after the other, each time from a text made anew. So short plain texts that were
// laid out not long ago are given out again.
static bool layout_key(const SrText &t, const SrParagraphStyle &s, std::string &key) {
    if (!t.formats.empty() || !t.hyphens.empty() || t.runs.empty() || t.runs.size() > 8 || t.length() > 500) return false;
    auto add = [&](const auto &...v) { (key.append((const char *)&v, sizeof v), ...); };
    add(s.max_width, s.max_height, s.max_lines, s.align, s.line_break, s.direction, s.line_spacing, s.line_height_multiple, s.min_line_height, s.max_line_height, s.paragraph_spacing, font_changes());
    for (auto &r : t.runs) {
        if (r.attachment) return false;
        const auto &a = r.a;
        add(r.font.get(), r.text.size(), a.color, a.background, a.kern, a.baseline_offset, a.underline, a.strikethrough, a.underline_color, a.strikethrough_color, a.shadow_offset, a.shadow_blur, a.shadow_color, a.stroke_width, a.stroke_color);
        key.append((const char *)r.text.data(), r.text.size() * 2);
    }
    return true;
}
SrTextLayout *sr_text_layout_create(const SrText *t, const SrParagraphStyle *style) {
    using Known = std::unordered_map<std::string, Ref<SrTextLayout>>;
    Known old;  // freed after the lock
    Lock lock(text_mutex());
    static Known &recent = *new Known, &older = *new Known;
    std::string key;
    if (!t || !layout_key(*t, style ? *style : sr_paragraph_style_default(), key)) return laid_out(t, style);
    if (auto f = recent.find(key); f != recent.end()) return (SrTextLayout *)sr_retain(f->second.get());
    Ref<SrTextLayout> l;
    if (auto f = older.find(key); f != older.end()) l = f->second;
    else l = Ref<SrTextLayout>::adopt(laid_out(t, style));
    if (recent.size() >= 300) old = std::move(older), older = std::move(recent), recent.clear();
    recent[key] = l;
    return (SrTextLayout *)sr_retain(l.get());
}

// ---------------------------------------------------------------- queries
SrSize sr_text_layout_size(const SrTextLayout *l) { return l ? SrSize{l->width, l->height} : SrSize{}; }
double sr_text_layout_width_with_spaces(const SrTextLayout *l) {
    if (!l) return 0;
    Lock lock(text_mutex());
    double widest = l->width;
    for (auto &line : l->lines) {
        if (line.newline || line.end >= (int64_t)l->text.size()) continue;
        int64_t at = line.end;
        while (at > line.start && l->text[at - 1] == u' ') at--;
        double spaces = 0;
        for (auto &b : l->boxes(l->piece(line), at, line.end)) spaces += b.rect.width();
        widest = std::max(widest, (l->piece(line).rtl ? 0 : l->piece(line).x) + line.width + spaces);
    }
    return widest;
}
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
    const Piece &q = l->piece(*line);
    int64_t i = q.start + q.para->getGlyphPositionAtCoordinate((float)(p.x - q.x), (float)((line->sk_top + line->sk_bottom) / 2)).position;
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
    double x = l->piece(*line).rtl ? line->left + line->width : line->left;
    auto edge = [&](int64_t a, bool leading) {
        auto boxes = l->boxes(l->piece(*line), a, a + 1);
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
    int32_t n = 0;
    for (auto &piece : l->pieces) for (auto &box : l->boxes(piece, a, b)) {
        const Line *line = l->line_by_sk_y(piece, box.rect.centerY());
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
    const Piece &p = l->piece(*l->line_of(i));
    if (i >= p.end) return {l->to_original(i), 1};  // a newline
    auto w = p.para->getWordBoundary((unsigned)(i - p.start));
    int64_t a = l->to_original(p.start + (int64_t)w.start), b = l->to_original(p.start + (int64_t)w.end);
    return {a, b - a};
}

// ---------------------------------------------------------------- drawing
namespace {
// Measured on Apple's side in text of 17 points, where lines are one point thick, 2 below the baseline or 4 above it: a dot is 3 long, a dash 10, and the gaps are 3, between dashes alone 5.
sk_sp<SkPathEffect> line_pattern(int kind, float unit, float phase) {
    static const std::vector<float> patterns[] = {{3, 3}, {10, 5}, {10, 3, 3, 3}, {10, 3, 3, 3, 3, 3}};
    std::vector<SkScalar> p = patterns[std::clamp(kind - SR_LINE_DOTTED, 0, 3)];
    for (auto &v : p) v *= unit;
    return SkDashPathEffect::Make(SkSpan<const SkScalar>(p), phase);
}
// Moves what SkParagraph paints from its own line positions to ours.
class Painter : public tl::ParagraphPainter {
public:
    // `offsets`: how far its runs are raised, each only once
    Painter(SkCanvas *c, const SrTextLayout *l, const Piece &p, float alpha, const std::vector<double> &offsets) : c_(c), l_(l), p_(p), alpha_(alpha), offsets_(offsets) {
        const int piece = (int)(&p - l->pieces.data());
        first_ = std::partition_point(l->lines.begin(), l->lines.end(), [&](const Line &line) { return line.piece < piece; });
        end_ = std::partition_point(first_, l->lines.end(), [&](const Line &line) { return line.piece == piece; });
    }
    void drawTextBlob(const sk_sp<SkTextBlob> &b, float x, float y, const SkPaintOrID &p) override {
        if (!b) return;  // nothing but what isn't seen
        SkPaint paint = std::get<SkPaint>(p);
        const float at = baseline(y) + lowered(*b);
        const size_t run = (size_t)std::max(0.f, paint.getStrokeMiter() - kOutlined);
        if (paint.getStrokeMiter() < kOutlined || run >= l_->runs.size()) { c_->drawTextBlob(b, x, at, faded(paint)); return; }
        const Run &r = l_->runs[run];
        paint.setStrokeMiter(10);
        if (r.a.stroke_width < 0) c_->drawTextBlob(b, x, at, faded(paint));
        paint.setStroke(true);
        paint.setStrokeWidth((float)(std::fabs(r.a.stroke_width) / 100 * r.font->size));
        if (r.a.stroke_color.a > 0) paint.setColor4f(sk(r.a.stroke_color));
        c_->drawTextBlob(b, x, at, faded(paint));
    }
    void drawTextShadow(const sk_sp<SkTextBlob> &b, float x, float y, SkColor color, float sigma) override {
        if (!b) return;
        SkPaint p;
        p.setAntiAlias(true);
        p.setColor(color);
        if (sigma > 0) p.setMaskFilter(SkMaskFilter::MakeBlur(kNormal_SkBlurStyle, sigma, false));
        c_->drawTextBlob(b, x, baseline(y) + lowered(*b), faded(p));
    }
    void drawRect(const SkRect &r, const SkPaintOrID &p) override {  // run backgrounds
        const Line *l = l_->line_by_sk_y(p_, r.centerY());
        c_->drawRect({r.fLeft, (float)l->top, r.fRight, (float)(l->top + l->height)}, faded(std::get<SkPaint>(p)));
    }
    void drawFilledRect(const SkRect &r, const DecorationStyle &d) override {
        SkPaint p = d.skPaint();
        p.setStroke(false);
        c_->drawRect(r.makeOffset(0, shift(r.centerY())), faded(p));
    }
    void drawPath(const SkPath &path, const DecorationStyle &d) override {
        SkPaint p = faded(d.skPaint());
        if (underline(path, p)) return;
        c_->save();
        c_->translate(0, shift(path.getBounds().centerY()));
        c_->drawPath(path, p);
        c_->restore();
    }
    void drawLine(float x0, float y0, float x1, float y1, const DecorationStyle &d) override {
        float dy = shift(y0);
        c_->drawLine(x0, y0 + dy, x1, y1 + dy, faded(d.skPaint()));
    }
    void clipRect(const SkRect &r) override { c_->clipRect({r.fLeft, -1e6f, r.fRight, 1e6f}); }
    void translate(float dx, float dy) override { c_->translate(dx, dy); moved_.back() += dx; }
    void save() override { c_->save(); moved_.push_back(moved_.back()); }
    void restore() override { c_->restore(); moved_.pop_back(); }
private:
    // An underline where Apple has it. Letters that reach below it interrupt it, but its pattern goes on behind them.
    bool underline(const SkPath &path, SkPaint p) const {
        const SkRect all = path.getBounds();
        const float x = all.fLeft + moved_.back();
        const Line *line = l_->line_by_sk_y(p_, all.centerY());
        if (!line) return false;
        // The run that the line belongs to, and where that starts in this line of text.
        int kind = 0;
        float from = x, size = 0;
        int64_t start = 0;
        for (auto &r : l_->runs) {
            const int64_t a = std::max(start, line->start), b = std::min(start + (int64_t)r.text.size(), line->end);
            start += (int64_t)r.text.size();
            if (a >= b) continue;
            if (!r.a.underline || r.attachment) { kind = 0; continue; }
            float left = 1e9f, right = -1e9f;
            for (auto &box : l_->boxes(p_, a, b)) left = std::min(left, box.rect.fLeft), right = std::max(right, box.rect.fRight);
            if (left > right) continue;
            if (kind != r.a.underline) kind = r.a.underline, from = left;
            from = std::min(from, left), size = (float)r.font->size;
            if (x > left - 0.5f && x < right) break;
        }
        if (!kind || kind == SR_LINE_DOUBLE) return false;
        const float y = (float)line->baseline + size * 2.5f / 17;
        p.setStrokeWidth(size / 17);
        SkPath::Iter it(path, false);
        while (auto step = it.next()) {
            if (step->fVerb != SkPathVerb::kLine) continue;
            const float left = step->fPoints[0].x(), right = step->fPoints[1].x();
            p.setPathEffect(kind >= SR_LINE_DOTTED ? line_pattern(kind, size / 17, left + moved_.back() - from) : nullptr);
            c_->drawLine(left, y, right, y, p);
        }
        return true;
    }
    // SkParagraph floors the baseline (raised or lowered by the run's offset) to
    // a whole point. Finds which line and offset gave `y`, and undoes that.
    float baseline(float y) const {
        double best = 1e18, to = y;
        for (const double offset : offsets_) near([&](const Line &l) { return std::floor(l.sk_baseline - offset); }, y, [&](const Line &l, double dist) {
            if (dist < best) best = dist, to = l.baseline - offset;
        });
        return (float)to;
    }
    float lowered(const SkTextBlob &b) const {
        SkTextBlob::Iter it(b);
        SkTextBlob::Iter::ExperimentalRun r;
        if (l_->lowered.empty() || !it.experimentalNext(&r)) return 0;
        auto f = l_->lowered.find({r.font.getTypeface()->uniqueID(), r.font.getSize()});
        return f == l_->lowered.end() ? 0 : (float)f->second;
    }
    // Offset of the line whose baseline is nearest.
    float shift(float y) const {
        double best = 1e18, d = 0;
        near([](const Line &l) { return l.sk_baseline; }, y, [&](const Line &l, double dist) { if (dist < best) best = dist, d = l.baseline - l.sk_baseline; });
        return (float)d;
    }
    // The lines whose place is next to `y`, one above and one below. A long text has thousands, and is painted word by word.
    template <class Place, class Found> void near(const Place &place, double y, const Found &found) const {
        const auto below = std::partition_point(first_, end_, [&](const Line &l) { return place(l) < y; });
        if (below != first_) found(below[-1], y - place(below[-1]));
        if (below != end_) found(*below, place(*below) - y);
    }
    SkPaint faded(SkPaint p) const { p.setAlphaf(p.getAlphaf() * alpha_); return p; }
    SkCanvas *c_;
    const SrTextLayout *l_;
    const Piece &p_;
    float alpha_;
    const std::vector<double> &offsets_;
    std::vector<Line>::const_iterator first_, end_;  // the lines of the piece
    std::vector<float> moved_{0};
};
}  // namespace

static void draw_strikethrough(SkCanvas *c, const SrTextLayout *l, const Run &r, int64_t from, float alpha) {
    const float thick = (float)r.font->size / 17, at = (float)r.font->size * -5 / 17;  // measured, as in line_pattern
    SkPaint p;
    p.setAntiAlias(true);
    p.setColor4f(sk(r.a.strikethrough_color.a > 0 ? r.a.strikethrough_color : r.a.color));
    p.setAlphaf(p.getAlphaf() * alpha);
    const int kind = r.a.strikethrough;
    if (kind >= SR_LINE_DOTTED) p.setPathEffect(line_pattern(kind, thick, 0)), p.setStroke(true), p.setStrokeWidth(thick);
    for (auto &line : l->lines) {
        const int64_t a = std::max(from, line.start), b = std::min(from + (int64_t)r.text.size(), line.end);
        const float y = (float)(line.baseline - r.a.baseline_offset) + at;
        for (auto &box : l->boxes(l->piece(line), a, b)) {
            const SkRect d = SkRect::MakeLTRB(box.rect.fLeft, y, box.rect.fRight, y + thick);
            if (d.isEmpty()) continue;
            if (p.getPathEffect()) { c->drawLine(d.fLeft, d.centerY(), d.fRight, d.centerY(), p); continue; }
            c->drawRect(d, p);
            if (kind == SR_LINE_DOUBLE) c->drawRect(d.makeOffset(0, 3), p);
        }
    }
}

void draw_text(SkCanvas *c, const SrTextLayout *l, SkPoint origin, float alpha) {
    if (!l || !l->original_length) return;
    Lock lock(text_mutex());
    c->save();
    c->translate(origin.x(), origin.y());
    std::vector<double> offsets;
    for (auto &r : l->runs) if (std::find(offsets.begin(), offsets.end(), r.a.baseline_offset) == offsets.end()) offsets.push_back(r.a.baseline_offset);
    for (auto &p : l->pieces) {
        if (p.start == p.end) continue;
        Painter painter(c, l, p, alpha, offsets);
        c->save();
        c->translate((float)p.x, 0);
        p.para->paint(&painter, 0, 0);
        c->restore();
    }
    int64_t at = 0;
    for (auto &r : l->runs) {
        if (r.a.strikethrough) draw_strikethrough(c, l, r, at, alpha);
        if (r.attachment && (r.image || r.picture)) {
            const Line *line = l->line_of(at);
            auto boxes = l->boxes(l->piece(*line), at, at + 1);
            if (!boxes.empty()) {
                SkRect d = SkRect::MakeXYWH(boxes[0].rect.fLeft, (float)(line->baseline + r.box.origin.y), (float)r.box.size.width, (float)r.box.size.height);
                SkPaint p;
                p.setAlphaf(alpha);
                if (r.image) draw_image(c, r.image->image.get(), d, sampling(SR_FILTER_LINEAR), p);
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

void sr_text_layout_visit_glyphs(const SrTextLayout *l, void (*visit)(void *, const SrGlyphRun *), void *user) {
    if (!l || !visit || !l->original_length) return;
    Lock lock(text_mutex());
    struct Part { const SrFont *font; bool rtl; std::vector<uint16_t> glyphs; std::vector<SrPoint> at; std::vector<int64_t> index; };
    // Which run each character is in.
    std::vector<int> owner(l->text.size());
    for (size_t r = 0, at = 0; r < l->runs.size(); at += l->runs[r].text.size(), r++) std::fill_n(owner.begin() + at, l->runs[r].text.size(), (int)r);
    std::vector<std::vector<Part>> lines(l->lines.size());
    for (size_t pi = 0; pi < l->pieces.size(); pi++) {
        const Piece &p = l->pieces[pi];
        if (p.start == p.end) continue;
        std::vector<int> line_ids;
        for (size_t i = 0; i < l->lines.size(); i++) if (l->lines[i].piece == (int)pi) line_ids.push_back((int)i);
        // SkParagraph counts in UTF-8 and has a placeholder for each attachment and tab.
        std::vector<int64_t> index;
        auto placeholder = [&](int64_t i) { return l->text[i] == u'\t' || l->runs[owner[i]].attachment; };
        for (int64_t i = p.start; i < p.end;) {
            char32_t c = l->text[i];
            int units = 1;
            if ((c & 0xFC00) == 0xD800 && i + 1 < p.end && (l->text[i + 1] & 0xFC00) == 0xDC00) c = 0x10000, units = 2;
            index.insert(index.end(), placeholder(i) ? 3 : c < 0x80 ? 1 : c < 0x800 ? 2 : c < 0x10000 ? 3 : 4, i);
            i += units;
        }
        auto rtl_at = [&](int64_t i) {
            int64_t end = i + 1;
            if ((l->text[i] & 0xFC00) == 0xD800 && end < p.end) end++;
            auto b = l->boxes(p, i, end);
            return b.empty() ? p.rtl : b[0].direction == tl::TextDirection::kRtl;
        };
        p.para->visit([&](int n, const tl::Paragraph::VisitorInfo *v) {
            if (!v || v->count <= 0 || n >= (int)line_ids.size()) return;
            std::vector<int64_t> at(v->count);
            for (int i = 0; i < v->count; i++) at[i] = v->utf8Starts[i] < index.size() ? index[v->utf8Starts[i]] : p.end - 1;  // a hyphen that was added belongs to the last character
            const Run &r = l->runs[owner[at[0]]];
            Part x{fonts::drawn_font(v->font.getTypeface(), v->font.getSize(), *r.font.get()), v->count > 1 && at.front() != at.back() ? at.front() > at.back() : rtl_at(at[0]), {}, {}, {}};
            auto low = l->lowered.find({v->font.getTypeface()->uniqueID(), v->font.getSize()});
            const double y = (low == l->lowered.end() ? 0 : low->second) - r.a.baseline_offset;
            for (int i = 0; i < v->count; i++) {
                x.glyphs.push_back(v->glyphs[i]);
                x.at.push_back({p.x + v->origin.x() + v->positions[i].x(), y + v->positions[i].y()});
                x.index.push_back(l->to_original(at[i]));
            }
            lines[line_ids[n]].push_back(std::move(x));
        });
        for (int id : line_ids) for (int64_t i = std::max(l->lines[id].start, p.start); i < std::min(l->lines[id].end, p.end); i++) {
            if (!placeholder(i)) continue;
            // One without a width has no box. It is where the character before it ends.
            auto b = l->boxes(p, i, i + 1);
            bool rtl = p.rtl;
            double x = rtl ? l->lines[id].left + l->lines[id].width : l->lines[id].left;
            if (!b.empty()) rtl = b[0].direction == tl::TextDirection::kRtl, x = b[0].rect.fLeft;
            else for (int64_t j = i; b.empty() && j > std::max(l->lines[id].start, p.start);) {
                const int64_t end = j--;
                if ((l->text[j] & 0xFC00) == 0xDC00 && j > p.start) j--;
                b = l->boxes(p, j, end);
                if (!b.empty()) rtl = b.back().direction == tl::TextDirection::kRtl, x = rtl ? b.back().rect.fLeft : b.back().rect.fRight;
            }
            lines[id].push_back({l->runs[owner[i]].font.get(), rtl, {SR_NO_GLYPH}, {{x, 0}}, {l->to_original(i)}});
        }
    }
    for (size_t n = 0; n < lines.size(); n++) {
        auto &parts = lines[n];
        std::stable_sort(parts.begin(), parts.end(), [](const Part &a, const Part &b) {
            if (std::fabs(a.at[0].x - b.at[0].x) > 1e-3) return a.at[0].x < b.at[0].x;
            return a.rtl && b.rtl ? a.index[0] > b.index[0] : a.index[0] < b.index[0];
        });
        for (size_t i = 0; i < parts.size(); i++) {
            auto &x = parts[i];
            std::vector<double> advances(x.at.size());
            for (size_t g = 0; g + 1 < x.at.size(); g++) advances[g] = x.at[g + 1].x - x.at[g].x;
            advances.back() = (i + 1 < parts.size() ? parts[i + 1].at[0].x : l->lines[n].left + l->lines[n].width) - x.at.back().x;
            SrGlyphRun r{(int32_t)n, (int32_t)x.glyphs.size(), x.font, x.glyphs.data(), x.at.data(), advances.data(), x.index.data(), x.rtl};
            visit(user, &r);
        }
    }
}
void sr_text_break_flags(const uint16_t *s, int32_t n, uint8_t *flags) {
    if (!s || !flags || n <= 0) return;
    std::fill_n(flags, n, 0);
    for (auto type : {UBRK_LINE, UBRK_CHARACTER}) {
        UErrorCode e = U_ZERO_ERROR;
        UBreakIterator *it = ubrk_open(type, "en", (const UChar *)s, n, &e);
        if (U_SUCCESS(e)) for (int32_t i = ubrk_first(it); i != UBRK_DONE; i = ubrk_next(it)) {
            if (i >= n) break;
            if (type == UBRK_CHARACTER) flags[i] |= SR_BREAK_BEFORE_CHARACTER;
            else if (i) flags[i] |= ubrk_getRuleStatus(it) >= UBRK_LINE_HARD ? SR_BREAK_BEFORE_LINE | SR_BREAK_BEFORE_MUST : SR_BREAK_BEFORE_LINE;
        }
        ubrk_close(it);
    }
    for (int32_t i = 1; i + 1 < n; i++)
        if (breaks_at_quote(s[i - 1], s[i], s[i + 1])) flags[s[i] == 0x201C || s[i] == 0x2018 ? i : i + 1] |= SR_BREAK_BEFORE_LINE;
}
