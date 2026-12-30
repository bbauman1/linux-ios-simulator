#pragma once
// Pixel buffers in plain memory, and pools of them. OpenGL texture caches can't be made. Clean room, from public documentation.
#import <CoreFoundation/CoreFoundation.h>
typedef struct SIM_CF(id) __CVBuffer *CVBufferRef;
typedef CVBufferRef CVImageBufferRef, CVPixelBufferRef, CVOpenGLESTextureRef;
typedef struct SIM_CF(id) __CVPixelBufferPool *CVPixelBufferPoolRef;
typedef struct SIM_CF(id) __CVOpenGLESTextureCache *CVOpenGLESTextureCacheRef;
typedef int32_t CVReturn;
typedef uint64_t CVOptionFlags;
typedef CVOptionFlags CVPixelBufferLockFlags;
enum { kCVPixelBufferLock_ReadOnly = 1 };
enum { kCVReturnSuccess = 0, kCVReturnError = -6660, kCVReturnInvalidArgument = -6661, kCVReturnAllocationFailed = -6662, kCVReturnUnsupported = -6663, kCVReturnInvalidPixelFormat = -6680, kCVReturnWouldExceedAllocationThreshold = -6689 };
enum { kCVPixelFormatType_32ARGB = 32, kCVPixelFormatType_32BGRA = 'BGRA', kCVPixelFormatType_32RGBA = 'RGBA', kCVPixelFormatType_OneComponent8 = 'L008',
       kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange = '420v', kCVPixelFormatType_420YpCbCr8BiPlanarFullRange = '420f' };
CF_EXPORT const CFStringRef kCVPixelBufferPixelFormatTypeKey, kCVPixelBufferWidthKey, kCVPixelBufferHeightKey, kCVPixelBufferBytesPerRowAlignmentKey, kCVPixelBufferIOSurfacePropertiesKey,
    kCVPixelBufferCGImageCompatibilityKey, kCVPixelBufferCGBitmapContextCompatibilityKey, kCVPixelBufferOpenGLESCompatibilityKey, kCVPixelBufferMetalCompatibilityKey, kCVPixelFormatOpenGLESCompatibility,
    kCVPixelBufferPoolMinimumBufferCountKey, kCVPixelBufferPoolAllocationThresholdKey, kCVImageBufferYCbCrMatrixKey, kCVImageBufferYCbCrMatrix_ITU_R_601_4, kCVImageBufferYCbCrMatrix_ITU_R_709_2;
typedef struct { uint32_t version; int32_t videoTimeScale; int64_t videoTime; uint64_t hostTime; double rateScalar; int64_t videoRefreshPeriod; uint64_t flags, reserved; } CVTimeStamp;
typedef void (*CVPixelBufferReleaseBytesCallback)(void *info, const void *base);

CF_EXPORT CVReturn CVPixelBufferCreate(CFAllocatorRef a, size_t width, size_t height, OSType format, CFDictionaryRef attributes, CVPixelBufferRef *out);
CF_EXPORT CVReturn CVPixelBufferCreateWithBytes(CFAllocatorRef a, size_t width, size_t height, OSType format, void *base, size_t bytesPerRow, CVPixelBufferReleaseBytesCallback release, void *info, CFDictionaryRef attributes, CVPixelBufferRef *out);
CF_EXPORT CVPixelBufferRef CVPixelBufferRetain(CVPixelBufferRef b);
CF_EXPORT void CVPixelBufferRelease(CVPixelBufferRef b);
CF_EXPORT CVBufferRef CVBufferRetain(CVBufferRef b);
CF_EXPORT void CVBufferRelease(CVBufferRef b);
CF_EXPORT CFTypeRef CVBufferGetAttachment(CVBufferRef b, CFStringRef key, void *mode);
CF_EXPORT CVReturn CVPixelBufferLockBaseAddress(CVPixelBufferRef b, CVPixelBufferLockFlags flags);
CF_EXPORT CVReturn CVPixelBufferUnlockBaseAddress(CVPixelBufferRef b, CVPixelBufferLockFlags flags);
CF_EXPORT size_t CVPixelBufferGetWidth(CVPixelBufferRef b);
CF_EXPORT size_t CVPixelBufferGetHeight(CVPixelBufferRef b);
CF_EXPORT OSType CVPixelBufferGetPixelFormatType(CVPixelBufferRef b);
CF_EXPORT size_t CVPixelBufferGetBytesPerRow(CVPixelBufferRef b);
CF_EXPORT size_t CVPixelBufferGetDataSize(CVPixelBufferRef b);
CF_EXPORT void *CVPixelBufferGetBaseAddress(CVPixelBufferRef b);
CF_EXPORT size_t CVPixelBufferGetPlaneCount(CVPixelBufferRef b);
CF_EXPORT size_t CVPixelBufferGetWidthOfPlane(CVPixelBufferRef b, size_t plane);
CF_EXPORT size_t CVPixelBufferGetHeightOfPlane(CVPixelBufferRef b, size_t plane);
CF_EXPORT size_t CVPixelBufferGetBytesPerRowOfPlane(CVPixelBufferRef b, size_t plane);
CF_EXPORT void *CVPixelBufferGetBaseAddressOfPlane(CVPixelBufferRef b, size_t plane);
CF_EXPORT CVReturn CVPixelBufferPoolCreate(CFAllocatorRef a, CFDictionaryRef poolAttributes, CFDictionaryRef bufferAttributes, CVPixelBufferPoolRef *out);
CF_EXPORT void CVPixelBufferPoolRelease(CVPixelBufferPoolRef p);
CF_EXPORT CVPixelBufferPoolRef CVPixelBufferPoolRetain(CVPixelBufferPoolRef p);
CF_EXPORT CVReturn CVPixelBufferPoolCreatePixelBuffer(CFAllocatorRef a, CVPixelBufferPoolRef p, CVPixelBufferRef *out);
CF_EXPORT CVReturn CVPixelBufferPoolCreatePixelBufferWithAuxAttributes(CFAllocatorRef a, CVPixelBufferPoolRef p, CFDictionaryRef aux, CVPixelBufferRef *out);

#ifdef __OBJC__
@class EAGLContext;
typedef EAGLContext *CVEAGLContext;
#else
typedef void *CVEAGLContext;
#endif
/// These two answer kCVReturnUnsupported.
CF_EXPORT CVReturn CVOpenGLESTextureCacheCreate(CFAllocatorRef a, CFDictionaryRef attributes, CVEAGLContext context, CFDictionaryRef textureAttributes, CVOpenGLESTextureCacheRef *out);
CF_EXPORT CVReturn CVOpenGLESTextureCacheCreateTextureFromImage(CFAllocatorRef a, CVOpenGLESTextureCacheRef cache, CVImageBufferRef image, CFDictionaryRef attributes, uint32_t target, int32_t internalFormat, int32_t width, int32_t height, uint32_t format, uint32_t type, size_t plane, CVOpenGLESTextureRef *out);
CF_EXPORT void CVOpenGLESTextureCacheFlush(CVOpenGLESTextureCacheRef cache, CVOptionFlags options);
CF_EXPORT uint32_t CVOpenGLESTextureGetTarget(CVOpenGLESTextureRef t);
CF_EXPORT uint32_t CVOpenGLESTextureGetName(CVOpenGLESTextureRef t);
