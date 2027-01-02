// SwiftUI's shader effects, with shaders compiled by objc-frameworks/metal/metalc.
#include "internal.h"
#include "frame.h"
#include "../../objc-frameworks/metal/include/tapsim_shader.h"

#include "include/core/SkBitmap.h"
#include "include/core/SkCanvas.h"
#include "include/core/SkImage.h"
#include "src/core/SkChecksum.h"
#include "src/core/SkImageFilterTypes.h"
#include "src/core/SkImageFilter_Base.h"
#include "src/core/SkSpecialImage.h"

#include <algorithm>
#include <array>
#include <atomic>
#include <cmath>
#include <cstring>
#include <dlfcn.h>
#include <functional>
#include <map>
#include <mutex>
#include <optional>
#include <set>

namespace {
using Library = std::map<std::string, const TMFunction *>;
// Libraries stay loaded. An app has few of them.
const Library &library(const std::string &path) {
    static std::mutex lock;
    static auto *all = new std::map<std::string, Library>;
    std::lock_guard<std::mutex> hold(lock);
    if (auto i = all->find(path); i != all->end()) return i->second;
    Library &l = (*all)[path];
    void *code = dlopen(path.c_str(), RTLD_NOW | RTLD_LOCAL);
    auto ask = code ? (TMFunctions)dlsym(code, "tapsim_metal_functions") : nullptr;
    uint32_t n = 0;
    const TMFunction *f = ask ? ask(TMVersion, &n) : nullptr;
    for (uint32_t i = 0; i < n; i++) if (f[i].kind == TMEffect) l[f[i].name] = &f[i];
    if (!n) std::fprintf(stderr, "tapsim: %s holds no shaders for this machine, so they have no effect. Compile them with metalc.\n", path.c_str());
    return l;
}

TMTexture texture(const SkBitmap &b) {
    TMTexture t = {};
    if (b.isNull() || b.drawsNothing()) return t;
    t.bytes[0] = (uint8_t *)b.getPixels();
    t.width[0] = b.width(), t.height[0] = b.height(), t.stride[0] = b.rowBytes();
    t.levels = 1;
    t.format = b.colorType() == kBGRA_8888_SkColorType ? 80 : b.colorType() == kRGBA_F16_SkColorType ? 115 : 70;
    return t;
}
bool known(SkColorType t) { return t == kRGBA_8888_SkColorType || t == kBGRA_8888_SkColorType || t == kRGBA_F16_SkColorType; }

// On all cores, if it is worth starting threads.
// The loops are compiled for several generations of CPUs.
#if defined(__x86_64__)
#define SR_CLONES __attribute__((target_clones("arch=x86-64-v4", "arch=x86-64-v3", "default")))
#else
#define SR_CLONES
#endif
SR_CLONES void numbers(float *__restrict to, const uint32_t *__restrict from, int red, int n) {
    for (int i = 0; i < n; i++) {
        const uint32_t p = from[i];
        to[i * 4] = (float)(int)(p >> red & 255) * (1 / 255.f), to[i * 4 + 1] = (float)(int)(p >> 8 & 255) * (1 / 255.f);
        to[i * 4 + 2] = (float)(int)(p >> (16 - red) & 255) * (1 / 255.f), to[i * 4 + 3] = (float)(int)(p >> 24) * (1 / 255.f);
    }
}
// Red first. Returns whether some color is brighter than its alpha allows.
SR_CLONES bool bytes(uint32_t *__restrict to, const float *__restrict from, int n) {
    int over = 0;
    for (int i = 0; i < n; i++) {
        const float *c = from + i * 4;
        float a = c[3] > 0 ? c[3] : 0;
        a = a < 1 ? a : 1;
        const float r = c[0] > 0 ? c[0] : 0, g = c[1] > 0 ? c[1] : 0, b = c[2] > 0 ? c[2] : 0, most = r > g ? (r > b ? r : b) : (g > b ? g : b);
        over |= (int)(most > a + .002f) & (int)(a < 1);
        to[i] = (uint32_t)(int)((r < a ? r : a) * 255 + .5f) | (uint32_t)(int)((g < a ? g : a) * 255 + .5f) << 8 | (uint32_t)(int)((b < a ? b : a) * 255 + .5f) << 16 | (uint32_t)(int)(a * 255 + .5f) << 24;
    }
    return over;
}

// The same in halves, which hold such colors.
SR_CLONES bool halves(_Float16 *__restrict to, const float *__restrict from, int n) {
    int over = 0;
    for (int i = 0; i < n; i++) {
        float c[4];
        for (int k = 0; k < 4; k++) {
            const float v = from[i * 4 + k], most = k == 3 ? 1.f : 64.f;
            c[k] = v > 0 && v - v == 0 ? (v < most ? v : most) : 0;
        }
        const float brightest = c[0] > c[1] ? (c[0] > c[2] ? c[0] : c[2]) : (c[1] > c[2] ? c[1] : c[2]);
        over |= (int)(brightest > c[3] + .002f) & (int)(c[3] < 1);
        for (int k = 0; k < 4; k++) to[i * 4 + k] = (_Float16)c[k];
    }
    return over;
}

// Turns places in a picture, x and y of every four floats, into its colors there, mixed from the four pixels around. `red` is the byte
// that red is in. Leaves the pixels on the picture's edge, and tells where the first of them is: goes on from there next time.
typedef float Four __attribute__((ext_vector_type(4)));
SR_CLONES int moved(float *__restrict at, int from, int n, const uint8_t *picture, size_t stride, int w, int h, float scale, float left, float top, int red) {
    typedef uint8_t Bytes4 __attribute__((ext_vector_type(4)));
    for (int i = from; i < n; i++) {
        float *c = at + i * 4;
        const float x = c[0] * scale + left - .5f, y = c[1] * scale + top - .5f;
        if (!(x >= 0 && y >= 0 && x < (float)(w - 1) && y < (float)(h - 1))) return i;
        const int ix = (int)x, iy = (int)y;
        const float fx = x - (float)ix, fy = y - (float)iy;
        const uint8_t *p = picture + (size_t)iy * stride + (size_t)ix * 4;
        const auto color = [](const uint8_t *q) { Bytes4 b; __builtin_memcpy(&b, q, 4); return __builtin_convertvector(b, Four); };
        const Four a = color(p), b = color(p + stride), up = a + (color(p + 4) - a) * fx, low = b + (color(p + stride + 4) - b) * fx;
        Four v = (up + (low - up) * fy) * (1 / 255.f);
        if (red) v = v.zyxw;
        __builtin_memcpy(c, &v, 16);
    }
    return n;
}

// Whether numbers some rows apart go on in a nearly straight line, so that the rows between are known to a fraction of a level.
SR_CLONES bool in_line(const float *__restrict a, const float *__restrict b, const float *__restrict c, int n) {
    int off = 0;
    for (int i = 0; i < n; i++) {
        const float d = a[i] - 2 * b[i] + c[i];
        off |= (int)!(d < 1.5f / 255) | (int)!(d > -1.5f / 255);
    }
    return !off;
}
SR_CLONES void between(float *__restrict to, const float *__restrict a, const float *__restrict b, float t, int n) {
    for (int i = 0; i < n; i++) to[i] = a[i] + (b[i] - a[i]) * t;
}
// Small bands, so that a core that is busy with something else doesn't hold up the rest.
void in_bands(int height, int width, const std::function<void(int, int)> &run) {
    const int rows = std::clamp(40000 / std::max(width, 1), 8, 64);
    in_parallel((height + rows - 1) / rows, [&](int i) { run(i * rows, std::min(height, (i + 1) * rows)); });
}
}  // namespace

struct SrShader : SrObject {
    const TMFunction *function = nullptr;
    std::vector<std::vector<float>> data;
    std::vector<SkBitmap> images;
    std::vector<TMTexture> textures;
    std::vector<TMValue> values;  // the first is a stand-in for the color or the layer
    uint64_t key = 0;  // the same for the same function with the same arguments
};

namespace {
class ShaderFilter final : public SkImageFilter_Base {
public:
    ShaderFilter(SrShader *s, int effect, const SkRect &bounds, SkSize reach)
        : SkImageFilter_Base(std::array<sk_sp<SkImageFilter>, 1>{}.data(), 1), shader_(retained(s), sr_release), effect_(effect), bounds_(bounds), reach_(reach) {}
    uint64_t key() const {
        const float numbers[7] = {bounds_.fLeft, bounds_.fTop, bounds_.fRight, bounds_.fBottom, reach_.width(), reach_.height(), (float)effect_};
        return SkChecksum::Hash64(numbers, sizeof numbers, shader_->key);
    }
    // What is drawn may reach beyond the view. The layer that Skia passes can be larger than that, so it has to be told.
    void add(const SkRect &content) { bounds_.join(content); }
    SkRect computeFastBounds(const SkRect &content) const override {
        SkRect r = bounds_;
        if (effect_ >= 0) r.join(content);
        return r.makeOutset(reach_.width(), reach_.height());
    }

    // The result for a picture at `at` that is known already, in pixels of the screen. Null if nothing is in sight, or without memory.
    sk_sp<SkImage> applied(const SkImage *image, SkIPoint at, const SkMatrix &m, SkIRect seen, SkIPoint *where) const {
        const SkRect unit = m.mapRect(SkRect::MakeWH(1, 1));
        SkPixmap pixels;
        SkBitmap in, out;
        if (image && (!image->peekPixels(&pixels) || !in.installPixels(pixels))) return nullptr;
        SkIRect r = m.mapRect(bounds_).roundOut();
        r.outset((int)std::ceil(reach_.width() * m.getScaleX()), (int)std::ceil(reach_.height() * m.getScaleY()));
        if (!r.intersect(seen) || !shade(in, at, r, unit, unit.width(), out)) return nullptr;
        *where = r.topLeft();
        return out.asImage();
    }

private:
    using Box = skif::LayerSpace<SkIRect>;
    Factory getFactory() const override { return nullptr; }  // never serialized
    const char *getTypeName() const override { return "SrShaderFilter"; }
    MatrixCapability onGetCTMCapability() const override { return MatrixCapability::kScaleTranslate; }
    bool onAffectsTransparentBlack() const override { return true; }

    static Box outset(const skif::Mapping &map, Box b, SkSize by) {
        const SkSize s(map.paramToLayer(skif::ParameterSpace<SkSize>(by)));
        return Box(SkIRect(b).makeOutset((int)std::ceil(std::fabs(s.width())) , (int)std::ceil(std::fabs(s.height()))));
    }
    // Apps read anywhere in the view, also when they say that they don't read far: Apple passes the whole view too.
    Box input(const skif::Mapping &map, const Box &wanted) const {
        Box all = wanted;
        if (effect_ == SR_SHADER_DISTORTION || effect_ == SR_SHADER_LAYER) all.join(Box(SkRect(map.paramToLayer(skif::ParameterSpace<SkRect>(bounds_))).roundOut()));
        return outset(map, all, {reach_.width() + 1, reach_.height() + 1});
    }
    Box onGetInputLayerBounds(const skif::Mapping &map, const Box &wanted, std::optional<Box> content) const override {
        return this->getChildInputLayerBounds(0, map, input(map, wanted), content);
    }
    std::optional<Box> onGetOutputLayerBounds(const skif::Mapping &map, std::optional<Box>) const override {
        return outset(map, Box(SkRect(map.paramToLayer(skif::ParameterSpace<SkRect>(bounds_))).roundOut()), reach_);
    }
    skif::FilterResult onFilterImage(const skif::Context &ctx) const override {
        const skif::Mapping &map = ctx.mapping();
        const SkRect unit(map.paramToLayer(skif::ParameterSpace<SkRect>(SkRect::MakeWH(1, 1))));
        const float scale = unit.width();
        if (!(scale > 0)) return {};
        SkBitmap in;
        SkIPoint at = {0, 0};
        SkIRect r(ctx.desiredOutput());
        if (effect_ >= 0) {
            const Box need = input(map, ctx.desiredOutput());
            const skif::Context wider = ctx.withNewDesiredOutput(need);  // what is asked for also crops the picture
            auto [image, origin] = this->getChildOutput(0, wider).imageAndOffset(wider);
            if (image) {
                if (!SkSpecialImages::AsBitmap(image.get(), &in)) return {};
                if (!known(in.colorType())) {
                    SkBitmap copy;
                    if (!copy.tryAllocPixels(in.info().makeColorType(kRGBA_8888_SkColorType)) || !in.readPixels(copy.pixmap())) return {};
                    in = copy;
                }
                at = SkIPoint(origin);
            }
        }
        if (!r.intersect(SkIRect(*onGetOutputLayerBounds(map, {})))) return {};
        SkBitmap out;
        if (!shade(in, at, r, unit, scale, out)) return {};
        return skif::FilterResult(SkSpecialImages::MakeFromRaster(SkIRect::MakeSize(out.dimensions()), out, {}), Box(r).topLeft());
    }

    bool shade(const SkBitmap &in, SkIPoint at, SkIRect r, SkRect unit, float scale, SkBitmap &out) const {
        const auto info = SkImageInfo::Make(r.size(), kRGBA_8888_SkColorType, kPremul_SkAlphaType, SkColorSpace::MakeSRGB());
        // A color brighter than its alpha adds light. Only the larger format can hold that. An effect that did it does so in its next
        // frame as well, mostly.
        static std::mutex mutex;
        static std::set<const TMFunction *> &bright = *new std::set<const TMFunction *>;
        const auto was_bright = [&](std::optional<bool> now) {
            std::lock_guard lock(mutex);
            const bool was = bright.count(shader_->function);
            if (now && *now != was) { if (*now) bright.insert(shader_->function); else bright.erase(shader_->function); }
            return was;
        };
        const auto wide = [&] { return out.tryAllocPixels(info.makeColorType(kRGBA_F16_SkColorType)); };
        if (was_bright({})) {
            if (!wide()) return false;
            if (run(in, at, r, unit, scale, out)) was_bright(false);
        } else {
            if (!out.tryAllocPixels(info)) return false;
            if (!run(in, at, r, unit, scale, out)) {
                was_bright(true);
                if (!wide()) return false;
                run(in, at, r, unit, scale, out);
            }
        }
        out.setImmutable();
        return true;
    }
    static bool same_rows(const SkBitmap &in, SkIPoint at, SkIRect r) {
        const SkIRect all = SkIRect::MakeXYWH(at.x(), at.y(), in.width(), in.height());
        if (!all.contains(r)) return !SkIRect::Intersects(all, r);
        const size_t bytes = (size_t)in.width() * in.bytesPerPixel();
        std::atomic<bool> same = true;
        in_bands(r.height() - 1, in.width(), [&](int from, int to) {
            for (int y = from; y < to && same; y++) if (std::memcmp(in.getAddr(0, r.top() - at.y() + y), in.getAddr(0, r.top() - at.y() + y + 1), bytes)) same = false;
        });
        return same;
    }
    // Makes the rows between every `step`th from those. False if they don't follow each other smoothly, or if a few pixels that are
    // worked out in each row between say otherwise.
    static bool fill_in(TMEffectSpan s, float *results, int from, int to, int w, int step, const TMFunction *f) {
        auto row = [&](int y) { return results + (size_t)w * 4 * (y - from); };
        if (to - from <= 2 * step) return false;
        for (int y = from + 2 * step; y < to; y += step) if (!in_line(row(y - 2 * step), row(y - step), row(y), w * 4)) return false;
        constexpr int kTried = 16;
        float tried[kTried * 4];
        for (int above = from; above + step < to; above += step) for (int k = 1; k < step; k++) {
            const int y = above + k, x = (int)((uint32_t)y * 2654435761u % (uint32_t)(w - kTried)) & ~7;
            between(row(y), row(above), row(above + step), (float)k / (float)step, w * 4);
            TMEffectSpan t = s;
            t.x += x, t.y = y, t.count = kTried;
            if (t.colors) t.colors += x * 4;
            f->effect(&t, tried);
            for (int i = 0; i < kTried * 4; i++) if (!(std::fabs(tried[i] - row(y)[x * 4 + i]) < 1.f / 255)) return false;
        }
        return true;
    }
    // The same for every second row, where only some places aren't smooth, such as stars in a sky: those are worked out, with some
    // room around them. Only what is less than two rows high could be missed by the rows that are known. So this is for screens with
    // several pixels a point, and a few pixels are tried in each row.
    static void mend(TMEffectSpan s, float *results, int from, int to, int w, const TMFunction *f) {
        auto row = [&](int y) { return results + (size_t)w * 4 * (y - from); };
        auto work_out = [&](int y, int x, int end, float *to) {
            TMEffectSpan t = s;
            t.x += x, t.y = y, t.count = end - x;
            if (t.colors) t.colors += x * 4;
            f->effect(&t, to);
        };
        constexpr int kTried = 16, kBlock = 32;
        const int blocks = (w + kBlock - 1) / kBlock;
        static thread_local std::vector<uint8_t> rough;
        bool trusted = true;
        float tried[kTried * 4];
        for (int y = from + 1; y + 1 < to; y += 2) {
            const bool above = y - 3 >= from, below = y + 3 < to;
            const int start = (int)((uint32_t)y * 2654435761u % (uint32_t)(w - kTried)) & ~7;
            if (trusted && (above || below)) {
                rough.assign(blocks + 2, 0);
                int many = 0;
                for (int b = 0; b < blocks; b++) {
                    const int x = b * kBlock * 4, n = std::min(kBlock * 4, w * 4 - x);
                    if ((above && !in_line(row(y - 3) + x, row(y - 1) + x, row(y + 1) + x, n)) || (below && !in_line(row(y - 1) + x, row(y + 1) + x, row(y + 3) + x, n))) rough[b] |= 1, rough[b + 1] |= 1, rough[b + 2] |= 1;
                }
                for (int b = 0; b < blocks; b++) many += rough[b + 1];
                if (many * 4 < blocks * 3) {
                    between(row(y), row(y - 1), row(y + 1), .5f, w * 4);
                    work_out(y, start, start + kTried, tried);
                    for (int i = 0; i < kTried * 4; i++) if (!rough[(start + i / 4) / kBlock + 1] && !(std::fabs(tried[i] - row(y)[start * 4 + i]) < 1.f / 255)) trusted = false;
                    if (trusted) {
                        for (int b = 0; b < blocks; b++) if (rough[b + 1]) {
                            const int first = b;
                            while (b < blocks && rough[b + 1]) b++;
                            work_out(y, first * kBlock, std::min(b * kBlock, w), row(y) + first * kBlock * 4);
                        }
                        continue;
                    }
                }
            }
            work_out(y, 0, w, row(y));
        }
    }
    // `at` is where the input is, `r` what is wanted. False if a color didn't fit the format.
    bool run(const SkBitmap &in, SkIPoint at, SkIRect r, SkRect unit, float scale, SkBitmap &out) const {
        const TMTexture layer = texture(in);
        const TMFunction *f = shader_->function;
        const bool wide = out.colorType() == kRGBA_F16_SkColorType;
        std::atomic<bool> fits = true;
        const int w = r.width();
        // Large effects often are soft patterns. Then some of the rows are enough, if what they work on is the same in all rows.
        const bool smooth = !f->moves && w >= 256 && r.height() >= 256 && (effect_ < 0 || (effect_ == SR_SHADER_COLOR && same_rows(in, at, r)));
        in_bands(r.height(), w, [&](int from, int to) {
            // Kept by each thread: clearing new memory for every band took as long as a simple shader.
            static thread_local std::vector<float> colors, results;
            if (colors.size() < (size_t)w * 4) colors.resize((size_t)w * 4);
            if (results.size() < (size_t)w * 4 * (to - from)) results.resize((size_t)w * 4 * (to - from));
            TMEffectSpan s = {};
            // Without a color or layer, the function starts with its own values.
            s.values = shader_->values.data() + (effect_ == SR_SHADER_COLOR || effect_ == SR_SHADER_LAYER ? 0 : 1);
            s.layer = &layer;
            s.scale = scale;
            s.layerX = unit.left() - at.x(), s.layerY = unit.top() - at.y();
            s.originX = (r.left() - unit.left()) / scale, s.originY = (r.top() - unit.top()) / scale;
            s.count = w;
            auto pixel = [&](int x, int y, float *c) {
                if (!layer.levels || x < 0 || y < 0 || x >= in.width() || y >= in.height()) { c[0] = c[1] = c[2] = c[3] = 0; return; }
                if (layer.format == 115) { const _Float16 *h = (const _Float16 *)in.getAddr(x, y); for (int i = 0; i < 4; i++) c[i] = h[i]; return; }
                const uint8_t *p = (const uint8_t *)in.getAddr(x, y);
                const int red = layer.format == 80 ? 2 : 0;
                c[0] = p[red] / 255.f, c[1] = p[1] / 255.f, c[2] = p[2 - red] / 255.f, c[3] = p[3] / 255.f;
            };
            auto work_out = [&](int y) {
                float *result = &results[(size_t)w * 4 * (y - from)];
                s.y = y;
                if (effect_ == SR_SHADER_COLOR) {
                    const int row = y + r.top() - at.y(), first = r.left() - at.x();
                    if (layer.levels && layer.format != 115 && row >= 0 && row < in.height()) {
                        const int a = std::clamp(-first, 0, w), b = std::clamp(in.width() - first, a, w);
                        std::fill_n(colors.begin(), a * 4, 0.f);
                        if (a < b) numbers(&colors[a * 4], in.getAddr32(a + first, row), layer.format == 80 ? 16 : 0, b - a);
                        std::fill(colors.begin() + b * 4, colors.begin() + w * 4, 0.f);
                    } else {
                        for (int x = 0; x < w; x++) pixel(x + first, row, &colors[x * 4]);
                    }
                    s.colors = colors.data();
                }
                f->effect(&s, result);
                if (f->moves) {
                    const bool plain = layer.levels && layer.format != 115;
                    const auto fast = [&](int x) { return plain ? moved(result, x, w, layer.bytes[0], layer.stride[0], in.width(), in.height(), scale, s.layerX, s.layerY, layer.format == 80 ? 2 : 0) : x; };
                    for (int x = fast(0); x < w; x = fast(x + 1)) {
                        const float px = result[x * 4] * scale + s.layerX - .5f, py = result[x * 4 + 1] * scale + s.layerY - .5f;
                        float c[4][4] = {}, fx = 0, fy = 0;
                        if (std::fabs(px) < 1e6f && std::fabs(py) < 1e6f) {
                            const int ix = (int)std::floor(px), iy = (int)std::floor(py);
                            fx = px - ix, fy = py - iy;
                            for (int k = 0; k < 4; k++) pixel(ix + (k & 1), iy + (k >> 1), c[k]);
                        }
                        for (int i = 0; i < 4; i++) result[x * 4 + i] = (c[0][i] * (1 - fx) + c[1][i] * fx) * (1 - fy) + (c[2][i] * (1 - fx) + c[3][i] * fx) * fy;
                    }
                }
            };
            // Every fourth row first, then every second, then what is still missing.
            auto left_out = [&](int y, int step) { return (y - from) % step && y - (y - from) % step + step < to; };
            for (int step = smooth ? 4 : 1, before = 0; step; before = step, step /= 2) {
                for (int y = from; y < to; y++) if (!left_out(y, step) && (!before || left_out(y, before))) work_out(y);
                if (step > 1 && fill_in(s, results.data(), from, to, w, step, f)) break;
                if (step == 2 && scale >= 2) { mend(s, results.data(), from, to, w, f); break; }
            }
            for (int y = from; y < to; y++) {
                const float *result = &results[(size_t)w * 4 * (y - from)];
                if (wide) {
                    if (halves((_Float16 *)out.getAddr(0, y), result, w)) fits = false;
                } else {
                    if (bytes((uint32_t *)out.getAddr(0, y), result, w)) fits = false;
                }
            }
        });
        return fits;
    }

    std::shared_ptr<SrShader> shader_;
    int effect_;  // -1: a style
    SkRect bounds_;
    SkSize reach_;
};
}  // namespace

SrShader *sr_shader_create(const char *path, const char *name, const SrShaderArgument *arguments, int32_t count) {
    if (!path || !name || count < 0) return nullptr;
    const Library &all = library(path);
    auto found = all.find(name);
    if (found == all.end()) return nullptr;
    auto *s = new SrShader;
    s->function = found->second;
    s->key = SkChecksum::Hash64(name, std::strlen(name), SkChecksum::Hash64(path, std::strlen(path), (uint64_t)count));
    const size_t n = std::max((size_t)count, (size_t)s->function->values) + 1;
    s->data.assign(n, std::vector<float>(4));
    s->images.resize(n), s->textures.resize(n), s->values.resize(n);
    for (size_t i = 0; i < n; i++) {
        TMValue &v = s->values[i];
        if (i && i <= (size_t)count) {
            const SrShaderArgument &a = arguments[i - 1];
            if (a.type == SR_SHADER_IMAGE) {
                if (auto *image = static_cast<const SrImage *>(a.data); image && image->image) {
                    s->key = SkChecksum::Hash64(&i, sizeof i, s->key ^ image->image->uniqueID());
                    SkBitmap &b = s->images[i];
                    if (b.tryAllocPixels(SkImageInfo::Make(image->image->dimensions(), kRGBA_8888_SkColorType, kPremul_SkAlphaType, SkColorSpace::MakeSRGB())))
                        image->image->readPixels(nullptr, b.pixmap(), 0, 0);
                }
            } else if (a.data && a.count > 0) {
                const size_t bytes = (size_t)a.count * (a.type == SR_SHADER_COLORS ? 16 : a.type == SR_SHADER_FLOATS ? 4 : 1);
                s->data[i].assign(std::max((bytes + 3) / 4, (size_t)4), 0);
                std::memcpy(s->data[i].data(), a.data, bytes);
                s->key = SkChecksum::Hash64(a.data, bytes, s->key + i);
            }
            v.count = a.count;
        }
        s->textures[i] = texture(s->images[i]);
        v.data = s->data[i].data();
        v.texture = s->textures[i].levels ? &s->textures[i] : nullptr;
    }
    return s;
}

sk_sp<SkImageFilter> shader_filter(SrShader *s, SrShaderEffect effect, const SkRect &bounds, SkSize reach) {
    if (!s) return nullptr;
    const TMFunction *f = s->function;
    const bool fits = effect == SR_SHADER_COLOR ? !f->takesLayer && !f->moves && f->takesColor : effect == SR_SHADER_DISTORTION ? f->moves && !f->takesLayer : f->takesLayer && !f->moves;
    return fits ? sk_make_sp<ShaderFilter>(s, effect, bounds, reach) : nullptr;
}
bool is_shader(const SkImageFilter *f) { return f && f->getTypeName() && !std::strcmp(f->getTypeName(), "SrShaderFilter") && !f->getInput(0); }
sk_sp<SkImage> shader_applied(const SkImageFilter *f, const SkMatrix &m, const SkImage *image, SkIPoint at, SkIRect seen, SkIPoint *where) {
    return static_cast<const ShaderFilter *>(f)->applied(image, at, m, seen, where);
}
uint64_t shader_key(const SkImageFilter *f) { return static_cast<const ShaderFilter *>(f)->key(); }
void shader_filter_add(SkImageFilter *f, const SkRect &content) { static_cast<ShaderFilter *>(f)->add(content); }
sk_sp<SkImageFilter> shader_style(SrShader *s, const SkRect &bounds) {
    return s && !s->function->takesLayer && !s->function->moves ? sk_make_sp<ShaderFilter>(s, -1, bounds, SkSize{0, 0}) : nullptr;
}
