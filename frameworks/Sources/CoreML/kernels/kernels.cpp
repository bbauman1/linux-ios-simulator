// The arithmetic of Core ML's networks: convolutions, matrix products, pooling, and functions of single numbers.
// Everything works on floats, packed in the order of their dimensions. The functions share out their work among the processors.
// Neural.swift opens this library when an app loads a network.
#include <algorithm>
#include <atomic>
#include <cmath>
#include <cstdint>
#include <cstdlib>
#include <cstring>
#include <vector>

#define API extern "C" __attribute__((visibility("default")))
#define INLINE inline __attribute__((always_inline))
#if defined(__x86_64__)
#define WIDE __attribute__((target_clones("arch=x86-64-v3", "default")))
#else
#define WIDE
#endif

extern "C" void dispatch_apply_f(size_t, void *, void *, void (*)(void *, size_t));
/// Shares out `n` rounds if there is enough to do. `cost` is about how many multiplications one round takes.
template <class F> static void each(long n, double cost, const F &work) {
  if (n < 1) return;
  if (n == 1 || n * cost < 200000) { for (long i = 0; i < n; i++) work(i); return; }
  dispatch_apply_f((size_t)n, nullptr, (void *)&work, [](void *w, size_t i) { (*(const F *)w)((long)i); });
}
/// Cuts a long row into parts for the processors.
template <class F> static void parts(long n, double cost, const F &work) {
  long size = std::max(1L, std::min(std::max(n / 32, 4096L), n)), count = (n + size - 1) / size;
  each(count, size * cost, [&](long p) { work(p * size, std::min(n, (p + 1) * size)); });
}
struct Room {
  float *p; explicit Room(long n) : p((float *)aligned_alloc(64, ((size_t)std::max(n, 1L) * 4 + 63) / 64 * 64)) {} ~Room() { free(p); }
  Room(const Room &) = delete; operator float *() const { return p; }
};

// MARK: Matrix products

typedef float Row __attribute__((vector_size(32), aligned(4)));
static const long MR = 6, NR = 16;
/// c += a * b for 6 rows and 16 columns, where a and b lie side by side in the order that they are needed
template <long M> static INLINE void tile(long k, const float *a, const float *b, float *c, long step) {
  Row s[M][2] = {};
  for (long p = 0; p < k; p++, a += MR, b += NR) {
    const Row b0 = *(const Row *)b, b1 = *(const Row *)(b + 8);
    for (long i = 0; i < M; i++) { const Row v = a[i] - (Row){}; s[i][0] += v * b0; s[i][1] += v * b1; }
  }
  for (long i = 0; i < M; i++) { *(Row *)(c + i * step) += s[i][0]; *(Row *)(c + i * step + 8) += s[i][1]; }
}
#if defined(__x86_64__)
typedef float Row16 __attribute__((vector_size(64), aligned(4)));
/// The same for two groups of 6 rows at once, where the processor has registers for 16 numbers
template <long G> __attribute__((target("avx512f"))) static inline void tile16(long k, const float *a, const float *b, float *c, long step) {
  Row16 s[G * MR] = {}; const float *a2 = a + (G - 1) * MR * k;
  for (long p = 0; p < k; p++, a += MR, a2 += MR, b += NR) {
    const Row16 v = *(const Row16 *)b;
#pragma unroll
    for (long i = 0; i < MR; i++) { s[i] += (a[i] - (Row16){}) * v; if (G == 2) s[MR + i] += (a2[i] - (Row16){}) * v; }
  }
  for (long i = 0; i < G * MR; i++) *(Row16 *)(c + i * step) += s[i];
}
__attribute__((target("avx512f"))) static void tiles16(long m, long n, long k, const float *a, const float *b, float *c, long step) {
  for (long j = 0; j < n; j += NR) {
    const long w = std::min(NR, n - j); const float *pb = b + j * k;
    for (long i = 0; i < m;) {
      const long h = std::min(2 * MR, m - i), groups = h > MR ? 2 : 1; const float *pa = a + i * k;
      float part[2 * MR * NR]; const bool whole = w == NR && h == groups * MR; float *to = whole ? c + i * step + j : part; const long by = whole ? step : NR;
      if (!whole) memset(part, 0, sizeof part);
      if (groups == 2) tile16<2>(k, pa, pb, to, by); else tile16<1>(k, pa, pb, to, by);
      if (!whole) for (long y = 0; y < h; y++) for (long x = 0; x < w; x++) c[(i + y) * step + j + x] += part[y * NR + x];
      i += groups * MR;
    }
  }
}
static const bool has16 = (__builtin_cpu_init(), __builtin_cpu_supports("avx512f"));
#endif
WIDE static void tiles8(long m, long n, long k, const float *a, const float *b, float *c, long step) {
  for (long j = 0; j < n; j += NR) {
    const long w = std::min(NR, n - j); const float *pb = b + j * k;
    for (long i = 0; i < m; i += MR) {
      const long h = std::min(MR, m - i); const float *pa = a + i * k;
      if (w == NR && h == MR) { tile<MR>(k, pa, pb, c + i * step + j, step); continue; }
      float part[MR * NR] = {};
      tile<MR>(k, pa, pb, part, NR);
      for (long y = 0; y < h; y++) for (long x = 0; x < w; x++) c[(i + y) * step + j + x] += part[y * NR + x];
    }
  }
}
static void tiles(long m, long n, long k, const float *a, const float *b, float *c, long step) {
#if defined(__x86_64__)
  if (has16) return tiles16(m, n, k, a, b, c, step);
#endif
  tiles8(m, n, k, a, b, c, step);
}
/// Rows of a in groups of 6, and columns of b in groups of 16. `across` and `down` are the steps to the next number.
static void packRows(const float *a, long m, long k, long down, long across, float *to) {
  for (long i = 0; i < m; i += MR) { const long h = std::min(MR, m - i); for (long p = 0; p < k; p++) for (long y = 0; y < MR; y++) *to++ = y < h ? a[(i + y) * down + p * across] : 0; }
}
static void packColumns(const float *b, long n, long k, long down, long across, float *to) {
  for (long j = 0; j < n; j += NR) {
    const long w = std::min(NR, n - j);
    for (long p = 0; p < k; p++, to += NR) {
      const float *from = b + p * down + j * across;
      if (w == NR && across == 1) memcpy(to, from, NR * 4); else for (long x = 0; x < NR; x++) to[x] = x < w ? from[x * across] : 0;
    }
  }
}
static long over(long n, long by) { return (n + by - 1) / by * by; }

WIDE static float dot(const float *a, const float *b, long n) {
  Row s[4] = {}; long i = 0;
  for (; i + 32 <= n; i += 32) for (long j = 0; j < 4; j++) s[j] += *(const Row *)(a + i + j * 8) * *(const Row *)(b + i + j * 8);
  float sum = 0; for (auto &r : s) for (long j = 0; j < 8; j++) sum += r[j];
  for (; i < n; i++) sum += a[i] * b[i];
  return sum;
}

/// c = a b, with m rows, n columns and k numbers in between. Each side can be turned.
API void sim_nn_matmul(const float *a, const float *b, long m, long n, long k, int turnA, int turnB, float *c) {
  const long aDown = turnA ? 1 : k, aAcross = turnA ? m : 1, bDown = turnB ? 1 : n, bAcross = turnB ? k : 1;
  if (m == 1 && turnB && !turnA) { each(n, k, [&](long j) { c[j] = dot(a, b + j * k, k); }); return; }
  if (n == 1 && !turnA) { each(m, k, [&](long i) { c[i] = dot(a + i * k, b, k); }); return; }
  memset(c, 0, (size_t)(m * n) * 4);
  const long KC = 256, NC = 1024;
  Room pa(over(m, MR) * std::min(k, KC));
  for (long p = 0; p < k; p += KC) {
    const long depth = std::min(KC, k - p), rows = over(m, MR) / MR;
    each(rows, depth * MR, [&](long i) { packRows(a + i * MR * aDown + p * aAcross, std::min(MR, m - i * MR), depth, aDown, aAcross, pa + i * MR * depth); });
    // Parts of the columns when there are many of them, and of the rows otherwise
    const long wide = std::max(NR, std::min(NC, over((n + 15) / 16, NR))), cols = (n + wide - 1) / wide, high = MR * 16, stacks = cols >= 8 ? 1 : (m + high - 1) / high;
    each(cols, (double)wide * depth * m, [&](long j) {
      const long w = std::min(wide, n - j * wide); Room pb(over(w, NR) * depth);
      packColumns(b + p * bDown + j * wide * bAcross, w, depth, bDown, bAcross, pb);
      each(stacks, (double)w * depth * (stacks == 1 ? m : high), [&](long s) {
        const long first = s * high, h = stacks == 1 ? m : std::min(high, m - first);
        tiles(h, w, depth, pa + first * depth, pb, c + first * n + j * wide, n);
      });
    });
  }
}

// MARK: Convolutions, of volumes with a depth, a height and a width

struct Sizes { long in[3], k[3], stride[3], dilation[3], before[3], out[3]; };

/// Each channel by itself
WIDE static void slide(const float *x, const float *w, const Sizes &s, float *y) {
  const long W = s.in[2], H = s.in[1], OW = s.out[2], sw = s.stride[2];
  for (long od = 0; od < s.out[0]; od++) for (long oh = 0; oh < s.out[1]; oh++) {
    float *row = y + (od * s.out[1] + oh) * OW;
    for (long kd = 0; kd < s.k[0]; kd++) {
      const long d = od * s.stride[0] + kd * s.dilation[0] - s.before[0]; if (d < 0 || d >= s.in[0]) continue;
      for (long kh = 0; kh < s.k[1]; kh++) {
        const long h = oh * s.stride[1] + kh * s.dilation[1] - s.before[1]; if (h < 0 || h >= H) continue;
        for (long kw = 0; kw < s.k[2]; kw++) {
          const long shift = kw * s.dilation[2] - s.before[2], first = shift < 0 ? (-shift + sw - 1) / sw : 0, last = std::min(OW, shift >= W ? 0 : (W - 1 - shift) / sw + 1);
          const float *from = x + (d * H + h) * W + shift, v = w[(kd * s.k[1] + kh) * s.k[2] + kw];
          if (sw == 1) for (long o = first; o < last; o++) row[o] += v * from[o]; else for (long o = first; o < last; o++) row[o] += v * from[o * sw];
        }
      }
    }
  }
}
/// One number of the kernel's reach for some of the places in the result, as a row
static void gatherRow(const float *x, const Sizes &s, long kd, long kh, long kw, long from, long to, float *row) {
  const long W = s.in[2], H = s.in[1], OW = s.out[2], sw = s.stride[2], shift = kw * s.dilation[2] - s.before[2];
  for (long at = from; at < to;) {
    const long ow = at % OW, line = at / OW, oh = line % s.out[1], od = line / s.out[1], end = std::min(to, at - ow + OW);
    const long d = od * s.stride[0] + kd * s.dilation[0] - s.before[0], h = oh * s.stride[1] + kh * s.dilation[1] - s.before[1], count = end - at;
    if (d < 0 || d >= s.in[0] || h < 0 || h >= H) memset(row, 0, (size_t)count * 4);
    else {
      const float *p = x + (d * H + h) * W;
      if (sw == 1) {
        const long a = std::min(count, std::max(0L, -(ow + shift))), b = std::max(a, std::min(count, W - ow - shift));
        if (a) memset(row, 0, (size_t)a * 4);
        if (b > a) memcpy(row + a, p + ow + a + shift, (size_t)(b - a) * 4);
        if (count > b) memset(row + b, 0, (size_t)(count - b) * 4);
      } else for (long i = 0; i < count; i++) { const long w = (ow + i) * sw + shift; row[i] = w < 0 || w >= W ? 0 : p[w]; }
    }
    row += count; at = end;
  }
}
/// x has `batch` times `ic` channels, w has for each of the `oc` results ic / groups kernels.
API void sim_nn_conv(const float *x, long batch, long ic, const float *w, long oc, long groups, const long *sizes, const float *bias, float *y) {
  const Sizes &s = *(const Sizes *)sizes;
  const long pixels = s.in[0] * s.in[1] * s.in[2], places = s.out[0] * s.out[1] * s.out[2], reach = s.k[0] * s.k[1] * s.k[2], ig = ic / groups, og = oc / groups;
  if (ig == 1) {
    each(batch * oc, (double)places * reach, [&](long i) {
      const long b = i / oc, o = i % oc; float *to = y + i * places, v = bias ? bias[o] : 0;
      std::fill(to, to + places, v); slide(x + (b * ic + o / og) * pixels, w + o * reach, s, to);
    });
    return;
  }
  const long k = ig * reach, rows = over(og, MR); Room packed(rows * k * groups);
  each(groups * (rows / MR), (double)k * MR, [&](long i) {
    const long g = i / (rows / MR), r = i % (rows / MR) * MR;
    packRows(w + (g * og + r) * k, std::min(MR, og - r), k, k, 1, packed + (g * rows + r) * k);
  });
  const bool plain = reach == 1 && s.stride[0] == 1 && s.stride[1] == 1 && s.stride[2] == 1 && !s.before[0] && !s.before[1] && !s.before[2];
  const long some = std::max(NR, std::min(1024L, over(std::max(131072 / k, places / 64), NR))), cuts = (places + some - 1) / some, KC = 384;
  each(batch * groups * cuts, (double)some * k * og, [&](long i) {
    const long cut = i % cuts, g = i / cuts % groups, b = i / cuts / groups, from = cut * some, to = std::min(places, from + some), n = to - from;
    const float *image = x + (b * ic + g * ig) * pixels; float *out = y + (b * oc + g * og) * places;
    for (long o = 0; o < og; o++) std::fill(out + o * places + from, out + o * places + to, bias ? bias[g * og + o] : 0);
    Room rowsOfB(plain ? 1 : std::min(k, KC) * n), pb(std::min(k, KC) * over(n, NR));
    for (long p = 0; p < k; p += KC) {
      const long depth = std::min(KC, k - p);
      if (plain) packColumns(image + p * pixels + from, n, depth, pixels, 1, pb);
      else {
        for (long q = 0; q < depth; q++) { const long c = (p + q) / reach, e = (p + q) % reach; gatherRow(image + c * pixels, s, e / (s.k[1] * s.k[2]), e / s.k[2] % s.k[1], e % s.k[2], from, to, rowsOfB + q * n); }
        packColumns(rowsOfB, n, depth, n, 1, pb);
      }
      // The packed rows are k long: take the part from p on.
      if (k <= KC) tiles(og, n, k, packed + g * rows * k, pb, out + from, places);
      else for (long r = 0; r < og; r += MR) tiles(std::min(MR, og - r), n, depth, packed + (g * rows + r) * k + p * MR, pb, out + r * places + from, places);
    }
  });
}
/// The way back: every number of x spreads a kernel. w has for each of the ic channels oc / groups kernels.
API void sim_nn_deconv(const float *x, long batch, long ic, const float *w, long oc, long groups, const long *sizes, const float *bias, float *y) {
  const Sizes &s = *(const Sizes *)sizes;
  const long pixels = s.in[0] * s.in[1] * s.in[2], places = s.out[0] * s.out[1] * s.out[2], reach = s.k[0] * s.k[1] * s.k[2], ig = ic / groups, og = oc / groups;
  each(batch * oc, (double)pixels * reach * ig, [&](long i) {
    const long b = i / oc, o = i % oc, g = o / og; float *out = y + i * places;
    std::fill(out, out + places, bias ? bias[o] : 0);
    const long some = 1024, KC = 256; Room sums(reach * some), pa(over(reach, MR) * std::min(ig, KC)), pb(over(some, NR) * std::min(ig, KC));
    for (long from = 0; from < pixels; from += some) {
      const long n = std::min(some, pixels - from); memset(sums, 0, (size_t)(reach * n) * 4);
      for (long p = 0; p < ig; p += KC) {
        const long depth = std::min(KC, ig - p);
        packRows(w + ((g * ig + p) * og + o % og) * reach, reach, depth, 1, og * reach, pa);
        packColumns(x + (b * ic + g * ig + p) * pixels + from, n, depth, pixels, 1, pb);
        tiles(reach, n, depth, pa, pb, sums, n);
      }
      for (long e = 0; e < reach; e++) {
        const long kd = e / (s.k[1] * s.k[2]), kh = e / s.k[2] % s.k[1], kw = e % s.k[2];
        for (long j = 0; j < n;) {
          const long at = from + j, iw = at % s.in[2], line = at / s.in[2], end = std::min(n, j - iw + s.in[2]);
          const long d = line / s.in[1] * s.stride[0] + kd * s.dilation[0] - s.before[0], h = line % s.in[1] * s.stride[1] + kh * s.dilation[1] - s.before[1];
          if (d >= 0 && d < s.out[0] && h >= 0 && h < s.out[1]) {
            float *row = out + (d * s.out[1] + h) * s.out[2];
            for (long q = j; q < end; q++) { const long t = (iw + q - j) * s.stride[2] + kw * s.dilation[2] - s.before[2]; if (t >= 0 && t < s.out[2]) row[t] += sums[e * n + q]; }
          }
          j = end;
        }
      }
    }
  });
}

/// kind: 0 the largest, 1 the average, 2 the length. `limits` is how far the padding counts for averages.
API void sim_nn_pool(int kind, const float *x, long planes, const long *sizes, const long *limits, int onlyInside, float *y) {
  const Sizes &s = *(const Sizes *)sizes;
  const long pixels = s.in[0] * s.in[1] * s.in[2], places = s.out[0] * s.out[1] * s.out[2], reach = s.k[0] * s.k[1] * s.k[2];
  each(planes, (double)places * reach, [&](long c) {
    const float *p = x + c * pixels; float *q = y + c * places;
    for (long d = 0; d < s.out[0]; d++) for (long h = 0; h < s.out[1]; h++) for (long w = 0; w < s.out[2]; w++) {
      const long at[3] = {d, h, w}; long from[3], to[3], count = 1, real = 1;
      for (int i = 0; i < 3; i++) {
        const long start = at[i] * s.stride[i] - s.before[i]; from[i] = std::max(0L, start); to[i] = std::min(s.in[i], start + s.k[i]);
        real *= std::max(0L, to[i] - from[i]); count *= std::min(s.in[i] + limits[i], start + s.k[i]) - start;
      }
      float v = kind == 0 ? -INFINITY : 0;
      for (long a = from[0]; a < to[0]; a++) for (long b = from[1]; b < to[1]; b++) {
        const float *row = p + (a * s.in[1] + b) * s.in[2];
        if (kind == 0) for (long e = from[2]; e < to[2]; e++) v = row[e] > v ? row[e] : v;
        else if (kind == 1) for (long e = from[2]; e < to[2]; e++) v += row[e];
        else for (long e = from[2]; e < to[2]; e++) v += row[e] * row[e];
      }
      *q++ = kind == 0 ? v : kind == 2 ? std::sqrt(v) : v / (float)std::max(1L, onlyInside ? real : count);
    }
  });
}

// MARK: Functions of one and two numbers

static INLINE float power2(int n) { uint32_t bits = (uint32_t)(n + 127) << 23; float f; memcpy(&f, &bits, 4); return f; }
/// e to the x, without branches so that several are worked out at once
static INLINE float quick(float x) {
  const float c = x < -87.3f ? -87.3f : x > 88.3f ? 88.3f : x, n = std::floor(c * 1.44269504f + 0.5f), r = c - n * 0.693359375f + n * 2.12194440e-4f;
  const float p = ((((((1.9875691500e-4f * r + 1.3981999507e-3f) * r + 8.3334519073e-3f) * r + 4.1665795894e-2f) * r + 1.6666665459e-1f) * r + 5.0000001201e-1f) * r * r + r + 1);
  return x < -103 ? 0 : x > 88.73f ? INFINITY : p * power2((int)n);
}
static INLINE float quickTanh(float x) {
  const float z = x * x, small = x + x * z * ((((-5.70498872745e-3f * z + 2.06390887954e-2f) * z - 5.37397155531e-2f) * z + 1.33314422036e-1f) * z - 3.33332819422e-1f);
  const float a = x < 0 ? -x : x, e = quick(a > 20 ? -40 : -2 * a), big = (1 - e) / (1 + e);
  return a < 0.625f ? small : x < 0 ? -big : big;
}
static INLINE float logistic(float x) { const float e = quick(x < 0 ? x : -x); return x < 0 ? e / (1 + e) : 1 / (1 + e); }

#define EACH(body) for (long i = first; i < last; i++) { const float v = x[i]; y[i] = (body); } break;
WIDE static void some(int op, const float *x, long first, long last, float a, float b, float *y) {
  switch (op) {
    case 0: EACH(v > 0 ? v : 0) case 1: EACH(v > 0 ? v : a * v) case 2: EACH(quickTanh(v)) case 3: EACH(a * quickTanh(b * v)) case 4: EACH(logistic(v)) case 5: EACH(a * v + b)
    case 6: EACH(std::min(std::max(a * v + b, 0.0f), 1.0f)) case 7: EACH(v >= 0 ? v : a * (quick(v) - 1)) case 8: EACH(v > a ? v : 0) case 9: EACH(v / (1 + std::fabs(v)))
    case 10: EACH(v > 30 ? v : std::log1p(std::exp(v))) case 11: EACH(quick(v)) case 12: EACH(std::log(v + a)) case 13: EACH(std::sqrt(v)) case 14: EACH(1 / std::sqrt(v + a)) case 15: EACH(1 / (v + a))
    case 16: EACH(std::fabs(v)) case 17: EACH(v > a ? v : a) case 18: EACH(std::ceil(v)) case 19: EACH(std::floor(v)) case 20: EACH(v > 0 ? 1 : v < 0 ? -1 : 0) case 21: EACH(std::nearbyint(v))
    case 22: EACH(std::exp2(v)) case 23: EACH(std::sin(v)) case 24: EACH(std::cos(v)) case 25: EACH(std::tan(v)) case 26: EACH(std::asin(v)) case 27: EACH(std::acos(v)) case 28: EACH(std::atan(v))
    case 29: EACH(std::sinh(v)) case 30: EACH(std::cosh(v)) case 31: EACH(std::asinh(v)) case 32: EACH(std::acosh(v)) case 33: EACH(std::atanh(v)) case 34: EACH(std::erf(v))
    case 35: EACH(0.5f * v * (1 + std::erf(v * 0.70710678f))) case 36: EACH(0.5f * v * (1 + quickTanh(0.79788456f * (v + 0.044715f * v * v * v)))) case 37: EACH(v * logistic(1.702f * v))
    case 38: EACH(v < a ? a : v > b ? b : v) case 39: EACH(v == 0) case 40: EACH(v * v) case 41: EACH(std::trunc(v)) case 42: EACH(v * logistic(v)) case 43: EACH(v != 0)
    case 44: EACH(a * std::log1p(std::exp(b * v))) case 45: EACH(std::min(std::max(v, 0.0f), a))
  }
}
API void sim_nn_unary(int op, const float *x, long n, float a, float b, float *y) {
  const bool slow = op == 10 || op == 12 || (op >= 22 && op <= 35);
  parts(n, slow ? 12 : 2, [&](long first, long last) { some(op, x, first, last, a, b, y); });
}

static INLINE float two(int op, float a, float b) {
  switch (op) {
    case 0: return a + b; case 1: return a - b; case 2: return a * b; case 3: return a / b; case 4: return std::max(a, b); case 5: return std::min(a, b); case 6: return std::pow(a, b);
    case 7: return std::floor(a / b); case 8: return a - b * std::floor(a / b); case 9: return a == b; case 10: return a != b; case 11: return a < b; case 12: return a <= b; case 13: return a > b; case 14: return a >= b;
    case 15: return a != 0 && b != 0; case 16: return a != 0 || b != 0; default: return (a != 0) != (b != 0);
  }
}
template <int op> static INLINE void rowOf(const float *a, long sa, const float *b, long sb, long n, float *y) {
  if (sa == 1 && sb == 1) for (long i = 0; i < n; i++) y[i] = two(op, a[i], b[i]);
  else if (sb == 0 && sa == 1) { const float v = b[0]; for (long i = 0; i < n; i++) y[i] = two(op, a[i], v); }
  else if (sa == 0 && sb == 1) { const float v = a[0]; for (long i = 0; i < n; i++) y[i] = two(op, v, b[i]); }
  else for (long i = 0; i < n; i++) y[i] = two(op, a[i * sa], b[i * sb]);
}
WIDE static void row(int op, const float *a, long sa, const float *b, long sb, long n, float *y) {
  switch (op) {
#define CASE(k) case k: rowOf<k>(a, sa, b, sb, n, y); break;
    CASE(0) CASE(1) CASE(2) CASE(3) CASE(4) CASE(5) CASE(6) CASE(7) CASE(8) CASE(9) CASE(10) CASE(11) CASE(12) CASE(13) CASE(14) CASE(15) CASE(16) CASE(17)
  }
}
/// Two sides of any shape: a step of 0 repeats a number.
API void sim_nn_binary(int op, const float *a, const long *sa, const float *b, const long *sb, long rank, const long *shape, float *y) {
  const long n = shape[rank - 1]; long rows = 1; for (long d = 0; d < rank - 1; d++) rows *= shape[d];
  const long count = std::min(rows, 64L);
  if (rows == 1) { parts(n, op == 6 ? 20 : 1, [&](long f, long l) { row(op, a + f * sa[rank - 1], sa[rank - 1], b + f * sb[rank - 1], sb[rank - 1], l - f, y + f); }); return; }
  each(count, (double)n * rows / count * (op == 6 ? 20 : 1), [&](long p) {
    for (long r = rows * p / count; r < rows * (p + 1) / count; r++) {
      long left = r, ia = 0, ib = 0; for (long d = rank - 2; d >= 0; d--) { const long i = left % shape[d]; left /= shape[d]; ia += i * sa[d]; ib += i * sb[d]; }
      row(op, a + ia, sa[rank - 1], b + ib, sb[rank - 1], n, y + r * n);
    }
  });
}
/// Reads with other steps: turning dimensions around, cutting and repeating
API void sim_nn_strided(const float *x, long rank, const long *shape, const long *steps, float *y) {
  const long n = shape[rank - 1], step = steps[rank - 1]; long rows = 1; for (long d = 0; d < rank - 1; d++) rows *= shape[d];
  const long count = std::min(rows, 64L);
  each(count, (double)n * rows / count * (step == 1 ? 1 : 4), [&](long p) {
    for (long r = rows * p / count; r < rows * (p + 1) / count; r++) {
      long left = r; const float *from = x; for (long d = rank - 2; d >= 0; d--) { from += left % shape[d] * steps[d]; left /= shape[d]; }
      float *to = y + r * n; if (step == 1) memcpy(to, from, (size_t)n * 4); else for (long i = 0; i < n; i++) to[i] = from[i * step];
    }
  });
}
/// Rows of n numbers come down to one each. 0 sum, 1 mean, 2 product, 3 sum of logarithms, 4 sum of squares, 5 sum of sizes, 6 length, 7 largest, 8 smallest, 9 and 10 their places, 11 log of the sum of exponentials
WIDE static float down(int op, const float *x, long n) {
  double s = 0; float v = n ? x[0] : 0; long at = 0;
  switch (op) {
    case 0: for (long i = 0; i < n; i++) s += x[i]; return (float)s;
    case 1: for (long i = 0; i < n; i++) s += x[i]; return (float)(s / (double)n);
    case 2: s = 1; for (long i = 0; i < n; i++) s *= x[i]; return (float)s;
    case 3: for (long i = 0; i < n; i++) s += std::log(x[i]); return (float)s;
    case 4: for (long i = 0; i < n; i++) s += (double)x[i] * x[i]; return (float)s;
    case 5: for (long i = 0; i < n; i++) s += std::fabs(x[i]); return (float)s;
    case 6: for (long i = 0; i < n; i++) s += (double)x[i] * x[i]; return (float)std::sqrt(s);
    case 7: for (long i = 1; i < n; i++) v = x[i] > v ? x[i] : v; return v;
    case 8: for (long i = 1; i < n; i++) v = x[i] < v ? x[i] : v; return v;
    case 9: for (long i = 1; i < n; i++) if (x[i] > x[at]) at = i; return (float)at;
    case 10: for (long i = 1; i < n; i++) if (x[i] < x[at]) at = i; return (float)at;
    default: for (long i = 1; i < n; i++) v = std::max(v, x[i]); for (long i = 0; i < n; i++) s += std::exp((double)x[i] - v); return v + (float)std::log(s);
  }
}
API void sim_nn_reduce(int op, const float *x, long rows, long n, float *y) { each(rows, n, [&](long r) { y[r] = down(op, x + r * n, n); }); }

WIDE static void shares(const float *x, long n, float *y) {
  float top = x[0]; for (long i = 1; i < n; i++) top = x[i] > top ? x[i] : top;
  for (long i = 0; i < n; i++) y[i] = quick(x[i] - top);
  float sum = 0; for (long i = 0; i < n; i++) sum += y[i];
  for (long i = 0; i < n; i++) y[i] /= sum;
}
API void sim_nn_softmax(const float *x, long rows, long n, float *y) { each(rows, n * 3.0, [&](long r) { shares(x + r * n, n, y + r * n); }); }
/// Rows less their average, over their spread
API void sim_nn_normalize(const float *x, long rows, long n, float epsilon, int spread, float *y) {
  each(rows, n * 3.0, [&](long r) {
    const float *p = x + r * n; float *q = y + r * n; const double mean = down(0, p, n) / (double)n; double s = 0;
    for (long i = 0; i < n; i++) { const double d = p[i] - mean; s += d * d; }
    const float scale = spread ? (float)(1 / std::sqrt(s / (double)n + epsilon)) : 1, m = (float)mean;
    for (long i = 0; i < n; i++) q[i] = (p[i] - m) * scale;
  });
}
/// Planes of one size in another, from places between the pixels. `ys` and `xs` say where each row and column is taken from.
API void sim_nn_resize(const float *x, long planes, long h, long w, const float *ys, long oh, const float *xs, long ow, int nearest, float *y) {
  std::vector<long> left(ow), right(ow); std::vector<float> part(ow);
  for (long i = 0; i < ow; i++) { const float v = std::min(std::max(xs[i], 0.0f), (float)(w - 1)); left[i] = (long)v; right[i] = std::min(left[i] + 1, w - 1); part[i] = v - (float)left[i]; }
  const long lines = planes * oh;
  each(lines, ow * 4.0, [&](long line) {
    const float v = std::min(std::max(ys[line % oh], 0.0f), (float)(h - 1)); const long top = (long)v, bottom = std::min(top + 1, h - 1); const float f = v - (float)top;
    const float *a = x + (line / oh * h + top) * w, *b = x + (line / oh * h + bottom) * w; float *q = y + line * ow;
    if (nearest) { for (long i = 0; i < ow; i++) q[i] = a[left[i]]; return; }
    for (long i = 0; i < ow; i++) { const float u = a[left[i]] + (a[right[i]] - a[left[i]]) * part[i], d = b[left[i]] + (b[right[i]] - b[left[i]]) * part[i]; q[i] = u + (d - u) * f; }
  });
}
