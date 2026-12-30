// The parts of the shader library that every compiled file needs once. metalc adds them.
#pragma once
#include "tapsim_metal_stdlib.h"
// See tapsim_metal_eight.h.
typedef void (*TMEight)(const TMEffectSpan *, volatile int *, float *);
typedef void (*TMOrdinary)(const TMEffectSpan *, float *);
extern "C" void tm_rows(TMEight, TMOrdinary, const TMEffectSpan *, float *);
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
}  // namespace metal
