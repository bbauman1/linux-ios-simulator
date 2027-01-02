// Images and drawing contexts.
#include "internal.h"
#include "heif.h"
#include "frame.h"
#include "glass.h"

#include "include/utils/SkNWayCanvas.h"
#include "include/core/SkBBHFactory.h"
#include "include/core/SkBitmap.h"
#include "include/core/SkDrawable.h"
#include "include/core/SkGraphics.h"
#include "include/codec/SkCodec.h"
#include "include/codec/SkJpegDecoder.h"
#include "include/codec/SkPngDecoder.h"
#include "include/codec/SkWebpDecoder.h"
#include "include/effects/SkGradient.h"
#include "include/effects/SkImageFilters.h"
#include "include/effects/SkLumaColorFilter.h"
#include "include/effects/SkRuntimeEffect.h"
#include "src/core/SkBitmapCache.h"
#include "src/core/SkCanvasPriv.h"
#include "src/core/SkChecksum.h"
#include "src/core/SkMipmap.h"
#include "src/image/SkImage_Base.h"
#include "src/shaders/SkShaderBase.h"
#include "include/encode/SkJpegEncoder.h"
#include "include/encode/SkPngEncoder.h"

#include <deque>
#include <thread>
#include <algorithm>
#include <array>
#include <cmath>
#include <chrono>
#include <list>
#include <mutex>

// Without this Skia draws with its slowest code, whatever the CPU can do.
[[maybe_unused]] static const bool ready = (SkGraphics::Init(), true);

static float deg(double r) { return (float)(r * 180 / 3.14159265358979323846); }

// ----------------------------------------------------------------- images
static SkImageInfo rgba_info(int w, int h, bool premul = true) {
    return SkImageInfo::Make(w, h, kRGBA_8888_SkColorType, premul ? kPremul_SkAlphaType : kUnpremul_SkAlphaType, SkColorSpace::MakeSRGB());
}
sk_sp<SkSurface> make_surface(int w, int h) {
    if (w <= 0 || h <= 0 || w > 32767 || h > 32767) return nullptr;
    // Greyscale antialiasing without Skia's contrast boost, like iOS text.
    SkSurfaceProps props(0, kUnknown_SkPixelGeometry, 0.0f, 1.0f);
    return SkSurfaces::Raster(rgba_info(w, h), &props);
}
sk_sp<SkSurface> surface_on(void *pixels, int w, int h, int64_t stride) {
    if (!pixels || w <= 0 || h <= 0 || w > 32767 || h > 32767 || stride < (int64_t)w * 4 || stride % 4) return nullptr;
    SkSurfaceProps props(0, kUnknown_SkPixelGeometry, 0.0f, 1.0f);
    return SkSurfaces::WrapPixels(rgba_info(w, h), pixels, (size_t)stride, &props);
}
SrImage *wrap_image(sk_sp<SkImage> i, double scale) {
    if (!i) return nullptr;
    auto *r = new SrImage;
    r->image = std::move(i);
    r->scale = scale > 0 ? scale : 1;
    return r;
}

// Copies a row as RGBA. What comes back has 255 in its highest byte if the whole row is solid.
__attribute__((target_clones("arch=x86-64-v3", "default"))) static uint32_t copy_row(const uint8_t *in, uint32_t *out, int w, SrPixelFormat format) {
    uint32_t v, all = ~0u;
    // One loop for each kind, so that the compiler can do many pixels at once.
#define SR_EACH(to) for (int x = 0; x < w; x++) { std::memcpy(&v, in + (size_t)x * 4, 4); out[x] = (to); }
    switch ((int)format) {
        case SR_PIXELS_RGBX: SR_EACH(v | 0xff000000u) break;
        case SR_PIXELS_BGRA: SR_EACH((v & 0xff00ff00u) | (v & 255) << 16 | (v >> 16 & 255)) break;
        case SR_PIXELS_BGRX: SR_EACH((v & 0xff00u) | (v & 255) << 16 | (v >> 16 & 255) | 0xff000000u) break;
        case SR_PIXELS_GRAY: for (int x = 0; x < w; x++) out[x] = in[x] * 0x010101u | 0xff000000u; break;
        case SR_PIXELS_ALPHA: for (int x = 0; x < w; x++) out[x] = (uint32_t)in[x] << 24; break;
        default: std::memcpy(out, in, (size_t)w * 4);
    }
#undef SR_EACH
    for (int x = 0; x < w; x++) all &= out[x];
    return all;
}
static SrImage *copy_pixels(const void *px, int32_t w, int32_t h, int64_t stride, SrPixelFormat format, bool premul, double scale) {
    if (!px || w <= 0 || h <= 0 || stride < (int64_t)w * (format == SR_PIXELS_GRAY || format == SR_PIXELS_ALPHA ? 1 : 4)) return nullptr;
    // Pictures as large as the screen can come 60 times a second, from Metal or a video. So all cores copy, into a kept buffer.
    const size_t width = (size_t)w * 4, rows = std::max<size_t>(1, (256 << 10) / width);
    auto *copy = (uint8_t *)sk_malloc_canfail(width, (size_t)h);
    if (!copy) return nullptr;
    // Solid pictures are drawn faster, once it is known that they are.
    std::atomic<bool> solid{true};
    in_parallel((int)(((size_t)h + rows - 1) / rows), [&](int part) {
        bool still = solid;
        for (size_t y = (size_t)part * rows; y < std::min((size_t)h, ((size_t)part + 1) * rows); y++) {
            const uint32_t all = copy_row((const uint8_t *)px + (int64_t)y * stride, (uint32_t *)(void *)(copy + y * width), w, format);
            still = still && all >> 24 == 255;
        }
        if (!still) solid = false;
    });
    const SkImageInfo info = solid ? rgba_info(w, h).makeAlphaType(kOpaque_SkAlphaType) : rgba_info(w, h, premul);
    return wrap_image(SkImages::RasterFromPixmap(SkPixmap(info, copy, width), [](const void *p, void *) { sk_free(const_cast<void *>(p)); }, nullptr), scale);
}
SrImage *sr_image_create_rgba(const void *px, int32_t w, int32_t h, int64_t stride, bool premul, double scale) { return copy_pixels(px, w, h, stride, SR_PIXELS_RGBA, premul, scale); }
SrImage *sr_image_create_pixels(const void *px, int32_t w, int32_t h, int64_t stride, SrPixelFormat format, double scale) { return copy_pixels(px, w, h, stride, format, true, scale); }
static const sk_sp<SkColorSpace> &display_p3() {
    static const sk_sp<SkColorSpace> *p3 = new sk_sp<SkColorSpace>(SkColorSpace::MakeRGB(SkNamedTransferFn::kSRGB, SkNamedGamut::kDisplayP3));
    return *p3;
}
// Between Display P3 and sRGB for premultiplied pixels, with tables. Grays are the same in both, and neighbours are often alike.
static void convert_row(const uint32_t *from, uint32_t *to, int n, bool to_p3, bool blue_first) {
    struct Tables {
        enum { kIn = 255 * 16, kOut = 16383 };
        float linear[kIn + 1];
        float coded[kOut + 1];  // 0 to 1
        Tables() {
            for (int i = 0; i <= kIn; i++) { const double v = (double)i / kIn; linear[i] = (float)(v <= 0.04045 ? v / 12.92 : std::pow((v + 0.055) / 1.055, 2.4)); }
            for (int i = 0; i <= kOut; i++) { const double v = (double)i / kOut; coded[i] = (float)(v <= 0.0031308 ? v * 12.92 : 1.055 * std::pow(v, 1 / 2.4) - 0.055); }
        }
    };
    static const Tables &t = *new Tables;
    static const float srgb[9] = {1.2249401f, -0.2249404f, 0, -0.0420569f, 1.0420571f, 0, -0.0196376f, -0.0786361f, 1.0982735f};
    static const float p3[9] = {0.8224620f, 0.1775380f, 0, 0.0331942f, 0.9668058f, 0, 0.0170826f, 0.0723974f, 0.9105200f};
    const float *m = to_p3 ? p3 : srgb;
    uint32_t last = 0, made = 0, before = 0;
    for (int x = 0; x < n; x++) {
        uint32_t v = from[x];
        if (v == before && x + 16 <= n) {  // plain areas
            uint32_t other = 0;
            for (int k = 0; k < 16; k++) other |= from[x + k] ^ before;
            if (!other) { std::fill_n(to + x, 16, made); x += 15; continue; }
        }
        before = v;
        if (blue_first) v = (v & 0xff00ff00) | (v & 255) << 16 | (v >> 16 & 255);
        if (v != last) {
            const uint32_t r = v & 255, g = v >> 8 & 255, b = v >> 16 & 255, a = v >> 24;
            last = made = v;
            if (a && (r != g || g != b)) {
                const float up = (float)Tables::kIn / (float)a;
                const auto in = [&](uint32_t c) { return t.linear[std::min((int)((float)c * up + 0.5f), (int)Tables::kIn)]; };
                const float R = in(r), G = in(g), B = in(b);
                const auto out = [&](float c) { return (uint32_t)(t.coded[(int)(std::clamp(c, 0.0f, 1.0f) * Tables::kOut + 0.5f)] * (float)a + 0.5f); };
                made = out(m[0] * R + m[1] * G) | out(m[3] * R + m[4] * G) << 8 | out(m[6] * R + m[7] * G + m[8] * B) << 16 | a << 24;
            }
        }
        to[x] = made;
    }
}
// The image in the other one of the two colour spaces. Null for kinds of pixels it doesn't know.
static sk_sp<SkImage> convert(const SkImage *i, bool to_p3) {
    const SkColorSpace *want = to_p3 ? SkColorSpace::MakeSRGB().get() : display_p3().get();
    SkBitmap b;
    SkPixmap from;
    if (!i->peekPixels(&from) || (from.colorType() != kRGBA_8888_SkColorType && from.colorType() != kBGRA_8888_SkColorType) || from.alphaType() == kUnpremul_SkAlphaType || !SkColorSpace::Equals(i->colorSpace(), want)) return nullptr;
    if (!b.tryAllocPixels(from.info().makeColorType(kRGBA_8888_SkColorType).makeColorSpace(to_p3 ? display_p3() : SkColorSpace::MakeSRGB()))) return nullptr;
    const int rows = 64, parts = (from.height() + rows - 1) / rows;
    const auto part = [&](int k) { for (int y = k * rows; y < std::min((k + 1) * rows, from.height()); y++) convert_row(from.addr32(0, y), b.getAddr32(0, y), from.width(), to_p3, from.colorType() == kBGRA_8888_SkColorType); };
    if ((int64_t)from.width() * from.height() < 40000) { for (int k = 0; k < parts; k++) part(k); }
    else in_parallel(parts, part);
    b.setImmutable();
    return b.asImage();
}
// Images are kept in sRGB, so that drawing one again and again costs nothing extra.
static sk_sp<SkImage> in_srgb(sk_sp<SkImage> i) {
    if (!i || !i->colorSpace() || i->colorSpace()->isSRGB()) return i;
    if (auto made = convert(i.get(), false)) return made;
    SkBitmap b;
    if (!b.tryAllocPixels(rgba_info(i->width(), i->height()).makeAlphaType(i->isOpaque() ? kOpaque_SkAlphaType : kPremul_SkAlphaType)) || !i->readPixels(nullptr, b.pixmap(), 0, 0)) return i;
    b.setImmutable();
    return b.asImage();
}
SrImage *sr_image_copy_from_display_p3(const SrImage *i) { return i ? wrap_image(in_srgb(i->image->reinterpretColorSpace(display_p3())), i->scale) : nullptr; }
SrImage *sr_image_copy_with_scale(const SrImage *i, double scale) {
    if (!i) return nullptr;
    auto *made = new SrImage;
    made->image = i->image, made->scale = scale > 0 ? scale : 1;
    return made;
}
// Many PNG files say sRGB in an old way: a gamma of 1 / 2.2 (gAMA) and the primaries of sRGB (cHRM). iOS draws those as they
// are. Skia takes the gamma at its word and makes dark parts darker. Returns where the first chunk after the header begins
// in such a file, or 0.
static size_t old_srgb(const uint8_t *p, size_t length) {
    if (length < 33 || std::memcmp(p, "\x89PNG\r\n\x1a\n", 8)) return 0;
    const auto number = [&](size_t at) { return (uint32_t)p[at] << 24 | (uint32_t)p[at + 1] << 16 | (uint32_t)p[at + 2] << 8 | p[at + 3]; };
    bool gamma = false;
    for (size_t at = 33; at + 12 <= length;) {
        const size_t size = number(at);
        const auto is = [&](const char *name) { return !std::memcmp(p + at + 4, name, 4); };
        if (size > length - at - 12 || is("IDAT")) break;
        if (is("iCCP") || is("sRGB") || is("cICP")) return 0;
        if (is("gAMA") && size == 4) {
            if (std::abs((double)number(at + 8) - 45455) > 100) return 0;
            gamma = true;
        }
        if (is("cHRM") && size == 32) {
            static const int primaries[8] = {31270, 32900, 64000, 33000, 30000, 60000, 15000, 6000};
            for (int i = 0; i < 8; i++) if (std::abs((double)number(at + 8 + 4 * i) - primaries[i]) > 100) return 0;
        }
        at += size + 12;
    }
    return gamma ? 33 : 0;
}
std::unique_ptr<SkCodec> open_codec(const void *data, size_t length) {
    if (!data || !length) return nullptr;
    static const SkCodecs::Decoder decoders[] = {SkPngDecoder::Decoder(), SkJpegDecoder::Decoder(), SkWebpDecoder::Decoder()};
    const std::vector<uint8_t> plain = plain_png(data, length);
    if (!plain.empty()) data = plain.data(), length = plain.size();
    sk_sp<SkData> bytes;
    if (const size_t at = old_srgb((const uint8_t *)data, length)) {
        static const uint8_t srgb[13] = {0, 0, 0, 1, 's', 'R', 'G', 'B', 0, 0xAE, 0xCE, 0x1C, 0xE9};
        bytes = SkData::MakeUninitialized(length + sizeof srgb);
        auto *to = (uint8_t *)bytes->writable_data();
        std::memcpy(to, data, at), std::memcpy(to + at, srgb, sizeof srgb), std::memcpy(to + at + sizeof srgb, (const uint8_t *)data + at, length - at);
    } else bytes = SkData::MakeWithCopy(data, length);
    return SkCodec::MakeFromData(std::move(bytes), decoders);
}
// Some apps load the same photo from its file whenever a view is worked out. iOS decodes one only when it is first shown, and a chip
// helps with that. Here, a file that comes twice within a few seconds keeps its pixels for a while.
namespace {
class Decoded {
public:
    static uint64_t key(const void *data, size_t length) { return length < 4096 ? 0 : SkChecksum::Hash64(data, length, length) | 1; }
    sk_sp<SkImage> find(uint64_t key) {
        std::lock_guard lock(mutex_);
        trim();
        for (Entry &e : all_) if (e.key == key) { e.used = Clock::now(); return e.image; }
        return nullptr;
    }
    void add(uint64_t key, const sk_sp<SkImage> &image) {
        std::lock_guard lock(mutex_);
        const auto known = std::find_if(all_.begin(), all_.end(), [&](const Entry &e) { return e.key == key; });
        if (known == all_.end()) all_.push_back({key, nullptr, Clock::now()});
        else if (image->imageInfo().computeMinByteSize() <= kMost) known->image = image;
        trim();
    }
    void trim_now() { std::lock_guard lock(mutex_); trim(); }

private:
    using Clock = std::chrono::steady_clock;
    struct Entry { uint64_t key; sk_sp<SkImage> image; Clock::time_point used; };
    static constexpr size_t kMost = 128 << 20;
    void trim() {
        if (all_.empty()) return;
        const auto now = Clock::now();
        std::erase_if(all_, [&](const Entry &e) { return now - e.used > std::chrono::seconds(5); });
        std::stable_sort(all_.begin(), all_.end(), [](const Entry &a, const Entry &b) { return a.used > b.used; });
        size_t bytes = 0;
        std::erase_if(all_, [&](const Entry &e) { return e.image && (bytes += e.image->imageInfo().computeMinByteSize()) > kMost; });
    }
    std::mutex mutex_;
    std::vector<Entry> all_;
};
Decoded &decoded() { static Decoded *d = new Decoded; return *d; }
}  // namespace
void trim_decoded_images() { decoded().trim_now(); }
// Two threads at most work out images that were made for later, and end when there are no more.
static void work_soon(std::shared_ptr<SoonImage::Work> work) {
    static auto &lock = *new std::mutex;
    static auto &waiting = *new std::deque<std::shared_ptr<SoonImage::Work>>;
    static int threads = 0;
    const std::lock_guard hold(lock);
    waiting.push_back(std::move(work));
    if (threads >= 2) return;
    threads++;
    std::thread([] {
        for (;;) {
            std::shared_ptr<SoonImage::Work> next;
            {
                const std::lock_guard hold(lock);
                if (waiting.empty()) { threads--; return; }
                next = std::move(waiting.front()), waiting.pop_front();
            }
            next->finish();
        }
    }).detach();
}
static SrImage *create_encoded(const void *data, size_t length, double scale, bool soon);
SrImage *sr_image_create_encoded(const void *data, size_t length, double scale) { return create_encoded(data, length, scale, false); }
SrImage *sr_image_create_encoded_soon(const void *data, size_t length, double scale) { return create_encoded(data, length, scale, true); }
static SrImage *create_encoded(const void *data, size_t length, double scale, bool soon) {
    if (!data) return nullptr;
    const uint64_t key = Decoded::key(data, length);
    if (key) if (auto known = decoded().find(key)) return wrap_image(std::move(known), scale);
    if (HeifFile::is_heif(data, length)) {
        SrImageFile *f = sr_image_file_open(data, length);
        SrImage *i = f ? sr_image_file_copy_frame(f, 0, 0) : nullptr, *out = sr_image_copy_with_scale(i, scale);
        if (key && out) decoded().add(key, out->image);
        sr_release(i), sr_release(f);
        return out;
    }
    auto codec = open_codec(data, length);
    if (!codec) {
        // TIFF, BMP, Targa, or the largest of an icon's pictures
        SrImageFile *f = sr_image_file_open(data, length);
        int best = 0;
        SrImage *i = nullptr, *out = nullptr;
        if (f && sr_image_file_format(f) == SR_IMAGE_ICO)
            for (int k = 1; k < sr_image_file_frame_count(f); k++) if (sr_image_file_frame_width(f, k) > sr_image_file_frame_width(f, best)) best = k;
        if (f && sr_image_file_format(f) != SR_IMAGE_GIF) i = sr_image_file_copy_frame(f, best, 0), out = sr_image_copy_with_scale(i, scale);
        sr_release(i), sr_release(f);
        return out;
    }
    // Decode now, so that errors show here and drawing is cheap.
    // getPixels, unlike getImage, leaves the Exif orientation alone.
    SkBitmap b;
    if (!b.tryAllocPixels(rgba_info(codec->dimensions().width(), codec->dimensions().height()))) return nullptr;
    if (soon && (int64_t)b.width() * b.height() > 20000) {
        auto work = std::make_shared<SoonImage::Work>();
        b.setImmutable();
        work->run = [b, key, codec = std::shared_ptr<SkCodec>(std::move(codec))] {
            const auto r = codec->getPixels(b.pixmap());
            if (r != SkCodec::kSuccess && r != SkCodec::kIncompleteInput) b.pixmap().erase(SK_ColorTRANSPARENT);
            else if (key && r == SkCodec::kSuccess) decoded().add(key, b.asImage());
        };
        auto *made = wrap_image(b.asImage(), scale);
        made->image.set(made->image.ready(), work);
        work_soon(std::move(work));
        return made;
    }
    auto result = codec->getPixels(b.pixmap());
    if (result != SkCodec::kSuccess && result != SkCodec::kIncompleteInput) return nullptr;
    b.setImmutable();
    auto image = b.asImage();
    if (key && image && result == SkCodec::kSuccess) decoded().add(key, image);
    return wrap_image(std::move(image), scale);
}
int32_t sr_image_encoded_orientation(const void *data, size_t length) {
    if (auto f = HeifFile::open(data, length)) return f->orientation;
    if (auto codec = open_codec(data, length)) return (int32_t)codec->getOrigin();
    SrImageFile *f = sr_image_file_open(data, length);
    const int32_t o = f && sr_image_file_format(f) != SR_IMAGE_GIF ? sr_image_file_orientation(f) : 0;
    sr_release(f);
    return o;
}
SrImage *sr_image_create_subimage(const SrImage *i, SrRect r) {
    if (!i) return nullptr;
    SkIRect ir = sk(r).roundOut();
    if (!ir.intersect(i->image->bounds())) return nullptr;
    return wrap_image(i->image->makeSubset(nullptr, ir, {}), i->scale);
}
SrImage *sr_image_create_from_picture(const SrPicture *p, SrSize size, double scale, bool opaque) {
    if (!p || !(scale > 0)) return nullptr;
    auto s = make_surface((int)std::ceil(size.width * scale - 1e-6), (int)std::ceil(size.height * scale - 1e-6));
    if (!s) return nullptr;
    s->getCanvas()->clear(opaque ? SK_ColorBLACK : SK_ColorTRANSPARENT);
    s->getCanvas()->scale((float)scale, (float)scale);
    if (p->picture) s->getCanvas()->drawPicture(p->picture);
    return wrap_image(s->makeImageSnapshot(), scale);
}
int32_t sr_image_pixel_width(const SrImage *i) { return i ? i->image.size()->width() : 0; }
int32_t sr_image_pixel_height(const SrImage *i) { return i ? i->image.size()->height() : 0; }
double sr_image_scale(const SrImage *i) { return i ? i->scale : 0; }
SrSize sr_image_size(const SrImage *i) { return i ? SrSize{i->image.size()->width() / i->scale, i->image.size()->height() / i->scale} : SrSize{}; }
bool sr_image_read_rgba(const SrImage *i, void *out, int64_t stride, bool premul) {
    if (!i || !out || stride < (int64_t)i->image->width() * 4) return false;
    return i->image->readPixels(nullptr, rgba_info(i->image->width(), i->image->height(), premul), out, (size_t)stride, 0, 0);
}
bool encode_image(SkImage *image, double q, SrDataWriter write, void *user) {
    if (!image || !write) return false;
    sk_sp<SkData> d;
    if (q < 0) {
        SkPngEncoder::Options o;
        o.fZLibLevel = 3;
        o.fFilterFlags = SkPngEncoder::FilterFlag::kSub;
        d = SkPngEncoder::Encode(nullptr, image, o);
    } else {
        SkJpegEncoder::Options o;
        o.fQuality = (int)std::lround(std::clamp(q, 0.0, 1.0) * 100);
        d = SkJpegEncoder::Encode(nullptr, image, o);
    }
    if (!d) return false;
    write(user, d->data(), d->size());
    return true;
}
bool sr_image_encode(const SrImage *i, double q, SrDataWriter write, void *user) { return i && encode_image(i->image.get(), q, write, user); }

// ---------------------------------------------------------------- helpers
static int glass_blend_index(int m) {
    if (m >= SR_BLEND_GLASS_TINT_LIGHT && m <= SR_BLEND_GLASS_SECOND_DARK) return m - SR_BLEND_GLASS_TINT_LIGHT;
    return m >= SR_BLEND_MATERIAL_FIRST_LIGHT && m <= SR_BLEND_MATERIAL_TEXT_LAST ? 8 + m - SR_BLEND_MATERIAL_FIRST_LIGHT : -1;
}
bool is_glass_blend(int m) { return glass_blend_index(m) >= 0; }
// out = color + behind * (1 - scale) + luma * (behind's brightness) - drop, by the coverage of what is drawn.
// The selection capsule makes the colours behind stronger and darker: fitted to the tab bars of test-apps/14-glass-uikit on
// iOS 27.2, within 1.2 (light) and 1.7 (dark) levels of 255 on average.
// blend_rows.cpp has the same sums for whole layers.
// The last number is how opaque it is where nothing is behind: a shape in a layer of its own gets the gray's usual look.
const float kGlassBlends[kGlassBlendCount][5] = {
    {0, 0, 0, 0, 1}, {1, 0, 0, 0, 1}, {0, -0.194f, 0.191f, -0.074f, 1}, {0, -0.196f, 0.068f, -0.328f, 1},
    {0, 0, 0.4f, 0, 1}, {0.33f, 0, 0, 0, 1}, {0, 0, 0.67f, 0, 1}, {0.55f, 0, 0, 0, 1},
    // The grays on materials, within 4 levels of 255 over white, gray, black, red, blue and yellow.
    {0, -0.961f, -0.033f, -1.559f, 0.45f}, {0, -0.713f, -0.497f, -1.206f, 0.497f}, {0, -0.385f, 0.011f, -0.524f, 0.145f},
    {0, -0.381f, -0.177f, -0.556f, 0.177f}, {0, -0.244f, 0.088f, -0.232f, 0.08f}, {0, -0.096f, -0.119f, -0.126f, 0.119f},
    // Gray text on them, for label colors that are 60, 30 and 18 (dark 16) percent opaque. Within 5 levels.
    {0, -0.144f, -0.061f, -0.865f, 1}, {0, 0.024f, -0.881f, -0.907f, 1}, {0, -1.605f, 0.033f, -2.323f, 1}, {0, -0.761f, -0.917f, -1.721f, 1},
    {0, 0.017f, -0.046f, -0.823f, 1}, {0, -0.628f, -1.029f, -1.690f, 1}, {0, -2.235f, 0.080f, -3.009f, 1}, {0, -2.200f, -0.975f, -3.199f, 1},
    {0, -2.140f, 0.059f, -2.911f, 1}, {0, -2.393f, -1.103f, -3.476f, 1},
    // On thin material, page texts-on-other-materials. Within 3 levels.
    {0, -0.142f, -0.040f, -0.839f, 1}, {0, 0.027f, -0.875f, -0.876f, 1}, {0, 0.026f, -0.033f, -0.800f, 1}, {0, -0.603f, -1.022f, -1.631f, 1}};
static const std::array<sk_sp<SkBlender>, kGlassBlendCount> &glass_blenders() {
    static const auto all = [] {
        auto [effect, error] = SkRuntimeEffect::MakeForBlender(SkString(
            "uniform half color, scale, drop, luma, alone;"
            "half4 main(half4 s, half4 d) {"
            "  half a = s.a * mix(alone, 1, d.a) + d.a * (1 - s.a);"
            "  return half4(clamp(s.rgb * color + d.rgb * (1 - scale * s.a) + (luma * dot(d.rgb, half3(0.2126, 0.7152, 0.0722)) - drop) * s.a, 0, a), a);"
            "}"));
        // Coloured labels and system colours: in dark they gain some of the light behind, mostly what has their own colour, in
        // light they lose what the light behind lacks, mostly of the opposite colour. Strong colours change differently from
        // grays. Fitted to pages `solid` and `accent` of test app 14 on iOS 27.2: solid colours and blue tabs within 3 levels of 255, green
        // over red within 25.
        auto [tint, wrong] = SkRuntimeEffect::MakeForBlender(SkString(
            "uniform half dark;"
            "half4 main(half4 s, half4 d) {"
            "  half a = s.a + d.a * (1 - s.a);"
            "  half3 c = s.rgb / max(s.a, 0.001);"
            "  half3 below = d.rgb / max(d.a, 0.001);"
            "  const half3 L = half3(0.2126, 0.7152, 0.0722);"
            "  half strong = max(c.r, max(c.g, c.b)) - min(c.r, min(c.g, c.b));"
            "  half3 w = dark > 0 ? c : 1 - c, x = dark > 0 ? below : 1 - below;"
            "  half own = dot(w, x) / max(w.r + w.g + w.b, 0.001), all = dot(L, x);"
            "  half3 t = dark > 0 ? c + (0.483 + 0.113 * strong + 0.059 * c.r) * mix(own, all, 0.285 * c.r)"
            "                     : c - (0.442 - 0.234 * strong + 0.128 * c) * own;"
            "  t = mix(c, t, d.a);"  // over nothing, as in a layer that fades, it stays as it is
            "  return half4(clamp(clamp(t, 0, 1) * s.a + d.rgb * (1 - s.a), 0, a), a);"
            "}"));
        std::array<sk_sp<SkBlender>, kGlassBlendCount> out;
        for (int i = 0; tint && i < 2; i++) out[i] = tint->makeBlender(SkData::MakeWithCopy(kGlassBlends[i], sizeof(float)));
        for (int i = 2; effect && i < kGlassBlendCount; i++) out[i] = effect->makeBlender(SkData::MakeWithCopy(kGlassBlends[i], sizeof kGlassBlends[i]));
        return out;
    }();
    return all;
}
int which_glass_blend(const SkBlender *b) {
    if (b) for (int i = 0; i < kGlassBlendCount; i++) if (glass_blenders()[(size_t)i].get() == b) return i;
    return -1;
}
// The shadow of iOS menus deepens colours more than black would, and a little differently for each: white loses the shadow's
// alpha, mid grey 1.4 times that, pure red 2.7 times, while blue also gains some red and green. Fitted to
// test-apps/shadow-probe, 22 colours, within 1 level of 255 on average.
static sk_sp<SkBlender> menu_shadow_blender() {
    static const auto blender = [] {
        auto [effect, error] = SkRuntimeEffect::MakeForBlender(SkString(
            "half4 main(half4 s, half4 d) {"
            "  half a = s.a + d.a * (1 - s.a);"
            "  half3 c = d.a > 0 ? d.rgb / d.a : half3(0);"
            "  half3 q = c * c, x = half3(c.r * c.g, c.r * c.b, c.g * c.b);"
            "  half3 loss = half3("
            "    dot(c, half3(3.49, 1.85, -0.86)) + dot(q, half3(-0.81, -0.84, 0.09)) + dot(x, half3(-2.02, -0.12, 0.21)),"
            "    dot(c, half3(1.01, 4.27, -1.13)) + dot(q, half3(-0.25, -1.90, 0.21)) + dot(x, half3(-1.47, 0.14, 0.15)),"
            "    dot(c, half3(0.99, 1.84, 1.81)) + dot(q, half3(-0.23, -0.84, -0.15)) + dot(x, half3(-0.88, -0.52, -1.01)));"
            "  return half4(clamp(c - s.a * loss, 0, 1) * d.a, a);"
            "}"));
        return effect ? effect->makeBlender(nullptr) : nullptr;
    }();
    return blender;
}
// What both lack of white adds up: gray (142, 142, 147) over red (255, 59, 48) is (142, 0, 0) on iOS 18.0 and 27.2.
static sk_sp<SkBlender> plus_darker_blender() {
    static const auto blender = [] {
        auto [effect, error] = SkRuntimeEffect::MakeForBlender(SkString(
            "half4 main(half4 s, half4 d) {"
            "  half a = min(1, s.a + d.a);"
            "  return half4(max(half3(0), a - (d.a - d.rgb) - (s.a - s.rgb)), a);"
            "}"));
        return effect ? effect->makeBlender(nullptr) : nullptr;
    }();
    return blender;
}
sk_sp<SkBlender> behind_blender(const double *m) {
    static const auto all = [] {
        auto [effect, error] = SkRuntimeEffect::MakeForBlender(SkString(
            "uniform float4 r, g, b; uniform float3 add;"
            "half4 main(half4 s, half4 d) {"
            "  half4 c = half4(d.rgb / max(d.a, 0.001), d.a);"
            "  half3 to = clamp(half3(dot(r, c), dot(g, c), dot(b, c)) + half3(add), 0, 1);"
            "  return half4(mix(d.rgb, to * d.a, s.a), d.a);"
            "}"));
        return effect;
    }();
    float u[15];
    for (int i = 0; i < 3; i++) { for (int k = 0; k < 4; k++) u[i * 4 + k] = (float)m[i * 5 + k]; u[12 + i] = (float)m[i * 5 + 4]; }
    return all ? all->makeBlender(SkData::MakeWithCopy(u, sizeof u)) : nullptr;
}
static SkBlendMode blend_mode(int m) {
    using B = SkBlendMode;
    static const B t[] = {B::kSrcOver, B::kMultiply, B::kScreen, B::kOverlay, B::kDarken, B::kLighten, B::kColorDodge,
        B::kColorBurn, B::kSoftLight, B::kHardLight, B::kDifference, B::kExclusion, B::kHue, B::kSaturation, B::kColor,
        B::kLuminosity, B::kClear, B::kSrc, B::kSrcIn, B::kSrcOut, B::kSrcATop, B::kDstOver, B::kDstIn, B::kDstOut,
        B::kDstATop, B::kXor, B::kDarken /* plus darker: see below */, B::kPlus};
    return (unsigned)m < std::size(t) ? t[m] : B::kSrcOver;
}
void set_blend(SkPaint &p, int m) {
    if (is_glass_blend(m)) p.setBlender(glass_blenders()[(size_t)glass_blend_index(m)]);
    else if (m == SR_BLEND_MENU_SHADOW) p.setBlender(menu_shadow_blender());
    else if (m == SR_BLEND_PLUS_DARKER) p.setBlender(plus_darker_blender());
    else p.setBlendMode(m == SR_BLEND_CUT_SIBLINGS ? SkBlendMode::kDstOut : blend_mode(m));
}
SkSamplingOptions sampling(int f) {
    if (f == SR_FILTER_NONE) return SkSamplingOptions(SkFilterMode::kNearest);
    return SkSamplingOptions(SkFilterMode::kLinear, f == SR_FILTER_BILINEAR ? SkMipmapMode::kNone : SkMipmapMode::kLinear);
}

// Images already scaled to the pixels they cover, most recently used first. Scaling a photo takes far longer than copying it,
// and most images are drawn again at the same size in the next frame.
namespace {
// A part of an image scaled to `at`, on several cores where it is large. `area` counts as `at` does.
sk_sp<SkImage> scaled_part(const SkImage *full, const SkRect &at, const SkIRect &area, const SkSamplingOptions &smp, bool solid, bool smooth) {
    auto info = rgba_info(area.width(), area.height());
    auto surface = SkSurfaces::Raster(solid ? info.makeAlphaType(kOpaque_SkAlphaType) : info);
    SkPixmap all;
    if (!surface || !surface->peekPixels(&all)) return nullptr;
    SkPaint paint;
    paint.setAntiAlias(smooth);
    const int rows = (int64_t)area.width() * area.height() > 200000 ? 96 : area.height();
    in_parallel((area.height() + rows - 1) / rows, [&](int i) {
        SkPixmap band;
        if (!all.extractSubset(&band, SkIRect::MakeXYWH(0, i * rows, area.width(), std::min(rows, area.height() - i * rows)))) return;
        auto s = SkSurfaces::WrapPixels(band);
        s->getCanvas()->translate((float)-area.left(), (float)(-area.top() - i * rows));
        if (!draw_rows(s->getCanvas(), full, SkRect::Make(full->bounds()), at, smp, paint)) s->getCanvas()->drawImageRect(full, at, smp, &paint);
    });
    return surface->makeImageSnapshot();
}
class ScaledImages {
public:
    struct Key {
        uint32_t image;
        float x, y, w, h;  // the part of a pixel it is moved by, and its size in pixels
        bool smooth, all;  // `all`: looks at all pixels
        bool operator==(const Key &o) const { return image == o.image && x == o.x && y == o.y && w == o.w && h == o.h && smooth == o.smooth && all == o.all; }
    };
    // The scaled image, or null the first time, so that images which change size in every frame leave no copies.
    // An image that moves is at another part of a pixel in every frame. It gets the nearest quarter, which changes `key`, or for a
    // large one the nearest pixel, which can also change `corner`, where the copy goes. Copies of those for each quarter would push
    // each other out.
    sk_sp<SkImage> find(Key &key, SkPoint &corner, const SkImage *full, const SkSamplingOptions &smp) {
        {
            std::lock_guard<std::mutex> hold(lock);
            const uint64_t now = frames_begun();
            uint64_t last = 0;  // the frame that `seen` found the image in, or 0
            auto seen = [&](const Key &k) -> Entry & {
                auto e = std::find_if(entries.begin(), entries.end(), [&](const Entry &e) { return e.key == k; });
                last = e != entries.end() ? e->frame : 0;
                if (last) entries.splice(entries.begin(), entries, e); else entries.push_front({k, nullptr, now, 0});
                Entry &at = entries.front();
                if (at.frame != now) at.before = at.frame, at.frame = now;
                return at;
            };
            Entry &exact = seen(key);
            // Some screens draw a few pictures of their own per frame. For a large image only earlier frames count: a page that slides
            // can show its wallpaper in several places, and scaling that takes long. All strips of a frame have to do the same.
            const bool large = key.w * key.h > 5e5f;
            if (large) last = exact.before;
            const bool still = g_exact_pictures || (last && last + 3 >= now);
            if (exact.scaled) return exact.scaled;
            if (!still) {
                auto quarter = [](float v) { return std::min(std::round(v * 4) / 4, 0.75f); };
                const Key exactly = key;
                if (large) corner.offset(std::round(key.x), std::round(key.y)), key.x = key.y = 0;
                else key.x = quarter(key.x), key.y = quarter(key.y);
                const bool shifted = !(key == exactly);
                Entry &near = seen(key);
                if (near.scaled) { g_moved_pictures += shifted; return near.scaled; }
                if (large ? !near.before : !last) { trim(); return nullptr; }
                g_moved_pictures += shifted;
            }
        }
        const int w = (int)std::ceil(key.x + key.w), h = (int)std::ceil(key.y + key.h);
        const bool solid = full->isOpaque() && key.x + key.w == w && key.y + key.h == h && key.x == 0 && key.y == 0;
        auto scaled = scaled_part(full, SkRect::MakeXYWH(key.x, key.y, key.w, key.h), SkIRect::MakeWH(w, h), smp, solid, key.smooth);
        if (!scaled) return nullptr;
        std::lock_guard<std::mutex> hold(lock);
        for (auto &e : entries) if (e.key == key && !e.scaled) { e.scaled = scaled; bytes += size(e); break; }
        trim();
        return scaled;
    }

private:
    struct Entry { Key key; sk_sp<SkImage> scaled; uint64_t frame, before; };  // the last one it was in, and the last before that
    static size_t size(const Entry &e) { return e.scaled ? (size_t)4 * e.scaled->width() * e.scaled->height() : 0; }
    void trim() {
        while (entries.size() > 500 || (bytes > ((size_t)64 << 20) && entries.size() > 1)) {
            bytes -= size(entries.back());
            entries.pop_back();
        }
    }
    std::mutex lock;
    std::list<Entry> entries;
    size_t bytes = 0;
};

// The same for images that are drawn much larger than the screen, such as a photo behind a page: only the part in sight is kept.
class ScaledParts {
public:
    struct Part { SkIRect area; sk_sp<SkImage> pixels; };  // in pixels of the canvas, from the corner of the drawn image
    // `at` is where the image is drawn, `seen` the pixels of the canvas in sight. While the image moves, `at` changes to
    // whole pixels. The part doesn't always hold all of what is seen.
    std::optional<Part> find(uint32_t id, SkRect &at, const SkIRect &seen, const SkImage *full, const SkSamplingOptions &smp) {
        std::lock_guard<std::mutex> hold(lock);
        const uint64_t now = frames_begun();
        const SkPoint corner = {std::floor(at.fLeft), std::floor(at.fTop)};
        auto look = [&](float x, float y) {
            for (auto e = entries.begin(); e != entries.end(); e++) {
                if (e->id != id || e->smp != smp || e->x != x || e->y != y || std::abs(e->w - at.width()) > .02f || std::abs(e->h - at.height()) > .02f) continue;
                entries.splice(entries.begin(), entries, e);
                return true;
            }
            entries.push_front({id, x, y, at.width(), at.height(), smp});
            if (entries.size() > 24) entries.pop_back();
            return false;
        };
        float x = at.fLeft - corner.fX, y = at.fTop - corner.fY;
        const SkRect exact = at;
        look(x, y);
        Entry &last = entries.front();
        if (last.place != SkPoint{at.fLeft, at.fTop}) last.place = {at.fLeft, at.fTop}, last.before = 0, last.frame = now;
        else if (last.frame != now) last.before = last.frame, last.frame = now;
        const bool still = last.before && last.before + 3 >= now;  // earlier frames only, as above
        if (!still && at.width() >= (float)full->width() && at.height() >= (float)full->height()) {
            at = SkRect::MakeXYWH(std::round(at.fLeft), std::round(at.fTop), at.width(), at.height());
            look(x = 0, y = 0);
        }
        Entry &e = entries.front();
        const bool again = still || e.moved + 3 >= now;
        e.moved = now;
        const int left = (int)std::floor(at.fLeft), top = (int)std::floor(at.fTop);
        const SkIRect all = SkIRect::MakeWH((int)std::ceil(x + e.w), (int)std::ceil(y + e.h));
        SkIRect want = seen.makeOffset(-left, -top);
        if (!want.intersect(all)) { at = exact; return {}; }
        // Making a part costs about as much as drawing the image, so not for one that shows other parts of itself all the time.
        if (!(e.part.pixels && e.part.area.contains(want)) && again && (!e.part.pixels || e.made + 8 < now)) {
            SkIRect area = want.makeOutset(160, 160);
            if (area.intersect(all) && (int64_t)area.width() * area.height() < 8000000) {
                e.made = now;
                e.part = {area, scaled_part(full, SkRect::MakeXYWH(x, y, e.w, e.h), area, smp, full->isOpaque(), false)};
                size_t bytes = 0;
                for (auto &o : entries) if (o.part.pixels && (bytes += (size_t)o.part.area.width() * o.part.area.height() * 4) > (size_t)80 << 20) o.part = {};
            }
        }
        if (!e.part.pixels || !SkIRect::Intersects(e.part.area, want)) { at = exact; return {}; }
        g_moved_pictures += at != exact;
        return Part{e.part.area.makeOffset(left, top), e.part.pixels};
    }

private:
    struct Entry { uint32_t id; float x, y, w, h; SkSamplingOptions smp; SkPoint place = {NAN, NAN}; uint64_t frame = 0, before = 0, moved = 0, made = 0; Part part = {}; };
    std::mutex lock;
    std::list<Entry> entries;
};
// Halves of large images, for turned drawings that are much smaller. Those read pixels from all over the image, which is mostly
// waiting for memory. iOS does read them from the whole image, so this is only for as long as the image moves.
class Halves {
public:
    // Half, a quarter and so on of the image, where a pixel drawn is `step` of its pixels. Null at rest, or until there is one.
    sk_sp<SkImage> find(const SkImage *full, const SkMatrix &place, float step) {
        int shift = 1;
        while (step >= (float)(4 << (shift - 1)) && shift < 5) shift++;
        const uint64_t now = frames_begun();
        {
            std::lock_guard<std::mutex> hold(lock);
            auto p = std::find_if(places.begin(), places.end(), [&](const Place &p) { return p.image == full->uniqueID() && p.at == place; });
            const bool still = g_exact_pictures || (p != places.end() && p->first < now && p->last + 3 >= now);
            if (p == places.end()) places.push_front({full->uniqueID(), place, now, now}); else p->last = now, places.splice(places.begin(), places, p);
            if (places.size() > 200) places.pop_back();
            if (still) return nullptr;
            auto e = std::find_if(entries.begin(), entries.end(), [&](const Entry &e) { return e.image == full->uniqueID() && e.shift == shift; });
            if (e == entries.end()) { entries.push_front({full->uniqueID(), shift, now}); return nullptr; }
            entries.splice(entries.begin(), entries, e);
            // All strips of a frame draw the same way, so one made in this frame is for the next.
            if (e->pixels && e->made < now) { g_moved_pictures++; return e->pixels; }
            if (e->made || e->first == now) return nullptr;
            e->made = now;
        }
        const SkISize size = {std::max(1, full->width() >> shift), std::max(1, full->height() >> shift)};
        sk_sp<SkImage> made = sk_ref_sp(full);
        for (int i = 1; i <= shift && made; i++) {
            const SkISize half = i == shift ? size : SkISize{std::max(1, full->width() >> i), std::max(1, full->height() >> i)};
            made = scaled_part(made.get(), SkRect::Make(half), SkIRect::MakeSize(half), SkSamplingOptions(SkFilterMode::kLinear), full->isOpaque(), false);
        }
        std::lock_guard<std::mutex> hold(lock);
        size_t bytes = 0;
        for (auto e = entries.begin(); e != entries.end();) {
            if (e->image == full->uniqueID() && e->shift == shift) e->pixels = made;
            if (e->pixels) bytes += (size_t)e->pixels->width() * e->pixels->height() * 4;
            e = bytes > (size_t)64 << 20 || entries.size() > 100 && std::next(e) == entries.end() ? entries.erase(e) : std::next(e);
        }
        return nullptr;
    }

private:
    struct Place { uint32_t image; SkMatrix at; uint64_t first, last; };
    struct Entry { uint32_t image; int shift; uint64_t first, made = 0; sk_sp<SkImage> pixels = nullptr; };
    std::mutex lock;
    std::list<Place> places;
    std::list<Entry> entries;
};
// Smaller copies of a large image take long to make, and only smaller drawings need them. Made here they are made once,
// while several strips of a frame would each start to.
SkSamplingOptions ready_to_scale(const SkImage *image, const SkRect &d, const SkSamplingOptions &smp) {
    if (smp.mipmap == SkMipmapMode::kNone) return smp;
    if (d.width() >= (float)image->width() && d.height() >= (float)image->height()) return SkSamplingOptions(smp.filter);
    if (auto *base = as_IB(image); base->isRasterBacked() && !base->hasMipmaps()) {
        const auto desc = SkBitmapCacheDesc::Make(image);
        if (!sk_sp<const SkMipmap>(SkMipmapCache::FindAndRef(desc))) sk_sp<const SkMipmap>(SkMipmapCache::AddAndRef(base));
    }
    return smp;
}
}  // namespace

// A large gradient that stays as it is from frame to frame, such as the one behind a page, is kept as pixels.
bool is_large_gradient(const SkPaint &paint, const SkRect &pixels) {
    return paint.getShader() && pixels.width() * pixels.height() >= 15000 && paint.asBlendMode() == SkBlendMode::kSrcOver && paint.getAlpha() == 255 &&
           paint.getStyle() == SkPaint::kFill_Style && !paint.getMaskFilter() && !paint.getImageFilter() && !paint.getColorFilter() && !paint.getPathEffect() &&
           as_SB(paint.getShader())->asGradient() != SkShaderBase::GradientType::kNone;
}
bool draw_kept_gradient(SkCanvas *canvas, const SkRect &r, const SkPaint &paint, const SkIRect &screen) {
    struct Kept { std::vector<float> key; SkIRect area; sk_sp<SkImage> pixels; uint64_t seen, made; };
    static std::mutex &lock = *new std::mutex;
    static std::list<Kept> &all = *new std::list<Kept>;
    const SkMatrix m = canvas->getTotalMatrix();
    const SkRect d = m.mapRect(r);
    if (!m.isScaleTranslate() || !is_large_gradient(paint, d)) return false;
    SkIRect want = canvas->getDeviceClipBounds(), whole;
    d.roundIn(&whole);
    if (!want.intersect(screen) || !want.intersect(whole) || (int64_t)want.width() * want.height() < 15000) return false;

    // What it looks like, but for whole pixels that it has moved by.
    SkShaderBase::GradientInfo info;
    SkMatrix local;
    const auto type = as_SB(paint.getShader())->asGradient(&info, &local);
    std::vector<SkColor4f> colors(info.fColorCount);
    std::vector<float> key(info.fColorCount);
    info.fColors = colors.data(), info.fColorOffsets = key.data();
    as_SB(paint.getShader())->asGradient(&info, &local);
    for (const SkColor4f &c : colors) key.insert(key.end(), {c.fR, c.fG, c.fB, c.fA});
    const SkMatrix place = SkMatrix::Concat(m, local);
    // What is on its way comes with small errors, such as 809.00006.
    const float left = std::round(place.getTranslateX() * 64) / 64, top = std::round(place.getTranslateY() * 64) / 64;
    const int x = (int)std::floor(left), y = (int)std::floor(top);
    key.insert(key.end(), {(float)type, (float)info.fTileMode, (float)info.fPremulInterp, place.getScaleX(), place.getSkewX(), place.getSkewY(), place.getScaleY(),
                           left - (float)x, top - (float)y});
    const bool two = type == SkShaderBase::GradientType::kConical;
    key.insert(key.end(), {info.fPoint[0].fX, info.fPoint[0].fY});
    if (type != SkShaderBase::GradientType::kRadial) key.insert(key.end(), {info.fPoint[1].fX, info.fPoint[1].fY});
    if (two || type == SkShaderBase::GradientType::kRadial) key.push_back(info.fRadius[0]);
    if (two) key.push_back(info.fRadius[1]);

    const uint64_t now = frames_begun();
    sk_sp<SkImage> pixels;
    // All of it, unless it is much larger than the screen, as the rest may scroll into sight.
    const SkIRect full = (int64_t)whole.width() * whole.height() <= 4000000 ? whole : want;
    SkIRect area = want.makeOffset(-x, -y);
    {
        std::lock_guard<std::mutex> hold(lock);
        auto e = std::find_if(all.begin(), all.end(), [&](const Kept &k) { return k.key == key; });
        if (e == all.end()) {
            all.push_front({std::move(key), area, nullptr, now, 0});
            if (all.size() > 64) all.pop_back();
            return false;  // it may well be another one in the next frame
        }
        all.splice(all.begin(), all, e);
        const bool again = e->seen + 3 >= now && (!e->pixels || e->made + 8 < now);  // making it costs as much as drawing it
        e->seen = now;
        if (!e->pixels || !e->area.contains(area)) {
            if (!again || (int64_t)area.width() * area.height() > 8000000) return false;
            area = full.makeOffset(-x, -y);
            auto surface = SkSurfaces::Raster(rgba_info(area.width(), area.height()));
            SkPixmap to;
            if (!surface || !surface->peekPixels(&to)) return false;
            constexpr int rows = 96;
            in_parallel((area.height() + rows - 1) / rows, [&](int i) {
                SkPixmap band;
                if (!to.extractSubset(&band, SkIRect::MakeXYWH(0, i * rows, area.width(), std::min(rows, area.height() - i * rows)))) return;
                auto s = SkSurfaces::WrapPixels(band);
                SkCanvas *c = s->getCanvas();
                c->translate((float)-full.left(), (float)(-full.top() - i * rows));
                c->concat(m);
                SkPaint p;
                p.setShader(paint.refShader());
                p.setBlendMode(SkBlendMode::kSrc);
                c->drawPaint(p);
            });
            e->area = area;
            e->made = now;
            e->pixels = surface->makeImageSnapshot();
            size_t bytes = 0;
            for (auto &k : all) if (k.pixels && (bytes += (size_t)k.area.width() * k.area.height() * 4) > (size_t)48 << 20) k.pixels = nullptr;
        }
        pixels = e->pixels, area = e->area;
    }
    if (!pixels) return false;
    const SkRect in = SkRect::Make(want), from = in.makeOffset((float)(-x - area.left()), (float)(-y - area.top()));
    canvas->save();
    canvas->setMatrix(SkMatrix::I());
    canvas->drawImageRect(pixels, from, in, SkSamplingOptions(), nullptr, SkCanvas::kStrict_SrcRectConstraint);
    const SkRect out = d.makeOutset(2, 2);  // the edges, and what is out of sight
    for (const SkRect &rest : {SkRect{out.fLeft, out.fTop, out.fRight, in.fTop}, SkRect{out.fLeft, in.fBottom, out.fRight, out.fBottom},
                               SkRect{out.fLeft, in.fTop, in.fLeft, in.fBottom}, SkRect{in.fRight, in.fTop, out.fRight, in.fBottom}}) {
        if (rest.isEmpty() || canvas->quickReject(rest)) continue;
        canvas->save();
        canvas->clipRect(rest, false);
        canvas->concat(m);
        canvas->drawRect(r, paint);
        canvas->restore();
    }
    canvas->restore();
    return true;
}

std::atomic<uint64_t> g_moved_pictures{0};
thread_local bool g_exact_pictures = false;
uint64_t sr_moved_picture_count(void) { return g_moved_pictures; }
// Skia copies pixels much faster where no curved or smoothed edge of the clip is near, which it finds out for each image. So under
// such a clip, the image is drawn in pieces, with its outermost columns apart.
void draw_pixels(SkCanvas *canvas, const SkImage *image, const SkPaint *paint, bool opaque) {
    SkPixmap all, part;
    if (canvas->isClipRect() || !image->peekPixels(&all)) { canvas->drawImage(image, 0, 0, SkSamplingOptions(), paint); return; }
    const SkMatrix m = canvas->getLocalToDeviceAs3x3();
    // What a recording knows of its clip can be too small, as a blur brings in what is outside. So this only says where to cut.
    const SkIRect bounds = canvas->getDeviceClipBounds().makeOffset(-(int)m.getTranslateX(), -(int)m.getTranslateY());
    const bool sure = canvas->imageInfo().colorType() != kUnknown_SkColorType;
    SkIRect seen = all.bounds();
    if (sure && !seen.intersect(bounds)) return;
    const SkIRect inside = opaque ? all.bounds().makeInset(1, 1) : SkIRect::MakeEmpty();
    const int edge = seen.width() > 100 ? 4 : 0;
    const int left = std::clamp(bounds.left() + edge, seen.left(), seen.right()), right = std::clamp(bounds.right() - edge, left, seen.right());
    const int columns[] = {seen.left(), left, right, seen.right()};
    // The pieces are new images each time, so a recording also says which image they come from.
    auto note = [&](const char *what) {
        if (sure) return;
        const uint32_t id = image->uniqueID();
        canvas->drawAnnotation(SkRect::Make(seen), what, SkData::MakeWithCopy(&id, sizeof id).get());
    };
    note(kPiecesBegin);
    for (int top = seen.top(); top < seen.bottom(); top += 32) for (int k = 0; k < 3; k++) {
        const SkIRect r = SkIRect::MakeLTRB(columns[k], top, columns[k + 1], std::min(seen.bottom(), top + 32));
        if (r.isEmpty() || !all.extractSubset(&part, r)) continue;
        if (inside.contains(r)) part.reset(part.info().makeAlphaType(kOpaque_SkAlphaType), part.addr(), part.rowBytes());
        auto piece = SkImages::RasterFromPixmap(part, [](const void *, void *owner) { ((SkImage *)owner)->unref(); }, const_cast<SkImage *>(SkRef(image)));
        canvas->drawImage(piece, (float)r.left(), (float)r.top(), SkSamplingOptions(), paint);
    }
    note(kPiecesEnd);
}
// Whether a pixel that the picture covers in part can be drawn as a fainter pixel, which is how a copy holds it.
static bool blends_edges(const SkPaint &paint) {
    const auto mode = paint.asBlendMode();
    return mode && (*mode == SkBlendMode::kSrcOver || *mode == SkBlendMode::kPlus || *mode == SkBlendMode::kScreen || (*mode >= SkBlendMode::kOverlay && *mode <= SkBlendMode::kMultiply));
}
void draw_image(SkCanvas *canvas, const SkImage *image, const SkRect &r, const SkSamplingOptions &smp, const SkPaint &paint, bool in_pixels, const SkIRect *screen) {
    struct Inside { bool before = std::exchange(in_draw_image, true); ~Inside() { in_draw_image = before; } } inside;
    static ScaledImages &cache = *new ScaledImages;
    const SkMatrix m = canvas->getTotalMatrix();
    const bool upright = m.isScaleTranslate() && m.getScaleX() > 0 && m.getScaleY() > 0;
    // A recording can be drawn at any size later, so its own matrix says nothing about pixels.
    in_pixels = in_pixels || canvas->imageInfo().colorType() != kUnknown_SkColorType;
    if (in_pixels && upright && smp.filter == SkFilterMode::kLinear && blends_edges(paint) && !paint.getMaskFilter() && !paint.getImageFilter()) {
        // To 1/256 of a pixel, since the same place comes out slightly different at another scroll position.
        auto near = [](float v) { return std::round(v * 256) / 256; };
        const SkRect d = m.mapRect(r);
        const float x = near(d.fLeft), y = near(d.fTop), w = near(d.width()), h = near(d.height());
        const bool resized = w != image->width() || h != image->height();
        // Pixel for pixel. Skia sees that itself, but not at a place such as 350.00003, where it blends four pixels for each.
        if (!resized && x == std::round(x) && y == std::round(y) && d != SkRect::MakeXYWH(x, y, w, h) && !canvas->quickReject(r)) {
            canvas->save();
            canvas->setMatrix(SkMatrix::Translate(x, y));
            draw_pixels(canvas, image, &paint, image->isOpaque());
            canvas->restore();
            return;
        }
        if (resized && w * h >= 4e6f && w < 1e5f && h < 1e5f && !canvas->quickReject(r)) {
            static ScaledParts &parts = *new ScaledParts;
            SkRect at = SkRect::MakeXYWH(x, y, w, h);
            const SkSamplingOptions how = ready_to_scale(image, d, smp);
            SkIRect seen = canvas->getDeviceClipBounds();
            if (screen && !seen.intersect(*screen)) seen.setEmpty();
            if (auto part = parts.find(image->uniqueID(), at, seen, image, how)) {
                // The outermost pixels are only partly covered. They and what wasn't kept are drawn from the image itself.
                SkIRect inner = part->area, whole;
                at.roundIn(&whole);
                if (inner.intersect(whole)) {
                    canvas->save();
                    canvas->setMatrix(SkMatrix::I());
                    const SkRect in = SkRect::Make(inner);
                    canvas->drawImageRect(part->pixels, in.makeOffset((float)-part->area.left(), (float)-part->area.top()), in, SkSamplingOptions(), &paint, SkCanvas::kStrict_SrcRectConstraint);
                    const SkRect out = at.makeOutset(2, 2);
                    for (const SkRect &rest : {SkRect{out.fLeft, out.fTop, out.fRight, in.fTop}, SkRect{out.fLeft, in.fBottom, out.fRight, out.fBottom},
                                               SkRect{out.fLeft, in.fTop, in.fLeft, in.fBottom}, SkRect{in.fRight, in.fTop, out.fRight, in.fBottom}}) {
                        if (rest.isEmpty() || canvas->quickReject(rest)) continue;
                        canvas->save();
                        canvas->clipRect(rest, false);
                        canvas->drawImageRect(image, at, how, &paint);
                        canvas->restore();
                    }
                    canvas->restore();
                    return;
                }
            }
        }
        if (resized && w >= 1 && h >= 1 && w * h < 4e6f && !canvas->quickReject(r)) {
            float left = std::floor(x), top = std::floor(y);
            SkPoint corner = {left, top};
            ScaledImages::Key key{image->uniqueID(), x - left, y - top, w, h, paint.isAntiAlias(), smp.mipmap != SkMipmapMode::kNone};
            if (auto scaled = cache.find(key, corner, image, smp)) {
                left = corner.x(), top = corner.y();
                canvas->save();
                canvas->setMatrix(SkMatrix::Translate(left, top));
                draw_pixels(canvas, scaled.get(), &paint, image->isOpaque());
                canvas->restore();
                return;
            }
        }
    }
    if (in_pixels && !upright && !m.hasPerspective() && smp == SkSamplingOptions(SkFilterMode::kLinear) && (int64_t)image->width() * image->height() > 1000000 && !canvas->quickReject(r)) {
        static Halves &halves = *new Halves;
        const float step = std::min((float)image->width() / r.width(), (float)image->height() / r.height()) / std::max(m.getMaxScale(), 1e-6f);
        SkMatrix place = m;
        place.preConcat(SkMatrix::RectToRect(SkRect::Make(image->bounds()), r));
        if (step >= 2) if (auto half = halves.find(image, place, step)) { canvas->drawImageRect(half.get(), r, smp, &paint); return; }
    }
    const SkSamplingOptions how = in_pixels && upright && !canvas->quickReject(r) ? ready_to_scale(image, m.mapRect(r), smp) : smp;
    canvas->drawImageRect(image, r, how, &paint);
}
void draw_image_part(SkCanvas *canvas, const SkImage *image, const SkRect &src, const SkRect &r, const SkSamplingOptions &smp, const SkPaint &paint, bool in_pixels, const SkIRect *screen) {
    const SkMatrix m = canvas->getTotalMatrix();
    const float sx = r.width() / src.width(), sy = r.height() / src.height();
    const float px = sx * m.getScaleX(), py = sy * m.getScaleY();  // pixels of the canvas for one of the image
    in_pixels = in_pixels || canvas->imageInfo().colorType() != kUnknown_SkColorType;
    // A small image that is stretched over the screen, of which each view shows the part behind it. All of them can share one copy.
    // Others stay as they are: this would keep all of a sheet of symbols for the sake of one.
    const bool stretched = m.isScaleTranslate() && px >= 1.2f && py >= 1.2f && smp.filter == SkFilterMode::kLinear && !smp.useCubic && !smp.isAniso() &&
        SkRect::Make(image->bounds()).makeOutset(.01f, .01f).contains(src);
    if (!in_pixels || !stretched) { canvas->drawImageRect(image, src, r, smp, &paint, in_pixels ? SkCanvas::kStrict_SrcRectConstraint : SkCanvas::kFast_SrcRectConstraint); return; }
    SkRect all = m.mapRect(SkRect::MakeXYWH(r.x() - src.x() * sx, r.y() - src.y() * sy, image->width() * sx, image->height() * sy));
    // Each view's numbers are rounded a little differently. This moves the image by no more than 1/32 of its own pixels.
    auto snap = [](float v, float scale) { const float n = scale >= 16 ? 1 : scale >= 2 ? 8 : 64; return std::round(v * n) / n; };
    all = {snap(all.fLeft, px), snap(all.fTop, py), snap(all.fRight, px), snap(all.fBottom, py)};
    canvas->save();
    canvas->clipRect(r, paint.isAntiAlias());
    canvas->setMatrix(SkMatrix::I());
    draw_image(canvas, image, all, smp, paint, true, screen);
    canvas->restore();
}
sk_sp<SkColorFilter> tint_filter(SkColor4f c) { return SkColorFilters::Blend(c, SkColorSpace::MakeSRGB(), SkBlendMode::kSrcIn); }
sk_sp<SkColorFilter> matrix_filter(const double *m) {
    float f[20];
    for (int i = 0; i < 20; i++) f[i] = (float)m[i];
    return SkColorFilters::Matrix(f);
}

sk_sp<SkShader> gradient_shader(int type, const SrColor *colors, const double *loc, int n, SkPoint p0, double r0, SkPoint p1,
                                double r1, uint32_t options, const SkMatrix *local) {
    if (!colors || n <= 0) return nullptr;
    std::vector<SkColor4f> c;
    std::vector<float> pos;
    auto clear = [](SkColor4f x) { x.fA = 0; return x; };
    bool open = type != SR_GRADIENT_CONIC;
    // Not extending past an end is a jump to transparent at that end, which is the point given and not the first or last color's place.
    if (open && !(options & SR_GRADIENT_DRAW_BEFORE)) {
        c.push_back(clear(sk(colors[0]))), pos.push_back(0);
        if (loc && loc[0] > 0) c.push_back(sk(colors[0])), pos.push_back(0);
    }
    for (int i = 0; i < n; i++) {
        float at = loc ? (float)loc[i] : n > 1 ? (float)i / (n - 1) : 0;
        c.push_back(sk(colors[i]));
        pos.push_back(std::clamp(at, pos.empty() ? 0.f : pos.back(), 1.f));
    }
    if (open && !(options & SR_GRADIENT_DRAW_AFTER)) {
        if (pos.back() < 1) c.push_back(c.back()), pos.push_back(1);
        c.push_back(clear(c.back())), pos.push_back(1);
    }
    if (c.size() == 1) { c.push_back(c[0]); pos.push_back(1); }
    // Colours blend without premultiplying, as CGGradient does.
    SkGradient g({c, pos, SkTileMode::kClamp, SkColorSpace::MakeSRGB()}, {});
    if (type == SR_GRADIENT_LINEAR) {
        SkPoint pts[2] = {p0, p1};
        return SkShaders::LinearGradient(pts, g, local);
    }
    if (type == SR_GRADIENT_RADIAL) return SkShaders::TwoPointConicalGradient(p0, (float)r0, p1, (float)r1, g, local);
    SkMatrix m = local ? *local : SkMatrix::I();
    m.preRotate(deg(r0), p0.x(), p0.y());
    return SkShaders::SweepGradient(p0, g, &m);
}

void draw_nine(SkCanvas *canvas, const SkImage *img, const SkRect &src, const double caps[4], double scale, const SkRect &dst,
               const SkSamplingOptions &smp, const SkPaint &paint, bool tiled, bool in_pixels) {
    double l = std::max(0.0, caps[0]), t = std::max(0.0, caps[1]), r = std::max(0.0, caps[2]), b = std::max(0.0, caps[3]);
    double fx = l + r > dst.width() && l + r > 0 ? dst.width() / (l + r) : 1;
    double fy = t + b > dst.height() && t + b > 0 ? dst.height() / (t + b) : 1;
    float sx[4] = {src.fLeft, (float)(src.fLeft + l * scale), (float)(src.fRight - r * scale), src.fRight};
    float sy[4] = {src.fTop, (float)(src.fTop + t * scale), (float)(src.fBottom - b * scale), src.fBottom};
    float dx[4] = {dst.fLeft, (float)(dst.fLeft + l * fx), (float)(dst.fRight - r * fx), dst.fRight};
    float dy[4] = {dst.fTop, (float)(dst.fTop + t * fy), (float)(dst.fBottom - b * fy), dst.fBottom};
    // Caps that leave nothing between them, as in a picture one point wide: the pixel where they meet stretches.
    auto between = [](float *v, float *mid) {
        v[1] = std::min(v[1], v[3]), v[2] = std::max(v[2], v[0]);
        mid[0] = v[1], mid[1] = v[2];
        if (mid[1] <= mid[0]) mid[0] = std::clamp(std::floor(v[1]), v[0], std::max(v[0], v[3] - 1)), mid[1] = std::min(mid[0] + 1, v[3]);
    };
    float mx[2], my[2];
    between(sx, mx), between(sy, my);
    SkPaint p = paint;
    p.setAntiAlias(false);  // antialiased inner edges would leave seams
    if (l + t + r + b == 0 && !tiled && src == SkRect::Make(img->bounds())) { draw_image(canvas, img, dst, smp, p, in_pixels); return; }
    for (int y = 0; y < 3; y++) for (int x = 0; x < 3; x++) {
        SkRect s = {x == 1 ? mx[0] : sx[x], y == 1 ? my[0] : sy[y], x == 1 ? mx[1] : sx[x + 1], y == 1 ? my[1] : sy[y + 1]}, d = {dx[x], dy[y], dx[x + 1], dy[y + 1]};
        if (s.isEmpty() || d.isEmpty()) continue;
        // A repeated piece keeps its size along the axis that would stretch.
        float w = tiled && x == 1 ? s.width() / (float)scale : d.width(), h = tiled && y == 1 ? s.height() / (float)scale : d.height();
        if (w == d.width() && h == d.height()) {
            // Whole pixels of the picture are drawn row by row (see draw_rows.cpp). Parts often start inside of one, so what is too much is cut off.
            const float sx0 = std::floor(s.fLeft + 1e-3f), sx1 = std::ceil(s.fRight - 1e-3f), sy0 = std::floor(s.fTop + 1e-3f), sy1 = std::ceil(s.fBottom - 1e-3f);
            const SkRect whole = {sx0, sy0, sx1, sy1};
            if (whole == s || !whole.isFinite() || whole.isEmpty()) { canvas->drawImageRect(img, s, d, smp, &p, SkCanvas::kStrict_SrcRectConstraint); continue; }
            SkRect to = d;
            if (sx1 - sx0 > 1) { const float f = d.width() / s.width(); to.fLeft = d.fLeft - (s.fLeft - sx0) * f, to.fRight = d.fRight + (sx1 - s.fRight) * f; }
            if (sy1 - sy0 > 1) { const float f = d.height() / s.height(); to.fTop = d.fTop - (s.fTop - sy0) * f, to.fBottom = d.fBottom + (sy1 - s.fBottom) * f; }
            if (to == d) { canvas->drawImageRect(img, whole, d, smp, &p, SkCanvas::kStrict_SrcRectConstraint); continue; }
            canvas->save();
            canvas->clipRect(d, false);
            canvas->drawImageRect(img, whole, to, smp, &p, SkCanvas::kStrict_SrcRectConstraint);
            canvas->restore();
            continue;
        }
        canvas->save();
        canvas->clipRect(d, false);
        for (int j = 0; j * h < d.height(); j++) for (int i = 0; i * w < d.width(); i++)
            canvas->drawImageRect(img, s, SkRect::MakeXYWH(d.fLeft + i * w, d.fTop + j * h, w, h), smp, &p, SkCanvas::kStrict_SrcRectConstraint);
        canvas->restore();
    }
}

// ---------------------------------------------------------------- context
namespace {
// What is drawn with these never reaches outside of what is there already: a mask, or a gradient that fills a text.
bool only_inside(const SkPaint &p) { return p.asBlendMode() == SkBlendMode::kDstIn || p.asBlendMode() == SkBlendMode::kSrcIn; }
// Finds where a recording draws, leaving out layers like that.
class WithoutMasks final : public SkNWayCanvas {
public:
    static SkRect bounds(const SkRect &most, const std::function<void(SkCanvas *)> &draw) {
        const SkIRect all = most.roundOut();
        KnownBounds known;
        SkPictureRecorder recorder;
        WithoutMasks c(all, recorder.beginRecording(SkRect::Make(all), &known));
        const auto held = known.all;
        draw(&c);
        c.removeAll();
        recorder.finishRecordingAsPicture();
        return *held;
    }

private:
    WithoutMasks(const SkIRect &all, SkCanvas *to) : SkNWayCanvas(1, 1), to_(to) { this->resetCanvas(all); this->addCanvas(to); }
    SaveLayerStrategy getSaveLayerStrategy(const SaveLayerRec &rec) override {
        if (mask_ || !rec.fPaint || !only_inside(*rec.fPaint)) return SkNWayCanvas::getSaveLayerStrategy(rec);
        mask_ = this->getSaveCount() + 1;
        to_->save();
        this->removeCanvas(to_);
        return kNoLayer_SaveLayerStrategy;
    }
    void didRestore() override {
        if (mask_ && this->getSaveCount() < mask_) mask_ = 0, to_->restore(), this->addCanvas(to_);
    }
    void onDrawRect(const SkRect &r, const SkPaint &p) override { if (!only_inside(p)) SkNWayCanvas::onDrawRect(r, p); }
    void onDrawPath(const SkPath &r, const SkPaint &p) override { if (!only_inside(p)) SkNWayCanvas::onDrawPath(r, p); }
    SkCanvas *to_;
    int mask_ = 0;  // the save count in a layer that is a mask: nothing in it counts
};
// Whether a mask is only one rectangle, usually with a gradient, that fills all of it. Then it needs no layer.
class OneCover final : public SkNWayCanvas {
public:
    static bool in(const SkPicture *p, const SkIRect &all) { OneCover c(all); p->playback(&c); return c.fits_ && c.count_ == 1; }

private:
    explicit OneCover(const SkIRect &all) : SkNWayCanvas(1, 1), all_(all) { this->resetCanvas(all); }
    void add(const SkRect &r, const SkPaint &p) {
        count_++;
        fits_ = p.isSrcOver() && p.getStyle() == SkPaint::kFill_Style && !p.getImageFilter() && !p.getMaskFilter() && !p.getPathEffect() && this->isClipRect() && this->getDeviceClipBounds() == all_ &&
                this->getTotalMatrix().isScaleTranslate() && this->getTotalMatrix().mapRect(r).contains(SkRect::Make(all_));
    }
    void onDrawRect(const SkRect &r, const SkPaint &p) override { add(r, p); }
    void onDrawPath(const SkPath &path, const SkPaint &p) override { SkRect r; if (!path.isInverseFillType() && path.isRect(&r)) add(r, p); else count_ += 2; }
    void onDrawPaint(const SkPaint &) override { count_ += 2; }
    void onDrawOval(const SkRect &, const SkPaint &) override { count_ += 2; }
    void onDrawArc(const SkRect &, SkScalar, SkScalar, bool, const SkPaint &) override { count_ += 2; }
    void onDrawRRect(const SkRRect &, const SkPaint &) override { count_ += 2; }
    void onDrawDRRect(const SkRRect &, const SkRRect &, const SkPaint &) override { count_ += 2; }
    void onDrawRegion(const SkRegion &, const SkPaint &) override { count_ += 2; }
    void onDrawBehind(const SkPaint &) override { count_ += 2; }
    void onDrawPoints(PointMode, size_t, const SkPoint[], const SkPaint &) override { count_ += 2; }
    void onDrawImage2(const SkImage *, SkScalar, SkScalar, const SkSamplingOptions &, const SkPaint *) override { count_ += 2; }
    void onDrawImageRect2(const SkImage *, const SkRect &, const SkRect &, const SkSamplingOptions &, const SkPaint *, SrcRectConstraint) override { count_ += 2; }
    void onDrawImageLattice2(const SkImage *, const Lattice &, const SkRect &, SkFilterMode, const SkPaint *) override { count_ += 2; }
    void onDrawAtlas2(const SkImage *, const SkRSXform[], const SkRect[], const SkColor[], int, SkBlendMode, const SkSamplingOptions &, const SkRect *, const SkPaint *) override { count_ += 2; }
    void onDrawVerticesObject(const SkVertices *, SkBlendMode, const SkPaint &) override { count_ += 2; }
    void onDrawPatch(const SkPoint[], const SkColor[], const SkPoint[], SkBlendMode, const SkPaint &) override { count_ += 2; }
    void onDrawGlyphRunList(const sktext::GlyphRunList &, const SkPaint &) override { count_ += 2; }
    void onDrawTextBlob(const SkTextBlob *, SkScalar, SkScalar, const SkPaint &) override { count_ += 2; }
    void onDrawShadowRec(const SkPath &, const SkDrawShadowRec &) override { count_ += 2; }
    void onDrawPicture(const SkPicture *p, const SkMatrix *m, const SkPaint *paint) override { if (paint) count_ += 2; else SkCanvas::onDrawPicture(p, m, nullptr); }
    void onDrawDrawable(SkDrawable *, const SkMatrix *) override { count_ += 2; }
    void onDrawEdgeAAQuad(const SkRect &, const SkPoint[4], QuadAAFlags, const SkColor4f &, SkBlendMode) override { count_ += 2; }
    void onDrawEdgeAAImageSet2(const ImageSetEntry[], int, const SkPoint[], const SkMatrix[], const SkSamplingOptions &, const SkPaint *, SrcRectConstraint) override { count_ += 2; }
    SaveLayerStrategy getSaveLayerStrategy(const SaveLayerRec &rec) override { count_ += 2; return SkNWayCanvas::getSaveLayerStrategy(rec); }
    SkIRect all_;
    int count_ = 0;
    bool fits_ = false;
};
// Plays a recording of plain shapes and pictures with other paints. SkPaintFilterCanvas is as large as the canvas it draws to and
// begins at 0, 0. Recordings can lie anywhere, and everything in them that is outside of that would be missing.
class Changed : public SkNWayCanvas {
public:
    static SkIRect around(const SkRect &r) { return r.roundOut().makeOutset(1, 1); }

protected:
    Changed(SkCanvas *c, const SkIRect &all) : SkNWayCanvas(1, 1) { this->resetCanvas(all), addCanvas(c); }
    virtual void change(SkPaint &) const = 0;

private:
    using Base = SkNWayCanvas;
    SkPaint with(SkPaint p) const { change(p); return p; }
    void onDrawPaint(const SkPaint &p) override { Base::onDrawPaint(with(p)); }
    void onDrawRect(const SkRect &r, const SkPaint &p) override { Base::onDrawRect(r, with(p)); }
    void onDrawOval(const SkRect &r, const SkPaint &p) override { Base::onDrawOval(r, with(p)); }
    void onDrawRRect(const SkRRect &r, const SkPaint &p) override { Base::onDrawRRect(r, with(p)); }
    void onDrawDRRect(const SkRRect &a, const SkRRect &b, const SkPaint &p) override { Base::onDrawDRRect(a, b, with(p)); }
    void onDrawPath(const SkPath &path, const SkPaint &p) override { Base::onDrawPath(path, with(p)); }
    void onDrawImage2(const SkImage *i, SkScalar x, SkScalar y, const SkSamplingOptions &s, const SkPaint *p) override { const SkPaint n = with(p ? *p : SkPaint()); Base::onDrawImage2(i, x, y, s, &n); }
    void onDrawImageRect2(const SkImage *i, const SkRect &from, const SkRect &to, const SkSamplingOptions &s, const SkPaint *p, SrcRectConstraint c) override { const SkPaint n = with(p ? *p : SkPaint()); Base::onDrawImageRect2(i, from, to, s, &n, c); }
    // Piece by piece, or what is in them would keep its paint.
    void onDrawPicture(const SkPicture *p, const SkMatrix *m, const SkPaint *paint) override { SkCanvas::onDrawPicture(p, m, paint); }
    void onDrawDrawable(SkDrawable *d, const SkMatrix *m) override { SkCanvas::onDrawDrawable(d, m); }
};
class AsMask final : public Changed {
public:
    AsMask(SkCanvas *c, const SkIRect &all, SkBlendMode mode) : Changed(c, all), mode_(mode) {}

private:
    void change(SkPaint &p) const override { p.setBlendMode(mode_); }
    SkBlendMode mode_;
};
// Whether a recording draws only one shape or picture. Then its opacity can go into that, and no layer is needed.
class OneDrawing final : public SkNWayCanvas {
public:
    static bool in(const SkPicture *p, const SkIRect &all) { OneDrawing c(all); p->playback(&c); return c.count_ == 1; }

private:
    static constexpr int kMany = 100;
    explicit OneDrawing(const SkIRect &all) : SkNWayCanvas(1, 1) { this->resetCanvas(all); }
    void add(const SkPaint *p) { count_ += !p || (p->isSrcOver() && !p->getImageFilter()) ? 1 : kMany; }
    SaveLayerStrategy getSaveLayerStrategy(const SaveLayerRec &rec) override { count_ += kMany; return SkNWayCanvas::getSaveLayerStrategy(rec); }
    void onDrawPaint(const SkPaint &p) override { add(&p); }
    void onDrawRect(const SkRect &, const SkPaint &p) override { add(&p); }
    void onDrawOval(const SkRect &, const SkPaint &p) override { add(&p); }
    void onDrawRRect(const SkRRect &, const SkPaint &p) override { add(&p); }
    void onDrawDRRect(const SkRRect &, const SkRRect &, const SkPaint &p) override { add(&p); }
    void onDrawPath(const SkPath &, const SkPaint &p) override { add(&p); }
    void onDrawImage2(const SkImage *, SkScalar, SkScalar, const SkSamplingOptions &, const SkPaint *p) override { add(p); }
    void onDrawImageRect2(const SkImage *, const SkRect &, const SkRect &, const SkSamplingOptions &, const SkPaint *p, SrcRectConstraint) override { add(p); }
    // The rest draws several things, which may lie on each other, or isn't worth a look.
    void onDrawBehind(const SkPaint &) override { count_ += kMany; }
    void onDrawRegion(const SkRegion &, const SkPaint &) override { count_ += kMany; }
    void onDrawArc(const SkRect &, SkScalar, SkScalar, bool, const SkPaint &) override { count_ += kMany; }
    void onDrawPoints(PointMode, size_t, const SkPoint[], const SkPaint &) override { count_ += kMany; }
    void onDrawImageLattice2(const SkImage *, const Lattice &, const SkRect &, SkFilterMode, const SkPaint *) override { count_ += kMany; }
    void onDrawAtlas2(const SkImage *, const SkRSXform[], const SkRect[], const SkColor[], int, SkBlendMode, const SkSamplingOptions &, const SkRect *, const SkPaint *) override { count_ += kMany; }
    void onDrawVerticesObject(const SkVertices *, SkBlendMode, const SkPaint &) override { count_ += kMany; }
    void onDrawPatch(const SkPoint[], const SkColor[], const SkPoint[], SkBlendMode, const SkPaint &) override { count_ += kMany; }
    void onDrawGlyphRunList(const sktext::GlyphRunList &, const SkPaint &) override { count_ += kMany; }
    void onDrawTextBlob(const SkTextBlob *, SkScalar, SkScalar, const SkPaint &) override { count_ += kMany; }
    void onDrawShadowRec(const SkPath &, const SkDrawShadowRec &) override { count_ += kMany; }
    void onDrawPicture(const SkPicture *, const SkMatrix *, const SkPaint *) override { count_ += kMany; }
    void onDrawDrawable(SkDrawable *, const SkMatrix *) override { count_ += kMany; }
    void onDrawEdgeAAQuad(const SkRect &, const SkPoint[4], QuadAAFlags, const SkColor4f &, SkBlendMode) override { count_ += kMany; }
    void onDrawEdgeAAImageSet2(const ImageSetEntry[], int, const SkPoint[], const SkMatrix[], const SkSamplingOptions &, const SkPaint *, SrcRectConstraint) override { count_ += kMany; }
    int count_ = 0;
};
class Fainter final : public Changed {
public:
    Fainter(SkCanvas *c, const SkIRect &all, float alpha) : Changed(c, all), alpha_(alpha) {}

private:
    void change(SkPaint &p) const override { p.setAlphaf(p.getAlphaf() * alpha_); }
    float alpha_;
};
// Whether a recording draws nothing but one layer, usually a blurred one. A group around it that only fades and blends can leave that to
// this layer. Large soft circles that light each other up are a common background, and a second layer around each was half of their work.
class OneLayer final : public SkNWayCanvas {
public:
    static bool in(const SkPicture *p, const SkIRect &all) { OneLayer c(all); p->playback(&c); return c.layers_ == 1 && c.fits_; }
    // The same recording, with a layer that fades and blends like `outer` too
    static void draw(SkCanvas *to, const SkPicture *p, const SkIRect &all, const SkPaint &outer) { OneLayer c(all); c.addCanvas(c.to_ = to), c.outer_ = &outer; p->playback(&c); }

private:
    explicit OneLayer(const SkIRect &all) : SkNWayCanvas(1, 1) { this->resetCanvas(all); }
    SaveLayerStrategy getSaveLayerStrategy(const SaveLayerRec &rec) override {
        if (inside_) return SkNWayCanvas::getSaveLayerStrategy(rec);
        inside_ = this->getSaveCount() + 1, layers_++;
        fits_ &= !rec.fBackdrop && !rec.fSaveLayerFlags && (!rec.fPaint || rec.fPaint->isSrcOver());
        if (!to_) return SkNWayCanvas::getSaveLayerStrategy(rec);
        SkPaint paint = rec.fPaint ? *rec.fPaint : SkPaint();
        paint.setAlphaf(paint.getAlphaf() * outer_->getAlphaf());
        paint.setBlender(sk_ref_sp(outer_->getBlender()));
        to_->saveLayer(SaveLayerRec(rec.fBounds, &paint, 0));
        return kNoLayer_SaveLayerStrategy;
    }
    void didRestore() override { if (inside_ && this->getSaveCount() < inside_) inside_ = 0; }
    // Anything beside the layer
    void add() { if (!inside_) fits_ = false; }
    using Base = SkNWayCanvas;
    void onDrawPaint(const SkPaint &p) override { add(), Base::onDrawPaint(p); }
    void onDrawBehind(const SkPaint &p) override { add(), Base::onDrawBehind(p); }
    void onDrawRect(const SkRect &r, const SkPaint &p) override { add(), Base::onDrawRect(r, p); }
    void onDrawOval(const SkRect &r, const SkPaint &p) override { add(), Base::onDrawOval(r, p); }
    void onDrawArc(const SkRect &r, SkScalar a, SkScalar b, bool c, const SkPaint &p) override { add(), Base::onDrawArc(r, a, b, c, p); }
    void onDrawRRect(const SkRRect &r, const SkPaint &p) override { add(), Base::onDrawRRect(r, p); }
    void onDrawDRRect(const SkRRect &a, const SkRRect &b, const SkPaint &p) override { add(), Base::onDrawDRRect(a, b, p); }
    void onDrawRegion(const SkRegion &r, const SkPaint &p) override { add(), Base::onDrawRegion(r, p); }
    void onDrawPath(const SkPath &path, const SkPaint &p) override { add(), Base::onDrawPath(path, p); }
    void onDrawPoints(PointMode m, size_t n, const SkPoint at[], const SkPaint &p) override { add(), Base::onDrawPoints(m, n, at, p); }
    void onDrawImage2(const SkImage *i, SkScalar x, SkScalar y, const SkSamplingOptions &s, const SkPaint *p) override { add(), Base::onDrawImage2(i, x, y, s, p); }
    void onDrawImageRect2(const SkImage *i, const SkRect &from, const SkRect &to, const SkSamplingOptions &s, const SkPaint *p, SrcRectConstraint c) override { add(), Base::onDrawImageRect2(i, from, to, s, p, c); }
    void onDrawImageLattice2(const SkImage *i, const Lattice &l, const SkRect &r, SkFilterMode f, const SkPaint *p) override { add(), Base::onDrawImageLattice2(i, l, r, f, p); }
    void onDrawAtlas2(const SkImage *i, const SkRSXform x[], const SkRect r[], const SkColor c[], int n, SkBlendMode m, const SkSamplingOptions &s, const SkRect *b, const SkPaint *p) override { add(), Base::onDrawAtlas2(i, x, r, c, n, m, s, b, p); }
    void onDrawVerticesObject(const SkVertices *v, SkBlendMode m, const SkPaint &p) override { add(), Base::onDrawVerticesObject(v, m, p); }
    void onDrawPatch(const SkPoint a[], const SkColor b[], const SkPoint t[], SkBlendMode m, const SkPaint &p) override { add(), Base::onDrawPatch(a, b, t, m, p); }
    void onDrawGlyphRunList(const sktext::GlyphRunList &l, const SkPaint &p) override { add(), Base::onDrawGlyphRunList(l, p); }
    void onDrawTextBlob(const SkTextBlob *b, SkScalar x, SkScalar y, const SkPaint &p) override { add(), Base::onDrawTextBlob(b, x, y, p); }
    void onDrawShadowRec(const SkPath &path, const SkDrawShadowRec &r) override { add(), Base::onDrawShadowRec(path, r); }
    void onDrawPicture(const SkPicture *p, const SkMatrix *m, const SkPaint *paint) override { add(), Base::onDrawPicture(p, m, paint); }
    void onDrawDrawable(SkDrawable *d, const SkMatrix *m) override { add(), Base::onDrawDrawable(d, m); }
    void onDrawEdgeAAQuad(const SkRect &r, const SkPoint c[4], QuadAAFlags f, const SkColor4f &color, SkBlendMode m) override { add(), Base::onDrawEdgeAAQuad(r, c, f, color, m); }
    void onDrawEdgeAAImageSet2(const ImageSetEntry e[], int n, const SkPoint c[], const SkMatrix m[], const SkSamplingOptions &s, const SkPaint *p, SrcRectConstraint k) override { add(), Base::onDrawEdgeAAImageSet2(e, n, c, m, s, p, k); }
    SkCanvas *to_ = nullptr;
    const SkPaint *outer_ = nullptr;
    int inside_ = 0, layers_ = 0;
    bool fits_ = true;
};
bool only_blends(const SkPaint &p) { return p.asBlendMode() && !p.getImageFilter() && !p.getColorFilter() && !p.getShader() && !p.getMaskFilter(); }
bool only_alpha(const SkPaint &p) { return p.isSrcOver() && !p.getImageFilter() && !p.getColorFilter() && !p.getShader() && !p.getMaskFilter(); }
}  // namespace

struct SrContext : SrObject {
    struct State {
        SkColor4f fill = SkColors::kBlack, stroke = SkColors::kBlack;
        double width = 1, miter = 10, alpha = 1, dash_phase = 0;
        int cap = 0, join = 0, blend = 0, filter = SR_FILTER_LINEAR;
        std::vector<double> dash;
        bool aa = true;
        SrSize shadow_offset{};
        double shadow_blur = 0;
        bool shadow_turns = false;  // with the matrix
        SkColor4f shadow = SkColors::kTransparent;
    };
    std::unique_ptr<SkPictureRecorder> recorder;
    sk_sp<SkSurface> surface;
    bool shares_pixels = false;  // sr_context_shares_pixels
    std::unique_ptr<Frame> frame;  // for large pictures: draws on several cores, once somebody looks
    SkCanvas *canvas = nullptr;
    double scale = 1;
    bool is_page = false;  // of a PDF
    std::vector<State> stack{State{}};
    State &s() { return stack.back(); }

    bool turns() const { return canvas->getLocalToDeviceAs3x3().isSimilarity(); }
    sk_sp<SkImageFilter> shadow() {
        State &st = s();
        if (st.shadow.fA <= 0) return nullptr;
        if (st.shadow_turns) return soft_shadow({(float)st.shadow_offset.width, (float)st.shadow_offset.height}, (float)st.shadow_blur / 2, st.shadow, turns());
        // Core Graphics keeps shadows in base space, whatever the transform.
        SkMatrix m = canvas->getLocalToDeviceAs3x3();
        m.postScale((float)(1 / scale), (float)(1 / scale));
        SkVector off = {(float)st.shadow_offset.width, (float)st.shadow_offset.height};
        float k = 1;
        if (auto i = m.invert()) {
            off = i->mapVector(off.x(), off.y());
            k = std::sqrt(std::fabs(i->getScaleX() * i->getScaleY() - i->getSkewX() * i->getSkewY()));
        }
        float sigma = (float)st.shadow_blur / 2 * k;
        return soft_shadow(off, sigma, st.shadow, turns());
    }
    bool knows_pixels() const { return !recorder && !(frame && frame->records()); }
    bool on_frame() const { return frame && canvas == frame->canvas(); }
    SkPaint paint(bool stroke = false) {
        if (on_frame()) frame->count();
        State &st = s();
        SkPaint p;
        SkColor4f c = stroke ? st.stroke : st.fill;
        c.fA *= (float)st.alpha;
        p.setColor4f(c);
        p.setAntiAlias(st.aa);
        set_blend(p, st.blend);
        // A clear colour has no shadow. With a mode such as copy, an empty one would clear everything around the shape.
        if (c.fA > 0) p.setImageFilter(shadow());
        if (stroke) {
            configure_stroke(p, st.width, st.cap, st.join, st.miter);
            p.setPathEffect(dash_effect(st.dash.data(), (int)st.dash.size(), st.dash_phase));
        }
        return p;
    }
    SkPaint image_paint() {
        SkPaint p = paint();
        p.setColor4f({0, 0, 0, (float)s().alpha});
        p.setImageFilter(shadow());
        return p;
    }
    bool plain() { return s().blend == SR_BLEND_NORMAL && s().shadow.fA <= 0; }
    // What is drawn in a group is recorded first. Its bounds are then known, so
    // the layer, and any blur or shadow, covers that much and not the screen.
    struct KeptPage;
    struct Group {
        size_t depth;  // of `stack` inside the group
        SkCanvas *outer;
        SkPaint paint;
        std::unique_ptr<SkPictureRecorder> recorder;
        std::shared_ptr<SkRect> contents;    // where they are, once recorded
        SkRect least = SkRect::MakeEmpty();  // changes this much even if nothing is drawn there
        SkImageFilter *shader = nullptr;     // held by the paint
        bool live = false;  // holds drawing that has to see the real pixels
        bool masked = false;  // a layer in it only takes away
        std::optional<SkIRect> mask = {};  // it is such a layer itself, for these pixels
        std::shared_ptr<KeptPage> page = {};  // what glass in a soft edge sees beside it
    };
    // Pixels around the start of a soft edge, from before anything that continues into it was drawn.
    struct KeptPage {
        SkRect area;
        bool down;
        SkRect inside() const { return down ? SkRect::MakeLTRB(area.fLeft, area.fTop, area.fRight, std::min(area.fTop + 60, area.fBottom)) : SkRect::MakeLTRB(area.fLeft, std::max(area.fBottom - 60, area.fTop), area.fRight, area.fBottom); }
        SkIPoint from = {0, 0};  // the first pixel, from the edge's top left corner
        int width = 0, height = 0, bytes = 0;
        std::vector<char> pixels = {};
        // Puts back those inside the edge, or those beside it.
        void put(const SkIRect &edge, bool inside, char *to, const SkImageInfo &info, size_t stride, SkIPoint at) const {
            if (pixels.empty() || bytes != info.bytesPerPixel()) return;
            const SkIPoint first = edge.topLeft() + from;
            const int left = std::max(first.x(), at.x()), right = std::min(first.x() + width, at.x() + info.width());
            if (left >= right) return;
            for (int y = std::max(first.y(), at.y()); y < std::min(first.y() + height, at.y() + info.height()); y++)
                if ((y >= edge.top() && y < edge.bottom()) == inside)
                    std::memcpy(to + (y - at.y()) * stride + (size_t)(left - at.x()) * bytes, pixels.data() + ((size_t)(y - first.y()) * width + left - first.x()) * bytes, (size_t)(right - left) * bytes);
        }
    };
    std::vector<std::shared_ptr<KeptPage>> pages;
    void put_page_back(std::shared_ptr<KeptPage> page) {
        auto work = [page](SkCanvas *c) {
            SkImageInfo info;
            size_t stride;
            SkIPoint at;
            if (char *pixels = (char *)c->accessTopLayerPixels(&info, &stride, &at)) page->put(c->getLocalToDeviceAs3x3().mapRect(page->area).round(), true, pixels, info, stride, at);
        };
        if (!draw_live(work, page->inside())) work(canvas);
    }
    void keep_page(const SkRect &area, bool down) {
        if (!canvas || area.isEmpty()) return;
        auto page = std::make_shared<KeptPage>(KeptPage{area, down});
        if (pages.size() > 16) pages.erase(pages.begin());  // nobody came for them
        pages.push_back(page);
        constexpr float kReach = 120;  // glass looks about as far
        SkRect band = page->inside();
        if (down) band.fTop -= kReach; else band.fBottom += kReach;
        auto work = [page, band](SkCanvas *c) {
            page->pixels.clear();
            const SkMatrix m = c->getLocalToDeviceAs3x3();
            if (!m.isScaleTranslate()) return;
            const SkIRect edge = m.mapRect(page->area).round();
            SkIRect rows = m.mapRect(band).round();
            SkImageInfo info;
            size_t stride;
            SkIPoint at;
            const char *pixels = (const char *)c->accessTopLayerPixels(&info, &stride, &at);
            if (!pixels || !rows.intersect(SkIRect::MakeXYWH(at.x(), at.y(), info.width(), info.height()))) return;
            page->from = rows.topLeft() - edge.topLeft();
            page->width = rows.width(), page->height = rows.height(), page->bytes = info.bytesPerPixel();
            const size_t line = (size_t)rows.width() * page->bytes;
            page->pixels.resize(line * rows.height());
            for (int y = 0; y < rows.height(); y++)
                std::memcpy(page->pixels.data() + y * line, pixels + (rows.top() - at.y() + y) * stride + (size_t)(rows.left() - at.x()) * page->bytes, line);
        };
        if (!draw_live(work, band)) work(canvas);
    }
    std::vector<Group> groups;
    bool live = false;  // the same for a whole recording
    bool erases = false;  // the recording can take away what is under it, so it needs a layer of its own
    void check_blend(int m) { if (groups.empty() && !is_glass_blend(m) && m >= SR_BLEND_CLEAR && m <= SR_BLEND_XOR && m != SR_BLEND_SOURCE_ATOP && m != SR_BLEND_DESTINATION_OVER) erases = true; }
    static bool needs_everything(const SkPaint &p) {  // changes pixels outside what is drawn
        // The only blenders without a mode are the ones for glass.
        switch (p.getBlendMode_or(SkBlendMode::kSrcOver)) {
        case SkBlendMode::kClear: case SkBlendMode::kSrc: case SkBlendMode::kSrcIn: case SkBlendMode::kSrcOut:
        case SkBlendMode::kDstIn: case SkBlendMode::kDstATop: case SkBlendMode::kModulate: return true;
        default: return p.getImageFilter() && !is_shader(p.getImageFilter()) && !p.getImageFilter()->canComputeFastBounds();  // a shader effect knows its bounds
        }
    }
    void begin_group(const SkPaint &p) {
        const SkM44 m = canvas->getLocalToDevice();
        SkRect local = canvas->getLocalClipBounds();
        if (needs_everything(p) || m.asM33().hasPerspective() || !m.asM33().invert() || local.isEmpty()) {
            const bool mask = only_inside(p);
            if (!groups.empty() && mask) groups.back().masked = true;
            if (mask && p.getAlpha() == 255 && !p.getImageFilter() && !p.getColorFilter() && !local.isEmpty() && !m.asM33().hasPerspective() && m.asM33().invert()) {
                Group g{stack.size() + 1, canvas, p, std::make_unique<SkPictureRecorder>(), nullptr};
                g.mask = canvas->getDeviceClipBounds();
                canvas = g.recorder->beginRecording(SkRect::Make(*g.mask));
                canvas->setMatrix(m);
                groups.push_back(std::move(g));
            } else {
                canvas->saveLayer(nullptr, &p);
            }
        } else {
            // Things outside the clip can still throw a shadow or blur into it.
            if (auto *f = p.getImageFilter()) {
                SkRect out = f->computeFastBounds(local);
                float x = std::max(local.fLeft - out.fLeft, out.fRight - local.fRight), y = std::max(local.fTop - out.fTop, out.fBottom - local.fBottom);
                local.outset(std::max(x, 0.f), std::max(y, 0.f));
            }
            Group g{stack.size() + 1, canvas, p, std::make_unique<SkPictureRecorder>(), nullptr};
            KnownBounds bounds;
            canvas = g.recorder->beginRecording(SkRect::Make(m.asM33().mapRect(local).roundOut()), &bounds);
            canvas->setMatrix(m);
            g.contents = bounds.all;
            groups.push_back(std::move(g));
        }
        stack.push_back(s());
        s().alpha = 1;
        s().blend = SR_BLEND_NORMAL;
        s().shadow = SkColors::kTransparent;
    }
    // The rest of the content is drawn already, beside the edge. Glass in the edge would see its own other half there, and get a
    // little brighter than that. So there goes the page as it was before, if it was kept, and else the mirror image of the page
    // inside the edge.
    void mirror_page(const SkRect &area, std::shared_ptr<KeptPage> page) {
        auto work = [area, page = std::move(page)](SkCanvas *c) {
            const SkIRect edge = c->getLocalToDeviceAs3x3().mapRect(area).round();
            SkImageInfo info;
            size_t stride;
            SkIPoint at;
            char *pixels = (char *)c->accessTopLayerPixels(&info, &stride, &at);
            if (!pixels) return;
            const int top = std::clamp(edge.top() - at.y(), 0, info.height()), bottom = std::clamp(edge.bottom() - at.y(), top, info.height());
            if (bottom == top) return;
            for (int y = 0; y < info.height(); y++) {
                if (y >= top && y < bottom) continue;
                const int from = y < top ? std::min(2 * top - 1 - y, bottom - 1) : std::max(2 * bottom - 1 - y, top);
                std::memcpy(pixels + y * stride, pixels + from * stride, info.width() * (size_t)info.bytesPerPixel());
            }
            if (page) page->put(edge, false, pixels, info, stride, at);
        };
        if (!draw_live(work)) work(canvas);
    }
    void end_group() {
        Group g = std::move(groups.back());
        groups.pop_back();
        canvas = g.outer;
        if (g.mask) {
            sk_sp<SkPicture> p;
            sk_sp<SkDrawable> d;
            if (g.live) d = g.recorder->finishRecordingAsDrawable(), (groups.empty() ? live : groups.back().live) = true; else p = g.recorder->finishRecordingAsPicture();
            const bool plain = p && OneCover::in(p.get(), *g.mask);
            if (plain) canvas->save(); else canvas->saveLayer(nullptr, &g.paint);
            canvas->setMatrix(SkM44());
            if (plain) { AsMask with(canvas, *g.mask, *g.paint.asBlendMode()); p->playback(&with); } else if (d) canvas->drawDrawable(d.get()); else canvas->drawPicture(p);
            canvas->restore();
            return;
        }
        sk_sp<SkPicture> picture;
        sk_sp<SkDrawable> drawable;
        SkRect box;
        if (g.live) {
            drawable = g.recorder->finishRecordingAsDrawable();
            box = *g.contents;
            (groups.empty() ? live : groups.back().live) = true;
        } else {
            picture = g.recorder->finishRecordingAsPicture();
            box = picture->cullRect();
        }
        // For Skia, a mask fills everything.
        if (g.masked) box = WithoutMasks::bounds(box, [&](SkCanvas *c) { if (drawable) drawable->draw(c); else picture->playback(c); });
        if (g.masked && picture && !box.isEmpty()) {
            // The same without what the masks don't show, or a gradient in a text makes the layers around it as large as the screen.
            const SkRect seen = SkRect::Make(box.roundOut()).makeOutset(1, 1);
            SkPictureRecorder less;
            SkCanvas *c = less.beginRecording(seen);
            c->clipRect(seen), c->drawPicture(picture);
            picture = less.finishRecordingAsPicture();
        }
        auto inverse = canvas->getLocalToDeviceAs3x3().invert();
        if (g.shader && !box.isEmpty()) shader_filter_add(g.shader, inverse->mapRect(box));
        box.join(g.least);
        if (box.isEmpty()) return;
        if (picture && picture->approximateOpCount() <= 12 && only_alpha(g.paint) && OneDrawing::in(picture.get(), Changed::around(box))) {
            canvas->save();
            canvas->setMatrix(SkM44());
            Fainter fainter(canvas, Changed::around(box), g.paint.getAlphaf());
            picture->playback(&fainter);
            canvas->restore();
            return;
        }
        if (picture && picture->approximateOpCount() <= 12 && only_blends(g.paint) && OneLayer::in(picture.get(), Changed::around(box))) {
            canvas->save();
            canvas->setMatrix(SkM44());
            OneLayer::draw(canvas, picture.get(), Changed::around(box), g.paint);
            canvas->restore();
            return;
        }
        SkRect local = inverse->mapRect(SkRect::Make(box.roundOut()).makeOutset(1, 1));
        // Skia takes a blender of its own kind to change everything it can reach.
        canvas->save();
        if (!g.paint.asBlendMode()) canvas->clipRect(local);
        // Glass in a soft edge shows the page behind it, so there the layer begins as a copy of that. Blurred and laid over itself,
        // partly see-through, the copy hardly changes the page.
        const SkRect *edge = g.live ? soft_edge_area(g.paint.getImageFilter()) : nullptr;
        // With a mask too. It cuts the copy, which goes back over what it was copied from.
        const bool behind = g.live && g.masked && !g.paint.getImageFilter() && !g.paint.getColorFilter() && g.paint.getBlendMode_or(SkBlendMode::kClear) == SkBlendMode::kSrcOver;
        canvas->saveLayer(SkCanvas::SaveLayerRec(&local, &g.paint, edge || behind ? (SkCanvas::SaveLayerFlags)SkCanvas::kInitWithPrevious_SaveLayerFlag : 0));
        if (edge) mirror_page(*edge, std::move(g.page));
        canvas->setMatrix(SkM44());
        if (drawable) canvas->drawDrawable(drawable.get());
        else if (on_frame()) draw_whole(canvas, picture);
        else canvas->drawPicture(picture);
        canvas->restore();
        canvas->restore();
    }
    // Drawing that reads the pixels under it waits until the group is drawn.
    bool draw_live(std::function<void(SkCanvas *)> draw, const SkRect &area = kAnywhere, uint64_t key = 0, const void *cache = nullptr, const SkRect &tight = SkRect::MakeEmpty(), std::optional<Plain> plain = {}) {
        if (on_frame()) { draw_reading(canvas, area, std::move(draw), key, cache, tight, plain); return true; }
        if (groups.empty() && !recorder) return false;
        auto d = sk_make_sp<LiveDrawable>();
        d->draw = std::move(draw);
        d->whole = area, d->key = key, d->cache = cache, d->tight = tight, d->plain = plain;
        d->area = canvas->getLocalClipBounds().makeOutset(LiveDrawable::kMore, LiveDrawable::kMore);
        if (!d->area.intersect(area)) return true;
        canvas->drawDrawable(d.get());
        (groups.empty() ? live : groups.back().live) = true;
        return true;
    }
};
// True for a recording, which then knows that something in it has to wait for the pixels behind it.
bool context_waits(SrContext *c) {
    if (!c || (c->groups.empty() && !c->recorder)) return false;
    (c->groups.empty() ? c->live : c->groups.back().live) = true;
    return true;
}
bool context_draw_live(SrContext *c, std::function<void(SkCanvas *)> draw) { return c && c->draw_live(std::move(draw)); }
SkCanvas *context_canvas(SrContext *c) { return c ? c->canvas : nullptr; }
const Frame *context_frame(SrContext *c) { return c && c->on_frame() ? c->frame.get() : nullptr; }
#define NEED_CANVAS(...) if (!c || !c->canvas) return __VA_ARGS__

SrContext *sr_context_create_recording(SrSize size) { return sr_context_create_recording_rect({{0, 0}, size}); }
SrContext *sr_context_create_recording_rect(SrRect rect) {
    auto *c = new SrContext;
    c->recorder = std::make_unique<SkPictureRecorder>();
    c->canvas = c->recorder->beginRecording(sk(rect));
    return c;
}
SrContext *sr_context_create_page(SrSize size) {
    SrContext *c = sr_context_create_recording(size);
    if (c) c->is_page = true;
    return c;
}
bool sr_context_is_page(const SrContext *c) { return c && c->is_page; }
SrPicture *sr_context_finish_recording(SrContext *c) {
    NEED_CANVAS(nullptr);
    if (!c->recorder) return nullptr;
    while (!c->groups.empty()) c->end_group();
    c->canvas->restoreToCount(1);
    auto *p = new SrPicture;
    p->erases = c->erases;
    if (c->live) {
        p->live = c->recorder->finishRecordingAsDrawable();
        p->picture = p->live->makePictureSnapshot();
    } else p->picture = c->recorder->finishRecordingAsPicture();
    c->canvas = nullptr;
    c->recorder.reset();
    return p;
}
// `own`: nobody else sees the pixels.
static SrContext *context_on(sk_sp<SkSurface> s, double scale, bool own) {
    if (!s || !(scale > 0)) return nullptr;
    auto *c = new SrContext;
    c->surface = s;
    if (own && s->width() * s->height() > 250000) c->frame = Frame::make(s);
    c->canvas = c->frame ? c->frame->canvas() : s->getCanvas();
    c->scale = scale;
    c->canvas->scale((float)scale, (float)scale);
    return c;
}
SrContext *sr_context_create_bitmap(int32_t w, int32_t h, double scale) { return context_on(make_surface(w, h), scale, true); }
SrContext *sr_context_create_bitmap_on(void *pixels, int32_t w, int32_t h, int64_t stride, SrPixelFormat format, double scale) {
    if (w <= 0 || h <= 0 || w > 32767 || h > 32767) return nullptr;
    SkColorType type; SkAlphaType alpha = kPremul_SkAlphaType;
    const bool p3 = format & SR_PIXELS_DISPLAY_P3;
    switch ((int)format & ~SR_PIXELS_DISPLAY_P3) {
    case SR_PIXELS_RGBA: type = kRGBA_8888_SkColorType; break;
    case SR_PIXELS_RGBX: type = kRGB_888x_SkColorType; alpha = kOpaque_SkAlphaType; break;
    // Skia has no BGRX. Marked opaque, BGRA is drawn the same way.
    case SR_PIXELS_BGRX: type = kBGRA_8888_SkColorType; alpha = kOpaque_SkAlphaType; break;
    case SR_PIXELS_BGRA: type = kBGRA_8888_SkColorType; break;
    case SR_PIXELS_ALPHA: type = kAlpha_8_SkColorType; break;
    case SR_PIXELS_GRAY: type = kGray_8_SkColorType; alpha = kOpaque_SkAlphaType; break;
    default: return nullptr;
    }
    auto info = SkImageInfo::Make(w, h, type, alpha, p3 ? display_p3() : SkColorSpace::MakeSRGB());
    if (stride < (int64_t)info.minRowBytes()) return nullptr;
    SkSurfaceProps props(0, kUnknown_SkPixelGeometry, 0.0f, 1.0f);
    return context_on(pixels ? SkSurfaces::WrapPixels(info, pixels, (size_t)stride, &props) : SkSurfaces::Raster(info, (size_t)stride, &props), scale, false);
}
SrContext *sr_context_create_frame_on(void *pixels, int32_t w, int32_t h, int64_t stride, double scale) {
    auto *c = context_on(surface_on(pixels, w, h, stride), scale, true);
    if (c) c->canvas->clear(SK_ColorTRANSPARENT);
    return c;
}
SrContext *sr_context_create_later_on(void *pixels, int32_t w, int32_t h, int64_t stride, double scale) {
    auto s = surface_on(pixels, w, h, stride);
    if (!s || !(scale > 0)) return nullptr;
    auto *c = new SrContext;
    c->surface = std::move(s);
    c->frame = Frame::make_recording(w, h);
    c->canvas = c->frame->canvas();
    c->scale = scale;
    c->canvas->clear(SK_ColorTRANSPARENT);
    c->canvas->scale((float)scale, (float)scale);
    return c;
}
void sr_context_draw_start(SrContext *c, SrDone done, void *user) {
    NEED_CANVAS();
    if (!c->frame || !c->frame->records()) return;
    sr_drawing_wait();
    while (!c->groups.empty()) c->end_group();
    c->canvas->restoreToCount(1);
    c->canvas = nullptr;
    draw_later(c->surface, c->frame->finish_recording(), true, nullptr, done, user);
}
void sr_context_flush(SrContext *c) {
    if (!c || !c->frame) return;
    if (!c->frame->records()) { c->frame->flush(); return; }
    sr_context_draw_start(c, nullptr, nullptr);
    sr_drawing_wait();
}
void sr_context_shares_pixels(SrContext *c) { if (c) c->shares_pixels = true; }
void *sr_context_pixels(SrContext *c) {
    sr_context_flush(c);
    SkPixmap now;
    if (!c || !c->surface) return nullptr;
    // An image that was made before keeps what it shows.
    if (!c->shares_pixels) c->surface->notifyContentWillChange(SkSurface::kRetain_ContentChangeMode);
    c->shares_pixels = true;
    return c->surface->peekPixels(&now) ? now.writable_addr() : nullptr;
}
SrImage *sr_context_copy_image(SrContext *c) {
    sr_context_flush(c);
    // Skia hands out the same picture until something is drawn, and doesn't see what the app writes into the pixels itself. Also, nobody fills in the
    // alpha of pixels that have none, and pictures may be drawn with it.
    SkPixmap now;
    if (c && c->surface && c->surface->peekPixels(&now) && (c->shares_pixels || now.isOpaque()) && (!now.colorSpace() || now.colorSpace()->isSRGB())) {
        const SkColorType type = now.colorType();
        const bool four = type == kRGBA_8888_SkColorType || type == kRGB_888x_SkColorType || type == kBGRA_8888_SkColorType, blue = type == kBGRA_8888_SkColorType;
        const SrPixelFormat format = type == kAlpha_8_SkColorType ? SR_PIXELS_ALPHA : type == kGray_8_SkColorType ? SR_PIXELS_GRAY : now.isOpaque() ? (blue ? SR_PIXELS_BGRX : SR_PIXELS_RGBX) : blue ? SR_PIXELS_BGRA : SR_PIXELS_RGBA;
        if (four || format == SR_PIXELS_ALPHA || format == SR_PIXELS_GRAY) return sr_image_create_pixels(now.addr(), now.width(), now.height(), (int64_t)now.rowBytes(), format, c->scale);
    }
    if (c && c->surface && c->shares_pixels && c->surface->peekPixels(&now)) return wrap_image(in_srgb(SkImages::RasterFromPixmapCopy(now)), c->scale);
    return c && c->surface ? wrap_image(in_srgb(c->surface->makeImageSnapshot()), c->scale) : nullptr;
}

void sr_context_save(SrContext *c) { NEED_CANVAS(); c->canvas->save(); c->stack.push_back(SrContext::State(c->s())); }
void sr_context_restore(SrContext *c) {
    NEED_CANVAS();
    if (c->stack.size() <= 1) return;
    if (!c->groups.empty() && c->groups.back().depth == c->stack.size()) c->end_group();
    else c->canvas->restore();
    c->stack.pop_back();
}
void sr_context_translate(SrContext *c, double x, double y) { NEED_CANVAS(); c->canvas->translate((float)x, (float)y); }
void sr_context_scale(SrContext *c, double x, double y) { NEED_CANVAS(); c->canvas->scale((float)x, (float)y); }
void sr_context_rotate(SrContext *c, double r) { NEED_CANVAS(); c->canvas->rotate(deg(r)); }
void sr_context_concat(SrContext *c, SrAffine t) { NEED_CANVAS(); c->canvas->concat(sk(t)); }
SrAffine sr_context_get_ctm(const SrContext *c) {
    NEED_CANVAS(sr_affine_identity());
    SkMatrix m = c->canvas->getLocalToDeviceAs3x3();
    m.postScale((float)(1 / c->scale), (float)(1 / c->scale));
    return {m.getScaleX(), m.getSkewY(), m.getSkewX(), m.getScaleY(), m.getTranslateX(), m.getTranslateY()};
}
void sr_context_clip_rect(SrContext *c, SrRect r) { NEED_CANVAS(); c->canvas->clipRect(sk(r), c->s().aa); }
void sr_context_clip_path(SrContext *c, const SrPath *p, bool eo) { NEED_CANVAS(); c->canvas->clipPath(p ? p->drawn(eo) : SkPath(), c->s().aa); }
void sr_context_clip_image(SrContext *c, const SrImage *i, SrRect r, bool upside_down) {
    NEED_CANVAS();
    if (!i || !i->image) return;
    const SkRect to = sk(r);
    SkMatrix m = SkMatrix::RectToRectOrIdentity(SkRect::Make(i->image->bounds()), to);
    if (upside_down) m.postConcat(SkMatrix::MakeAll(1, 0, 0, 0, -1, to.top() + to.bottom(), 0, 0, 1));
    auto shader = i->image->makeShader(SkTileMode::kClamp, SkTileMode::kClamp, sampling(c->s().filter), &m);
    if (i->image->isOpaque()) shader = shader->makeWithColorFilter(SkLumaColorFilter::Make());
    c->canvas->clipRect(to, c->s().aa);
    c->canvas->clipShader(std::move(shader));
}
void sr_context_reset_clip(SrContext *c) { NEED_CANVAS(); SkCanvasPriv::ResetClip(c->canvas); }
SrPath *sr_context_copy_stroke_outline(const SrContext *c, const SrPath *p) {
    if (!c || !p) return nullptr;
    auto &s = c->stack.back();
    SrPath *dashed = s.dash.empty() ? nullptr : sr_path_copy_dashed(p, s.dash_phase, s.dash.data(), (int32_t)s.dash.size());
    SrPath *r = sr_path_copy_stroked(dashed ? dashed : p, s.width, (SrLineCap)s.cap, (SrLineJoin)s.join, s.miter);
    sr_release(dashed);
    return r;
}
SrRect sr_context_get_clip_bounds(const SrContext *c) { NEED_CANVAS(SrRect{}); return sr(c->canvas->getLocalClipBounds()); }

#define SETTER(name, type, stmt) void sr_context_set_##name(SrContext *c, type v) { if (c) { auto &s = c->s(); stmt; } }
SETTER(fill_color, SrColor, s.fill = sk(v))
SETTER(stroke_color, SrColor, s.stroke = sk(v))
SrColor sr_context_fill_color(const SrContext *c) {
    if (!c) return {0, 0, 0, 1};
    SkColor4f f = const_cast<SrContext *>(c)->s().fill;
    return {f.fR, f.fG, f.fB, f.fA};
}
SETTER(line_width, double, s.width = std::max(0.0, v))
SETTER(line_cap, SrLineCap, s.cap = v)
SETTER(line_join, SrLineJoin, s.join = v)
SETTER(miter_limit, double, s.miter = v)
SETTER(alpha, double, s.alpha = std::clamp(v, 0.0, 1.0))
SETTER(blend_mode, SrBlendMode, s.blend = v; c->check_blend(v))
SETTER(antialias, bool, s.aa = v)
SETTER(image_filter, SrImageFilter, s.filter = v)
void sr_context_set_line_dash(SrContext *c, double phase, const double *l, int32_t n) {
    if (!c) return;
    c->s().dash_phase = phase;
    if (l && n > 0) c->s().dash.assign(l, l + n); else c->s().dash.clear();
}
void sr_context_set_shadow(SrContext *c, SrSize off, double blur, SrColor color) {
    if (!c) return;
    c->s().shadow_offset = off;
    c->s().shadow_blur = std::max(0.0, blur);
    c->s().shadow = sk(color);
    c->s().shadow_turns = false;
}
void sr_context_set_view_shadow(SrContext *c, SrSize off, double blur, SrColor color) {
    if (!c) return;
    sr_context_set_shadow(c, off, blur, color);
    c->s().shadow_turns = true;
}

void sr_context_fill_rect(SrContext *c, SrRect r) { NEED_CANVAS(); c->canvas->drawRect(sk(r), c->paint()); }
void sr_context_stroke_rect(SrContext *c, SrRect r) {
    SrPath *p = sr_path_create();
    double x = r.origin.x, y = r.origin.y, w = r.size.width, h = r.size.height;
    sr_path_move(p, x + w, y);
    sr_path_line(p, x, y);
    sr_path_line(p, x, y + h);
    sr_path_line(p, x + w, y + h);
    sr_path_close(p);
    sr_context_draw_path(c, p, SR_DRAW_STROKE);
    sr_release(p);
}
void sr_context_clear_rect(SrContext *c, SrRect r) {
    NEED_CANVAS();
    c->check_blend(SR_BLEND_CLEAR);
    SkPaint p;
    p.setBlendMode(SkBlendMode::kClear);
    c->canvas->drawRect(sk(r), p);
}
void sr_context_draw_path(SrContext *c, const SrPath *p, uint32_t mode) {
    NEED_CANVAS();
    if (!p) return;
    if (mode & (SR_DRAW_FILL | SR_DRAW_EVEN_ODD)) c->canvas->drawPath(p->drawn(mode & SR_DRAW_EVEN_ODD), c->paint());
    if ((mode & SR_DRAW_STROKE) && c->s().width > 0) c->canvas->drawPath(p->drawn(), c->paint(true));
}
// A large picture drawn pixel for pixel into a bitmap, such as a view's into a picture of it: on all cores.
static bool draw_whole(SrContext *c, const SkImage *image, const SkRect &r, const SkPaint &paint) {
    if (!c->surface || c->frame || c->recorder || !c->groups.empty() || (int64_t)image->width() * image->height() < 200000 || paint.getMaskFilter() || paint.getImageFilter()) return false;
    const SkMatrix m = c->canvas->getTotalMatrix();
    SkRect d;
    if (!m.isScaleTranslate() || m.getScaleX() <= 0 || m.getScaleY() <= 0 || !m.mapRect(&d, r) || d != SkRect::Make(d.round()) || d.round().size() != image->dimensions() || !c->canvas->isClipRect()) return false;
    SkIRect area = d.round();
    SkPixmap all, from;
    if (!area.intersect(c->canvas->getDeviceClipBounds()) || !image->peekPixels(&from)) return false;
    if (!c->shares_pixels) c->surface->notifyContentWillChange(SkSurface::kRetain_ContentChangeMode);  // a picture taken before keeps its pixels
    if (!c->surface->peekPixels(&all)) return false;
    constexpr int rows = 96;
    in_parallel((area.height() + rows - 1) / rows, [&](int i) {
        SkPixmap band;
        if (!all.extractSubset(&band, SkIRect::MakeXYWH(area.left(), area.top() + i * rows, area.width(), std::min(rows, area.height() - i * rows)))) return;
        auto s = SkSurfaces::WrapPixels(band);
        s->getCanvas()->drawImage(image, d.fLeft - (float)area.left(), d.fTop - (float)(area.top() + i * rows), SkSamplingOptions(), &paint);
    });
    return true;
}
void sr_context_draw_image(SrContext *c, const SrImage *i, SrRect r) {
    NEED_CANVAS();
    if (!i) return;
    SkPaint p = c->image_paint();
    // Pictures in a Display P3 bitmap: with tables, not pixel by pixel while drawing
    const SkImageInfo to = c->canvas->imageInfo();
    if (!c->recorder && to.colorSpace() && !to.colorSpace()->isSRGB() && SkColorSpace::Equals(to.colorSpace(), display_p3().get())) {
        const SkRect on = c->canvas->getLocalToDeviceAs3x3().mapRect(sk(r));
        if (on.width() * on.height() >= 1000 && (float)i->image->width() * (float)i->image->height() <= 4 * on.width() * on.height())
            if (auto made = convert(i->image.get(), true)) return draw_image(c->canvas, made.get(), sk(r), sampling(c->s().filter), p, false);
    }
    if (!draw_whole(c, i->image.get(), sk(r), p)) draw_image(c->canvas, i->image.get(), sk(r), sampling(c->s().filter), p, c->knows_pixels());
}
void sr_context_draw_image_tinted(SrContext *c, const SrImage *i, SrRect r, SrColor tint) {
    NEED_CANVAS();
    if (!i) return;
    SkPaint p = c->image_paint();
    p.setColorFilter(tint_filter(sk(tint)));
    draw_image(c->canvas, i->image.get(), sk(r), sampling(c->s().filter), p, c->knows_pixels());
}
void sr_context_draw_image_nine(SrContext *c, const SrImage *i, double top, double left, double bottom, double right, SrRect r) {
    NEED_CANVAS();
    if (!i) return;
    double caps[4] = {left, top, right, bottom};
    draw_nine(c->canvas, i->image.get(), SkRect::Make(i->image->bounds()), caps, i->scale, sk(r), sampling(c->s().filter), c->image_paint(), false, c->knows_pixels());
}
void sr_context_draw_image_nine_tiled(SrContext *c, const SrImage *i, double top, double left, double bottom, double right, SrRect r) {
    NEED_CANVAS();
    if (!i) return;
    double caps[4] = {left, top, right, bottom};
    draw_nine(c->canvas, i->image.get(), SkRect::Make(i->image->bounds()), caps, i->scale, sk(r), sampling(c->s().filter), c->image_paint(), true, c->knows_pixels());
}
void sr_context_draw_picture(SrContext *c, const SrPicture *p) {
    NEED_CANVAS();
    if (!p || !p->picture) return;
    if (c->plain() && c->s().alpha >= 1) {
        p->draw(c->canvas);
        if (p->erases && c->groups.empty()) c->erases = true;
        if (p->live) (c->groups.empty() ? c->live : c->groups.back().live) = true;
        return;
    }
    if (p->live) {  // what reads the pixels behind it waits for them in a layer
        sr_context_begin_layer(c);
        sr_context_draw_picture(c, p);
        sr_context_end_layer(c);
        return;
    }
    SkPaint paint = c->image_paint();
    c->canvas->drawPicture(p->picture, nullptr, &paint);
}
void sr_context_draw_gradient(SrContext *c, SrGradientType type, const SrColor *colors, const double *loc, int32_t n,
                              SrPoint p0, double r0, SrPoint p1, double r1, uint32_t options) {
    NEED_CANVAS();
    auto shader = gradient_shader(type, colors, loc, n, sk(p0), r0, sk(p1), r1, options);
    if (!shader) return;
    SkPaint p = c->image_paint();
    p.setShader(std::move(shader));
    // Recorded, a paint counts as covering everything, and so would a shadow or blur around it.
    const SkRect area = c->canvas->getLocalClipBounds();
    if (p.getImageFilter() || c->canvas->getTotalMatrix().hasPerspective()) c->canvas->drawPaint(p);
    else if (!area.isEmpty()) {
        // The clip's bounds are whole pixels, so they change a little while something moves. The rectangle doesn't, or a picture of
        // it could never be used again.
        SkRect r = area.makeOutset(1, 1);
        r = SkRect::MakeLTRB(std::floor(r.fLeft / 8) * 8, std::floor(r.fTop / 8) * 8, std::ceil(r.fRight / 8) * 8, std::ceil(r.fBottom / 8) * 8);
        // Glows often end clear, long before the screen does.
        const bool ends = n > 0 && (colors[n - 1].a <= 0 || !(options & SR_GRADIENT_DRAW_AFTER)) && (n < 2 || !loc || loc[n - 1] >= loc[0]);
        const SkPoint middle = sk(p0);
        if (type == SR_GRADIENT_RADIAL && p.isSrcOver() && middle == sk(p1) && r1 > r0 && ends && !r.intersect(SkRect::MakeLTRB(middle.x(), middle.y(), middle.x(), middle.y()).makeOutset((float)r1 + 1, (float)r1 + 1))) return;
        c->canvas->drawRect(r, p);
    }
}
void sr_context_draw_text(SrContext *c, const SrTextLayout *t, SrPoint origin) {
    NEED_CANVAS();
    if (!t) return;
    if (c->plain()) { draw_text(c->canvas, t, sk(origin), (float)c->s().alpha); return; }
    SkPaint p = c->image_paint();
    c->canvas->saveLayer(nullptr, &p);
    draw_text(c->canvas, t, sk(origin), 1);
    c->canvas->restore();
}
void sr_context_draw_glyphs(SrContext *c, const SrFont *f, const uint16_t *g, const SrPoint *pos, int32_t n) {
    NEED_CANVAS();
    if (!f || !g || !pos || n <= 0) return;
    std::vector<SkPoint> p(n);
    for (int i = 0; i < n; i++) p[i] = sk(pos[i]);
    c->canvas->drawGlyphs({g, (size_t)n}, p, {0, 0}, f->skfont(), c->paint());
}
struct SrGlassCache : SrObject { GlassCache cache; };
SrGlassCache *sr_glass_cache_create(void) { return new SrGlassCache; }
double sr_glass_cache_luminance(const SrGlassCache *k) { return k ? k->cache.luminance.load() : -1; }
void sr_context_fill_glass(SrContext *c, const SrGlassShape *shapes, int32_t count, const SrGlassStyle *style, double opacity, SrGlassCache *kept) {
    NEED_CANVAS();
    const float alpha = (float)(std::clamp(opacity, 0.0, 1.0) * c->s().alpha);
    if (!shapes || !style || style->kind == SR_GLASS_NONE || !(alpha > 0)) return;
    // A recording is drawn later and maybe elsewhere, so the shapes are placed when the pixels are known.
    std::vector<SrGlassShape> given(shapes, shapes + count);
    const SrGlassStyle look = *style;
    // The shapes that aren't rounded rectangles, where they are drawn.
    std::vector<SkPath> outlines(given.size());
    for (size_t i = 0; i < given.size(); i++) {
        SrGlassShape &g = given[i];
        if (!g.outline) continue;
        outlines[i] = g.outline->drawn();
        const SkRect to = outlines[i].computeTightBounds();
        g = {{{to.fLeft, to.fTop}, {to.width(), to.height()}}};
        if (to.isEmpty() || !to.isFinite()) { g.rect.size = {0, 0}; continue; }
        // Many shapes that apps write themselves are rounded rectangles after all.
        SkRRect round;
        if (outlines[i].isRect(nullptr)) round.setRect(to);
        else if (!outlines[i].isRRect(&round)) { if (outlines[i].isOval(nullptr)) round.setOval(to); else continue; }
        const SkVector radii = round.getSimpleRadii();
        if (round.isNinePatch() || round.isComplex() || std::fabs(radii.fX - radii.fY) > 0.01f) continue;
        outlines[i] = SkPath();
        g.corner_radius = radii.fX;
    }
    // A rounded rectangle that is turned is an outline like any other.
    const auto outline_of = [](const SrGlassShape &g) {
        const SkRect r = sk(g.rect);
        const float most = std::min(r.width(), r.height()) / 2, top = std::min((float)g.corner_radius, most), low = g.bottom_radius > 0 ? std::min((float)g.bottom_radius, most) : top;
        const SkVector radii[4] = {{top, top}, {top, top}, {low, low}, {low, low}};
        SkRRect round;
        round.setRectRadii(r, radii);
        return SkPath::RRect(round);
    };
    auto place = [=](const SkMatrix &m, std::vector<GlassShape> &list) {
        const bool upright = m.isScaleTranslate(), tilted = m.hasPerspective();
        float scale = std::sqrt(std::fabs(m.getScaleX() * m.getScaleY() - m.getSkewX() * m.getSkewY()));
        if (tilted && !given.empty()) {  // as in the middle
            const SkPoint at = sk(given[0].rect).center(), o = m.mapPoint(at), x = m.mapPoint({at.fX + 1, at.fY}) - o, y = m.mapPoint({at.fX, at.fY + 1}) - o;
            scale = std::max(std::sqrt(std::fabs(x.fX * y.fY - x.fY * y.fX)), 0.01f);
        }
        for (size_t i = 0; i < given.size(); i++) {
            const SrGlassShape &g = given[i];
            SkRect r = m.mapRect(sk(g.rect));
            if (r.isEmpty()) continue;
            if (tilted) {
                const SkPath own = (outlines[i].isEmpty() ? outline_of(g) : outlines[i]).makeTransform(m);
                GlassShape s{own.getBounds()};
                s.outline = own.makeTransform(SkMatrix::Translate(-s.rect.fLeft, -s.rect.fTop));
                if (!s.rect.isEmpty()) list.push_back(std::move(s));
                continue;
            }
            if (!upright || !outlines[i].isEmpty()) {
                // Without the place, so that it stays the same while the glass moves.
                const SkMatrix turn = SkMatrix::MakeAll(m.getScaleX(), m.getSkewX(), 0, m.getSkewY(), m.getScaleY(), 0, 0, 0, 1);
                const SkPoint at = sk(g.rect.origin), to = m.mapPoint(at);
                const SkPath own = (outlines[i].isEmpty() ? outline_of(g) : outlines[i]).makeTransform(SkMatrix::Translate(-at.x(), -at.y())).makeTransform(turn);
                const SkRect b = own.getBounds();
                GlassShape s{b.makeOffset(to)};
                s.outline = own.makeTransform(SkMatrix::Translate(-b.fLeft, -b.fTop));
                list.push_back(std::move(s));
                continue;
            }
            list.push_back({r, (float)g.corner_radius * scale, (float)(g.bottom_radius > 0 ? g.bottom_radius : g.corner_radius) * scale, false, g.corner_curve == SR_CORNER_CONTINUOUS});
            if (g.arrow_side > 0 && g.arrow_height > 0) {
                const SkPoint at = m.mapPoint({(float)(g.rect.origin.x + g.arrow_at), (float)(g.rect.origin.y + g.arrow_at)});
                list.push_back(glass_arrow(r, g.arrow_side, at, (float)g.arrow_height, scale));
            }
        }
        return GlassStyle{look.kind, look.dark, sk(look.tint), scale, (float)look.spacing, look.light, (float)std::max(look.blur, 0.0) * scale};
    };
    const SkMatrix m = c->canvas->getLocalToDeviceAs3x3();
    std::shared_ptr<SrGlassCache> cache(kept ? retained(kept) : new SrGlassCache, sr_release);
    auto either = [=](SkCanvas *canvas) {
        const SkMatrix now = canvas->getLocalToDeviceAs3x3();
        std::vector<GlassShape> list;
        const GlassStyle s = place(now, list);
        if (draw_glass(canvas, list, s, alpha, cache->cache)) return;
        SkPaint paint;
        paint.setAntiAlias(true);
        paint.setColor4f(plain_glass(s, alpha));
        for (size_t i = 0; i < given.size(); i++) canvas->drawPath(outlines[i].isEmpty() ? outline_of(given[i]) : outlines[i], paint);
    };
    SkRect area = SkRect::MakeEmpty();
    for (auto &g : given) area.join(sk(g.rect).makeOutset((float)(g.arrow_height + 3 * look.blur), (float)(g.arrow_height + 3 * look.blur)));
    uint64_t key = live_key({(double)look.kind, (double)look.dark, look.tint.r, look.tint.g, look.tint.b, look.tint.a, look.spacing, alpha, (double)look.light, look.blur});
    for (auto &g : given) key = live_key({g.rect.origin.x - area.left(), g.rect.origin.y - area.top(), g.rect.size.width, g.rect.size.height, g.corner_radius, g.bottom_radius,
                                          (double)g.arrow_side, g.arrow_at, g.arrow_height, (double)g.corner_curve}, key);
    for (auto &o : outlines) for (const SkPoint &p : o.points()) key = live_key({p.x() - area.left(), p.y() - area.top()}, key);
    if (!m.isScaleTranslate()) key = live_key({m.getScaleX(), m.getSkewX(), m.getSkewY(), m.getScaleY(), m.getPerspX(), m.getPerspY(), m.hasPerspective() ? m.getTranslateX() : 0, m.hasPerspective() ? m.getTranslateY() : 0}, key);
    if (!c->draw_live(either, area.makeOutset(kGlassReach, kGlassReach), key, cache.get())) either(c->canvas);
}
void sr_context_fill_material(SrContext *c, const SrPath *p, bool even_odd, const SrMaterial *m, double opacity) {
    NEED_CANVAS();
    if (!p || !m) return;
    SkPath path = p->drawn(even_odd);
    c->canvas->save();
    c->canvas->clipPath(path, c->s().aa);
    const float alpha = (float)(std::clamp(opacity, 0.0, 1.0) * c->s().alpha);
    auto draw = [m = *m, area = path.getBounds(), alpha](SkCanvas *canvas) { draw_material(canvas, m, part_on_screen(canvas, area), alpha); };
    static_assert(sizeof *m % sizeof(double) == 0);
    uint64_t key = live_key({alpha});
    for (size_t i = 0; i < sizeof *m / sizeof(double); i++) key = live_key({((const double *)m)[i]}, key);
    if (!c->draw_live(draw, path.getBounds().makeOutset(1, 1), key, nullptr, path.getBounds(), Plain{path.getBounds(), plain_material(*m, alpha)})) draw(c->canvas);
    c->canvas->restore();
}
void sr_context_begin_layer(SrContext *c) { NEED_CANVAS(); c->begin_group(c->image_paint()); }
void sr_context_end_layer(SrContext *c) { sr_context_restore(c); }
void sr_context_begin_filter_layer(SrContext *c, double blur, const double *matrix) {
    NEED_CANVAS();
    SkPaint p = c->image_paint();
    // Colour first, then blur, then the shadow of the result.
    sk_sp<SkImageFilter> f;
    if (matrix) f = SkImageFilters::ColorFilter(matrix_filter(matrix), nullptr);
    if (blur > 0) f = soft_blur((float)blur, c->turns(), f);
    if (auto shadow = p.refImageFilter()) f = f ? SkImageFilters::Compose(shadow, f) : shadow;
    p.setImageFilter(std::move(f));
    c->begin_group(p);
}
void sr_context_begin_edge_layer(SrContext *c, SrRect area, bool towards_bottom, double fade, const double *blurs, const double *strengths, const double *glows, double glow_radius, int32_t count) {
    NEED_CANVAS();
    SkPaint p = c->image_paint();
    if (count > 0 && blurs && strengths) {
        SoftEdge edge{sk(area), towards_bottom, (float)fade, (float)glow_radius, std::vector<float>(blurs, blurs + count), std::vector<float>(strengths, strengths + count)};
        if (glows && glow_radius > 0) edge.glows.assign(glows, glows + count);
        for (float &b : edge.blurs) b = std::max(b, 0.f);
        p.setImageFilter(soft_edge(std::move(edge)));
    }
    const SkRect here = sk(area);
    const auto page = std::find_if(c->pages.rbegin(), c->pages.rend(), [&](const auto &kept) { return kept->area == here && kept->down == towards_bottom; });
    const size_t before = c->groups.size();
    if (page != c->pages.rend()) c->put_page_back(*page);
    c->begin_group(p);
    if (page == c->pages.rend()) return;
    if (c->groups.size() > before) c->groups.back().page = *page;
    c->pages.erase(std::next(page).base());
}
void sr_context_begin_side_blur_layer(SrContext *c, SrRect area, bool towards_right, double fade, double radius) {
    NEED_CANVAS();
    SkPaint p = c->image_paint();
    if (radius > 0) {
        static const auto ramp = [](bool right) {
            SkBitmap b;
            b.allocPixels(SkImageInfo::MakeN32Premul(256, 1));
            for (int x = 0; x < 256; x++) *b.getAddr32(x, 0) = SkPreMultiplyColor(SkColorSetA(SK_ColorBLACK, (U8CPU)(right ? x : 255 - x)));
            b.setImmutable();
            return b.asImage();
        };
        static const sk_sp<SkImage> right = ramp(true), left = ramp(false);
        const float w = (float)std::max(fade, 0.01), from = (float)(towards_right ? area.origin.x : area.origin.x + area.size.width);
        p.setImageFilter(variable_blur((float)radius, towards_right ? right : left, SkRect::MakeXYWH(towards_right ? from : from - w, (float)area.origin.y, w, (float)std::max(area.size.height, 1.0)), false));
    }
    c->begin_group(p);
}
void sr_context_keep_page(SrContext *c, SrRect area, bool towards_bottom) {
    NEED_CANVAS();
    c->keep_page(sk(area), towards_bottom);
}
void sr_context_begin_shader_layer(SrContext *c, SrShader *shader, SrShaderEffect effect, SrRect bounds, SrSize reach) {
    NEED_CANVAS();
    SkPaint p = c->image_paint();
    SkRect area = sk(bounds);
    sk_sp<SkImageFilter> f = shader_filter(shader, effect, area, SkSize{std::max((float)reach.width, 0.f), std::max((float)reach.height, 0.f)});
    SkImageFilter *mine = f.get();
    if (auto shadow = p.refImageFilter()) f = f ? SkImageFilters::Compose(shadow, f) : shadow;
    p.setImageFilter(std::move(f));
    const size_t before = c->groups.size();
    c->begin_group(p);
    if (mine && c->groups.size() > before) {
        c->groups.back().least = c->canvas->getTotalMatrix().mapRect(area);
        c->groups.back().shader = mine;
    }
}
void sr_context_fill_shader(SrContext *c, SrShader *shader) {
    NEED_CANVAS();
    SkRect area = c->canvas->getLocalClipBounds();
    auto f = shader_style(shader, area);
    if (!f || area.isEmpty()) return;
    SkPaint p = c->image_paint();
    if (auto shadow = p.refImageFilter()) f = SkImageFilters::Compose(shadow, f);
    p.setImageFilter(std::move(f));
    c->canvas->saveLayer(&area, &p);
    c->canvas->restore();
}
