#import <Foundation/Foundation.h>
#ifndef __swift__
#import <CoreFoundation/CoreFoundation.h>
#import <CoreGraphics/CoreGraphics.h>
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
typedef int32_t CVReturn;
typedef uint64_t CVOptionFlags;
// Swift's classes, which Objective-C takes for Core Foundation's. All but the last three are one.
#ifdef __swift__
@class CVBuffer, CVPixelBufferPool, CVMetalTextureCache, CVMetalBufferCache;
typedef CVBuffer *CVBufferRef;
typedef CVPixelBufferPool *CVPixelBufferPoolRef;
typedef CVMetalTextureCache *CVMetalTextureCacheRef;
typedef CVMetalBufferCache *CVMetalBufferCacheRef;
#else
#define SIM_CV __attribute__((objc_bridge(id)))
typedef struct SIM_CV __CVBuffer *CVBufferRef;
typedef struct SIM_CV __CVPixelBufferPool *CVPixelBufferPoolRef;
typedef struct SIM_CV __CVMetalTextureCache *CVMetalTextureCacheRef;
typedef struct SIM_CV __CVMetalBufferCache *CVMetalBufferCacheRef;
typedef struct SIM_CV __CVOpenGLBufferPool *CVOpenGLBufferPoolRef;
typedef struct SIM_CV __CVOpenGLESTextureCache *CVOpenGLESTextureCacheRef;
#undef SIM_CV
typedef void (*CVPixelBufferReleaseBytesCallback)(void *_Nullable info, const void *_Nullable base);
typedef void (*CVPixelBufferReleasePlanarBytesCallback)(void *_Nullable info, const void *_Nullable data, size_t size, size_t planes, const void *_Nullable *_Nullable bases);
#endif
typedef CVBufferRef CVImageBufferRef, CVPixelBufferRef, CVMetalTextureRef, CVMetalBufferRef, CVOpenGLESTextureRef;
