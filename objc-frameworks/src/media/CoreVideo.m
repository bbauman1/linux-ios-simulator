#import <CoreVideo/CoreVideo.h>
#define K(name) const CFStringRef name = (__bridge CFStringRef) @ #name;
K(kCVPixelBufferPixelFormatTypeKey) K(kCVPixelBufferWidthKey) K(kCVPixelBufferHeightKey) K(kCVPixelBufferBytesPerRowAlignmentKey) K(kCVPixelBufferIOSurfacePropertiesKey) K(kCVPixelBufferCGImageCompatibilityKey)
K(kCVPixelBufferCGBitmapContextCompatibilityKey) K(kCVPixelBufferOpenGLESCompatibilityKey) K(kCVPixelBufferMetalCompatibilityKey) K(kCVPixelFormatOpenGLESCompatibility) K(kCVPixelBufferPoolMinimumBufferCountKey)
K(kCVPixelBufferPoolAllocationThresholdKey) K(kCVImageBufferYCbCrMatrixKey) K(kCVImageBufferYCbCrMatrix_ITU_R_601_4) K(kCVImageBufferYCbCrMatrix_ITU_R_709_2)
K(kCVImageBufferYCbCrMatrix_ITU_R_2020) K(kCVImageBufferCGColorSpaceKey) K(kCVImageBufferColorPrimariesKey) K(kCVImageBufferColorPrimaries_ITU_R_709_2) K(kCVImageBufferColorPrimaries_ITU_R_2020)
K(kCVImageBufferColorPrimaries_P3_D65) K(kCVImageBufferTransferFunctionKey) K(kCVImageBufferTransferFunction_ITU_R_709_2) K(kCVImageBufferTransferFunction_ITU_R_2100_HLG) K(kCVBufferPropagatedAttachmentsKey)
K(kCVMetalTextureUsage)

// What is attached to a buffer or texture, by mode.
@interface SIMCVBuffer : NSObject {
@public
  NSMutableDictionary *attached[2];
}
@end
@implementation SIMCVBuffer
@end
enum { TypePixelBuffer = 121 };

@interface SIMPixelBuffer : SIMCVBuffer {
@public
  IOSurfaceRef surface;  // owns the bytes, if there is one
  size_t width, height, rowBytes[2], size;
  int planes;
  OSType format;
  void *base[2], *info;
  CVPixelBufferReleaseBytesCallback release;
}
@end
@implementation SIMPixelBuffer
- (CFTypeID)sim_cfTypeID { return TypePixelBuffer; }
- (void)dealloc {
  if (surface) CFRelease(surface);
  else if (release) release(info, base[0]);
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
  size_t bytes = yuv || format == kCVPixelFormatType_OneComponent8 ? 1 : format == kCVPixelFormatType_32ARGB || format == kCVPixelFormatType_32BGRA || format == kCVPixelFormatType_32RGBA ? 4 : format == kCVPixelFormatType_64RGBAHalf ? 8 : 0;
  if (!bytes) return kCVReturnInvalidPixelFormat;
  SIMPixelBuffer *b = [SIMPixelBuffer new];
  b->width = w, b->height = h, b->format = format;
  b->rowBytes[0] = (w * bytes + 63) / 64 * 64;
  size_t first = b->rowBytes[0] * h;
  b->size = first;
  if (yuv) b->planes = 2, b->rowBytes[1] = ((w + 1) / 2 * 2 + 63) / 64 * 64, b->size += b->rowBytes[1] * ((h + 1) / 2);
  NSDictionary *d = (__bridge NSDictionary *)attributes;
  if (!yuv && d[(__bridge NSString *)kCVPixelBufferIOSurfacePropertiesKey]) {
    NSDictionary *p = @{(__bridge NSString *)kIOSurfaceWidth : @(w), (__bridge NSString *)kIOSurfaceHeight : @(h), (__bridge NSString *)kIOSurfaceBytesPerElement : @(bytes),
                        (__bridge NSString *)kIOSurfaceBytesPerRow : @(b->rowBytes[0]), (__bridge NSString *)kIOSurfacePixelFormat : @(format)};
    b->surface = IOSurfaceCreate((__bridge CFDictionaryRef)p);
    b->base[0] = b->surface ? IOSurfaceGetBaseAddress(b->surface) : NULL;
  } else b->base[0] = calloc(1, b->size);
  NSDictionary *given = d[(__bridge NSString *)kCVBufferPropagatedAttachmentsKey];
  if (given.count) b->attached[kCVAttachmentMode_ShouldPropagate] = [given mutableCopy];
  if (!b->base[0]) return kCVReturnAllocationFailed;
  if (yuv) b->base[1] = (char *)b->base[0] + first;
  *out = (__bridge_retained CVPixelBufferRef)b;
  return kCVReturnSuccess;
}
CVBufferRef CVBufferRetain(CVBufferRef b) { return b ? (CVBufferRef)CFRetain(b) : NULL; }
void CVBufferRelease(CVBufferRef b) { if (b) CFRelease(b); }
CVPixelBufferRef CVPixelBufferRetain(CVPixelBufferRef b) { return CVBufferRetain(b); }
void CVPixelBufferRelease(CVPixelBufferRef b) { CVBufferRelease(b); }

#pragma mark Attachments

static SIMCVBuffer *any(CVBufferRef b) { return (__bridge SIMCVBuffer *)b; }
CFTypeRef CVBufferGetAttachment(CVBufferRef b, CFStringRef key, CVAttachmentMode *mode) {
  if (!b) return NULL;
  @synchronized(any(b)) {
    for (int m = 0; m < 2; m++) {
      id v = any(b)->attached[m][(__bridge NSString *)key];
      if (!v) continue;
      if (mode) *mode = m;
      return (__bridge CFTypeRef)v;
    }
  }
  return NULL;
}
CFTypeRef CVBufferCopyAttachment(CVBufferRef b, CFStringRef key, CVAttachmentMode *mode) {
  if (!b) return NULL;
  @synchronized(any(b)) { CFTypeRef v = CVBufferGetAttachment(b, key, mode); return v ? CFRetain(v) : NULL; }
}
CFDictionaryRef CVBufferCopyAttachments(CVBufferRef b, CVAttachmentMode mode) {
  if (!b || mode > 1) return NULL;
  @synchronized(any(b)) { NSDictionary *d = any(b)->attached[mode]; return d.count ? (__bridge_retained CFDictionaryRef)[d copy] : NULL; }
}
void CVBufferSetAttachment(CVBufferRef b, CFStringRef key, CFTypeRef value, CVAttachmentMode mode) {
  if (!b || !key || !value || mode > 1) return;
  SIMCVBuffer *o = any(b);
  @synchronized(o) {
    [o->attached[!mode] removeObjectForKey:(__bridge NSString *)key];
    if (!o->attached[mode]) o->attached[mode] = [NSMutableDictionary dictionary];
    o->attached[mode][(__bridge NSString *)key] = (__bridge id)value;
  }
}
void CVBufferRemoveAttachment(CVBufferRef b, CFStringRef key) {
  if (b && key) @synchronized(any(b)) { for (int m = 0; m < 2; m++) [any(b)->attached[m] removeObjectForKey:(__bridge NSString *)key]; }
}
void CVBufferRemoveAllAttachments(CVBufferRef b) {
  if (b) @synchronized(any(b)) { any(b)->attached[0] = any(b)->attached[1] = nil; }
}
void CVBufferPropagateAttachments(CVBufferRef from, CVBufferRef to) {
  if (!from || !to) return;
  NSDictionary *d = (__bridge_transfer NSDictionary *)CVBufferCopyAttachments(from, kCVAttachmentMode_ShouldPropagate);
  for (NSString *k in d) CVBufferSetAttachment(to, (__bridge CFStringRef)k, (__bridge CFTypeRef)d[k], kCVAttachmentMode_ShouldPropagate);
}
CGColorSpaceRef CVImageBufferCreateColorSpaceFromAttachments(CFDictionaryRef ref) {
  NSDictionary *d = (__bridge NSDictionary *)ref;
  id space = d[(__bridge NSString *)kCVImageBufferCGColorSpaceKey], primaries = d[(__bridge NSString *)kCVImageBufferColorPrimariesKey];
  if (space) return CGColorSpaceRetain((__bridge CGColorSpaceRef)space);
  if ([primaries isEqual:(__bridge id)kCVImageBufferColorPrimaries_P3_D65]) return CGColorSpaceCreateWithName(kCGColorSpaceDisplayP3);
  return [primaries isEqual:(__bridge id)kCVImageBufferColorPrimaries_ITU_R_709_2] ? CGColorSpaceCreateWithName(kCGColorSpaceSRGB) : NULL;
}

#pragma mark Reading a buffer

CFTypeID CVPixelBufferGetTypeID(void) { return TypePixelBuffer; }
Boolean CVPixelBufferIsPlanar(CVPixelBufferRef b) { return b && buffer(b)->planes; }
CGSize CVImageBufferGetEncodedSize(CVImageBufferRef b) { return CGSizeMake(CVPixelBufferGetWidth(b), CVPixelBufferGetHeight(b)); }
IOSurfaceRef CVPixelBufferGetIOSurface(CVPixelBufferRef b) { return b ? buffer(b)->surface : NULL; }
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

#pragma mark Metal

@interface SIMMetalTexture : SIMCVBuffer {
@public
  id<MTLTexture> texture;
}
@end
@implementation SIMMetalTexture
@end
@interface SIMMetalTextureCache : NSObject {
@public
  id<MTLDevice> device;
  NSDictionary *attributes;
}
@end
@implementation SIMMetalTextureCache
@end
CVReturn CVMetalTextureCacheCreate(CFAllocatorRef a, CFDictionaryRef cache, id<MTLDevice> device, CFDictionaryRef textures, CVMetalTextureCacheRef *out) {
  if (!out || !device) return kCVReturnInvalidArgument;
  SIMMetalTextureCache *c = [SIMMetalTextureCache new];
  c->device = device, c->attributes = [(__bridge NSDictionary *)textures copy];
  *out = (__bridge_retained CVMetalTextureCacheRef)c;
  return kCVReturnSuccess;
}
CVReturn CVMetalTextureCacheCreateTextureFromImage(CFAllocatorRef a, CVMetalTextureCacheRef cache, CVImageBufferRef image, CFDictionaryRef attributes, MTLPixelFormat format, size_t w, size_t h, size_t plane, CVMetalTextureRef *out) {
  if (out) *out = NULL;
  if (!out || !cache || !image || !w || !h) return kCVReturnInvalidArgument;
  BOOL planar = CVPixelBufferIsPlanar(image);
  if (planar ? !has(image, plane) : plane) return kCVReturnInvalidArgument;
  if (w > (planar ? CVPixelBufferGetWidthOfPlane(image, plane) : buffer(image)->width) || h > (planar ? CVPixelBufferGetHeightOfPlane(image, plane) : buffer(image)->height)) return kCVReturnInvalidArgument;
  SIMMetalTextureCache *c = (__bridge SIMMetalTextureCache *)cache;
  size_t row = buffer(image)->rowBytes[plane];
  id keep = (__bridge id)image;
  id<MTLBuffer> bytes = [c->device newBufferWithBytesNoCopy:buffer(image)->base[plane] length:row * h options:MTLResourceStorageModeShared deallocator:^(void *p, NSUInteger n) { (void)keep; }];
  // By name, because apps on the compiler for Objective-C have this class from Swift's Metal, which this library isn't linked to.
  MTLTextureDescriptor *d = [NSClassFromString(@"MTLTextureDescriptor") texture2DDescriptorWithPixelFormat:format width:w height:h mipmapped:NO];
  NSString *usage = (__bridge NSString *)kCVMetalTextureUsage;
  id asked = ((__bridge NSDictionary *)attributes)[usage] ?: c->attributes[usage];
  if (asked) d.usage = [asked unsignedIntegerValue];
  SIMMetalTexture *t = [SIMMetalTexture new];
  t->texture = [bytes newTextureWithDescriptor:d offset:0 bytesPerRow:row];
  if (!t->texture) return kCVReturnInvalidPixelFormat;
  *out = (__bridge_retained CVMetalTextureRef)t;
  CVBufferPropagateAttachments(image, *out);
  return kCVReturnSuccess;
}
void CVMetalTextureCacheFlush(CVMetalTextureCacheRef c, CVOptionFlags o) {}  // nothing is kept
id<MTLTexture> CVMetalTextureGetTexture(CVMetalTextureRef t) { return t ? ((__bridge SIMMetalTexture *)t)->texture : nil; }
Boolean CVMetalTextureIsFlipped(CVMetalTextureRef t) { return true; }
