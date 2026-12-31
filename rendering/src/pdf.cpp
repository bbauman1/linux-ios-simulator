// PDF files, written by Skia's own PDF code. Skia is built without that part, so CMakeLists.txt compiles it into this library.
#include "internal.h"

#include <dlfcn.h>
#include <hb-subset.h>
#include <hb-ot.h>
#include <hb.h>

#include <ctime>
#include <functional>
#include <unordered_set>
#include <vector>

#include "include/codec/SkCodec.h"
#include "include/codec/SkJpegDecoder.h"
#include "include/core/SkAnnotation.h"
#include "include/core/SkStream.h"
#include "include/docs/SkPDFDocument.h"
#include "include/encode/SkJpegEncoder.h"
#include "include/utils/SkNoDrawCanvas.h"
#include "src/pdf/SkPDFDocumentPriv.h"
#include "src/pdf/SkPDFFont.h"
#include "src/pdf/SkPDFGlyphUse.h"
#include "src/text/GlyphRun.h"
#include "src/pdf/SkPDFSubsetFont.h"

// Fonts keep other shapes of a letter, such as the colon between digits, without saying which letter they stand for.
// Without this, copied text lacks them.
static void name_alternates(const SkTypeface &typeface, std::vector<SkUnichar> &letters) {
    for (SkUnichar &c : letters) if (c >= 0xE000 && c < 0xF900) c = 0;  // the font's own numbers for them
    int index = 0;
    auto stream = typeface.openStream(&index);
    if (!stream) return;
    auto bytes = SkData::MakeFromStream(stream.get(), stream->getLength());
    if (!bytes) return;
    hb_blob_t *blob = hb_blob_create((const char *)bytes->data(), (unsigned)bytes->size(), HB_MEMORY_MODE_READONLY, nullptr, nullptr);
    hb_face_t *face = hb_face_create(blob, (unsigned)index);
    hb_set_t *found = hb_set_create();
    unsigned lookups = hb_ot_layout_table_get_lookup_count(face, HB_OT_TAG_GSUB);
    for (SkUnichar c = 0x21; c < 0x250; c++) {
        SkGlyphID glyph = typeface.unicharToGlyph(c);
        if (!glyph) continue;
        for (unsigned l = 0; l < lookups; l++) {
            hb_set_clear(found);
            hb_set_add(found, glyph);
            hb_ot_layout_lookup_substitute_closure(face, l, found);
            for (hb_codepoint_t g = HB_SET_VALUE_INVALID; hb_set_next(found, &g);)
                if (g < letters.size() && !letters[g]) letters[g] = c;
        }
    }
    hb_set_destroy(found);
    hb_face_destroy(face);
    hb_blob_destroy(blob);
}
// Sees which fonts a page uses.
struct FontFinder : SkNoDrawCanvas {
    SkPDFDocument *document;
    std::unordered_set<SkTypefaceID> &known;
    FontFinder(int w, int h, SkPDFDocument *d, std::unordered_set<SkTypefaceID> &k) : SkNoDrawCanvas(w, h), document(d), known(k) {}
    void onDrawPicture(const SkPicture *p, const SkMatrix *m, const SkPaint *paint) override { SkCanvas::onDrawPicture(p, m, paint); }
    void onDrawDrawable(SkDrawable *d, const SkMatrix *m) override { SkCanvas::onDrawDrawable(d, m); }
    void onDrawTextBlob(const SkTextBlob *b, SkScalar x, SkScalar y, const SkPaint &p) override { SkCanvas::onDrawTextBlob(b, x, y, p); }
    void onDrawGlyphRunList(const sktext::GlyphRunList &list, const SkPaint &) override {
        for (auto &run : list) {
            const SkTypeface *t = run.font().getTypeface();
            if (!t || !known.insert(t->uniqueID()).second) continue;
            SkPDFFont::GetUnicodeMap(*t, document);
            name_alternates(*t, *document->fToUnicodeMap.find(t->uniqueID()));
        }
    }
};

struct SrPdf {
    std::unordered_set<SkTypefaceID> fonts;
    SkDynamicMemoryWStream file;
    sk_sp<SkDocument> document;
    std::vector<std::function<void(SkCanvas *)>> notes;  // links and destinations of the next page
    int pages = 0;
};

static std::unique_ptr<SkCodec> read_jpeg(sk_sp<const SkData> data) { return SkJpegDecoder::Decode(SkData::MakeWithCopy(data->data(), data->size()), nullptr); }
static bool write_jpeg(SkWStream *to, const SkPixmap &pixels, int quality) {
    SkJpegEncoder::Options options;
    options.fQuality = quality;
    return SkJpegEncoder::Encode(to, pixels, options);
}

SrPdf *sr_pdf_create(const char *title, const char *author, const char *subject, const char *keywords, const char *creator) {
    auto *p = new SrPdf;
    SkPDF::Metadata about;
    about.fTitle = title ? title : "";
    about.fAuthor = author ? author : "";
    about.fSubject = subject ? subject : "";
    about.fKeywords = keywords ? keywords : "";
    about.fCreator = creator ? creator : "";
    about.fProducer = "tapsim";
    time_t now = time(nullptr);
    tm utc{};
    gmtime_r(&now, &utc);
    about.fCreation = {0, (uint16_t)(utc.tm_year + 1900), (uint8_t)(utc.tm_mon + 1), (uint8_t)utc.tm_wday, (uint8_t)utc.tm_mday,
                       (uint8_t)utc.tm_hour, (uint8_t)utc.tm_min, (uint8_t)utc.tm_sec};
    about.fModified = about.fCreation;
    about.fRasterDPI = 216;
    about.jpegDecoder = read_jpeg;
    about.jpegEncoder = write_jpeg;
    p->document = SkPDF::MakeDocument(&p->file, about);
    return p;
}
static sk_sp<SkData> text(const char *s) { return SkData::MakeWithCString(s ? s : ""); }
void sr_pdf_link(SrPdf *p, SrRect r, const char *url) {
    p->notes.push_back([r, t = text(url)](SkCanvas *c) { SkAnnotateRectWithURL(c, sk(r), t.get()); });
}
void sr_pdf_link_to_destination(SrPdf *p, SrRect r, const char *name) {
    p->notes.push_back([r, t = text(name)](SkCanvas *c) { SkAnnotateLinkToDestination(c, sk(r), t.get()); });
}
void sr_pdf_destination(SrPdf *p, SrPoint at, const char *name) {
    p->notes.push_back([at, t = text(name)](SkCanvas *c) { SkAnnotateNamedDestination(c, sk(at), t.get()); });
}
void sr_pdf_add_page(SrPdf *p, const SrPicture *drawn, SrSize size) {
    std::lock_guard lock(text_mutex());  // fonts are read here
    if (drawn) FontFinder((int)size.width + 1, (int)size.height + 1, static_cast<SkPDFDocument *>(p->document.get()), p->fonts).drawPicture(drawn->picture);
    SkCanvas *c = p->document->beginPage((float)size.width, (float)size.height);
    if (drawn) c->drawPicture(drawn->picture);
    for (auto &note : p->notes) note(c);
    p->notes.clear();
    p->document->endPage();
    p->pages++;
}
bool sr_pdf_finish(SrPdf *p, void (*write)(void *user, const void *bytes, size_t count), void *user) {
    bool any = p->pages > 0;
    if (any) {
        {
            std::lock_guard lock(text_mutex());
            p->document->close();
        }
        auto data = p->file.detachAsData();
        write(user, data->data(), data->size());
    }
    delete p;
    return any;
}

// Skia calls this for the letters that a file needs from a font. The library for it is optional: without it, whole fonts are
// embedded. (The system font is variable, which PDF doesn't know. Skia writes its letters as shapes that still are text.)
sk_sp<SkData> SkPDFSubsetFont(const SkTypeface &typeface, const SkPDFGlyphUse &used) {
    static void *library = dlopen("libharfbuzz-subset.so.0", RTLD_NOW | RTLD_LOCAL);
    if (!library) return nullptr;
    static auto make = (decltype(&hb_subset_input_create_or_fail))dlsym(library, "hb_subset_input_create_or_fail");
    static auto destroy = (decltype(&hb_subset_input_destroy))dlsym(library, "hb_subset_input_destroy");
    static auto glyphs = (decltype(&hb_subset_input_glyph_set))dlsym(library, "hb_subset_input_glyph_set");
    static auto set_flags = (decltype(&hb_subset_input_set_flags))dlsym(library, "hb_subset_input_set_flags");
    static auto subset = (decltype(&hb_subset_or_fail))dlsym(library, "hb_subset_or_fail");
    if (!make || !destroy || !glyphs || !set_flags || !subset) return nullptr;
    int index = 0;
    auto stream = typeface.openStream(&index);
    if (!stream) return nullptr;
    auto bytes = SkData::MakeFromStream(stream.get(), stream->getLength());
    if (!bytes) return nullptr;
    hb_blob_t *blob = hb_blob_create((const char *)bytes->data(), (unsigned)bytes->size(), HB_MEMORY_MODE_READONLY, nullptr, nullptr);
    hb_face_t *face = hb_face_create(blob, (unsigned)index), *small = nullptr;
    if (hb_subset_input_t *input = hb_face_get_glyph_count(face) ? make() : nullptr) {
        used.getSetValues([&](unsigned glyph) { hb_set_add(glyphs(input), glyph); });
        set_flags(input, HB_SUBSET_FLAGS_RETAIN_GIDS | (used.has(0) ? HB_SUBSET_FLAGS_NOTDEF_OUTLINE : 0));
        small = subset(face, input);
        destroy(input);
    }
    sk_sp<SkData> result;
    if (small) {
        hb_blob_t *made = hb_face_reference_blob(small);
        unsigned length = 0;
        const char *data = hb_blob_get_data(made, &length);
        if (data && length) result = SkData::MakeWithCopy(data, length);
        hb_blob_destroy(made);
        hb_face_destroy(small);
    }
    hb_face_destroy(face);
    hb_blob_destroy(blob);
    return result;
}
bool SkPDFCanSubsetTableBasedFonts() { return false; }
