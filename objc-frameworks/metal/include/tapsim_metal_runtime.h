// The parts of the shader library that every compiled file needs once. metalc adds them.
#pragma once
#include "tapsim_metal_stdlib.h"
#if !__is_identifier(__declspec)
#include "tapsim_metal_describe.h"
#endif
// See tapsim_metal_eight.h.
typedef void (*TMEight)(const TMEffectSpan *, volatile int *, float *);
typedef void (*TMOrdinary)(const TMEffectSpan *, float *);
extern "C" void tm_rows(TMEight, TMOrdinary, const TMEffectSpan *, float *);
typedef void (*TMEightFragments)(const TMArguments *, const TMSpan *, volatile int *, float *, uint8_t *, bool quads);
typedef void (*TMOrdinaryFragments)(const TMArguments *, const TMSpan *, float *, float *, uint8_t *);
typedef void (*TMEightThreads)(const TMArguments *, const uint32_t *group, const uint32_t *size, const uint32_t *groups, const uint32_t *threads, const uint32_t *p, const uint32_t *at, uint32_t count, volatile int *);
extern "C" uint32_t tm_threads8(TMEightThreads, void (*one)(void *, uint32_t), void *, const TMArguments *, const uint32_t *, const uint32_t *, const uint32_t *, const uint32_t *, const uint32_t *, const uint32_t *, uint32_t first, uint32_t count);
extern "C" void tm_fragments(TMEightFragments, TMOrdinaryFragments, const TMArguments *, const TMSpan *, float *, float *, uint8_t *, int targets, bool quads, bool lazily = false);
extern "C" __attribute__((noreturn)) void tm_leave();
namespace metal {
static float tm_from_half(uint16_t h) {
  uint32_t sign = (uint32_t)(h & 0x8000) << 16, e = h >> 10 & 31, m = h & 1023;
  if (e == 0) { float f = m * 0x1p-24f; return sign ? -f : f; }
  return as_type<float>(sign | (e == 31 ? 0x7f800000 : (e + 112) << 23) | m << 13);
}
static uint16_t tm_to_half(float f) {
  uint32_t u = as_type<uint32_t>(f), sign = u >> 16 & 0x8000, a = u & 0x7fffffff;
  if (a >= 0x7f800000) return sign | 0x7c00 | (a > 0x7f800000 ? 0x200 : 0);
  if (a >= 0x477ff000) return sign | 0x7c00;
  if (a < 0x38800000) return sign | (uint16_t)__builtin_lrintf(as_type<float>(a) * 0x1p24f);
  uint32_t r = a - 0x38000000, half = r >> 13, rest = r & 0x1fff;
  return sign | (uint16_t)(half + (rest > 0x1000 || (rest == 0x1000 && (half & 1))));
}
static float tm_to_srgb(float v) { return v <= 0.0031308f ? v * 12.92f : 1.055f * __builtin_powf(v, 1 / 2.4f) - 0.055f; }
static float4 tm_sample(const TMTexture *t, const TMSampler &s, float2 at, float lod) {
  if (!t) return 0;
  int l = s.mip && lod > 0 ? (int)(lod + 0.5f) : 0;
  if (l >= (int)t->levels) l = t->levels - 1;
  const int w = t->width[l], h = t->height[l];
  if (!s.pixels) at *= float2{(float)w, (float)h};
  at = fmin(fmax(at, (float2)-1e6f), (float2)1e6f);
  auto pixel = [&](int x, int y) -> float4 {
    x = tm_wrap(x, w, s.s), y = tm_wrap(y, h, s.t);
    if (x < 0 || y < 0) return s.s == 5 && s.border ? s.border == 1 ? float4{0, 0, 0, 1} : float4{1, 1, 1, 1} : float4{0, 0, 0, 0};
    return tm_load(t->bytes[l] + (size_t)y * t->stride[l], t->format, x);
  };
  if (!(lod > 0 ? s.min : s.mag)) return pixel((int)__builtin_floorf(at.x), (int)__builtin_floorf(at.y));
  at -= 0.5f;
  float2 base = floor(at), f = at - base;
  int x = (int)base.x, y = (int)base.y;
  float4 top = mix(pixel(x, y), pixel(x + 1, y), (float4)f.x), low = mix(pixel(x, y + 1), pixel(x + 1, y + 1), (float4)f.x);
  return mix(top, low, (float4)f.y);
}
static float4 tm_border(const TMSampler &s) { return s.border == 1 ? float4{0, 0, 0, 1} : s.border == 2 ? float4{1, 1, 1, 1} : float4{0, 0, 0, 0}; }
// Volumes with one channel, such as scans: shaders read them hundreds of times for a pixel. False where the slow way has to do it.
template <typename T, typename Number>
__attribute__((always_inline)) static inline float tm_eight_around(const uint8_t *base, size_t row, size_t sheet, const int x[2], const int y[2], const int z[2], float3 f, Number number) {
  const T *a = (const T *)(base + z[0] * sheet + y[0] * row), *b = (const T *)(base + z[0] * sheet + y[1] * row), *c = (const T *)(base + z[1] * sheet + y[0] * row), *e = (const T *)(base + z[1] * sheet + y[1] * row);
  float4 left = {number(a[x[0]]), number(b[x[0]]), number(c[x[0]]), number(e[x[0]])}, right = {number(a[x[1]]), number(b[x[1]]), number(c[x[1]]), number(e[x[1]])};
  float4 v = left + (right - left) * f.x;
  float near = v.x + (v.y - v.x) * f.y, far = v.z + (v.w - v.z) * f.y;
  return near + (far - near) * f.z;
}
static bool tm_look_volume(const TMTexture *t, const TMSampler &s, const uint8_t *base, int w, int h, int d, int l, int x, int y, int z, float3 f, float &out) {
  const int xs[2] = {tm_wrap(x, w, s.s), tm_wrap(x + 1, w, s.s)}, ys[2] = {tm_wrap(y, h, s.t), tm_wrap(y + 1, h, s.t)}, zs[2] = {tm_wrap(z, d, s.r), tm_wrap(z + 1, d, s.r)};
  if ((xs[0] | xs[1] | ys[0] | ys[1] | zs[0] | zs[1]) < 0) return false;
  const size_t row = t->stride[l], sheet = row * h;
  auto same = [](auto v) { return (float)v; };
  switch (t->format) {
    case 10: out = tm_eight_around<uint8_t>(base, row, sheet, xs, ys, zs, f, [](uint8_t v) { return tm_un8(v); }); return true;
    case 20: out = tm_eight_around<uint16_t>(base, row, sheet, xs, ys, zs, f, [](uint16_t v) { return v / 65535.f; }); return true;
    case 23: out = tm_eight_around<uint16_t>(base, row, sheet, xs, ys, zs, f, same); return true;
    case 24: out = tm_eight_around<int16_t>(base, row, sheet, xs, ys, zs, f, same); return true;
    case 25: out = tm_eight_around<uint16_t>(base, row, sheet, xs, ys, zs, f, [](uint16_t v) { return tm_from_half(v); }); return true;
    case 55: out = tm_eight_around<float>(base, row, sheet, xs, ys, zs, f, same); return true;
    default: return false;
  }
}
// One level. `at` is in its pixels.
static float4 tm_look_level(const TMTexture *t, const TMSampler &s, float3 at, uint32_t slice, int l, bool smooth, int3 offset) {
  const int w = t->width[l], h = t->height[l], d = t->volume ? metal::max(1, (int)(t->depth >> l)) : 1;
  const uint8_t *base = t->bytes[l] + slice * t->slice;
  auto pixel = [&](int x, int y, int z) -> float4 {
    x = tm_wrap(x + offset.x, w, s.s), y = tm_wrap(y + offset.y, h, s.t), z = d > 1 ? tm_wrap(z + offset.z, d, s.r) : 0;
    if (x < 0 || y < 0 || z < 0) return s.s == 5 || s.t == 5 || s.r == 5 ? tm_border(s) : float4{0, 0, 0, 0};
    return tm_load(base + ((size_t)z * h + y) * t->stride[l], t->format, x);
  };
  if (!smooth) return pixel((int)__builtin_floorf(at.x), (int)__builtin_floorf(at.y), (int)__builtin_floorf(at.z));
  at -= 0.5f;
  float3 low = floor(at), f = at - low;
  int x = (int)low.x, y = (int)low.y, z = (int)low.z;
  if (d > 1) {
    float one;
    if (tm_look_volume(t, s, base, w, h, d, l, x + offset.x, y + offset.y, z + offset.z, f, one)) return {one, 0, 0, 1};
  }
  auto plane = [&](int z) { return mix(mix(pixel(x, y, z), pixel(x + 1, y, z), (float4)f.x), mix(pixel(x, y + 1, z), pixel(x + 1, y + 1, z), (float4)f.x), (float4)f.y); };
  return d > 1 ? mix(plane(z), plane(z + 1), (float4)f.z) : plane(0);
}
static float tm_clamp_detail(const TMTexture *t, const TMSampler &s, float lod) {
  lod = metal::max(lod, s.lodMin / 128.f);
  if (s.lodMax) lod = metal::min(lod, (s.lodMax - 1) / 128.f);
  return metal::clamp(lod, -16.f, (float)(t->levels - 1));
}
static float4 tm_look(const TMTexture *t, const TMSampler &s, float3 at, uint32_t slice, float lod, int3 offset) {
  if (!t || !t->levels || slice >= metal::max(1u, t->slices)) return 0;
  lod = metal::max(lod, s.lodMin / 128.f);
  const bool smooth = lod > 0 ? s.min : s.mag;
  lod = s.mip ? metal::max(tm_clamp_detail(t, s, lod), 0.f) : 0;
  at = fmin(fmax(at, (float3)-1e6f), (float3)1e6f);
  auto level = [&](int l) {
    float3 size = s.pixels ? (float3)1.f : float3{(float)t->width[l], (float)t->height[l], (float)metal::max(1u, t->depth >> l)};
    return tm_look_level(t, s, at * size, slice, l, smooth, offset);
  };
  if (s.mip == 2) {
    int l = (int)lod;
    float f = lod - l;
    float4 c = level(l);
    return tm_swizzle(t, f > 0 && l + 1 < (int)t->levels ? mix(c, level(l + 1), (float4)f) : c);
  }
  return tm_swizzle(t, level((int)(lod + 0.5f)));
}
static bool tm_passes(uint32_t how, float a, float b) {
  switch (how) { case 0: return false; case 1: return a < b; case 2: return a == b; case 3: return a <= b; case 4: return a > b; case 5: return a != b; case 6: return a >= b; default: return true; }
}
// The four pixels around a place: left above, right above, left below, right below
static void tm_four(const TMTexture *t, const TMSampler &s, float2 at, uint32_t slice, int l, int3 offset, float4 out[4], float2 &f) {
  const int w = t->width[l], h = t->height[l];
  if (!s.pixels) at *= float2{(float)w, (float)h};
  at = fmin(fmax(at, (float2)-1e6f), (float2)1e6f) - 0.5f;
  float2 low = floor(at);
  f = at - low;
  for (int k = 0; k < 4; k++) {
    int x = tm_wrap((int)low.x + (k & 1) + offset.x, w, s.s), y = tm_wrap((int)low.y + (k >> 1) + offset.y, h, s.t);
    out[k] = x < 0 || y < 0 ? tm_border(s) : tm_load(t->bytes[l] + slice * t->slice + (size_t)y * t->stride[l], t->format, x);
  }
}
static float tm_look_compare(const TMTexture *t, const TMSampler &s, float2 at, uint32_t slice, float lod, int3 offset, float reference) {
  if (!t || !t->levels || slice >= metal::max(1u, t->slices)) return 0;
  const int l = s.mip ? (int)metal::max(tm_clamp_detail(t, s, lod) + 0.5f, 0.f) : 0;
  if (!s.mag) {
    float3 size = s.pixels ? (float3)1.f : float3{(float)t->width[l], (float)t->height[l], 1};
    return tm_passes(s.compare, reference, tm_look_level(t, s, float3{at.x, at.y, 0} * size, slice, l, false, offset).x);
  }
  float4 four[4];
  float2 f;
  tm_four(t, s, at, slice, l, offset, four, f);
  float v[4];
  for (int k = 0; k < 4; k++) v[k] = tm_passes(s.compare, reference, four[k].x);
  float top = v[0] + (v[1] - v[0]) * f.x, low = v[2] + (v[3] - v[2]) * f.x;
  return top + (low - top) * f.y;
}
static float4 tm_look_gather(const TMTexture *t, const TMSampler &s, float2 at, uint32_t slice, int3 offset, int component) {
  if (!t || !t->levels || slice >= metal::max(1u, t->slices)) return 0;
  float4 four[4];
  float2 f;
  tm_four(t, s, at, slice, 0, offset, four, f);
  return {four[2][component], four[3][component], four[1][component], four[0][component]};
}
static float4 tm_look_gather_compare(const TMTexture *t, const TMSampler &s, float2 at, uint32_t slice, int3 offset, float reference) {
  const float4 v = tm_look_gather(t, s, at, slice, offset, 0);
  return {(float)tm_passes(s.compare, reference, v.x), (float)tm_passes(s.compare, reference, v.y), (float)tm_passes(s.compare, reference, v.z), (float)tm_passes(s.compare, reference, v.w)};
}
static uint32_t tm_cube(float3 v, float2 &at) {
  const float3 a = fabs(v);
  uint32_t face;
  float s, t, most;
  if (a.x >= a.y && a.x >= a.z) face = v.x < 0, most = a.x, s = v.x < 0 ? v.z : -v.z, t = -v.y;
  else if (a.y >= a.z) face = v.y < 0 ? 3 : 2, most = a.y, s = v.x, t = v.y < 0 ? -v.z : v.z;
  else face = v.z < 0 ? 5 : 4, most = a.z, s = v.z < 0 ? -v.x : v.x, t = -v.y;
  most = most > 0 ? 0.5f / most : 0;
  at = {s * most + 0.5f, t * most + 0.5f};
  return face;
}
}  // namespace metal
