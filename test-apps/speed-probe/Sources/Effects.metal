#include <metal_stdlib>
using namespace metal;

struct Corner { float4 position [[position]]; float2 uv; };

vertex Corner cornerOf(uint i [[vertex_id]]) {
    float2 p = float2((i << 1) & 2, i & 2);
    return { float4(p * 2 - 1, 0, 1), p };
}

static float noise(float2 p) {
    float2 i = floor(p), f = fract(p);
    f = f * f * (3 - 2 * f);
    float4 n = fract(sin(float4(0, 1, 57, 58) + i.x + i.y * 57) * 43758.5453);
    return mix(mix(n.x, n.y, f.x), mix(n.z, n.w, f.x), f.y);
}

/// Smoke in four layers: about what an animated app background does. `uv` goes from 0 to 1.
static float4 smokeAt(float2 uv, float2 size, float time) {
    float2 p = uv * size / size.x * 3;
    float sum = 0, weight = 0.5;
    for (int i = 0; i < 4; i++) {
        sum += noise(p + time * 0.4) * weight;
        p = float2(p.x * 1.6 + p.y * 1.2, p.y * 1.6 - p.x * 1.2);
        weight *= 0.5;
    }
    float3 color = mix(float3(0.05, 0.05, 0.2), float3(0.9, 0.4, 0.2), sum);
    return float4(color + 0.2 * sin(time + uv.y * 6), 1);
}

fragment float4 smoke(Corner in [[stage_in]], constant float2 &size [[buffer(0)]], constant float &time [[buffer(1)]]) {
    return smokeAt(in.uv, size, time);
}

[[stitchable]] half4 smokeEffect(float2 position, half4 color, float2 size, float time) {
    return half4(smokeAt(position / size, size, time));
}
