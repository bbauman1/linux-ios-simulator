#import <CoreVideo/CoreVideo.h>
#define K(name) const CFStringRef name = (__bridge CFStringRef) @ #name;
K(kCVPixelBufferPixelFormatTypeKey) K(kCVPixelBufferWidthKey) K(kCVPixelBufferHeightKey) K(kCVPixelBufferBytesPerRowAlignmentKey) K(kCVPixelBufferIOSurfacePropertiesKey) K(kCVPixelBufferCGImageCompatibilityKey)
K(kCVPixelBufferCGBitmapContextCompatibilityKey) K(kCVPixelBufferOpenGLESCompatibilityKey) K(kCVPixelBufferMetalCompatibilityKey) K(kCVPixelFormatOpenGLESCompatibility) K(kCVPixelBufferPoolMinimumBufferCountKey)
K(kCVPixelBufferPoolAllocationThresholdKey) K(kCVImageBufferYCbCrMatrixKey) K(kCVImageBufferYCbCrMatrix_ITU_R_601_4) K(kCVImageBufferYCbCrMatrix_ITU_R_709_2)

@interface SIMPixelBuffer : NSObject {
@public
  size_t width, height, rowBytes[2], size;
  int planes;
  OSType format;
  void *base[2], *info;
  CVPixelBufferReleaseBytesCallback release;
}
@end
@implementation SIMPixelBuffer
- (void)dealloc {
  if (release) release(info, base[0]);
  else free(base[0]);
}
@end
@interface SIMPixelBufferPool : NSObject {
@public
  NSDictionary *attributes;
  // The buffers that were given out, to honour the most that may be alive at once.
  NSHashTable *live;
}
@end
@implementation SIMPixelBufferPool
@end
static SIMPixelBuffer *buffer(CVPixelBufferRef b) { return (__bridge SIMPixelBuffer *)b; }

// For bytes that belong to a caller who doesn't ask to be told.
static void keep(void *info, const void *base) {}
CVReturn CVPixelBufferCreateWithBytes(CFAllocatorRef a, size_t w, size_t h, OSType format, void *base, size_t row, CVPixelBufferReleaseBytesCallback release, void *info, CFDictionaryRef attributes, CVPixelBufferRef *out) {
  if (!out || !w || !h || !base) return kCVReturnInvalidArgument;
  SIMPixelBuffer *b = [SIMPixelBuffer new];
  b->width = w, b->height = h, b->format = format, b->base[0] = base, b->rowBytes[0] = row, b->size = row * h, b->info = info;
  b->release = release ?: keep;
  *out = (__bridge_retained CVPixelBufferRef)b;
  return kCVReturnSuccess;
}
CVReturn CVPixelBufferCreate(CFAllocatorRef a, size_t w, size_t h, OSType format, CFDictionaryRef attributes, CVPixelBufferRef *out) {
  if (!out || !w || !h) return kCVReturnInvalidArgument;
  BOOL yuv = format == kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange || format == kCVPixelFormatType_420YpCbCr8BiPlanarFullRange;
  size_t bytes = yuv || format == kCVPixelFormatType_OneComponent8 ? 1 : format == kCVPixelFormatType_32ARGB || format == kCVPixelFormatType_32BGRA || format == kCVPixelFormatType_32RGBA ? 4 : 0;
  if (!bytes) return kCVReturnInvalidPixelFormat;
  SIMPixelBuffer *b = [SIMPixelBuffer new];
  b->width = w, b->height = h, b->format = format;
  b->rowBytes[0] = (w * bytes + 63) / 64 * 64;
  size_t first = b->rowBytes[0] * h;
  b->size = first;
  if (yuv) b->planes = 2, b->rowBytes[1] = ((w + 1) / 2 * 2 + 63) / 64 * 64, b->size += b->rowBytes[1] * ((h + 1) / 2);
  if (!(b->base[0] = calloc(1, b->size))) return kCVReturnAllocationFailed;
  if (yuv) b->base[1] = (char *)b->base[0] + first;
  *out = (__bridge_retained CVPixelBufferRef)b;
  return kCVReturnSuccess;
}
CVBufferRef CVBufferRetain(CVBufferRef b) { return b ? (CVBufferRef)CFRetain(b) : NULL; }
void CVBufferRelease(CVBufferRef b) { if (b) CFRelease(b); }
CVPixelBufferRef CVPixelBufferRetain(CVPixelBufferRef b) { return CVBufferRetain(b); }
void CVPixelBufferRelease(CVPixelBufferRef b) { CVBufferRelease(b); }
CFTypeRef CVBufferGetAttachment(CVBufferRef b, CFStringRef key, void *mode) { return NULL; }
CVReturn CVPixelBufferLockBaseAddress(CVPixelBufferRef b, CVPixelBufferLockFlags f) { return b ? kCVReturnSuccess : kCVReturnInvalidArgument; }
CVReturn CVPixelBufferUnlockBaseAddress(CVPixelBufferRef b, CVPixelBufferLockFlags f) { return b ? kCVReturnSuccess : kCVReturnInvalidArgument; }
size_t CVPixelBufferGetWidth(CVPixelBufferRef b) { return b ? buffer(b)->width : 0; }
size_t CVPixelBufferGetHeight(CVPixelBufferRef b) { return b ? buffer(b)->height : 0; }
OSType CVPixelBufferGetPixelFormatType(CVPixelBufferRef b) { return b ? buffer(b)->format : 0; }
size_t CVPixelBufferGetBytesPerRow(CVPixelBufferRef b) { return b ? buffer(b)->rowBytes[0] : 0; }
size_t CVPixelBufferGetDataSize(CVPixelBufferRef b) { return b ? buffer(b)->size : 0; }
void *CVPixelBufferGetBaseAddress(CVPixelBufferRef b) { return b ? buffer(b)->base[0] : NULL; }
size_t CVPixelBufferGetPlaneCount(CVPixelBufferRef b) { return b ? buffer(b)->planes : 0; }
static BOOL has(CVPixelBufferRef b, size_t plane) { return b && plane < (size_t)buffer(b)->planes; }
size_t CVPixelBufferGetWidthOfPlane(CVPixelBufferRef b, size_t p) { return has(b, p) ? p ? (buffer(b)->width + 1) / 2 : buffer(b)->width : 0; }
size_t CVPixelBufferGetHeightOfPlane(CVPixelBufferRef b, size_t p) { return has(b, p) ? p ? (buffer(b)->height + 1) / 2 : buffer(b)->height : 0; }
size_t CVPixelBufferGetBytesPerRowOfPlane(CVPixelBufferRef b, size_t p) { return has(b, p) ? buffer(b)->rowBytes[p] : 0; }
void *CVPixelBufferGetBaseAddressOfPlane(CVPixelBufferRef b, size_t p) { return has(b, p) ? buffer(b)->base[p] : NULL; }

CVReturn CVPixelBufferPoolCreate(CFAllocatorRef a, CFDictionaryRef pool, CFDictionaryRef attributes, CVPixelBufferPoolRef *out) {
  if (!out) return kCVReturnInvalidArgument;
  SIMPixelBufferPool *p = [SIMPixelBufferPool new];
  p->attributes = [(__bridge NSDictionary *)attributes copy];
  p->live = [NSHashTable weakObjectsHashTable];
  *out = (__bridge_retained CVPixelBufferPoolRef)p;
  return kCVReturnSuccess;
}
CVPixelBufferPoolRef CVPixelBufferPoolRetain(CVPixelBufferPoolRef p) { return p ? (CVPixelBufferPoolRef)CFRetain(p) : NULL; }
void CVPixelBufferPoolRelease(CVPixelBufferPoolRef p) { if (p) CFRelease(p); }
CVReturn CVPixelBufferPoolCreatePixelBufferWithAuxAttributes(CFAllocatorRef a, CVPixelBufferPoolRef pool, CFDictionaryRef aux, CVPixelBufferRef *out) {
  if (!pool || !out) return kCVReturnInvalidArgument;
  SIMPixelBufferPool *p = (__bridge SIMPixelBufferPool *)pool;
  @synchronized(p) {
    NSNumber *most = ((__bridge NSDictionary *)aux)[(__bridge NSString *)kCVPixelBufferPoolAllocationThresholdKey];
    if (most && p->live.allObjects.count >= most.unsignedIntegerValue) return kCVReturnWouldExceedAllocationThreshold;
    NSDictionary *d = p->attributes;
    id format = d[(__bridge NSString *)kCVPixelBufferPixelFormatTypeKey];
    if ([format isKindOfClass:NSArray.class]) format = [format firstObject];
    CVReturn r = CVPixelBufferCreate(a, [d[(__bridge NSString *)kCVPixelBufferWidthKey] unsignedIntegerValue], [d[(__bridge NSString *)kCVPixelBufferHeightKey] unsignedIntegerValue], [format unsignedIntValue], (__bridge CFDictionaryRef)d, out);
    if (!r) [p->live addObject:(__bridge id)*out];
    return r;
  }
}
CVReturn CVPixelBufferPoolCreatePixelBuffer(CFAllocatorRef a, CVPixelBufferPoolRef p, CVPixelBufferRef *out) { return CVPixelBufferPoolCreatePixelBufferWithAuxAttributes(a, p, NULL, out); }

CVReturn CVOpenGLESTextureCacheCreate(CFAllocatorRef a, CFDictionaryRef at, CVEAGLContext c, CFDictionaryRef t, CVOpenGLESTextureCacheRef *out) { if (out) *out = NULL; return kCVReturnUnsupported; }
CVReturn CVOpenGLESTextureCacheCreateTextureFromImage(CFAllocatorRef a, CVOpenGLESTextureCacheRef c, CVImageBufferRef i, CFDictionaryRef at, uint32_t target, int32_t internal, int32_t w, int32_t h, uint32_t format, uint32_t type, size_t plane, CVOpenGLESTextureRef *out) { if (out) *out = NULL; return kCVReturnUnsupported; }
void CVOpenGLESTextureCacheFlush(CVOpenGLESTextureCacheRef c, CVOptionFlags o) {}
uint32_t CVOpenGLESTextureGetTarget(CVOpenGLESTextureRef t) { return 0x0DE1; }  // GL_TEXTURE_2D
uint32_t CVOpenGLESTextureGetName(CVOpenGLESTextureRef t) { return 0; }
