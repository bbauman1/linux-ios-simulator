// CGContext: masks, clip reset, stroked paths and the current path.
#import <UIKit/UIKit.h>
static int checks, failures;
#define CHECK(c) do { checks++; if (!(c)) { failures++; printf("context.m:%d: %s\n", __LINE__, #c); } } while (0)
#define NEAR(a, b, tol) do { checks++; double x_ = (a), y_ = (b); if (!(fabs(x_ - y_) <= (tol))) { failures++; printf("context.m:%d: %s = %g, expected %g\n", __LINE__, #a, x_, y_); } } while (0)
static CGContextRef Bitmap(uint32_t info) {
  CGColorSpaceRef s = CGColorSpaceCreateDeviceRGB();
  CGContextRef c = CGBitmapContextCreate(NULL, 40, 40, 8, 160, s, info);
  CGColorSpaceRelease(s);
  return c;
}
// `y` counts from the bottom, as the context's own axis does.
static int Alpha(CGContextRef c, int x, int y) { return ((uint8_t *)CGBitmapContextGetData(c))[(39 - y) * 160 + x * 4 + 3]; }
int main(void) {
  @autoreleasepool {
    CGContextRef m = Bitmap(kCGImageAlphaPremultipliedLast), c = Bitmap(kCGImageAlphaPremultipliedLast);
    CGContextFillRect(m, CGRectMake(0, 0, 20, 10));  // the lower left
    CGImageRef mask = CGBitmapContextCreateImage(m);
    CGContextSaveGState(c);
    CGContextClipToMask(c, CGRectMake(0, 0, 40, 40), mask);
    CGContextFillRect(c, CGRectMake(0, 0, 40, 40));
    CHECK(Alpha(c, 5, 5) == 255); CHECK(Alpha(c, 25, 5) == 0); CHECK(Alpha(c, 5, 25) == 0);
    CGContextRestoreGState(c);
    CGContextFillRect(c, CGRectMake(30, 30, 5, 5)); CHECK(Alpha(c, 32, 32) == 255);
    // An opaque mask counts by brightness.
    CGContextRef o = Bitmap(kCGImageAlphaNoneSkipLast);
    CGContextSetRGBFillColor(o, 0, 0, 0, 1); CGContextFillRect(o, CGRectMake(0, 0, 40, 40));
    CGContextSetRGBFillColor(o, 1, 1, 1, 1); CGContextFillRect(o, CGRectMake(20, 20, 20, 20));
    CGImageRef light = CGBitmapContextCreateImage(o);
    CGContextClearRect(c, CGRectMake(0, 0, 40, 40));
    CGContextSaveGState(c);
    CGContextClipToMask(c, CGRectMake(0, 0, 40, 40), light);
    CGContextFillRect(c, CGRectMake(0, 0, 40, 40));
    CHECK(Alpha(c, 30, 30) == 255); CHECK(Alpha(c, 10, 30) == 0); CHECK(Alpha(c, 30, 10) == 0);
    CGContextRestoreGState(c);
    CGContextSaveGState(c);
    CGContextClipToRect(c, CGRectMake(20, 20, 5, 5));
    CGContextResetClip(c);
    CGContextFillRect(c, CGRectMake(0, 0, 10, 10)); CHECK(Alpha(c, 5, 5) == 255);
    CGContextRestoreGState(c);

    CGContextClearRect(c, CGRectMake(0, 0, 40, 40));
    CHECK(CGContextIsPathEmpty(c));
    CGContextSaveGState(c);
    CGContextTranslateCTM(c, 5, 5);
    CGContextMoveToPoint(c, 0, 10); CGContextAddLineToPoint(c, 20, 10);
    NEAR(CGContextGetPathCurrentPoint(c).x, 20, 1e-6); NEAR(CGContextGetPathCurrentPoint(c).y, 10, 1e-6);
    CGContextSetLineWidth(c, 6);
    CGContextReplacePathWithStrokedPath(c);
    CGRect b = CGContextGetPathBoundingBox(c);
    NEAR(b.origin.y, 7, 0.01); NEAR(b.size.height, 6, 0.01); NEAR(b.size.width, 20, 0.01);
    CHECK(CGContextPathContainsPoint(c, CGPointMake(10, 12), kCGPathFill)); CHECK(!CGContextPathContainsPoint(c, CGPointMake(10, 14), kCGPathFill));
    CGContextClip(c); CHECK(CGContextIsPathEmpty(c));
    CGContextFillRect(c, CGRectMake(-5, -5, 40, 40));
    CGContextRestoreGState(c);
    CHECK(Alpha(c, 15, 15) == 255); CHECK(Alpha(c, 15, 25) == 0); CHECK(Alpha(c, 30, 15) == 0);
    CHECK(CGRectIsInfinite(CGRectInfinite) && !CGRectIsInfinite(CGRectMake(0, 0, 1, 1)) && !CGRectIsNull(CGRectInfinite));

    CHECK(CGBitmapContextGetBitsPerComponent(c) == 8 && CGBitmapContextGetAlphaInfo(c) == kCGImageAlphaPremultipliedLast);
    CHECK(CGBitmapContextGetBitmapInfo(o) == kCGImageAlphaNoneSkipLast && CGColorSpaceGetModel(CGBitmapContextGetColorSpace(c)) == kCGColorSpaceModelRGB);
    CHECK(!CGBitmapContextGetColorSpace(NULL) && !CGBitmapContextGetBitsPerComponent(NULL));

    CGMutablePathRef p = CGPathCreateMutable();
    CGPathMoveToPoint(p, NULL, 1, 2); CGPathAddLineToPoint(p, NULL, 3, 4); CGPathAddCurveToPoint(p, NULL, 5, 6, 7, 8, 9, 10); CGPathCloseSubpath(p);
    NSMutableString *seen = [NSMutableString string];
    CGPathApplyWithBlock(p, ^(const CGPathElement *e) {
      static const int counts[] = {1, 1, 2, 3, 0};
      [seen appendFormat:@"%d", (int)e->type];
      for (int i = 0; i < counts[e->type]; i++) [seen appendFormat:@" %g,%g", e->points[i].x, e->points[i].y];
      [seen appendString:@";"];
    });
    CHECK([seen isEqualToString:@"0 1,2;1 3,4;3 5,6 7,8 9,10;4;"]);
    CGPathRelease(p);

    CGColorSpaceRef gray = CGColorSpaceCreateDeviceGray(), rgb = CGColorSpaceCreateDeviceRGB();
    CGColorRef red = CGColorCreateSRGB(1, 0, 0, 0.5), same = CGColorCreateCopyByMatchingToColorSpace(rgb, kCGRenderingIntentDefault, red, nil);
    CGColorRef grey = CGColorCreateCopyByMatchingToColorSpace(gray, kCGRenderingIntentDefault, red, nil);
    CHECK(CGColorEqualToColor(red, same));
    NEAR(CGColorGetComponents(grey)[0], pow(0.2126, 1 / 2.2), 1e-6); NEAR(CGColorGetAlpha(grey), 0.5, 1e-6);
    CGColorRelease(red); CGColorRelease(same); CGColorRelease(grey); CGColorSpaceRelease(gray); CGColorSpaceRelease(rgb);
    CGImageRelease(mask); CGImageRelease(light); CGContextRelease(m); CGContextRelease(c); CGContextRelease(o);
    printf("%d checks, %d failed\n", checks, failures);
  }
  return failures != 0;
}
