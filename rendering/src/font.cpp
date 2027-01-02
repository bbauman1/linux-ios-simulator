// Font registry, matching and metrics.
#include "font.h"
#include "hyphen.h"

#include "include/core/SkFontMetrics.h"
#include "include/core/SkFontMgr.h"
#include "include/core/SkStream.h"
#include "include/ports/SkFontMgr_empty.h"

#include <unicode/unorm2.h>

#include <algorithm>
#include <cstdlib>
#include <cstring>
#include <filesystem>
#include <map>
#include <mutex>
#include <set>
#include <thread>

std::recursive_mutex &text_mutex() {
    static auto *m = new std::recursive_mutex;  // never destroyed: used at exit
    return *m;
}
using Lock = std::lock_guard<std::recursive_mutex>;

namespace {
struct Face {
    sk_sp<SkTypeface> typeface;
    std::string family, postscript;  // family is lower case
    std::string display;
    int weight;
    bool italic, regular_width;  // of the usual width, and otherwise as its family usually is
    bool tuned = false;  // our copy with other letter widths, for "system" only
};

std::string lower(const char *s) {
    std::string r = s ? s : "";
    for (char &c : r) if (c >= 'A' && c <= 'Z') c += 32;
    return r;
}

// Open fonts standing in for iOS families, best first.
const std::map<std::string, std::vector<const char *>> &aliases() {
    static const std::map<std::string, std::vector<const char *>> t = {
        {"system", {"inter", "noto sans", "dejavu sans"}},
        {"system-rounded", {"tapsim rounded", "inter", "dejavu sans"}},
        {"system-compressed", {"tapsim compressed", "inter", "dejavu sans"}},
        {"system-condensed", {"tapsim condensed", "inter", "dejavu sans"}},
        {"system-expanded", {"tapsim expanded", "inter", "dejavu sans"}},
        {"system-serif", {"noto serif", "liberation serif", "dejavu serif"}},
        {"system-mono", {"jetbrains mono", "dejavu sans mono", "liberation mono"}},
        {"helvetica neue", {"liberation sans", "inter"}},
        {"helvetica", {"liberation sans", "inter"}},
        {"arial", {"liberation sans", "inter"}},
        {"times new roman", {"liberation serif"}},
        {"georgia", {"gelasio", "liberation serif", "dejavu serif"}},
        {"courier new", {"liberation mono"}},
        {"courier", {"liberation mono"}},
        {"menlo", {"dejavu sans mono"}},
        {"sf mono", {"jetbrains mono", "dejavu sans mono"}},
        {"verdana", {"dejavu sans"}},
        // No open font looks like these, so the closest kind stands in. Apps use them without asking whether they exist.
        {"avenir", {"inter", "liberation sans"}},
        {"avenir next", {"inter", "liberation sans"}},
        {"futura", {"inter", "liberation sans"}},
        {"gill sans", {"inter", "liberation sans"}},
        {"trebuchet ms", {"inter", "liberation sans"}},
        {"arial rounded mt bold", {"inter", "liberation sans"}},
        {"din alternate", {"inter", "liberation sans"}},
        {"galvji", {"inter", "liberation sans"}},
        {"optima", {"inter", "liberation sans"}},
        {"arial hebrew", {"inter", "liberation sans"}},
        {"thonburi", {"inter", "liberation sans"}},
        {"kohinoor devanagari", {"inter", "liberation sans"}},
        {"geeza pro", {"inter", "liberation sans"}},
        {"hiragino sans", {"inter", "liberation sans"}},
        {"pingfang sc", {"inter", "liberation sans"}},
        {"pingfang tc", {"inter", "liberation sans"}},
        {"pingfang hk", {"inter", "liberation sans"}},
        {"apple sd gothic neo", {"inter", "liberation sans"}},
        {"academy engraved let", {"inter", "liberation sans"}},
        {"copperplate", {"inter", "liberation sans"}},
        {"avenir next condensed", {"liberation sans narrow", "inter"}},
        {"din condensed", {"liberation sans narrow", "inter"}},
        {"baskerville", {"gelasio", "liberation serif", "noto serif", "dejavu serif"}},
        {"palatino", {"gelasio", "liberation serif", "noto serif", "dejavu serif"}},
        {"didot", {"gelasio", "liberation serif", "noto serif", "dejavu serif"}},
        {"cochin", {"gelasio", "liberation serif", "noto serif", "dejavu serif"}},
        {"charter", {"gelasio", "liberation serif", "noto serif", "dejavu serif"}},
        {"hoefler text", {"gelasio", "liberation serif", "noto serif", "dejavu serif"}},
        {"iowan old style", {"gelasio", "liberation serif", "noto serif", "dejavu serif"}},
        {"bodoni 72", {"gelasio", "liberation serif", "noto serif", "dejavu serif"}},
        {"rockwell", {"gelasio", "liberation serif", "noto serif", "dejavu serif"}},
        {"superclarendon", {"gelasio", "liberation serif", "noto serif", "dejavu serif"}},
        {"american typewriter", {"gelasio", "liberation serif", "noto serif", "dejavu serif"}},
        {"times", {"gelasio", "liberation serif", "noto serif", "dejavu serif"}},
        {"chalkboard se", {"tapsim rounded", "inter"}},
        {"marker felt", {"tapsim rounded", "inter"}},
        {"noteworthy", {"tapsim rounded", "inter"}},
        {"chalkduster", {"tapsim rounded", "inter"}},
        {"bradley hand", {"tapsim rounded", "inter"}},
        {"snell roundhand", {"tapsim rounded", "inter"}},
        {"savoye let", {"tapsim rounded", "inter"}},
        {"party let", {"tapsim rounded", "inter"}},
        {"papyrus", {"tapsim rounded", "inter"}},
        {"zapfino", {"tapsim rounded", "inter"}},
        // For other scripts: the letters come from the fallback fonts below
        {"al nile", {"inter", "liberation sans"}},
        {"apple symbols", {"inter", "liberation sans"}},
        {"bangla sangam mn", {"inter", "liberation sans"}},
        {"damascus", {"inter", "liberation sans"}},
        {"devanagari sangam mn", {"inter", "liberation sans"}},
        {"diwan mishafi", {"inter", "liberation sans"}},
        {"euphemia ucas", {"inter", "liberation sans"}},
        {"farah", {"inter", "liberation sans"}},
        {"grantha sangam mn", {"inter", "liberation sans"}},
        {"gujarati sangam mn", {"inter", "liberation sans"}},
        {"gurmukhi mn", {"inter", "liberation sans"}},
        {"hiragino maru gothic pron", {"inter", "liberation sans"}},
        {"kailasa", {"inter", "liberation sans"}},
        {"kannada sangam mn", {"inter", "liberation sans"}},
        {"kefa", {"inter", "liberation sans"}},
        {"khmer sangam mn", {"inter", "liberation sans"}},
        {"kohinoor bangla", {"inter", "liberation sans"}},
        {"kohinoor gujarati", {"inter", "liberation sans"}},
        {"kohinoor telugu", {"inter", "liberation sans"}},
        {"lao sangam mn", {"inter", "liberation sans"}},
        {"malayalam sangam mn", {"inter", "liberation sans"}},
        {"mishafi", {"inter", "liberation sans"}},
        {"mukta mahee", {"inter", "liberation sans"}},
        {"myanmar sangam mn", {"inter", "liberation sans"}},
        {"noto nastaliq urdu", {"inter", "liberation sans"}},
        {"oriya sangam mn", {"inter", "liberation sans"}},
        {"pingfang mo", {"inter", "liberation sans"}},
        {"sinhala sangam mn", {"inter", "liberation sans"}},
        {"tamil sangam mn", {"inter", "liberation sans"}},
        {"telugu sangam mn", {"inter", "liberation sans"}},
        {"bodoni 72 oldstyle", {"gelasio", "liberation serif", "noto serif", "dejavu serif"}},
        {"bodoni 72 smallcaps", {"gelasio", "liberation serif", "noto serif", "dejavu serif"}},
        {"hiragino mincho pron", {"gelasio", "liberation serif", "noto serif", "dejavu serif"}},
        {"stix two text", {"gelasio", "liberation serif", "noto serif", "dejavu serif"}},
    };
    return t;
}
// Tried in this order for characters the chosen font lacks, then the rest.
// Chinese shapes come before Japanese ones, as on an iPhone set to English.
const char *const kFallback[] = {"inter", "noto sans", "noto sans cjk sc", "noto sans cjk jp", "noto looped thai", "noto sans arabic", "noto sans hebrew",
                                 "noto sans thai", "noto sans devanagari", "noto sans bengali", "noto sans tamil", "noto sans georgian", "noto sans armenian",
                                 "dejavu sans", "wenquanyi zen hei", "ipagothic"};
const char kEmoji[] = "noto color emoji";

class Manager;
// Changes to single letters' widths, in thousandths of an em, that bring Inter
// closer to the widths iOS gives whole strings. By cut (text, display).
struct LetterWidth { char16_t letter; short em[2]; };
const LetterWidth kLetters[] = {
#include "system_letter_widths.inc"
};
// The same for our rounded version of Inter and the rounded system font.
const LetterWidth kRoundedLetters[] = {
#include "rounded_letter_widths.inc"
};
bool is_rounded(const std::string &family) { return family.rfind("tapsim rounded", 0) == 0; }
// The font with those widths. Only the horizontal metrics table changes.
sk_sp<SkTypeface> with_letter_widths(const sk_sp<SkTypeface> &face, SkSpan<const LetterWidth> letters, bool display, SkFontMgr &loader) {
    int index = 0;
    auto stream = face->openStream(&index);
    if (!stream || index) return nullptr;
    auto data = SkData::MakeUninitialized(stream->getLength());
    auto *d = (uint8_t *)data->writable_data();
    const size_t size = data->size();
    if (stream->read(d, size) != size || size < 12) return nullptr;
    auto u16 = [&](size_t at) { return at + 2 <= size ? d[at] << 8 | d[at + 1] : 0; };
    auto u32 = [&](size_t at) { return (size_t)u16(at) << 16 | (size_t)u16(at + 2); };
    size_t hmtx = 0, hhea = 0;
    for (int i = 0, n = u16(4); i < n; i++) {
        const size_t at = 12 + 16 * (size_t)i;
        if (u32(at) == SkSetFourByteTag('h', 'm', 't', 'x')) hmtx = u32(at + 8);
        if (u32(at) == SkSetFourByteTag('h', 'h', 'e', 'a')) hhea = u32(at + 8);
    }
    const int count = hhea ? u16(hhea + 34) : 0;
    if (!hmtx || !count || hmtx + (size_t)count * 4 > size) return nullptr;
    const double em = face->getUnitsPerEm() / 1000.0;
    std::set<int> done;
    UErrorCode e = U_ZERO_ERROR;
    const UNormalizer2 *nfd = unorm2_getNFDInstance(&e);
    for (char16_t c = 0x20; c < 0x250; c++) {
        char16_t base = c, parts[8];
        UErrorCode bad = U_ZERO_ERROR;
        // An accented letter follows the plain one.
        if (c >= 0xC0 && U_SUCCESS(e) && unorm2_getRawDecomposition(nfd, c, parts, 8, &bad) > 0 && U_SUCCESS(bad)) base = parts[0];
        const int glyph = face->unicharToGlyph(c);
        if (!glyph || glyph >= count || !done.insert(glyph).second) continue;
        for (auto &l : letters) if (l.letter == base) {
            const size_t at = hmtx + 4 * (size_t)glyph;
            const int w = std::max(0, u16(at) + (int)std::lround(l.em[display] * em));
            d[at] = (uint8_t)(w >> 8); d[at + 1] = (uint8_t)w;
        }
    }
    return loader.makeFromData(data);
}

struct Registry {
    uint64_t changes = 0;  // whatever can make the same text look different
    std::map<int, int> tuned;
    // The face to use for "system" or "system-rounded" in place of an Inter face or our rounded one.
    int tuned_face(int face) {
        static const bool off = std::getenv("SIMRENDER_NO_SPACING") != nullptr;  // for fitting
        if (off) return face;
        auto known = tuned.find(face);
        if (known != tuned.end()) return known->second;
        Face f = faces[face];
        f.typeface = with_letter_widths(f.typeface, is_rounded(f.family) ? SkSpan<const LetterWidth>(kRoundedLetters) : SkSpan<const LetterWidth>(kLetters), f.family.ends_with(" display"), *loader);
        f.tuned = true;
        if (!f.typeface) return tuned[face] = face;
        faces.push_back(f);
        return tuned[face] = (int)faces.size() - 1;
    }
    std::vector<Face> faces;
    std::vector<int> fallback;
    std::string chinese = "noto sans cjk sc";  // for characters that several languages share
    sk_sp<SkFontMgr> loader = SkFontMgr_New_Custom_Empty();
    sk_sp<skia::textlayout::FontCollection> collection;
    bool scanned = false;

    // The PostScript names inside a variable font, which Skia doesn't tell: that of the font, and those of its weights.
    struct FontNames {
        std::string postscript;
        std::map<int, std::string> weights;
        // Named looks that differ in more than the weight, such as the filled icons of an icon font
        struct Look { std::string postscript; int weight; std::vector<SkFontArguments::VariationPosition::Coordinate> at; };
        std::vector<Look> looks;
        std::string of(int weight) const { auto it = weights.find(weight); return it == weights.end() ? "" : it->second; }
        explicit FontNames(const SkTypeface &tf) {
            auto names = tf.copyTableData(SkSetFourByteTag('n', 'a', 'm', 'e')), fvar = tf.copyTableData(SkSetFourByteTag('f', 'v', 'a', 'r'));
            auto u16 = [](const sk_sp<SkData> &d, size_t at) -> unsigned { return d && at + 2 <= d->size() ? d->bytes()[at] << 8 | d->bytes()[at + 1] : 0; };
            auto fixed = [&](size_t at) { return (int16_t)u16(fvar, at) + u16(fvar, at + 2) / 65536.0; };
            // Only plain letters matter here.
            auto text = [&](unsigned id) {
                std::string s;
                for (unsigned i = 0, n = u16(names, 2); i < n && s.empty() && id; i++) {
                    const size_t r = 6 + 12 * i, at = u16(names, 4) + u16(names, r + 10);
                    if (u16(names, r + 6) != id) continue;
                    const bool wide = u16(names, r) != 1;
                    for (size_t k = 0, len = u16(names, r + 8); k + wide < len; k += 1 + wide) {
                        const unsigned c = wide ? u16(names, at + k) : at + k < names->size() ? names->bytes()[at + k] : 0;
                        if (c > ' ' && c < 127) s += (char)c;
                    }
                }
                return s;
            };
            postscript = text(6);
            const size_t first = u16(fvar, 4), axes = u16(fvar, 8), axis = u16(fvar, 10), count = u16(fvar, 12), size = u16(fvar, 14);
            std::string prefix = text(25);
            if (prefix.empty()) prefix = text(16);
            if (prefix.empty()) prefix = text(1);
            for (size_t i = 0; i < count; i++) {
                const size_t at = first + axes * axis + i * size;
                int weight = 0;
                bool plain = true;  // everything but the weight as usual
                std::vector<SkFontArguments::VariationPosition::Coordinate> where;
                for (size_t a = 0; a < axes; a++) {
                    const size_t from = first + a * axis;
                    const double v = fixed(at + 4 + 4 * a);
                    where.push_back({(SkFourByteTag)(u16(fvar, from) << 16 | u16(fvar, from + 2)), (float)v});
                    if (u16(fvar, from) == ('w' << 8 | 'g') && u16(fvar, from + 2) == ('h' << 8 | 't')) weight = (int)std::lround(v);
                    else plain &= std::fabs(v - fixed(from + 8)) < 0.01;
                }
                std::string ps = size >= 6 + 4 * axes ? text(u16(fvar, at + 4 + 4 * axes)) : "";
                if (ps.empty()) if (auto style = text(u16(fvar, at)); !style.empty()) ps = prefix + "-" + style;
                if (ps.empty()) continue;
                if (!plain) looks.push_back({ps, weight ? weight : 400, std::move(where)});
                else if (weight) weights.emplace(weight, ps);
            }
        }
    };
    // Adds the weights of a variable font that its family doesn't have yet. False if the font has only one.
    bool add_weights(const sk_sp<SkTypeface> &tf, const char *name) {
        const auto wght = SkSetFourByteTag('w', 'g', 'h', 't');
        const int n = tf->getVariationDesignParameters({});
        std::vector<SkFontParameters::Variation::Axis> axes(std::max(0, n));
        if (n <= 0 || tf->getVariationDesignParameters(SkSpan(axes)) != n) return false;
        auto axis = std::find_if(axes.begin(), axes.end(), [&](auto &a) { return a.tag == wght; });
        if (axis == axes.end()) return false;
        const std::string family = lower(name);
        const bool italic = tf->fontStyle().slant() != SkFontStyle::kUpright_Slant;
        const FontNames own(*tf);
        for (int weight = 100; weight <= 900; weight += 100) {
            if (weight < axis->min || weight > axis->max) continue;
            if (std::any_of(faces.begin(), faces.end(), [&](auto &f) { return f.family == family && f.weight == weight && f.italic == italic; })) continue;
            // Strokes as dark as those of iOS's own Chinese, Japanese and Korean fonts, which stop at semibold. Measured on
            // the "weights" samples of test-apps/text-probe.
            const bool cjk = family.rfind("noto sans cjk", 0) == 0;
            const int drawn = !cjk ? weight : weight == 300 ? 318 : weight == 500 ? 448 : std::min(weight, 720);
            const SkFontArguments::VariationPosition::Coordinate at{wght, (float)drawn};
            auto face = tf->makeClone(SkFontArguments().setVariationDesignPosition({&at, 1}));
            if (!face) continue;
            // The font's own name belongs to its default weight. The others have names of their own in the file.
            std::string ps = weight == (int)std::lround(axis->def) ? own.postscript : own.of(weight);
            if (ps.empty() || std::any_of(faces.begin(), faces.end(), [&](auto &f) { return f.postscript == ps; })) ps = family + "-" + std::to_string(weight) + (italic ? "-italic" : "");
            faces.push_back({face, family, ps, name, weight, italic, true});
        }
        for (auto &look : own.looks) {
            if (std::any_of(faces.begin(), faces.end(), [&](auto &f) { return f.postscript == look.postscript; })) continue;
            auto face = tf->makeClone(SkFontArguments().setVariationDesignPosition({look.at.data(), (int)look.at.size()}));
            if (face) faces.push_back({face, family, look.postscript, name, look.weight, italic, false});
        }
        return true;
    }
    int add(sk_sp<SkData> data) {
        changes++;
        int added = 0;
        for (int index = 0; index < 64; index++) {
            auto tf = loader->makeFromData(data, index);
            if (!tf) break;
            SkString name, ps;
            tf->getFamilyName(&name);
            if (add_weights(tf, name.c_str())) { added++; continue; }
            tf->getPostScriptName(&ps);
            SkFontStyle st = tf->fontStyle();
            bool known = false;
            for (auto &f : faces) known |= !f.postscript.empty() && f.postscript == ps.c_str();
            if (!known) {
                faces.push_back({tf, lower(name.c_str()), ps.c_str(), name.c_str(), st.weight(),
                                 st.slant() != SkFontStyle::kUpright_Slant, st.width() == SkFontStyle::kNormal_Width});
            }
            added++;
        }
        if (added) { collection = nullptr; fallback.clear(); }
        return added;
    }
    int add_file(const std::filesystem::path &p) {
        auto data = SkData::MakeFromFileName(p.c_str());
        return data ? add(std::move(data)) : 0;
    }
    int add_directory(const std::filesystem::path &dir) {
        namespace fs = std::filesystem;
        std::vector<fs::path> files;
        std::error_code ec;
        for (fs::recursive_directory_iterator it(dir, fs::directory_options::skip_permission_denied, ec), end; !ec && it != end; it.increment(ec)) {
            std::string ext = lower(it->path().extension().c_str());
            if (ext == ".ttf" || ext == ".otf" || ext == ".ttc") files.push_back(it->path());
        }
        std::sort(files.begin(), files.end());  // the same order on every machine
        int n = 0;
        for (auto &f : files) n += add_file(f);
        return n;
    }
    void scan() {
        if (scanned) return;
        scanned = true;
        const char *env = std::getenv("SIMRENDER_FONT_PATH");
        std::string paths = env && *env ? env : "/usr/share/fonts:" SR_FONTS;  // the second fills gaps in the first
        for (size_t at = 0; at <= paths.size();) {
            size_t end = std::min(paths.find(':', at), paths.size());
            if (end > at) add_directory(paths.substr(at, end - at));
            at = end + 1;
        }
    }
    bool has(const std::string &family) {
        return std::any_of(faces.begin(), faces.end(), [&](auto &f) { return f.family == family; });
    }
    // Closest weight, using the CSS rule for ties; -1 if the family is absent.
    int match(const std::string &family, double weight, bool italic) {
        int best = -1;
        double best_score = 1e9;
        for (int i = 0; i < (int)faces.size(); i++) {
            auto &f = faces[i];
            if (f.family != family || f.tuned) continue;
            double d = f.weight - weight;
            double score = std::fabs(d) + ((weight > 500) == (d < 0) ? 0.5 : 0) + (f.italic != italic ? 2000 : 0) + (f.regular_width ? 0 : 1000);
            if (score < best_score) { best_score = score; best = i; }
        }
        return best;
    }
    std::string resolve(const std::string &family) {
        if (has(family)) return family;
        auto it = aliases().find(family);
        if (it != aliases().end()) for (auto *c : it->second) if (has(c)) return c;
        return "";
    }
    const std::vector<int> &fallback_faces() {
        if (!fallback.empty()) return fallback;
        std::set<std::string> seen;
        auto add_family = [&](const std::string &n) {
            if (n == kEmoji || !seen.insert(n).second) return;
            int i = match(n, 400, false);
            if (i >= 0) fallback.push_back(i);
        };
        for (auto *n : kFallback) {
            if (!std::strncmp(n, "noto sans cjk", 13)) add_family(chinese);
            add_family(n);
        }
        std::set<std::string> rest;
        for (auto &f : faces) if (!f.tuned) rest.insert(f.family);
        for (auto &n : rest) if (n.rfind("noto sans", 0) == 0) add_family(n);
        for (auto &n : rest) if (n.rfind("noto serif", 0) && n.rfind("unifont", 0)) add_family(n);
        for (auto &n : rest) add_family(n);
        int emoji = match(kEmoji, 400, false);  // last: it also has digits
        if (emoji >= 0) fallback.push_back(emoji);
        return fallback;
    }
};
Registry &registry() {
    static auto *r = [] {
        auto *made = new Registry;
        made->scan();
        return made;
    }();
    return *r;
}

class OneFace : public SkFontStyleSet {
public:
    explicit OneFace(sk_sp<SkTypeface> t) : t_(std::move(t)) {}
    int count() override { return t_ ? 1 : 0; }
    void getStyle(int, SkFontStyle *s, SkString *n) override { if (s && t_) *s = t_->fontStyle(); if (n) n->reset(); }
    sk_sp<SkTypeface> createTypeface(int) override { return t_; }
    sk_sp<SkTypeface> matchStyle(const SkFontStyle &) override { return t_; }
private:
    sk_sp<SkTypeface> t_;
};

// Shows the registry to SkParagraph. Called only under text_mutex().
class Manager : public SkFontMgr {
    int onCountFamilies() const override { return 0; }
    void onGetFamilyName(int, SkString *n) const override { n->reset(); }
    sk_sp<SkFontStyleSet> onCreateStyleSet(int) const override { return sk_make_sp<OneFace>(nullptr); }
    sk_sp<SkFontStyleSet> onMatchFamily(const char name[]) const override {
        int i = -1;
        if (name && !std::strncmp(name, "face#", 5)) i = std::atoi(name + 5);
        auto &r = registry();
        return sk_make_sp<OneFace>(i >= 0 && i < (int)r.faces.size() ? r.faces[i].typeface : nullptr);
    }
    sk_sp<SkTypeface> onMatchFamilyStyle(const char name[], const SkFontStyle &) const override {
        return onMatchFamily(name)->createTypeface(0);
    }
    sk_sp<SkTypeface> onMatchFamilyStyleCharacter(const char[], const SkFontStyle &style, const char *tags[], int count, SkUnichar c) const override {
        auto &r = registry();
        for (int i = 0; i < count; i++) {
            if (!std::strstr(tags[i], "Zsye")) continue;
            int e = r.match(kEmoji, 400, false);
            if (e >= 0 && r.faces[e].typeface->unicharToGlyph(c)) return r.faces[e].typeface;
        }
        for (int i : r.fallback_faces()) {
            if (!r.faces[i].typeface->unicharToGlyph(c)) continue;
            int m = r.match(r.faces[i].family, style.weight(), style.slant() != SkFontStyle::kUpright_Slant);
            return r.faces[m].typeface->unicharToGlyph(c) ? r.faces[m].typeface : r.faces[i].typeface;
        }
        return nullptr;
    }
    sk_sp<SkTypeface> onMakeFromData(sk_sp<SkData>, int) const override { return nullptr; }
    sk_sp<SkTypeface> onMakeFromStreamIndex(std::unique_ptr<SkStreamAsset>, int) const override { return nullptr; }
    sk_sp<SkTypeface> onMakeFromStreamArgs(std::unique_ptr<SkStreamAsset>, const SkFontArguments &) const override { return nullptr; }
    sk_sp<SkTypeface> onMakeFromFile(const char[], int) const override { return nullptr; }
    sk_sp<SkTypeface> onLegacyMakeTypeface(const char[], SkFontStyle) const override { return nullptr; }
};

// San Francisco's published proportions, per point. Text laid out with the
// stand-in font keeps iOS line heights: 17 pt gives 20.29.
constexpr double kAscent = 1950.0 / 2048, kDescent = 494.0 / 2048, kCap = 1443.0 / 2048, kXHeight = 1078.0 / 2048;

// Letter spacing that brings Inter to San Francisco's measured text widths.
// Digits have their own, because Inter's are narrower.
struct Spacing { double size; double em[5][2]; };  // the last weight, 800, only for the rounded font
const Spacing kSpacing[] = {
#include "system_font_spacing.inc"
};
const Spacing kRoundedSpacing[] = {
#include "rounded_font_spacing.inc"
};
void system_spacing(SkSpan<const Spacing> table, int weights, double size, double weight, double *other, double *digit) {
    static const bool off = std::getenv("SIMRENDER_NO_SPACING") != nullptr;  // for fitting
    if (off) return;
    const Spacing *a = table.data(), *end = a + table.size() - 1;
    while (a < end && a[1].size <= size) a++;
    const Spacing *b = a < end ? a + 1 : a;
    // The text and display cuts meet at 20 pt; do not blend across them.
    if (a->size < 20 && b->size >= 20) b = a;
    double u = b == a ? 0 : std::clamp((size - a->size) / (b->size - a->size), 0.0, 1.0);
    double w = std::clamp((weight - 400) / 100, 0.0, weights - 1.0), out[2];
    int i = std::min(weights - 2, (int)w);
    for (int k = 0; k < 2; k++) {
        auto at = [&](const Spacing *s) { return s->em[i][k] + (s->em[i + 1][k] - s->em[i][k]) * (w - i); };
        out[k] = at(a) + (at(b) - at(a)) * u;
    }
    *other = out[0] * size;
    *digit = out[1] * size;
}

// The compressed, condensed and expanded fonts have the letter widths of 17 points (scripts/make-width-fonts.py). Small text is
// spaced wider and large text tighter, by the same part of its size in every width. Measured at 12, 17 and 34 points.
double width_spacing(double size) {
    static const double at[][2] = {{11, .030}, {12, .0258}, {13, .0193}, {15, .010}, {17, 0}, {20, -.004}, {28, -.017}, {34, -.0225}};
    if (size <= at[0][0]) return at[0][1] * size;
    for (size_t i = 1; i < std::size(at); i++)
        if (size <= at[i][0]) return (at[i - 1][1] + (at[i][1] - at[i - 1][1]) * (size - at[i - 1][0]) / (at[i][0] - at[i - 1][0])) * size;
    return std::end(at)[-1][1] * size;
}

// Equal-width digits.
struct EqualDigits { double size; double em[4]; };
const EqualDigits kEqualDigits[] = {
#include "system_equal_digits.inc"
};
double equal_digit_width(double size, double weight) {
    const EqualDigits *a = kEqualDigits, *end = std::end(kEqualDigits) - 1;
    while (a < end && a[1].size <= size) a++;
    const EqualDigits *b = a < end && !(a->size < 20 && a[1].size >= 20) ? a + 1 : a;
    const double u = b == a ? 0 : std::clamp((size - a->size) / (b->size - a->size), 0.0, 1.0), w = std::clamp((weight - 400) / 100, 0.0, 3.0);
    const int i = std::min(2, (int)w);
    auto at = [&](const EqualDigits *s) { return s->em[i] + (s->em[i + 1] - s->em[i]) * (w - i); };
    return (at(a) + (at(b) - at(a)) * u) * size;
}

SrFont *make(int face, const std::string &family, double size, double weight, bool italic) {
    auto &r = registry();
    const bool plain = family == "system" && face >= 0 && r.faces[face].family.rfind("inter", 0) == 0;
    const bool rounded = family == "system-rounded" && face >= 0 && is_rounded(r.faces[face].family);
    if (plain || rounded) face = r.tuned_face(face);
    auto *f = new SrFont;
    f->face = face;
    f->typeface = face >= 0 ? r.faces[face].typeface : SkTypeface::MakeEmpty();
    f->family = family;
    f->size = size;
    f->weight = weight;
    f->italic = italic;
    SkFontMetrics m;
    SkFont probe(f->typeface, (float)size);
    probe.setHinting(SkFontHinting::kNone);
    probe.getMetrics(&m);
    auto &o = f->metrics;
    o.size = size;
    o.underline_position = m.fUnderlinePosition ? m.fUnderlinePosition : size * 0.1;
    o.underline_thickness = m.fUnderlineThickness ? m.fUnderlineThickness : size * 0.05;
    if (family.rfind("system", 0) == 0) {
        // Match capital height to San Francisco's.
        if (family != "system-mono" && m.fCapHeight > 0) f->draw_scale = kCap * size / m.fCapHeight;
        if (plain) system_spacing(kSpacing, 4, size, weight, &f->tracking, &f->digit_tracking);
        if (rounded) system_spacing(kRoundedSpacing, 5, size, weight, &f->tracking, &f->digit_tracking);
        if (family == "system-compressed" || family == "system-condensed" || family == "system-expanded") f->tracking = f->digit_tracking = width_spacing(size);
        o.ascent = kAscent * size;
        o.descent = kDescent * size;
        o.cap_height = kCap * size;
        o.x_height = kXHeight * size;
    } else {
        o.ascent = -m.fAscent;
        o.descent = m.fDescent;
        o.leading = std::max(0.f, m.fLeading);
        o.cap_height = m.fCapHeight;
        o.x_height = m.fXHeight;
    }
    return f;
}
size_t copy_name(const std::string &s, char *buf, size_t cap) {
    if (buf && cap) {
        size_t n = std::min(cap - 1, s.size());
        std::memcpy(buf, s.data(), n);
        buf[n] = 0;
    }
    return s.size();
}
}  // namespace

sk_sp<skia::textlayout::FontCollection> fonts::collection() {
    auto &r = registry();
    if (!r.collection) {
        r.collection = sk_make_sp<skia::textlayout::FontCollection>();
        r.collection->setDefaultFontManager(sk_make_sp<Manager>());
        // Layouts are kept by their owners; the cache would only add memory.
        r.collection->getParagraphCache()->turnOn(false);
    }
    return r.collection;
}
const SrFont *fonts::drawn_font(const SkTypeface *t, float drawn, const SrFont &wanted) {
    if (t->uniqueID() == wanted.typeface->uniqueID() && drawn == (float)(wanted.size * wanted.draw_scale)) return &wanted;
    static auto *made = new std::map<std::tuple<uint32_t, float, double>, Ref<SrFont>>;
    auto &f = (*made)[{t->uniqueID(), drawn, wanted.size}];
    if (!f) {
        auto &faces = registry().faces;
        int i = 0;
        while (i < (int)faces.size() && faces[i].typeface->uniqueID() != t->uniqueID()) i++;
        if (i == (int)faces.size()) return &wanted;
        SrFont *n = make(i, faces[i].family, wanted.size, faces[i].weight, faces[i].italic);
        n->draw_scale = drawn / wanted.size;
        f = Ref<SrFont>::adopt(n);
    }
    return f.get();
}
uint32_t fonts::face_id(int face) { return registry().faces[face].typeface->uniqueID(); }
int fonts::text_face(int32_t c, double weight, bool italic) {
    auto &r = registry();
    const int emoji = emoji_face();
    for (int i : r.fallback_faces()) {
        if (i == emoji || !r.faces[i].typeface->unicharToGlyph(c)) continue;
        int m = r.match(r.faces[i].family, weight, italic);
        return r.faces[m].typeface->unicharToGlyph(c) ? m : i;
    }
    return -1;
}
int fonts::emoji_face() { return registry().match(kEmoji, 400, false); }
SkString fonts::exact_family(int face) { return SkStringPrintf("face#%d", face); }

SkFont SrFont::skfont() const {
    SkFont f(typeface, (float)(size * draw_scale));
    f.setHinting(SkFontHinting::kNone);
    f.setSubpixel(true);
    f.setEdging(SkFont::Edging::kAntiAlias);
    f.setLinearMetrics(true);
    return f;
}

uint64_t font_changes() { return registry().changes; }
int32_t sr_fonts_register_file(const char *path) { Lock l(text_mutex()); return path ? registry().add_file(path) : 0; }
int32_t sr_fonts_register_directory(const char *path) { Lock l(text_mutex()); return path ? registry().add_directory(path) : 0; }
void sr_fonts_set_language(const char *tag) {
    Lock l(text_mutex());
    const std::string t = lower(tag ? tag : "");
    registry().changes++;
    hyphen::set_language(t);
    auto starts = [&](const char *s) { return t.rfind(s, 0) == 0; };
    std::string f = starts("ja") ? "noto sans cjk jp" : starts("ko") ? "noto sans cjk kr" : starts("zh-hk") || starts("zh-hant-hk") ? "noto sans cjk hk"
                  : starts("zh-hant") || starts("zh-tw") ? "noto sans cjk tc" : "noto sans cjk sc";
    auto &r = registry();
    if (r.chinese == f) return;
    r.chinese = f;
    r.fallback.clear();
    r.collection = nullptr;
}
int32_t sr_fonts_register_data(const void *d, size_t n) { Lock l(text_mutex()); return d && n ? registry().add(SkData::MakeWithCopy(d, n)) : 0; }
bool sr_font_family_exists(const char *family) { Lock l(text_mutex()); return !registry().resolve(lower(family)).empty(); }
void sr_fonts_prepare(void) {
    static std::once_flag once;
    std::call_once(once, [] { std::thread([] { registry(); }).detach(); });  // whoever needs a font meanwhile waits for it
}
void sr_fonts_visit_families(void (*visit)(void *, const char *), void *user) {
    std::set<std::string> names;
    {
        Lock l(text_mutex());
        for (auto &f : registry().faces) if (!f.tuned) names.insert(f.display);
    }
    if (visit) for (auto &n : names) visit(user, n.c_str());
}

SrFont *sr_font_create(const char *family, double size, double weight, bool italic) {
    Lock l(text_mutex());
    auto &r = registry();
    if (!(size > 0)) size = 17;
    if (!(weight > 0)) weight = 400;
    std::string name = lower(family), real = r.resolve(name);
    if (real.empty()) { name = "system"; real = r.resolve(name); }
    // Like San Francisco, the stand-in has separate text and display cuts.
    if (name == "system" && real == "inter" && size >= 20 && r.has("inter display")) real = "inter display";
    if (name == "system-rounded" && real == "tapsim rounded" && size >= 20 && r.has("tapsim rounded display")) real = "tapsim rounded display";
    return make(r.match(real, weight, italic), name, size, weight, italic);
}
// The names of single fonts that iOS brings, such as "HelveticaNeue-CondensedBold": a family from `aliases` without spaces, and a style.
static SrFont *ios_font(const char *ps, double size) {
    std::string name = lower(ps), style;
    if (const size_t dash = name.find('-'); dash != std::string::npos) { style = name.substr(dash + 1); name.resize(dash); }
    auto cut = [](std::string &t, const char *end) { const size_t n = strlen(end); if (t.size() > n && t.compare(t.size() - n, n, end) == 0) t.resize(t.size() - n); };
    cut(style, "mt");
    if (name.rfind("damascus", 0) == 0 && name.size() > 8) { style = name.substr(8); name.resize(8); }  // DamascusBold, without a dash
    static const std::map<std::string, const char *> odd = {{"arialmt", "arial"}, {"timesnewromanpsmt", "times new roman"}, {"timesnewromanps", "times new roman"},
        {"couriernewpsmt", "courier new"}, {"couriernewps", "courier new"}, {"trebuchet", "trebuchet ms"}, {"arialroundedmtbold", "arial rounded mt bold"}, {"markerfelt", "marker felt"},
        {"bodonisvtytwoitctt", "bodoni 72"}, {"hoeflertext", "hoefler text"}, {"bradleyhanditctt", "bradley hand"}, {"rockwell", "rockwell"},
        {"hiraminpron", "hiragino mincho pron"}, {"hiramarupron", "hiragino maru gothic pron"}, {"bodonisvtytwoositctt", "bodoni 72 oldstyle"}, {"bodonisvtytwoscitctt", "bodoni 72 smallcaps"}};
    std::string family;
    if (auto it = odd.find(name); it != odd.end()) family = it->second;
    else for (auto &a : aliases()) {
        std::string plain;
        for (char c : a.first) if (c != ' ') plain += c;
        if (plain == name && a.first.rfind("system", 0) != 0) family = a.first;
    }
    if (family.empty()) return nullptr;
    // The longer words first: "demibold" also has "bold" in it
    static const std::pair<const char *, int> words[] = {{"ultralight", 100}, {"thin", 200}, {"light", 300}, {"book", 400}, {"roman", 400}, {"regular", 400}, {"medium", 500}, {"demibold", 600},
        {"semibold", 600}, {"extrabold", 800}, {"bold", 700}, {"heavy", 800}, {"extrablack", 900}, {"black", 900}, {"wide", 700}, {"w3", 300}, {"w4", 400}, {"w6", 600}, {"w7", 700}};
    int weight = family == "arial rounded mt bold" ? 700 : 400;
    bool italic = false, known = true;
    while (!style.empty()) {
        size_t used = 0;
        for (auto w : {"italic", "oblique", "ital"}) if (!used && style.rfind(w, 0) == 0) { italic = true; used = strlen(w); }
        for (auto w : {"condensed", "extra"}) if (!used && style.rfind(w, 0) == 0 && style != "extrabold" && style != "extrablack") used = strlen(w);
        for (auto &w : words) if (!used && style.rfind(w.first, 0) == 0) { weight = w.second; used = strlen(w.first); }
        if (!used) { known = false; break; }
        style.erase(0, used);
    }
    return known ? sr_font_create(family.c_str(), size, weight, italic) : nullptr;
}
SrFont *sr_font_create_postscript(const char *ps, double size) {
    Lock l(text_mutex());
    auto &r = registry();
    if (ps) for (int i = 0; i < (int)r.faces.size(); i++) {
        auto &f = r.faces[i];
        if (f.postscript == ps) return make(i, f.family, size > 0 ? size : 17, f.weight, f.italic);
    }
    SrFont *f = ps ? ios_font(ps, size > 0 ? size : 17) : nullptr;
    if (f) f->asked = ps;
    return f;
}
static SrFont *copy(const SrFont *f) {
    auto *r = new SrFont;
    r->face = f->face; r->typeface = f->typeface; r->family = f->family; r->asked = f->asked;
    r->size = f->size; r->weight = f->weight; r->italic = f->italic;
    r->draw_scale = f->draw_scale; r->tracking = f->tracking; r->digit_tracking = f->digit_tracking; r->own_digit_tracking = f->own_digit_tracking;
    r->equal_digits = f->equal_digits; r->features = f->features;
    r->metrics = f->metrics;
    return r;
}
static double width_alone(const SrFont *f, uint32_t c) {
    char16_t u[2]; int n = 0;
    U16_APPEND_UNSAFE(u, n, c);
    SrTextAttributes a = sr_text_attributes_default();
    a.font = f;
    SrText *t = sr_text_create();
    const SkString utf8 = SkUnicode::convertUtf16ToUtf8(std::u16string(u, n));
    sr_text_append(t, utf8.c_str(), utf8.size(), &a);
    SrTextLayout *l = sr_text_layout_create(t, nullptr);
    const double w = sr_text_layout_size(l).width;
    sr_release(l); sr_release(t);
    return w;
}
static void make_digits_equal(SrFont *r) {
    if (r->equal_digits) return;
    r->own_digit_tracking = r->digit_tracking;
    // The font's own equal-width digits. Another font is measured, because layouts are kept for each font and this one still changes.
    SrFont *measured = copy(r);
    measured->equal_digits = -1;
    r->equal_digits = width_alone(measured, '0');
    sr_release(measured);
    if (r->digit_tracking) {  // the stand-in for San Francisco
        const double want = equal_digit_width(r->size, r->weight);
        r->digit_tracking += want - r->equal_digits;
        r->equal_digits = want;
    }
}
SrFont *sr_font_copy_monospaced_digits(const SrFont *f) {
    if (!f) return nullptr;
    Lock l(text_mutex());
    SrFont *r = copy(f);
    make_digits_equal(r);
    return r;
}
SrFont *sr_font_copy_with_features(const SrFont *f, const char *const *tags, const int32_t *values, int32_t count) {
    if (!f) return nullptr;
    Lock l(text_mutex());
    SrFont *r = copy(f);
    int equal = -1;
    for (int i = 0; tags && values && i < count; i++) {
        if (!tags[i] || strlen(tags[i]) != 4) continue;
        if (strcmp(tags[i], "tnum") == 0) equal = values[i] != 0;
        else r->features[tags[i]] = std::max(values[i], 0);
    }
    // Other shapes of the digits can have other widths.
    if (r->equal_digits) { if (equal < 0) equal = 1; r->digit_tracking = r->own_digit_tracking; r->equal_digits = 0; }
    if (equal > 0) make_digits_equal(r);
    return r;
}
SrFontMetrics sr_font_metrics(const SrFont *f) { return f ? f->metrics : SrFontMetrics{}; }
double sr_font_weight(const SrFont *f) { return f ? f->weight : 0; }
bool sr_font_is_italic(const SrFont *f) { return f && f->italic; }
size_t sr_font_family_name(const SrFont *f, char *buf, size_t cap) {
    if (!f) return copy_name("", buf, cap);
    Lock l(text_mutex());
    bool alias = f->family.rfind("system", 0) == 0 || f->face < 0;
    return copy_name(alias ? f->family : registry().faces[f->face].display, buf, cap);
}
size_t sr_font_postscript_name(const SrFont *f, char *buf, size_t cap) {
    Lock l(text_mutex());
    return copy_name(f && !f->asked.empty() ? f->asked : f && f->face >= 0 ? registry().faces[f->face].postscript : "", buf, cap);
}
bool sr_font_glyphs(const SrFont *f, const uint16_t *u, uint16_t *g, int32_t n) {
    if (!f || !u || !g) return false;
    bool all = true;
    for (int i = 0; i < n; i++) {
        SkUnichar c = u[i];
        bool pair = (c & 0xFC00) == 0xD800 && i + 1 < n && (u[i + 1] & 0xFC00) == 0xDC00;
        if (pair) c = 0x10000 + ((c - 0xD800) << 10) + (u[i + 1] - 0xDC00);
        g[i] = f->typeface->unicharToGlyph(c);
        all &= g[i] != 0;
        if (pair) g[++i] = 0;
    }
    return all;
}
void sr_font_advances(const SrFont *f, const uint16_t *g, double *out, int32_t n) {
    if (!f || !g || !out || n <= 0) return;
    std::vector<float> w(n);
    f->skfont().getWidths({g, (size_t)n}, w);
    uint16_t digits[10];
    for (int i = 0; i < 10; i++) digits[i] = f->typeface->unicharToGlyph('0' + i);
    for (int i = 0; i < n; i++) {
        bool digit = std::find(digits, digits + 10, g[i]) != digits + 10;
        out[i] = digit && f->equal_digits > 0 ? f->equal_digits : w[i] + (w[i] <= 0 ? 0 : digit ? f->digit_tracking : f->tracking);
    }
    if (f->features.empty()) return;
    // A feature can put another shape in a letter's place. The layout knows which, and how wide it is.
    Lock l(text_mutex());
    if (f->shaped.empty())
        for (auto r : {std::pair(0x21, 0x24F), std::pair(0x370, 0x52F), std::pair(0x2010, 0x205E), std::pair(0x20A0, 0x20BF)})
            for (int c = r.first; c <= r.second; c++)
                if (const uint16_t own = f->typeface->unicharToGlyph(c)) f->shaped.try_emplace(own, -(double)c);  // worked out when asked for
    for (int i = 0; i < n; i++) {
        auto at = f->shaped.find(g[i]);
        if (at == f->shaped.end() || w[i] <= 0) continue;
        if (at->second < 0) at->second = width_alone(f, (uint32_t)-at->second);
        out[i] = at->second;
    }
}
SrPath *sr_font_copy_glyph_path(const SrFont *f, uint16_t glyph) {
    auto *r = new SrPath;
    if (f) if (auto p = f->skfont().getPath(glyph)) r->b = SkPathBuilder(*p);
    return r;
}
