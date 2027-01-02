// The functions of simd for C and C++. Swift has its own, in Sources/simd.
#ifndef TAPSIM_SIMD_FUNCTIONS_H
#define TAPSIM_SIMD_FUNCTIONS_H
#pragma clang system_header
#pragma clang diagnostic ignored "-Wpsabi"  // everything is inline, so how vectors are passed never matters
#include <math.h>

#ifdef __swift__  // Only for what else is in an app's headers. Swift has its own functions.
#define TAPSIM_SIMD static inline __attribute__((overloadable, always_inline, unused, swift_private))
#define TAPSIM_SIMD_VALUE __attribute__((unused, swift_private))
#else
#define TAPSIM_SIMD static inline __attribute__((overloadable, always_inline, unused))
#define TAPSIM_SIMD_VALUE __attribute__((unused))
#endif

TAPSIM_SIMD simd_float2 simd_make_float2(float x, float y) { simd_float2 r; r.x = x, r.y = y; return r; }
TAPSIM_SIMD simd_float2 simd_make_float2(simd_float2 v) { return v; }
TAPSIM_SIMD simd_float2 simd_make_float2(simd_float3 v) { return v.xy; }
TAPSIM_SIMD simd_float2 simd_make_float2(simd_float4 v) { return v.xy; }
TAPSIM_SIMD simd_float2 simd_make_float2(float x) { return simd_make_float2(x, 0); }
TAPSIM_SIMD simd_float3 simd_make_float3(float x, float y, float z) { simd_float3 r; r.x = x, r.y = y, r.z = z; return r; }
TAPSIM_SIMD simd_float3 simd_make_float3(simd_float2 v, float z) { return simd_make_float3(v.x, v.y, z); }
TAPSIM_SIMD simd_float3 simd_make_float3(float x, simd_float2 v) { return simd_make_float3(x, v.x, v.y); }
TAPSIM_SIMD simd_float3 simd_make_float3(simd_float2 v) { return simd_make_float3(v.x, v.y, 0); }
TAPSIM_SIMD simd_float3 simd_make_float3(simd_float3 v) { return v; }
TAPSIM_SIMD simd_float3 simd_make_float3(simd_float4 v) { return v.xyz; }
TAPSIM_SIMD simd_float3 simd_make_float3(float x) { return simd_make_float3(x, 0, 0); }
TAPSIM_SIMD simd_float4 simd_make_float4(float x, float y, float z, float w) { simd_float4 r; r.x = x, r.y = y, r.z = z, r.w = w; return r; }
TAPSIM_SIMD simd_float4 simd_make_float4(simd_float3 v, float w) { return simd_make_float4(v.x, v.y, v.z, w); }
TAPSIM_SIMD simd_float4 simd_make_float4(float x, simd_float3 v) { return simd_make_float4(x, v.x, v.y, v.z); }
TAPSIM_SIMD simd_float4 simd_make_float4(simd_float2 a, simd_float2 b) { return simd_make_float4(a.x, a.y, b.x, b.y); }
TAPSIM_SIMD simd_float4 simd_make_float4(simd_float2 v, float z, float w) { return simd_make_float4(v.x, v.y, z, w); }
TAPSIM_SIMD simd_float4 simd_make_float4(simd_float2 v) { return simd_make_float4(v.x, v.y, 0, 0); }
TAPSIM_SIMD simd_float4 simd_make_float4(simd_float3 v) { return simd_make_float4(v.x, v.y, v.z, 0); }
TAPSIM_SIMD simd_float4 simd_make_float4(simd_float4 v) { return v; }
TAPSIM_SIMD simd_float4 simd_make_float4(float x) { return simd_make_float4(x, 0, 0, 0); }

TAPSIM_SIMD simd_double2 simd_make_double2(double x, double y) { simd_double2 r; r.x = x, r.y = y; return r; }
TAPSIM_SIMD simd_double2 simd_make_double2(simd_double2 v) { return v; }
TAPSIM_SIMD simd_double2 simd_make_double2(simd_double3 v) { return v.xy; }
TAPSIM_SIMD simd_double2 simd_make_double2(simd_double4 v) { return v.xy; }
TAPSIM_SIMD simd_double2 simd_make_double2(double x) { return simd_make_double2(x, 0); }
TAPSIM_SIMD simd_double3 simd_make_double3(double x, double y, double z) { simd_double3 r; r.x = x, r.y = y, r.z = z; return r; }
TAPSIM_SIMD simd_double3 simd_make_double3(simd_double2 v, double z) { return simd_make_double3(v.x, v.y, z); }
TAPSIM_SIMD simd_double3 simd_make_double3(double x, simd_double2 v) { return simd_make_double3(x, v.x, v.y); }
TAPSIM_SIMD simd_double3 simd_make_double3(simd_double2 v) { return simd_make_double3(v.x, v.y, 0); }
TAPSIM_SIMD simd_double3 simd_make_double3(simd_double3 v) { return v; }
TAPSIM_SIMD simd_double3 simd_make_double3(simd_double4 v) { return v.xyz; }
TAPSIM_SIMD simd_double3 simd_make_double3(double x) { return simd_make_double3(x, 0, 0); }
TAPSIM_SIMD simd_double4 simd_make_double4(double x, double y, double z, double w) { simd_double4 r; r.x = x, r.y = y, r.z = z, r.w = w; return r; }
TAPSIM_SIMD simd_double4 simd_make_double4(simd_double3 v, double w) { return simd_make_double4(v.x, v.y, v.z, w); }
TAPSIM_SIMD simd_double4 simd_make_double4(double x, simd_double3 v) { return simd_make_double4(x, v.x, v.y, v.z); }
TAPSIM_SIMD simd_double4 simd_make_double4(simd_double2 a, simd_double2 b) { return simd_make_double4(a.x, a.y, b.x, b.y); }
TAPSIM_SIMD simd_double4 simd_make_double4(simd_double2 v, double z, double w) { return simd_make_double4(v.x, v.y, z, w); }
TAPSIM_SIMD simd_double4 simd_make_double4(simd_double2 v) { return simd_make_double4(v.x, v.y, 0, 0); }
TAPSIM_SIMD simd_double4 simd_make_double4(simd_double3 v) { return simd_make_double4(v.x, v.y, v.z, 0); }
TAPSIM_SIMD simd_double4 simd_make_double4(simd_double4 v) { return v; }
TAPSIM_SIMD simd_double4 simd_make_double4(double x) { return simd_make_double4(x, 0, 0, 0); }

TAPSIM_SIMD simd_int2 simd_make_int2(int x, int y) { simd_int2 r; r.x = x, r.y = y; return r; }
TAPSIM_SIMD simd_int2 simd_make_int2(simd_int2 v) { return v; }
TAPSIM_SIMD simd_int2 simd_make_int2(simd_int3 v) { return v.xy; }
TAPSIM_SIMD simd_int2 simd_make_int2(simd_int4 v) { return v.xy; }
TAPSIM_SIMD simd_int2 simd_make_int2(int x) { return simd_make_int2(x, 0); }
TAPSIM_SIMD simd_int3 simd_make_int3(int x, int y, int z) { simd_int3 r; r.x = x, r.y = y, r.z = z; return r; }
TAPSIM_SIMD simd_int3 simd_make_int3(simd_int2 v, int z) { return simd_make_int3(v.x, v.y, z); }
TAPSIM_SIMD simd_int3 simd_make_int3(int x, simd_int2 v) { return simd_make_int3(x, v.x, v.y); }
TAPSIM_SIMD simd_int3 simd_make_int3(simd_int2 v) { return simd_make_int3(v.x, v.y, 0); }
TAPSIM_SIMD simd_int3 simd_make_int3(simd_int3 v) { return v; }
TAPSIM_SIMD simd_int3 simd_make_int3(simd_int4 v) { return v.xyz; }
TAPSIM_SIMD simd_int3 simd_make_int3(int x) { return simd_make_int3(x, 0, 0); }
TAPSIM_SIMD simd_int4 simd_make_int4(int x, int y, int z, int w) { simd_int4 r; r.x = x, r.y = y, r.z = z, r.w = w; return r; }
TAPSIM_SIMD simd_int4 simd_make_int4(simd_int3 v, int w) { return simd_make_int4(v.x, v.y, v.z, w); }
TAPSIM_SIMD simd_int4 simd_make_int4(int x, simd_int3 v) { return simd_make_int4(x, v.x, v.y, v.z); }
TAPSIM_SIMD simd_int4 simd_make_int4(simd_int2 a, simd_int2 b) { return simd_make_int4(a.x, a.y, b.x, b.y); }
TAPSIM_SIMD simd_int4 simd_make_int4(simd_int2 v, int z, int w) { return simd_make_int4(v.x, v.y, z, w); }
TAPSIM_SIMD simd_int4 simd_make_int4(simd_int2 v) { return simd_make_int4(v.x, v.y, 0, 0); }
TAPSIM_SIMD simd_int4 simd_make_int4(simd_int3 v) { return simd_make_int4(v.x, v.y, v.z, 0); }
TAPSIM_SIMD simd_int4 simd_make_int4(simd_int4 v) { return v; }
TAPSIM_SIMD simd_int4 simd_make_int4(int x) { return simd_make_int4(x, 0, 0, 0); }

TAPSIM_SIMD simd_uint2 simd_make_uint2(unsigned int x, unsigned int y) { simd_uint2 r; r.x = x, r.y = y; return r; }
TAPSIM_SIMD simd_uint2 simd_make_uint2(simd_uint2 v) { return v; }
TAPSIM_SIMD simd_uint2 simd_make_uint2(simd_uint3 v) { return v.xy; }
TAPSIM_SIMD simd_uint2 simd_make_uint2(simd_uint4 v) { return v.xy; }
TAPSIM_SIMD simd_uint2 simd_make_uint2(unsigned int x) { return simd_make_uint2(x, 0); }
TAPSIM_SIMD simd_uint3 simd_make_uint3(unsigned int x, unsigned int y, unsigned int z) { simd_uint3 r; r.x = x, r.y = y, r.z = z; return r; }
TAPSIM_SIMD simd_uint3 simd_make_uint3(simd_uint2 v, unsigned int z) { return simd_make_uint3(v.x, v.y, z); }
TAPSIM_SIMD simd_uint3 simd_make_uint3(unsigned int x, simd_uint2 v) { return simd_make_uint3(x, v.x, v.y); }
TAPSIM_SIMD simd_uint3 simd_make_uint3(simd_uint2 v) { return simd_make_uint3(v.x, v.y, 0); }
TAPSIM_SIMD simd_uint3 simd_make_uint3(simd_uint3 v) { return v; }
TAPSIM_SIMD simd_uint3 simd_make_uint3(simd_uint4 v) { return v.xyz; }
TAPSIM_SIMD simd_uint3 simd_make_uint3(unsigned int x) { return simd_make_uint3(x, 0, 0); }
TAPSIM_SIMD simd_uint4 simd_make_uint4(unsigned int x, unsigned int y, unsigned int z, unsigned int w) { simd_uint4 r; r.x = x, r.y = y, r.z = z, r.w = w; return r; }
TAPSIM_SIMD simd_uint4 simd_make_uint4(simd_uint3 v, unsigned int w) { return simd_make_uint4(v.x, v.y, v.z, w); }
TAPSIM_SIMD simd_uint4 simd_make_uint4(unsigned int x, simd_uint3 v) { return simd_make_uint4(x, v.x, v.y, v.z); }
TAPSIM_SIMD simd_uint4 simd_make_uint4(simd_uint2 a, simd_uint2 b) { return simd_make_uint4(a.x, a.y, b.x, b.y); }
TAPSIM_SIMD simd_uint4 simd_make_uint4(simd_uint2 v, unsigned int z, unsigned int w) { return simd_make_uint4(v.x, v.y, z, w); }
TAPSIM_SIMD simd_uint4 simd_make_uint4(simd_uint2 v) { return simd_make_uint4(v.x, v.y, 0, 0); }
TAPSIM_SIMD simd_uint4 simd_make_uint4(simd_uint3 v) { return simd_make_uint4(v.x, v.y, v.z, 0); }
TAPSIM_SIMD simd_uint4 simd_make_uint4(simd_uint4 v) { return v; }
TAPSIM_SIMD simd_uint4 simd_make_uint4(unsigned int x) { return simd_make_uint4(x, 0, 0, 0); }

// Conversions between the kinds of number
TAPSIM_SIMD simd_float2 simd_float(simd_float2 v) { return __builtin_convertvector(v, simd_float2); }
TAPSIM_SIMD simd_float2 simd_float(simd_double2 v) { return __builtin_convertvector(v, simd_float2); }
TAPSIM_SIMD simd_float2 simd_float(simd_int2 v) { return __builtin_convertvector(v, simd_float2); }
TAPSIM_SIMD simd_float2 simd_float(simd_uint2 v) { return __builtin_convertvector(v, simd_float2); }
TAPSIM_SIMD simd_double2 simd_double(simd_float2 v) { return __builtin_convertvector(v, simd_double2); }
TAPSIM_SIMD simd_double2 simd_double(simd_double2 v) { return __builtin_convertvector(v, simd_double2); }
TAPSIM_SIMD simd_double2 simd_double(simd_int2 v) { return __builtin_convertvector(v, simd_double2); }
TAPSIM_SIMD simd_double2 simd_double(simd_uint2 v) { return __builtin_convertvector(v, simd_double2); }
TAPSIM_SIMD simd_int2 simd_int(simd_float2 v) { return __builtin_convertvector(v, simd_int2); }
TAPSIM_SIMD simd_int2 simd_int(simd_double2 v) { return __builtin_convertvector(v, simd_int2); }
TAPSIM_SIMD simd_int2 simd_int(simd_int2 v) { return __builtin_convertvector(v, simd_int2); }
TAPSIM_SIMD simd_int2 simd_int(simd_uint2 v) { return __builtin_convertvector(v, simd_int2); }
TAPSIM_SIMD simd_uint2 simd_uint(simd_float2 v) { return __builtin_convertvector(v, simd_uint2); }
TAPSIM_SIMD simd_uint2 simd_uint(simd_double2 v) { return __builtin_convertvector(v, simd_uint2); }
TAPSIM_SIMD simd_uint2 simd_uint(simd_int2 v) { return __builtin_convertvector(v, simd_uint2); }
TAPSIM_SIMD simd_uint2 simd_uint(simd_uint2 v) { return __builtin_convertvector(v, simd_uint2); }
TAPSIM_SIMD simd_float3 simd_float(simd_float3 v) { return __builtin_convertvector(v, simd_float3); }
TAPSIM_SIMD simd_float3 simd_float(simd_double3 v) { return __builtin_convertvector(v, simd_float3); }
TAPSIM_SIMD simd_float3 simd_float(simd_int3 v) { return __builtin_convertvector(v, simd_float3); }
TAPSIM_SIMD simd_float3 simd_float(simd_uint3 v) { return __builtin_convertvector(v, simd_float3); }
TAPSIM_SIMD simd_double3 simd_double(simd_float3 v) { return __builtin_convertvector(v, simd_double3); }
TAPSIM_SIMD simd_double3 simd_double(simd_double3 v) { return __builtin_convertvector(v, simd_double3); }
TAPSIM_SIMD simd_double3 simd_double(simd_int3 v) { return __builtin_convertvector(v, simd_double3); }
TAPSIM_SIMD simd_double3 simd_double(simd_uint3 v) { return __builtin_convertvector(v, simd_double3); }
TAPSIM_SIMD simd_int3 simd_int(simd_float3 v) { return __builtin_convertvector(v, simd_int3); }
TAPSIM_SIMD simd_int3 simd_int(simd_double3 v) { return __builtin_convertvector(v, simd_int3); }
TAPSIM_SIMD simd_int3 simd_int(simd_int3 v) { return __builtin_convertvector(v, simd_int3); }
TAPSIM_SIMD simd_int3 simd_int(simd_uint3 v) { return __builtin_convertvector(v, simd_int3); }
TAPSIM_SIMD simd_uint3 simd_uint(simd_float3 v) { return __builtin_convertvector(v, simd_uint3); }
TAPSIM_SIMD simd_uint3 simd_uint(simd_double3 v) { return __builtin_convertvector(v, simd_uint3); }
TAPSIM_SIMD simd_uint3 simd_uint(simd_int3 v) { return __builtin_convertvector(v, simd_uint3); }
TAPSIM_SIMD simd_uint3 simd_uint(simd_uint3 v) { return __builtin_convertvector(v, simd_uint3); }
TAPSIM_SIMD simd_float4 simd_float(simd_float4 v) { return __builtin_convertvector(v, simd_float4); }
TAPSIM_SIMD simd_float4 simd_float(simd_double4 v) { return __builtin_convertvector(v, simd_float4); }
TAPSIM_SIMD simd_float4 simd_float(simd_int4 v) { return __builtin_convertvector(v, simd_float4); }
TAPSIM_SIMD simd_float4 simd_float(simd_uint4 v) { return __builtin_convertvector(v, simd_float4); }
TAPSIM_SIMD simd_double4 simd_double(simd_float4 v) { return __builtin_convertvector(v, simd_double4); }
TAPSIM_SIMD simd_double4 simd_double(simd_double4 v) { return __builtin_convertvector(v, simd_double4); }
TAPSIM_SIMD simd_double4 simd_double(simd_int4 v) { return __builtin_convertvector(v, simd_double4); }
TAPSIM_SIMD simd_double4 simd_double(simd_uint4 v) { return __builtin_convertvector(v, simd_double4); }
TAPSIM_SIMD simd_int4 simd_int(simd_float4 v) { return __builtin_convertvector(v, simd_int4); }
TAPSIM_SIMD simd_int4 simd_int(simd_double4 v) { return __builtin_convertvector(v, simd_int4); }
TAPSIM_SIMD simd_int4 simd_int(simd_int4 v) { return __builtin_convertvector(v, simd_int4); }
TAPSIM_SIMD simd_int4 simd_int(simd_uint4 v) { return __builtin_convertvector(v, simd_int4); }
TAPSIM_SIMD simd_uint4 simd_uint(simd_float4 v) { return __builtin_convertvector(v, simd_uint4); }
TAPSIM_SIMD simd_uint4 simd_uint(simd_double4 v) { return __builtin_convertvector(v, simd_uint4); }
TAPSIM_SIMD simd_uint4 simd_uint(simd_int4 v) { return __builtin_convertvector(v, simd_uint4); }
TAPSIM_SIMD simd_uint4 simd_uint(simd_uint4 v) { return __builtin_convertvector(v, simd_uint4); }

TAPSIM_SIMD float simd_dot(simd_float2 a, simd_float2 b) { return a.x * b.x + a.y * b.y; }
TAPSIM_SIMD float simd_reduce_add(simd_float2 a) { return a.x + a.y; }
TAPSIM_SIMD float simd_length_squared(simd_float2 a) { return simd_dot(a, a); }
TAPSIM_SIMD float simd_length(simd_float2 a) { return sqrtf(simd_dot(a, a)); }
TAPSIM_SIMD float simd_distance_squared(simd_float2 a, simd_float2 b) { return simd_length_squared(a - b); }
TAPSIM_SIMD float simd_distance(simd_float2 a, simd_float2 b) { return simd_length(a - b); }
TAPSIM_SIMD simd_float2 simd_normalize(simd_float2 a) { return a / simd_length(a); }
TAPSIM_SIMD simd_float2 simd_project(simd_float2 a, simd_float2 b) { return b * (simd_dot(a, b) / simd_dot(b, b)); }
TAPSIM_SIMD simd_float2 simd_reflect(simd_float2 a, simd_float2 n) { return a - n * (2 * simd_dot(a, n)); }
TAPSIM_SIMD simd_float2 simd_abs(simd_float2 a) { simd_float2 r; r.x = fabsf(a.x); r.y = fabsf(a.y); return r; }
TAPSIM_SIMD simd_float2 simd_min(simd_float2 a, simd_float2 b) { simd_float2 r; r.x = fminf(a.x, b.x); r.y = fminf(a.y, b.y); return r; }
TAPSIM_SIMD simd_float2 simd_max(simd_float2 a, simd_float2 b) { simd_float2 r; r.x = fmaxf(a.x, b.x); r.y = fmaxf(a.y, b.y); return r; }
TAPSIM_SIMD simd_float2 simd_clamp(simd_float2 a, simd_float2 low, simd_float2 high) { return simd_min(simd_max(a, low), high); }
TAPSIM_SIMD simd_float2 simd_mix(simd_float2 a, simd_float2 b, simd_float2 t) { return a + (b - a) * t; }
TAPSIM_SIMD simd_float2 simd_mix(simd_float2 a, simd_float2 b, float t) { return a + (b - a) * t; }
TAPSIM_SIMD simd_float2 simd_fract(simd_float2 a) { simd_float2 r; r.x = a.x - floorf(a.x); r.y = a.y - floorf(a.y); return r; }
TAPSIM_SIMD simd_float2 simd_sign(simd_float2 a) { simd_float2 r; r.x = (float)(a.x > 0) - (float)(a.x < 0); r.y = (float)(a.y > 0) - (float)(a.y < 0); return r; }
TAPSIM_SIMD simd_float2 simd_step(simd_float2 edge, simd_float2 a) { simd_float2 r; r.x = (float)(a.x >= edge.x); r.y = (float)(a.y >= edge.y); return r; }
TAPSIM_SIMD simd_float2 simd_smoothstep(simd_float2 low, simd_float2 high, simd_float2 a) { simd_float2 t = simd_clamp((a - low) / (high - low), (simd_float2)0, (simd_float2)1); return t * t * (3 - 2 * t); }
TAPSIM_SIMD float simd_reduce_min(simd_float2 a) { return fminf(a.x, a.y); }
TAPSIM_SIMD float simd_reduce_max(simd_float2 a) { return fmaxf(a.x, a.y); }

TAPSIM_SIMD float simd_dot(simd_float3 a, simd_float3 b) { return a.x * b.x + a.y * b.y + a.z * b.z; }
TAPSIM_SIMD float simd_reduce_add(simd_float3 a) { return a.x + a.y + a.z; }
TAPSIM_SIMD float simd_length_squared(simd_float3 a) { return simd_dot(a, a); }
TAPSIM_SIMD float simd_length(simd_float3 a) { return sqrtf(simd_dot(a, a)); }
TAPSIM_SIMD float simd_distance_squared(simd_float3 a, simd_float3 b) { return simd_length_squared(a - b); }
TAPSIM_SIMD float simd_distance(simd_float3 a, simd_float3 b) { return simd_length(a - b); }
TAPSIM_SIMD simd_float3 simd_normalize(simd_float3 a) { return a / simd_length(a); }
TAPSIM_SIMD simd_float3 simd_project(simd_float3 a, simd_float3 b) { return b * (simd_dot(a, b) / simd_dot(b, b)); }
TAPSIM_SIMD simd_float3 simd_reflect(simd_float3 a, simd_float3 n) { return a - n * (2 * simd_dot(a, n)); }
TAPSIM_SIMD simd_float3 simd_abs(simd_float3 a) { simd_float3 r; r.x = fabsf(a.x); r.y = fabsf(a.y); r.z = fabsf(a.z); return r; }
TAPSIM_SIMD simd_float3 simd_min(simd_float3 a, simd_float3 b) { simd_float3 r; r.x = fminf(a.x, b.x); r.y = fminf(a.y, b.y); r.z = fminf(a.z, b.z); return r; }
TAPSIM_SIMD simd_float3 simd_max(simd_float3 a, simd_float3 b) { simd_float3 r; r.x = fmaxf(a.x, b.x); r.y = fmaxf(a.y, b.y); r.z = fmaxf(a.z, b.z); return r; }
TAPSIM_SIMD simd_float3 simd_clamp(simd_float3 a, simd_float3 low, simd_float3 high) { return simd_min(simd_max(a, low), high); }
TAPSIM_SIMD simd_float3 simd_mix(simd_float3 a, simd_float3 b, simd_float3 t) { return a + (b - a) * t; }
TAPSIM_SIMD simd_float3 simd_mix(simd_float3 a, simd_float3 b, float t) { return a + (b - a) * t; }
TAPSIM_SIMD simd_float3 simd_fract(simd_float3 a) { simd_float3 r; r.x = a.x - floorf(a.x); r.y = a.y - floorf(a.y); r.z = a.z - floorf(a.z); return r; }
TAPSIM_SIMD simd_float3 simd_sign(simd_float3 a) { simd_float3 r; r.x = (float)(a.x > 0) - (float)(a.x < 0); r.y = (float)(a.y > 0) - (float)(a.y < 0); r.z = (float)(a.z > 0) - (float)(a.z < 0); return r; }
TAPSIM_SIMD simd_float3 simd_step(simd_float3 edge, simd_float3 a) { simd_float3 r; r.x = (float)(a.x >= edge.x); r.y = (float)(a.y >= edge.y); r.z = (float)(a.z >= edge.z); return r; }
TAPSIM_SIMD simd_float3 simd_smoothstep(simd_float3 low, simd_float3 high, simd_float3 a) { simd_float3 t = simd_clamp((a - low) / (high - low), (simd_float3)0, (simd_float3)1); return t * t * (3 - 2 * t); }
TAPSIM_SIMD float simd_reduce_min(simd_float3 a) { return fminf(a.x, fminf(a.y, a.z)); }
TAPSIM_SIMD float simd_reduce_max(simd_float3 a) { return fmaxf(a.x, fmaxf(a.y, a.z)); }

TAPSIM_SIMD float simd_dot(simd_float4 a, simd_float4 b) { return a.x * b.x + a.y * b.y + a.z * b.z + a.w * b.w; }
TAPSIM_SIMD float simd_reduce_add(simd_float4 a) { return a.x + a.y + a.z + a.w; }
TAPSIM_SIMD float simd_length_squared(simd_float4 a) { return simd_dot(a, a); }
TAPSIM_SIMD float simd_length(simd_float4 a) { return sqrtf(simd_dot(a, a)); }
TAPSIM_SIMD float simd_distance_squared(simd_float4 a, simd_float4 b) { return simd_length_squared(a - b); }
TAPSIM_SIMD float simd_distance(simd_float4 a, simd_float4 b) { return simd_length(a - b); }
TAPSIM_SIMD simd_float4 simd_normalize(simd_float4 a) { return a / simd_length(a); }
TAPSIM_SIMD simd_float4 simd_project(simd_float4 a, simd_float4 b) { return b * (simd_dot(a, b) / simd_dot(b, b)); }
TAPSIM_SIMD simd_float4 simd_reflect(simd_float4 a, simd_float4 n) { return a - n * (2 * simd_dot(a, n)); }
TAPSIM_SIMD simd_float4 simd_abs(simd_float4 a) { simd_float4 r; r.x = fabsf(a.x); r.y = fabsf(a.y); r.z = fabsf(a.z); r.w = fabsf(a.w); return r; }
TAPSIM_SIMD simd_float4 simd_min(simd_float4 a, simd_float4 b) { simd_float4 r; r.x = fminf(a.x, b.x); r.y = fminf(a.y, b.y); r.z = fminf(a.z, b.z); r.w = fminf(a.w, b.w); return r; }
TAPSIM_SIMD simd_float4 simd_max(simd_float4 a, simd_float4 b) { simd_float4 r; r.x = fmaxf(a.x, b.x); r.y = fmaxf(a.y, b.y); r.z = fmaxf(a.z, b.z); r.w = fmaxf(a.w, b.w); return r; }
TAPSIM_SIMD simd_float4 simd_clamp(simd_float4 a, simd_float4 low, simd_float4 high) { return simd_min(simd_max(a, low), high); }
TAPSIM_SIMD simd_float4 simd_mix(simd_float4 a, simd_float4 b, simd_float4 t) { return a + (b - a) * t; }
TAPSIM_SIMD simd_float4 simd_mix(simd_float4 a, simd_float4 b, float t) { return a + (b - a) * t; }
TAPSIM_SIMD simd_float4 simd_fract(simd_float4 a) { simd_float4 r; r.x = a.x - floorf(a.x); r.y = a.y - floorf(a.y); r.z = a.z - floorf(a.z); r.w = a.w - floorf(a.w); return r; }
TAPSIM_SIMD simd_float4 simd_sign(simd_float4 a) { simd_float4 r; r.x = (float)(a.x > 0) - (float)(a.x < 0); r.y = (float)(a.y > 0) - (float)(a.y < 0); r.z = (float)(a.z > 0) - (float)(a.z < 0); r.w = (float)(a.w > 0) - (float)(a.w < 0); return r; }
TAPSIM_SIMD simd_float4 simd_step(simd_float4 edge, simd_float4 a) { simd_float4 r; r.x = (float)(a.x >= edge.x); r.y = (float)(a.y >= edge.y); r.z = (float)(a.z >= edge.z); r.w = (float)(a.w >= edge.w); return r; }
TAPSIM_SIMD simd_float4 simd_smoothstep(simd_float4 low, simd_float4 high, simd_float4 a) { simd_float4 t = simd_clamp((a - low) / (high - low), (simd_float4)0, (simd_float4)1); return t * t * (3 - 2 * t); }
TAPSIM_SIMD float simd_reduce_min(simd_float4 a) { return fminf(fminf(a.x, a.y), fminf(a.z, a.w)); }
TAPSIM_SIMD float simd_reduce_max(simd_float4 a) { return fmaxf(fmaxf(a.x, a.y), fmaxf(a.z, a.w)); }

TAPSIM_SIMD float simd_min(float a, float b) { return fminf(a, b); }
TAPSIM_SIMD float simd_max(float a, float b) { return fmaxf(a, b); }
TAPSIM_SIMD float simd_clamp(float a, float low, float high) { return fminf(fmaxf(a, low), high); }
TAPSIM_SIMD float simd_mix(float a, float b, float t) { return a + (b - a) * t; }
TAPSIM_SIMD float simd_sign(float a) { return (float)(a > 0) - (float)(a < 0); }
TAPSIM_SIMD simd_float3 simd_cross(simd_float3 a, simd_float3 b) { return a.yzx * b.zxy - a.zxy * b.yzx; }
TAPSIM_SIMD simd_float3 simd_cross(simd_float2 a, simd_float2 b) { return simd_make_float3(0, 0, a.x * b.y - a.y * b.x); }
TAPSIM_SIMD simd_float2x2 simd_matrix(simd_float2 c0, simd_float2 c1) { simd_float2x2 m = {{c0, c1}}; return m; }
TAPSIM_SIMD simd_float2 simd_mul(simd_float2x2 m, simd_float2 v) { return m.columns[0] * v.x + m.columns[1] * v.y; }
TAPSIM_SIMD simd_float2 simd_mul(simd_float2 v, simd_float2x2 m) { return simd_make_float2(simd_dot(v, m.columns[0]), simd_dot(v, m.columns[1])); }
TAPSIM_SIMD simd_float2x2 simd_mul(float k, simd_float2x2 m) { for (int i = 0; i < 2; i++) m.columns[i] *= k; return m; }
TAPSIM_SIMD simd_float2x2 simd_add(simd_float2x2 a, simd_float2x2 b) { for (int i = 0; i < 2; i++) a.columns[i] += b.columns[i]; return a; }
TAPSIM_SIMD simd_float2x2 simd_sub(simd_float2x2 a, simd_float2x2 b) { for (int i = 0; i < 2; i++) a.columns[i] -= b.columns[i]; return a; }
TAPSIM_SIMD simd_float2x2 simd_transpose(simd_float2x2 m) { simd_float2x2 t; for (int i = 0; i < 2; i++) for (int k = 0; k < 2; k++) t.columns[k][i] = m.columns[i][k]; return t; }
TAPSIM_SIMD bool simd_equal(simd_float2x2 a, simd_float2x2 b) { for (int i = 0; i < 2; i++) for (int k = 0; k < 2; k++) if (a.columns[i][k] != b.columns[i][k]) return false; return true; }
TAPSIM_SIMD simd_float2x3 simd_matrix(simd_float3 c0, simd_float3 c1) { simd_float2x3 m = {{c0, c1}}; return m; }
TAPSIM_SIMD simd_float3 simd_mul(simd_float2x3 m, simd_float2 v) { return m.columns[0] * v.x + m.columns[1] * v.y; }
TAPSIM_SIMD simd_float2 simd_mul(simd_float3 v, simd_float2x3 m) { return simd_make_float2(simd_dot(v, m.columns[0]), simd_dot(v, m.columns[1])); }
TAPSIM_SIMD simd_float2x3 simd_mul(float k, simd_float2x3 m) { for (int i = 0; i < 2; i++) m.columns[i] *= k; return m; }
TAPSIM_SIMD simd_float2x3 simd_add(simd_float2x3 a, simd_float2x3 b) { for (int i = 0; i < 2; i++) a.columns[i] += b.columns[i]; return a; }
TAPSIM_SIMD simd_float2x3 simd_sub(simd_float2x3 a, simd_float2x3 b) { for (int i = 0; i < 2; i++) a.columns[i] -= b.columns[i]; return a; }
TAPSIM_SIMD simd_float3x2 simd_transpose(simd_float2x3 m) { simd_float3x2 t; for (int i = 0; i < 2; i++) for (int k = 0; k < 3; k++) t.columns[k][i] = m.columns[i][k]; return t; }
TAPSIM_SIMD bool simd_equal(simd_float2x3 a, simd_float2x3 b) { for (int i = 0; i < 2; i++) for (int k = 0; k < 3; k++) if (a.columns[i][k] != b.columns[i][k]) return false; return true; }
TAPSIM_SIMD simd_float2x4 simd_matrix(simd_float4 c0, simd_float4 c1) { simd_float2x4 m = {{c0, c1}}; return m; }
TAPSIM_SIMD simd_float4 simd_mul(simd_float2x4 m, simd_float2 v) { return m.columns[0] * v.x + m.columns[1] * v.y; }
TAPSIM_SIMD simd_float2 simd_mul(simd_float4 v, simd_float2x4 m) { return simd_make_float2(simd_dot(v, m.columns[0]), simd_dot(v, m.columns[1])); }
TAPSIM_SIMD simd_float2x4 simd_mul(float k, simd_float2x4 m) { for (int i = 0; i < 2; i++) m.columns[i] *= k; return m; }
TAPSIM_SIMD simd_float2x4 simd_add(simd_float2x4 a, simd_float2x4 b) { for (int i = 0; i < 2; i++) a.columns[i] += b.columns[i]; return a; }
TAPSIM_SIMD simd_float2x4 simd_sub(simd_float2x4 a, simd_float2x4 b) { for (int i = 0; i < 2; i++) a.columns[i] -= b.columns[i]; return a; }
TAPSIM_SIMD simd_float4x2 simd_transpose(simd_float2x4 m) { simd_float4x2 t; for (int i = 0; i < 2; i++) for (int k = 0; k < 4; k++) t.columns[k][i] = m.columns[i][k]; return t; }
TAPSIM_SIMD bool simd_equal(simd_float2x4 a, simd_float2x4 b) { for (int i = 0; i < 2; i++) for (int k = 0; k < 4; k++) if (a.columns[i][k] != b.columns[i][k]) return false; return true; }
TAPSIM_SIMD simd_float3x2 simd_matrix(simd_float2 c0, simd_float2 c1, simd_float2 c2) { simd_float3x2 m = {{c0, c1, c2}}; return m; }
TAPSIM_SIMD simd_float2 simd_mul(simd_float3x2 m, simd_float3 v) { return m.columns[0] * v.x + m.columns[1] * v.y + m.columns[2] * v.z; }
TAPSIM_SIMD simd_float3 simd_mul(simd_float2 v, simd_float3x2 m) { return simd_make_float3(simd_dot(v, m.columns[0]), simd_dot(v, m.columns[1]), simd_dot(v, m.columns[2])); }
TAPSIM_SIMD simd_float3x2 simd_mul(float k, simd_float3x2 m) { for (int i = 0; i < 3; i++) m.columns[i] *= k; return m; }
TAPSIM_SIMD simd_float3x2 simd_add(simd_float3x2 a, simd_float3x2 b) { for (int i = 0; i < 3; i++) a.columns[i] += b.columns[i]; return a; }
TAPSIM_SIMD simd_float3x2 simd_sub(simd_float3x2 a, simd_float3x2 b) { for (int i = 0; i < 3; i++) a.columns[i] -= b.columns[i]; return a; }
TAPSIM_SIMD simd_float2x3 simd_transpose(simd_float3x2 m) { simd_float2x3 t; for (int i = 0; i < 3; i++) for (int k = 0; k < 2; k++) t.columns[k][i] = m.columns[i][k]; return t; }
TAPSIM_SIMD bool simd_equal(simd_float3x2 a, simd_float3x2 b) { for (int i = 0; i < 3; i++) for (int k = 0; k < 2; k++) if (a.columns[i][k] != b.columns[i][k]) return false; return true; }
TAPSIM_SIMD simd_float3x3 simd_matrix(simd_float3 c0, simd_float3 c1, simd_float3 c2) { simd_float3x3 m = {{c0, c1, c2}}; return m; }
TAPSIM_SIMD simd_float3 simd_mul(simd_float3x3 m, simd_float3 v) { return m.columns[0] * v.x + m.columns[1] * v.y + m.columns[2] * v.z; }
TAPSIM_SIMD simd_float3 simd_mul(simd_float3 v, simd_float3x3 m) { return simd_make_float3(simd_dot(v, m.columns[0]), simd_dot(v, m.columns[1]), simd_dot(v, m.columns[2])); }
TAPSIM_SIMD simd_float3x3 simd_mul(float k, simd_float3x3 m) { for (int i = 0; i < 3; i++) m.columns[i] *= k; return m; }
TAPSIM_SIMD simd_float3x3 simd_add(simd_float3x3 a, simd_float3x3 b) { for (int i = 0; i < 3; i++) a.columns[i] += b.columns[i]; return a; }
TAPSIM_SIMD simd_float3x3 simd_sub(simd_float3x3 a, simd_float3x3 b) { for (int i = 0; i < 3; i++) a.columns[i] -= b.columns[i]; return a; }
TAPSIM_SIMD simd_float3x3 simd_transpose(simd_float3x3 m) { simd_float3x3 t; for (int i = 0; i < 3; i++) for (int k = 0; k < 3; k++) t.columns[k][i] = m.columns[i][k]; return t; }
TAPSIM_SIMD bool simd_equal(simd_float3x3 a, simd_float3x3 b) { for (int i = 0; i < 3; i++) for (int k = 0; k < 3; k++) if (a.columns[i][k] != b.columns[i][k]) return false; return true; }
TAPSIM_SIMD simd_float3x4 simd_matrix(simd_float4 c0, simd_float4 c1, simd_float4 c2) { simd_float3x4 m = {{c0, c1, c2}}; return m; }
TAPSIM_SIMD simd_float4 simd_mul(simd_float3x4 m, simd_float3 v) { return m.columns[0] * v.x + m.columns[1] * v.y + m.columns[2] * v.z; }
TAPSIM_SIMD simd_float3 simd_mul(simd_float4 v, simd_float3x4 m) { return simd_make_float3(simd_dot(v, m.columns[0]), simd_dot(v, m.columns[1]), simd_dot(v, m.columns[2])); }
TAPSIM_SIMD simd_float3x4 simd_mul(float k, simd_float3x4 m) { for (int i = 0; i < 3; i++) m.columns[i] *= k; return m; }
TAPSIM_SIMD simd_float3x4 simd_add(simd_float3x4 a, simd_float3x4 b) { for (int i = 0; i < 3; i++) a.columns[i] += b.columns[i]; return a; }
TAPSIM_SIMD simd_float3x4 simd_sub(simd_float3x4 a, simd_float3x4 b) { for (int i = 0; i < 3; i++) a.columns[i] -= b.columns[i]; return a; }
TAPSIM_SIMD simd_float4x3 simd_transpose(simd_float3x4 m) { simd_float4x3 t; for (int i = 0; i < 3; i++) for (int k = 0; k < 4; k++) t.columns[k][i] = m.columns[i][k]; return t; }
TAPSIM_SIMD bool simd_equal(simd_float3x4 a, simd_float3x4 b) { for (int i = 0; i < 3; i++) for (int k = 0; k < 4; k++) if (a.columns[i][k] != b.columns[i][k]) return false; return true; }
TAPSIM_SIMD simd_float4x2 simd_matrix(simd_float2 c0, simd_float2 c1, simd_float2 c2, simd_float2 c3) { simd_float4x2 m = {{c0, c1, c2, c3}}; return m; }
TAPSIM_SIMD simd_float2 simd_mul(simd_float4x2 m, simd_float4 v) { return m.columns[0] * v.x + m.columns[1] * v.y + m.columns[2] * v.z + m.columns[3] * v.w; }
TAPSIM_SIMD simd_float4 simd_mul(simd_float2 v, simd_float4x2 m) { return simd_make_float4(simd_dot(v, m.columns[0]), simd_dot(v, m.columns[1]), simd_dot(v, m.columns[2]), simd_dot(v, m.columns[3])); }
TAPSIM_SIMD simd_float4x2 simd_mul(float k, simd_float4x2 m) { for (int i = 0; i < 4; i++) m.columns[i] *= k; return m; }
TAPSIM_SIMD simd_float4x2 simd_add(simd_float4x2 a, simd_float4x2 b) { for (int i = 0; i < 4; i++) a.columns[i] += b.columns[i]; return a; }
TAPSIM_SIMD simd_float4x2 simd_sub(simd_float4x2 a, simd_float4x2 b) { for (int i = 0; i < 4; i++) a.columns[i] -= b.columns[i]; return a; }
TAPSIM_SIMD simd_float2x4 simd_transpose(simd_float4x2 m) { simd_float2x4 t; for (int i = 0; i < 4; i++) for (int k = 0; k < 2; k++) t.columns[k][i] = m.columns[i][k]; return t; }
TAPSIM_SIMD bool simd_equal(simd_float4x2 a, simd_float4x2 b) { for (int i = 0; i < 4; i++) for (int k = 0; k < 2; k++) if (a.columns[i][k] != b.columns[i][k]) return false; return true; }
TAPSIM_SIMD simd_float4x3 simd_matrix(simd_float3 c0, simd_float3 c1, simd_float3 c2, simd_float3 c3) { simd_float4x3 m = {{c0, c1, c2, c3}}; return m; }
TAPSIM_SIMD simd_float3 simd_mul(simd_float4x3 m, simd_float4 v) { return m.columns[0] * v.x + m.columns[1] * v.y + m.columns[2] * v.z + m.columns[3] * v.w; }
TAPSIM_SIMD simd_float4 simd_mul(simd_float3 v, simd_float4x3 m) { return simd_make_float4(simd_dot(v, m.columns[0]), simd_dot(v, m.columns[1]), simd_dot(v, m.columns[2]), simd_dot(v, m.columns[3])); }
TAPSIM_SIMD simd_float4x3 simd_mul(float k, simd_float4x3 m) { for (int i = 0; i < 4; i++) m.columns[i] *= k; return m; }
TAPSIM_SIMD simd_float4x3 simd_add(simd_float4x3 a, simd_float4x3 b) { for (int i = 0; i < 4; i++) a.columns[i] += b.columns[i]; return a; }
TAPSIM_SIMD simd_float4x3 simd_sub(simd_float4x3 a, simd_float4x3 b) { for (int i = 0; i < 4; i++) a.columns[i] -= b.columns[i]; return a; }
TAPSIM_SIMD simd_float3x4 simd_transpose(simd_float4x3 m) { simd_float3x4 t; for (int i = 0; i < 4; i++) for (int k = 0; k < 3; k++) t.columns[k][i] = m.columns[i][k]; return t; }
TAPSIM_SIMD bool simd_equal(simd_float4x3 a, simd_float4x3 b) { for (int i = 0; i < 4; i++) for (int k = 0; k < 3; k++) if (a.columns[i][k] != b.columns[i][k]) return false; return true; }
TAPSIM_SIMD simd_float4x4 simd_matrix(simd_float4 c0, simd_float4 c1, simd_float4 c2, simd_float4 c3) { simd_float4x4 m = {{c0, c1, c2, c3}}; return m; }
TAPSIM_SIMD simd_float4 simd_mul(simd_float4x4 m, simd_float4 v) { return m.columns[0] * v.x + m.columns[1] * v.y + m.columns[2] * v.z + m.columns[3] * v.w; }
TAPSIM_SIMD simd_float4 simd_mul(simd_float4 v, simd_float4x4 m) { return simd_make_float4(simd_dot(v, m.columns[0]), simd_dot(v, m.columns[1]), simd_dot(v, m.columns[2]), simd_dot(v, m.columns[3])); }
TAPSIM_SIMD simd_float4x4 simd_mul(float k, simd_float4x4 m) { for (int i = 0; i < 4; i++) m.columns[i] *= k; return m; }
TAPSIM_SIMD simd_float4x4 simd_add(simd_float4x4 a, simd_float4x4 b) { for (int i = 0; i < 4; i++) a.columns[i] += b.columns[i]; return a; }
TAPSIM_SIMD simd_float4x4 simd_sub(simd_float4x4 a, simd_float4x4 b) { for (int i = 0; i < 4; i++) a.columns[i] -= b.columns[i]; return a; }
TAPSIM_SIMD simd_float4x4 simd_transpose(simd_float4x4 m) { simd_float4x4 t; for (int i = 0; i < 4; i++) for (int k = 0; k < 4; k++) t.columns[k][i] = m.columns[i][k]; return t; }
TAPSIM_SIMD bool simd_equal(simd_float4x4 a, simd_float4x4 b) { for (int i = 0; i < 4; i++) for (int k = 0; k < 4; k++) if (a.columns[i][k] != b.columns[i][k]) return false; return true; }
TAPSIM_SIMD simd_float2x2 simd_mul(simd_float2x2 a, simd_float2x2 b) { simd_float2x2 m; for (int i = 0; i < 2; i++) m.columns[i] = simd_mul(a, b.columns[i]); return m; }
TAPSIM_SIMD simd_float3x2 simd_mul(simd_float2x2 a, simd_float3x2 b) { simd_float3x2 m; for (int i = 0; i < 3; i++) m.columns[i] = simd_mul(a, b.columns[i]); return m; }
TAPSIM_SIMD simd_float4x2 simd_mul(simd_float2x2 a, simd_float4x2 b) { simd_float4x2 m; for (int i = 0; i < 4; i++) m.columns[i] = simd_mul(a, b.columns[i]); return m; }
TAPSIM_SIMD simd_float2x3 simd_mul(simd_float2x3 a, simd_float2x2 b) { simd_float2x3 m; for (int i = 0; i < 2; i++) m.columns[i] = simd_mul(a, b.columns[i]); return m; }
TAPSIM_SIMD simd_float3x3 simd_mul(simd_float2x3 a, simd_float3x2 b) { simd_float3x3 m; for (int i = 0; i < 3; i++) m.columns[i] = simd_mul(a, b.columns[i]); return m; }
TAPSIM_SIMD simd_float4x3 simd_mul(simd_float2x3 a, simd_float4x2 b) { simd_float4x3 m; for (int i = 0; i < 4; i++) m.columns[i] = simd_mul(a, b.columns[i]); return m; }
TAPSIM_SIMD simd_float2x4 simd_mul(simd_float2x4 a, simd_float2x2 b) { simd_float2x4 m; for (int i = 0; i < 2; i++) m.columns[i] = simd_mul(a, b.columns[i]); return m; }
TAPSIM_SIMD simd_float3x4 simd_mul(simd_float2x4 a, simd_float3x2 b) { simd_float3x4 m; for (int i = 0; i < 3; i++) m.columns[i] = simd_mul(a, b.columns[i]); return m; }
TAPSIM_SIMD simd_float4x4 simd_mul(simd_float2x4 a, simd_float4x2 b) { simd_float4x4 m; for (int i = 0; i < 4; i++) m.columns[i] = simd_mul(a, b.columns[i]); return m; }
TAPSIM_SIMD simd_float2x2 simd_mul(simd_float3x2 a, simd_float2x3 b) { simd_float2x2 m; for (int i = 0; i < 2; i++) m.columns[i] = simd_mul(a, b.columns[i]); return m; }
TAPSIM_SIMD simd_float3x2 simd_mul(simd_float3x2 a, simd_float3x3 b) { simd_float3x2 m; for (int i = 0; i < 3; i++) m.columns[i] = simd_mul(a, b.columns[i]); return m; }
TAPSIM_SIMD simd_float4x2 simd_mul(simd_float3x2 a, simd_float4x3 b) { simd_float4x2 m; for (int i = 0; i < 4; i++) m.columns[i] = simd_mul(a, b.columns[i]); return m; }
TAPSIM_SIMD simd_float2x3 simd_mul(simd_float3x3 a, simd_float2x3 b) { simd_float2x3 m; for (int i = 0; i < 2; i++) m.columns[i] = simd_mul(a, b.columns[i]); return m; }
TAPSIM_SIMD simd_float3x3 simd_mul(simd_float3x3 a, simd_float3x3 b) { simd_float3x3 m; for (int i = 0; i < 3; i++) m.columns[i] = simd_mul(a, b.columns[i]); return m; }
TAPSIM_SIMD simd_float4x3 simd_mul(simd_float3x3 a, simd_float4x3 b) { simd_float4x3 m; for (int i = 0; i < 4; i++) m.columns[i] = simd_mul(a, b.columns[i]); return m; }
TAPSIM_SIMD simd_float2x4 simd_mul(simd_float3x4 a, simd_float2x3 b) { simd_float2x4 m; for (int i = 0; i < 2; i++) m.columns[i] = simd_mul(a, b.columns[i]); return m; }
TAPSIM_SIMD simd_float3x4 simd_mul(simd_float3x4 a, simd_float3x3 b) { simd_float3x4 m; for (int i = 0; i < 3; i++) m.columns[i] = simd_mul(a, b.columns[i]); return m; }
TAPSIM_SIMD simd_float4x4 simd_mul(simd_float3x4 a, simd_float4x3 b) { simd_float4x4 m; for (int i = 0; i < 4; i++) m.columns[i] = simd_mul(a, b.columns[i]); return m; }
TAPSIM_SIMD simd_float2x2 simd_mul(simd_float4x2 a, simd_float2x4 b) { simd_float2x2 m; for (int i = 0; i < 2; i++) m.columns[i] = simd_mul(a, b.columns[i]); return m; }
TAPSIM_SIMD simd_float3x2 simd_mul(simd_float4x2 a, simd_float3x4 b) { simd_float3x2 m; for (int i = 0; i < 3; i++) m.columns[i] = simd_mul(a, b.columns[i]); return m; }
TAPSIM_SIMD simd_float4x2 simd_mul(simd_float4x2 a, simd_float4x4 b) { simd_float4x2 m; for (int i = 0; i < 4; i++) m.columns[i] = simd_mul(a, b.columns[i]); return m; }
TAPSIM_SIMD simd_float2x3 simd_mul(simd_float4x3 a, simd_float2x4 b) { simd_float2x3 m; for (int i = 0; i < 2; i++) m.columns[i] = simd_mul(a, b.columns[i]); return m; }
TAPSIM_SIMD simd_float3x3 simd_mul(simd_float4x3 a, simd_float3x4 b) { simd_float3x3 m; for (int i = 0; i < 3; i++) m.columns[i] = simd_mul(a, b.columns[i]); return m; }
TAPSIM_SIMD simd_float4x3 simd_mul(simd_float4x3 a, simd_float4x4 b) { simd_float4x3 m; for (int i = 0; i < 4; i++) m.columns[i] = simd_mul(a, b.columns[i]); return m; }
TAPSIM_SIMD simd_float2x4 simd_mul(simd_float4x4 a, simd_float2x4 b) { simd_float2x4 m; for (int i = 0; i < 2; i++) m.columns[i] = simd_mul(a, b.columns[i]); return m; }
TAPSIM_SIMD simd_float3x4 simd_mul(simd_float4x4 a, simd_float3x4 b) { simd_float3x4 m; for (int i = 0; i < 3; i++) m.columns[i] = simd_mul(a, b.columns[i]); return m; }
TAPSIM_SIMD simd_float4x4 simd_mul(simd_float4x4 a, simd_float4x4 b) { simd_float4x4 m; for (int i = 0; i < 4; i++) m.columns[i] = simd_mul(a, b.columns[i]); return m; }
TAPSIM_SIMD simd_float2x2 simd_diagonal_matrix(simd_float2 d) { simd_float2x2 m; for (int i = 0; i < 2; i++) m.columns[i] = (simd_float2)0, m.columns[i][i] = d[i]; return m; }
// Gauss and Jordan, as in Swift
static inline __attribute__((overloadable, unused)) float tapsim_solve(simd_float2x2 a, simd_float2x2 *out) {
  *out = simd_diagonal_matrix((simd_float2)1); float determinant = 1;
  for (int i = 0; i < 2; i++) {
    int pivot = i;
    for (int j = i; j < 2; j++) if (fabsf(a.columns[j][i]) > fabsf(a.columns[pivot][i])) pivot = j;
    if (pivot != i) { simd_float2 t = a.columns[i]; a.columns[i] = a.columns[pivot], a.columns[pivot] = t; t = out->columns[i], out->columns[i] = out->columns[pivot], out->columns[pivot] = t; determinant = -determinant; }
    float by = a.columns[i][i]; determinant *= by; a.columns[i] /= by, out->columns[i] /= by;
    for (int j = 0; j < 2; j++) if (j != i) { float times = a.columns[j][i]; a.columns[j] -= times * a.columns[i], out->columns[j] -= times * out->columns[i]; }
  }
  return determinant != determinant ? 0 : determinant;
}
TAPSIM_SIMD simd_float2x2 simd_inverse(simd_float2x2 m) { simd_float2x2 r; tapsim_solve(m, &r); return r; }
TAPSIM_SIMD float simd_determinant(simd_float2x2 m) { simd_float2x2 r; return tapsim_solve(m, &r); }
static const simd_float2x2 matrix_identity_float2x2 TAPSIM_SIMD_VALUE = {{{1, 0}, {0, 1}}};
TAPSIM_SIMD simd_float3x3 simd_diagonal_matrix(simd_float3 d) { simd_float3x3 m; for (int i = 0; i < 3; i++) m.columns[i] = (simd_float3)0, m.columns[i][i] = d[i]; return m; }
// Gauss and Jordan, as in Swift
static inline __attribute__((overloadable, unused)) float tapsim_solve(simd_float3x3 a, simd_float3x3 *out) {
  *out = simd_diagonal_matrix((simd_float3)1); float determinant = 1;
  for (int i = 0; i < 3; i++) {
    int pivot = i;
    for (int j = i; j < 3; j++) if (fabsf(a.columns[j][i]) > fabsf(a.columns[pivot][i])) pivot = j;
    if (pivot != i) { simd_float3 t = a.columns[i]; a.columns[i] = a.columns[pivot], a.columns[pivot] = t; t = out->columns[i], out->columns[i] = out->columns[pivot], out->columns[pivot] = t; determinant = -determinant; }
    float by = a.columns[i][i]; determinant *= by; a.columns[i] /= by, out->columns[i] /= by;
    for (int j = 0; j < 3; j++) if (j != i) { float times = a.columns[j][i]; a.columns[j] -= times * a.columns[i], out->columns[j] -= times * out->columns[i]; }
  }
  return determinant != determinant ? 0 : determinant;
}
TAPSIM_SIMD simd_float3x3 simd_inverse(simd_float3x3 m) { simd_float3x3 r; tapsim_solve(m, &r); return r; }
TAPSIM_SIMD float simd_determinant(simd_float3x3 m) { simd_float3x3 r; return tapsim_solve(m, &r); }
static const simd_float3x3 matrix_identity_float3x3 TAPSIM_SIMD_VALUE = {{{1, 0, 0}, {0, 1, 0}, {0, 0, 1}}};
TAPSIM_SIMD simd_float4x4 simd_diagonal_matrix(simd_float4 d) { simd_float4x4 m; for (int i = 0; i < 4; i++) m.columns[i] = (simd_float4)0, m.columns[i][i] = d[i]; return m; }
// Gauss and Jordan, as in Swift
static inline __attribute__((overloadable, unused)) float tapsim_solve(simd_float4x4 a, simd_float4x4 *out) {
  *out = simd_diagonal_matrix((simd_float4)1); float determinant = 1;
  for (int i = 0; i < 4; i++) {
    int pivot = i;
    for (int j = i; j < 4; j++) if (fabsf(a.columns[j][i]) > fabsf(a.columns[pivot][i])) pivot = j;
    if (pivot != i) { simd_float4 t = a.columns[i]; a.columns[i] = a.columns[pivot], a.columns[pivot] = t; t = out->columns[i], out->columns[i] = out->columns[pivot], out->columns[pivot] = t; determinant = -determinant; }
    float by = a.columns[i][i]; determinant *= by; a.columns[i] /= by, out->columns[i] /= by;
    for (int j = 0; j < 4; j++) if (j != i) { float times = a.columns[j][i]; a.columns[j] -= times * a.columns[i], out->columns[j] -= times * out->columns[i]; }
  }
  return determinant != determinant ? 0 : determinant;
}
TAPSIM_SIMD simd_float4x4 simd_inverse(simd_float4x4 m) { simd_float4x4 r; tapsim_solve(m, &r); return r; }
TAPSIM_SIMD float simd_determinant(simd_float4x4 m) { simd_float4x4 r; return tapsim_solve(m, &r); }
static const simd_float4x4 matrix_identity_float4x4 TAPSIM_SIMD_VALUE = {{{1, 0, 0, 0}, {0, 1, 0, 0}, {0, 0, 1, 0}, {0, 0, 0, 1}}};

TAPSIM_SIMD simd_quatf simd_quaternion(simd_float4 v) { simd_quatf q = {v}; return q; }
TAPSIM_SIMD simd_quatf simd_quaternion(float ix, float iy, float iz, float r) { return simd_quaternion(simd_make_float4(ix, iy, iz, r)); }
TAPSIM_SIMD simd_quatf simd_quaternion(float angle, simd_float3 axis) { return simd_quaternion(simd_make_float4(sinf(angle / 2) * axis, cosf(angle / 2))); }
TAPSIM_SIMD simd_quatf simd_quaternion(simd_float3 from, simd_float3 to) {
  simd_float3 half = from + to;
  if (simd_length_squared(half) < 1e-12) return simd_quaternion(simd_make_float4(simd_normalize(simd_cross(from, fabsf(from.x) < 0.9 ? simd_make_float3(1, 0, 0) : simd_make_float3(0, 1, 0))), 0));
  half = simd_normalize(half); return simd_quaternion(simd_make_float4(simd_cross(from, half), simd_dot(from, half)));
}
TAPSIM_SIMD simd_quatf simd_quaternion(simd_float3x3 m) {
  simd_float3 a = m.columns[0], b = m.columns[1], c = m.columns[2]; float trace = a.x + b.y + c.z, s;
  if (trace >= 0) { s = 2 * sqrtf(1 + trace); return simd_quaternion((b.z - c.y) / s, (c.x - a.z) / s, (a.y - b.x) / s, s / 4); }
  if (a.x >= b.y && a.x >= c.z) { s = 2 * sqrtf(1 + a.x - b.y - c.z); return simd_quaternion(s / 4, (b.x + a.y) / s, (c.x + a.z) / s, (b.z - c.y) / s); }
  if (b.y >= c.z) { s = 2 * sqrtf(1 - a.x + b.y - c.z); return simd_quaternion((b.x + a.y) / s, s / 4, (c.y + b.z) / s, (c.x - a.z) / s); }
  s = 2 * sqrtf(1 - a.x - b.y + c.z); return simd_quaternion((c.x + a.z) / s, (c.y + b.z) / s, s / 4, (a.y - b.x) / s);
}
TAPSIM_SIMD simd_quatf simd_quaternion(simd_float4x4 m) { simd_float3x3 r = {{m.columns[0].xyz, m.columns[1].xyz, m.columns[2].xyz}}; return simd_quaternion(r); }
TAPSIM_SIMD float simd_real(simd_quatf q) { return q.vector.w; }
TAPSIM_SIMD simd_float3 simd_imag(simd_quatf q) { return q.vector.xyz; }
TAPSIM_SIMD float simd_length(simd_quatf q) { return simd_length(q.vector); }
TAPSIM_SIMD float simd_angle(simd_quatf q) { return 2 * atan2f(simd_length(q.vector.xyz), q.vector.w); }
TAPSIM_SIMD simd_float3 simd_axis(simd_quatf q) { return simd_normalize(q.vector.xyz); }
TAPSIM_SIMD simd_quatf simd_conjugate(simd_quatf q) { q.vector.xyz = -q.vector.xyz; return q; }
TAPSIM_SIMD simd_quatf simd_inverse(simd_quatf q) { simd_quatf r = simd_conjugate(q); r.vector /= simd_length_squared(q.vector); return r; }
TAPSIM_SIMD simd_quatf simd_normalize(simd_quatf q) { q.vector = simd_normalize(q.vector); return q; }
TAPSIM_SIMD float simd_dot(simd_quatf a, simd_quatf b) { return simd_dot(a.vector, b.vector); }
TAPSIM_SIMD simd_quatf simd_mul(simd_quatf a, simd_quatf b) { return simd_quaternion(simd_make_float4(a.vector.w * b.vector.xyz + b.vector.w * a.vector.xyz + simd_cross(a.vector.xyz, b.vector.xyz), a.vector.w * b.vector.w - simd_dot(a.vector.xyz, b.vector.xyz))); }
TAPSIM_SIMD simd_float3 simd_act(simd_quatf q, simd_float3 v) { simd_float3 t = 2 * simd_cross(q.vector.xyz, v); return v + q.vector.w * t + simd_cross(q.vector.xyz, t); }
TAPSIM_SIMD simd_float3x3 simd_matrix3x3(simd_quatf q) { return simd_matrix(simd_act(q, simd_make_float3(1, 0, 0)), simd_act(q, simd_make_float3(0, 1, 0)), simd_act(q, simd_make_float3(0, 0, 1))); }
TAPSIM_SIMD simd_float4x4 simd_matrix4x4(simd_quatf q) { simd_float3x3 m = simd_matrix3x3(q); return simd_matrix(simd_make_float4(m.columns[0]), simd_make_float4(m.columns[1]), simd_make_float4(m.columns[2]), simd_make_float4(0, 0, 0, 1)); }
TAPSIM_SIMD simd_quatf simd_slerp(simd_quatf a, simd_quatf b, float t) {
  if (simd_dot(a, b) < 0) b.vector = -b.vector;
  float angle = 2 * atan2f(simd_length(a.vector - b.vector), simd_length(a.vector + b.vector)), whole = sinf(angle);
  if (fabsf(whole) < 1e-6) return simd_quaternion(simd_normalize(simd_mix(a.vector, b.vector, t)));
  return simd_quaternion(a.vector * (sinf((1 - t) * angle) / whole) + b.vector * (sinf(t * angle) / whole));
}

TAPSIM_SIMD double simd_dot(simd_double2 a, simd_double2 b) { return a.x * b.x + a.y * b.y; }
TAPSIM_SIMD double simd_reduce_add(simd_double2 a) { return a.x + a.y; }
TAPSIM_SIMD double simd_length_squared(simd_double2 a) { return simd_dot(a, a); }
TAPSIM_SIMD double simd_length(simd_double2 a) { return sqrt(simd_dot(a, a)); }
TAPSIM_SIMD double simd_distance_squared(simd_double2 a, simd_double2 b) { return simd_length_squared(a - b); }
TAPSIM_SIMD double simd_distance(simd_double2 a, simd_double2 b) { return simd_length(a - b); }
TAPSIM_SIMD simd_double2 simd_normalize(simd_double2 a) { return a / simd_length(a); }
TAPSIM_SIMD simd_double2 simd_project(simd_double2 a, simd_double2 b) { return b * (simd_dot(a, b) / simd_dot(b, b)); }
TAPSIM_SIMD simd_double2 simd_reflect(simd_double2 a, simd_double2 n) { return a - n * (2 * simd_dot(a, n)); }
TAPSIM_SIMD simd_double2 simd_abs(simd_double2 a) { simd_double2 r; r.x = fabs(a.x); r.y = fabs(a.y); return r; }
TAPSIM_SIMD simd_double2 simd_min(simd_double2 a, simd_double2 b) { simd_double2 r; r.x = fmin(a.x, b.x); r.y = fmin(a.y, b.y); return r; }
TAPSIM_SIMD simd_double2 simd_max(simd_double2 a, simd_double2 b) { simd_double2 r; r.x = fmax(a.x, b.x); r.y = fmax(a.y, b.y); return r; }
TAPSIM_SIMD simd_double2 simd_clamp(simd_double2 a, simd_double2 low, simd_double2 high) { return simd_min(simd_max(a, low), high); }
TAPSIM_SIMD simd_double2 simd_mix(simd_double2 a, simd_double2 b, simd_double2 t) { return a + (b - a) * t; }
TAPSIM_SIMD simd_double2 simd_mix(simd_double2 a, simd_double2 b, double t) { return a + (b - a) * t; }
TAPSIM_SIMD simd_double2 simd_fract(simd_double2 a) { simd_double2 r; r.x = a.x - floor(a.x); r.y = a.y - floor(a.y); return r; }
TAPSIM_SIMD simd_double2 simd_sign(simd_double2 a) { simd_double2 r; r.x = (double)(a.x > 0) - (double)(a.x < 0); r.y = (double)(a.y > 0) - (double)(a.y < 0); return r; }
TAPSIM_SIMD simd_double2 simd_step(simd_double2 edge, simd_double2 a) { simd_double2 r; r.x = (double)(a.x >= edge.x); r.y = (double)(a.y >= edge.y); return r; }
TAPSIM_SIMD simd_double2 simd_smoothstep(simd_double2 low, simd_double2 high, simd_double2 a) { simd_double2 t = simd_clamp((a - low) / (high - low), (simd_double2)0, (simd_double2)1); return t * t * (3 - 2 * t); }
TAPSIM_SIMD double simd_reduce_min(simd_double2 a) { return fmin(a.x, a.y); }
TAPSIM_SIMD double simd_reduce_max(simd_double2 a) { return fmax(a.x, a.y); }

TAPSIM_SIMD double simd_dot(simd_double3 a, simd_double3 b) { return a.x * b.x + a.y * b.y + a.z * b.z; }
TAPSIM_SIMD double simd_reduce_add(simd_double3 a) { return a.x + a.y + a.z; }
TAPSIM_SIMD double simd_length_squared(simd_double3 a) { return simd_dot(a, a); }
TAPSIM_SIMD double simd_length(simd_double3 a) { return sqrt(simd_dot(a, a)); }
TAPSIM_SIMD double simd_distance_squared(simd_double3 a, simd_double3 b) { return simd_length_squared(a - b); }
TAPSIM_SIMD double simd_distance(simd_double3 a, simd_double3 b) { return simd_length(a - b); }
TAPSIM_SIMD simd_double3 simd_normalize(simd_double3 a) { return a / simd_length(a); }
TAPSIM_SIMD simd_double3 simd_project(simd_double3 a, simd_double3 b) { return b * (simd_dot(a, b) / simd_dot(b, b)); }
TAPSIM_SIMD simd_double3 simd_reflect(simd_double3 a, simd_double3 n) { return a - n * (2 * simd_dot(a, n)); }
TAPSIM_SIMD simd_double3 simd_abs(simd_double3 a) { simd_double3 r; r.x = fabs(a.x); r.y = fabs(a.y); r.z = fabs(a.z); return r; }
TAPSIM_SIMD simd_double3 simd_min(simd_double3 a, simd_double3 b) { simd_double3 r; r.x = fmin(a.x, b.x); r.y = fmin(a.y, b.y); r.z = fmin(a.z, b.z); return r; }
TAPSIM_SIMD simd_double3 simd_max(simd_double3 a, simd_double3 b) { simd_double3 r; r.x = fmax(a.x, b.x); r.y = fmax(a.y, b.y); r.z = fmax(a.z, b.z); return r; }
TAPSIM_SIMD simd_double3 simd_clamp(simd_double3 a, simd_double3 low, simd_double3 high) { return simd_min(simd_max(a, low), high); }
TAPSIM_SIMD simd_double3 simd_mix(simd_double3 a, simd_double3 b, simd_double3 t) { return a + (b - a) * t; }
TAPSIM_SIMD simd_double3 simd_mix(simd_double3 a, simd_double3 b, double t) { return a + (b - a) * t; }
TAPSIM_SIMD simd_double3 simd_fract(simd_double3 a) { simd_double3 r; r.x = a.x - floor(a.x); r.y = a.y - floor(a.y); r.z = a.z - floor(a.z); return r; }
TAPSIM_SIMD simd_double3 simd_sign(simd_double3 a) { simd_double3 r; r.x = (double)(a.x > 0) - (double)(a.x < 0); r.y = (double)(a.y > 0) - (double)(a.y < 0); r.z = (double)(a.z > 0) - (double)(a.z < 0); return r; }
TAPSIM_SIMD simd_double3 simd_step(simd_double3 edge, simd_double3 a) { simd_double3 r; r.x = (double)(a.x >= edge.x); r.y = (double)(a.y >= edge.y); r.z = (double)(a.z >= edge.z); return r; }
TAPSIM_SIMD simd_double3 simd_smoothstep(simd_double3 low, simd_double3 high, simd_double3 a) { simd_double3 t = simd_clamp((a - low) / (high - low), (simd_double3)0, (simd_double3)1); return t * t * (3 - 2 * t); }
TAPSIM_SIMD double simd_reduce_min(simd_double3 a) { return fmin(a.x, fmin(a.y, a.z)); }
TAPSIM_SIMD double simd_reduce_max(simd_double3 a) { return fmax(a.x, fmax(a.y, a.z)); }

TAPSIM_SIMD double simd_dot(simd_double4 a, simd_double4 b) { return a.x * b.x + a.y * b.y + a.z * b.z + a.w * b.w; }
TAPSIM_SIMD double simd_reduce_add(simd_double4 a) { return a.x + a.y + a.z + a.w; }
TAPSIM_SIMD double simd_length_squared(simd_double4 a) { return simd_dot(a, a); }
TAPSIM_SIMD double simd_length(simd_double4 a) { return sqrt(simd_dot(a, a)); }
TAPSIM_SIMD double simd_distance_squared(simd_double4 a, simd_double4 b) { return simd_length_squared(a - b); }
TAPSIM_SIMD double simd_distance(simd_double4 a, simd_double4 b) { return simd_length(a - b); }
TAPSIM_SIMD simd_double4 simd_normalize(simd_double4 a) { return a / simd_length(a); }
TAPSIM_SIMD simd_double4 simd_project(simd_double4 a, simd_double4 b) { return b * (simd_dot(a, b) / simd_dot(b, b)); }
TAPSIM_SIMD simd_double4 simd_reflect(simd_double4 a, simd_double4 n) { return a - n * (2 * simd_dot(a, n)); }
TAPSIM_SIMD simd_double4 simd_abs(simd_double4 a) { simd_double4 r; r.x = fabs(a.x); r.y = fabs(a.y); r.z = fabs(a.z); r.w = fabs(a.w); return r; }
TAPSIM_SIMD simd_double4 simd_min(simd_double4 a, simd_double4 b) { simd_double4 r; r.x = fmin(a.x, b.x); r.y = fmin(a.y, b.y); r.z = fmin(a.z, b.z); r.w = fmin(a.w, b.w); return r; }
TAPSIM_SIMD simd_double4 simd_max(simd_double4 a, simd_double4 b) { simd_double4 r; r.x = fmax(a.x, b.x); r.y = fmax(a.y, b.y); r.z = fmax(a.z, b.z); r.w = fmax(a.w, b.w); return r; }
TAPSIM_SIMD simd_double4 simd_clamp(simd_double4 a, simd_double4 low, simd_double4 high) { return simd_min(simd_max(a, low), high); }
TAPSIM_SIMD simd_double4 simd_mix(simd_double4 a, simd_double4 b, simd_double4 t) { return a + (b - a) * t; }
TAPSIM_SIMD simd_double4 simd_mix(simd_double4 a, simd_double4 b, double t) { return a + (b - a) * t; }
TAPSIM_SIMD simd_double4 simd_fract(simd_double4 a) { simd_double4 r; r.x = a.x - floor(a.x); r.y = a.y - floor(a.y); r.z = a.z - floor(a.z); r.w = a.w - floor(a.w); return r; }
TAPSIM_SIMD simd_double4 simd_sign(simd_double4 a) { simd_double4 r; r.x = (double)(a.x > 0) - (double)(a.x < 0); r.y = (double)(a.y > 0) - (double)(a.y < 0); r.z = (double)(a.z > 0) - (double)(a.z < 0); r.w = (double)(a.w > 0) - (double)(a.w < 0); return r; }
TAPSIM_SIMD simd_double4 simd_step(simd_double4 edge, simd_double4 a) { simd_double4 r; r.x = (double)(a.x >= edge.x); r.y = (double)(a.y >= edge.y); r.z = (double)(a.z >= edge.z); r.w = (double)(a.w >= edge.w); return r; }
TAPSIM_SIMD simd_double4 simd_smoothstep(simd_double4 low, simd_double4 high, simd_double4 a) { simd_double4 t = simd_clamp((a - low) / (high - low), (simd_double4)0, (simd_double4)1); return t * t * (3 - 2 * t); }
TAPSIM_SIMD double simd_reduce_min(simd_double4 a) { return fmin(fmin(a.x, a.y), fmin(a.z, a.w)); }
TAPSIM_SIMD double simd_reduce_max(simd_double4 a) { return fmax(fmax(a.x, a.y), fmax(a.z, a.w)); }

TAPSIM_SIMD double simd_min(double a, double b) { return fmin(a, b); }
TAPSIM_SIMD double simd_max(double a, double b) { return fmax(a, b); }
TAPSIM_SIMD double simd_clamp(double a, double low, double high) { return fmin(fmax(a, low), high); }
TAPSIM_SIMD double simd_mix(double a, double b, double t) { return a + (b - a) * t; }
TAPSIM_SIMD double simd_sign(double a) { return (double)(a > 0) - (double)(a < 0); }
TAPSIM_SIMD simd_double3 simd_cross(simd_double3 a, simd_double3 b) { return a.yzx * b.zxy - a.zxy * b.yzx; }
TAPSIM_SIMD simd_double3 simd_cross(simd_double2 a, simd_double2 b) { return simd_make_double3(0, 0, a.x * b.y - a.y * b.x); }
TAPSIM_SIMD simd_double2x2 simd_matrix(simd_double2 c0, simd_double2 c1) { simd_double2x2 m = {{c0, c1}}; return m; }
TAPSIM_SIMD simd_double2 simd_mul(simd_double2x2 m, simd_double2 v) { return m.columns[0] * v.x + m.columns[1] * v.y; }
TAPSIM_SIMD simd_double2 simd_mul(simd_double2 v, simd_double2x2 m) { return simd_make_double2(simd_dot(v, m.columns[0]), simd_dot(v, m.columns[1])); }
TAPSIM_SIMD simd_double2x2 simd_mul(double k, simd_double2x2 m) { for (int i = 0; i < 2; i++) m.columns[i] *= k; return m; }
TAPSIM_SIMD simd_double2x2 simd_add(simd_double2x2 a, simd_double2x2 b) { for (int i = 0; i < 2; i++) a.columns[i] += b.columns[i]; return a; }
TAPSIM_SIMD simd_double2x2 simd_sub(simd_double2x2 a, simd_double2x2 b) { for (int i = 0; i < 2; i++) a.columns[i] -= b.columns[i]; return a; }
TAPSIM_SIMD simd_double2x2 simd_transpose(simd_double2x2 m) { simd_double2x2 t; for (int i = 0; i < 2; i++) for (int k = 0; k < 2; k++) t.columns[k][i] = m.columns[i][k]; return t; }
TAPSIM_SIMD bool simd_equal(simd_double2x2 a, simd_double2x2 b) { for (int i = 0; i < 2; i++) for (int k = 0; k < 2; k++) if (a.columns[i][k] != b.columns[i][k]) return false; return true; }
TAPSIM_SIMD simd_double2x3 simd_matrix(simd_double3 c0, simd_double3 c1) { simd_double2x3 m = {{c0, c1}}; return m; }
TAPSIM_SIMD simd_double3 simd_mul(simd_double2x3 m, simd_double2 v) { return m.columns[0] * v.x + m.columns[1] * v.y; }
TAPSIM_SIMD simd_double2 simd_mul(simd_double3 v, simd_double2x3 m) { return simd_make_double2(simd_dot(v, m.columns[0]), simd_dot(v, m.columns[1])); }
TAPSIM_SIMD simd_double2x3 simd_mul(double k, simd_double2x3 m) { for (int i = 0; i < 2; i++) m.columns[i] *= k; return m; }
TAPSIM_SIMD simd_double2x3 simd_add(simd_double2x3 a, simd_double2x3 b) { for (int i = 0; i < 2; i++) a.columns[i] += b.columns[i]; return a; }
TAPSIM_SIMD simd_double2x3 simd_sub(simd_double2x3 a, simd_double2x3 b) { for (int i = 0; i < 2; i++) a.columns[i] -= b.columns[i]; return a; }
TAPSIM_SIMD simd_double3x2 simd_transpose(simd_double2x3 m) { simd_double3x2 t; for (int i = 0; i < 2; i++) for (int k = 0; k < 3; k++) t.columns[k][i] = m.columns[i][k]; return t; }
TAPSIM_SIMD bool simd_equal(simd_double2x3 a, simd_double2x3 b) { for (int i = 0; i < 2; i++) for (int k = 0; k < 3; k++) if (a.columns[i][k] != b.columns[i][k]) return false; return true; }
TAPSIM_SIMD simd_double2x4 simd_matrix(simd_double4 c0, simd_double4 c1) { simd_double2x4 m = {{c0, c1}}; return m; }
TAPSIM_SIMD simd_double4 simd_mul(simd_double2x4 m, simd_double2 v) { return m.columns[0] * v.x + m.columns[1] * v.y; }
TAPSIM_SIMD simd_double2 simd_mul(simd_double4 v, simd_double2x4 m) { return simd_make_double2(simd_dot(v, m.columns[0]), simd_dot(v, m.columns[1])); }
TAPSIM_SIMD simd_double2x4 simd_mul(double k, simd_double2x4 m) { for (int i = 0; i < 2; i++) m.columns[i] *= k; return m; }
TAPSIM_SIMD simd_double2x4 simd_add(simd_double2x4 a, simd_double2x4 b) { for (int i = 0; i < 2; i++) a.columns[i] += b.columns[i]; return a; }
TAPSIM_SIMD simd_double2x4 simd_sub(simd_double2x4 a, simd_double2x4 b) { for (int i = 0; i < 2; i++) a.columns[i] -= b.columns[i]; return a; }
TAPSIM_SIMD simd_double4x2 simd_transpose(simd_double2x4 m) { simd_double4x2 t; for (int i = 0; i < 2; i++) for (int k = 0; k < 4; k++) t.columns[k][i] = m.columns[i][k]; return t; }
TAPSIM_SIMD bool simd_equal(simd_double2x4 a, simd_double2x4 b) { for (int i = 0; i < 2; i++) for (int k = 0; k < 4; k++) if (a.columns[i][k] != b.columns[i][k]) return false; return true; }
TAPSIM_SIMD simd_double3x2 simd_matrix(simd_double2 c0, simd_double2 c1, simd_double2 c2) { simd_double3x2 m = {{c0, c1, c2}}; return m; }
TAPSIM_SIMD simd_double2 simd_mul(simd_double3x2 m, simd_double3 v) { return m.columns[0] * v.x + m.columns[1] * v.y + m.columns[2] * v.z; }
TAPSIM_SIMD simd_double3 simd_mul(simd_double2 v, simd_double3x2 m) { return simd_make_double3(simd_dot(v, m.columns[0]), simd_dot(v, m.columns[1]), simd_dot(v, m.columns[2])); }
TAPSIM_SIMD simd_double3x2 simd_mul(double k, simd_double3x2 m) { for (int i = 0; i < 3; i++) m.columns[i] *= k; return m; }
TAPSIM_SIMD simd_double3x2 simd_add(simd_double3x2 a, simd_double3x2 b) { for (int i = 0; i < 3; i++) a.columns[i] += b.columns[i]; return a; }
TAPSIM_SIMD simd_double3x2 simd_sub(simd_double3x2 a, simd_double3x2 b) { for (int i = 0; i < 3; i++) a.columns[i] -= b.columns[i]; return a; }
TAPSIM_SIMD simd_double2x3 simd_transpose(simd_double3x2 m) { simd_double2x3 t; for (int i = 0; i < 3; i++) for (int k = 0; k < 2; k++) t.columns[k][i] = m.columns[i][k]; return t; }
TAPSIM_SIMD bool simd_equal(simd_double3x2 a, simd_double3x2 b) { for (int i = 0; i < 3; i++) for (int k = 0; k < 2; k++) if (a.columns[i][k] != b.columns[i][k]) return false; return true; }
TAPSIM_SIMD simd_double3x3 simd_matrix(simd_double3 c0, simd_double3 c1, simd_double3 c2) { simd_double3x3 m = {{c0, c1, c2}}; return m; }
TAPSIM_SIMD simd_double3 simd_mul(simd_double3x3 m, simd_double3 v) { return m.columns[0] * v.x + m.columns[1] * v.y + m.columns[2] * v.z; }
TAPSIM_SIMD simd_double3 simd_mul(simd_double3 v, simd_double3x3 m) { return simd_make_double3(simd_dot(v, m.columns[0]), simd_dot(v, m.columns[1]), simd_dot(v, m.columns[2])); }
TAPSIM_SIMD simd_double3x3 simd_mul(double k, simd_double3x3 m) { for (int i = 0; i < 3; i++) m.columns[i] *= k; return m; }
TAPSIM_SIMD simd_double3x3 simd_add(simd_double3x3 a, simd_double3x3 b) { for (int i = 0; i < 3; i++) a.columns[i] += b.columns[i]; return a; }
TAPSIM_SIMD simd_double3x3 simd_sub(simd_double3x3 a, simd_double3x3 b) { for (int i = 0; i < 3; i++) a.columns[i] -= b.columns[i]; return a; }
TAPSIM_SIMD simd_double3x3 simd_transpose(simd_double3x3 m) { simd_double3x3 t; for (int i = 0; i < 3; i++) for (int k = 0; k < 3; k++) t.columns[k][i] = m.columns[i][k]; return t; }
TAPSIM_SIMD bool simd_equal(simd_double3x3 a, simd_double3x3 b) { for (int i = 0; i < 3; i++) for (int k = 0; k < 3; k++) if (a.columns[i][k] != b.columns[i][k]) return false; return true; }
TAPSIM_SIMD simd_double3x4 simd_matrix(simd_double4 c0, simd_double4 c1, simd_double4 c2) { simd_double3x4 m = {{c0, c1, c2}}; return m; }
TAPSIM_SIMD simd_double4 simd_mul(simd_double3x4 m, simd_double3 v) { return m.columns[0] * v.x + m.columns[1] * v.y + m.columns[2] * v.z; }
TAPSIM_SIMD simd_double3 simd_mul(simd_double4 v, simd_double3x4 m) { return simd_make_double3(simd_dot(v, m.columns[0]), simd_dot(v, m.columns[1]), simd_dot(v, m.columns[2])); }
TAPSIM_SIMD simd_double3x4 simd_mul(double k, simd_double3x4 m) { for (int i = 0; i < 3; i++) m.columns[i] *= k; return m; }
TAPSIM_SIMD simd_double3x4 simd_add(simd_double3x4 a, simd_double3x4 b) { for (int i = 0; i < 3; i++) a.columns[i] += b.columns[i]; return a; }
TAPSIM_SIMD simd_double3x4 simd_sub(simd_double3x4 a, simd_double3x4 b) { for (int i = 0; i < 3; i++) a.columns[i] -= b.columns[i]; return a; }
TAPSIM_SIMD simd_double4x3 simd_transpose(simd_double3x4 m) { simd_double4x3 t; for (int i = 0; i < 3; i++) for (int k = 0; k < 4; k++) t.columns[k][i] = m.columns[i][k]; return t; }
TAPSIM_SIMD bool simd_equal(simd_double3x4 a, simd_double3x4 b) { for (int i = 0; i < 3; i++) for (int k = 0; k < 4; k++) if (a.columns[i][k] != b.columns[i][k]) return false; return true; }
TAPSIM_SIMD simd_double4x2 simd_matrix(simd_double2 c0, simd_double2 c1, simd_double2 c2, simd_double2 c3) { simd_double4x2 m = {{c0, c1, c2, c3}}; return m; }
TAPSIM_SIMD simd_double2 simd_mul(simd_double4x2 m, simd_double4 v) { return m.columns[0] * v.x + m.columns[1] * v.y + m.columns[2] * v.z + m.columns[3] * v.w; }
TAPSIM_SIMD simd_double4 simd_mul(simd_double2 v, simd_double4x2 m) { return simd_make_double4(simd_dot(v, m.columns[0]), simd_dot(v, m.columns[1]), simd_dot(v, m.columns[2]), simd_dot(v, m.columns[3])); }
TAPSIM_SIMD simd_double4x2 simd_mul(double k, simd_double4x2 m) { for (int i = 0; i < 4; i++) m.columns[i] *= k; return m; }
TAPSIM_SIMD simd_double4x2 simd_add(simd_double4x2 a, simd_double4x2 b) { for (int i = 0; i < 4; i++) a.columns[i] += b.columns[i]; return a; }
TAPSIM_SIMD simd_double4x2 simd_sub(simd_double4x2 a, simd_double4x2 b) { for (int i = 0; i < 4; i++) a.columns[i] -= b.columns[i]; return a; }
TAPSIM_SIMD simd_double2x4 simd_transpose(simd_double4x2 m) { simd_double2x4 t; for (int i = 0; i < 4; i++) for (int k = 0; k < 2; k++) t.columns[k][i] = m.columns[i][k]; return t; }
TAPSIM_SIMD bool simd_equal(simd_double4x2 a, simd_double4x2 b) { for (int i = 0; i < 4; i++) for (int k = 0; k < 2; k++) if (a.columns[i][k] != b.columns[i][k]) return false; return true; }
TAPSIM_SIMD simd_double4x3 simd_matrix(simd_double3 c0, simd_double3 c1, simd_double3 c2, simd_double3 c3) { simd_double4x3 m = {{c0, c1, c2, c3}}; return m; }
TAPSIM_SIMD simd_double3 simd_mul(simd_double4x3 m, simd_double4 v) { return m.columns[0] * v.x + m.columns[1] * v.y + m.columns[2] * v.z + m.columns[3] * v.w; }
TAPSIM_SIMD simd_double4 simd_mul(simd_double3 v, simd_double4x3 m) { return simd_make_double4(simd_dot(v, m.columns[0]), simd_dot(v, m.columns[1]), simd_dot(v, m.columns[2]), simd_dot(v, m.columns[3])); }
TAPSIM_SIMD simd_double4x3 simd_mul(double k, simd_double4x3 m) { for (int i = 0; i < 4; i++) m.columns[i] *= k; return m; }
TAPSIM_SIMD simd_double4x3 simd_add(simd_double4x3 a, simd_double4x3 b) { for (int i = 0; i < 4; i++) a.columns[i] += b.columns[i]; return a; }
TAPSIM_SIMD simd_double4x3 simd_sub(simd_double4x3 a, simd_double4x3 b) { for (int i = 0; i < 4; i++) a.columns[i] -= b.columns[i]; return a; }
TAPSIM_SIMD simd_double3x4 simd_transpose(simd_double4x3 m) { simd_double3x4 t; for (int i = 0; i < 4; i++) for (int k = 0; k < 3; k++) t.columns[k][i] = m.columns[i][k]; return t; }
TAPSIM_SIMD bool simd_equal(simd_double4x3 a, simd_double4x3 b) { for (int i = 0; i < 4; i++) for (int k = 0; k < 3; k++) if (a.columns[i][k] != b.columns[i][k]) return false; return true; }
TAPSIM_SIMD simd_double4x4 simd_matrix(simd_double4 c0, simd_double4 c1, simd_double4 c2, simd_double4 c3) { simd_double4x4 m = {{c0, c1, c2, c3}}; return m; }
TAPSIM_SIMD simd_double4 simd_mul(simd_double4x4 m, simd_double4 v) { return m.columns[0] * v.x + m.columns[1] * v.y + m.columns[2] * v.z + m.columns[3] * v.w; }
TAPSIM_SIMD simd_double4 simd_mul(simd_double4 v, simd_double4x4 m) { return simd_make_double4(simd_dot(v, m.columns[0]), simd_dot(v, m.columns[1]), simd_dot(v, m.columns[2]), simd_dot(v, m.columns[3])); }
TAPSIM_SIMD simd_double4x4 simd_mul(double k, simd_double4x4 m) { for (int i = 0; i < 4; i++) m.columns[i] *= k; return m; }
TAPSIM_SIMD simd_double4x4 simd_add(simd_double4x4 a, simd_double4x4 b) { for (int i = 0; i < 4; i++) a.columns[i] += b.columns[i]; return a; }
TAPSIM_SIMD simd_double4x4 simd_sub(simd_double4x4 a, simd_double4x4 b) { for (int i = 0; i < 4; i++) a.columns[i] -= b.columns[i]; return a; }
TAPSIM_SIMD simd_double4x4 simd_transpose(simd_double4x4 m) { simd_double4x4 t; for (int i = 0; i < 4; i++) for (int k = 0; k < 4; k++) t.columns[k][i] = m.columns[i][k]; return t; }
TAPSIM_SIMD bool simd_equal(simd_double4x4 a, simd_double4x4 b) { for (int i = 0; i < 4; i++) for (int k = 0; k < 4; k++) if (a.columns[i][k] != b.columns[i][k]) return false; return true; }
TAPSIM_SIMD simd_double2x2 simd_mul(simd_double2x2 a, simd_double2x2 b) { simd_double2x2 m; for (int i = 0; i < 2; i++) m.columns[i] = simd_mul(a, b.columns[i]); return m; }
TAPSIM_SIMD simd_double3x2 simd_mul(simd_double2x2 a, simd_double3x2 b) { simd_double3x2 m; for (int i = 0; i < 3; i++) m.columns[i] = simd_mul(a, b.columns[i]); return m; }
TAPSIM_SIMD simd_double4x2 simd_mul(simd_double2x2 a, simd_double4x2 b) { simd_double4x2 m; for (int i = 0; i < 4; i++) m.columns[i] = simd_mul(a, b.columns[i]); return m; }
TAPSIM_SIMD simd_double2x3 simd_mul(simd_double2x3 a, simd_double2x2 b) { simd_double2x3 m; for (int i = 0; i < 2; i++) m.columns[i] = simd_mul(a, b.columns[i]); return m; }
TAPSIM_SIMD simd_double3x3 simd_mul(simd_double2x3 a, simd_double3x2 b) { simd_double3x3 m; for (int i = 0; i < 3; i++) m.columns[i] = simd_mul(a, b.columns[i]); return m; }
TAPSIM_SIMD simd_double4x3 simd_mul(simd_double2x3 a, simd_double4x2 b) { simd_double4x3 m; for (int i = 0; i < 4; i++) m.columns[i] = simd_mul(a, b.columns[i]); return m; }
TAPSIM_SIMD simd_double2x4 simd_mul(simd_double2x4 a, simd_double2x2 b) { simd_double2x4 m; for (int i = 0; i < 2; i++) m.columns[i] = simd_mul(a, b.columns[i]); return m; }
TAPSIM_SIMD simd_double3x4 simd_mul(simd_double2x4 a, simd_double3x2 b) { simd_double3x4 m; for (int i = 0; i < 3; i++) m.columns[i] = simd_mul(a, b.columns[i]); return m; }
TAPSIM_SIMD simd_double4x4 simd_mul(simd_double2x4 a, simd_double4x2 b) { simd_double4x4 m; for (int i = 0; i < 4; i++) m.columns[i] = simd_mul(a, b.columns[i]); return m; }
TAPSIM_SIMD simd_double2x2 simd_mul(simd_double3x2 a, simd_double2x3 b) { simd_double2x2 m; for (int i = 0; i < 2; i++) m.columns[i] = simd_mul(a, b.columns[i]); return m; }
TAPSIM_SIMD simd_double3x2 simd_mul(simd_double3x2 a, simd_double3x3 b) { simd_double3x2 m; for (int i = 0; i < 3; i++) m.columns[i] = simd_mul(a, b.columns[i]); return m; }
TAPSIM_SIMD simd_double4x2 simd_mul(simd_double3x2 a, simd_double4x3 b) { simd_double4x2 m; for (int i = 0; i < 4; i++) m.columns[i] = simd_mul(a, b.columns[i]); return m; }
TAPSIM_SIMD simd_double2x3 simd_mul(simd_double3x3 a, simd_double2x3 b) { simd_double2x3 m; for (int i = 0; i < 2; i++) m.columns[i] = simd_mul(a, b.columns[i]); return m; }
TAPSIM_SIMD simd_double3x3 simd_mul(simd_double3x3 a, simd_double3x3 b) { simd_double3x3 m; for (int i = 0; i < 3; i++) m.columns[i] = simd_mul(a, b.columns[i]); return m; }
TAPSIM_SIMD simd_double4x3 simd_mul(simd_double3x3 a, simd_double4x3 b) { simd_double4x3 m; for (int i = 0; i < 4; i++) m.columns[i] = simd_mul(a, b.columns[i]); return m; }
TAPSIM_SIMD simd_double2x4 simd_mul(simd_double3x4 a, simd_double2x3 b) { simd_double2x4 m; for (int i = 0; i < 2; i++) m.columns[i] = simd_mul(a, b.columns[i]); return m; }
TAPSIM_SIMD simd_double3x4 simd_mul(simd_double3x4 a, simd_double3x3 b) { simd_double3x4 m; for (int i = 0; i < 3; i++) m.columns[i] = simd_mul(a, b.columns[i]); return m; }
TAPSIM_SIMD simd_double4x4 simd_mul(simd_double3x4 a, simd_double4x3 b) { simd_double4x4 m; for (int i = 0; i < 4; i++) m.columns[i] = simd_mul(a, b.columns[i]); return m; }
TAPSIM_SIMD simd_double2x2 simd_mul(simd_double4x2 a, simd_double2x4 b) { simd_double2x2 m; for (int i = 0; i < 2; i++) m.columns[i] = simd_mul(a, b.columns[i]); return m; }
TAPSIM_SIMD simd_double3x2 simd_mul(simd_double4x2 a, simd_double3x4 b) { simd_double3x2 m; for (int i = 0; i < 3; i++) m.columns[i] = simd_mul(a, b.columns[i]); return m; }
TAPSIM_SIMD simd_double4x2 simd_mul(simd_double4x2 a, simd_double4x4 b) { simd_double4x2 m; for (int i = 0; i < 4; i++) m.columns[i] = simd_mul(a, b.columns[i]); return m; }
TAPSIM_SIMD simd_double2x3 simd_mul(simd_double4x3 a, simd_double2x4 b) { simd_double2x3 m; for (int i = 0; i < 2; i++) m.columns[i] = simd_mul(a, b.columns[i]); return m; }
TAPSIM_SIMD simd_double3x3 simd_mul(simd_double4x3 a, simd_double3x4 b) { simd_double3x3 m; for (int i = 0; i < 3; i++) m.columns[i] = simd_mul(a, b.columns[i]); return m; }
TAPSIM_SIMD simd_double4x3 simd_mul(simd_double4x3 a, simd_double4x4 b) { simd_double4x3 m; for (int i = 0; i < 4; i++) m.columns[i] = simd_mul(a, b.columns[i]); return m; }
TAPSIM_SIMD simd_double2x4 simd_mul(simd_double4x4 a, simd_double2x4 b) { simd_double2x4 m; for (int i = 0; i < 2; i++) m.columns[i] = simd_mul(a, b.columns[i]); return m; }
TAPSIM_SIMD simd_double3x4 simd_mul(simd_double4x4 a, simd_double3x4 b) { simd_double3x4 m; for (int i = 0; i < 3; i++) m.columns[i] = simd_mul(a, b.columns[i]); return m; }
TAPSIM_SIMD simd_double4x4 simd_mul(simd_double4x4 a, simd_double4x4 b) { simd_double4x4 m; for (int i = 0; i < 4; i++) m.columns[i] = simd_mul(a, b.columns[i]); return m; }
TAPSIM_SIMD simd_double2x2 simd_diagonal_matrix(simd_double2 d) { simd_double2x2 m; for (int i = 0; i < 2; i++) m.columns[i] = (simd_double2)0, m.columns[i][i] = d[i]; return m; }
// Gauss and Jordan, as in Swift
static inline __attribute__((overloadable, unused)) double tapsim_solve(simd_double2x2 a, simd_double2x2 *out) {
  *out = simd_diagonal_matrix((simd_double2)1); double determinant = 1;
  for (int i = 0; i < 2; i++) {
    int pivot = i;
    for (int j = i; j < 2; j++) if (fabs(a.columns[j][i]) > fabs(a.columns[pivot][i])) pivot = j;
    if (pivot != i) { simd_double2 t = a.columns[i]; a.columns[i] = a.columns[pivot], a.columns[pivot] = t; t = out->columns[i], out->columns[i] = out->columns[pivot], out->columns[pivot] = t; determinant = -determinant; }
    double by = a.columns[i][i]; determinant *= by; a.columns[i] /= by, out->columns[i] /= by;
    for (int j = 0; j < 2; j++) if (j != i) { double times = a.columns[j][i]; a.columns[j] -= times * a.columns[i], out->columns[j] -= times * out->columns[i]; }
  }
  return determinant != determinant ? 0 : determinant;
}
TAPSIM_SIMD simd_double2x2 simd_inverse(simd_double2x2 m) { simd_double2x2 r; tapsim_solve(m, &r); return r; }
TAPSIM_SIMD double simd_determinant(simd_double2x2 m) { simd_double2x2 r; return tapsim_solve(m, &r); }
static const simd_double2x2 matrix_identity_double2x2 TAPSIM_SIMD_VALUE = {{{1, 0}, {0, 1}}};
TAPSIM_SIMD simd_double3x3 simd_diagonal_matrix(simd_double3 d) { simd_double3x3 m; for (int i = 0; i < 3; i++) m.columns[i] = (simd_double3)0, m.columns[i][i] = d[i]; return m; }
// Gauss and Jordan, as in Swift
static inline __attribute__((overloadable, unused)) double tapsim_solve(simd_double3x3 a, simd_double3x3 *out) {
  *out = simd_diagonal_matrix((simd_double3)1); double determinant = 1;
  for (int i = 0; i < 3; i++) {
    int pivot = i;
    for (int j = i; j < 3; j++) if (fabs(a.columns[j][i]) > fabs(a.columns[pivot][i])) pivot = j;
    if (pivot != i) { simd_double3 t = a.columns[i]; a.columns[i] = a.columns[pivot], a.columns[pivot] = t; t = out->columns[i], out->columns[i] = out->columns[pivot], out->columns[pivot] = t; determinant = -determinant; }
    double by = a.columns[i][i]; determinant *= by; a.columns[i] /= by, out->columns[i] /= by;
    for (int j = 0; j < 3; j++) if (j != i) { double times = a.columns[j][i]; a.columns[j] -= times * a.columns[i], out->columns[j] -= times * out->columns[i]; }
  }
  return determinant != determinant ? 0 : determinant;
}
TAPSIM_SIMD simd_double3x3 simd_inverse(simd_double3x3 m) { simd_double3x3 r; tapsim_solve(m, &r); return r; }
TAPSIM_SIMD double simd_determinant(simd_double3x3 m) { simd_double3x3 r; return tapsim_solve(m, &r); }
static const simd_double3x3 matrix_identity_double3x3 TAPSIM_SIMD_VALUE = {{{1, 0, 0}, {0, 1, 0}, {0, 0, 1}}};
TAPSIM_SIMD simd_double4x4 simd_diagonal_matrix(simd_double4 d) { simd_double4x4 m; for (int i = 0; i < 4; i++) m.columns[i] = (simd_double4)0, m.columns[i][i] = d[i]; return m; }
// Gauss and Jordan, as in Swift
static inline __attribute__((overloadable, unused)) double tapsim_solve(simd_double4x4 a, simd_double4x4 *out) {
  *out = simd_diagonal_matrix((simd_double4)1); double determinant = 1;
  for (int i = 0; i < 4; i++) {
    int pivot = i;
    for (int j = i; j < 4; j++) if (fabs(a.columns[j][i]) > fabs(a.columns[pivot][i])) pivot = j;
    if (pivot != i) { simd_double4 t = a.columns[i]; a.columns[i] = a.columns[pivot], a.columns[pivot] = t; t = out->columns[i], out->columns[i] = out->columns[pivot], out->columns[pivot] = t; determinant = -determinant; }
    double by = a.columns[i][i]; determinant *= by; a.columns[i] /= by, out->columns[i] /= by;
    for (int j = 0; j < 4; j++) if (j != i) { double times = a.columns[j][i]; a.columns[j] -= times * a.columns[i], out->columns[j] -= times * out->columns[i]; }
  }
  return determinant != determinant ? 0 : determinant;
}
TAPSIM_SIMD simd_double4x4 simd_inverse(simd_double4x4 m) { simd_double4x4 r; tapsim_solve(m, &r); return r; }
TAPSIM_SIMD double simd_determinant(simd_double4x4 m) { simd_double4x4 r; return tapsim_solve(m, &r); }
static const simd_double4x4 matrix_identity_double4x4 TAPSIM_SIMD_VALUE = {{{1, 0, 0, 0}, {0, 1, 0, 0}, {0, 0, 1, 0}, {0, 0, 0, 1}}};

TAPSIM_SIMD simd_quatd simd_quaternion(simd_double4 v) { simd_quatd q = {v}; return q; }
TAPSIM_SIMD simd_quatd simd_quaternion(double ix, double iy, double iz, double r) { return simd_quaternion(simd_make_double4(ix, iy, iz, r)); }
TAPSIM_SIMD simd_quatd simd_quaternion(double angle, simd_double3 axis) { return simd_quaternion(simd_make_double4(sin(angle / 2) * axis, cos(angle / 2))); }
TAPSIM_SIMD simd_quatd simd_quaternion(simd_double3 from, simd_double3 to) {
  simd_double3 half = from + to;
  if (simd_length_squared(half) < 1e-12) return simd_quaternion(simd_make_double4(simd_normalize(simd_cross(from, fabs(from.x) < 0.9 ? simd_make_double3(1, 0, 0) : simd_make_double3(0, 1, 0))), 0));
  half = simd_normalize(half); return simd_quaternion(simd_make_double4(simd_cross(from, half), simd_dot(from, half)));
}
TAPSIM_SIMD simd_quatd simd_quaternion(simd_double3x3 m) {
  simd_double3 a = m.columns[0], b = m.columns[1], c = m.columns[2]; double trace = a.x + b.y + c.z, s;
  if (trace >= 0) { s = 2 * sqrt(1 + trace); return simd_quaternion((b.z - c.y) / s, (c.x - a.z) / s, (a.y - b.x) / s, s / 4); }
  if (a.x >= b.y && a.x >= c.z) { s = 2 * sqrt(1 + a.x - b.y - c.z); return simd_quaternion(s / 4, (b.x + a.y) / s, (c.x + a.z) / s, (b.z - c.y) / s); }
  if (b.y >= c.z) { s = 2 * sqrt(1 - a.x + b.y - c.z); return simd_quaternion((b.x + a.y) / s, s / 4, (c.y + b.z) / s, (c.x - a.z) / s); }
  s = 2 * sqrt(1 - a.x - b.y + c.z); return simd_quaternion((c.x + a.z) / s, (c.y + b.z) / s, s / 4, (a.y - b.x) / s);
}
TAPSIM_SIMD simd_quatd simd_quaternion(simd_double4x4 m) { simd_double3x3 r = {{m.columns[0].xyz, m.columns[1].xyz, m.columns[2].xyz}}; return simd_quaternion(r); }
TAPSIM_SIMD double simd_real(simd_quatd q) { return q.vector.w; }
TAPSIM_SIMD simd_double3 simd_imag(simd_quatd q) { return q.vector.xyz; }
TAPSIM_SIMD double simd_length(simd_quatd q) { return simd_length(q.vector); }
TAPSIM_SIMD double simd_angle(simd_quatd q) { return 2 * atan2(simd_length(q.vector.xyz), q.vector.w); }
TAPSIM_SIMD simd_double3 simd_axis(simd_quatd q) { return simd_normalize(q.vector.xyz); }
TAPSIM_SIMD simd_quatd simd_conjugate(simd_quatd q) { q.vector.xyz = -q.vector.xyz; return q; }
TAPSIM_SIMD simd_quatd simd_inverse(simd_quatd q) { simd_quatd r = simd_conjugate(q); r.vector /= simd_length_squared(q.vector); return r; }
TAPSIM_SIMD simd_quatd simd_normalize(simd_quatd q) { q.vector = simd_normalize(q.vector); return q; }
TAPSIM_SIMD double simd_dot(simd_quatd a, simd_quatd b) { return simd_dot(a.vector, b.vector); }
TAPSIM_SIMD simd_quatd simd_mul(simd_quatd a, simd_quatd b) { return simd_quaternion(simd_make_double4(a.vector.w * b.vector.xyz + b.vector.w * a.vector.xyz + simd_cross(a.vector.xyz, b.vector.xyz), a.vector.w * b.vector.w - simd_dot(a.vector.xyz, b.vector.xyz))); }
TAPSIM_SIMD simd_double3 simd_act(simd_quatd q, simd_double3 v) { simd_double3 t = 2 * simd_cross(q.vector.xyz, v); return v + q.vector.w * t + simd_cross(q.vector.xyz, t); }
TAPSIM_SIMD simd_double3x3 simd_matrix3x3(simd_quatd q) { return simd_matrix(simd_act(q, simd_make_double3(1, 0, 0)), simd_act(q, simd_make_double3(0, 1, 0)), simd_act(q, simd_make_double3(0, 0, 1))); }
TAPSIM_SIMD simd_double4x4 simd_matrix4x4(simd_quatd q) { simd_double3x3 m = simd_matrix3x3(q); return simd_matrix(simd_make_double4(m.columns[0]), simd_make_double4(m.columns[1]), simd_make_double4(m.columns[2]), simd_make_double4(0, 0, 0, 1)); }
TAPSIM_SIMD simd_quatd simd_slerp(simd_quatd a, simd_quatd b, double t) {
  if (simd_dot(a, b) < 0) b.vector = -b.vector;
  double angle = 2 * atan2(simd_length(a.vector - b.vector), simd_length(a.vector + b.vector)), whole = sin(angle);
  if (fabs(whole) < 1e-6) return simd_quaternion(simd_normalize(simd_mix(a.vector, b.vector, t)));
  return simd_quaternion(a.vector * (sin((1 - t) * angle) / whole) + b.vector * (sin(t * angle) / whole));
}

// Whole vectors compared, and the older names for matrices.
TAPSIM_SIMD bool simd_equal(simd_float2 a, simd_float2 b) { for (int i = 0; i < 2; i++) if (a[i] != b[i]) return false; return true; }
TAPSIM_SIMD bool simd_equal(simd_float3 a, simd_float3 b) { for (int i = 0; i < 3; i++) if (a[i] != b[i]) return false; return true; }
TAPSIM_SIMD bool simd_equal(simd_float4 a, simd_float4 b) { for (int i = 0; i < 4; i++) if (a[i] != b[i]) return false; return true; }
TAPSIM_SIMD bool simd_equal(simd_float8 a, simd_float8 b) { for (int i = 0; i < 8; i++) if (a[i] != b[i]) return false; return true; }
TAPSIM_SIMD bool simd_equal(simd_float16 a, simd_float16 b) { for (int i = 0; i < 16; i++) if (a[i] != b[i]) return false; return true; }
TAPSIM_SIMD bool simd_equal(simd_double2 a, simd_double2 b) { for (int i = 0; i < 2; i++) if (a[i] != b[i]) return false; return true; }
TAPSIM_SIMD bool simd_equal(simd_double3 a, simd_double3 b) { for (int i = 0; i < 3; i++) if (a[i] != b[i]) return false; return true; }
TAPSIM_SIMD bool simd_equal(simd_double4 a, simd_double4 b) { for (int i = 0; i < 4; i++) if (a[i] != b[i]) return false; return true; }
TAPSIM_SIMD bool simd_equal(simd_double8 a, simd_double8 b) { for (int i = 0; i < 8; i++) if (a[i] != b[i]) return false; return true; }
TAPSIM_SIMD bool simd_equal(simd_int2 a, simd_int2 b) { for (int i = 0; i < 2; i++) if (a[i] != b[i]) return false; return true; }
TAPSIM_SIMD bool simd_equal(simd_int3 a, simd_int3 b) { for (int i = 0; i < 3; i++) if (a[i] != b[i]) return false; return true; }
TAPSIM_SIMD bool simd_equal(simd_int4 a, simd_int4 b) { for (int i = 0; i < 4; i++) if (a[i] != b[i]) return false; return true; }
TAPSIM_SIMD bool simd_equal(simd_int8 a, simd_int8 b) { for (int i = 0; i < 8; i++) if (a[i] != b[i]) return false; return true; }
TAPSIM_SIMD bool simd_equal(simd_int16 a, simd_int16 b) { for (int i = 0; i < 16; i++) if (a[i] != b[i]) return false; return true; }
TAPSIM_SIMD bool simd_equal(simd_uint2 a, simd_uint2 b) { for (int i = 0; i < 2; i++) if (a[i] != b[i]) return false; return true; }
TAPSIM_SIMD bool simd_equal(simd_uint3 a, simd_uint3 b) { for (int i = 0; i < 3; i++) if (a[i] != b[i]) return false; return true; }
TAPSIM_SIMD bool simd_equal(simd_uint4 a, simd_uint4 b) { for (int i = 0; i < 4; i++) if (a[i] != b[i]) return false; return true; }
TAPSIM_SIMD bool simd_equal(simd_uint8 a, simd_uint8 b) { for (int i = 0; i < 8; i++) if (a[i] != b[i]) return false; return true; }
TAPSIM_SIMD bool simd_equal(simd_uint16 a, simd_uint16 b) { for (int i = 0; i < 16; i++) if (a[i] != b[i]) return false; return true; }
TAPSIM_SIMD bool simd_equal(simd_short2 a, simd_short2 b) { for (int i = 0; i < 2; i++) if (a[i] != b[i]) return false; return true; }
TAPSIM_SIMD bool simd_equal(simd_short3 a, simd_short3 b) { for (int i = 0; i < 3; i++) if (a[i] != b[i]) return false; return true; }
TAPSIM_SIMD bool simd_equal(simd_short4 a, simd_short4 b) { for (int i = 0; i < 4; i++) if (a[i] != b[i]) return false; return true; }
TAPSIM_SIMD bool simd_equal(simd_short8 a, simd_short8 b) { for (int i = 0; i < 8; i++) if (a[i] != b[i]) return false; return true; }
TAPSIM_SIMD bool simd_equal(simd_short16 a, simd_short16 b) { for (int i = 0; i < 16; i++) if (a[i] != b[i]) return false; return true; }
TAPSIM_SIMD bool simd_equal(simd_ushort2 a, simd_ushort2 b) { for (int i = 0; i < 2; i++) if (a[i] != b[i]) return false; return true; }
TAPSIM_SIMD bool simd_equal(simd_ushort3 a, simd_ushort3 b) { for (int i = 0; i < 3; i++) if (a[i] != b[i]) return false; return true; }
TAPSIM_SIMD bool simd_equal(simd_ushort4 a, simd_ushort4 b) { for (int i = 0; i < 4; i++) if (a[i] != b[i]) return false; return true; }
TAPSIM_SIMD bool simd_equal(simd_ushort8 a, simd_ushort8 b) { for (int i = 0; i < 8; i++) if (a[i] != b[i]) return false; return true; }
TAPSIM_SIMD bool simd_equal(simd_ushort16 a, simd_ushort16 b) { for (int i = 0; i < 16; i++) if (a[i] != b[i]) return false; return true; }
TAPSIM_SIMD bool simd_equal(simd_char2 a, simd_char2 b) { for (int i = 0; i < 2; i++) if (a[i] != b[i]) return false; return true; }
TAPSIM_SIMD bool simd_equal(simd_char3 a, simd_char3 b) { for (int i = 0; i < 3; i++) if (a[i] != b[i]) return false; return true; }
TAPSIM_SIMD bool simd_equal(simd_char4 a, simd_char4 b) { for (int i = 0; i < 4; i++) if (a[i] != b[i]) return false; return true; }
TAPSIM_SIMD bool simd_equal(simd_char8 a, simd_char8 b) { for (int i = 0; i < 8; i++) if (a[i] != b[i]) return false; return true; }
TAPSIM_SIMD bool simd_equal(simd_char16 a, simd_char16 b) { for (int i = 0; i < 16; i++) if (a[i] != b[i]) return false; return true; }
TAPSIM_SIMD bool simd_equal(simd_uchar2 a, simd_uchar2 b) { for (int i = 0; i < 2; i++) if (a[i] != b[i]) return false; return true; }
TAPSIM_SIMD bool simd_equal(simd_uchar3 a, simd_uchar3 b) { for (int i = 0; i < 3; i++) if (a[i] != b[i]) return false; return true; }
TAPSIM_SIMD bool simd_equal(simd_uchar4 a, simd_uchar4 b) { for (int i = 0; i < 4; i++) if (a[i] != b[i]) return false; return true; }
TAPSIM_SIMD bool simd_equal(simd_uchar8 a, simd_uchar8 b) { for (int i = 0; i < 8; i++) if (a[i] != b[i]) return false; return true; }
TAPSIM_SIMD bool simd_equal(simd_uchar16 a, simd_uchar16 b) { for (int i = 0; i < 16; i++) if (a[i] != b[i]) return false; return true; }
TAPSIM_SIMD bool simd_equal(simd_long2 a, simd_long2 b) { for (int i = 0; i < 2; i++) if (a[i] != b[i]) return false; return true; }
TAPSIM_SIMD bool simd_equal(simd_long3 a, simd_long3 b) { for (int i = 0; i < 3; i++) if (a[i] != b[i]) return false; return true; }
TAPSIM_SIMD bool simd_equal(simd_long4 a, simd_long4 b) { for (int i = 0; i < 4; i++) if (a[i] != b[i]) return false; return true; }
TAPSIM_SIMD bool simd_equal(simd_long8 a, simd_long8 b) { for (int i = 0; i < 8; i++) if (a[i] != b[i]) return false; return true; }
TAPSIM_SIMD bool simd_equal(simd_ulong2 a, simd_ulong2 b) { for (int i = 0; i < 2; i++) if (a[i] != b[i]) return false; return true; }
TAPSIM_SIMD bool simd_equal(simd_ulong3 a, simd_ulong3 b) { for (int i = 0; i < 3; i++) if (a[i] != b[i]) return false; return true; }
TAPSIM_SIMD bool simd_equal(simd_ulong4 a, simd_ulong4 b) { for (int i = 0; i < 4; i++) if (a[i] != b[i]) return false; return true; }
TAPSIM_SIMD bool simd_equal(simd_ulong8 a, simd_ulong8 b) { for (int i = 0; i < 8; i++) if (a[i] != b[i]) return false; return true; }
TAPSIM_SIMD bool simd_equal(simd_quatf a, simd_quatf b) { return simd_equal(a.vector, b.vector); }
TAPSIM_SIMD bool simd_equal(simd_quatd a, simd_quatd b) { return simd_equal(a.vector, b.vector); }
TAPSIM_SIMD simd_float2x2 matrix_scale(float k, simd_float2x2 m) { return simd_mul(k, m); }
TAPSIM_SIMD simd_float2x2 matrix_add(simd_float2x2 a, simd_float2x2 b) { return simd_add(a, b); }
TAPSIM_SIMD simd_float2x2 matrix_subtract(simd_float2x2 a, simd_float2x2 b) { return simd_sub(a, b); }
TAPSIM_SIMD simd_float2x2 matrix_linear_combination(float j, simd_float2x2 a, float k, simd_float2x2 b) { return simd_add(simd_mul(j, a), simd_mul(k, b)); }
TAPSIM_SIMD simd_float2x2 simd_linear_combination(float j, simd_float2x2 a, float k, simd_float2x2 b) { return simd_add(simd_mul(j, a), simd_mul(k, b)); }
TAPSIM_SIMD bool matrix_equal(simd_float2x2 a, simd_float2x2 b) { return simd_equal(a, b); }
TAPSIM_SIMD simd_float2x2 matrix_transpose(simd_float2x2 m) { return simd_transpose(m); }
TAPSIM_SIMD simd_float2 matrix_multiply(simd_float2x2 m, simd_float2 v) { return simd_mul(m, v); }
TAPSIM_SIMD simd_float2 matrix_multiply(simd_float2 v, simd_float2x2 m) { return simd_mul(v, m); }
TAPSIM_SIMD simd_float2x2 matrix_multiply(simd_float2x2 a, simd_float2x2 b) { return simd_mul(a, b); }
TAPSIM_SIMD simd_float3x2 matrix_multiply(simd_float2x2 a, simd_float3x2 b) { return simd_mul(a, b); }
TAPSIM_SIMD simd_float4x2 matrix_multiply(simd_float2x2 a, simd_float4x2 b) { return simd_mul(a, b); }
TAPSIM_SIMD simd_float2x2 matrix_from_columns(simd_float2 c0, simd_float2 c1) { return simd_matrix(c0, c1); }
TAPSIM_SIMD simd_float2x2 simd_matrix_from_rows(simd_float2 r0, simd_float2 r1) { simd_float2x2 m = {{r0, r1}}; return simd_transpose(m); }
TAPSIM_SIMD simd_float2x2 matrix_from_rows(simd_float2 r0, simd_float2 r1) { simd_float2x2 m = {{r0, r1}}; return simd_transpose(m); }
TAPSIM_SIMD simd_float2x3 matrix_scale(float k, simd_float2x3 m) { return simd_mul(k, m); }
TAPSIM_SIMD simd_float2x3 matrix_add(simd_float2x3 a, simd_float2x3 b) { return simd_add(a, b); }
TAPSIM_SIMD simd_float2x3 matrix_subtract(simd_float2x3 a, simd_float2x3 b) { return simd_sub(a, b); }
TAPSIM_SIMD simd_float2x3 matrix_linear_combination(float j, simd_float2x3 a, float k, simd_float2x3 b) { return simd_add(simd_mul(j, a), simd_mul(k, b)); }
TAPSIM_SIMD simd_float2x3 simd_linear_combination(float j, simd_float2x3 a, float k, simd_float2x3 b) { return simd_add(simd_mul(j, a), simd_mul(k, b)); }
TAPSIM_SIMD bool matrix_equal(simd_float2x3 a, simd_float2x3 b) { return simd_equal(a, b); }
TAPSIM_SIMD simd_float3x2 matrix_transpose(simd_float2x3 m) { return simd_transpose(m); }
TAPSIM_SIMD simd_float3 matrix_multiply(simd_float2x3 m, simd_float2 v) { return simd_mul(m, v); }
TAPSIM_SIMD simd_float2 matrix_multiply(simd_float3 v, simd_float2x3 m) { return simd_mul(v, m); }
TAPSIM_SIMD simd_float2x3 matrix_multiply(simd_float2x3 a, simd_float2x2 b) { return simd_mul(a, b); }
TAPSIM_SIMD simd_float3x3 matrix_multiply(simd_float2x3 a, simd_float3x2 b) { return simd_mul(a, b); }
TAPSIM_SIMD simd_float4x3 matrix_multiply(simd_float2x3 a, simd_float4x2 b) { return simd_mul(a, b); }
TAPSIM_SIMD simd_float2x3 matrix_from_columns(simd_float3 c0, simd_float3 c1) { return simd_matrix(c0, c1); }
TAPSIM_SIMD simd_float2x3 simd_matrix_from_rows(simd_float2 r0, simd_float2 r1, simd_float2 r2) { simd_float3x2 m = {{r0, r1, r2}}; return simd_transpose(m); }
TAPSIM_SIMD simd_float2x3 matrix_from_rows(simd_float2 r0, simd_float2 r1, simd_float2 r2) { simd_float3x2 m = {{r0, r1, r2}}; return simd_transpose(m); }
TAPSIM_SIMD simd_float2x4 matrix_scale(float k, simd_float2x4 m) { return simd_mul(k, m); }
TAPSIM_SIMD simd_float2x4 matrix_add(simd_float2x4 a, simd_float2x4 b) { return simd_add(a, b); }
TAPSIM_SIMD simd_float2x4 matrix_subtract(simd_float2x4 a, simd_float2x4 b) { return simd_sub(a, b); }
TAPSIM_SIMD simd_float2x4 matrix_linear_combination(float j, simd_float2x4 a, float k, simd_float2x4 b) { return simd_add(simd_mul(j, a), simd_mul(k, b)); }
TAPSIM_SIMD simd_float2x4 simd_linear_combination(float j, simd_float2x4 a, float k, simd_float2x4 b) { return simd_add(simd_mul(j, a), simd_mul(k, b)); }
TAPSIM_SIMD bool matrix_equal(simd_float2x4 a, simd_float2x4 b) { return simd_equal(a, b); }
TAPSIM_SIMD simd_float4x2 matrix_transpose(simd_float2x4 m) { return simd_transpose(m); }
TAPSIM_SIMD simd_float4 matrix_multiply(simd_float2x4 m, simd_float2 v) { return simd_mul(m, v); }
TAPSIM_SIMD simd_float2 matrix_multiply(simd_float4 v, simd_float2x4 m) { return simd_mul(v, m); }
TAPSIM_SIMD simd_float2x4 matrix_multiply(simd_float2x4 a, simd_float2x2 b) { return simd_mul(a, b); }
TAPSIM_SIMD simd_float3x4 matrix_multiply(simd_float2x4 a, simd_float3x2 b) { return simd_mul(a, b); }
TAPSIM_SIMD simd_float4x4 matrix_multiply(simd_float2x4 a, simd_float4x2 b) { return simd_mul(a, b); }
TAPSIM_SIMD simd_float2x4 matrix_from_columns(simd_float4 c0, simd_float4 c1) { return simd_matrix(c0, c1); }
TAPSIM_SIMD simd_float2x4 simd_matrix_from_rows(simd_float2 r0, simd_float2 r1, simd_float2 r2, simd_float2 r3) { simd_float4x2 m = {{r0, r1, r2, r3}}; return simd_transpose(m); }
TAPSIM_SIMD simd_float2x4 matrix_from_rows(simd_float2 r0, simd_float2 r1, simd_float2 r2, simd_float2 r3) { simd_float4x2 m = {{r0, r1, r2, r3}}; return simd_transpose(m); }
TAPSIM_SIMD simd_float2x2 matrix_from_diagonal(simd_float2 d) { return simd_diagonal_matrix(d); }
TAPSIM_SIMD simd_float2x2 matrix_invert(simd_float2x2 m) { return simd_inverse(m); }
TAPSIM_SIMD float matrix_determinant(simd_float2x2 m) { return simd_determinant(m); }
TAPSIM_SIMD simd_float3x2 matrix_scale(float k, simd_float3x2 m) { return simd_mul(k, m); }
TAPSIM_SIMD simd_float3x2 matrix_add(simd_float3x2 a, simd_float3x2 b) { return simd_add(a, b); }
TAPSIM_SIMD simd_float3x2 matrix_subtract(simd_float3x2 a, simd_float3x2 b) { return simd_sub(a, b); }
TAPSIM_SIMD simd_float3x2 matrix_linear_combination(float j, simd_float3x2 a, float k, simd_float3x2 b) { return simd_add(simd_mul(j, a), simd_mul(k, b)); }
TAPSIM_SIMD simd_float3x2 simd_linear_combination(float j, simd_float3x2 a, float k, simd_float3x2 b) { return simd_add(simd_mul(j, a), simd_mul(k, b)); }
TAPSIM_SIMD bool matrix_equal(simd_float3x2 a, simd_float3x2 b) { return simd_equal(a, b); }
TAPSIM_SIMD simd_float2x3 matrix_transpose(simd_float3x2 m) { return simd_transpose(m); }
TAPSIM_SIMD simd_float2 matrix_multiply(simd_float3x2 m, simd_float3 v) { return simd_mul(m, v); }
TAPSIM_SIMD simd_float3 matrix_multiply(simd_float2 v, simd_float3x2 m) { return simd_mul(v, m); }
TAPSIM_SIMD simd_float2x2 matrix_multiply(simd_float3x2 a, simd_float2x3 b) { return simd_mul(a, b); }
TAPSIM_SIMD simd_float3x2 matrix_multiply(simd_float3x2 a, simd_float3x3 b) { return simd_mul(a, b); }
TAPSIM_SIMD simd_float4x2 matrix_multiply(simd_float3x2 a, simd_float4x3 b) { return simd_mul(a, b); }
TAPSIM_SIMD simd_float3x2 matrix_from_columns(simd_float2 c0, simd_float2 c1, simd_float2 c2) { return simd_matrix(c0, c1, c2); }
TAPSIM_SIMD simd_float3x2 simd_matrix_from_rows(simd_float3 r0, simd_float3 r1) { simd_float2x3 m = {{r0, r1}}; return simd_transpose(m); }
TAPSIM_SIMD simd_float3x2 matrix_from_rows(simd_float3 r0, simd_float3 r1) { simd_float2x3 m = {{r0, r1}}; return simd_transpose(m); }
TAPSIM_SIMD simd_float3x3 matrix_scale(float k, simd_float3x3 m) { return simd_mul(k, m); }
TAPSIM_SIMD simd_float3x3 matrix_add(simd_float3x3 a, simd_float3x3 b) { return simd_add(a, b); }
TAPSIM_SIMD simd_float3x3 matrix_subtract(simd_float3x3 a, simd_float3x3 b) { return simd_sub(a, b); }
TAPSIM_SIMD simd_float3x3 matrix_linear_combination(float j, simd_float3x3 a, float k, simd_float3x3 b) { return simd_add(simd_mul(j, a), simd_mul(k, b)); }
TAPSIM_SIMD simd_float3x3 simd_linear_combination(float j, simd_float3x3 a, float k, simd_float3x3 b) { return simd_add(simd_mul(j, a), simd_mul(k, b)); }
TAPSIM_SIMD bool matrix_equal(simd_float3x3 a, simd_float3x3 b) { return simd_equal(a, b); }
TAPSIM_SIMD simd_float3x3 matrix_transpose(simd_float3x3 m) { return simd_transpose(m); }
TAPSIM_SIMD simd_float3 matrix_multiply(simd_float3x3 m, simd_float3 v) { return simd_mul(m, v); }
TAPSIM_SIMD simd_float3 matrix_multiply(simd_float3 v, simd_float3x3 m) { return simd_mul(v, m); }
TAPSIM_SIMD simd_float2x3 matrix_multiply(simd_float3x3 a, simd_float2x3 b) { return simd_mul(a, b); }
TAPSIM_SIMD simd_float3x3 matrix_multiply(simd_float3x3 a, simd_float3x3 b) { return simd_mul(a, b); }
TAPSIM_SIMD simd_float4x3 matrix_multiply(simd_float3x3 a, simd_float4x3 b) { return simd_mul(a, b); }
TAPSIM_SIMD simd_float3x3 matrix_from_columns(simd_float3 c0, simd_float3 c1, simd_float3 c2) { return simd_matrix(c0, c1, c2); }
TAPSIM_SIMD simd_float3x3 simd_matrix_from_rows(simd_float3 r0, simd_float3 r1, simd_float3 r2) { simd_float3x3 m = {{r0, r1, r2}}; return simd_transpose(m); }
TAPSIM_SIMD simd_float3x3 matrix_from_rows(simd_float3 r0, simd_float3 r1, simd_float3 r2) { simd_float3x3 m = {{r0, r1, r2}}; return simd_transpose(m); }
TAPSIM_SIMD simd_float3x4 matrix_scale(float k, simd_float3x4 m) { return simd_mul(k, m); }
TAPSIM_SIMD simd_float3x4 matrix_add(simd_float3x4 a, simd_float3x4 b) { return simd_add(a, b); }
TAPSIM_SIMD simd_float3x4 matrix_subtract(simd_float3x4 a, simd_float3x4 b) { return simd_sub(a, b); }
TAPSIM_SIMD simd_float3x4 matrix_linear_combination(float j, simd_float3x4 a, float k, simd_float3x4 b) { return simd_add(simd_mul(j, a), simd_mul(k, b)); }
TAPSIM_SIMD simd_float3x4 simd_linear_combination(float j, simd_float3x4 a, float k, simd_float3x4 b) { return simd_add(simd_mul(j, a), simd_mul(k, b)); }
TAPSIM_SIMD bool matrix_equal(simd_float3x4 a, simd_float3x4 b) { return simd_equal(a, b); }
TAPSIM_SIMD simd_float4x3 matrix_transpose(simd_float3x4 m) { return simd_transpose(m); }
TAPSIM_SIMD simd_float4 matrix_multiply(simd_float3x4 m, simd_float3 v) { return simd_mul(m, v); }
TAPSIM_SIMD simd_float3 matrix_multiply(simd_float4 v, simd_float3x4 m) { return simd_mul(v, m); }
TAPSIM_SIMD simd_float2x4 matrix_multiply(simd_float3x4 a, simd_float2x3 b) { return simd_mul(a, b); }
TAPSIM_SIMD simd_float3x4 matrix_multiply(simd_float3x4 a, simd_float3x3 b) { return simd_mul(a, b); }
TAPSIM_SIMD simd_float4x4 matrix_multiply(simd_float3x4 a, simd_float4x3 b) { return simd_mul(a, b); }
TAPSIM_SIMD simd_float3x4 matrix_from_columns(simd_float4 c0, simd_float4 c1, simd_float4 c2) { return simd_matrix(c0, c1, c2); }
TAPSIM_SIMD simd_float3x4 simd_matrix_from_rows(simd_float3 r0, simd_float3 r1, simd_float3 r2, simd_float3 r3) { simd_float4x3 m = {{r0, r1, r2, r3}}; return simd_transpose(m); }
TAPSIM_SIMD simd_float3x4 matrix_from_rows(simd_float3 r0, simd_float3 r1, simd_float3 r2, simd_float3 r3) { simd_float4x3 m = {{r0, r1, r2, r3}}; return simd_transpose(m); }
TAPSIM_SIMD simd_float3x3 matrix_from_diagonal(simd_float3 d) { return simd_diagonal_matrix(d); }
TAPSIM_SIMD simd_float3x3 matrix_invert(simd_float3x3 m) { return simd_inverse(m); }
TAPSIM_SIMD float matrix_determinant(simd_float3x3 m) { return simd_determinant(m); }
TAPSIM_SIMD simd_float4x2 matrix_scale(float k, simd_float4x2 m) { return simd_mul(k, m); }
TAPSIM_SIMD simd_float4x2 matrix_add(simd_float4x2 a, simd_float4x2 b) { return simd_add(a, b); }
TAPSIM_SIMD simd_float4x2 matrix_subtract(simd_float4x2 a, simd_float4x2 b) { return simd_sub(a, b); }
TAPSIM_SIMD simd_float4x2 matrix_linear_combination(float j, simd_float4x2 a, float k, simd_float4x2 b) { return simd_add(simd_mul(j, a), simd_mul(k, b)); }
TAPSIM_SIMD simd_float4x2 simd_linear_combination(float j, simd_float4x2 a, float k, simd_float4x2 b) { return simd_add(simd_mul(j, a), simd_mul(k, b)); }
TAPSIM_SIMD bool matrix_equal(simd_float4x2 a, simd_float4x2 b) { return simd_equal(a, b); }
TAPSIM_SIMD simd_float2x4 matrix_transpose(simd_float4x2 m) { return simd_transpose(m); }
TAPSIM_SIMD simd_float2 matrix_multiply(simd_float4x2 m, simd_float4 v) { return simd_mul(m, v); }
TAPSIM_SIMD simd_float4 matrix_multiply(simd_float2 v, simd_float4x2 m) { return simd_mul(v, m); }
TAPSIM_SIMD simd_float2x2 matrix_multiply(simd_float4x2 a, simd_float2x4 b) { return simd_mul(a, b); }
TAPSIM_SIMD simd_float3x2 matrix_multiply(simd_float4x2 a, simd_float3x4 b) { return simd_mul(a, b); }
TAPSIM_SIMD simd_float4x2 matrix_multiply(simd_float4x2 a, simd_float4x4 b) { return simd_mul(a, b); }
TAPSIM_SIMD simd_float4x2 matrix_from_columns(simd_float2 c0, simd_float2 c1, simd_float2 c2, simd_float2 c3) { return simd_matrix(c0, c1, c2, c3); }
TAPSIM_SIMD simd_float4x2 simd_matrix_from_rows(simd_float4 r0, simd_float4 r1) { simd_float2x4 m = {{r0, r1}}; return simd_transpose(m); }
TAPSIM_SIMD simd_float4x2 matrix_from_rows(simd_float4 r0, simd_float4 r1) { simd_float2x4 m = {{r0, r1}}; return simd_transpose(m); }
TAPSIM_SIMD simd_float4x3 matrix_scale(float k, simd_float4x3 m) { return simd_mul(k, m); }
TAPSIM_SIMD simd_float4x3 matrix_add(simd_float4x3 a, simd_float4x3 b) { return simd_add(a, b); }
TAPSIM_SIMD simd_float4x3 matrix_subtract(simd_float4x3 a, simd_float4x3 b) { return simd_sub(a, b); }
TAPSIM_SIMD simd_float4x3 matrix_linear_combination(float j, simd_float4x3 a, float k, simd_float4x3 b) { return simd_add(simd_mul(j, a), simd_mul(k, b)); }
TAPSIM_SIMD simd_float4x3 simd_linear_combination(float j, simd_float4x3 a, float k, simd_float4x3 b) { return simd_add(simd_mul(j, a), simd_mul(k, b)); }
TAPSIM_SIMD bool matrix_equal(simd_float4x3 a, simd_float4x3 b) { return simd_equal(a, b); }
TAPSIM_SIMD simd_float3x4 matrix_transpose(simd_float4x3 m) { return simd_transpose(m); }
TAPSIM_SIMD simd_float3 matrix_multiply(simd_float4x3 m, simd_float4 v) { return simd_mul(m, v); }
TAPSIM_SIMD simd_float4 matrix_multiply(simd_float3 v, simd_float4x3 m) { return simd_mul(v, m); }
TAPSIM_SIMD simd_float2x3 matrix_multiply(simd_float4x3 a, simd_float2x4 b) { return simd_mul(a, b); }
TAPSIM_SIMD simd_float3x3 matrix_multiply(simd_float4x3 a, simd_float3x4 b) { return simd_mul(a, b); }
TAPSIM_SIMD simd_float4x3 matrix_multiply(simd_float4x3 a, simd_float4x4 b) { return simd_mul(a, b); }
TAPSIM_SIMD simd_float4x3 matrix_from_columns(simd_float3 c0, simd_float3 c1, simd_float3 c2, simd_float3 c3) { return simd_matrix(c0, c1, c2, c3); }
TAPSIM_SIMD simd_float4x3 simd_matrix_from_rows(simd_float4 r0, simd_float4 r1, simd_float4 r2) { simd_float3x4 m = {{r0, r1, r2}}; return simd_transpose(m); }
TAPSIM_SIMD simd_float4x3 matrix_from_rows(simd_float4 r0, simd_float4 r1, simd_float4 r2) { simd_float3x4 m = {{r0, r1, r2}}; return simd_transpose(m); }
TAPSIM_SIMD simd_float4x4 matrix_scale(float k, simd_float4x4 m) { return simd_mul(k, m); }
TAPSIM_SIMD simd_float4x4 matrix_add(simd_float4x4 a, simd_float4x4 b) { return simd_add(a, b); }
TAPSIM_SIMD simd_float4x4 matrix_subtract(simd_float4x4 a, simd_float4x4 b) { return simd_sub(a, b); }
TAPSIM_SIMD simd_float4x4 matrix_linear_combination(float j, simd_float4x4 a, float k, simd_float4x4 b) { return simd_add(simd_mul(j, a), simd_mul(k, b)); }
TAPSIM_SIMD simd_float4x4 simd_linear_combination(float j, simd_float4x4 a, float k, simd_float4x4 b) { return simd_add(simd_mul(j, a), simd_mul(k, b)); }
TAPSIM_SIMD bool matrix_equal(simd_float4x4 a, simd_float4x4 b) { return simd_equal(a, b); }
TAPSIM_SIMD simd_float4x4 matrix_transpose(simd_float4x4 m) { return simd_transpose(m); }
TAPSIM_SIMD simd_float4 matrix_multiply(simd_float4x4 m, simd_float4 v) { return simd_mul(m, v); }
TAPSIM_SIMD simd_float4 matrix_multiply(simd_float4 v, simd_float4x4 m) { return simd_mul(v, m); }
TAPSIM_SIMD simd_float2x4 matrix_multiply(simd_float4x4 a, simd_float2x4 b) { return simd_mul(a, b); }
TAPSIM_SIMD simd_float3x4 matrix_multiply(simd_float4x4 a, simd_float3x4 b) { return simd_mul(a, b); }
TAPSIM_SIMD simd_float4x4 matrix_multiply(simd_float4x4 a, simd_float4x4 b) { return simd_mul(a, b); }
TAPSIM_SIMD simd_float4x4 matrix_from_columns(simd_float4 c0, simd_float4 c1, simd_float4 c2, simd_float4 c3) { return simd_matrix(c0, c1, c2, c3); }
TAPSIM_SIMD simd_float4x4 simd_matrix_from_rows(simd_float4 r0, simd_float4 r1, simd_float4 r2, simd_float4 r3) { simd_float4x4 m = {{r0, r1, r2, r3}}; return simd_transpose(m); }
TAPSIM_SIMD simd_float4x4 matrix_from_rows(simd_float4 r0, simd_float4 r1, simd_float4 r2, simd_float4 r3) { simd_float4x4 m = {{r0, r1, r2, r3}}; return simd_transpose(m); }
TAPSIM_SIMD simd_float4x4 matrix_from_diagonal(simd_float4 d) { return simd_diagonal_matrix(d); }
TAPSIM_SIMD simd_float4x4 matrix_invert(simd_float4x4 m) { return simd_inverse(m); }
TAPSIM_SIMD float matrix_determinant(simd_float4x4 m) { return simd_determinant(m); }
TAPSIM_SIMD simd_double2x2 matrix_scale(double k, simd_double2x2 m) { return simd_mul(k, m); }
TAPSIM_SIMD simd_double2x2 matrix_add(simd_double2x2 a, simd_double2x2 b) { return simd_add(a, b); }
TAPSIM_SIMD simd_double2x2 matrix_subtract(simd_double2x2 a, simd_double2x2 b) { return simd_sub(a, b); }
TAPSIM_SIMD simd_double2x2 matrix_linear_combination(double j, simd_double2x2 a, double k, simd_double2x2 b) { return simd_add(simd_mul(j, a), simd_mul(k, b)); }
TAPSIM_SIMD simd_double2x2 simd_linear_combination(double j, simd_double2x2 a, double k, simd_double2x2 b) { return simd_add(simd_mul(j, a), simd_mul(k, b)); }
TAPSIM_SIMD bool matrix_equal(simd_double2x2 a, simd_double2x2 b) { return simd_equal(a, b); }
TAPSIM_SIMD simd_double2x2 matrix_transpose(simd_double2x2 m) { return simd_transpose(m); }
TAPSIM_SIMD simd_double2 matrix_multiply(simd_double2x2 m, simd_double2 v) { return simd_mul(m, v); }
TAPSIM_SIMD simd_double2 matrix_multiply(simd_double2 v, simd_double2x2 m) { return simd_mul(v, m); }
TAPSIM_SIMD simd_double2x2 matrix_multiply(simd_double2x2 a, simd_double2x2 b) { return simd_mul(a, b); }
TAPSIM_SIMD simd_double3x2 matrix_multiply(simd_double2x2 a, simd_double3x2 b) { return simd_mul(a, b); }
TAPSIM_SIMD simd_double4x2 matrix_multiply(simd_double2x2 a, simd_double4x2 b) { return simd_mul(a, b); }
TAPSIM_SIMD simd_double2x2 matrix_from_columns(simd_double2 c0, simd_double2 c1) { return simd_matrix(c0, c1); }
TAPSIM_SIMD simd_double2x2 simd_matrix_from_rows(simd_double2 r0, simd_double2 r1) { simd_double2x2 m = {{r0, r1}}; return simd_transpose(m); }
TAPSIM_SIMD simd_double2x2 matrix_from_rows(simd_double2 r0, simd_double2 r1) { simd_double2x2 m = {{r0, r1}}; return simd_transpose(m); }
TAPSIM_SIMD simd_double2x3 matrix_scale(double k, simd_double2x3 m) { return simd_mul(k, m); }
TAPSIM_SIMD simd_double2x3 matrix_add(simd_double2x3 a, simd_double2x3 b) { return simd_add(a, b); }
TAPSIM_SIMD simd_double2x3 matrix_subtract(simd_double2x3 a, simd_double2x3 b) { return simd_sub(a, b); }
TAPSIM_SIMD simd_double2x3 matrix_linear_combination(double j, simd_double2x3 a, double k, simd_double2x3 b) { return simd_add(simd_mul(j, a), simd_mul(k, b)); }
TAPSIM_SIMD simd_double2x3 simd_linear_combination(double j, simd_double2x3 a, double k, simd_double2x3 b) { return simd_add(simd_mul(j, a), simd_mul(k, b)); }
TAPSIM_SIMD bool matrix_equal(simd_double2x3 a, simd_double2x3 b) { return simd_equal(a, b); }
TAPSIM_SIMD simd_double3x2 matrix_transpose(simd_double2x3 m) { return simd_transpose(m); }
TAPSIM_SIMD simd_double3 matrix_multiply(simd_double2x3 m, simd_double2 v) { return simd_mul(m, v); }
TAPSIM_SIMD simd_double2 matrix_multiply(simd_double3 v, simd_double2x3 m) { return simd_mul(v, m); }
TAPSIM_SIMD simd_double2x3 matrix_multiply(simd_double2x3 a, simd_double2x2 b) { return simd_mul(a, b); }
TAPSIM_SIMD simd_double3x3 matrix_multiply(simd_double2x3 a, simd_double3x2 b) { return simd_mul(a, b); }
TAPSIM_SIMD simd_double4x3 matrix_multiply(simd_double2x3 a, simd_double4x2 b) { return simd_mul(a, b); }
TAPSIM_SIMD simd_double2x3 matrix_from_columns(simd_double3 c0, simd_double3 c1) { return simd_matrix(c0, c1); }
TAPSIM_SIMD simd_double2x3 simd_matrix_from_rows(simd_double2 r0, simd_double2 r1, simd_double2 r2) { simd_double3x2 m = {{r0, r1, r2}}; return simd_transpose(m); }
TAPSIM_SIMD simd_double2x3 matrix_from_rows(simd_double2 r0, simd_double2 r1, simd_double2 r2) { simd_double3x2 m = {{r0, r1, r2}}; return simd_transpose(m); }
TAPSIM_SIMD simd_double2x4 matrix_scale(double k, simd_double2x4 m) { return simd_mul(k, m); }
TAPSIM_SIMD simd_double2x4 matrix_add(simd_double2x4 a, simd_double2x4 b) { return simd_add(a, b); }
TAPSIM_SIMD simd_double2x4 matrix_subtract(simd_double2x4 a, simd_double2x4 b) { return simd_sub(a, b); }
TAPSIM_SIMD simd_double2x4 matrix_linear_combination(double j, simd_double2x4 a, double k, simd_double2x4 b) { return simd_add(simd_mul(j, a), simd_mul(k, b)); }
TAPSIM_SIMD simd_double2x4 simd_linear_combination(double j, simd_double2x4 a, double k, simd_double2x4 b) { return simd_add(simd_mul(j, a), simd_mul(k, b)); }
TAPSIM_SIMD bool matrix_equal(simd_double2x4 a, simd_double2x4 b) { return simd_equal(a, b); }
TAPSIM_SIMD simd_double4x2 matrix_transpose(simd_double2x4 m) { return simd_transpose(m); }
TAPSIM_SIMD simd_double4 matrix_multiply(simd_double2x4 m, simd_double2 v) { return simd_mul(m, v); }
TAPSIM_SIMD simd_double2 matrix_multiply(simd_double4 v, simd_double2x4 m) { return simd_mul(v, m); }
TAPSIM_SIMD simd_double2x4 matrix_multiply(simd_double2x4 a, simd_double2x2 b) { return simd_mul(a, b); }
TAPSIM_SIMD simd_double3x4 matrix_multiply(simd_double2x4 a, simd_double3x2 b) { return simd_mul(a, b); }
TAPSIM_SIMD simd_double4x4 matrix_multiply(simd_double2x4 a, simd_double4x2 b) { return simd_mul(a, b); }
TAPSIM_SIMD simd_double2x4 matrix_from_columns(simd_double4 c0, simd_double4 c1) { return simd_matrix(c0, c1); }
TAPSIM_SIMD simd_double2x4 simd_matrix_from_rows(simd_double2 r0, simd_double2 r1, simd_double2 r2, simd_double2 r3) { simd_double4x2 m = {{r0, r1, r2, r3}}; return simd_transpose(m); }
TAPSIM_SIMD simd_double2x4 matrix_from_rows(simd_double2 r0, simd_double2 r1, simd_double2 r2, simd_double2 r3) { simd_double4x2 m = {{r0, r1, r2, r3}}; return simd_transpose(m); }
TAPSIM_SIMD simd_double2x2 matrix_from_diagonal(simd_double2 d) { return simd_diagonal_matrix(d); }
TAPSIM_SIMD simd_double2x2 matrix_invert(simd_double2x2 m) { return simd_inverse(m); }
TAPSIM_SIMD double matrix_determinant(simd_double2x2 m) { return simd_determinant(m); }
TAPSIM_SIMD simd_double3x2 matrix_scale(double k, simd_double3x2 m) { return simd_mul(k, m); }
TAPSIM_SIMD simd_double3x2 matrix_add(simd_double3x2 a, simd_double3x2 b) { return simd_add(a, b); }
TAPSIM_SIMD simd_double3x2 matrix_subtract(simd_double3x2 a, simd_double3x2 b) { return simd_sub(a, b); }
TAPSIM_SIMD simd_double3x2 matrix_linear_combination(double j, simd_double3x2 a, double k, simd_double3x2 b) { return simd_add(simd_mul(j, a), simd_mul(k, b)); }
TAPSIM_SIMD simd_double3x2 simd_linear_combination(double j, simd_double3x2 a, double k, simd_double3x2 b) { return simd_add(simd_mul(j, a), simd_mul(k, b)); }
TAPSIM_SIMD bool matrix_equal(simd_double3x2 a, simd_double3x2 b) { return simd_equal(a, b); }
TAPSIM_SIMD simd_double2x3 matrix_transpose(simd_double3x2 m) { return simd_transpose(m); }
TAPSIM_SIMD simd_double2 matrix_multiply(simd_double3x2 m, simd_double3 v) { return simd_mul(m, v); }
TAPSIM_SIMD simd_double3 matrix_multiply(simd_double2 v, simd_double3x2 m) { return simd_mul(v, m); }
TAPSIM_SIMD simd_double2x2 matrix_multiply(simd_double3x2 a, simd_double2x3 b) { return simd_mul(a, b); }
TAPSIM_SIMD simd_double3x2 matrix_multiply(simd_double3x2 a, simd_double3x3 b) { return simd_mul(a, b); }
TAPSIM_SIMD simd_double4x2 matrix_multiply(simd_double3x2 a, simd_double4x3 b) { return simd_mul(a, b); }
TAPSIM_SIMD simd_double3x2 matrix_from_columns(simd_double2 c0, simd_double2 c1, simd_double2 c2) { return simd_matrix(c0, c1, c2); }
TAPSIM_SIMD simd_double3x2 simd_matrix_from_rows(simd_double3 r0, simd_double3 r1) { simd_double2x3 m = {{r0, r1}}; return simd_transpose(m); }
TAPSIM_SIMD simd_double3x2 matrix_from_rows(simd_double3 r0, simd_double3 r1) { simd_double2x3 m = {{r0, r1}}; return simd_transpose(m); }
TAPSIM_SIMD simd_double3x3 matrix_scale(double k, simd_double3x3 m) { return simd_mul(k, m); }
TAPSIM_SIMD simd_double3x3 matrix_add(simd_double3x3 a, simd_double3x3 b) { return simd_add(a, b); }
TAPSIM_SIMD simd_double3x3 matrix_subtract(simd_double3x3 a, simd_double3x3 b) { return simd_sub(a, b); }
TAPSIM_SIMD simd_double3x3 matrix_linear_combination(double j, simd_double3x3 a, double k, simd_double3x3 b) { return simd_add(simd_mul(j, a), simd_mul(k, b)); }
TAPSIM_SIMD simd_double3x3 simd_linear_combination(double j, simd_double3x3 a, double k, simd_double3x3 b) { return simd_add(simd_mul(j, a), simd_mul(k, b)); }
TAPSIM_SIMD bool matrix_equal(simd_double3x3 a, simd_double3x3 b) { return simd_equal(a, b); }
TAPSIM_SIMD simd_double3x3 matrix_transpose(simd_double3x3 m) { return simd_transpose(m); }
TAPSIM_SIMD simd_double3 matrix_multiply(simd_double3x3 m, simd_double3 v) { return simd_mul(m, v); }
TAPSIM_SIMD simd_double3 matrix_multiply(simd_double3 v, simd_double3x3 m) { return simd_mul(v, m); }
TAPSIM_SIMD simd_double2x3 matrix_multiply(simd_double3x3 a, simd_double2x3 b) { return simd_mul(a, b); }
TAPSIM_SIMD simd_double3x3 matrix_multiply(simd_double3x3 a, simd_double3x3 b) { return simd_mul(a, b); }
TAPSIM_SIMD simd_double4x3 matrix_multiply(simd_double3x3 a, simd_double4x3 b) { return simd_mul(a, b); }
TAPSIM_SIMD simd_double3x3 matrix_from_columns(simd_double3 c0, simd_double3 c1, simd_double3 c2) { return simd_matrix(c0, c1, c2); }
TAPSIM_SIMD simd_double3x3 simd_matrix_from_rows(simd_double3 r0, simd_double3 r1, simd_double3 r2) { simd_double3x3 m = {{r0, r1, r2}}; return simd_transpose(m); }
TAPSIM_SIMD simd_double3x3 matrix_from_rows(simd_double3 r0, simd_double3 r1, simd_double3 r2) { simd_double3x3 m = {{r0, r1, r2}}; return simd_transpose(m); }
TAPSIM_SIMD simd_double3x4 matrix_scale(double k, simd_double3x4 m) { return simd_mul(k, m); }
TAPSIM_SIMD simd_double3x4 matrix_add(simd_double3x4 a, simd_double3x4 b) { return simd_add(a, b); }
TAPSIM_SIMD simd_double3x4 matrix_subtract(simd_double3x4 a, simd_double3x4 b) { return simd_sub(a, b); }
TAPSIM_SIMD simd_double3x4 matrix_linear_combination(double j, simd_double3x4 a, double k, simd_double3x4 b) { return simd_add(simd_mul(j, a), simd_mul(k, b)); }
TAPSIM_SIMD simd_double3x4 simd_linear_combination(double j, simd_double3x4 a, double k, simd_double3x4 b) { return simd_add(simd_mul(j, a), simd_mul(k, b)); }
TAPSIM_SIMD bool matrix_equal(simd_double3x4 a, simd_double3x4 b) { return simd_equal(a, b); }
TAPSIM_SIMD simd_double4x3 matrix_transpose(simd_double3x4 m) { return simd_transpose(m); }
TAPSIM_SIMD simd_double4 matrix_multiply(simd_double3x4 m, simd_double3 v) { return simd_mul(m, v); }
TAPSIM_SIMD simd_double3 matrix_multiply(simd_double4 v, simd_double3x4 m) { return simd_mul(v, m); }
TAPSIM_SIMD simd_double2x4 matrix_multiply(simd_double3x4 a, simd_double2x3 b) { return simd_mul(a, b); }
TAPSIM_SIMD simd_double3x4 matrix_multiply(simd_double3x4 a, simd_double3x3 b) { return simd_mul(a, b); }
TAPSIM_SIMD simd_double4x4 matrix_multiply(simd_double3x4 a, simd_double4x3 b) { return simd_mul(a, b); }
TAPSIM_SIMD simd_double3x4 matrix_from_columns(simd_double4 c0, simd_double4 c1, simd_double4 c2) { return simd_matrix(c0, c1, c2); }
TAPSIM_SIMD simd_double3x4 simd_matrix_from_rows(simd_double3 r0, simd_double3 r1, simd_double3 r2, simd_double3 r3) { simd_double4x3 m = {{r0, r1, r2, r3}}; return simd_transpose(m); }
TAPSIM_SIMD simd_double3x4 matrix_from_rows(simd_double3 r0, simd_double3 r1, simd_double3 r2, simd_double3 r3) { simd_double4x3 m = {{r0, r1, r2, r3}}; return simd_transpose(m); }
TAPSIM_SIMD simd_double3x3 matrix_from_diagonal(simd_double3 d) { return simd_diagonal_matrix(d); }
TAPSIM_SIMD simd_double3x3 matrix_invert(simd_double3x3 m) { return simd_inverse(m); }
TAPSIM_SIMD double matrix_determinant(simd_double3x3 m) { return simd_determinant(m); }
TAPSIM_SIMD simd_double4x2 matrix_scale(double k, simd_double4x2 m) { return simd_mul(k, m); }
TAPSIM_SIMD simd_double4x2 matrix_add(simd_double4x2 a, simd_double4x2 b) { return simd_add(a, b); }
TAPSIM_SIMD simd_double4x2 matrix_subtract(simd_double4x2 a, simd_double4x2 b) { return simd_sub(a, b); }
TAPSIM_SIMD simd_double4x2 matrix_linear_combination(double j, simd_double4x2 a, double k, simd_double4x2 b) { return simd_add(simd_mul(j, a), simd_mul(k, b)); }
TAPSIM_SIMD simd_double4x2 simd_linear_combination(double j, simd_double4x2 a, double k, simd_double4x2 b) { return simd_add(simd_mul(j, a), simd_mul(k, b)); }
TAPSIM_SIMD bool matrix_equal(simd_double4x2 a, simd_double4x2 b) { return simd_equal(a, b); }
TAPSIM_SIMD simd_double2x4 matrix_transpose(simd_double4x2 m) { return simd_transpose(m); }
TAPSIM_SIMD simd_double2 matrix_multiply(simd_double4x2 m, simd_double4 v) { return simd_mul(m, v); }
TAPSIM_SIMD simd_double4 matrix_multiply(simd_double2 v, simd_double4x2 m) { return simd_mul(v, m); }
TAPSIM_SIMD simd_double2x2 matrix_multiply(simd_double4x2 a, simd_double2x4 b) { return simd_mul(a, b); }
TAPSIM_SIMD simd_double3x2 matrix_multiply(simd_double4x2 a, simd_double3x4 b) { return simd_mul(a, b); }
TAPSIM_SIMD simd_double4x2 matrix_multiply(simd_double4x2 a, simd_double4x4 b) { return simd_mul(a, b); }
TAPSIM_SIMD simd_double4x2 matrix_from_columns(simd_double2 c0, simd_double2 c1, simd_double2 c2, simd_double2 c3) { return simd_matrix(c0, c1, c2, c3); }
TAPSIM_SIMD simd_double4x2 simd_matrix_from_rows(simd_double4 r0, simd_double4 r1) { simd_double2x4 m = {{r0, r1}}; return simd_transpose(m); }
TAPSIM_SIMD simd_double4x2 matrix_from_rows(simd_double4 r0, simd_double4 r1) { simd_double2x4 m = {{r0, r1}}; return simd_transpose(m); }
TAPSIM_SIMD simd_double4x3 matrix_scale(double k, simd_double4x3 m) { return simd_mul(k, m); }
TAPSIM_SIMD simd_double4x3 matrix_add(simd_double4x3 a, simd_double4x3 b) { return simd_add(a, b); }
TAPSIM_SIMD simd_double4x3 matrix_subtract(simd_double4x3 a, simd_double4x3 b) { return simd_sub(a, b); }
TAPSIM_SIMD simd_double4x3 matrix_linear_combination(double j, simd_double4x3 a, double k, simd_double4x3 b) { return simd_add(simd_mul(j, a), simd_mul(k, b)); }
TAPSIM_SIMD simd_double4x3 simd_linear_combination(double j, simd_double4x3 a, double k, simd_double4x3 b) { return simd_add(simd_mul(j, a), simd_mul(k, b)); }
TAPSIM_SIMD bool matrix_equal(simd_double4x3 a, simd_double4x3 b) { return simd_equal(a, b); }
TAPSIM_SIMD simd_double3x4 matrix_transpose(simd_double4x3 m) { return simd_transpose(m); }
TAPSIM_SIMD simd_double3 matrix_multiply(simd_double4x3 m, simd_double4 v) { return simd_mul(m, v); }
TAPSIM_SIMD simd_double4 matrix_multiply(simd_double3 v, simd_double4x3 m) { return simd_mul(v, m); }
TAPSIM_SIMD simd_double2x3 matrix_multiply(simd_double4x3 a, simd_double2x4 b) { return simd_mul(a, b); }
TAPSIM_SIMD simd_double3x3 matrix_multiply(simd_double4x3 a, simd_double3x4 b) { return simd_mul(a, b); }
TAPSIM_SIMD simd_double4x3 matrix_multiply(simd_double4x3 a, simd_double4x4 b) { return simd_mul(a, b); }
TAPSIM_SIMD simd_double4x3 matrix_from_columns(simd_double3 c0, simd_double3 c1, simd_double3 c2, simd_double3 c3) { return simd_matrix(c0, c1, c2, c3); }
TAPSIM_SIMD simd_double4x3 simd_matrix_from_rows(simd_double4 r0, simd_double4 r1, simd_double4 r2) { simd_double3x4 m = {{r0, r1, r2}}; return simd_transpose(m); }
TAPSIM_SIMD simd_double4x3 matrix_from_rows(simd_double4 r0, simd_double4 r1, simd_double4 r2) { simd_double3x4 m = {{r0, r1, r2}}; return simd_transpose(m); }
TAPSIM_SIMD simd_double4x4 matrix_scale(double k, simd_double4x4 m) { return simd_mul(k, m); }
TAPSIM_SIMD simd_double4x4 matrix_add(simd_double4x4 a, simd_double4x4 b) { return simd_add(a, b); }
TAPSIM_SIMD simd_double4x4 matrix_subtract(simd_double4x4 a, simd_double4x4 b) { return simd_sub(a, b); }
TAPSIM_SIMD simd_double4x4 matrix_linear_combination(double j, simd_double4x4 a, double k, simd_double4x4 b) { return simd_add(simd_mul(j, a), simd_mul(k, b)); }
TAPSIM_SIMD simd_double4x4 simd_linear_combination(double j, simd_double4x4 a, double k, simd_double4x4 b) { return simd_add(simd_mul(j, a), simd_mul(k, b)); }
TAPSIM_SIMD bool matrix_equal(simd_double4x4 a, simd_double4x4 b) { return simd_equal(a, b); }
TAPSIM_SIMD simd_double4x4 matrix_transpose(simd_double4x4 m) { return simd_transpose(m); }
TAPSIM_SIMD simd_double4 matrix_multiply(simd_double4x4 m, simd_double4 v) { return simd_mul(m, v); }
TAPSIM_SIMD simd_double4 matrix_multiply(simd_double4 v, simd_double4x4 m) { return simd_mul(v, m); }
TAPSIM_SIMD simd_double2x4 matrix_multiply(simd_double4x4 a, simd_double2x4 b) { return simd_mul(a, b); }
TAPSIM_SIMD simd_double3x4 matrix_multiply(simd_double4x4 a, simd_double3x4 b) { return simd_mul(a, b); }
TAPSIM_SIMD simd_double4x4 matrix_multiply(simd_double4x4 a, simd_double4x4 b) { return simd_mul(a, b); }
TAPSIM_SIMD simd_double4x4 matrix_from_columns(simd_double4 c0, simd_double4 c1, simd_double4 c2, simd_double4 c3) { return simd_matrix(c0, c1, c2, c3); }
TAPSIM_SIMD simd_double4x4 simd_matrix_from_rows(simd_double4 r0, simd_double4 r1, simd_double4 r2, simd_double4 r3) { simd_double4x4 m = {{r0, r1, r2, r3}}; return simd_transpose(m); }
TAPSIM_SIMD simd_double4x4 matrix_from_rows(simd_double4 r0, simd_double4 r1, simd_double4 r2, simd_double4 r3) { simd_double4x4 m = {{r0, r1, r2, r3}}; return simd_transpose(m); }
TAPSIM_SIMD simd_double4x4 matrix_from_diagonal(simd_double4 d) { return simd_diagonal_matrix(d); }
TAPSIM_SIMD simd_double4x4 matrix_invert(simd_double4x4 m) { return simd_inverse(m); }
TAPSIM_SIMD double matrix_determinant(simd_double4x4 m) { return simd_determinant(m); }
// The older makers, whose type comes from what they are given
TAPSIM_SIMD simd_float2 vector2(float x, float y) { simd_float2 r; r.x = x, r.y = y; return r; }
TAPSIM_SIMD simd_float3 vector3(float x, float y, float z) { simd_float3 r; r.x = x, r.y = y, r.z = z; return r; }
TAPSIM_SIMD simd_float3 vector3(simd_float2 xy, float z) { return vector3(xy.x, xy.y, z); }
TAPSIM_SIMD simd_float4 vector4(float x, float y, float z, float w) { simd_float4 r; r.x = x, r.y = y, r.z = z, r.w = w; return r; }
TAPSIM_SIMD simd_float4 vector4(simd_float3 xyz, float w) { return vector4(xyz.x, xyz.y, xyz.z, w); }
TAPSIM_SIMD simd_float4 vector4(simd_float2 xy, simd_float2 zw) { return vector4(xy.x, xy.y, zw.x, zw.y); }
TAPSIM_SIMD simd_double2 vector2(double x, double y) { simd_double2 r; r.x = x, r.y = y; return r; }
TAPSIM_SIMD simd_double3 vector3(double x, double y, double z) { simd_double3 r; r.x = x, r.y = y, r.z = z; return r; }
TAPSIM_SIMD simd_double3 vector3(simd_double2 xy, double z) { return vector3(xy.x, xy.y, z); }
TAPSIM_SIMD simd_double4 vector4(double x, double y, double z, double w) { simd_double4 r; r.x = x, r.y = y, r.z = z, r.w = w; return r; }
TAPSIM_SIMD simd_double4 vector4(simd_double3 xyz, double w) { return vector4(xyz.x, xyz.y, xyz.z, w); }
TAPSIM_SIMD simd_double4 vector4(simd_double2 xy, simd_double2 zw) { return vector4(xy.x, xy.y, zw.x, zw.y); }
TAPSIM_SIMD simd_int2 vector2(int x, int y) { simd_int2 r; r.x = x, r.y = y; return r; }
TAPSIM_SIMD simd_int3 vector3(int x, int y, int z) { simd_int3 r; r.x = x, r.y = y, r.z = z; return r; }
TAPSIM_SIMD simd_int3 vector3(simd_int2 xy, int z) { return vector3(xy.x, xy.y, z); }
TAPSIM_SIMD simd_int4 vector4(int x, int y, int z, int w) { simd_int4 r; r.x = x, r.y = y, r.z = z, r.w = w; return r; }
TAPSIM_SIMD simd_int4 vector4(simd_int3 xyz, int w) { return vector4(xyz.x, xyz.y, xyz.z, w); }
TAPSIM_SIMD simd_int4 vector4(simd_int2 xy, simd_int2 zw) { return vector4(xy.x, xy.y, zw.x, zw.y); }
TAPSIM_SIMD simd_uint2 vector2(unsigned int x, unsigned int y) { simd_uint2 r; r.x = x, r.y = y; return r; }
TAPSIM_SIMD simd_uint3 vector3(unsigned int x, unsigned int y, unsigned int z) { simd_uint3 r; r.x = x, r.y = y, r.z = z; return r; }
TAPSIM_SIMD simd_uint3 vector3(simd_uint2 xy, unsigned int z) { return vector3(xy.x, xy.y, z); }
TAPSIM_SIMD simd_uint4 vector4(unsigned int x, unsigned int y, unsigned int z, unsigned int w) { simd_uint4 r; r.x = x, r.y = y, r.z = z, r.w = w; return r; }
TAPSIM_SIMD simd_uint4 vector4(simd_uint3 xyz, unsigned int w) { return vector4(xyz.x, xyz.y, xyz.z, w); }
TAPSIM_SIMD simd_uint4 vector4(simd_uint2 xy, simd_uint2 zw) { return vector4(xy.x, xy.y, zw.x, zw.y); }
#undef TAPSIM_SIMD
#undef TAPSIM_SIMD_VALUE
#endif
