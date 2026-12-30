// The two loops that networks and matrix products spend their time in, for the widest vectors the processor has.
#include <stddef.h>

typedef float V __attribute__((vector_size(64), aligned(4)));   // the compiler splits it where the processor has less

/// y[j] += the sum of a[k * aStep] * x[k * step + j]. The sums stay in registers while k runs.
static inline __attribute__((always_inline)) void rows_in(float *y, const float *x, ptrdiff_t step, const float *a, ptrdiff_t aStep, ptrdiff_t rows, ptrdiff_t n) {
#pragma clang fp contract(fast)
  ptrdiff_t j = 0;
  for (; j + 128 <= n; j += 128) {
    V *o = (V *)(y + j), s0 = o[0], s1 = o[1], s2 = o[2], s3 = o[3], s4 = o[4], s5 = o[5], s6 = o[6], s7 = o[7];
    for (ptrdiff_t k = 0; k < rows; k++) {
      const V *p = (const V *)(x + k * step + j); float c = a[k * aStep];
      s0 += p[0] * c, s1 += p[1] * c, s2 += p[2] * c, s3 += p[3] * c, s4 += p[4] * c, s5 += p[5] * c, s6 += p[6] * c, s7 += p[7] * c;
    }
    o[0] = s0, o[1] = s1, o[2] = s2, o[3] = s3, o[4] = s4, o[5] = s5, o[6] = s6, o[7] = s7;
  }
  for (; j + 32 <= n; j += 32) {
    V *o = (V *)(y + j), s0 = o[0], s1 = o[1];
    for (ptrdiff_t k = 0; k < rows; k++) { const V *p = (const V *)(x + k * step + j); float c = a[k * aStep]; s0 += p[0] * c, s1 += p[1] * c; }
    o[0] = s0, o[1] = s1;
  }
  for (; j + 16 <= n; j += 16) {
    V *o = (V *)(y + j), s = o[0];
    for (ptrdiff_t k = 0; k < rows; k++) s += *(const V *)(x + k * step + j) * a[k * aStep];
    o[0] = s;
  }
  if (j < n) for (ptrdiff_t k = 0; k < rows; k++) { const float *p = x + k * step; float c = a[k * aStep]; for (ptrdiff_t i = j; i < n; i++) y[i] += p[i] * c; }
}
static inline __attribute__((always_inline)) float dot_in(const float *a, const float *b, ptrdiff_t n) {
#pragma clang fp contract(fast)
  V s0 = {}, s1 = {}; ptrdiff_t i = 0;
  for (; i + 32 <= n; i += 32) { const V *p = (const V *)(a + i), *q = (const V *)(b + i); s0 += p[0] * q[0], s1 += p[1] * q[1]; }
  for (; i + 16 <= n; i += 16) s0 += *(const V *)(a + i) * *(const V *)(b + i);
  s0 += s1; float sum = 0; for (int k = 0; k < 16; k++) sum += s0[k];
  for (; i < n; i++) sum += a[i] * b[i];
  return sum;
}

#if defined(__x86_64__)
#define WIDE __attribute__((target("avx512f,avx512vl,avx2,fma")))
#define HALF __attribute__((target("avx2,fma")))
WIDE static void rows_wide(float *y, const float *x, ptrdiff_t s, const float *a, ptrdiff_t t, ptrdiff_t r, ptrdiff_t n) { rows_in(y, x, s, a, t, r, n); }
HALF static void rows_half(float *y, const float *x, ptrdiff_t s, const float *a, ptrdiff_t t, ptrdiff_t r, ptrdiff_t n) { rows_in(y, x, s, a, t, r, n); }
WIDE static float dot_wide(const float *a, const float *b, ptrdiff_t n) { return dot_in(a, b, n); }
HALF static float dot_half(const float *a, const float *b, ptrdiff_t n) { return dot_in(a, b, n); }
static int width() { __builtin_cpu_init(); return __builtin_cpu_supports("avx512f") && __builtin_cpu_supports("avx512vl") ? 2 : __builtin_cpu_supports("avx2") && __builtin_cpu_supports("fma") ? 1 : 0; }
static const int wide = width();
#endif

extern "C" void cm_rows(float *y, const float *x, ptrdiff_t step, const float *a, ptrdiff_t aStep, ptrdiff_t rows, ptrdiff_t n) {
#if defined(__x86_64__)
  if (wide == 2) return rows_wide(y, x, step, a, aStep, rows, n);
  if (wide == 1) return rows_half(y, x, step, a, aStep, rows, n);
#endif
  rows_in(y, x, step, a, aStep, rows, n);
}
extern "C" float cm_dot(const float *a, const float *b, ptrdiff_t n) {
#if defined(__x86_64__)
  if (wide == 2) return dot_wide(a, b, n);
  if (wide == 1) return dot_half(a, b, n);
#endif
  return dot_in(a, b, n);
}
/// Adds (0), subtracts (1), multiplies (2) or divides (3) n pairs; `one` says that a (1) or b (2) is a single number.
extern "C" void cm_pairs(float *__restrict o, const float *a, const float *b, int what, int one, ptrdiff_t n) {
#define ALL(X, Y) \
  switch (what) { \
    case 0: for (ptrdiff_t i = 0; i < n; i++) o[i] = X + Y; break; \
    case 1: for (ptrdiff_t i = 0; i < n; i++) o[i] = X - Y; break; \
    case 2: for (ptrdiff_t i = 0; i < n; i++) o[i] = X * Y; break; \
    default: for (ptrdiff_t i = 0; i < n; i++) o[i] = X / Y; \
  }
  if (one == 1) { float c = *a; ALL(c, b[i]) } else if (one == 2) { float c = *b; ALL(a[i], c) } else { ALL(a[i], b[i]) }
#undef ALL
}
