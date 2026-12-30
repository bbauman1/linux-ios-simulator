// Blurs and soft shadows. Skia's own work on every pixel of the picture, but a soft result needs only a small copy of it:
// averages over cells, blurred, and blended back to full size.
#include "internal.h"

#include "include/core/SkBitmap.h"
#include "include/core/SkImageFilter.h"
#include "src/core/SkColorData.h"
#include "src/core/SkImageFilterTypes.h"
#include "src/core/SkImageFilter_Base.h"
#include "src/core/SkSpecialImage.h"

#include <algorithm>
#include <array>
#include <cmath>
#include <vector>

namespace {
// The loops are compiled for several generations of CPUs.
#if defined(__x86_64__)
#define SR_CLONES __attribute__((target_clones("arch=x86-64-v4", "arch=x86-64-v3", "default")))
#else
#define SR_CLONES
#endif
SR_CLONES void add_scaled(float *__restrict to, const float *__restrict from, float weight, int n) {
    for (int i = 0; i < n; i++) to[i] += weight * from[i];
}
SR_CLONES void add_channel(float *__restrict to, const uint32_t *__restrict from, int shift, int n) {
    for (int i = 0; i < n; i++) to[i] += (float)(int)(from[i] >> shift & 255);
}
SR_CLONES void widen_row(float *__restrict to, int n, const float *__restrict from, const int *__restrict at, const float *__restrict t) {
    for (int x = 0; x < n; x++) to[x] = from[at[x]] + t[x] * (from[at[x] + 1] - from[at[x]]);
}
SR_CLONES void write_blurred(uint32_t *__restrict to, const float *__restrict c, int n) {
    for (int x = 0; x < n; x++) {
        const uint32_t a = (uint32_t)(int)(c[3 * n + x] + 0.5f);
        uint32_t p = a << 24;
        for (int k = 0; k < 3; k++) { uint32_t v = (uint32_t)(int)(c[k * n + x] + 0.5f); p |= (v < a ? v : a) << 8 * k; }
        to[x] = p;
    }
}
// `color` is premultiplied, 0 to 1, in the order of the pixels' bytes; the shade is 0 to 255.
SR_CLONES void write_shadow(uint32_t *__restrict to, const float *__restrict shade, const float *__restrict color, int n) {
    for (int x = 0; x < n; x++) {
        uint32_t p = 0;
        for (int k = 0; k < 4; k++) p |= (uint32_t)(int)(shade[x] * color[k] + 0.5f) << 8 * k;
        to[x] = p;
    }
}
SR_CLONES void write_over(uint32_t *__restrict to, const uint32_t *__restrict top, int n) {
    for (int x = 0; x < n; x++) {
        const uint32_t s = top[x], d = to[x], keep = 255 - (s >> 24);
        uint32_t even = (d & 0xff00ff) * keep + 0x800080, odd = (d >> 8 & 0xff00ff) * keep + 0x800080;
        even = (even + (even >> 8 & 0xff00ff)) >> 8 & 0xff00ff, odd = (odd + (odd >> 8 & 0xff00ff)) & 0xff00ff00;
        to[x] = s + (even | odd);
    }
}

// One direction: how far cells reach, and the Gaussian that is left to do on them.
struct Axis {
    int cell;
    std::vector<float> g;
    explicit Axis(float sigma) : cell(std::clamp((int)(sigma / 3), 1, 64)), g{1} {
        // Averaging over cells and blending between them already blurs a little.
        const float s = std::sqrt(std::max(0.f, sigma * sigma - (cell * cell - 1) / 4.0f)) / cell;
        if (s <= 0.1f) return;
        g.resize((size_t)std::ceil(3 * s) + 1);
        float total = 0;
        for (size_t i = 0; i < g.size(); i++) total += (i ? 2 : 1) * (g[i] = std::exp(-0.5f * i * i / (s * s)));
        for (float &v : g) v /= total;
    }
    int reach() const { return (int)g.size() - 1; }
};

// Some channels of a picture, blurred. What lies outside the picture is clear.
class Blurred {
public:
    // The picture's top left corner is at `at`. Only `area` will be asked for.
    Blurred(const SkBitmap &in, SkIPoint at, const SkIRect &area, float sx, float sy, int channels) : n_(channels), x_(sx), y_(sy) {
        SkIRect box = SkIRect::MakeXYWH(at.x(), at.y(), in.width(), in.height());
        const SkIRect source = box;
        box.outset((x_.reach() + 1) * x_.cell, (y_.reach() + 1) * y_.cell);
        // Whole cells, and one more on each side to blend with.
        SkIRect wanted = area;
        if (!wanted.intersect(box)) return;
        // Cells have fixed places, so that parts of a picture that are blurred one by one fit together.
        auto down = [](int v, int cell) { return (v >= 0 ? v / cell : -((cell - 1 - v) / cell)) * cell; };
        left_ = down(wanted.left(), x_.cell) - x_.cell, top_ = down(wanted.top(), y_.cell) - y_.cell;
        w_ = wanted.width() / x_.cell + 5, h_ = wanted.height() / y_.cell + 5;
        // Averages, with enough around them for the blur.
        const int rx = x_.reach(), ry = y_.reach(), pw = w_ + 2 * rx, ph = h_ + 2 * ry;
        const int px = left_ - rx * x_.cell, py = top_ - ry * y_.cell;
        std::vector<float> rows((size_t)ph * pw * n_), sums(source.width());
        for (int cy = 0; cy < ph; cy++) {
            const int y0 = std::max(py + cy * y_.cell, source.top()), y1 = std::min(py + (cy + 1) * y_.cell, source.bottom());
            if (y0 >= y1) continue;
            for (int k = 0; k < n_; k++) {
                std::fill(sums.begin(), sums.end(), 0.f);
                for (int y = y0; y < y1; y++) add_channel(sums.data(), in.getAddr32(0, y - source.top()), n_ == 1 ? 24 : 8 * k, source.width());
                float *to = &rows[((size_t)k * ph + cy) * pw];
                for (int cx = std::max(0, (source.left() - px) / x_.cell); cx < pw; cx++) {
                    const int x0 = std::max(px + cx * x_.cell, source.left()), x1 = std::min(px + (cx + 1) * x_.cell, source.right());
                    if (x0 >= source.right()) break;
                    float sum = 0;
                    for (int x = x0; x < x1; x++) sum += sums[x - source.left()];
                    to[cx] = sum / (float)(x_.cell * y_.cell);
                }
            }
        }
        // Along the columns, then along the rows.
        small_.assign((size_t)h_ * w_ * n_, 0);
        std::vector<float> line(pw);
        for (int k = 0; k < n_; k++) for (int cy = 0; cy < h_; cy++) {
            std::fill(line.begin(), line.end(), 0.f);
            for (int j = -ry; j <= ry; j++) add_scaled(line.data(), &rows[((size_t)k * ph + cy + ry + j) * pw], y_.g[std::abs(j)], pw);
            for (int j = -rx; j <= rx; j++) add_scaled(&small_[((size_t)k * h_ + cy) * w_], &line[rx + j], x_.g[std::abs(j)], w_);
        }
    }
    bool empty() const { return small_.empty(); }
    // Where columns fall between cells
    void place(int left, int n, std::vector<int> &at, std::vector<float> &t) const {
        at.resize(n), t.resize(n);
        for (int x = 0; x < n; x++) spot(left + x, left_, x_.cell, w_, at[x], t[x]);
    }
    // Row y, one channel after the other
    void row(int y, int n, const std::vector<int> &at, const std::vector<float> &t, std::vector<float> &between, float *out) const {
        int cy;
        float ty;
        spot(y, top_, y_.cell, h_, cy, ty);
        between.resize(w_);
        for (int k = 0; k < n_; k++) {
            const float *a = &small_[((size_t)k * h_ + cy) * w_];
            std::fill(between.begin(), between.end(), 0.f);
            add_scaled(between.data(), a, 1 - ty, w_);
            add_scaled(between.data(), a + w_, ty, w_);
            widen_row(out + k * n, n, between.data(), at.data(), t.data());
        }
    }

private:
    static void spot(int i, int start, int cell, int cells, int &at, float &t) {
        const float p = std::clamp((i - start + 0.5f) / cell - 0.5f, 0.f, cells - 1.001f);
        at = (int)p, t = p - at;
    }
    int n_, left_ = 0, top_ = 0, w_ = 0, h_ = 0;
    Axis x_, y_;
    std::vector<float> small_;
};

class SoftFilter final : public SkImageFilter_Base {
public:
    // With a color: the picture over its shadow. Without: the picture, blurred. `turns`: may be drawn rotated without a copy in between.
    SoftFilter(SkSize sigma, SkVector offset, std::optional<SkColor4f> color, bool turns, sk_sp<SkImageFilter> input)
        : SkImageFilter_Base(&input, 1), sigma_(sigma), offset_(offset), color_(color), turns_(turns) {}
    SkRect computeFastBounds(const SkRect &r) const override {
        const SkRect content = this->getInput(0) ? this->getInput(0)->computeFastBounds(r) : r;
        SkRect soft = content.makeOffset(offset_).makeOutset(3 * sigma_.width(), 3 * sigma_.height());
        if (color_) soft.join(content);
        return soft;
    }

private:
    using Box = skif::LayerSpace<SkIRect>;
    Factory getFactory() const override { return nullptr; }  // never serialized
    const char *getTypeName() const override { return "SrSoftFilter"; }
    MatrixCapability onGetCTMCapability() const override { return turns_ ? MatrixCapability::kComplex : MatrixCapability::kScaleTranslate; }

    struct Mapped { float sx, sy; SkIPoint offset; int rx, ry; };
    Mapped mapped(const skif::Mapping &map) const {
        SkMatrix m = map.layerMatrix().asM33();
        if (m.hasPerspective()) {  // a recording can end up in a layer that is tilted later: the scale where it starts
            SkPoint p[3] = {{0, 0}, {1, 0}, {0, 1}};
            m.mapPoints(p, p);
            m = SkMatrix::MakeAll(p[1].x() - p[0].x(), p[2].x() - p[0].x(), 0, p[1].y() - p[0].y(), p[2].y() - p[0].y(), 0, 0, 0, 1);
        }
        const float sx = sigma_.width() * std::hypot(m.getScaleX(), m.getSkewY()), sy = sigma_.height() * std::hypot(m.getSkewX(), m.getScaleY());
        const SkVector o = m.mapVector(offset_.x(), offset_.y());
        auto sane = [](float v, float most) { return std::isfinite(v) ? std::clamp(v, -most, most) : 0; };
        Mapped r{sane(sx, 2000), sane(sy, 2000), {(int)std::lround(sane(o.x(), 1e6f)), (int)std::lround(sane(o.y(), 1e6f))}, 0, 0};
        r.rx = (int)std::ceil(3 * r.sx) + 1, r.ry = (int)std::ceil(3 * r.sy) + 1;
        return r;
    }
    Box onGetInputLayerBounds(const skif::Mapping &map, const Box &wanted, std::optional<Box> content) const override {
        const Mapped m = mapped(map);
        SkIRect need = SkIRect(wanted).makeOffset(-m.offset.x(), -m.offset.y()).makeOutset(m.rx, m.ry);
        if (color_) need.join(SkIRect(wanted));
        return this->getChildInputLayerBounds(0, map, Box(need), content);
    }
    SkIRect spread(const Mapped &m, SkIRect content) const {
        SkIRect soft = content.makeOffset(m.offset.x(), m.offset.y()).makeOutset(m.rx, m.ry);
        if (color_) soft.join(content);
        return soft;
    }
    std::optional<Box> onGetOutputLayerBounds(const skif::Mapping &map, std::optional<Box> content) const override {
        auto child = this->getChildOutputLayerBounds(0, map, content);
        if (!child) return {};
        return Box(spread(mapped(map), SkIRect(*child)));
    }
    skif::FilterResult onFilterImage(const skif::Context &ctx) const override {
        const Mapped m = mapped(ctx.mapping());
        SkIRect r(ctx.desiredOutput()), need = r.makeOffset(-m.offset.x(), -m.offset.y()).makeOutset(m.rx, m.ry);
        if (color_) need.join(r);
        // What is asked for also crops the picture.
        const skif::Context wider = ctx.withNewDesiredOutput(Box(need));
        auto [image, place] = this->getChildOutput(0, wider).imageAndOffset(wider);
        SkBitmap in, out;
        if (!image || !SkSpecialImages::AsBitmap(image.get(), &in)) return {};
        if (in.colorType() != kRGBA_8888_SkColorType && in.colorType() != kBGRA_8888_SkColorType) {
            SkBitmap copy;
            if (!copy.tryAllocPixels(in.info().makeColorType(kRGBA_8888_SkColorType)) || !in.readPixels(copy.pixmap())) return {};
            in = copy;
        }
        const SkIPoint at(place);
        const SkIRect source = SkIRect::MakeXYWH(at.x(), at.y(), in.width(), in.height());
        if (!r.intersect(spread(m, source))) return {};
        if (!out.tryAllocPixels(SkImageInfo::Make(r.size(), in.colorType(), kPremul_SkAlphaType, SkColorSpace::MakeSRGB()))) return {};
        const SkIRect from = r.makeOffset(-m.offset.x(), -m.offset.y());
        const Blurred soft(in, at, from, m.sx, m.sy, color_ ? 1 : 4);
        const int w = r.width();
        std::vector<float> between, values((size_t)w * 4), t;
        std::vector<int> columns;
        std::array<float, 4> color{};
        if (color_) {
            const SkPMColor4f c = color_->premul();
            color = in.colorType() == kRGBA_8888_SkColorType ? std::array{c.fR, c.fG, c.fB, c.fA} : std::array{c.fB, c.fG, c.fR, c.fA};
            for (float &v : color) v = std::clamp(v, 0.f, 1.f);
        }
        if (!soft.empty()) soft.place(from.left(), w, columns, t);
        const int left = std::max(r.left(), source.left()), right = std::min(r.right(), source.right());
        for (int y = 0; y < r.height(); y++) {
            uint32_t *to = out.getAddr32(0, y);
            if (soft.empty()) std::fill_n(to, w, 0u);
            else {
                soft.row(from.top() + y, w, columns, t, between, values.data());
                if (color_) write_shadow(to, values.data(), color.data(), w);
                else write_blurred(to, values.data(), w);
            }
            const int line = r.top() + y;
            if (color_ && line >= source.top() && line < source.bottom() && left < right)
                write_over(to + left - r.left(), in.getAddr32(left - source.left(), line - source.top()), right - left);
        }
        out.setImmutable();
        return skif::FilterResult(SkSpecialImages::MakeFromRaster(SkIRect::MakeSize(out.dimensions()), out, {}), Box(r).topLeft());
    }

    SkSize sigma_;
    SkVector offset_;
    std::optional<SkColor4f> color_;
    bool turns_;
};
}  // namespace

sk_sp<SkImageFilter> soft_shadow(SkVector offset, float sigma, SkColor4f color, bool turns) {
    return sk_make_sp<SoftFilter>(SkSize{sigma, sigma}, offset, color, turns, nullptr);
}
sk_sp<SkImageFilter> soft_blur(float sigma, bool turns, sk_sp<SkImageFilter> input) {
    return sk_make_sp<SoftFilter>(SkSize{sigma, sigma}, SkVector{0, 0}, std::nullopt, turns, std::move(input));
}
