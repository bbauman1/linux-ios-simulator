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
  NSData *px = CGDataProviderCopyNSData(CGImageGetDataProvider(i));  // red first, alpha multiplied in, top row first
  if (px.length < stride * h) return Fail(e, @"The image can't be read.");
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

BOOL MPSSupportsMTLDevice(id<MTLDevice> d) { return d != nil; }
@implementation MPSKernel
- (instancetype)initWithDevice:(id<MTLDevice>)d { if ((self = [super init])) _device = d; return self; }
@end
@implementation MPSUnaryImageKernel
- (void)encodeToCommandBuffer:(id<MTLCommandBuffer>)b sourceTexture:(id<MTLTexture>)s destinationTexture:(id<MTLTexture>)d {
  if (s.width != d.width || s.height != d.height) return;
  id<MTLBlitCommandEncoder> e = [b blitCommandEncoder];
  [e copyFromTexture:s sourceSlice:0 sourceLevel:0 sourceOrigin:MTLOriginMake(0, 0, 0) sourceSize:MTLSizeMake(s.width, s.height, 1) toTexture:d destinationSlice:0 destinationLevel:0 destinationOrigin:MTLOriginMake(0, 0, 0)];
  [e endEncoding];
}
@end
@implementation MPSImageGaussianBlur
- (instancetype)initWithDevice:(id<MTLDevice>)d sigma:(float)s { if ((self = [super initWithDevice:d])) _sigma = s; return self; }
@end
@implementation MPSImageConvolution
- (instancetype)initWithDevice:(id<MTLDevice>)d kernelWidth:(NSUInteger)w kernelHeight:(NSUInteger)h weights:(const float *)k { return [super initWithDevice:d]; }
@end
@implementation MPSImageScale
@end
@implementation MPSImageBilinearScale
@end
@implementation MPSImageLanczosScale
@end
@implementation MPSImageHistogram
- (instancetype)initWithDevice:(id<MTLDevice>)d histogramInfo:(const MPSImageHistogramInfo *)i { if ((self = [super initWithDevice:d])) { _histogramInfo = *i; _zeroHistogram = YES; } return self; }
- (size_t)histogramSizeForSourceFormat:(MTLPixelFormat)f {
  bool one = f == MTLPixelFormatA8Unorm || f == MTLPixelFormatR8Unorm || f == MTLPixelFormatR16Float || f == MTLPixelFormatR32Float;
  return _histogramInfo.numberOfHistogramEntries * sizeof(uint32_t) * (one ? 1 : _histogramInfo.histogramForAlpha ? 4 : 3);
}
- (void)encodeToCommandBuffer:(id<MTLCommandBuffer>)b sourceTexture:(id<MTLTexture>)s histogram:(id<MTLBuffer>)h histogramOffset:(NSUInteger)o {
  if (!_zeroHistogram) return;
  id<MTLBlitCommandEncoder> e = [b blitCommandEncoder];
  [e fillBuffer:h range:NSMakeRange(o, [self histogramSizeForSourceFormat:s.pixelFormat]) value:0];
  [e endEncoding];
}
@end
