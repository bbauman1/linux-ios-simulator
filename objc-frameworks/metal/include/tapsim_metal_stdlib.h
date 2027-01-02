// Metal's shading language on clang's C++, for the processor. Written from Apple's Metal Shading Language Specification.
// `half` is a float here. In structs and pointers that point into buffers, metalc writes tm_half instead, which has 16 bits.
#pragma once
#include "tapsim_shader.h"
// No C or C++ library headers: their names, such as abs, would clash with Metal's.
inline void *operator new(size_t, void *p) noexcept { return p; }
#define memcpy __builtin_memcpy
extern "C" int posix_memalign(void **, size_t, size_t) noexcept;

typedef float half;
typedef unsigned char uchar;
typedef unsigned short ushort;
typedef unsigned int uint;
typedef unsigned long ulong;
#define TM_VECTORS(T, N) \
  typedef T N##2 __attribute__((ext_vector_type(2))); \
  typedef T N##3 __attribute__((ext_vector_type(3))); \
  typedef T N##4 __attribute__((ext_vector_type(4)));
TM_VECTORS(float, float) TM_VECTORS(int, int) TM_VECTORS(unsigned, uint) TM_VECTORS(short, short) TM_VECTORS(unsigned short, ushort) TM_VECTORS(signed char, char) TM_VECTORS(unsigned char, uchar) TM_VECTORS(long, long) TM_VECTORS(unsigned long, ulong)
typedef float2 half2; typedef float3 half3; typedef float4 half4;
typedef int2 bool2; typedef int3 bool3; typedef int4 bool4;  // what comparing vectors gives
template <class T, int N> using vec = T __attribute__((ext_vector_type(N)));
// The same where nothing is worked out from it, so that T can also be tm_half, whose numbers are floats outside of buffers.
template <class T> struct tm_element { typedef T type; };
template <class T, int N> using tm_vec = typename tm_element<T>::type __attribute__((ext_vector_type(N)));
#define TM_SIMD(N) typedef N##2 vector_##N##2; typedef N##3 vector_##N##3; typedef N##4 vector_##N##4; typedef N##2 simd_##N##2; typedef N##3 simd_##N##3; typedef N##4 simd_##N##4; typedef N simd_##N##1;
TM_SIMD(float) TM_SIMD(int) TM_SIMD(uint) TM_SIMD(short) TM_SIMD(ushort) TM_SIMD(char) TM_SIMD(uchar)
#define METAL_FUNC inline __attribute__((always_inline))
// What Apple's compiler defines by itself, and its header makes the names below from
#define __FLT_M_PI__ M_PI_F
#define __FLT_M_PI_2__ M_PI_2_F
#define __FLT_M_PI_4__ M_PI_4_F
#define __FLT_M_E__ M_E_F
#define M_PI_F 3.14159265358979323846f
#define M_PI_2_F 1.57079632679489661923f
#define M_PI_4_F 0.78539816339744830962f
#define M_1_PI_F 0.31830988618379067154f
#define M_2_PI_F 0.63661977236758134308f
#define M_E_F 2.71828182845904523536f
#define M_LN2_F 0.69314718055994530942f
#define M_SQRT2_F 1.41421356237309504880f
#define M_LOG2E_F 1.44269504088896340736f
#define M_LOG10E_F 0.43429448190325182765f
#define M_LN10_F 2.30258509299404568402f
#define M_2_SQRTPI_F 1.12837916709551257390f
#define M_SQRT1_2_F 0.70710678118654752440f
#define M_E_H M_E_F
#define M_LOG2E_H M_LOG2E_F
#define M_LOG10E_H M_LOG10E_F
#define M_LN2_H M_LN2_F
#define M_LN10_H M_LN10_F
#define M_PI_H M_PI_F
#define M_PI_2_H M_PI_2_F
#define M_PI_4_H M_PI_4_F
#define M_1_PI_H M_1_PI_F
#define M_2_PI_H M_2_PI_F
#define M_2_SQRTPI_H M_2_SQRTPI_F
#define M_SQRT2_H M_SQRT2_F
#define M_SQRT1_2_H M_SQRT1_2_F
#define HUGE_VALF __builtin_inff()
#define HUGE_VALH __builtin_inff()
#define MAXFLOAT __FLT_MAX__
#define HALF_MAX 65504.f
#define MAXHALF 65504.f
#define HALF_MIN 6.103515625e-05f
#define HALF_EPSILON 9.765625e-04f
#define FLT_MAX __FLT_MAX__
#define FLT_MIN __FLT_MIN__
#define FLT_EPSILON __FLT_EPSILON__
#define INFINITY __builtin_inff()
#define NAN __builtin_nanf("")
#define INT_MAX __INT_MAX__
#define UINT_MAX (__INT_MAX__ * 2u + 1u)

// Vectors in memory without padding
#define TM_PACKED(T, N) \
  struct packed_##N##2 { T x, y; packed_##N##2() = default; packed_##N##2(N##2 a) : x(a.x), y(a.y) {} operator N##2() const { return N##2{x, y}; } T &operator[](int i) { return (&x)[i]; } T operator[](int i) const { return (&x)[i]; } }; \
  struct packed_##N##3 { union { struct { T x, y, z; }; struct { T r, g, b; }; }; packed_##N##3() = default; packed_##N##3(N##3 a) : x(a.x), y(a.y), z(a.z) {} operator N##3() const { return N##3{x, y, z}; } T &operator[](int i) { return (&x)[i]; } T operator[](int i) const { return (&x)[i]; } }; \
  struct packed_##N##4 { union { struct { T x, y, z, w; }; struct { T r, g, b, a; }; }; packed_##N##4() = default; packed_##N##4(N##4 q) : x(q.x), y(q.y), z(q.z), w(q.w) {} operator N##4() const { return N##4{x, y, z, w}; } T &operator[](int i) { return (&x)[i]; } T operator[](int i) const { return (&x)[i]; } };
#define TM_PACKED_OPS(V) \
  template <class T> packed_##V &operator+=(packed_##V &a, const T &b) { return a = (V)a + b; } \
  template <class T> packed_##V &operator-=(packed_##V &a, const T &b) { return a = (V)a - b; } \
  template <class T> packed_##V &operator*=(packed_##V &a, const T &b) { return a = (V)a * b; } \
  template <class T> packed_##V &operator/=(packed_##V &a, const T &b) { return a = (V)a / b; }
TM_PACKED(float, float) TM_PACKED(int, int) TM_PACKED(unsigned, uint) TM_PACKED(short, short) TM_PACKED(unsigned short, ushort) TM_PACKED(signed char, char) TM_PACKED(unsigned char, uchar) TM_PACKED(long, long) TM_PACKED(unsigned long, ulong)
TM_PACKED_OPS(float2) TM_PACKED_OPS(float3) TM_PACKED_OPS(float4) TM_PACKED_OPS(int2) TM_PACKED_OPS(int3) TM_PACKED_OPS(int4) TM_PACKED_OPS(uint2) TM_PACKED_OPS(uint3) TM_PACKED_OPS(uint4)

// float4(v.xyz, 1): metalc turns constructors into tm_make<float4>(…).
template <class V> struct tm_traits { typedef V T; enum { N = 1 }; };
#define TM_TRAITS(E, V) \
  template <> struct tm_traits<V##2> { typedef E T; enum { N = 2 }; }; template <> struct tm_traits<V##3> { typedef E T; enum { N = 3 }; }; template <> struct tm_traits<V##4> { typedef E T; enum { N = 4 }; }; \
  template <> struct tm_traits<packed_##V##2> { typedef E T; enum { N = 2 }; }; template <> struct tm_traits<packed_##V##3> { typedef E T; enum { N = 3 }; }; template <> struct tm_traits<packed_##V##4> { typedef E T; enum { N = 4 }; };
TM_TRAITS(float, float) TM_TRAITS(int, int) TM_TRAITS(unsigned, uint) TM_TRAITS(short, short) TM_TRAITS(unsigned short, ushort) TM_TRAITS(signed char, char) TM_TRAITS(unsigned char, uchar) TM_TRAITS(long, long) TM_TRAITS(unsigned long, ulong)
template <class T, class A> __attribute__((always_inline)) constexpr void tm_put(T *out, int &n, const A &a) {
  if constexpr (tm_traits<A>::N == 1) out[n++] = (T)a;
  else for (int i = 0; i < tm_traits<A>::N; i++) out[n++] = (T)a[i];
}
template <class V, class... A> __attribute__((always_inline)) constexpr V tm_make(const A &...a) {
  constexpr int N = tm_traits<V>::N;
  typedef typename tm_traits<V>::T T;
  constexpr int given = (0 + ... + (int)tm_traits<A>::N);
  if constexpr (N == 1) return (V)(a, ...);
  else {
    // Metal's compiler takes float4(two, 0.0f) as well: what is missing is 0. float3(four) leaves the last one out.
    static_assert(given == N || (sizeof...(A) == 1 && (given == 1 || given > N)) || (sizeof...(A) > 1 && given < N), "wrong number of values for this vector");
    T t[(given > N ? given : N) + 1] = {};
    int n = 0;
    (tm_put(t, n, a), ...);
    V v{};
    for (int i = 0; i < N; i++) v[i] = t[given == 1 ? 0 : i];
    return v;
  }
}
template <class T> T tm_make() { return T{}; }

template <bool, class T = void> struct tm_only {};
template <class T> struct tm_only<true, T> { typedef T type; };
template <int C, int R> struct tm_matrix {
  typedef float V __attribute__((ext_vector_type(R)));
  typedef float H __attribute__((ext_vector_type(C)));
  V columns[C];
  tm_matrix() = default;
  explicit tm_matrix(float d) { for (int c = 0; c < C; c++) { columns[c] = V(0); if (c < R) columns[c][c] = d; } }
  template <class A, class B, class... D> tm_matrix(const A &a, const B &b, const D &...d) {
    float t[C * R + 1];
    int n = 0;
    static_assert((int)tm_traits<A>::N + (int)tm_traits<B>::N + (0 + ... + (int)tm_traits<D>::N) == C * R, "wrong number of values for this matrix");
    tm_put(t, n, a), tm_put(t, n, b), (tm_put(t, n, d), ...);
    for (int c = 0; c < C; c++) for (int r = 0; r < R; r++) columns[c][r] = t[c * R + r];
  }
  // Columns in braces: {{1, 0}, {0, 1}}
  typedef float Column[R];
  template <int K = C, class = typename tm_only<K == 2>::type> tm_matrix(const Column &a, const Column &b) { const Column *all[] = {&a, &b}; for (int c = 0; c < C; c++) for (int r = 0; r < R; r++) columns[c][r] = (*all[c])[r]; }
  template <int K = C, class = typename tm_only<K == 3>::type> tm_matrix(const Column &a, const Column &b, const Column &c) { const Column *all[] = {&a, &b, &c}; for (int c = 0; c < C; c++) for (int r = 0; r < R; r++) columns[c][r] = (*all[c])[r]; }
  template <int K = C, class = typename tm_only<K == 4>::type> tm_matrix(const Column &a, const Column &b, const Column &c, const Column &d) { const Column *all[] = {&a, &b, &c, &d}; for (int c = 0; c < C; c++) for (int r = 0; r < R; r++) columns[c][r] = (*all[c])[r]; }
  template <int C2, int R2> explicit tm_matrix(const tm_matrix<C2, R2> &m) : tm_matrix(1.f) { for (int c = 0; c < C && c < C2; c++) for (int r = 0; r < R && r < R2; r++) columns[c][r] = m.columns[c][r]; }
  V &operator[](int c) { return columns[c]; }
  const V &operator[](int c) const { return columns[c]; }
  friend V operator*(const tm_matrix &m, H v) { V o = 0; for (int c = 0; c < C; c++) o += m.columns[c] * v[c]; return o; }
  friend H operator*(V v, const tm_matrix &m) { H o; for (int c = 0; c < C; c++) { float d = 0; for (int r = 0; r < R; r++) d += v[r] * m.columns[c][r]; o[c] = d; } return o; }
  friend tm_matrix operator*(const tm_matrix &m, float s) { tm_matrix o; for (int c = 0; c < C; c++) o.columns[c] = m.columns[c] * s; return o; }
  friend tm_matrix operator*(float s, const tm_matrix &m) { return m * s; }
  friend tm_matrix operator+(const tm_matrix &a, const tm_matrix &b) { tm_matrix o; for (int c = 0; c < C; c++) o.columns[c] = a.columns[c] + b.columns[c]; return o; }
  friend tm_matrix operator-(const tm_matrix &a, const tm_matrix &b) { tm_matrix o; for (int c = 0; c < C; c++) o.columns[c] = a.columns[c] - b.columns[c]; return o; }
};
template <int C, int R, int K> tm_matrix<K, R> operator*(const tm_matrix<C, R> &a, const tm_matrix<K, C> &b) { tm_matrix<K, R> o; for (int k = 0; k < K; k++) o.columns[k] = a * b.columns[k]; return o; }
// v *= m
template <class A, int C> A &operator*=(A &a, const tm_matrix<C, C> &m) { return a = a * m; }
template <class T, int C, int R> using matrix = tm_matrix<C, R>;
#define TM_MATRIX(C, R) typedef tm_matrix<C, R> float##C##x##R, half##C##x##R, matrix_float##C##x##R, simd_float##C##x##R;
TM_MATRIX(2, 2) TM_MATRIX(2, 3) TM_MATRIX(2, 4) TM_MATRIX(3, 2) TM_MATRIX(3, 3) TM_MATRIX(3, 4) TM_MATRIX(4, 2) TM_MATRIX(4, 3) TM_MATRIX(4, 4)

// A pixel that asks for derivatives is run with its three neighbours first, which record what they pass to dfdx and dfdy.
struct tm_pixel {
  bool recording, discarded, levels;  // levels: sampling works out its level of detail, which needs the neighbours too
  int me, calls;  // me: 1 is right in the pair, 2 is the lower row
  float4 seen[4][64];
};
static thread_local tm_pixel tm_now;

namespace metal {
#define TM_PER(F, V) F(V) F(V##2) F(V##3) F(V##4)
#define TM_N(V) tm_traits<V>::N

// Functions of each component, for scalars and vectors
#define TM_1(NAME, BUILTIN) \
  __attribute__((always_inline)) inline float NAME(float a) { return BUILTIN(a); } \
  __attribute__((always_inline)) inline float2 NAME(float2 a) { return {BUILTIN(a.x), BUILTIN(a.y)}; } \
  __attribute__((always_inline)) inline float3 NAME(float3 a) { return {BUILTIN(a.x), BUILTIN(a.y), BUILTIN(a.z)}; } \
  __attribute__((always_inline)) inline float4 NAME(float4 a) { return {BUILTIN(a.x), BUILTIN(a.y), BUILTIN(a.z), BUILTIN(a.w)}; }
#define TM_2(NAME, BUILTIN) \
  __attribute__((always_inline)) inline float NAME(float a, float b) { return BUILTIN(a, b); } \
  __attribute__((always_inline)) inline float2 NAME(float2 a, float2 b) { return {BUILTIN(a.x, b.x), BUILTIN(a.y, b.y)}; } \
  __attribute__((always_inline)) inline float3 NAME(float3 a, float3 b) { return {BUILTIN(a.x, b.x), BUILTIN(a.y, b.y), BUILTIN(a.z, b.z)}; } \
  __attribute__((always_inline)) inline float4 NAME(float4 a, float4 b) { return {BUILTIN(a.x, b.x), BUILTIN(a.y, b.y), BUILTIN(a.z, b.z), BUILTIN(a.w, b.w)}; }
TM_1(sin, __builtin_sinf) TM_1(cos, __builtin_cosf) TM_1(tan, __builtin_tanf) TM_1(asin, __builtin_asinf) TM_1(acos, __builtin_acosf) TM_1(atan, __builtin_atanf)
TM_1(sinh, __builtin_sinhf) TM_1(cosh, __builtin_coshf) TM_1(tanh, __builtin_tanhf) TM_1(asinh, __builtin_asinhf) TM_1(acosh, __builtin_acoshf) TM_1(atanh, __builtin_atanhf)
TM_1(exp, __builtin_expf) TM_1(exp2, __builtin_exp2f) TM_1(log, __builtin_logf) TM_1(log2, __builtin_log2f) TM_1(log10, __builtin_log10f)
inline float tm_exp10(float x) { return __builtin_powf(10, x); }
TM_1(exp10, tm_exp10) TM_1(sqrt, __builtin_sqrtf) TM_1(floor, __builtin_floorf) TM_1(ceil, __builtin_ceilf) TM_1(trunc, __builtin_truncf) TM_1(rint, __builtin_nearbyintf) TM_1(round, __builtin_roundf)
TM_1(fabs, __builtin_fabsf)
TM_2(pow, __builtin_powf) TM_2(atan2, __builtin_atan2f) TM_2(fmod, __builtin_fmodf) TM_2(fmin, __builtin_fminf) TM_2(fmax, __builtin_fmaxf) TM_2(copysign, __builtin_copysignf)
#define TM_F(V) \
  inline V rsqrt(V a) { return 1 / sqrt(a); } \
  inline V powr(V a, V b) { return pow(a, b); } \
  inline V fract(V a) { return fmin(a - floor(a), (V)0x1.fffffep-1f); } \
  inline V mix(V a, V b, V t) { return a + (b - a) * t; } \
  inline V step(V e, V a) { V o; for (int i = 0; i < TM_N(V); i++) ((float *)&o)[i] = ((float *)&a)[i] < ((float *)&e)[i] ? 0 : 1; return o; } \
  inline V sign(V a) { V o; for (int i = 0; i < TM_N(V); i++) { float f = ((float *)&a)[i]; ((float *)&o)[i] = f > 0 ? 1 : f < 0 ? -1 : 0; } return o; } \
  inline V saturate(V a) { return fmin(fmax(a, (V)0.f), (V)1.f); } \
  inline V smoothstep(V a, V b, V x) { V t = saturate((x - a) / (b - a)); return t * t * (3 - 2 * t); } \
  inline V fma(V a, V b, V c) { return a * b + c; } \
  inline V degrees(V a) { return a * (180 / M_PI_F); } \
  inline V radians(V a) { return a * (M_PI_F / 180); } \
  inline V sincos(V a, V &c) { c = cos(a); return sin(a); } \
  inline V modf(V a, V &w) { w = trunc(a); return a - w; } \
  inline V min(V a, V b) { return fmin(a, b); } \
  inline V max(V a, V b) { return fmax(a, b); } \
  inline V clamp(V a, V lo, V hi) { return fmin(fmax(a, lo), hi); } \
  inline V abs(V a) { return fabs(a); }
TM_PER(TM_F, float)
#define TM_I(V) \
  inline V min(V a, V b) { V o; for (int i = 0; i < TM_N(V); i++) { auto x = ((const tm_traits<V>::T *)&a)[i], y = ((const tm_traits<V>::T *)&b)[i]; ((tm_traits<V>::T *)&o)[i] = x < y ? x : y; } return o; } \
  inline V max(V a, V b) { V o; for (int i = 0; i < TM_N(V); i++) { auto x = ((const tm_traits<V>::T *)&a)[i], y = ((const tm_traits<V>::T *)&b)[i]; ((tm_traits<V>::T *)&o)[i] = x > y ? x : y; } return o; } \
  inline V clamp(V a, V lo, V hi) { return min(max(a, lo), hi); }
#define TM_S(V) inline V abs(V a) { V o; for (int i = 0; i < TM_N(V); i++) { auto x = ((const tm_traits<V>::T *)&a)[i]; ((tm_traits<V>::T *)&o)[i] = x < 0 ? -x : x; } return o; }
TM_PER(TM_I, int) TM_PER(TM_I, uint) TM_PER(TM_I, short) TM_PER(TM_I, ushort) TM_PER(TM_S, int) TM_PER(TM_S, short) TM_I(long) TM_I(ulong) TM_S(long)
inline float min3(float a, float b, float c) { return min(min(a, b), c); }
inline float max3(float a, float b, float c) { return max(max(a, b), c); }
inline uint popcount(uint a) { return (uint)__builtin_popcount(a); }
inline uint clz(uint a) { return a ? (uint)__builtin_clz(a) : 32; }
inline uint ctz(uint a) { return a ? (uint)__builtin_ctz(a) : 32; }
inline uint reverse_bits(uint a) { return __builtin_bitreverse32(a); }

// Geometry
#define TM_G(V) \
  inline float dot(V a, V b) { V p = a * b; float s = p[0]; for (int i = 1; i < TM_N(V); i++) s += p[i]; return s; } \
  inline float length_squared(V a) { return dot(a, a); } \
  inline float length(V a) { return __builtin_sqrtf(dot(a, a)); } \
  inline float fast_length(V a) { return length(a); } \
  inline float distance(V a, V b) { return length(a - b); } \
  inline float distance_squared(V a, V b) { return dot(a - b, a - b); } \
  inline V normalize(V a) { return a * (1 / length(a)); } \
  inline V reflect(V i, V n) { return i - 2 * dot(n, i) * n; } \
  inline V refract(V i, V n, float eta) { float d = dot(n, i), k = 1 - eta * eta * (1 - d * d); return k < 0 ? (V)0.f : eta * i - (eta * d + __builtin_sqrtf(k)) * n; } \
  inline V faceforward(V n, V i, V r) { return dot(r, i) < 0 ? n : -n; }
TM_G(float2) TM_G(float3) TM_G(float4)
inline float length(float a) { return __builtin_fabsf(a); }
inline float distance(float a, float b) { return __builtin_fabsf(a - b); }
inline float3 cross(float3 a, float3 b) { return a.yzx * b.zxy - a.zxy * b.yzx; }
template <int N, int M> tm_matrix<M, N> transpose(const tm_matrix<N, M> &m) { tm_matrix<M, N> o; for (int c = 0; c < N; c++) for (int r = 0; r < M; r++) o.columns[r][c] = m.columns[c][r]; return o; }
inline float determinant(const float2x2 &m) { return m[0].x * m[1].y - m[1].x * m[0].y; }
inline float determinant(const float3x3 &m) { return dot(m[0], cross(m[1], m[2])); }
inline float determinant(const float4x4 &m) {
  float d = 0;
  for (int c = 0; c < 4; c++) {
    float3x3 s;
    for (int k = 0, n = 0; k < 4; k++) if (k != c) s[n++] = m[k].yzw;
    d += (c & 1 ? -1 : 1) * m[c].x * determinant(s);
  }
  return d;
}

// What comparing vectors gives. metalc writes a > tm_gt > b for a > b: C++ would give -1 for true, and Metal gives 1.
template <class T> constexpr bool tm_many = tm_traits<T>::N > 1;
template <class V> __attribute__((always_inline)) constexpr auto tm_one(V v) { if constexpr (__is_same(V, bool) || !tm_many<V>) return v; else return v & (typename tm_traits<V>::T)1; }
template <class A, class B> __attribute__((always_inline)) constexpr auto tm_like(const B &b) {
  if constexpr (tm_many<A> && !tm_many<B> && !__is_class(B)) return (typename tm_traits<A>::T)b; else return b;
}
#define TM_COMPARE(NAME, OP) \
  constexpr struct tm_##NAME##_ {} tm_##NAME{}; \
  template <class A> struct tm_##NAME##_left { A a; }; \
  template <class A> __attribute__((always_inline)) constexpr tm_##NAME##_left<A> operator OP(const A &a, tm_##NAME##_) { return {a}; } \
  template <class A, class B> __attribute__((always_inline)) constexpr auto operator OP(tm_##NAME##_left<A> l, const B &b) { return tm_one(tm_like<B>(l.a) OP tm_like<A>(b)); }
TM_COMPARE(lt, <) TM_COMPARE(gt, >) TM_COMPARE(le, <=) TM_COMPARE(ge, >=) TM_COMPARE(eq, ==) TM_COMPARE(ne, !=)
// Between plain numbers tm_and is just true and tm_or false, so that the right side is still worked out only when it counts.
#define TM_JOIN(NAME, OP, ALONE) \
  constexpr struct tm_##NAME##_ { constexpr operator bool() const { return ALONE; } } tm_##NAME{}; \
  template <class A> struct tm_##NAME##_left { A a; }; \
  template <class A, class = typename tm_only<tm_many<A>, A>::type> __attribute__((always_inline)) constexpr tm_##NAME##_left<A> operator OP(const A &a, tm_##NAME##_) { return {a}; } \
  template <class A, class B> __attribute__((always_inline)) constexpr A operator OP(tm_##NAME##_left<A> l, const B &b) { return tm_one(l.a OP tm_like<A>(b)); }
TM_JOIN(and, &&, true) TM_JOIN(or, ||, false)
template <class A> __attribute__((always_inline)) constexpr auto tm_not(const A &a) { if constexpr (tm_many<A>) return tm_one(!a); else return !a; }
template <class A> __attribute__((always_inline)) constexpr auto tm_yes(const A &a) {
  if constexpr (!tm_many<A>) return (bool)a;
  else { vec<int, tm_traits<A>::N> v{}; for (int i = 0; i < tm_traits<A>::N; i++) v[i] = a[i] != 0; return v; }
}
template <class V, class... A> __attribute__((always_inline)) constexpr V tm_bools(const A &...a) { return tm_make<V>(tm_yes(a)...); }

// Logic
#define TM_L(V) \
  inline bool any(V a) { for (int i = 0; i < TM_N(V); i++) if (a[i]) return true; return false; } \
  inline bool all(V a) { for (int i = 0; i < TM_N(V); i++) if (!a[i]) return false; return true; }
TM_L(int2) TM_L(int3) TM_L(int4) TM_L(short2) TM_L(short3) TM_L(short4) TM_L(char2) TM_L(char3) TM_L(char4)
inline bool any(bool a) { return a; }
inline bool all(bool a) { return a; }
inline bool isnan(float a) { return ((*(uint *)&a) & 0x7fffffff) > 0x7f800000; }
inline bool isinf(float a) { return ((*(uint *)&a) & 0x7fffffff) == 0x7f800000; }
inline bool isfinite(float a) { return ((*(uint *)&a) & 0x7f800000) != 0x7f800000; }
#define TM_SEL(V, B) inline V select(V a, V b, B c) { V o; for (int i = 0; i < TM_N(V); i++) o[i] = c[i] ? b[i] : a[i]; return o; }
TM_SEL(float2, int2) TM_SEL(float3, int3) TM_SEL(float4, int4) TM_SEL(int2, int2) TM_SEL(int3, int3) TM_SEL(int4, int4) TM_SEL(uint2, int2) TM_SEL(uint3, int3) TM_SEL(uint4, int4)
TM_SEL(short2, int2) TM_SEL(short3, int3) TM_SEL(short4, int4) TM_SEL(ushort2, int2) TM_SEL(ushort3, int3) TM_SEL(ushort4, int4) TM_SEL(char2, int2) TM_SEL(char3, int3) TM_SEL(char4, int4) TM_SEL(uchar2, int2) TM_SEL(uchar3, int3) TM_SEL(uchar4, int4)
// Comparing short and char vectors gives answers of the same size.
TM_SEL(short2, short2) TM_SEL(short3, short3) TM_SEL(short4, short4) TM_SEL(ushort2, short2) TM_SEL(ushort3, short3) TM_SEL(ushort4, short4) TM_SEL(char2, char2) TM_SEL(char3, char3) TM_SEL(char4, char4) TM_SEL(uchar2, char2) TM_SEL(uchar3, char3) TM_SEL(uchar4, char4)
template <class T> T select(T a, T b, bool c) { return c ? b : a; }
template <class T, class U> T as_type(const U &u) { static_assert(sizeof(T) == sizeof(U)); T t; memcpy(&t, &u, sizeof t); return t; }

// Derivatives
template <class V> __attribute__((noinline)) V tm_derivative(V a, int bit) {
  tm_pixel &p = tm_now;
  int k = p.calls++;
  if (k >= 64) return (V)0.f;
  if (p.recording) { memcpy(&p.seen[p.me][k], &a, sizeof a); return (V)0.f; }
  V high, low;
  memcpy(&high, &p.seen[p.me | bit][k], sizeof high);
  memcpy(&low, &p.seen[p.me & ~bit][k], sizeof low);
  return high - low;
}
#define TM_D(V) \
  inline V dfdx(V a) { return tm_derivative(a, 1); } \
  inline V dfdy(V a) { return tm_derivative(a, 2); } \
  inline V fwidth(V a) { V x = dfdx(a), y = dfdy(a); return fabs(x) + fabs(y); }
TM_PER(TM_D, float)
#define discard_fragment() (tm_now.discarded = true)

// Threads
enum class mem_flags { mem_none, mem_device, mem_threadgroup, mem_texture };
static thread_local const TMArguments *tm_running;
inline void threadgroup_barrier(mem_flags) { if (tm_running) tm_running->yield(); }

// Samplers
enum class coord { normalized, pixel };
enum class filter { nearest, linear, bicubic };  // bicubic reads as linear
enum class min_filter { nearest, linear, bicubic };
enum class mag_filter { nearest, linear, bicubic };
enum class mip_filter { none, nearest, linear };
enum class address { clamp_to_edge, mirror_clamp_to_edge, repeat, mirrored_repeat, clamp_to_zero, clamp_to_border };
enum class s_address { clamp_to_edge, mirror_clamp_to_edge, repeat, mirrored_repeat, clamp_to_zero, clamp_to_border };
enum class t_address { clamp_to_edge, mirror_clamp_to_edge, repeat, mirrored_repeat, clamp_to_zero, clamp_to_border };
enum class r_address { clamp_to_edge, mirror_clamp_to_edge, repeat, mirrored_repeat, clamp_to_zero, clamp_to_border };
enum class border_color { transparent_black, opaque_black, opaque_white };
enum class compare_func { never, less, equal, less_equal, greater, not_equal, greater_equal, always };
struct max_anisotropy { constexpr max_anisotropy(int) {} };
struct lod_clamp { float a, b; constexpr lod_clamp(float a, float b) : a(a), b(b) {} };
struct sampler {
  TMSampler v;
  template <class... A> constexpr sampler(A... a) : v{} { (set(a), ...); }
  constexpr sampler(const TMSampler &s) : v(s) {}
  constexpr void set(coord c) { v.pixels = c == coord::pixel; }
  constexpr void set(filter f) { v.mag = v.min = f != filter::nearest; }
  constexpr void set(min_filter f) { v.min = f != min_filter::nearest; }
  constexpr void set(mag_filter f) { v.mag = f != mag_filter::nearest; }
  constexpr void set(mip_filter f) { v.mip = (uint8_t)f; }
  constexpr void set(address a) { v.s = v.t = v.r = (uint8_t)a; }
  constexpr void set(s_address a) { v.s = (uint8_t)a; }
  constexpr void set(t_address a) { v.t = (uint8_t)a; }
  constexpr void set(r_address a) { v.r = (uint8_t)a; }
  constexpr void set(border_color c) { v.border = (uint8_t)c; }
  constexpr void set(compare_func c) { v.compare = (uint8_t)c; }
  constexpr void set(lod_clamp c) { v.lodMin = (uint32_t)(c.a < 0 ? 0 : c.a > 31 ? 31 * 128 : c.a * 128); v.lodMax = c.b >= 31 ? 0 : (uint32_t)(c.b < 0 ? 0 : c.b * 128) + 1; }
  template <class T> constexpr void set(T) {}
};
struct level { float v; explicit level(float l) : v(l) {} };
struct bias { float v; explicit bias(float b) : v(b) {} };
struct gradient2d { float2 x, y; gradient2d(float2 a, float2 b) : x(a), y(b) {} };
struct gradient3d { float3 x, y; gradient3d(float3 a, float3 b) : x(a), y(b) {} };
struct gradientcube { float3 x, y; gradientcube(float3 a, float3 b) : x(a), y(b) {} };
struct min_lod_clamp { float v; explicit min_lod_clamp(float l) : v(l) {} };
enum class component { x, y, z, w };

// Textures
enum class access { sample, read, write, read_write };
static float tm_from_half(uint16_t h);
static uint16_t tm_to_half(float f);
static const float tm_from_srgb[256] = {
  0.0f, 0.00030353f, 0.00060705f, 0.00091058f, 0.00121411f, 0.00151763f, 0.00182116f, 0.00212469f, 0.00242822f, 0.00273174f, 0.00303527f, 0.00334654f,
  0.00367651f, 0.00402472f, 0.00439144f, 0.00477695f, 0.00518152f, 0.00560539f, 0.00604883f, 0.00651209f, 0.00699541f, 0.00749903f, 0.00802319f, 0.00856813f,
  0.00913406f, 0.00972122f, 0.01032982f, 0.01096009f, 0.01161225f, 0.01228649f, 0.01298303f, 0.01370208f, 0.01444384f, 0.01520851f, 0.01599629f, 0.01680738f,
  0.01764195f, 0.01850022f, 0.01938236f, 0.02028856f, 0.02121901f, 0.02217388f, 0.02315337f, 0.02415763f, 0.02518686f, 0.02624122f, 0.02732089f, 0.02842604f,
  0.02955683f, 0.03071344f, 0.03189603f, 0.03310477f, 0.03433981f, 0.03560131f, 0.03688945f, 0.03820437f, 0.03954624f, 0.0409152f, 0.04231141f, 0.04373503f,
  0.0451862f, 0.04666509f, 0.04817182f, 0.04970657f, 0.05126946f, 0.05286065f, 0.05448028f, 0.05612849f, 0.05780543f, 0.05951124f, 0.06124605f, 0.06301002f,
  0.06480327f, 0.06662594f, 0.06847817f, 0.0703601f, 0.07227185f, 0.07421357f, 0.07618538f, 0.07818742f, 0.08021982f, 0.08228271f, 0.08437621f, 0.08650046f,
  0.08865559f, 0.09084171f, 0.09305896f, 0.09530747f, 0.09758735f, 0.09989873f, 0.10224173f, 0.10461648f, 0.1070231f, 0.10946171f, 0.11193243f, 0.11443537f,
  0.11697067f, 0.11953843f, 0.12213877f, 0.12477182f, 0.12743768f, 0.13013648f, 0.13286832f, 0.13563333f, 0.13843162f, 0.14126329f, 0.14412847f, 0.14702727f,
  0.14995979f, 0.15292615f, 0.15592646f, 0.15896084f, 0.16202938f, 0.16513219f, 0.1682694f, 0.1714411f, 0.1746474f, 0.17788842f, 0.18116424f, 0.18447499f,
  0.18782077f, 0.19120168f, 0.19461783f, 0.19806932f, 0.20155625f, 0.20507874f, 0.20863687f, 0.21223076f, 0.2158605f, 0.2195262f, 0.22322796f, 0.22696587f,
  0.23074005f, 0.23455058f, 0.23839757f, 0.24228112f, 0.24620133f, 0.25015828f, 0.25415209f, 0.25818285f, 0.26225066f, 0.2663556f, 0.27049779f, 0.27467731f,
  0.27889426f, 0.28314874f, 0.28744084f, 0.29177065f, 0.29613827f, 0.30054379f, 0.30498731f, 0.30946892f, 0.31398871f, 0.31854678f, 0.32314321f, 0.3277781f,
  0.33245154f, 0.33716362f, 0.34191442f, 0.34670406f, 0.3515326f, 0.35640014f, 0.36130678f, 0.3662526f, 0.37123768f, 0.37626212f, 0.38132601f, 0.38642943f,
  0.39157248f, 0.39675523f, 0.40197778f, 0.40724021f, 0.41254261f, 0.41788507f, 0.42326767f, 0.4286905f, 0.43415364f, 0.43965717f, 0.44520119f, 0.45078578f,
  0.45641102f, 0.462077f, 0.4677838f, 0.4735315f, 0.47932018f, 0.48514994f, 0.49102085f, 0.496933f, 0.50288646f, 0.50888132f, 0.51491767f, 0.52099557f,
  0.52711513f, 0.5332764f, 0.53947949f, 0.54572446f, 0.5520114f, 0.55834039f, 0.56471151f, 0.57112483f, 0.57758044f, 0.58407842f, 0.59061884f, 0.59720179f,
  0.60382734f, 0.61049557f, 0.61720656f, 0.62396039f, 0.63075714f, 0.63759687f, 0.64447968f, 0.65140564f, 0.65837482f, 0.6653873f, 0.67244316f, 0.67954247f,
  0.68668531f, 0.69387176f, 0.70110189f, 0.70837578f, 0.7156935f, 0.72305513f, 0.73046074f, 0.73791041f, 0.74540421f, 0.75294222f, 0.7605245f, 0.76815115f,
  0.77582222f, 0.78353779f, 0.79129794f, 0.79910274f, 0.80695226f, 0.81484657f, 0.82278575f, 0.83076988f, 0.83879901f, 0.84687323f, 0.85499261f, 0.86315721f,
  0.87136712f, 0.8796224f, 0.88792312f, 0.89626935f, 0.90466117f, 0.91309865f, 0.92158186f, 0.93011086f, 0.93868573f, 0.94730654f, 0.95597335f, 0.96468625f,
  0.97344529f, 0.98225055f, 0.9911021f, 1.0f};
static float tm_to_srgb(float v);
inline float tm_un8(uint8_t v) { return v * (1 / 255.f); }
inline uint8_t tm_to8(float v) { return (uint8_t)(__builtin_fminf(__builtin_fmaxf(v, 0), 1) * 255 + 0.5f); }
// The less common formats. A type T of n numbers a pixel, which stand for fractions of `most` if that isn't 0.
template <typename T, int n> inline float4 tm_get(const uint8_t *p, int x, float most) {
  const T *t = (const T *)p + x * n;
  float4 c = {0, 0, 0, 1};
  for (int i = 0; i < n; i++) c[i] = most ? __builtin_fmaxf(t[i] / most, -1) : (float)t[i];
  return c;
}
template <typename T, int n> inline void tm_put(uint8_t *p, int x, float4 c, float most) {
  T *t = (T *)p + x * n;
  constexpr bool negative = (T)-1 < (T)0;
  constexpr double top = (double)(T)(negative ? ((T)1 << (sizeof(T) * 8 - 2)) - 1 + ((T)1 << (sizeof(T) * 8 - 2)) : (T)-1);
  for (int i = 0; i < n; i++) {
    double v = most ? __builtin_rint((double)__builtin_fminf(__builtin_fmaxf(c[i], negative ? -1 : 0), 1) * most) : (double)c[i];
    const double low = negative ? -top - 1 : 0;
    t[i] = v <= low ? (T)low : v >= top ? (T)top : (T)v;
  }
}
#define TM_FORMATS(DO) DO(12, int8_t, 1, 127) DO(13, uint8_t, 1, 0) DO(14, int8_t, 1, 0) DO(20, uint16_t, 1, 65535) DO(22, int16_t, 1, 32767) DO(23, uint16_t, 1, 0) DO(24, int16_t, 1, 0) \
  DO(32, int8_t, 2, 127) DO(33, uint8_t, 2, 0) DO(34, int8_t, 2, 0) DO(53, uint32_t, 1, 0) DO(54, int32_t, 1, 0) DO(60, uint16_t, 2, 65535) DO(62, int16_t, 2, 32767) DO(63, uint16_t, 2, 0) DO(64, int16_t, 2, 0) \
  DO(72, int8_t, 4, 127) DO(73, uint8_t, 4, 0) DO(74, int8_t, 4, 0) DO(103, uint32_t, 2, 0) DO(104, int32_t, 2, 0) DO(110, uint16_t, 4, 65535) DO(112, int16_t, 4, 32767) DO(113, uint16_t, 4, 0) DO(114, int16_t, 4, 0) \
  DO(123, uint32_t, 4, 0) DO(124, int32_t, 4, 0) DO(250, uint16_t, 1, 65535)
// 10 or 11 bits of a float without a sign: `bits` of them after 5 of exponent
inline float tm_from_small(uint32_t v, int bits) { return tm_from_half((uint16_t)(v << (10 - bits))); }
inline uint32_t tm_to_small(float f, int bits) { return f > 0 ? (uint32_t)tm_to_half(f) >> (10 - bits) : 0; }
inline uint32_t tm_bits(float v, float most) { return (uint32_t)(__builtin_fminf(__builtin_fmaxf(v, 0), 1) * most + .5f); }
inline float tm_from_srgb_wide(float v) { float a = __builtin_fabsf(v); a = a <= 0.04045f ? a / 12.92f : __builtin_powf((a + 0.055f) / 1.055f, 2.4f); return v < 0 ? -a : a; }
inline float tm_to_srgb_wide(float v) { float a = tm_to_srgb(__builtin_fabsf(v)); return v < 0 ? -a : a; }
inline float4 tm_swizzle(const TMTexture *t, float4 c) {
  if (!t->swizzled) return c;
  const float all[6] = {0, 1, c.x, c.y, c.z, c.w};
  return {all[t->swizzle[0]], all[t->swizzle[1]], all[t->swizzle[2]], all[t->swizzle[3]]};
}
__attribute__((noinline)) static float4 tm_load_other(const uint8_t *p, uint32_t format, int x) {
  uint32_t v;
  switch (format) {
#define TM_CASE(f, T, n, most) case f: return tm_get<T, n>(p, x, most);
    TM_FORMATS(TM_CASE)
#undef TM_CASE
    case 90: v = ((const uint32_t *)p)[x]; return {(v & 1023) / 1023.f, (v >> 10 & 1023) / 1023.f, (v >> 20 & 1023) / 1023.f, (v >> 30) / 3.f};
    case 31: p += x * 2; return {tm_from_srgb[p[0]], tm_from_srgb[p[1]], 0, 1};
    case 40: v = ((const uint16_t *)p)[x]; return {(v >> 11) / 31.f, (v >> 5 & 63) / 63.f, (v & 31) / 31.f, 1};  // blue is lowest
    case 41: v = ((const uint16_t *)p)[x]; return {(v >> 11) / 31.f, (v >> 6 & 31) / 31.f, (v >> 1 & 31) / 31.f, (float)(v & 1)};
    case 42: v = ((const uint16_t *)p)[x]; return {(v >> 12) / 15.f, (v >> 8 & 15) / 15.f, (v >> 4 & 15) / 15.f, (v & 15) / 15.f};
    case 43: v = ((const uint16_t *)p)[x]; return {(v >> 10 & 31) / 31.f, (v >> 5 & 31) / 31.f, (v & 31) / 31.f, (float)(v >> 15)};
    case 91: v = ((const uint32_t *)p)[x]; return {(float)(v & 1023), (float)(v >> 10 & 1023), (float)(v >> 20 & 1023), (float)(v >> 30)};
    case 93: v = ((const uint32_t *)p)[x]; { float k = __builtin_ldexpf(1, (int)(v >> 27) - 24); return {(v & 511) * k, (v >> 9 & 511) * k, (v >> 18 & 511) * k, 1}; }
    case 94: v = ((const uint32_t *)p)[x]; return {(v >> 20 & 1023) / 1023.f, (v >> 10 & 1023) / 1023.f, (v & 1023) / 1023.f, (v >> 30) / 3.f};
    case 260: return {((const float *)p)[x * 2], 0, 0, 1};
    case 253: return {(float)p[x], 0, 0, 1};
    case 261: return {(float)p[x * 8 + 4], 0, 0, 1};
    // Extended range: 384 to 894 are 0 to 1.
    case 554: case 555: { v = ((const uint32_t *)p)[x]; float4 c = {((v >> 20 & 1023) - 384.f) / 510, ((v >> 10 & 1023) - 384.f) / 510, ((v & 1023) - 384.f) / 510, 1}; if (format == 555) for (int i = 0; i < 3; i++) c[i] = tm_from_srgb_wide(c[i]); return c; }
    case 552: case 553: { const uint16_t *h = (const uint16_t *)p + x * 4; float4 c = {((h[2] >> 6) - 384.f) / 510, ((h[1] >> 6) - 384.f) / 510, ((h[0] >> 6) - 384.f) / 510, ((h[3] >> 6) - 384.f) / 510}; if (format == 553) for (int i = 0; i < 3; i++) c[i] = tm_from_srgb_wide(c[i]); return c; }
    case 92: v = ((const uint32_t *)p)[x]; return {tm_from_small(v & 2047, 6), tm_from_small(v >> 11 & 2047, 6), tm_from_small(v >> 22, 5), 1};
  }
  return 0;
}
__attribute__((noinline)) static void tm_store_other(uint8_t *p, uint32_t format, int x, float4 c) {
  switch (format) {
#define TM_CASE(f, T, n, most) case f: tm_put<T, n>(p, x, c, most); break;
    TM_FORMATS(TM_CASE)
#undef TM_CASE
    case 90: {
      uint32_t v = 0;
      for (int i = 0; i < 4; i++) v |= (uint32_t)(__builtin_fminf(__builtin_fmaxf(c[i], 0), 1) * (i == 3 ? 3 : 1023) + .5f) << i * 10;
      ((uint32_t *)p)[x] = v;
      break;
    }
    case 31: p += x * 2; p[0] = tm_to8(tm_to_srgb(c.x)), p[1] = tm_to8(tm_to_srgb(c.y)); break;
    case 40: ((uint16_t *)p)[x] = (uint16_t)(tm_bits(c.x, 31) << 11 | tm_bits(c.y, 63) << 5 | tm_bits(c.z, 31)); break;
    case 41: ((uint16_t *)p)[x] = (uint16_t)(tm_bits(c.x, 31) << 11 | tm_bits(c.y, 31) << 6 | tm_bits(c.z, 31) << 1 | tm_bits(c.w, 1)); break;
    case 42: ((uint16_t *)p)[x] = (uint16_t)(tm_bits(c.x, 15) << 12 | tm_bits(c.y, 15) << 8 | tm_bits(c.z, 15) << 4 | tm_bits(c.w, 15)); break;
    case 43: ((uint16_t *)p)[x] = (uint16_t)(tm_bits(c.w, 1) << 15 | tm_bits(c.x, 31) << 10 | tm_bits(c.y, 31) << 5 | tm_bits(c.z, 31)); break;
    case 91: ((uint32_t *)p)[x] = (uint32_t)c.x | (uint32_t)c.y << 10 | (uint32_t)c.z << 20 | (uint32_t)c.w << 30; break;
    case 93: {
      float r = __builtin_fminf(__builtin_fmaxf(c.x, 0), 65408.f), g = __builtin_fminf(__builtin_fmaxf(c.y, 0), 65408.f), b = __builtin_fminf(__builtin_fmaxf(c.z, 0), 65408.f), most = __builtin_fmaxf(r, __builtin_fmaxf(g, b));
      int e = 0;
      if (most > 0) __builtin_frexpf(most, &e);
      e = e < -15 ? -15 : e;
      if ((int)(most * __builtin_ldexpf(1, 9 - e) + .5f) == 512) e++;
      float k = __builtin_ldexpf(1, 9 - e);
      ((uint32_t *)p)[x] = (uint32_t)(r * k + .5f) | (uint32_t)(g * k + .5f) << 9 | (uint32_t)(b * k + .5f) << 18 | (uint32_t)(e + 15) << 27;
      break;
    }
    case 94: ((uint32_t *)p)[x] = tm_bits(c.z, 1023) | tm_bits(c.y, 1023) << 10 | tm_bits(c.x, 1023) << 20 | tm_bits(c.w, 3) << 30; break;
    case 260: ((float *)p)[x * 2] = c.x; break;
    case 253: p[x] = (uint8_t)c.x; break;
    case 554: case 555: case 552: case 553: {
      uint32_t v[4];
      for (int i = 0; i < 4; i++) { float f = (format & 1) && i < 3 ? tm_to_srgb_wide(c[i]) : c[i]; v[i] = (uint32_t)__builtin_fminf(__builtin_fmaxf(f * 510 + 384.5f, 0), 1023); }
      if (format >= 554) ((uint32_t *)p)[x] = v[2] | v[1] << 10 | v[0] << 20;
      else { uint16_t *h = (uint16_t *)p + x * 4; h[0] = (uint16_t)(v[2] << 6), h[1] = (uint16_t)(v[1] << 6), h[2] = (uint16_t)(v[0] << 6), h[3] = (uint16_t)(v[3] << 6); }
      break;
    }
    case 92: ((uint32_t *)p)[x] = tm_to_small(c.x, 6) | tm_to_small(c.y, 6) << 11 | tm_to_small(c.z, 5) << 22; break;
  }
}
// A pixel as four numbers. Formats are MTLPixelFormat.
__attribute__((always_inline)) inline float4 tm_load(const uint8_t *p, uint32_t format, int x) {
  switch (format) {
    case 80: p += x * 4; return {tm_un8(p[2]), tm_un8(p[1]), tm_un8(p[0]), tm_un8(p[3])};
    case 70: p += x * 4; return {tm_un8(p[0]), tm_un8(p[1]), tm_un8(p[2]), tm_un8(p[3])};
    case 81: p += x * 4; return {tm_from_srgb[p[2]], tm_from_srgb[p[1]], tm_from_srgb[p[0]], tm_un8(p[3])};
    case 71: p += x * 4; return {tm_from_srgb[p[0]], tm_from_srgb[p[1]], tm_from_srgb[p[2]], tm_un8(p[3])};
    case 1: return {0, 0, 0, tm_un8(p[x])};
    case 10: return {tm_un8(p[x]), 0, 0, 1};
    case 11: return {tm_from_srgb[p[x]], 0, 0, 1};
    case 30: p += x * 2; return {tm_un8(p[0]), tm_un8(p[1]), 0, 1};
    case 25: return {tm_from_half(((const uint16_t *)p)[x]), 0, 0, 1};
    case 65: { const uint16_t *h = (const uint16_t *)p + x * 2; return {tm_from_half(h[0]), tm_from_half(h[1]), 0, 1}; }
    case 115: { const uint16_t *h = (const uint16_t *)p + x * 4; return {tm_from_half(h[0]), tm_from_half(h[1]), tm_from_half(h[2]), tm_from_half(h[3])}; }
    case 55: case 252: return {((const float *)p)[x], 0, 0, 1};
    case 105: { const float *f = (const float *)p + x * 2; return {f[0], f[1], 0, 1}; }
    case 125: { const float *f = (const float *)p + x * 4; return {f[0], f[1], f[2], f[3]}; }
    default: return tm_load_other(p, format, x);
  }
}
__attribute__((always_inline)) inline void tm_store(uint8_t *p, uint32_t format, int x, float4 c) {
  switch (format) {
    case 80: p += x * 4; p[0] = tm_to8(c.z), p[1] = tm_to8(c.y), p[2] = tm_to8(c.x), p[3] = tm_to8(c.w); break;
    case 70: p += x * 4; p[0] = tm_to8(c.x), p[1] = tm_to8(c.y), p[2] = tm_to8(c.z), p[3] = tm_to8(c.w); break;
    case 81: p += x * 4; p[0] = tm_to8(tm_to_srgb(c.z)), p[1] = tm_to8(tm_to_srgb(c.y)), p[2] = tm_to8(tm_to_srgb(c.x)), p[3] = tm_to8(c.w); break;
    case 71: p += x * 4; p[0] = tm_to8(tm_to_srgb(c.x)), p[1] = tm_to8(tm_to_srgb(c.y)), p[2] = tm_to8(tm_to_srgb(c.z)), p[3] = tm_to8(c.w); break;
    case 1: p[x] = tm_to8(c.w); break;
    case 10: p[x] = tm_to8(c.x); break;
    case 11: p[x] = tm_to8(tm_to_srgb(c.x)); break;
    case 30: p += x * 2; p[0] = tm_to8(c.x), p[1] = tm_to8(c.y); break;
    case 25: ((uint16_t *)p)[x] = tm_to_half(c.x); break;
    case 65: { uint16_t *h = (uint16_t *)p + x * 2; h[0] = tm_to_half(c.x), h[1] = tm_to_half(c.y); break; }
    case 115: { uint16_t *h = (uint16_t *)p + x * 4; h[0] = tm_to_half(c.x), h[1] = tm_to_half(c.y), h[2] = tm_to_half(c.z), h[3] = tm_to_half(c.w); break; }
    case 55: case 252: ((float *)p)[x] = c.x; break;
    case 105: { float *f = (float *)p + x * 2; f[0] = c.x, f[1] = c.y; break; }
    case 125: { float *f = (float *)p + x * 4; f[0] = c.x, f[1] = c.y, f[2] = c.z, f[3] = c.w; break; }
    default: tm_store_other(p, format, x, c);
  }
}
// The row or column that an address mode picks, or -1 for the border.
inline int tm_wrap(int i, int n, uint8_t mode) {
  if ((unsigned)i < (unsigned)n) return i;
  switch (mode) {
    case 0: return i < 0 ? 0 : n - 1;
    case 1: i = i < 0 ? -1 - i : i; return i < n ? i : n - 1;
    case 2: i %= n; return i < 0 ? i + n : i;
    case 3: i %= 2 * n; if (i < 0) i += 2 * n; return i < n ? i : 2 * n - 1 - i;
    default: return -1;
  }
}
static float4 tm_sample(const TMTexture *t, const TMSampler &s, float2 at, float lod);

#include "tapsim_metal_textures.h"
#include "tapsim_metal_more.h"
template <class A, class B> inline auto divide(const A &a, const B &b) { return a / b; }
#define TM_PART tm_traits
#define TM_VEC vec
#define TM_FLOATING(T) __is_floating_point(T)
#define TM_INTEGRAL(T) __is_integral(T)
#include "tapsim_metal_traits.h"
#undef TM_PART
#undef TM_VEC
#undef TM_FLOATING
#undef TM_INTEGRAL
namespace fast { using namespace metal; }
namespace precise { using namespace metal; }
}  // namespace metal
namespace SwiftUI {
struct Layer {
  metal::texture2d<half> tex;
  float2 origin;
  float scale;
  half4 sample(float2 p) const { return metal::tm_sample(tex.t, TMSampler{.s = 4, .t = 4, .mag = 1, .min = 1, .pixels = 1}, p * scale + origin, 0); }
};
}  // namespace SwiftUI

// What metalc's wrappers use
template <class T> inline T tm_value(const TMValue &v) { T o; __builtin_memcpy(&o, v.data, sizeof(T) < 16 ? sizeof(T) : 16); return o; }
struct tm_reference { void *p; template <class T> operator T &() const { return *(T *)p; } };
struct tm_pointer { void *p; template <class T> operator T *() const { return (T *)p; } };
struct tm_texture_argument { const TMTexture *t; template <class X, class = typename X::tm_is_texture> operator X() const { X x; x.t = t; return x; } };
struct tm_textures_argument { const TMTexture *const *t; template <class X, size_t N> operator metal::array<X, N>() const { metal::array<X, N> all; for (size_t i = 0; i < N; i++) all[i].t = t[i]; return all; } };
struct tm_samplers_argument { const TMSampler *const *s; template <size_t N> operator metal::array<metal::sampler, N>() const { metal::array<metal::sampler, N> all; for (size_t i = 0; i < N; i++) all[i] = s[i] ? metal::sampler(*s[i]) : metal::sampler(); return all; } };
struct tm_index {
  uint32_t v[3];
  operator uint() const { return v[0]; }
  operator ushort() const { return (ushort)v[0]; }
  operator int() const { return (int)v[0]; }
  operator uint2() const { return {v[0], v[1]}; }
  operator uint3() const { return {v[0], v[1], v[2]}; }
  operator ushort2() const { return {(ushort)v[0], (ushort)v[1]}; }
  operator ushort3() const { return {(ushort)v[0], (ushort)v[1], (ushort)v[2]}; }
};
template <class T> __attribute__((always_inline)) inline T tm_blend(const T &a, const T &b, const T &c, const float *w) { return a * w[0] + b * w[1] + c * w[2]; }
template <class T> inline float4 tm_color(const T &v) {
  float4 c = {0, 0, 0, 1};
  if constexpr (tm_traits<T>::N == 1) c.x = (float)v;
  else for (int i = 0; i < tm_traits<T>::N; i++) c[i] = (float)v[i];
  return c;
}
// Integers come as integers.
template <class T> inline T tm_attribute(const float *f) { T o; typedef typename tm_traits<T>::T E; auto v = [f] { if constexpr ((E)0.5f == (E)0) return (const int *)f; else return f; }(); if constexpr (tm_traits<T>::N == 1) o = (T)v[0]; else for (int i = 0; i < tm_traits<T>::N; i++) o[i] = (typename tm_traits<T>::T)v[i]; return o; }
alignas(16) static unsigned char tm_nothing[4096];  // stands for buffers that aren't set
struct tm_memory {  // threadgroup memory given by the app
  void *p = nullptr;
  size_t n = 0;
  void fit(size_t size) { if (size > n) { __builtin_free(p); n = size; if (posix_memalign(&p, 64, size)) p = nullptr; } }
  ~tm_memory() { __builtin_free(p); }
};
