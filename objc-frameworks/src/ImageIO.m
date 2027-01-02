// ImageIO on top of the renderer's image files. See ImageIO.h.
#import <ImageIO/ImageIO.h>
#import "SIMBridge.h"

#define NAME(k, v) const CFStringRef k = (__bridge const CFStringRef)@v;
#define SAME(k) NAME(k, #k)
SAME(kCGImageSourceTypeIdentifierHint) SAME(kCGImageSourceShouldCache) SAME(kCGImageSourceShouldCacheImmediately) SAME(kCGImageSourceShouldAllowFloat)
SAME(kCGImageSourceCreateThumbnailFromImageIfAbsent) SAME(kCGImageSourceCreateThumbnailFromImageAlways) SAME(kCGImageSourceThumbnailMaxPixelSize)
SAME(kCGImageSourceCreateThumbnailWithTransform) SAME(kCGImageSourceSubsampleFactor)
SAME(kCGImageDestinationLossyCompressionQuality) SAME(kCGImageDestinationBackgroundColor) SAME(kCGImageDestinationImageMaxPixelSize) SAME(kCGImageDestinationEmbedThumbnail)
NAME(kCGImagePropertyFileSize, "FileSize") NAME(kCGImagePropertyPixelWidth, "PixelWidth") NAME(kCGImagePropertyPixelHeight, "PixelHeight")
NAME(kCGImagePropertyDPIWidth, "DPIWidth") NAME(kCGImagePropertyDPIHeight, "DPIHeight") NAME(kCGImagePropertyDepth, "Depth")
NAME(kCGImagePropertyOrientation, "Orientation") NAME(kCGImagePropertyHasAlpha, "HasAlpha") NAME(kCGImagePropertyColorModel, "ColorModel")
NAME(kCGImagePropertyColorModelRGB, "RGB") NAME(kCGImagePropertyColorModelGray, "Gray") NAME(kCGImagePropertyProfileName, "ProfileName")
NAME(kCGImagePropertyJFIFVersion, "JFIFVersion") NAME(kCGImagePropertyJFIFXDensity, "XDensity") NAME(kCGImagePropertyJFIFYDensity, "YDensity") NAME(kCGImagePropertyJFIFDensityUnit, "DensityUnit") NAME(kCGImagePropertyJFIFIsProgressive, "IsProgressive")
NAME(kCGImagePropertyTIFFDictionary, "{TIFF}") NAME(kCGImagePropertyGIFDictionary, "{GIF}") NAME(kCGImagePropertyJFIFDictionary, "{JFIF}")
NAME(kCGImagePropertyExifDictionary, "{Exif}") NAME(kCGImagePropertyPNGDictionary, "{PNG}") NAME(kCGImagePropertyIPTCDictionary, "{IPTC}")
NAME(kCGImagePropertyGPSDictionary, "{GPS}") NAME(kCGImagePropertyMakerAppleDictionary, "{MakerApple}") NAME(kCGImagePropertyHEICSDictionary, "{HEICS}")
NAME(kCGImagePropertyWebPDictionary, "{WebP}")
NAME(kCGImagePropertyGIFLoopCount, "LoopCount") NAME(kCGImagePropertyGIFDelayTime, "DelayTime") NAME(kCGImagePropertyGIFUnclampedDelayTime, "UnclampedDelayTime")
NAME(kCGImagePropertyGIFHasGlobalColorMap, "HasGlobalColorMap")
NAME(kCGImagePropertyAPNGLoopCount, "LoopCount") NAME(kCGImagePropertyAPNGDelayTime, "DelayTime") NAME(kCGImagePropertyAPNGUnclampedDelayTime, "UnclampedDelayTime")
NAME(kCGImagePropertyAPNGFrameInfoArray, "FrameInfo")
NAME(kCGImagePropertyHEICSLoopCount, "LoopCount") NAME(kCGImagePropertyHEICSDelayTime, "DelayTime") NAME(kCGImagePropertyHEICSUnclampedDelayTime, "UnclampedDelayTime")
NAME(kCGImagePropertyWebPLoopCount, "LoopCount") NAME(kCGImagePropertyWebPDelayTime, "DelayTime") NAME(kCGImagePropertyWebPUnclampedDelayTime, "UnclampedDelayTime")
NAME(kCGImagePropertyPNGInterlaceType, "InterlaceType") NAME(kCGImagePropertyTIFFOrientation, "Orientation")
NAME(kCGImagePropertyTIFFTileWidth, "TileWidth") NAME(kCGImagePropertyTIFFTileLength, "TileLength")
#define KEY(k) ((__bridge NSString *)k)
#define TAKE(T, ...) ((__bridge_retained T)(__VA_ARGS__))
enum { TypeSource = 110, TypeDestination };

static NSString *const kTypes[] = {nil, @"public.png", @"public.jpeg", @"org.webmproject.webp", @"com.compuserve.gif", @"public.heic", @"public.avif", @"public.tiff", @"com.microsoft.bmp", @"com.microsoft.ico"};  // by SrImageFormat

static id Option(CFDictionaryRef o, CFStringRef key) { return ((__bridge NSDictionary *)o)[KEY(key)]; }
static BOOL Yes(id v) { return [v isKindOfClass:NSNumber.class] && [v boolValue]; }
static double Number(id v, double other) { return [v isKindOfClass:NSNumber.class] ? [v doubleValue] : other; }
static CGImageRef Take(SrImage *i) { return i ? TAKE(CGImageRef, [[SIMCGImage alloc] initTaking:i]) : NULL; }

#pragma mark Reading

@interface SIMImageSource : NSObject { @public SrImageFile *_file; size_t _size; BOOL _final; }
@end
@implementation SIMImageSource
SIM_TYPE_ID(TypeSource)
- (void)dealloc { sr_release(_file); }
@end
// The caller owns the file, so another thread may update the source meanwhile.
static SrImageFile *File(CGImageSourceRef s) {
  SIMImageSource *o = (__bridge SIMImageSource *)(void *)s;
  if (!o) return NULL;
  @synchronized(o) { return sr_retain(o->_file); }
}
CGImageSourceRef CGImageSourceCreateIncremental(CFDictionaryRef options) { return TAKE(CGImageSourceRef, [SIMImageSource new]); }
void CGImageSourceUpdateData(CGImageSourceRef s, CFDataRef data, bool final) {
  SIMImageSource *o = (__bridge SIMImageSource *)(void *)s;
  NSData *d = (__bridge NSData *)data;
  if (!o) return;
  SrImageFile *f = sr_image_file_open(d.bytes, d.length);
  @synchronized(o) { sr_release(o->_file); o->_file = f; o->_size = d.length; o->_final = final; }
}
void CGImageSourceUpdateDataProvider(CGImageSourceRef s, CGDataProviderRef p, bool final) {
  NSData *d = CGDataProviderCopyNSData(p);
  CGImageSourceUpdateData(s, (__bridge CFDataRef)d, final);
}
CGImageSourceRef CGImageSourceCreateWithData(CFDataRef data, CFDictionaryRef options) {
  if (!data) return NULL;
  CGImageSourceRef s = CGImageSourceCreateIncremental(options);
  CGImageSourceUpdateData(s, data, true);
  return s;
}
CGImageSourceRef CGImageSourceCreateWithURL(CFURLRef url, CFDictionaryRef options) {
  NSURL *u = (__bridge NSURL *)url;
  NSData *d = u ? [NSData dataWithContentsOfURL:u] : nil;
  return d ? CGImageSourceCreateWithData((__bridge CFDataRef)d, options) : NULL;
}
CGImageSourceRef CGImageSourceCreateWithDataProvider(CGDataProviderRef p, CFDictionaryRef options) {
  NSData *d = CGDataProviderCopyNSData(p);
  return d ? CGImageSourceCreateWithData((__bridge CFDataRef)d, options) : NULL;
}

CFStringRef CGImageSourceGetType(CGImageSourceRef s) {
  SrImageFile *f = File(s);
  SrImageFormat k = sr_image_file_format(f);
  sr_release(f);
  return (__bridge CFStringRef)kTypes[k];
}
size_t CGImageSourceGetCount(CGImageSourceRef s) {
  SrImageFile *f = File(s);
  int n = sr_image_file_frame_count(f);
  sr_release(f);
  return (size_t)n;
}
size_t CGImageSourceGetPrimaryImageIndex(CGImageSourceRef s) { return 0; }
CGImageSourceStatus CGImageSourceGetStatus(CGImageSourceRef s) {
  SIMImageSource *o = (__bridge SIMImageSource *)(void *)s;
  if (!o) return kCGImageStatusInvalidData;
  @synchronized(o) {
    if (!o->_file) return o->_final ? kCGImageStatusUnknownType : kCGImageStatusReadingHeader;
    if (sr_image_file_is_complete(o->_file)) return kCGImageStatusComplete;
    return o->_final ? kCGImageStatusUnexpectedEOF : kCGImageStatusIncomplete;
  }
}
CGImageSourceStatus CGImageSourceGetStatusAtIndex(CGImageSourceRef s, size_t i) {
  size_t n = CGImageSourceGetCount(s);
  CGImageSourceStatus all = CGImageSourceGetStatus(s);
  if (i + 1 < n) return kCGImageStatusComplete;  // a later frame has begun
  return i < n || all != kCGImageStatusComplete ? all : kCGImageStatusInvalidData;
}

static CFStringRef Animation(const SrImageFile *file) {
  SrImageFormat f = sr_image_file_format(file);
  return f == SR_IMAGE_GIF ? kCGImagePropertyGIFDictionary : f == SR_IMAGE_WEBP ? kCGImagePropertyWebPDictionary : f == SR_IMAGE_PNG && sr_image_file_loop_count(file) >= 0 ? kCGImagePropertyPNGDictionary : NULL;
}
CFDictionaryRef CGImageSourceCopyProperties(CGImageSourceRef s, CFDictionaryRef options) {
  SrImageFile *f = File(s);
  if (!f) return NULL;
  NSMutableDictionary *d = [NSMutableDictionary dictionaryWithObject:@(((__bridge SIMImageSource *)(void *)s)->_size) forKey:KEY(kCGImagePropertyFileSize)];
  CFStringRef kind = Animation(f);
  int loops = sr_image_file_loop_count(f);
  if (kind && loops >= 0) d[KEY(kind)] = @{KEY(kCGImagePropertyGIFLoopCount) : @(loops)};
  sr_release(f);
  return TAKE(CFDictionaryRef, [d copy]);
}
CFDictionaryRef CGImageSourceCopyPropertiesAtIndex(CGImageSourceRef s, size_t i, CFDictionaryRef options) {
  SrImageFile *f = File(s);
  if (!f || i >= (size_t)sr_image_file_frame_count(f)) { sr_release(f); return NULL; }
  NSMutableDictionary *d = [@{
    KEY(kCGImagePropertyPixelWidth) : @(sr_image_file_frame_width(f, (int)i)), KEY(kCGImagePropertyPixelHeight) : @(sr_image_file_frame_height(f, (int)i)),
    KEY(kCGImagePropertyDepth) : @8, KEY(kCGImagePropertyColorModel) : KEY(kCGImagePropertyColorModelRGB),
    KEY(kCGImagePropertyHasAlpha) : @(sr_image_file_has_alpha(f)),
  } mutableCopy];
  int turned = sr_image_file_orientation(f);
  if (turned > 1) {
    d[KEY(kCGImagePropertyOrientation)] = @(turned);
    d[KEY(kCGImagePropertyTIFFDictionary)] = @{KEY(kCGImagePropertyTIFFOrientation) : @(turned)};
  }
  CFStringRef kind = Animation(f);
  if (kind) {
    // Files often ask for no delay at all, which every viewer plays at ten frames a second.
    double wait = sr_image_file_frame_duration(f, (int)i);
    d[KEY(kind)] = @{KEY(kCGImagePropertyGIFUnclampedDelayTime) : @(wait), KEY(kCGImagePropertyGIFDelayTime) : @(wait < 0.0195 ? 0.1 : wait)};
  }
  sr_release(f);
  return TAKE(CFDictionaryRef, [d copy]);
}

CGImageRef CGImageSourceCreateImageAtIndex(CGImageSourceRef s, size_t i, CFDictionaryRef options) {
  SrImageFile *f = File(s);
  if (!f || i > INT32_MAX) { sr_release(f); return NULL; }
  int w = sr_image_file_frame_width(f, (int)i), h = sr_image_file_frame_height(f, (int)i);
  double factor = Number(Option(options, kCGImageSourceSubsampleFactor), 1);
  SrImage *image = sr_image_file_copy_frame(f, (int)i, factor > 1 ? (int)ceil((w > h ? w : h) / factor) : 0);
  sr_release(f);
  return Take(image);
}
CGImageRef CGImageSourceCreateThumbnailAtIndex(CGImageSourceRef s, size_t i, CFDictionaryRef options) {
  if (!Yes(Option(options, kCGImageSourceCreateThumbnailFromImageAlways)) && !Yes(Option(options, kCGImageSourceCreateThumbnailFromImageIfAbsent))) return NULL;
  SrImageFile *f = File(s);
  if (!f || i > INT32_MAX) { sr_release(f); return NULL; }
  double most = Number(Option(options, kCGImageSourceThumbnailMaxPixelSize), 0);
  SrImage *image = sr_image_file_copy_frame(f, (int)i, most >= 1 ? (int)fmin(most, INT32_MAX) : 0);
  if (image && Yes(Option(options, kCGImageSourceCreateThumbnailWithTransform))) {
    SrImage *up = sr_image_copy_upright(image, sr_image_file_orientation(f));
    if (up) { sr_release(image); image = up; }
  }
  sr_release(f);
  return Take(image);
}
void CGImageSourceRemoveCacheAtIndex(CGImageSourceRef s, size_t i) {}
CFArrayRef CGImageSourceCopyTypeIdentifiers(void) { return TAKE(CFArrayRef, @[ kTypes[1], kTypes[2], kTypes[3], kTypes[4], kTypes[SR_IMAGE_HEIC], kTypes[SR_IMAGE_AVIF], kTypes[SR_IMAGE_TIFF], kTypes[SR_IMAGE_BMP], kTypes[SR_IMAGE_ICO] ]); }
CFTypeID CGImageSourceGetTypeID(void) { return TypeSource; }

#pragma mark Writing

@interface SIMImageDestination : NSObject { @public
  NSMutableData *_data; NSURL *_url; SrImageFormat _format; size_t _count; NSDictionary *_all; NSMutableArray *_images; NSMutableArray<NSDictionary *> *_each; BOOL _done; }
@end
@implementation SIMImageDestination
SIM_TYPE_ID(TypeDestination)
@end
static SIMImageDestination *Dest(CGImageDestinationRef d) { return (__bridge SIMImageDestination *)(void *)d; }
static const SrImageFormat kWritten[] = {SR_IMAGE_PNG, SR_IMAGE_JPEG, SR_IMAGE_GIF, SR_IMAGE_TIFF, SR_IMAGE_HEIC, SR_IMAGE_AVIF};
static CGImageDestinationRef Make(CFStringRef type, size_t count, NSMutableData *data, NSURL *url) {
  NSString *t = (__bridge NSString *)type;
  SrImageFormat f = SR_IMAGE_UNKNOWN;
  for (size_t i = 0; i < sizeof kWritten / sizeof *kWritten; i++) if ([t isEqualToString:kTypes[kWritten[i]]]) f = kWritten[i];
  if (!f || !count || (!data && !url)) return NULL;
  SIMImageDestination *d = [SIMImageDestination new];
  d->_data = data; d->_url = url; d->_format = f; d->_count = count; d->_images = [NSMutableArray array]; d->_each = [NSMutableArray array];
  return TAKE(CGImageDestinationRef, d);
}
CGImageDestinationRef CGImageDestinationCreateWithData(CFMutableDataRef data, CFStringRef type, size_t count, CFDictionaryRef options) {
  return Make(type, count, (__bridge NSMutableData *)data, nil);
}
CGImageDestinationRef CGImageDestinationCreateWithURL(CFURLRef url, CFStringRef type, size_t count, CFDictionaryRef options) {
  return Make(type, count, nil, (__bridge NSURL *)url);
}
void CGImageDestinationSetProperties(CGImageDestinationRef d, CFDictionaryRef p) { if (d) Dest(d)->_all = [(__bridge NSDictionary *)p copy]; }
void CGImageDestinationAddImage(CGImageDestinationRef d, CGImageRef image, CFDictionaryRef p) {
  if (!d || !image || Dest(d)->_images.count >= Dest(d)->_count) return;
  [Dest(d)->_images addObject:(__bridge id)image];
  [Dest(d)->_each addObject:[(__bridge NSDictionary *)p copy] ?: @{}];
}
void CGImageDestinationAddImageFromSource(CGImageDestinationRef d, CGImageSourceRef s, size_t i, CFDictionaryRef p) {
  CGImageRef image = CGImageSourceCreateImageAtIndex(s, i, NULL);
  if (!image) return;
  // What the source says about the image comes along, unless `p` says otherwise.
  NSMutableDictionary *all = [(__bridge_transfer NSDictionary *)CGImageSourceCopyPropertiesAtIndex(s, i, NULL) mutableCopy];
  [all addEntriesFromDictionary:(__bridge NSDictionary *)p ?: @{}];
  CGImageDestinationAddImage(d, image, (__bridge CFDictionaryRef)all);
  CGImageRelease(image);
}
static void Append(void *user, const void *bytes, size_t n) { [(__bridge NSMutableData *)user appendBytes:bytes length:n]; }
// `image` on the background colour, no larger than asked. +1.
static SrImage *Prepared(CGImageRef image, NSDictionary *p, bool opaque) {
  size_t w = CGImageGetWidth(image), h = CGImageGetHeight(image);
  double most = Number(p[KEY(kCGImageDestinationImageMaxPixelSize)], 0), k = most >= 1 && most < (w > h ? w : h) ? most / (w > h ? w : h) : 1;
  id back = p[KEY(kCGImageDestinationBackgroundColor)];
  if (k == 1 && !opaque) return sr_retain(SIMImage(image));
  w = (size_t)fmax(1, round(w * k)); h = (size_t)fmax(1, round(h * k));
  CGColorSpaceRef s = CGColorSpaceCreateDeviceRGB();
  CGContextRef c = CGBitmapContextCreate(NULL, w, h, 8, 0, s, kCGImageAlphaPremultipliedLast);
  CGColorSpaceRelease(s);
  if (!c) return NULL;
  CGRect all = CGRectMake(0, 0, w, h);
  if (opaque) {
    if (back) CGContextSetFillColorWithColor(c, (__bridge CGColorRef)back); else CGContextSetRGBFillColor(c, 1, 1, 1, 1);
    CGContextFillRect(c, all);
  }
  CGContextSetInterpolationQuality(c, kCGInterpolationHigh);
  CGContextDrawImage(c, all, image);
  CGImageRef out = CGBitmapContextCreateImage(c);
  SrImage *r = sr_retain(SIMImage(out));
  CGImageRelease(out); CGContextRelease(c);
  return r;
}
bool CGImageDestinationFinalize(CGImageDestinationRef ref) {
  SIMImageDestination *d = Dest(ref);
  if (!d || d->_done || d->_images.count < d->_count) return false;
  d->_done = YES;
  NSMutableData *out = [NSMutableData data];
  bool ok = false;
  NSMutableDictionary *p = [NSMutableDictionary dictionaryWithDictionary:d->_all ?: @{}];
  int turned = (int)Number(d->_each[0][KEY(kCGImagePropertyOrientation)], Number(p[KEY(kCGImagePropertyOrientation)], 1));
  if (d->_format == SR_IMAGE_GIF || d->_format == SR_IMAGE_TIFF || (d->_format == SR_IMAGE_PNG && d->_count > 1)) {
    int n = (int)d->_images.count;
    SrImage **images = calloc(n, sizeof *images);
    double *waits = calloc(n, sizeof *waits);
    for (int i = 0; i < n; i++) {
      NSMutableDictionary *own = [p mutableCopy];
      [own addEntriesFromDictionary:d->_each[i]];
      images[i] = Prepared((__bridge CGImageRef)d->_images[i], own, false);
      NSDictionary *each = d->_each[i], *g = each[KEY(kCGImagePropertyGIFDictionary)], *w = each[KEY(kCGImagePropertyWebPDictionary)], *m = each[KEY(kCGImagePropertyPNGDictionary)];
      g = d->_format == SR_IMAGE_PNG ? m ?: g ?: w : g ?: w ?: m;
      waits[i] = Number(g[KEY(kCGImagePropertyGIFUnclampedDelayTime)], Number(g[KEY(kCGImagePropertyGIFDelayTime)], 0));
    }
    const SrImage *const *all = (const SrImage *const *)images;
    int loops = (int)Number(p[KEY((d->_format == SR_IMAGE_PNG ? kCGImagePropertyPNGDictionary : kCGImagePropertyGIFDictionary))][KEY(kCGImagePropertyGIFLoopCount)], -1);
    ok = d->_format == SR_IMAGE_TIFF ? sr_tiff_encode(all, n, turned, Append, (__bridge void *)out)
       : d->_format == SR_IMAGE_PNG ? sr_apng_encode(all, waits, n, loops, Append, (__bridge void *)out)
       : sr_gif_encode(all, waits, n, loops, Append, (__bridge void *)out);
    for (int i = 0; i < n; i++) sr_release(images[i]);
    free(images); free(waits);
  } else {
    [p addEntriesFromDictionary:d->_each[0]];
    bool jpeg = d->_format == SR_IMAGE_JPEG;
    SrImage *image = Prepared((__bridge CGImageRef)d->_images[0], p, jpeg);
    double q = fmin(fmax(Number(p[KEY(kCGImageDestinationLossyCompressionQuality)], 0.8), 0), 1);
    bool avif = d->_format == SR_IMAGE_AVIF, heif = avif || d->_format == SR_IMAGE_HEIC;
    ok = image && (heif ? sr_heif_encode(image, avif, q, turned, Append, (__bridge void *)out) : sr_image_encode(image, jpeg ? q : -1, Append, (__bridge void *)out));
    sr_release(image);
    if (ok && jpeg && turned > 1 && turned <= 8) {
      // An Exif block with nothing but the orientation, right after the two bytes that start the file.
      uint8_t exif[] = {0xFF, 0xE1, 0, 34, 'E', 'x', 'i', 'f', 0, 0, 'M', 'M', 0, 42, 0, 0, 0, 8, 0, 1, 0x01, 0x12, 0, 3, 0, 0, 0, 1, 0, (uint8_t)turned, 0, 0, 0, 0, 0, 0};
      [out replaceBytesInRange:NSMakeRange(2, 0) withBytes:exif length:sizeof exif];
    }
  }
  if (!ok) return false;
  if (d->_url) return [out writeToURL:d->_url atomically:YES];
  [d->_data appendData:out];
  return true;
}
CFArrayRef CGImageDestinationCopyTypeIdentifiers(void) { return TAKE(CFArrayRef, @[ kTypes[SR_IMAGE_PNG], kTypes[SR_IMAGE_JPEG], kTypes[SR_IMAGE_GIF], kTypes[SR_IMAGE_TIFF], kTypes[SR_IMAGE_HEIC], kTypes[SR_IMAGE_AVIF] ]); }
CFTypeID CGImageDestinationGetTypeID(void) { return TypeDestination; }

const CFStringRef kCGImageDestinationEncodeRequest = (__bridge CFStringRef)@"kCGImageDestinationEncodeRequest";
const CFStringRef kCGImageDestinationEncodeToSDR = (__bridge CFStringRef)@"kCGImageDestinationEncodeToSDR";
const CFStringRef kCGImageDestinationEncodeToISOHDR = (__bridge CFStringRef)@"kCGImageDestinationEncodeToISOHDR";
const CFStringRef kCGImageDestinationEncodeToISOGainmap = (__bridge CFStringRef)@"kCGImageDestinationEncodeToISOGainmap";
const CFStringRef kCGImageSourceDecodeRequest = (__bridge CFStringRef)@"kCGImageSourceDecodeRequest";
const CFStringRef kCGImageSourceDecodeToSDR = (__bridge CFStringRef)@"kCGImageSourceDecodeToSDR";
const CFStringRef kCGImageSourceDecodeToHDR = (__bridge CFStringRef)@"kCGImageSourceDecodeToHDR";
