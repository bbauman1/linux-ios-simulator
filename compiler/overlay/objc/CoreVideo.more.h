#ifndef __swift__
typedef struct { uint32_t version; int32_t videoTimeScale; int64_t videoTime; uint64_t hostTime; double rateScalar; int64_t videoRefreshPeriod; CVSMPTETime smpteTime; uint64_t flags, reserved; } CVTimeStamp;
#pragma clang assume_nonnull begin
#pragma clang arc_cf_code_audited begin
CF_EXPORT CVBufferRef _Nullable CVBufferRetain(CVBufferRef _Nullable b);
CF_EXPORT void CVBufferRelease(CVBufferRef _Nullable b);
CF_EXPORT CVPixelBufferRef _Nullable CVPixelBufferRetain(CVPixelBufferRef _Nullable b);
CF_EXPORT void CVPixelBufferRelease(CVPixelBufferRef _Nullable b);
CF_EXPORT CVPixelBufferPoolRef _Nullable CVPixelBufferPoolRetain(CVPixelBufferPoolRef _Nullable p);
CF_EXPORT void CVPixelBufferPoolRelease(CVPixelBufferPoolRef _Nullable p);
// Textures of OpenGL ES can't share a buffer's memory here. The first two answer kCVReturnUnsupported.
@class EAGLContext;
typedef EAGLContext *CVEAGLContext;
CF_EXPORT CVReturn CVOpenGLESTextureCacheCreate(CFAllocatorRef _Nullable a, CFDictionaryRef _Nullable attributes, CVEAGLContext context, CFDictionaryRef _Nullable textureAttributes, CVOpenGLESTextureCacheRef _Nullable *_Nonnull out);
CF_EXPORT CVReturn CVOpenGLESTextureCacheCreateTextureFromImage(CFAllocatorRef _Nullable a, CVOpenGLESTextureCacheRef cache, CVImageBufferRef image, CFDictionaryRef _Nullable attributes, uint32_t target, int32_t internalFormat, int32_t width, int32_t height, uint32_t format, uint32_t type, size_t plane, CVOpenGLESTextureRef _Nullable *_Nonnull out);
CF_EXPORT void CVOpenGLESTextureCacheFlush(CVOpenGLESTextureCacheRef cache, CVOptionFlags options);
CF_EXPORT uint32_t CVOpenGLESTextureGetTarget(CVOpenGLESTextureRef t);
CF_EXPORT uint32_t CVOpenGLESTextureGetName(CVOpenGLESTextureRef t);
#pragma clang arc_cf_code_audited end
#pragma clang assume_nonnull end
#endif
