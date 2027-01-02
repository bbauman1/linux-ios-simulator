// What Core Image's kernels are given, and the functions it has for them. metalc gives its names to what stands here:
// coreimage::sampler is tm_ci_sampler, and sample_t a float4. Places are in the picture's pixels, with y upwards.
#pragma once
#include <metal_stdlib>

typedef metal::float4 tm_ci_sample;
typedef metal::half4 tm_ci_sample_h;

inline metal::float4 tm_ci_read(device const metal::float4 *pixels, metal::int4 held, int x, int y) {
  x -= held.x; y -= held.y;
  int column = metal::clamp(x, 0, metal::max(held.z - 1, 0)), row = metal::clamp(y, 0, metal::max(held.w - 1, 0));
  return pixels[row * held.z + column] * (column == x && row == y && held.z > 0 ? 1.0 : 0.0);
}
struct tm_ci_destination {
  metal::float2 at;
  metal::float2 coord() const { return at; }
};
struct tm_ci_sampler {
  device const metal::float4 *pixels;  // rows from the bottom one
  metal::int4 held;                    // x, y, width and height of those
  metal::float4 whole;                 // the picture's extent
  metal::float2 at;
  float nearest;  // 1 or 0
  // Without branches, so that it runs for eight pixels at a time. There is always at least one pixel.
  metal::float4 pixel(int x, int y) const { return tm_ci_read(pixels, held, x, y); }
  metal::float4 sample(metal::float2 p) const {
    p = metal::clamp(p, metal::float2(-1e6), metal::float2(1e6));
    p = metal::mix(p, metal::floor(p) + 0.5, nearest);
    metal::float2 q = p - 0.5, f = metal::floor(q), s = q - f;
    int x = int(f.x), y = int(f.y);
    return metal::mix(metal::mix(pixel(x, y), pixel(x + 1, y), s.x), metal::mix(pixel(x, y + 1), pixel(x + 1, y + 1), s.x), s.y);
  }
  metal::float2 transform(metal::float2 p) const { return p; }
  metal::float2 coord() const { return at; }
  metal::float4 extent() const { return whole; }
  metal::float2 origin() const { return whole.xy; }
  metal::float2 size() const { return whole.zw; }
};
inline metal::float4 tm_ci_premultiply(metal::float4 c) { return metal::float4(c.xyz * c.w, c.w); }
inline metal::float4 tm_ci_unpremultiply(metal::float4 c) { return c.w > 0.0 ? metal::float4(c.xyz / c.w, c.w) : c; }
inline float tm_ci_light(float v) { float a = metal::abs(v); return metal::sign(v) * (a <= 0.04045 ? a / 12.92 : metal::pow((a + 0.055) / 1.055, 2.4)); }
inline float tm_ci_curve(float v) { float a = metal::abs(v); return metal::sign(v) * (a <= 0.0031308 ? a * 12.92 : 1.055 * metal::pow(a, 1.0 / 2.4) - 0.055); }
inline metal::float3 tm_ci_srgb_to_linear(metal::float3 c) { return metal::float3(tm_ci_light(c.x), tm_ci_light(c.y), tm_ci_light(c.z)); }
inline metal::float3 tm_ci_linear_to_srgb(metal::float3 c) { return metal::float3(tm_ci_curve(c.x), tm_ci_curve(c.y), tm_ci_curve(c.z)); }
inline metal::float4 tm_ci_srgb_to_linear(metal::float4 c) {
  c = tm_ci_unpremultiply(c);
  return tm_ci_premultiply(metal::float4(tm_ci_light(c.x), tm_ci_light(c.y), tm_ci_light(c.z), c.w));
}
inline metal::float4 tm_ci_linear_to_srgb(metal::float4 c) {
  c = tm_ci_unpremultiply(c);
  return tm_ci_premultiply(metal::float4(tm_ci_curve(c.x), tm_ci_curve(c.y), tm_ci_curve(c.z), c.w));
}
inline metal::float2 tm_ci_sincos(float a) { return metal::float2(metal::sin(a), metal::cos(a)); }
inline metal::float2 tm_ci_cossin(float a) { return metal::float2(metal::cos(a), metal::sin(a)); }
inline float tm_ci_compare(float x, float y, float z) { return x < 0.0 ? y : z; }
inline metal::float2 tm_ci_compare(metal::float2 x, metal::float2 y, metal::float2 z) { return metal::float2(x.x < 0.0 ? y.x : z.x, x.y < 0.0 ? y.y : z.y); }
inline metal::float3 tm_ci_compare(metal::float3 x, metal::float3 y, metal::float3 z) { return metal::float3(x.x < 0.0 ? y.x : z.x, x.y < 0.0 ? y.y : z.y, x.z < 0.0 ? y.z : z.z); }
inline metal::float4 tm_ci_compare(metal::float4 x, metal::float4 y, metal::float4 z) {
  return metal::float4(x.x < 0.0 ? y.x : z.x, x.y < 0.0 ? y.y : z.y, x.z < 0.0 ? y.z : z.z, x.w < 0.0 ? y.w : z.w);
}
// The same under the names of the older language
inline metal::float4 sample(tm_ci_sampler s, metal::float2 p) { return s.sample(p); }
inline metal::float2 samplerTransform(tm_ci_sampler s, metal::float2 p) { return p; }
inline metal::float2 samplerCoord(tm_ci_sampler s) { return s.at; }
inline metal::float4 samplerExtent(tm_ci_sampler s) { return s.whole; }
inline metal::float2 samplerOrigin(tm_ci_sampler s) { return s.whole.xy; }
inline metal::float2 samplerSize(tm_ci_sampler s) { return s.whole.zw; }
struct tm_ci_end;
