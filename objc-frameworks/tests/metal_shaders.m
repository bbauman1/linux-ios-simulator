// Shaders compiled at run time, checked against answers worked out here.
#import <SIMFoundation.h>
#import <Metal/Metal.h>
#include <math.h>
static int checks, failures;
#define CHECK(c) do { checks++; if (!(c)) { failures++; printf("metal_shaders.m:%d: %s\n", __LINE__, #c); } } while (0)

static NSString *const Source = @"\
#include <metal_stdlib>\n\
using namespace metal;\n\
struct V { float4 position [[position]]; float2 uv; float size [[point_size]]; float4 flatColor [[flat]]; };\n\
struct In { packed_float2 p; float z; float w; };\n\
vertex V place(uint id [[vertex_id]], uint instance [[instance_id]], constant In *in [[buffer(0)]]) {\n\
  V v; float w = in[id].w; v.position = float4(float2(in[id].p) * w, in[id].z * w, w); v.uv = float2(in[id].p) * 0.5 + 0.5; v.size = 4.0; v.flatColor = float4(id, instance, 0, 1); return v; }\n\
struct A { float2 p [[attribute(0)]]; float4 c [[attribute(1)]]; };\n\
vertex V attributed(A a [[stage_in]]) { V v; v.position = float4(a.p, 0, 1); v.uv = a.c.xy; v.size = 1; v.flatColor = a.c; return v; }\n\
fragment float4 one(V in [[stage_in]], constant float4 &c [[buffer(0)]]) { return c; }\n\
fragment float4 where_(V in [[stage_in]]) { return float4(in.uv, in.position.xy); }\n\
fragment float4 flatly(V in [[stage_in]], bool front [[front_facing]]) { return float4(in.flatColor.xy, front ? 1 : 0, 1); }\n\
fragment float4 slope(V in [[stage_in]]) { float x = in.position.x; return float4(dfdx(x * x), dfdy(in.position.y * 3.0), fwidth(x + in.position.y), 1); }\n\
constant bool seldomly [[function_constant(3)]];\n\
fragment float4 seldom(V in [[stage_in]]) { float x = in.position.x; if (seldomly && x > 4) return float4(fwidth(x * x), dfdy(in.position.y * 3.0), 0, 1); return float4(x, in.position.y, 0, 1); }\n\
kernel void deep(depth2d_array<float> a [[texture(0)]], device float4 *out [[buffer(0)]]) { constexpr sampler s(filter::linear), c(compare_func::less); out[0] = a.gather(s, float2(0.5), 1); out[1] = a.gather_compare(c, float2(0.5), 1, 0.25); }\n\
fragment half4 holes(V in [[stage_in]]) { if (int(in.position.x) % 2 == 0) discard_fragment(); return half4(1.0h); }\n\
fragment float4 pictures(V in [[stage_in]], texture2d<float> t [[texture(0)]], sampler s [[sampler(0)]]) { constexpr sampler near(filter::nearest, address::repeat); return float4(t.sample(s, in.uv).rg, t.sample(near, in.uv + 1.0).rg); }\n\
fragment float4 dots(V in [[stage_in]], float2 at [[point_coord]]) { return float4(at, 0, 1); }\n\
constant bool doubled [[function_constant(2)]];\n\
kernel void count(device uint *out [[buffer(0)]], uint2 at [[thread_position_in_grid]], uint2 grid [[threads_per_grid]], uint2 local [[thread_position_in_threadgroup]]) { out[at.y * grid.x + at.x] += (doubled ? 2 : 1) * (1 + local.x); }\n\
kernel void sums(device float *out [[buffer(0)]], constant float *in [[buffer(1)]], threadgroup float *given [[threadgroup(0)]], uint i [[thread_index_in_threadgroup]], uint n [[threads_per_threadgroup]], uint g [[threadgroup_position_in_grid]]) {\n\
  threadgroup float shared[16]; shared[i] = in[g * n + i]; given[i] = 1; threadgroup_barrier(mem_flags::mem_threadgroup); float s = 0; for (uint k = 0; k < n; k++) s += shared[k] * given[k]; threadgroup_barrier(mem_flags::mem_threadgroup); shared[i] = -1; out[g * n + i] = s; }\n\
kernel void paint(texture2d<half, access::read> from [[texture(0)]], texture2d<half, access::write> to [[texture(1)]], uint2 p [[thread_position_in_grid]]) { half4 c = from.read(p); to.write(half4(1.0 - c.rgb, c.a), p); }\n\
kernel void math(device float *o [[buffer(0)]]) {\n\
  float3x3 m = float3x3(float3(1, 2, 3), float3(4, 5, 6), float3(7, 8, 10)); float3 v = m * float3(1, 0, 2); o[0] = v.x; o[1] = v.y; o[2] = v.z; o[3] = determinant(m); o[4] = (transpose(m) * float3(1, 0, 2)).y;\n\
  o[5] = mix(1.0, 3.0, 0.25); o[6] = smoothstep(0.0, 2.0, 0.5); o[7] = fract(-0.25); o[8] = dot(float3(1, 2, 3), float3(4, 5, 6)); float4 q = float4(1, float2(2, 3), 4); q.xw = q.wx; o[9] = q.x * 10 + q.w; o[10] = length(float2(3, 4));\n\
  o[11] = any(float2(1, 2) > float2(1, 1)) ? 1 : 0; o[12] = all(float2(1, 2) > float2(1, 1)) ? 1 : 0; o[13] = clamp(5, 0, 3); o[14] = sign(-2.0); o[15] = refract(float2(0, -1), float2(0, 1), 1.5).y; float2 size(6, 7); size += 1; o[16] = size.x * size.y; }\n";

// As shader libraries write them: matrices in braces, vec<T, N>, and the same function for float and half
static NSString *const Libraries = @"\
#include <metal_stdlib>\n\
using namespace metal;\n\
constant float4x4 table = { { 1.0f, 1.0f, 1.0f, 0.0f }, { 0.0f, -0.3f, 1.7f, 0.0f }, { 1.4f, -0.7f, 0.0f, 0.0f }, { -0.7f, 0.5f, -0.8f, 1.0f } };\n\
constant float3x3 small = { { 1, 2, 3 }, { 4, 5, 6 }, { 7, 8, 9 } };\n\
constant half3x3 flat = half3x3(1, 0, 0, 0, 2, 0, 0, 0, 3);\n\
METAL_FUNC half3 twice(half3 c) { return c * 2.0h; }\n\
METAL_FUNC float3 twice(float3 c) { return c * 2.0f; }\n\
namespace lib {\n\
METAL_FUNC float grow(float a, const float by) { return a + by; }\n\
METAL_FUNC half grow(half b, half by) { half c = b; { c += by; } return c; }\n\
template <typename T> METAL_FUNC T zero(T a) { return a; }\n\
template <> METAL_FUNC half zero<half>(half a) { return 0; }\n\
template <> METAL_FUNC float zero<float>(float a) { return 0; }\n\
template <typename T> METAL_FUNC vec<T, 4> pre(vec<T, 4> c) { return vec<T, 4>(c.rgb * c.a, c.a); }\n\
template <typename T, int N> METAL_FUNC T total(vec<T, N> v) { T s = 0; for (int i = 0; i < N; i++) s += v[i]; return s; }\n\
struct Op { float k; float run(float a) const { return a * k; } half run(half a) const { return a * k; } int run(int a) const { return a; } };\n\
}\n\
kernel void gaps(device float *o [[buffer(0)]]) {\n\
  o[0] = (table * float4(1, 0, 0, 1)).y; o[1] = small[2].x; o[2] = flat[1].y; o[3] = twice(float3(1, 2, 3)).z; o[4] = twice(half3(1, 2, 3)).y;\n\
  o[5] = lib::grow(1.0, 2.0); o[6] = lib::pre(float4(1, 2, 3, 0.5)).z; o[7] = lib::pre(half4(1, 2, 3, 0.5h)).y; o[8] = lib::total(int3(1, 2, 3)); lib::Op op = {3}; o[9] = op.run(2.0) + op.run(4);\n\
  vec<float, 2> size(6, 7), other(1, 2); o[10] = size.x * size.y; float2 p(1, 2), q(3, 4); ulong far = ulong(3) << 40; o[13] = metal::precise::divide(q.y, p.y) + fast::divide(6.0, 2.0); o[14] = float(max(far, ulong(5)) >> 40) + other.y; matrix<float, 2, 2> m = { { 1, 2 }, { 3, 4 } }; o[11] = m[1][0]; o[12] = lib::zero(5.0) + lib::zero(5);\n\
  short2 low = select(short2(1, 2), short2(3, 4), bool2(true, false)); ushort3 mid = select(ushort3(5), ushort3(6), ushort3(1, 2, 3) > ushort3(2)); o[15] = low.x * 10 + low.y; o[16] = mid.x * 100 + mid.y * 10 + mid.z; float4 rest = float4(p, 8.0f); o[17] = rest.z * 10 + rest.w;\n\
}\n\
template <typename T> static vec<T, 2> sorted(T a, T b) { const bool swap = b < a; const bool2 way = bool2(swap, !swap); const vec<T, 2> v = select(vec<T, 2>(b), vec<T, 2>(a), !way); return v; }\n\
template <typename T> kernel void order(device T *d [[buffer(0)]]) { const auto v = sorted(d[0], d[1]); d[0] = v.x; d[1] = v.y; }\n\
template [[host_name(\"order_half\")]] kernel void order<half>(device half *d [[buffer(0)]]);\n\
template [[host_name(\"order_short\")]] kernel void order<short>(device short *d [[buffer(0)]]);\n";

// Color functions run on eight pixels at once. One that asks for the triangle's number runs one pixel at a time.
static NSString *const Pairs = @"\
#include <metal_stdlib>\n\
using namespace metal;\n\
struct U { float4x4 turn; half4 tint; float3 light; float weights[3]; bool gray; };\n\
struct O { float4 position [[position]]; float2 uv; half3 normal; float4 tone [[flat]]; };\n\
vertex O corner(uint id [[vertex_id]]) { O o; float2 p = float2(id & 1, id >> 1) * 2 - 1; o.position = float4(p, 0.5, 1) * (2 + 0.7 * p.x + 0.4 * p.y); o.uv = p * 1.3 + 0.4; o.normal = half3(half2(p), 1); o.tone = float4(id, 1, 2, 3); return o; }\n\
float4 work(O in, constant U &u, texture2d<float> t, sampler s) {\n\
  if (length(in.uv - 0.5) > 1.2) discard_fragment();\n\
  float4 c = t.sample(s, in.uv); float light = saturate(dot(normalize(float3(in.normal)), u.light)); float2 cell = floor(in.uv * 7); if (cell.x == 3 && cell.y > 2) c.rgb = c.bgr * 0.5;\n\
  c += u.weights[1] * float4(in.position.xy * 0.001, sin(in.uv.x * 9), 0) + 0.01 * in.tone; c = u.turn * c * light; return u.gray ? float4(c.g) : mix(c, float4(u.tint), 0.2); }\n\
fragment float4 eight(O in [[stage_in]], constant U &u [[buffer(0)]], texture2d<float> t [[texture(0)]], sampler s [[sampler(0)]]) { return work(in, u, t, s); }\n\
fragment float4 single(O in [[stage_in]], constant U &u [[buffer(0)]], texture2d<float> t [[texture(0)]], sampler s [[sampler(0)]], uint id [[primitive_id]]) { return work(in, u, t, s) + 0 * float(id); }\n";

// Pixels that go different ways, in every kind of statement. `eightN` and `singleN` do the same.
// The middle of the picture is a little off zero: there, the last digit of a coordinate would decide which way a pixel goes.
static NSString *const Ways = @"\
#include <metal_stdlib>\n\
using namespace metal;\n\
struct O { float4 position [[position]]; float2 uv; };\n\
struct Hit { float3 at; float far; int steps; };\n\
constant int MOST = 6;\n\
constant float table[4] = { 0.1, 0.4, 0.9, 0.3 };\n\
vertex O corner(uint id [[vertex_id]]) { O o; float2 p = float2(id & 1, id >> 1) * 2 - 1; o.position = float4(p, 0.5, 1); o.uv = p * 2 + float2(0.013, 0.007); return o; }\n\
static float3 early(float2 p, float k) { if (p.x < -1) return float3(0.25, p); if (p.y > 1) { float a = p.x * k; if (a > 0.5) { return float3(a); } p.y -= a; } else if (p.y > 0.5) p *= 2; return float3(p, k); }\n\
static float loops(float2 p) { float s = 0; int n = 0; while (n < 40) { p = float2(p.x * p.x - p.y * p.y, 2 * p.x * p.y) + float2(-0.4, 0.6); if (dot(p, p) > 4) break; n++; if (n % 3 == 0) continue; s += p.x * 0.01; } return s + n * 0.02; }\n\
static Hit march(float2 p) { Hit h = {float3(p, -3), 0, 0}; for (int i = 0; i < MOST; i++) { float d = length(h.at) - 1.2; if (d < 0.01) { h.far = -h.far; break; } h.at.z += d; h.far += d; h.steps += 1; if (h.far > 6) { Hit far = {float3(9, 8, 7), 1, 2}; h = far; return h; } } return h; }\n\
static float inner(float2 p) { float s = 0; for (int i = 0; i < 5; i++) { if (i == 2) continue; for (int j = 0; j < 4; j++) { if (p.x * i + p.y > j) { s += 0.1; continue; } if (j > 2 && p.y < 0) break; s += table[j] * 0.1; } } int k = 3; do { s += 0.01 * k; k--; if (s > 0.8) break; } while (k > 0 && p.x > 0); return s; }\n\
static float mixed(float2 p) { int cell = int(floor((p.x + 2) * 1.99)); float v = table[clamp(cell, 0, 3)]; float2 q = p; if (p.x > p.y) { float t = q.x; q.x = q.y; q.y = t; v += 0.2; { float v = 3; v += q.x; q.x = v; } } else v *= p.y > 0 ? 2.0 : p.x > -1 ? 0.5 : 0.25; for (float x = abs(p.x); x > 0.3; x *= 0.6) { v += 0.05; q.x += x * 0.1; if (q.x > 2) return v; } bool side = p.x > 0 || q.y < 0; if (!side) { v = 1 - v; } return v + q.x * 0.1; }\n\
static float4 picks(float2 p, int which) { float4 c = float4(0, 0, 0, 1); int cell = int(floor((p.x + 2) * 1.99)), row = int(floor((p.y + 2) * 1.49)); switch (cell) { case 0: c.r = p.y; break; case 1: { float a = p.x * p.y; c.g = a; if (a > 0) return float4(a, 1, 0.5, 1); } default: c.b += 0.3; case 2: c.r += 0.25; break; case 3: case 4: switch (row) { case 2: c.g = 0.6; break; case 3: return c; } c.b = p.x; } for (int i = 0; i < 6; i++) { switch ((i + cell) % 4) { case 0: continue; case 1: c.r *= 0.9; if (p.y > 1) break; c.g += 0.05; break; default: { if (i > 4) break; c.b += 0.02 * i; } } c.r += 0.01; if (c.r > 1.2) break; } switch (which) { case 4: c.r = 9; break; case 5: c.g += 0.1; break; default: c = 0; } return c; }\n\
static float4 way(float2 p, int which) { if (which == 0) return float4(early(p, 0.7), 1); if (which == 1) return float4(loops(p), 0, 0, 1); if (which == 2) { Hit h = march(p); return float4(h.at.z, h.far, h.steps * 0.1, h.at.x); } if (which == 3) return float4(inner(p), 0, 1, 1); if (which == 5) return picks(p, which); return float4(mixed(p), 1, 0, 1); }\n\
fragment float4 eight(O in [[stage_in]], constant int &w [[buffer(0)]]) { return way(in.uv, w); }\n\
fragment float4 single(O in [[stage_in]], constant int &w [[buffer(0)]], uint id [[primitive_id]]) { return way(in.uv, w) + 0 * float(id); }\n";

static NSString *const Threads = @"\
#include <metal_stdlib>\n\
using namespace metal;\n\
struct Set { float2 size; float k; int most; };\n\
kernel void reads(texture2d<float> a [[texture(0)]], texture2d<float, access::write> to [[texture(1)]], constant Set &s [[buffer(1)]], uint2 at [[thread_position_in_grid]]) { float4 c = a.read(at); float4 l = a.read(uint2(max(int(at.x) - 1, 0), at.y)), r = a.read(at + uint2(1, 0)); to.write(c * 0.5 + (l - r) * s.k + 0.25, at); }\n\
kernel void ways(texture2d<float, access::sample> a [[texture(0)]], texture2d<float, access::write> to [[texture(1)]], constant Set &s [[buffer(1)]], uint2 at [[thread_position_in_grid]]) { constexpr sampler m(filter::linear, address::repeat); if (at.x % 5 == 3) return; float2 p = (float2(at) + 0.37) / s.size; if (at.y > 9) { to.write(float4(p, 0.1, 1), at); return; } float v = 0; for (int i = 0; i < s.most; i++) { v += a.sample(m, p * float(i + 1), level(0)).x; if (v > 1.51) break; } if (p.x > 0.5) to.write(float4(v * 0.25), uint2(at.x, at.y)); else to.write(float4(1 - v * 0.25, p.x, p.y, 0.5), at); }\n\
kernel void numbers(device float *f [[buffer(0)]], constant Set &s [[buffer(1)]], uint2 at [[thread_position_in_grid]], uint2 all [[threads_per_grid]]) { uint i = at.y * all.x + at.x; if (i % 3 == 1) f[i] = sin(float(i) * 0.1) * s.k; else if (i % 7 == 2) return; f[i] += float(i); if (at.x > 40) f[i] *= 2; }\n\
kernel void corners(texture2d<float> a [[texture(0)]], texture2d<float, access::write> to [[texture(1)]], uint2 at [[thread_position_in_grid]]) { constexpr sampler m(coord::pixel, address::clamp_to_edge, filter::nearest); float2 p = float2(at) + 1; to.write(float4(a.gather(m, p, 0, component::y).xy, a.gather(m, p).zw), at); }\n\
kernel void pairs_(device float2 *f [[buffer(0)]], uint2 at [[thread_position_in_grid]]) { f[at.y * 97 + at.x] = float2(at) * 0.5 + f[at.y * 97 + at.x].yx; }\n";

static NSString *const Slopes = @"\
#include <metal_stdlib>\n\
using namespace metal;\n\
struct O { float4 position [[position]]; float2 uv; float light; };\n\
vertex O floor_(uint id [[vertex_id]], uint n [[instance_id]]) { O o; float2 p = float2(id & 1, id >> 1) * 2 - 1; float w = 1.3 + p.y; o.position = float4(p.x * (1 + 0.2 * n), p.y * 0.9 * w + 0.1 * p.x, (0.3 + 0.1 * n + 0.2 * p.x) * w, w); o.uv = p * 3.1 + float(n) * 0.3; o.light = p.x; return o; }\n\
static float4 work(O in, int which, texture2d<float> t, sampler s) { if (which == 0) return t.sample(s, in.uv); if (which == 1) return float4(fwidth(in.uv.x) * 4, abs(dfdy(in.uv)) * 4, 1); if (which == 2) { float2 g = abs(fract(in.uv) - 0.5) / fwidth(in.uv); return float4(1 - min(min(g.x, g.y), 1.0)); }\n\
  if (which == 3) { if (in.light > 0.7) discard_fragment(); return t.sample(s, in.uv, bias(0.8)) * 0.7; } return t.sample(s, in.uv * 0.5, level(1.4)) * 0.5 + 0.5 * t.sample(s, in.uv * 2); }\n\
struct Picture { texture2d<float> t [[texture(0)]]; sampler s [[sampler(0)]]; };  // a parameter's struct may say itself where its textures are\n\
fragment float4 eight(O in [[stage_in]], constant int &w [[buffer(0)]], Picture m) { return work(in, w, m.t, m.s); }\n\
fragment float4 single(O in [[stage_in]], constant int &w [[buffer(0)]], texture2d<float> t [[texture(0)]], sampler s [[sampler(0)]], uint id [[primitive_id]]) { return work(in, w, t, s) + 0 * float(id); }\n";

// As larger engines write them: function constants choose what a shader does, styles stand in tables, shadows in layers of depth
static NSString *const Settled = @"\
#include <metal_stdlib>\n\
using namespace metal;\n\
constant int part [[function_constant(0)]];\n\
constant bool dim [[function_constant(1)]];\n\
constant float share [[function_constant(2)]];\n\
constant bool striped = is_function_constant_defined(share) && !dim;\n\
constant uint Kinds = 3;\n\
constexpr sampler smooth_(filter::linear, address::repeat);\n\
constant float2x2 turn = float2x2(0.6, -0.8, 0.8, 0.6);\n\
enum Kind : uint { plain, dashed, dotted };\n\
struct Own { float2 at; float F; float K; };\n\
struct Style { packed_float3 tint; float width; float4 extra; uint kind; };\n\
struct O { float4 position [[position]]; float2 uv; uint style [[flat]]; };\n\
vertex O floor_(uint id [[vertex_id]], uint n [[instance_id]]) { O o; float2 p = float2(id & 1, id >> 1) * 2 - 1; float w = 1.3 + p.y; o.position = float4(p.x * (1 + 0.2 * n), p.y * 0.9 * w + 0.1 * p.x, (0.3 + 0.1 * n + 0.2 * p.x) * w, w); o.uv = p * 3.1 + float(n) * 0.3; o.style = n; return o; }\n\
static float4 lines(O in, constant Style *styles) { Style s = styles[in.style]; float a = fract(in.uv.x) / fwidth(in.uv.x) * 0.1; if (s.kind == dashed && in.uv.y > 0.5) a *= 0.5; return float4(float3(s.tint) * min(a, 1.0), s.width); }\n\
static float shade(float2 uv, depth2d_array<float> d) { constexpr sampler c(compare_func::less, filter::linear, address::clamp_to_edge); float4 four = d.gather(c, fract(uv), 1); return d.sample_compare(c, fract(uv), 1, 0.5) * 0.5 + dot(four, float4(0.1)); }\n\
static float4 work(O in, constant Style *styles, texture2d<float> t, texture2d_array<half> all, texturecube<float> sky, depth2d_array<float> d) {\n\
  float4 c = float4(0, 0, 0, 1); float weights[Kinds];\n\
  for (uint i = 0; i < Kinds; i++) weights[i] = float(i) * 0.1;\n\
  if (part == 0) { uint k = uint(int(floor(in.uv.x * 2)) & 3) % Kinds; Style s = styles[k]; c = s.extra + weights[k]; if (s.kind == dotted) c.r += styles[(k + 1) % Kinds].tint.y; }\n\
  else if (part == 1) { c = lines(in, styles); }\n\
  else if (part == 2) { if (in.uv.y > 0) c.rgb *= 0.5; c.rg += shade(in.uv, d); }\n\
  else if (part == 3) { c = float4(all.sample(smooth_, in.uv, uint(in.style))) * 0.5 + sky.sample(smooth_, normalize(float3(in.uv, 0.7))) * 0.5; if (in.uv.x > 1.5) return c * 0.3; }\n\
  else { float4 p = float4(in.uv, 0, 1); float2 q = in.uv; p.xy *= turn; q *= turn; c = part == 4 ? t.sample(smooth_, p.xy) * float4(half4(half3(half4(half2(q), 1, 1)), 1)) : styles[2].extra; if (length(in.uv) < 0.4) discard_fragment(); }\n\
  vector_float2 V = in.uv; float F = 0; int n = 0; for (float k = 0; n++ < 9 && k < V.x * 2; k++) { F += float(k++) * 0.1; if (in.uv.y > 1) F += 0.05 * --k + 0.02 * k++; if (F > 1.5) break; } c.g = fract(c.g + F); Own I; I.at = V * 0.1; I.F = F; I.K = in.uv.y > 0 ? 0.2 : 0.1; c.r = fract(c.r + I.at.y * I.K + I.F);\n\
  if (dim) c.rgb *= 0.5;\n\
  if (striped && fract(in.uv.y) < share) c.b = 1;\n\
  return c; }\n\
fragment float4 eight(O in [[stage_in]], constant Style *styles [[buffer(0)]], texture2d<float> t [[texture(0)]], texture2d_array<half> all [[texture(1)]], texturecube<float> sky [[texture(2)]], depth2d_array<float> d [[texture(3)]]) { return work(in, styles, t, all, sky, d); }\n\
template <int N> fragment float4 one_by_one(O in [[stage_in]], constant Style *styles [[buffer(0)]], texture2d<float> t [[texture(0)]], texture2d_array<half> all [[texture(1)]], texturecube<float> sky [[texture(2)]], depth2d_array<float> d [[texture(3)]]) { return work(in, styles, t, all, sky, d); }\n\
template [[host_name(\"single\")]] fragment float4 one_by_one<1>(O, constant Style *, texture2d<float>, texture2d_array<half>, texturecube<float>, depth2d_array<float>);\n";

// Numbers and structs in memory, as larger apps read and write them. `eight` and `single` do the same.
static NSString *const Memory = @"\
#include <metal_stdlib>\n\
using namespace metal;\n\
constant static int many = 6;\n\
struct U { float2 size; float4 shades[3]; float2 points[many]; int mode; };\n\
struct V { float4 position [[position]]; float2 uv; };\n\
struct S { float d; float2 n; };\n\
struct Dot { float2 at; packed_float3 speed; half4 color; int kind; float life[2]; bool on; };\n\
struct Rules { float time; uint count; };\n\
vertex V corner(uint id [[vertex_id]]) { V o; float2 p = float2(id & 1, id >> 1) * 2 - 1; o.position = float4(p, 0.5, 1); o.uv = p * 2 + float2(0.013, 0.007); return o; }\n\
static S line(constant float *all, int shape, float2 p, float step) { constant float *own = all + shape * 32; float x = clamp((p.x + 2) / step, 0.0, 30.0); int i = int(x); S r; r.d = p.y - mix(own[i], own[i + 1], x - i); r.n = normalize(float2(own[i] - own[i + 1], step)); return r; }\n\
static float sum(const device float2 *p, int n) { float t = 0; for (int i = 0; i < n; i++) t += p[i].x * p[i].y; return t + (*p).x; }\n\
static float grown(float x, constant float *more = nullptr, int by = 3) { if (x < 0.2) return x * by; return more ? more[int(x * 9)] : x; }\n\
static float4 way(float2 uv, constant U &u, constant float *all, const device float4 &tint, device const float2 *spots, const device Dot *dots) {\n\
  int k = int(floor((uv.x + 2) * 1.49));\n\
  if (u.mode == 0) { float c = 0; for (int i = 0; i < 3; i++) { S r = line(all, i, uv * u.size, 0.13); c = max(c, saturate(r.d)) + r.n.x * 0.1; } return float4(c); }\n\
  if (u.mode == 1) { float d = 9; for (int i = 0; i < 4; i++) d = min(d, distance(spots[i], uv)); return tint * d; }\n\
  if (u.mode == 2) { float2 own[many]; for (int i = 0; i < many; i++) own[i] = u.points[i] * (i + uv.y); own[k] += 0.25; if (uv.x > 0) own[5 - k].y = 3; if (uv.y > 1) own[(k + 2) % many] = own[k] * 2; return float4(u.points[k], own[(k + 1) % many].x, u.shades[k / 2][k % 4]); }\n\
  if (u.mode == 3) { float4 c = float4(0, 0, 0, 1); if (uv.y > 0.3) { const device Dot *mine = dots + k; c.rgb = float3(mine->color.rgb) + mine->life[k & 1]; if (mine[1].on) c.g = mine[1].speed.y; } else { constant float *far = all + (uv.x > 0 ? 40 : 3); c.r = far[k] - far[2]; } return c; }\n\
  if (u.mode == 5) { if (uv.y > 0) return float4(grown(uv.x), grown(uv.y, all), grown(uv.x + uv.y, all, 2), 1); return float4(grown(uv.y)); }\n\
  if (uv.x > 1.5) return float4(sum(&spots[1], 3)); const device Dot &d = dots[k]; return float4(d.at, d.speed.z, d.kind); }\n\
fragment float4 eight(V in [[stage_in]], constant U &u [[buffer(0)]], constant float *all [[buffer(1)]], const device float4 &tint [[buffer(2)]], device float2 *spots [[buffer(3)]], device Dot *dots [[buffer(4)]]) { return way(in.uv, u, all, tint, spots, dots); }\n\
fragment float4 single(V in [[stage_in]], constant U &u [[buffer(0)]], constant float *all [[buffer(1)]], const device float4 &tint [[buffer(2)]], device float2 *spots [[buffer(3)]], device Dot *dots [[buffer(4)]], uint id [[primitive_id]]) { return way(in.uv, u, all, tint, spots, dots) + 0 * float(id); }\n\
kernel void move(device Dot *dots [[buffer(0)]], const device Rules &rules [[buffer(1)]], uint i [[thread_position_in_grid]]) { device Dot &d = dots[i]; d.at += float3(d.speed).xy * rules.time; if (d.at.x > 1) { d.speed.x = -d.speed.x; d.kind++; d.on = !d.on; } d.life[1] -= 0.1; d.color.rgb *= 0.5h; }\n\
kernel void copy(device Dot *dots [[buffer(0)]], device Rules &rules [[buffer(1)]], uint i [[thread_position_in_grid]]) { if (i >= rules.count) return; Dot d = dots[i]; if (d.kind > 2) { d.at = 0; d.life[0] = rules.time; } else d.speed *= 2; dots[i] = d; }\n\
kernel void scatter(device Dot *dots [[buffer(0)]], constant Rules &rules [[buffer(1)]], device uint *seen [[buffer(2)]], uint count [[thread_position_in_grid]]) { uint to = (count * 7 + 3) % 40; if (count % 3) { dots[to].kind = int(count); dots[to].life[count % 2] = 5; seen[count] = to; seen[count] += 2; } }\n\
static int note(device Dot *dots, uint i, int kind) { dots[i].kind = kind; return kind * 2; }\n\
kernel void mark(device Dot *dots [[buffer(0)]], device uint *seen [[buffer(2)]], uint i [[thread_position_in_grid]]) { seen[i] = uint(i % 2 ? note(dots, i, 10) : note(dots, i, 20)); }\n\
kernel void whole(texture2d<uint, access::read> in [[texture(0)]], texture2d<uint, access::write> out [[texture(1)]], uint2 at [[thread_position_in_grid]]) { uint4 v = in.read(at); if (v.r > 90) out.write(v / 2 + 1, at); }\n\
kernel void small(texture2d<uint, access::read> in [[texture(0)]], texture2d<uint, access::write> out [[texture(1)]], constant short2 &off [[buffer(3)]], constant ushort &top [[buffer(4)]], ushort2 at [[thread_position_in_grid]]) { uint4 s = 0; for (short i = -2; i <= 2; i++) { short2 p = short2(at) + off + short2(i, 0); s += in.read(ushort2(clamp(p, short2(0), short2(in.get_width() - 1, in.get_height() - 1)))); }\n\
  ushort k = ushort(at.x * 3000) % top; uchar b = uchar(s.x); short n = short(at.x * 2000 - 100); if (k > 2) s /= 5; s.y = b; s.z = n < 0 ? 7 : 9; out.write(s & 255, at); }\n";

typedef struct { float p[2], z, w; } In;
static id<MTLDevice> device;
static id<MTLCommandQueue> queue;
static id<MTLLibrary> library;

static id<MTLTexture> Target(MTLPixelFormat f, int w, int h, int samples) {
  MTLTextureDescriptor *d = [MTLTextureDescriptor texture2DDescriptorWithPixelFormat:f width:w height:h mipmapped:NO];
  if (samples > 1) { d.textureType = MTLTextureType2DMultisample; d.sampleCount = samples; }
  d.usage = MTLTextureUsageRenderTarget | MTLTextureUsageShaderRead;
  return [device newTextureWithDescriptor:d];
}
static MTLRenderPipelineDescriptor *Pipeline(NSString *v, NSString *f) {
  MTLRenderPipelineDescriptor *d = [MTLRenderPipelineDescriptor new];
  d.vertexFunction = [library newFunctionWithName:v]; d.fragmentFunction = [library newFunctionWithName:f];
  return d;
}
typedef void (^Encode)(id<MTLRenderCommandEncoder> e);
static void Draw(id<MTLTexture> t, MTLRenderPipelineDescriptor *d, const In *in, int n, void (^set)(MTLRenderPassDescriptor *p), Encode more) {
  MTLRenderPassDescriptor *p = [MTLRenderPassDescriptor renderPassDescriptor];
  p.colorAttachments[0].texture = t; p.colorAttachments[0].loadAction = MTLLoadActionClear; p.colorAttachments[0].clearColor = MTLClearColorMake(0, 0, 0, 0);
  if (set) set(p);
  id<MTLCommandBuffer> b = [queue commandBuffer];
  id<MTLRenderCommandEncoder> e = [b renderCommandEncoderWithDescriptor:p];
  [e setRenderPipelineState:[device newRenderPipelineStateWithDescriptor:d error:NULL]];
  if (in) [e setVertexBytes:in length:sizeof(In) * n atIndex:0];
  if (more) more(e); else [e drawPrimitives:MTLPrimitiveTypeTriangleStrip vertexStart:0 vertexCount:n];
  [e endEncoding]; [b commit]; [b waitUntilCompleted];
}
static void Pixel(id<MTLTexture> t, int x, int y, float *c) { [t getBytes:c bytesPerRow:16 fromRegion:MTLRegionMake2D(x, y, 1, 1) mipmapLevel:0]; }
static BOOL Near(float a, float b, float e) { return fabsf(a - b) <= e; }

// Pictures as large as a screen, some of them soft, which the engine draws from some of their rows
static NSString *const Soft = @"\
#include <metal_stdlib>\n\
using namespace metal;\n\
struct S { float4 position [[position]]; float2 uv; };\n\
vertex S many(uint id [[vertex_id]], uint i [[instance_id]]) { S v; v.position = float4((float2(id & 1, id >> 1) + float2(i * 37 % 100, i * 61 % 90)) * 0.02 - 1, (i * 7 % 11) / 11.0, 1); v.uv = float2(i % 5, i % 3) * 0.2; return v; }\n\
fragment float4 tinted(S in [[stage_in]]) { return float4(in.uv, 0.3, 0.5) * 0.5; }\n\
vertex S whole(uint id [[vertex_id]], constant float &tilt [[buffer(0)]]) { float2 c = float2(id & 1, id >> 1) * 2 - 1; c.x += c.y * tilt; S v; v.position = float4(c, 0, 1); v.uv = c; return v; }\n\
fragment float4 cloud(S in [[stage_in]]) { float2 p = in.uv * 3; for (int i = 1; i < 5; i++) p += 0.6 / i * sin(p.yx * i + float2(1, 2)); return float4(0.5 + 0.5 * sin(p.xyx + float3(0, 1, 2)), 1); }\n\
fragment float4 stars(S in [[stage_in]]) { float2 at = in.position.xy, cell = floor(at / 91); int a = int(cell.x), b = int(cell.y); at -= cell * 91;\n\
  float2 star = float2((a * 7 + b * 3 + a * b) % 80, (a * 2 + b * 11 + a * b) % 80) + 4; float glow = (a + b) % 3 ? 0 : a % 2 ? smoothstep(5.0, 0.0, distance(at, star)) : float(all(abs(at - star) < 2.5));\n\
  return float4(sin(in.uv * 2) * 0.3 + 0.4 + glow, glow, 1); }\n\
fragment float4 edges(S in [[stage_in]]) { float2 p = in.uv; return float4(p * 0.4 + 0.5, length(p) < 0.5 ? 1.0 : 0.0, 1); }\n\
fragment float4 grain(S in [[stage_in]]) { return float4(fract(in.position.xy * float2(0.37, 0.61)), 0, 1); }\n\
fragment float4 holed(S in [[stage_in]]) { if (length(in.uv - float2(0.3, 0.2)) < 0.02) discard_fragment(); return float4(in.uv * 0.5 + 0.5, 0.2, 1); }\n\
fragment float4 marks(S in [[stage_in]], device uint *seen [[buffer(1)]]) { seen[uint(in.position.y) * 700 + uint(in.position.x)] = 1; return float4(in.uv * 0.5 + 0.5, 0.2, 1); }";

static NSString *const Lights = @"\
#include <metal_stdlib>\n\
using namespace metal;\n\
constant bool on [[function_constant(0)]];\n\
constant int kind [[function_constant(1)]];\n\
constant bool dark = !on, both = on && kind > 1, odd = max(kind, 2) == 2;\n\
struct Light { float4 color; float2 at; };\n\
struct Scene { float2 size; int count; Light lights[4]; float weights[3]; };\n\
kernel void lit(device float4 *o [[buffer(0)]], constant Scene &s [[buffer(1)]], constant Scene *all [[buffer(2)]], uint i [[thread_position_in_grid]]) {\n\
  float sum = i; for (int l = 0; l < s.count; l++) sum += s.lights[l].color.y * s.lights[l].at.x * s.weights[l % 3];\n\
  Light mine = s.lights[i % 4];\n\
  o[i] = float4(sum, mine.color.z, all[i / 4 % 2].lights[(i + 1) % 4].at.y, (dark ? 1 : 0) + (both ? 2 : 0) + (odd ? 4 : 0)); }\n\
kernel void slide(device float *o [[buffer(0)]], device const float *heights [[buffer(1)]], device const int *next [[buffer(2)]], uint i [[thread_position_in_grid]]) {\n\
  float here = heights[i], change = 0; for (uint n = 0; n < 3; n++) { float d = heights[next[i * 3 + n]] - here; if (abs(d) > 2) { change += d; } } o[i] = here + change + heights[next[i]]; }\n";

int main(void) {
  @autoreleasepool {
    device = MTLCreateSystemDefaultDevice(); queue = [device newCommandQueue];
    NSError *error = nil;
    library = [device newLibraryWithSource:Source options:nil error:&error];
    if (!library) { printf("%s\n", error.localizedDescription.UTF8String); return 1; }
    CHECK(library.functionNames.count == 15 && ![library newFunctionWithName:@"nothing"]);
    error = nil;
    CHECK(![device newLibraryWithSource:@"fragment float4 f() { return wrong; }" options:nil error:&error] && [error.localizedDescription containsString:@"wrong"]);
    const In square[4] = {{{-1, -1}, 0, 1}, {{1, -1}, 0, 1}, {{-1, 1}, 0, 1}, {{1, 1}, 0, 1}};
    const MTLPixelFormat Wide = MTLPixelFormatRGBA32Float;
    __block float c[4];

    // Every pixel gets its own place: uv is up, position is down.
    id<MTLTexture> t = Target(Wide, 37, 23, 1);
    Draw(t, Pipeline(@"place", @"where_"), square, 4, nil, nil);
    int wrong = 0;
    for (int y = 0; y < 23; y++) for (int x = 0; x < 37; x++) { Pixel(t, x, y, c); wrong += !(Near(c[0], (x + .5) / 37, 1e-5) && Near(c[1], 1 - (y + .5) / 23, 1e-5) && c[2] == x + .5f && c[3] == y + .5f); }
    CHECK(wrong == 0);

    // A fan of triangles with shared edges touches each pixel once.
    MTLRenderPipelineDescriptor *add = Pipeline(@"place", @"one");
    add.colorAttachments[0].blendingEnabled = YES; add.colorAttachments[0].destinationRGBBlendFactor = add.colorAttachments[0].destinationAlphaBlendFactor = MTLBlendFactorOne;
    In fan[36 * 3];
    srand(4);
    for (int round = 0; round < 40; round++) {
      float cx = rand() % 200 / 200.f - .5f, cy = rand() % 200 / 200.f - .5f;
      if (round < 4) cx = cy = round * .25f;  // edges through pixel centres
      for (int i = 0; i < 36; i++) for (int k = 0; k < 3; k++) {
        float a = (i + (k == 2)) * (float)M_PI / 18;
        fan[i * 3 + k] = k ? (In){{4 * cosf(a), 4 * sinf(a)}, 0, 1} : (In){{cx, cy}, 0, 1};
      }
      t = Target(Wide, 32, 32, 1);
      Draw(t, add, fan, 108, nil, ^(id<MTLRenderCommandEncoder> e) { float v[4] = {1, 0, 0, 0}; [e setFragmentBytes:v length:16 atIndex:0]; [e drawPrimitives:MTLPrimitiveTypeTriangle vertexStart:0 vertexCount:108]; });
      for (int y = 0; y < 32; y++) for (int x = 0; x < 32; x++) { Pixel(t, x, y, c); wrong += c[0] != 1; }
    }
    CHECK(wrong == 0);

    // Perspective: a floor from w = 1 at the bottom to w = 4 at the top. uv.y is the average of 0 and 1 weighed by 1 / w.
    In floor_[4]; memcpy(floor_, square, sizeof floor_); floor_[2].w = floor_[3].w = 4;
    t = Target(Wide, 16, 64, 1);
    Draw(t, Pipeline(@"place", @"where_"), floor_, 4, nil, nil);
    for (int y = 0; y < 64; y++) {
      float u = 1 - (y + .5f) / 64, x = 5.5f / 16, all = (1 - u) + u / 4;
      float across = x + u < 1 ? x : (1 - u) + (x + u - 1) / 4;  // the lower left triangle, then the upper right one
      Pixel(t, 5, y, c); wrong += !Near(c[1], u / 4 / all, 1e-4) || !Near(c[0], across / all, 1e-4);
    }
    CHECK(wrong == 0);
    // Partly behind the camera: still drawn in front of it.
    In behind[3] = {{{0, 0}, .5, 1}, {{4, 0}, .5, 1}, {{0, -4}, .5, -1}};
    Draw(t, Pipeline(@"place", @"where_"), behind, 3, nil, nil);
    Pixel(t, 9, 30, c); CHECK(c[2] == 9.5f);

    // Derivatives
    t = Target(Wide, 8, 8, 1);
    Draw(t, Pipeline(@"place", @"slope"), square, 4, nil, nil);
    Pixel(t, 4, 3, c); CHECK(c[0] == 5.5f * 5.5f - 4.5f * 4.5f && c[1] == 3 && c[2] == 2);
    Pixel(t, 5, 2, c); CHECK(c[0] == 5.5f * 5.5f - 4.5f * 4.5f && c[1] == 3);
    // Asked for by some pixels only, or by none
    for (int some = 0; some < 2; some++) {
      MTLFunctionConstantValues *k = [MTLFunctionConstantValues new];
      BOOL yes = some; [k setConstantValue:&yes type:MTLDataTypeBool atIndex:3];
      MTLRenderPipelineDescriptor *d = Pipeline(@"place", @"slope");
      d.fragmentFunction = [library newFunctionWithName:@"seldom" constantValues:k error:NULL];
      t = Target(Wide, 8, 8, 1);
      Draw(t, d, square, 4, nil, nil);
      for (int x = 0; x < 8; x++) {
        const float l = (x & ~1) + .5f, r = l + 1;
        Pixel(t, x, 3, c);
        CHECK(some && x >= 4 ? c[0] == r * r - l * l && c[1] == 3 : c[0] == x + .5f && c[1] == 3.5f);
      }
    }
    {
      MTLTextureDescriptor *d = [MTLTextureDescriptor texture2DDescriptorWithPixelFormat:MTLPixelFormatDepth32Float width:2 height:2 mipmapped:NO];
      d.textureType = MTLTextureType2DArray; d.arrayLength = 2; d.usage = MTLTextureUsageShaderRead;
      id<MTLTexture> depths = [device newTextureWithDescriptor:d];
      const float z[4] = {.1f, .2f, .3f, .4f};
      [depths replaceRegion:MTLRegionMake2D(0, 0, 2, 2) mipmapLevel:0 slice:1 withBytes:z bytesPerRow:8 bytesPerImage:16];
      id<MTLBuffer> four = [device newBufferWithLength:32 options:0];
      id<MTLCommandBuffer> b = [queue commandBuffer];
      id<MTLComputeCommandEncoder> e = [b computeCommandEncoder];
      [e setComputePipelineState:[device newComputePipelineStateWithFunction:[library newFunctionWithName:@"deep"] error:NULL]];
      [e setTexture:depths atIndex:0]; [e setBuffer:four offset:0 atIndex:0];
      [e dispatchThreads:MTLSizeMake(1, 1, 1) threadsPerThreadgroup:MTLSizeMake(1, 1, 1)]; [e endEncoding]; [b commit]; [b waitUntilCompleted];
      const float *g = four.contents;
      CHECK(g[0] == .3f && g[1] == .4f && g[2] == .2f && g[3] == .1f);  // lower left, lower right, upper right, upper left
      CHECK(g[4] == 1 && g[5] == 1 && g[6] == 0 && g[7] == 0);          // 0.25 is less than the two below
    }

    // Discarding, flat values, facing, instances
    t = Target(MTLPixelFormatBGRA8Unorm, 8, 8, 1);
    Draw(t, Pipeline(@"place", @"holes"), square, 4, nil, nil);
    uint8_t px[4];
    [t getBytes:px bytesPerRow:4 fromRegion:MTLRegionMake2D(3, 3, 1, 1) mipmapLevel:0]; CHECK(px[0] == 255);
    [t getBytes:px bytesPerRow:4 fromRegion:MTLRegionMake2D(4, 3, 1, 1) mipmapLevel:0]; CHECK(px[0] == 0 && px[3] == 0);
    t = Target(Wide, 8, 8, 1);
    Draw(t, Pipeline(@"place", @"flatly"), square, 4, nil, ^(id<MTLRenderCommandEncoder> e) { [e drawPrimitives:MTLPrimitiveTypeTriangleStrip vertexStart:0 vertexCount:4 instanceCount:3]; });
    Pixel(t, 0, 7, c); CHECK(c[0] == 0 && c[1] == 2 && c[2] == 0);  // counterclockwise is the back
    Pixel(t, 7, 0, c); CHECK(c[0] == 1 && c[2] == 0);
    Draw(t, Pipeline(@"place", @"flatly"), square, 4, nil, ^(id<MTLRenderCommandEncoder> e) { [e setCullMode:MTLCullModeBack]; [e drawPrimitives:MTLPrimitiveTypeTriangleStrip vertexStart:0 vertexCount:4]; });
    Pixel(t, 0, 7, c); CHECK(c[3] == 0);

    // Depth: the nearer square stays, whichever comes first. Then a stencil.
    MTLDepthStencilDescriptor *dd = [MTLDepthStencilDescriptor new];
    dd.depthCompareFunction = MTLCompareFunctionLess; dd.depthWriteEnabled = YES;
    id<MTLDepthStencilState> nearer = [device newDepthStencilStateWithDescriptor:dd];
    id<MTLTexture> z = Target(MTLPixelFormatDepth32Float_Stencil8, 8, 8, 1);
    In two[8]; memcpy(two, square, sizeof square); memcpy(two + 4, square, sizeof square);
    for (int i = 0; i < 4; i++) { two[i].z = .25f; two[4 + i].z = i % 2 ? .75f : 0; }
    t = Target(Wide, 8, 8, 1);
    Draw(t, Pipeline(@"place", @"one"), two, 8, ^(MTLRenderPassDescriptor *p) { p.depthAttachment.texture = z; }, ^(id<MTLRenderCommandEncoder> e) {
      [e setDepthStencilState:nearer];
      for (int i = 0; i < 2; i++) { float v[4] = {i + 1, 0, 0, 1}; [e setFragmentBytes:v length:16 atIndex:0]; [e drawPrimitives:MTLPrimitiveTypeTriangleStrip vertexStart:i * 4 vertexCount:4]; }
    });
    Pixel(t, 1, 4, c); CHECK(c[0] == 2); Pixel(t, 6, 4, c); CHECK(c[0] == 1);
    dd = [MTLDepthStencilDescriptor new];
    MTLStencilDescriptor *st = [MTLStencilDescriptor new]; st.depthStencilPassOperation = MTLStencilOperationReplace; dd.frontFaceStencil = dd.backFaceStencil = st;
    id<MTLDepthStencilState> marks = [device newDepthStencilStateWithDescriptor:dd];
    st.depthStencilPassOperation = MTLStencilOperationKeep; st.stencilCompareFunction = MTLCompareFunctionNotEqual; dd.frontFaceStencil = dd.backFaceStencil = st;
    id<MTLDepthStencilState> outside = [device newDepthStencilStateWithDescriptor:dd];
    memcpy(two, square, sizeof square); two[1].p[0] = two[3].p[0] = 0;  // the left half
    Draw(t, Pipeline(@"place", @"one"), two, 8, ^(MTLRenderPassDescriptor *p) { p.stencilAttachment.texture = z; }, ^(id<MTLRenderCommandEncoder> e) {
      [e setStencilReferenceValue:1];
      for (int i = 0; i < 2; i++) { float v[4] = {i + 1, 0, 0, 1}; [e setDepthStencilState:i ? outside : marks]; [e setFragmentBytes:v length:16 atIndex:0]; [e drawPrimitives:MTLPrimitiveTypeTriangleStrip vertexStart:i * 4 vertexCount:4]; }
    });
    Pixel(t, 1, 4, c); CHECK(c[0] == 1); Pixel(t, 6, 4, c); CHECK(c[0] == 2);

    // Blending, write masks, scissors and viewports
    MTLRenderPipelineDescriptor *over = Pipeline(@"place", @"one");
    MTLRenderPipelineColorAttachmentDescriptor *o = over.colorAttachments[0];
    o.blendingEnabled = YES; o.sourceRGBBlendFactor = MTLBlendFactorSourceAlpha; o.destinationRGBBlendFactor = o.destinationAlphaBlendFactor = MTLBlendFactorOneMinusSourceAlpha; o.writeMask = MTLColorWriteMaskAll & ~MTLColorWriteMaskBlue;
    Draw(t, over, square, 4, ^(MTLRenderPassDescriptor *p) { p.colorAttachments[0].clearColor = MTLClearColorMake(.5, 1, .25, 1); }, ^(id<MTLRenderCommandEncoder> e) {
      float v[4] = {1, 0, 1, .25f};
      [e setFragmentBytes:v length:16 atIndex:0]; [e setScissorRect:(MTLScissorRect){0, 0, 4, 8}]; [e drawPrimitives:MTLPrimitiveTypeTriangleStrip vertexStart:0 vertexCount:4];
    });
    Pixel(t, 3, 3, c); CHECK(Near(c[0], .625f, 1e-6) && Near(c[1], .75f, 1e-6) && c[2] == .25f && Near(c[3], 1, 1e-6));
    Pixel(t, 4, 3, c); CHECK(c[0] == .5f && c[1] == 1);
    Draw(t, Pipeline(@"place", @"where_"), square, 4, nil, ^(id<MTLRenderCommandEncoder> e) { [e setViewport:(MTLViewport){4, 2, 4, 4, 0, 1}]; [e drawPrimitives:MTLPrimitiveTypeTriangleStrip vertexStart:0 vertexCount:4]; });
    Pixel(t, 4, 2, c); CHECK(Near(c[0], .125f, 1e-6) && Near(c[1], .875f, 1e-6)); Pixel(t, 3, 2, c); CHECK(c[3] == 0);

    // Four samples: an edge down the middle of a pixel covers half of it.
    id<MTLTexture> many = Target(Wide, 8, 8, 4);
    In half[4]; memcpy(half, square, sizeof half); half[1].p[0] = half[3].p[0] = 3.5f / 4 - 1;
    Draw(many, Pipeline(@"place", @"one"), half, 4, ^(MTLRenderPassDescriptor *p) { p.colorAttachments[0].resolveTexture = t; p.colorAttachments[0].storeAction = MTLStoreActionMultisampleResolve; },
         ^(id<MTLRenderCommandEncoder> e) { float v[4] = {1, 1, 1, 1}; [e setFragmentBytes:v length:16 atIndex:0]; [e drawPrimitives:MTLPrimitiveTypeTriangleStrip vertexStart:0 vertexCount:4]; });
    Pixel(t, 2, 4, c); CHECK(c[0] == 1); Pixel(t, 3, 4, c); CHECK(c[0] == .5f); Pixel(t, 4, 4, c); CHECK(c[0] == 0);

    // Textures: linear between two texels, nearest with repeat
    id<MTLTexture> two2 = Target(MTLPixelFormatRG8Unorm, 2, 1, 1);
    uint8_t rg[4] = {0, 255, 255, 0};
    [two2 replaceRegion:MTLRegionMake2D(0, 0, 2, 1) mipmapLevel:0 withBytes:rg bytesPerRow:4];
    MTLSamplerDescriptor *sd = [MTLSamplerDescriptor new]; sd.minFilter = sd.magFilter = MTLSamplerMinMagFilterLinear;
    id<MTLSamplerState> smooth = [device newSamplerStateWithDescriptor:sd];
    Draw(t, Pipeline(@"place", @"pictures"), square, 4, nil, ^(id<MTLRenderCommandEncoder> e) { [e setFragmentTexture:two2 atIndex:0]; [e setFragmentSamplerState:smooth atIndex:0]; [e drawPrimitives:MTLPrimitiveTypeTriangleStrip vertexStart:0 vertexCount:4]; });
    Pixel(t, 3, 0, c); CHECK(Near(c[0], 3.5f / 4 - .5f, 1e-5) && Near(c[1], 1.5f - 3.5f / 4, 1e-5) && c[2] == 0 && c[3] == 1);
    Pixel(t, 0, 0, c); CHECK(c[0] == 0 && c[1] == 1); Pixel(t, 7, 0, c); CHECK(c[0] == 1 && c[2] == 1);

    // Points and attributes, with indices
    In dot[1] = {{{0, 0}, 0, 1}};
    Draw(t, Pipeline(@"place", @"dots"), dot, 1, nil, ^(id<MTLRenderCommandEncoder> e) { [e drawPrimitives:MTLPrimitiveTypePoint vertexStart:0 vertexCount:1]; });
    Pixel(t, 2, 5, c); CHECK(Near(c[0], .125f, 1e-6) && Near(c[1], .875f, 1e-6) && c[3] == 1); Pixel(t, 6, 5, c); CHECK(c[3] == 0);
    MTLRenderPipelineDescriptor *ad = Pipeline(@"attributed", @"flatly");
    ad.vertexDescriptor = [MTLVertexDescriptor vertexDescriptor];
    ad.vertexDescriptor.attributes[0].format = MTLVertexFormatFloat2; ad.vertexDescriptor.attributes[1].format = MTLVertexFormatFloat3; ad.vertexDescriptor.attributes[1].offset = 8; ad.vertexDescriptor.layouts[0].stride = 20;
    static const float data[20] = {9, 9, 9, 9, 9, -1, -1, .5f, .25f, 0, 3, -1, .5f, .25f, 0, -1, 3, .5f, .25f, 0};
    uint16_t order[3] = {1, 2, 3};
    id<MTLBuffer> ib = [device newBufferWithBytes:order length:6 options:0];
    Draw(t, ad, NULL, 0, nil, ^(id<MTLRenderCommandEncoder> e) { [e setVertexBytes:data length:sizeof data atIndex:0]; [e drawIndexedPrimitives:MTLPrimitiveTypeTriangle indexCount:3 indexType:MTLIndexTypeUInt16 indexBuffer:ib indexBufferOffset:0]; });
    Pixel(t, 7, 0, c); CHECK(c[0] == .5f && c[1] == .25f && c[3] == 1);

    // Compute: each thread once, with a grid that groups don't fill, and a function constant
    id<MTLBuffer> out = [device newBufferWithLength:4 * 7 * 5 options:0];
    for (int twice = 0; twice < 2; twice++) {
      MTLFunctionConstantValues *k = [MTLFunctionConstantValues new];
      BOOL yes = twice; [k setConstantValue:&yes type:MTLDataTypeBool atIndex:2];
      id<MTLCommandBuffer> b = [queue commandBuffer];
      id<MTLComputeCommandEncoder> e = [b computeCommandEncoder];
      [e setComputePipelineState:[device newComputePipelineStateWithFunction:[library newFunctionWithName:@"count" constantValues:k error:NULL] error:NULL]];
      [e setBuffer:out offset:0 atIndex:0]; [e dispatchThreads:MTLSizeMake(7, 5, 1) threadsPerThreadgroup:MTLSizeMake(4, 2, 1)]; [e endEncoding]; [b commit];
    }
    for (int i = 0; i < 35; i++) wrong += ((uint32_t *)out.contents)[i] != 3u * (1 + i % 7 % 4);
    CHECK(wrong == 0);
    // Threads that wait for each other
    float in[48], *sum;
    for (int i = 0; i < 48; i++) in[i] = i;
    out = [device newBufferWithLength:sizeof in options:0]; sum = out.contents;
    id<MTLCommandBuffer> b = [queue commandBuffer];
    id<MTLComputeCommandEncoder> e = [b computeCommandEncoder];
    [e setComputePipelineState:[device newComputePipelineStateWithFunction:[library newFunctionWithName:@"sums"] error:NULL]];
    [e setBuffer:out offset:0 atIndex:0]; [e setBytes:in length:sizeof in atIndex:1]; [e setThreadgroupMemoryLength:64 atIndex:0];
    [e dispatchThreadgroups:MTLSizeMake(3, 1, 1) threadsPerThreadgroup:MTLSizeMake(16, 1, 1)];
    // and a texture to a texture
    id<MTLTexture> from = Target(MTLPixelFormatBGRA8Unorm, 4, 4, 1), to = Target(MTLPixelFormatRGBA8Unorm, 4, 4, 1);
    uint8_t bgra[4] = {255, 0, 51, 128};
    [from replaceRegion:MTLRegionMake2D(1, 2, 1, 1) mipmapLevel:0 withBytes:bgra bytesPerRow:4];
    [e setComputePipelineState:[device newComputePipelineStateWithFunction:[library newFunctionWithName:@"paint"] error:NULL]];
    [e setTexture:from atIndex:0]; [e setTexture:to atIndex:1]; [e dispatchThreadgroups:MTLSizeMake(4, 4, 1) threadsPerThreadgroup:MTLSizeMake(1, 1, 1)];
    float *r;
    id<MTLBuffer> numbers = [device newBufferWithLength:80 options:0]; r = numbers.contents;
    [e setComputePipelineState:[device newComputePipelineStateWithFunction:[library newFunctionWithName:@"math"] error:NULL]];
    [e setBuffer:numbers offset:0 atIndex:0]; [e dispatchThreadgroups:MTLSizeMake(1, 1, 1) threadsPerThreadgroup:MTLSizeMake(1, 1, 1)];
    [e endEncoding]; [b commit];
    CHECK(sum[0] == 120 && sum[15] == 120 && sum[16] == 376 && sum[47] == 632);
    [to getBytes:px bytesPerRow:4 fromRegion:MTLRegionMake2D(1, 2, 1, 1) mipmapLevel:0]; CHECK(px[0] == 204 && px[1] == 255 && px[2] == 0 && px[3] == 128);
    const float want[17] = {15, 18, 23, -3, 16, 1.5f, .15625f, .75f, 32, 41, 5, 1, 0, 3, -1, -1, 56};
    for (int i = 0; i < 17; i++) if (!Near(r[i], want[i], 1e-4)) { printf("math %d: %g, not %g\n", i, r[i], want[i]); wrong++; }
    CHECK(wrong == 0);
  }
  @autoreleasepool {
    NSError *error = nil;
    id<MTLLibrary> more = [device newLibraryWithSource:Libraries options:nil error:&error];
    if (!more) printf("%s\n", error.localizedDescription.UTF8String);
    id<MTLBuffer> numbers = [device newBufferWithLength:80 options:0];
    id<MTLCommandBuffer> b = [queue commandBuffer];
    id<MTLComputeCommandEncoder> e = [b computeCommandEncoder];
    [e setComputePipelineState:[device newComputePipelineStateWithFunction:[more newFunctionWithName:@"gaps"] error:NULL]];
    [e setBuffer:numbers offset:0 atIndex:0]; [e dispatchThreadgroups:MTLSizeMake(1, 1, 1) threadsPerThreadgroup:MTLSizeMake(1, 1, 1)];
    [e endEncoding]; [b commit];
    const float want[18] = {1.5f, 7, 2, 6, 4, 3, 1.5f, 1, 6, 10, 42, 3, 5, 5, 5, 32, 556, 80}, *r = numbers.contents;
    int wrong = 0;
    for (int i = 0; i < 18; i++) if (!Near(r[i], want[i], 1e-4)) { printf("gaps %d: %g, not %g\n", i, r[i], want[i]); wrong++; }
    CHECK(wrong == 0);
    for (NSString *name in @[@"order_half", @"order_short"]) {  // 2 and 1 in 16 bits each
      const uint16_t two = [name isEqual:@"order_half"] ? 0x4000 : 2, one = [name isEqual:@"order_half"] ? 0x3c00 : 1;
      uint16_t *d = numbers.contents;
      d[0] = two; d[1] = one; d[2] = 77;
      b = [queue commandBuffer]; e = [b computeCommandEncoder];
      [e setComputePipelineState:[device newComputePipelineStateWithFunction:[more newFunctionWithName:name] error:NULL]];
      [e setBuffer:numbers offset:0 atIndex:0]; [e dispatchThreadgroups:MTLSizeMake(1, 1, 1) threadsPerThreadgroup:MTLSizeMake(1, 1, 1)];
      [e endEncoding]; [b commit];
      CHECK(d[0] == one && d[1] == two && d[2] == 77);
    }
  }
  @autoreleasepool {
    id<MTLLibrary> ways = [device newLibraryWithSource:Ways options:nil error:NULL];
    enum { W = 97, H = 64 };
    int wrong = 0;
    for (int which = 0; which < 5; which++) {
      static float px[2][W * H * 4];
      for (int one = 0; one < 2; one++) {
        MTLRenderPipelineDescriptor *d = [MTLRenderPipelineDescriptor new];
        d.vertexFunction = [ways newFunctionWithName:@"corner"], d.fragmentFunction = [ways newFunctionWithName:one ? @"single" : @"eight"];
        d.colorAttachments[0].pixelFormat = MTLPixelFormatRGBA32Float;
        id<MTLTexture> out = Target(MTLPixelFormatRGBA32Float, W, H, 1);
        MTLRenderPassDescriptor *pass = [MTLRenderPassDescriptor new];
        pass.colorAttachments[0].texture = out, pass.colorAttachments[0].loadAction = MTLLoadActionClear, pass.colorAttachments[0].storeAction = MTLStoreActionStore;
        id<MTLCommandBuffer> b = [queue commandBuffer];
        id<MTLRenderCommandEncoder> e = [b renderCommandEncoderWithDescriptor:pass];
        [e setRenderPipelineState:[device newRenderPipelineStateWithDescriptor:d error:NULL]];
        [e setFragmentBytes:&which length:4 atIndex:0];
        [e drawPrimitives:MTLPrimitiveTypeTriangleStrip vertexStart:0 vertexCount:4]; [e endEncoding]; [b commit]; [b waitUntilCompleted];
        [out getBytes:px[one] bytesPerRow:W * 16 fromRegion:MTLRegionMake2D(0, 0, W, H) mipmapLevel:0];
      }
      int bad = 0, different = 0;
      for (int i = 0; i < W * H * 4; i++) bad += fabsf(px[0][i] - px[1][i]) > 1e-3f, different += px[1][i] != px[1][i % 4];
      if (bad > 8 || different < W * H / 4) printf("way %d: %d wrong, %d drawn\n", which, bad, different), wrong++;
    }
    CHECK(wrong == 0);
  }
  @autoreleasepool {
    // Threads in groups seven wide run one at a time, wider groups eight at once.
    NSError *error = nil;
    id<MTLLibrary> threads = [device newLibraryWithSource:Threads options:nil error:&error];
    if (!threads) printf("%s\n", error.localizedDescription.UTF8String);
    enum { W = 97, H = 13 };
    struct { float size[2], k; int most; } set = {{W, H}, .3f, 4};
    int wrong = 0;
    const MTLPixelFormat formats[] = {MTLPixelFormatRGBA32Float, MTLPixelFormatRGBA8Unorm, MTLPixelFormatBGRA8Unorm, MTLPixelFormatRGBA16Float, MTLPixelFormatR32Float, MTLPixelFormatRGBA8Unorm_sRGB};
    for (NSString *name in @[@"reads", @"ways", @"corners", @"numbers", @"pairs_"]) for (int f = 0; f < 6; f++) {
      static uint8_t px[2][W * H * 16];
      static float of[2][W * H * 2];
      id<MTLTexture> from = Target(formats[f], W, H, 1);
      const int bytes = f == 0 ? 16 : f == 3 ? 8 : 4;
      static uint8_t start[W * H * 16];
      for (int i = 0; i < W * H * 4; i++) {
        const float v = (i * 37 % 101) / 101.f;
        if (f == 0 || f == 4) ((float *)start)[i] = v; else if (f == 3) ((uint16_t *)start)[i] = 0x3000 + i * 37 % 2048; else start[i] = v * 255;
      }
      [from replaceRegion:MTLRegionMake2D(0, 0, W, H) mipmapLevel:0 withBytes:start bytesPerRow:W * bytes];
      for (int wide = 0; wide < 2; wide++) {
        id<MTLTexture> to = Target(formats[f], W, H, 1);
        [to replaceRegion:MTLRegionMake2D(0, 0, W, H) mipmapLevel:0 withBytes:start bytesPerRow:W * bytes];
        id<MTLBuffer> buffer = [device newBufferWithLength:sizeof of[0] options:0];
        for (int i = 0; i < W * H * 2; i++) ((float *)buffer.contents)[i] = i * .25f;
        id<MTLCommandBuffer> b = [queue commandBuffer];
        id<MTLComputeCommandEncoder> e = [b computeCommandEncoder];
        [e setComputePipelineState:[device newComputePipelineStateWithFunction:[threads newFunctionWithName:name] error:NULL]];
        [e setTexture:from atIndex:0]; [e setTexture:to atIndex:1]; [e setBuffer:buffer offset:0 atIndex:0]; [e setBytes:&set length:sizeof set atIndex:1];
        [e dispatchThreads:MTLSizeMake(W, H, 1) threadsPerThreadgroup:MTLSizeMake(wide ? 20 : 7, 4, 1)]; [e endEncoding]; [b commit]; [b waitUntilCompleted];
        [to getBytes:px[wide] bytesPerRow:W * bytes fromRegion:MTLRegionMake2D(0, 0, W, H) mipmapLevel:0];
        memcpy(of[wide], buffer.contents, sizeof of[0]);
      }
      int bad = 0, changed = 0;
      for (int i = 0; i < W * H * 2; i++) bad += fabsf(of[0][i] - of[1][i]) > 1e-3f, changed += of[1][i] != i * .25f;
      for (int i = 0; i < W * H * bytes; i++) changed += px[1][i] != start[i];
      if (f == 0 || f == 4) for (int i = 0; i < W * H * bytes / 4; i++) bad += fabsf(((float *)px[0])[i] - ((float *)px[1])[i]) > 1e-5f;
      else if (f == 3) for (int i = 0; i < W * H * 4; i++) bad += abs(((uint16_t *)px[0])[i] - ((uint16_t *)px[1])[i]) > 1;
      else for (int i = 0; i < W * H * 4; i++) bad += abs(px[0][i] - px[1][i]) > 1;
      if (bad || changed < W * H / 2) printf("%s, format %d: %d wrong, %d changed\n", name.UTF8String, f, bad, changed), wrong++;
    }
    CHECK(wrong == 0);
  }
  @autoreleasepool {
    // Eight pixels at once give what one at a time gives, for every way to read a texture, and blending
    id<MTLLibrary> pairs = [device newLibraryWithSource:Pairs options:nil error:NULL];
    CHECK(pairs);
    struct { float turn[16]; uint16_t tint[4]; float pad[2], light[4], weights[3]; uint8_t gray; } u = {{1, .1f, 0, 0, 0, 1, .2f, 0, 0, 0, .9f, 0, 0, 0, 0, 1}, {0x3800, 0x3400, 0x3c00, 0x3c00}, {0}, {.3f, .4f, .8f}, {1, .5f, 2}};
    const MTLPixelFormat from[] = {MTLPixelFormatRGBA8Unorm, MTLPixelFormatBGRA8Unorm_sRGB, MTLPixelFormatR8Unorm, MTLPixelFormatR16Float, MTLPixelFormatRG16Float, MTLPixelFormatRGBA16Float, MTLPixelFormatR32Float, MTLPixelFormatRG32Float, MTLPixelFormatRGBA32Float, MTLPixelFormatRG8Unorm};
    const int bytes[] = {4, 4, 1, 2, 4, 8, 4, 8, 16, 2};
    const MTLPixelFormat to[] = {MTLPixelFormatBGRA8Unorm, MTLPixelFormatRGBA16Float, MTLPixelFormatRGBA32Float, MTLPixelFormatRG16Float, MTLPixelFormatR16Float};
    const int toBytes[] = {4, 8, 16, 4, 2};
    enum { W = 61, H = 37 };
    int wrong = 0;
    for (int k = 0; k < 40; k++) {
      const int f = k % 10, target = k % 5, blending = k / 5 % 4;
      id<MTLTexture> t = Target(from[f], 23, 19, 1);
      uint8_t *raw = malloc(23 * 19 * 16);
      for (int i = 0; i < 23 * 19 * bytes[f]; i++) raw[i] = i * 151 + i / 7;
      if (from[f] == MTLPixelFormatR16Float || from[f] == MTLPixelFormatRG16Float || from[f] == MTLPixelFormatRGBA16Float) for (int i = 0; i < 23 * 19 * bytes[f] / 2; i++) ((uint16_t *)raw)[i] = 0x3000 + i * 611 % 0xc00;
      if (from[f] == MTLPixelFormatR32Float || from[f] == MTLPixelFormatRG32Float || from[f] == MTLPixelFormatRGBA32Float) for (int i = 0; i < 23 * 19 * bytes[f] / 4; i++) ((float *)raw)[i] = i * 611 % 1000 / 1000.f;
      [t replaceRegion:MTLRegionMake2D(0, 0, 23, 19) mipmapLevel:0 withBytes:raw bytesPerRow:23 * bytes[f]];
      free(raw);
      MTLSamplerDescriptor *how = [MTLSamplerDescriptor new];
      how.magFilter = how.minFilter = k / 10 % 2 ? MTLSamplerMinMagFilterNearest : MTLSamplerMinMagFilterLinear;
      const MTLSamplerAddressMode modes[] = {MTLSamplerAddressModeClampToEdge, MTLSamplerAddressModeRepeat, MTLSamplerAddressModeMirrorRepeat, MTLSamplerAddressModeClampToZero, (MTLSamplerAddressMode)5};
      how.sAddressMode = modes[k % 5], how.tAddressMode = modes[k / 3 % 5];
      id<MTLSamplerState> sampler = [device newSamplerStateWithDescriptor:how];
      u.gray = k % 7 == 6;
      static uint8_t px[2][W * H * 16];
      for (int one = 0; one < 2; one++) {
        MTLRenderPipelineDescriptor *d = [MTLRenderPipelineDescriptor new];
        d.vertexFunction = [pairs newFunctionWithName:@"corner"], d.fragmentFunction = [pairs newFunctionWithName:one ? @"single" : @"eight"];
        MTLRenderPipelineColorAttachmentDescriptor *c = d.colorAttachments[0];
        c.pixelFormat = to[target];
        c.blendingEnabled = blending != 0;
        if (blending) c.sourceRGBBlendFactor = blending == 1 ? MTLBlendFactorOne : blending == 2 ? MTLBlendFactorSourceAlpha : MTLBlendFactorDestinationColor, c.destinationRGBBlendFactor = c.destinationAlphaBlendFactor = blending == 3 ? MTLBlendFactorOne : MTLBlendFactorOneMinusSourceAlpha;
        if (k % 9 == 8) c.writeMask = MTLColorWriteMaskRed | MTLColorWriteMaskAlpha;
        id<MTLTexture> out = Target(to[target], W, H, 1);
        MTLRenderPassDescriptor *pass = [MTLRenderPassDescriptor new];
        pass.colorAttachments[0].texture = out, pass.colorAttachments[0].loadAction = MTLLoadActionClear, pass.colorAttachments[0].storeAction = MTLStoreActionStore, pass.colorAttachments[0].clearColor = MTLClearColorMake(.2, .4, .6, .8);
        id<MTLCommandBuffer> b = [queue commandBuffer];
        id<MTLRenderCommandEncoder> e = [b renderCommandEncoderWithDescriptor:pass];
        [e setRenderPipelineState:[device newRenderPipelineStateWithDescriptor:d error:NULL]];
        [e setFragmentBytes:&u length:sizeof u atIndex:0]; [e setFragmentTexture:t atIndex:0]; [e setFragmentSamplerState:sampler atIndex:0];
        [e drawPrimitives:MTLPrimitiveTypeTriangleStrip vertexStart:0 vertexCount:4]; [e endEncoding]; [b commit]; [b waitUntilCompleted];
        [out getBytes:px[one] bytesPerRow:W * toBytes[target] fromRegion:MTLRegionMake2D(0, 0, W, H) mipmapLevel:0];
      }
      int bad = 0, different = 0;
      if (target == 0) for (int i = 0; i < W * H * 4; i++) bad += abs(px[0][i] - px[1][i]) > 1, different += px[1][i] != px[1][i % 4];
      else if (target == 2) for (int i = 0; i < W * H * 4; i++) bad += fabsf(((float *)px[0])[i] - ((float *)px[1])[i]) > 2e-3f, different += ((float *)px[1])[i] != ((float *)px[1])[i % 4];
      else for (int i = 0; i < W * H * toBytes[target] / 2; i++) bad += abs(((uint16_t *)px[0])[i] - ((uint16_t *)px[1])[i]) > 8 && ((((uint16_t *)px[1])[i] & 0x7fff) > 0x1c00), different += ((uint16_t *)px[1])[i] != ((uint16_t *)px[1])[i % 4];
      if (bad > 3 || different < W * H / 4) printf("pair %d: %d wrong, %d drawn\n", k, bad, different), wrong++;
    }
    CHECK(wrong == 0);
  }
  @autoreleasepool {
    // Slopes and smaller levels of a texture, with one and four samples, depth, and two floors that cross
    NSError *error = nil;
    id<MTLLibrary> slopes = [device newLibraryWithSource:Slopes options:nil error:&error];
    if (!slopes) printf("%s\n", error.localizedDescription.UTF8String);
    enum { W = 75, H = 58 };
    MTLTextureDescriptor *leveled = [MTLTextureDescriptor texture2DDescriptorWithPixelFormat:MTLPixelFormatRGBA8Unorm_sRGB width:32 height:32 mipmapped:YES];
    id<MTLTexture> t = [device newTextureWithDescriptor:leveled];
    for (int l = 0; l < 6; l++) {
      uint8_t raw[32 * 32 * 4];
      for (int i = 0; i < 32 * 32 * 4; i++) raw[i] = i % 4 == 3 ? 255 : (i / 4 + i / 128 + i % 4 * 5 + l) % 9 * 28 / (l + 1);
      [t replaceRegion:MTLRegionMake2D(0, 0, 32 >> l, 32 >> l) mipmapLevel:l withBytes:raw bytesPerRow:(32 >> l) * 4];
    }
    int wrong = 0;
    for (int k = 0; k < 60; k++) {
      int which = k % 5, samples = k / 5 % 2 ? 4 : 1, mips = k / 10 % 3;
      const MTLPixelFormat format = k / 10 % 2 ? MTLPixelFormatBGRA8Unorm_sRGB : MTLPixelFormatRGBA8Unorm;
      static uint8_t px[2][W * H * 4];
      for (int one = 0; one < 2; one++) {
        MTLSamplerDescriptor *how = [MTLSamplerDescriptor new];
        how.minFilter = k / 30 ? MTLSamplerMinMagFilterNearest : MTLSamplerMinMagFilterLinear, how.magFilter = MTLSamplerMinMagFilterLinear, how.mipFilter = (MTLSamplerMipFilter)mips;
        how.sAddressMode = how.tAddressMode = MTLSamplerAddressModeRepeat;
        MTLRenderPipelineDescriptor *d = [MTLRenderPipelineDescriptor new];
        d.vertexFunction = [slopes newFunctionWithName:@"floor_"], d.fragmentFunction = [slopes newFunctionWithName:one ? @"single" : @"eight"];
        d.colorAttachments[0].pixelFormat = format, d.depthAttachmentPixelFormat = MTLPixelFormatDepth32Float, d.rasterSampleCount = samples;
        d.colorAttachments[0].blendingEnabled = k % 3 == 2, d.colorAttachments[0].destinationRGBBlendFactor = MTLBlendFactorOneMinusSourceAlpha;
        MTLDepthStencilDescriptor *nearer = [MTLDepthStencilDescriptor new];
        nearer.depthCompareFunction = MTLCompareFunctionLess, nearer.depthWriteEnabled = YES;
        id<MTLTexture> out = Target(format, W, H, 1), many = samples > 1 ? Target(format, W, H, samples) : out, depth = Target(MTLPixelFormatDepth32Float, W, H, samples);
        MTLRenderPassDescriptor *pass = [MTLRenderPassDescriptor new];
        pass.colorAttachments[0].texture = many, pass.colorAttachments[0].loadAction = MTLLoadActionClear, pass.colorAttachments[0].clearColor = MTLClearColorMake(.2, .4, .6, 1);
        pass.colorAttachments[0].storeAction = samples > 1 ? MTLStoreActionMultisampleResolve : MTLStoreActionStore;
        if (samples > 1) pass.colorAttachments[0].resolveTexture = out;
        pass.depthAttachment.texture = depth, pass.depthAttachment.loadAction = MTLLoadActionClear, pass.depthAttachment.clearDepth = 1;
        id<MTLCommandBuffer> b = [queue commandBuffer];
        id<MTLRenderCommandEncoder> e = [b renderCommandEncoderWithDescriptor:pass];
        [e setRenderPipelineState:[device newRenderPipelineStateWithDescriptor:d error:NULL]]; [e setDepthStencilState:[device newDepthStencilStateWithDescriptor:nearer]];
        [e setFragmentBytes:&which length:4 atIndex:0]; [e setFragmentTexture:t atIndex:0]; [e setFragmentSamplerState:[device newSamplerStateWithDescriptor:how] atIndex:0];
        [e drawPrimitives:MTLPrimitiveTypeTriangleStrip vertexStart:0 vertexCount:4 instanceCount:2]; [e endEncoding]; [b commit]; [b waitUntilCompleted];
        [out getBytes:px[one] bytesPerRow:W * 4 fromRegion:MTLRegionMake2D(0, 0, W, H) mipmapLevel:0];
      }
      int bad = 0, different = 0;
      for (int i = 0; i < W * H * 4; i++) bad += abs(px[0][i] - px[1][i]) > 2, different += px[1][i] != px[1][i % 4];
      if (bad > 8 || different < W * H / 2) printf("slope %d: %d wrong, %d drawn\n", k, bad, different), wrong++;
    }
    CHECK(wrong == 0);
  }
  @autoreleasepool {
    // A cast between vectors converts the numbers and never takes over their bits, and true is 1 in what comparing vectors gives.
    NSError *problem = nil;
    id<MTLLibrary> casts = [device newLibraryWithSource:@"\
#include <metal_stdlib>\n\
#include <TargetConditionals.h>\n\
#include <metal_type_traits>\n\
#if !TARGET_OS_SIMULATOR || TARGET_OS_OSX\n\
#error The simulator has its own switches\n\
#endif\n\
struct Seen { metal::float4 position [[position]]; metal::float2 uv; };\n\
typedef ::Seen Same;\n\
vertex ::Seen seen(uint id [[vertex_id]], ushort view [[amplification_id]], ushort views [[amplification_count]], constant metal::float4x4 *all [[buffer(0)]]) { Same o; o.position = all[view] * ::metal::float4(id, 0, 0, views); o.uv = metal::float2(0.5); return o; }\n\
using namespace metal;\n\
static float2 twice(float2);\n\
static float2 twice(float2 v) { return v * 2; }\n\
struct S { float2 a[2]; };\n\
kernel void casts(device float *o [[buffer(0)]], uint i [[thread_position_in_grid]]) {\n\
  float2 p = float2(i) + float2(5.5, 9.75); S s; s.a[1] = p;\n\
  int2 whole = (int2)p, m = -(int2)s.a[1].yx; uint2 u = static_cast<uint2>(twice(p)); ushort2 q = (ushort2)(int2)p; float2 f = (float2)q / 2.0, g = (float2)twice((float2)whole).yx;\n\
  float v[12] = {float(whole.x), float(whole.y), float(m.x), float(m.y), float(u.x), float(u.y), f.x, f.y, g.x, g.y, ((float3)2.0).z, float((p > (float2)whole).x)};\n\
  for (int k = 0; k < 12; k++) o[i * 12 + k] = v[k]; }\n\
namespace outer { constant float more [[function_constant(0)]]; constant short2 pair [[function_constant(5)]]; constant half tenth [[function_constant(6)]]; static float mod(float a, float b) { return a - b * floor(a / b); }\n\
namespace inner { constant float two = 2; kernel void apart(device float *o [[buffer(0)]], uint i [[thread_position_in_grid]]) { o[i] = outer::mod(i, inner::two) + more + pair.y * 100 + tenth; } } }\n\
template <typename T, int N> static vec<T, N> smaller(vec<T, N> a, vec<T, N> b) { return select(a, b, b<a && a>0); }\n\
template <typename T, typename E = typename enable_if<is_floating_point<typename make_scalar<T>::type>::value>::type> static T rest(T x, T y) { return x - y * floor(x / y); }\n\
template <typename T> static enable_if_t<is_integral_v<T>, float> kind(T) { return 1; }\n\
template <typename T> static enable_if_t<is_floating_point_v<T>, float> kind(T) { return 2; }\n\
kernel void truths(device float *o [[buffer(0)]], uint i [[thread_position_in_grid]]) {\n\
  float2 p = float2(i) + float2(5.5, 9.75), q = p - 1; bool2 b = p > q, whole = bool2(0.5, 0); bool2 on = true; int n = 3; bool one = n > 2 && p.x > 100 || !whole.y;\n\
  float2 v = smaller<float, 2>(p, q); for (int k = 0; k < 3 && v.x > 0; k++) v -= float2(v > 2);\n\
  float r[12] = {rest(p, float2(4)).y - fmod(p.y, 4) + kind(i) * (is_same_v<float2, make_vector_t<float, 2>> ? kind(p.x) - 1 : 0), float(b.x + b.y), float2(whole).x, float2(on).y, float(one), v.x, v.y, float((ushort2(p) == 5).x), float2(!(p < 3) == bool2(true)).x, float3(bool3(p > 7, true)).x, float2(p > q && p < 3 || p != q).y, dot(float2(!b), float2(1))};\n\
  for (int k = 0; k < 12; k++) o[i * 12 + k] = r[k]; }\n\
kernel void curves(device float *o [[buffer(0)]], constant float2 *in [[buffer(1)]], uint i [[thread_position_in_grid]]) {\n\
  float a = in[i].x, b = in[i].y, in_one = a / 8;\n\
  float r[12] = {tan(a), asin(in_one), acos(in_one), atan(a), sinh(a), cosh(a), tanh(a), atan2(a, b), fmod(a, b), pow(abs(a), b), log(abs(a)), exp(b)};\n\
  for (int k = 0; k < 12; k++) o[i * 12 + k] = r[k]; }\n" options:nil error:&problem];
    if (!casts) printf("%s\n", problem.localizedDescription.UTF8String);
    CHECK(casts != nil && [casts newFunctionWithName:@"seen"]);
    {
      // Functions and function constants in a namespace have it in their names.
      MTLFunctionConstantValues *v = [MTLFunctionConstantValues new];
      const float more = 10;
      [v setConstantValue:&more type:MTLDataTypeFloat withName:@"outer::more"];
      const int16_t pair[2] = {7, -3};
      const uint16_t half = 0x3800;  // 0.5
      [v setConstantValue:pair type:MTLDataTypeShort2 withName:@"outer::pair"]; [v setConstantValue:&half type:MTLDataTypeHalf atIndex:6];
      id<MTLFunction> f = [casts newFunctionWithName:@"outer::inner::apart" constantValues:v error:&problem];
      CHECK(f && ![casts newFunctionWithName:@"apart"]);
      id<MTLBuffer> out = [device newBufferWithLength:20 * 4 options:0];
      id<MTLCommandBuffer> b = [queue commandBuffer];
      id<MTLComputeCommandEncoder> e = [b computeCommandEncoder];
      [e setComputePipelineState:[device newComputePipelineStateWithFunction:f error:NULL]];
      [e setBuffer:out offset:0 atIndex:0];
      [e dispatchThreads:MTLSizeMake(20, 1, 1) threadsPerThreadgroup:MTLSizeMake(20, 1, 1)];
      [e endEncoding]; [b commit]; [b waitUntilCompleted];
      CHECK(((float *)out.contents)[4] == -289.5f && ((float *)out.contents)[19] == -288.5f);
    }
    {
      // Curves for eight pixels at once, also where a slope, a sign or a division changes
      const int count = 64;
      id<MTLBuffer> out = [device newBufferWithLength:count * 12 * 4 options:0], in = [device newBufferWithLength:count * 8 options:0];
      float *given = (float *)in.contents;
      for (int i = 0; i < count; i++) given[i * 2] = (i - 32) / 4.f, given[i * 2 + 1] = (i * 7 % 13 - 6) * 0.75f;
      id<MTLCommandBuffer> b = [queue commandBuffer];
      id<MTLComputeCommandEncoder> e = [b computeCommandEncoder];
      [e setComputePipelineState:[device newComputePipelineStateWithFunction:[casts newFunctionWithName:@"curves"] error:NULL]];
      [e setBuffer:out offset:0 atIndex:0]; [e setBuffer:in offset:0 atIndex:1];
      [e dispatchThreads:MTLSizeMake(count, 1, 1) threadsPerThreadgroup:MTLSizeMake(count, 1, 1)];
      [e endEncoding]; [b commit]; [b waitUntilCompleted];
      int off = 0;
      for (int i = 0; i < count; i++) {
        const double x = given[i * 2], y = given[i * 2 + 1];
        const double right[12] = {tan(x), asin(x / 8), acos(x / 8), atan(x), sinh(x), cosh(x), tanh(x), atan2(x, y), fmod(x, y), pow(fabs(x), y), log(fabs(x)), exp(y)};
        for (int k = 0; k < 12; k++) {
          const float is = ((float *)out.contents)[i * 12 + k];
          if (k == 8 && y == 0) continue;  // No rule for what is left of a division by 0
          const bool near = isinf(right[k]) ? is == (float)right[k] : fabs(is - right[k]) <= 4e-6 * fmax(1, fabs(right[k]));
          if (!near && !off++) printf("curve %d of %g, %g: %g instead of %g\n", k, x, y, is, right[k]);
        }
      }
      CHECK(off == 0);
    }
    int wrong = 0;
    for (int part = 0; part < 2; part++) {
      id<MTLBuffer> out = [device newBufferWithLength:20 * 12 * 4 options:0];
      id<MTLCommandBuffer> b = [queue commandBuffer];
      id<MTLComputeCommandEncoder> e = [b computeCommandEncoder];
      [e setComputePipelineState:[device newComputePipelineStateWithFunction:[casts newFunctionWithName:part ? @"truths" : @"casts"] error:NULL]];
      [e setBuffer:out offset:0 atIndex:0];
      [e dispatchThreads:MTLSizeMake(20, 1, 1) threadsPerThreadgroup:MTLSizeMake(20, 1, 1)];
      [e endEncoding]; [b commit]; [b waitUntilCompleted];
      for (int i = 0; i < 20; i++) {
        const float x = 5 + i, y = 9 + i, right[2][12] = {{x, y, -y, -x, 2 * x + 1, 2 * y + 1, x / 2, y / 2, 2 * y, 2 * x, 2, 1}, {1, 2, 1, 1, 1, x - 3.5f, y - 3.25f, i == 0, 1, i > 1, 1, 0}};
        for (int k = 0; k < 12; k++) {
          const float is = ((float *)out.contents)[i * 12 + k];
          if (is != right[part][k] && !wrong++) printf("%s, row %d, number %d: %g instead of %g\n", part ? "truths" : "casts", i, k, is, right[part][k]);
        }
      }
    }
    CHECK(wrong == 0);
  }
  @autoreleasepool {
    // Memory: what eight pixels read and write at once is what they do one by one.
    NSError *problem = nil;
    id<MTLLibrary> memory = [device newLibraryWithSource:Memory options:nil error:&problem];
    if (!memory) printf("%s\n", problem.localizedDescription.UTF8String);
    CHECK(memory != nil);
    typedef struct __attribute__((aligned(16))) { float at[2], speed[3]; __attribute__((aligned(8))) uint16_t color[4]; int kind; float life[2]; bool on; } Dot;
    enum { W = 90, H = 70, N = 40 };
    struct { float size[2], pad[2], shades[12], points[12]; int mode, rest[3]; } u = {{.9f, 1.1f}};
    float all[128], spots[8] = {.3f, .4f, -1, 1.2f, 1.5f, -.7f, -1.6f, -1.4f}, tint[4] = {.2f, .5f, .9f, 1};
    Dot dots[N];
    memset(dots, 0, sizeof dots);
    for (int i = 0; i < 12; i++) u.shades[i] = i * .08f, u.points[i] = (i * 5 % 12) * .07f;
    for (int i = 0; i < 128; i++) all[i] = (i * 29 % 31) / 31.f - .5f;
    for (int i = 0; i < N; i++) dots[i] = (Dot){{i * .05f, i * .1f}, {.5f, i * .02f, i * .03f}, {0x3800 + i * 9, 0x3400, 0x3900, 0x3c00}, i % 5, {i * .01f, .4f}, i % 3 == 0};
    int wrong = 0;
    for (u.mode = 0; u.mode < 6; u.mode++) {
      static float px[2][W * H * 4];
      for (int one = 0; one < 2; one++) {
        MTLRenderPipelineDescriptor *d = [MTLRenderPipelineDescriptor new];
        d.vertexFunction = [memory newFunctionWithName:@"corner"], d.fragmentFunction = [memory newFunctionWithName:one ? @"single" : @"eight"];
        d.colorAttachments[0].pixelFormat = MTLPixelFormatRGBA32Float;
        id<MTLTexture> out = Target(MTLPixelFormatRGBA32Float, W, H, 1);
        MTLRenderPassDescriptor *pass = [MTLRenderPassDescriptor new];
        pass.colorAttachments[0].texture = out, pass.colorAttachments[0].loadAction = MTLLoadActionClear, pass.colorAttachments[0].storeAction = MTLStoreActionStore;
        id<MTLCommandBuffer> b = [queue commandBuffer];
        id<MTLRenderCommandEncoder> e = [b renderCommandEncoderWithDescriptor:pass];
        [e setRenderPipelineState:[device newRenderPipelineStateWithDescriptor:d error:NULL]];
        [e setFragmentBytes:&u length:sizeof u atIndex:0]; [e setFragmentBytes:all length:sizeof all atIndex:1]; [e setFragmentBytes:tint length:16 atIndex:2];
        [e setFragmentBytes:spots length:sizeof spots atIndex:3]; [e setFragmentBytes:dots length:sizeof dots atIndex:4];
        [e drawPrimitives:MTLPrimitiveTypeTriangleStrip vertexStart:0 vertexCount:4]; [e endEncoding]; [b commit]; [b waitUntilCompleted];
        [out getBytes:px[one] bytesPerRow:W * 16 fromRegion:MTLRegionMake2D(0, 0, W, H) mipmapLevel:0];
      }
      int bad = 0, different = 0;
      for (int i = 0; i < W * H * 4; i++) bad += !(fabsf(px[0][i] - px[1][i]) < 1e-4f), different += px[1][i] != px[1][i % 4];
      if (bad > 4 || different < W * H / 4) printf("memory %d: %d wrong, %d drawn\n", u.mode, bad, different), wrong++;
    }
    for (NSString *name in @[@"move", @"copy", @"scatter", @"mark", @"whole", @"small"]) {
      Dot after[2][N];
      uint32_t seen[2][N];
      uint8_t px[2][N * 4], start[N * 4];
      for (int i = 0; i < N * 4; i++) start[i] = i * 11;
      for (int wide = 0; wide < 2; wide++) {
        struct { float time; uint32_t count; } rules = {.7f, 29};
        id<MTLBuffer> buffer = [device newBufferWithBytes:dots length:sizeof dots options:0], places = [device newBufferWithLength:sizeof seen[0] options:0];
        id<MTLTexture> from = Target(MTLPixelFormatRGBA8Uint, N, 1, 1), to = Target(MTLPixelFormatRGBA8Uint, N, 1, 1);
        for (id<MTLTexture> t in @[from, to]) [t replaceRegion:MTLRegionMake2D(0, 0, N, 1) mipmapLevel:0 withBytes:start bytesPerRow:N * 4];
        id<MTLCommandBuffer> b = [queue commandBuffer];
        id<MTLComputeCommandEncoder> e = [b computeCommandEncoder];
        [e setComputePipelineState:[device newComputePipelineStateWithFunction:[memory newFunctionWithName:name] error:NULL]];
        [e setBuffer:buffer offset:0 atIndex:0]; [e setBytes:&rules length:sizeof rules atIndex:1]; [e setBuffer:places offset:0 atIndex:2]; [e setTexture:from atIndex:0]; [e setTexture:to atIndex:1];
        [e setBytes:(int16_t[]){-3, 0} length:4 atIndex:3]; [e setBytes:&(uint16_t){11} length:2 atIndex:4];
        [e dispatchThreads:MTLSizeMake(N, 1, 1) threadsPerThreadgroup:MTLSizeMake(wide ? 20 : 7, 1, 1)]; [e endEncoding]; [b commit]; [b waitUntilCompleted];
        memcpy(after[wide], buffer.contents, sizeof dots), memcpy(seen[wide], places.contents, sizeof seen[0]);
        [to getBytes:px[wide] bytesPerRow:N * 4 fromRegion:MTLRegionMake2D(0, 0, N, 1) mipmapLevel:0];
      }
      int bad = memcmp(seen[0], seen[1], sizeof seen[0]) != 0 || memcmp(px[0], px[1], sizeof px[0]) != 0, changed = memcmp(px[0], start, sizeof start) != 0;
      for (int i = 0; i < N; i++) {
        const Dot *x = &after[0][i], *y = &after[1][i];
        for (int k = 0; k < 5; k++) bad += !(fabsf(x->at[k] - y->at[k]) < 1e-5f);
        for (int k = 0; k < 4; k++) bad += abs(x->color[k] - y->color[k]) > 1;
        bad += x->kind != y->kind || x->on != y->on || !(fabsf(x->life[0] - y->life[0]) < 1e-5f) || !(fabsf(x->life[1] - y->life[1]) < 1e-5f);
        if ([name isEqual:@"mark"]) bad += y->kind != (i % 2 ? 10 : 20) || seen[1][i] != y->kind * 2;  // only the side that was chosen may write
        changed += memcmp(x, &dots[i], sizeof *x) != 0;
      }
      if (bad || !changed) printf("%s: %d wrong, %d changed\n", name.UTF8String, bad, changed), wrong++;
    }
    CHECK(wrong == 0);
  }
  @autoreleasepool {
    // A struct that holds an array of structs, and several constants worked out in one line
    NSError *problem = nil;
    id<MTLLibrary> lights = [device newLibraryWithSource:Lights options:nil error:&problem];
    if (!lights) printf("%s\n", problem.localizedDescription.UTF8String);
    struct Light { float color[4], at[2], pad[2]; };
    struct { float size[2]; int count, pad; struct Light lights[4]; float weights[3], end; } scenes[2];
    for (int n = 0; n < 2; n++) {
      scenes[n].count = 3 + n;
      for (int i = 0; i < 4; i++) for (int k = 0; k < 4; k++) scenes[n].lights[i].color[k] = n * 100 + i * 10 + k, scenes[n].lights[i].at[k / 2] = i + k / 2 * .5f;
      for (int i = 0; i < 3; i++) scenes[n].weights[i] = i + 1;
    }
    for (int k = 0; k < 6; k++) {
      const BOOL lit = k % 2;
      const int kind = 1 + k / 2;
      MTLFunctionConstantValues *v = [MTLFunctionConstantValues new];
      [v setConstantValue:&lit type:MTLDataTypeBool atIndex:0]; [v setConstantValue:&kind type:MTLDataTypeInt atIndex:1];
      id<MTLBuffer> out = [device newBufferWithLength:16 * 32 options:0];
      id<MTLCommandBuffer> b = [queue commandBuffer];
      id<MTLComputeCommandEncoder> e = [b computeCommandEncoder];
      [e setComputePipelineState:[device newComputePipelineStateWithFunction:[lights newFunctionWithName:@"lit" constantValues:v error:NULL] error:NULL]];
      [e setBuffer:out offset:0 atIndex:0]; [e setBytes:&scenes[0] length:sizeof scenes[0] atIndex:1]; [e setBytes:scenes length:sizeof scenes atIndex:2];
      [e dispatchThreads:MTLSizeMake(32, 1, 1) threadsPerThreadgroup:MTLSizeMake(32, 1, 1)];
      [e endEncoding]; [b commit]; [b waitUntilCompleted];
      const float *o = out.contents;
      int wrong = 0;
      for (int i = 0; i < 32; i++) {
        float sum = 0;
        for (int l = 0; l < scenes[0].count; l++) sum += scenes[0].lights[l].color[1] * scenes[0].lights[l].at[0] * scenes[0].weights[l % 3];
        wrong += fabsf(o[i * 4] - (sum + i)) > .01f || o[i * 4 + 1] != scenes[0].lights[i % 4].color[2] || o[i * 4 + 2] != scenes[i / 4 % 2].lights[(i + 1) % 4].at[1]
          || o[i * 4 + 3] != !lit + 2 * (lit && kind > 1) + 4 * (MAX(kind, 2) == 2);
      }
      CHECK(wrong == 0);
    }
    // An index that is read from another buffer: a[b[i]] ends in two brackets
    float heights[32];
    int next[96];
    for (int i = 0; i < 32; i++) heights[i] = i * 7 % 13;
    for (int i = 0; i < 96; i++) next[i] = i * 11 % 32;
    id<MTLBuffer> out = [device newBufferWithLength:4 * 32 options:0];
    id<MTLCommandBuffer> b = [queue commandBuffer];
    id<MTLComputeCommandEncoder> e = [b computeCommandEncoder];
    [e setComputePipelineState:[device newComputePipelineStateWithFunction:[lights newFunctionWithName:@"slide"] error:NULL]];
    [e setBuffer:out offset:0 atIndex:0]; [e setBytes:heights length:sizeof heights atIndex:1]; [e setBytes:next length:sizeof next atIndex:2];
    [e dispatchThreads:MTLSizeMake(32, 1, 1) threadsPerThreadgroup:MTLSizeMake(32, 1, 1)];
    [e endEncoding]; [b commit]; [b waitUntilCompleted];
    int wrong = 0;
    for (int i = 0; i < 32; i++) {
      float change = 0;
      for (int n = 0; n < 3; n++) { const float d = heights[next[i * 3 + n]] - heights[i]; if (fabsf(d) > 2) change += d; }
      wrong += ((const float *)out.contents)[i] != heights[i] + change + heights[next[i]];
    }
    CHECK(wrong == 0);
  }
  @autoreleasepool {
    // Function constants, tables, layers and a depth picture with a stencil: eight pixels at once and one by one draw the same.
    enum { W = 90, H = 70 };
    NSError *problem = nil;
    id<MTLLibrary> settled = [device newLibraryWithSource:Settled options:nil error:&problem];
    if (!settled) printf("%s\n", problem.localizedDescription.UTF8String);
    CHECK(settled != nil);
    uint8_t raw[16 * 16 * 4];
    float far[16 * 16];
    for (int i = 0; i < 16 * 16 * 4; i++) raw[i] = i % 4 == 3 ? 255 : (i / 4 + i / 64 + i % 4 * 5) % 9 * 28;
    for (int i = 0; i < 16 * 16; i++) far[i] = (i * 7 + i / 16) % 11 / 11.f;
    id<MTLTexture> pictures[4];
    for (int k = 0; k < 4; k++) {
      MTLTextureDescriptor *d = [MTLTextureDescriptor texture2DDescriptorWithPixelFormat:k == 3 ? MTLPixelFormatDepth32Float : MTLPixelFormatRGBA8Unorm width:16 height:16 mipmapped:NO];
      if (k == 1 || k == 3) d.textureType = MTLTextureType2DArray, d.arrayLength = 2;
      if (k == 2) d.textureType = MTLTextureTypeCube;
      pictures[k] = [device newTextureWithDescriptor:d];
      for (int slice = 0; slice < (k == 0 ? 1 : k == 2 ? 6 : 2); slice++) {
        [pictures[k] replaceRegion:MTLRegionMake2D(0, 0, 16, 16) mipmapLevel:0 slice:slice withBytes:k == 3 ? (void *)far : raw bytesPerRow:64 bytesPerImage:1024];
        for (int i = 0; i < 16 * 16 * 4; i++) if (i % 4 != 3) raw[i] = raw[i] * 5 + 31;
      }
    }
    const struct { float tint[3], width, extra[4]; uint32_t kind, rest[3]; } styles[3] = {{{1, .5, .2}, .8, {.1, .2, .3, 1}, 0}, {{.3, .9, .6}, 1, {.7, .1, .5, 1}, 1}, {{.2, .4, 1}, .6, {.4, .8, .2, .5}, 2}};
    int wrong = 0;
    for (int k = 0; k < 48; k++) {
      const int part = k % 6, samples = k / 6 % 2 ? 4 : 1;
      const BOOL dim = k / 12 % 2;
      const float share = .3f;
      static uint8_t px[2][W * H * 4];
      for (int one = 0; one < 2; one++) {
        MTLFunctionConstantValues *v = [MTLFunctionConstantValues new];
        [v setConstantValue:&part type:MTLDataTypeInt atIndex:0]; [v setConstantValue:&dim type:MTLDataTypeBool atIndex:1];
        if (k / 24) [v setConstantValue:&share type:MTLDataTypeFloat atIndex:2];
        MTLRenderPipelineDescriptor *d = [MTLRenderPipelineDescriptor new];
        d.vertexFunction = [settled newFunctionWithName:@"floor_"], d.fragmentFunction = [settled newFunctionWithName:one ? @"single" : @"eight" constantValues:v error:NULL];
        d.colorAttachments[0].pixelFormat = MTLPixelFormatRGBA8Unorm, d.depthAttachmentPixelFormat = d.stencilAttachmentPixelFormat = MTLPixelFormatDepth32Float_Stencil8, d.rasterSampleCount = samples;
        // The first drawing counts in the stencil, the second stays where that is 1. What a failed test would do makes the engine go pixel by pixel.
        id<MTLDepthStencilState> tests[2];
        for (int i = 0; i < 2; i++) {
          MTLDepthStencilDescriptor *t = [MTLDepthStencilDescriptor new];
          t.depthCompareFunction = i ? MTLCompareFunctionAlways : MTLCompareFunctionLess, t.depthWriteEnabled = YES;
          MTLStencilDescriptor *st = [MTLStencilDescriptor new];
          st.stencilCompareFunction = i ? MTLCompareFunctionEqual : MTLCompareFunctionAlways, st.depthStencilPassOperation = i ? MTLStencilOperationKeep : MTLStencilOperationIncrementClamp;
          st.stencilFailureOperation = one ? MTLStencilOperationZero : MTLStencilOperationKeep, st.writeMask = i ? 0 : 255;
          t.frontFaceStencil = t.backFaceStencil = st;
          tests[i] = [device newDepthStencilStateWithDescriptor:t];
        }
        id<MTLTexture> out = Target(MTLPixelFormatRGBA8Unorm, W, H, 1), many = samples > 1 ? Target(MTLPixelFormatRGBA8Unorm, W, H, samples) : out, depth = Target(MTLPixelFormatDepth32Float_Stencil8, W, H, samples);
        MTLRenderPassDescriptor *pass = [MTLRenderPassDescriptor new];
        pass.colorAttachments[0].texture = many, pass.colorAttachments[0].loadAction = MTLLoadActionClear, pass.colorAttachments[0].clearColor = MTLClearColorMake(.2, .4, .6, 1);
        pass.colorAttachments[0].storeAction = samples > 1 ? MTLStoreActionMultisampleResolve : MTLStoreActionStore;
        if (samples > 1) pass.colorAttachments[0].resolveTexture = out;
        pass.depthAttachment.texture = pass.stencilAttachment.texture = depth, pass.depthAttachment.loadAction = pass.stencilAttachment.loadAction = MTLLoadActionClear, pass.depthAttachment.clearDepth = 1;
        id<MTLCommandBuffer> b = [queue commandBuffer];
        id<MTLRenderCommandEncoder> e = [b renderCommandEncoderWithDescriptor:pass];
        [e setRenderPipelineState:[device newRenderPipelineStateWithDescriptor:d error:NULL]];
        [e setFragmentBytes:styles length:sizeof styles atIndex:0]; [e setStencilReferenceValue:1];
        for (int i = 0; i < 4; i++) [e setFragmentTexture:pictures[i] atIndex:i];
        [e setDepthStencilState:tests[0]]; [e drawPrimitives:MTLPrimitiveTypeTriangleStrip vertexStart:0 vertexCount:4 instanceCount:2];
        [e setDepthStencilState:tests[1]]; [e setScissorRect:(MTLScissorRect){W / 2, 0, W / 2, H}]; [e drawPrimitives:MTLPrimitiveTypeTriangleStrip vertexStart:0 vertexCount:4 instanceCount:1 baseInstance:1];
        [e endEncoding]; [b commit]; [b waitUntilCompleted];
        [out getBytes:px[one] bytesPerRow:W * 4 fromRegion:MTLRegionMake2D(0, 0, W, H) mipmapLevel:0];
      }
      int bad = 0, different = 0;
      for (int i = 0; i < W * H * 4; i++) bad += abs(px[0][i] - px[1][i]) > 2, different += px[1][i] != px[1][i % 4];
      if (bad > 8 || different < W * H / 2) printf("settled %d: %d wrong, %d drawn\n", k, bad, different), wrong++;
    }
    CHECK(wrong == 0);
  }
  @autoreleasepool {
    // Clearing to a colour and reading it in a shader's terms, for every kind of format
    const struct { MTLPixelFormat f; double c[4]; uint8_t want[8]; int n; } formats[] = {
      {MTLPixelFormatRGBA16Unorm, {1, 0, .5, 1}, {255, 255, 0, 0, 0, 128, 255, 255}, 8}, {MTLPixelFormatRGBA8Uint, {7, 300, 0, 255}, {7, 255, 0, 255}, 4},
      {MTLPixelFormatRGBA8Snorm, {-1, 1, 0, .5}, {129, 127, 0, 64}, 4}, {MTLPixelFormatRG16Sint, {-2, 300}, {254, 255, 44, 1}, 4},
      {MTLPixelFormatRGB10A2Unorm, {1, 0, 1, 1}, {255, 3, 240, 255}, 4}, {MTLPixelFormatRG11B10Float, {1, 0, 1, 1}, {192, 3, 0, 120}, 4},
      {MTLPixelFormatR16Float, {-2}, {0, 192}, 2}, {MTLPixelFormatR32Uint, {65536}, {0, 0, 1, 0}, 4}, {MTLPixelFormatRG8Unorm, {1, .2}, {255, 51}, 2},
    };
    for (size_t i = 0; i < sizeof formats / sizeof *formats; i++) {
      id<MTLTexture> t = Target(formats[i].f, 3, 2, 1);
      MTLRenderPassDescriptor *p = [MTLRenderPassDescriptor renderPassDescriptor];
      p.colorAttachments[0].texture = t; p.colorAttachments[0].loadAction = MTLLoadActionClear;
      p.colorAttachments[0].clearColor = MTLClearColorMake(formats[i].c[0], formats[i].c[1], formats[i].c[2], formats[i].c[3]);
      id<MTLCommandBuffer> b = [queue commandBuffer];
      [[b renderCommandEncoderWithDescriptor:p] endEncoding]; [b commit]; [b waitUntilCompleted];
      uint8_t got[8] = {0};
      [t getBytes:got bytesPerRow:8 fromRegion:MTLRegionMake2D(2, 1, 1, 1) mipmapLevel:0];
      if (memcmp(got, formats[i].want, formats[i].n)) printf("format %d: %d %d %d %d\n", (int)formats[i].f, got[0], got[1], got[2], got[3]);
      CHECK(!memcmp(got, formats[i].want, formats[i].n));
    }
    // Buffers run in the order they were enqueued, not committed.
    id<MTLBuffer> one = [device newBufferWithLength:4 options:0];
    id<MTLCommandBuffer> order[2] = {[queue commandBuffer], [queue commandBuffer]};
    for (int i = 0; i < 2; i++) {
      [order[i] enqueue];
      id<MTLBlitCommandEncoder> e = [order[i] blitCommandEncoder];
      [e fillBuffer:one range:NSMakeRange(0, 4) value:i + 1]; [e endEncoding];
    }
    [order[1] commit]; CHECK(*(uint8_t *)one.contents == 0);
    [order[0] commit]; [order[1] waitUntilCompleted]; CHECK(*(uint8_t *)one.contents == 2);
  }
  @autoreleasepool {
    // Rows that a pass draws nothing in are cleared late, or not at all. What stays has to be right all the same, for one sample and for four.
    for (int samples = 1; samples <= 4; samples += 3) {
      id<MTLTexture> many = Target(MTLPixelFormatRGBA8Unorm, 70, 40, samples), once = Target(MTLPixelFormatRGBA8Unorm, 70, 40, 1), deep = Target(MTLPixelFormatDepth32Float, 70, 40, samples);
      MTLDepthStencilDescriptor *nearer = [MTLDepthStencilDescriptor new];
      nearer.depthCompareFunction = MTLCompareFunctionLess, nearer.depthWriteEnabled = YES;
      id<MTLDepthStencilState> state = [device newDepthStencilStateWithDescriptor:nearer];
      MTLRenderPipelineDescriptor *d = Pipeline(@"place", @"one");
      d.colorAttachments[0].pixelFormat = MTLPixelFormatRGBA8Unorm, d.depthAttachmentPixelFormat = MTLPixelFormatDepth32Float, d.rasterSampleCount = samples;
      const float green[4] = {0, 1, 0, 1}, blue[4] = {0, 0, 1, 1};
      for (int pass = 0; pass < 3; pass++) {
        // First a bar from row 10 to 20 at 0.3, on red at 0.5. Then a screen at 0.4, which is nearer than all but the bar. Then nothing.
        const float *color = pass ? blue : green, top = pass ? 1 : 0.5f, bottom = pass ? -1 : 0, z = pass ? 0.4f : 0.3f;
        const In shape[4] = {{{-1, bottom}, z, 1}, {{1, bottom}, z, 1}, {{-1, top}, z, 1}, {{1, top}, z, 1}};
        Draw(many, d, shape, 4, ^(MTLRenderPassDescriptor *p) {
          MTLRenderPassColorAttachmentDescriptor *c = p.colorAttachments[0];
          c.clearColor = MTLClearColorMake(1, 0, 0, 1), c.loadAction = pass == 1 ? MTLLoadActionLoad : MTLLoadActionClear;
          if (samples > 1) c.resolveTexture = once, c.storeAction = pass ? MTLStoreActionMultisampleResolve : MTLStoreActionStoreAndMultisampleResolve;
          p.depthAttachment.texture = deep, p.depthAttachment.loadAction = pass ? MTLLoadActionLoad : MTLLoadActionClear, p.depthAttachment.clearDepth = 0.5, p.depthAttachment.storeAction = MTLStoreActionStore;
        }, ^(id<MTLRenderCommandEncoder> e) {
          [e setDepthStencilState:state]; [e setFragmentBytes:color length:16 atIndex:0];
          if (pass < 2) [e drawPrimitives:MTLPrimitiveTypeTriangleStrip vertexStart:0 vertexCount:4];
        });
        static uint8_t px[40][70][4];
        [samples > 1 ? once : many getBytes:px bytesPerRow:280 fromRegion:MTLRegionMake2D(0, 0, 70, 40) mipmapLevel:0];
        int wrong = 0;
        for (int y = 0; y < 40; y++) for (int x = 0; x < 70; x++) {
          const int want = pass == 2 ? 0 : y >= 10 && y < 20 ? 1 : pass ? 2 : 0;  // red, green or blue
          for (int k = 0; k < 4; k++) wrong += px[y][x][k] != (k == want || k == 3 ? 255 : 0);
        }
        CHECK(wrong == 0);
      }
    }
  }
  @autoreleasepool {
    // Every pixel worked out, which blending asks for, against what the engine makes of pictures without sharp edges
    NSError *error = nil;
    id<MTLLibrary> soft = [device newLibraryWithSource:Soft options:nil error:&error];
    if (!soft) printf("%s\n", error.localizedDescription.UTF8String);
    enum { W = 700, H = 903 };
    static uint8_t px[2][W * H * 4];
    id<MTLBuffer> seen = [device newBufferWithLength:W * H * 4 options:0];
    int wrong = 0;
    for (int k = 0; k < 24; k++) {
      const float tilt = k / 6 % 2 ? .3f : 0;
      for (int each = 0; each < 2; each++) {
        MTLRenderPipelineDescriptor *d = [MTLRenderPipelineDescriptor new];
        d.vertexFunction = [soft newFunctionWithName:@"whole"], d.fragmentFunction = [soft newFunctionWithName:@[@"cloud", @"edges", @"grain", @"marks", @"holed", @"stars"][k % 6]];
        d.colorAttachments[0].pixelFormat = k < 12 ? MTLPixelFormatBGRA8Unorm : MTLPixelFormatRGBA8Unorm;
        d.colorAttachments[0].blendingEnabled = each, d.colorAttachments[0].destinationRGBBlendFactor = d.colorAttachments[0].destinationAlphaBlendFactor = MTLBlendFactorZero;
        id<MTLTexture> out = Target(d.colorAttachments[0].pixelFormat, W, H, 1);
        MTLRenderPassDescriptor *pass = [MTLRenderPassDescriptor new];
        pass.colorAttachments[0].texture = out, pass.colorAttachments[0].loadAction = MTLLoadActionClear, pass.colorAttachments[0].storeAction = MTLStoreActionStore, pass.colorAttachments[0].clearColor = MTLClearColorMake(.2, .4, .6, 1);
        id<MTLCommandBuffer> b = [queue commandBuffer];
        id<MTLRenderCommandEncoder> e = [b renderCommandEncoderWithDescriptor:pass];
        [e setRenderPipelineState:[device newRenderPipelineStateWithDescriptor:d error:NULL]];
        [e setVertexBytes:&tilt length:4 atIndex:0]; [e setFragmentBuffer:seen offset:0 atIndex:1];
        memset(seen.contents, 0, W * H * 4);
        [e drawPrimitives:MTLPrimitiveTypeTriangleStrip vertexStart:0 vertexCount:4]; [e endEncoding]; [b commit]; [b waitUntilCompleted];
        [out getBytes:px[each] bytesPerRow:W * 4 fromRegion:MTLRegionMake2D(0, 0, W, H) mipmapLevel:0];
      }
      int bad = 0, off = 0, missed = 0;
      for (int i = 0; i < W * H * 4; i++) bad += abs(px[0][i] - px[1][i]) > 2, off += px[0][i] != px[1][i];
      if (k == 3) for (int i = 0; i < W * H; i++) missed += !((uint32_t *)seen.contents)[i];
      if (getenv("SOFT")) printf("soft %d: %d of %d values differ, %d by more than two\n", k, off, W * H * 4, bad);
      if (bad || missed) printf("soft %d: %d wrong, %d missed\n", k, bad, missed), wrong++;
    }
    CHECK(wrong == 0);
  }
  @autoreleasepool {
    // Many small see-through shapes with depth: all in one draw, and one by one
    id<MTLLibrary> soft = [device newLibraryWithSource:Soft options:nil error:NULL];
    enum { W = 320, H = 300, Count = 5000 };
    static uint8_t px[2][W * H * 4];
    MTLRenderPipelineDescriptor *d = [MTLRenderPipelineDescriptor new];
    d.vertexFunction = [soft newFunctionWithName:@"many"], d.fragmentFunction = [soft newFunctionWithName:@"tinted"];
    d.colorAttachments[0].pixelFormat = MTLPixelFormatRGBA8Unorm, d.depthAttachmentPixelFormat = MTLPixelFormatDepth32Float;
    d.colorAttachments[0].blendingEnabled = YES, d.colorAttachments[0].destinationRGBBlendFactor = d.colorAttachments[0].destinationAlphaBlendFactor = MTLBlendFactorOneMinusSourceAlpha;
    id<MTLRenderPipelineState> state = [device newRenderPipelineStateWithDescriptor:d error:NULL];
    MTLDepthStencilDescriptor *nearer = [MTLDepthStencilDescriptor new];
    nearer.depthCompareFunction = MTLCompareFunctionLessEqual, nearer.depthWriteEnabled = YES;
    for (int each = 0; each < 2; each++) {
      id<MTLTexture> out = Target(MTLPixelFormatRGBA8Unorm, W, H, 1);
      MTLRenderPassDescriptor *pass = [MTLRenderPassDescriptor new];
      pass.colorAttachments[0].texture = out, pass.colorAttachments[0].loadAction = MTLLoadActionClear, pass.colorAttachments[0].storeAction = MTLStoreActionStore;
      pass.depthAttachment.texture = Target(MTLPixelFormatDepth32Float, W, H, 1), pass.depthAttachment.loadAction = MTLLoadActionClear, pass.depthAttachment.clearDepth = .8;
      id<MTLCommandBuffer> b = [queue commandBuffer];
      id<MTLRenderCommandEncoder> e = [b renderCommandEncoderWithDescriptor:pass];
      [e setRenderPipelineState:state]; [e setDepthStencilState:[device newDepthStencilStateWithDescriptor:nearer]];
      for (int i = 0; i < (each ? Count : 1); i++) [e drawPrimitives:MTLPrimitiveTypeTriangleStrip vertexStart:0 vertexCount:4 instanceCount:each ? 1 : Count baseInstance:i];
      [e endEncoding]; [b commit]; [b waitUntilCompleted];
      [out getBytes:px[each] bytesPerRow:W * 4 fromRegion:MTLRegionMake2D(0, 0, W, H) mipmapLevel:0];
    }
    int drawn = 0;
    for (int i = 0; i < W * H; i++) drawn += px[0][i * 4 + 3] != 0;
    CHECK(!memcmp(px[0], px[1], sizeof px[0]));
    CHECK(drawn > W * H / 2);
  }
  printf("%d checks, %d failed\n", checks, failures);
  return failures != 0;
}
