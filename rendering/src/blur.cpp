// Blurs and soft shadows. Skia's own work on every pixel of the picture, but a soft result needs only a small copy of it:
// averages over cells, blurred, and blended back to full size.
#include "internal.h"
#include "frame.h"

#include "include/core/SkBitmap.h"
#include "include/core/SkImageFilter.h"
#include "src/core/SkColorData.h"
#include "src/core/SkImageFilterTypes.h"
#include "src/core/SkImageFilter_Base.h"
#include "src/core/SkSpecialImage.h"

#include <algorithm>
#include <array>
#include <climits>
#include <cmath>
#include <cstring>
#include <memory>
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
// The same with the sums of Skia's own way to put a picture over another
SR_CLONES void blend_over(uint32_t *__restrict to, const uint32_t *__restrict top, int n) {
    for (int x = 0; x < n; x++) {
        const uint32_t s = top[x], d = to[x], keep = 256 - (s >> 24);
        to[x] = s + (((d & 0xff00ff) * keep >> 8 & 0xff00ff) | ((d >> 8 & 0xff00ff) * keep & 0xff00ff00));
    }
}

SR_CLONES uint32_t gather(uint32_t *__restrict columns, const uint32_t *__restrict row, int n) {
    uint32_t all = 0;
    for (int x = 0; x < n; x++) columns[x] |= row[x], all |= row[x];
    return all;
}
// The part of a picture that isn't clear. A layer is as large as what it could be seen in, often much larger than its content.
SkIRect drawn_part(const SkBitmap &in) {
    std::vector<uint32_t> columns(in.width());
    int top = in.height(), bottom = 0;
    for (int y = 0; y < in.height(); y++) if (gather(columns.data(), in.getAddr32(0, y), in.width())) top = std::min(top, y), bottom = y + 1;
    if (top >= bottom) return SkIRect::MakeEmpty();
    int left = 0, right = in.width();
    while (!columns[left]) left++;
    while (!columns[right - 1]) right--;
    return SkIRect::MakeLTRB(left, top, right, bottom);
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

// Some channels of a picture, blurred. What lies outside the picture is clear, or its mirror image.
class Blurred {
public:
    // The picture's top left corner is at `at`. Only `area` will be asked for.
    Blurred(const SkBitmap &in, SkIPoint at, const SkIRect &area, float sx, float sy, int channels, bool mirrored = false) : n_(channels), x_(sx), y_(sy) {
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
        std::vector<float> rows((size_t)ph * pw * n_);
        // Large pictures by several cores, a few rows of cells at a time
        constexpr int kRows = 8;
        const bool large = (int64_t)source.width() * source.height() > 250000;
        auto each = [&](int count, const std::function<void(int)> &work) { if (large) in_parallel(count, work); else for (int i = 0; i < count; i++) work(i); };
        each((ph + kRows - 1) / kRows, [&](int part) {
          std::vector<float> sums(source.width());
          for (int cy = part * kRows; cy < std::min(ph, (part + 1) * kRows); cy++) {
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
                    to[cx] = sum / (float)(mirrored ? (x1 - x0) * (y1 - y0) : x_.cell * y_.cell);
                }
            }
          }
        });
        if (mirrored) {
            // The cells that hold a part of the picture, and for the others the one that shows in the mirror
            const int l = std::max(0, (source.left() - px) / x_.cell), t = std::max(0, (source.top() - py) / y_.cell);
            const int r = std::min(pw, (source.right() - px + x_.cell - 1) / x_.cell), b = std::min(ph, (source.bottom() - py + y_.cell - 1) / y_.cell);
            if (l >= r || t >= b) return;
            auto fold = [](int i, int first, int n) { i = (i - first) % (2 * n); if (i < 0) i += 2 * n; return first + (i < n ? i : 2 * n - 1 - i); };
            for (int k = 0; k < n_; k++) {
                float *all = &rows[(size_t)k * ph * pw];
                for (int y = t; y < b; y++) for (int x = 0; x < pw; x++) if (x < l || x >= r) all[(size_t)y * pw + x] = all[(size_t)y * pw + fold(x, l, r - l)];
                for (int y = 0; y < ph; y++) if (y < t || y >= b) std::copy_n(&all[(size_t)fold(y, t, b - t) * pw], pw, &all[(size_t)y * pw]);
            }
        }
        // Along the columns, then along the rows.
        small_.assign((size_t)h_ * w_ * n_, 0);
        each((h_ + kRows - 1) / kRows, [&](int part) {
          std::vector<float> line(pw);
          for (int k = 0; k < n_; k++) for (int cy = part * kRows; cy < std::min(h_, (part + 1) * kRows); cy++) {
            std::fill(line.begin(), line.end(), 0.f);
            for (int j = -ry; j <= ry; j++) add_scaled(line.data(), &rows[((size_t)k * ph + cy + ry + j) * pw], y_.g[std::abs(j)], pw);
            for (int j = -rx; j <= rx; j++) add_scaled(&small_[((size_t)k * h_ + cy) * w_], &line[rx + j], x_.g[std::abs(j)], w_);
          }
        });
    }
    bool empty() const { return small_.empty(); }
    // The columns of row y outside of which all pixels round to clear ones
    std::pair<int, int> seen(int y) const {
        int cy, first = w_, last = -1;
        float ty;
        spot(y, top_, y_.cell, h_, cy, ty);
        const float *a = &small_[((size_t)(n_ - 1) * h_ + cy) * w_];  // the alpha
        for (int i = 0; i < 2; i++, a += w_) {
            for (int x = 0; x < first; x++) if (a[x] >= 0.49f) first = x;
            for (int x = w_ - 1; x > last; x--) if (a[x] >= 0.49f) last = x;
        }
        // A cell reaches to the middle of the next one. The first and the last go on to the edges of what was asked for.
        if (first > last) return {0, 0};
        return {first == 0 ? INT_MIN : left_ + (first - 1) * x_.cell, last == w_ - 1 ? INT_MAX : left_ + (last + 2) * x_.cell};
    }
    // Where columns fall between cells
    void place(int left, int n, std::vector<int> &at, std::vector<float> &t) const {
        at.resize(n), t.resize(n);
        for (int x = 0; x < n; x++) spot(left + x, left_, x_.cell, w_, at[x], t[x]);
    }
    // The columns of row y between which all pixels are the same, if there are many
    std::pair<int, int> even(int y) const {
        int cy, first = 0, last = 0;
        float ty;
        spot(y, top_, y_.cell, h_, cy, ty);
        const float *a = &small_[(size_t)cy * w_];
        for (int from = 0; from < w_;) {
            int x = from + 1;
            for (; x < w_; x++) {
                bool same = true;
                for (int k = 0; k < n_ && same; k++) {
                    const float *b = a + (size_t)k * h_ * w_;
                    same = std::fabs(b[x] - b[from]) < 0.004f && std::fabs(b[w_ + x] - b[w_ + from]) < 0.004f;
                }
                if (!same) break;
            }
            if (x - from > last - first) first = from, last = x;
            from = x;
        }
        if ((last - first - 1) * x_.cell < 64) return {0, 0};
        return {left_ + first * x_.cell + x_.cell, left_ + last * x_.cell - x_.cell};
    }
    // Row y, one channel after the other: `n` pixels from the one at `first` in `at` and `t`
    void row(int y, int first, int n, const std::vector<int> &at, const std::vector<float> &t, std::vector<float> &between, float *out) const {
        int cy;
        float ty;
        spot(y, top_, y_.cell, h_, cy, ty);
        between.resize(w_);
        for (int k = 0; k < n_; k++) {
            const float *a = &small_[((size_t)k * h_ + cy) * w_];
            std::fill(between.begin(), between.end(), 0.f);
            add_scaled(between.data(), a, 1 - ty, w_);
            add_scaled(between.data(), a + w_, ty, w_);
            widen_row(out + k * n, n, between.data(), at.data() + first, t.data() + first);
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

// How a filter's numbers come out in pixels
struct Mapped {
    float sx, sy; SkIPoint offset; int rx, ry;
    Mapped(SkMatrix m, SkSize sigma, SkVector move) {
        if (m.hasPerspective()) {  // a recording can end up in a layer that is tilted later: the scale where it starts
            SkPoint p[3] = {{0, 0}, {1, 0}, {0, 1}};
            m.mapPoints(p, p);
            m = SkMatrix::MakeAll(p[1].x() - p[0].x(), p[2].x() - p[0].x(), 0, p[1].y() - p[0].y(), p[2].y() - p[0].y(), 0, 0, 0, 1);
        }
        const SkVector o = m.mapVector(move.x(), move.y());
        auto sane = [](float v, float most) { return std::isfinite(v) ? std::clamp(v, -most, most) : 0; };
        sx = sane(sigma.width() * std::hypot(m.getScaleX(), m.getSkewY()), 2000), sy = sane(sigma.height() * std::hypot(m.getSkewX(), m.getScaleY()), 2000);
        offset = {(int)std::lround(sane(o.x(), 1e6f)), (int)std::lround(sane(o.y(), 1e6f))};
        rx = (int)std::ceil(3 * sx) + 1, ry = (int)std::ceil(3 * sy) + 1;
    }
    SkIRect spread(SkIRect content, bool shadow) const {
        SkIRect soft = content.makeOffset(offset.x(), offset.y()).makeOutset(rx, ry);
        if (shadow) soft.join(content);
        return soft;
    }
};
// A picture over its shadow, or a picture blurred, row by row.
class Together {
public:
    // The picture is at `at`. `r` is what is asked for.
    Together(const SkBitmap &in, SkIPoint at, const Mapped &m, const Blurred &soft, const std::optional<SkColor4f> &shade, SkIRect r)
        : in_(in), soft_(soft), r_(r), source_(SkIRect::MakeXYWH(at.x(), at.y(), in.width(), in.height())), from_(r.makeOffset(-m.offset.x(), -m.offset.y())),
          shade_(shade.has_value()), values_((size_t)r.width() * 4) {
        if (shade) {
            const SkPMColor4f c = shade->premul();
            color_ = in.colorType() == kRGBA_8888_SkColorType ? std::array{c.fR, c.fG, c.fB, c.fA} : std::array{c.fB, c.fG, c.fR, c.fA};
            for (float &v : color_) v = std::clamp(v, 0.f, 1.f);
        }
        if (!soft.empty()) soft.place(from_.left(), r.width(), columns_, t_);
        left_ = std::max(r.left(), source_.left()), right_ = std::min(r.right(), source_.right());
    }
    // Row y of `r`, counted from its top. Outside of the columns that it returns, which count from the left of `r`, it is clear.
    // They are left as they are, or cleared if `whole`.
    std::pair<int, int> row(int y, uint32_t *to, bool whole) {
        const int w = r_.width(), line = r_.top() + y;
        const uint32_t *over = nullptr;
        // Under solid pixels, the shadow doesn't matter. Most often they are one piece in the middle.
        int left = left_ - r_.left(), n = 0, a = 0, b = 0;
        if (shade_ && line >= source_.top() && line < source_.bottom() && left_ < right_) {
            over = in_.getAddr32(left_ - source_.left(), line - source_.top());
            n = right_ - left_;
            while (n > 0 && over[n - 1] == 0) n--;
            while (n > 0 && *over == 0) over++, left++, n--;
            b = n;
            while (a < b && over[a] >> 24 != 255) a++;
            while (b > a && over[b - 1] >> 24 != 255) b--;
            uint32_t all = ~0u;
            for (int x = a; x < b; x++) all &= over[x];
            if (all >> 24 != 255) a = b = 0;
        }
        // Where there is something
        int first = left, last = left + n;
        std::pair<int, int> shadow = {0, 0};
        if (!soft_.empty()) {
            auto [from, end] = soft_.seen(from_.top() + y);
            shadow = {std::clamp(from, from_.left(), from_.right()) - from_.left(), std::clamp(end, from_.left(), from_.right()) - from_.left()};
        }
        if (shadow.first < shadow.second) first = n ? std::min(first, shadow.first) : shadow.first, last = n ? std::max(last, shadow.second) : shadow.second;
        if (whole) std::fill_n(to, w, 0u);
        else std::fill(to + first, to + last, 0u);
        std::pair<int, int> same = {0, 0};
        if (shadow.second - shadow.first > 200) {
            same = soft_.even(from_.top() + y);
            same.first -= from_.left(), same.second -= from_.left();
        }
        auto write = [&](int x, int end) {
            if (x >= end) return;
            soft_.row(from_.top() + y, x, end - x, columns_, t_, between_, values_.data());
            if (shade_) write_shadow(to + x, values_.data(), color_.data(), end - x);
            else write_blurred(to + x, values_.data(), end - x);
        };
        auto under = [&](int x, int end) {
            x = std::max(x, shadow.first), end = std::min(end, shadow.second);
            if (x >= end) return;
            const int l = std::max(x, same.first), r = std::min(end, same.second);
            if (r - l > 32) {
                // One pixel stands for all of them.
                write(x, l + 1), write(r, end);
                std::fill(to + l + 1, to + r, to[l]);
            } else {
                write(x, end);
            }
        };
        if (a == b) {
            under(0, w);
            if (n) write_over(to + left, over, n);
        } else {
            under(0, left + a);
            under(left + b, w);
            std::copy(over + a, over + b, to + left + a);
            write_over(to + left, over, a);
            write_over(to + left + b, over + b, n - b);
        }
        return {first, last};
    }

private:
    const SkBitmap &in_;
    const Blurred &soft_;
    SkIRect r_, source_, from_;
    bool shade_;
    int left_, right_;
    std::array<float, 4> color_{};
    std::vector<float> between_, values_, t_;
    std::vector<int> columns_;
};
bool put_together(const SkBitmap &in, SkIPoint at, const Mapped &m, const Blurred &soft, const std::optional<SkColor4f> &shade, SkIRect r, SkBitmap *result) {
    SkBitmap out;
    if (!out.tryAllocPixels(SkImageInfo::Make(r.size(), in.colorType(), kPremul_SkAlphaType, SkColorSpace::MakeSRGB()))) return false;
    Together rows(in, at, m, soft, shade, r);
    for (int y = 0; y < r.height(); y++) rows.row(y, out.getAddr32(0, y), true);
    out.setImmutable();
    *result = out;
    return true;
}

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

    Mapped mapped(const skif::Mapping &map) const { return Mapped(map.layerMatrix().asM33(), sigma_, offset_); }
    Box onGetInputLayerBounds(const skif::Mapping &map, const Box &wanted, std::optional<Box> content) const override {
        const Mapped m = mapped(map);
        SkIRect need = SkIRect(wanted).makeOffset(-m.offset.x(), -m.offset.y()).makeOutset(m.rx, m.ry);
        if (color_) need.join(SkIRect(wanted));
        return this->getChildInputLayerBounds(0, map, Box(need), content);
    }
    std::optional<Box> onGetOutputLayerBounds(const skif::Mapping &map, std::optional<Box> content) const override {
        auto child = this->getChildOutputLayerBounds(0, map, content);
        if (!child) return {};
        return Box(mapped(map).spread(SkIRect(*child), color_.has_value()));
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
        SkIPoint at(place);
        const SkIRect part = drawn_part(in);
        if (part.isEmpty()) return {};
        SkBitmap cut;
        if (part.size() != in.dimensions() && in.extractSubset(&cut, part)) in = cut, at += part.topLeft();
        if (!r.intersect(m.spread(SkIRect::MakeXYWH(at.x(), at.y(), in.width(), in.height()), color_.has_value()))) return {};
        const Blurred soft(in, at, r.makeOffset(-m.offset.x(), -m.offset.y()), m.sx, m.sy, color_ ? 1 : 4);
        if (!put_together(in, at, m, soft, color_, r, &out)) return {};
        return skif::FilterResult(SkSpecialImages::MakeFromRaster(SkIRect::MakeSize(out.dimensions()), out, {}), Box(r).topLeft());
    }

public:
    SkSize sigma_;
    SkVector offset_;
    std::optional<SkColor4f> color_;
    bool turns_;
};

// The result for a picture that is known already, in pixels of the screen. What it is put on doesn't matter.
class PreparedFilter final : public SkImageFilter_Base {
public:
    PreparedFilter(sk_sp<SkImage> image, const SkBitmap &in, SkIPoint at, const Mapped &m, std::optional<SkColor4f> color, SkIRect area)
        : SkImageFilter_Base(nullptr, 0), image_(std::move(image)), in_(in), at_(at), m_(m), color_(color), area_(area),
          soft_(in, at, area.makeOffset(-m.offset.x(), -m.offset.y()), m.sx, m.sy, color ? 1 : 4) {}
    SkRect computeFastBounds(const SkRect &) const override { return SkRect::Make(area_); }
    // Straight into the canvas's pixels, without a layer and a picture in between. False if that isn't possible.
    bool draw(SkCanvas *c, SkIRect r) const {
        SkImageInfo info;
        size_t stride;
        SkIPoint corner;
        if (!c->isClipRect()) return false;
        const SkMatrix m = c->getLocalToDeviceAs3x3();
        auto *pixels = (uint8_t *)c->accessTopLayerPixels(&info, &stride, &corner);
        if (!pixels || info.colorType() != in_.colorType() || !m.isTranslate() || !SkScalarIsInt(m.getTranslateX()) || !SkScalarIsInt(m.getTranslateY())) return false;
        const SkIPoint o = {(int)m.getTranslateX(), (int)m.getTranslateY()};
        // `corner` is the layer's place on the canvas, and so is the clip.
        SkIRect clip = c->getDeviceClipBounds();
        if (!clip.intersect(SkIRect::MakeXYWH(corner.x(), corner.y(), info.width(), info.height()))) return true;
        if (!r.intersect(area_) || !r.intersect(clip.makeOffset(-o))) return true;
        Together rows(in_, at_, m_, soft_, color_, r);
        std::vector<uint32_t> row(r.width());
        for (int y = 0; y < r.height(); y++) {
            const auto [from, end] = rows.row(y, row.data(), false);
            blend_over((uint32_t *)(pixels + (size_t)(r.top() + y + o.y() - corner.y()) * stride) + (r.left() + o.x() - corner.x()) + from, row.data() + from, end - from);
        }
        return true;
    }

private:
    using Box = skif::LayerSpace<SkIRect>;
    Factory getFactory() const override { return nullptr; }  // never serialized
    const char *getTypeName() const override { return "SrPreparedFilter"; }
    MatrixCapability onGetCTMCapability() const override { return MatrixCapability::kComplex; }
    Box onGetInputLayerBounds(const skif::Mapping &, const Box &wanted, std::optional<Box>) const override {
        return Box(SkIRect::MakeXYWH(SkIRect(wanted).left(), SkIRect(wanted).top(), 1, 1));
    }
    // Layers have their own origin. It is drawn without a matrix, so what is left is that.
    static SkIPoint origin(const skif::Mapping &map) {
        const SkMatrix m = map.layerMatrix().asM33();
        return {(int)std::lround(m.getTranslateX()), (int)std::lround(m.getTranslateY())};
    }
    std::optional<Box> onGetOutputLayerBounds(const skif::Mapping &map, std::optional<Box>) const override { return Box(area_.makeOffset(origin(map))); }
    skif::FilterResult onFilterImage(const skif::Context &ctx) const override {
        const SkIPoint o = origin(ctx.mapping());
        SkIRect r = SkIRect(ctx.desiredOutput()).makeOffset(-o);
        SkBitmap out;
        if (!r.intersect(area_) || !put_together(in_, at_, m_, soft_, color_, r, &out)) return {};
        return skif::FilterResult(SkSpecialImages::MakeFromRaster(SkIRect::MakeSize(out.dimensions()), out, {}), Box(r.makeOffset(o)).topLeft());
    }
    sk_sp<SkImage> image_;  // holds the pixels
    SkBitmap in_;
    SkIPoint at_;
    Mapped m_;
    std::optional<SkColor4f> color_;
    SkIRect area_;
    Blurred soft_;
};

SR_CLONES void add_weighted(float *__restrict to, const float *__restrict from, const float *__restrict weight, int n) {
    for (int i = 0; i < n; i++) to[i] += weight[i] * from[i];
}
// A blur as wide as the alpha of a mask says, for each pixel (CAFilter's variableBlur). A few blurs are worked out, each twice as
// wide as the one before, and each pixel is a mix of the two next to its own width.
class VariableFilter final : public SkImageFilter_Base {
public:
    // The mask is stretched over `bounds`, and without one the blur is the same everywhere; around them, its edges go on. `behind`: blurs a backdrop, which has a mirror at its edges.
    VariableFilter(float sigma, sk_sp<SkImage> mask, const SkRect &bounds, bool behind, sk_sp<SkImageFilter> input)
        : SkImageFilter_Base(&input, 1), sigma_(sigma), mask_(std::move(mask)), bounds_(bounds), behind_(behind) {}
    SkRect computeFastBounds(const SkRect &r) const override {
        const SkRect content = this->getInput(0) ? this->getInput(0)->computeFastBounds(r) : r;
        return behind_ ? content : content.makeOutset(3 * sigma_, 3 * sigma_);
    }

private:
    using Box = skif::LayerSpace<SkIRect>;
    Factory getFactory() const override { return nullptr; }  // never serialized
    const char *getTypeName() const override { return "SrVariableFilter"; }
    MatrixCapability onGetCTMCapability() const override { return MatrixCapability::kScaleTranslate; }
    Mapped mapped(const skif::Mapping &map) const { return Mapped(map.layerMatrix().asM33(), {sigma_, sigma_}, {0, 0}); }
    Box around(const skif::Mapping &map, const Box &b) const {
        if (behind_) return b;
        const Mapped m = mapped(map);
        return Box(SkIRect(b).makeOutset(m.rx, m.ry));
    }
    Box onGetInputLayerBounds(const skif::Mapping &map, const Box &wanted, std::optional<Box> content) const override {
        return this->getChildInputLayerBounds(0, map, around(map, wanted), content);
    }
    std::optional<Box> onGetOutputLayerBounds(const skif::Mapping &map, std::optional<Box> content) const override {
        auto child = this->getChildOutputLayerBounds(0, map, content);
        return child ? std::optional(around(map, *child)) : std::nullopt;
    }
    skif::FilterResult onFilterImage(const skif::Context &ctx) const override {
        const Mapped m = mapped(ctx.mapping());
        SkIRect r(ctx.desiredOutput());
        const skif::Context wider = ctx.withNewDesiredOutput(around(ctx.mapping(), ctx.desiredOutput()));
        auto [image, place] = this->getChildOutput(0, wider).imageAndOffset(wider);
        SkBitmap in;
        if (!image || !SkSpecialImages::AsBitmap(image.get(), &in)) return {};
        if (in.colorType() != kRGBA_8888_SkColorType && in.colorType() != kBGRA_8888_SkColorType) {
            SkBitmap copy;
            if (!copy.tryAllocPixels(in.info().makeColorType(kRGBA_8888_SkColorType)) || !in.readPixels(copy.pixmap())) return {};
            in = copy;
        }
        const SkIPoint at(place);
        const SkIRect source = SkIRect::MakeXYWH(at.x(), at.y(), in.width(), in.height());
        if (!r.intersect(behind_ ? source : m.spread(source, false))) return {};
        const int w = r.width(), h = r.height();
        if (!mask_) {
            SkBitmap even;
            const Blurred soft(in, at, r, m.sx, m.sy, 4, behind_);
            if (soft.empty() || !even.tryAllocPixels(SkImageInfo::Make(r.size(), in.colorType(), kPremul_SkAlphaType, SkColorSpace::MakeSRGB()))) return {};
            in_parallel((h + 31) / 32, [&](int piece) {
                std::vector<float> values((size_t)w * 4), between, t;
                std::vector<int> columns;
                soft.place(r.left(), w, columns, t);
                for (int y = piece * 32; y < std::min(h, piece * 32 + 32); y++) {
                    soft.row(r.top() + y, 0, w, columns, t, between, values.data());
                    write_blurred(even.getAddr32(0, y), values.data(), w);
                }
            });
            even.setImmutable();
            return skif::FilterResult(SkSpecialImages::MakeFromRaster(SkIRect::MakeSize(even.dimensions()), even, {}), Box(r).topLeft());
        }

        // How wide, for each pixel
        SkBitmap widths, out;
        if (!widths.tryAllocPixels(SkImageInfo::MakeA8(w, h)) ||
            !out.tryAllocPixels(SkImageInfo::Make(r.size(), in.colorType(), kPremul_SkAlphaType, SkColorSpace::MakeSRGB()))) return {};
        widths.eraseColor(SK_ColorTRANSPARENT);
        {
            SkCanvas c(widths);
            c.translate(-(float)r.left(), -(float)r.top());
            c.concat(ctx.mapping().layerMatrix());
            const SkMatrix place = SkMatrix::RectToRect(SkRect::Make(mask_->bounds()), bounds_);
            SkPaint paint;
            paint.setShader(mask_->makeShader(SkTileMode::kClamp, SkTileMode::kClamp, SkSamplingOptions(SkFilterMode::kLinear, SkMipmapMode::kLinear), &place));
            paint.setBlendMode(SkBlendMode::kSrc);
            c.drawPaint(paint);
        }
        std::vector<std::pair<uint8_t, uint8_t>> range(h);
        in_parallel((h + 31) / 32, [&](int part) {
            for (int y = part * 32; y < std::min(h, part * 32 + 32); y++) {
                const uint8_t *a = widths.getAddr8(0, y);
                const auto [low, high] = std::minmax_element(a, a + w);
                range[y] = {*low, *high};
            }
        });
        // Sharp, and then ever wider: each level's part of the full width, and its weight for each value of the mask
        std::vector<float> part = {1};
        while (std::max(m.sx, m.sy) * part.back() > 1.4f) part.push_back(part.back() / 2);
        part.push_back(0);
        std::reverse(part.begin(), part.end());
        const int levels = (int)part.size();
        std::vector<std::array<float, 256>> weight(levels);
        for (int v = 0; v < 256; v++) {
            const float s = v / 255.f;
            for (auto &x : weight) x[v] = 0;
            int i = 1;
            while (i < levels - 1 && s > part[i]) i++;
            const float low = part[i - 1] * part[i - 1], t = std::min(1.f, (s * s - low) / (part[i] * part[i] - low));
            weight[i][v] = t, weight[i - 1][v] = 1 - t;
        }
        auto needs = [&](int i, int y) {  // the rows where some pixel can use a level
            return (i == 0 || range[y].second > part[i - 1] * 255) && (i == levels - 1 || range[y].first < part[i + 1] * 255);
        };
        std::vector<std::unique_ptr<Blurred>> soft(levels);
        for (int i = 1; i < levels; i++) {
            int top = 0, bottom = h;
            while (top < bottom && !needs(i, top)) top++;
            while (bottom > top && !needs(i, bottom - 1)) bottom--;
            if (top < bottom) soft[i] = std::make_unique<Blurred>(in, at, SkIRect::MakeLTRB(r.left(), r.top() + top, r.right(), r.top() + bottom), m.sx * part[i], m.sy * part[i], 4, behind_);
        }
        std::vector<std::vector<int>> columns(levels);
        std::vector<std::vector<float>> t(levels);
        for (int i = 1; i < levels; i++) if (soft[i]) soft[i]->place(r.left(), w, columns[i], t[i]);
        in_parallel((h + 31) / 32, [&](int piece) {
            std::vector<float> sum((size_t)w * 4), values((size_t)w * 4), share(w), between;
            for (int y = piece * 32; y < std::min(h, piece * 32 + 32); y++) {
                std::fill(sum.begin(), sum.end(), 0.f);
                const uint8_t *mask = widths.getAddr8(0, y);
                const int line = r.top() + y;
                for (int i = 0; i < levels; i++) {
                    if (!needs(i, y) || (i && (!soft[i] || soft[i]->empty()))) continue;
                    if (i) {
                        soft[i]->row(line, 0, w, columns[i], t[i], between, values.data());
                    } else {
                        std::fill(values.begin(), values.end(), 0.f);
                        const int left = std::max(r.left(), source.left()), right = std::min(r.right(), source.right());
                        if (line < source.top() || line >= source.bottom() || left >= right) continue;
                        for (int k = 0; k < 4; k++) add_channel(&values[(size_t)k * w + left - r.left()], in.getAddr32(left - source.left(), line - source.top()), 8 * k, right - left);
                    }
                    if (range[y].first == range[y].second) std::fill(share.begin(), share.end(), weight[i][mask[0]]);
                    else for (int x = 0; x < w; x++) share[x] = weight[i][mask[x]];
                    for (int k = 0; k < 4; k++) add_weighted(&sum[(size_t)k * w], &values[(size_t)k * w], share.data(), w);
                }
                write_blurred(out.getAddr32(0, y), sum.data(), w);
            }
        });
        out.setImmutable();
        return skif::FilterResult(SkSpecialImages::MakeFromRaster(SkIRect::MakeSize(out.dimensions()), out, {}), Box(r).topLeft());
    }
    float sigma_;
    sk_sp<SkImage> mask_;
    SkRect bounds_;
    bool behind_;
};
}  // namespace

sk_sp<SkImageFilter> soft_prepared(const SkImageFilter *f, const SkMatrix &m, sk_sp<SkImage> image, SkIPoint at, SkIRect seen) {
    SkPixmap pixels;
    SkBitmap in;
    if (!is_soft(f) || !image->peekPixels(&pixels) || pixels.info().bytesPerPixel() != 4 || !in.installPixels(pixels)) return nullptr;
    auto *soft = static_cast<const SoftFilter *>(f);
    const Mapped mapped(m, soft->sigma_, soft->offset_);
    if (!seen.intersect(mapped.spread(SkIRect::MakeXYWH(at.x(), at.y(), in.width(), in.height()), soft->color_.has_value()))) seen.setEmpty();
    return sk_make_sp<PreparedFilter>(std::move(image), in, at, mapped, soft->color_, seen);
}
bool draw_prepared(SkCanvas *c, const SkImageFilter *f, SkIRect r) { return static_cast<const PreparedFilter *>(f)->draw(c, r); }
bool is_soft(const SkImageFilter *f) { return f && f->getTypeName() && !std::strcmp(f->getTypeName(), "SrSoftFilter") && !f->getInput(0); }
std::array<float, 9> soft_numbers(const SkImageFilter *f) {
    auto *s = static_cast<const SoftFilter *>(f);
    const SkColor4f c = s->color_.value_or(SkColors::kTransparent);
    return {s->sigma_.width(), s->sigma_.height(), s->offset_.x(), s->offset_.y(), c.fR, c.fG, c.fB, c.fA, s->color_ ? 1.f : 0.f};
}
bool casts_shadow(const SkImageFilter *f) { return is_soft(f) && static_cast<const SoftFilter *>(f)->color_; }
SkIRect soft_beyond(const SkImageFilter *f, const SkMatrix &m, SkIRect r) {
    auto *soft = static_cast<const SoftFilter *>(f);
    const Mapped to(m, soft->sigma_, soft->offset_);
    const SkIRect all = r;
    // Cells and the blending between them reach a little further than the blur.
    r = r.makeOffset(to.offset.x(), to.offset.y()).makeInset(to.rx + (int)to.sx + 2, to.ry + (int)to.sy + 2);
    if (r.isEmpty() || !r.intersect(all)) return SkIRect::MakeEmpty();
    return r;
}
sk_sp<SkImageFilter> soft_shadow(SkVector offset, float sigma, SkColor4f color, bool turns) {
    return sk_make_sp<SoftFilter>(SkSize{sigma, sigma}, offset, color, turns, nullptr);
}
sk_sp<SkImageFilter> soft_blur(float sigma, bool turns, sk_sp<SkImageFilter> input) {
    return sk_make_sp<SoftFilter>(SkSize{sigma, sigma}, SkVector{0, 0}, std::nullopt, turns, std::move(input));
}
sk_sp<SkImageFilter> variable_blur(float sigma, sk_sp<SkImage> mask, const SkRect &bounds, bool behind, sk_sp<SkImageFilter> input) {
    return sk_make_sp<VariableFilter>(sigma, std::move(mask), bounds, behind, std::move(input));
}
bool has_variable_blur(const SkImageFilter *f) {
    if (!f) return false;
    if (f->getTypeName() && !std::strcmp(f->getTypeName(), "SrVariableFilter")) return true;
    for (int i = 0; i < f->countInputs(); i++) if (has_variable_blur(f->getInput(i))) return true;
    return false;
}
