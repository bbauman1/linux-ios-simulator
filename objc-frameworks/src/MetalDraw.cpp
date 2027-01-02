#include <dispatch/dispatch.h>
#include <pthread.h>
#include <sys/mman.h>
#include <ucontext.h>
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Weverything"
#include "../metal/include/tapsim_metal_runtime.h"
#pragma clang diagnostic pop
#include "MetalDraw.h"
extern "C" void *malloc(size_t);
extern "C" void *calloc(size_t, size_t);
extern "C" void *aligned_alloc(size_t, size_t);
extern "C" void free(void *);

namespace {
template <class F> void Parallel(uint32_t n, F f) {
  if (n <= 1) { for (uint32_t i = 0; i < n; i++) f(i); return; }
  dispatch_apply_f(n, dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_HIGH, 0), &f, [](void *c, size_t i) { (*(F *)c)((uint32_t)i); });
}
template <class T> T Min(T a, T b) { return a < b ? a : b; }
template <class T> T Max(T a, T b) { return a > b ? a : b; }

// Linear over the screen: value at the origin, and the change per pixel
struct Plane { float at, x, y; };
struct Triangle {
  const uint8_t *vertices[3];
  int64_t a[3], b[3], c[3];  // edges, in 1/256 pixels: inside where a * x + b * y + c >= 0
  int32_t x0, y0, x1, y1;    // the pixels it may touch
  float originX, originY;    // pixel centre that the planes start from
  Plane weight[3], z, w;
  bool front;
  float pointX, pointY, pointSize;
  uint32_t primitive, layer;
  float bias;
};
// Metal's standard places for samples, in 1/256 pixels
const int16_t Places[4][8][2] = {
  {{128, 128}}, {{192, 192}, {64, 64}}, {{96, 32}, {224, 96}, {32, 160}, {160, 224}},
  {{144, 80}, {112, 176}, {208, 144}, {80, 48}, {48, 208}, {16, 112}, {176, 240}, {240, 16}}};

bool Compare(uint8_t how, float a, float b) {
  switch (how) {
    case 0: return false;
    case 1: return a < b;
    case 2: return a == b;
    case 3: return a <= b;
    case 4: return a > b;
    case 5: return a != b;
    case 6: return a >= b;
    default: return true;
  }
}
uint8_t Operate(uint8_t how, uint8_t old, uint8_t reference) {
  switch (how) {
    case 1: return 0;
    case 2: return reference;
    case 3: return old < 255 ? old + 1 : 255;
    case 4: return old ? old - 1 : 0;
    case 5: return (uint8_t)~old;
    case 6: return old + 1;
    case 7: return old - 1;
    default: return old;
  }
}
float4 Factor(uint8_t how, float4 s, float4 d, float4 constant, bool alpha) {
  switch (how) {
    case 0: return 0;
    case 1: return 1;
    case 2: return s;
    case 3: return 1 - s;
    case 4: return s.w;
    case 5: return 1 - s.w;
    case 6: return d;
    case 7: return 1 - d;
    case 8: return d.w;
    case 9: return 1 - d.w;
    case 10: return alpha ? 1 : __builtin_fminf(s.w, 1 - d.w);
    case 11: return constant;
    case 12: return 1 - constant;
    case 13: return constant.w;
    default: return 1 - constant.w;
  }
}
float4 Combine(uint8_t how, float4 s, float4 d, float4 sf, float4 df) {
  switch (how) {
    case 0: return s * sf + d * df;
    case 1: return s * sf - d * df;
    case 2: return d * df - s * sf;
    case 3: return metal::min(s, d);
    default: return metal::max(s, d);
  }
}
bool Fixed(uint32_t format) { return format < 25 || format == 30 || format == 31 || (format >= 40 && format <= 43) || (format >= 70 && format <= 81) || format == 90 || format == 94 || format == 110; }

// Whole rows of the formats that targets mostly have, as four floats a pixel and back. The loops are plain, so that clang makes them wide.
#if defined(__x86_64__)
#define TM_WIDE __attribute__((target("avx2,f16c")))
const bool Wide = __builtin_cpu_supports("avx2") && __builtin_cpu_supports("f16c");
#else
#define TM_WIDE
const bool Wide = true;
#endif
bool Rows(uint32_t format) { return Wide && (format == 70 || format == 80 || format == 115 || format == 65 || format == 25 || format == 125 || format == 71 || format == 81); }
int Bytes(uint32_t format) { return format == 125 ? 16 : format == 115 ? 8 : format == 25 ? 2 : 4; }  // of those
// sRGB from a table: a first guess, and the value from which on the next one is meant
struct Curve {
  uint8_t guess[4097];
  float next[257];
  Curve() {
    for (int i = 0; i < 256; i++) {
      float lo = 0, hi = 1;  // the least float that is stored as i + 1
      for (int k = 0; k < 40; k++) { const float m = (lo + hi) / 2; uint8_t p[4]; metal::tm_store(p, 71, 0, float4{m, 0, 0, 0}); (p[0] > i ? hi : lo) = m; }
      next[i] = hi;
    }
    next[255] = next[256] = 2;
    for (int i = 0, g = 0; i <= 4096; i++) { while (i / 4096.f >= next[g]) g++; guess[i] = (uint8_t)g; }
  }
  uint8_t operator()(float v) const {
    v = v > 0 ? v < 1 ? v : 1 : 0;
    int g = guess[(int)(v * 4096)];
    while (v >= next[g]) g++;
    return (uint8_t)g;
  }
};
const Curve &Srgb() { static const Curve c; return c; }
// The same for eight numbers at once: in each cell the curve passes one border at most. And back: 256 colors, then 256 alphas
struct WideCurve {
  int guess[4097];
  float border[4097], back[512];
  WideCurve() {
    const Curve &c = Srgb();
    for (int i = 0; i <= 4096; i++) guess[i] = c.guess[i], border[i] = c.next[c.guess[i]];
    for (int i = 0; i < 256; i++) back[i] = metal::tm_from_srgb[i], back[256 + i] = i / 255.f;
  }
};
const WideCurve &WideSrgb() { static const WideCurve c; return c; }
typedef float f8 __attribute__((ext_vector_type(8)));
typedef uint8_t b8 __attribute__((ext_vector_type(8)));
typedef uint16_t h8 __attribute__((ext_vector_type(8)));
typedef int i8 __attribute__((ext_vector_type(8)));
#if defined(__x86_64__)
TM_WIDE inline h8 ToHalves(f8 v) { return (h8)__builtin_ia32_vcvtps2ph256((__attribute__((vector_size(32))) float)v, 0); }
TM_WIDE inline f8 FromHalves(h8 v) { return (f8)__builtin_ia32_vcvtph2ps256((__attribute__((vector_size(16))) short)v); }
#else
inline h8 ToHalves(f8 v) { h8 o; for (int i = 0; i < 8; i++) o[i] = metal::tm_to_half(v[i]); return o; }
inline f8 FromHalves(h8 v) { f8 o; for (int i = 0; i < 8; i++) o[i] = metal::tm_from_half(v[i]); return o; }
#endif
TM_WIDE void LoadRow(const uint8_t *p, uint32_t format, int n, float *out) {
  if (format == 125) { __builtin_memcpy(out, p, n * 16); return; }
  if (format == 70 || format == 80) {
    int i = 0;
    for (; i + 2 <= n; i += 2) {
      b8 b;
      __builtin_memcpy(&b, p + i * 4, 8);
      if (format == 80) b = __builtin_shufflevector(b, b, 2, 1, 0, 3, 6, 5, 4, 7);
      const f8 v = __builtin_convertvector(b, f8) * (1 / 255.f);
      __builtin_memcpy(out + i * 4, &v, 32);
    }
    for (; i < n; i++) { const float4 c = metal::tm_load(p, format, i); __builtin_memcpy(out + i * 4, &c, 16); }
    return;
  }
  int i = 0;
#if defined(__x86_64__)
  if (format == 71 || format == 81) {
    const float *back = WideSrgb().back;
    const i8 alphas = {0, 0, 0, 256, 0, 0, 0, 256};
    for (; i < n; i += 2) {
      b8 b = 0;
      __builtin_memcpy(&b, p + i * 4, i + 2 <= n ? 8 : 4);
      if (format == 81) b = __builtin_shufflevector(b, b, 2, 1, 0, 3, 6, 5, 4, 7);
      const i8 at = __builtin_convertvector(b, i8) + alphas;
      const f8 v = (f8)__builtin_ia32_gatherd_ps256((__attribute__((vector_size(32))) float){}, back, (__attribute__((vector_size(32))) int)at, (__attribute__((vector_size(32))) float)(i8)(at | -1), 4);
      __builtin_memcpy(out + i * 4, &v, i + 2 <= n ? 32 : 16);
    }
    return;
  }
#endif
  if (format == 115) for (; i + 2 <= n; i += 2) { h8 h; __builtin_memcpy(&h, p + i * 8, 16); const f8 v = FromHalves(h); __builtin_memcpy(out + i * 4, &v, 32); }
  for (; i < n; i++) { const float4 c = metal::tm_load(p, format, i); __builtin_memcpy(out + i * 4, &c, 16); }
}
TM_WIDE void StoreRow(uint8_t *p, uint32_t format, int n, const float *in) {
  int i = 0;
  if (format == 125) { __builtin_memcpy(p, in, n * 16); return; }
  if (format == 71 || format == 81) {
#if defined(__x86_64__)
    const WideCurve &wide = WideSrgb();
    typedef __attribute__((vector_size(32))) int g8;
    typedef __attribute__((vector_size(32))) float w8;
    for (; i + 2 <= n; i += 2) {
      f8 v;
      __builtin_memcpy(&v, in + i * 4, 32);
      v = __builtin_elementwise_min(__builtin_elementwise_max(v, (f8)0.f), (f8)1.f);
      const i8 at = __builtin_convertvector(v * 4096, i8), all = at | -1;
      const i8 guess = (i8)__builtin_ia32_gatherd_d256((g8){}, wide.guess, (g8)at, (g8)all, 4);
      const f8 border = (f8)__builtin_ia32_gatherd_ps256((w8){}, wide.border, (g8)at, (w8)all, 4);
      const i8 colors = guess - (i8)(v >= border), plain = __builtin_convertvector(v * 255 + 0.5f, i8);
      b8 b = __builtin_convertvector(__builtin_shufflevector(colors, plain, 0, 1, 2, 11, 4, 5, 6, 15), b8);
      if (format == 81) b = __builtin_shufflevector(b, b, 2, 1, 0, 3, 6, 5, 4, 7);
      __builtin_memcpy(p + i * 4, &b, 8);
    }
#endif
    const Curve &curve = Srgb();
    for (; i < n; i++) {
      const float *c = in + i * 4, a = c[3] > 0 ? c[3] < 1 ? c[3] : 1 : 0;
      p[i * 4 + (format == 81 ? 2 : 0)] = curve(c[0]), p[i * 4 + 1] = curve(c[1]), p[i * 4 + (format == 81 ? 0 : 2)] = curve(c[2]), p[i * 4 + 3] = (uint8_t)(a * 255 + 0.5f);
    }
    return;
  }
  if (format == 70 || format == 80) {
    for (; i + 2 <= n; i += 2) {
      f8 v;
      __builtin_memcpy(&v, in + i * 4, 32);
      v = __builtin_elementwise_min(__builtin_elementwise_max(v, (f8)0.f), (f8)1.f) * 255 + 0.5f;
      const i8 whole = __builtin_convertvector(v, i8);
      b8 b = __builtin_convertvector(whole, b8);
      if (format == 80) b = __builtin_shufflevector(b, b, 2, 1, 0, 3, 6, 5, 4, 7);
      __builtin_memcpy(p + i * 4, &b, 8);
    }
  } else if (format == 115) {
    for (; i + 2 <= n; i += 2) {
      f8 v;
      __builtin_memcpy(&v, in + i * 4, 32);
      const h8 h = ToHalves(v);
      __builtin_memcpy(p + i * 8, &h, 16);
    }
  } else if (format == 65) {
    for (; i + 4 <= n; i += 4) {
      f8 a, b;
      __builtin_memcpy(&a, in + i * 4, 32), __builtin_memcpy(&b, in + i * 4 + 8, 32);
      const h8 h = ToHalves(__builtin_shufflevector(a, b, 0, 1, 4, 5, 8, 9, 12, 13));
      __builtin_memcpy(p + i * 4, &h, 16);
    }
  } else if (format == 25) {
    for (; i + 8 <= n; i += 8) {
      f8 v;
      for (int k = 0; k < 8; k++) v[k] = in[(i + k) * 4];
      const h8 h = ToHalves(v);
      __builtin_memcpy(p + i * 2, &h, 16);
    }
  }
  for (; i < n; i++) { float4 c; __builtin_memcpy(&c, in + i * 4, 16); metal::tm_store(p, format, i, c); }
}
template <class G> void PassDepth(uint8_t *pass, const uint8_t *mask, const float *z, const float *old, int n, G g) { for (int i = 0; i < n; i++) pass[i] = mask[i] & (uint8_t)g(z[i], old[i]); }

typedef double d4 __attribute__((ext_vector_type(4)));
typedef long l4 __attribute__((ext_vector_type(4)));
// Which of the samples in `mask` pass the depth test, for a target with 32-bit depths: eight pixels at once. The depths go to z.
template <class G> TM_WIDE inline __attribute__((always_inline)) void PassSamples(uint32_t samples, const uint8_t *mask, const float (*start), float across, const float *const *old, int n, float (*z)[128], uint8_t *pass, G g) {
  const f8 steps = f8{0, 1, 2, 3, 4, 5, 6, 7} * across;
  for (int i = 0; i < n; i += 8) {
    const int left = n - i < 8 ? n - i : 8;
    b8 b = 0;
    __builtin_memcpy(&b, mask + i, left);
    const i8 in = __builtin_convertvector(b, i8);
    i8 out = 0;
    for (uint32_t k = 0; k < samples; k++) {
      const f8 v = __builtin_elementwise_min(__builtin_elementwise_max(start[k] + across * i + steps, (f8)0.f), (f8)1.f);
      __builtin_memcpy(z[k] + i, &v, 32);
      f8 under = 0;
      if (left == 8) __builtin_memcpy(&under, old[k] + i, 32); else __builtin_memcpy(&under, old[k] + i, left * 4);
      out |= (i8)g(v, under) & in & (int)(1u << k);
    }
    b = __builtin_convertvector(out, b8);
    __builtin_memcpy(pass + i, &b, 8);
  }
}

}  // namespace
struct TMRows {
  enum { Chunk = 64 };
  uint8_t colors[TMTargets][Chunk * 16], clears[TMTargets], clearsDepth, clearsStencil, stencil, *begun;
  double depth;
};
namespace {
template <class T> void Fill(uint8_t *to, T v, uint32_t n) { for (uint32_t x = 0; x < n; x++) ((T *)to)[x] = v; }
// A row of one sample and layer. `l`: how many layers on
void ClearRow(const TMDraw &d, uint32_t s, uint32_t l, uint32_t y, const double *depth, const uint8_t *stencil) {
  if (depth && d.depth[s]) {
    uint8_t *p = d.depth[s] + l * d.depthSlice + y * d.depthStride;
    if (d.depthPixel == 2) Fill(p, (uint16_t)(*depth * 65535 + .5), d.width);
    else if (d.depthPixel == 4) Fill(p, (float)*depth, d.width);
    else for (uint32_t x = 0; x < d.width; x++, p += d.depthPixel) *(float *)p = (float)*depth;
  }
  if (stencil && d.stencil[s]) {
    uint8_t *p = d.stencil[s] + l * d.stencilSlice + y * d.stencilStride + d.stencilAt;
    for (uint32_t x = 0; x < d.width; x++, p += d.stencilPixel) *p = *stencil;
  }
}
void Spread(const TMTexture &t, uint32_t y, const uint8_t *chunk) {
  const int bytes = Bytes(t.format);
  for (uint32_t x = 0; x < t.width[0]; x += TMRows::Chunk) __builtin_memcpy(t.bytes[0] + y * t.stride[0] + (size_t)x * bytes, chunk, Min(t.width[0] - x, (uint32_t)TMRows::Chunk) * bytes);
}
void ClearLate(const TMDraw &d, uint32_t y, uint32_t targets, bool depth) {
  const TMRows &r = *d.rows;
  for (uint32_t s = 0; s < d.samples; s++) {
    for (uint32_t k = 0; k < TMTargets; k++) if (r.clears[k] && targets >> k & 1) Spread(d.targets[k].planes[s], y, r.colors[k]);
    if (depth) ClearRow(d, s, 0, y, r.clearsDepth ? &r.depth : nullptr, r.clearsStencil ? &r.stencil : nullptr);
  }
}

struct Raster {
  const TMDraw &d;
  int32_t left, top, right, bottom;
  explicit Raster(const TMDraw &draw) : d(draw) {
    double x = Max(0., __builtin_floor(d.viewport[0])), y = Max(0., __builtin_floor(d.viewport[1]));
    left = (int32_t)Max(x, (double)d.scissor[0]), top = (int32_t)Max(y, (double)d.scissor[1]);
    right = (int32_t)Min(Min((double)d.width, __builtin_ceil(d.viewport[0] + d.viewport[2])), (double)d.scissor[0] + d.scissor[2]);
    bottom = (int32_t)Min(Min((double)d.height, __builtin_ceil(d.viewport[1] + d.viewport[3])), (double)d.scissor[1] + d.scissor[3]);
  }

  // Colours, tests and shading of `n` pixels from x on. Bit s of mask[i] says that sample s of the pixel is inside.
  void shade(const Triangle &t, int32_t x, int32_t y, int32_t n, const uint8_t *mask, TMPair *pair) const {
    const TMReflection *more = d.fragment ? d.fragment->more : nullptr;
    if (more && more->perSample && d.samples > 1) {  // the function runs once for each sample
      uint8_t only[128];
      for (uint32_t s = 0; s < d.samples; s++) {
        int any = 0;
        for (int i = 0; i < n; i++) any |= only[i] = mask[i] & 1 << s;
        if (any) color(t, x, y, n, only, s);
      }
    } else color(t, x, y, n, mask, 0, more && !more->readsTargets ? pair : nullptr);
  }
  // Any factors but the saturated alpha: each is a sum of shares of 1, the colors and their alphas. So nothing is asked for each pixel.
  struct Shares { float4 one, color, alpha, under, underAlpha; };
  static Shares shares(uint8_t rgb, uint8_t a, float4 constant) {
    Shares o = {};
    for (int k = 0; k < 4; k++) {
      const uint8_t how = k == 3 ? a : rgb;
      switch (how) {
        case 0: break;
        case 1: o.one[k] = 1; break;
        case 2: o.color[k] = 1; break;
        case 3: o.one[k] = 1, o.color[k] = -1; break;
        case 4: o.alpha[k] = 1; break;
        case 5: o.one[k] = 1, o.alpha[k] = -1; break;
        case 6: o.under[k] = 1; break;
        case 7: o.one[k] = 1, o.under[k] = -1; break;
        case 8: o.underAlpha[k] = 1; break;
        case 9: o.one[k] = 1, o.underAlpha[k] = -1; break;
        case 11: o.one[k] = constant[k]; break;
        case 12: o.one[k] = 1 - constant[k]; break;
        case 13: o.one[k] = constant.w; break;
        default: o.one[k] = 1 - constant.w;
      }
    }
    return o;
  }
  TM_WIDE static void blendFactors(const TMTarget &g, bool clamps, int n, const float *from, const float *under, float *out, float4 constant) {
    Shares s = shares(g.rgbSource, g.alphaSource, constant), d = shares(g.rgbDestination, g.alphaDestination, constant);
    const float a = g.rgbOperation == 2 ? -1 : 1, b = g.alphaOperation == 2 ? -1 : 1, e = g.rgbOperation == 1 ? -1 : 1, f = g.alphaOperation == 1 ? -1 : 1;
    const float4 source = {a, a, a, b}, destination = {e, e, e, f};
    for (int k = 0; k < 5; k++) ((float4 *)&s)[k] *= source, ((float4 *)&d)[k] *= destination;
    auto two = [](float4 v) TM_WIDE { return __builtin_shufflevector(v, v, 0, 1, 2, 3, 0, 1, 2, 3); };
    const f8 s1 = two(s.one), sc = two(s.color), sa = two(s.alpha), su = two(s.under), sw = two(s.underAlpha), d1 = two(d.one), dc = two(d.color), da = two(d.alpha), du = two(d.under), dw = two(d.underAlpha);
    auto pair = [&](const float *from, const float *under, float *out) TM_WIDE {
      f8 c, old;
      __builtin_memcpy(&c, from, 32), __builtin_memcpy(&old, under, 32);
      if (clamps) c = __builtin_elementwise_min(__builtin_elementwise_max(c, (f8)0.f), (f8)1.f);
      const f8 cw = __builtin_shufflevector(c, c, 3, 3, 3, 3, 7, 7, 7, 7), ow = __builtin_shufflevector(old, old, 3, 3, 3, 3, 7, 7, 7, 7);
      const f8 v = c * (s1 + sc * c + sa * cw + su * old + sw * ow) + old * (d1 + dc * c + da * cw + du * old + dw * ow);
      __builtin_memcpy(out, &v, 32);
    };
    int i = 0;
    for (; i + 2 <= n; i += 2) pair(from + i * 4, under + i * 4, out + i * 4);
    if (i < n) {
      float c[8] = {}, old[8] = {}, v[8];
      __builtin_memcpy(c, from + i * 4, 16), __builtin_memcpy(old, under + i * 4, 16);
      pair(c, old, v);
      __builtin_memcpy(out + i * 4, v, 16);
    }
  }
  // One row's colors with what is under them
  void blend(const TMTarget &g, bool clamps, int n, const float *from, const float *under, float *out) const {
    const float4 constant = {d.blend[0], d.blend[1], d.blend[2], d.blend[3]};
    auto each = [&](auto &&how) __attribute__((always_inline)) {
      for (int i = 0; i < n; i++) {
        float4 c, old;
        __builtin_memcpy(&c, from + i * 4, 16), __builtin_memcpy(&old, under + i * 4, 16);
        if (clamps) c = metal::saturate(c);
        c = how(c, old);
        __builtin_memcpy(out + i * 4, &c, 16);
      }
    };
    // The usual ways by themselves: over what is there, with colors that hold their alpha or don't, and adding to it
    const bool adds = g.rgbOperation == 0 && g.alphaOperation == 0, over = adds && g.rgbDestination == 5 && g.alphaDestination == 5 && g.alphaSource == 1;
    if (over && g.rgbSource == 1) each([](float4 c, float4 old) { return c + old * (1 - c.w); });
    else if (over && g.rgbSource == 4) each([](float4 c, float4 old) { const float4 s = {c.x * c.w, c.y * c.w, c.z * c.w, c.w}; return s + old * (1 - c.w); });
    else if (adds && g.rgbSource == 1 && g.alphaSource == 1 && g.rgbDestination == 1 && g.alphaDestination == 1) each([](float4 c, float4 old) { return c + old; });
    else if (g.rgbSource != 10 && g.alphaSource != 10 && g.rgbDestination != 10 && g.alphaDestination != 10 && g.rgbOperation < 3 && g.alphaOperation < 3) blendFactors(g, clamps, n, from, under, out, constant);
    else each([&](float4 c, float4 old) {
      const float4 rgb = Combine(g.rgbOperation, c, old, Factor(g.rgbSource, c, old, constant, false), Factor(g.rgbDestination, c, old, constant, false));
      const float4 a = Combine(g.alphaOperation, c, old, Factor(g.alphaSource, c, old, constant, true), Factor(g.alphaDestination, c, old, constant, true));
      return float4{rgb.x, rgb.y, rgb.z, a.w};
    });
  }
  static TMSpan part(const Triangle &t, int32_t x, int32_t y, int32_t n) {
    const float dx = x + .5f - t.originX, dy = y + .5f - t.originY;
    TMSpan span;
    for (int k = 0; k < 3; k++) {
      span.vertices[k] = t.vertices[k];
      span.weight[k] = t.weight[k].at + t.weight[k].x * dx + t.weight[k].y * dy;
      span.weightX[k] = t.weight[k].x, span.weightY[k] = t.weight[k].y;
    }
    span.z = t.z.at + t.z.x * dx + t.z.y * dy, span.zX = t.z.x, span.zY = t.z.y;
    span.w = t.w.at + t.w.x * dx + t.w.y * dy, span.wX = t.w.x, span.wY = t.w.y;
    span.x = x, span.y = y, span.count = n, span.front = t.front, span.primitive = t.primitive;
    span.pointX = t.pointX, span.pointY = t.pointY, span.pointSize = t.pointSize;
    span.sample = 0, span.layer = t.layer, span.before = nullptr, span.pair = nullptr;
    return span;
  }

  // ---- Large pictures without sharp edges, such as clouds of color. There, some of the rows are enough, as in SwiftUI's shader
  // effects (rendering/src/shader.cpp). Not for functions that look at a texture: a hairline in it could fall between two rows.
  enum { Band = 32, Large = 256, Sharp = 700, Tried = 16 };
  static bool Outside(const TMField &f, int deep = 0) {  // writes, or has a texture
    if (f.access || f.type == 58) return true;
    for (uint32_t i = 0; i < f.fieldCount; i++) if (deep > 4 || Outside(f.fields[i], deep + 1)) return true;
    return false;
  }
  // Whether all that the function does is to give a color for 8-bit pixels, and nothing but that decides what they get
  bool plain() const {
    const TMFunction *f = d.fragment;
    if (!Wide || !f || !f->more || f->targets != 1 || f->writesDepth || d.samples != 1 || d.depth[0] || d.stencil[0] || d.visible) return false;
    const TMTarget &g = d.targets[0];
    if (!g.planes[0].levels || g.blends || g.writes != 15 || (g.planes[0].format != 70 && g.planes[0].format != 80)) return false;
    if (f->more->readsTargets || f->more->perSample || f->more->writesMask) return false;
    for (uint32_t i = 0; i < f->more->parameterCount; i++) if (Outside(f->more->parameters[i].what)) return false;
    return true;
  }
  bool colors(const Triangle &t, int32_t x, int32_t y, int32_t n, float *to) const {
    float depths[128];
    uint8_t live[128];
    for (int32_t i = 0; i < n; i += 128) {
      const int32_t m = Min(n - i, 128);
      memset(live, 1, m);
      const TMSpan span = part(t, x + i, y, m);
      d.fragment->fragment(d.fragmentArguments, &span, to + (size_t)i * 4, depths, live);
      for (int k = 0; k < m; k++) if (!live[k]) return false;
    }
    return true;
  }
  // Whether numbers some rows apart go on in a nearly straight line, so that the rows between are known to a fraction of a level.
  TM_WIDE static bool InLine(const float *__restrict a, const float *__restrict b, const float *__restrict c, int n) {
    int off = 0;
    for (int i = 0; i < n; i++) {
      const float v = a[i] - 2 * b[i] + c[i];
      off |= (int)!(v < 1.5f / 255) | (int)!(v > -1.5f / 255);
    }
    return !off;
  }
  TM_WIDE static void Between(float *__restrict to, const float *__restrict a, const float *__restrict b, float t, int n) {
    for (int i = 0; i < n; i++) to[i] = a[i] + (b[i] - a[i]) * t;
  }
  // Makes the rows between every `step`th from those, unless a few pixels that are worked out in each say otherwise.
  bool between(const Triangle &t, int32_t x, int32_t y, int32_t w, int32_t h, int32_t step, float *all) const {
    auto row = [&](int32_t i) { return all + (size_t)w * 4 * i; };
    if (h <= 2 * step) return false;
    for (int32_t i = 2 * step; i < h; i += step) if (!InLine(row(i - 2 * step), row(i - step), row(i), w * 4)) return false;
    alignas(32) float tried[Tried * 4];
    for (int32_t above = 0; above + step < h; above += step) for (int32_t k = 1; k < step; k++) {
      Between(row(above + k), row(above), row(above + step), (float)k / (float)step, w * 4);
      for (uint32_t turn = 0; turn < 2; turn++) {
        const int32_t at = (int32_t)(((uint32_t)(y + above + k) * 2 + turn) * 2654435761u % (uint32_t)(w - Tried)) & ~7;
        if (!colors(t, x + at, y + above + k, Tried, tried)) return false;
        for (int i = 0; i < Tried * 4; i++) if (!(__builtin_fabsf(tried[i] - row(above + k)[at * 4 + i]) < 1.f / 255)) return false;
      }
    }
    return true;
  }
  // For a soft picture with a few sharp things in it, such as a sky with stars: every second row is there. Of the rows between, only
  // the parts beside something sharp are worked out. As `mend` in rendering/src/shader.cpp.
  bool mend(const Triangle &t, int32_t x, int32_t y, int32_t w, int32_t h, float *all) const {
    enum { Cell = 32, Most = 512 };
    const int32_t cells = (w + Cell - 1) / Cell;
    auto row = [&](int32_t i) { return all + (size_t)w * 4 * i; };
    uint8_t rough[Most + 2];
    alignas(32) float tried[Tried * 4];
    bool trusted = cells <= Most;
    for (int32_t i = 1; i + 1 < h; i += 2) {
      const bool above = i >= 3, below = i + 3 < h;
      int32_t many = 0;
      if (trusted) {
        memset(rough, 0, cells + 2);
        for (int32_t c = 0; c < cells; c++) {
          const int32_t from = c * Cell * 4, n = Min((int32_t)Cell * 4, w * 4 - from);
          if ((above && !InLine(row(i - 3) + from, row(i - 1) + from, row(i + 1) + from, n)) || (below && !InLine(row(i - 1) + from, row(i + 1) + from, row(i + 3) + from, n))) rough[c] = rough[c + 1] = rough[c + 2] = 1;
        }
        for (int32_t c = 0; c < cells; c++) many += rough[c + 1];
      }
      if (trusted && many * 4 < cells * 3) {
        Between(row(i), row(i - 1), row(i + 1), .5f, w * 4);
        const int32_t at = (int32_t)((uint32_t)(y + i) * 2654435761u % (uint32_t)(w - Tried)) & ~7;
        if (!colors(t, x + at, y + i, Tried, tried)) return false;
        for (int k = 0; k < Tried * 4; k++) if (!rough[(at + k / 4) / Cell + 1] && !(__builtin_fabsf(tried[k] - row(i)[at * 4 + k]) < 1.f / 255)) trusted = false;
        if (trusted) {
          for (int32_t c = 0; c < cells; c++) if (rough[c + 1]) {
            const int32_t first = c * Cell;
            while (c < cells && rough[c + 1]) c++;
            if (!colors(t, x + first, y + i, Min(c * (int32_t)Cell, w) - first, row(i) + first * 4)) return false;
          }
          continue;
        }
      }
      if (!colors(t, x, y + i, w, row(i))) return false;
    }
    return true;
  }
  // The part of these rows that is all inside. False if nothing is drawn, because it is small or a pixel was discarded.
  bool block(const Triangle &t, int32_t y0, int32_t y1, int32_t &from, int32_t &to) const {
    int32_t a[2] = {t.x0, t.x0}, b[2] = {t.x1, t.x1};
    inside(t, y0, 128, 128, a[0], b[0]), inside(t, y1 - 1, 128, 128, a[1], b[1]);
    from = (Max(a[0], a[1]) + 7) & ~7, to = Min(b[0], b[1]);
    const int32_t w = to - from, h = y1 - y0;
    if (w < Large) return false;
    float *all = (float *)aligned_alloc(64, ((size_t)w * h * 16 + 63) & ~(size_t)63);
    if (!all) return false;
    // Every fourth row first, then every second, then all of them
    auto left = [&](int32_t y, int32_t step) { return y % step && y - y % step + step < h; };
    bool good = true;
    for (int32_t step = 4, before = 0; step && good; before = step, step /= 2) {
      for (int32_t y = 0; y < h && good; y++) if (!left(y, step) && (!before || left(y, before))) good = colors(t, from, y0 + y, w, all + (size_t)w * 4 * y);
      if (good && step > 1 && between(t, from, y0, w, h, step, all)) break;
      // On a small picture a star could fall between two rows.
      if (good && step == 2 && d.width >= Sharp) { good = mend(t, from, y0, w, h, all); break; }
    }
    const TMTexture &p = d.targets[0].planes[0];
    if (good) for (int32_t y = 0; y < h; y++) StoreRow(p.bytes[0] + (size_t)(y0 + y) * p.stride[0] + t.layer * p.slice + (size_t)from * 4, p.format, w, all + (size_t)w * 4 * y);
    free(all);
    return good;
  }

  void color(const Triangle &t, int32_t x, int32_t y, int32_t n, const uint8_t *mask, uint32_t sample, TMPair *pair = nullptr) const {
    enum { Most = 128 };
    uint8_t live[Most], pass[Most];
    alignas(16) float colors[Most * 4 * TMTargets], depths[Most];
    const TMFunction *f = d.fragment;
    float dx = x + .5f - t.originX, dy = y + .5f - t.originY;
    bool early = f && !f->writesDepth;
    const TMStencil &stencil = t.front ? d.front : d.back;
    // The shader leaves the depth alone, and a failed test changes no stencil: all of the row at once
    const bool stenciled = d.tests && d.stencil[0];
    const bool simple = !(stenciled && (stencil.fail || stencil.depthFail)) && !(f && f->writesDepth) && (!d.depth[0] || d.depthPixel == 4 || d.depthPixel == 8);
    float z[TMSamples][Most];
    const uint32_t reference = t.front ? d.reference : d.backReference;
    auto at = [&](int i, uint32_t s) {
      float ox = 0, oy = 0;
      if (d.samples > 1) { const int16_t *p = Places[__builtin_ctz(d.samples)][s]; ox = p[0] / 256.f - .5f, oy = p[1] / 256.f - .5f; }
      return metal::clamp(t.z.at + t.z.x * (dx + i + ox) + t.z.y * (dy + oy) + t.bias, 0.f, 1.f);
    };
    auto depth = [&](uint32_t s) { return d.depth[s] + (size_t)y * d.depthStride + t.layer * d.depthSlice; };
    auto stencils = [&](uint32_t s) { return d.stencil[s] + (size_t)y * d.stencilStride + d.stencilAt + t.layer * d.stencilSlice; };
    auto stencilPasses = [&](int i, uint32_t s) {
      if (!d.tests || !d.stencil[s]) return true;
      uint8_t old = stencils(s)[(x + i) * d.stencilPixel];
      return Compare(stencil.compare, reference & stencil.read, old & stencil.read);
    };
    auto depthPasses = [&](int i, uint32_t s, float z) {
      if (!d.depth[s] || d.depthCompare == 7) return true;
      const uint8_t *p = depth(s) + (x + i) * d.depthPixel;
      if (d.depthPixel == 2) return Compare(d.depthCompare, __builtin_roundf(z * 65535), *(const uint16_t *)p);
      return Compare(d.depthCompare, z, *(const float *)p);
    };
    int any = 0;
    const bool wide = Wide && simple && !stenciled && d.depth[0] && d.depthPixel == 4 && d.samples > 1;
    if (wide) {
      float start[TMSamples];
      const float *old[TMSamples];
      for (uint32_t k = 0; k < d.samples; k++) {
        const int16_t *p = Places[__builtin_ctz(d.samples)][k];
        start[k] = t.z.at + t.z.x * (dx + (p[0] / 256.f - .5f)) + t.z.y * (dy + (p[1] / 256.f - .5f)) + t.bias, old[k] = (const float *)depth(k) + x;
      }
      auto test = [&](auto g) TM_WIDE { PassSamples(d.samples, mask, start, t.z.x, old, n, z, pass, g); };
      switch (d.depthCompare) {
        case 0: test([](f8 a, f8 b) TM_WIDE { return (i8)(a != a); }); break;
        case 1: test([](f8 a, f8 b) TM_WIDE { return (i8)(a < b); }); break;
        case 2: test([](f8 a, f8 b) TM_WIDE { return (i8)(a == b); }); break;
        case 3: test([](f8 a, f8 b) TM_WIDE { return (i8)(a <= b); }); break;
        case 4: test([](f8 a, f8 b) TM_WIDE { return (i8)(a > b); }); break;
        case 5: test([](f8 a, f8 b) TM_WIDE { return (i8)(a != b); }); break;
        case 6: test([](f8 a, f8 b) TM_WIDE { return (i8)(a >= b); }); break;
        default: test([](f8 a, f8 b) TM_WIDE { return (i8)(a == a); });
      }
      for (int i = 0; i < n; i++) any |= live[i] = pass[i];
    } else if (simple) {
      if (d.samples > 1) memset(pass, 0, n);
      for (uint32_t k = 0; k < d.samples; k++) {
        const float *old = d.depth[k] ? (const float *)(depth(k) + (size_t)x * d.depthPixel) : nullptr;
        float apart[Most];
        if (old && d.depthPixel == 8) { for (int i = 0; i < n; i++) apart[i] = old[i * 2]; old = apart; }  // the stencil lies between
        if (old && (d.depthCompare != 7 || d.depthWrites)) {
          float ox = 0, oy = 0;
          if (d.samples > 1) { const int16_t *p = Places[__builtin_ctz(d.samples)][k]; ox = p[0] / 256.f - .5f, oy = p[1] / 256.f - .5f; }
          for (int i = 0; i < n; i++) z[k][i] = metal::clamp(t.z.at + t.z.x * (dx + i + ox) + t.z.y * (dy + oy) + t.bias, 0.f, 1.f);
        }
        uint8_t one[Most], bit[Most], *to = d.samples > 1 ? one : pass;
        const uint8_t *in = mask;
        if (d.samples > 1) { for (int i = 0; i < n; i++) bit[i] = mask[i] >> k & 1; in = bit; }
        switch (old ? d.depthCompare : 7) {
          case 0: memset(to, 0, n); break;
          case 1: PassDepth(to, in, z[k], old, n, [](float a, float b) { return a < b; }); break;
          case 2: PassDepth(to, in, z[k], old, n, [](float a, float b) { return a == b; }); break;
          case 3: PassDepth(to, in, z[k], old, n, [](float a, float b) { return a <= b; }); break;
          case 4: PassDepth(to, in, z[k], old, n, [](float a, float b) { return a > b; }); break;
          case 5: PassDepth(to, in, z[k], old, n, [](float a, float b) { return a != b; }); break;
          case 6: PassDepth(to, in, z[k], old, n, [](float a, float b) { return a >= b; }); break;
          default: __builtin_memcpy(to, in, n);
        }
        if (stenciled && d.stencil[k]) {
          const uint8_t *p = stencils(k) + (size_t)x * d.stencilPixel, want = reference & stencil.read;
          uint8_t have[Most];
          for (int i = 0; i < n; i++) have[i] = p[i * d.stencilPixel] & stencil.read;
          auto keep = [&](auto passes) { for (int i = 0; i < n; i++) to[i] = passes(want, have[i]) ? to[i] : 0; };
          switch (stencil.compare) {
            case 0: memset(to, 0, n); break;
            case 1: keep([](uint8_t a, uint8_t b) { return a < b; }); break;
            case 2: keep([](uint8_t a, uint8_t b) { return a == b; }); break;
            case 3: keep([](uint8_t a, uint8_t b) { return a <= b; }); break;
            case 4: keep([](uint8_t a, uint8_t b) { return a > b; }); break;
            case 5: keep([](uint8_t a, uint8_t b) { return a != b; }); break;
            case 6: keep([](uint8_t a, uint8_t b) { return a >= b; }); break;
          }
        }
        if (d.samples > 1) for (int i = 0; i < n; i++) pass[i] |= one[i] << k;
      }
      for (int i = 0; i < n; i++) any |= live[i] = pass[i];
    } else for (int i = 0; i < n; i++) {
      pass[i] = mask[i];
      if (early && !d.tests && d.depth[0] && d.depthCompare != 7)
        for (uint32_t s = 0; s < d.samples; s++) if (pass[i] >> s & 1 && !depthPasses(i, s, at(i, s))) pass[i] &= ~(1 << s);
      live[i] = pass[i] != 0;
      any |= live[i];
    }
    if (!any) return;
    if (f) {
      TMSpan span = part(t, x, y, n);
      span.sample = sample;
      span.pair = pair;
      alignas(16) float before[Most * 4 * TMTargets];
      if (f->more && f->more->readsTargets) {
        for (uint32_t k = 0; k < TMTargets; k++) {
          const TMTexture &p = d.targets[k].planes[sample];
          if (p.levels) for (int i = 0; i < n; i++) { float4 c = metal::tm_load(p.bytes[0] + (size_t)y * p.stride[0] + t.layer * p.slice, p.format, x + i); memcpy(before + (i * TMTargets + k) * 4, &c, 16); }
        }
        span.before = before;
      }
      f->fragment(d.fragmentArguments, &span, colors, depths, live);
    }
    bool depthWrites = d.depth[0] && d.depthWrites;
    if (wide) {
      if (depthWrites) for (int i = 0; i < n; i++) pass[i] = live[i] ? pass[i] : 0;
      if (depthWrites) for (uint32_t k = 0; k < d.samples; k++) keep(pass, 1 << k, z[k], (float *)depth(k) + x, n);
    } else if (simple) {
      if (depthWrites) for (uint32_t k = 0; k < d.samples; k++) {
        float *p = (float *)(depth(k) + (size_t)x * d.depthPixel);
        if (d.depthPixel == 4) for (int i = 0; i < n; i++) p[i] = live[i] && (pass[i] >> k & 1) ? z[k][i] : p[i];
        else for (int i = 0; i < n; i++) p[i * 2] = live[i] && (pass[i] >> k & 1) ? z[k][i] : p[i * 2];
      }
      if (stenciled && stencil.pass && stencil.write) for (uint32_t k = 0; k < d.samples; k++) if (d.stencil[k]) {
        uint8_t *p = stencils(k) + (size_t)x * d.stencilPixel;
        for (int i = 0; i < n; i++, p += d.stencilPixel) if (live[i] && pass[i] >> k & 1) *p = (uint8_t)((*p & ~stencil.write) | (Operate(stencil.pass, *p, (uint8_t)reference) & stencil.write));
      }
    } else if (d.tests || depthWrites || (f && f->writesDepth))
      for (uint32_t s = 0; s < d.samples; s++) for (int i = 0; i < n; i++) {
        if (!live[i] || !(pass[i] >> s & 1)) continue;
        float z = f && f->writesDepth ? metal::clamp(depths[i], 0.f, 1.f) : at(i, s);
        bool one = stencilPasses(i, s), two = one && depthPasses(i, s, z);
        if (d.tests && d.stencil[s]) {
          uint8_t *p = stencils(s) + (x + i) * d.stencilPixel, now = Operate(!one ? stencil.fail : !two ? stencil.depthFail : stencil.pass, *p, (uint8_t)reference);
          *p = (uint8_t)((*p & ~stencil.write) | (now & stencil.write));
        }
        if (!two) { pass[i] &= ~(1 << s); continue; }
        if (depthWrites) {
          uint8_t *p = depth(s) + (x + i) * d.depthPixel;
          if (d.depthPixel == 2) *(uint16_t *)p = (uint16_t)__builtin_roundf(z * 65535); else *(float *)p = z;
        }
      }
    if (d.visible) {
      uint64_t count = 0;
      for (int i = 0; i < n; i++) if (live[i]) count += __builtin_popcount(pass[i]);
      __atomic_fetch_add(d.visible, count, __ATOMIC_RELAXED);
    }
    if (!f) return;
    float4 constant = {d.blend[0], d.blend[1], d.blend[2], d.blend[3]};
    for (uint32_t k = 0; k < f->targets && k < TMTargets; k++) {
      const TMTarget &g = d.targets[k];
      if (!g.planes[0].levels || !g.writes) continue;
      uint32_t format = g.planes[0].format;
      bool clamps = Fixed(format);
      if (Rows(format)) {
        const int bytes = Bytes(format);
        alignas(32) float mine[Most * 4], under[Most * 4];
        alignas(16) uint8_t stored[Most * 16];
        bool made = false;
        const float *given = colors;
        if (f->targets != 1) { for (int i = 0; i < n; i++) __builtin_memcpy(mine + i * 4, colors + (i * f->targets + k) * 4, 16); given = mine; }
        alignas(32) float mixed[Most * 4];
        alignas(16) uint8_t old[Most * 16];  // what the last sample had, and has now: mostly the others are the same
        uint8_t lately[Most];
        bool known = false;
        for (uint32_t s = 0; s < d.samples; s++) {
          uint8_t *row = g.planes[s].bytes[0] + (size_t)y * g.planes[s].stride[0] + t.layer * g.planes[s].slice + (size_t)x * bytes;
          uint8_t here[Most], all = 1, some = 0;
          for (int i = 0; i < n; i++) here[i] = (live[i] != 0) & pass[i] >> s, all &= here[i], some |= here[i];
          if (!some) continue;
          if (!g.blends && g.writes == 15 && d.samples > 1 && all) {  // the same bytes for every sample
            if (!made) StoreRow(stored, format, n, given), made = true, known = false;
            __builtin_memcpy(row, stored, n * bytes);
            continue;
          }
          if (!g.blends && g.writes == 15 && bytes == 4 && !all) {
            if (!made) StoreRow(stored, format, n, given), made = true, known = false;
            uint32_t a[Most], b[Most];
            __builtin_memcpy(a, stored, n * 4), __builtin_memcpy(b, row, n * 4);
            for (int i = 0; i < n; i++) b[i] = here[i] ? a[i] : b[i];
            __builtin_memcpy(row, b, n * 4);
            continue;
          }
          if (!g.blends && g.writes == 15 && all) { StoreRow(row, format, n, given); continue; }
          if (known && !__builtin_memcmp(lately, here, n) && !__builtin_memcmp(old, row, n * bytes)) { __builtin_memcpy(row, stored, n * bytes); continue; }
          if (d.samples > 1) __builtin_memcpy(old, row, n * bytes), __builtin_memcpy(lately, here, n);
          const float *from = given;
          LoadRow(row, format, n, under);
          if (g.blends) { blend(g, clamps, n, from, under, mixed); from = mixed; }
          const int32_t channels[4] = {g.writes & 8 ? -1 : 0, g.writes & 4 ? -1 : 0, g.writes & 2 ? -1 : 0, g.writes & 1 ? -1 : 0};
          int4 writes;
          __builtin_memcpy(&writes, channels, 16);
          for (int i = 0; i < n; i++) {
            int4 a, b, m = here[i] ? writes : (int4)0;
            __builtin_memcpy(&a, from + i * 4, 16), __builtin_memcpy(&b, under + i * 4, 16);
            a = (a & m) | (b & ~m);
            __builtin_memcpy(mixed + i * 4, &a, 16);
          }
          StoreRow(row, format, n, mixed);
          if (d.samples > 1) __builtin_memcpy(stored, row, n * bytes), known = true, made = false;
        }
        continue;
      }
      for (uint32_t s = 0; s < d.samples; s++) {
        uint8_t *row = g.planes[s].bytes[0] + (size_t)y * g.planes[s].stride[0] + t.layer * g.planes[s].slice;
        for (int i = 0; i < n; i++) {
          if (!live[i] || !(pass[i] >> s & 1)) continue;
          float4 c;
          memcpy(&c, colors + (i * f->targets + k) * 4, 16);
          if (g.blends || g.writes != 15) {
            float4 old = metal::tm_load(row, format, x + i);
            if (g.blends) {
              if (clamps) c = metal::saturate(c);
              float4 rgb = Combine(g.rgbOperation, c, old, Factor(g.rgbSource, c, old, constant, false), Factor(g.rgbDestination, c, old, constant, false));
              float4 a = Combine(g.alphaOperation, c, old, Factor(g.alphaSource, c, old, constant, true), Factor(g.alphaDestination, c, old, constant, true));
              c = {rgb.x, rgb.y, rgb.z, a.w};
            }
            if (!(g.writes & 8)) c.x = old.x;
            if (!(g.writes & 4)) c.y = old.y;
            if (!(g.writes & 2)) c.z = old.z;
            if (!(g.writes & 1)) c.w = old.w;
          }
          metal::tm_store(row, format, x + i, c);
        }
      }
    }
  }

  static int64_t Down(int64_t a, int64_t b) { int64_t q = a / b; return a % b && (a < 0) != (b < 0) ? q - 1 : q; }
  // The depths of pixels with that bit
  TM_WIDE static void keep(const uint8_t *pass, int bit, const float *z, float *to, int n) {
    int i = 0;
    for (; i + 8 <= n; i += 8) {
      b8 b;
      f8 a, old;
      __builtin_memcpy(&b, pass + i, 8), __builtin_memcpy(&a, z + i, 32), __builtin_memcpy(&old, to + i, 32);
      const i8 m = (__builtin_convertvector(b, i8) & bit) != 0;
      old = (f8)(((i8)a & m) | ((i8)old & ~m));
      __builtin_memcpy(to + i, &old, 32);
    }
    for (; i < n; i++) if (pass[i] & bit) to[i] = z[i];
  }
  // `inside` for four samples at once. Doubles hold these numbers exactly, and their quotients never round up to the next whole one.
  TM_WIDE bool four(const Triangle &t, int32_t y, const int16_t (*places)[2], int32_t *from, int32_t *to) const {
#pragma clang fp reciprocal(off) reassociate(off)
    d4 lo = t.x0, hi = t.x1;
    l4 none = 0;
    for (int k = 0; k < 3; k++) {
      const int64_t row = t.b[k] * ((int64_t)y * 256) + t.c[k], step = t.a[k] * 256;
      l4 v;
      int64_t most = 0;
      for (int s = 0; s < 4; s++) { const int64_t one = row + t.b[k] * places[s][1] + t.a[k] * places[s][0]; v[s] = one, most |= one < 0 ? -one : one; }
      if (most >> 50) return false;
      const d4 w = {(double)v[0], (double)v[1], (double)v[2], (double)v[3]};
      if (step > 0) lo = __builtin_elementwise_max(lo, -__builtin_elementwise_floor(w / (double)step));
      else if (step < 0) hi = __builtin_elementwise_min(hi, __builtin_elementwise_floor(w / (double)-step) + 1.0);
      else none |= v < 0;
    }
    for (int s = 0; s < 4; s++) from[s] = none[s] ? 0 : (int32_t)Min(lo[s], (double)t.x1), to[s] = none[s] ? 0 : Max((int32_t)Max(hi[s], (double)t.x0), from[s]);
    return true;
  }
  // The pixels of a row whose point at (ox, oy) is inside. The set has no holes, as a triangle has none.
  void inside(const Triangle &t, int32_t y, int ox, int oy, int32_t &from, int32_t &to) const {
    int64_t lo = from, hi = to;
    for (int k = 0; k < 3; k++) {
      int64_t v = t.b[k] * ((int64_t)y * 256 + oy) + t.c[k] + t.a[k] * ox, step = t.a[k] * 256;  // v + step * x >= 0
      if (step > 0) lo = Max(lo, -Down(v, step));
      else if (step < 0) hi = Min(hi, Down(v, -step) + 1);
      else if (v < 0) { from = to = 0; return; }
    }
    from = (int32_t)Min(lo, (int64_t)to), to = (int32_t)Max(hi, (int64_t)from);
  }
  // `skip` to `end`: drawn already
  void row(const Triangle &t, int32_t y, int32_t skip, int32_t end, TMPair *pair) const {
    uint8_t mask[128];
    int32_t from[TMSamples], to[TMSamples], lo = t.x1, hi = t.x0;
    const bool done = Wide && d.samples == 4 && four(t, y, Places[2], from, to);
    for (uint32_t s = 0; s < d.samples; s++) {
      if (!done) {
        from[s] = t.x0, to[s] = t.x1;
        const int16_t *p = Places[__builtin_ctz(d.samples)][s];
        inside(t, y, p[0], p[1], from[s], to[s]);
      }
      if (from[s] < to[s]) lo = Min(lo, from[s]), hi = Max(hi, to[s]);
    }
    for (int32_t x = lo; x < hi;) {
      if (skip < end && x == skip) { x = end; continue; }
      int32_t n = Min((x < skip && skip < end ? Min(skip, hi) : hi) - x, 128 - (x & 1));
      if (d.samples == 1) memset(mask, 1, n);
      else {
        __builtin_memset(mask, 0, n);
        for (uint32_t s = 0; s < d.samples; s++) { const uint8_t bit = (uint8_t)(1 << s); for (int i = Max(from[s] - x, 0), e = Min(to[s] - x, n); i < e; i++) mask[i] |= bit; }
      }
      shade(t, x, y, n, mask, pair);
      x += n;
    }
  }
  static void memset(uint8_t *p, uint8_t v, int n) { __builtin_memset(p, v, n); }

  void all(Triangle *list, uint32_t n) const {
    int32_t y0 = bottom, y1 = top;
    int64_t area = 0;
    for (uint32_t i = 0; i < n; i++) y0 = Min(y0, list[i].y0), y1 = Max(y1, list[i].y1), area += (int64_t)(list[i].x1 - list[i].x0) * (list[i].y1 - list[i].y0);
    if (y0 >= y1) return;
    const bool smooth = n <= 8 && area >= Large * Large && plain();
    int32_t tall = smooth ? Band : area < 4096 ? y1 - y0 + 2 : 16, first = y0 & ~1;
    Parallel((uint32_t)((y1 - first + tall - 1) / tall), [&](uint32_t band) {
      static thread_local TMPair pair;
      int32_t a = first + (int32_t)band * tall, b = a + tall;
      for (uint32_t i = 0; i < n; i++) {
        const int32_t from = Max(a, list[i].y0), to = Min(b, list[i].y1);
        int32_t skip = 0, end = 0;
        // Only this band draws in its rows.
        if (d.rows) for (int32_t y = from; y < to; y++) if (!d.rows->begun[y]) d.rows->begun[y] = 1, ClearLate(d, y, ~0u, true);
        if (smooth && from < to && !block(list[i], from, to, skip, end)) skip = end = 0;
        for (int32_t y = from; y < to; y++) {
          if (y == from || !(y & 1)) pair.now++;
          row(list[i], y, skip, end, &pair);
        }
      }
    });
  }
};

struct Corner { float4 p; float b[3]; };
struct Assembler {
  Raster r;
  Triangle *list;
  uint32_t n = 0;
  enum { Most = 2048 };
  explicit Assembler(const TMDraw &d) : r(d), list((Triangle *)malloc(sizeof(Triangle) * Most)) {}
  ~Assembler() { flush(); free(list); }
  void flush() { if (n) r.all(list, n); n = 0; }

  float4 screen(float4 p) const {
    const double *v = r.d.viewport;
    float iw = 1 / p.w;
    return {(float)(v[0] + (p.x * iw + 1) * v[2] / 2), (float)(v[1] + (1 - p.y * iw) * v[3] / 2), (float)(v[4] + p.z * iw * (v[5] - v[4])), iw};
  }
  // Corners in clip space. `b` are the shares of the triangle's three vertices.
  void add(const uint8_t *const v[3], const Corner &c0, const Corner &c1, const Corner &c2, bool front, uint32_t primitive, bool biased = false) {
    if (n == Most) flush();
    Triangle &t = list[n];
    float4 p[3] = {screen(c0.p), screen(c1.p), screen(c2.p)};
    const Corner *c[3] = {&c0, &c1, &c2};
    int64_t x[3], y[3];
    for (int k = 0; k < 3; k++) {
      if (!(__builtin_fabsf(p[k].x) < 1e6f && __builtin_fabsf(p[k].y) < 1e6f)) return;
      x[k] = __builtin_llrintf(p[k].x * 256), y[k] = __builtin_llrintf(p[k].y * 256);
    }
    int64_t area = (x[1] - x[0]) * (y[2] - y[0]) - (x[2] - x[0]) * (y[1] - y[0]);
    if (!area) return;
    int64_t turn = area < 0 ? -1 : 1;
    for (int k = 0; k < 3; k++) {
      int i = (k + 1) % 3, j = (k + 2) % 3;
      t.a[k] = -(y[j] - y[i]) * turn, t.b[k] = (x[j] - x[i]) * turn;
      t.c[k] = -(t.a[k] * x[i] + t.b[k] * y[i]);
      // A pixel exactly on an edge that two triangles share belongs to the one on its right or below.
      if (!(t.a[k] > 0 || (t.a[k] == 0 && t.b[k] > 0))) t.c[k] -= 1;
    }
    t.x0 = Max(r.left, (int32_t)(Min(Min(x[0], x[1]), x[2]) >> 8)), t.x1 = Min(r.right, (int32_t)(Max(Max(x[0], x[1]), x[2]) >> 8) + 1);
    t.y0 = Max(r.top, (int32_t)(Min(Min(y[0], y[1]), y[2]) >> 8)), t.y1 = Min(r.bottom, (int32_t)(Max(Max(y[0], y[1]), y[2]) >> 8) + 1);
    if (t.x0 >= t.x1 || t.y0 >= t.y1) return;
    t.originX = p[0].x, t.originY = p[0].y;
    double ax = p[1].x - p[0].x, ay = p[1].y - p[0].y, bx = p[2].x - p[0].x, by = p[2].y - p[0].y, det = ax * by - bx * ay;
    if (det == 0) return;
    auto plane = [&](double q0, double q1, double q2) {
      double u = q1 - q0, w = q2 - q0;
      return Plane{(float)q0, (float)((u * by - w * ay) / det), (float)((w * ax - u * bx) / det)};
    };
    for (int k = 0; k < 3; k++) t.weight[k] = plane(c[0]->b[k] * p[0].w, c[1]->b[k] * p[1].w, c[2]->b[k] * p[2].w), t.vertices[k] = v[k];
    t.z = plane(p[0].z, p[1].z, p[2].z), t.w = plane(p[0].w, p[1].w, p[2].w);
    t.bias = 0;
    if (biased && (r.d.bias || r.d.slopeScale)) {
      float steepest = metal::max(__builtin_fabsf(t.z.x), __builtin_fabsf(t.z.y)), unit = 0x1p-16f;
      if (r.d.depthPixel != 2) { int e; __builtin_frexpf(metal::max(metal::max(p[0].z, p[1].z), p[2].z), &e); unit = __builtin_ldexpf(1, e - 24); }
      t.bias = r.d.bias * unit + r.d.slopeScale * steepest;
      if (r.d.biasClamp > 0) t.bias = metal::min(t.bias, r.d.biasClamp); else if (r.d.biasClamp < 0) t.bias = metal::max(t.bias, r.d.biasClamp);
    }
    const TMReflection *more = r.d.vertex->more;
    t.layer = 0;
    if (more && more->layer >= 0) memcpy(&t.layer, v[0] + more->layer, 4);
    if (t.layer >= metal::max(r.d.layers, 1u)) return;
    t.front = front, t.primitive = primitive, t.pointX = t.pointY = 0, t.pointSize = 1;
    n++;
  }
  static float4 position(const uint8_t *v, const TMFunction *f) { float4 p; memcpy(&p, v + f->position, 16); return p; }

  void triangle(const uint8_t *a, const uint8_t *b, const uint8_t *c, uint32_t primitive) {
    const TMDraw &d = r.d;
    const uint8_t *v[3] = {a, b, c};
    Corner poly[12], next[12];
    int count = 3;
    for (int k = 0; k < 3; k++) poly[k] = {position(v[k], d.vertex), {k == 0 ? 1.f : 0, k == 1 ? 1.f : 0, k == 2 ? 1.f : 0}};
    // Which way it faces, also where part of it is behind the camera
    float4 p = poly[0].p, q = poly[1].p, s = poly[2].p;
    double turn = (double)p.x * ((double)q.y * s.w - (double)s.y * q.w) - (double)q.x * ((double)p.y * s.w - (double)s.y * p.w) + (double)s.x * ((double)p.y * q.w - (double)q.y * p.w);
    if (turn == 0) return;
    bool clockwise = turn < 0, front = clockwise == (d.winding == 0);
    if (d.cull == (front ? 1 : 2)) return;
    const bool clamps = d.clamps;
    auto away = [clamps](float4 at, int side) { return side == 0 ? at.w - 1e-6f : clamps && side < 3 ? 1.f : side == 1 ? at.z : side == 2 ? at.w - at.z : side == 3 ? at.w * 64 + at.x : side == 4 ? at.w * 64 - at.x : side == 5 ? at.w * 64 + at.y : at.w * 64 - at.y; };
    for (int side = 0; side < 7 && count; side++) {
      bool cut = false;
      for (int k = 0; k < count; k++) cut |= !(away(poly[k].p, side) >= 0);
      if (!cut) continue;
      int m = 0;
      for (int k = 0; k < count; k++) {
        const Corner &one = poly[k], &two = poly[(k + 1) % count];
        float e = away(one.p, side), g = away(two.p, side);
        if (e >= 0) next[m++] = one;
        if ((e >= 0) != (g >= 0)) {
          float u = e / (e - g);
          Corner c = {one.p + (two.p - one.p) * u, {}};
          for (int j = 0; j < 3; j++) c.b[j] = one.b[j] + (two.b[j] - one.b[j]) * u;
          next[m++] = c;
        }
      }
      count = m;
      for (int k = 0; k < count; k++) poly[k] = next[k];
    }
    if (d.lines) {
      for (int k = 0; k < count; k++) {
        const Corner &one = poly[k], &two = poly[(k + 1) % count];
        edge(v, one, two, front, primitive);
      }
      return;
    }
    for (int k = 2; k < count; k++) add(v, poly[0], poly[k - 1], poly[k], front, primitive, true);
  }
  // One side of a triangle that is drawn as an outline
  void edge(const uint8_t *const v[3], const Corner &a, const Corner &b, bool front, uint32_t primitive) {
    float2 s = screen(a.p).xy, e = screen(b.p).xy, way = e - s;
    float2 side = __builtin_fabsf(way.x) > __builtin_fabsf(way.y) ? float2{0, .5f} : float2{.5f, 0};
    Corner c[4] = {a, a, b, b};
    for (int k = 0; k < 4; k++) {
      float2 at = (k < 2 ? s : e) + (k & 1 ? side : -side);
      const double *view = r.d.viewport;
      c[k].p.x = (float)((at.x - view[0]) * 2 / view[2] - 1) * c[k].p.w, c[k].p.y = (float)(1 - (at.y - view[1]) * 2 / view[3]) * c[k].p.w;
    }
    add(v, c[0], c[1], c[2], front, primitive, true), add(v, c[2], c[1], c[3], front, primitive, true);
  }
  // Points and lines are two triangles in screen space.
  void box(const uint8_t *a, const uint8_t *b, const float2 at[4], const float4 &pa, const float4 &pb, float size, uint32_t primitive) {
    const uint8_t *v[3] = {a, b, b};
    const double *view = r.d.viewport;
    Corner c[4];
    for (int k = 0; k < 4; k++) {
      const float4 &p = k < 2 ? pa : pb;
      c[k] = {{(float)((at[k].x - view[0]) * 2 / view[2] - 1) * p.w, (float)(1 - (at[k].y - view[1]) * 2 / view[3]) * p.w, p.z, p.w}, {k < 2 ? 1.f : 0, k < 2 ? 0 : 1.f, 0}};
    }
    if (n + 2 > Most) flush();
    uint32_t before = n;
    add(v, c[0], c[1], c[2], true, primitive), add(v, c[2], c[1], c[3], true, primitive);
    for (; before < n; before++) list[before].pointX = at[0].x, list[before].pointY = at[0].y, list[before].pointSize = size;
  }
  void point(const uint8_t *v, uint32_t primitive) {
    float4 p = position(v, r.d.vertex);
    if (!(p.w > 0) || p.z < 0 || p.z > p.w) return;
    float size = 1;
    if (r.d.vertex->pointSize >= 0) memcpy(&size, v + r.d.vertex->pointSize, 4);
    size = metal::clamp(size, 0.f, 511.f);
    float2 s = screen(p).xy - size / 2, at[4] = {s, s + tm_make<float2>(size, 0), s + tm_make<float2>(0, size), s + size};
    box(v, v, at, p, p, size, primitive);
  }
  void line(const uint8_t *a, const uint8_t *b, uint32_t primitive) {
    float4 p = position(a, r.d.vertex), q = position(b, r.d.vertex);
    if (!(p.w > 0) || !(q.w > 0)) return;
    float2 s = screen(p).xy, e = screen(q).xy, way = e - s;
    float2 side = __builtin_fabsf(way.x) > __builtin_fabsf(way.y) ? float2{0, .5f} : float2{.5f, 0};
    float2 at[4] = {s - side, s + side, e - side, e + side};
    box(a, b, at, p, q, 1, primitive);
  }
};

}  // namespace
void tm_attribute_value(uint32_t format, const uint8_t *p, float out[4]) {
  int32_t *whole = (int32_t *)out;
  out[0] = out[1] = out[2] = 0, out[3] = 1;
  auto get = [&](auto zero, int n, float most) {
    typedef decltype(zero) T;
    T t[4];
    memcpy(t, p, sizeof(T) * n);
    if (most) for (int i = 0; i < n; i++) out[i] = metal::max((float)t[i] / most, -1.f);
    else { whole[3] = 1; for (int i = 0; i < n; i++) whole[i] = (int32_t)t[i]; }
  };
  uint32_t v;
  switch (format) {
    case 1: case 2: case 3: return get(uint8_t(), format + 1, 0);
    case 4: case 5: case 6: return get(int8_t(), format - 2, 0);
    case 7: case 8: case 9: return get(uint8_t(), format - 5, 255);
    case 10: case 11: case 12: return get(int8_t(), format - 8, 127);
    case 13: case 14: case 15: return get(uint16_t(), format - 11, 0);
    case 16: case 17: case 18: return get(int16_t(), format - 14, 0);
    case 19: case 20: case 21: return get(uint16_t(), format - 17, 65535);
    case 22: case 23: case 24: return get(int16_t(), format - 20, 32767);
    case 25: case 26: case 27: { uint16_t h[4]; memcpy(h, p, (format - 23) * 2); for (uint32_t i = 0; i < format - 23; i++) out[i] = metal::tm_from_half(h[i]); return; }
    case 28: case 29: case 30: case 31: memcpy(out, p, (format - 27) * 4); return;
    case 32: case 33: case 34: case 35: return get(int32_t(), format - 31, 0);
    case 36: case 37: case 38: case 39: return get(uint32_t(), format - 35, 0);
    case 40: memcpy(&v, p, 4); for (int i = 0; i < 4; i++) { int bits = i == 3 ? 2 : 10; int32_t n = (int32_t)(v << (32 - i * 10 - bits)) >> (32 - bits); out[i] = metal::max(n / (i == 3 ? 1.f : 511.f), -1.f); } return;
    case 41: memcpy(&v, p, 4); for (int i = 0; i < 4; i++) out[i] = i == 3 ? (v >> 30) / 3.f : (v >> i * 10 & 1023) / 1023.f; return;
    case 42: for (int i = 0; i < 4; i++) out[i == 3 ? 3 : 2 - i] = p[i] / 255.f; return;
    case 45: return get(uint8_t(), 1, 0);
    case 46: return get(int8_t(), 1, 0);
    case 47: return get(uint8_t(), 1, 255);
    case 48: return get(int8_t(), 1, 127);
    case 49: return get(uint16_t(), 1, 0);
    case 50: return get(int16_t(), 1, 0);
    case 51: return get(uint16_t(), 1, 65535);
    case 52: return get(int16_t(), 1, 32767);
    case 53: { uint16_t h; memcpy(&h, p, 2); out[0] = metal::tm_from_half(h); return; }
    case 54: case 55: { float4 c = metal::tm_load(p, format == 54 ? 92 : 93, 0); memcpy(out, &c, 16); return; }
  }
}
namespace {
void Attributes(const TMDraw *d, TMArguments &a, uint32_t vertex, uint32_t instance, float (*out)[4]) {
  for (int i = 0; i < TMBuffers; i++) {
    const auto &at = d->attributes[i];
    if (!at.used) continue;
    a.vertices[i] = out[i];
    out[i][0] = out[i][1] = out[i][2] = 0, out[i][3] = 1;
    const uint8_t *p = (const uint8_t *)a.buffers[at.buffer];
    if (!p) continue;
    uint32_t n = at.step == 0 ? 0 : at.step == 2 ? d->instanceStart + instance / Max(at.rate, 1u) : vertex;
    p += (size_t)n * at.stride + at.offset;
    if (at.format >= 28 && at.format <= 31) memcpy(out[i], p, (at.format - 27) * 4); else tm_attribute_value(at.format, p, out[i]);
  }
}

// Threads that wait for each other
struct Fibers {
  ucontext_t main, *all;
  uint32_t now, count;
  bool *done;
  void (*body)(void *, uint32_t);
  void *context;
};
thread_local Fibers *Running;
void Enter() { Fibers *f = Running; f->body(f->context, f->now); f->done[f->now] = true; swapcontext(&f->all[f->now], &f->main); }
void Yield() { Fibers *f = Running; if (f) swapcontext(&f->all[f->now], &f->main); }
void RunFibers(void (*body)(void *, uint32_t), void *context, uint32_t count) {
  enum { Stack = 256 * 1024 };
  char *stacks = (char *)mmap(nullptr, (size_t)Stack * count, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANONYMOUS | MAP_NORESERVE, -1, 0);
  if (stacks == MAP_FAILED) return;
  Fibers f{{}, (ucontext_t *)calloc(count, sizeof(ucontext_t)), 0, count, (bool *)calloc(count, 1), body, context};
  Running = &f;
  for (uint32_t i = 0; i < count; i++) {
    getcontext(&f.all[i]);
    f.all[i].uc_stack.ss_sp = stacks + (size_t)Stack * i, f.all[i].uc_stack.ss_size = Stack, f.all[i].uc_link = &f.main;
    makecontext(&f.all[i], Enter, 0);
  }
  for (bool left = true; left;) {
    left = false;
    for (f.now = 0; f.now < count; f.now++) if (!f.done[f.now]) { swapcontext(&f.main, &f.all[f.now]); left |= !f.done[f.now]; }
  }
  Running = nullptr;
  free(f.all), free(f.done);
  munmap(stacks, (size_t)Stack * count);
}
}  // namespace

void tm_draw(const TMDraw *d, const uint32_t *indices, uint32_t start, uint32_t count, uint32_t instances) {
  if (!count || !d->vertex || !d->samples || d->samples > TMSamples) return;
  uint32_t first = start, n = count, size = Max(d->vertex->resultSize, 16u);
  if (indices) {
    uint32_t lo = UINT32_MAX, hi = 0;
    for (uint32_t i = 0; i < count; i++) if (indices[i] != UINT32_MAX) lo = Min(lo, indices[i]), hi = Max(hi, indices[i]);
    if (lo > hi) return;
    first = lo, n = hi - lo + 1;
    if (n > 1u << 24) return;
  }
  size = (size + 15) & ~15u;
  // Small shapes many times over, such as particles, are collected, so that all cores draw them.
  const uint32_t together = Min(instances, Max(4096u / n, 1u));
  uint8_t *results = nullptr;
  if (!together || posix_memalign((void **)&results, 64, (size_t)size * n * together)) return;
  Assembler all(*d);
  for (uint32_t begun = 0; begun < instances; begun += together) {
    const uint32_t copies = Min(together, instances - begun), piece = 256, total = n * copies;
    Parallel(total > 1024 ? (total + piece - 1) / piece : 1, [&](uint32_t k) {
      uint32_t a = total > 1024 ? k * piece : 0, b = total > 1024 ? Min(total, a + piece) : total;
      TMArguments given = *d->vertexArguments;
      given.vertexBase = d->vertexStart, given.instanceBase = d->instanceStart;
      float set[TMBuffers][4];
      for (uint32_t i = a; i < b; i++) {
        const uint32_t instance = begun + i / n, vertex = first + i % n;
        Attributes(d, given, vertex, instance, set);
        d->vertex->vertex(&given, vertex, d->instanceStart + instance, results + (size_t)size * i);
      }
    });
    if (d->vertex->position < 0) continue;  // it only writes to buffers
    for (uint32_t copy = 0; copy < copies; copy++) {
      auto v = [&](uint32_t i) { return results + (size_t)size * ((size_t)n * copy + (indices ? indices[i] - first : i)); };
      switch (d->primitive) {
        case 0: for (uint32_t i = 0; i < count; i++) all.point(v(i), i); break;
        case 1: for (uint32_t i = 0; i + 1 < count; i += 2) all.line(v(i), v(i + 1), i / 2); break;
        case 2: for (uint32_t i = 0; i + 1 < count; i++) all.line(v(i), v(i + 1), i); break;
        case 3: for (uint32_t i = 0; i + 2 < count; i += 3) all.triangle(v(i), v(i + 1), v(i + 2), i / 3); break;
        default:
          for (uint32_t i = 0, k = 0; i + 2 < count; i++) {
            if (indices && indices[i + 2] == UINT32_MAX) { i += 2, k = 0; continue; }  // starts a new strip
            if (k++ & 1) all.triangle(v(i), v(i + 2), v(i + 1), i); else all.triangle(v(i), v(i + 1), v(i + 2), i);
          }
      }
    }
    all.flush();
  }
  free(results);
}

void tm_dispatch(const TMFunction *f, TMArguments *a, const uint32_t groups[3], const uint32_t size[3], const uint32_t threads[3]) {
  uint64_t n = (uint64_t)groups[0] * groups[1] * groups[2];
  if (!f || !f->kernel || !n || !size[0] || !size[1] || !size[2]) return;
  a->fibers = RunFibers, a->yield = Yield;
  uint32_t rows = groups[1] * groups[2];
  uint32_t per = rows >= 16 ? 1 : 8, pieces = (groups[0] + per - 1) / per;  // few rows: split them too
  if (rows >= 16) per = groups[0], pieces = 1;
  Parallel(rows * pieces, [&](uint32_t k) {
    uint32_t row = k / pieces, from = k % pieces * per;
    for (uint32_t x = from; x < Min(from + per, groups[0]); x++) {
      uint32_t group[3] = {x, row % groups[1], row / groups[1]};
      f->kernel(a, group, size, groups, threads);
    }
  });
}

void tm_row(const TMTexture *t, uint32_t l, uint32_t x, uint32_t y, float *rgba, uint32_t n, int write) {
  uint8_t *row = t->bytes[l] + (size_t)y * t->stride[l]; float4 c;
  if (Rows(t->format)) { row += (size_t)x * Bytes(t->format); if (write) StoreRow(row, t->format, (int)n, rgba); else LoadRow(row, t->format, (int)n, rgba); return; }
  if (write) for (uint32_t i = 0; i < n; i++) memcpy(&c, rgba + i * 4, 16), metal::tm_store(row, t->format, x + i, c);
  else for (uint32_t i = 0; i < n; i++) c = metal::tm_load(row, t->format, x + i), memcpy(rgba + i * 4, &c, 16);
}

void tm_mipmap(const TMTexture *t, uint32_t l) {
  const uint32_t w = t->width[l], h = t->height[l], deep = t->volume ? Max(1u, t->depth >> l) : 1, planes = t->volume ? Max(1u, t->depth >> (l + 1)) : 1;
  for (uint32_t z = 0; z < planes; z++) {
    const uint8_t *from[2] = {t->bytes[l] + (size_t)Min(z * 2, deep - 1) * h * t->stride[l], t->bytes[l] + (size_t)Min(z * 2 + 1, deep - 1) * h * t->stride[l]};
    uint8_t *to = t->bytes[l + 1] + (size_t)z * t->height[l + 1] * t->stride[l + 1];
    const int both = deep > 1 ? 2 : 1;
    Parallel((t->height[l + 1] + 15) / 16, [&](uint32_t band) {
      for (uint32_t y = band * 16; y < Min(band * 16 + 16, t->height[l + 1]); y++) for (uint32_t x = 0; x < t->width[l + 1]; x++) {
        uint32_t x0 = Min(x * 2, w - 1), x1 = Min(x * 2 + 1, w - 1), y0 = Min(y * 2, h - 1), y1 = Min(y * 2 + 1, h - 1);
        float4 c = 0;
        for (int k = 0; k < both; k++) {
          const uint8_t *a = from[k] + y0 * t->stride[l], *b = from[k] + y1 * t->stride[l];
          c += metal::tm_load(a, t->format, x0) + metal::tm_load(a, t->format, x1) + metal::tm_load(b, t->format, x0) + metal::tm_load(b, t->format, x1);
        }
        metal::tm_store(to + y * t->stride[l + 1], t->format, x, c * (.25f / both));
      }
    });
  }
}
// Rows that nothing was drawn in have one color, given as a chunk of pixels.
static void Resolve(const TMTexture *planes, uint32_t samples, const TMTexture *out, uint32_t l, const uint8_t *begun, const uint8_t *chunk) {
  uint32_t w = Min(planes->width[0], out->width[l]), h = Min(planes->height[0], out->height[l]);
  Parallel((h + 15) / 16, [&](uint32_t band) {
    const uint32_t format = out->format;
    const bool rows = Rows(format) && planes->format == format;
    const int bytes = Bytes(format);
    for (uint32_t y = band * 16; y < Min(band * 16 + 16, h); y++) for (uint32_t x = 0, n; x < w; x += n) {
      if (begun && !begun[y]) { n = Min(w - x, (uint32_t)TMRows::Chunk), __builtin_memcpy(out->bytes[l] + y * out->stride[l] + (size_t)x * bytes, chunk, (size_t)n * bytes); continue; }
      n = rows ? Min(w - x, 32u) : 1;
      if (rows) {
        const uint8_t *first = planes->bytes[0] + y * planes->stride[0] + x * bytes;
        uint8_t *to = out->bytes[l] + y * out->stride[l] + x * bytes;
        bool same = true;  // mostly, as only edges differ
        for (uint32_t s = 1; s < samples && same; s++) same = !__builtin_memcmp(first, planes[s].bytes[0] + y * planes[s].stride[0] + x * bytes, n * bytes);
        if (same) { __builtin_memcpy(to, first, n * bytes); continue; }
        alignas(32) float sum[32 * 4], one[32 * 4];
        LoadRow(first, format, n, sum);
        for (uint32_t s = 1; s < samples; s++) { LoadRow(planes[s].bytes[0] + y * planes[s].stride[0] + x * bytes, format, n, one); for (uint32_t i = 0; i < n * 4; i++) sum[i] += one[i]; }
        for (uint32_t i = 0; i < n * 4; i++) sum[i] *= 1.f / samples;
        StoreRow(to, format, n, sum);
        continue;
      }
      float4 c = 0;
      for (uint32_t s = 0; s < samples; s++) c += metal::tm_load(planes[s].bytes[0] + y * planes[s].stride[0], planes[s].format, x);
      metal::tm_store(out->bytes[l] + y * out->stride[l], out->format, x, c / (float)samples);
    }
  });
}
void tm_resolve(const TMTexture *planes, uint32_t samples, const TMTexture *out, uint32_t l) { Resolve(planes, samples, out, l, nullptr, nullptr); }
void tm_rows_begin(TMDraw *d) {
  d->rows = nullptr;
  if (d->layers > 1 || !d->height || !d->width) return;
  auto *r = (TMRows *)calloc(1, sizeof(TMRows));
  if (r && !(r->begun = (uint8_t *)calloc(1, d->height))) free(r), r = nullptr;
  d->rows = r;
}
void tm_clear_target(const TMDraw *d, uint32_t k, const double c[4]) {
  const TMTexture &p = d->targets[k].planes[0];
  if (d->rows && p.levels && Rows(p.format) && p.width[0] == d->width && p.height[0] == d->height) {
    uint8_t *some = d->rows->colors[k];
    const int bytes = Bytes(p.format);
    metal::tm_store(some, p.format, 0, float4{(float)c[0], (float)c[1], (float)c[2], (float)c[3]});
    for (int i = bytes; i < TMRows::Chunk * bytes; i++) some[i] = some[i - bytes];
    d->rows->clears[k] = 1;
    return;
  }
  for (uint32_t s = 0; s < d->samples; s++) for (uint32_t l = 0; l < d->layers || !l; l++) {
    TMTexture t = d->targets[k].planes[s];
    t.bytes[0] += l * t.slice;
    tm_clear(&t, 0, c);
  }
}
void tm_resolve_target(const TMDraw *d, uint32_t k, const TMTexture *planes, const TMTexture *out) {
  const TMRows *r = d->rows;
  if (!r || !r->clears[k] || out->format != planes->format) {
    if (r && r->clears[k]) Parallel((d->height + 63) / 64, [&](uint32_t band) { for (uint32_t y = band * 64; y < Min(band * 64 + 64, d->height); y++) if (!r->begun[y]) ClearLate(*d, y, 1u << k, false); });
    tm_resolve(planes, d->samples, out, 0);
    return;
  }
  Resolve(planes, d->samples, out, 0, r->begun, r->colors[k]);
}
void tm_rows_end(TMDraw *d, uint32_t targets, int depth) {
  TMRows *r = d->rows;
  if (!r) return;
  uint32_t left = 0;
  for (uint32_t k = 0; k < TMTargets; k++) if (!r->clears[k]) targets &= ~(1u << k);
  if (targets || (depth && (r->clearsDepth || r->clearsStencil))) {
    for (uint32_t y = 0; y < d->height; y++) left += !r->begun[y];
    if (left) Parallel((d->height + 63) / 64, [&](uint32_t band) { for (uint32_t y = band * 64; y < Min(band * 64 + 64, d->height); y++) if (!r->begun[y]) ClearLate(*d, y, targets, depth != 0); });
  }
  free(r->begun), free(r);
  d->rows = nullptr;
}
void tm_clear_depth(const TMDraw *d, const double *depth, const uint8_t *stencil) {
  if (d->rows) {
    if (depth) d->rows->depth = *depth, d->rows->clearsDepth = 1;
    if (stencil) d->rows->stencil = *stencil, d->rows->clearsStencil = 1;
    return;
  }
  const uint32_t layers = Max(d->layers, 1u), bands = (d->height + 63) / 64;
  Parallel(d->samples * layers * bands, [&](uint32_t part) {
    const uint32_t s = part % d->samples, l = part / d->samples % layers, first = part / d->samples / layers * 64;
    for (uint32_t y = first; y < Min(first + 64, d->height); y++) ClearRow(*d, s, l, y, depth, stencil);
  });
}
void tm_clear(const TMTexture *t, uint32_t l, const double c[4]) {
  float4 v = {(float)c[0], (float)c[1], (float)c[2], (float)c[3]};
  if (Rows(t->format)) {
    const int bytes = Bytes(t->format);
    alignas(16) uint8_t some[64 * 16];
    metal::tm_store(some, t->format, 0, v);
    for (int i = bytes; i < 64 * bytes; i++) some[i] = some[i - bytes];
    Parallel((t->height[l] + 63) / 64, [&](uint32_t band) {
      for (uint32_t y = band * 64; y < Min(band * 64 + 64, t->height[l]); y++) for (uint32_t x = 0; x < t->width[l]; x += 64)
        __builtin_memcpy(t->bytes[l] + y * t->stride[l] + (size_t)x * bytes, some, Min(t->width[l] - x, 64u) * bytes);
    });
    return;
  }
  for (uint32_t y = 0; y < t->height[l]; y++) for (uint32_t x = 0; x < t->width[l]; x++) metal::tm_store(t->bytes[l] + y * t->stride[l], t->format, x, v);
}
