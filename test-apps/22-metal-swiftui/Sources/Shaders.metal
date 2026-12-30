#include <metal_stdlib>
#include <SwiftUI/SwiftUI_Metal.h>
using namespace metal;

struct Place {
    float4 position [[position]];
    float2 uv;
};
struct Values {
    float2 size;
    float time;
    float amount;
    uint warm;
};
vertex Place full_screen(uint i [[vertex_id]]) {
    float2 p = float2((i << 1) & 2, i & 2);
    return { float4(p * 2 - 1, 0, 1), float2(p.x, 1 - p.y) };
}
fragment float4 waves(Place in [[stage_in]], constant Values &v [[buffer(0)]]) {
    float3 color = mix(float3(0.05, 0.08, 0.2), float3(0.1, 0.2, 0.45), in.uv.y);
    for (int i = 0; i < 4; i++) {
        float line = 0.45 + 0.12 * i + 0.16 * v.amount * sin(in.uv.x * (5 + i) + v.time * (1 + 0.3 * i) + i);
        float3 tint = v.warm ? float3(1, 0.45 + 0.1 * i, 0.2) : float3(0.2, 0.5 + 0.1 * i, 1);
        color = mix(color, tint, 0.45 * smoothstep(0, 1.5 / v.size.y, in.uv.y - line));
    }
    return float4(color, 1);
}
// The layer isn't opaque, so colors have the alpha multiplied in.
fragment float4 ring(Place in [[stage_in]], constant Values &v [[buffer(0)]]) {
    float2 p = (in.uv - 0.5) * v.size;
    float d = abs(length(p) - v.size.x * 0.42) - v.size.x * 0.05;
    float turn = fract(atan2(p.x, -p.y) / (2 * M_PI_F));
    float4 color = turn < v.amount ? float4(mix(float3(0.2, 0.6, 1), float3(0.7, 0.3, 1), turn), 1) : float4(float3(0.5), 1) * 0.25;
    return color * saturate(0.5 - d);
}
[[stitchable]] half4 stripes(float2 position, half4 color, float width) {
    bool odd = int(floor((position.x + position.y) / width)) & 1;
    return (odd ? half4(1, 0.3, 0.3, 1) : half4(0.3, 0.3, 1, 1)) * color.a;
}
