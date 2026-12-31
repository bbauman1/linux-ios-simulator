// What fragment functions need on top of tapsim_metal_wide.h: values out of buffers, what lies between three corners, and colours
// into targets. metalc includes it in the second version of such a function.
#pragma once
#include "tapsim_metal_wide.h"
#undef discard_fragment

namespace wide {
template <class E> struct Lane;
template <> struct Lane<F> { typedef float T; };
template <> struct Lane<I> { typedef int T; };
template <> struct Lane<U> { typedef unsigned T; };
template <> struct Lane<B> { typedef bool T; };
// The same value in all eight pixels, from how the ordinary version has it in memory
template <class T, class P> TM_IN void spread(T &o, const P &p) {
  if constexpr (of<T>::any) {
    typedef typename of<T>::E E;
    if constexpr (of<T>::N == 1) o = E((typename Lane<E>::T)p);
    else for (int i = 0; i < of<T>::N; i++) put(o, i, E((typename Lane<E>::T)p[i]));
  } else o = p;
}
template <int C, int R, class P> TM_IN void spread(Mat<C, R> &o, const P &p) { for (int c = 0; c < C; c++) spread(o.columns[c], p.columns[c]); }
template <class T, class P, size_t N> TM_IN void spread(T (&o)[N], const P (&p)[N]) { for (size_t i = 0; i < N; i++) spread(o[i], p[i]); }
// One pixel's value, as the ordinary version has it in memory
// Pointers, samplers and textures in a struct: alike for all pixels
template <class T, class P> TM_IN void tm_object(T &o, const P &p) { if constexpr (__is_pointer(P)) o = T{(decltype(o.p))(p ? p : (const void *)tm_nothing)}; else o = T(p.t); }
TM_IN void tm_object(sampler &o, const metal::sampler &p) { o = p; }
template <class T, class P, size_t N> TM_IN void tm_object(array<T, N> &o, const metal::array<P, N> &p) { for (size_t i = 0; i < N; i++) if constexpr (of<T>::any) spread(o.v[i], p.v[i]); else tm_object(o.v[i], p.v[i]); }
template <class T, class P> TM_IN void one_of(const T &o, P &p, int j) {
  if constexpr (of<T>::any) {
    typedef typename of<T>::E E;
    if constexpr (of<T>::N == 1) p = (typename Lane<E>::T)o.v[j];
    else for (int i = 0; i < of<T>::N; i++) p[i] = (typename Lane<E>::T)at<E>(o, i).v[j];
  } else p = o;
}
template <int C, int R, class P> TM_IN void one_of(const Mat<C, R> &o, P &p, int j) { for (int c = 0; c < C; c++) one_of(o.columns[c], p.columns[c], j); }
template <class T, class P, size_t N> TM_IN void one_of(const T (&o)[N], P (&p)[N], int j) { for (size_t i = 0; i < N; i++) one_of(o[i], p[i], j); }

// A vertex's result between the three corners of a triangle
template <class T, class P> TM_IN void between(T &o, const P &a, const P &b, const P &c, const f8 *w) {
  static_assert(of<T>::rank == 3);
  if constexpr (of<T>::N == 1) o = F(a * w[0] + b * w[1] + c * w[2]);
  else for (int i = 0; i < of<T>::N; i++) put(o, i, F(a[i] * w[0] + b[i] * w[1] + c[i] * w[2]));
}
template <class T, class P, size_t N> TM_IN void between(T (&o)[N], const P (&a)[N], const P (&b)[N], const P (&c)[N], const f8 *w) { for (size_t i = 0; i < N; i++) between(o[i], a[i], b[i], c[i], w); }

// A thread's place, with as many parts as the function asks for
template <class T> TM_IN T tm_threads(const U &x, const U &y, const U &z) {
  if constexpr (of<T>::N == 1) return x;
  else { T o; o.v[0] = x, o.v[1] = y; if constexpr (of<T>::N == 3) o.v[2] = z; return o; }
}

// Pixels that discard_fragment() took out
static thread_local i8 tm_gone;
TM_IN void tm_discard(const B &m) { tm_gone |= m.v; }
TM_IN void discard_fragment() { tm_gone = -1; }

// Eight colours for target n of `targets`
template <class T> TM_IN void color(float *out, int targets, int n, const T &c) {
  static_assert(of<T>::rank == 3);
  const F y = of<T>::N > 1 ? at<F>(c, of<T>::N > 1 ? 1 : 0) : F(0), z = of<T>::N > 2 ? at<F>(c, of<T>::N > 2 ? 2 : 0) : F(0), w = of<T>::N > 3 ? at<F>(c, of<T>::N > 3 ? 3 : 0) : F(1);
  V<F, 4> all; all.v[0] = at<F>(c, 0), all.v[1] = y, all.v[2] = z, all.v[3] = w;
  if (targets == 1) { store(out, all); return; }
  alignas(32) float t[L * 4];
  store(t, all);
  for (int i = 0; i < L; i++) memcpy(out + (i * targets + n) * 4, t + i * 4, 16);
}
}  // namespace wide
