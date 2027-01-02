// Metal's shading language with eight pixels in every number, for SwiftUI's shader effects, and for fragment and compute
// functions. metalc compiles each a second time with these types: `float` becomes F, `float3` becomes V<F, 3>, and so on.
// Where the pixels go different ways, metalc writes masks: tm_on says which of the eight take part (class Branches). What it
// can't write so stays an if, which gives up where the eight disagree (tm_apart): the ordinary version draws them then.
// What can't be written with these types doesn't compile, and metalc leaves it out.
#pragma once
#include "tapsim_metal_runtime.h"
#define TM_IN __attribute__((always_inline)) inline

extern "C" { extern __attribute__((visibility("hidden"))) thread_local bool tm_asked; }  // a derivative wants blocks of four by two
namespace wide {
constexpr int L = 8;
typedef float f8 __attribute__((ext_vector_type(8)));
typedef double d8 __attribute__((ext_vector_type(8)));
typedef int i8 __attribute__((ext_vector_type(8)));
typedef unsigned u8 __attribute__((ext_vector_type(8)));

#ifdef TM_TOGETHER
// A function that must not start over: where eight threads could part, it doesn't compile.
__attribute__((error("threads would part"))) void tm_part();
[[noreturn]] TM_IN void tm_apart() { tm_part(); __builtin_unreachable(); }
#else
[[noreturn]] TM_IN void tm_apart() { tm_leave(); }
#endif

template <class T> struct plain { static constexpr int is = 0; };
template <> struct plain<float> { static constexpr int is = 1, rank = 3; };
template <> struct plain<double> { static constexpr int is = 1, rank = 3; };
template <> struct plain<int> { static constexpr int is = 1, rank = 1; };
template <> struct plain<unsigned> { static constexpr int is = 1, rank = 2; };
template <> struct plain<bool> { static constexpr int is = 1, rank = 0; };
template <bool, class T = void> struct only {};
template <class T> struct only<true, T> { typedef T type; };

struct B; struct I; struct U;
struct F {
  f8 v;
  F() = default;
  TM_IN F(f8 a) : v(a) {}
  template <class T, class = typename only<plain<T>::is>::type> TM_IN F(T a) : v((float)a) {}
  TM_IN F(const I &); TM_IN F(const U &); TM_IN explicit F(const B &);
};
struct I {
  i8 v;
  I() = default;
  TM_IN I(i8 a) : v(a) {}
  template <class T, class = typename only<plain<T>::is>::type> TM_IN I(T a) : v((int)a) {}
  TM_IN explicit I(const F &a) : v(__builtin_convertvector(a.v, i8)) {}
  TM_IN I(const U &); TM_IN explicit I(const B &);
  TM_IN operator int() const { int a = v[0], same = -1; for (int i = 1; i < L; i++) same &= -(v[i] == a); if (!same) tm_apart(); return a; }
};
struct U {
  u8 v;
  U() = default;
  TM_IN U(u8 a) : v(a) {}
  template <class T, class = typename only<plain<T>::is>::type> TM_IN U(T a) : v((unsigned)a) {}
  TM_IN explicit U(const F &a) : v(__builtin_convertvector(a.v, u8)) {}
  TM_IN U(const I &a) : v((u8)a.v) {} TM_IN explicit U(const B &);
  TM_IN operator unsigned() const { return (unsigned)(int)I((i8)v); }
};
struct B {
  i8 v;  // -1 or 0
  B() = default;
  TM_IN B(i8 a) : v(a) {}
  TM_IN B(bool a) : v(a ? -1 : 0) {}
  TM_IN B(const I &a) : v(a.v != 0) {} TM_IN B(const U &a) : v((i8)(a.v != 0)) {} TM_IN explicit B(const F &a) : v((i8)(a.v != 0)) {}
  TM_IN bool any() const { return __builtin_reduce_or(v) != 0; }
  // Through operations that the compiler can work out ahead, so that it can unroll loops.
  TM_IN explicit operator bool() const { if (__builtin_reduce_and(v) != 0) return true; if (any()) tm_apart(); return false; }
};
TM_IN F::F(const I &a) : v(__builtin_convertvector(a.v, f8)) {}
TM_IN F::F(const U &a) : v(__builtin_convertvector(a.v, f8)) {}
TM_IN F::F(const B &a) : v(__builtin_convertvector(-a.v, f8)) {}
TM_IN I::I(const U &a) : v((i8)a.v) {}
TM_IN I::I(const B &a) : v(-a.v) {}
TM_IN U::U(const B &a) : v((u8)-a.v) {}

TM_IN f8 pick(i8 m, f8 a, f8 b) { return (f8)((m & (i8)a) | (~m & (i8)b)); }
TM_IN F pick(const B &m, const F &a, const F &b) { return pick(m.v, a.v, b.v); }
TM_IN I pick(const B &m, const I &a, const I &b) { return (m.v & a.v) | (~m.v & b.v); }
TM_IN U pick(const B &m, const U &a, const U &b) { return (u8)((m.v & (i8)a.v) | (~m.v & (i8)b.v)); }
TM_IN B pick(const B &m, const B &a, const B &b) { return (m.v & a.v) | (~m.v & b.v); }

// Numbers with fewer bits are ints and uints here. Only turning another number into one takes bits away.
template <class A> TM_IN I tm_short(const A &a) { return I(I(a).v << 16 >> 16); }
template <class A> TM_IN I tm_char(const A &a) { return I(I(a).v << 24 >> 24); }
template <class A> TM_IN U tm_ushort(const A &a) { return U(U(a).v & 0xffff); }
template <class A> TM_IN U tm_uchar(const A &a) { return U(U(a).v & 0xff); }
template <class E, int N> struct V;
template <class T, bool = __is_enum(T)> struct of { static constexpr int any = 0, wide = 0; };
template <class T> struct of<T, true> { typedef I E; static constexpr int any = 1, wide = 0, N = 1, rank = 1; };  // the values of an enum
template <> struct of<F> { typedef F E; static constexpr int any = 1, wide = 1, N = 1, rank = 3; };
template <> struct of<U> { typedef U E; static constexpr int any = 1, wide = 1, N = 1, rank = 2; };
template <> struct of<I> { typedef I E; static constexpr int any = 1, wide = 1, N = 1, rank = 1; };
template <> struct of<B> { typedef B E; static constexpr int any = 1, wide = 1, N = 1, rank = 0; };
template <> struct of<float> { typedef F E; static constexpr int any = 1, wide = 0, N = 1, rank = 3; };
template <> struct of<double> : of<float> {};
template <> struct of<unsigned> { typedef U E; static constexpr int any = 1, wide = 0, N = 1, rank = 2; };
template <> struct of<int> { typedef I E; static constexpr int any = 1, wide = 0, N = 1, rank = 1; };
template <> struct of<bool> { typedef B E; static constexpr int any = 1, wide = 0, N = 1, rank = 0; };
template <class T, int K> struct of<V<T, K>> { typedef T E; static constexpr int any = 1, wide = 1, N = K, rank = of<T>::rank; };
template <int R> struct ranked;
template <> struct ranked<0> { typedef B E; }; template <> struct ranked<1> { typedef I E; };
template <> struct ranked<2> { typedef U E; }; template <> struct ranked<3> { typedef F E; };
template <class E, int N> struct sized { typedef V<E, N> T; };
template <class E> struct sized<E, 1> { typedef E T; };
constexpr int most(int a) { return a; }
template <class... A> constexpr int most(int a, A... b) { int c = most(b...); return a > c ? a : c; }
// What several operands have in common: the higher type and the most components
template <class... A> struct both { typedef typename ranked<most(of<A>::rank...)>::E E; static constexpr int N = most(of<A>::N...); typedef typename sized<E, N>::T T; typedef typename sized<B, N>::T M; };
template <class E, class A> TM_IN E at(const A &a, int i) {
  if constexpr (of<A>::N == 1) return E(a);
  else return E(a.v[i]);
}
template <class R, class A> TM_IN void put(R &r, int i, const A &a) {
  if constexpr (of<R>::N == 1) r = a;
  else r.v[i] = a;
}
template <class E, int N, int... K> struct Ref {
  V<E, N> &to;
  template <class A> TM_IN Ref &operator=(const A &a) { const int k[] = {K...}; E t[sizeof...(K)]; for (int i = 0; i < (int)sizeof...(K); i++) t[i] = at<E>(a, i); for (int i = 0; i < (int)sizeof...(K); i++) to.v[k[i]] = t[i]; return *this; }
  template <class A> TM_IN Ref &operator+=(const A &a) { return *this = to.template tm_s<K...>() + a; }
  template <class A> TM_IN Ref &operator-=(const A &a) { return *this = to.template tm_s<K...>() - a; }
  template <class A> TM_IN Ref &operator*=(const A &a) { return *this = to.template tm_s<K...>() * a; }
  template <class A> TM_IN Ref &operator/=(const A &a) { return *this = to.template tm_s<K...>() / a; }
};
#define TM_BODY(COUNT) \
  V() = default; \
  template <class A, class = typename only<of<A>::any && of<A>::N == 1>::type> TM_IN V(const A &a) { for (int i = 0; i < COUNT; i++) v[i] = E(a); } \
  template <int... K> TM_IN V<E, sizeof...(K)> tm_s() const { V<E, sizeof...(K)> o; int n = 0; ((o.v[n++] = v[K]), ...); return o; } \
  template <int... K> TM_IN Ref<E, COUNT, K...> tm_ref() { return {*this}; } \
  TM_IN E &operator[](int i) { return v[i]; } \
  TM_IN const E &operator[](int i) const { return v[i]; }
template <class E> struct V<E, 2> { union { E v[2]; struct { E x, y; }; struct { E r, g; }; }; TM_BODY(2) TM_IN V(const E &a, const E &b) { x = a, y = b; } };
template <class E> struct V<E, 3> { union { E v[3]; struct { E x, y, z; }; struct { E r, g, b; }; }; TM_BODY(3) TM_IN V(const E &a, const E &b, const E &c) { x = a, y = b, z = c; } };
template <class E> struct V<E, 4> { union { E v[4]; struct { E x, y, z, w; }; struct { E r, g, b, a; }; }; TM_BODY(4) TM_IN V(const E &a, const E &b, const E &c, const E &d) { x = a, y = b, z = c, w = d; } };
template <class A, bool = of<A>::any != 0> struct part { typedef A T; static constexpr int N = 1; };
template <class A> struct part<A, true> { typedef typename of<A>::E T; static constexpr int N = of<A>::N; };
#define TM_PART part
#define TM_VEC V
#define TM_FLOATING(A) (of<A>::any && part<A>::N == 1 && __is_same(typename part<A>::T, F))
#define TM_INTEGRAL(A) (__is_integral(A) || (of<A>::any && part<A>::N == 1 && !__is_same(typename part<A>::T, F)))
#include "tapsim_metal_traits.h"
#undef TM_PART
#undef TM_VEC
#undef TM_FLOATING
#undef TM_INTEGRAL

#define TM_WHEN(...) class = typename only<(__VA_ARGS__)>::type
#define TM_OP(OP, LEAST) \
  template <class A, class C, TM_WHEN(of<A>::any && of<C>::any && (of<A>::wide || of<C>::wide))> TM_IN auto operator OP(const A &a, const C &b) { \
    typedef typename ranked<most(LEAST, of<A>::rank, of<C>::rank)>::E E; typename sized<E, both<A, C>::N>::T o; \
    for (int i = 0; i < both<A, C>::N; i++) put(o, i, E(at<E>(a, i).v OP at<E>(b, i).v)); return o; } \
  template <class A, class C, TM_WHEN(of<A>::wide && of<C>::any)> TM_IN A &operator OP##=(A &a, const C &b) { typedef typename of<A>::E E; auto t = a OP b; for (int i = 0; i < of<A>::N; i++) put(a, i, E(at<typename of<decltype(t)>::E>(t, i))); return a; }
TM_OP(+, 1) TM_OP(-, 1) TM_OP(*, 1) TM_OP(/, 1) TM_OP(%, 1) TM_OP(<<, 1) TM_OP(>>, 1)
TM_OP(&, 0) TM_OP(|, 0) TM_OP(^, 0)
#define TM_CMP(OP) \
  template <class A, class C, TM_WHEN(of<A>::any && of<C>::any && (of<A>::wide || of<C>::wide))> TM_IN auto operator OP(const A &a, const C &b) { \
    typedef typename both<A, C>::E E; typename both<A, C>::M o; for (int i = 0; i < both<A, C>::N; i++) put(o, i, B((i8)(at<E>(a, i).v OP at<E>(b, i).v))); return o; }
TM_CMP(<) TM_CMP(>) TM_CMP(<=) TM_CMP(>=) TM_CMP(==) TM_CMP(!=)
// Both sides are worked out, as nothing in a shader minds.
template <class A> TM_IN B truth(const A &a);
template <class A, class C, TM_WHEN(of<A>::any && of<C>::any && of<A>::N == 1 && of<C>::N == 1 && (of<A>::wide || of<C>::wide))> TM_IN B operator&&(const A &a, const C &b) { return truth(a).v & truth(b).v; }
template <class A, class C, TM_WHEN(of<A>::any && of<C>::any && of<A>::N == 1 && of<C>::N == 1 && (of<A>::wide || of<C>::wide))> TM_IN B operator||(const A &a, const C &b) { return truth(a).v | truth(b).v; }
template <class A> TM_IN B truth(const A &a) { typedef typename of<A>::E E; if constexpr (of<A>::rank == 0) return B(a); else return a != E(0); }
template <class A, TM_WHEN(of<A>::wide)> TM_IN typename both<A>::M operator!(const A &a) { typename both<A>::M o; for (int i = 0; i < of<A>::N; i++) put(o, i, B(~truth(at<typename of<A>::E>(a, i)).v)); return o; }
template <class A, TM_WHEN(of<A>::wide && of<A>::rank > 0)> TM_IN A operator-(const A &a) { typedef typename of<A>::E E; A o; for (int i = 0; i < of<A>::N; i++) put(o, i, E(-at<E>(a, i).v)); return o; }
template <class A, TM_WHEN(of<A>::wide)> TM_IN A operator+(const A &a) { return a; }
template <class A, TM_WHEN(of<A>::wide && of<A>::rank < 3)> TM_IN A operator~(const A &a) { typedef typename of<A>::E E; A o; for (int i = 0; i < of<A>::N; i++) put(o, i, E(~at<E>(a, i).v)); return o; }
template <class A, TM_WHEN(of<A>::wide)> TM_IN A &operator++(A &a) { return a += 1; }
template <class A, TM_WHEN(of<A>::wide)> TM_IN A operator++(A &a, int) { A t = a; a += 1; return t; }
template <class A, TM_WHEN(of<A>::wide)> TM_IN A &operator--(A &a) { return a -= 1; }
template <class A, TM_WHEN(of<A>::wide)> TM_IN A operator--(A &a, int) { A t = a; a -= 1; return t; }

// float3(v.xy, 1)
template <class T, class... A> TM_IN T make(const A &...a) {
  typedef typename of<T>::E E;
  constexpr int N = of<T>::N, given = (0 + ... + (int)of<A>::N);
  static_assert(given == N || (sizeof...(A) == 1 && (given == 1 || given > N)), "wrong number of values for this vector");
  E t[(given > N ? given : N) + 1];
  int n = 0;
  ([&] { for (int i = 0; i < of<A>::N; i++) t[n++] = E(at<typename of<A>::E>(a, i)); }(), ...);
  T o;
  for (int i = 0; i < N; i++) o.v[i] = t[given == 1 ? 0 : i];
  return o;
}
template <class T> TM_IN T make() { return T(0); }

template <int C, int R> struct Mat {
  typedef V<F, R> K; typedef V<F, C> H;
  K columns[C];
  Mat() = default;
  template <class X> static TM_IN void add(F *t, int &n, const X &x) { for (int i = 0; i < of<X>::N; i++) t[n++] = at<F>(x, i); }
  TM_IN explicit Mat(float d) { for (int c = 0; c < C; c++) for (int r = 0; r < R; r++) columns[c].v[r] = c == r ? d : 0.f; }
  template <class A, class D, class... G> TM_IN Mat(const A &a, const D &d, const G &...g) {
    static_assert((int)of<A>::N + (int)of<D>::N + (0 + ... + (int)of<G>::N) == C * R, "wrong number of values for this matrix");
    F t[C * R]; int n = 0;
    add(t, n, a), add(t, n, d), (add(t, n, g), ...);
    for (int c = 0; c < C; c++) for (int r = 0; r < R; r++) columns[c].v[r] = t[c * R + r];
  }
  TM_IN K &operator[](int c) { return columns[c]; }
  TM_IN const K &operator[](int c) const { return columns[c]; }
  TM_IN friend K operator*(const Mat &m, const H &v) { K o = m.columns[0] * v.v[0]; for (int c = 1; c < C; c++) o += m.columns[c] * v.v[c]; return o; }
  TM_IN friend H operator*(const K &v, const Mat &m) { H o; for (int c = 0; c < C; c++) { F d = v.v[0] * m.columns[c].v[0]; for (int r = 1; r < R; r++) d += v.v[r] * m.columns[c].v[r]; o.v[c] = d; } return o; }
  TM_IN friend Mat operator*(const Mat &m, const F &s) { Mat o; for (int c = 0; c < C; c++) o.columns[c] = m.columns[c] * s; return o; }
  TM_IN friend Mat operator*(const F &s, const Mat &m) { return m * s; }
};
template <int C, int R, int K> TM_IN Mat<K, R> operator*(const Mat<C, R> &a, const Mat<K, C> &b) { Mat<K, R> o; for (int k = 0; k < K; k++) o.columns[k] = a * b.columns[k]; return o; }
// v *= m and p.xy *= m
template <class A, int C> TM_IN A &operator*=(A &a, const Mat<C, C> &m) { return a = a * m; }

// Functions of single numbers
TM_IN bool any_of(i8 m) { return B(m).any(); }
template <class G> TM_IN f8 lanes(f8 a, G g) { f8 o; for (int i = 0; i < L; i++) o[i] = g(a[i]); return o; }
template <class G> TM_IN f8 lanes(f8 a, f8 b, G g) { f8 o; for (int i = 0; i < L; i++) o[i] = g(a[i], b[i]); return o; }
// What is left of a after q half turns, exact as long as a is below 8192: q times each of the first two parts has no rounding.
TM_IN f8 less_turns(f8 a, f8 q) {
#pragma clang fp reassociate(off)
  a = a - q * 3.140625f;
  a = a - q * 9.67502593994140625e-4f;
  return a - q * 1.509957990978376432e-7f;
}
// Sine of a, or of a and a quarter turn. What is left is at most a quarter turn to each side, where one row of powers is enough
// (within 5e-9), and every other half turn changes the sign.
TM_IN f8 turn(f8 a, int quarter) {
  const f8 n = __builtin_elementwise_roundeven(quarter ? a * 0.318309886f - 0.5f : a * 0.318309886f), r = less_turns(a, quarter ? n + 0.5f : n), s = r * r;
  const f8 sine = r + r * s * (-1.6666657059e-1f + s * (8.3330163545e-3f + s * (-1.9806547039e-4f + s * 2.5999031133e-6f)));
  const i8 odd = (__builtin_convertvector(n, i8) + quarter) << 31;
  return (f8)((i8)sine ^ odd);
}
__attribute__((noinline)) static f8 far_sin(f8 a) { return lanes(a, [](float x) { return __builtin_sinf(x); }); }
__attribute__((noinline)) static f8 far_cos(f8 a) { return lanes(a, [](float x) { return __builtin_cosf(x); }); }
TM_IN f8 vabs(f8 a) { return (f8)((i8)a & 0x7fffffff); }
TM_IN f8 vmin(f8 a, f8 b) { return pick((i8)(a < b), a, b); }
TM_IN f8 vmax(f8 a, f8 b) { return pick((i8)(a > b), a, b); }
TM_IN f8 vsin(f8 a) { return __builtin_expect(any_of(vabs(a) > 8000), 0) ? far_sin(a) : turn(a, 0); }
TM_IN f8 vcos(f8 a) { return __builtin_expect(any_of(vabs(a) > 8000), 0) ? far_cos(a) : turn(a, 1); }
TM_IN f8 vfloor(f8 a) { return __builtin_elementwise_floor(a); }
TM_IN f8 vsqrt(f8 a) {
#ifdef __AVX__
  return (f8)__builtin_ia32_sqrtps256((__attribute__((vector_size(32))) float)a);
#else
  return lanes(a, [](float x) { return __builtin_sqrtf(x); });
#endif
}
TM_IN f8 vexp(f8 given) {
  const f8 a = vmin(vmax(given, -87.3f), 88.7f);
  const f8 n = __builtin_elementwise_roundeven(a * 1.44269504f);
  const f8 r = __builtin_convertvector(__builtin_convertvector(a, d8) - __builtin_convertvector(n, d8) * 0.6931471805599453, f8);
  const f8 p = 1 + r + r * r * (5.0000001201e-1f + r * (1.6666665459e-1f + r * (4.1665795894e-2f + r * (8.3334519073e-3f + r * (1.3981999507e-3f + r * 1.9875691500e-4f)))));
  // In two steps, as 2 to the 128th is no float
  const i8 e = __builtin_convertvector(n, i8), half = e >> 1;
  return pick((i8)(given == given), p * (f8)((half + 127) << 23) * (f8)((e - half + 127) << 23), given);
}
// For numbers above 0
TM_IN f8 vlog(f8 a) {
  const i8 small = (i8)(a < 1.17549435e-38f);
  a = pick(small, a * 0x1p25f, a);
  const i8 bits = (i8)a - 0x3f3504f3, e = bits >> 23;
  const f8 x = (f8)((bits & 0x7fffff) + 0x3f3504f3) - 1, z = x * x;
  const f8 n = __builtin_convertvector(e - (small & 25), f8);
  const f8 p = x * z * (3.3333331174e-1f + x * (-2.4999993993e-1f + x * (2.0000714765e-1f + x * (-1.6668057665e-1f + x * (1.4249322787e-1f + x * (-1.2420140846e-1f + x * (1.1676998740e-1f + x * (-1.1514610310e-1f + x * 7.0376836292e-2f))))))));
  return x + (p - z * 0.5f) + n * 0.693147181f;
}
__attribute__((noinline)) static f8 odd_pow(f8 a, f8 b) { return lanes(a, b, [](float x, float y) { return __builtin_powf(x, y); }); }
TM_IN f8 vlogany(f8 a) {
  const f8 none = pick((i8)(a == 0), (f8)0.f - __builtin_inff(), (f8)0.f + __builtin_nanf(""));
  return pick((i8)(a > 0), pick((i8)(a == __builtin_inff()), a, vlog(a)), none);
}
TM_IN f8 vpow(f8 a, f8 b) {
  if (__builtin_expect(any_of(a < 0), 0)) return odd_pow(a, b);
  const f8 of_nothing = pick((i8)(b > 0), (f8)0.f, pick((i8)(b == 0), (f8)1.f, (f8)0.f + __builtin_inff()));
  return pick((i8)(a == 0), of_nothing, pick((i8)(a == a), vexp(b * vlog(a)), a));
}
TM_IN f8 with_sign(f8 a, f8 sign) { return (f8)((i8)a | ((i8)sign & (int)0x80000000)); }
TM_IN f8 vtan(f8 a) { return vsin(a) / vcos(a); }
// From 0 to 1
TM_IN f8 atan_to_one(f8 a) {
  const i8 far = (i8)(a > 0.414213562f);
  const f8 x = pick(far, (a - 1) / (a + 1), a), z = x * x;
  return pick(far, (f8)0.785398163f, (f8)0.f) + (x + x * z * (-3.33329491539e-1f + z * (1.99777106478e-1f + z * (-1.38776856032e-1f + z * 8.05374449538e-2f))));
}
TM_IN f8 vatan(f8 a) {
  const f8 x = vabs(a);
  const i8 steep = (i8)(x > 1);
  const f8 r = atan_to_one(pick(steep, 1 / x, x));
  return with_sign(pick(steep, 1.57079633f - r, r), a);
}
__attribute__((noinline)) static f8 odd_atan2(f8 a, f8 b) { return lanes(a, b, [](float x, float y) { return __builtin_atan2f(x, y); }); }
TM_IN f8 vatan2(f8 a, f8 b) {
  const f8 y = vabs(a), x = vabs(b);
  const i8 steep = (i8)(y > x);
  const f8 low = pick(steep, x, y), high = pick(steep, y, x);
  if (__builtin_expect(any_of(~(i8)(x < __builtin_inff()) | ~(i8)(y < __builtin_inff())), 0)) return odd_atan2(a, b);
  f8 r = atan_to_one(pick((i8)(high == 0), (f8)0.f, low / high));
  r = pick(steep, 1.57079633f - r, r);
  return with_sign(pick((i8)b >> 31, 3.14159265f - r, r), a);
}
// From 0 to a half, and its square
TM_IN f8 asin_to_half(f8 x, f8 z) {
  return x + x * z * (1.6666752422e-1f + z * (7.4953002686e-2f + z * (4.5470025998e-2f + z * (2.4181311049e-2f + z * 4.2163199048e-2f))));
}
TM_IN f8 vasin(f8 a) {
  const f8 x = vabs(a);
  const i8 far = (i8)(x > 0.5f);
  const f8 z = pick(far, 0.5f * (1 - x), x * x), r = asin_to_half(pick(far, vsqrt(z), x), z);
  return with_sign(pick(far, 1.57079633f - 2 * r, r), a);
}
TM_IN f8 vacos(f8 a) {
  const f8 x = vabs(a);
  const i8 far = (i8)(x > 0.5f), below = (i8)(a < 0);
  const f8 z = pick(far, 0.5f * (1 - x), x * x), r = asin_to_half(pick(far, vsqrt(z), x), z);
  return pick(far, pick(below, 3.14159265f - 2 * r, 2 * r), 1.57079633f - pick(below, -r, r));
}
TM_IN f8 vsinh(f8 a) {
  const f8 x = vabs(a), z = x * x, e = vexp(x), near = x + x * z * (1.66667160211e-1f + z * (8.33028376239e-3f + z * 2.03721912945e-4f));
  return pick((i8)(a == a), with_sign(pick((i8)(x > 1), 0.5f * e - 0.5f / e, near), a), a);
}
TM_IN f8 vcosh(f8 a) { const f8 e = vexp(vabs(a)); return pick((i8)(a == a), 0.5f * e + 0.5f / e, a); }
TM_IN f8 vtanh(f8 a) {
  const f8 x = vabs(a), z = x * x;
  const f8 near = x + x * z * (-3.33332819422e-1f + z * (1.33314422036e-1f + z * (-5.37397155531e-2f + z * (2.06390887954e-2f + z * -5.70498872745e-3f))));
  return pick((i8)(a == a), with_sign(pick((i8)(x > 0.625f), 1 - 2 / (1 + vexp(2 * x)), near), a), a);
}
__attribute__((noinline)) static f8 odd_fmod(f8 a, f8 b) { return lanes(a, b, [](float x, float y) { return __builtin_fmodf(x, y); }); }
// Exact: a whole number below 2 to the 22nd times b fits a double. Where the division rounded up to a whole number, one b too much went.
TM_IN f8 vfmod(f8 a, f8 b) {
  const f8 x = vabs(a), y = vabs(b), n = __builtin_elementwise_trunc(x / y);
  if (__builtin_expect(any_of(~(i8)(n < 4194304.f) | (i8)(y == __builtin_inff())), 0)) return odd_fmod(a, b);
  const f8 r = __builtin_convertvector(__builtin_convertvector(x, d8) - __builtin_convertvector(n, d8) * __builtin_convertvector(y, d8), f8);
  return with_sign(vabs(pick((i8)(r < 0), r + y, r)), a);
}

#define TM_EACH(NAME, EXPR) \
  template <class A, TM_WHEN(of<A>::any)> TM_IN typename sized<F, of<A>::N>::T NAME(const A &a_) { typename sized<F, of<A>::N>::T o; for (int i = 0; i < of<A>::N; i++) { const f8 a = at<F>(a_, i).v; put(o, i, F(EXPR)); } return o; }
#define TM_EACH2(NAME, EXPR) \
  template <class A, class C, TM_WHEN(of<A>::any && of<C>::any)> TM_IN typename sized<F, both<A, C>::N>::T NAME(const A &a_, const C &b_) { \
    typename sized<F, both<A, C>::N>::T o; for (int i = 0; i < both<A, C>::N; i++) { const f8 a = at<F>(a_, i).v, b = at<F>(b_, i).v; put(o, i, F(EXPR)); } return o; }
#define TM_EACH3(NAME, EXPR) \
  template <class A, class C, class D, TM_WHEN(of<A>::any && of<C>::any && of<D>::any)> TM_IN typename sized<F, both<A, C, D>::N>::T NAME(const A &a_, const C &b_, const D &c_) { \
    typename sized<F, both<A, C, D>::N>::T o; for (int i = 0; i < both<A, C, D>::N; i++) { const f8 a = at<F>(a_, i).v, b = at<F>(b_, i).v, c = at<F>(c_, i).v; put(o, i, F(EXPR)); } return o; }
TM_EACH(sin, vsin(a)) TM_EACH(cos, vcos(a)) TM_EACH(exp, vexp(a)) TM_EACH(exp2, vexp(a * 0.693147181f)) TM_EACH(exp10, vexp(a * 2.302585093f))
TM_EACH(log, vlogany(a)) TM_EACH(log2, vlogany(a) * 1.44269504f) TM_EACH(log10, vlogany(a) * 0.434294482f)
TM_EACH(tan, vtan(a)) TM_EACH(asin, vasin(a)) TM_EACH(acos, vacos(a)) TM_EACH(atan, vatan(a))
TM_EACH(sinh, vsinh(a)) TM_EACH(cosh, vcosh(a)) TM_EACH(tanh, vtanh(a))
TM_EACH(sqrt, vsqrt(a)) TM_EACH(rsqrt, 1 / vsqrt(a)) TM_EACH(floor, vfloor(a)) TM_EACH(ceil, __builtin_elementwise_ceil(a)) TM_EACH(trunc, __builtin_elementwise_trunc(a))
TM_EACH(rint, __builtin_elementwise_roundeven(a)) TM_EACH(round, __builtin_elementwise_trunc(a + pick((i8)(a < 0), (f8)-0.5f, (f8)0.5f)))
TM_EACH(fabs, vabs(a)) TM_EACH(fract, vmin(a - vfloor(a), 0x1.fffffep-1f)) TM_EACH(saturate, vmin(vmax(a, 0), 1))
TM_EACH(sign, pick((i8)(a > 0), (f8)1.f, pick((i8)(a < 0), (f8)-1.f, (f8)0.f)))
TM_EACH(degrees, a * (180 / M_PI_F)) TM_EACH(radians, a * (M_PI_F / 180))
TM_EACH2(pow, vpow(a, b)) TM_EACH2(powr, vpow(a, b)) TM_EACH2(fmin, vmin(a, b)) TM_EACH2(fmax, vmax(a, b)) TM_EACH2(step, pick((i8)(b < a), (f8)0.f, (f8)1.f))
TM_EACH2(atan2, vatan2(a, b)) TM_EACH2(fmod, vfmod(a, b))
TM_EACH2(copysign, (f8)(((i8)a & 0x7fffffff) | ((i8)b & (int)0x80000000)))
TM_EACH3(mix, a + (b - a) * c) TM_EACH3(fma, a * b + c)
TM_IN f8 vsmooth(f8 t) { t = vmin(vmax(t, 0), 1); return t * t * (3 - 2 * t); }
TM_EACH3(smoothstep, vsmooth((c - a) / (b - a)))
template <class A, class C, TM_WHEN(of<A>::any && of<C>::wide)> TM_IN auto sincos(const A &a, C &c) { c = cos(a); return sin(a); }
// The same where only some pixels take part. The others keep their second number.
template <class T, class A> TM_IN T tm_pick(const i8 &m, const A &a, const T &b);
template <class A, class C> TM_IN auto tm_on_sincos(const i8 &m, const A &a, C &c) { C now; const auto o = sincos(a, now); c = tm_pick(m, now, c); return o; }
template <class A, class C> TM_IN auto tm_on_modf(const i8 &m, const A &a, C &w) { C now; const auto o = modf(a, now); w = tm_pick(m, now, w); return o; }
template <class A, class C, TM_WHEN(of<A>::any && of<C>::wide)> TM_IN auto modf(const A &a, C &w) { w = trunc(a); return a - w; }
#define TM_LESS(NAME, OP) \
  template <class A, class C, TM_WHEN(of<A>::any && of<C>::any)> TM_IN typename both<A, C>::T NAME(const A &a, const C &b) { \
    typedef typename both<A, C>::E E; typename both<A, C>::T o; for (int i = 0; i < both<A, C>::N; i++) { const E x = at<E>(a, i), y = at<E>(b, i); put(o, i, pick(B((i8)(x.v OP y.v)), x, y)); } return o; }
TM_LESS(min, <) TM_LESS(max, >)
template <class A, class C, class D, TM_WHEN(of<A>::any && of<C>::any && of<D>::any)> TM_IN auto clamp(const A &a, const C &b, const D &c) { return min(max(a, b), c); }
template <class A, class C, class D, TM_WHEN(of<A>::any && of<C>::any && of<D>::any)> TM_IN auto min3(const A &a, const C &b, const D &c) { return min(min(a, b), c); }
template <class A, class C, class D, TM_WHEN(of<A>::any && of<C>::any && of<D>::any)> TM_IN auto max3(const A &a, const C &b, const D &c) { return max(max(a, b), c); }
template <class A, TM_WHEN(of<A>::any)> TM_IN auto abs(const A &a) { if constexpr (of<A>::rank == 3) return fabs(a); else return max(a, 0 - typename both<A>::T(a)); }

// Geometry
template <class A, class C, TM_WHEN(of<A>::wide && of<C>::wide)> TM_IN F dot(const A &a, const C &b) { F s = at<F>(a, 0) * at<F>(b, 0); for (int i = 1; i < of<A>::N; i++) s += at<F>(a, i) * at<F>(b, i); return s; }
template <class A, TM_WHEN(of<A>::wide)> TM_IN F length_squared(const A &a) { return dot(a, a); }
template <class A, TM_WHEN(of<A>::wide)> TM_IN F length(const A &a) { return sqrt(dot(a, a)); }
template <class A, TM_WHEN(of<A>::wide)> TM_IN F fast_length(const A &a) { return length(a); }
template <class A, class C, TM_WHEN(of<A>::any && of<C>::any && (of<A>::wide || of<C>::wide))> TM_IN F distance(const A &a, const C &b) { return length(a - b); }
template <class A, class C, TM_WHEN(of<A>::any && of<C>::any && (of<A>::wide || of<C>::wide))> TM_IN F distance_squared(const A &a, const C &b) { return length_squared(a - b); }
template <class A, TM_WHEN(of<A>::wide)> TM_IN A normalize(const A &a) { return a * (1.f / length(a)); }
template <int N> TM_IN V<F, N> reflect(const V<F, N> &i, const V<F, N> &n) { return i - 2 * dot(n, i) * n; }
template <int N, class E> TM_IN V<F, N> refract(const V<F, N> &i, const V<F, N> &n, const E &eta_) {
  const F eta(eta_), d = dot(n, i), k = 1 - eta * eta * (1 - d * d);
  return select(eta * i - (eta * d + sqrt(max(k, 0))) * n, F(0), k < 0);
}
template <int N> TM_IN V<F, N> faceforward(const V<F, N> &n, const V<F, N> &i, const V<F, N> &r) { return select(-n, n, dot(r, i) < 0); }
TM_IN V<F, 3> cross(const V<F, 3> &a, const V<F, 3> &b) { return {a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x}; }
template <int N, int M> TM_IN Mat<M, N> transpose(const Mat<N, M> &m) { Mat<M, N> o; for (int c = 0; c < N; c++) for (int r = 0; r < M; r++) o.columns[r].v[c] = m.columns[c].v[r]; return o; }
TM_IN F determinant(const Mat<2, 2> &m) { return m[0].x * m[1].y - m[1].x * m[0].y; }

// Logic
template <int N> TM_IN B any(const V<B, N> &a) { i8 m = a.v[0].v; for (int i = 1; i < N; i++) m |= a.v[i].v; return m; }
template <int N> TM_IN B all(const V<B, N> &a) { i8 m = a.v[0].v; for (int i = 1; i < N; i++) m &= a.v[i].v; return m; }
TM_IN B any(const B &a) { return a; }
TM_IN B all(const B &a) { return a; }
template <class A, class C, class M, TM_WHEN(of<A>::any && of<C>::any && of<M>::any && of<M>::rank == 0)> TM_IN typename both<A, C>::T select(const A &a, const C &b, const M &m) {
  typedef typename both<A, C>::E E; typename both<A, C>::T o; for (int i = 0; i < both<A, C>::N; i++) put(o, i, pick(at<B>(m, i), at<E>(b, i), at<E>(a, i))); return o; }
template <class T, class A, TM_WHEN(of<A>::wide)> TM_IN T as_type(const A &a) { static_assert(of<T>::N == of<A>::N); typedef typename of<T>::E E; T o; for (int i = 0; i < of<A>::N; i++) put(o, i, E((decltype(E::v))at<typename of<A>::E>(a, i).v)); return o; }

// By their bits, as fast math takes for granted that no number is infinite
template <class A, TM_WHEN(of<A>::wide)> TM_IN auto isnan(const A &a) { typename sized<B, of<A>::N>::T o; for (int i = 0; i < of<A>::N; i++) put(o, i, B((i8)(((i8)at<F>(a, i).v & 0x7fffffff) > 0x7f800000))); return o; }
template <class A, TM_WHEN(of<A>::wide)> TM_IN auto isinf(const A &a) { typename sized<B, of<A>::N>::T o; for (int i = 0; i < of<A>::N; i++) put(o, i, B((i8)(((i8)at<F>(a, i).v & 0x7fffffff) == 0x7f800000))); return o; }
template <class A, TM_WHEN(of<A>::wide)> TM_IN auto isfinite(const A &a) { typename sized<B, of<A>::N>::T o; for (int i = 0; i < of<A>::N; i++) put(o, i, B((i8)(((i8)at<F>(a, i).v & 0x7f800000) != 0x7f800000))); return o; }

// Pixels that go different ways: metalc's Branches writes these.
template <class A> TM_IN i8 tm_mask(const A &a) { return truth(a).v; }
// i++ and ++i in the middle of an expression
template <class A> TM_IN A tm_count(const i8 &m, A &a, int by, bool after) { const A was = a, now = was + A(by); a = tm_pick(m, now, was); return after ? was : now; }
// `a` where the mask is set, `b` elsewhere. Structs and matrices consist of numbers with eight pixels each.
template <class T, class A> TM_IN T tm_pick(const i8 &m, const A &a, const T &b) {
  T o;
  if constexpr (of<T>::any) { typedef typename of<T>::E E; for (int i = 0; i < of<T>::N; i++) put(o, i, pick(B(m), at<E>(a, i), at<E>(b, i))); }
  else {
    static_assert(__is_same(T, A) && sizeof(T) % sizeof(i8) == 0 && alignof(T) == alignof(i8), "this struct can't be split by pixels");
    for (size_t i = 0; i < sizeof(T) / sizeof(i8); i++) ((i8 *)&o)[i] = (m & ((const i8 *)&a)[i]) | (~m & ((const i8 *)&b)[i]);
  }
  return o;
}
template <class M, class A, class C> TM_IN auto tm_choose(const M &m, const A &a, const C &b) {
  if constexpr (of<A>::any && of<C>::any) { typedef typename both<A, C>::T T; typedef typename both<A, C>::E E; T x, y; for (int i = 0; i < of<T>::N; i++) put(x, i, at<E>(a, i)), put(y, i, at<E>(b, i)); return tm_pick(tm_mask(m), x, y); }
  else return tm_pick(tm_mask(m), a, b);
}
// One of two, where a function constant decides for all pixels: the other isn't worked out.
typedef int tm_same_short; typedef unsigned tm_same_ushort; typedef int tm_same_char; typedef unsigned tm_same_uchar; typedef bool tm_same_bool; typedef int tm_same_int; typedef unsigned tm_same_uint; typedef float tm_same_float;
template <class A, class C> TM_IN auto tm_either(bool m, const A &a, const C &b) {
  typedef decltype(a()) X; typedef decltype(b()) Y;
  if constexpr (of<X>::any && of<Y>::any) {
    typedef typename both<X, Y>::T T; typedef typename both<X, Y>::E E;
    T o;
    if (m) { const X x = a(); for (int i = 0; i < of<T>::N; i++) put(o, i, at<E>(x, i)); }
    else { const Y y = b(); for (int i = 0; i < of<T>::N; i++) put(o, i, at<E>(y, i)); }
    return o;
  } else return m ? a() : b();
}
// c ? a : b, where a side may only run for the pixels that take it
template <class M, class A, class C> TM_IN auto tm_either_side(const i8 &on, const M &m, const A &a, const C &b) {
  typedef __remove_cvref(decltype(a(on))) X; typedef __remove_cvref(decltype(b(on))) Y;
  const i8 mask = tm_mask(m), yes = mask & on, no = ~mask & on;
  if constexpr (of<X>::any && of<Y>::any) {
    typedef typename both<X, Y>::T T; typedef typename both<X, Y>::E E;
    T x{}, y{};
    if (any_of(yes)) { const X t = a(yes); for (int i = 0; i < of<T>::N; i++) put(x, i, at<E>(t, i)); }
    if (any_of(no)) { const Y t = b(no); for (int i = 0; i < of<T>::N; i++) put(y, i, at<E>(t, i)); }
    return tm_pick(mask, x, y);
  } else {
    X o{};
    if (any_of(yes)) o = a(yes);
    if (any_of(no)) { const X t = b(no); o = tm_pick(mask, o, t); }
    return o;
  }
}
// Pixels that aren't asked get the place of one that is, as theirs may be outside.
template <class A> TM_IN auto tm_place(const i8 &m, const A &a) {
  if constexpr (!of<A>::wide) return a;
  else {
    int k = 0;
    for (int i = L - 1; i >= 0; i--) k = m[i] ? i : k;
    typedef decltype(a.v) W;
    return A((W)pick(m, (f8)a.v, (f8)(W)(a.v[k])));
  }
}

template <class T> struct Array;
template <class T> struct Rows;
template <class A> struct tm_far { static constexpr bool yes = false; };  // numbers in memory, which look up for each pixel themselves
template <class T> struct tm_far<Array<T>> { static constexpr bool yes = true; };
template <class T> struct tm_far<Rows<T>> { static constexpr bool yes = true; };
// array<T, 4>. Of textures, all eight pixels have to ask for the same one.
template <class T, size_t N_> struct array {
  T v[N_];
  template <class J> TM_IN T &operator[](const J &i) { return v[(int)i]; }
  template <class J> TM_IN const T &operator[](const J &i) const { return v[(int)i]; }
  TM_IN constexpr size_t size() const { return N_; }
};
template <class T, size_t N_> struct tm_far<array<T, N_>> { static constexpr bool yes = !of<T>::any; };
// a[i], where each pixel may ask for another one
template <class A, class J> TM_IN auto tm_at(const A &a, const J &i) {
  typedef __remove_cvref(decltype(a[0])) T;
  if constexpr (!of<J>::wide || tm_far<A>::yes) return T(a[i]);
  else {
    const i8 at = (i8)i.v;
    T o = a[at[0]];
    i8 left = at != at[0];
    while (__builtin_expect(any_of(left), 0)) {
      int k = 0;
      while (!left[k]) k++;
      const i8 mine = at == at[k];
      o = tm_pick(mine, T(a[at[k]]), o);
      left &= ~mine;
    }
    return o;
  }
}
// a[i] = b for the pixels in m
template <class A, class J, class T> TM_IN void tm_set(const i8 &m, A &a, const J &i, const T &b) {
  if constexpr (!of<J>::wide) a[i] = tm_pick(m, b, a[i]);
  else {
    const i8 at = (i8)i.v;
    i8 left = m;
    while (any_of(left)) {
      int k = 0;
      while (!left[k]) k++;
      const i8 mine = at == at[k] & left;
      a[at[k]] = tm_pick(mine, b, a[at[k]]);
      left &= ~mine;
    }
  }
}

// Textures: one pixel after the other
using metal::sampler; using metal::coord; using metal::filter; using metal::min_filter; using metal::mag_filter; using metal::mip_filter; using metal::address; using metal::s_address;
using metal::t_address; using metal::r_address; using metal::border_color; using metal::access;
typedef V<F, 4> F4;
template <class G> TM_IN F4 each_pixel(G g) { alignas(64) float t[4][L]; for (int i = 0; i < L; i++) { const float4 c = g(i); for (int k = 0; k < 4; k++) t[k][i] = c[k]; } F4 o; for (int k = 0; k < 4; k++) memcpy(&o.v[k], t[k], sizeof t[k]); return o; }
// Eight texels at once, for the formats that most textures have. p(i) is where one is.
TM_IN f8 bytes8(i8 v, int shift) { return __builtin_convertvector((v >> shift) & 255, f8) * (1 / 255.f); }
#ifdef __F16C__
TM_IN f8 halves8(const uint16_t *h) { typedef short S __attribute__((ext_vector_type(8))); S v; memcpy(&v, h, 16); return (f8)__builtin_ia32_vcvtph2ps256((__attribute__((vector_size(16))) short)v); }
#else
TM_IN f8 halves8(const uint16_t *h) { f8 o; for (int i = 0; i < L; i++) o[i] = metal::tm_from_half(h[i]); return o; }
#endif
// Eight pixels, of which p tells the places. Together: they lie side by side.
template <uint32_t Format, bool Together, class P> TM_IN F4 texels(P p) {
  F4 o;
  o.v[1] = o.v[2] = F(0), o.v[3] = F(1);
  if constexpr (Format == 70 || Format == 80 || Format == 71 || Format == 81) {
    i8 v;
    if constexpr (Together) memcpy(&v, p(0), 32);
    else for (int i = 0; i < L; i++) { int t; memcpy(&t, p(i), 4); v[i] = t; }
    constexpr int red = Format >= 80 ? 16 : 0;
    if constexpr (Format & 1) {
      const i8 r = (v >> red) & 255, g = (v >> 8) & 255, b = (v >> (16 - red)) & 255;
      for (int i = 0; i < L; i++) o.v[0].v[i] = metal::tm_from_srgb[r[i]], o.v[1].v[i] = metal::tm_from_srgb[g[i]], o.v[2].v[i] = metal::tm_from_srgb[b[i]];
    } else o.v[0] = bytes8(v, red), o.v[1] = bytes8(v, 8), o.v[2] = bytes8(v, 16 - red);
    o.v[3] = __builtin_convertvector((u8)v >> 24, f8) * (1 / 255.f);
  } else if constexpr (Format == 10) {
    i8 v;
    for (int i = 0; i < L; i++) v[i] = *p(i);
    o.v[0] = __builtin_convertvector(v, f8) * (1 / 255.f);
  } else if constexpr (Format == 30) {
    i8 v;
    for (int i = 0; i < L; i++) { uint16_t t; memcpy(&t, p(i), 2); v[i] = t; }
    o.v[0] = bytes8(v, 0), o.v[1] = bytes8(v, 8);
  } else if constexpr (Format == 25) {
    uint16_t h[L];
    for (int i = 0; i < L; i++) memcpy(h + i, p(i), 2);
    o.v[0] = halves8(h);
  } else if constexpr (Format == 65) {
    i8 h;
    if constexpr (Together) memcpy(&h, p(0), 32);
    else for (int i = 0; i < L; i++) { int t; memcpy(&t, p(i), 4); h[i] = t; }
    typedef short S16 __attribute__((ext_vector_type(16)));
    typedef short S8 __attribute__((ext_vector_type(8)));
    S16 v = (S16)h;
    S8 x = __builtin_shufflevector(v, v, 0, 2, 4, 6, 8, 10, 12, 14), y = __builtin_shufflevector(v, v, 1, 3, 5, 7, 9, 11, 13, 15);
    o.v[0] = halves8((const uint16_t *)&x), o.v[1] = halves8((const uint16_t *)&y);
  } else if constexpr (Format == 115) {
    typedef long L4 __attribute__((ext_vector_type(4)));
    L4 h[2];
    if constexpr (Together) memcpy(h, p(0), 64);
    else for (int i = 0; i < L; i++) { long t; memcpy(&t, p(i), 8); h[i / 4][i % 4] = t; }
    typedef short S16 __attribute__((ext_vector_type(16)));
    typedef short S8 __attribute__((ext_vector_type(8)));
    const S16 v = (S16)h[0], w = (S16)h[1];
#define TM_HALVES(k) { S8 x = __builtin_shufflevector(v, w, k, k + 4, k + 8, k + 12, k + 16, k + 20, k + 24, k + 28); o.v[k] = halves8((const uint16_t *)&x); }
    TM_HALVES(0) TM_HALVES(1) TM_HALVES(2) TM_HALVES(3)
#undef TM_HALVES
  } else {
    constexpr int n = Format == 55 ? 1 : Format == 105 ? 2 : 4;
    for (int i = 0; i < L; i++) { float t[n]; memcpy(t, p(i), n * 4); for (int k = 0; k < n; k++) o.v[k].v[i] = t[k]; }
  }
  return o;
}
template <uint32_t Format, int Bytes, bool Smooth> __attribute__((noinline)) static void look_up(const TMTexture *t, int level, const i8 *x, const i8 *y, const f8 *f, F4 *out, uint32_t slice = 0) {
  const uint8_t *base = t->bytes[level] + slice * t->slice;
  const size_t stride = t->stride[level];
  const i8 count = {0, 1, 2, 3, 4, 5, 6, 7};
#ifdef __AVX2__
  if constexpr (Smooth && (Format == 70 || Format == 80)) {
    if (!any_of((i8)(x[1] != x[0] + 1)) && any_of((i8)(x[0] != x[0][0] + count) | (i8)(y[0] != y[0][0]))) {
      // Two neighbors at once for each pixel, mixed in steps of a 64th of a color's level: about half the work
      typedef short S16 __attribute__((ext_vector_type(16)));
      typedef long L4 __attribute__((ext_vector_type(4)));
      typedef long L2 __attribute__((ext_vector_type(2)));
      typedef char C16 __attribute__((ext_vector_type(16)));
      typedef unsigned char B16 __attribute__((ext_vector_type(16)));
      const L4 ax = __builtin_convertvector(x[0].lo, L4) * Bytes, bx = __builtin_convertvector(x[0].hi, L4) * Bytes;
      // Lines of the picture that come later, if the places go on like this. The processor only foresees straight rows.
      const long ahead = ((long)(y[0][7] - y[0][0]) * (long)stride + (long)(x[0][7] - x[0][0]) * Bytes) * 4;
      for (int i = 0; i < L; i++) __builtin_prefetch(base + (size_t)y[0][i] * stride + (size_t)x[0][i] * Bytes + ahead);
      const auto part = [&](const L4 &left, int4 up, int4 down, float4 fx, float4 fy) {
        const L4 from = left + __builtin_convertvector(up, L4) * (long)stride, to = left + __builtin_convertvector(down, L4) * (long)stride;
        const auto two = [&](long i, long j) {
          L2 v;
          __builtin_memcpy(&v, base + i, 8), __builtin_memcpy((char *)&v + 8, base + j, 8);
          return (S16)(__builtin_convertvector((B16)v, S16) << 6);
        };
        const auto weights = [](float a, float b) {
          const short p = (short)(a * 32767.f + 0.5f), q = (short)(b * 32767.f + 0.5f);
          return S16{p, p, p, p, p, p, p, p, q, q, q, q, q, q, q, q};
        };
        const auto mix = [](S16 a, S16 b, S16 f) { typedef short G __attribute__((vector_size(32))); return a + (S16)__builtin_ia32_pmulhrsw256((G)(b - a), (G)f); };
        const S16 v = mix(two(from[0], from[1]), two(to[0], to[1]), weights(fy[0], fy[1])), w = mix(two(from[2], from[3]), two(to[2], to[3]), weights(fy[2], fy[3]));
        const L4 l = __builtin_shufflevector((L4)v, (L4)w, 0, 2, 4, 6), r = __builtin_shufflevector((L4)v, (L4)w, 1, 3, 5, 7);
        const short a = (short)(fx[0] * 32767.f + 0.5f), b = (short)(fx[1] * 32767.f + 0.5f), c = (short)(fx[2] * 32767.f + 0.5f), d = (short)(fx[3] * 32767.f + 0.5f);
        return mix((S16)l, (S16)r, S16{a, a, a, a, b, b, b, b, c, c, c, c, d, d, d, d});
      };
      const S16 lo = part(ax, y[0].lo, y[1].lo, f[0].lo, f[1].lo), hi = part(bx, y[0].hi, y[1].hi, f[0].hi, f[1].hi);
#define TM_PLANE(k) (__builtin_convertvector(__builtin_shufflevector(lo, hi, k, k + 4, k + 8, k + 12, k + 16, k + 20, k + 24, k + 28), f8) * (1 / (64 * 255.f)))
      constexpr int red = Format == 80 ? 2 : 0;
      out->v[0] = TM_PLANE(red), out->v[1] = TM_PLANE(1), out->v[2] = TM_PLANE(2 - red), out->v[3] = TM_PLANE(3);
#undef TM_PLANE
      return;
    }
  }
#endif
  auto row = [&](int a, int b) {
    if (!any_of((i8)(x[a] != x[a][0] + count) | (i8)(y[b] != y[b][0]))) {  // side by side, as they mostly are
      const uint8_t *p = base + (size_t)y[b][0] * stride + (size_t)x[a][0] * Bytes;
      return texels<Format, true>([&](int i) { return p + i * Bytes; });
    }
    return texels<Format, false>([&](int i) { return base + (size_t)y[b][i] * stride + (size_t)x[a][i] * Bytes; });
  };
  if constexpr (!Smooth) *out = row(0, 0);
  else {
    const F4 a = row(0, 0), b = row(1, 0), c = row(0, 1), d = row(1, 1);
    constexpr int n = Format == 10 || Format == 25 || Format == 55 ? 1 : Format == 30 || Format == 65 || Format == 105 ? 2 : 4;
    F4 o = a;
    for (int k = 0; k < n; k++) {
      const f8 top = a.v[k].v + (b.v[k].v - a.v[k].v) * f[0], low = c.v[k].v + (d.v[k].v - c.v[k].v) * f[0];
      o.v[k] = top + (low - top) * f[1];
    }
    *out = o;
  }
}
// Whether each index is in the picture afterwards. Where an address mode asks for the border, it can't be.
TM_IN bool wrapped(i8 &i, int n, int mode) {
  if (__builtin_expect(!any_of((i8)((u8)i >= (unsigned)n)), 1)) return true;
  if (mode == 0) { i = (i8)pick((i8)(i < 0), (f8)(i8)0, (f8)i); i = (i8)pick((i8)(i >= n), (f8)(i8)(n - 1), (f8)i); return true; }
  for (int k = 0; k < L; k++) i[k] = metal::tm_wrap(i[k], n, mode);
  return !any_of(i < 0);
}
// One level of a plain picture. False where that isn't enough.
__attribute__((noinline)) static bool sample8(const TMTexture *t, const TMSampler &s, f8 x, f8 y, F4 *out, int level, bool smooth, uint32_t slice = 0) {
  if (!t || !t->levels || t->swizzled || t->volume) return false;
  const int w = t->width[level], h = t->height[level];
  if (!s.pixels) x *= (float)w, y *= (float)h;
  x = vmin(vmax(x, -1e6f), 1e6f), y = vmin(vmax(y, -1e6f), 1e6f);
  f8 f[2] = {0, 0};
  if (smooth) x -= 0.5f, y -= 0.5f;
  const f8 lowX = vfloor(x), lowY = vfloor(y);
  i8 i[2] = {__builtin_convertvector(lowX, i8), 0}, j[2] = {__builtin_convertvector(lowY, i8), 0};
  if (smooth) f[0] = x - lowX, f[1] = y - lowY, i[1] = i[0] + 1, j[1] = j[0] + 1;
  if (!wrapped(i[0], w, s.s) || !wrapped(j[0], h, s.t) || (smooth && (!wrapped(i[1], w, s.s) || !wrapped(j[1], h, s.t)))) return false;
#define TM_FORMAT(N, BYTES) case N: if (smooth) look_up<N, BYTES, true>(t, level, i, j, f, out, slice); else look_up<N, BYTES, false>(t, level, i, j, f, out, slice); return true;
  switch (t->format) {
    TM_FORMAT(70, 4) TM_FORMAT(71, 4) TM_FORMAT(80, 4) TM_FORMAT(81, 4) TM_FORMAT(10, 1) TM_FORMAT(30, 2) TM_FORMAT(25, 2) TM_FORMAT(65, 4) TM_FORMAT(115, 8) TM_FORMAT(55, 4) TM_FORMAT(105, 8) TM_FORMAT(125, 16)
  }
#undef TM_FORMAT
  return false;
}
// With the level of detail that each pixel wants, as in tm_look
__attribute__((noinline)) static bool detailed8(const TMTexture *t, const TMSampler &s, f8 x, f8 y, f8 lod, F4 *out, uint32_t slice = 0) {
  if (!t || !t->levels) return false;
  lod = vmax(lod, (f8)(s.lodMin / 128.f));
  const i8 less = (i8)(lod > 0);
  if (s.min != s.mag && any_of(less) && any_of(~less)) return false;
  const bool smooth = any_of(less) ? s.min : s.mag;
  if (!s.mip || t->levels == 1) return sample8(t, s, x, y, out, 0, smooth, slice);
  if (s.lodMax) lod = vmin(lod, (f8)((s.lodMax - 1) / 128.f));
  const int most = t->levels - 1;
  lod = vmin(vmax(lod, (f8)0.f), (f8)(float)most);
  const i8 l = __builtin_convertvector(s.mip == 2 ? lod : lod + 0.5f, i8);
  f8 f = s.mip == 2 ? lod - __builtin_convertvector(l, f8) : (f8)0.f;
  const int first = __builtin_reduce_min(l), last = __builtin_reduce_max(l);
  if (last - first > 3) return false;
  F4 all(0.f);
  for (int k = first; k <= last + 1 && k <= most; k++) {
    const f8 share = (f8)((i8)((f8)(1 - f)) & (i8)(l == k)) + (f8)((i8)f & (i8)(l == k - 1));
    if (!any_of((i8)(share > 0))) continue;
    F4 c;
    if (!sample8(t, s, x, y, &c, k, smooth, slice)) return false;
    for (int n = 0; n < 4; n++) all.v[n] = all.v[n].v + c.v[n].v * share;
  }
  *out = all;
  return true;
}
// Which side of a cube each direction meets, and where, as in tm_cube
TM_IN i8 cube8(const V<F, 3> &p, f8 &u, f8 &v) {
  const f8 x = p.x.v, y = p.y.v, z = p.z.v, ax = vmax(x, -x), ay = vmax(y, -y), az = vmax(z, -z);
  const i8 onX = (i8)(ax >= ay) & (i8)(ax >= az), onY = ~onX & (i8)(ay >= az), lowX = (i8)(x < 0), lowY = (i8)(y < 0), lowZ = (i8)(z < 0);
  const f8 most = pick(onX, ax, pick(onY, ay, az)), k = pick((i8)(most > 0), 0.5f / most, (f8)(i8)0);
  u = pick(onX, pick(lowX, z, -z), pick(onY, x, pick(lowZ, -x, x))) * k + 0.5f;
  v = pick(onY, pick(lowY, -z, z), -y) * k + 0.5f;
  return (onX & (lowX & 1)) | (onY & (2 + (lowY & 1))) | (~(onX | onY) & (4 + (lowZ & 1)));
}
// Neighbors mostly look at the same side of a cube, or at two of them.
__attribute__((noinline)) static bool around8(const TMTexture *t, const TMSampler &s, const V<F, 3> &p, const f8 &lod, F4 *out) {
  if (!t || t->slices < 6 || any_of((i8)(p.x.v != p.x.v) | (i8)(p.y.v != p.y.v) | (i8)(p.z.v != p.z.v))) return false;
  f8 u, v;
  const i8 face = cube8(p, u, v);
  i8 left = (i8)(face >= 0);
  do {
    int k = 0;
    while (!left[k]) k++;
    const i8 here = (i8)(face == face[k]);
    F4 c;
    if (!detailed8(t, s, u, v, lod, &c, (uint32_t)face[k])) return false;
    for (int n = 0; n < 4; n++) out->v[n] = pick(here, c.v[n].v, out->v[n].v);
    left &= ~here;
  } while (any_of(left));
  return true;
}
// Numbers of a plain depth picture, at places that lie in it
TM_IN f8 depth8(const TMTexture *t, const i8 &x, const i8 &y) {
  const uint8_t *base = t->bytes[0];
  const size_t stride = t->stride[0];
#ifdef __AVX2__
  const i8 at = y * (int)(stride / 4) + x;
  return (f8)__builtin_ia32_gatherd_ps256((__attribute__((vector_size(32))) float){}, (const float *)base, (__attribute__((vector_size(32))) int)at, (__attribute__((vector_size(32))) float)(i8)(at | -1), 4);
#else
  f8 o;
  for (int i = 0; i < L; i++) o[i] = *(const float *)(base + (size_t)y[i] * stride + (size_t)x[i] * 4);
  return o;
#endif
}
TM_IN bool plain_depth(const TMTexture *t) { return t && t->levels && t->format == 252 && !t->swizzled && !t->volume && (size_t)t->stride[0] * t->height[0] < 0x7fffffff; }
__attribute__((noinline)) static bool compared8(const TMTexture *t, const TMSampler &s, f8 x, f8 y, const f8 &to, f8 *out) {
  if (!plain_depth(t) || s.s == 5 || s.t == 5) return false;
  const int w = t->width[0], h = t->height[0];
  if (!s.pixels) x *= (float)w, y *= (float)h;
  x = vmin(vmax(x, -1e6f), 1e6f), y = vmin(vmax(y, -1e6f), 1e6f);
  if (s.mag) x -= 0.5f, y -= 0.5f;
  const f8 lowX = vfloor(x), lowY = vfloor(y), fx = x - lowX, fy = y - lowY;
  i8 i[2] = {__builtin_convertvector(lowX, i8), 0}, j[2] = {__builtin_convertvector(lowY, i8), 0};
  i[1] = i[0] + 1, j[1] = j[0] + 1;
  if (!wrapped(i[0], w, s.s) || !wrapped(j[0], h, s.t) || !wrapped(i[1], w, s.s) || !wrapped(j[1], h, s.t)) return false;
  auto one = [&](int a, int b) {
    const f8 v = depth8(t, i[a], j[b]);
    i8 m;
    switch (s.compare) { case 0: m = (i8)(v != v) & 0; break; case 1: m = (i8)(to < v); break; case 2: m = (i8)(to == v); break; case 3: m = (i8)(to <= v); break; case 4: m = (i8)(to > v); break; case 5: m = (i8)(to != v); break; case 6: m = (i8)(to >= v); break; default: m = (i8)(v == v) | -1; }
    return (f8)(m & (i8)(f8)((f8)(i8)0 + 1.f));
  };
  if (!s.mag) { *out = one(0, 0); return true; }
  const f8 a = one(0, 0), b = one(1, 0), c = one(0, 1), d = one(1, 1), top = a + (b - a) * fx, low = c + (d - c) * fx;
  *out = top + (low - top) * fy;
  return true;
}
// Whether the eight pixels are a block of four by two. Then each has its neighbors for derivatives and levels of detail.
static thread_local bool tm_quads;
TM_IN void tm_beside() { if (__builtin_expect(!tm_quads, 0)) { tm_asked = true; tm_apart(); } }  // the rest of the row runs in such blocks
template <class T, TM_WHEN(of<T>::any)> TM_IN T tm_across(const T &a) { T o; for (int k = 0; k < of<T>::N; k++) { const f8 v = at<F>(a, k).v; put(o, k, F(__builtin_shufflevector(v, v, 1, 1, 3, 3, 5, 5, 7, 7) - __builtin_shufflevector(v, v, 0, 0, 2, 2, 4, 4, 6, 6))); } return o; }
template <class T, TM_WHEN(of<T>::any)> TM_IN T tm_down(const T &a) { T o; for (int k = 0; k < of<T>::N; k++) { const f8 v = at<F>(a, k).v; put(o, k, F(__builtin_shufflevector(v, v, 4, 5, 6, 7, 4, 5, 6, 7) - __builtin_shufflevector(v, v, 0, 1, 2, 3, 0, 1, 2, 3))); } return o; }
template <class T, TM_WHEN(of<T>::any)> TM_IN T dfdx(const T &a) { tm_beside(); return tm_across(a); }
template <class T, TM_WHEN(of<T>::any)> TM_IN T dfdy(const T &a) { tm_beside(); return tm_down(a); }
template <class T, TM_WHEN(of<T>::any)> TM_IN T fwidth(const T &a) { return fabs(dfdx(a)) + fabs(dfdy(a)); }
__attribute__((noinline)) static bool read8(const TMTexture *t, u8 x, u8 y, F4 *out) {
  if (!t || !t->levels || t->swizzled || t->volume || any_of((i8)(x >= t->width[0]) | (i8)(y >= t->height[0]))) return false;
  const i8 i[2] = {(i8)x, 0}, j[2] = {(i8)y, 0};
#define TM_FORMAT(N, BYTES) case N: look_up<N, BYTES, false>(t, 0, i, j, nullptr, out); return true;
  switch (t->format) {
    TM_FORMAT(70, 4) TM_FORMAT(71, 4) TM_FORMAT(80, 4) TM_FORMAT(81, 4) TM_FORMAT(10, 1) TM_FORMAT(30, 2) TM_FORMAT(25, 2) TM_FORMAT(65, 4) TM_FORMAT(115, 8) TM_FORMAT(55, 4) TM_FORMAT(105, 8) TM_FORMAT(125, 16)
  }
#undef TM_FORMAT
  return false;
}
template <class T> TM_IN void store(float *out, const T &c);
// Colors to the places where the mask is set. Eight neighbors in a row, the usual case, go at once.
__attribute__((noinline)) static void write8(const TMTexture *t, const i8 &m, const u8 &x, const u8 &y, const F4 &c, uint32_t slice = 0, uint32_t level = 0) {
  if (!t || level >= t->levels || (slice && slice >= t->slices)) return;
  const u8 next = {0, 1, 2, 3, 4, 5, 6, 7};
  if ((t->format == 70 || t->format == 80 || t->format == 125 || t->format == 115) && !t->volume && !any_of((i8)(x != x[0] + next) | (i8)(y != y[0]) | ~m) && x[0] + 8 <= t->width[level] && y[0] < t->height[level]) {
    uint8_t *to = t->bytes[level] + slice * t->slice + (size_t)y[0] * t->stride[level];
    if (t->format == 125) { store((float *)to + (size_t)x[0] * 4, c); return; }
#ifdef __F16C__
    if (t->format == 115) {
      alignas(32) float all[L * 4];
      store(all, c);
      for (int i = 0; i < 4; i++) { f8 v; memcpy(&v, all + i * 8, 32); const auto h = __builtin_ia32_vcvtps2ph256((__attribute__((vector_size(32))) float)v, 0); memcpy(to + (size_t)x[0] * 8 + i * 16, &h, 16); }
      return;
    }
#endif
    if (t->format != 115) {
      auto part = [&](int k) { return __builtin_convertvector(vmin(vmax(c.v[k].v, 0), 1) * 255 + 0.5f, i8); };
      const i8 v = t->format == 80 ? part(2) | part(1) << 8 | part(0) << 16 | part(3) << 24 : part(0) | part(1) << 8 | part(2) << 16 | part(3) << 24;
      memcpy(to + (size_t)x[0] * 4, &v, 32);
      return;
    }
  }
  const metal::texture2d_array<float, access::write> all{t};
  for (int i = 0; i < L; i++) if (m[i]) all.write(float4{c.v[0].v[i], c.v[1].v[i], c.v[2].v[i], c.v[3].v[i]}, uint2{x[i], y[i]}, slice, level);
}
// Every combination of side and level that some of the eight ask for
TM_IN void slices8(const TMTexture *t, i8 m, const V<U, 2> &p, const F4 &c, const U &slice, const U &level) {
  while (any_of(m)) {
    int k = 0;
    while (!m[k]) k++;
    const i8 here = m & (i8)(slice.v == slice.v[k]) & (i8)(level.v == level.v[k]);
    write8(t, here, p.x.v, p.y.v, c, slice.v[k], level.v[k]);
    m &= ~here;
  }
}
template <class S> TM_IN U size8(const TMTexture *t, const S *sizes, const U &l) { u8 o; for (int i = 0; i < L; i++) o[i] = t && l.v[i] < t->levels ? sizes[l.v[i]] : 0; return o; }
struct level { F v; template <class A, TM_WHEN(of<A>::any)> TM_IN explicit level(const A &l) : v(F(l)) {} };
struct bias { F v; template <class A, TM_WHEN(of<A>::any)> TM_IN explicit bias(const A &b) : v(F(b)) {} };
struct gradient2d { V<F, 2> x, y; TM_IN gradient2d(const V<F, 2> &a, const V<F, 2> &b) : x(a), y(b) {} };
template <class X> TM_IN auto is_null_texture(const X &t) -> decltype(!t.t) { return !t.t; }
template <class T, access A = access::sample> struct texture2d;
template <access A> struct texture2d<F, A> {
  const TMTexture *t;
  TM_IN texture2d(const TMTexture *t = nullptr) : t(t) {}
  TM_IN F4 sample(const sampler &s, const V<F, 2> &p) const {
    if (tm_quads) return detailed(s, p, detail(s, p, 0.f));
    F4 o;
    if (__builtin_expect(sample8(t, s.v, p.x.v, p.y.v, &o, 0, s.v.mag), 1)) return o;
    const metal::texture2d<float> m{t};
    return each_pixel([&](int i) { return m.sample(s, float2{p.x.v[i], p.y.v[i]}); });
  }
  // Every shader of a library shares one copy of this, but not tm_quads.
  __attribute__((noinline)) f8 detail(const sampler &s, const V<F, 2> &p, f8 bias) const {
    if (!t) return 0;
    const V<F, 2> size = s.v.pixels ? make<V<F, 2>>(1.f) : make<V<F, 2>>(F((float)t->width[0]), F((float)t->height[0])), x = tm_across(p) * size, y = tm_down(p) * size;
    return 0.5f * log2(F(vmax(vmax(dot(x, x).v, dot(y, y).v), (f8)1e-12f))).v + bias;
  }
  TM_IN F4 detailed(const sampler &s, const V<F, 2> &p, const f8 &lod) const {
    F4 o;
    if (__builtin_expect(detailed8(t, s.v, p.x.v, p.y.v, lod, &o), 1)) return o;
    const metal::texture2d<float> m{t};
    return each_pixel([&](int i) { return m.sample(s, float2{p.x.v[i], p.y.v[i]}, metal::level(lod[i])); });
  }
  TM_IN F4 sample(const sampler &s, const V<F, 2> &p, const level &l) const { return detailed(s, p, l.v.v); }
  TM_IN F4 sample(const sampler &s, const V<F, 2> &p, const bias &b) const { return detailed(s, p, tm_quads ? detail(s, p, b.v.v) : b.v.v); }
  TM_IN F4 sample(const sampler &s, const V<F, 2> &p, const gradient2d &g) const {
    const metal::texture2d<float> m{t};
    return each_pixel([&](int i) { return m.sample(s, float2{p.x.v[i], p.y.v[i]}, metal::gradient2d(float2{g.x.x.v[i], g.x.y.v[i]}, float2{g.y.x.v[i], g.y.y.v[i]})); });
  }
  // An offset counts pixels of the level that is read.
  __attribute__((noinline)) F4 beside(const sampler &s, const V<F, 2> &p, const f8 &lod, const V<I, 2> &by) const {
    if (t && (t->levels < 2 || !s.v.mip || !any_of((i8)(lod > 0.f)))) {
      const f8 x = __builtin_convertvector(by.x.v, f8), y = __builtin_convertvector(by.y.v, f8);
      return detailed(s, s.v.pixels ? V<F, 2>{F(p.x.v + x), F(p.y.v + y)} : V<F, 2>{F(p.x.v + x / (float)t->width[0]), F(p.y.v + y / (float)t->height[0])}, lod);
    }
    const metal::texture2d<float> m{t};
    return each_pixel([&](int i) { return m.sample(s, float2{p.x.v[i], p.y.v[i]}, metal::level(lod[i]), int2{by.x.v[i], by.y.v[i]}); });
  }
  TM_IN F4 sample(const sampler &s, const V<F, 2> &p, const V<I, 2> &by) const { return beside(s, p, tm_quads ? detail(s, p, 0.f) : (f8)(i8)0, by); }
  TM_IN F4 sample(const sampler &s, const V<F, 2> &p, const level &l, const V<I, 2> &by) const { return beside(s, p, l.v.v, by); }
  TM_IN F4 sample(const sampler &s, const V<F, 2> &p, const bias &b, const V<I, 2> &by) const { return beside(s, p, tm_quads ? detail(s, p, b.v.v) : b.v.v, by); }
  template <class... O> TM_IN F4 sample(const sampler &s, const V<F, 2> &p, const O &...o) const {
    if (tm_quads) tm_apart();
    const metal::texture2d<float> m{t};
    return each_pixel([&](int i) { return m.sample(s, float2{p.x.v[i], p.y.v[i]}, o...); });
  }
  TM_IN F4 read(const V<U, 2> &p) const {
    F4 o;
    if (__builtin_expect(read8(t, p.x.v, p.y.v, &o), 1)) return o;
    const metal::texture2d<float> m{t};
    return each_pixel([&](int i) { return m.read(uint2{p.x.v[i], p.y.v[i]}); });
  }
  TM_IN F4 read(const V<U, 2> &p, const U &l) const { const metal::texture2d<float> m{t}; return each_pixel([&](int i) { return m.read(uint2{p.x.v[i], p.y.v[i]}, l.v[i]); }); }
  template <class C> TM_IN void write(const i8 &m, const C &c, const V<U, 2> &p) const { F4 all; for (int k = 0; k < 4; k++) all.v[k] = at<F>(c, of<C>::N == 1 ? 0 : k); write8(t, m, p.x.v, p.y.v, all); }
  template <class C> TM_IN void write(const i8 &m, const C &c, const V<U, 2> &p, const U &l) const { F4 all; for (int k = 0; k < 4; k++) all.v[k] = at<F>(c, of<C>::N == 1 ? 0 : k); slices8(t, m, p, all, U(0u), l); }
  TM_IN U get_width() const { return U(t ? t->width[0] : 0u); }
  TM_IN U get_height() const { return U(t ? t->height[0] : 0u); }
  TM_IN U get_width(const U &l) const { return size8(t, t ? t->width : nullptr, l); }
  TM_IN U get_height(const U &l) const { return size8(t, t ? t->height : nullptr, l); }
  TM_IN U get_num_mip_levels() const { return U(t ? t->levels : 0u); }
};
// Whole numbers: one pixel after the other
template <class E, class P, access A> struct tm_numbers {
  const TMTexture *t;
  TM_IN tm_numbers(const TMTexture *t) : t(t) {}
  TM_IN metal::texture2d<P, A> one() const { return metal::texture2d<P, A>{t}; }
  template <class G> TM_IN V<E, 4> each(G g) const { V<E, 4> o; for (int i = 0; i < L; i++) { const auto c = g(i); for (int k = 0; k < 4; k++) o.v[k].v[i] = c[k]; } return o; }
  TM_IN V<E, 4> read(const V<U, 2> &p) const { const auto m = one(); return each([&](int i) { return m.read(uint2{p.x.v[i], p.y.v[i]}); }); }
  TM_IN V<E, 4> read(const V<U, 2> &p, const U &level) const { const auto m = one(); return each([&](int i) { return m.read(uint2{p.x.v[i], p.y.v[i]}, level.v[i]); }); }
  TM_IN V<E, 4> sample(const sampler &s, const V<F, 2> &p) const { const auto m = one(); return each([&](int i) { return m.sample(s, float2{p.x.v[i], p.y.v[i]}); }); }
  template <class C> TM_IN void write(const i8 &on, const C &c, const V<U, 2> &p) const {
    const auto m = one();
    for (int i = 0; i < L; i++) if (on[i]) { decltype(m.read(uint2{})) all; for (int k = 0; k < 4; k++) all[k] = at<E>(c, of<C>::N == 1 ? 0 : k).v[i]; m.write(all, uint2{p.x.v[i], p.y.v[i]}); }
  }
  TM_IN U get_width() const { return U(t ? t->width[0] : 0u); }
  TM_IN U get_height() const { return U(t ? t->height[0] : 0u); }
  TM_IN U get_width(const U &l) const { return size8(t, t ? t->width : nullptr, l); }
  TM_IN U get_height(const U &l) const { return size8(t, t ? t->height : nullptr, l); }
  TM_IN U get_num_mip_levels() const { return U(t ? t->levels : 0u); }
};
template <access A> struct texture2d<U, A> : tm_numbers<U, uint, A> { using tm_numbers<U, uint, A>::tm_numbers; };
template <access A> struct texture2d<I, A> : tm_numbers<I, int, A> { using tm_numbers<I, int, A>::tm_numbers; };
// Depth pictures and layers: one pixel after the other
using metal::compare_func;
template <class G> TM_IN F each_one(G g) { f8 o; for (int i = 0; i < L; i++) o[i] = g(i); return o; }
template <class P> TM_IN float2 place2(const P &p, int i) { return float2{p.x.v[i], p.y.v[i]}; }
template <class T, access A = access::sample> struct depth2d {
  const TMTexture *t;
  TM_IN depth2d(const TMTexture *t = nullptr) : t(t) {}
  TM_IN metal::depth2d<float> one() const { return metal::depth2d<float>{t}; }
  template <class... O> TM_IN F sample(const sampler &s, const V<F, 2> &p, const O &...o) const { if (tm_quads) tm_apart(); const auto m = one(); return each_one([&](int i) { return m.sample(s, place2(p, i), o...); }); }
  TM_IN F sample(const sampler &s, const V<F, 2> &p, const level &l) const { const auto m = one(); return each_one([&](int i) { return m.sample(s, place2(p, i), metal::level(l.v.v[i])); }); }
  template <class... O> TM_IN F sample_compare(const sampler &s, const V<F, 2> &p, const F &to, const O &...o) const { const auto m = one(); return each_one([&](int i) { return m.sample_compare(s, place2(p, i), to.v[i], o...); }); }
  TM_IN F4 gather(const sampler &s, const V<F, 2> &p) const { const auto m = one(); return each_pixel([&](int i) { return m.gather(s, place2(p, i)); }); }
  TM_IN F4 gather_compare(const sampler &s, const V<F, 2> &p, const F &to) const { const auto m = one(); return each_pixel([&](int i) { return m.gather_compare(s, place2(p, i), to.v[i]); }); }
  TM_IN F sample_compare(const sampler &s, const V<F, 2> &p, const F &to) const {
    f8 o;
    if (__builtin_expect(compared8(t, s.v, p.x.v, p.y.v, to.v, &o), 1)) return o;
    const auto m = one();
    return each_one([&](int i) { return m.sample_compare(s, place2(p, i), to.v[i]); });
  }
  TM_IN F read(const V<U, 2> &p) const {
    if (__builtin_expect(plain_depth(t), 1)) {  // 0 outside
      const i8 in = (i8)(p.x.v < t->width[0]) & (i8)(p.y.v < t->height[0]);
      return (f8)((i8)depth8(t, (i8)p.x.v & in, (i8)p.y.v & in) & in);
    }
    const auto m = one();
    return each_one([&](int i) { return m.read(uint2{p.x.v[i], p.y.v[i]}); });
  }
  TM_IN U get_width() const { return U(t ? t->width[0] : 0u); }
  TM_IN U get_height() const { return U(t ? t->height[0] : 0u); }
  TM_IN U get_width(const U &l) const { return size8(t, t ? t->width : nullptr, l); }
  TM_IN U get_height(const U &l) const { return size8(t, t ? t->height : nullptr, l); }
  TM_IN U get_num_mip_levels() const { return U(t ? t->levels : 0u); }
};
template <class T, access A = access::sample> struct depth2d_array {
  const TMTexture *t;
  TM_IN depth2d_array(const TMTexture *t = nullptr) : t(t) {}
  TM_IN metal::depth2d_array<float> one() const { return metal::depth2d_array<float>{t}; }
  TM_IN F sample(const sampler &s, const V<F, 2> &p, const U &n) const { if (tm_quads) tm_apart(); const auto m = one(); return each_one([&](int i) { return m.sample(s, place2(p, i), n.v[i]); }); }
  TM_IN F sample(const sampler &s, const V<F, 2> &p, const U &n, const level &l) const { const auto m = one(); return each_one([&](int i) { return m.sample(s, place2(p, i), n.v[i], metal::level(l.v.v[i])); }); }
  template <class... O> TM_IN F sample_compare(const sampler &s, const V<F, 2> &p, const U &n, const F &to, const O &...o) const { const auto m = one(); return each_one([&](int i) { return m.sample_compare(s, place2(p, i), n.v[i], to.v[i], o...); }); }
  TM_IN F4 gather(const sampler &s, const V<F, 2> &p, const U &n) const { const auto m = one(); return each_pixel([&](int i) { return m.gather(s, place2(p, i), n.v[i]); }); }
  TM_IN F4 gather_compare(const sampler &s, const V<F, 2> &p, const U &n, const F &to) const { const auto m = one(); return each_pixel([&](int i) { return m.gather_compare(s, place2(p, i), n.v[i], to.v[i]); }); }
  TM_IN U get_width() const { return U(t ? t->width[0] : 0u); }
  TM_IN U get_height() const { return U(t ? t->height[0] : 0u); }
  TM_IN U get_width(const U &l) const { return size8(t, t ? t->width : nullptr, l); }
  TM_IN U get_height(const U &l) const { return size8(t, t ? t->height : nullptr, l); }
  TM_IN U get_num_mip_levels() const { return U(t ? t->levels : 0u); }
};
// The one channel of a volume at eight places, as in tm_look_level. False where that isn't enough.
template <int Format> TM_IN f8 volume_number(const i8 &word) {
  if constexpr (Format == 10) return __builtin_convertvector(word & 255, f8) * (1 / 255.f);
  else if constexpr (Format == 20) return __builtin_convertvector(word & 65535, f8) * (1 / 65535.f);
  else if constexpr (Format == 23) return __builtin_convertvector(word & 65535, f8);
  else if constexpr (Format == 24) return __builtin_convertvector((word << 16) >> 16, f8);
  else if constexpr (Format == 25) { uint16_t h[8]; for (int i = 0; i < L; i++) h[i] = (uint16_t)word[i]; return halves8(h); }
  else return (f8)word;
}
// 32 bits at each of eight places, counted in bytes
TM_IN i8 words8(const uint8_t *base, const i8 &at) {
#ifdef __AVX2__
  typedef __attribute__((vector_size(32))) int G;
  return (i8)__builtin_ia32_gatherd_d256((G){}, (const int *)base, (G)at, (G)(i8)(at | -1), 1);
#else
  i8 o;
  for (int i = 0; i < L; i++) { int v; memcpy(&v, base + (uint32_t)at[i], 4); o[i] = v; }
  return o;
#endif
}
template <int Format, int Bytes> __attribute__((noinline)) static void volume_look(const uint8_t *base, int row, int sheet, const i8 *x, const i8 *y, const i8 *z, const f8 *f, f8 *out) {
  const i8 z0 = z[0] * sheet, z1 = z[1] * sheet, y0 = y[0] * row, y1 = y[1] * row, left = x[0] * Bytes, right = x[1] * Bytes;
  const bool together = Bytes == 2 && !any_of((i8)(x[1] != x[0] + 1));
  // A word that starts at a multiple of four never leaves the volume.
  const auto one = [&](const i8 &at) { return volume_number<Format>(Bytes == 4 ? words8(base, at) : (i8)((u8)words8(base, at & ~3) >> (u8)((at & 3) * 8))); };
  const auto line = [&](const i8 &start) {
    f8 a, b;
    if (together) { const i8 both = words8(base, start + left); a = volume_number<Format>(both), b = volume_number<Format>((i8)((u8)both >> 16)); }
    else a = one(start + left), b = one(start + right);
    return a + (b - a) * f[0];
  };
  const f8 a = line(z0 + y0), b = line(z0 + y1), c = line(z1 + y0), d = line(z1 + y1), near = a + (b - a) * f[1], far = c + (d - c) * f[1];
  *out = near + (far - near) * f[2];
}
__attribute__((noinline)) static bool volume8(const TMTexture *t, const TMSampler &s, const V<F, 3> &p, f8 *out) {
  if (!t || !t->levels || t->swizzled || !t->volume || t->depth < 2 || (s.mip && t->levels > 1) || !s.min || !s.mag) return false;
  const int size[3] = {(int)t->width[0], (int)t->height[0], (int)t->depth}, modes[3] = {(int)s.s, (int)s.t, (int)s.r};
  const size_t row = t->stride[0], sheet = row * size[1];
  if (sheet * size[2] > 0x7fffffff || (uintptr_t)t->bytes[0] % 4 || row % 4) return false;
  const f8 *places[3] = {&p.x.v, &p.y.v, &p.z.v};
  i8 i[3][2];
  f8 f[3];
  for (int k = 0; k < 3; k++) {
    f8 at = s.pixels ? *places[k] : *places[k] * (float)size[k];
    at = vmin(vmax(at, -1e6f), 1e6f) - 0.5f;
    const f8 low = vfloor(at);
    f[k] = at - low, i[k][0] = __builtin_convertvector(low, i8), i[k][1] = i[k][0] + 1;
    if (!wrapped(i[k][0], size[k], modes[k]) || !wrapped(i[k][1], size[k], modes[k])) return false;
  }
#define TM_VOLUME(N, BYTES) case N: volume_look<N, BYTES>(t->bytes[0], (int)row, (int)sheet, i[0], i[1], i[2], f, out); return true;
  switch (t->format) { TM_VOLUME(10, 1) TM_VOLUME(20, 2) TM_VOLUME(23, 2) TM_VOLUME(24, 2) TM_VOLUME(25, 2) TM_VOLUME(55, 4) }
#undef TM_VOLUME
  return false;
}
template <class P> TM_IN float3 place3(const P &p, int i) { return float3{p.x.v[i], p.y.v[i], p.z.v[i]}; }
template <class P> TM_IN uint3 pixel3(const P &p, int i) { return uint3{(uint)p.x.v[i], (uint)p.y.v[i], (uint)p.z.v[i]}; }
template <class E, class P, access A> struct tm_volume {
  const TMTexture *t;
  TM_IN tm_volume(const TMTexture *t = nullptr) : t(t) {}
  TM_IN metal::texture3d<P, A> one() const { return metal::texture3d<P, A>{t}; }
  template <class G> TM_IN V<E, 4> each(G g) const { V<E, 4> o; for (int i = 0; i < L; i++) { const auto c = g(i); for (int k = 0; k < 4; k++) o.v[k].v[i] = c[k]; } return o; }
  TM_IN bool fast(const sampler &s, const V<F, 3> &p, V<E, 4> &o) const {
    f8 x;
    if (!volume8(t, s.v, p, &x)) return false;
    o = V<E, 4>(E(0)), o.v[0] = E(F(x)), o.v[3] = E(1);
    return true;
  }
  TM_IN V<E, 4> sample(const sampler &s, const V<F, 3> &p) const {
    V<E, 4> o;
    if (__builtin_expect(fast(s, p, o), 1)) return o;
    if (tm_quads && t && t->levels > 1) tm_apart();
    const auto m = one();
    return each([&](int i) { return m.sample(s, place3(p, i)); });
  }
  TM_IN V<E, 4> sample(const sampler &s, const V<F, 3> &p, const level &l) const {
    V<E, 4> o;
    if (t && t->levels == 1 && s.v.min == s.v.mag && fast(s, p, o)) return o;
    const auto m = one();
    return each([&](int i) { return m.sample(s, place3(p, i), metal::level(l.v.v[i])); });
  }
  TM_IN V<E, 4> sample(const sampler &s, const V<F, 3> &p, const V<I, 3> &by) const {
    if (tm_quads && t && t->levels > 1) tm_apart();
    const auto m = one();
    return each([&](int i) { return m.sample(s, place3(p, i), int3{by.x.v[i], by.y.v[i], by.z.v[i]}); });
  }
  TM_IN V<E, 4> read(const V<U, 3> &p) const { const auto m = one(); return each([&](int i) { return m.read(pixel3(p, i)); }); }
  TM_IN V<E, 4> read(const V<U, 3> &p, const U &l) const { const auto m = one(); return each([&](int i) { return m.read(pixel3(p, i), l.v[i]); }); }
  template <class C> TM_IN void write(const i8 &on, const C &c, const V<U, 3> &p) const {
    const auto m = one();
    for (int i = 0; i < L; i++) if (on[i]) { decltype(m.read(uint3{})) all; for (int k = 0; k < 4; k++) all[k] = at<E>(c, of<C>::N == 1 ? 0 : k).v[i]; m.write(all, pixel3(p, i)); }
  }
  TM_IN U get_width() const { return U(t ? t->width[0] : 0u); }
  TM_IN U get_height() const { return U(t ? t->height[0] : 0u); }
  TM_IN U get_depth() const { return U(t ? t->depth : 0u); }
  TM_IN U get_num_mip_levels() const { return U(t ? t->levels : 0u); }
};
template <class T, access A = access::sample> struct texture3d;
template <access A> struct texture3d<F, A> : tm_volume<F, float, A> { using tm_volume<F, float, A>::tm_volume; };
template <access A> struct texture3d<I, A> : tm_volume<I, int, A> { using tm_volume<I, int, A>::tm_volume; };
template <access A> struct texture3d<U, A> : tm_volume<U, uint, A> { using tm_volume<U, uint, A>::tm_volume; };
template <class T, access A = access::sample> struct texturecube;
template <access A> struct texturecube<F, A> {
  const TMTexture *t;
  TM_IN texturecube(const TMTexture *t = nullptr) : t(t) {}
  TM_IN metal::texturecube<float> one() const { return metal::texturecube<float>{t}; }
  TM_IN F4 sample(const sampler &s, const V<F, 3> &p) const { return sample(s, p, bias(0.f)); }
  TM_IN F4 sample(const sampler &s, const V<F, 3> &p, const bias &b) const {
    F4 o;
    if (__builtin_expect(around8(t, s.v, p, detail(p, b.v.v), &o), 1)) return o;
    const auto m = one();
    auto one3 = [](const V<F, 3> &a, int i) { return float3{a.x.v[i], a.y.v[i], a.z.v[i]}; };
    if (!tm_quads) return each_pixel([&](int i) { return m.sample(s, one3(p, i), metal::bias(b.v.v[i])); });
    const F far = exp2(b.v);  // a larger step to the neighbors asks for a smaller level
    const V<F, 3> x = dfdx(p) * far, y = dfdy(p) * far;
    return each_pixel([&](int i) { return m.sample(s, one3(p, i), metal::gradientcube(one3(x, i), one3(y, i))); });
  }
  // How far the direction turns from pixel to pixel, as a share of the side
  TM_IN f8 detail(const V<F, 3> &p, const f8 &bias) const {
    if (!tm_quads || !t) return bias;
    const V<F, 3> x = tm_across(p), y = tm_down(p);
    const f8 a = vmax(vmax(vmax(p.x.v, -p.x.v), vmax(p.y.v, -p.y.v)), vmax(vmax(p.z.v, -p.z.v), (f8)1e-12f)), size = t->width[0] * 0.5f / a;
    return 0.5f * log2(F(vmax(vmax(dot(x, x).v, dot(y, y).v) * size * size, (f8)1e-12f))).v + bias;
  }
  TM_IN F4 sample(const sampler &s, const V<F, 3> &p, const level &l) const { F4 o; if (__builtin_expect(around8(t, s.v, p, l.v.v, &o), 1)) return o; const auto m = one(); return each_pixel([&](int i) { return m.sample(s, float3{p.x.v[i], p.y.v[i], p.z.v[i]}, metal::level(l.v.v[i])); }); }
  TM_IN F4 read(const V<U, 2> &p, const U &face, const U &l = U(0u)) const { const auto m = one(); return each_pixel([&](int i) { return m.read(uint2{p.x.v[i], p.y.v[i]}, face.v[i], l.v[i]); }); }
  template <class C> TM_IN void write(const i8 &m, const C &c, const V<U, 2> &p, const U &face, const U &l = U(0u)) const { F4 all; for (int k = 0; k < 4; k++) all.v[k] = at<F>(c, of<C>::N == 1 ? 0 : k); slices8(t, m, p, all, face, l); }
  TM_IN U get_width() const { return U(t ? t->width[0] : 0u); }
  TM_IN U get_height() const { return U(t ? t->height[0] : 0u); }
  TM_IN U get_width(const U &l) const { return size8(t, t ? t->width : nullptr, l); }
  TM_IN U get_height(const U &l) const { return size8(t, t ? t->height : nullptr, l); }
  TM_IN U get_num_mip_levels() const { return U(t ? t->levels : 0u); }
};
template <class T, access A = access::sample> struct texture2d_array;
template <access A> struct texture2d_array<F, A> {
  const TMTexture *t;
  TM_IN texture2d_array(const TMTexture *t = nullptr) : t(t) {}
  TM_IN metal::texture2d_array<float> one() const { return metal::texture2d_array<float>{t}; }
  TM_IN F4 sample(const sampler &s, const V<F, 2> &p, const U &n) const { if (tm_quads) tm_apart(); const auto m = one(); return each_pixel([&](int i) { return m.sample(s, place2(p, i), n.v[i]); }); }
  TM_IN F4 sample(const sampler &s, const V<F, 2> &p, const U &n, const level &l) const { const auto m = one(); return each_pixel([&](int i) { return m.sample(s, place2(p, i), n.v[i], metal::level(l.v.v[i])); }); }
  TM_IN F4 sample(const sampler &s, const V<F, 2> &p, const U &n, const gradient2d &g) const { const auto m = one(); return each_pixel([&](int i) { return m.sample(s, place2(p, i), n.v[i], metal::gradient2d(place2(g.x, i), place2(g.y, i))); }); }
  TM_IN F4 read(const V<U, 2> &p, const U &n, const U &level = U(0)) const { const auto m = one(); return each_pixel([&](int i) { return m.read(uint2{p.x.v[i], p.y.v[i]}, n.v[i], level.v[i]); }); }
  template <class C> TM_IN void write(const i8 &m, const C &c, const V<U, 2> &p, const U &n, const U &l = U(0u)) const { F4 all; for (int k = 0; k < 4; k++) all.v[k] = at<F>(c, of<C>::N == 1 ? 0 : k); slices8(t, m, p, all, n, l); }
  TM_IN U get_array_size() const { return U(one().get_array_size()); }
  TM_IN U get_width() const { return U(t ? t->width[0] : 0u); }
  TM_IN U get_height() const { return U(t ? t->height[0] : 0u); }
  TM_IN U get_width(const U &l) const { return size8(t, t ? t->width : nullptr, l); }
  TM_IN U get_height(const U &l) const { return size8(t, t ? t->height : nullptr, l); }
  TM_IN U get_num_mip_levels() const { return U(t ? t->levels : 0u); }
};
// Eight places in a layer. False where some lie on its edge: outside it is clear.
__attribute__((noinline)) static bool layer8(const SwiftUI::Layer &l, f8 x, f8 y, F4 *out) {
  const TMTexture *t = l.tex.t;
  x = x * l.scale + l.origin.x, y = y * l.scale + l.origin.y;
  if (t && t->levels && !any_of((i8)(x > -0.5f) & (i8)(y > -0.5f) & (i8)(x < t->width[0] + 0.5f) & (i8)(y < t->height[0] + 0.5f)) && !any_of((i8)(x != x) | (i8)(y != y))) { *out = F4(0.f); return true; }
  return sample8(t, TMSampler{.s = 4, .t = 4, .mag = 1, .min = 1, .pixels = 1}, x, y, out, 0, true);
}
struct Layer {
  SwiftUI::Layer l;
  TM_IN F4 sample(const V<F, 2> &p) const {
    F4 o;
    if (__builtin_expect(layer8(l, p.x.v, p.y.v, &o), 1)) return o;
    return each_pixel([&](int i) { return l.sample(float2{p.x.v[i], p.y.v[i]}); });
  }
};
// Numbers in memory, given to the shader
template <class T> struct Array {
  typedef typename of<T>::E E;
  static constexpr int N = of<T>::N, step = N == 3 ? 4 : N;
  int *p;  // floats or ints
  i8 from = 0;  // where it starts for each pixel
  TM_IN Array(const int *p) : p((int *)p) {}
  TM_IN Array(const int *p, const i8 &from) : p((int *)p), from(from) {}
  template <class A> TM_IN Array operator+(const A &a) const { if constexpr (of<A>::wide) return Array(p, from + I(a).v); else return Array(p + (long)a * step, from); }
  template <class A> TM_IN Array operator-(const A &a) const { if constexpr (of<A>::wide) return Array(p, from - I(a).v); else return Array(p - (long)a * step, from); }
  TM_IN const T operator*() const { return (*this)[0]; }
  TM_IN explicit operator bool() const { return p; }
  // Pixels that don't take part point where one does that takes part: elsewhere there may be no memory.
  TM_IN void keep(const i8 &m) { from = tm_place(m, I(from)).v; }
  // Values to the places where the mask is set
  template <class J, class A> TM_IN void put(const i8 &m, const J &i, const A &a) const {
    const I at_(i);
    T v; for (int k = 0; k < N; k++) wide::put(v, k, at<E>(a, k));
    for (int j = 0; j < L; j++) if (m[j]) for (int k = 0; k < N; k++) { const auto one = at<E>(v, k).v[j]; memcpy(p + ((long)at_.v[j] + from[j]) * step + k, &one, 4); }
  }
  TM_IN const T operator[](const I &i) const { T o; for (int k = 0; k < N; k++) { i8 t; for (int j = 0; j < L; j++) t[j] = p[((long)i.v[j] + from[j]) * step + k]; wide::put(o, k, E((decltype(E::v))t)); } return o; }
  TM_IN const T operator[](int i) const { return (*this)[I(i)]; }
  TM_IN const T operator[](const U &i) const { return (*this)[I(i)]; }
  TM_IN const T operator[](unsigned i) const { return (*this)[(int)i]; }
};
template <class T> TM_IN i8 tm_mask(const Array<T> &a) { return a.p ? ~(i8)0 : (i8)0; }  // `more ? more[i] : 0`
// Structs in memory, given to the shader. tm_row, which metalc writes, reads one.
template <class T> struct Rows {
  const void *p;
  i8 from = 0;
  template <class A> TM_IN Rows operator+(const A &a) const { return Rows{p, from + I(a).v}; }
  template <class A> TM_IN Rows operator-(const A &a) const { return Rows{p, from - I(a).v}; }
  TM_IN const T operator*() const { return (*this)[0]; }
  TM_IN void keep(const i8 &m) { from = tm_place(m, I(from)).v; }
  template <class J> TM_IN void put(const i8 &m, const J &i, const T &a) const { const i8 at = I(i).v + from; for (int j = 0; j < L; j++) if (m[j]) tm_unrow(a, (void *)p, at[j], j); }
  TM_IN const T operator[](const I &place) const {
    const I i(place.v + from);
    T o;
    tm_row(o, p, i.v[0]);
    i8 left = i.v != i.v[0];
    while (__builtin_expect(any_of(left), 0)) {
      int k = 0;
      while (!left[k]) k++;
      T other;
      tm_row(other, p, i.v[k]);
      const i8 mine = i.v == i.v[k];
      o = tm_pick(mine, other, o);
      left &= ~mine;
    }
    return o;
  }
  TM_IN const T operator[](int i) const { return (*this)[I(i)]; }
  TM_IN const T operator[](const U &i) const { return (*this)[I(i)]; }
  TM_IN const T operator[](unsigned i) const { return (*this)[(int)i]; }
};
template <class A, class C, TM_WHEN(of<A>::any && of<C>::any)> TM_IN auto divide(const A &a, const C &b) { return a / b; }
namespace fast { using namespace wide; }
namespace precise { using namespace wide; }

// What metalc's wrappers use
template <class T> TM_IN T value(const TMValue &v) {
  typedef typename of<T>::E E;
  T o; for (int k = 0; k < of<T>::N; k++) put(o, k, E((decltype(E::v))(i8)((const int *)v.data)[k])); return o;
}
TM_IN F4 colors(const float *c) {
  typedef float P __attribute__((ext_vector_type(L * 4)));
  P p;
  memcpy(&p, c, sizeof p);
  F4 o;
#define TM_COLOR(k) __builtin_shufflevector(p, p, k, k + 4, k + 8, k + 12, k + 16, k + 20, k + 24, k + 28)
  o.v[0] = F(TM_COLOR(0)), o.v[1] = F(TM_COLOR(1)), o.v[2] = F(TM_COLOR(2)), o.v[3] = F(TM_COLOR(3));
  return o;
}
template <class T> TM_IN void store(float *out, const T &c) {
  const f8 x = at<F>(c, 0).v, y = at<F>(c, 1).v, z = of<T>::N > 2 ? at<F>(c, of<T>::N > 2 ? 2 : 0).v : (f8)0.f, w = of<T>::N > 3 ? at<F>(c, of<T>::N > 3 ? 3 : 0).v : (f8)1.f;
  for (int i = 0; i < L; i += 8) {
    typedef float P __attribute__((ext_vector_type(8)));
    P a, b, d, e;
    memcpy(&a, (const char *)&x + i * 4, 32), memcpy(&b, (const char *)&y + i * 4, 32), memcpy(&d, (const char *)&z + i * 4, 32), memcpy(&e, (const char *)&w + i * 4, 32);
    const P lo = __builtin_shufflevector(a, b, 0, 8, 1, 9, 2, 10, 3, 11), lo2 = __builtin_shufflevector(d, e, 0, 8, 1, 9, 2, 10, 3, 11);
    const P hi = __builtin_shufflevector(a, b, 4, 12, 5, 13, 6, 14, 7, 15), hi2 = __builtin_shufflevector(d, e, 4, 12, 5, 13, 6, 14, 7, 15);
    const P r[4] = {__builtin_shufflevector(lo, lo2, 0, 1, 8, 9, 2, 3, 10, 11), __builtin_shufflevector(lo, lo2, 4, 5, 12, 13, 6, 7, 14, 15),
                    __builtin_shufflevector(hi, hi2, 0, 1, 8, 9, 2, 3, 10, 11), __builtin_shufflevector(hi, hi2, 4, 5, 12, 13, 6, 7, 14, 15)};
    memcpy(out + i * 4, r, sizeof r);
  }
}
}  // namespace wide
