// IOSurface: plain memory with a size and a pixel format. Part of the Metal library, or of MediaFrameworks where that one is left out.
#import "Surface.h"
#import "SIMBridge.h"

#define NAME(k) const CFStringRef k = (__bridge const CFStringRef)@#k;
NAME(kIOSurfaceWidth) NAME(kIOSurfaceHeight) NAME(kIOSurfaceBytesPerElement) NAME(kIOSurfaceBytesPerRow) NAME(kIOSurfacePixelFormat) NAME(kIOSurfaceAllocSize) NAME(kIOSurfaceColorSpace)
enum { TypeSurface = 120 };
_Atomic uint64_t SIMSurfacesDrawn;
@implementation SIMSurface
SIM_TYPE_ID(TypeSurface)
- (void)dealloc { free(_bytes); }
// For a CALayer that has this as its contents
- (uint64_t)simChanges { return SIMSurfacesDrawn; }
- (CGImageRef)simCopyImageIn:(CGRect)unit {
  CGRect r = CGRectIntersection(CGRectMake(round(unit.origin.x * _w), round(unit.origin.y * _h), round(unit.size.width * _w), round(unit.size.height * _h)), CGRectMake(0, 0, _w, _h));
  bool half = _format == 'RGhA', plain = _format == 'BGRA' || _format == 'RGBA';
  if (CGRectIsEmpty(r) || !(half ? _bpp == 8 : plain && _bpp == 4)) return NULL;
  size_t w = (size_t)r.size.width, h = (size_t)r.size.height;
  NSMutableData *d = [NSMutableData dataWithLength:w * h * 4];
  for (size_t y = 0; y < h; y++) {
    const uint8_t *from = (uint8_t *)_bytes + ((size_t)r.origin.y + y) * _stride + (size_t)r.origin.x * _bpp;
    uint8_t *to = (uint8_t *)d.mutableBytes + y * w * 4;
    if (!half) memcpy(to, from, w * 4);
    else for (size_t x = 0; x < w * 4; x++) to[x] = (uint8_t)lrintf(fminf(fmaxf((float)((const _Float16 *)(const void *)from)[x], 0), 1) * 255);
  }
  CGDataProviderRef p = CGDataProviderCreateWithNSData(d);
  CGColorSpaceRef s = CGColorSpaceCreateDeviceRGB();
  CGBitmapInfo info = _format == 'BGRA' ? (CGBitmapInfo)kCGImageAlphaPremultipliedFirst | kCGBitmapByteOrder32Little : (CGBitmapInfo)kCGImageAlphaPremultipliedLast;
  CGImageRef i = CGImageCreate(w, h, 8, 32, w * 4, s, info, p, NULL, false, kCGRenderingIntentDefault);
  CGColorSpaceRelease(s); CGDataProviderRelease(p);
  return i;
}
@end
IOSurfaceRef IOSurfaceCreate(CFDictionaryRef ref) {
  NSDictionary *p = (__bridge NSDictionary *)ref;
  size_t (^get)(CFStringRef) = ^(CFStringRef k) { return (size_t)[p[(__bridge NSString *)k] unsignedLongLongValue]; };
  SIMSurface *s = [SIMSurface new];
  s->_w = get(kIOSurfaceWidth); s->_h = get(kIOSurfaceHeight); s->_format = (uint32_t)get(kIOSurfacePixelFormat);
  s->_bpp = get(kIOSurfaceBytesPerElement) ?: 4;
  if (!s->_w || !s->_h || s->_w > 32768 || s->_h > 32768 || s->_bpp > 16) return NULL;
  s->_stride = get(kIOSurfaceBytesPerRow) ?: (s->_w * s->_bpp + 63) & ~(size_t)63;
  if (s->_stride < s->_w * s->_bpp || !(s->_bytes = calloc(s->_h, s->_stride))) return NULL;
  s->_values = [NSMutableDictionary dictionary];
  return (__bridge_retained IOSurfaceRef)s;
}
size_t IOSurfaceGetWidth(IOSurfaceRef s) { return S(s)->_w; }
size_t IOSurfaceGetHeight(IOSurfaceRef s) { return S(s)->_h; }
size_t IOSurfaceGetBytesPerRow(IOSurfaceRef s) { return S(s)->_stride; }
size_t IOSurfaceGetBytesPerElement(IOSurfaceRef s) { return S(s)->_bpp; }
uint32_t IOSurfaceGetPixelFormat(IOSurfaceRef s) { return S(s)->_format; }
void *IOSurfaceGetBaseAddress(IOSurfaceRef s) { return S(s)->_bytes; }
int32_t IOSurfaceLock(IOSurfaceRef s, IOSurfaceLockOptions o, uint32_t *seed) { if (seed) *seed = 0; return 0; }
int32_t IOSurfaceUnlock(IOSurfaceRef s, IOSurfaceLockOptions o, uint32_t *seed) { SIMSurfacesDrawn++; if (seed) *seed = 0; return 0; }
void IOSurfaceSetValue(IOSurfaceRef s, CFStringRef k, CFTypeRef v) { @synchronized(S(s)) { S(s)->_values[(__bridge NSString *)k] = (__bridge id)v; } }
CFTypeRef IOSurfaceCopyValue(IOSurfaceRef s, CFStringRef k) { @synchronized(S(s)) { return (__bridge_retained CFTypeRef)S(s)->_values[(__bridge NSString *)k]; } }
void IOSurfaceRemoveValue(IOSurfaceRef s, CFStringRef k) { @synchronized(S(s)) { [S(s)->_values removeObjectForKey:(__bridge NSString *)k]; } }
CFTypeID IOSurfaceGetTypeID(void) { return TypeSurface; }
