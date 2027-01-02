// Apple's 64-bit types are long long, and some libraries have one function for uint64_t and another for unsigned long.
// Not for Swift, and in Objective-C++ only for apps without plain C++ (Planner.swift), because types are part of its functions' names.
#if defined(__OBJC__) && (!defined(__cplusplus) || defined(SIM_APPLE_INT64)) && !defined(__swift__) && defined(__LP64__)
#ifndef _BITS_STDINT_UINTN_H
#define _BITS_STDINT_UINTN_H 1
#include <bits/types.h>
typedef unsigned char uint8_t; typedef unsigned short uint16_t; typedef unsigned int uint32_t; typedef unsigned long long uint64_t;
#endif
#else
#include_next <bits/stdint-uintn.h>
#endif
