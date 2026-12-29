// Byte order. Clean room, from public documentation.
#pragma once
#include <stdint.h>
#include <string.h>
#define SIM_READ(bits) \
  static inline uint##bits##_t OSReadLittleInt##bits(const volatile void *base, uintptr_t offset) { uint##bits##_t v; memcpy(&v, (const char *)base + offset, sizeof v); return v; } \
  static inline uint##bits##_t OSReadBigInt##bits(const volatile void *base, uintptr_t offset) { return __builtin_bswap##bits(OSReadLittleInt##bits(base, offset)); }
SIM_READ(16) SIM_READ(32) SIM_READ(64)
#undef SIM_READ
#define OSSwapInt16(x) __builtin_bswap16((uint16_t)(x))
#define OSSwapInt32(x) __builtin_bswap32((uint32_t)(x))
#define OSSwapInt64(x) __builtin_bswap64((uint64_t)(x))
#define OSSwapHostToBigInt16 OSSwapInt16
#define OSSwapHostToBigInt32 OSSwapInt32
#define OSSwapHostToBigInt64 OSSwapInt64
#define OSSwapBigToHostInt16 OSSwapInt16
#define OSSwapBigToHostInt32 OSSwapInt32
#define OSSwapBigToHostInt64 OSSwapInt64
#define OSSwapHostToLittleInt16(x) ((uint16_t)(x))
#define OSSwapHostToLittleInt32(x) ((uint32_t)(x))
#define OSSwapHostToLittleInt64(x) ((uint64_t)(x))
#define OSSwapLittleToHostInt16 OSSwapHostToLittleInt16
#define OSSwapLittleToHostInt32 OSSwapHostToLittleInt32
#define OSSwapLittleToHostInt64 OSSwapHostToLittleInt64
