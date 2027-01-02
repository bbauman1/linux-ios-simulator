#pragma once
// Apple's simulators on current Macs run ARM code, so some apps use its vector functions without asking for the processor. On other
// processors these do the same with clang's vectors. They are the common ones, not all; each works on its lanes as ARM documents it.
#if defined(__ARM_NEON) || defined(__ARM_NEON__)
#include_next <arm_neon.h>
#else
#include <stdint.h>
#include <string.h>
typedef float float32_t;
typedef double float64_t;
#define SIM_NEON static inline __attribute__((always_inline, unused))
// Everything for one kind of number: T the number, V a short name, U its unsigned kind, N and D the lanes of 16 and of 8 bytes.
#define SIM_NEON_TYPE(T, D, N) \
  typedef T##_t T##x##D##_t __attribute__((vector_size(8))); \
  typedef T##_t T##x##N##_t __attribute__((vector_size(16)));
SIM_NEON_TYPE(uint8, 8, 16) SIM_NEON_TYPE(int8, 8, 16) SIM_NEON_TYPE(uint16, 4, 8) SIM_NEON_TYPE(int16, 4, 8)
SIM_NEON_TYPE(uint32, 2, 4) SIM_NEON_TYPE(int32, 2, 4) SIM_NEON_TYPE(uint64, 1, 2) SIM_NEON_TYPE(int64, 1, 2) SIM_NEON_TYPE(float32, 2, 4)
#define SIM_NEON_ALL(T, W, q, V, UW) \
  SIM_NEON W vld1##q##_##V(const T *p) { W r; memcpy(&r, p, sizeof r); return r; } \
  SIM_NEON void vst1##q##_##V(T *p, W v) { memcpy(p, &v, sizeof v); } \
  SIM_NEON W vdup##q##_n_##V(T x) { W r; for (unsigned i = 0; i < sizeof r / sizeof x; i++) r[i] = x; return r; } \
  SIM_NEON W vmov##q##_n_##V(T x) { return vdup##q##_n_##V(x); } \
  SIM_NEON W vadd##q##_##V(W a, W b) { return a + b; } \
  SIM_NEON W vsub##q##_##V(W a, W b) { return a - b; } \
  SIM_NEON UW vceq##q##_##V(W a, W b) { return (UW)(a == b); } \
  SIM_NEON UW vcgt##q##_##V(W a, W b) { return (UW)(a > b); } \
  SIM_NEON UW vcge##q##_##V(W a, W b) { return (UW)(a >= b); } \
  SIM_NEON UW vclt##q##_##V(W a, W b) { return (UW)(a < b); } \
  SIM_NEON UW vcle##q##_##V(W a, W b) { return (UW)(a <= b); } \
  SIM_NEON W vmin##q##_##V(W a, W b) { UW m = (UW)(a < b); return (W)(((UW)a & m) | ((UW)b & ~m)); } \
  SIM_NEON W vmax##q##_##V(W a, W b) { UW m = (UW)(a > b); return (W)(((UW)a & m) | ((UW)b & ~m)); } \
  SIM_NEON W vbsl##q##_##V(UW m, W a, W b) { return (W)(((UW)a & m) | ((UW)b & ~m)); } \
  SIM_NEON T vminv##q##_##V(W a) { T r = a[0]; for (unsigned i = 1; i < sizeof a / sizeof r; i++) if (a[i] < r) r = a[i]; return r; } \
  SIM_NEON T vmaxv##q##_##V(W a) { T r = a[0]; for (unsigned i = 1; i < sizeof a / sizeof r; i++) if (a[i] > r) r = a[i]; return r; } \
  SIM_NEON T vaddv##q##_##V(W a) { T r = a[0]; for (unsigned i = 1; i < sizeof a / sizeof r; i++) r += a[i]; return r; }
// A negative count shifts to the right. A count as large as the number leaves nothing of it, or only its sign.
#define SIM_NEON_BITS(T, W, q, V, SW, SV) \
  SIM_NEON W vand##q##_##V(W a, W b) { return a & b; } \
  SIM_NEON W vorr##q##_##V(W a, W b) { return a | b; } \
  SIM_NEON W veor##q##_##V(W a, W b) { return a ^ b; } \
  SIM_NEON W vbic##q##_##V(W a, W b) { return a & ~b; } \
  SIM_NEON W vmvn##q##_##V(W a) { return ~a; } \
  SIM_NEON W vmul##q##_##V(W a, W b) { return a * b; } \
  SIM_NEON W vshl##q##_##V(W a, SW n) { \
    const int bits = (int)sizeof(T) * 8; W r; \
    for (unsigned i = 0; i < sizeof a / sizeof(T); i++) { \
      int k = (int8_t)n[i]; \
      r[i] = k >= bits ? (T)0 : k >= 0 ? (T)((uint64_t)a[i] << k) : k > -bits ? (T)(a[i] >> -k) : a[i] < (T)1 && a[i] != 0 ? (T)-1 : (T)0; \
    } \
    return r; \
  }
SIM_NEON_ALL(uint8_t, uint8x8_t, , u8, uint8x8_t) SIM_NEON_ALL(uint8_t, uint8x16_t, q, u8, uint8x16_t)
SIM_NEON_ALL(int8_t, int8x8_t, , s8, uint8x8_t) SIM_NEON_ALL(int8_t, int8x16_t, q, s8, uint8x16_t)
SIM_NEON_ALL(uint16_t, uint16x4_t, , u16, uint16x4_t) SIM_NEON_ALL(uint16_t, uint16x8_t, q, u16, uint16x8_t)
SIM_NEON_ALL(int16_t, int16x4_t, , s16, uint16x4_t) SIM_NEON_ALL(int16_t, int16x8_t, q, s16, uint16x8_t)
SIM_NEON_ALL(uint32_t, uint32x2_t, , u32, uint32x2_t) SIM_NEON_ALL(uint32_t, uint32x4_t, q, u32, uint32x4_t)
SIM_NEON_ALL(int32_t, int32x2_t, , s32, uint32x2_t) SIM_NEON_ALL(int32_t, int32x4_t, q, s32, uint32x4_t)
SIM_NEON_ALL(float32_t, float32x2_t, , f32, uint32x2_t) SIM_NEON_ALL(float32_t, float32x4_t, q, f32, uint32x4_t)
SIM_NEON_BITS(uint8_t, uint8x8_t, , u8, int8x8_t, s8) SIM_NEON_BITS(uint8_t, uint8x16_t, q, u8, int8x16_t, s8)
SIM_NEON_BITS(int8_t, int8x8_t, , s8, int8x8_t, s8) SIM_NEON_BITS(int8_t, int8x16_t, q, s8, int8x16_t, s8)
SIM_NEON_BITS(uint16_t, uint16x4_t, , u16, int16x4_t, s16) SIM_NEON_BITS(uint16_t, uint16x8_t, q, u16, int16x8_t, s16)
SIM_NEON_BITS(int16_t, int16x4_t, , s16, int16x4_t, s16) SIM_NEON_BITS(int16_t, int16x8_t, q, s16, int16x8_t, s16)
SIM_NEON_BITS(uint32_t, uint32x2_t, , u32, int32x2_t, s32) SIM_NEON_BITS(uint32_t, uint32x4_t, q, u32, int32x4_t, s32)
SIM_NEON_BITS(int32_t, int32x2_t, , s32, int32x2_t, s32) SIM_NEON_BITS(int32_t, int32x4_t, q, s32, int32x4_t, s32)
SIM_NEON float32x2_t vmul_f32(float32x2_t a, float32x2_t b) { return a * b; }
SIM_NEON float32x4_t vmulq_f32(float32x4_t a, float32x4_t b) { return a * b; }
SIM_NEON float32x4_t vmlaq_f32(float32x4_t a, float32x4_t b, float32x4_t c) { return a + b * c; }
#undef SIM_NEON_TYPE
#undef SIM_NEON_ALL
#undef SIM_NEON_BITS
#endif
