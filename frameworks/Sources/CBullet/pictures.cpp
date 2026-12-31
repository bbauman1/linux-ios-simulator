// Work on whole pictures that takes long as a shader: a cube as the background, bloom, and the mixing of the finished colors.
// The shaders in Shaders/Scene.metal (scn_sky, scn_bright, scn_blur, scn_finish) say what it should look like.
#include "bridge.h"
#include <math.h>
#include <string.h>
#include <vector>

#if defined(__x86_64__)
#define WIDE __attribute__((target("avx2,fma,f16c")))
#else
#define WIDE
#endif
#define IN static inline __attribute__((always_inline)) WIDE
typedef float f4 __attribute__((ext_vector_type(4)));
typedef float f8 __attribute__((ext_vector_type(8)));
typedef int i4 __attribute__((ext_vector_type(4)));
typedef int i8 __attribute__((ext_vector_type(8)));
typedef uint8_t b4 __attribute__((ext_vector_type(4)));
typedef uint8_t b8 __attribute__((ext_vector_type(8)));
typedef _Float16 h4 __attribute__((ext_vector_type(4)));
typedef _Float16 h8 __attribute__((ext_vector_type(8)));

template <class T> IN T get(const void *p) { T v; memcpy(&v, p, sizeof v); return v; }
template <class T> IN void put(void *p, T v) { memcpy(p, &v, sizeof v); }
template <class T> IN T least(T a, T b) { return __builtin_elementwise_min(a, b); }
template <class T> IN T most(T a, T b) { return __builtin_elementwise_max(a, b); }
IN f8 pick(i8 m, f8 a, f8 b) { return (f8)(((i8)a & m) | ((i8)b & ~m)); }

bool scn_pictures_fit(void) {
#if defined(__x86_64__)
  return __builtin_cpu_supports("avx2") && __builtin_cpu_supports("fma") && __builtin_cpu_supports("f16c");
#else
  return true;
#endif
}

// From linear light to sRGB: in each of 4096 cells the curve passes one border at most.
struct Curve {
  int guess[4097];
  float border[4097], back[256];
  Curve() {
    float next[257];
    for (int i = 0; i < 256; i++) {
      const double v = (i + 0.5) / 255, e = i / 255.0;
      next[i] = i == 255 ? 2 : (float)(v <= 0.04045 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4));
      back[i] = (float)(e <= 0.04045 ? e / 12.92 : pow((e + 0.055) / 1.055, 2.4));
    }
    for (int i = 0, g = 0; i <= 4096; i++) { while (i / 4096.f >= next[g]) g++; guess[i] = g, border[i] = next[g]; }
  }
};
static const Curve &curve() { static const Curve c; return c; }
// Two pixels in linear light as eight bytes, with the opacity as it is
IN b8 encoded(f8 v, const Curve &c) {
  v = least(most(v, (f8)0.f), (f8)1.f);
  const i8 at = __builtin_convertvector(v * 4096, i8);
#if defined(__x86_64__)
  typedef __attribute__((vector_size(32))) int g8;
  typedef __attribute__((vector_size(32))) float w8;
  const i8 all = at | -1, guess = (i8)__builtin_ia32_gatherd_d256((g8){}, c.guess, (g8)at, (g8)all, 4);
  const f8 border = (f8)__builtin_ia32_gatherd_ps256((w8){}, c.border, (g8)at, (w8)all, 4);
#else
  i8 guess; f8 border;
  for (int k = 0; k < 8; k++) guess[k] = c.guess[at[k]], border[k] = c.border[at[k]];
#endif
  const i8 colors = guess - (i8)(v >= border), plain = __builtin_convertvector(v * 255 + 0.5f, i8);
  return __builtin_convertvector(__builtin_shufflevector(colors, plain, 0, 1, 2, 11, 4, 5, 6, 15), b8);
}

// ---- The background

// The six sides of a cube as half floats in linear light, each with its edge around it once more
void scn_sky_sides(const uint8_t *cube, int64_t stride, int64_t slice, int side, bool srgb, uint16_t *sides) {
  const Curve &c = curve();
  const int n = side + 2;
  _Float16 light[256], plain[256];
  for (int i = 0; i < 256; i++) plain[i] = (_Float16)(i / 255.f), light[i] = srgb ? (_Float16)c.back[i] : plain[i];
  for (int face = 0; face < 6; face++) for (int y = 0; y < n; y++) {
    const uint8_t *from = cube + face * slice + (y < 1 ? 0 : y > side ? side - 1 : y - 1) * stride;
    _Float16 *to = (_Float16 *)sides + ((size_t)(face * n) + y) * n * 4;
    for (int x = 0; x < side; x++) for (int k = 0; k < 4; k++) to[(x + 1) * 4 + k] = (k < 3 ? light : plain)[from[x * 4 + k]];
    memcpy(to, to + 4, 8), memcpy(to + (size_t)(side + 1) * 4, to + (size_t)side * 4, 8);
  }
}
WIDE void scn_sky_rows(const ScnSky *s, int first, int end) {
  const Curve &c = curve();
  const float *m = s->back;   // from the picture, -1 to 1, to a place; its columns
  const int n = s->side + 2, w = s->width;
  const size_t one = (size_t)n * n * 4;
  const float size = (float)s->side;
  // Which way the first and last pixel of a row look: between them it changes evenly.
  auto way = [&](float x, float y) {
    float a[4], b[4], d[3];
    for (int k = 0; k < 4; k++) a[k] = m[k] * x + m[4 + k] * y + m[12 + k], b[k] = a[k] + m[8 + k] * 0.9f;
    for (int k = 0; k < 3; k++) d[k] = (b[k] * a[3] - a[k] * b[3]) * (a[3] * b[3] < 0 ? -1 : 1);
    return f4{d[0], d[1], -d[2], 0};
  };
  std::vector<uint8_t> row((size_t)(w + 8) * 8);
  const f8 steps = {0, 1, 2, 3, 4, 5, 6, 7};
  const f8 bright = f8{1, 1, 1, 0, 1, 1, 1, 0} * s->intensity, solid = {0, 0, 0, 1, 0, 0, 0, 1};
  for (int y = first; y < end; y++) {
    const float v = 1 - (y + 0.5f) / s->height * 2;
    const f4 a = way(1.f / w - 1, v), b = way(1 - 1.f / w, v), step = (b - a) / (float)(w > 1 ? w - 1 : 1);
    for (int x = 0; x < w; x += 8) {
      const f8 at = steps + (float)x, dx = a.x + step.x * at, dy = a.y + step.y * at, dz = a.z + step.z * at;
      const f8 ax = most(dx, -dx), ay = most(dy, -dy), az = most(dz, -dz);
      const i8 onX = (i8)(ax >= ay) & (i8)(ax >= az), onY = ~onX & (i8)(ay >= az), lowX = (i8)(dx < 0), lowY = (i8)(dy < 0), lowZ = (i8)(dz < 0);
      const f8 k = 0.5f / most(pick(onX, ax, pick(onY, ay, az)), (f8)1e-30f);
      const f8 u = pick(onX, pick(lowX, dz, -dz), pick(onY, dx, pick(lowZ, -dx, dx))) * k + 0.5f, t = pick(onY, pick(lowY, -dz, dz), -dy) * k + 0.5f;
      const i8 face = (onX & (lowX & 1)) | (onY & (2 + (lowY & 1))) | (~(onX | onY) & (4 + (lowZ & 1)));
      const f8 px = least(most(u * size + 0.5f, (f8)0.f), (f8)(size + 0.5f)), py = least(most(t * size + 0.5f, (f8)0.f), (f8)(size + 0.5f));
      const i8 ix = __builtin_convertvector(px, i8), iy = __builtin_convertvector(py, i8), where = iy * n + ix;
      const f8 fx = px - __builtin_convertvector(ix, f8), fy = py - __builtin_convertvector(iy, f8);
      auto pixel = [&](int i) WIDE __attribute__((always_inline)) {   // two neighbors at once, then the row below
        const _Float16 *p = (const _Float16 *)s->sides + (size_t)face[i] * one + (size_t)where[i] * 4;
        const f8 top = __builtin_convertvector(get<h8>(p), f8), low = __builtin_convertvector(get<h8>(p + (size_t)n * 4), f8), both = top + (low - top) * fy[i];
        return both.lo + (both.hi - both.lo) * fx[i];
      };
      for (int i = 0; i < 8; i += 2) {
        f8 v;
        v.lo = pixel(i), v.hi = pixel(i + 1);
        v = v * bright + solid;
        if (s->half) put(&row[(size_t)(x + i) * 8], __builtin_convertvector(v, h8)); else put(&row[(size_t)(x + i) * 4], encoded(v, c));
      }
    }
    for (int k = 0; k < s->samples; k++) memcpy(s->out + k * s->slice + y * s->stride, row.data(), (size_t)w * (s->half ? 8 : 4));
  }
}

// ---- The finished picture

IN f8 gray(f8 c) {
  const f8 w = c * f8{0.2126f, 0.7152f, 0.0722f, 0, 0.2126f, 0.7152f, 0.0722f, 0};
  const f8 half = w + __builtin_shufflevector(w, w, 1, 0, 3, 2, 5, 4, 7, 6);
  return half + __builtin_shufflevector(half, half, 2, 3, 0, 1, 6, 7, 4, 5);
}
// Between which places of a line of `from` those of a line of `to` lie, and how far
static void between(int from, int to, std::vector<int> &at, std::vector<float> &part) {
  at.resize(to + 1), part.resize(to + 1);
  for (int i = 0; i < to; i++) {
    float v = (i + 0.5f) * from / to - 0.5f;
    v = v < 0 ? 0 : v > from - 1 ? from - 1 : v;
    int k = (int)v;
    if (k > from - 2) k = from > 1 ? from - 2 : 0;
    at[i] = k, part[i] = from > 1 ? v - k : 0;
  }
  at[to] = at[to - 1], part[to] = part[to - 1];
}
IN const f8 *lines(const uint8_t *p, int n, f8 *to) { for (int i = 0; i < n; i += 2) to[i / 2] = __builtin_convertvector(i + 2 <= n ? get<h8>(p + i * 8) : __builtin_shufflevector(get<h4>(p + i * 8), get<h4>(p + i * 8), 0, 1, 2, 3, 0, 1, 2, 3), f8); return to; }

// Rows of the half as large picture of what is brighter than the threshold, blurred to the sides: one picture for each round of the bloom
WIDE void scn_bloom_rows(const ScnFinish *s, int first, int end) {
  const int w = s->width, hw = s->halfWidth, hh = s->halfHeight, pad = 64;
  std::vector<int> atX, atY;
  std::vector<float> partX, partY;
  between(w, hw, atX, partX), between(s->height, hh, atY, partY);
  std::vector<f8> a(w / 2 + 2), b(w / 2 + 2);
  std::vector<float> line((size_t)(hw + pad * 2 + 4) * 4);
  for (int y = first; y < end; y++) {
    const int from = atY[y];
    lines(s->picture + from * s->stride, w, a.data()), lines(s->picture + (s->height > 1 ? from + 1 : from) * s->stride, w, b.data());
    const float down = partY[y];
    for (int i = 0; i < w / 2 + 1; i++) a[i] += (b[i] - a[i]) * down;
    const float *p = (const float *)a.data();
    float *to = line.data() + pad * 4;
    for (int x = 0; x < hw; x += 2) {
      const f8 l = get<f8>(p + atX[x] * 4), r = get<f8>(p + atX[x + 1] * 4);
      f8 c;
      c.lo = l.lo + (l.hi - l.lo) * partX[x], c.hi = r.lo + (r.hi - r.lo) * partX[x + 1];
      c = most(c, (f8)0.f);
      const f8 g = gray(c), over = most(g - s->threshold, (f8)0.f), k = 1 / (1 + 0.4f * over), five = k * k * k * k * k;
      put(to + x * 4, c * ((1 - five) / most(g, (f8)1e-6f)) * f8{1, 1, 1, 0, 1, 1, 1, 0});
    }
    for (int i = 1; i <= pad; i++) memcpy(to - i * 4, to, 16), memcpy(to + (hw - 1 + i) * 4, to + (hw - 1) * 4, 16);
    for (int i = 0; i < s->rounds; i++) {
      const float *share = s->shares + i * 64;
      const int reach = s->reach[i];
      float *out = s->sides + ((size_t)i * hh + y) * s->rowFloats;
      for (int x = 0; x < hw * 4; x += 8) {
        f8 sum = get<f8>(to + x) * share[0];
        for (int k = 1; k <= reach; k++) sum += (get<f8>(to + x - k * 4) + get<f8>(to + x + k * 4)) * share[k];
        put(out + x, sum);
      }
    }
  }
}
// Rows of the finished picture, out of the drawn one and the light around what is bright
WIDE void scn_finish_rows(const ScnFinish *s, int first, int end) {
  const Curve &c = curve();
  const int w = s->width, hw = s->halfWidth, hh = s->halfHeight;
  std::vector<int> atX, atY;
  std::vector<float> partX, partY;
  between(hw, w, atX, partX), between(hh, s->height, atY, partY);
  std::vector<float> glow((size_t)(hw + 4) * 8), mixed((size_t)(hw + 4) * 4);
  int have[2] = {-1, -1};
  auto light = [&](int y) WIDE {   // a row of the bloom, blurred downward too
    float *to = glow.data() + (y & 1) * (size_t)(hw + 4) * 4;
    if (have[y & 1] == y) return (const float *)to;
    have[y & 1] = y;
    memset(to, 0, (size_t)hw * 16);
    for (int i = 0; i < s->rounds; i++) {
      const float *share = s->shares + i * 64, *all = s->sides + (size_t)i * hh * s->rowFloats;
      auto row = [&](int y) { return all + (size_t)(y < 0 ? 0 : y >= hh ? hh - 1 : y) * s->rowFloats; };
      const int reach = s->reach[i];
      const float *up[64], *low[64];
      for (int k = 0; k <= reach; k++) up[k] = row(y - k), low[k] = row(y + k);
      for (int x = 0; x < hw * 4; x += 8) {
        f8 sum = get<f8>(up[0] + x) * share[0];
        for (int k = 1; k <= reach; k++) sum += (get<f8>(up[k] + x) + get<f8>(low[k] + x)) * share[k];
        put(to + x, get<f8>(to + x) + sum * s->parts[i]);
      }
    }
    return (const float *)to;
  };
  const f8 colors = {1, 1, 1, 0, 1, 1, 1, 0};
  for (int y = first; y < end; y++) {
    const uint8_t *from = s->picture + y * s->stride;
    uint8_t *to = s->out + y * s->outStride;
    const float *m = nullptr;
    if (s->rounds) {
      const float *a = light(atY[y]), *b = light(hh > 1 ? atY[y] + 1 : atY[y]);
      for (int x = 0; x < hw * 4; x += 8) { const f8 p = get<f8>(a + x), q = get<f8>(b + x); put(mixed.data() + x, (p + (q - p) * partY[y]) * s->strength); }
      m = mixed.data();
    }
    for (int x = 0; x < w; x += 2) {
      const bool two = x + 2 <= w;
      f8 v = __builtin_convertvector(two ? get<h8>(from + x * 8) : __builtin_shufflevector(get<h4>(from + x * 8), get<h4>(from + x * 8), 0, 1, 2, 3, 0, 1, 2, 3), f8);
      const f8 alpha = v;
      if (m) {
        const f8 l = get<f8>(m + atX[x] * 4), r = get<f8>(m + atX[x + 1] * 4);
        f8 g;
        g.lo = l.lo + (l.hi - l.lo) * partX[x], g.hi = r.lo + (r.hi - r.lo) * partX[x + 1];
        v += g;
      }
      if (s->curve) { const f8 e = v * s->exposure; v = e * (1 + e * s->white) / (1 + e); }
      if (s->saturation != 1) { const f8 g = gray(v * colors); v = g + (v - g) * s->saturation; }
      v = most(v, (f8)0.f);
      if (s->contrast != 0) { const f8 e = least(v, (f8)1.f); v = e + (e * e * (3 - 2 * e) - e) * (s->contrast * 0.5f); }
      const b8 b = encoded(__builtin_shufflevector(v, alpha, 0, 1, 2, 11, 4, 5, 6, 15), c);
      if (two) put(to + x * 4, b); else memcpy(to + x * 4, &b, 4);
    }
  }
}
