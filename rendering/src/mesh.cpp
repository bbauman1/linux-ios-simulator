// Mesh gradients: colors at the crossings of a grid whose lines can bend, as in SwiftUI.
#include "internal.h"

#include <algorithm>
#include <atomic>
#include <cmath>
#include <vector>

#include "frame.h"

namespace {
typedef float F2 __attribute__((ext_vector_type(2)));
typedef float F4 __attribute__((ext_vector_type(4)));
constexpr int kSteps = 12, kSide = kSteps + 1;  // each cell of the grid is drawn as so many smaller ones, with straight sides

// The two values and the two slopes of a curve, each times one of these
F4 hermite(float t) { const float a = t * t, b = a * t; return F4{2 * b - 3 * a + 1, 3 * a - 2 * b, b - 2 * a + t, b - a}; }

struct Triangle { F2 a, b, c; F4 color, across, down; float top, bottom; };  // `color` is that of `a`

uint8_t coded(float linear) {  // from linear light to sRGB, 0 to 255
    static const std::vector<uint8_t> &table = *[] {
        auto *t = new std::vector<uint8_t>(16385);
        for (int i = 0; i <= 16384; i++) { const double x = i / 16384.0; (*t)[(size_t)i] = (uint8_t)((x <= 0.0031308 ? x * 12.92 : 1.055 * std::pow(x, 1 / 2.4) - 0.055) * 255 + 0.5); }
        return t;
    }();
    return table[(size_t)(std::clamp(linear, 0.0f, 1.0f) * 16384 + 0.5f)];
}
uint32_t pixel(F4 v, bool perceptual) {
    const float alpha = std::clamp(v.w, 0.0f, 1.0f);
    if (alpha <= 0) return 0;
    if (!perceptual) {
        typedef int32_t I4 __attribute__((ext_vector_type(4)));
        F4 to = __builtin_elementwise_min(__builtin_elementwise_max(v * (alpha / v.w), F4(0)), F4(alpha));
        const I4 n = __builtin_convertvector(to * 255.0f + 0.5f, I4);
        return (uint32_t)(n.x | n.y << 8 | n.z << 16) | (uint32_t)n.w << 24;
    }
    const float x = v.x / v.w, y = v.y / v.w, z = v.z / v.w;
    auto cube = [](float x) { return x * x * x; };
    const float l = cube(x + 0.3963377774f * y + 0.2158037573f * z), m = cube(x - 0.1055613458f * y - 0.0638541728f * z), s = cube(x - 0.0894841775f * y - 1.2914855480f * z);
    auto part = [&](float linear) { return alpha >= 1 ? (uint32_t)coded(linear) : (uint32_t)(coded(linear) * alpha + 0.5f); };
    return part(4.0767416621f * l - 3.3077115913f * m + 0.2309699292f * s) | part(-1.2684380046f * l + 2.6097574011f * m - 0.3413193965f * s) << 8 |
           part(-0.0041960863f * l - 0.7034186147f * m + 1.7076147010f * s) << 16 | (uint32_t)(alpha * 255 + 0.5f) << 24;
}
}  // namespace

SrImage *sr_image_create_mesh(int32_t columns, int32_t rows, const float *points, const float *colors, const float *background, bool smooth, bool perceptual, int32_t width, int32_t height) {
    if (columns < 2 || rows < 2 || (int64_t)columns * rows > 1 << 16 || !points || !colors || !background || width < 1 || height < 1 || (int64_t)width * height > 1 << 26) return nullptr;
    const F2 size = {(float)width, (float)height};
    // Of each crossing: its place, and the points that its lines leave it towards: left, up, right, down
    auto place = [&](int i, int which) { const float *p = points + i * 10 + which * 2; return F2{p[0], p[1]}; };
    auto value = [&](int i) { const float *c = colors + i * 4; return F4{c[0], c[1], c[2], c[3]}; };
    // Each component runs smoothly and never past a crossing's own value: where it turns around, is level on one side or ends,
    // its slope is 0. Measured on an iPhone with iOS 26, within half a percent.
    auto slope = [&](int i, int step, int at, int count) {
        if (at == 0 || at + 1 == count) return F4(0);
        const F4 before = value(i) - value(i - step), after = value(i + step) - value(i);
        F4 result = (before + after) / 2.0f;
        for (int c = 0; c < 4; c++) if (before[c] * after[c] <= 0) result[c] = 0;
        return result;
    };
    F4 weights[kSide];
    for (int i = 0; i < kSide; i++) weights[i] = hermite((float)i / kSteps);

    std::vector<Triangle> all;
    all.reserve((size_t)(columns - 1) * (size_t)(rows - 1) * kSteps * kSteps * 2);
    for (int y = 0; y + 1 < rows; y++) for (int x = 0; x + 1 < columns; x++) {
        const int ids[4] = {y * columns + x, y * columns + x + 1, (y + 1) * columns + x, (y + 1) * columns + x + 1};
        F2 at[4], across[4], down[4];
        F4 k[4], kx[4], ky[4];
        for (int c = 0; c < 4; c++) {
            at[c] = place(ids[c], 0);
            across[c] = (c % 2 ? at[c] - place(ids[c], 1) : place(ids[c], 3) - at[c]) * 3.0f;
            down[c] = (c / 2 ? at[c] - place(ids[c], 2) : place(ids[c], 4) - at[c]) * 3.0f;
            k[c] = value(ids[c]), kx[c] = slope(ids[c], 1, x + c % 2, columns), ky[c] = slope(ids[c], columns, y + c / 2, rows);
        }
        F2 spots[kSide][kSide];
        F4 shades[kSide][kSide];
        for (int j = 0; j < kSide; j++) for (int i = 0; i < kSide; i++) {
            const F4 u = weights[i], v = weights[j];
            const float s = (float)i / kSteps, t = (float)j / kSteps;
            F2 spot = 0;
            F4 shade = 0;
            for (int c = 0; c < 4; c++) {
                const int a = c % 2, b = c / 2;
                const float flat = u[a] * v[b], x = u[a + 2] * v[b], y = u[a] * v[b + 2];
                spot += at[c] * flat + across[c] * x + down[c] * y;
                shade += smooth ? k[c] * flat + kx[c] * x + ky[c] * y : k[c] * ((a ? s : 1 - s) * (b ? t : 1 - t));
            }
            spots[j][i] = spot * size, shades[j][i] = shade;
        }
        auto add = [&](int j0, int i0, int j1, int i1, int j2, int i2) {
            const F2 a = spots[j0][i0], b = spots[j1][i1], c = spots[j2][i2], ab = b - a, ac = c - a;
            const float area = ab.x * ac.y - ab.y * ac.x;
            if (!(std::fabs(area) > 1e-6f) || !std::isfinite(area)) return;
            const float top = std::min({a.y, b.y, c.y}), bottom = std::max({a.y, b.y, c.y});
            if (bottom <= 0 || top >= size.y || std::max({a.x, b.x, c.x}) <= 0 || std::min({a.x, b.x, c.x}) >= size.x) return;
            const F4 first = shades[j0][i0], s = shades[j1][i1] - first, t = shades[j2][i2] - first;
            const F4 dx = (s * ac.y - t * ab.y) / area, dy = (t * ab.x - s * ac.x) / area;
            all.push_back({a, b, c, first, dx, dy, top, bottom});
        };
        for (int j = 0; j < kSteps; j++) for (int i = 0; i < kSteps; i++) add(j, i, j, i + 1, j + 1, i), add(j, i + 1, j + 1, i + 1, j + 1, i);
    }

    auto *pixels = (uint32_t *)sk_malloc_canfail((size_t)width * 4, (size_t)height);
    if (!pixels) return nullptr;
    const F4 back = {background[0], background[1], background[2], background[3]};
    const int tall = std::max(8, 32768 / width);
    std::atomic<bool> solid{true};
    in_parallel((height + tall - 1) / tall, [&](int band) {
        std::vector<F4> line((size_t)width);
        std::vector<const Triangle *> here;
        const int first = band * tall, last = std::min(height, first + tall);
        for (const Triangle &t : all) if (t.top < (float)last && t.bottom > (float)first) here.push_back(&t);
        uint32_t together = ~0u;
        for (int y = first; y < last; y++) {
            const float at = (float)y + 0.5f;
            std::fill(line.begin(), line.end(), back);
            for (const Triangle *t : here) {
                // A hair wider than the triangle, so that no pixel falls between two.
                if (at < t->top - 1e-3f || at > t->bottom + 1e-3f) continue;
                float left = INFINITY, right = -INFINITY;
                const F2 corners[4] = {t->a, t->b, t->c, t->a};
                for (int e = 0; e < 3; e++) {
                    const F2 p = corners[e], q = corners[e + 1];
                    if (at < std::min(p.y, q.y) - 1e-3f || at > std::max(p.y, q.y) + 1e-3f) continue;
                    const float along = std::fabs(q.y - p.y) < 1e-6f ? 0 : std::clamp((at - p.y) / (q.y - p.y), 0.0f, 1.0f), x = p.x + (q.x - p.x) * along;
                    left = std::min(left, x), right = std::max(right, x);
                    if (std::fabs(q.y - p.y) < 1e-6f) left = std::min(left, q.x), right = std::max(right, q.x);
                }
                if (!(left <= right)) continue;
                const int x0 = (int)std::ceil(std::max(left - 0.501f, 0.0f)), x1 = (int)std::floor(std::min(right - 0.499f, size.x - 1));
                // What lies on that hair takes the color of the edge: a sliver's colors change so fast that they would be far off there.
                const F4 start = t->color + t->down * (std::clamp(at, t->top, t->bottom) - t->a.y);
                for (int x = x0; x <= x1; x++) line[(size_t)x] = start + t->across * (std::clamp((float)x + 0.5f, left, right) - t->a.x);
            }
            uint32_t *to = pixels + (size_t)y * (size_t)width;
            for (int x = 0; x < width; x++) together &= to[x] = pixel(line[(size_t)x], perceptual);
        }
        if (together >> 24 != 255) solid = false;
    });
    const SkImageInfo info = SkImageInfo::Make(width, height, kRGBA_8888_SkColorType, solid ? kOpaque_SkAlphaType : kPremul_SkAlphaType, SkColorSpace::MakeSRGB());
    return wrap_image(SkImages::RasterFromPixmap(SkPixmap(info, pixels, (size_t)width * 4), [](const void *p, void *) { sk_free(const_cast<void *>(p)); }, nullptr), 1);
}
