// System materials: the remapped and blurred backdrop of bars, menus and sheets.
#include "internal.h"

#include "include/core/SkBitmap.h"
#include "include/core/SkImageFilter.h"
#include "src/core/SkImageFilterTypes.h"
#include "src/core/SkImageFilter_Base.h"
#include "src/core/SkSpecialImage.h"

#include <array>

#include <algorithm>
#include <cmath>

namespace {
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
        auto [image, at] = this->getChildOutput(0, ctx.withNewDesiredOutput(b)).imageAndOffset(ctx);
        SkBitmap in, out;
        SkIPoint origin = {0, 0};
        if (image) {
            if (!SkSpecialImages::AsBitmap(image.get(), &in) || (in.colorType() != kRGBA_8888_SkColorType && in.colorType() != kBGRA_8888_SkColorType)) return {};
            origin = SkIPoint(at) - r.topLeft();
        }
        if (!out.tryAllocPixels(SkImageInfo::Make(r.size(), image ? in.colorType() : kRGBA_8888_SkColorType, kOpaque_SkAlphaType, SkColorSpace::MakeSRGB()))) return {};
        float sigma = SkSize(ctx.mapping().paramToLayer(skif::ParameterSpace<SkSize>({(float)m_.blur_radius, 0}))).width();
        render(in, origin, out, sigma);
        out.setImmutable();
        return skif::FilterResult(SkSpecialImages::MakeFromRaster(SkIRect::MakeSize(out.dimensions()), out, {}), b.topLeft());
    }

    void render(const SkBitmap &in, SkIPoint origin, SkBitmap &out, float sigma) const {
        const int red = out.colorType() == kRGBA_8888_SkColorType ? 0 : 16, blue = 16 - red;
        const int w = out.width(), h = out.height();
        const int cell = std::clamp((int)(sigma / 6), 1, 8), cw = (w + cell - 1) / cell, ch = (h + cell - 1) / cell;
        float curve[256 * 4 + 2];
        const int steps = 256 * 4;
        for (int i = 0; i <= steps + 1; i++) {
            float x = std::min((float)i / steps, 1.0f) * 8;
            int n = std::min((int)x, 7);
            curve[i] = 255 * (float)(m_.curve[n] + (x - n) * (m_.curve[n + 1] - m_.curve[n]));
        }
        // Remapped colours, averaged over cells. The backdrop may not cover everything; the rest counts as black.
        std::vector<float> small(3 * cw * ch), tmp(small.size()), line(3 * cw);
        const float chroma = (float)m_.chroma;
        const int left = std::max(0, origin.x()), right = std::min(w, origin.x() + in.width());
        for (int cy = 0; cy < ch; cy++) {
            std::fill(line.begin(), line.end(), 0.0f);
            const int y1 = std::min(h, (cy + 1) * cell);
            for (int y = cy * cell; y < y1; y++) {
                bool any = y >= origin.y() && y < origin.y() + in.height();
                const uint32_t *row = any && left < right ? in.getAddr32(0, y - origin.y()) - origin.x() : nullptr;
                for (int cx = 0, x = 0; cx < cw; cx++) {
                    float s[3] = {0, 0, 0};
                    for (const int end = std::min(w, x + cell); x < end; x++) {
                        uint32_t p = row && x >= left && x < right ? row[x] : 0;
                        float cr = (float)(p >> red & 255), cg = (float)(p >> 8 & 255), cb = (float)(p >> blue & 255);
                        float l = 0.2126f * cr + 0.7152f * cg + 0.0722f * cb, t = curve[(int)(l * (steps / 255.0f) + 0.5f)] - chroma * l;
                        s[0] += std::clamp(t + chroma * cr, 0.0f, 255.0f);
                        s[1] += std::clamp(t + chroma * cg, 0.0f, 255.0f);
                        s[2] += std::clamp(t + chroma * cb, 0.0f, 255.0f);
                    }
                    for (int k = 0; k < 3; k++) line[3 * cx + k] += s[k];
                }
            }
            for (int cx = 0; cx < cw; cx++) {
                float n = (float)((y1 - cy * cell) * (std::min(w, (cx + 1) * cell) - cx * cell));
                for (int k = 0; k < 3; k++) small[3 * (cy * cw + cx) + k] = line[3 * cx + k] / n;
            }
        }
        // Gaussian with the weights that fall outside left out.
        if (sigma > 0.3f) {
            const float s = sigma / cell;
            const int reach = (int)std::ceil(3 * s);
            std::vector<float> g(reach + 1);
            for (int i = 0; i <= reach; i++) g[i] = std::exp(-0.5f * i * i / (s * s));
            auto pass = [&](const std::vector<float> &from, std::vector<float> &to, int count, int lines, int step, int across) {
                for (int i = 0; i < count; i++) {
                    int a = std::max(0, i - reach), b = std::min(count - 1, i + reach);
                    float total = 0;
                    for (int j = a; j <= b; j++) total += g[std::abs(i - j)];
                    if (step == 3 * cw) {  // vertical: whole rows at once
                        float *d = &to[(size_t)i * step];
                        std::fill(d, d + step, 0.0f);
                        for (int j = a; j <= b; j++) {
                            const float *f = &from[(size_t)j * step], q = g[std::abs(i - j)] / total;
                            for (int x = 0; x < step; x++) d[x] += q * f[x];
                        }
                    } else {
                        for (int l = 0; l < lines; l++) {
                            float sum[3] = {0, 0, 0};
                            const float *f = &from[(size_t)l * across];
                            for (int j = a; j <= b; j++) for (int k = 0; k < 3; k++) sum[k] += g[std::abs(i - j)] * f[3 * j + k];
                            for (int k = 0; k < 3; k++) to[(size_t)l * across + 3 * i + k] = sum[k] / total;
                        }
                    }
                }
            };
            pass(small, tmp, cw, ch, 3, 3 * cw);
            pass(tmp, small, ch, 0, 3 * cw, 0);
        }
        // Back to full size.
        struct Step { int at, next; float t; };
        auto steps_for = [cell](int n, int cells) {
            std::vector<Step> v(n);
            for (int i = 0; i < n; i++) {
                float p = std::clamp((i + 0.5f) / cell - 0.5f, 0.0f, (float)(cells - 1));
                int a = std::min((int)p, cells - 1);
                v[i] = {a, std::min(a + 1, cells - 1), p - a};
            }
            return v;
        };
        auto xs = steps_for(w, cw), ys = steps_for(h, ch);
        for (int y = 0; y < h; y++) {
            const float *a = &small[3 * (size_t)ys[y].at * cw], *b = &small[3 * (size_t)ys[y].next * cw], t = ys[y].t;
            for (int i = 0; i < 3 * cw; i++) line[i] = a[i] + t * (b[i] - a[i]) + 0.5f;
            uint32_t *d = out.getAddr32(0, y);
            for (int x = 0; x < w; x++) {
                const float *p = &line[3 * xs[x].at], *q = &line[3 * xs[x].next], u = xs[x].t;
                auto mix = [&](int k) { return (uint32_t)(p[k] + u * (q[k] - p[k])); };
                d[x] = 0xff000000u | mix(0) << red | mix(1) << 8 | mix(2) << blue;
            }
        }
    }

    SrMaterial m_;
    SkRect area_;
};
}  // namespace

void draw_material(SkCanvas *canvas, const SrMaterial &m, const SkRect &area, float opacity) {
    if (area.isEmpty() || opacity <= 0) return;
    auto f = sk_make_sp<MaterialFilter>(m, area);
    SkPaint paint;
    paint.setAlphaf(opacity);
    canvas->saveLayer(SkCanvas::SaveLayerRec(&area, &paint, f.get(), 0));
    canvas->restore();
}

SrMaterial sr_material_system(SrMaterialKind kind, bool dark) {
    (void)kind;
    // TODO: every kind from the captures.
    static const SrMaterial light = {22.5, 0.25, {0.70, 0.78, 0.84, 0.895, 0.935, 0.96, 0.985, 0.996, 0.971}},
                            dark_ = {22.5, 0.5, {0.082, 0.155, 0.219, 0.27, 0.30, 0.315, 0.324, 0.328, 0.32}};
    return dark ? dark_ : light;
}
