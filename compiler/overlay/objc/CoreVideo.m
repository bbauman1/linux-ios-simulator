// What Objective-C's Core Video has beside Swift's. The declarations are in CoreVideo.more.h, and the rest comes from refs.py.
#import <Foundation/Foundation.h>
extern void *objc_retain(void *); extern void objc_release(void *);
#define PAIR(type) void *type##Retain(void *x) { return objc_retain(x); } void type##Release(void *x) { objc_release(x); }
PAIR(CVBuffer) PAIR(CVPixelBuffer) PAIR(CVPixelBufferPool)
int32_t CVOpenGLESTextureCacheCreate(void *a, void *at, void *c, void *t, void **out) { if (out) *out = NULL; return -6663; }
int32_t CVOpenGLESTextureCacheCreateTextureFromImage(void *a, void *c, void *i, void *at, uint32_t target, int32_t internal, int32_t w, int32_t h, uint32_t format, uint32_t type, size_t plane, void **out) { if (out) *out = NULL; return -6663; }
void CVOpenGLESTextureCacheFlush(void *c, uint64_t o) {}
uint32_t CVOpenGLESTextureGetTarget(void *t) { return 0x0DE1; }  // GL_TEXTURE_2D
uint32_t CVOpenGLESTextureGetName(void *t) { return 0; }
