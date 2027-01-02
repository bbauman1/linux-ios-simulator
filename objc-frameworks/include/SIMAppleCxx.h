// C++ that is written for Apple's systems throughout, in files with and without Objective-C that share their types, such as the database Realm.
// Such code takes the branch for Apple everywhere and relies on details of Apple's C library. Compile it with `-include SIMAppleCxx.h`, before SIMFoundation.h.
// Code that links with libraries built for Linux can't have this: int64_t is another type here, and with it the names of C++ functions.
#pragma once
#ifdef __cplusplus
// What looks at the system itself comes before the macros below.
#include <atomic>
#include <chrono>
#include <cinttypes>
#include <cmath>
#include <cstdint>
#include <cstring>
#include <memory>
#include <string>
#include <vector>
#include <pthread.h>
#include <dispatch/dispatch.h>
#include <Block.h>
#include <netinet/in.h>
#include <sys/socket.h>
#include <sys/syscall.h>
#include <unistd.h>
#include <objc/runtime.h>
#define SIM_APPLE_CXX 1
#ifndef __APPLE__
#define __APPLE__ 1
#endif
#define __MACH__ 1
#include <CoreFoundation/CoreFoundation.h>

// On Apple's systems int64_t is `long long`, on Linux `long`. They look the same to the processor, but not to an overloaded function.
typedef long long SIMInt64;
typedef unsigned long long SIMUInt64;
namespace std { using ::SIMInt64; using ::SIMUInt64; }
#define int64_t SIMInt64
#define uint64_t SIMUInt64
#define int_fast64_t SIMInt64
#define uint_fast64_t SIMUInt64

// A thread is a pointer on Apple's systems.
struct SIMThread {
  pthread_t thread;
  operator pthread_t() const { return thread; }
  operator void *() const { return reinterpret_cast<void *>(thread); }
};
static inline SIMThread SIMThreadSelf() { return {pthread_self()}; }
#define pthread_self() SIMThreadSelf()
/// Names the current thread. Linux keeps 15 characters.
#ifndef SIM_NAMES_THREADS  // SIMFoundation.h has it too
#define SIM_NAMES_THREADS
static inline int pthread_setname_np(const char *name) { return pthread_setname_np(SIMThreadSelf().thread, std::string(name).substr(0, 15).c_str()); }
#endif
#ifndef __OBJC__  // SIMFoundation.h has these for Objective-C.
static const int noErr __attribute__((unused)) = 0;
#if __has_include(<SimDarwin/Darwin.h>)
#include <SimDarwin/Darwin.h>  // declares it, in a library that C++ isn't always linked with
#endif
static inline int SIMIsMainThread() { return syscall(SYS_gettid) == getpid(); }
#define pthread_main_np() SIMIsMainThread()
#define SO_NOSIGPIPE 0x1022
#endif
#define SO_LINGER_SEC SO_LINGER  // Linux counts in seconds anyway.
#define sa_len sa_data[13]  // Linux's addresses don't begin with their length. This byte has no use in an address for IPv4.
/// libobjc2 answers with an id. Queues aren't objects of Objective-C here, so all of them have the same class as the one asked for: none.
static inline Class SIMClassNamed(const char *name) { return (Class)(objc_getClass)(name); }
#define objc_getClass(name) SIMClassNamed(name)
#ifndef __OBJC__
static inline Class SIMClassOfQueue(const void *) { return nullptr; }
#define object_getClass(queue) SIMClassOfQueue(queue)
#endif
/// The function of POSIX, which answers with a number. glibc's own returns the text.
extern "C" int __xpg_strerror_r(int error, char *text, size_t size) noexcept;
#define strerror_r(error, text, size) __xpg_strerror_r(error, text, size)
#endif
