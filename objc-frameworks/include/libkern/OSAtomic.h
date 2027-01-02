// The old atomic functions. Clean room, from public documentation.
#pragma once
#ifndef __deprecated_msg  // from Apple's sys/cdefs.h
#define __deprecated_msg(msg) __attribute__((__deprecated__(msg)))
#endif
#include <sched.h>
#include <stdbool.h>
#include <stdint.h>
#if __has_include(<SimDarwin/Darwin.h>)
// The custom Swift compiler's own copy, so that two modules never define these differently.
#include <SimDarwin/Darwin.h>
#else
static inline int32_t OSAtomicAdd32(int32_t n, volatile int32_t *v) { return __atomic_add_fetch(v, n, __ATOMIC_SEQ_CST); }
static inline int32_t OSAtomicIncrement32(volatile int32_t *v) { return OSAtomicAdd32(1, v); }
static inline int32_t OSAtomicDecrement32(volatile int32_t *v) { return OSAtomicAdd32(-1, v); }
#define OSAtomicAdd32Barrier OSAtomicAdd32
#define OSAtomicIncrement32Barrier OSAtomicIncrement32
#define OSAtomicDecrement32Barrier OSAtomicDecrement32
static inline int64_t OSAtomicAdd64(int64_t n, volatile int64_t *v) { return __atomic_add_fetch(v, n, __ATOMIC_SEQ_CST); }
static inline int64_t OSAtomicIncrement64(volatile int64_t *v) { return OSAtomicAdd64(1, v); }
static inline bool OSAtomicCompareAndSwap32(int32_t was, int32_t to, volatile int32_t *v) { return __atomic_compare_exchange_n(v, &was, to, false, __ATOMIC_SEQ_CST, __ATOMIC_SEQ_CST); }
#define OSAtomicCompareAndSwap32Barrier OSAtomicCompareAndSwap32
static inline void OSMemoryBarrier(void) { __atomic_thread_fence(__ATOMIC_SEQ_CST); }
#endif
static inline bool OSAtomicCompareAndSwapPtr(void *was, void *to, void *volatile *v) { return __atomic_compare_exchange_n(v, &was, to, false, __ATOMIC_SEQ_CST, __ATOMIC_SEQ_CST); }
#define OSAtomicCompareAndSwapPtrBarrier OSAtomicCompareAndSwapPtr
typedef int32_t OSSpinLock;
#define OS_SPINLOCK_INIT 0
static inline bool OSSpinLockTry(volatile OSSpinLock *l) { return OSAtomicCompareAndSwap32(0, 1, l); }
static inline void OSSpinLockLock(volatile OSSpinLock *l) { while (!OSSpinLockTry(l)) sched_yield(); }
static inline void OSSpinLockUnlock(volatile OSSpinLock *l) { __atomic_store_n(l, 0, __ATOMIC_RELEASE); }
