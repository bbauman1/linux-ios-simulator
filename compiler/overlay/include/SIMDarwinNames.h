#pragma once
// Functions of Darwin's C library that Linux has under another name. Foundation's headers bring this along.
#include <errno.h>
#include <pthread.h>
#include <stdint.h>
#include <sys/syscall.h>
#include <unistd.h>
#if !defined(__swift__) && !defined(SIM_THREADID)  // the Darwin module has it for Swift
#define SIM_THREADID
/// The number of a thread. Linux only tells it for the current one.
static inline int pthread_threadid_np(pthread_t thread, uint64_t *number) {
  if (!number) return EINVAL;
  if (thread && !pthread_equal(thread, pthread_self())) return ESRCH;
  *number = (uint64_t)syscall(SYS_gettid);
  return 0;
}
#endif

// Apple's Foundation brings the kernel's results along.
typedef int kern_return_t;

// From Apple's AvailabilityMacros.h
#ifndef DEPRECATED_ATTRIBUTE
#define DEPRECATED_ATTRIBUTE __attribute__((__deprecated__))
#endif
#ifndef DEPRECATED_MSG_ATTRIBUTE
#define DEPRECATED_MSG_ATTRIBUTE(msg) __attribute__((__deprecated__(msg)))
#endif
#ifndef UNAVAILABLE_ATTRIBUTE
#define UNAVAILABLE_ATTRIBUTE __attribute__((unavailable))
#endif
