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

#if !defined(__swift__)
#ifndef __USE_GNU
extern int pthread_getattr_np(pthread_t thread, pthread_attr_t *attributes);
#endif
/// Where a thread's stack begins, at its highest address, and how large it is
static inline int sim_stack(pthread_t thread, void **top, size_t *size) {
  pthread_attr_t a; void *low = 0; *top = 0; *size = 0;
  if (pthread_getattr_np(thread, &a)) return -1;
  pthread_attr_getstack(&a, &low, size); *top = (char *)low + *size;
  return pthread_attr_destroy(&a);
}
static inline void *pthread_get_stackaddr_np(pthread_t thread) { void *top; size_t size; sim_stack(thread, &top, &size); return top; }
static inline size_t pthread_get_stacksize_np(pthread_t thread) { void *top; size_t size; sim_stack(thread, &top, &size); return size; }
#endif
#if defined(__OBJC__) && !defined(__swift__) && !defined(__cplusplus)
// Apple's pthread_t is a pointer, so Objective-C code says whether it can be null. It has the size of Linux's number.
#include <signal.h>
typedef struct _opaque_pthread_t *SIMThread;
#define pthread_t SIMThread
#define pthread_self() ((SIMThread)pthread_self())
#define pthread_create(thread, ...) pthread_create((unsigned long *)(thread), __VA_ARGS__)
#define pthread_join(thread, result) pthread_join((unsigned long)(thread), result)
#define pthread_detach(thread) pthread_detach((unsigned long)(thread))
#define pthread_cancel(thread) pthread_cancel((unsigned long)(thread))
#define pthread_kill(thread, signal) pthread_kill((unsigned long)(thread), signal)
#define pthread_equal(a, b) pthread_equal((unsigned long)(a), (unsigned long)(b))
#define pthread_getschedparam(thread, policy, param) pthread_getschedparam((unsigned long)(thread), policy, param)
#define pthread_setschedparam(thread, policy, param) pthread_setschedparam((unsigned long)(thread), policy, param)
#define pthread_threadid_np(thread, number) pthread_threadid_np((unsigned long)(thread), number)
#define pthread_get_stackaddr_np(thread) pthread_get_stackaddr_np((unsigned long)(thread))
#define pthread_get_stacksize_np(thread) pthread_get_stacksize_np((unsigned long)(thread))
#define pthread_getname_np(thread, name, size) pthread_getname_np((unsigned long)(thread), name, size)
#endif
typedef int kern_return_t;  // Darwin's types.h, which Foundation brings along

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
