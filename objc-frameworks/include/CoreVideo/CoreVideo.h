#pragma once
// Pixel buffers in plain memory, pools of them, and Metal textures on them. OpenGL texture caches can't be made. Clean room, from public documentation.
#import <CoreFoundation/CoreFoundation.h>
#import <CoreGraphics/CoreGraphics.h>
#import <IOSurface/IOSurface.h>
#ifndef __swift__
#define COREVIDEO_SUPPORTS_COLORSPACE 1
#define COREVIDEO_SUPPORTS_DIRECT3D 0
#define COREVIDEO_SUPPORTS_DISPLAYLINK 0
#define COREVIDEO_SUPPORTS_GLES_TEX_IMAGE_IOSURFACE 0
#define COREVIDEO_SUPPORTS_IOSURFACE 1
#define COREVIDEO_SUPPORTS_IOSURFACE_PREFETCH 0
#define COREVIDEO_SUPPORTS_METAL 1
#define COREVIDEO_SUPPORTS_OPENGL 0
#define COREVIDEO_SUPPORTS_OPENGLES 0
#define COREVIDEO_SUPPORTS_PERMANENT_ALLOCATOR 0
#define COREVIDEO_SUPPORTS_PREFETCH 0
#endif
typedef struct SIM_CF(id) __CVBuffer *CVBufferRef;
typedef CVBufferRef CVImageBufferRef, CVPixelBufferRef, CVOpenGLESTextureRef;
typedef struct SIM_CF(id) __CVPixelBufferPool *CVPixelBufferPoolRef;
typedef struct SIM_CF(id) __CVOpenGLESTextureCache *CVOpenGLESTextureCacheRef;
typedef int32_t CVReturn;
// Apple's brings OpenGL's types along, and headers rely on it.
typedef unsigned int GLuint, GLenum;
typedef int GLint, GLsizei;
typedef uint64_t CVOptionFlags;
typedef CF_OPTIONS(CVOptionFlags, CVPixelBufferLockFlags) { kCVPixelBufferLock_ReadOnly = 1 };
typedef CF_ENUM(uint32_t, CVAttachmentMode) { kCVAttachmentMode_ShouldNotPropagate = 0, kCVAttachmentMode_ShouldPropagate = 1 };
enum : CVReturn { kCVReturnSuccess = 0, kCVReturnError = -6660, kCVReturnInvalidArgument = -6661, kCVReturnAllocationFailed = -6662, kCVReturnUnsupported = -6663, kCVReturnInvalidPixelFormat = -6680, kCVReturnWouldExceedAllocationThreshold = -6689 };
enum : OSType { kCVPixelFormatType_32ARGB = 32, kCVPixelFormatType_32BGRA = 'BGRA', kCVPixelFormatType_32RGBA = 'RGBA', kCVPixelFormatType_OneComponent8 = 'L008',
       kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange = '420v', kCVPixelFormatType_420YpCbCr8BiPlanarFullRange = '420f', kCVPixelFormatType_64RGBAHalf = 'RGhA',
       // Names only: buffers of these can't be made.
       kCVPixelFormatType_420YpCbCr10BiPlanarVideoRange = 'x420', kCVPixelFormatType_420YpCbCr10BiPlanarFullRange = 'xf20', kCVPixelFormatType_420YpCbCr8VideoRange_8A_TriPlanar = 'v0a8' };
#pragma clang assume_nonnull begin
CF_EXPORT const CFStringRef kCVPixelBufferPixelFormatTypeKey, kCVPixelBufferWidthKey, kCVPixelBufferHeightKey, kCVPixelBufferBytesPerRowAlignmentKey, kCVPixelBufferIOSurfacePropertiesKey,
    kCVPixelBufferCGImageCompatibilityKey, kCVPixelBufferCGBitmapContextCompatibilityKey, kCVPixelBufferOpenGLESCompatibilityKey, kCVPixelBufferMetalCompatibilityKey, kCVPixelFormatOpenGLESCompatibility,
    kCVPixelBufferPoolMinimumBufferCountKey, kCVPixelBufferPoolAllocationThresholdKey, kCVImageBufferYCbCrMatrixKey, kCVImageBufferYCbCrMatrix_ITU_R_601_4, kCVImageBufferYCbCrMatrix_ITU_R_709_2, kCVImageBufferYCbCrMatrix_ITU_R_2020, kCVImageBufferCGColorSpaceKey,
    kCVImageBufferColorPrimariesKey, kCVImageBufferColorPrimaries_ITU_R_709_2, kCVImageBufferColorPrimaries_ITU_R_2020, kCVImageBufferColorPrimaries_P3_D65, kCVImageBufferTransferFunctionKey,
    kCVImageBufferTransferFunction_ITU_R_709_2, kCVImageBufferTransferFunction_ITU_R_2100_HLG, kCVBufferPropagatedAttachmentsKey, kCVMetalTextureUsage;
typedef struct { uint32_t version; int32_t videoTimeScale; int64_t videoTime; uint64_t hostTime; double rateScalar; int64_t videoRefreshPeriod; uint64_t flags, reserved; } CVTimeStamp;
typedef void (*CVPixelBufferReleaseBytesCallback)(void *_Nullable info, const void *_Nullable base);

#pragma clang arc_cf_code_audited begin
CF_EXPORT CVReturn CVPixelBufferCreate(CFAllocatorRef _Nullable a, size_t width, size_t height, OSType format, CFDictionaryRef _Nullable attributes, CF_RETURNS_RETAINED CVPixelBufferRef _Nullable *_Nonnull out);
CF_EXPORT CVReturn CVPixelBufferCreateWithBytes(CFAllocatorRef _Nullable a, size_t width, size_t height, OSType format, void *base, size_t bytesPerRow, CVPixelBufferReleaseBytesCallback _Nullable release, void *_Nullable info, CFDictionaryRef _Nullable attributes, CF_RETURNS_RETAINED CVPixelBufferRef _Nullable *_Nonnull out);
CF_EXPORT CVPixelBufferRef _Nullable CVPixelBufferRetain(CVPixelBufferRef _Nullable b);
CF_EXPORT void CVPixelBufferRelease(CVPixelBufferRef _Nullable b);
CF_EXPORT CVBufferRef _Nullable CVBufferRetain(CVBufferRef _Nullable b);
CF_EXPORT void CVBufferRelease(CVBufferRef _Nullable b);
CF_EXPORT CFTypeRef _Nullable CVBufferGetAttachment(CVBufferRef b, CFStringRef key, CVAttachmentMode *_Nullable mode);
CF_EXPORT CFTypeRef _Nullable CVBufferCopyAttachment(CVBufferRef b, CFStringRef key, CVAttachmentMode *_Nullable mode) CF_RETURNS_RETAINED;
CF_EXPORT CFDictionaryRef _Nullable CVBufferCopyAttachments(CVBufferRef b, CVAttachmentMode mode) CF_RETURNS_RETAINED;
CF_EXPORT void CVBufferSetAttachment(CVBufferRef b, CFStringRef key, CFTypeRef value, CVAttachmentMode mode);
CF_EXPORT void CVBufferRemoveAttachment(CVBufferRef b, CFStringRef key);
CF_EXPORT void CVBufferRemoveAllAttachments(CVBufferRef b);
CF_EXPORT void CVBufferPropagateAttachments(CVBufferRef from, CVBufferRef to);
CF_EXPORT CGSize CVImageBufferGetEncodedSize(CVImageBufferRef b);
CF_EXPORT CFTypeID CVPixelBufferGetTypeID(void);
CF_EXPORT Boolean CVPixelBufferIsPlanar(CVPixelBufferRef b);
CF_EXPORT CVReturn CVPixelBufferLockBaseAddress(CVPixelBufferRef b, CVPixelBufferLockFlags flags);
CF_EXPORT CVReturn CVPixelBufferUnlockBaseAddress(CVPixelBufferRef b, CVPixelBufferLockFlags flags);
CF_EXPORT size_t CVPixelBufferGetWidth(CVPixelBufferRef b);
CF_EXPORT size_t CVPixelBufferGetHeight(CVPixelBufferRef b);
CF_EXPORT OSType CVPixelBufferGetPixelFormatType(CVPixelBufferRef b);
CF_EXPORT size_t CVPixelBufferGetBytesPerRow(CVPixelBufferRef b);
CF_EXPORT size_t CVPixelBufferGetDataSize(CVPixelBufferRef b);
CF_EXPORT void *_Nullable CVPixelBufferGetBaseAddress(CVPixelBufferRef b);
CF_EXPORT size_t CVPixelBufferGetPlaneCount(CVPixelBufferRef b);
CF_EXPORT size_t CVPixelBufferGetWidthOfPlane(CVPixelBufferRef b, size_t plane);
CF_EXPORT size_t CVPixelBufferGetHeightOfPlane(CVPixelBufferRef b, size_t plane);
CF_EXPORT size_t CVPixelBufferGetBytesPerRowOfPlane(CVPixelBufferRef b, size_t plane);
CF_EXPORT void *_Nullable CVPixelBufferGetBaseAddressOfPlane(CVPixelBufferRef b, size_t plane);
CF_EXPORT CVReturn CVPixelBufferPoolCreate(CFAllocatorRef _Nullable a, CFDictionaryRef _Nullable poolAttributes, CFDictionaryRef _Nullable bufferAttributes, CF_RETURNS_RETAINED CVPixelBufferPoolRef _Nullable *_Nonnull out);
CF_EXPORT void CVPixelBufferPoolRelease(CVPixelBufferPoolRef _Nullable p);
CF_EXPORT CVPixelBufferPoolRef _Nullable CVPixelBufferPoolRetain(CVPixelBufferPoolRef _Nullable p);
CF_EXPORT CVReturn CVPixelBufferPoolCreatePixelBuffer(CFAllocatorRef _Nullable a, CVPixelBufferPoolRef p, CF_RETURNS_RETAINED CVPixelBufferRef _Nullable *_Nonnull out);
CF_EXPORT CVReturn CVPixelBufferPoolCreatePixelBufferWithAuxAttributes(CFAllocatorRef _Nullable a, CVPixelBufferPoolRef p, CFDictionaryRef _Nullable aux, CF_RETURNS_RETAINED CVPixelBufferRef _Nullable *_Nonnull out);

#pragma clang arc_cf_code_audited end
/// The memory of the buffer, when it was made with kCVPixelBufferIOSurfacePropertiesKey and has one plane.
CF_EXPORT IOSurfaceRef _Nullable CVPixelBufferGetIOSurface(CVPixelBufferRef _Nullable b);
CF_EXPORT CGColorSpaceRef _Nullable CVImageBufferCreateColorSpaceFromAttachments(CFDictionaryRef attachments);
#pragma clang assume_nonnull end

#ifdef __OBJC__
@class EAGLContext;
typedef EAGLContext *CVEAGLContext;
#else
typedef void *CVEAGLContext;
#endif
#pragma clang assume_nonnull begin
/// These two answer kCVReturnUnsupported.
CF_EXPORT CVReturn CVOpenGLESTextureCacheCreate(CFAllocatorRef _Nullable a, CFDictionaryRef _Nullable attributes, CVEAGLContext context, CFDictionaryRef _Nullable textureAttributes, CVOpenGLESTextureCacheRef _Nullable *_Nonnull out);
CF_EXPORT CVReturn CVOpenGLESTextureCacheCreateTextureFromImage(CFAllocatorRef _Nullable a, CVOpenGLESTextureCacheRef cache, CVImageBufferRef image, CFDictionaryRef _Nullable attributes, uint32_t target, int32_t internalFormat, int32_t width, int32_t height, uint32_t format, uint32_t type, size_t plane, CVOpenGLESTextureRef _Nullable *_Nonnull out);
CF_EXPORT void CVOpenGLESTextureCacheFlush(CVOpenGLESTextureCacheRef cache, CVOptionFlags options);
CF_EXPORT uint32_t CVOpenGLESTextureGetTarget(CVOpenGLESTextureRef t);
CF_EXPORT uint32_t CVOpenGLESTextureGetName(CVOpenGLESTextureRef t);
#pragma clang assume_nonnull end

#ifdef __OBJC__
#import <CoreVideo/CVMetalTexture.h>
#endif
