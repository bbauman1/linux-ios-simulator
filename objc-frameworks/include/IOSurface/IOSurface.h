// Clean-room IOSurface: plain memory with a size and a pixel format. It isn't shared with other processes.
#pragma once
#import <CoreFoundation/CoreFoundation.h>
#import <CoreGraphics/CoreGraphics.h>
NS_ASSUME_NONNULL_BEGIN
#pragma clang arc_cf_code_audited begin
typedef struct SIM_BRIDGED __IOSurface *IOSurfaceRef;
typedef CF_OPTIONS(uint32_t, IOSurfaceLockOptions) { kIOSurfaceLockReadOnly = 1, kIOSurfaceLockAvoidSync = 2 };
CG_EXTERN const CFStringRef kIOSurfaceWidth, kIOSurfaceHeight, kIOSurfaceBytesPerElement, kIOSurfaceBytesPerRow, kIOSurfacePixelFormat,
    kIOSurfaceAllocSize, kIOSurfaceColorSpace;
CG_EXTERN IOSurfaceRef _Nullable IOSurfaceCreate(CFDictionaryRef properties) CF_RETURNS_RETAINED;
CG_EXTERN size_t IOSurfaceGetWidth(IOSurfaceRef s);
CG_EXTERN size_t IOSurfaceGetHeight(IOSurfaceRef s);
CG_EXTERN size_t IOSurfaceGetBytesPerRow(IOSurfaceRef s);
CG_EXTERN size_t IOSurfaceGetBytesPerElement(IOSurfaceRef s);
CG_EXTERN uint32_t IOSurfaceGetPixelFormat(IOSurfaceRef s);
CG_EXTERN void *IOSurfaceGetBaseAddress(IOSurfaceRef s);
CG_EXTERN int32_t IOSurfaceLock(IOSurfaceRef s, IOSurfaceLockOptions options, uint32_t *_Nullable seed);
CG_EXTERN int32_t IOSurfaceUnlock(IOSurfaceRef s, IOSurfaceLockOptions options, uint32_t *_Nullable seed);
CG_EXTERN void IOSurfaceSetValue(IOSurfaceRef s, CFStringRef key, CFTypeRef value);
CG_EXTERN CFTypeRef _Nullable IOSurfaceCopyValue(IOSurfaceRef s, CFStringRef key) CF_RETURNS_RETAINED;
CG_EXTERN void IOSurfaceRemoveValue(IOSurfaceRef s, CFStringRef key);
CG_EXTERN CFTypeID IOSurfaceGetTypeID(void);
#pragma clang arc_cf_code_audited end
NS_ASSUME_NONNULL_END
