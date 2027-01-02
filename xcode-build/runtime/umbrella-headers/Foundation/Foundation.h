// For toolchains without Objective-C. Xcode gives each new framework a header that imports Foundation or UIKit only to
// declare the framework's version. Swift reads that header when the framework is compiled or imported.
// Headers that Metal shaders share with Swift code need a little more: the integer types, and enums with NS_ENUM.
#pragma once
#include <limits.h>
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>

#ifdef __cplusplus
#define FOUNDATION_EXTERN extern "C"
#else
#define FOUNDATION_EXTERN extern
#endif
#define FOUNDATION_EXPORT FOUNDATION_EXTERN
#define FOUNDATION_IMPORT FOUNDATION_EXTERN

typedef long NSInteger;
typedef unsigned long NSUInteger;
typedef double NSTimeInterval;
typedef bool BOOL;
#define YES true
#define NO false
#define NSIntegerMax LONG_MAX
#define NSUIntegerMax ULONG_MAX

// Swift sees these as enums of its own, without the prefix that the cases share.
#ifndef NS_ENUM
#pragma clang diagnostic ignored "-Welaborated-enum-base"  // clang allows this form in Objective-C only
#define NS_ENUM(_type, _name) enum __attribute__((enum_extensibility(open))) _name : _type _name; enum _name : _type
#define NS_CLOSED_ENUM(_type, _name) enum __attribute__((enum_extensibility(closed))) _name : _type _name; enum _name : _type
#ifdef __cplusplus
#define NS_OPTIONS(_type, _name) _type _name; enum : _type
#else
#define NS_OPTIONS(_type, _name) enum __attribute__((flag_enum, enum_extensibility(open))) _name : _type _name; enum _name : _type
#endif
#endif
#define NS_SWIFT_NAME(_name) __attribute__((swift_name(#_name)))
#define NS_REFINED_FOR_SWIFT __attribute__((swift_private))
#define NS_SWIFT_UNAVAILABLE(_text)
#define NS_INLINE static inline
#define NS_NOESCAPE __attribute__((noescape))
#define NS_ASSUME_NONNULL_BEGIN _Pragma("clang assume_nonnull begin")
#define NS_ASSUME_NONNULL_END _Pragma("clang assume_nonnull end")

// Apple's plain types from MacTypes.h, and the brackets around C functions. For C alone, since Swift has names of its own for them.
#define _SIM_FOR_C(_name) __attribute__((swift_name("_C" #_name)))
typedef uint8_t UInt8 _SIM_FOR_C(UInt8);
typedef int8_t SInt8 _SIM_FOR_C(SInt8);
typedef uint16_t UInt16 _SIM_FOR_C(UInt16);
typedef int16_t SInt16 _SIM_FOR_C(SInt16);
typedef uint32_t UInt32 _SIM_FOR_C(UInt32);
typedef int32_t SInt32 _SIM_FOR_C(SInt32);
typedef uint64_t UInt64 _SIM_FOR_C(UInt64);
typedef int64_t SInt64 _SIM_FOR_C(SInt64);
typedef float Float32 _SIM_FOR_C(Float32);
typedef double Float64 _SIM_FOR_C(Float64);
typedef unsigned char Boolean _SIM_FOR_C(Boolean);
typedef int32_t OSStatus _SIM_FOR_C(OSStatus);
typedef uint32_t OSType _SIM_FOR_C(OSType);
#ifdef __cplusplus
#define CF_EXTERN_C_BEGIN extern "C" {
#define CF_EXTERN_C_END }
#else
#define CF_EXTERN_C_BEGIN
#define CF_EXTERN_C_END
#endif

// Code that catches exceptions names this class. In Swift's view it is a pointer to nothing known.
#ifdef __OBJC__
#ifndef nil
#ifdef __cplusplus
#define nil __null
#else
#define nil ((void *)0)
#endif
#endif
@class NSException;
#else
typedef struct NSException NSException;
#endif
