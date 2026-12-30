#pragma once
#import <Foundation/Foundation.h>
#import <CoreGraphics/CoreGraphics.h>
#import <QuartzCore/QuartzCore.h>

#ifdef __cplusplus
#define UIKIT_EXTERN extern "C" __attribute__((visibility("default")))
#else
#define UIKIT_EXTERN extern __attribute__((visibility("default")))
#endif
#ifdef __cplusplus
#define UIKIT_EXTERN_C_BEGIN extern "C" {
#define UIKIT_EXTERN_C_END }
#else
#define UIKIT_EXTERN_C_BEGIN
#define UIKIT_EXTERN_C_END
#endif
#define UIKIT_FINAL __attribute__((objc_subclassing_restricted))
