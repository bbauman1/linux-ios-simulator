// For toolchains without Objective-C. Xcode gives each new framework a header that imports Foundation or UIKit only to
// declare the framework's version. Swift reads that header when the framework is compiled or imported.
#pragma once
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
