// The lock word is 0 when free, otherwise the owner's thread id, with the top bit set while others may be waiting.
#define _GNU_SOURCE
#include "os/lock.h"
#include <errno.h>
#include <linux/futex.h>
#include <stdio.h>
#include <stdlib.h>
#include <sys/syscall.h>
#include <unistd.h>

#define WAITERS 0x80000000u

static uint32_t current(void) {
    static _Thread_local uint32_t thread;
    if (!thread) thread = (uint32_t)syscall(SYS_gettid);
    return thread;
}

static void fail(const char *reason) {
    fprintf(stderr, "os_unfair_lock: %s\n", reason);
    abort();
}

bool os_unfair_lock_trylock(os_unfair_lock_t lock) {
    uint32_t expected = 0;
    return __atomic_compare_exchange_n(&lock->_os_unfair_lock_opaque, &expected, current(), false, __ATOMIC_ACQUIRE, __ATOMIC_RELAXED);
}

void os_unfair_lock_lock(os_unfair_lock_t lock) {
    if (os_unfair_lock_trylock(lock)) return;
    uint32_t *word = &lock->_os_unfair_lock_opaque;
    uint32_t value = __atomic_load_n(word, __ATOMIC_RELAXED);
    if ((value & ~WAITERS) == current()) fail("locked twice by the same thread");
    for (;;) {
        if (value == 0) {
            // Another thread may still be waiting, so the bit is kept.
            if (__atomic_compare_exchange_n(word, &value, current() | WAITERS, false, __ATOMIC_ACQUIRE, __ATOMIC_RELAXED)) return;
            continue;
        }
        if (!(value & WAITERS)) {
            if (!__atomic_compare_exchange_n(word, &value, value | WAITERS, false, __ATOMIC_RELAXED, __ATOMIC_RELAXED)) continue;
            value |= WAITERS;
        }
        syscall(SYS_futex, word, FUTEX_WAIT_PRIVATE, value, NULL, NULL, 0);
        value = __atomic_load_n(word, __ATOMIC_RELAXED);
    }
}

void os_unfair_lock_unlock(os_unfair_lock_t lock) {
    os_unfair_lock_assert_owner(lock);
    uint32_t old = __atomic_exchange_n(&lock->_os_unfair_lock_opaque, 0, __ATOMIC_RELEASE);
    if (old & WAITERS) syscall(SYS_futex, &lock->_os_unfair_lock_opaque, FUTEX_WAKE_PRIVATE, 1, NULL, NULL, 0);
}

void os_unfair_lock_assert_owner(const os_unfair_lock *lock) {
    if ((__atomic_load_n(&lock->_os_unfair_lock_opaque, __ATOMIC_RELAXED) & ~WAITERS) != current())
        fail("not locked by this thread");
}

void os_unfair_lock_assert_not_owner(const os_unfair_lock *lock) {
    if ((__atomic_load_n(&lock->_os_unfair_lock_opaque, __ATOMIC_RELAXED) & ~WAITERS) == current())
        fail("locked by this thread");
}
