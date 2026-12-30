// System materials: the remapped and blurred backdrop of bars, menus and sheets.
#include "frame.h"
#include "internal.h"

#include "include/core/SkBitmap.h"
#include "include/core/SkCanvas.h"
#include "include/core/SkImage.h"
#include "include/core/SkImageFilter.h"
#include "src/core/SkImageFilterTypes.h"
#include "src/core/SkImageFilter_Base.h"
#include "src/core/SkSpecialImage.h"

#include <array>

#include <algorithm>
#include <cmath>

namespace {
// The loops below are compiled for several generations of CPUs, and work on one color at a time, so that they handle 8 or 16 pixels at once.
#if defined(__x86_64__)
#define SR_CLONES __attribute__((target_clones("arch=x86-64-v4", "arch=x86-64-v3", "default")))
#else
#define SR_CLONES
#endif
constexpr int kSteps = 256 * 4;

// Adds the remapped colors of n pixels to three rows of sums.
SR_CLONES void add_remapped(const uint32_t *__restrict row, int n, const float *__restrict curve, float chroma, float low, float high, int red, int blue,
                            float *__restrict sr, float *__restrict sg, float *__restrict sb) {
    constexpr int kRun = 64;
    int index[kRun];
    float r[kRun], g[kRun], b[kRun], t[kRun];
    for (int from = 0; from < n; from += kRun) {
        const int m = std::min(kRun, n - from);
        for (int i = 0; i < m; i++) {
            uint32_t p = row[from + i];
            r[i] = (float)(int)(p >> red & 255), g[i] = (float)(int)(p >> 8 & 255), b[i] = (float)(int)(p >> blue & 255);
            float l = 0.2126f * r[i] + 0.7152f * g[i] + 0.0722f * b[i];
            index[i] = (int)(l * (kSteps / 255.0f) + 0.5f);
            t[i] = -chroma * l;
        }
        for (int i = 0; i < m; i++) t[i] += curve[index[i]];
        auto limit = [low, high](float v) { v = v < low ? low : v; return v > high ? high : v; };
        for (int i = 0; i < m; i++) {
            sr[from + i] += limit(t[i] + chroma * r[i]);
            sg[from + i] += limit(t[i] + chroma * g[i]);
            sb[from + i] += limit(t[i] + chroma * b[i]);
        }
    }
}
SR_CLONES void add_scaled(float *__restrict to, const float *__restrict from, float weight, int n) {
    for (int i = 0; i < n; i++) to[i] += weight * from[i];
}
SR_CLONES void widen_row(float *__restrict to, int n, const float *__restrict from, const int *__restrict at, const int *__restrict next, const float *__restrict t) {
    for (int x = 0; x < n; x++) to[x] = from[at[x]] + t[x] * (from[next[x]] - from[at[x]]);
}
// Blends two rows, each with the three colors one after the other.
SR_CLONES void write_row(uint32_t *__restrict to, int n, const float *__restrict a, const float *__restrict b, float t, int red, int blue) {
    for (int x = 0; x < n; x++) {
        auto mix = [&](int k) { float p = a[k * n + x]; return (uint32_t)(int)(p + t * (b[k * n + x] - p) + 0.5f); };
        to[x] = 0xff000000u | mix(0) << red | mix(1) << 8 | mix(2) << blue;
    }
}

// Calls `work` with the first row and the one after the last, for a few rows at a time, on several cores if there is enough to do.
// The bands don't depend on the number of cores, and no row depends on its band, so neither can change a pixel.
template <class Work> void in_bands(int rows, int64_t values, const Work &work) {
    const int count = values < 60000 ? 1 : std::min(rows, 16);
    auto band = [&](int i) { work((int)((int64_t)rows * i / count), (int)((int64_t)rows * (i + 1) / count)); };
    if (count == 1) band(0); else in_parallel(count, band);
}

// Three planes of floats, one for each color.
struct Planes {
    int w, h;
    std::vector<float> data;
    Planes(int w, int h) : w(w), h(h), data((size_t)3 * w * h) {}
    float *row(int k, int y) { return &data[((size_t)k * h + y) * w]; }
};
// Gaussian over the rows, with the weights that fall outside left out.
void blur_rows(Planes &from, Planes &to, const std::vector<float> &g) {
    const int reach = (int)g.size() - 1;
    in_bands(from.h, (int64_t)from.data.size() * reach / 4, [&](int first, int last) { for (int y = first; y < last; y++) {
        const int a = std::max(0, y - reach), b = std::min(from.h - 1, y + reach);
        float total = 0;
        for (int j = a; j <= b; j++) total += g[std::abs(y - j)];
        for (int k = 0; k < 3; k++) {
            std::fill_n(to.row(k, y), to.w, 0.0f);
            for (int j = a; j <= b; j++) add_scaled(to.row(k, y), from.row(k, j), g[std::abs(y - j)] / total, from.w);
        }
    } });
}
Planes turned(Planes &p) {
    Planes out(p.h, p.w);
    // In columns, so that each core writes rows of its own.
    in_bands(p.w, (int64_t)p.data.size(), [&](int first, int last) {
        for (int k = 0; k < 3; k++) for (int y = 0; y < p.h; y++) {
            const float *from = p.row(k, y);
            for (int x = first; x < last; x++) out.row(k, x)[y] = from[x];
        }
    });
    return out;
}

// Blurs by s of its own cells.
void blur_planes(Planes &p, float s) {
    std::vector<float> g((size_t)std::ceil(3 * s) + 1);
    for (size_t i = 0; i < g.size(); i++) g[i] = std::exp(-0.5f * i * i / (s * s));
    Planes side = turned(p), done(p.h, p.w);
    blur_rows(side, done, g);
    side = turned(done);
    blur_rows(side, p, g);
}
// Where pixel i of a picture lies between cells of `cell` pixels.
void place(int i, int cell, int cells, int &at, int &next, float &t) {
    float p = std::clamp((i + 0.5f) / cell - 0.5f, 0.0f, (float)(cells - 1));
    at = std::min((int)p, cells - 1), next = std::min(at + 1, cells - 1), t = p - at;
}
// The average of every n by n cells.
Planes shrunk(Planes &p, int n) {
    Planes out((p.w + n - 1) / n, (p.h + n - 1) / n);
    for (int k = 0; k < 3; k++) for (int y = 0; y < p.h; y++) {
        const float *from = p.row(k, y);
        float *to = out.row(k, y / n);
        const float rows = (float)(std::min(p.h, (y / n + 1) * n) - y / n * n);
        for (int x = 0; x < p.w; x++) to[x / n] += from[x] / (rows * (float)(std::min(p.w, (x / n + 1) * n) - x / n * n));
    }
    return out;
}
void mix_in(Planes &p, Planes &wide, int cell, float amount) {
    std::vector<int> at(p.w), next(p.w);
    std::vector<float> t(p.w);
    for (int x = 0; x < p.w; x++) place(x, cell, wide.w, at[x], next[x], t[x]);
    in_bands(p.h, (int64_t)p.data.size(), [&](int first, int last) { std::vector<float> a(p.w), b(p.w); for (int k = 0; k < 3; k++) for (int y = first; y < last; y++) {
        int above, below;
        float ty;
        place(y, cell, wide.h, above, below, ty);
        widen_row(a.data(), p.w, wide.row(k, above), at.data(), next.data(), t.data());
        widen_row(b.data(), p.w, wide.row(k, below), at.data(), next.data(), t.data());
        float *to = p.row(k, y);
        for (int x = 0; x < p.w; x++) to[x] = std::clamp((1 - amount) * to[x] + amount * (a[x] + ty * (b[x] - a[x])), 0.0f, 255.0f);
    } });
}

void render_material(const SrMaterial &material, const SkBitmap &in, SkIPoint origin, SkBitmap &out, float sigma) {
    const int red = out.colorType() == kRGBA_8888_SkColorType ? 0 : 16, blue = 16 - red;
    const int w = out.width(), h = out.height();
    const int cell = std::clamp((int)(sigma / 3), 1, 16), cw = (w + cell - 1) / cell, ch = (h + cell - 1) / cell;
    const bool two = material.wide_amount > 0 && material.wide_radius > 0 && material.blur_radius > 0;
    float curve[kSteps + 2];
    for (int i = 0; i <= kSteps + 1; i++) {
        float x = std::min((float)i / kSteps, 1.0f) * 8;
        int n = std::min((int)x, 7);
        curve[i] = 255 * (float)(material.curve[n] + (x - n) * (material.curve[n + 1] - material.curve[n]));
    }
    // Remapped colors, averaged over cells. The backdrop may not cover everything; the rest counts as black.
    Planes small(cw, ch);
    const int left = std::clamp(origin.x(), 0, w), right = std::clamp(origin.x() + in.width(), left, w);
    in_bands(ch, (int64_t)w * h, [&](int first, int last) { Planes sums(w, 1); std::vector<uint32_t> padded(w); for (int cy = first; cy < last; cy++) {
        std::fill(sums.data.begin(), sums.data.end(), 0.0f);
        const int y0 = cy * cell, y1 = std::min(h, y0 + cell);
        for (int y = y0; y < y1; y++) {
            const bool covered = y >= origin.y() && y < origin.y() + in.height() && left < right;
            const uint32_t *row = covered ? in.getAddr32(left - origin.x(), y - origin.y()) : nullptr;
            if (!covered || left > 0 || right < w) {
                std::fill(padded.begin(), padded.end(), 0u);
                if (covered) std::copy_n(row, right - left, padded.begin() + left);
                row = padded.data();
            }
            add_remapped(row, w, curve, (float)material.chroma, two ? -1e6f : 0, two ? 1e6f : 255, red, blue, sums.row(0, 0), sums.row(1, 0), sums.row(2, 0));
        }
        for (int k = 0; k < 3; k++) {
            const float *from = sums.row(k, 0);
            float *to = small.row(k, cy);
            for (int cx = 0; cx < cw; cx++) {
                const int x0 = cx * cell, x1 = std::min(w, x0 + cell);
                float sum = 0;
                for (int x = x0; x < x1; x++) sum += from[x];
                to[cx] = sum / (float)((y1 - y0) * (x1 - x0));
            }
        }
    } });
    if (sigma > 0.3f) {
        // Averaging over cells and blending between them already blurs a little.
        const float s = std::sqrt(sigma * sigma - (cell * cell - 1) / 4.0f) / cell;
        if (two) {
            // From an even smaller copy.
            const float reach = sigma * (float)(material.wide_radius / material.blur_radius) / cell;
            const int n = std::clamp((int)(reach / 3), 1, 32);
            Planes wide = shrunk(small, n);
            blur_planes(wide, std::sqrt(reach * reach - (n * n - 1) / 4.0f) / n);
            blur_planes(small, s);
            mix_in(small, wide, n, (float)material.wide_amount);
        } else blur_planes(small, s);
    } else if (two) for (float &v : small.data) v = std::clamp(v, 0.0f, 255.0f);
    // Back to full size.
    std::vector<int> at(w), next(w);
    std::vector<float> t(w);
    for (int x = 0; x < w; x++) place(x, cell, cw, at[x], next[x], t[x]);
    in_bands(h, (int64_t)w * h, [&](int first, int last) {
    // The two rows of cells around a row of pixels, at full width.
    Planes above(w, 1), below(w, 1);
    int have_above = -1, have_below = -1;
    auto widen = [&](Planes &to, int row) {
        for (int k = 0; k < 3; k++) widen_row(to.row(k, 0), w, small.row(k, row), at.data(), next.data(), t.data());
    };
    for (int y = first; y < last; y++) {
        int a, b;
        float ty;
        place(y, cell, ch, a, b, ty);
        if (have_above != a) {
            if (have_below == a) std::swap(above.data, below.data), std::swap(have_above, have_below);
            else widen(above, a);
            have_above = a;
        }
        if (have_below != b) widen(below, b), have_below = b;
        write_row(out.getAddr32(0, y), w, above.data.data(), below.data.data(), ty, red, blue);
    }
    });
}

// Skia's own filters could be chained to do this, but take several times as
// long: a blur this wide needs only a small copy of the picture.
class MaterialFilter final : public SkImageFilter_Base {
public:
    MaterialFilter(const SrMaterial &m, const SkRect &area) : SkImageFilter_Base(std::array<sk_sp<SkImageFilter>, 1>{}.data(), 1), m_(m), area_(area) {}
    SkRect computeFastBounds(const SkRect &) const override { return area_; }

private:
    using Box = skif::LayerSpace<SkIRect>;
    Factory getFactory() const override { return nullptr; }  // never serialized
    const char *getTypeName() const override { return "SrMaterialFilter"; }
    MatrixCapability onGetCTMCapability() const override { return MatrixCapability::kScaleTranslate; }
    bool onAffectsTransparentBlack() const override { return true; }

    Box box(const skif::Mapping &map) const {
        return Box(SkRect(map.paramToLayer(skif::ParameterSpace<SkRect>(area_))).round());
    }
    Box onGetInputLayerBounds(const skif::Mapping &map, const Box &, std::optional<Box> content) const override {
        return this->getChildInputLayerBounds(0, map, box(map), content);
    }
    std::optional<Box> onGetOutputLayerBounds(const skif::Mapping &map, std::optional<Box>) const override { return box(map); }
    skif::FilterResult onFilterImage(const skif::Context &ctx) const override {
        const Box b = box(ctx.mapping());
        const SkIRect r(b);
        if (r.isEmpty()) return {};
        const skif::Context whole = ctx.withNewDesiredOutput(b);  // what is asked for also crops the picture
        auto [image, at] = this->getChildOutput(0, whole).imageAndOffset(whole);
        SkBitmap in, out;
        SkIPoint origin = {0, 0};
        if (image) {
            if (!SkSpecialImages::AsBitmap(image.get(), &in) || (in.colorType() != kRGBA_8888_SkColorType && in.colorType() != kBGRA_8888_SkColorType)) return {};
            origin = SkIPoint(at) - r.topLeft();
        }
        if (!out.tryAllocPixels(SkImageInfo::Make(r.size(), image ? in.colorType() : kRGBA_8888_SkColorType, kOpaque_SkAlphaType, SkColorSpace::MakeSRGB()))) return {};
        float sigma = SkSize(ctx.mapping().paramToLayer(skif::ParameterSpace<SkSize>({(float)m_.blur_radius, 0}))).width();
        render_material(m_, in, origin, out, sigma);
        out.setImmutable();
        return skif::FilterResult(SkSpecialImages::MakeFromRaster(SkIRect::MakeSize(out.dimensions()), out, {}), b.topLeft());
    }

    SrMaterial m_;
    SkRect area_;
};
}  // namespace

// Works on the canvas's own pixels, without the copies that a layer takes. Recordings and turned canvases have to use the filter.
static bool draw_directly(SkCanvas *canvas, const SrMaterial &m, const SkRect &area, float opacity) {
    const SkMatrix matrix = canvas->getTotalMatrix();
    if (!matrix.isScaleTranslate() || matrix.getScaleX() <= 0) return false;
    SkImageInfo info;
    size_t stride = 0;
    SkIPoint origin{};
    void *pixels = canvas->accessTopLayerPixels(&info, &stride, &origin);
    if (!pixels || info.colorType() != kRGBA_8888_SkColorType) return false;
    const SkRect exact = matrix.mapRect(area);
    if (!(exact.width() < 16384 && exact.height() < 16384 && std::fabs(exact.fLeft) < 1e6f && std::fabs(exact.fTop) < 1e6f)) return false;
    const SkIRect box = exact.round(), clip = canvas->getDeviceClipBounds();
    const SkIRect layer = SkIRect::MakeXYWH(origin.x(), origin.y(), info.width(), info.height());
    if (box.isEmpty() || !SkIRect::Intersects(box, clip) || !SkIRect::Intersects(box, layer)) return true;
    SkBitmap in, out;
    in.installPixels(info, pixels, stride);
    const float sigma = (float)m.blur_radius * matrix.getScaleX();
    if (opacity >= 1 && canvas->isClipRect() && clip.contains(box) && layer.contains(box)) {
        // It is done reading by the time it writes.
        out.installPixels(info.makeDimensions(box.size()), (uint8_t *)pixels + (box.top() - origin.y()) * stride + 4 * (size_t)(box.left() - origin.x()), stride);
        render_material(m, in, origin - box.topLeft(), out, sigma);
        return true;
    }
    if (!out.tryAllocPixels(SkImageInfo::Make(box.size(), info.colorType(), kOpaque_SkAlphaType, SkColorSpace::MakeSRGB()))) return false;
    render_material(m, in, origin - box.topLeft(), out, sigma);
    out.setImmutable();
    SkPaint paint;
    paint.setAlphaf(opacity);
    canvas->save();
    canvas->resetMatrix();
    canvas->drawImage(out.asImage(), (float)box.left(), (float)box.top(), SkSamplingOptions(), &paint);
    canvas->restore();
    return true;
}

void draw_material(SkCanvas *canvas, const SrMaterial &m, const SkRect &area, float opacity) {
    if (area.isEmpty() || opacity <= 0) return;
    if (draw_directly(canvas, m, area, opacity)) return;
    auto f = sk_make_sp<MaterialFilter>(m, area);
    SkPaint paint;
    paint.setAlphaf(opacity);
    canvas->saveLayer(SkCanvas::SaveLayerRec(&area, &paint, f.get(), 0));
    canvas->restore();
}

// Fitted to test-apps/material-probe on iOS 18.0 by scripts/fit-materials.py. Light, then dark.
SrMaterial sr_material_system(SrMaterialKind kind, bool dark) {
    static const SrMaterial table[][2] = {
        // ultra thin
        {{22.5, 0.551, {0.3449, 0.4282, 0.5070, 0.5879, 0.6665, 0.7440, 0.8175, 0.8913, 0.9621}, 0, 0},
         {22.5, 0.550, {0.1224, 0.1840, 0.2510, 0.3188, 0.3919, 0.4648, 0.5395, 0.6159, 0.6961}, 0, 0}},
        // thin
        {{29.5, 0.541, {0.5549, 0.6223, 0.6837, 0.7382, 0.7846, 0.8325, 0.8732, 0.9135, 0.9593}, 0, 0},
         {29.5, 0.540, {0.1230, 0.1689, 0.2131, 0.2554, 0.2962, 0.3372, 0.3834, 0.4323, 0.4881}, 0, 0}},
        // regular
        {{29.5, 0.375, {0.7726, 0.7895, 0.8166, 0.8471, 0.8782, 0.9099, 0.9367, 0.9540, 0.9619}, 0, 0},
         {29.5, 0.374, {0.1229, 0.1734, 0.2077, 0.2349, 0.2505, 0.2663, 0.2802, 0.2988, 0.3259}, 0, 0}},
        // thick
        {{45, 0.178, {0.9142, 0.9176, 0.9287, 0.9374, 0.9501, 0.9569, 0.9650, 0.9661, 0.9591}, 0, 0},
         {45, 0.180, {0.1190, 0.1437, 0.1553, 0.1620, 0.1656, 0.1639, 0.1614, 0.1538, 0.1474}, 0, 0}},
        // ultra thick: Apple draws it exactly like thick on iOS 18.0
        {{45, 0.178, {0.9142, 0.9176, 0.9287, 0.9374, 0.9501, 0.9569, 0.9650, 0.9661, 0.9591}, 0, 0},
         {45, 0.180, {0.1190, 0.1437, 0.1553, 0.1620, 0.1656, 0.1639, 0.1614, 0.1538, 0.1474}, 0, 0}},
        // bar and systemChromeMaterial
        {{22.5, 0.275, {0.6984, 0.7628, 0.8267, 0.8879, 0.9417, 0.9816, 1.0018, 1.0008, 0.9724}, 0, 0},
         {22.5, 0.500, {0.0762, 0.1713, 0.2339, 0.2727, 0.2939, 0.3042, 0.3111, 0.3203, 0.3425}, 0, 0}},
        // scroll edge: a straight line, fitted to test-apps/13-grids-swiftui and 14-glass on iOS 27.2 within 2 of 255
        {{3, 0.619, {0.5300, 0.5934, 0.6568, 0.7201, 0.7835, 0.8469, 0.9103, 0.9736, 1.0370}, 30, 0.602},
         {3, 0.501, {0.0190, 0.0705, 0.1220, 0.1735, 0.2250, 0.2765, 0.3280, 0.3795, 0.4310}, 30, 0.516}},
    };
    int k = (int)kind;
    return table[k < SR_MATERIAL_ULTRA_THIN || k > SR_MATERIAL_SCROLL_EDGE ? SR_MATERIAL_REGULAR : k][dark ? 1 : 0];
}
