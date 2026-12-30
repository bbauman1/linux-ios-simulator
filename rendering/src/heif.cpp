// HEIC and AVIF pictures. libheif (LGPL) is loaded when the first one is opened, so that nothing here needs it to build or to
// start. Its declarations below are the few that are used, from version 1.17 of its public interface.
#include "heif.h"

#include "include/core/SkColorSpace.h"
#include "modules/skcms/skcms.h"

#include <algorithm>
#include <cstdio>
#include <cstring>
#include <dlfcn.h>
#include <vector>

extern "C" {
struct heif_error { int code, subcode; const char *message; };
struct heif_image;
struct heif_decoding_options { uint8_t version, ignore_transformations; };  // the start of it
struct heif_color_profile_nclx { uint8_t version; int primaries, transfer, matrix; };  // likewise
}

namespace {
constexpr int kRGB = 1, kInterleavedRGBA = 11, kInterleaved = 10;  // heif_colorspace, heif_chroma, heif_channel
constexpr uint32_t tag(const char (&s)[5]) { return (uint32_t)s[0] << 24 | (uint32_t)s[1] << 16 | (uint32_t)s[2] << 8 | (uint32_t)s[3]; }

#define HEIF_FUNCTIONS(F) \
    F(heif_context *, context_alloc, ()) \
    F(void, context_free, (heif_context *)) \
    F(heif_error, context_read_from_memory_without_copy, (heif_context *, const void *, size_t, const void *)) \
    F(heif_error, context_get_primary_image_ID, (heif_context *, uint32_t *)) \
    F(heif_error, context_get_image_handle, (heif_context *, uint32_t, heif_image_handle **)) \
    F(void, image_handle_release, (const heif_image_handle *)) \
    F(int, image_handle_get_width, (const heif_image_handle *)) \
    F(int, image_handle_get_height, (const heif_image_handle *)) \
    F(int, image_handle_get_ispe_width, (const heif_image_handle *)) \
    F(int, image_handle_get_ispe_height, (const heif_image_handle *)) \
    F(int, image_handle_has_alpha_channel, (const heif_image_handle *)) \
    F(int, image_handle_is_premultiplied_alpha, (const heif_image_handle *)) \
    F(size_t, image_handle_get_raw_color_profile_size, (const heif_image_handle *)) \
    F(heif_error, image_handle_get_raw_color_profile, (const heif_image_handle *, void *)) \
    F(heif_error, image_handle_get_nclx_color_profile, (const heif_image_handle *, heif_color_profile_nclx **)) \
    F(void, nclx_color_profile_free, (heif_color_profile_nclx *)) \
    F(int, item_get_transformation_properties, (const heif_context *, uint32_t, uint32_t *, int)) \
    F(uint32_t, item_get_property_type, (const heif_context *, uint32_t, uint32_t)) \
    F(int, item_get_property_transform_mirror, (const heif_context *, uint32_t, uint32_t)) \
    F(int, item_get_property_transform_rotation_ccw, (const heif_context *, uint32_t, uint32_t)) \
    F(void, item_get_property_transform_crop_borders, (const heif_context *, uint32_t, uint32_t, int, int, int *, int *, int *, int *)) \
    F(heif_decoding_options *, decoding_options_alloc, ()) \
    F(void, decoding_options_free, (heif_decoding_options *)) \
    F(heif_error, decode_image, (const heif_image_handle *, heif_image **, int, int, const heif_decoding_options *)) \
    F(const uint8_t *, image_get_plane_readonly, (const heif_image *, int, int *)) \
    F(int, image_get_width, (const heif_image *, int)) \
    F(int, image_get_height, (const heif_image *, int)) \
    F(void, image_release, (const heif_image *))

struct Library {
#define F(result, name, arguments) result (*name) arguments = nullptr;
    HEIF_FUNCTIONS(F)
#undef F
    bool loaded = false;
    Library() {
        void *l = dlopen("libheif.so.1", RTLD_NOW | RTLD_LOCAL);
        loaded = l;
#define F(result, name, arguments) if (l && !(name = (decltype(name))dlsym(l, "heif_" #name))) loaded = false;
        HEIF_FUNCTIONS(F)
#undef F
        if (!loaded) fprintf(stderr, "[SimRender] HEIC and AVIF pictures need libheif 1.17 or later: apt install libheif1 libheif-plugin-libde265 libheif-plugin-aomdec\n");
    }
};
const Library &heif() { static const Library l; return l; }

// The profile's bytes have to outlive the result only during the conversion.
sk_sp<SkColorSpace> color_space(const heif_image_handle *image, std::vector<uint8_t> &bytes) {
    const Library &h = heif();
    if (size_t n = h.image_handle_get_raw_color_profile_size(image)) {
        bytes.resize(n);
        skcms_ICCProfile p;
        if (!h.image_handle_get_raw_color_profile(image, bytes.data()).code && skcms_Parse(bytes.data(), n, &p))
            if (auto s = SkColorSpace::Make(p)) return s;
    }
    heif_color_profile_nclx *n = nullptr;
    sk_sp<SkColorSpace> s;
    if (!h.image_handle_get_nclx_color_profile(image, &n).code && n) {
        auto gamut = n->primaries == 12 ? SkNamedGamut::kDisplayP3 : n->primaries == 9 ? SkNamedGamut::kRec2020 : SkNamedGamut::kSRGB;
        s = SkColorSpace::MakeRGB(SkNamedTransferFn::kSRGB, gamut);
        h.nclx_color_profile_free(n);
    }
    return s ? s : SkColorSpace::MakeSRGB();
}
}  // namespace

bool HeifFile::is_heif(const void *data, size_t length) {
    auto p = (const char *)data;
    if (!p || length < 16 || memcmp(p + 4, "ftyp", 4)) return false;
    for (const char *brand : {"heic", "heix", "heim", "heis", "hevc", "hevx", "mif1", "msf1", "avif", "avis"})
        if (!memcmp(p + 8, brand, 4)) return true;
    return false;
}

std::unique_ptr<HeifFile> HeifFile::open(const void *bytes, size_t length) {
    if (!is_heif(bytes, length) || !heif().loaded) return nullptr;
    const Library &h = heif();
    std::unique_ptr<HeifFile> f(new HeifFile);
    f->data.reset(new uint8_t[length]);
    memcpy(f->data.get(), bytes, length);
    // The main brand can be the general "mif1". The list after it says more.
    size_t brands = std::min<size_t>(length, (size_t)f->data[2] << 8 | f->data[3]);
    for (size_t i = 8; i + 4 <= brands; i += 4) f->avif = f->avif || !memcmp(f->data.get() + i, "avi", 3);
    f->context = h.context_alloc();
    uint32_t id = 0;
    if (!f->context || h.context_read_from_memory_without_copy(f->context, f->data.get(), length, nullptr).code ||
        h.context_get_primary_image_ID(f->context, &id).code || h.context_get_image_handle(f->context, id, &f->image).code) return nullptr;
    f->alpha = h.image_handle_has_alpha_channel(f->image);

    // The file says how to turn the picture. Follow what that does to a step right and a step down.
    uint32_t steps[16];
    int count = std::min(16, h.item_get_transformation_properties(f->context, id, steps, 16));
    const int w = h.image_handle_get_ispe_width(f->image), t = h.image_handle_get_ispe_height(f->image);
    int left = 0, top = 0, right = 0, bottom = 0;
    int a = 1, b = 0, c = 0, d = 1;  // x' = a x + b y, y' = c x + d y
    for (int i = 0; i < count; i++) {
        uint32_t type = h.item_get_property_type(f->context, id, steps[i]);
        if (type == tag("clap") && i) f->turned = true;
        else if (type == tag("clap")) h.item_get_property_transform_crop_borders(f->context, id, steps[i], w, t, &left, &top, &right, &bottom);
        if (type == tag("imir")) {
            if (h.item_get_property_transform_mirror(f->context, id, steps[i]) == 1) a = -a, b = -b;
            else c = -c, d = -d;
        }
        if (type == tag("irot"))
            for (int turns = h.item_get_property_transform_rotation_ccw(f->context, id, steps[i]) / 90; turns > 0; turns--) {
                int x = c, y = d;  // a quarter to the left: right goes up, down goes right
                c = -a, d = -b, a = x, b = y;
            }
    }
    if (f->turned) {
        f->width = h.image_handle_get_width(f->image), f->height = h.image_handle_get_height(f->image);
    } else {
        if (left < 0 || top < 0 || right < 0 || bottom < 0) return nullptr;
        f->left = left, f->top = top, f->width = w - left - right, f->height = t - top - bottom;
        f->orientation = b == 0 ? (a > 0 ? (d > 0 ? 1 : 4) : (d > 0 ? 2 : 3)) : b > 0 ? (c > 0 ? 5 : 8) : (c > 0 ? 6 : 7);
    }
    return f->width > 0 && f->height > 0 ? std::move(f) : nullptr;
}

HeifFile::~HeifFile() {
    if (image) heif().image_handle_release(image);
    if (context) heif().context_free(context);
}

bool HeifFile::decode(SkBitmap &out) const {
    const Library &h = heif();
    heif_decoding_options *o = h.decoding_options_alloc();
    if (!o) return false;
    o->ignore_transformations = !turned;
    heif_image *i = nullptr;
    heif_error e = h.decode_image(image, &i, kRGB, kInterleavedRGBA, o);
    h.decoding_options_free(o);
    if (e.code || !i) {
        fprintf(stderr, "[SimRender] Can't read a HEIC or AVIF picture: %s\n", e.message ? e.message : "no reason given");
        return false;
    }
    int stride = 0, w = h.image_get_width(i, kInterleaved), t = h.image_get_height(i, kInterleaved);
    const uint8_t *px = h.image_get_plane_readonly(i, kInterleaved, &stride);
    std::vector<uint8_t> profile;
    auto from = SkImageInfo::Make(w, t, kRGBA_8888_SkColorType,
                                  !alpha ? kOpaque_SkAlphaType : h.image_handle_is_premultiplied_alpha(image) ? kPremul_SkAlphaType : kUnpremul_SkAlphaType,
                                  color_space(image, profile));
    bool ok = px && left + width <= w && top + height <= t && SkPixmap(from, px, stride).readPixels(out.pixmap(), left, top);
    h.image_release(i);
    return ok;
}
