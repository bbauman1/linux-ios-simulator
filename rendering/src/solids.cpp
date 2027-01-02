// Triangles in space as a picture, for 3D charts: with a depth for each sample, and four samples a pixel.
#include "frame.h"
#include "internal.h"
#include <algorithm>
#include <cmath>
#include <cstring>
#include <vector>

#define SR_CLONES __attribute__((target_clones("arch=x86-64-v4", "arch=x86-64-v3", "default")))

namespace {
struct Part { int left, top, bottom, across; uint32_t *colors; float *depths; };  // in samples
[[gnu::always_inline]] inline uint32_t byte(float v) { return (uint32_t)(int32_t)(std::min(std::max(v, 0.f), 1.f) * 255.f + .5f); }

// One loop over the rows of a triangle, whose own rows are short: so all is worked out in here, and the last few samples of a row are done like the others, with a mask.
#define SR_ROW _Pragma("clang loop vectorize(assume_safety) vectorize_predicate(enable) interleave(disable)")
SR_CLONES void fill(const SrCorner &a, const SrCorner &b, const SrCorner &c, const Part &part, bool solid) {
    const float area = (b.x - a.x) * (c.y - a.y) - (c.x - a.x) * (b.y - a.y);
    if (!(std::fabs(area) > 1e-6f) || !(std::fabs(area) < INFINITY)) return;
    // The side from the top to the bottom corner lies on one side of each row, one of the two others on the other.
    const SrCorner *high = &a, *middle = &b, *low = &c;
    if (middle->y < high->y) std::swap(high, middle);
    if (low->y < middle->y) std::swap(middle, low);
    if (middle->y < high->y) std::swap(high, middle);
    const auto slope = [](const SrCorner &p, const SrCorner &q) { return q.y > p.y ? (q.x - p.x) / (q.y - p.y) : 0; };
    const float all = slope(*high, *low), upper = slope(*high, *middle), lower = slope(*middle, *low);
    // How the shares of b and c, and with them the depth and the color, change from one sample to the next
    const float over = 1 / area, bx = (c.y - a.y) * over, by = (a.x - c.x) * over, cx = (a.y - b.y) * over, cy = (b.x - a.x) * over;
    const auto across = [&](float p, float q, float r) { return bx * (q - p) + cx * (r - p); };
    const auto down = [&](float p, float q, float r) { return by * (q - p) + cy * (r - p); };
    const float dx = across(a.depth, b.depth, c.depth), dy = down(a.depth, b.depth, c.depth);
    float x4[4], y4[4];
    for (int k = 0; k < 4; k++) x4[k] = across(a.color[k], b.color[k], c.color[k]), y4[k] = down(a.color[k], b.color[k], c.color[k]);
    const float rx = x4[0], gx = x4[1], lx = x4[2], ax = x4[3], first = (float)part.left, last = (float)(part.left + part.across);
    const int from = std::max((int)std::ceil(std::max(high->y, (float)part.top) - .5f), part.top), to = std::min((int)std::ceil(std::min(low->y, (float)part.bottom) - .5f), part.bottom);
    for (int y = from; y < to; y++) {
        const float py = (float)y + .5f, one = high->x + (py - high->y) * all, two = py < middle->y ? high->x + (py - high->y) * upper : middle->x + (py - middle->y) * lower;
        const float left = std::max(std::min(one, two), first), right = std::min(std::max(one, two), last);
        if (!(left < right)) continue;
        const int start = (int)std::ceil(left - .5f), n = (int)std::ceil(right - .5f) - start;
        if (n <= 0) continue;
        const float h = (float)start + .5f - a.x, v = py - a.y;
        const float d0 = a.depth + dx * h + dy * v, r0 = a.color[0] + rx * h + y4[0] * v, g0 = a.color[1] + gx * h + y4[1] * v, b0 = a.color[2] + lx * h + y4[2] * v;
        const size_t at = (size_t)(y - part.top) * (size_t)part.across + (size_t)(start - part.left);
        uint32_t *__restrict colors = part.colors + at;
        float *__restrict depths = part.depths + at;
        if (solid) {
            SR_ROW for (int i = 0; i < n; i++) {
                const float t = (float)i, d = d0 + dx * t;
                const uint32_t color = byte(r0 + rx * t) | byte(g0 + gx * t) << 8 | byte(b0 + lx * t) << 16 | 0xff000000u;
                const bool near = d > depths[i];
                colors[i] = near ? color : colors[i];
                depths[i] = near ? d : depths[i];
            }
        } else {
            const float a0 = a.color[3] + ax * h + y4[3] * v;
            SR_ROW for (int i = 0; i < n; i++) {
                const float t = (float)i, rest = (1 - (a0 + ax * t)) / 255;
                const uint32_t old = colors[i];
                const uint32_t color = byte(r0 + rx * t + (float)(int32_t)(old & 255) * rest) | byte(g0 + gx * t + (float)(int32_t)(old >> 8 & 255) * rest) << 8 |
                                       byte(b0 + lx * t + (float)(int32_t)(old >> 16 & 255) * rest) << 16 | byte(a0 + ax * t + (float)(int32_t)(old >> 24) * rest) << 24;
                colors[i] = d0 + dx * t > depths[i] ? color : old;
            }
        }
    }
}
// Each pixel is the mean of four samples.
SR_CLONES void mean_row(uint32_t *__restrict out, const uint32_t *__restrict a, const uint32_t *__restrict b, int n) {
    constexpr uint32_t M = 0xff00ff, H = 0x20002;
    for (int x = 0; x < n; x++) {
        const uint32_t p = a[x * 2], q = a[x * 2 + 1], r = b[x * 2], s = b[x * 2 + 1];
        const uint32_t low = (p & M) + (q & M) + (r & M) + (s & M) + H, high = (p >> 8 & M) + (q >> 8 & M) + (r >> 8 & M) + (s >> 8 & M) + H;
        out[x] = (low >> 2 & M) | (high >> 2 & M) << 8;
    }
}

}  // namespace

SrImage *sr_image_create_triangles(const SrCorner *corners, size_t count, int32_t w, int32_t h, double scale) {
    if (w <= 0 || h <= 0 || w > 16383 || h > 16383 || (count && !corners)) return nullptr;
    constexpr int strip = 16;  // rows of pixels, so that the samples fit in a core's cache
    const int strips = (h + strip - 1) / strip;
    struct Clear { float depth; uint32_t at; };
    struct Bin { std::vector<uint32_t> solid, clear; float left = INFINITY, right = -INFINITY; };
    std::vector<Bin> bins((size_t)strips);
    std::vector<Clear> clear;
    const auto sort_in = [&](size_t i, bool solid) {
        const SrCorner *c = corners + i;
        const float top = std::min({c[0].y, c[1].y, c[2].y}), bottom = std::max({c[0].y, c[1].y, c[2].y}), left = std::min({c[0].x, c[1].x, c[2].x}), right = std::max({c[0].x, c[1].x, c[2].x});
        if (!(top < (float)(h * 2)) || !(bottom > 0) || !(left < (float)(w * 2)) || !(right > 0)) return;
        const int from = (int)std::max(top, 0.f) / (strip * 2), to = std::min((int)std::min(bottom, (float)(h * 2)) / (strip * 2), strips - 1);
        for (int k = from; k <= to; k++) {
            Bin &bin = bins[(size_t)k];
            (solid ? bin.solid : bin.clear).push_back((uint32_t)i);
            bin.left = std::min(bin.left, left), bin.right = std::max(bin.right, right);
        }
    };
    for (size_t i = 0; i + 2 < count; i += 3) {
        const SrCorner *c = corners + i;
        if (std::min({c[0].color[3], c[1].color[3], c[2].color[3]}) > .999f) sort_in(i, true);
        else clear.push_back({c[0].depth + c[1].depth + c[2].depth, (uint32_t)i});
    }
    // What can be seen through is mixed from the back to the front.
    std::stable_sort(clear.begin(), clear.end(), [](const Clear &a, const Clear &b) { return a.depth < b.depth; });
    for (const Clear &c : clear) sort_in(c.at, false);

    const size_t stride = (size_t)w * 4;
    auto *pixels = (uint8_t *)sk_malloc_canfail(stride, (size_t)h);
    if (!pixels) return nullptr;
    in_parallel(strips, [&](int k) {
        const Bin &bin = bins[(size_t)k];
        const int top = k * strip, rows = std::min(strip, h - top);
        uint8_t *out = pixels + (size_t)top * stride;
        // Only the columns that something reaches
        const int left = bin.left < bin.right ? (int)std::max(bin.left, 0.f) / 2 : 0, right = bin.left < bin.right ? std::min((int)(std::min(bin.right, (float)(w * 2)) / 2) + 1, w) : 0;
        if (left >= right) { std::memset(out, 0, (size_t)rows * stride); return; }
        const int across = (right - left) * 2;
        const size_t room = (size_t)across * (size_t)rows * 2;
        static thread_local std::vector<uint32_t> colors;
        static thread_local std::vector<float> depths;
        colors.assign(room, 0), depths.assign(room, -INFINITY);
        const Part part{left * 2, top * 2, (top + rows) * 2, across, colors.data(), depths.data()};
        for (uint32_t i : bin.solid) fill(corners[i], corners[i + 1], corners[i + 2], part, true);
        for (uint32_t i : bin.clear) fill(corners[i], corners[i + 1], corners[i + 2], part, false);
        for (int y = 0; y < rows; y++) {
            auto *row = (uint32_t *)(void *)(out + (size_t)y * stride);
            std::memset(row, 0, (size_t)left * 4), std::memset(row + right, 0, (size_t)(w - right) * 4);
            const uint32_t *line = colors.data() + (size_t)y * 2 * (size_t)across;
            mean_row(row + left, line, line + across, right - left);
        }
    });
    return wrap_image(SkImages::RasterFromPixmap(SkPixmap(SkImageInfo::Make(w, h, kRGBA_8888_SkColorType, kPremul_SkAlphaType), pixels, stride), [](const void *p, void *) { sk_free(const_cast<void *>(p)); }, nullptr), scale);
}
