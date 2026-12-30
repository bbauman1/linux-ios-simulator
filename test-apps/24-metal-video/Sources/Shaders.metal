#include <metal_stdlib>
using namespace metal;

struct Corner { float4 position [[position]]; float2 uv; };

vertex Corner whole(uint id [[vertex_id]]) {
  float2 p = float2(id & 1, id >> 1);
  return { float4(p * float2(2, -2) + float2(-1, 1), 0, 1), p };
}

// Brightness and color come as two textures, as a video decoder stores them. The numbers are those of BT.709 in full range.
fragment float4 waves(Corner in [[stage_in]], texture2d<float> luma [[texture(0)]], texture2d<float> chroma [[texture(1)]], constant float &strength [[buffer(0)]]) {
  constexpr sampler s(filter::linear, address::clamp_to_edge);
  float2 uv = in.uv + float2(sin(in.uv.y * 18) * strength, 0);
  float y = luma.sample(s, uv).r;
  float2 c = chroma.sample(s, uv).rg - 0.5;
  float3 rgb = float3(y + 1.5748 * c.y, y - 0.1873 * c.x - 0.4681 * c.y, y + 1.8556 * c.x);
  return float4(saturate(rgb), 1);
}

// For the compositor: gray outside a round window
kernel void window(texture2d<float, access::read> from [[texture(0)]], texture2d<float, access::write> to [[texture(1)]], uint2 at [[thread_position_in_grid]]) {
  float4 c = from.read(at);
  float2 size = float2(to.get_width(), to.get_height()), p = (float2(at) + 0.5 - size / 2) / size.y;
  float inside = 1 - smoothstep(0.3, 0.32, length(p));
  float gray = dot(c.rgb, float3(0.2126, 0.7152, 0.0722));
  to.write(float4(mix(float3(gray * 0.6), c.rgb, inside), 1), at);
}
