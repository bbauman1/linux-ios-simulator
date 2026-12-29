#pragma once
// Types only: there are no video buffers yet.
#import <CoreFoundation/CoreFoundation.h>
typedef struct __CVBuffer *CVBufferRef;
typedef CVBufferRef CVImageBufferRef, CVPixelBufferRef, CVOpenGLESTextureRef;
typedef struct __CVPixelBufferPool *CVPixelBufferPoolRef;
typedef struct __CVOpenGLESTextureCache *CVOpenGLESTextureCacheRef;
typedef int32_t CVReturn;
typedef uint64_t CVOptionFlags;
enum { kCVReturnSuccess = 0, kCVReturnError = -6660 };
