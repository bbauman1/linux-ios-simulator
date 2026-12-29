// What Apple's <Foundation/Foundation.h> brings with it and GNUstep's doesn't. Compile Objective-C apps with
// `-include SIMFoundation.h`. Plain C and C++ files get the target macros, which Apple's system headers define there too.
#pragma once
#ifdef __OBJC__
#include <dispatch/dispatch.h>  // before the target macros, which would send it to Apple's own headers
#endif
#include <TargetConditionals.h>
#include <Availability.h>
#include <sys/stat.h>  // has fields named __unused on some systems, so it goes first
#ifndef __unused
#define __unused __attribute__((__unused__))
#endif
#ifndef __deprecated_msg
#define __deprecated_msg(msg) __attribute__((__deprecated__(msg)))
#endif
#ifndef __deprecated
#define __deprecated __attribute__((__deprecated__))
#endif
#ifdef __OBJC__
#import <Foundation/Foundation.h>
#import <CoreFoundation/CoreFoundation.h>
#include <os/lock.h>
enum { kNilOptions = 0 };
@interface NSThread (SIMFoundation)
/// Kept for source compatibility: every thread runs at the same priority.
@property double threadPriority;
@end
#ifndef OS_UNFAIR_LOCK_AVAILABILITY
#define OS_UNFAIR_LOCK_AVAILABILITY
#endif
#include <pthread.h>
#include <sys/syscall.h>
#include <unistd.h>
/// Whether this is the main thread. Apple's <pthread.h> has it.
static inline int pthread_main_np(void) { return syscall(SYS_gettid) == getpid(); }
#endif
