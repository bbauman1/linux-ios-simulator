#import <CoreGraphics/CoreGraphics.h>
#import "SIMBridge.h"
#include <dlfcn.h>

#define REF(type, o) ((type)(__bridge_retained void *)(o))
static id Retain(const void *p) { return (__bridge id)p; }
static void Release(const void *p) { if (p) { id o = (__bridge_transfer id)p; (void)o; } }

#pragma mark Colour spaces

@interface SIMCGColorSpace : NSObject { @public CGColorSpaceModel _model; bool _p3; NSString *_name; id _base, _more; size_t _count; void (^_toSRGB)(const CGFloat *, CGFloat *); }
@end
@implementation SIMCGColorSpace
SIM_TYPE_ID(SIMTypeColorSpace)
- (BOOL)isEqual:(id)other {
  if (self == other) return YES;
  if (![other isKindOfClass:[SIMCGColorSpace class]]) return NO;
  SIMCGColorSpace *o = other;
  return _model == o->_model && (_name == o->_name || [_name isEqual:o->_name]) && (_base == o->_base || [_base isEqual:o->_base]) && (_more == o->_more || [_more isEqual:o->_more]);
}
- (NSUInteger)hash { return _name.hash ^ _model; }
@end
static CGColorSpaceRef Space(CGColorSpaceModel m) { SIMCGColorSpace *s = [SIMCGColorSpace new]; s->_model = m; return REF(CGColorSpaceRef, s); }
NSString *const kCGColorSpaceSRGB = @"kCGColorSpaceSRGB", *const kCGColorSpaceExtendedSRGB = @"kCGColorSpaceExtendedSRGB", *const kCGColorSpaceExtendedLinearSRGB = @"kCGColorSpaceExtendedLinearSRGB",
         *const kCGColorSpaceDisplayP3 = @"kCGColorSpaceDisplayP3", *const kCGColorSpaceGenericGrayGamma2_2 = @"kCGColorSpaceGenericGrayGamma2_2";
CGColorSpaceRef CGColorSpaceCreateDeviceRGB(void) { return Space(kCGColorSpaceModelRGB); }
CGColorSpaceRef CGColorSpaceCreateDeviceGray(void) { return Space(kCGColorSpaceModelMonochrome); }
static CGColorSpaceRef Named(NSString *n) {
  if ([n isEqualToString:kCGColorSpaceDisplayP3]) { SIMCGColorSpace *s = [SIMCGColorSpace new]; s->_model = kCGColorSpaceModelRGB; s->_p3 = true; return REF(CGColorSpaceRef, s); }
  if ([@[ kCGColorSpaceSRGB, kCGColorSpaceExtendedSRGB ] containsObject:n]) return Space(kCGColorSpaceModelRGB);
  return [n isEqualToString:kCGColorSpaceGenericGrayGamma2_2] ? Space(kCGColorSpaceModelMonochrome) : NULL;
}
CGColorSpaceRef CGColorSpaceCreateWithName(NSString *n) {
  CGColorSpaceRef s = Named(n);
  if (s) ((SIMCGColorSpace *)Retain(s))->_name = [n copy];
  return s;
}
/// The Swift half reads the profile's curves (compiler/overlay/CoreGraphics/Spaces.swift). Without it a space is only told by its kind.
CGColorSpaceRef CGColorSpaceCreateWithICCData(const void *d) {
  NSData *data = Retain(d);
  if (data && ![data isKindOfClass:[NSData class]]) data = CGDataProviderCopyNSData((CGDataProviderRef)d);
  if (data.length < 132 || memcmp((const char *)data.bytes + 36, "acsp", 4)) return NULL;
  void *(*made)(const void *, long) = (void *(*)(const void *, long))dlsym(RTLD_DEFAULT, "SIMColorSpaceFromProfile");
  if (made) return (CGColorSpaceRef)made(data.bytes, (long)data.length);
  const char *kind = (const char *)data.bytes + 16;
  return !memcmp(kind, "RGB ", 4) ? Space(kCGColorSpaceModelRGB) : !memcmp(kind, "GRAY", 4) ? Space(kCGColorSpaceModelMonochrome) : NULL;
}
CGColorSpaceRef CGColorSpaceCreateWithICCProfile(const void *d) { return CGColorSpaceCreateWithICCData(d); }
CGColorSpaceRef CGColorSpaceCreatePattern(CGColorSpaceRef base) {
  CGColorSpaceRef s = Space(kCGColorSpaceModelPattern);
  if (base) ((SIMCGColorSpace *)Retain(s))->_base = Retain(base);
  return s;
}
CGColorSpaceRef SIMColorSpaceCreate(CGColorSpaceModel m, size_t count, NSString *name, id more, void (^toSRGB)(const CGFloat *, CGFloat *)) {
  SIMCGColorSpace *s = [SIMCGColorSpace new];
  s->_model = m; s->_count = count; s->_name = [name copy]; s->_more = more; s->_toSRGB = [toSRGB copy];
  return REF(CGColorSpaceRef, s);
}
id SIMColorSpaceGetMore(CGColorSpaceRef s) { return s ? ((SIMCGColorSpace *)Retain(s))->_more : nil; }
CGColorSpaceRef CGColorSpaceGetBaseColorSpace(CGColorSpaceRef s) { return s ? (__bridge CGColorSpaceRef)((SIMCGColorSpace *)Retain(s))->_base : NULL; }
NSString *CGColorSpaceGetName(CGColorSpaceRef s) { return s ? ((SIMCGColorSpace *)Retain(s))->_name : nil; }
CGColorSpaceRef CGColorSpaceRetain(CGColorSpaceRef s) { return s ? REF(CGColorSpaceRef, Retain(s)) : NULL; }
void CGColorSpaceRelease(CGColorSpaceRef s) { Release(s); }
CGColorSpaceModel CGColorSpaceGetModel(CGColorSpaceRef s) { return s ? ((SIMCGColorSpace *)Retain(s))->_model : kCGColorSpaceModelUnknown; }
static bool IsP3(CGColorSpaceRef s) { return s && ((SIMCGColorSpace *)Retain(s))->_p3; }
bool CGColorSpaceIsWideGamutRGB(CGColorSpaceRef s) { return IsP3(s); }
CGPatternRef CGColorGetPattern(CGColorRef c) { return NULL; }
static double ToLight(double v) { double a = fabs(v); return copysign(a <= 0.04045 ? a / 12.92 : pow((a + 0.055) / 1.055, 2.4), v); }
static double Encoded(double v) { double a = fabs(v); return copysign(a <= 0.0031308 ? a * 12.92 : 1.055 * pow(a, 1 / 2.4) - 0.055, v); }
/// Display P3 to extended sRGB: the greens and reds that sRGB can't hold come out below 0 or above 1.
static CGColorRef FromP3(const CGFloat *k) {
  double r = ToLight(k[0]), g = ToLight(k[1]), b = ToLight(k[2]);
  return CGColorCreateSRGB(Encoded(1.2249402 * r - 0.2249402 * g), Encoded(-0.0420570 * r + 1.0420570 * g), Encoded(-0.0196376 * r - 0.0786361 * g + 1.0982736 * b), k[3]);
}
size_t CGColorSpaceGetNumberOfComponents(CGColorSpaceRef s) {
  if (!s) return 0;
  if (((SIMCGColorSpace *)Retain(s))->_count) return ((SIMCGColorSpace *)Retain(s))->_count;
  return CGColorSpaceGetModel(s) == kCGColorSpaceModelMonochrome ? 1 : 3;
}
CGColorRef CGColorCreate(CGColorSpaceRef s, const CGFloat *k) {
  if (!s || !k) return NULL;
  void (^toSRGB)(const CGFloat *, CGFloat *) = ((SIMCGColorSpace *)Retain(s))->_toSRGB;
  CGFloat out[4] = {0, 0, 0, 1};
  if (toSRGB) toSRGB(k, out);
  CGColorRef c = toSRGB ? CGColorCreateSRGB(out[0], out[1], out[2], out[3])
    : CGColorSpaceGetModel(s) == kCGColorSpaceModelMonochrome ? CGColorCreateSRGB(k[0], k[0], k[0], k[1]) : IsP3(s) ? FromP3(k) : CGColorCreateSRGB(k[0], k[1], k[2], k[3]);
  if (toSRGB || CGColorSpaceGetName(s) || CGColorSpaceGetModel(s) != kCGColorSpaceModelRGB) {
    SIMCGColor *o = (__bridge SIMCGColor *)(void *)c;
    o->_space = Retain(s); memcpy(o->_own, k, MIN(CGColorSpaceGetNumberOfComponents(s) + 1, 5) * sizeof(CGFloat));
  }
  return c;
}
CGColorSpaceRef SIMColorGetSpace(CGColorRef c) { return c ? (__bridge CGColorSpaceRef)((__bridge SIMCGColor *)(void *)c)->_space : NULL; }
const CGFloat *SIMColorGetOwnComponents(CGColorRef c) { return SIMColorGetSpace(c) ? ((__bridge SIMCGColor *)(void *)c)->_own : NULL; }
static CGColorSpaceRef RGB(void) {
  static CGColorSpaceRef rgb; static dispatch_once_t once;
  dispatch_once(&once, ^{ rgb = CGColorSpaceCreateDeviceRGB(); });
  return rgb;
}
CGColorSpaceRef CGColorGetColorSpace(CGColorRef c) { return c ? RGB() : NULL; }
static double Linear(double v) { return v <= 0.04045 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4); }
CGColorRef CGColorCreateCopyByMatchingToColorSpace(CGColorSpaceRef s, CGColorRenderingIntent intent, CGColorRef c, NSDictionary *options) {
  if (!s || !c) return NULL;
  if (CGColorSpaceGetModel(s) != kCGColorSpaceModelMonochrome) return CGColorRetain(c);
  const CGFloat *k = CGColorGetComponents(c);
  double y = pow(fmax(0, 0.2126 * Linear(k[0]) + 0.7152 * Linear(k[1]) + 0.0722 * Linear(k[2])), 1 / 2.2);
  return CGColorCreateSRGB(y, y, y, k[3]);
}
unsigned long CGColorGetTypeID(void) { return SIMTypeColor; }
unsigned long CGColorSpaceGetTypeID(void) { return SIMTypeColorSpace; }
unsigned long CGPathGetTypeID(void) { return SIMTypePath; }
unsigned long CGImageGetTypeID(void) { return SIMTypeImage; }
unsigned long CGContextGetTypeID(void) { return SIMTypeContext; }

static void Visit(void *user, SrPathElement type, const SrPoint *p) {
  static const int counts[] = {1, 1, 2, 3, 0};
  CGPoint points[3];
  for (int i = 0; i < counts[type]; i++) points[i] = CGPointMake(p[i].x, p[i].y);
  CGPathElement e = {(CGPathElementType)type, points};
  ((__bridge CGPathApplyBlock)user)(&e);
}
void CGPathApplyWithBlock(CGPathRef p, CGPathApplyBlock block) { if (p && block) sr_path_visit(SIMPath(p), Visit, (__bridge void *)block); }
bool CGPathIsRect(CGPathRef p, CGRect *rect) {
  CGPoint points[5] = {}, *at = points; __block int n = 0; __block bool fits = p != NULL, closed = false;
  CGPathApplyWithBlock(p, ^(const CGPathElement *e) {
    bool point = e->type == kCGPathElementMoveToPoint ? n == 0 : e->type == kCGPathElementAddLineToPoint && n > 0 && n < 5 && !closed;
    if (point) at[n++] = e->points[0]; else if (e->type == kCGPathElementCloseSubpath && n >= 4 && !closed) closed = true; else fits = false;
  });
  if (!fits || n < 4 || (n == 5 && !CGPointEqualToPoint(at[0], at[4])) || (n == 4 && !closed)) return false;
  bool flat = at[0].y == at[1].y && at[1].x == at[2].x && at[2].y == at[3].y && at[3].x == at[0].x;
  if (!flat && !(at[0].x == at[1].x && at[1].y == at[2].y && at[2].x == at[3].x && at[3].y == at[0].y)) return false;
  if (rect) *rect = CGRectStandardize(CGRectMake(at[0].x, at[0].y, at[2].x - at[0].x, at[2].y - at[0].y));
  return true;
}
void CGPathApply(CGPathRef p, void *info, CGPathApplierFunction f) { if (f) CGPathApplyWithBlock(p, ^(const CGPathElement *e) { f(info, e); }); }
CGColorRef CGColorCreateGenericRGB(CGFloat r, CGFloat g, CGFloat b, CGFloat a) { return CGColorCreateSRGB(r, g, b, a); }
CGColorRef CGColorCreateCopyWithAlpha(CGColorRef c, CGFloat a) {
  const CGFloat *k = CGColorGetComponents(c);
  return k ? CGColorCreateSRGB(k[0], k[1], k[2], a) : NULL;
}

#pragma mark Data providers

@interface SIMCGDataProvider : NSObject { @public const void *_bytes; size_t _size; void *_info; CGDataProviderReleaseDataCallback _release; }
@end
@implementation SIMCGDataProvider
- (void)dealloc { if (_release) _release(_info, _bytes, _size); }
@end
CGDataProviderRef CGDataProviderCreateWithData(void *info, const void *data, size_t size, CGDataProviderReleaseDataCallback release) {
  if (!data) return NULL;
  SIMCGDataProvider *p = [SIMCGDataProvider new];
  p->_bytes = data; p->_size = size; p->_info = info; p->_release = release;
  return REF(CGDataProviderRef, p);
}
static void Drop(void *info, const void *data, size_t size) { Release(info); }
CGDataProviderRef CGDataProviderCreateWithNSData(NSData *d) {
  d = [d copy];
  return d ? CGDataProviderCreateWithData((__bridge_retained void *)d, d.bytes, d.length, Drop) : NULL;
}
NSData *CGDataProviderCopyNSData(CGDataProviderRef p) {
  if (!p) return nil;
  SIMCGDataProvider *o = Retain(p);
  return [[NSData alloc] initWithBytes:o->_bytes length:o->_size];
}
CGDataProviderRef CGDataProviderRetain(CGDataProviderRef p) { return p ? REF(CGDataProviderRef, Retain(p)) : NULL; }
void CGDataProviderRelease(CGDataProviderRef p) { Release(p); }

#pragma mark Pixel formats

// Where the colours are in memory. `straight`: alpha is not multiplied in yet, which only images may have.
/// `alphaLeads`: the colors are as in `format`, but the alpha is in front of them. The renderer can't draw on such pixels.
static bool Format(size_t bitsPerComponent, size_t bitsPerPixel, CGColorSpaceRef s, uint32_t info, SrPixelFormat *format, bool *straight, bool *alphaLeads) {
  *alphaLeads = false;
  uint32_t alpha = info & kCGBitmapAlphaInfoMask, order = info & kCGBitmapByteOrderMask;
  *straight = alpha == kCGImageAlphaLast || alpha == kCGImageAlphaFirst;
  if (bitsPerComponent != 8 || (info & kCGBitmapFloatInfoMask)) return false;
  if (alpha == kCGImageAlphaOnly) { *format = SR_PIXELS_ALPHA; return bitsPerPixel == 8; }
  if (CGColorSpaceGetNumberOfComponents(s) == 1) { *format = SR_PIXELS_GRAY; return bitsPerPixel == 8 && alpha == kCGImageAlphaNone; }
  if (bitsPerPixel != 32 || CGColorSpaceGetNumberOfComponents(s) != 3) return false;
  bool little = order == kCGBitmapByteOrder32Little;
  if (!little && order != kCGBitmapByteOrderDefault && order != kCGBitmapByteOrder32Big) return false;
  switch (alpha) {
    case kCGImageAlphaPremultipliedLast: case kCGImageAlphaLast: *format = little ? SR_PIXELS_BGRA : SR_PIXELS_RGBA; *alphaLeads = little; return true;
    case kCGImageAlphaNoneSkipLast: *format = little ? SR_PIXELS_BGRX : SR_PIXELS_RGBX; *alphaLeads = little; return true;
    case kCGImageAlphaPremultipliedFirst: case kCGImageAlphaFirst: *format = little ? SR_PIXELS_BGRA : SR_PIXELS_RGBA; *alphaLeads = !little; return true;
    case kCGImageAlphaNoneSkipFirst: *format = little ? SR_PIXELS_BGRX : SR_PIXELS_RGBX; *alphaLeads = !little; return true;
    default: return false;
  }
}

#pragma mark Images

static CGImageRef Image(SrImage *i) { return i ? REF(CGImageRef, [[SIMCGImage alloc] initTaking:i]) : NULL; }
/// A picture with 16 or 32 bits for each component, shown with 8 bits in sRGB: everything brighter than white is white.
static CGImageRef Deep(size_t w, size_t h, size_t bpc, size_t bpp, size_t stride, CGColorSpaceRef s, uint32_t info, SIMCGDataProvider *p) {
  uint32_t alpha = info & kCGBitmapAlphaInfoMask, order = info & kCGBitmapByteOrderMask;
  bool real = info & kCGBitmapFloatInfoMask, first = alpha == kCGImageAlphaPremultipliedFirst || alpha == kCGImageAlphaFirst || alpha == kCGImageAlphaNoneSkipFirst;
  bool opaque = alpha == kCGImageAlphaNone || alpha == kCGImageAlphaNoneSkipFirst || alpha == kCGImageAlphaNoneSkipLast, straight = alpha == kCGImageAlphaLast || alpha == kCGImageAlphaFirst;
  size_t colors = CGColorSpaceGetNumberOfComponents(s), count = colors + (alpha != kCGImageAlphaNone), size = bpc / 8;
  if ((colors != 1 && colors != 3) || alpha == kCGImageAlphaOnly || !(bpc == 16 || (bpc == 32 && real)) || bpp != count * bpc) return NULL;
  uint32_t little = bpc == 16 ? kCGBitmapByteOrder16Little : kCGBitmapByteOrder32Little, big = bpc == 16 ? kCGBitmapByteOrder16Big : kCGBitmapByteOrder32Big;
  if (order != kCGBitmapByteOrderDefault && order != little && order != big) return NULL;
  if (stride < w * count * size || p->_size < stride * (h - 1) + w * count * size) return NULL;
  void (^toSRGB)(const CGFloat *, CGFloat *) = ((SIMCGColorSpace *)Retain(s))->_toSRGB;
  bool light = [CGColorSpaceGetName(s) hasSuffix:@"LinearSRGB"];  // what 3D engines use, without a call for each pixel
  uint8_t *rgba = malloc(w * h * 4), *out = rgba;
  for (size_t y = 0; y < h; y++) {
    const uint8_t *in = (const uint8_t *)p->_bytes + y * stride;
    for (size_t x = 0; x < w; x++, in += count * size, out += 4) {
      CGFloat k[4], c[4], a = 1;
      for (size_t i = 0; i < count; i++) {
        if (bpc == 16) {
          uint16_t v; memcpy(&v, in + i * 2, 2); if (order != little) v = __builtin_bswap16(v);
          _Float16 half; memcpy(&half, &v, 2); k[i] = real ? (CGFloat)half : v / 65535.0;
        } else { uint32_t v; memcpy(&v, in + i * 4, 4); if (order != little) v = __builtin_bswap32(v); float f; memcpy(&f, &v, 4); k[i] = f; }
      }
      if (!opaque) a = k[first ? 0 : colors];
      for (size_t i = 0; i < colors; i++) c[i] = !opaque && !straight ? (a > 0 ? k[i + first] / a : 0) : k[i + first];
      c[colors] = a;
      if (light) for (size_t i = 0; i < 3; i++) c[i] = c[i] >= 1 ? 1 : c[i] > 0 ? Encoded(c[i]) : 0;
      else if (toSRGB) { CGFloat from[4]; memcpy(from, c, sizeof from); toSRGB(from, c); } else if (colors == 1) { c[1] = c[2] = c[0]; }
      // A color that is no number is black.
      for (int i = 0; i < 3; i++) out[i] = (uint8_t)(fmin(fmax(c[i], 0), 1) * 255 + 0.5);
      out[3] = (uint8_t)(fmin(fmax(a, 0), 1) * 255 + 0.5);
    }
  }
  SrImage *made = sr_image_create_rgba(rgba, (int32_t)w, (int32_t)h, (int64_t)w * 4, false, 1);
  free(rgba);
  if (IsP3(s)) { SrImage *p3 = made; made = sr_image_copy_from_display_p3(p3); sr_release(p3); }
  CGImageRef i = Image(made);
  if (i) ((__bridge SIMCGImage *)(void *)i)->_opaque = opaque;
  return i;
}
static CGImageRef Create(size_t w, size_t h, size_t bpc, size_t bpp, size_t stride, CGColorSpaceRef s, CGBitmapInfo info, CGDataProviderRef provider) {
  SrPixelFormat f; bool straight, alphaLeads;
  if (provider && s && w && h && w <= 32767 && h <= 32767 && bpc > 8) return Deep(w, h, bpc, bpp, stride, s, info, Retain(provider));
  if (!provider || !w || !h || w > 32767 || h > 32767 || !Format(bpc, bpp, s, info, &f, &straight, &alphaLeads)) return NULL;
  SIMCGDataProvider *p = Retain(provider);
  if (stride < w * bpp / 8 || p->_size < stride * (h - 1) + w * bpp / 8) return NULL;
  SrImage *made;
  if (!straight && !alphaLeads) made = sr_image_create_pixels(p->_bytes, (int32_t)w, (int32_t)h, (int64_t)stride, f, 1);
  else if (f == SR_PIXELS_RGBA && !alphaLeads) made = sr_image_create_rgba(p->_bytes, (int32_t)w, (int32_t)h, (int64_t)stride, false, 1);
  else {
    uint8_t *rgba = malloc(w * h * 4);
    for (size_t y = 0; y < h; y++) {
      const uint8_t *in = (const uint8_t *)p->_bytes + y * stride;
      uint32_t *out = (uint32_t *)(void *)(rgba + y * w * 4), v;
      // One loop for each kind, so that the compiler can do many pixels at once.
      #define EACH(to) for (size_t x = 0; x < w; x++) { memcpy(&v, in + x * 4, 4); out[x] = (to); }
      if (alphaLeads) EACH(v >> 8 | v << 24) else EACH(v)
      #undef EACH
      if (f == SR_PIXELS_BGRA || f == SR_PIXELS_BGRX) for (size_t x = 0; x < w; x++) out[x] = (out[x] & 0xff00ff00) | (out[x] & 255) << 16 | (out[x] >> 16 & 255);
      if (f == SR_PIXELS_RGBX || f == SR_PIXELS_BGRX) for (size_t x = 0; x < w; x++) out[x] |= 0xff000000u;
    }
    made = sr_image_create_rgba(rgba, (int32_t)w, (int32_t)h, (int64_t)w * 4, !straight, 1);
    free(rgba);
  }
  if (IsP3(s) && f <= SR_PIXELS_BGRX) { SrImage *p3 = made; made = sr_image_copy_from_display_p3(p3); sr_release(p3); }
  CGImageRef i = Image(made);
  if (i) ((__bridge SIMCGImage *)(void *)i)->_opaque = f == SR_PIXELS_RGBX || f == SR_PIXELS_BGRX || f == SR_PIXELS_GRAY;
  return i;
}
CGImageRef CGImageCreate(size_t w, size_t h, size_t bpc, size_t bpp, size_t stride, CGColorSpaceRef s, CGBitmapInfo info, CGDataProviderRef provider,
                         const CGFloat *decode, bool interpolate, CGColorRenderingIntent intent) {
  CGImageRef i = Create(w, h, bpc, bpp, stride, s, info, provider);
  if (!i) return NULL;
  SIMCGImage *o = (__bridge SIMCGImage *)(void *)i;
  o->_pixels = Retain(provider); o->_space = s ? Retain(s) : nil; o->_stride = stride; o->_info = info; o->_bits = (uint8_t)bpc; o->_pixelBits = (uint8_t)bpp;
  return i;
}
static CGImageRef FromFile(CGDataProviderRef provider, const char *magic, size_t n) {
  if (!provider) return NULL;
  SIMCGDataProvider *p = Retain(provider);
  return p->_size > n && !memcmp(p->_bytes, magic, n) ? Image(sr_image_create_encoded(p->_bytes, p->_size, 1)) : NULL;
}
CGImageRef CGImageCreateWithJPEGDataProvider(CGDataProviderRef p, const CGFloat *decode, bool interpolate, CGColorRenderingIntent intent) {
  CGImageRef i = FromFile(p, "\xff\xd8\xff", 3);
  if (i) ((__bridge SIMCGImage *)(void *)i)->_opaque = YES;
  return i;
}
CGImageRef CGImageCreateWithPNGDataProvider(CGDataProviderRef p, const CGFloat *decode, bool interpolate, CGColorRenderingIntent intent) { return FromFile(p, "\x89PNG", 4); }
CGImageRef CGImageMaskCreate(size_t w, size_t h, size_t bpc, size_t bpp, size_t stride, CGDataProviderRef provider, const CGFloat *decode, bool interpolate) {
  if (!provider || !w || !h || w > 32767 || h > 32767 || bpc != bpp || (bpp != 8 && bpp != 1)) return NULL;
  SIMCGDataProvider *p = Retain(provider);
  size_t line = (w * bpp + 7) / 8;
  if (stride < line || p->_size < stride * (h - 1) + line) return NULL;
  bool ones = decode && decode[0] > decode[1];  // ones paint
  uint8_t *rgba = malloc(w * h * 4), *out = rgba;
  for (size_t y = 0; y < h; y++) {
    const uint8_t *in = (const uint8_t *)p->_bytes + y * stride;
    for (size_t x = 0; x < w; x++, out += 4) {
      uint8_t v = bpp == 8 ? in[x] : in[x / 8] >> (7 - x % 8) & 1 ? 255 : 0;
      out[0] = out[1] = out[2] = out[3] = ones ? v : 255 - v;  // clipping looks at the alpha
    }
  }
  CGImageRef i = Image(sr_image_create_rgba(rgba, (int32_t)w, (int32_t)h, (int64_t)w * 4, true, 1));
  free(rgba);
  if (i) ((__bridge SIMCGImage *)(void *)i)->_mask = YES;
  return i;
}
bool CGImageIsMask(CGImageRef i) { return i && ((__bridge SIMCGImage *)(void *)i)->_mask; }
CGImageRef CGImageCreateWithMask(CGImageRef i, CGImageRef mask) {
  if (!i || !mask) return NULL;
  size_t w = CGImageGetWidth(i), h = CGImageGetHeight(i), mw = CGImageGetWidth(mask), mh = CGImageGetHeight(mask);
  uint8_t *px = malloc(w * h * 4), *m = malloc(mw * mh * 4);
  CGImageRef made = NULL;
  if (sr_image_read_rgba(SIMImage(i), px, (int64_t)w * 4, true) && sr_image_read_rgba(SIMImage(mask), m, (int64_t)mw * 4, true)) {
    for (size_t y = 0; y < h; y++) {
      // A mask of another size is stretched, mixed from the four pixels around.
      double my = MAX(0, MIN((y + 0.5) * mh / h - 0.5, mh - 1.0));
      size_t y0 = (size_t)my, y1 = MIN(y0 + 1, mh - 1);
      for (size_t x = 0; x < w; x++) {
        double mx = MAX(0, MIN((x + 0.5) * mw / w - 0.5, mw - 1.0)), fx = mx - floor(mx), fy = my - y0;
        size_t x0 = (size_t)mx, x1 = MIN(x0 + 1, mw - 1);
#define GRAY(a, b) (0.2126 * m[((b) * mw + (a)) * 4] + 0.7152 * m[((b) * mw + (a)) * 4 + 1] + 0.0722 * m[((b) * mw + (a)) * 4 + 2])
        double g = ((GRAY(x0, y0) * (1 - fx) + GRAY(x1, y0) * fx) * (1 - fy) + (GRAY(x0, y1) * (1 - fx) + GRAY(x1, y1) * fx) * fy) / 255;
        uint8_t *q = px + (y * w + x) * 4;
        for (int k = 0; k < 4; k++) q[k] = (uint8_t)(q[k] * g + 0.5);
      }
    }
    made = Image(sr_image_create_rgba(px, (int32_t)w, (int32_t)h, (int64_t)w * 4, true, 1));
  }
  free(px); free(m);
  return made;
}
CGColorSpaceRef CGColorSpaceCreateExtended(CGColorSpaceRef s) { return CGColorSpaceRetain(s); }
bool CGColorSpaceSupportsOutput(CGColorSpaceRef s) { CGColorSpaceModel m = CGColorSpaceGetModel(s); return m == kCGColorSpaceModelRGB || m == kCGColorSpaceModelMonochrome; }
bool CGColorSpaceUsesITUR_2100TF(CGColorSpaceRef s) { return false; }
CGImageRef CGImageCreateCopyWithColorSpace(CGImageRef i, CGColorSpaceRef s) { return i && s && CGColorSpaceGetModel(CGImageGetColorSpace(i)) == CGColorSpaceGetModel(s) ? IsP3(s) && !IsP3(CGImageGetColorSpace(i)) ? Image(sr_image_copy_from_display_p3(SIMImage(i))) : CGImageRetain(i) : NULL; }
CGImageRef CGImageCreateCopy(CGImageRef i) { return CGImageRetain(i); }  // images don't change
CGImageRef CGImageCreateWithImageInRect(CGImageRef i, CGRect r) {
  if (!i) return NULL;
  r = CGRectIntersection(CGRectIntegral(r), CGRectMake(0, 0, CGImageGetWidth(i), CGImageGetHeight(i)));
  CGImageRef part = CGRectIsEmpty(r) ? NULL : Image(sr_image_create_subimage(SIMImage(i), SIMRect(r)));
  if (part) ((__bridge SIMCGImage *)(void *)part)->_opaque = ((__bridge SIMCGImage *)(void *)i)->_opaque;
  return part;
}
#define OWN(i) ((__bridge SIMCGImage *)(void *)(i))
size_t CGImageGetBitsPerComponent(CGImageRef i) { return !i ? 0 : OWN(i)->_pixels ? OWN(i)->_bits : 8; }
size_t CGImageGetBitsPerPixel(CGImageRef i) { return !i ? 0 : OWN(i)->_pixels ? OWN(i)->_pixelBits : 32; }
size_t CGImageGetBytesPerRow(CGImageRef i) { return i && OWN(i)->_pixels ? OWN(i)->_stride : CGImageGetWidth(i) * 4; }
CGBitmapInfo CGImageGetBitmapInfo(CGImageRef i) {
  return !i ? kCGImageAlphaNone : OWN(i)->_pixels ? OWN(i)->_info : OWN(i)->_opaque ? kCGImageAlphaNoneSkipLast : kCGImageAlphaPremultipliedLast;
}
CGImageAlphaInfo CGImageGetAlphaInfo(CGImageRef i) { return (CGImageAlphaInfo)(CGImageGetBitmapInfo(i) & kCGBitmapAlphaInfoMask); }
CGColorSpaceRef CGImageGetColorSpace(CGImageRef i) { return !i ? NULL : OWN(i)->_space ? (__bridge CGColorSpaceRef)OWN(i)->_space : RGB(); }
static void Free(void *info, const void *data, size_t size) { free((void *)data); }
#include <objc/runtime.h>
CGDataProviderRef CGImageGetDataProvider(CGImageRef i) {
  if (!i) return NULL;
  if (OWN(i)->_pixels) return (__bridge CGDataProviderRef)OWN(i)->_pixels;
  static char key;
  id image = Retain(i);
  @synchronized(image) {
    id p = objc_getAssociatedObject(image, &key);
    if (!p) {
      size_t stride = CGImageGetBytesPerRow(i), size = stride * CGImageGetHeight(i);
      void *px = malloc(size);
      if (!sr_image_read_rgba(SIMImage(i), px, (int64_t)stride, true)) { free(px); return NULL; }
      CGDataProviderRef made = CGDataProviderCreateWithData(NULL, px, size, Free);
      p = (__bridge_transfer id)(void *)made;
      objc_setAssociatedObject(image, &key, p, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return (__bridge CGDataProviderRef)p;
  }
}

#pragma mark Bitmap contexts

@interface SIMCGBitmapContext : SIMCGContext { @public
  void *_data; size_t _w, _h, _stride, _bpp; bool _owned; CGBitmapContextReleaseDataCallback _release; void *_info; uint32_t _format; id _space;
  // The alpha comes first in _data. The renderer can't draw on that, so it has pixels of its own, and _data follows when someone can look.
  bool _alphaLeads; }
- (void)show;
@end
/// Moves the alpha of each pixel to the front, or back behind the colors.
static void Turn(const void *from, void *to, size_t w, size_t h, size_t stride, bool front) {
  for (size_t y = 0; y < h; y++) {
    const uint32_t *in = (const uint32_t *)(const void *)((const uint8_t *)from + y * stride); uint32_t *out = (uint32_t *)(void *)((uint8_t *)to + y * stride);
    for (size_t x = 0; x < w; x++) out[x] = front ? in[x] << 8 | in[x] >> 24 : in[x] >> 8 | in[x] << 24;
  }
}
@implementation SIMCGBitmapContext
- (void)show { if (_alphaLeads && _data) Turn(sr_context_pixels(_c), _data, _w, _h, _stride, true); }
- (void)dealloc {
  if (!_owned) [self show];
  sr_release(_c); _c = NULL;  // before the pixels it draws on
  if (_owned) free(_data);
  if (_release) _release(_info, _data);
}
@end
static SIMCGBitmapContext *Bitmap(CGContextRef c) {
  id o = Retain(c);
  return [o isKindOfClass:[SIMCGBitmapContext class]] ? o : nil;
}
CGContextRef CGBitmapContextCreateWithData(void *data, size_t w, size_t h, size_t bpc, size_t stride, CGColorSpaceRef s, uint32_t info,
                                           CGBitmapContextReleaseDataCallback release, void *releaseInfo) {
  SrPixelFormat f; bool straight, alphaLeads;
  size_t bpp = (info & kCGBitmapAlphaInfoMask) == kCGImageAlphaOnly || CGColorSpaceGetNumberOfComponents(s) == 1 ? 8 : 32;
  if (!w || !h || w > 32767 || h > 32767 || !Format(bpc, bpp, s, info, &f, &straight, &alphaLeads) || straight) return NULL;
  if (!stride && !data) stride = (w * bpp / 8 + 63) & ~(size_t)63;
  if (stride < w * bpp / 8) return NULL;
  if (alphaLeads && stride % 4) return NULL;
  SrContext *sr = sr_context_create_bitmap_on(alphaLeads ? NULL : data, (int32_t)w, (int32_t)h, (int64_t)stride, IsP3(s) ? f | SR_PIXELS_DISPLAY_P3 : f, 1);
  if (!sr) return NULL;
  if (data && !alphaLeads) sr_context_shares_pixels(sr);
  if (data && alphaLeads) Turn(data, sr_context_pixels(sr), w, h, stride, false);
  sr_context_translate(sr, 0, (double)h);
  sr_context_scale(sr, 1, -1);
  SIMCGBitmapContext *c = [[SIMCGBitmapContext alloc] initTaking:sr];
  c->_flipped = h;
  c->_data = data; c->_w = w; c->_h = h; c->_stride = stride; c->_bpp = bpp; c->_release = release; c->_info = releaseInfo;
  c->_format = info; c->_space = s ? Retain(s) : nil; c->_alphaLeads = alphaLeads;
  return REF(CGContextRef, c);
}
/// UIKit's own image contexts: sRGB, 32 bits, top left origin, k pixels per point.
SIMCGContext *SIMImageContext(size_t w, size_t h, double k, BOOL opaque) {
  static CGColorSpaceRef srgb; static dispatch_once_t once;
  dispatch_once(&once, ^{ srgb = CGColorSpaceCreateWithName(kCGColorSpaceSRGB); });
  uint32_t info = kCGBitmapByteOrder32Little | (opaque ? kCGImageAlphaNoneSkipFirst : kCGImageAlphaPremultipliedFirst);
  SrPixelFormat f; bool straight, alphaLeads;
  if (w > 32767 || h > 32767 || !Format(8, 32, srgb, info, &f, &straight, &alphaLeads)) return [[SIMCGContext alloc] initTaking:sr_context_create_bitmap((int32_t)w, (int32_t)h, k)];
  size_t stride = (w * 4 + 63) & ~(size_t)63;
  SrContext *sr = sr_context_create_bitmap_on(NULL, (int32_t)w, (int32_t)h, (int64_t)stride, f, k);
  if (!sr) return [[SIMCGContext alloc] initTaking:sr_context_create_bitmap((int32_t)w, (int32_t)h, k)];
  SIMCGBitmapContext *c = [[SIMCGBitmapContext alloc] initTaking:sr];
  c->_w = w; c->_h = h; c->_stride = stride; c->_bpp = 32; c->_format = info; c->_space = Retain(srgb);
  return c;
}
CGContextRef CGBitmapContextCreate(void *data, size_t w, size_t h, size_t bpc, size_t stride, CGColorSpaceRef s, uint32_t info) {
  return CGBitmapContextCreateWithData(data, w, h, bpc, stride, s, info, NULL, NULL);
}
void *CGBitmapContextGetData(CGContextRef c) {
  SIMCGBitmapContext *b = Bitmap(c);
  if (!b) return NULL;
  // The context's own are only asked for here, so that most images of it need no copy.
  if (!b->_alphaLeads) return b->_data ?: sr_context_pixels(b->_c);
  if (!b->_data) { b->_data = calloc(b->_h, b->_stride); b->_owned = true; }
  [b show];
  return b->_data;
}
size_t CGBitmapContextGetWidth(CGContextRef c) { SIMCGBitmapContext *b = Bitmap(c); return b ? b->_w : 0; }
size_t CGBitmapContextGetHeight(CGContextRef c) { SIMCGBitmapContext *b = Bitmap(c); return b ? b->_h : 0; }
size_t CGBitmapContextGetBytesPerRow(CGContextRef c) { SIMCGBitmapContext *b = Bitmap(c); return b ? b->_stride : 0; }
size_t CGBitmapContextGetBitsPerPixel(CGContextRef c) { SIMCGBitmapContext *b = Bitmap(c); return b ? b->_bpp : 0; }
size_t CGBitmapContextGetBitsPerComponent(CGContextRef c) { return Bitmap(c) ? 8 : 0; }
CGColorSpaceRef CGBitmapContextGetColorSpace(CGContextRef c) { SIMCGBitmapContext *b = Bitmap(c); return b ? (__bridge CGColorSpaceRef)b->_space : NULL; }
CGBitmapInfo CGBitmapContextGetBitmapInfo(CGContextRef c) { SIMCGBitmapContext *b = Bitmap(c); return b ? b->_format : 0; }
CGImageAlphaInfo CGBitmapContextGetAlphaInfo(CGContextRef c) { return (CGImageAlphaInfo)(CGBitmapContextGetBitmapInfo(c) & kCGBitmapAlphaInfoMask); }
CGImageRef CGBitmapContextCreateImage(CGContextRef c) {
  if (!Bitmap(c)) return NULL;
  CGImageRef i = Image(sr_context_copy_image(SIMContext(c)));
  CGImageAlphaInfo a = CGBitmapContextGetAlphaInfo(c);
  if (i && (a == kCGImageAlphaNone || a == kCGImageAlphaNoneSkipLast || a == kCGImageAlphaNoneSkipFirst)) ((__bridge SIMCGImage *)(void *)i)->_opaque = YES;
  return i;
}
CGContextRef CGContextRetain(CGContextRef c) { return c ? REF(CGContextRef, Retain(c)) : NULL; }
void CGContextRelease(CGContextRef c) { Release(c); }

#pragma mark Drawing

void CGContextSetInterpolationQuality(CGContextRef c, CGInterpolationQuality q) {
  sr_context_set_image_filter(SIMContext(c), q == kCGInterpolationNone ? SR_FILTER_NONE : q == kCGInterpolationHigh ? SR_FILTER_HIGH : SR_FILTER_LINEAR);
}
void CGContextSetShouldAntialias(CGContextRef c, bool yes) { sr_context_set_antialias(SIMContext(c), yes); }
void CGContextSetAllowsAntialiasing(CGContextRef c, bool yes) { sr_context_set_antialias(SIMContext(c), yes); }
void CGContextSetShouldSmoothFonts(CGContextRef c, bool yes) {}
void CGContextSetAllowsFontSmoothing(CGContextRef c, bool yes) {}
void CGContextSetAllowsFontSubpixelPositioning(CGContextRef c, bool yes) {}
void CGContextSetShouldSubpixelPositionFonts(CGContextRef c, bool yes) {}
void CGContextSetAllowsFontSubpixelQuantization(CGContextRef c, bool yes) {}
void CGContextSetShouldSubpixelQuantizeFonts(CGContextRef c, bool yes) {}
CGRect CGContextGetClipBoundingBox(CGContextRef c) {
  SrRect r = sr_context_get_clip_bounds(SIMContext(c));
  CGRect b = CGRectMake(r.origin.x, r.origin.y, r.size.width, r.size.height);
  // The renderer adds a pixel on each side for soft edges.
  CGAffineTransform t = CGContextGetCTM(c);
  CGFloat x = hypot(t.a, t.b), y = hypot(t.c, t.d);
  if (x > 0 && y > 0 && b.size.width > 2 / x && b.size.height > 2 / y) b = CGRectInset(b, 1 / x, 1 / y);
  return b;
}
void CGContextStrokeLineSegments(CGContextRef c, const CGPoint *p, size_t n) {
  CGContextBeginPath(c);
  for (size_t i = 0; i + 1 < n; i += 2) { CGContextMoveToPoint(c, p[i].x, p[i].y); CGContextAddLineToPoint(c, p[i + 1].x, p[i + 1].y); }
  CGContextStrokePath(c);
}
void CGContextBeginTransparencyLayer(CGContextRef c, NSDictionary *info) { sr_context_begin_layer(SIMContext(c)); }
void CGContextEndTransparencyLayer(CGContextRef c) { sr_context_end_layer(SIMContext(c)); }
CGPathRef CGPathCreateCopyByTransformingPath(CGPathRef p, const CGAffineTransform *m) {
  if (!p) return NULL;
  if (!m) return CGPathCreateCopy(p);
  return REF(CGPathRef, [[SIMCGPath alloc] initTaking:sr_path_copy_transformed(SIMPath(p), (SrAffine){m->a, m->b, m->c, m->d, m->tx, m->ty})]);
}
CGPathRef CGPathCreateCopyByStrokingPath(CGPathRef p, const CGAffineTransform *m, CGFloat width, CGLineCap cap, CGLineJoin join, CGFloat miter) {
  if (!p) return NULL;
  CGPathRef moved = CGPathCreateCopyByTransformingPath(p, m);
  SrPath *s = sr_path_copy_stroked(SIMPath(moved), width, (SrLineCap)cap, (SrLineJoin)join, miter);
  CGPathRelease(moved);
  return s ? REF(CGPathRef, [[SIMCGPath alloc] initTaking:s]) : NULL;
}
CGPathRef CGPathCreateCopyByDashingPath(CGPathRef p, const CGAffineTransform *m, CGFloat phase, const CGFloat *lengths, size_t count) {
  if (!p) return NULL;
  CGPathRef moved = CGPathCreateCopyByTransformingPath(p, m);
  SrPath *s = sr_path_copy_dashed(SIMPath(moved), phase, lengths, (int32_t)count);
  CGPathRelease(moved);
  return s ? REF(CGPathRef, [[SIMCGPath alloc] initTaking:s]) : NULL;
}
static CGPathRef Combined(CGPathRef p, CGPathRef other, SrPathOp op, bool evenOdd) {
  if (!p || !other) return p ? CGPathCreateCopy(p) : NULL;
  return REF(CGPathRef, [[SIMCGPath alloc] initTaking:sr_path_copy_op_rule(SIMPath(p), SIMPath(other), op, evenOdd) ?: sr_path_create()]);
}
CGPathRef CGPathCreateCopyByUnioningPath(CGPathRef p, CGPathRef q, bool evenOdd) { return Combined(p, q, SR_OP_UNION, evenOdd); }
CGPathRef CGPathCreateCopyByIntersectingPath(CGPathRef p, CGPathRef q, bool evenOdd) { return Combined(p, q, SR_OP_INTERSECT, evenOdd); }
CGPathRef CGPathCreateCopyBySubtractingPath(CGPathRef p, CGPathRef q, bool evenOdd) { return Combined(p, q, SR_OP_SUBTRACT, evenOdd); }
CGPathRef CGPathCreateCopyBySymmetricDifferenceOfPath(CGPathRef p, CGPathRef q, bool evenOdd) { return Combined(p, q, SR_OP_XOR, evenOdd); }

@interface SIMCGGradient : NSObject { @public SrColor *_colors; double *_at; int32_t _n; }
@end
@implementation SIMCGGradient
- (void)dealloc { free(_colors); free(_at); }
@end
static CGGradientRef Gradient(size_t n, const CGFloat *at, SrColor (^color)(size_t)) {
  if (!n) return NULL;
  if (n == 1) return Gradient(2, NULL, ^(size_t i) { return color(0); });  // one colour all the way
  SIMCGGradient *g = [SIMCGGradient new];
  g->_n = (int32_t)n; g->_colors = malloc(n * sizeof(SrColor));
  for (size_t i = 0; i < n; i++) g->_colors[i] = color(i);
  if (at) { g->_at = malloc(n * sizeof(double)); for (size_t i = 0; i < n; i++) g->_at[i] = at[i]; }
  // The stops may come in any order; the renderer wants them ascending.
  for (size_t i = 1; at && i < n; i++)
    for (size_t k = i; k && g->_at[k] < g->_at[k - 1]; k--) {
      double t = g->_at[k]; g->_at[k] = g->_at[k - 1]; g->_at[k - 1] = t;
      SrColor c = g->_colors[k]; g->_colors[k] = g->_colors[k - 1]; g->_colors[k - 1] = c;
    }
  return REF(CGGradientRef, g);
}
CGGradientRef CGGradientCreateWithColors(CGColorSpaceRef s, NSArray *colors, const CGFloat *at) {
  return Gradient(colors.count, at, ^(size_t i) { return SIMColor((__bridge CGColorRef)colors[i]); });
}
CGGradientRef CGGradientCreateWithColorComponents(CGColorSpaceRef s, const CGFloat *k, const CGFloat *at, size_t n) {
  bool gray = CGColorSpaceGetNumberOfComponents(s) == 1;
  return Gradient(n, at, ^(size_t i) {
    const CGFloat *q = k + i * (gray ? 2 : 4);
    return gray ? sr_rgba(q[0], q[0], q[0], q[1]) : sr_rgba(q[0], q[1], q[2], q[3]);
  });
}
CGGradientRef CGGradientRetain(CGGradientRef g) { return g ? REF(CGGradientRef, Retain(g)) : NULL; }
void CGGradientRelease(CGGradientRef g) { Release(g); }
static void Fill(CGContextRef c, CGGradientRef ref, SrGradientType type, CGPoint a, CGFloat r0, CGPoint b, CGFloat r1, uint32_t options) {
  if (!c || !ref) return;
  SIMCGGradient *g = Retain(ref);
  sr_context_draw_gradient(SIMContext(c), type, g->_colors, g->_at, g->_n, SIMPoint(a), r0, SIMPoint(b), r1, options);
}
void CGContextDrawLinearGradient(CGContextRef c, CGGradientRef g, CGPoint a, CGPoint b, CGGradientDrawingOptions o) { Fill(c, g, SR_GRADIENT_LINEAR, a, 0, b, 0, o); }
void CGContextDrawRadialGradient(CGContextRef c, CGGradientRef g, CGPoint a, CGFloat r0, CGPoint b, CGFloat r1, CGGradientDrawingOptions o) {
  Fill(c, g, SR_GRADIENT_RADIAL, a, r0, b, r1, o);
}
void CGContextDrawConicGradient(CGContextRef c, CGGradientRef g, CGPoint center, CGFloat angle) { Fill(c, g, SR_GRADIENT_CONIC, center, angle, center, 0, 0); }

#pragma mark For compiler/overlay/CoreGraphics, which gives Swift code CGFont, CGPDFDocument and what CoreText and ImageIO need

/// Keeps the image.
CGImageRef SIMImageMake(SrImage *i, BOOL opaque) {
  if (!i) return NULL;
  sr_retain(i);
  SIMCGImage *image = [[SIMCGImage alloc] initTaking:i];
  image->_opaque = opaque;
  return REF(CGImageRef, image);
}
/// Takes over the renderer's context.
CGContextRef SIMContextMake(SrContext *c) { return c ? REF(CGContextRef, [[SIMCGContext alloc] initTaking:c]) : NULL; }
/// Goes on with an empty page of a PDF, which it takes over. The y axis points up from the page's lower edge.
void SIMContextTurnPage(CGContextRef c, SrContext *page, CGFloat x, CGFloat y, CGFloat width, CGFloat height) {
  SIMCGContext *o = Retain(c);
  sr_release(o->_c); o->_c = page;
  o->_paints = nil; o->_savedPaints = nil; o->_path = (__bridge_transfer SIMCGPath *)(void *)CGPathCreateMutable();
  o->_text = CGAffineTransformIdentity; o->_textModes = [NSMutableArray arrayWithObject:@(kCGTextFill)]; o->_flipped = height;
  sr_context_concat(page, (SrAffine){1, 0, 0, -1, -x, y + height});
}
/// Takes over the path.
CGPathRef SIMPathMake(SrPath *p) { return p ? REF(CGPathRef, [[SIMCGPath alloc] initTaking:p]) : NULL; }
