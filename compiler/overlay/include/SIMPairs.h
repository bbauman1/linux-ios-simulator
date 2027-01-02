#pragma once
// Pairs of different types can be compared, as with Apple's C++ library and GCC's from version 14 on: a map with pairs of strings as keys is
// asked with a pair of string views. simbuild gives this to the files that look up a pair.
#include <utility>
#if defined(__GLIBCXX__) && _GLIBCXX_RELEASE < 14 && __cplusplus >= 202002L
#include <compare>
#include <type_traits>
namespace std {
template <class A, class B, class C, class D>
  requires(!(is_same_v<A, C> && is_same_v<B, D>)) && requires(const A &a, const B &b, const C &c, const D &d) { a < c; c < a; b < d; }
constexpr bool operator<(const pair<A, B> &x, const pair<C, D> &y) { return x.first < y.first || (!(y.first < x.first) && x.second < y.second); }
template <class A, class B, class C, class D>
  requires(!(is_same_v<A, C> && is_same_v<B, D>)) && requires(const A &a, const B &b, const C &c, const D &d) { a == c; b == d; }
constexpr bool operator==(const pair<A, B> &x, const pair<C, D> &y) { return x.first == y.first && x.second == y.second; }
}
#endif
