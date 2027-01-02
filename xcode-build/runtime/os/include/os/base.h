#pragma once
// Names for what compilers can be told about a function or a variable. Apple's Foundation shows them too. Clean room, from their use in open source code.
#if __has_include(<os/generic_unix_base.h>)
#include <os/generic_unix_base.h>
#endif
#ifndef OS_CONCAT
#define __OS_CONCAT(x, y) x ## y
#define OS_CONCAT(x, y) __OS_CONCAT(x, y)
#endif
#ifndef OS_STRINGIFY
#define __OS_STRINGIFY(s) #s
#define OS_STRINGIFY(s) __OS_STRINGIFY(s)
#endif
#ifndef OS_WEAK
#define OS_WEAK __attribute__((__weak__))
#endif
#ifndef OS_USED
#define OS_USED __attribute__((__used__))
#endif
#ifndef OS_UNUSED
#define OS_UNUSED __attribute__((__unused__))
#endif
#ifndef OS_NOINLINE
#define OS_NOINLINE __attribute__((__noinline__))
#endif
#ifndef OS_INLINE
#define OS_INLINE static __inline__
#endif
#ifndef OS_ALWAYS_INLINE
#define OS_ALWAYS_INLINE __attribute__((__always_inline__))
#endif
#ifndef OS_CONST
#define OS_CONST __attribute__((__const__))
#endif
#ifndef OS_PURE
#define OS_PURE __attribute__((__pure__))
#endif
#ifndef OS_EXTERN
#ifdef __cplusplus
#define OS_EXTERN extern "C"
#else
#define OS_EXTERN extern
#endif
#endif
