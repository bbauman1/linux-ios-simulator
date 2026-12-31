// ImageIO: reading and writing files, properties, thumbnails and files that are still loading.
#import <SIMFoundation.h>
#import <UIKit/UIKit.h>
#import "../../rendering/tests/heic.h"
#import <ImageIO/ImageIO.h>
static int checks, failures;
#define CHECK(c) do { checks++; if (!(c)) { failures++; printf("imageio.m:%d: %s\n", __LINE__, #c); } } while (0)
#define K(k) ((__bridge NSString *)k)
#define CF(T, o) ((__bridge T)(o))

// Red, with the top half blue.
static CGImageRef Picture(int w, int h, double alpha) {
  CGColorSpaceRef s = CGColorSpaceCreateDeviceRGB();
  CGContextRef c = CGBitmapContextCreate(NULL, w, h, 8, 0, s, kCGImageAlphaPremultipliedLast);
  CGContextSetRGBFillColor(c, 1, 0, 0, alpha); CGContextFillRect(c, CGRectMake(0, 0, w, h / 2));
  CGContextSetRGBFillColor(c, 0, 0, 1, 1); CGContextFillRect(c, CGRectMake(0, h / 2, w, h - h / 2));
  CGImageRef i = CGBitmapContextCreateImage(c);
  CGContextRelease(c); CGColorSpaceRelease(s);
  return i;
}
// The pixel at x, y from the top left, as 0xRRGGBBAA.
static uint32_t Pixel(CGImageRef i, int x, int y) {
  NSData *d = (__bridge_transfer NSData *)CGDataProviderCopyData(CGImageGetDataProvider(i));
  const uint8_t *p = (const uint8_t *)d.bytes + y * CGImageGetBytesPerRow(i) + x * 4;
  return (uint32_t)p[0] << 24 | p[1] << 16 | p[2] << 8 | p[3];
}
static bool Near(uint32_t a, uint32_t b) { for (int k = 0; k < 32; k += 8) if (abs((int)(a >> k & 255) - (int)(b >> k & 255)) > 6) return false; return true; }
static NSData *Write(NSString *type, NSArray *images, NSArray *each, NSDictionary *all) {
  NSMutableData *out = [NSMutableData data];
  CGImageDestinationRef d = CGImageDestinationCreateWithData(CF(CFMutableDataRef, out), CF(CFStringRef, type), images.count, NULL);
  if (!d) return nil;
  CGImageDestinationSetProperties(d, CF(CFDictionaryRef, all));
  for (NSUInteger i = 0; i < images.count; i++) CGImageDestinationAddImage(d, CF(CGImageRef, images[i]), CF(CFDictionaryRef, each[i]));
  bool ok = CGImageDestinationFinalize(d);
  CFRelease(d);
  return ok ? out : nil;
}
static NSDictionary *Properties(CGImageSourceRef s, size_t i) { return (__bridge_transfer NSDictionary *)CGImageSourceCopyPropertiesAtIndex(s, i, NULL); }

int main(void) {
  @autoreleasepool {
    id solid = (__bridge_transfer id)Picture(40, 20, 1), faint = (__bridge_transfer id)Picture(40, 20, 0);
    // PNG
    NSData *png = Write(@"public.png", @[ faint ], @[ @{} ], nil);
    CGImageSourceRef s = CGImageSourceCreateWithData(CF(CFDataRef, png), NULL);
    CHECK([(__bridge NSString *)CGImageSourceGetType(s) isEqualToString:@"public.png"] && CGImageSourceGetCount(s) == 1 && CGImageSourceGetStatus(s) == kCGImageStatusComplete);
    CGImageRef i = CGImageSourceCreateImageAtIndex(s, 0, NULL);
    CHECK(Pixel(i, 5, 2) == 0x0000FFFF && Pixel(i, 5, 15) == 0);
    CGImageRelease(i);
    CHECK(!CGImageSourceCreateImageAtIndex(s, 1, NULL) && !CGImageSourceCopyPropertiesAtIndex(s, 1, NULL));
    NSDictionary *p = Properties(s, 0);
    CHECK([p[K(kCGImagePropertyPixelWidth)] intValue] == 40 && [p[K(kCGImagePropertyPixelHeight)] intValue] == 20 && [p[K(kCGImagePropertyHasAlpha)] boolValue] && !p[K(kCGImagePropertyOrientation)]);
    CHECK(CFGetTypeID(s) == CGImageSourceGetTypeID());
    CFRelease(s);

    // JPEG, lying on its side
    NSDictionary *side = @{K(kCGImagePropertyOrientation) : @6, K(kCGImageDestinationLossyCompressionQuality) : @0.95};
    NSData *jpeg = Write(@"public.jpeg", @[ faint ], @[ side ], nil), *rough = Write(@"public.jpeg", @[ solid ], @[ @{} ], @{K(kCGImageDestinationLossyCompressionQuality) : @0.05});
    CHECK(rough.length < jpeg.length);
    s = CGImageSourceCreateWithData(CF(CFDataRef, jpeg), NULL);
    CHECK([Properties(s, 0)[K(kCGImagePropertyOrientation)] intValue] == 6);
    i = CGImageSourceCreateImageAtIndex(s, 0, NULL);
    CHECK(CGImageGetWidth(i) == 40 && Near(Pixel(i, 5, 2), 0x0000FFFF) && Near(Pixel(i, 5, 16), 0xFFFFFFFF));  // as stored, on white
    CGImageRelease(i);
    CHECK(!CGImageSourceCreateThumbnailAtIndex(s, 0, NULL));
    NSDictionary *small = @{K(kCGImageSourceCreateThumbnailFromImageAlways) : @YES, K(kCGImageSourceThumbnailMaxPixelSize) : @10};
    i = CGImageSourceCreateThumbnailAtIndex(s, 0, CF(CFDictionaryRef, small));
    CHECK(CGImageGetWidth(i) == 10 && CGImageGetHeight(i) == 5);
    CGImageRelease(i);
    NSMutableDictionary *up = [small mutableCopy];
    up[K(kCGImageSourceCreateThumbnailWithTransform)] = @YES;
    i = CGImageSourceCreateThumbnailAtIndex(s, 0, CF(CFDictionaryRef, up));
    CHECK(CGImageGetWidth(i) == 5 && CGImageGetHeight(i) == 10 && Near(Pixel(i, 4, 5), 0x0000FFFF) && Near(Pixel(i, 0, 5), 0xFFFFFFFF));  // the top goes right
    CGImageRelease(i);
    CFRelease(s);

    // HEIC, from a phone held upright
    NSData *heic = [NSData dataWithBytes:kTurnedHeic length:sizeof kTurnedHeic];
    s = CGImageSourceCreateWithData(CF(CFDataRef, heic), NULL);
    CHECK([(__bridge NSString *)CGImageSourceGetType(s) isEqualToString:@"public.heic"] && [Properties(s, 0)[K(kCGImagePropertyOrientation)] intValue] == 6);
    i = CGImageSourceCreateThumbnailAtIndex(s, 0, CF(CFDictionaryRef, up));
    CHECK(CGImageGetWidth(i) == 8 && CGImageGetHeight(i) == 10 && Near(Pixel(i, 1, 1), 0x0000FFFF) && Near(Pixel(i, 6, 1), 0xFF0000FF));
    CGImageRelease(i);
    CFRelease(s);
    UIImage *photo = [UIImage imageWithData:heic];
    CHECK(photo.imageOrientation == UIImageOrientationRight && photo.size.width == 48 && photo.size.height == 64);

    // GIF
    NSDictionary *(^wait)(double) = ^(double t) { return @{K(kCGImagePropertyGIFDictionary) : @{K(kCGImagePropertyGIFDelayTime) : @(t)}}; };
    NSData *gif = Write(@"com.compuserve.gif", @[ solid, faint ], @[ wait(0.25), wait(0) ], @{K(kCGImagePropertyGIFDictionary) : @{K(kCGImagePropertyGIFLoopCount) : @3}});
    NSURL *url = [NSURL fileURLWithPath:[NSTemporaryDirectory() stringByAppendingPathComponent:[NSString stringWithFormat:@"imageio-%d.gif", getpid()]]];
    [gif writeToURL:url atomically:YES];
    s = CGImageSourceCreateWithURL(CF(CFURLRef, url), NULL);
    CHECK(CGImageSourceGetCount(s) == 2 && [(__bridge NSString *)CGImageSourceGetType(s) isEqualToString:@"com.compuserve.gif"]);
    NSDictionary *all = (__bridge_transfer NSDictionary *)CGImageSourceCopyProperties(s, NULL);
    CHECK([all[K(kCGImagePropertyGIFDictionary)][K(kCGImagePropertyGIFLoopCount)] intValue] == 3);
    NSDictionary *first = Properties(s, 0)[K(kCGImagePropertyGIFDictionary)], *second = Properties(s, 1)[K(kCGImagePropertyGIFDictionary)];
    CHECK([first[K(kCGImagePropertyGIFDelayTime)] doubleValue] == 0.25 && [second[K(kCGImagePropertyGIFUnclampedDelayTime)] doubleValue] == 0 && [second[K(kCGImagePropertyGIFDelayTime)] doubleValue] == 0.1);
    CGImageRef a = CGImageSourceCreateImageAtIndex(s, 0, NULL), b = CGImageSourceCreateImageAtIndex(s, 1, NULL);
    CHECK(Pixel(a, 5, 15) == 0xFF0000FF && Pixel(b, 5, 15) == 0 && Pixel(b, 5, 5) == 0x0000FFFF);
    CGImageRelease(a); CGImageRelease(b); CFRelease(s);
    CGImageDestinationRef d = CGImageDestinationCreateWithURL(CF(CFURLRef, url), CFSTR("public.png"), 1, NULL);
    CGImageDestinationAddImage(d, CF(CGImageRef, solid), NULL);
    CHECK(CGImageDestinationFinalize(d) && !CGImageDestinationFinalize(d) && [UIImage imageWithContentsOfFile:url.path].size.width == 40);
    CFRelease(d);
    [NSFileManager.defaultManager removeItemAtURL:url error:NULL];

    // A size limit for the whole file counts for every frame.
    s = CGImageSourceCreateWithData(CF(CFDataRef, Write(@"com.compuserve.gif", @[ solid, faint ], @[ @{}, @{} ], @{K(kCGImageDestinationImageMaxPixelSize) : @20})), NULL);
    CHECK(CGImageSourceGetCount(s) == 2 && [Properties(s, 1)[K(kCGImagePropertyPixelWidth)] intValue] == 20 && [Properties(s, 1)[K(kCGImagePropertyPixelHeight)] intValue] == 10);
    CFRelease(s);

    // Still loading
    s = CGImageSourceCreateIncremental(NULL);
    CHECK(CGImageSourceGetStatus(s) == kCGImageStatusReadingHeader && CGImageSourceGetCount(s) == 0 && !CGImageSourceGetType(s));
    CGImageSourceUpdateData(s, CF(CFDataRef, [gif subdataWithRange:NSMakeRange(0, gif.length - 1)]), false);
    CHECK(CGImageSourceGetStatus(s) == kCGImageStatusIncomplete && CGImageSourceGetStatusAtIndex(s, 0) == kCGImageStatusComplete);
    CGImageSourceUpdateData(s, CF(CFDataRef, gif), true);
    CHECK(CGImageSourceGetStatus(s) == kCGImageStatusComplete && CGImageSourceGetCount(s) == 2);
    CFRelease(s);

    s = CGImageSourceCreateWithData(CF(CFDataRef, [@"nonsense" dataUsingEncoding:NSUTF8StringEncoding]), NULL);
    CHECK(s && CGImageSourceGetCount(s) == 0 && CGImageSourceGetStatus(s) == kCGImageStatusUnknownType && !CGImageSourceCreateImageAtIndex(s, 0, NULL));
    CFRelease(s);

    // An animated PNG
    NSDictionary *(^rest)(double) = ^(double t) { return @{K(kCGImagePropertyPNGDictionary) : @{K(kCGImagePropertyAPNGDelayTime) : @(t)}}; };
    s = CGImageSourceCreateWithData(CF(CFDataRef, Write(@"public.png", @[ solid, faint ], @[ rest(0.25), rest(0.5) ], @{K(kCGImagePropertyPNGDictionary) : @{K(kCGImagePropertyAPNGLoopCount) : @3}})), NULL);
    CHECK(CGImageSourceGetCount(s) == 2 && [(__bridge NSString *)CGImageSourceGetType(s) isEqualToString:@"public.png"]);
    all = (__bridge_transfer NSDictionary *)CGImageSourceCopyProperties(s, NULL);
    CHECK([all[K(kCGImagePropertyPNGDictionary)][K(kCGImagePropertyAPNGLoopCount)] intValue] == 3 && [Properties(s, 1)[K(kCGImagePropertyPNGDictionary)][K(kCGImagePropertyAPNGDelayTime)] doubleValue] == 0.5);
    a = CGImageSourceCreateImageAtIndex(s, 0, NULL); b = CGImageSourceCreateImageAtIndex(s, 1, NULL);
    CHECK(Pixel(a, 5, 15) == 0xFF0000FF && Pixel(b, 5, 15) == 0 && Pixel(b, 5, 5) == 0x0000FFFF);
    CGImageRelease(a); CGImageRelease(b); CFRelease(s);

    // A TIFF with pages of different sizes
    id little = (__bridge_transfer id)Picture(10, 6, 1);
    s = CGImageSourceCreateWithData(CF(CFDataRef, Write(@"public.tiff", @[ solid, little ], @[ side, @{} ], nil)), NULL);
    CHECK(CGImageSourceGetCount(s) == 2 && [(__bridge NSString *)CGImageSourceGetType(s) isEqualToString:@"public.tiff"] && [Properties(s, 0)[K(kCGImagePropertyOrientation)] intValue] == 6);
    CHECK([Properties(s, 1)[K(kCGImagePropertyPixelWidth)] intValue] == 10 && [Properties(s, 0)[K(kCGImagePropertyPixelWidth)] intValue] == 40);
    i = CGImageSourceCreateImageAtIndex(s, 1, NULL);
    CHECK(CGImageGetWidth(i) == 10 && Pixel(i, 5, 0) == 0x0000FFFF && Pixel(i, 5, 5) == 0xFF0000FF);
    CGImageRelease(i); CFRelease(s);

    // HEIC, where its encoder is installed
    NSData *photograph = Write(@"public.heic", @[ solid ], @[ side ], nil), *simple = UIImageHEICRepresentation([UIImage imageWithCGImage:CF(CGImageRef, solid)]);
    CHECK(!photograph == !simple);
    if (photograph) {
      s = CGImageSourceCreateWithData(CF(CFDataRef, photograph), NULL);
      CHECK([(__bridge NSString *)CGImageSourceGetType(s) isEqualToString:@"public.heic"] && [Properties(s, 0)[K(kCGImagePropertyOrientation)] intValue] == 6);
      i = CGImageSourceCreateImageAtIndex(s, 0, NULL);
      CHECK(CGImageGetWidth(i) == 40 && Near(Pixel(i, 5, 2), 0x0000FFFF) && Near(Pixel(i, 5, 16), 0xFF0000FF));
      CGImageRelease(i); CFRelease(s);
      CHECK([UIImage imageWithData:simple].size.width == 40);
    }
    d = CGImageDestinationCreateWithData(CF(CFMutableDataRef, [NSMutableData data]), CFSTR("public.png"), 2, NULL);
    CGImageDestinationAddImage(d, CF(CGImageRef, solid), NULL);
    CHECK(!CGImageDestinationFinalize(d));
    CFRelease(d);
  }
  printf("%d checks, %d failed\n", checks, failures);
  return failures != 0;
}
