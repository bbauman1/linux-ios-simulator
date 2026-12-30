#import <CoreImage/CoreImage.h>
#import <UIKit/UIKit.h>
CIFormat const kCIFormatRGBA8 = 24, kCIFormatBGRA8 = 26, kCIFormatARGB8 = 23;
#define K(name) NSString *const name = @ #name;
K(kCIContextWorkingColorSpace) K(kCIContextOutputColorSpace) K(kCIContextUseSoftwareRenderer) K(kCIContextCacheIntermediates) K(kCIContextPriorityRequestLow) K(kCIContextName) K(kCIContextWorkingFormat)
NSString *const kCIInputImageKey = @"inputImage", *const kCIInputRadiusKey = @"inputRadius", *const kCIOutputImageKey = @"outputImage";
#define I(n) NSString *const kCIInput##n##Key = @"input" #n;
I(BackgroundImage) I(MaskImage) I(Scale) I(Sharpness) I(Contrast) I(AspectRatio) I(Intensity) I(Saturation) I(Brightness) I(Center) I(Angle) I(Color) I(Transform) I(Extent)
#undef I
K(CIDetectorTypeFace) K(CIDetectorTypeRectangle) K(CIDetectorTypeQRCode) K(CIDetectorAccuracy) K(CIDetectorAccuracyLow) K(CIDetectorAccuracyHigh) K(CIDetectorMinFeatureSize) K(CIDetectorTracking) K(CIDetectorImageOrientation)

@implementation CIColor
#define C(name, r, g, b, a) + (CIColor *)name { static CIColor *c; static dispatch_once_t once; dispatch_once(&once, ^{ c = [CIColor colorWithRed:r green:g blue:b alpha:a]; }); return c; }
C(blackColor, 0, 0, 0, 1) C(whiteColor, 1, 1, 1, 1) C(grayColor, 0.5, 0.5, 0.5, 1) C(redColor, 1, 0, 0, 1) C(greenColor, 0, 1, 0, 1) C(blueColor, 0, 0, 1, 1) C(clearColor, 0, 0, 0, 0)
#undef C
+ (instancetype)colorWithRed:(CGFloat)r green:(CGFloat)g blue:(CGFloat)b alpha:(CGFloat)a {
  CIColor *c = [self new];
  c->_red = r, c->_green = g, c->_blue = b, c->_alpha = a;
  return c;
}
+ (instancetype)colorWithRed:(CGFloat)r green:(CGFloat)g blue:(CGFloat)b { return [self colorWithRed:r green:g blue:b alpha:1]; }
+ (instancetype)colorWithCGColor:(CGColorRef)color { return [[self alloc] initWithColor:[UIColor colorWithCGColor:color]]; }
- (instancetype)initWithColor:(UIColor *)color {
  if ((self = [super init])) [color getRed:&_red green:&_green blue:&_blue alpha:&_alpha];
  return self;
}
- (id)copyWithZone:(NSZone *)z { return self; }
@end
CIImageOption const kCIImageColorSpace = @"CIImageColorSpace", kCIImageProperties = @"CIImageProperties", kCIImageApplyOrientationProperty = @"CIImageApplyOrientationProperty";
@implementation CIVector {
  NSArray<NSNumber *> *_all;
  size_t _count;
}
+ (instancetype)vectorWithX:(CGFloat)x Y:(CGFloat)y Z:(CGFloat)z W:(CGFloat)w {
  CIVector *v = [self new];
  v->_X = x, v->_Y = y, v->_Z = z, v->_W = w, v->_count = 4;
  return v;
}
+ (instancetype)vectorWithX:(CGFloat)x Y:(CGFloat)y { CIVector *v = [self vectorWithX:x Y:y Z:0 W:0]; v->_count = 2; return v; }
+ (instancetype)vectorWithCGPoint:(CGPoint)p { return [self vectorWithX:p.x Y:p.y]; }
+ (instancetype)vectorWithCGRect:(CGRect)r { return [self vectorWithX:r.origin.x Y:r.origin.y Z:r.size.width W:r.size.height]; }
+ (instancetype)vectorWithValues:(const CGFloat *)v count:(size_t)n { return [[self alloc] initWithValues:v count:n]; }
- (instancetype)initWithValues:(const CGFloat *)v count:(size_t)n {
  if (!(self = [super init])) return nil;
  NSMutableArray *a = [NSMutableArray new];
  for (size_t i = 0; i < n; i++) [a addObject:@(v[i])];
  _all = a, _count = n, _X = n > 0 ? v[0] : 0, _Y = n > 1 ? v[1] : 0, _Z = n > 2 ? v[2] : 0, _W = n > 3 ? v[3] : 0;
  return self;
}
- (size_t)count { return _count; }
- (CGFloat)valueAtIndex:(size_t)i { return _all ? (i < _all.count ? _all[i].doubleValue : 0) : i == 0 ? _X : i == 1 ? _Y : i == 2 ? _Z : i == 3 ? _W : 0; }
- (CGPoint)CGPointValue { return CGPointMake(_X, _Y); }
- (CGRect)CGRectValue { return CGRectMake(_X, _Y, _Z, _W); }
- (id)copyWithZone:(NSZone *)z { return self; }
@end

// A picture is where it is, and how to draw it there. Core Image's y axis points up, as in a bitmap context.
typedef void (^Draw)(CGContextRef c);
extern CIImage *SIMClampedImage(CIImage *), *SIMBlurredImage(CIImage *, double), *SIMFilteredImage(NSString *name, NSDictionary *values, BOOL *known);
@implementation CIImage {
  Draw _draw;
  id _cgImage, _buffer;
}
static CIImage *make(CGRect extent, Draw draw) {
  CIImage *i = [CIImage alloc];
  i->_extent = extent, i->_draw = draw;
  return i;
}
+ (CIImage *)simImage:(CGRect)extent draw:(Draw)draw { return make(extent, draw); }
static CGContextRef bufferContext(CVPixelBufferRef b) CF_RETURNS_RETAINED {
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
  CGContextRef from = bufferContext(colors ?: b);
  CGImageRef image = from ? CGBitmapContextCreateImage(from) : NULL;
  if (from) CGContextRelease(from);
  CVPixelBufferRelease(colors);
  return image;
}
- (instancetype)initWithCVImageBuffer:(CVImageBufferRef)b { return [self initWithCVPixelBuffer:(CVPixelBufferRef)b]; }
- (instancetype)initWithCVImageBuffer:(CVImageBufferRef)b options:(NSDictionary *)o { return [self initWithCVPixelBuffer:(CVPixelBufferRef)b]; }
- (instancetype)initWithCGImage:(CGImageRef)image options:(NSDictionary *)options {
  if (!image || !(self = [super init])) return nil;
  CGRect r = _extent = CGRectMake(0, 0, CGImageGetWidth(image), CGImageGetHeight(image));
  id kept = _cgImage = (__bridge id)image;
  _draw = ^(CGContextRef c) { CGContextDrawImage(c, r, (__bridge CGImageRef)kept); };
  return self;
}
- (instancetype)initWithCGImage:(CGImageRef)image { return [self initWithCGImage:image options:nil]; }
- (instancetype)initWithCVPixelBuffer:(CVPixelBufferRef)b options:(NSDictionary *)options {
  if (!b || !(self = [super init])) return nil;
  CGRect r = _extent = CGRectMake(0, 0, CVPixelBufferGetWidth(b), CVPixelBufferGetHeight(b));
  id kept = _buffer = (__bridge id)b;
  _draw = ^(CGContextRef c) {
    CGImageRef image = SIMPixelBufferImage((__bridge CVPixelBufferRef)kept);
    if (image) CGContextDrawImage(c, r, image);
    CGImageRelease(image);
  };
  return self;
}
- (instancetype)initWithCVPixelBuffer:(CVPixelBufferRef)b { return [self initWithCVPixelBuffer:b options:nil]; }
- (instancetype)initWithImage:(UIImage *)image { return [self initWithCGImage:image.CGImage options:nil]; }
- (instancetype)initWithData:(NSData *)data { return [self initWithImage:[UIImage imageWithData:data]]; }
- (instancetype)initWithColor:(CIColor *)k {
  if (!(self = [super init])) return nil;
  _extent = CGRectInfinite;
  _draw = ^(CGContextRef c) {
    CGContextSetRGBFillColor(c, k.red, k.green, k.blue, k.alpha);
    CGContextFillRect(c, CGContextGetClipBoundingBox(c));
  };
  return self;
}
+ (CIImage *)imageWithCGImage:(CGImageRef)i { return [[self alloc] initWithCGImage:i]; }
+ (CIImage *)imageWithCVPixelBuffer:(CVPixelBufferRef)b { return [[self alloc] initWithCVPixelBuffer:b]; }
+ (CIImage *)imageWithData:(NSData *)d { return [[self alloc] initWithData:d]; }
+ (CIImage *)imageWithContentsOfURL:(NSURL *)u { return [self imageWithData:[NSData dataWithContentsOfURL:u]]; }
+ (CIImage *)imageWithColor:(CIColor *)c { return [[self alloc] initWithColor:c]; }
+ (CIImage *)emptyImage { return make(CGRectNull, ^(CGContextRef c) {}); }
- (id)copyWithZone:(NSZone *)z { return self; }
- (NSDictionary *)properties { return @{}; }
- (CGImageRef)CGImage { return (__bridge CGImageRef)_cgImage; }
- (CVPixelBufferRef)pixelBuffer { return (__bridge CVPixelBufferRef)_buffer; }
- (CGColorSpaceRef)colorSpace { return _cgImage ? CGImageGetColorSpace(self.CGImage) : NULL; }
- (void)simDraw:(CGContextRef)c {
  CGContextSaveGState(c);
  _draw(c);
  CGContextRestoreGState(c);
}
- (CIImage *)imageByApplyingTransform:(CGAffineTransform)t {
  BOOL endless = CGRectIsInfinite(_extent) || CGRectIsNull(_extent);
  return make(endless ? _extent : CGRectApplyAffineTransform(_extent, t), ^(CGContextRef c) {
    CGContextConcatCTM(c, t);
    [self simDraw:c];
  });
}
- (CIImage *)imageByApplyingOrientation:(int)o {  // EXIF's numbers
  CGFloat w = _extent.size.width, h = _extent.size.height;
  CGAffineTransform t[9] = {[2] = {-1, 0, 0, 1, w, 0}, [3] = {-1, 0, 0, -1, w, h}, [4] = {1, 0, 0, -1, 0, h}, [5] = {0, -1, -1, 0, h, w}, [6] = {0, -1, 1, 0, 0, w}, [7] = {0, 1, 1, 0, 0, 0}, [8] = {0, 1, -1, 0, h, 0}};
  if (o < 2 || o > 8) return self;
  return [self imageByApplyingTransform:CGAffineTransformConcat(CGAffineTransformMakeTranslation(-_extent.origin.x, -_extent.origin.y), t[o])];
}
- (CIImage *)imageBySamplingLinear { return self; }
- (CIImage *)imageByApplyingTransform:(CGAffineTransform)t highQualityDownsample:(BOOL)h { return [self imageByApplyingTransform:t]; }
- (instancetype)initWithMTLTexture:(id<MTLTexture>)t options:(NSDictionary *)o { return nil; }
- (CIImage *)imageByApplyingCGOrientation:(CGImagePropertyOrientation)o { return [self imageByApplyingOrientation:(int)o]; }
- (CIImage *)imageByApplyingGaussianBlurWithSigma:(double)s { return SIMBlurredImage(self, s); }
- (CIImage *)imageByCroppingToRect:(CGRect)r {
  return make(CGRectIntersection(_extent, r), ^(CGContextRef c) {
    CGContextClipToRect(c, r);
    [self simDraw:c];
  });
}
- (CIImage *)imageByCompositingOverImage:(CIImage *)under {
  return make(CGRectUnion(_extent, under.extent), ^(CGContextRef c) {
    [under simDraw:c];
    [self simDraw:c];
  });
}
- (CIImage *)imageByClampingToExtent { return SIMClampedImage(self); }
- (CIImage *)imageByApplyingFilter:(NSString *)name withInputParameters:(NSDictionary *)params {
  NSMutableDictionary *all = [NSMutableDictionary dictionaryWithDictionary:params ?: @{}];
  all[kCIInputImageKey] = self;
  return [CIImage simFilter:name values:all];
}
+ (CIImage *)simFilter:(NSString *)name values:(NSDictionary *)values {
  BOOL known;
  CIImage *out = SIMFilteredImage(name, values, &known);
  if (known) return out;
  static NSMutableSet *told;
  @synchronized(CIImage.class) {
    if (!told) told = [NSMutableSet new];
    if (![told containsObject:name]) NSLog(@"Core Image: the filter %@ is missing; the picture stays as it is", name), [told addObject:name];
  }
  return out;
}
- (CIImage *)imageByApplyingFilter:(NSString *)name { return [self imageByApplyingFilter:name withInputParameters:nil]; }
@end

@interface CIImage (SIM)
+ (CIImage *)simFilter:(NSString *)name values:(NSDictionary *)values;
- (void)simDraw:(CGContextRef)c;
@end
@implementation CIRenderDestination { @package CVPixelBufferRef _pixels; }
- (instancetype)initWithMTLTexture:(id<MTLTexture>)t commandBuffer:(id<MTLCommandBuffer>)b { return [super init]; }
- (instancetype)initWithPixelBuffer:(CVPixelBufferRef)b { if ((self = [super init])) _pixels = CVPixelBufferRetain(b); return self; }
- (void)setColorSpace:(CGColorSpaceRef)s { CGColorSpaceRetain(s); CGColorSpaceRelease(_colorSpace); _colorSpace = s; }
- (void)dealloc { CGColorSpaceRelease(_colorSpace); CVPixelBufferRelease(_pixels); }
@end
@implementation CIRenderTask
@end
@implementation CIContext { CGContextRef _into; }
- (CIRenderTask *)startTaskToRender:(CIImage *)i toDestination:(CIRenderDestination *)d error:(NSError **)e {
  if (d->_pixels) { [self render:i toCVPixelBuffer:d->_pixels]; return [CIRenderTask new]; }
  if (e) *e = [NSError errorWithDomain:@"CIErrorDomain" code:1 userInfo:nil];
  return nil;
}
- (void)dealloc { CGContextRelease(_into); }
- (instancetype)initWithOptions:(NSDictionary *)o { return [super init]; }
+ (CIContext *)contextWithMTLDevice:(id<MTLDevice>)d { return [self new]; }
+ (CIContext *)contextWithMTLDevice:(id<MTLDevice>)d options:(NSDictionary *)o { return [self new]; }
+ (CIContext *)contextWithCGContext:(CGContextRef)c options:(NSDictionary *)o { CIContext *x = [self new]; x->_into = CGContextRetain(c); return x; }
+ (instancetype)context { return [self new]; }
+ (instancetype)contextWithOptions:(NSDictionary *)o { return [self new]; }
+ (instancetype)contextWithEAGLContext:(EAGLContext *)c { return [self new]; }
+ (instancetype)contextWithEAGLContext:(EAGLContext *)c options:(NSDictionary *)o { return [self new]; }
- (CGImageRef)createCGImage:(CIImage *)image fromRect:(CGRect)r {
  if (!image || CGRectIsInfinite(r) || CGRectIsEmpty(r)) return NULL;
  r = CGRectIntegral(r);
  CGColorSpaceRef rgb = CGColorSpaceCreateDeviceRGB();
  CGContextRef c = CGBitmapContextCreate(NULL, r.size.width, r.size.height, 8, 0, rgb, kCGImageAlphaPremultipliedLast);
  CGColorSpaceRelease(rgb);
  if (!c) return NULL;
  CGContextTranslateCTM(c, -r.origin.x, -r.origin.y);
  [image simDraw:c];
  CGImageRef out = CGBitmapContextCreateImage(c);
  CGContextRelease(c);
  return out;
}
- (void)render:(CIImage *)image toCVPixelBuffer:(CVPixelBufferRef)b bounds:(CGRect)bounds colorSpace:(CGColorSpaceRef)space {
  CGContextRef c = b ? bufferContext(b) : NULL;
  if (!c) return;
  CGContextTranslateCTM(c, -bounds.origin.x, -bounds.origin.y);
  CGContextClearRect(c, bounds);
  CGContextClipToRect(c, bounds);
  [image simDraw:c];
  CGContextRelease(c);
}
- (void)render:(CIImage *)image toCVPixelBuffer:(CVPixelBufferRef)b { [self render:image toCVPixelBuffer:b bounds:CGRectMake(0, 0, CVPixelBufferGetWidth(b), CVPixelBufferGetHeight(b)) colorSpace:NULL]; }
- (void)drawImage:(CIImage *)image inRect:(CGRect)in fromRect:(CGRect)from {
  if (!_into || CGRectIsEmpty(from) || CGRectIsEmpty(in)) return;
  CGContextSaveGState(_into);
  CGContextClipToRect(_into, in);
  CGContextTranslateCTM(_into, in.origin.x, in.origin.y);
  CGContextScaleCTM(_into, in.size.width / from.size.width, in.size.height / from.size.height);
  CGContextTranslateCTM(_into, -from.origin.x, -from.origin.y);
  [image simDraw:_into];
  CGContextRestoreGState(_into);
}
- (void)render:(CIImage *)image toBitmap:(void *)data rowBytes:(ptrdiff_t)rowBytes bounds:(CGRect)b format:(CIFormat)format colorSpace:(CGColorSpaceRef)space {
  if (!data || CGRectIsEmpty(b) || CGRectIsInfinite(b)) return;
  CGBitmapInfo info = format == kCIFormatBGRA8 ? (CGBitmapInfo)kCGImageAlphaPremultipliedFirst | kCGBitmapByteOrder32Little : format == kCIFormatARGB8 ? (CGBitmapInfo)kCGImageAlphaPremultipliedFirst : (CGBitmapInfo)kCGImageAlphaPremultipliedLast;
  CGColorSpaceRef rgb = space ? CGColorSpaceRetain(space) : CGColorSpaceCreateDeviceRGB();
  CGContextRef c = CGBitmapContextCreate(data, b.size.width, b.size.height, 8, rowBytes, rgb, info);
  CGColorSpaceRelease(rgb);
  if (!c) return;
  CGContextTranslateCTM(c, -b.origin.x, -b.origin.y);
  CGContextClearRect(c, b);
  [image simDraw:c];
  CGContextRelease(c);
}
- (NSData *)JPEGRepresentationOfImage:(CIImage *)image colorSpace:(CGColorSpaceRef)space options:(NSDictionary *)o {
  CGImageRef drawn = [self createCGImage:image fromRect:image.extent];
  NSNumber *quality = o[(__bridge NSString *)kCGImageDestinationLossyCompressionQuality];
  NSData *data = drawn ? UIImageJPEGRepresentation([UIImage imageWithCGImage:drawn], quality ? quality.doubleValue : 0.8) : nil;
  CGImageRelease(drawn);
  return data;
}
- (BOOL)writeJPEGRepresentationOfImage:(CIImage *)image toURL:(NSURL *)url colorSpace:(CGColorSpaceRef)space options:(NSDictionary *)o error:(NSError **)e {
  if ([[self JPEGRepresentationOfImage:image colorSpace:space options:o] writeToURL:url atomically:YES]) return YES;
  if (e) *e = [NSError errorWithDomain:NSCocoaErrorDomain code:NSFileWriteUnknownError userInfo:nil];
  return NO;
}
- (void)clearCaches {}
@end
@implementation CIFilter {
  NSMutableDictionary *_values;
}
+ (CIFilter *)filterWithName:(NSString *)name {
  CIFilter *f = [self new];
  f->_name = [name copy], f->_values = [NSMutableDictionary new];
  return f;
}
- (void)setDefaults {}
- (void)setValue:(id)v forKey:(NSString *)k { if (v) _values[k] = v; else [_values removeObjectForKey:k]; }
- (id)valueForKey:(NSString *)k { return [k isEqual:kCIOutputImageKey] ? self.outputImage : _values[k]; }
- (CIImage *)outputImage { return [CIImage simFilter:_name values:_values]; }
@end
@implementation CIFeature
@end
@implementation CIFaceFeature
@end
@implementation CIRectangleFeature
@end
@implementation CIQRCodeFeature
@end
@implementation CIDetector
+ (CIDetector *)detectorOfType:(NSString *)t context:(CIContext *)c options:(NSDictionary *)o { return [self new]; }
- (NSArray *)featuresInImage:(CIImage *)i { return @[]; }
- (NSArray *)featuresInImage:(CIImage *)i options:(NSDictionary *)o { return @[]; }
@end

@implementation UIImage (UIImageFromCoreImage)
+ (UIImage *)imageWithCIImage:(CIImage *)i { return [self imageWithCIImage:i scale:1 orientation:UIImageOrientationUp]; }
+ (UIImage *)imageWithCIImage:(CIImage *)i scale:(CGFloat)s orientation:(UIImageOrientation)o {
  CGImageRef drawn = i ? [[CIContext context] createCGImage:i fromRect:i.extent] : NULL;
  if (!drawn) return nil;
  UIImage *made = [UIImage imageWithCGImage:drawn scale:s orientation:o];
  CGImageRelease(drawn);
  return made;
}
- (instancetype)initWithCIImage:(CIImage *)i { return (id)[UIImage imageWithCIImage:i]; }
- (instancetype)initWithCIImage:(CIImage *)i scale:(CGFloat)s orientation:(UIImageOrientation)o { return (id)[UIImage imageWithCIImage:i scale:s orientation:o]; }
@end
