#pragma once
// Metal textures that share the memory of a pixel buffer. Each keeps its buffer alive.
#import <CoreVideo/CoreVideo.h>
#import <Metal/Metal.h>
NS_ASSUME_NONNULL_BEGIN
typedef CVImageBufferRef CVMetalTextureRef;
typedef struct SIM_CF(id) __CVMetalTextureCache *CVMetalTextureCacheRef;
#pragma clang arc_cf_code_audited begin
CF_EXPORT CVReturn CVMetalTextureCacheCreate(CFAllocatorRef _Nullable a, CFDictionaryRef _Nullable cacheAttributes, id<MTLDevice> device, CFDictionaryRef _Nullable textureAttributes,
                                             CF_RETURNS_RETAINED CVMetalTextureCacheRef _Nullable *_Nonnull out);
/// A buffer without planes takes plane 0. The format must have the size of the buffer's pixels.
CF_EXPORT CVReturn CVMetalTextureCacheCreateTextureFromImage(CFAllocatorRef _Nullable a, CVMetalTextureCacheRef cache, CVImageBufferRef image, CFDictionaryRef _Nullable textureAttributes,
                                                             MTLPixelFormat format, size_t width, size_t height, size_t plane, CF_RETURNS_RETAINED CVMetalTextureRef _Nullable *_Nonnull out);
CF_EXPORT void CVMetalTextureCacheFlush(CVMetalTextureCacheRef cache, CVOptionFlags options);
CF_EXPORT id<MTLTexture> _Nullable CVMetalTextureGetTexture(CVMetalTextureRef image);
CF_EXPORT Boolean CVMetalTextureIsFlipped(CVMetalTextureRef image);
#pragma clang arc_cf_code_audited end
NS_ASSUME_NONNULL_END
