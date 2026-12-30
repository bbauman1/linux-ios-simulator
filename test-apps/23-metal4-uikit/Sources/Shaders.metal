#include <metal_stdlib>
using namespace metal;

struct Shape {
    float2 center, half_size;
    float4 color;
    float radius, glow;
    float2 unused;
};
struct Scene { float2 size; float time; };

// The night sky, worked out on the GPU for every frame
kernel void stars(device Shape *shapes [[buffer(0)]], constant Scene &scene [[buffer(1)]], uint i [[thread_position_in_grid]]) {
    float3 r = fract(sin(float3(i, i + 71, i + 193) * float3(12.9898, 78.233, 37.719)) * float3(437.585, 143.758, 215.113));
    float depth = 0.3 + 0.7 * r.z;
    float y = fract(r.y + scene.time * 0.03 * depth) * scene.size.y;
    float s = 0.6 + depth;
    shapes[i] = { float2(r.x * scene.size.x, y), float2(s), float4(0.7, 0.8, 1, 0.5 * depth), s, 0, float2(0) };
}

struct Corner {
    float4 position [[position]];
    float2 place;
    float2 half_size [[flat]];
    float4 color [[flat]];
    float radius [[flat]], glow [[flat]];
};

vertex Corner shape_vertex(uint v [[vertex_id]], uint i [[instance_id]], const device Shape *shapes [[buffer(0)]], constant Scene &scene [[buffer(1)]]) {
    Shape s = shapes[i];
    float2 place = (float2(v & 1, v >> 1) * 2 - 1) * (s.half_size + s.glow + 1);
    float2 p = (s.center + place) / scene.size * 2 - 1;
    return { float4(p.x, -p.y, 0, 1), place, s.half_size, s.color, s.radius, s.glow };
}

fragment float4 shape_fragment(Corner in [[stage_in]]) {
    float2 q = abs(in.place) - in.half_size + in.radius;
    float d = length(max(q, 0)) + min(max(q.x, q.y), 0.0) - in.radius;
    float inside = saturate(0.5 - d / fwidth(d));
    float halo = in.glow > 0 ? 0.35 * pow(saturate(1 - d / in.glow), 2) : 0;
    float a = in.color.a * max(inside, halo);
    return float4(in.color.rgb * a, a);
}
