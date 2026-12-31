// Less common parts of Metal's shading language. Included by tapsim_metal_stdlib.h, inside namespace metal.
#pragma once
typedef __SIZE_TYPE__ size_t;
typedef __PTRDIFF_TYPE__ ptrdiff_t;
typedef __INT32_TYPE__ int32_t;
typedef __UINT32_TYPE__ uint32_t;
typedef __INT16_TYPE__ int16_t;
typedef __UINT16_TYPE__ uint16_t;

template <class T, size_t N> struct array {
  T v[N];
  T &operator[](size_t i) { return v[i]; }
  const T &operator[](size_t i) const { return v[i]; }
  constexpr size_t size() const { return N; }
  T *begin() { return v; }
  T *end() { return v + N; }
  const T *begin() const { return v; }
  const T *end() const { return v + N; }
};
template <class T> struct array_ref {
  const T *v;
  size_t n;
  const T &operator[](size_t i) const { return v[i]; }
  size_t size() const { return n; }
};

// Atomic values
enum memory_order { memory_order_relaxed };
template <class T> struct atomic { T v; };
typedef atomic<int> atomic_int;
typedef atomic<uint> atomic_uint;
typedef atomic<bool> atomic_bool;
typedef atomic<float> atomic_float;
template <class T> void atomic_store_explicit(volatile atomic<T> *o, T d, memory_order) { __atomic_store((T *)&o->v, &d, __ATOMIC_RELAXED); }
template <class T, class U> void atomic_store_explicit(volatile atomic<T> *o, U d, memory_order m) { atomic_store_explicit(o, (T)d, m); }
template <class T> T atomic_load_explicit(const volatile atomic<T> *o, memory_order) { T d; __atomic_load((T *)&o->v, &d, __ATOMIC_RELAXED); return d; }
template <class T, class U> T atomic_exchange_explicit(volatile atomic<T> *o, U d, memory_order) { T a = (T)d, b; __atomic_exchange((T *)&o->v, &a, &b, __ATOMIC_RELAXED); return b; }
template <class T, class U> bool atomic_compare_exchange_weak_explicit(volatile atomic<T> *o, T *e, U d, memory_order, memory_order) { T a = (T)d; return __atomic_compare_exchange((T *)&o->v, e, &a, true, __ATOMIC_RELAXED, __ATOMIC_RELAXED); }
template <class T, class F> T tm_change(volatile atomic<T> *o, F f) {
  T old, now;
  __atomic_load((T *)&o->v, &old, __ATOMIC_RELAXED);
  do now = f(old); while (!__atomic_compare_exchange((T *)&o->v, &old, &now, true, __ATOMIC_RELAXED, __ATOMIC_RELAXED));
  return old;
}
#define TM_ATOMIC(NAME, EXPRESSION) template <class T, class U> T atomic_fetch_##NAME##_explicit(volatile atomic<T> *o, U given, memory_order) { T b = (T)given; return tm_change(o, [b](T a) -> T { return EXPRESSION; }); }
TM_ATOMIC(add, a + b) TM_ATOMIC(sub, a - b) TM_ATOMIC(min, a < b ? a : b) TM_ATOMIC(max, a > b ? a : b) TM_ATOMIC(and, a & b) TM_ATOMIC(or, a | b) TM_ATOMIC(xor, a ^ b)

// One thread is a whole SIMD group here, and a whole quad group. So what a group works out together is the thread's own value.
enum class simd_shuffle_none {};
#define TM_GROUP(P) \
  template <class T> T P##_sum(T a) { return a; } template <class T> T P##_product(T a) { return a; } template <class T> T P##_min(T a) { return a; } template <class T> T P##_max(T a) { return a; } \
  template <class T> T P##_and(T a) { return a; } template <class T> T P##_or(T a) { return a; } template <class T> T P##_xor(T a) { return a; } inline bool P##_all(bool a) { return a; } inline bool P##_any(bool a) { return a; } \
  template <class T> T P##_broadcast(T a, ushort) { return a; } template <class T> T P##_broadcast_first(T a) { return a; } template <class T> T P##_shuffle(T a, ushort) { return a; } \
  template <class T> T P##_shuffle_up(T a, ushort) { return a; } template <class T> T P##_shuffle_down(T a, ushort) { return a; } inline bool P##_is_first() { return true; } inline bool P##_is_helper_thread() { return false; } \
  template <class T> T P##_prefix_exclusive_sum(T) { return T(0); } template <class T> T P##_prefix_inclusive_sum(T a) { return a; }
TM_GROUP(simd) TM_GROUP(quad)
inline void simdgroup_barrier(mem_flags) {}
inline void threadgroup_barrier(mem_flags f, int) { threadgroup_barrier(f); }
inline mem_flags operator|(mem_flags a, mem_flags) { return a; }

// Integers and bits
#define TM_EACH(V, NAME, EXPRESSION) inline V NAME(V a) { V o; for (int i = 0; i < TM_N(V); i++) o[i] = (tm_traits<V>::T)NAME((EXPRESSION)a[i]); return o; }
#define TM_BITS(V) TM_EACH(V, popcount, uint) TM_EACH(V, clz, uint) TM_EACH(V, ctz, uint) TM_EACH(V, reverse_bits, uint)
TM_BITS(uint2) TM_BITS(uint3) TM_BITS(uint4)
inline uint mulhi(uint a, uint b) { return (uint)((uint64_t)a * b >> 32); }
inline int mulhi(int a, int b) { return (int)((int64_t)a * b >> 32); }
template <class T> T extract_bits(T v, uint at, uint n) { return n == 0 ? (T)0 : n >= 32 ? v : (T)((v << (32 - at - n)) >> (32 - n)); }
template <class T> T insert_bits(T a, T b, uint at, uint n) { uint m = n >= 32 ? ~0u : ((1u << n) - 1) << at; return (T)(((uint)a & ~m) | ((uint)b << at & m)); }
inline uint rotate(uint v, uint n) { n &= 31; return n ? v << n | v >> (32 - n) : v; }
inline uint absdiff(int a, int b) { return a > b ? (uint)a - (uint)b : (uint)b - (uint)a; }
inline uint absdiff(uint a, uint b) { return a > b ? a - b : b - a; }
template <class T> T addsat(T a, T b) { T o; return __builtin_add_overflow(a, b, &o) ? (T)(a > 0 ? ~(T)0 ^ ((T)-1 < (T)0 ? (T)1 << (sizeof(T) * 8 - 1) : (T)0) : (T)1 << (sizeof(T) * 8 - 1)) : o; }
template <class T> T subsat(T a, T b) { T o; return __builtin_sub_overflow(a, b, &o) ? ((T)-1 < (T)0 ? (a < 0 ? (T)1 << (sizeof(T) * 8 - 1) : ~((T)1 << (sizeof(T) * 8 - 1))) : (T)0) : o; }
template <class T> T mad24(T a, T b, T c) { return a * b + c; }
template <class T> T mul24(T a, T b) { return a * b; }

// Numbers
#define TM_MORE(V) \
  inline V min3(V a, V b, V c) { return min(min(a, b), c); } inline V max3(V a, V b, V c) { return max(max(a, b), c); } \
  inline V median3(V a, V b, V c) { return max(min(a, b), min(max(a, b), c)); } \
  inline V fmin3(V a, V b, V c) { return min3(a, b, c); } inline V fmax3(V a, V b, V c) { return max3(a, b, c); } inline V fmedian3(V a, V b, V c) { return median3(a, b, c); } \
  inline V fdim(V a, V b) { return max(a - b, (V)0.f); } inline V sinpi(V a) { return sin(a * M_PI_F); } inline V cospi(V a) { return cos(a * M_PI_F); } inline V tanpi(V a) { return tan(a * M_PI_F); }
TM_MORE(float2) TM_MORE(float3) TM_MORE(float4)
inline float median3(float a, float b, float c) { return max(min(a, b), min(max(a, b), c)); }
inline float fmin3(float a, float b, float c) { return min3(a, b, c); }
inline float fmax3(float a, float b, float c) { return max3(a, b, c); }
inline float fmedian3(float a, float b, float c) { return median3(a, b, c); }
inline float fdim(float a, float b) { return a > b ? a - b : 0; }
inline float sinpi(float a) { return sin(a * M_PI_F); }
inline float cospi(float a) { return cos(a * M_PI_F); }
inline float tanpi(float a) { return tan(a * M_PI_F); }
inline float ldexp(float a, int n) { return __builtin_ldexpf(a, n); }
inline float frexp(float a, int &n) { return __builtin_frexpf(a, &n); }
inline int ilogb(float a) { return __builtin_ilogbf(a); }
inline float nextafter(float a, float b) { return __builtin_nextafterf(a, b); }
inline bool isnormal(float a) { uint e = as_type<uint>(a) >> 23 & 255; return e && e != 255; }
inline bool signbit(float a) { return as_type<uint>(a) >> 31; }
#define TM_TEST(V, I) inline I isnan(V a) { I o; for (int i = 0; i < TM_N(V); i++) o[i] = isnan((float)a[i]) ? -1 : 0; return o; } inline I isinf(V a) { I o; for (int i = 0; i < TM_N(V); i++) o[i] = isinf((float)a[i]) ? -1 : 0; return o; } \
  inline I isfinite(V a) { I o; for (int i = 0; i < TM_N(V); i++) o[i] = isfinite((float)a[i]) ? -1 : 0; return o; }
TM_TEST(float2, int2) TM_TEST(float3, int3) TM_TEST(float4, int4)
inline float dot(int2 a, int2 b) { return a.x * b.x + a.y * b.y; }
inline float norm(float a) { return __builtin_fabsf(a); }

// Colours in one number
inline float4 unpack_unorm4x8_to_float(uint v) { return {(v & 255) / 255.f, (v >> 8 & 255) / 255.f, (v >> 16 & 255) / 255.f, (v >> 24) / 255.f}; }
inline float4 unpack_unorm4x8_srgb_to_float(uint v) { return {tm_from_srgb[v & 255], tm_from_srgb[v >> 8 & 255], tm_from_srgb[v >> 16 & 255], (v >> 24) / 255.f}; }
inline float4 unpack_snorm4x8_to_float(uint v) { float4 c; for (int i = 0; i < 4; i++) c[i] = __builtin_fmaxf((signed char)(v >> i * 8) / 127.f, -1); return c; }
inline float2 unpack_unorm2x16_to_float(uint v) { return {(v & 65535) / 65535.f, (v >> 16) / 65535.f}; }
inline float2 unpack_snorm2x16_to_float(uint v) { return {__builtin_fmaxf((short)v / 32767.f, -1), __builtin_fmaxf((short)(v >> 16) / 32767.f, -1)}; }
inline float4 unpack_unorm10a2_to_float(uint v) { return {(v & 1023) / 1023.f, (v >> 10 & 1023) / 1023.f, (v >> 20 & 1023) / 1023.f, (v >> 30) / 3.f}; }
inline float3 unpack_unorm565_to_float(ushort v) { return {(v & 31) / 31.f, (v >> 5 & 63) / 63.f, (v >> 11) / 31.f}; }
inline half4 unpack_unorm4x8_to_half(uint v) { return unpack_unorm4x8_to_float(v); }
inline half4 unpack_unorm4x8_srgb_to_half(uint v) { return unpack_unorm4x8_srgb_to_float(v); }
inline uint pack_float_to_unorm4x8(float4 c) { return tm_bits(c.x, 255) | tm_bits(c.y, 255) << 8 | tm_bits(c.z, 255) << 16 | tm_bits(c.w, 255) << 24; }
inline uint pack_half_to_unorm4x8(half4 c) { return pack_float_to_unorm4x8(c); }
inline uint pack_float_to_srgb_unorm4x8(float4 c) { return pack_float_to_unorm4x8(float4{tm_to_srgb(c.x), tm_to_srgb(c.y), tm_to_srgb(c.z), c.w}); }
inline uint pack_float_to_unorm10a2(float4 c) { return tm_bits(c.x, 1023) | tm_bits(c.y, 1023) << 10 | tm_bits(c.z, 1023) << 20 | tm_bits(c.w, 3) << 30; }
inline uint pack_float_to_unorm2x16(float2 c) { return tm_bits(c.x, 65535) | tm_bits(c.y, 65535) << 16; }
inline uint pack_float_to_snorm2x16(float2 c) { uint o = 0; for (int i = 0; i < 2; i++) o |= (uint)(ushort)(short)__builtin_rintf(__builtin_fminf(__builtin_fmaxf(c[i], -1), 1) * 32767) << i * 16; return o; }

}  // namespace metal

#if !__is_identifier(__declspec)  // compiled with -fdeclspec, as metalc does
// `half` where buffers hold it: 16 bits each. Reading gives the plain type, which is a float.
struct tm_half {
  uint16_t v;
  typedef float tm_plain;
  tm_half() = default;
  tm_half(float f) : v(metal::tm_to_half(f)) {}
  operator float() const { return metal::tm_from_half(v); }
  tm_half &operator+=(float f) { return *this = *this + f; }
  tm_half &operator-=(float f) { return *this = *this - f; }
  tm_half &operator*=(float f) { return *this = *this * f; }
  tm_half &operator/=(float f) { return *this = *this / f; }
};
template <> struct tm_element<tm_half> { typedef float type; };
#define TM_P1(NAME, I) __declspec(property(get = tm_g##I, put = tm_p##I)) float NAME;
#define TM_G1(I) float tm_g##I() const { return v[I]; } void tm_p##I(float f) { v[I] = f; }
#define TM_P2(NAME, I, J) float2 tm_g_##NAME() const { return {(float)v[I], (float)v[J]}; } void tm_p_##NAME(float2 f) { v[I] = f.x, v[J] = f.y; } __declspec(property(get = tm_g_##NAME, put = tm_p_##NAME)) float2 NAME;
#define TM_P3(NAME, I, J, K) float3 tm_g_##NAME() const { return {(float)v[I], (float)v[J], (float)v[K]}; } void tm_p_##NAME(float3 f) { v[I] = f.x, v[J] = f.y, v[K] = f.z; } __declspec(property(get = tm_g_##NAME, put = tm_p_##NAME)) float3 NAME;
#define TM_P4(NAME, I, J, K, L) float4 tm_g_##NAME() const { return {(float)v[I], (float)v[J], (float)v[K], (float)v[L]}; } __declspec(property(get = tm_g_##NAME)) float4 NAME;
#define TM_STORED(NAME, V, N, M, ALIGN, MEMBERS) \
  struct alignas(ALIGN) NAME { \
    tm_half v[M]; \
    NAME() = default; \
    NAME(V a) { for (int i = 0; i < N; i++) v[i] = a[i]; } \
    explicit NAME(float a) { for (int i = 0; i < N; i++) v[i] = a; } \
    operator V() const { V a; for (int i = 0; i < N; i++) a[i] = v[i]; return a; } \
    tm_half &operator[](int i) { return v[i]; } \
    float operator[](int i) const { return v[i]; } \
    template <class T> NAME &operator+=(const T &b) { return *this = (V)*this + b; } \
    template <class T> NAME &operator-=(const T &b) { return *this = (V)*this - b; } \
    template <class T> NAME &operator*=(const T &b) { return *this = (V)*this * b; } \
    template <class T> NAME &operator/=(const T &b) { return *this = (V)*this / b; } \
    typedef V tm_plain; \
    MEMBERS \
  };
#define TM_M2 TM_G1(0) TM_G1(1) TM_P1(x, 0) TM_P1(y, 1) TM_P1(r, 0) TM_P1(g, 1) TM_P2(xy, 0, 1) TM_P2(yx, 1, 0) TM_P2(rg, 0, 1)
#define TM_M3 TM_M2 TM_G1(2) TM_P1(z, 2) TM_P1(b, 2) TM_P2(yz, 1, 2) TM_P2(xz, 0, 2) TM_P2(gb, 1, 2) TM_P3(xyz, 0, 1, 2) TM_P3(rgb, 0, 1, 2) TM_P3(zyx, 2, 1, 0) TM_P3(bgr, 2, 1, 0)
#define TM_M4 TM_M3 TM_G1(3) TM_P1(w, 3) TM_P1(a, 3) TM_P2(zw, 2, 3) TM_P2(ba, 2, 3) TM_P3(yzw, 1, 2, 3) TM_P4(xyzw, 0, 1, 2, 3) TM_P4(rgba, 0, 1, 2, 3) TM_P4(bgra, 2, 1, 0, 3)
TM_STORED(tm_half2, float2, 2, 2, 4, TM_M2) TM_STORED(tm_half3, float3, 3, 4, 8, TM_M3) TM_STORED(tm_half4, float4, 4, 4, 8, TM_M4)
TM_STORED(tm_packed_half2, float2, 2, 2, 2, TM_M2) TM_STORED(tm_packed_half3, float3, 3, 3, 2, TM_M3) TM_STORED(tm_packed_half4, float4, 4, 4, 2, TM_M4)
#define TM_STORED_TRAITS(NAME, n) template <> struct tm_traits<NAME> { typedef float T; enum { N = n }; };
TM_STORED_TRAITS(tm_half2, 2) TM_STORED_TRAITS(tm_half3, 3) TM_STORED_TRAITS(tm_half4, 4) TM_STORED_TRAITS(tm_packed_half2, 2) TM_STORED_TRAITS(tm_packed_half3, 3) TM_STORED_TRAITS(tm_packed_half4, 4)
// Bools where buffers hold them: a byte each. Reading gives numbers that are 1 for true, as comparing does.
template <int N, int Align> struct alignas(Align) tm_bytes;
#define TM_STORED_BOOL(N, ...) \
  template <int Align> struct alignas(Align) tm_bytes<N, Align> { \
    bool __VA_ARGS__; \
    tm_bytes() = default; \
    tm_bytes(int##N a) { for (int i = 0; i < N; i++) (&x)[i] = a[i] != 0; } \
    operator int##N() const { return {__VA_ARGS__}; } \
    bool &operator[](int i) { return (&x)[i]; } \
    bool operator[](int i) const { return (&x)[i]; } \
  };
TM_STORED_BOOL(2, x, y) TM_STORED_BOOL(3, x, y, z) TM_STORED_BOOL(4, x, y, z, w)
template <int M, int A> struct tm_traits<tm_bytes<M, A>> { typedef int T; enum { N = M }; };
typedef tm_bytes<2, 2> tm_bool2; typedef tm_bytes<3, 4> tm_bool3; typedef tm_bytes<4, 4> tm_bool4;
typedef tm_bytes<2, 1> tm_packed_bool2; typedef tm_bytes<3, 1> tm_packed_bool3; typedef tm_bytes<4, 1> tm_packed_bool4;
// A stored value with a vector, or a stored vector with a number. Plain numbers and stored numbers work as they are.
template <class> using tm_void = void;
template <class T, class = void> struct tm_unstored { typedef T V; enum { stored = 0, wide = !__is_class(T) && (int)tm_traits<T>::N > 1 }; };
template <class T> struct tm_unstored<T, tm_void<typename T::tm_plain>> { typedef typename T::tm_plain V; enum { stored = 1, wide = (int)tm_traits<T>::N > 1 }; };
template <bool> struct tm_if {};
template <> struct tm_if<true> { typedef int yes; };
#define TM_STORED_OP(OP) template <class A, class B, class U = tm_unstored<A>, class W = tm_unstored<B>, typename tm_if<(U::stored || W::stored) && (U::wide || W::wide) && !(__is_class(A) && !U::stored) && !(__is_class(B) && !W::stored)>::yes = 0> \
  inline auto operator OP(const A &a, const B &b) { return (typename U::V)a OP (typename W::V)b; }
TM_STORED_OP(+) TM_STORED_OP(-) TM_STORED_OP(*) TM_STORED_OP(/)
template <int C, class V, class M> struct tm_half_matrix {
  V columns[C];
  operator M() const { M m; for (int c = 0; c < C; c++) m.columns[c] = columns[c]; return m; }
  tm_half_matrix() = default;
  tm_half_matrix(const M &m) { for (int c = 0; c < C; c++) columns[c] = m.columns[c]; }
  V &operator[](int c) { return columns[c]; }
  const V &operator[](int c) const { return columns[c]; }
};
typedef tm_half_matrix<2, tm_half2, float2x2> tm_half2x2;
typedef tm_half_matrix<3, tm_half3, float3x3> tm_half3x3;
typedef tm_half_matrix<4, tm_half4, float4x4> tm_half4x4;
typedef tm_half_matrix<4, tm_half3, float4x3> tm_half4x3;
typedef tm_half_matrix<3, tm_half4, float3x4> tm_half3x4;
#endif
namespace metal {
