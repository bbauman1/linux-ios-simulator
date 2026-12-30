#pragma once
// Functions of Darwin's C library that Linux has under another name. Foundation's headers bring this along.
#include <errno.h>
#include <pthread.h>
#include <stdint.h>
#include <sys/syscall.h>
#include <unistd.h>
#ifndef __swift__  // the Darwin module has them for Swift
/// The number of a thread. Linux only tells it for the current one.
static inline int pthread_threadid_np(pthread_t thread, uint64_t *number) {
  if (!number) return EINVAL;
  if (thread && !pthread_equal(thread, pthread_self())) return ESRCH;
  *number = (uint64_t)syscall(SYS_gettid);
  return 0;
}
#endif
