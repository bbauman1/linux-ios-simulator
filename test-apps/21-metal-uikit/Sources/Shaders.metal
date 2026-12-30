#include <metal_stdlib>
using namespace metal;

// MARK: Cube

struct CubeIn {
    float3 position [[attribute(0)]];
    float3 normal [[attribute(1)]];
    float2 uv [[attribute(2)]];
};
struct CubeOut {
    float4 position [[position]];
    float3 normal;
    float2 uv;
};
struct Uniforms {
    float4x4 model;
    float4x4 viewProjection;
    float3 light;
};
vertex CubeOut cube_vertex(CubeIn in [[stage_in]], constant Uniforms &u [[buffer(1)]]) {
    CubeOut out;
    out.position = u.viewProjection * u.model * float4(in.position, 1);
    out.normal = (u.model * float4(in.normal, 0)).xyz;
    out.uv = in.uv;
    return out;
}
fragment float4 cube_fragment(CubeOut in [[stage_in]], constant Uniforms &u [[buffer(1)]], texture2d<float> picture [[texture(0)]], sampler smooth [[sampler(0)]]) {
    float light = 0.15 + 0.85 * saturate(dot(normalize(in.normal), u.light));
    return float4(picture.sample(smooth, in.uv).rgb * light, 1);
}

// MARK: Compute

kernel void julia(texture2d<float, access::write> out [[texture(0)]], constant float &time [[buffer(0)]], uint2 at [[thread_position_in_grid]]) {
    float2 size = float2(out.get_width(), out.get_height());
    float2 z = (float2(at) + 0.5 - size / 2) / size.x * 3;
    float2 c = 0.7885 * float2(cos(time * 0.4 + 2), sin(time * 0.4 + 2));
    int steps = 0;
    while (steps < 48 && dot(z, z) < 16) {
        z = float2(z.x * z.x - z.y * z.y, 2 * z.x * z.y) + c;
        steps++;
    }
    float t = steps == 48 ? 0 : (steps + 1 - log2(log2(length(z)))) / 48;
    out.write(float4(saturate(float3(t * 3, t * 1.6, 0.25 + t)), 1), at);
}

struct Particle {
    float2 position;
    float size;
    float hue;
    float4 color;
};
kernel void place_particles(device Particle *all [[buffer(0)]], constant float &time [[buffer(1)]], uint i [[thread_position_in_grid]]) {
    float t = i / 1984.0, angle = t * 60 + time * (1 - t), radius = t * 0.95;
    device Particle &p = all[i];
    p.position = radius * float2(cos(angle), sin(angle));
    p.size = mix(0.008, 0.03, t);
    p.hue = t;
    p.color = float4(0.5 + 0.5 * cos(6.2831853 * (float3(t) + float3(0, 0.33, 0.67))), 0.5);
}
struct ParticleOut {
    float4 position [[position]];
    float2 at;
    half4 color [[flat]];
};
vertex ParticleOut particle_vertex(const device Particle *all [[buffer(0)]], uint corner [[vertex_id]], uint i [[instance_id]]) {
    float2 at = float2(corner & 1, corner >> 1) * 2 - 1;
    ParticleOut out;
    out.position = float4(all[i].position + at * all[i].size, 0, 1);
    out.at = at;
    out.color = half4(all[i].color);
    return out;
}
fragment half4 particle_fragment(ParticleOut in [[stage_in]]) {
    float d = length(in.at);
    if (d > 1) discard_fragment();
    return half4(in.color.rgb, in.color.a * (1 - d));
}

// MARK: Triangle

struct TriangleOut {
    float4 position [[position]];
    float3 color;
};
vertex TriangleOut triangle_vertex(uint i [[vertex_id]], constant float &angle [[buffer(0)]]) {
    float a = angle + i * 2.0943951;
    TriangleOut out;
    out.position = float4(0.9 * sin(a), 0.9 * cos(a), 0, 1);
    out.color = float3(i == 0, i == 1, i == 2);
    return out;
}
fragment float4 triangle_fragment(TriangleOut in [[stage_in]]) { return float4(in.color, 1); }
