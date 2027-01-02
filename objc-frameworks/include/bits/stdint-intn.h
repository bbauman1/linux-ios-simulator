// Apple's 64-bit types are long long, and some libraries have one function for uint64_t and another for unsigned long.
// Not for Swift, and in Objective-C++ only for apps without plain C++ (Planner.swift), because types are part of its functions' names.
#if defined(__OBJC__) && (!defined(__cplusplus) || defined(SIM_APPLE_INT64)) && !defined(__swift__) && defined(__LP64__)
#ifndef _BITS_STDINT_INTN_H
#define _BITS_STDINT_INTN_H 1
#include <bits/types.h>
typedef signed char int8_t; typedef short int16_t; typedef int int32_t; typedef long long int64_t;
#endif
#else
#include_next <bits/stdint-intn.h>
#endif
