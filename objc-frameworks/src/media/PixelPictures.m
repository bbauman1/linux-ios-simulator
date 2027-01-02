// What pictures need of pixel buffers, and UIImage of Core Image, whether that is Objective-C's or Swift's.
#import <CoreImage/CoreImage.h>
#import <UIKit/UIKit.h>

CGContextRef SIMPixelBufferContext(CVPixelBufferRef b) CF_RETURNS_RETAINED {
  OSType f = CVPixelBufferGetPixelFormatType(b);
  uint32_t info = f == kCVPixelFormatType_32BGRA ? kCGImageAlphaPremultipliedFirst | kCGBitmapByteOrder32Little : f == kCVPixelFormatType_32ARGB ? kCGImageAlphaPremultipliedFirst | kCGBitmapByteOrder32Big : kCGImageAlphaPremultipliedLast | kCGBitmapByteOrder32Big;
  if (CVPixelBufferGetPlaneCount(b) || f == kCVPixelFormatType_OneComponent8) return NULL;
  CGColorSpaceRef rgb = CGColorSpaceCreateDeviceRGB();
  CGContextRef c = CGBitmapContextCreate(CVPixelBufferGetBaseAddress(b), CVPixelBufferGetWidth(b), CVPixelBufferGetHeight(b), 8, CVPixelBufferGetBytesPerRow(b), rgb, info);
  CGColorSpaceRelease(rgb);
  return c;
}
/// Brightness, and color at half size (4:2:0), as colors. NULL for anything else.
static CVPixelBufferRef colorsOf(CVPixelBufferRef b) CF_RETURNS_RETAINED {
  const OSType f = CVPixelBufferGetPixelFormatType(b);
  const BOOL full = f == kCVPixelFormatType_420YpCbCr8BiPlanarFullRange;
  if (!full && f != kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange) return NULL;
  const size_t w = CVPixelBufferGetWidth(b), h = CVPixelBufferGetHeight(b);
  CVPixelBufferRef out = NULL;
  if (CVPixelBufferCreate(NULL, w, h, kCVPixelFormatType_32BGRA, NULL, &out)) return NULL;
  const BOOL hd = CFEqual(CVBufferGetAttachment(b, kCVImageBufferYCbCrMatrixKey, NULL) ?: kCVImageBufferYCbCrMatrix_ITU_R_601_4, kCVImageBufferYCbCrMatrix_ITU_R_709_2);
  const double kr = hd ? 0.2126 : 0.299, kb = hd ? 0.0722 : 0.114, kg = 1 - kr - kb, c = full ? 1 : 255.0 / 224, one = 65536;
  const int y1 = (full ? 1 : 255.0 / 219) * one, y0 = full ? 0 : 16, rv = 2 * (1 - kr) * c * one, bu = 2 * (1 - kb) * c * one, gu = 2 * (1 - kb) * kb / kg * c * one, gv = 2 * (1 - kr) * kr / kg * c * one;
  CVPixelBufferLockBaseAddress(b, kCVPixelBufferLock_ReadOnly);
  CVPixelBufferLockBaseAddress(out, 0);
  const uint8_t *luma = CVPixelBufferGetBaseAddressOfPlane(b, 0), *color = CVPixelBufferGetBaseAddressOfPlane(b, 1);
  const size_t lumaRow = CVPixelBufferGetBytesPerRowOfPlane(b, 0), colorRow = CVPixelBufferGetBytesPerRowOfPlane(b, 1), row = CVPixelBufferGetBytesPerRow(out);
  uint8_t *pixels = CVPixelBufferGetBaseAddress(out);
  for (size_t y = 0; y < h; y++) {
    const uint8_t *l = luma + y * lumaRow, *c2 = color + y / 2 * colorRow;
    uint8_t *p = pixels + y * row;
    for (size_t x = 0; x < w; x++, p += 4) {
      const int k = (l[x] - y0) * y1 + 32768, U = c2[x / 2 * 2] - 128, V = c2[x / 2 * 2 + 1] - 128;
      const int red = (k + V * rv) >> 16, green = (k - U * gu - V * gv) >> 16, blue = (k + U * bu) >> 16;
      p[0] = blue < 0 ? 0 : blue > 255 ? 255 : blue, p[1] = green < 0 ? 0 : green > 255 ? 255 : green, p[2] = red < 0 ? 0 : red > 255 ? 255 : red, p[3] = 255;
    }
  }
  CVPixelBufferUnlockBaseAddress(out, 0);
  CVPixelBufferUnlockBaseAddress(b, kCVPixelBufferLock_ReadOnly);
  return out;
}
CGImageRef SIMPixelBufferImage(CVPixelBufferRef b) {
  CVPixelBufferRef colors = colorsOf(b);
  CGContextRef from = SIMPixelBufferContext(colors ?: b);
  CGImageRef image = from ? CGBitmapContextCreateImage(from) : NULL;
  if (from) CGContextRelease(from);
  CVPixelBufferRelease(colors);
  return image;
}

@implementation UIImage (UIImageFromCoreImage)
+ (UIImage *)imageWithCIImage:(CIImage *)i { return [self imageWithCIImage:i scale:1 orientation:UIImageOrientationUp]; }
+ (UIImage *)imageWithCIImage:(CIImage *)i scale:(CGFloat)s orientation:(UIImageOrientation)o {
  CGImageRef drawn = i ? [[NSClassFromString(@"CIContext") context] createCGImage:i fromRect:i.extent] : NULL;
  if (!drawn) return nil;
  UIImage *made = [UIImage imageWithCGImage:drawn scale:s orientation:o];
  CGImageRelease(drawn);
  return made;
}
- (instancetype)initWithCIImage:(CIImage *)i { return (id)[UIImage imageWithCIImage:i]; }
- (instancetype)initWithCIImage:(CIImage *)i scale:(CGFloat)s orientation:(UIImageOrientation)o { return (id)[UIImage imageWithCIImage:i scale:s orientation:o]; }
@end
