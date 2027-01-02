// MTKView, the texture loader and the image filters on the stand-in Metal.
#import <MetalKit/MetalKit.h>
#import <MetalPerformanceShaders/MetalPerformanceShaders.h>
#import <ImageIO/ImageIO.h>

@implementation MTKView { CADisplayLink *_link; id<CAMetalDrawable> _drawable; CGSize _told; }
+ (Class)layerClass { return CAMetalLayer.class; }
- (CAMetalLayer *)metal { return (CAMetalLayer *)self.layer; }
- (void)simSetUp {
  _framebufferOnly = _autoResizeDrawable = YES; _sampleCount = 1; _clearColor.alpha = 1; _clearDepth = 1; _preferredFramesPerSecond = 60;
  _colorPixelFormat = MTLPixelFormatBGRA8Unorm;
}
- (instancetype)initWithFrame:(CGRect)f device:(id<MTLDevice>)d { if ((self = [super initWithFrame:f])) { [self simSetUp]; self.device = d; } return self; }
- (instancetype)initWithFrame:(CGRect)f { return [self initWithFrame:f device:nil]; }
- (instancetype)initWithCoder:(NSCoder *)c { if ((self = [super initWithCoder:c])) [self simSetUp]; return self; }
- (void)setDevice:(id<MTLDevice>)d { _device = d; [self metal].device = d; }
- (void)setColorPixelFormat:(MTLPixelFormat)f { _colorPixelFormat = f; [self metal].pixelFormat = f; }
- (void)setFramebufferOnly:(BOOL)y { _framebufferOnly = y; [self metal].framebufferOnly = y; }
- (void)setPresentsWithTransaction:(BOOL)y { _presentsWithTransaction = y; [self metal].presentsWithTransaction = y; }
- (CGSize)drawableSize { return [self metal].drawableSize; }
- (void)setDrawableSize:(CGSize)s { [self metal].drawableSize = s; [self tell]; }
- (void)tell {
  CGSize s = self.drawableSize;
  if (CGSizeEqualToSize(s, _told)) return;
  _told = s; _drawable = nil;
  [_delegate mtkView:self drawableSizeWillChange:s];
}
- (void)layoutSubviews {
  [super layoutSubviews];
  CGFloat k = self.layer.contentsScale;
  if (_autoResizeDrawable) self.drawableSize = CGSizeMake(self.bounds.size.width * k, self.bounds.size.height * k);
}
// The link holds its target, so it runs only while the view is on screen.
- (void)update {
  BOOL run = self.window && !_paused && !_enableSetNeedsDisplay;
  if (run && !_link) { _link = [CADisplayLink displayLinkWithTarget:self selector:@selector(draw)]; [_link addToRunLoop:NSRunLoop.mainRunLoop forMode:NSRunLoopCommonModes]; }
  if (!run) { [_link invalidate]; _link = nil; }
  _link.preferredFramesPerSecond = _preferredFramesPerSecond;
}
- (void)didMoveToWindow { [super didMoveToWindow]; [self update]; }
- (void)setPaused:(BOOL)y { _paused = y; [self update]; }
- (void)setEnableSetNeedsDisplay:(BOOL)y { _enableSetNeedsDisplay = y; [self update]; }
- (void)setPreferredFramesPerSecond:(NSInteger)n { _preferredFramesPerSecond = n; [self update]; }
- (void)setNeedsDisplay { [super setNeedsDisplay]; if (_enableSetNeedsDisplay) dispatch_async(dispatch_get_main_queue(), ^{ [self draw]; }); }
- (void)drawRect:(CGRect)r {}
- (void)draw {
  if (_delegate) [_delegate drawInMTKView:self]; else [self drawRect:self.bounds];
  _drawable = nil;
}
- (void)releaseDrawables { _drawable = nil; }
- (id<CAMetalDrawable>)currentDrawable { if (!_drawable) _drawable = [[self metal] nextDrawable]; return _drawable; }
- (MTLRenderPassDescriptor *)currentRenderPassDescriptor {
  id<CAMetalDrawable> d = self.currentDrawable;
  if (!d) return nil;
  MTLRenderPassDescriptor *p = [MTLRenderPassDescriptor renderPassDescriptor];
  p.colorAttachments[0].texture = d.texture;
  p.colorAttachments[0].loadAction = MTLLoadActionClear;
  p.colorAttachments[0].clearColor = _clearColor;
  return p;
}
@end

#define NAME(T, k) T const k = @#k;
NAME(MTKTextureLoaderOption, MTKTextureLoaderOptionAllocateMipmaps) NAME(MTKTextureLoaderOption, MTKTextureLoaderOptionGenerateMipmaps) NAME(MTKTextureLoaderOption, MTKTextureLoaderOptionSRGB)
NAME(MTKTextureLoaderOption, MTKTextureLoaderOptionTextureUsage) NAME(MTKTextureLoaderOption, MTKTextureLoaderOptionTextureCPUCacheMode)
NAME(MTKTextureLoaderOption, MTKTextureLoaderOptionTextureStorageMode) NAME(MTKTextureLoaderOption, MTKTextureLoaderOptionOrigin)
NAME(MTKTextureLoaderOrigin, MTKTextureLoaderOriginTopLeft) NAME(MTKTextureLoaderOrigin, MTKTextureLoaderOriginBottomLeft) NAME(MTKTextureLoaderOrigin, MTKTextureLoaderOriginFlippedVertically)
@implementation MTKTextureLoader
- (instancetype)initWithDevice:(id<MTLDevice>)d { if ((self = [super init])) _device = d; return self; }
static id Fail(NSError **e, NSString *what) { if (e) *e = [NSError errorWithDomain:@"MTKTextureLoaderErrorDomain" code:0 userInfo:@{NSLocalizedDescriptionKey : what}]; return nil; }
- (id<MTLTexture>)newTextureWithCGImage:(CGImageRef)i options:(NSDictionary *)o error:(NSError **)e {
  if (!i) return Fail(e, @"There is no image.");
  size_t w = CGImageGetWidth(i), h = CGImageGetHeight(i), stride = w * 4;
  // Red first, alpha multiplied in, top row first, however the image has its pixels
  NSMutableData *px = [NSMutableData dataWithLength:stride * h];
  CGColorSpaceRef rgb = CGColorSpaceCreateDeviceRGB();
  CGContextRef c = CGBitmapContextCreate(px.mutableBytes, w, h, 8, stride, rgb, kCGImageAlphaPremultipliedLast);
  CGColorSpaceRelease(rgb);
  if (!c) return Fail(e, @"The image can't be read.");
  CGContextDrawImage(c, CGRectMake(0, 0, w, h), i); CGContextRelease(c);
  id srgb = o[MTKTextureLoaderOptionSRGB], usage = o[MTKTextureLoaderOptionTextureUsage];
  MTLTextureDescriptor *d = [MTLTextureDescriptor texture2DDescriptorWithPixelFormat:srgb && ![srgb boolValue] ? MTLPixelFormatRGBA8Unorm : MTLPixelFormatRGBA8Unorm_sRGB width:w height:h
      mipmapped:[o[MTKTextureLoaderOptionAllocateMipmaps] boolValue] || [o[MTKTextureLoaderOptionGenerateMipmaps] boolValue]];
  if (usage) d.usage = [usage unsignedIntegerValue];
  id<MTLTexture> t = [_device newTextureWithDescriptor:d];
  if (!t) return Fail(e, @"The image is too large for a texture.");
  NSString *origin = o[MTKTextureLoaderOptionOrigin];
  bool flip = [origin isEqual:MTKTextureLoaderOriginBottomLeft] || [origin isEqual:MTKTextureLoaderOriginFlippedVertically];
  for (size_t y = 0; y < h; y++) [t replaceRegion:MTLRegionMake2D(0, flip ? h - 1 - y : y, w, 1) mipmapLevel:0 withBytes:(const uint8_t *)px.bytes + y * stride bytesPerRow:stride];
  return t;
}
- (id<MTLTexture>)newTextureWithData:(NSData *)data options:(NSDictionary *)o error:(NSError **)e {
  CGImageSourceRef s = CGImageSourceCreateWithData((__bridge CFDataRef)data, NULL);
  id i = s ? (__bridge_transfer id)CGImageSourceCreateImageAtIndex(s, 0, NULL) : nil;
  if (s) CFRelease(s);
  return [self newTextureWithCGImage:(__bridge CGImageRef)i options:o error:e];
}
- (id<MTLTexture>)newTextureWithContentsOfURL:(NSURL *)u options:(NSDictionary *)o error:(NSError **)e {
  NSData *d = [NSData dataWithContentsOfURL:u];
  return d ? [self newTextureWithData:d options:o error:e] : Fail(e, @"The file can't be read.");
}
@end

// MARK: Metal Performance Shaders
@interface NSObject (SIMMTLWork)
- (void)simRun:(dispatch_block_t)b;
@end
typedef __attribute__((ext_vector_type(4))) float Pixel;
typedef struct { NSInteger width, height; int channels; Pixel *data; } Pixels;
static int Channels(MTLPixelFormat f) {
  switch (f) {
    case MTLPixelFormatA8Unorm: case MTLPixelFormatR8Unorm: case MTLPixelFormatR8Unorm_sRGB: case MTLPixelFormatR16Float: case MTLPixelFormatR32Float: return 1;
    case MTLPixelFormatRG8Unorm: case MTLPixelFormatRG16Float: case MTLPixelFormatRG32Float: return 2;
    case MTLPixelFormatRGBA8Unorm: case MTLPixelFormatRGBA8Unorm_sRGB: case MTLPixelFormatBGRA8Unorm: case MTLPixelFormatBGRA8Unorm_sRGB: case MTLPixelFormatRGBA16Float: case MTLPixelFormatRGBA32Float: return 4;
    default: return 0;
  }
}
static int Bytes(MTLPixelFormat f) {
  switch (f) {
    case MTLPixelFormatR16Float: case MTLPixelFormatRG16Float: case MTLPixelFormatRGBA16Float: return 2;
    case MTLPixelFormatR32Float: case MTLPixelFormatRG32Float: case MTLPixelFormatRGBA32Float: return 4;
    default: return 1;
  }
}
static BOOL Swapped(MTLPixelFormat f) { return f == MTLPixelFormatBGRA8Unorm || f == MTLPixelFormatBGRA8Unorm_sRGB; }
static BOOL Curved(MTLPixelFormat f) { return f == MTLPixelFormatR8Unorm_sRGB || f == MTLPixelFormatRGBA8Unorm_sRGB || f == MTLPixelFormatBGRA8Unorm_sRGB; }
static float Linear(float v) { return v <= 0.04045f ? v / 12.92f : powf((v + 0.055f) / 1.055f, 2.4f); }
static float Curve(float v) { return v <= 0.0031308f ? v * 12.92f : 1.055f * powf(v, 1 / 2.4f) - 0.055f; }
/// The texture as shaders read it. `data` is NULL for formats that aren't known here, and has to be freed.
static Pixels Read(id<MTLTexture> t) {
  MTLPixelFormat f = t.pixelFormat;
  int n = Channels(f), b = Bytes(f);
  Pixels p = {t.width, t.height, n, NULL};
  if (!n) return p;
  size_t stride = p.width * n * b;
  uint8_t *raw = malloc(stride * p.height);
  [t getBytes:raw bytesPerRow:stride fromRegion:MTLRegionMake2D(0, 0, p.width, p.height) mipmapLevel:0];
  p.data = aligned_alloc(16, sizeof(Pixel) * p.width * p.height);
  float table[256];
  for (int i = 0; i < 256; i++) table[i] = Curved(f) ? Linear(i / 255.f) : i / 255.f;
  for (NSInteger i = 0; i < p.width * p.height; i++) {
    Pixel v = {0, 0, 0, 1};
    for (int c = 0; c < n; c++) {
      size_t at = i * n + c;
      v[c] = b == 1 ? c == 3 ? raw[at] / 255.f : table[raw[at]] : b == 2 ? ((__fp16 *)raw)[at] : ((float *)raw)[at];
    }
    p.data[i] = Swapped(f) ? v.zyxw : v;
  }
  free(raw);
  return p;
}
static void Write(Pixels p, id<MTLTexture> t, NSInteger x, NSInteger y) {
  MTLPixelFormat f = t.pixelFormat;
  int n = Channels(f), b = Bytes(f);
  if (!n || p.width < 1 || p.height < 1) return;
  size_t stride = p.width * n * b;
  uint8_t *raw = malloc(stride * p.height);
  for (NSInteger i = 0; i < p.width * p.height; i++) {
    Pixel v = Swapped(f) ? p.data[i].zyxw : p.data[i];
    for (int c = 0; c < n; c++) {
      size_t at = i * n + c;
      if (b == 4) ((float *)raw)[at] = v[c];
      else if (b == 2) ((__fp16 *)raw)[at] = v[c];
      else { float w = fmaxf(0, fminf(1, v[c])); raw[at] = lrintf((Curved(f) && c < 3 ? Curve(w) : w) * 255); }
    }
  }
  [t replaceRegion:MTLRegionMake2D(x, y, p.width, p.height) mipmapLevel:0 withBytes:raw bytesPerRow:stride];
  free(raw);
}
static Pixel At(Pixels p, NSInteger x, NSInteger y, BOOL clamp) {
  if (x < 0 || y < 0 || x >= p.width || y >= p.height) {
    if (!clamp) return (Pixel){0, 0, 0, p.channels == 4 ? 0 : 1};
    x = MAX(0, MIN(p.width - 1, x)), y = MAX(0, MIN(p.height - 1, y));
  }
  return p.data[y * p.width + x];
}
static Pixels Blank(NSInteger w, NSInteger h) { return (Pixels){w, h, 4, aligned_alloc(16, sizeof(Pixel) * MAX(1, w) * MAX(1, h))}; }
/// One result per pixel of the clip rectangle, on several cores.
static Pixels Each(NSInteger w, NSInteger h, Pixel (^make)(NSInteger x, NSInteger y)) {
  Pixels r = Blank(w, h);
  dispatch_apply(h, dispatch_get_global_queue(0, 0), ^(size_t y) { for (NSInteger x = 0; x < w; x++) r.data[y * w + x] = make(x, y); });
  return r;
}

BOOL MPSSupportsMTLDevice(id<MTLDevice> d) { return d != nil; }
@implementation MPSKernel
- (instancetype)initWithDevice:(id<MTLDevice>)d { if ((self = [super init])) _device = d; return self; }
@end
@implementation MPSUnaryImageKernel
- (instancetype)initWithDevice:(id<MTLDevice>)d {
  if ((self = [super initWithDevice:d])) _clipRect = MTLRegionMake3D(0, 0, 0, NSUIntegerMax, NSUIntegerMax, NSUIntegerMax);
  return self;
}
/// The pixels of the clip rectangle. The first one belongs at x, y of the destination.
- (Pixels)simFrom:(Pixels)p to:(MTLSize)whole x:(NSInteger)x y:(NSInteger)y width:(NSInteger)w height:(NSInteger)h { return Each(w, h, ^(NSInteger u, NSInteger v) { return At(p, x + u, y + v, YES); }); }
- (void)encodeToCommandBuffer:(id<MTLCommandBuffer>)b sourceTexture:(id<MTLTexture>)s destinationTexture:(id<MTLTexture>)d {
  MTLRegion c = _clipRect;
  NSInteger x = MIN(c.origin.x, d.width), y = MIN(c.origin.y, d.height), w = MIN(c.size.width, d.width - x), h = MIN(c.size.height, d.height - y);
  [(id)b simRun:^{
    Pixels p = Read(s);
    if (!p.data) return;
    Pixels r = [self simFrom:p to:MTLSizeMake(d.width, d.height, 1) x:x y:y width:w height:h];
    Write(r, d, x, y);
    free(p.data), free(r.data);
  }];
}
@end
@implementation MPSImageGaussianBlur
- (instancetype)initWithDevice:(id<MTLDevice>)d sigma:(float)s { if ((self = [super initWithDevice:d])) _sigma = s; return self; }
- (Pixels)simFrom:(Pixels)p to:(MTLSize)whole x:(NSInteger)x y:(NSInteger)y width:(NSInteger)w height:(NSInteger)h {
  NSInteger r = MAX(0, ceilf(_sigma * 3));
  BOOL clamp = self.edgeMode == MPSImageEdgeModeClamp;
  float *k = malloc(sizeof(float) * (2 * r + 1)), sum = 0;
  for (NSInteger i = -r; i <= r; i++) sum += k[i + r] = _sigma > 0 ? expf(-(float)(i * i) / (2 * _sigma * _sigma)) : 1;
  for (NSInteger i = 0; i <= 2 * r; i++) k[i] /= sum;
  // Across first, with the rows above and below that the second step needs
  Pixels across = Each(w, h + 2 * r, ^(NSInteger u, NSInteger v) {
    Pixel t = 0;
    for (NSInteger i = -r; i <= r; i++) t += k[i + r] * At(p, x + u + i, y + v - r, clamp);
    return t;
  });
  Pixels result = Each(w, h, ^(NSInteger u, NSInteger v) {
    Pixel t = 0;
    for (NSInteger i = 0; i <= 2 * r; i++) t += k[i] * across.data[(v + i) * w + u];
    return t;
  });
  free(k), free(across.data);
  return result;
}
@end
@implementation MPSImageConvolution {
  NSInteger _w, _h;
  NSData *_weights;
}
- (instancetype)initWithDevice:(id<MTLDevice>)d kernelWidth:(NSUInteger)w kernelHeight:(NSUInteger)h weights:(const float *)k {
  if ((self = [super initWithDevice:d])) _w = w, _h = h, _weights = [NSData dataWithBytes:k length:w * h * sizeof(float)];
  return self;
}
- (Pixels)simFrom:(Pixels)p to:(MTLSize)whole x:(NSInteger)x y:(NSInteger)y width:(NSInteger)w height:(NSInteger)h {
  const float *k = _weights.bytes;
  NSInteger kw = _w, kh = _h;
  BOOL clamp = self.edgeMode == MPSImageEdgeModeClamp;
  float bias = _bias;
  return Each(w, h, ^(NSInteger u, NSInteger v) {
    Pixel t = bias;
    for (NSInteger j = 0; j < kh; j++) for (NSInteger i = 0; i < kw; i++) t += k[j * kw + i] * At(p, x + u + i - kw / 2, y + v + j - kh / 2, clamp);
    return t;
  });
}
@end
@implementation MPSImageScale {
  MPSScaleTransform _transform;
  BOOL _given;
}
- (const MPSScaleTransform *)scaleTransform { return _given ? &_transform : NULL; }
- (void)setScaleTransform:(const MPSScaleTransform *)t { if ((_given = t != NULL)) _transform = *t; }
static float Tent(float x) { return fmaxf(0, 1 - fabsf(x)); }
static float Lanczos(float x) { x = fabsf(x) * (float)M_PI; return x < 1e-4f ? 1 : x >= 3 * (float)M_PI ? 0 : 3 * sinf(x) * sinf(x / 3) / (x * x); }
- (float (*)(float))simFilter { return Lanczos; }
- (int)simReach { return 3; }
/// One direction at a time. When a picture gets smaller, each new pixel takes in all that it covers.
- (Pixels)simFrom:(Pixels)p to:(MTLSize)whole x:(NSInteger)x y:(NSInteger)y width:(NSInteger)w height:(NSInteger)h {
  MPSScaleTransform t = _given ? _transform : (MPSScaleTransform){(double)whole.width / p.width, (double)whole.height / p.height, 0, 0};
  float (*filter)(float) = self.simFilter;
  int reach = self.simReach;
  Pixel (^sample)(double, double, Pixel (^)(NSInteger)) = ^(double place, double scale, Pixel (^get)(NSInteger)) {
    double wide = MAX(1, 1 / scale), total = 0;
    Pixel sum = 0;
    for (NSInteger i = ceil(place - reach * wide); i <= floor(place + reach * wide); i++) { float k = filter((i - place) / wide); sum += k * get(i); total += k; }
    return (Pixel)(sum / (float)(total ?: 1));
  };
  Pixels across = Each(w, p.height, ^(NSInteger u, NSInteger v) { return sample((x + u + 0.5 - t.translateX) / t.scaleX - 0.5, t.scaleX, ^(NSInteger i) { return At(p, i, v, YES); }); });
  Pixels result = Each(w, h, ^(NSInteger u, NSInteger v) { return sample((y + v + 0.5 - t.translateY) / t.scaleY - 0.5, t.scaleY, ^(NSInteger i) { return At(across, u, i, YES); }); });
  free(across.data);
  return result;
}
@end
@implementation MPSImageBilinearScale
- (float (*)(float))simFilter { return Tent; }
- (int)simReach { return 1; }
@end
@implementation MPSImageLanczosScale
@end
@implementation MPSImageHistogram {
  char _info[sizeof(MPSImageHistogramInfo)];  // libobjc2 moves fields without keeping them on 16 bytes, which vectors need
}
@dynamic histogramInfo;
- (MPSImageHistogramInfo)histogramInfo { MPSImageHistogramInfo i; memcpy(&i, _info, sizeof i); return i; }
- (instancetype)initWithDevice:(id<MTLDevice>)d histogramInfo:(const MPSImageHistogramInfo *)i {
  if ((self = [super initWithDevice:d])) memcpy(_info, i, sizeof *i), _zeroHistogram = YES, _clipRectSource = MTLRegionMake3D(0, 0, 0, NSUIntegerMax, NSUIntegerMax, NSUIntegerMax);
  return self;
}
- (int)simChannels:(MTLPixelFormat)f { int n = Channels(f); return n == 4 && !self.histogramInfo.histogramForAlpha ? 3 : n; }
- (size_t)histogramSizeForSourceFormat:(MTLPixelFormat)f { return self.histogramInfo.numberOfHistogramEntries * sizeof(uint32_t) * [self simChannels:f]; }
- (void)encodeToCommandBuffer:(id<MTLCommandBuffer>)b sourceTexture:(id<MTLTexture>)s histogram:(id<MTLBuffer>)to histogramOffset:(NSUInteger)o {
  int n = [self simChannels:s.pixelFormat];
  BOOL zero = _zeroHistogram;
  MTLRegion c = _clipRectSource;
  size_t size = [self histogramSizeForSourceFormat:s.pixelFormat];
  [(id)b simRun:^{
    MPSImageHistogramInfo info = self.histogramInfo;
    NSInteger entries = info.numberOfHistogramEntries;
    uint32_t *out = (uint32_t *)((uint8_t *)to.contents + o);
    if (zero) memset(out, 0, size);
    Pixels p = Read(s);
    if (!p.data) return;
    NSInteger x = MIN(c.origin.x, p.width), y = MIN(c.origin.y, p.height), w = MIN(c.size.width, p.width - x), h = MIN(c.size.height, p.height - y);
    for (NSInteger v = y; v < y + h; v++) for (NSInteger u = x; u < x + w; u++) for (int i = 0; i < n; i++) {
      float at = (p.data[v * p.width + u][i] - info.minPixelValue[i]) / (info.maxPixelValue[i] - info.minPixelValue[i]) * (entries - 1);
      out[i * entries + (at > 0 ? MIN(lrintf(at), entries - 1) : 0)]++;
    }
    free(p.data);
  }];
}
@end
