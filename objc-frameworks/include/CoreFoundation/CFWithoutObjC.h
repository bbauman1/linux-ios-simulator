// What CoreFoundation.h takes from Foundation, for plain C and C++. The same names mean the same in both.
#pragma once
#include <stdint.h>
#include <stddef.h>
#include <stdlib.h>
#include <string.h>
#include <CoreGraphics/SIMAppleMacros.h>
#ifdef __cplusplus
#define FOUNDATION_EXPORT extern "C"
#else
#define FOUNDATION_EXPORT extern
#endif
// Plain C and C++ see the numbers behind an enum's names, because not both know enums of a given size.
#ifndef NS_ENUM
#define NS_ENUM(type, name) type name; enum
#define NS_OPTIONS(type, name) type name; enum
#endif
