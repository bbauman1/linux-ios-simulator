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
#include <atomic>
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
// to[x] = the sum of weight[j] * rows[j][x]. With the sums held in registers, it takes a fraction of the time of adding row by row.
SR_CLONES void weigh(float *__restrict to, const float *const *__restrict rows, const float *__restrict weight, int count, int n) {
    typedef float F16 __attribute__((ext_vector_type(16), aligned(4)));
    int x = 0;
    for (; x + 64 <= n; x += 64) {
        F16 a = {}, b = {}, c = {}, d = {};
        for (int j = 0; j < count; j++) {
            const F16 *v = (const F16 *)(rows[j] + x);
            const float k = weight[j];
            a += v[0] * k, b += v[1] * k, c += v[2] * k, d += v[3] * k;
        }
        F16 *out = (F16 *)(to + x);
        out[0] = a, out[1] = b, out[2] = c, out[3] = d;
    }
    for (; x + 16 <= n; x += 16) {
        F16 a = {};
        for (int j = 0; j < count; j++) a += *(const F16 *)(rows[j] + x) * weight[j];
        *(F16 *)(to + x) = a;
    }
    for (; x < n; x++) {
        float a = 0;
        for (int j = 0; j < count; j++) a += rows[j][x] * weight[j];
        to[x] = a;
    }
}
// to[i] = the sum of N neighbors, times `by`
template <int N> __attribute__((always_inline)) inline void add_up_n(float *__restrict to, const float *__restrict from, float by, int n) {
    for (int i = 0; i < n; i++) {
        float sum = 0;
        for (int j = 0; j < N; j++) sum += from[i * N + j];
        to[i] = sum * by;
    }
}
// How many were done: all, or none for sizes without a loop of their own
SR_CLONES int add_up(float *__restrict to, const float *__restrict from, int size, float by, int n) {
#pragma clang fp reassociate(on)
    switch (size) {
        case 2: add_up_n<2>(to, from, by, n); return n;
        case 3: add_up_n<3>(to, from, by, n); return n;
        case 4: add_up_n<4>(to, from, by, n); return n;
        case 5: add_up_n<5>(to, from, by, n); return n;
        case 6: add_up_n<6>(to, from, by, n); return n;
        case 7: add_up_n<7>(to, from, by, n); return n;
        case 8: add_up_n<8>(to, from, by, n); return n;
        default: return 0;
    }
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
SR_CLONES void blend_screen(uint32_t *__restrict to, const uint32_t *__restrict top, int n) {  // both lights: s + d - s * d
    const uint8_t *s = (const uint8_t *)top;
    uint8_t *d = (uint8_t *)to;
    for (int i = 0; i < n * 4; i++) {
        const uint32_t v = (uint32_t)(255 - s[i]) * (255u - d[i]) + 128;
        d[i] = (uint8_t)(255 - ((v + (v >> 8)) >> 8));
    }
}
SR_CLONES void blend_plus(uint32_t *__restrict to, const uint32_t *__restrict top, int n) {
    const uint8_t *s = (const uint8_t *)top;
    uint8_t *d = (uint8_t *)to;
    for (int i = 0; i < n * 4; i++) { const int v = s[i] + d[i]; d[i] = (uint8_t)(v < 255 ? v : 255); }
}
SR_CLONES void fade(uint32_t *__restrict to, uint32_t alpha, int n) {
    uint8_t *d = (uint8_t *)to;
    for (int i = 0; i < n * 4; i++) { const uint32_t v = d[i] * alpha + 128; d[i] = (uint8_t)((v + (v >> 8)) >> 8); }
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

SR_CLONES bool any_set(const uint32_t *p, int n) {
    uint32_t all = 0;
    for (int x = 0; x < n; x++) all |= p[x];
    return all;
}
// Bits that any pixel has set, and bits in which any of its colors differs from its alpha
SR_CLONES void look_at_colors(const uint32_t *__restrict p, int n, uint32_t *set, uint32_t *differ) {
    uint32_t all = 0, other = 0;
    for (int x = 0; x < n; x++) all |= p[x], other |= p[x] ^ (p[x] >> 24) * 0x010101;
    *set |= all, *differ |= other;
}

// One direction: how far cells reach, and the Gaussian that is left to do on them.
struct Axis {
    int cell;
    std::vector<float> g;
    // Pairs of pixels already do for 4 pixels: at most a level off next to the sharpest edge.
    explicit Axis(float sigma) : cell(std::clamp((int)(sigma / 3), sigma < 4 ? 1 : 2, 64)), g{1} {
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
    // `once`: for one frame. A large picture with a small blur is then blurred a band at a time, when its rows are asked for:
    // the numbers for a whole screen are more than any cache holds.
    Blurred(const SkBitmap &in, SkIPoint at, const SkIRect &area, float sx, float sy, int channels, bool once = false) : n_(channels), x_(sx), y_(sy) {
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
        // Black and white, such as most text, need only the alpha.
        if (n_ == 4) {
            uint32_t set = 0, differ = 0;
            std::atomic<uint32_t> all_set{0}, all_differ{0};
            const auto look = [&](int part) {
                uint32_t s = 0, d = 0;
                for (int y = part * 64; y < std::min(in.height(), part * 64 + 64); y++) look_at_colors(in.getAddr32(0, y), in.width(), &s, &d);
                all_set |= s, all_differ |= d;
            };
            const int parts = (in.height() + 63) / 64;
            if ((int64_t)in.width() * in.height() > 250000) in_parallel(parts, look);
            else for (int i = 0; i < parts; i++) look(i);
            set = all_set, differ = all_differ;
            for (int k = 0; k < 3; k++) kinds_[k] = !(set >> 8 * k & 255) ? kClear : !(differ >> 8 * k & 255) ? kAlpha : kOwn;
        }
        // Averages, with enough around them for the blur.
        const int rx = x_.reach(), ry = y_.reach(), pw = w_ + 2 * rx, ph = h_ + 2 * ry;
        const int px = left_ - rx * x_.cell, py = top_ - ry * y_.cell;
        static thread_local Memory kept;
        Memory rows = std::move(kept);
        // Large pictures by several cores, a few rows of cells at a time
        constexpr int kRows = 8;
        const bool large = (int64_t)source.width() * source.height() > 250000;
        auto each = [&](int count, const std::function<void(int)> &work) { if (large) in_parallel(count, work); else for (int i = 0; i < count; i++) work(i); };
        // Rings, glowing frames and the like are mostly clear. So blocks of cells without anything in them are only marked, here and
        // in the result, and what is in their memory is never read.
        const int blocks = in_blocks_ = (pw + kBlock - 1) / kBlock;
        std::vector<uint8_t> &full = in_full_;
        full.assign((size_t)ph * blocks, 0);
        if (once && x_.cell == 1 && y_.cell == 1 && large) {
            static std::atomic<uint64_t> last{0};
            id_ = ++last, in_ = in, source_ = source;
        } else rows.fit((size_t)ph * pw * n_);
        each((ph + kRows - 1) / kRows, [&](int part) {
          std::vector<float> sums(source.width());
          for (int cy = part * kRows; cy < std::min(ph, (part + 1) * kRows); cy++) {
            const int y0 = std::max(py + cy * y_.cell, source.top()), y1 = std::min(py + (cy + 1) * y_.cell, source.bottom());
            uint8_t *has = &full[(size_t)cy * blocks];
            // Where a block begins, in pixels of the picture
            auto start = [&](int block) { return std::clamp(px + std::min(block * kBlock, pw) * x_.cell, source.left(), source.right()) - source.left(); };
            for (int b = 0; b < blocks; b++) {
                const int from = start(b), end = start(b + 1);
                for (int y = y0; y < y1 && !has[b]; y++) has[b] = any_set(in.getAddr32(0, y - source.top()) + from, end - from);
            }
            for (int b = 0; b < blocks && !id_; b++) {
                if (!has[b]) continue;
                const int first = b;
                while (b < blocks && has[b]) b++;
                const int c0 = first * kBlock, c1 = std::min(b * kBlock, pw), from = start(first), end = start(b);
                for (int k = 0; k < n_; k++) {
                    if (kinds_[k] != kOwn) continue;
                    float *to = &rows.at[((size_t)k * ph + cy) * pw];
                    std::fill(to + c0, to + c1, 0.f);
                    std::fill(sums.begin() + from, sums.begin() + end, 0.f);
                    for (int y = y0; y < y1; y++) add_channel(sums.data() + from, in.getAddr32(0, y - source.top()) + from, n_ == 1 ? 24 : 8 * k, end - from);
                    if (x_.cell == 1) {
                        add_scaled(to + from + source.left() - px, &sums[from], 1 / (float)y_.cell, end - from);
                    } else for (int cx = std::max(c0, (source.left() - px) / x_.cell); cx < c1; cx++) {
                        // Those that lie inside the picture, many at once
                        if (const int whole = std::min(c1, (source.right() - px) / x_.cell) - cx; whole > 0 && px + cx * x_.cell >= source.left()) {
                            if (const int done = add_up(to + cx, &sums[px + cx * x_.cell - source.left()], x_.cell, 1 / (float)(x_.cell * y_.cell), whole)) { cx += done - 1; continue; }
                        }
                        const int x0 = std::max(px + cx * x_.cell, source.left()), x1 = std::min(px + (cx + 1) * x_.cell, source.right());
                        if (x0 >= source.right()) break;
                        float sum = 0;
                        for (int x = x0; x < x1; x++) sum += sums[x - source.left()];
                        to[cx] = sum / (float)(x_.cell * y_.cell);
                    }
                }
            }
          }
        });
        // Along the columns, then along the rows.
        blocks_ = (w_ + kBlock - 1) / kBlock;
        full_.assign((size_t)h_ * blocks_, 0);
        if (!id_) {
            if (spare().room / 4 < (size_t)h_ * w_ * n_) small_ = std::move(spare());  // a small one doesn't hold on to much more than it needs
            small_.fit((size_t)h_ * w_ * n_);
        }
        each((h_ + kRows - 1) / kRows, [&](int part) {
          Weights by(*this);
          for (int cy = part * kRows; cy < std::min(h_, (part + 1) * kRows); cy++) {
            mark(cy, by);
            if (!id_) blur_row(cy, by, [&](int k, int row) { return &rows.at[((size_t)k * ph + row) * pw]; }, [&](int k) { return &small_.at[((size_t)k * h_ + cy) * w_]; });
          }
        });
        if (rows.room < 8000000) kept = std::move(rows);
    }
    ~Blurred() { if (small_.room > spare().room && small_.room < 8000000) spare() = std::move(small_); }
    Blurred(const Blurred &) = delete;
    Blurred &operator=(const Blurred &) = delete;
    bool empty() const { return !id_ && !small_.at; }
    int cells_at(int y) const {
        int cy;
        float ty;
        spot(y, top_, y_.cell, h_, cy, ty);
        return cy;
    }
    // The columns of row y outside of which all pixels round to clear ones
    std::pair<int, int> seen(int y) const {
        int cy, first = w_, last = -1;
        float ty;
        spot(y, top_, y_.cell, h_, cy, ty);
        const float *a = cells(n_ - 1, cy);  // the alpha
        const uint8_t *has = &full_[(size_t)cy * blocks_];
        for (int i = 0; i < 2; i++, a += w_, has += blocks_) {
            for (int b = 0; b < blocks_ && b * kBlock < first; b++)
                for (int x = b * kBlock, end = std::min(x + kBlock, first); has[b] && x < end; x++) if (a[x] >= 0.49f) { first = x; break; }
            for (int b = blocks_ - 1; b >= 0 && (b + 1) * kBlock > last + 1; b--)
                for (int x = std::min((b + 1) * kBlock, w_) - 1, end = std::max(b * kBlock, last + 1); has[b] && x >= end; x--) if (a[x] >= 0.49f) { last = x; break; }
        }
        // A cell reaches to the middle of the next one. The first and the last go on to the edges of what was asked for.
        if (first > last) return {0, 0};
        return {first == 0 ? INT_MIN : left_ + (first - 1) * x_.cell, last == w_ - 1 ? INT_MAX : left_ + (last + 2) * x_.cell};
    }
    // The widest clear stretch of row y between columns that aren't clear
    std::pair<int, int> gap(int y) const {
        int cy, first = 0, last = 0, from = -1;
        float ty;
        spot(y, top_, y_.cell, h_, cy, ty);
        const uint8_t *has = &full_[(size_t)cy * blocks_];
        for (int b = 0; b < blocks_; b++) {
            if (!has[b] && !has[blocks_ + b]) continue;
            if (from >= 0 && b - from > last - first) first = from, last = b;
            from = b + 1;
        }
        if (first == last) return {0, 0};
        return {left_ + (first * kBlock + 1) * x_.cell, left_ + (last * kBlock - 1) * x_.cell};
    }
    // Where columns fall between cells
    void place(int left, int n, std::vector<int> &at, std::vector<float> &t) const {
        at.resize(n), t.resize(n);
        for (int x = 0; x < n; x++) spot(left + x, left_, x_.cell, w_, at[x], t[x]);
    }
    // The columns of row y between which all pixels are the same, if there are many. Only `in` counts.
    std::pair<int, int> even(int y, std::pair<int, int> in) const {
        const auto cell = [&](int x) { return std::clamp((std::clamp(x, left_, left_ + w_ * x_.cell) - left_) / x_.cell, 0, w_); };
        if (x_.cell == 1 && y_.cell == 1) return {0, 0};  // its pixels are only copied, which is faster than looking at them
        const int begin = cell(in.first), end = cell(in.second);
        int cy, first = 0, last = 0;
        float ty;
        spot(y, top_, y_.cell, h_, cy, ty);
        for (int b = begin / kBlock; b * kBlock < end; b++) if (!full_[(size_t)cy * blocks_ + b] || !full_[(size_t)(cy + 1) * blocks_ + b]) return {0, 0};
        const float *a = &small_.at[(size_t)cy * w_];
        // Two places in such a stretch are the same, too. Most rows of small things have none.
        const int step = std::max(1, 64 / x_.cell / 2);
        bool any = false;
        for (int x = begin; x + step < end && !any; x += step) {
            any = true;
            for (int k = 0; k < n_ && any; k++) any = kinds_[k] != kOwn || std::fabs(a[(size_t)k * h_ * w_ + x] - a[(size_t)k * h_ * w_ + x + step]) < 0.008f;
        }
        if (!any) return {0, 0};
        for (int from = begin; from < end;) {
            int x = from + 1;
            for (; x < end; x++) {
                bool same = true;
                for (int k = 0; k < n_ && same; k++) {
                    if (kinds_[k] != kOwn) continue;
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
        if (n <= 0) return;
        const int begin = at[first], end = std::min(at[first + n - 1] + 2, w_);
        const uint8_t *has = &full_[(size_t)cy * blocks_];
        const bool pixels = x_.cell == 1 && y_.cell == 1 && begin + n <= w_;  // cells are pixels
        if (pixels) ty = ty > 0.5f;
        for (int k = n_ - 1; k >= 0; k--) {
            if (kinds_[k] == kClear) { std::fill_n(out + k * n, n, 0.f); continue; }
            if (kinds_[k] == kAlpha) { std::copy_n(out + 3 * n, n, out + k * n); continue; }
            const float *a = cells(k, cy);
            float *to = pixels ? out + k * n - begin : between.data();
            for (int x = begin, next; x < (pixels ? begin + n : end); x = next) {
                next = std::min((x / kBlock + 1) * kBlock, pixels ? begin + n : end);
                const bool upper = has[x / kBlock] && ty < 1, lower = has[blocks_ + x / kBlock] && ty > 0;
                if (upper && ty == 0) { std::copy(a + x, a + next, to + x); continue; }
                if (lower && ty == 1) { std::copy(a + w_ + x, a + w_ + next, to + x); continue; }
                std::fill(to + x, to + next, 0.f);
                if (upper) add_scaled(to + x, a + x, 1 - ty, next - x);
                if (lower) add_scaled(to + x, a + w_ + x, ty, next - x);
            }
            if (pixels) continue;
            widen_row(out + k * n, n, between.data(), at.data() + first, t.data() + first);
        }
    }

private:
    // New memory is slow, and more so if it is cleared.
    struct Memory {
        std::unique_ptr<float[]> at;
        size_t room = 0;
        Memory() = default;
        Memory(Memory &&o) : at(std::move(o.at)), room(std::exchange(o.room, 0)) {}
        Memory &operator=(Memory &&o) { at = std::move(o.at), room = std::exchange(o.room, 0); return *this; }
        void fit(size_t n) { if (room < n) at.reset(), at.reset(new float[n]), room = n; }
    };
    static Memory &spare() { static thread_local Memory m; return m; }
    struct Weights {
        std::vector<float> line, across, along;
        std::vector<uint8_t> used;  // which blocks of the rows around a row have anything in them
        std::vector<const float *> from;
        explicit Weights(const Blurred &b) : line(b.w_ + 2 * b.x_.reach()), across(2 * b.x_.reach() + 1), along(2 * b.y_.reach() + 1), used(b.in_blocks_), from(std::max(across.size(), along.size())) {
            const int rx = b.x_.reach(), ry = b.y_.reach();
            for (int j = -rx; j <= rx; j++) across[rx + j] = b.x_.g[std::abs(j)];
            for (int j = -ry; j <= ry; j++) along[ry + j] = b.y_.g[std::abs(j)];
        }
    };
    void look_around(int cy, Weights &by) const {
        for (int b = 0; b < in_blocks_; b++) {
            by.used[b] = 0;
            for (int j = 0; j <= 2 * y_.reach(); j++) by.used[b] |= in_full_[(size_t)(cy + j) * in_blocks_ + b];
        }
    }
    void mark(int cy, Weights &by) {
        look_around(cy, by);
        uint8_t *has = &full_[(size_t)cy * blocks_];
        for (int b = 0; b < blocks_; b++) {
            const int end = std::min((b + 1) * kBlock, w_) - 1 + 2 * x_.reach();
            for (int i = b; i <= end / kBlock; i++) has[b] |= by.used[i];
        }
    }
    // One row of cells, from the rows of averages that `rows` finds. `by` comes from look_around for the same row.
    template <class Rows, class To> void blur_row(int cy, Weights &by, const Rows &rows, const To &to) const {
        static constexpr float kNone[kBlock] = {};
        const int rx = x_.reach(), ry = y_.reach(), pw = w_ + 2 * rx;
        const uint8_t *has = &full_[(size_t)cy * blocks_];
        for (int k = 0; k < n_; k++) {
            if (kinds_[k] != kOwn) continue;
            for (int b = 0; b < in_blocks_; b++) {
                const int x = b * kBlock, n = std::min(kBlock, pw - x);
                if (!by.used[b]) { std::fill_n(&by.line[x], n, 0.f); continue; }
                for (int j = 0; j <= 2 * ry; j++) by.from[j] = in_full_[(size_t)(cy + j) * in_blocks_ + b] ? rows(k, cy + j) + x : kNone;
                weigh(&by.line[x], by.from.data(), by.along.data(), 2 * ry + 1, n);
            }
            for (int b = 0; b < blocks_; b++) {
                if (!has[b]) continue;
                const int x = b * kBlock;
                for (int j = 0; j <= 2 * rx; j++) by.from[j] = &by.line[x + j];
                weigh(to(k) + x, by.from.data(), by.across.data(), 2 * rx + 1, std::min(kBlock, w_ - x));
            }
        }
    }
    // Row cy of a channel. The next row follows it.
    const float *cells(int k, int cy) const {
        if (!id_) return &small_.at[((size_t)k * h_ + cy) * w_];
        return band(cy / kBand) + ((size_t)k * (kBand + 1) + cy % kBand) * w_;
    }
    const float *band(int number) const {
        struct Last { uint64_t id = 0; int number = 0; Memory done, rows; };
        static thread_local Last last;
        if (last.id == id_ && last.number == number) return last.done.at.get();
        last.id = id_, last.number = number;
        const int rx = x_.reach(), ry = y_.reach(), pw = w_ + 2 * rx, h = kBand + 1, first = number * kBand, px = left_ - rx, high = h + 2 * ry;
        last.done.fit((size_t)n_ * h * w_), last.rows.fit((size_t)n_ * high * pw);
        for (int i = first; i < std::min(first + high, h_ + 2 * ry); i++) for (int b = 0; b < in_blocks_; b++) {
            if (!in_full_[(size_t)i * in_blocks_ + b]) continue;
            const int c0 = b * kBlock, c1 = std::min(c0 + kBlock, pw), from = std::max(px + c0, source_.left()), end = std::min(px + c1, source_.right());
            for (int k = 0; k < n_; k++) {
                if (kinds_[k] != kOwn) continue;
                float *to = &last.rows.at[((size_t)k * high + i - first) * pw];
                std::fill(to + c0, to + c1, 0.f);
                add_channel(to + from - px, in_.getAddr32(from - source_.left(), top_ - ry + i - source_.top()), n_ == 1 ? 24 : 8 * k, end - from);
            }
        }
        Weights by(*this);
        for (int cy = first; cy < std::min(first + h, h_); cy++) {
            look_around(cy, by);
            blur_row(cy, by, [&](int k, int row) { return &last.rows.at[((size_t)k * high + row - first) * pw]; }, [&](int k) { return &last.done.at[((size_t)k * h + cy - first) * w_]; });
        }
        return last.done.at.get();
    }
    static constexpr int kBand = 32;
    static void spot(int i, int start, int cell, int cells, int &at, float &t) {
        const float p = std::clamp((i - start + 0.5f) / cell - 0.5f, 0.f, cells - 1.001f);
        at = (int)p, t = p - at;
    }
    int n_, left_ = 0, top_ = 0, w_ = 0, h_ = 0;
    Axis x_, y_;
    static constexpr int kBlock = 64;
    int blocks_ = 0;
    std::vector<uint8_t> full_;  // whether a block of cells has anything in it. If not, `small_` has nothing to read there.
    Memory small_;
    std::vector<uint8_t> in_full_;  // the same for the averages before the blur, with a border around them
    int in_blocks_ = 0;
    uint64_t id_ = 0;  // not 0: worked out in bands, from `in_`
    SkBitmap in_;
    SkIRect source_ = SkIRect::MakeEmpty();
    enum Kind { kOwn, kClear, kAlpha } kinds_[4] = {};  // of a channel: `kAlpha` if it is the same as the alpha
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
// The first pixel between `a` and `b` that isn't clear, or `b`. Many at once, as these are most of the pixels around a turned card.
SR_CLONES int skip_clear(const uint32_t *p, int a, int b) {
    for (; a + 64 <= b; a += 64) {
        uint32_t any = 0;
        for (int i = 0; i < 64; i++) any |= p[a + i];
        if (any) break;
    }
    while (a < b && !p[a]) a++;
    return a;
}
// After the last one
SR_CLONES int skip_clear_end(const uint32_t *p, int a, int b) {
    for (; a + 64 <= b; b -= 64) {
        uint32_t any = 0;
        for (int i = 0; i < 64; i++) any |= p[b - 64 + i];
        if (any) break;
    }
    while (b > a && !p[b - 1]) b--;
    return b;
}
// The first solid one
SR_CLONES int skip_unsolid(const uint32_t *p, int n) {
    int a = 0;
    for (; a + 64 <= n; a += 64) {
        uint32_t any = 0;
        for (int i = 0; i < 64; i++) any |= ((p[a + i] >> 24) + 1) >> 8;
        if (any) break;
    }
    while (a < n && p[a] >> 24 != 255) a++;
    return a;
}
SR_CLONES bool all_solid(const uint32_t *p, int n) {
    uint32_t all = ~0u;
    for (int x = 0; x < n; x++) all &= p[x];
    return all >> 24 == 255;
}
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
            n = skip_clear_end(over, 0, n);
            const int clear = skip_clear(over, 0, n);
            over += clear, left += clear, n -= clear;
            a = skip_unsolid(over, n), b = n;
            while (b > a && over[b - 1] >> 24 != 255) b--;
            if (!all_solid(over + a, b - a)) a = b = 0;
        }
        // Where there is something
        int first = left, last = left + n;
        std::pair<int, int> shadow = {0, 0};
        if (!soft_.empty()) {
            // The same for all rows of a cell
            if (const int cells = soft_.cells_at(from_.top() + y); cells != cells_) cells_ = cells, seen_ = soft_.seen(from_.top() + y), even_ = soft_.even(from_.top() + y, seen_), hole_ = soft_.gap(from_.top() + y);
            auto [from, end] = seen_;
            shadow = {std::clamp(from, from_.left(), from_.right()) - from_.left(), std::clamp(end, from_.left(), from_.right()) - from_.left()};
        }
        if (shadow.first < shadow.second) first = n ? std::min(first, shadow.first) : shadow.first, last = n ? std::max(last, shadow.second) : shadow.second;
        gap = {0, 0};
        if (shadow.first < shadow.second) gap = {std::max(hole_.first - from_.left(), shadow.first), std::min(hole_.second - from_.left(), shadow.second)};
        if (gap.second - gap.first < 64) gap = {0, 0};
        const auto clear = gap;
        if (n && left < gap.second && left + n > gap.first) gap = {0, 0};
        if (whole) std::fill_n(to, w, 0u);
        else std::fill(to + first, to + last, 0u);
        std::pair<int, int> same = {0, 0};
        if (shadow.second - shadow.first > 200) {
            same = even_;
            same.first -= from_.left(), same.second -= from_.left();
        }
        auto write = [&](int x, int end) {
            if (x >= end) return;
            soft_.row(from_.top() + y, x, end - x, columns_, t_, between_, values_.data());
            if (shade_) write_shadow(to + x, values_.data(), color_.data(), end - x);
            else write_blurred(to + x, values_.data(), end - x);
        };
        auto piece = [&](int x, int end) {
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
        auto under = [&](int x, int end) {
            if (clear.first < clear.second) piece(x, std::min(end, clear.first)), piece(std::max(x, clear.second), end);
            else piece(x, end);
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
    // The part of the row before that is clear although it has something on both sides
    std::pair<int, int> gap;

private:
    const SkBitmap &in_;
    const Blurred &soft_;
    SkIRect r_, source_, from_;
    bool shade_;
    int left_, right_, cells_ = -1;
    std::pair<int, int> seen_, even_, hole_;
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
    PreparedFilter(sk_sp<SkImage> image, const SkBitmap &in, SkIPoint at, const Mapped &m, std::optional<SkColor4f> color, SkIRect area, bool once)
        : SkImageFilter_Base(nullptr, 0), image_(std::move(image)), in_(in), at_(at), m_(m), color_(color), area_(area),
          soft_(in, at, area.makeOffset(-m.offset.x(), -m.offset.y()), m.sx, m.sy, color ? 1 : 4, once) {}
    SkRect computeFastBounds(const SkRect &) const override { return SkRect::Make(area_); }
    // Straight into the canvas's pixels, without a layer and a picture in between. False if that isn't possible.
    bool draw(SkCanvas *c, SkIRect r, const SkPaint &paint) const {
        const auto mode = paint.asBlendMode();
        if (paint.getColorFilter() || (mode != SkBlendMode::kSrcOver && mode != SkBlendMode::kScreen && mode != SkBlendMode::kPlus)) return false;
        const uint32_t alpha = paint.getAlpha();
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
            if (from >= end) continue;
            auto *to = (uint32_t *)(pixels + (size_t)(r.top() + y + o.y() - corner.y()) * stride) + (r.left() + o.x() - corner.x());
            auto put = [&](int from, int end) {
                if (from >= end) return;
                if (alpha != 255) fade(row.data() + from, alpha, end - from);
                (mode == SkBlendMode::kScreen ? blend_screen : mode == SkBlendMode::kPlus ? blend_plus : blend_over)(to + from, row.data() + from, end - from);
            };
            if (rows.gap.first < rows.gap.second) put(from, rows.gap.first), put(rows.gap.second, end);
            else put(from, end);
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
SR_CLONES void add_bytes(uint32_t *__restrict to, const uint8_t *__restrict from, int n) { for (int i = 0; i < n; i++) to[i] += from[i]; }
// Four cells between each two, blended between their middles: 4 n cells of four values from n + 2, the first of them before the start.
SR_CLONES void widen_by_4(float *__restrict to, const float *__restrict from, int n) {
    for (int i = 0; i < n; i++, from += 4, to += 16)
        for (int k = 0; k < 4; k++) {
            const float a = from[k], b = from[k + 4], c = from[k + 8];
            to[k] = b + (a - b) * 0.375f, to[k + 4] = b + (a - b) * 0.125f, to[k + 8] = b + (c - b) * 0.125f, to[k + 12] = b + (c - b) * 0.375f;
        }
}
// The same for eight cells between each two.
SR_CLONES void widen_by_8(float *__restrict to, const float *__restrict from, int n) {
    for (int i = 0; i < n; i++, from += 4)
        for (int j = 0; j < 8; j++, to += 4) {
            const float t = (j + 0.5f) / 8 - 0.5f, u = t < 0 ? -t : t;
            const float *beside = t < 0 ? from : from + 8;
            for (int k = 0; k < 4; k++) to[k] = from[k + 4] + (beside[k] - from[k + 4]) * u;
        }
}
// The same for two cells between each two.
SR_CLONES void widen_by_2(float *__restrict to, const float *__restrict from, int n) {
    for (int i = 0; i < n; i++, from += 4, to += 8)
        for (int k = 0; k < 4; k++) to[k] = from[k + 4] * 0.75f + from[k] * 0.25f, to[k + 4] = from[k + 4] * 0.75f + from[k + 8] * 0.25f;
}
// Averages of 2 x 2 cells, in one go for two rows.
SR_CLONES void halve_cells(float *__restrict to, const float *__restrict a, const float *__restrict b, int n) {
    typedef float F16 __attribute__((ext_vector_type(16), aligned(4)));
    int i = 0;
    for (; i + 4 <= n; i += 4) {
        const F16 l = *(const F16 *)(a + i * 8) + *(const F16 *)(b + i * 8), r = *(const F16 *)(a + i * 8 + 16) + *(const F16 *)(b + i * 8 + 16);
        *(F16 *)(to + i * 4) = (__builtin_shufflevector(l, r, 0, 1, 2, 3, 8, 9, 10, 11, 16, 17, 18, 19, 24, 25, 26, 27) +
                                __builtin_shufflevector(l, r, 4, 5, 6, 7, 12, 13, 14, 15, 20, 21, 22, 23, 28, 29, 30, 31)) * 0.25f;
    }
    for (; i < n; i++) for (int k = 0; k < 4; k++) to[i * 4 + k] = (a[i * 8 + k] + a[i * 8 + 4 + k] + b[i * 8 + k] + b[i * 8 + 4 + k]) * 0.25f;
}
// Averages of 2 x 2 pixels, four values each. A missing row is clear.
SR_CLONES void halve(float *__restrict to, const uint8_t *a, const uint8_t *b, int n) {
    typedef uint8_t B32 __attribute__((ext_vector_type(32), aligned(1)));
    typedef float F16 __attribute__((ext_vector_type(16), aligned(4)));
    typedef uint8_t B16 __attribute__((ext_vector_type(16)));
    typedef uint16_t W16 __attribute__((ext_vector_type(16)));
    auto add = [](W16 &sum, const uint8_t *p) __attribute__((always_inline)) {
        const B32 v = *(const B32 *)p;
        const B16 l = __builtin_shufflevector(v, v, 0, 1, 2, 3, 8, 9, 10, 11, 16, 17, 18, 19, 24, 25, 26, 27);
        const B16 r = __builtin_shufflevector(v, v, 4, 5, 6, 7, 12, 13, 14, 15, 20, 21, 22, 23, 28, 29, 30, 31);
        sum += __builtin_convertvector(l, W16) + __builtin_convertvector(r, W16);
    };
    int i = 0;
    for (; i + 4 <= n; i += 4) {
        W16 sum = {};
        if (a) add(sum, a + i * 8);
        if (b) add(sum, b + i * 8);
        *(F16 *)(to + i * 4) = __builtin_convertvector(sum, F16) * 0.25f;
    }
    for (; i < n; i++) for (int k = 0; k < 4; k++) to[i * 4 + k] = ((a ? a[i * 8 + k] + a[i * 8 + 4 + k] : 0) + (b ? b[i * 8 + k] + b[i * 8 + 4 + k] : 0)) * 0.25f;
}
// Two rows of 2 x 2 cells blended to a row of pixels, which starts with the right half of the first cell. `sharp` is mixed in if there is one.
SR_CLONES void write_widened(uint32_t *__restrict to, const float *__restrict a, const float *__restrict b, float wa, float wb, const uint32_t *__restrict sharp, float ws, int n) {
    typedef float F16 __attribute__((ext_vector_type(16), aligned(4)));
    typedef int32_t I16 __attribute__((ext_vector_type(16)));
    typedef uint8_t B16 __attribute__((ext_vector_type(16), aligned(1)));
    for (int x = 0; x < n; x += 8) {  // 8 pixels from 5 cells; the rows have room for more
        const float *p = a + x * 2, *q = b + x * 2;
        const F16 now = *(const F16 *)p * wa + *(const F16 *)q * wb, next = *(const F16 *)(p + 4) * wa + *(const F16 *)(q + 4) * wb;
        const F16 left = now * 0.75f + next * 0.25f, right = now * 0.25f + next * 0.75f;
        F16 low = __builtin_shufflevector(left, right, 0, 1, 2, 3, 16, 17, 18, 19, 4, 5, 6, 7, 20, 21, 22, 23);
        F16 high = __builtin_shufflevector(left, right, 8, 9, 10, 11, 24, 25, 26, 27, 12, 13, 14, 15, 28, 29, 30, 31);
        if (sharp) low += __builtin_convertvector(*(const B16 *)(sharp + x), F16) * ws, high += __builtin_convertvector(*(const B16 *)(sharp + x + 4), F16) * ws;
        const F16 most = {255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255};
        low = low < most ? low : most, high = high < most ? high : most;
        const B16 one = __builtin_convertvector(__builtin_convertvector(low + 0.5f, I16), B16), two = __builtin_convertvector(__builtin_convertvector(high + 0.5f, I16), B16);
        *(B16 *)(to + x) = one, *(B16 *)(to + x + 4) = two;
    }
}
// A blur as wide as the alpha of a mask says, for each pixel (CAFilter's variableBlur). A few blurs are worked out, each twice as
// wide as the one before, and each pixel is a mix of the two next to its own width.
class VariableFilter final : public SkImageFilter_Base {
public:
    // The mask is stretched over `bounds`, and without one the blur is the same everywhere; around them, its edges go on. `behind`: blurs a backdrop, which has a mirror at its edges.
    VariableFilter(float sigma, sk_sp<SkImage> mask, const SkRect &bounds, bool behind, sk_sp<SkImageFilter> input)
        : SkImageFilter_Base(&input, 1), sigma_(sigma), mask_(std::move(mask)), bounds_(bounds), behind_(behind), reach_(3 * sigma) {}
    // The same blur and strength all along a row.
    explicit VariableFilter(SoftEdge edge)
        : SkImageFilter_Base(&none_, 1), sigma_(std::max(*std::max_element(edge.blurs.begin(), edge.blurs.end()), 0.01f)), bounds_(edge.area), behind_(false),
          reach_(std::max(3 * sigma_, edge.glows.empty() ? 0 : 2 * edge.glow)), edge_(std::move(edge)) {}
    const SkRect *edge_area() const { return edge_ ? &bounds_ : nullptr; }
    bool in_front() const { return !behind_ && !this->getInput(0); }
    // For a canvas's own pixels `in`, with their corner at `at`: the part `r`, to `out`, which may be the same memory.
    bool to(const SkBitmap &in, SkIPoint at, const SkMatrix &matrix, SkIRect r, SkBitmap *out) const {
        SkBitmap part;
        const SkIRect all = r;
        return in.extractSubset(&part, r.makeOffset(-at)) && work(part, r.topLeft(), matrix, &r, out) && r == all;
    }
    // The same for a picture that is there already, with its corner at `at`. Null if there is nothing to see.
    sk_sp<SkImage> applied(const SkImage *image, SkIPoint at, const SkMatrix &matrix, SkIRect r, SkIPoint *where) const {
        SkPixmap pixels;
        SkBitmap in, out;
        if (!image || !image->peekPixels(&pixels) || pixels.info().bytesPerPixel() != 4 || !in.installPixels(pixels)) return nullptr;
        if (!work(in, at, matrix, &r, &out)) return nullptr;
        *where = r.topLeft();
        return SkImages::RasterFromBitmap(out);
    }
    SkRect computeFastBounds(const SkRect &r) const override {
        const SkRect content = this->getInput(0) ? this->getInput(0)->computeFastBounds(r) : r;
        return behind_ ? content : content.makeOutset(reach_, reach_);
    }

private:
    using Box = skif::LayerSpace<SkIRect>;
    Factory getFactory() const override { return nullptr; }  // never serialized
    const char *getTypeName() const override { return "SrVariableFilter"; }
    MatrixCapability onGetCTMCapability() const override { return MatrixCapability::kScaleTranslate; }
    Mapped mapped(const skif::Mapping &map) const { return Mapped(map.layerMatrix().asM33(), {reach_ / 3, reach_ / 3}, {0, 0}); }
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
        SkBitmap out;
        if (!work(in, SkIPoint(place), ctx.mapping().layerMatrix().asM33(), &r, &out)) return {};
        return skif::FilterResult(SkSpecialImages::MakeFromRaster(SkIRect::MakeSize(out.dimensions()), out, {}), Box(r).topLeft());
    }
    // `r`: what is wanted, and then what there is.
    bool work(SkBitmap in, SkIPoint at, const SkMatrix &matrix, SkIRect *wanted, SkBitmap *result) const {
        const Mapped m(matrix, {sigma_, sigma_}, {0, 0});
        SkIRect &r = *wanted;
        SkIRect source = SkIRect::MakeXYWH(at.x(), at.y(), in.width(), in.height());
        if (edge_) return r.intersect(matrix.mapRect(bounds_).round()) && blur_rows(in, at, matrix, r, m, [&](float y) {  // at a height in pixels
            const float place = (y - matrix.getTranslateY()) / matrix.getScaleY();
            return edge_->at(edge_->towards_bottom ? place - bounds_.top() : bounds_.bottom() - place);
        }, result);
        if (!r.intersect(behind_ ? source : m.spread(source, false))) return false;
        if (behind_ && !mask_ && source == r && std::min(m.sx, m.sy) >= 24 && r.width() <= 1400 && r.height() <= 700) return blur_within(in, m.sx, m.sy, r, result);
        // The same everywhere: also one for whole rows, which needs no copy with a mirror around it.
        if (!mask_ && matrix.isScaleTranslate() && std::min(m.sx, m.sy) > 0 && std::max(m.sx, m.sy) <= 100)
            return blur_rows(in, at, matrix, r, m, [&](float) { return SoftEdge::Look{sigma_, 1, 0}; }, result);
        auto mirror = [&] {  // the mirror image, as far as a blur reaches with its cells
            if (!behind_) return true;
            const int rx = m.rx + 2 * Axis(m.sx).cell, ry = m.ry + 2 * Axis(m.sy).cell;
            static thread_local std::vector<uint32_t> kept;  // new memory is slow
            const size_t across = in.width() + 2 * rx, down = in.height() + 2 * ry;
            if (kept.size() < across * down) kept.resize(across * down);
            SkBitmap wider;
            if (!wider.installPixels(in.info().makeWH((int)across, (int)down), kept.data(), across * 4)) return false;
            mirrored(in, rx, ry, &wider);
            in = wider, at -= {rx, ry}, source.outset(rx, ry);
            return true;
        };
        const int w = r.width(), h = r.height();
        if (!mask_) {
            SkBitmap even;
            if (!mirror()) return false;
            const Blurred soft(in, at, r, m.sx, m.sy, 4);
            if (soft.empty() || !target(*result, in, r, &even)) return false;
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
            *result = even;
            return true;
        }

        // How wide, for each pixel
        SkBitmap widths, out;
        // A mask that is the same along each of its rows, as under a bar, needs only one column.
        const bool same = matrix.isScaleTranslate() && even_rows(*mask_);
        const int wide = same ? 1 : w;
        if (!widths.tryAllocPixels(SkImageInfo::MakeA8(wide, h)) ||
            !target(*result, in, r, &out)) return false;
        std::vector<std::pair<uint8_t, uint8_t>> range(h);
        {
            widths.eraseColor(SK_ColorTRANSPARENT);
            SkCanvas c(widths);
            c.translate(-(float)r.left(), -(float)r.top());
            c.concat(matrix);
            const SkMatrix place = SkMatrix::RectToRect(SkRect::Make(mask_->bounds()), bounds_);
            SkPaint paint;
            paint.setShader(mask_->makeShader(SkTileMode::kClamp, SkTileMode::kClamp, SkSamplingOptions(SkFilterMode::kLinear, SkMipmapMode::kLinear), &place));
            paint.setBlendMode(SkBlendMode::kSrc);
            c.drawPaint(paint);
            in_parallel((h + 31) / 32, [&](int part) {
                for (int y = part * 32; y < std::min(h, part * 32 + 32); y++) {
                    const uint8_t *a = widths.getAddr8(0, y);
                    const auto [low, high] = std::minmax_element(a, a + wide);
                    range[y] = {*low, *high};
                }
            });
        }
        // The same along each row, as under a bar: one blur is enough. Stretching a mask can round a few of its pixels differently.
        if (matrix.getScaleY() && (same || std::all_of(range.begin(), range.end(), [](auto &p) { return p.second - p.first <= 1; }))) {
            auto look = [&](float y) {
                const float at = std::clamp(y - 0.5f - r.top(), 0.f, h - 1.f);
                const int i = (int)at, next = std::min(i + 1, h - 1);
                return SoftEdge::Look{sigma_ / 255 * (range[i].first + (at - i) * (range[next].first - range[i].first)), 1, 0};
            };
            return blur_rows(in, at, matrix, r, m, look, result);
        }
        if (!mirror()) return false;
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
            if (top < bottom) soft[i] = std::make_unique<Blurred>(in, at, SkIRect::MakeLTRB(r.left(), r.top() + top, r.right(), r.top() + bottom), m.sx * part[i], m.sy * part[i], 4);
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
        *result = out;
        return true;
    }
    // A picture with its mirror image around it
    static void mirrored(const SkBitmap &in, int rx, int ry, SkBitmap *out) {
        const int w = in.width(), h = in.height();
        auto fold = [](int i, int n) { i %= 2 * n; if (i < 0) i += 2 * n; return i < n ? i : 2 * n - 1 - i; };
        in_parallel((out->height() + 31) / 32, [&](int part) {
            for (int y = part * 32; y < std::min(out->height(), part * 32 + 32); y++) {
                const uint32_t *from = in.getAddr32(0, fold(y - ry, h));
                uint32_t *to = out->getAddr32(0, y);
                std::copy_n(from, w, to + rx);
                for (int x = 0; x < rx; x++) to[x] = from[fold(x - rx, w)], to[rx + w + x] = from[fold(w + x, w)];
            }
        });
    }
    // A wide blur of a small area with a mirror at its edges: the mirror images are only in the weights, so that no pixels are needed for them.
    static bool blur_within(const SkBitmap &in, float sx, float sy, const SkIRect &r, SkBitmap *result) {
        SkBitmap out;
        if (!target(*result, in, r, &out)) return false;
        struct Side {
            int size, n;  // in pixels, and in cells of about 8
            std::vector<float> weights;  // n for each cell
            std::vector<int> at;
            std::vector<float> t;
            Side(int size, float sigma) : size(size), n(std::max(1, (size + 4) / 8)), weights((size_t)n * n), at(size), t(size) {
                const float cell = (float)size / n, s = std::sqrt(sigma * sigma - (cell * cell - 1) / 4) / cell;
                const int reach = (int)std::ceil(3 * s);
                for (int i = 0; i < n; i++) {
                    float *w = &weights[(size_t)i * n], total = 0;
                    for (int k = -reach; k <= reach; k++) {
                        int j = (i + k) % (2 * n);
                        if (j < 0) j += 2 * n;
                        const float g = std::exp(-0.5f * k * k / (s * s));
                        w[j < n ? j : 2 * n - 1 - j] += g, total += g;
                    }
                    for (int j = 0; j < n; j++) w[j] /= total;
                }
                for (int x = 0; x < size; x++) {
                    const float p = std::clamp((x + 0.5f) / cell - 0.5f, 0.f, n - 1.f);
                    at[x] = std::min((int)p, std::max(0, n - 2)), t[x] = p - at[x];
                }
            }
            int start(int i) const { return (int)((int64_t)i * size / n); }
        };
        const int w = in.width(), h = in.height();
        const Side across(w, sx), down(h, sy);
        const int n = across.n, rows = down.n;
        std::vector<float> cells((size_t)rows * n * 4), soft((size_t)rows * n * 4);
        in_parallel(rows, [&](int j) {
            const int y0 = down.start(j), y1 = down.start(j + 1);
            std::vector<uint32_t> line((size_t)w * 4);
            for (int y = y0; y < y1; y++) add_bytes(line.data(), (const uint8_t *)in.getAddr32(0, y), w * 4);
            std::vector<float> even((size_t)n * 4);
            for (int i = 0; i < n; i++) {
                const int x0 = across.start(i), x1 = across.start(i + 1);
                uint32_t sum[4] = {};
                for (int x = x0; x < x1; x++) for (int k = 0; k < 4; k++) sum[k] += line[(size_t)x * 4 + k];
                for (int k = 0; k < 4; k++) even[(size_t)i * 4 + k] = (float)sum[k] / (float)((x1 - x0) * (y1 - y0));
            }
            for (int i = 0; i < n; i++) for (int a = 0; a < n; a++) {
                const float g = across.weights[(size_t)i * n + a];
                for (int k = 0; k < 4; k++) cells[((size_t)j * n + i) * 4 + k] += g * even[(size_t)a * 4 + k];
            }
        });
        for (int j = 0; j < rows; j++) for (int a = 0; a < rows; a++) add_scaled(&soft[(size_t)j * n * 4], &cells[(size_t)a * n * 4], down.weights[(size_t)j * rows + a], n * 4);
        in_parallel((h + 31) / 32, [&](int part) {
            std::vector<float> line((size_t)(n + 1) * 4), values((size_t)w * 4);
            for (int y = part * 32; y < std::min(h, part * 32 + 32); y++) {
                const float *a = &soft[(size_t)down.at[y] * n * 4], *b = &soft[(size_t)std::min(down.at[y] + 1, rows - 1) * n * 4];
                std::fill(line.begin(), line.end(), 0.f);
                add_scaled(line.data(), a, 1 - down.t[y], n * 4);
                add_scaled(line.data(), b, down.t[y], n * 4);
                for (int k = 0; k < 4; k++) line[(size_t)n * 4 + k] = line[(size_t)(n - 1) * 4 + k];
                for (int k = 0; k < 4; k++) for (int x = 0; x < w; x++) {
                    const float *c = &line[(size_t)across.at[x] * 4 + k];
                    values[(size_t)k * w + x] = c[0] + across.t[x] * (c[4] - c[0]);
                }
                write_blurred(out.getAddr32(0, y), values.data(), w);
            }
        });
        out.setImmutable();
        *result = out;
        return true;
    }
    // Whether every row is the same all along, but for rounding.
    static bool even_rows(const SkImage &mask) {
        SkPixmap p;
        if (!mask.peekPixels(&p) || p.info().bytesPerPixel() > 4) return false;
        const size_t one = p.info().bytesPerPixel(), n = p.width() * one;
        for (int y = 0; y < p.height(); y++) {
            const char *row = (const char *)p.addr(0, y);
            if (n == one || !std::memcmp(row, row + one, n - one)) continue;
            for (size_t i = one; i < n; i++) if (std::abs((uint8_t)row[i] - (uint8_t)row[i % one]) > 1) return false;
        }
        return true;
    }
    // Pixels for the result: new ones, unless the caller has brought some.
    static bool target(const SkBitmap &given, const SkBitmap &in, const SkIRect &r, SkBitmap *out) {
        if (given.getPixels() && given.dimensions() == r.size()) { *out = given; return true; }
        return out->tryAllocPixels(SkImageInfo::Make(r.size(), in.colorType(), kPremul_SkAlphaType, SkColorSpace::MakeSRGB()));
    }
    // Light from far around, on cells of about a third of its width. What lies outside the area to its sides and its far end counts
    // as more of the same.
    struct Glow {
        int cell = 0, top = 0, rows = 0, stride = 0;
        std::vector<float> wide;  // rows of cells, with columns as fine as the blur's
        Glow(const VariableFilter &f, const SkBitmap &in, const SkIRect &source, const SkMatrix &m, int x0, int across, int rx) {
            if (!f.edge_ || f.edge_->glows.empty() || f.edge_->glow <= 0) return;
            const float sigma = f.edge_->glow * std::abs(m.getScaleY());
            cell = std::max(2, (int)(sigma / 3));
            SkIRect all = m.mapRect(f.bounds_).round();
            const int reach = (int)std::ceil(2 * sigma);
            const bool low = f.edge_->towards_bottom == m.getScaleY() > 0;  // more of it lies above
            if (low) all.fTop -= reach; else all.fBottom += reach;
            auto down = [](int v, int by) { return v >= 0 ? v / by : -((by - 1 - v) / by); };
            const int l = down(all.left(), cell), t = down(all.top(), cell), w = down(all.right() - 1, cell) + 1 - l, h = down(all.bottom() - 1, cell) + 1 - t;
            top = t * cell, rows = h, stride = across * 4;
            std::vector<float> sums((size_t)w * h * 4), covers(w), rises(h);
            for (int i = 0; i < w; i++) covers[i] = (float)(std::min((l + i + 1) * cell, all.right()) - std::max((l + i) * cell, all.left()));
            for (int i = 0; i < h; i++) rises[i] = (float)(std::min((t + i + 1) * cell, all.bottom()) - std::max((t + i) * cell, all.top()));
            SkIRect seen = all;
            if (seen.intersect(source)) in_parallel(h, [&](int j) {
                const int y0 = std::max((t + j) * cell, seen.top()), y1 = std::min((t + j + 1) * cell, seen.bottom()), n = seen.width() * 4;
                if (y0 >= y1) return;
                std::vector<uint32_t> line(n);
                for (int y = y0; y < y1; y++) add_bytes(line.data(), (const uint8_t *)in.getAddr32(seen.left() - source.left(), y - source.top()), n);
                float *to = &sums[(size_t)j * w * 4];
                for (int x = 0; x < n; x++) to[(down(seen.left() + x / 4, cell) - l) * 4 + x % 4] += (float)line[x];
            });
            const float s = sigma / cell;
            const int around = (int)std::ceil(2 * s);
            auto g = [&](int i) { return std::exp(-0.5f * i * i / (s * s)); };
            std::vector<float> between((size_t)w * h * 4);
            for (int j = 0; j < h; j++) {
                float total = 0;
                for (int k = std::max(0, j - around); k <= std::min(h - 1, j + around); k++) total += g(k - j) * rises[k];
                for (int k = std::max(0, j - around); k <= std::min(h - 1, j + around); k++) add_scaled(&between[(size_t)j * w * 4], &sums[(size_t)k * w * 4], g(k - j) / total, w * 4);
            }
            wide.assign((size_t)stride * h, 0);
            std::vector<float> row((size_t)w * 4);
            for (int j = 0; j < h; j++) {
                std::fill(row.begin(), row.end(), 0.f);
                for (int i = 0; i < w; i++) {
                    float total = 0;
                    for (int k = std::max(0, i - around); k <= std::min(w - 1, i + around); k++) total += g(k - i) * covers[k];
                    for (int k = std::max(0, i - around); k <= std::min(w - 1, i + around); k++) for (int c = 0; c < 4; c++) row[i * 4 + c] += between[((size_t)j * w + k) * 4 + c] * g(k - i) / total;
                }
                for (int i = rx; i < across; i++) {
                    const float p = std::clamp((x0 + i * 2 + 1 - l * cell) / (float)cell - 0.5f, 0.f, w - 1.f);
                    const int a = std::min((int)p, std::max(0, w - 2)), b = std::min(a + 1, w - 1);
                    for (int c = 0; c < 4; c++) wide[(size_t)j * stride + (i - rx) * 4 + c] = row[a * 4 + c] + (p - a) * (row[b * 4 + c] - row[a * 4 + c]);
                }
            }
        }
        void add(float *to, int y, float amount, int n) const {
            if (!cell || amount <= 0) return;
            const float p = std::clamp((y - top) / (float)cell - 0.5f, 0.f, rows - 1.f);
            const int a = std::min((int)p, std::max(0, rows - 2)), b = std::min(a + 1, rows - 1);
            add_scaled(to, &wide[(size_t)a * stride], amount * (1 - (p - a)), n);
            add_scaled(to, &wide[(size_t)b * stride], amount * (p - a), n);
        }
    };
    // Where each row has a width and a strength of its own, which `look` tells: one blur, on cells of 2 x 2 pixels with fixed places. Rows that are
    // hardly blurred are a mix with the picture itself. A backdrop has its mirror image around it.
    template <typename Looks> bool blur_rows(const SkBitmap &in, SkIPoint at, const SkMatrix &matrix, const SkIRect &r, const Mapped &m, const Looks &look, SkBitmap *result) const {
        SkBitmap out;
        if (!target(*result, in, r, &out)) return false;
        const int w = r.width(), h = r.height();
        const SkIRect source = SkIRect::MakeXYWH(at.x(), at.y(), in.width(), in.height());
        // Averaging over cells and blending between them blurs with a variance of about 0.75 already.
        static constexpr float kLeast = 1.5f;
        auto mix = [](float sigma) { return std::min(1.f, sigma * sigma / (kLeast * kLeast)); };  // how much is blurred
        auto kernel = [](float sigma) {
            const float s = std::sqrt(std::max(sigma, kLeast) * std::max(sigma, kLeast) - 0.75f) / 2;
            std::vector<float> g((size_t)std::ceil(3 * s) + 1);
            float total = 0;
            for (size_t i = 0; i < g.size(); i++) total += (i ? 2 : 1) * (g[i] = std::exp(-0.5f * i * i / (s * s)));
            for (float &v : g) v /= total;
            return g;
        };
        const int left = (r.left() - 1) >> 1, top = (r.top() - 1) >> 1, columns = w / 2 + 3, count = h / 2 + 3;
        // Wider blurs work on cells of 4 x 4 pixels, wide ones on 8 x 8, and the widest on 16 x 16.
        static constexpr float kMiddle = 11, kWide = 24, kWidest = 48;
        const bool any_middle = std::min(m.sx, m.sy) >= kMiddle, any_wide = std::min(m.sx, m.sy) >= kWide, any_widest = std::min(m.sx, m.sy) >= kWidest;
        int rx = (int)kernel(m.sx).size() - 1, ry = (int)kernel(m.sy).size() - 1, across = columns + 2 * rx, down = count + 2 * ry;
        if (any_middle) {
            const int whole = any_widest ? 7 : 3, more = 2 * whole + 2;  // cells begin where the largest ones do
            rx += more, rx += (left - rx) & whole, ry += more, ry += (top - ry) & whole;
            across = (columns + rx + (int)kernel(m.sx).size() + more + whole) & ~whole, down = (count + ry + (int)kernel(m.sy).size() + more + whole) & ~whole;
        }
        const int stride = across * 4;
        static thread_local std::vector<float> kept, kept_wide;  // new memory is slow
        if (kept.size() < (size_t)stride * down) kept.resize((size_t)stride * down);
        float *cells = kept.data();
        // The cells of a row that lie in the picture as a whole, and the ones at its sides
        const int x0 = (left - rx) * 2, first = std::clamp((source.left() - x0 + 1) >> 1, 0, across), last = std::clamp((source.right() - x0) >> 1, first, across);
        // How wide each row of cells is blurred, on which cells, and which rows of them that takes
        struct Row { float blur, strength, glow, share, sx, sy, middle; int by, from, to; };  // `by`: 1, 2, 4 or 8 cells in one
        std::vector<Row> plan((size_t)(((r.bottom() - 2) >> 1) + 2 - top));
        struct Rows { int from = 1 << 28, to = 0; void add(int a, int b) { if (a < b) from = std::min(from, a), to = std::max(to, b); } } fine, half, quarter, eighth;
        for (int j = 0; j < (int)plan.size(); j++) {
            const SoftEdge::Look here = look((top + j) * 2 + 1);
            const float ratio = here.blur / sigma_, narrow = ratio * std::min(m.sx, m.sy);
            Row &row = plan[j];
            row = {here.blur, here.strength, here.glow, mix(ratio * std::max(m.sx, m.sy)), ratio * m.sx, ratio * m.sy, 0, 1, 0, 0};
            if (narrow >= kMiddle && any_middle) {
                // Averaging over the cells, and blending between them sideways, has blurred a part of it already.
                row.by = any_widest && narrow >= kWidest ? 8 : any_wide && narrow >= kWide ? 4 : 2;
                const float cell = row.by * 2, of = cell * cell;
                row.sx = std::sqrt(row.sx * row.sx - of / 4 - 0.25f) / cell, row.sy = std::sqrt(row.sy * row.sy - of / 12 - 0.42f) / cell;
                row.middle = (j + ry + 0.5f) / row.by - 0.5f;
                row.from = std::max(0, (int)std::ceil(row.middle - 3 * row.sy)), row.to = std::min(down / row.by, (int)(row.middle + 3 * row.sy) + 1);
                (row.by == 8 ? eighth : row.by == 4 ? quarter : half).add(row.from, row.to);
            } else if (row.share * row.strength > 0) {
                const int around = (int)kernel(row.sy).size() - 1;
                fine.add(j + ry - around, j + ry + around + 1);
            }
        }
        quarter.add(eighth.from * 2, eighth.to * 2), half.add(quarter.from * 2, quarter.to * 2), fine.add(half.from * 2, half.to * 2);
        // Where the pixels at the sides come from, if there is a mirror
        auto fold = [](int i, int n) { i %= 2 * n; if (i < 0) i += 2 * n; return i < n ? i : 2 * n - 1 - i; };
        std::vector<int> sides;
        if (behind_) {
            for (int x = x0; x < x0 + first * 2; x++) sides.push_back(fold(x - source.left(), source.width()));
            for (int x = x0 + last * 2; x < x0 + across * 2; x++) sides.push_back(fold(x - source.left(), source.width()));
        }
        in_parallel((std::max(0, fine.to - fine.from) + 15) / 16, [&](int part) {
            std::vector<uint32_t> beside(sides.size() * 2);
            for (int j = fine.from + part * 16; j < std::min(fine.to, fine.from + part * 16 + 16); j++) {
                float *to = cells + (size_t)j * stride;
                const int y = (top - ry + j) * 2;
                auto pixels = [&](int y) -> const uint8_t * {
                    if (behind_) return (const uint8_t *)in.getAddr32(0, fold(y - source.top(), source.height()));
                    return y >= source.top() && y < source.bottom() ? (const uint8_t *)in.getAddr32(0, y - source.top()) : nullptr;
                };
                const uint8_t *a = pixels(y), *b = pixels(y + 1);
                auto offset = [&](const uint8_t *row) { return row ? row + (x0 + first * 2 - source.left()) * 4 : nullptr; };
                if (behind_) {
                    const size_t n = sides.size();
                    for (size_t i = 0; i < n; i++) beside[i] = ((const uint32_t *)a)[sides[i]], beside[n + i] = ((const uint32_t *)b)[sides[i]];
                    const uint8_t *p = (const uint8_t *)beside.data(), *q = p + n * 4;
                    halve(to, p, q, first);
                    if (last > first) halve(to + first * 4, offset(a), offset(b), last - first);
                    halve(to + last * 4, p + first * 8, q + first * 8, across - last);
                    continue;
                }
                std::fill_n(to, stride, 0.f);
                if (!a && !b) continue;
                if (last > first) halve(to + first * 4, offset(a), offset(b), last - first);
                for (int x : {source.left(), source.right() - 1}) {
                    const int cell = (x - x0) >> 1;
                    if (x < x0 || cell >= across || (cell >= first && cell < last)) continue;
                    for (int k = 0; k < 4; k++) to[cell * 4 + k] += ((a ? a[(x - source.left()) * 4 + k] : 0) + (b ? b[(x - source.left()) * 4 + k] : 0)) * 0.25f;
                }
            }
        });
        // The larger cells: half as many each way, half of those, and half of those
        const float *level[9] = {nullptr, cells};
        if (half.from < half.to) {
            const size_t halves = (size_t)(stride / 2) * (down / 2), quarters = (size_t)(stride / 4) * (down / 4), size = halves + quarters + (size_t)(stride / 8) * (down / 8);
            if (kept_wide.size() < size) kept_wide.resize(size);
            float *second = kept_wide.data(), *third = second + halves, *fourth = third + quarters;
            level[2] = second, level[4] = third, level[8] = fourth;
            auto join = [&](const Rows &rows, float *to, const float *from, int step) {  // `step`: floats in a row of the smaller cells
                in_parallel((std::max(0, rows.to - rows.from) + 15) / 16, [&](int part) {
                    for (int j = rows.from + part * 16; j < std::min(rows.to, rows.from + part * 16 + 16); j++)
                        halve_cells(to + (size_t)j * (step / 2), from + (size_t)j * 2 * step, from + (size_t)(j * 2 + 1) * step, step / 8);
                });
            };
            join(half, second, cells, stride);
            join(quarter, third, second, stride / 2);
            join(eighth, fourth, third, stride / 4);
        }
        const Glow glow(*this, in, source, matrix, (left - rx) * 2, across, rx);
        in_parallel((h + 31) / 32, [&](int part) {
            const int y0 = r.top() + part * 32, y1 = std::min(r.bottom(), y0 + 32), begin = (y0 - 1) >> 1, end = ((y1 - 2) >> 1) + 2;
            const int room = columns * 4 + 64;  // the last vectors reach further
            std::vector<float> line(stride), soft((size_t)room * (end - begin)), shares(end - begin), weights, few, many;
            std::vector<const float *> parts;
            for (int j = begin; j < end; j++) {
                const Row &row = plan[j - top];
                const float amount = row.strength * (shares[j - begin] = row.share);
                float *to = &soft[(size_t)(j - begin) * room];
                // Down and then along, from `step` floats before to as many after
                auto blur = [&](float *to, const float *from, const std::vector<float> &g, ptrdiff_t step, float times, int n) {
                    const int around = (int)g.size() - 1;
                    parts.resize(2 * around + 1), weights.resize(parts.size());
                    for (int i = -around; i <= around; i++) parts[i + around] = from + i * step, weights[i + around] = times * g[std::abs(i)];
                    weigh(to, parts.data(), weights.data(), (int)parts.size(), n);
                };
                if (row.by > 1) {
                    const int step = stride / row.by, by = row.by;
                    parts.clear(), weights.clear();
                    float total = 0;
                    for (int i = row.from; i < row.to; i++) {
                        parts.push_back(level[by] + (size_t)i * step), weights.push_back(std::exp(-0.5f * (i - row.middle) * (i - row.middle) / (row.sy * row.sy)));
                        total += weights.back();
                    }
                    for (float &v : weights) v /= total;
                    weigh(line.data(), parts.data(), weights.data(), (int)parts.size(), step);
                    std::vector<float> g((size_t)(3 * row.sx) + 1);
                    total = 0;
                    for (size_t i = 0; i < g.size(); i++) total += (i ? 2 : 1) * (g[i] = std::exp(-0.5f * i * i / (row.sx * row.sx)));
                    for (float &v : g) v /= total;
                    const int start = rx / by, n = (rx + columns + by - 1) / by - start;  // the larger cells in sight
                    few.resize((size_t)(n + 2) * 4), many.resize((size_t)n * by * 4);
                    blur(few.data(), &line[(size_t)(start - 1) * 4], g, 4, amount, (n + 2) * 4);
                    if (by == 8) widen_by_8(many.data(), few.data(), n); else if (by == 4) widen_by_4(many.data(), few.data(), n); else widen_by_2(many.data(), few.data(), n);
                    std::copy_n(many.data() + (rx - start * by) * 4, columns * 4, to);
                } else if (amount > 0) {
                    blur(line.data(), cells + (size_t)(j - top + ry) * stride, kernel(row.sy), stride, 1, stride);
                    blur(to, &line[rx * 4], kernel(row.sx), 4, amount, columns * 4);
                }
                glow.add(to, j * 2 + 1, row.glow, columns * 4);
            }
            std::vector<uint32_t> own(w + 16), wide(w + 16);
            for (int y = y0; y < y1; y++) {
                const SoftEdge::Look here = look(y + 0.5f);
                const int j = (y - 1) >> 1, skip = (r.left() - 1) & 1;
                const float lower = (y - 1) & 1 ? 0.75f : 0.25f, share = shares[j - begin] * (1 - lower) + shares[j - begin + 1] * lower;
                const bool mixes = share < 1 && y >= source.top() && y < source.bottom();
                if (mixes) {
                    const int a = std::max(r.left(), source.left()), b = std::min(r.right(), source.right());
                    std::fill(own.begin(), own.end(), 0);
                    if (a < b) std::copy_n(in.getAddr32(a - source.left(), y - source.top()), b - a, own.data() + skip + a - r.left());
                }
                const float *a = &soft[(size_t)(j - begin) * room];
                write_widened(wide.data(), a, a + room, 1 - lower, lower, mixes ? own.data() : nullptr, (1 - share) * here.strength, w + skip);
                std::copy_n(wide.data() + skip, w, out.getAddr32(0, y - r.top()));
            }
        });
        out.setImmutable();
        *result = out;
        return true;
    }
    float sigma_;
    sk_sp<SkImage> mask_;
    SkRect bounds_;
    bool behind_;
    float reach_;
    std::optional<SoftEdge> edge_;
    static inline const sk_sp<SkImageFilter> none_;
};
// Colors through 4 x 5 matrices, one after the other, each held between 0 and 1.
SR_CLONES void recolor_row(uint32_t *row, int n, const float *m, int count) {
    typedef float F16 __attribute__((ext_vector_type(16)));
    typedef int32_t I16 __attribute__((ext_vector_type(16)));
    const F16 zero = {}, one = zero + 1.f, full = one * 255.f;
    // What is opaque stays so with most matrices, and then there is nothing to divide by.
    bool keeps = true;
    for (int i = 0; i < count; i++) for (int k = 0; k < 5; k++) keeps = keeps && m[i * 20 + 15 + k] == (k == 3 ? 1.f : 0.f);
    for (int x = 0; x < n; x += 16) {
        I16 p = {};
        const size_t bytes = std::min(16, n - x) * sizeof(uint32_t);
        if (bytes == sizeof p) std::memcpy(&p, row + x, sizeof p); else std::memcpy(&p, row + x, bytes);
        F16 c[4];
        if (keeps && bytes == sizeof p && __builtin_reduce_and(p >> 24 & 255) == 255) {
            for (int k = 0; k < 3; k++) c[k] = __builtin_convertvector(p >> (8 * k) & 255, F16);
            for (int i = 0; i < count; i++) {
                F16 to[3];
                for (int k = 0; k < 3; k++) {
                    const float *f = m + i * 20 + k * 5;
                    const F16 v = c[0] * f[0] + c[1] * f[1] + c[2] * f[2] + (f[3] + f[4]) * 255.f, low = v > zero ? v : zero;
                    to[k] = low < full ? low : full;
                }
                for (int k = 0; k < 3; k++) c[k] = to[k];
            }
            I16 out = (I16)(p >> 24) << 24;
            for (int k = 0; k < 3; k++) out |= __builtin_convertvector(c[k] + 0.5f, I16) << (8 * k);
            std::memcpy(row + x, &out, sizeof p);
            continue;
        }
        for (int k = 0; k < 4; k++) c[k] = __builtin_convertvector(p >> (8 * k) & 255, F16) / 255.f;
        const F16 up = c[3] > zero ? one / c[3] : zero;
        for (int k = 0; k < 3; k++) c[k] = c[k] * up;
        for (int i = 0; i < count; i++) {
            F16 to[4];
            for (int k = 0; k < 4; k++) {
                const float *f = m + i * 20 + k * 5;
                const F16 v = c[0] * f[0] + c[1] * f[1] + c[2] * f[2] + c[3] * f[3] + f[4], low = v > zero ? v : zero;
                to[k] = low < one ? low : one;
            }
            for (int k = 0; k < 4; k++) c[k] = to[k];
        }
        I16 out = __builtin_convertvector(c[3] * 255.f + 0.5f, I16) << 24;
        for (int k = 0; k < 3; k++) out |= __builtin_convertvector(c[k] * c[3] * 255.f + 0.5f, I16) << (8 * k);
        if (bytes == sizeof p) std::memcpy(row + x, &out, sizeof p); else std::memcpy(row + x, &out, bytes);
    }
}
}  // namespace

// Works on the canvas's own pixels, without the copies that a layer takes. False where that isn't possible.
bool draw_blurred_backdrop(SkCanvas *canvas, const SkImageFilter *blur, const std::vector<float> &matrices, const SkRect &area, float opacity) {
    const SkMatrix matrix = canvas->getTotalMatrix();
    if (!matrix.isScaleTranslate() || matrix.getScaleX() <= 0 || matrix.getScaleY() <= 0) return false;
    SkImageInfo info;
    size_t stride = 0;
    SkIPoint origin{};
    void *pixels = canvas->accessTopLayerPixels(&info, &stride, &origin);
    if (!pixels || info.colorType() != kRGBA_8888_SkColorType) return false;
    const SkRect exact = matrix.mapRect(area);
    if (!(std::fabs(exact.fLeft) < 1e6f && std::fabs(exact.fTop) < 1e6f && std::fabs(exact.fRight) < 1e6f && std::fabs(exact.fBottom) < 1e6f)) return false;
    SkIRect r = exact.roundOut();
    if (!r.intersect(canvas->getDeviceClipBounds()) || !r.intersect(SkIRect::MakeXYWH(origin.x(), origin.y(), info.width(), info.height()))) return true;
    SkBitmap in, out;
    in.installPixels(info, pixels, stride);
    const bool here = opacity >= 1 && canvas->isClipRect();
    static thread_local std::vector<uint32_t> kept;  // new memory is slow
    if (here) out.installPixels(info.makeDimensions(r.size()), in.getAddr32(r.left() - origin.x(), r.top() - origin.y()), stride);
    else {
        const size_t size = (size_t)r.width() * r.height();
        if (kept.size() < size) kept.resize(size);
        out.installPixels(info.makeDimensions(r.size()), kept.data(), (size_t)r.width() * 4);
    }
    if (blur) {
        if (!static_cast<const VariableFilter *>(blur)->to(in, origin, matrix, r, &out)) return false;
    } else if (!here) in_parallel((r.height() + 31) / 32, [&](int part) {
        for (int y = part * 32; y < std::min(r.height(), part * 32 + 32); y++) std::copy_n(in.getAddr32(r.left() - origin.x(), r.top() + y - origin.y()), r.width(), out.getAddr32(0, y));
    });
    if (!matrices.empty()) in_parallel((r.height() + 31) / 32, [&](int part) {
        for (int y = part * 32; y < std::min(r.height(), part * 32 + 32); y++) recolor_row(out.getAddr32(0, y), r.width(), matrices.data(), (int)matrices.size() / 20);
    });
    if (here) return true;
    SkPaint paint;
    if (opacity < 1) paint.setAlphaf(opacity); else paint.setBlendMode(SkBlendMode::kSrc);
    canvas->save();
    canvas->resetMatrix();
    // The picture is only read here, before the memory is used again.
    canvas->drawImage(SkImages::RasterFromPixmap(out.pixmap(), nullptr, nullptr), (float)r.left(), (float)r.top(), SkSamplingOptions(), &paint);
    canvas->restore();
    return true;
}

sk_sp<SkImageFilter> soft_prepared(const SkImageFilter *f, const SkMatrix &m, sk_sp<SkImage> image, SkIPoint at, SkIRect seen, bool once) {
    SkPixmap pixels;
    SkBitmap in;
    if (!is_soft(f) || !image->peekPixels(&pixels) || pixels.info().bytesPerPixel() != 4 || !in.installPixels(pixels)) return nullptr;
    auto *soft = static_cast<const SoftFilter *>(f);
    const Mapped mapped(m, soft->sigma_, soft->offset_);
    if (!seen.intersect(mapped.spread(SkIRect::MakeXYWH(at.x(), at.y(), in.width(), in.height()), soft->color_.has_value()))) seen.setEmpty();
    return sk_make_sp<PreparedFilter>(std::move(image), in, at, mapped, soft->color_, seen, once);
}
SkIRect soft_reach(const SkImageFilter *f, const SkMatrix &m, SkIRect content) {
    auto *soft = static_cast<const SoftFilter *>(f);
    return Mapped(m, soft->sigma_, soft->offset_).spread(content, soft->color_.has_value());
}
bool draw_prepared(SkCanvas *c, const SkImageFilter *f, SkIRect r, const SkPaint &paint) { return static_cast<const PreparedFilter *>(f)->draw(c, r, paint); }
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
sk_sp<SkImageFilter> soft_edge(SoftEdge edge) { return sk_make_sp<VariableFilter>(std::move(edge)); }
bool is_variable_blur(const SkImageFilter *f) {
    return f && f->getTypeName() && !std::strcmp(f->getTypeName(), "SrVariableFilter") && static_cast<const VariableFilter *>(f)->in_front();
}
const SkRect *soft_edge_area(const SkImageFilter *f) { return is_variable_blur(f) ? static_cast<const VariableFilter *>(f)->edge_area() : nullptr; }
sk_sp<SkImage> variable_applied(const SkImageFilter *f, const SkMatrix &m, const SkImage *image, SkIPoint at, SkIRect seen, SkIPoint *where) {
    return static_cast<const VariableFilter *>(f)->applied(image, at, m, seen, where);
}
bool has_variable_blur(const SkImageFilter *f) {
    if (!f) return false;
    if (f->getTypeName() && !std::strcmp(f->getTypeName(), "SrVariableFilter")) return true;
    for (int i = 0; i < f->countInputs(); i++) if (has_variable_blur(f->getInput(i))) return true;
    return false;
}
