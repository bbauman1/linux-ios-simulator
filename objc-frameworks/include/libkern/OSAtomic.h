// The old atomic functions. Clean room, from public documentation.
#pragma once
#include <stdbool.h>
#include <stdint.h>
static inline int32_t OSAtomicAdd32(int32_t n, volatile int32_t *v) { return __atomic_add_fetch(v, n, __ATOMIC_SEQ_CST); }
static inline int32_t OSAtomicIncrement32(volatile int32_t *v) { return OSAtomicAdd32(1, v); }
static inline int32_t OSAtomicDecrement32(volatile int32_t *v) { return OSAtomicAdd32(-1, v); }
#define OSAtomicAdd32Barrier OSAtomicAdd32
#define OSAtomicIncrement32Barrier OSAtomicIncrement32
#define OSAtomicDecrement32Barrier OSAtomicDecrement32
static inline int64_t OSAtomicAdd64(int64_t n, volatile int64_t *v) { return __atomic_add_fetch(v, n, __ATOMIC_SEQ_CST); }
static inline int64_t OSAtomicIncrement64(volatile int64_t *v) { return OSAtomicAdd64(1, v); }
static inline bool OSAtomicCompareAndSwap32(int32_t was, int32_t to, volatile int32_t *v) { return __atomic_compare_exchange_n(v, &was, to, false, __ATOMIC_SEQ_CST, __ATOMIC_SEQ_CST); }
static inline bool OSAtomicCompareAndSwapPtr(void *was, void *to, void *volatile *v) { return __atomic_compare_exchange_n(v, &was, to, false, __ATOMIC_SEQ_CST, __ATOMIC_SEQ_CST); }
#define OSAtomicCompareAndSwap32Barrier OSAtomicCompareAndSwap32
#define OSAtomicCompareAndSwapPtrBarrier OSAtomicCompareAndSwapPtr
static inline void OSMemoryBarrier(void) { __atomic_thread_fence(__ATOMIC_SEQ_CST); }
