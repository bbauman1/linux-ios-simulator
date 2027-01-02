// Metal on the processor: textures and buffers in ordinary memory. A command buffer's work runs when it is committed, in order.
// Shaders run if the library was compiled by metal/metalc. MetalDraw.cpp does the drawing.
#import <Metal/Metal.h>
#import "SIMBridge.h"
#import "MetalDraw.h"
#include <dlfcn.h>
#include <spawn.h>
#include <sys/wait.h>
#include <unistd.h>

#pragma mark IOSurface

#define NAME(k) const CFStringRef k = (__bridge const CFStringRef)@#k;
NAME(kIOSurfaceWidth) NAME(kIOSurfaceHeight) NAME(kIOSurfaceBytesPerElement) NAME(kIOSurfaceBytesPerRow) NAME(kIOSurfacePixelFormat) NAME(kIOSurfaceAllocSize) NAME(kIOSurfaceColorSpace)
enum { TypeSurface = 120 };
@interface SIMSurface : NSObject { @public size_t _w, _h, _stride, _bpp; uint32_t _format; void *_bytes; NSMutableDictionary *_values; }
@end
static _Atomic uint64_t gDrawn;  // goes up when anything may have been drawn into a surface
@implementation SIMSurface
SIM_TYPE_ID(TypeSurface)
- (void)dealloc { free(_bytes); }
// For a CALayer that has this as its contents
- (uint64_t)simChanges { return gDrawn; }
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
static SIMSurface *S(IOSurfaceRef s) { return (__bridge SIMSurface *)(void *)s; }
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
int32_t IOSurfaceUnlock(IOSurfaceRef s, IOSurfaceLockOptions o, uint32_t *seed) { gDrawn++; if (seed) *seed = 0; return 0; }
void IOSurfaceSetValue(IOSurfaceRef s, CFStringRef k, CFTypeRef v) { @synchronized(S(s)) { S(s)->_values[(__bridge NSString *)k] = (__bridge id)v; } }
CFTypeRef IOSurfaceCopyValue(IOSurfaceRef s, CFStringRef k) { @synchronized(S(s)) { return (__bridge_retained CFTypeRef)S(s)->_values[(__bridge NSString *)k]; } }
void IOSurfaceRemoveValue(IOSurfaceRef s, CFStringRef k) { @synchronized(S(s)) { [S(s)->_values removeObjectForKey:(__bridge NSString *)k]; } }
CFTypeID IOSurfaceGetTypeID(void) { return TypeSurface; }

#pragma mark Descriptors

@implementation MTLTextureDescriptor
- (instancetype)init {
  if ((self = [super init])) {
    _textureType = MTLTextureType2D; _pixelFormat = MTLPixelFormatRGBA8Unorm; _usage = MTLTextureUsageShaderRead; _allowGPUOptimizedContents = YES;
    _width = _height = _depth = _mipmapLevelCount = _sampleCount = _arrayLength = 1;
  }
  return self;
}
+ (MTLTextureDescriptor *)texture2DDescriptorWithPixelFormat:(MTLPixelFormat)f width:(NSUInteger)w height:(NSUInteger)h mipmapped:(BOOL)mipmapped {
  MTLTextureDescriptor *d = [self new];
  d.pixelFormat = f; d.width = w; d.height = h;
  if (mipmapped) for (NSUInteger most = MAX(w, h); most > 1; most /= 2) d.mipmapLevelCount++;
  return d;
}
- (MTLResourceOptions)resourceOptions { return _cpuCacheMode | _storageMode << 4 | _hazardTrackingMode << 8; }
- (void)setResourceOptions:(MTLResourceOptions)o { _cpuCacheMode = o & 15; _storageMode = o >> 4 & 15; _hazardTrackingMode = o >> 8 & 3; }
- (id)copyWithZone:(NSZone *)z {
  MTLTextureDescriptor *d = [MTLTextureDescriptor new];
  d->_textureType = _textureType; d->_pixelFormat = _pixelFormat; d->_width = _width; d->_height = _height; d->_depth = _depth;
  d->_mipmapLevelCount = _mipmapLevelCount; d->_sampleCount = _sampleCount; d->_arrayLength = _arrayLength; d->_cpuCacheMode = _cpuCacheMode;
  d->_storageMode = _storageMode; d->_hazardTrackingMode = _hazardTrackingMode; d->_usage = _usage; d->_allowGPUOptimizedContents = _allowGPUOptimizedContents;
  return d;
}
@end
@implementation MTLSamplerDescriptor
- (instancetype)init { if ((self = [super init])) { _normalizedCoordinates = YES; _maxAnisotropy = 1; _lodMaxClamp = FLT_MAX; } return self; }
- (id)copyWithZone:(NSZone *)z {
  MTLSamplerDescriptor *d = [MTLSamplerDescriptor new];
  d->_minFilter = _minFilter; d->_magFilter = _magFilter; d->_mipFilter = _mipFilter; d->_maxAnisotropy = _maxAnisotropy;
  d->_sAddressMode = _sAddressMode; d->_tAddressMode = _tAddressMode; d->_rAddressMode = _rAddressMode; d->_normalizedCoordinates = _normalizedCoordinates;
  d->_lodMinClamp = _lodMinClamp; d->_lodMaxClamp = _lodMaxClamp; d->_compareFunction = _compareFunction; d->_label = _label;
  return d;
}
@end
@implementation MTLStencilDescriptor
- (instancetype)init { if ((self = [super init])) { _stencilCompareFunction = MTLCompareFunctionAlways; _readMask = _writeMask = UINT32_MAX; } return self; }
- (id)copyWithZone:(NSZone *)z {
  MTLStencilDescriptor *d = [MTLStencilDescriptor new];
  d->_stencilCompareFunction = _stencilCompareFunction; d->_stencilFailureOperation = _stencilFailureOperation; d->_depthFailureOperation = _depthFailureOperation;
  d->_depthStencilPassOperation = _depthStencilPassOperation; d->_readMask = _readMask; d->_writeMask = _writeMask;
  return d;
}
@end
@implementation MTLDepthStencilDescriptor
- (instancetype)init {
  if ((self = [super init])) { _depthCompareFunction = MTLCompareFunctionAlways; self.frontFaceStencil = nil; self.backFaceStencil = nil; }
  return self;
}
- (void)setFrontFaceStencil:(MTLStencilDescriptor *)d { _frontFaceStencil = [d copy] ?: [MTLStencilDescriptor new]; }
- (void)setBackFaceStencil:(MTLStencilDescriptor *)d { _backFaceStencil = [d copy] ?: [MTLStencilDescriptor new]; }
- (id)copyWithZone:(NSZone *)z {
  MTLDepthStencilDescriptor *d = [MTLDepthStencilDescriptor new];
  d->_depthCompareFunction = _depthCompareFunction; d->_depthWriteEnabled = _depthWriteEnabled; d->_label = _label;
  d.frontFaceStencil = _frontFaceStencil; d.backFaceStencil = _backFaceStencil;
  return d;
}
@end
@interface MTLFunctionConstantValues () { @public NSMutableDictionary<NSNumber *, NSData *> *_values; NSMutableDictionary<NSString *, NSData *> *_named; }
@end
// How many numbers a constant has, and how large each is.
static size_t ConstantSize(MTLDataType t, size_t *each) {
  static const struct { int first, last, size; } kinds[] = {{3, 6, 4}, {16, 19, 2}, {29, 36, 4}, {37, 44, 2}, {45, 56, 1}, {81, 88, 8}};  // each has its vectors of one to four in turn
  for (int k = 0; k < 6; k++) if ((int)t >= kinds[k].first && (int)t <= kinds[k].last) { *each = kinds[k].size; return ((int)t - kinds[k].first) % 4 + 1; }
  *each = 4; return 1;
}
static NSData *ConstantData(const void *v, MTLDataType t) {
  uint8_t copy[32] = {0};
  size_t each, n = ConstantSize(t, &each);
  if (t >= MTLDataTypeHalf && t <= MTLDataTypeHalf4) {  // `half` is a float in compiled shaders
    for (size_t i = 0; i < n; i++) {
      uint16_t h; memcpy(&h, (const char *)v + i * 2, 2);
      const int e = h >> 10 & 31, m = h & 1023;
      const float f = (h & 0x8000 ? -1 : 1) * (e == 31 ? (m ? NAN : INFINITY) : e ? ldexpf(1024 + m, e - 25) : ldexpf(m, -24));
      memcpy(copy + i * 4, &f, 4);
    }
  } else memcpy(copy, v, n * each);
  return [NSData dataWithBytes:copy length:sizeof copy];
}
@implementation MTLFunctionConstantValues
- (void)setConstantValue:(const void *)v type:(MTLDataType)t atIndex:(NSUInteger)i {
  if (!_values) _values = [NSMutableDictionary dictionary];
  _values[@(i)] = ConstantData(v, t);
}
- (void)setConstantValue:(const void *)v type:(MTLDataType)t withName:(NSString *)n {
  if (!_named) _named = [NSMutableDictionary dictionary];
  _named[n] = ConstantData(v, t);
}
- (void)reset { _values = nil; _named = nil; }
- (id)copyWithZone:(NSZone *)z { MTLFunctionConstantValues *v = [MTLFunctionConstantValues new]; v->_values = [_values mutableCopy]; v->_named = [_named mutableCopy]; return v; }
@end
@implementation MTLCompileOptions
- (id)copyWithZone:(NSZone *)z { MTLCompileOptions *o = [MTLCompileOptions new]; o->_fastMathEnabled = _fastMathEnabled; o->_preprocessorMacros = _preprocessorMacros; return o; }
@end
@implementation MTLRenderPipelineReflection
@end
@implementation MTLComputePipelineReflection
@end
@implementation MTLBinaryArchiveDescriptor
- (id)copyWithZone:(NSZone *)z { MTLBinaryArchiveDescriptor *d = [MTLBinaryArchiveDescriptor new]; d->_url = _url; return d; }
@end

// Descriptor arrays make an entry when it is first asked for. Setting one stores a copy, and nil resets it.
#define ARRAY(Name, Item) \
  @implementation Name { NSMutableDictionary<NSNumber *, Item *> *_items; } \
  - (Item *)objectAtIndexedSubscript:(NSUInteger)i { \
    if (!_items) _items = [NSMutableDictionary dictionary]; \
    Item *d = _items[@(i)]; \
    if (!d) _items[@(i)] = d = [Item new]; \
    return d; \
  } \
  - (void)setObject:(Item *)d atIndexedSubscript:(NSUInteger)i { [self objectAtIndexedSubscript:i]; _items[@(i)] = [d copy] ?: [Item new]; } \
  - (void)take:(Name *)o { for (NSNumber *k in o->_items) self[k.unsignedIntegerValue] = o->_items[k]; } \
  - (NSArray<NSNumber *> *)used { return _items.allKeys ?: @[]; } \
  @end
ARRAY(MTLVertexAttributeDescriptorArray, MTLVertexAttributeDescriptor)
ARRAY(MTLVertexBufferLayoutDescriptorArray, MTLVertexBufferLayoutDescriptor)
ARRAY(MTLRenderPipelineColorAttachmentDescriptorArray, MTLRenderPipelineColorAttachmentDescriptor)
ARRAY(MTLRenderPassColorAttachmentDescriptorArray, MTLRenderPassColorAttachmentDescriptor)

@implementation MTLVertexAttributeDescriptor
- (id)copyWithZone:(NSZone *)z { MTLVertexAttributeDescriptor *d = [MTLVertexAttributeDescriptor new]; d->_format = _format; d->_offset = _offset; d->_bufferIndex = _bufferIndex; return d; }
@end
@implementation MTLVertexBufferLayoutDescriptor
- (instancetype)init { if ((self = [super init])) { _stepRate = 1; _stepFunction = MTLVertexStepFunctionPerVertex; } return self; }
- (id)copyWithZone:(NSZone *)z { MTLVertexBufferLayoutDescriptor *d = [MTLVertexBufferLayoutDescriptor new]; d->_stride = _stride; d->_stepRate = _stepRate; d->_stepFunction = _stepFunction; return d; }
@end
@implementation MTLVertexDescriptor
+ (MTLVertexDescriptor *)vertexDescriptor { return [self new]; }
- (instancetype)init { if ((self = [super init])) { _attributes = [MTLVertexAttributeDescriptorArray new]; _layouts = [MTLVertexBufferLayoutDescriptorArray new]; } return self; }
- (id)copyWithZone:(NSZone *)z { MTLVertexDescriptor *d = [MTLVertexDescriptor new]; [d->_attributes take:_attributes]; [d->_layouts take:_layouts]; return d; }
@end
@implementation MTLRenderPipelineColorAttachmentDescriptor
- (instancetype)init {
  if ((self = [super init])) { _sourceRGBBlendFactor = _sourceAlphaBlendFactor = MTLBlendFactorOne; _writeMask = MTLColorWriteMaskAll; }
  return self;
}
- (id)copyWithZone:(NSZone *)z {
  MTLRenderPipelineColorAttachmentDescriptor *d = [MTLRenderPipelineColorAttachmentDescriptor new];
  d->_pixelFormat = _pixelFormat; d->_blendingEnabled = _blendingEnabled; d->_writeMask = _writeMask;
  d->_sourceRGBBlendFactor = _sourceRGBBlendFactor; d->_destinationRGBBlendFactor = _destinationRGBBlendFactor; d->_rgbBlendOperation = _rgbBlendOperation;
  d->_sourceAlphaBlendFactor = _sourceAlphaBlendFactor; d->_destinationAlphaBlendFactor = _destinationAlphaBlendFactor; d->_alphaBlendOperation = _alphaBlendOperation;
  return d;
}
@end
@implementation MTLRenderPipelineDescriptor
- (instancetype)init { if ((self = [super init])) [self reset]; return self; }
- (void)reset {
  _label = nil; _vertexFunction = _fragmentFunction = nil; _vertexDescriptor = nil; _rasterSampleCount = 1; _alphaToCoverageEnabled = NO; _rasterizationEnabled = YES;
  _colorAttachments = [MTLRenderPipelineColorAttachmentDescriptorArray new]; _depthAttachmentPixelFormat = _stencilAttachmentPixelFormat = MTLPixelFormatInvalid; _binaryArchives = nil;
}
- (NSUInteger)sampleCount { return _rasterSampleCount; }
- (void)setSampleCount:(NSUInteger)n { _rasterSampleCount = n; }
- (id)copyWithZone:(NSZone *)z {
  MTLRenderPipelineDescriptor *d = [MTLRenderPipelineDescriptor new];
  d->_label = _label; d->_vertexFunction = _vertexFunction; d->_fragmentFunction = _fragmentFunction; d->_vertexDescriptor = [_vertexDescriptor copy];
  d->_rasterSampleCount = _rasterSampleCount; d->_alphaToCoverageEnabled = _alphaToCoverageEnabled; d->_rasterizationEnabled = _rasterizationEnabled;
  [d->_colorAttachments take:_colorAttachments]; d->_depthAttachmentPixelFormat = _depthAttachmentPixelFormat;
  d->_stencilAttachmentPixelFormat = _stencilAttachmentPixelFormat; d->_binaryArchives = _binaryArchives;
  return d;
}
@end
@implementation MTLComputePipelineDescriptor
- (id)copyWithZone:(NSZone *)z {
  MTLComputePipelineDescriptor *d = [MTLComputePipelineDescriptor new];
  d->_label = _label; d->_computeFunction = _computeFunction; d->_binaryArchives = _binaryArchives;
  d->_threadGroupSizeIsMultipleOfThreadExecutionWidth = _threadGroupSizeIsMultipleOfThreadExecutionWidth;
  return d;
}
@end
@implementation MTLRenderPassAttachmentDescriptor
- (id)copyWithZone:(NSZone *)z {
  MTLRenderPassAttachmentDescriptor *d = [[self class] new];
  d->_texture = _texture; d->_resolveTexture = _resolveTexture; d->_level = _level; d->_slice = _slice; d->_depthPlane = _depthPlane;
  d->_resolveLevel = _resolveLevel; d->_resolveSlice = _resolveSlice; d->_loadAction = _loadAction; d->_storeAction = _storeAction;
  return d;
}
@end
@implementation MTLRenderPassColorAttachmentDescriptor
- (instancetype)init { if ((self = [super init])) { _clearColor.alpha = 1; self.storeAction = MTLStoreActionStore; } return self; }
- (id)copyWithZone:(NSZone *)z { MTLRenderPassColorAttachmentDescriptor *d = [super copyWithZone:z]; d->_clearColor = _clearColor; return d; }
@end
@implementation MTLRenderPassDepthAttachmentDescriptor
- (instancetype)init { if ((self = [super init])) { _clearDepth = 1; self.loadAction = MTLLoadActionClear; } return self; }
- (id)copyWithZone:(NSZone *)z { MTLRenderPassDepthAttachmentDescriptor *d = [super copyWithZone:z]; d->_clearDepth = _clearDepth; return d; }
@end
@implementation MTLRenderPassStencilAttachmentDescriptor
- (instancetype)init { if ((self = [super init])) self.loadAction = MTLLoadActionClear; return self; }
- (id)copyWithZone:(NSZone *)z { MTLRenderPassStencilAttachmentDescriptor *d = [super copyWithZone:z]; d->_clearStencil = _clearStencil; return d; }
@end
@implementation MTLRenderPassDescriptor
+ (MTLRenderPassDescriptor *)renderPassDescriptor { return [self new]; }
- (instancetype)init {
  if ((self = [super init])) { _colorAttachments = [MTLRenderPassColorAttachmentDescriptorArray new]; self.depthAttachment = nil; self.stencilAttachment = nil; }
  return self;
}
- (void)setDepthAttachment:(MTLRenderPassDepthAttachmentDescriptor *)d { _depthAttachment = [d copy] ?: [MTLRenderPassDepthAttachmentDescriptor new]; }
- (void)setStencilAttachment:(MTLRenderPassStencilAttachmentDescriptor *)d { _stencilAttachment = [d copy] ?: [MTLRenderPassStencilAttachmentDescriptor new]; }
- (id)copyWithZone:(NSZone *)z {
  MTLRenderPassDescriptor *d = [MTLRenderPassDescriptor new];
  [d->_colorAttachments take:_colorAttachments]; d.depthAttachment = _depthAttachment; d.stencilAttachment = _stencilAttachment;
  d->_renderTargetWidth = _renderTargetWidth; d->_renderTargetHeight = _renderTargetHeight; d->_renderTargetArrayLength = _renderTargetArrayLength;
  return d;
}
@end

#pragma mark Memory

static size_t PixelSize(MTLPixelFormat f) {
  if (f == MTLPixelFormatInvalid) return 0;
  if (f <= MTLPixelFormatR8Sint || f == MTLPixelFormatStencil8) return 1;
  if (f <= MTLPixelFormatRG8Sint || f == MTLPixelFormatDepth16Unorm) return 2;
  if (f < MTLPixelFormatRG32Uint || f == MTLPixelFormatDepth32Float) return 4;
  if (f <= MTLPixelFormatRGBA16Float || f == MTLPixelFormatDepth32Float_Stencil8) return 8;
  return 16;
}
@class SIMMTLDevice;
static id<MTLDevice> Device(void);

@interface SIMMTLBuffer : NSObject <MTLBuffer> { @public uint8_t *_bytes; NSUInteger _length; MTLResourceOptions _options; void (^_free)(void *, NSUInteger); }
@end
@interface SIMMTLTexture : NSObject <MTLTexture> { @public MTLTextureDescriptor *_d; uint8_t *_bytes; size_t _bpp, _stride0; id _owner; BOOL _framebufferOnly; }
@end

#define RESOURCE \
  @synthesize label = _label; \
  - (id<MTLDevice>)device { return Device(); }
@implementation SIMMTLTexture
RESOURCE
- (void)dealloc { if (!_owner) free(_bytes); }
- (MTLStorageMode)storageMode { return _d.storageMode; }
- (MTLCPUCacheMode)cpuCacheMode { return _d.cpuCacheMode; }
- (MTLResourceOptions)resourceOptions { return _d.resourceOptions; }
- (MTLTextureType)textureType { return _d.textureType; }
- (MTLPixelFormat)pixelFormat { return _d.pixelFormat; }
- (NSUInteger)width { return _d.width; }
- (NSUInteger)height { return _d.height; }
- (NSUInteger)depth { return _d.depth; }
- (NSUInteger)mipmapLevelCount { return _d.mipmapLevelCount; }
- (NSUInteger)sampleCount { return _d.sampleCount; }
- (NSUInteger)arrayLength { return _d.arrayLength; }
- (MTLTextureUsage)usage { return _d.usage; }
- (BOOL)isFramebufferOnly { return _framebufferOnly; }
- (IOSurfaceRef)iosurface { return [_owner isKindOfClass:SIMSurface.class] ? (__bridge IOSurfaceRef)_owner : NULL; }
- (id<MTLBuffer>)buffer { return [_owner isKindOfClass:SIMMTLBuffer.class] ? _owner : nil; }
- (NSUInteger)slices { return _d.arrayLength * MAX(1, _d.sampleCount) * (_d.textureType == MTLTextureTypeCube || _d.textureType == MTLTextureTypeCubeArray ? 6 : 1); }
- (MTLSize)sizeAt:(NSUInteger)level { return MTLSizeMake(MAX(1, _d.width >> level), MAX(1, _d.height >> level), MAX(1, _d.depth >> level)); }
- (size_t)strideAt:(NSUInteger)level { return level ? [self sizeAt:level].width * _bpp : _stride0; }
- (size_t)sliceSize {
  size_t n = 0;
  for (NSUInteger l = 0; l < _d.mipmapLevelCount; l++) { MTLSize s = [self sizeAt:l]; n += [self strideAt:l] * s.height * s.depth; }
  return n;
}
- (NSUInteger)allocatedSize { return [self sliceSize] * [self slices]; }
// NULL outside the texture.
- (uint8_t *)at:(MTLOrigin)o level:(NSUInteger)level slice:(NSUInteger)slice {
  if (level >= _d.mipmapLevelCount || slice >= [self slices]) return NULL;
  uint8_t *p = _bytes + slice * [self sliceSize];
  for (NSUInteger l = 0; l < level; l++) { MTLSize s = [self sizeAt:l]; p += [self strideAt:l] * s.height * s.depth; }
  return p + (o.z * [self sizeAt:level].height + o.y) * [self strideAt:level] + o.x * _bpp;
}
static BOOL Fits(MTLOrigin o, MTLSize n, MTLSize all) {
  return o.x <= all.width && n.width <= all.width - o.x && o.y <= all.height && n.height <= all.height - o.y && o.z <= all.depth && n.depth <= all.depth - o.z;
}
// What shaders see. With `one`, only that level, as level 0.
- (TMTexture)shared:(NSUInteger)slice level:(NSUInteger)level one:(BOOL)one {
  TMTexture t = {.format = (uint32_t)_d.pixelFormat, .slices = (uint32_t)([self slices] - slice), .samples = (uint32_t)MAX(1, _d.sampleCount), .slice = [self sliceSize]};
  t.volume = _d.textureType == MTLTextureType3D; t.depth = (uint32_t)[self sizeAt:level].depth;
  for (NSUInteger l = level; l < _d.mipmapLevelCount && t.levels < (one ? 1 : TMLevels); l++, t.levels++) {
    MTLSize s = [self sizeAt:l];
    t.bytes[t.levels] = [self at:MTLOriginMake(0, 0, 0) level:l slice:slice];
    t.width[t.levels] = (uint32_t)s.width; t.height[t.levels] = (uint32_t)s.height; t.stride[t.levels] = [self strideAt:l];
  }
  return t;
}
// Between a rectangle of the texture and memory, in either direction.
- (void)move:(uint8_t *)bytes stride:(size_t)stride image:(size_t)image region:(MTLRegion)r level:(NSUInteger)level slice:(NSUInteger)slice in:(BOOL)in {
  uint8_t *p = [self at:r.origin level:level slice:slice];
  if (in) gDrawn++;
  if (!p || !Fits(r.origin, r.size, [self sizeAt:level])) { NSLog(@"tapsim: Metal copy outside a texture of %lu x %lu", (unsigned long)_d.width, (unsigned long)_d.height); return; }
  if (!stride) stride = r.size.width * _bpp;
  if (!image) image = stride * r.size.height;
  size_t own = [self strideAt:level], plane = own * [self sizeAt:level].height;
  for (NSUInteger z = 0; z < r.size.depth; z++) for (NSUInteger y = 0; y < r.size.height; y++) {
    uint8_t *mine = p + z * plane + y * own, *theirs = bytes + z * image + y * stride;
    if (in) memmove(mine, theirs, r.size.width * _bpp); else memmove(theirs, mine, r.size.width * _bpp);
  }
}
- (void)getBytes:(void *)b bytesPerRow:(NSUInteger)s bytesPerImage:(NSUInteger)i fromRegion:(MTLRegion)r mipmapLevel:(NSUInteger)l slice:(NSUInteger)n { [self move:b stride:s image:i region:r level:l slice:n in:NO]; }
- (void)getBytes:(void *)b bytesPerRow:(NSUInteger)s fromRegion:(MTLRegion)r mipmapLevel:(NSUInteger)l { [self move:b stride:s image:0 region:r level:l slice:0 in:NO]; }
- (void)replaceRegion:(MTLRegion)r mipmapLevel:(NSUInteger)l slice:(NSUInteger)n withBytes:(const void *)b bytesPerRow:(NSUInteger)s bytesPerImage:(NSUInteger)i { [self move:(uint8_t *)b stride:s image:i region:r level:l slice:n in:YES]; }
- (void)replaceRegion:(MTLRegion)r mipmapLevel:(NSUInteger)l withBytes:(const void *)b bytesPerRow:(NSUInteger)s { [self move:(uint8_t *)b stride:s image:0 region:r level:l slice:0 in:YES]; }
- (id<MTLTexture>)newTextureViewWithPixelFormat:(MTLPixelFormat)f {
  if (PixelSize(f) != _bpp) return nil;
  SIMMTLTexture *t = [SIMMTLTexture new];
  t->_d = [_d copy]; t->_d.pixelFormat = f; t->_bytes = _bytes; t->_bpp = _bpp; t->_stride0 = _stride0; t->_owner = self;
  return t;
}
@end
// `bytes` belongs to `owner`. With neither, the texture makes its own.
static SIMMTLTexture *Texture(MTLTextureDescriptor *d, uint8_t *bytes, size_t stride, id owner) {
  size_t bpp = PixelSize(d.pixelFormat);
  if (!bpp || !d.width || !d.height || !d.depth || !d.mipmapLevelCount || !d.arrayLength || d.width > 16384 || d.height > 16384 || d.depth > 2048 || d.arrayLength > 2048) return nil;
  SIMMTLTexture *t = [SIMMTLTexture new];
  t->_d = [d copy]; t->_bpp = bpp; t->_stride0 = stride ?: d.width * bpp; t->_owner = owner;
  t->_bytes = owner ? bytes : calloc(1, t.allocatedSize);
  return t->_bytes ? t : nil;
}

@implementation SIMMTLBuffer
RESOURCE
- (void)dealloc { if (_free) _free(_bytes, _length); }
- (MTLStorageMode)storageMode { return _options >> 4 & 15; }
- (MTLCPUCacheMode)cpuCacheMode { return _options & 15; }
- (MTLResourceOptions)resourceOptions { return _options; }
- (NSUInteger)allocatedSize { return _length; }
- (NSUInteger)length { return _length; }
- (void *)contents { return _bytes; }
- (id<MTLTexture>)newTextureWithDescriptor:(MTLTextureDescriptor *)d offset:(NSUInteger)o bytesPerRow:(NSUInteger)stride {
  size_t row = d.width * PixelSize(d.pixelFormat);
  if (!row || !d.height || stride < row || o > _length || stride * (d.height - 1) + row > _length - o || d.mipmapLevelCount != 1 || d.depth != 1 || d.arrayLength != 1) return nil;
  return Texture(d, _bytes + o, stride, self);
}
@end
static SIMMTLBuffer *Buffer(uint8_t *bytes, NSUInteger n, MTLResourceOptions o, void (^done)(void *, NSUInteger)) {
  if (!bytes) return nil;
  SIMMTLBuffer *b = [SIMMTLBuffer new];
  b->_bytes = bytes; b->_length = n; b->_options = o; b->_free = [done copy];
  return b;
}

#pragma mark States

@class SIMMTLLibrary;
@interface SIMMTLFunction : NSObject <MTLFunction> { @public const TMFunction *_f; MTLFunctionConstantValues *_constants; SIMMTLLibrary *_library; }  // _f is NULL in a library without code
@property(nonatomic) NSString *name;
@end
@implementation SIMMTLFunction
RESOURCE
@end
// Samplers, depth states and pipelines: the descriptor they were made from.
@interface SIMMTLState : NSObject <MTLSamplerState, MTLDepthStencilState, MTLRenderPipelineState, MTLComputePipelineState> { @public id _d; TMSampler _sampler; }
@property(nonatomic) NSString *label;
@end
@implementation SIMMTLState
- (id<MTLDevice>)device { return Device(); }
- (NSUInteger)maxTotalThreadsPerThreadgroup { return 1024; }
- (NSUInteger)threadExecutionWidth { return 32; }
- (NSUInteger)staticThreadgroupMemoryLength { return 0; }
@end
static SIMMTLState *State(NSString *label, id d) { SIMMTLState *s = [SIMMTLState new]; s.label = label; s->_d = [d copy]; return s; }

static NSError *Missing(NSString *what) { return [NSError errorWithDomain:@"MTLLibraryErrorDomain" code:3 userInfo:@{NSLocalizedDescriptionKey : what}]; }
// `_code` is what metalc made. Without it, any name gives a function that draws nothing.
@interface SIMMTLLibrary : NSObject <MTLLibrary> { @public void *_code; NSDictionary<NSString *, NSValue *> *_functions; }
@end
@implementation SIMMTLLibrary
RESOURCE
+ (SIMMTLLibrary *)libraryAt:(NSString *)path {
  SIMMTLLibrary *l = [SIMMTLLibrary new];
  void *code = path ? dlopen([NSFileManager.defaultManager fileSystemRepresentationWithPath:path], RTLD_NOW | RTLD_LOCAL) : NULL;
  TMFunctions ask = code ? (TMFunctions)dlsym(code, "tapsim_metal_functions") : NULL;
  if (!ask) {
    if (path) NSLog(@"tapsim: %@ holds no shaders for this machine, so what they draw stays blank. Compile them with metalc. (%s)", path, code ? "not made by metalc" : dlerror());
    return l;
  }
  uint32_t n = 0;
  const TMFunction *all = ask(TMVersion, &n);
  if (!n) { NSLog(@"tapsim: %@ was compiled by another version of metalc. Compile it again.", path); return l; }
  NSMutableDictionary *d = [NSMutableDictionary dictionary];
  for (uint32_t i = 0; i < n; i++) d[@(all[i].name)] = [NSValue valueWithPointer:&all[i]];
  l->_code = code; l->_functions = d;
  return l;
}
- (NSArray<NSString *> *)functionNames { return _functions.allKeys ?: @[]; }
- (id<MTLFunction>)newFunctionWithName:(NSString *)name {
  if (!name.length || (_functions && !_functions[name])) return nil;
  SIMMTLFunction *f = [SIMMTLFunction new];
  f.name = name; f->_f = _functions[name].pointerValue; f->_library = self;
  return f;
}
- (id<MTLFunction>)newFunctionWithName:(NSString *)name constantValues:(MTLFunctionConstantValues *)v error:(NSError **)e {
  SIMMTLFunction *f = (SIMMTLFunction *)[self newFunctionWithName:name];
  const TMReflection *more = f && f->_f ? f->_f->more : NULL;
  if (f) f->_constants = [v copy];
  if (more && v->_named.count) {
    if (!f->_constants->_values) f->_constants->_values = [NSMutableDictionary dictionary];
    for (uint32_t i = 0; i < more->constantCount; i++) {
      NSData *d = v->_named[@(more->constants[i].name)];
      if (d) f->_constants->_values[@(more->constants[i].index)] = d;
    }
  }
  if (!f && e) *e = Missing([NSString stringWithFormat:@"There is no function named %@.", name]);
  return f;
}
@end
@interface SIMMTLArchive : NSObject <MTLBinaryArchive>
@end
@implementation SIMMTLArchive
RESOURCE
- (BOOL)addRenderPipelineFunctionsWithDescriptor:(MTLRenderPipelineDescriptor *)d error:(NSError **)e { return YES; }
- (BOOL)addComputePipelineFunctionsWithDescriptor:(MTLComputePipelineDescriptor *)d error:(NSError **)e { return YES; }
- (BOOL)serializeToURL:(NSURL *)url error:(NSError **)e { return [[NSData data] writeToURL:url options:NSDataWritingAtomic error:e]; }
@end

#pragma mark Commands

static void Copy(SIMMTLTexture *a, NSUInteger as, NSUInteger al, MTLOrigin ao, MTLSize n, SIMMTLTexture *b, NSUInteger bs, NSUInteger bl, MTLOrigin bo) {
  if (!a || !b || a->_bpp != b->_bpp || !Fits(ao, n, [a sizeAt:al])) return;
  uint8_t *p = [a at:ao level:al slice:as];
  if (p) [b move:p stride:[a strideAt:al] image:[a strideAt:al] * [a sizeAt:al].height region:(MTLRegion){bo, n} level:bl slice:bs in:YES];
}

@class SIMMTLCommandBuffer;
// Runs buffers in the order they were enqueued, which is when they are committed unless the app asks earlier.
@interface SIMMTLCommandQueue : NSObject <MTLCommandQueue> { @public NSMutableArray<SIMMTLCommandBuffer *> *_order; BOOL _running; }
- (void)enqueue:(SIMMTLCommandBuffer *)b;
- (void)runUntil:(nullable SIMMTLCommandBuffer *)mine;
@end
@interface SIMMTLCommandBuffer : NSObject <MTLCommandBuffer> { @public SIMMTLCommandQueue *_queue; NSMutableArray<dispatch_block_t> *_work; NSMutableArray *_scheduled, *_completed; MTLCommandBufferStatus _status; dispatch_group_t _group; CFTimeInterval _start, _end; }
@end

// What a stage's arguments are set to. A draw keeps it, and the next change is made to a copy.
@interface SIMMTLArguments : NSObject { @public id<MTLBuffer> _buffers[TMBuffers]; NSUInteger _offsets[TMBuffers], _memory[TMBuffers]; SIMMTLTexture *_textures[TMTextures]; SIMMTLState *_samplers[TMSamplers]; BOOL _kept; }
@end
@implementation SIMMTLArguments
- (SIMMTLArguments *)changing {
  if (!_kept) return self;
  SIMMTLArguments *a = [SIMMTLArguments new];
  for (int i = 0; i < TMBuffers; i++) { a->_buffers[i] = _buffers[i]; a->_offsets[i] = _offsets[i]; a->_memory[i] = _memory[i]; }
  for (int i = 0; i < TMTextures; i++) a->_textures[i] = _textures[i];
  for (int i = 0; i < TMSamplers; i++) a->_samplers[i] = _samplers[i];
  return a;
}
// `room` holds the textures while the shader runs.
- (void)fill:(TMArguments *)a function:(SIMMTLFunction *)f room:(TMTexture *)room {
  memset(a, 0, sizeof *a);
  for (int i = 0; i < TMBuffers; i++) {
    if (_buffers[i]) a->buffers[i] = (uint8_t *)_buffers[i].contents + _offsets[i];
    a->threadgroup[i] = _memory[i];
  }
  for (int i = 0; i < TMTextures; i++) if (_textures[i]) { room[i] = [_textures[i] shared:0 level:0 one:NO]; a->textures[i] = &room[i]; }
  for (int i = 0; i < TMSamplers; i++) if (_samplers[i]) a->samplers[i] = &_samplers[i]->_sampler;
  if (f && f->_constants) [f->_constants->_values enumerateKeysAndObjectsUsingBlock:^(NSNumber *k, NSData *v, BOOL *stop) { if (k.unsignedIntegerValue < TMConstants) a->constants[k.unsignedIntegerValue] = v.bytes; }];
}
@end

@interface SIMMTLEncoder : NSObject <MTLRenderCommandEncoder, MTLComputeCommandEncoder, MTLBlitCommandEncoder> {
@public
  SIMMTLCommandBuffer *_buffer;
  MTLRenderPassDescriptor *_pass;
  SIMMTLArguments *_first, *_second;  // vertex and fragment. A compute encoder uses the first.
  SIMMTLState *_state, *_depth;
  TMDraw _draw;
  TMRows *_rows;  // while the work runs
}
@end
static void Drew(void) {
  static dispatch_once_t once;
  dispatch_once(&once, ^{ NSLog(@"tapsim: this app draws with Metal shaders that weren't compiled by metalc. What they draw stays blank."); });
}
static TMStencil Stencil(MTLStencilDescriptor *s) {
  return (TMStencil){s.stencilCompareFunction, s.stencilFailureOperation, s.depthFailureOperation, s.depthStencilPassOperation, (uint8_t)s.readMask, (uint8_t)s.writeMask};
}
@implementation SIMMTLEncoder
RESOURCE
- (instancetype)init {
  if ((self = [super init])) { _first = [SIMMTLArguments new]; _second = [SIMMTLArguments new]; }
  return self;
}
- (void)begin:(MTLRenderPassDescriptor *)d {
  _pass = [d copy];
  _draw.samples = 1; _draw.depthCompare = 7;
  uint32_t w = (uint32_t)d.renderTargetWidth ?: UINT32_MAX, h = (uint32_t)d.renderTargetHeight ?: UINT32_MAX;
  NSMutableArray *attached = [NSMutableArray array];
  for (NSNumber *k in [d.colorAttachments used]) if (_pass.colorAttachments[k.unsignedIntegerValue].texture) [attached addObject:_pass.colorAttachments[k.unsignedIntegerValue]];
  if (_pass.depthAttachment.texture) [attached addObject:_pass.depthAttachment];
  if (_pass.stencilAttachment.texture) [attached addObject:_pass.stencilAttachment];
  for (MTLRenderPassAttachmentDescriptor *a in attached) {
    MTLSize s = [(SIMMTLTexture *)a.texture sizeAt:a.level];
    w = MIN(w, (uint32_t)s.width); h = MIN(h, (uint32_t)s.height);
    _draw.samples = (uint32_t)MIN(MAX(1, a.texture.sampleCount), TMSamples);
  }
  _draw.width = w == UINT32_MAX ? 0 : w; _draw.height = h == UINT32_MAX ? 0 : h;
  _draw.viewport[2] = _draw.scissor[2] = _draw.width; _draw.viewport[3] = _draw.scissor[3] = _draw.height; _draw.viewport[5] = 1;
}
// The memory of the attachments, which is known when the work runs
- (void)attach:(TMDraw *)d {
  d->rows = _rows;
  for (NSNumber *k in [_pass.colorAttachments used]) {
    MTLRenderPassColorAttachmentDescriptor *a = _pass.colorAttachments[k.unsignedIntegerValue];
    if (!a.texture || k.unsignedIntegerValue >= TMTargets) continue;
    for (uint32_t s = 0; s < d->samples; s++) d->targets[k.unsignedIntegerValue].planes[s] = [(SIMMTLTexture *)a.texture shared:a.slice * d->samples + s level:a.level one:YES];
  }
  SIMMTLTexture *z = (SIMMTLTexture *)_pass.depthAttachment.texture, *st = (SIMMTLTexture *)_pass.stencilAttachment.texture;
  for (uint32_t s = 0; s < d->samples; s++) {
    if (z) { TMTexture t = [z shared:_pass.depthAttachment.slice * d->samples + s level:_pass.depthAttachment.level one:YES]; d->depth[s] = t.bytes[0]; d->depthStride = t.stride[0]; d->depthPixel = z->_bpp; }
    if (st) { TMTexture t = [st shared:_pass.stencilAttachment.slice * d->samples + s level:_pass.stencilAttachment.level one:YES]; d->stencil[s] = t.bytes[0]; d->stencilStride = t.stride[0]; d->stencilPixel = st->_bpp; d->stencilAt = st->_bpp == 8 ? 4 : 0; }
  }
}
- (void)load {
  TMDraw d = _draw;
  [self attach:&d];
  tm_rows_begin(&d);
  _rows = d.rows;
  for (NSNumber *k in [_pass.colorAttachments used]) {
    MTLRenderPassColorAttachmentDescriptor *a = _pass.colorAttachments[k.unsignedIntegerValue];
    if (!a.texture || a.loadAction != MTLLoadActionClear) continue;
    const double c[4] = {a.clearColor.red, a.clearColor.green, a.clearColor.blue, a.clearColor.alpha};
    if (k.unsignedIntegerValue < TMTargets) tm_clear_target(&d, k.unsignedIntValue, c);
  }
  const BOOL clearsDepth = _pass.depthAttachment.loadAction == MTLLoadActionClear, clearsStencil = _pass.stencilAttachment.loadAction == MTLLoadActionClear;
  const double deep = _pass.depthAttachment.clearDepth;
  const uint8_t stencil = _pass.stencilAttachment.clearStencil;
  if (clearsDepth || clearsStencil) tm_clear_depth(&d, clearsDepth ? &deep : NULL, clearsStencil ? &stencil : NULL);
}
- (void)store {
  TMDraw d = _draw;
  [self attach:&d];
  uint32_t stays = 0;
  for (NSNumber *k in [_pass.colorAttachments used]) {
    MTLRenderPassColorAttachmentDescriptor *a = _pass.colorAttachments[k.unsignedIntegerValue];
    const uint32_t i = k.unsignedIntValue;
    if (i < TMTargets && (d.samples == 1 || (a.storeAction != MTLStoreActionDontCare && a.storeAction != MTLStoreActionMultisampleResolve))) stays |= 1u << i;
    if (!a.texture || !a.resolveTexture || (a.storeAction != MTLStoreActionMultisampleResolve && a.storeAction != MTLStoreActionStoreAndMultisampleResolve)) continue;
    TMTexture planes[TMSamples], out = [(SIMMTLTexture *)a.resolveTexture shared:a.resolveSlice level:a.resolveLevel one:YES];
    for (uint32_t s = 0; s < _draw.samples; s++) planes[s] = [(SIMMTLTexture *)a.texture shared:a.slice * _draw.samples + s level:a.level one:YES];
    if (out.levels && i < TMTargets) tm_resolve_target(&d, i, planes, &out);
  }
  tm_rows_end(&d, stays, d.samples == 1 || _pass.depthAttachment.storeAction != MTLStoreActionDontCare || _pass.stencilAttachment.storeAction != MTLStoreActionDontCare);
  _rows = NULL;
}
- (void)endEncoding {
  if (!_pass || !_buffer) return;
  SIMMTLEncoder *me = self;
  [_buffer->_work addObject:^{ [me store]; }];
  _buffer = nil;
}
- (void)pushDebugGroup:(NSString *)s {}
- (void)popDebugGroup {}
- (void)insertDebugSignpost:(NSString *)s {}

- (void)setRenderPipelineState:(id<MTLRenderPipelineState>)s {
  _state = (SIMMTLState *)s;
  MTLRenderPipelineDescriptor *d = _state->_d;
  _draw.vertex = ((SIMMTLFunction *)d.vertexFunction)->_f;
  _draw.fragment = d.fragmentFunction && d.rasterizationEnabled ? ((SIMMTLFunction *)d.fragmentFunction)->_f : NULL;
  for (int i = 0; i < TMTargets; i++) {
    MTLRenderPipelineColorAttachmentDescriptor *c = d.colorAttachments[i];
    TMTarget *t = &_draw.targets[i];
    t->blends = c.blendingEnabled; t->writes = c.writeMask;
    t->rgbSource = c.sourceRGBBlendFactor; t->rgbDestination = c.destinationRGBBlendFactor; t->rgbOperation = c.rgbBlendOperation;
    t->alphaSource = c.sourceAlphaBlendFactor; t->alphaDestination = c.destinationAlphaBlendFactor; t->alphaOperation = c.alphaBlendOperation;
  }
  memset(_draw.attributes, 0, sizeof _draw.attributes);
  for (NSNumber *k in d.vertexDescriptor ? [d.vertexDescriptor.attributes used] : @[]) {
    NSUInteger i = k.unsignedIntegerValue;
    MTLVertexAttributeDescriptor *a = d.vertexDescriptor.attributes[i];
    if (i >= TMBuffers || a.bufferIndex >= TMBuffers || !a.format) continue;
    MTLVertexBufferLayoutDescriptor *l = d.vertexDescriptor.layouts[a.bufferIndex];
    _draw.attributes[i].used = 1; _draw.attributes[i].buffer = a.bufferIndex; _draw.attributes[i].format = a.format;
    _draw.attributes[i].offset = (uint32_t)a.offset; _draw.attributes[i].stride = (uint32_t)l.stride; _draw.attributes[i].step = l.stepFunction; _draw.attributes[i].rate = (uint32_t)l.stepRate;
  }
}
- (void)setDepthStencilState:(id<MTLDepthStencilState>)s {
  _depth = (SIMMTLState *)s;
  MTLDepthStencilDescriptor *d = _depth->_d;
  _draw.depthCompare = d ? d.depthCompareFunction : 7; _draw.depthWrites = d.depthWriteEnabled; _draw.tests = d != nil;
  if (d) { _draw.front = Stencil(d.frontFaceStencil); _draw.back = Stencil(d.backFaceStencil); }
}
- (void)setStencilReferenceValue:(uint32_t)v { _draw.reference = _draw.backReference = v; }
- (void)setViewport:(MTLViewport)v { double n[6] = {v.originX, v.originY, v.width, v.height, v.znear, v.zfar}; memcpy(_draw.viewport, n, sizeof n); }
- (void)setScissorRect:(MTLScissorRect)r { uint32_t n[4] = {(uint32_t)r.x, (uint32_t)r.y, (uint32_t)r.width, (uint32_t)r.height}; memcpy(_draw.scissor, n, sizeof n); }
- (void)setCullMode:(MTLCullMode)m { _draw.cull = m; }
- (void)setFrontFacingWinding:(MTLWinding)w { _draw.winding = w; }
- (void)setBlendColorRed:(float)r green:(float)g blue:(float)b alpha:(float)a { float n[4] = {r, g, b, a}; memcpy(_draw.blend, n, sizeof n); }

// setBytes copies, as the caller may change the bytes at once.
#define STAGE(Stage, held, bytes_, buffer_, offset_, texture_, sampler_) \
  - (void)bytes_:(const void *)b length:(NSUInteger)n atIndex:(NSUInteger)i { [self buffer_:[Device() newBufferWithBytes:b length:n options:0] offset:0 atIndex:i]; } \
  - (void)buffer_:(id<MTLBuffer>)b offset:(NSUInteger)o atIndex:(NSUInteger)i { if (i >= TMBuffers) return; held = [held changing]; held->_buffers[i] = b; held->_offsets[i] = o; } \
  - (void)offset_:(NSUInteger)o atIndex:(NSUInteger)i { if (i >= TMBuffers) return; held = [held changing]; held->_offsets[i] = o; } \
  - (void)texture_:(id<MTLTexture>)t atIndex:(NSUInteger)i { if (i >= TMTextures) return; held = [held changing]; held->_textures[i] = (SIMMTLTexture *)t; } \
  - (void)sampler_:(id<MTLSamplerState>)s atIndex:(NSUInteger)i { if (i >= TMSamplers) return; held = [held changing]; held->_samplers[i] = (SIMMTLState *)s; }
STAGE(Vertex, _first, setVertexBytes, setVertexBuffer, setVertexBufferOffset, setVertexTexture, setVertexSamplerState)
STAGE(Fragment, _second, setFragmentBytes, setFragmentBuffer, setFragmentBufferOffset, setFragmentTexture, setFragmentSamplerState)
STAGE(Kernel, _first, setBytes, setBuffer, setBufferOffset, setTexture, setSamplerState)
- (void)setThreadgroupMemoryLength:(NSUInteger)n atIndex:(NSUInteger)i { if (i >= TMBuffers) return; _first = [_first changing]; _first->_memory[i] = n; }

- (void)draw:(MTLPrimitiveType)type start:(NSUInteger)start count:(NSUInteger)count index:(MTLIndexType)it buffer:(id<MTLBuffer>)ib offset:(NSUInteger)o instances:(NSUInteger)k {
  if (!_state || !_buffer) return;
  MTLRenderPipelineDescriptor *d = _state->_d;
  if (!_draw.vertex || (d.fragmentFunction && d.rasterizationEnabled && !_draw.fragment)) return Drew();
  NSUInteger each = it == MTLIndexTypeUInt16 ? 2 : 4;
  if (ib && (o > ib.length || count > (ib.length - o) / each)) return;
  SIMMTLArguments *first = _first, *second = _second;
  first->_kept = second->_kept = YES;
  SIMMTLEncoder *me = self;
  NSData *held = [NSData dataWithBytes:&_draw length:sizeof _draw];
  [_buffer->_work addObject:^{
    NSMutableData *room = [NSMutableData dataWithLength:sizeof(TMTexture) * TMTextures * 2];
    TMTexture *textures = room.mutableBytes;
    TMDraw t;
    TMArguments va, fa;
    memcpy(&t, held.bytes, sizeof t);
    [me attach:&t];
    [first fill:&va function:(SIMMTLFunction *)d.vertexFunction room:textures];
    [second fill:&fa function:(SIMMTLFunction *)d.fragmentFunction room:textures + TMTextures];
    t.vertexArguments = &va; t.fragmentArguments = &fa; t.primitive = type;
    uint32_t *indices = NULL;
    if (ib) {
      const uint8_t *from = (const uint8_t *)ib.contents + o;
      indices = malloc(count * 4);
      for (NSUInteger i = 0; i < count; i++) indices[i] = each == 4 ? ((const uint32_t *)from)[i] : ((const uint16_t *)from)[i] == 0xffff ? UINT32_MAX : ((const uint16_t *)from)[i];
    }
    tm_draw(&t, indices, (uint32_t)start, (uint32_t)count, (uint32_t)k);
    free(indices);
  }];
}
- (void)drawPrimitives:(MTLPrimitiveType)t vertexStart:(NSUInteger)s vertexCount:(NSUInteger)n { [self draw:t start:s count:n index:0 buffer:nil offset:0 instances:1]; }
- (void)drawPrimitives:(MTLPrimitiveType)t vertexStart:(NSUInteger)s vertexCount:(NSUInteger)n instanceCount:(NSUInteger)k { [self draw:t start:s count:n index:0 buffer:nil offset:0 instances:k]; }
- (void)drawPrimitives:(MTLPrimitiveType)t vertexStart:(NSUInteger)s vertexCount:(NSUInteger)n instanceCount:(NSUInteger)k baseInstance:(NSUInteger)first {
  _draw.instanceStart = (uint32_t)first;
  [self draw:t start:s count:n index:0 buffer:nil offset:0 instances:k];
  _draw.instanceStart = 0;
}
- (void)drawIndexedPrimitives:(MTLPrimitiveType)t indexCount:(NSUInteger)n indexType:(MTLIndexType)it indexBuffer:(id<MTLBuffer>)b indexBufferOffset:(NSUInteger)o { [self draw:t start:0 count:n index:it buffer:b offset:o instances:1]; }
- (void)drawIndexedPrimitives:(MTLPrimitiveType)t indexCount:(NSUInteger)n indexType:(MTLIndexType)it indexBuffer:(id<MTLBuffer>)b indexBufferOffset:(NSUInteger)o instanceCount:(NSUInteger)k { [self draw:t start:0 count:n index:it buffer:b offset:o instances:k]; }

- (void)setComputePipelineState:(id<MTLComputePipelineState>)s { _state = (SIMMTLState *)s; }
- (void)dispatch:(MTLSize)g size:(MTLSize)s threads:(MTLSize)t {
  if (!_state || !_buffer) return;
  SIMMTLFunction *f = (SIMMTLFunction *)((MTLComputePipelineDescriptor *)_state->_d).computeFunction;
  if (!f->_f) return Drew();
  SIMMTLArguments *first = _first;
  first->_kept = YES;
  [_buffer->_work addObject:^{
    NSMutableData *room = [NSMutableData dataWithLength:sizeof(TMTexture) * TMTextures];
    TMArguments a;
    [first fill:&a function:f room:room.mutableBytes];
    uint32_t groups[3] = {(uint32_t)g.width, (uint32_t)g.height, (uint32_t)g.depth}, size[3] = {(uint32_t)s.width, (uint32_t)s.height, (uint32_t)s.depth}, threads[3] = {(uint32_t)t.width, (uint32_t)t.height, (uint32_t)t.depth};
    tm_dispatch(f->_f, &a, groups, size, threads);
  }];
}
- (void)dispatchThreadgroups:(MTLSize)g threadsPerThreadgroup:(MTLSize)s { [self dispatch:g size:s threads:MTLSizeMake(g.width * s.width, g.height * s.height, g.depth * s.depth)]; }
- (void)dispatchThreads:(MTLSize)t threadsPerThreadgroup:(MTLSize)s {
  if (s.width && s.height && s.depth) [self dispatch:MTLSizeMake((t.width + s.width - 1) / s.width, (t.height + s.height - 1) / s.height, (t.depth + s.depth - 1) / s.depth) size:s threads:t];
}

- (void)copyFromTexture:(id<MTLTexture>)a sourceSlice:(NSUInteger)as sourceLevel:(NSUInteger)al sourceOrigin:(MTLOrigin)ao sourceSize:(MTLSize)n
              toTexture:(id<MTLTexture>)b destinationSlice:(NSUInteger)bs destinationLevel:(NSUInteger)bl destinationOrigin:(MTLOrigin)bo {
  [_buffer->_work addObject:^{ Copy((SIMMTLTexture *)a, as, al, ao, n, (SIMMTLTexture *)b, bs, bl, bo); }];
}
- (void)copyFromTexture:(id<MTLTexture>)a toTexture:(id<MTLTexture>)b {
  MTLOrigin o = {0, 0, 0};
  NSUInteger slices = MIN([(SIMMTLTexture *)a slices], [(SIMMTLTexture *)b slices]), levels = MIN(a.mipmapLevelCount, b.mipmapLevelCount);
  for (NSUInteger s = 0; s < slices; s++) for (NSUInteger l = 0; l < levels; l++)
    [self copyFromTexture:a sourceSlice:s sourceLevel:l sourceOrigin:o sourceSize:[(SIMMTLTexture *)a sizeAt:l] toTexture:b destinationSlice:s destinationLevel:l destinationOrigin:o];
}
- (void)copyFromBuffer:(id<MTLBuffer>)a sourceOffset:(NSUInteger)ao toBuffer:(id<MTLBuffer>)b destinationOffset:(NSUInteger)bo size:(NSUInteger)n {
  if (ao > a.length || n > a.length - ao || bo > b.length || n > b.length - bo) return;
  [_buffer->_work addObject:^{ memmove((uint8_t *)b.contents + bo, (uint8_t *)a.contents + ao, n); }];
}
static BOOL Holds(id<MTLBuffer> b, NSUInteger o, NSUInteger stride, NSUInteger image, MTLSize n, size_t bpp) {
  if (!n.width || !n.height || !n.depth) return NO;
  return o <= b.length && (n.depth - 1) * image + (n.height - 1) * stride + n.width * bpp <= b.length - o;
}
- (void)copyFromBuffer:(id<MTLBuffer>)a sourceOffset:(NSUInteger)ao sourceBytesPerRow:(NSUInteger)stride sourceBytesPerImage:(NSUInteger)image sourceSize:(MTLSize)n
             toTexture:(id<MTLTexture>)b destinationSlice:(NSUInteger)bs destinationLevel:(NSUInteger)bl destinationOrigin:(MTLOrigin)bo {
  SIMMTLTexture *t = (SIMMTLTexture *)b;
  if (!Holds(a, ao, stride, image, n, t->_bpp)) return;
  [_buffer->_work addObject:^{ [t move:(uint8_t *)a.contents + ao stride:stride image:image region:(MTLRegion){bo, n} level:bl slice:bs in:YES]; }];
}
- (void)copyFromTexture:(id<MTLTexture>)a sourceSlice:(NSUInteger)as sourceLevel:(NSUInteger)al sourceOrigin:(MTLOrigin)ao sourceSize:(MTLSize)n
               toBuffer:(id<MTLBuffer>)b destinationOffset:(NSUInteger)bo destinationBytesPerRow:(NSUInteger)stride destinationBytesPerImage:(NSUInteger)image {
  SIMMTLTexture *t = (SIMMTLTexture *)a;
  if (!Holds(b, bo, stride, image, n, t->_bpp)) return;
  [_buffer->_work addObject:^{ [t move:(uint8_t *)b.contents + bo stride:stride image:image region:(MTLRegion){ao, n} level:al slice:as in:NO]; }];
}
- (void)fillBuffer:(id<MTLBuffer>)b range:(NSRange)r value:(uint8_t)v {
  if (r.location > b.length || r.length > b.length - r.location) return;
  [_buffer->_work addObject:^{ memset((uint8_t *)b.contents + r.location, v, r.length); }];
}
- (void)generateMipmapsForTexture:(id<MTLTexture>)x {
  SIMMTLTexture *t = (SIMMTLTexture *)x;
  [_buffer->_work addObject:^{ for (NSUInteger s = 0; s < [t slices]; s++) { TMTexture v = [t shared:s level:0 one:NO]; for (uint32_t l = 0; l + 1 < v.levels; l++) tm_mipmap(&v, l); } }];
}
@end

@implementation SIMMTLCommandBuffer
RESOURCE
- (instancetype)init {
  if ((self = [super init])) { _work = [NSMutableArray array]; _scheduled = [NSMutableArray array]; _completed = [NSMutableArray array]; _group = dispatch_group_create(); }
  return self;
}
- (id<MTLCommandQueue>)commandQueue { return _queue; }
- (MTLCommandBufferStatus)status { @synchronized(self) { return _status; } }
- (NSError *)error { return nil; }
- (CFTimeInterval)kernelStartTime { return _start; }
- (CFTimeInterval)kernelEndTime { return _end; }
- (CFTimeInterval)GPUStartTime { return _start; }
- (CFTimeInterval)GPUEndTime { return _end; }
- (void)enqueue {
  @synchronized(self) {
    if (_status >= MTLCommandBufferStatusEnqueued) return;
    _status = MTLCommandBufferStatusEnqueued;
  }
  [_queue enqueue:self];
}
- (void)commit {
  [self enqueue];
  @synchronized(self) {
    if (_status >= MTLCommandBufferStatusCommitted) return;
    dispatch_group_enter(_group);  // until the work is done, which may be on another thread
    _status = MTLCommandBufferStatusCommitted;
  }
  [_queue runUntil:self];
}
- (void)run {
  _start = CACurrentMediaTime();
  for (dispatch_block_t b in _work) b();
  gDrawn++;
  _end = CACurrentMediaTime();
  _work = nil;
  @synchronized(self) { _status = MTLCommandBufferStatusCompleted; }
  NSArray *first = _scheduled, *then = _completed;
  _scheduled = _completed = nil;
  if (!first.count && !then.count) return dispatch_group_leave(_group);
  // Metal calls handlers on a thread of its own, and waitUntilCompleted returns after them.
  dispatch_group_async(_group, dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_HIGH, 0), ^{
    @autoreleasepool {
      for (MTLCommandBufferHandler h in first) h(self);
      for (MTLCommandBufferHandler h in then) h(self);
    }
  });
  dispatch_group_leave(_group);
}
- (void)addScheduledHandler:(MTLCommandBufferHandler)b { [_scheduled addObject:[b copy]]; }
- (void)addCompletedHandler:(MTLCommandBufferHandler)b { [_completed addObject:[b copy]]; }
/// For Metal Performance Shaders: work of its own, in the order of the buffer.
- (void)simRun:(dispatch_block_t)b { [_work addObject:[b copy]]; }
- (void)presentDrawable:(id<MTLDrawable>)d { if (d) [_work addObject:^{ [d present]; }]; }
- (void)presentDrawable:(id<MTLDrawable>)d atTime:(CFTimeInterval)t { [self presentDrawable:d]; }
- (void)presentDrawable:(id<MTLDrawable>)d afterMinimumDuration:(CFTimeInterval)t { [self presentDrawable:d]; }
- (void)waitUntilScheduled {}
- (void)waitUntilCompleted { dispatch_group_wait(_group, DISPATCH_TIME_FOREVER); }
- (SIMMTLEncoder *)encoder { if (!_work) return nil; SIMMTLEncoder *e = [SIMMTLEncoder new]; e->_buffer = self; return e; }
- (id<MTLRenderCommandEncoder>)renderCommandEncoderWithDescriptor:(MTLRenderPassDescriptor *)d {
  SIMMTLEncoder *e = [self encoder];
  [e begin:d];
  if (e) [_work addObject:^{ [e load]; }];
  return e;
}
- (id<MTLComputeCommandEncoder>)computeCommandEncoder { return [self encoder]; }
- (id<MTLBlitCommandEncoder>)blitCommandEncoder { return [self encoder]; }
- (void)pushDebugGroup:(NSString *)s {}
- (void)popDebugGroup {}
@end
@implementation SIMMTLCommandQueue
RESOURCE
- (void)enqueue:(SIMMTLCommandBuffer *)b { @synchronized(self) { if (!_order) _order = [NSMutableArray array]; [_order addObject:b]; } }
// Buffers behind one that isn't committed yet wait for it.
// A thread that commits stops after its own buffer: others may go on committing for as long as the app runs.
- (void)runUntil:(SIMMTLCommandBuffer *)mine {
  for (;;) {
    SIMMTLCommandBuffer *b;
    @synchronized(self) {
      b = _running ? nil : _order.firstObject;
      if (b.status != MTLCommandBufferStatusCommitted) return;
      [_order removeObjectAtIndex:0];
      _running = YES;
    }
    @autoreleasepool { [b run]; }
    @synchronized(self) { _running = NO; }
    if (mine && b == mine) {
      BOOL more;
      @synchronized(self) { more = _order.firstObject.status == MTLCommandBufferStatusCommitted; }
      if (more) dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_HIGH, 0), ^{ [self runUntil:nil]; });
      return;
    }
  }
}
- (id<MTLCommandBuffer>)commandBuffer { SIMMTLCommandBuffer *b = [SIMMTLCommandBuffer new]; b->_queue = self; return b; }
- (id<MTLCommandBuffer>)commandBufferWithUnretainedReferences { return [self commandBuffer]; }
@end

#pragma mark Device

@interface SIMMTLDevice : NSObject <MTLDevice>
@end
@implementation SIMMTLDevice
- (NSString *)name { return @"tapsim"; }
- (uint64_t)registryID { return 1; }
- (MTLSize)maxThreadsPerThreadgroup { return MTLSizeMake(1024, 1024, 1024); }
- (BOOL)hasUnifiedMemory { return YES; }
- (NSUInteger)maxBufferLength { return 1u << 30; }
- (NSUInteger)currentAllocatedSize { return 0; }
- (uint64_t)recommendedMaxWorkingSetSize { return 1u << 30; }
- (BOOL)supportsFamily:(MTLGPUFamily)f { return (f >= MTLGPUFamilyApple1 && f <= MTLGPUFamilyApple3) || (f >= MTLGPUFamilyCommon1 && f <= MTLGPUFamilyCommon3); }
- (BOOL)supportsTextureSampleCount:(NSUInteger)n { return n == 1 || n == 2 || n == 4; }
- (NSUInteger)minimumLinearTextureAlignmentForPixelFormat:(MTLPixelFormat)f { return 16; }
- (NSUInteger)minimumTextureBufferAlignmentForPixelFormat:(MTLPixelFormat)f { return 16; }
- (id<MTLCommandQueue>)newCommandQueue { return [SIMMTLCommandQueue new]; }
- (id<MTLCommandQueue>)newCommandQueueWithMaxCommandBufferCount:(NSUInteger)n { return [SIMMTLCommandQueue new]; }
- (id<MTLBuffer>)newBufferWithLength:(NSUInteger)n options:(MTLResourceOptions)o {
  // More than asked for: apps that start one thread too many write past the end, which a GPU forgives.
  return n && n <= self.maxBufferLength ? Buffer(calloc(1, n + 1024), n, o, ^(void *p, NSUInteger s) { free(p); }) : nil;
}
- (id<MTLBuffer>)newBufferWithBytes:(const void *)bytes length:(NSUInteger)n options:(MTLResourceOptions)o {
  id<MTLBuffer> b = [self newBufferWithLength:n options:o];
  if (b) memcpy(b.contents, bytes, n);
  return b;
}
- (id<MTLBuffer>)newBufferWithBytesNoCopy:(void *)bytes length:(NSUInteger)n options:(MTLResourceOptions)o deallocator:(void (^)(void *, NSUInteger))done { return Buffer(bytes, n, o, done); }
- (id<MTLTexture>)newTextureWithDescriptor:(MTLTextureDescriptor *)d { return Texture(d, NULL, 0, nil); }
- (id<MTLTexture>)newTextureWithDescriptor:(MTLTextureDescriptor *)d iosurface:(IOSurfaceRef)ref plane:(NSUInteger)plane {
  SIMSurface *s = S(ref);
  if (!s || plane || PixelSize(d.pixelFormat) != s->_bpp || d.width > s->_w || d.height > s->_h || d.mipmapLevelCount != 1 || d.depth != 1 || d.arrayLength != 1) return nil;
  return Texture(d, s->_bytes, s->_stride, s);
}
- (id<MTLSamplerState>)newSamplerStateWithDescriptor:(MTLSamplerDescriptor *)d {
  SIMMTLState *s = State(d.label, d);
  s->_sampler = (TMSampler){.s = d.sAddressMode, .t = d.tAddressMode, .r = d.rAddressMode, .mag = d.magFilter, .min = d.minFilter, .mip = d.mipFilter, .pixels = !d.normalizedCoordinates, .compare = d.compareFunction,
    .lodMin = (uint64_t)(MIN(MAX(d.lodMinClamp, 0), 31) * 128), .lodMax = d.lodMaxClamp < 31 ? (uint64_t)(MAX(d.lodMaxClamp, 0) * 128) + 1 : 0};
  return s;
}
- (id<MTLDepthStencilState>)newDepthStencilStateWithDescriptor:(MTLDepthStencilDescriptor *)d { return State(d.label, d); }
- (id<MTLLibrary>)newDefaultLibrary { return [self newDefaultLibraryWithBundle:NSBundle.mainBundle error:NULL]; }
- (id<MTLLibrary>)newDefaultLibraryWithBundle:(NSBundle *)b error:(NSError **)e { return [SIMMTLLibrary libraryAt:[b pathForResource:@"default" ofType:@"metallib"]]; }
- (id<MTLLibrary>)newLibraryWithURL:(NSURL *)u error:(NSError **)e { return [SIMMTLLibrary libraryAt:u.path]; }
// Compiled now, by metalc
- (id<MTLLibrary>)newLibraryWithSource:(NSString *)source options:(MTLCompileOptions *)o error:(NSError **)e {
  const char *metalc = getenv("TAPSIM_METALC") ?: METALC;
  if (access(metalc, X_OK)) return [SIMMTLLibrary new];
  char folder[] = "/tmp/tapsim-metal-XXXXXX";
  if (!mkdtemp(folder)) return [SIMMTLLibrary new];
  NSString *in = [@(folder) stringByAppendingPathComponent:@"source.metal"], *out = [@(folder) stringByAppendingPathComponent:@"out.metallib"], *said = [@(folder) stringByAppendingPathComponent:@"said"];
  [source writeToFile:in atomically:NO encoding:NSUTF8StringEncoding error:NULL];
  posix_spawn_file_actions_t files;
  posix_spawn_file_actions_init(&files);
  posix_spawn_file_actions_addopen(&files, 2, said.UTF8String, O_WRONLY | O_CREAT | O_TRUNC, 0600);
  NSMutableArray<NSString *> *all = [NSMutableArray arrayWithObjects:@(metalc), in, @"-o", out, nil];
  [o.preprocessorMacros enumerateKeysAndObjectsUsingBlock:^(NSString *k, id v, BOOL *stop) { [all addObject:[NSString stringWithFormat:@"-D%@=%@", k, v]]; }];
  char **words = calloc(all.count + 1, sizeof *words);
  for (NSUInteger i = 0; i < all.count; i++) words[i] = (char *)all[i].UTF8String;
  extern char **environ;
  pid_t child;
  int status = -1;
  if (!posix_spawn(&child, metalc, &files, NULL, words, environ)) waitpid(child, &status, 0);
  posix_spawn_file_actions_destroy(&files);
  free(words);
  SIMMTLLibrary *l = status ? nil : [SIMMTLLibrary libraryAt:out];
  if (!l && e) *e = Missing([NSString stringWithContentsOfFile:said encoding:NSUTF8StringEncoding error:NULL] ?: @"The shaders could not be compiled.");
  [NSFileManager.defaultManager removeItemAtPath:@(folder) error:NULL];
  return l;
}
- (id<MTLRenderPipelineState>)newRenderPipelineStateWithDescriptor:(MTLRenderPipelineDescriptor *)d error:(NSError **)e {
  if (d.vertexFunction) return State(d.label, d);
  if (e) *e = Missing(@"A render pipeline needs a vertex function.");
  return nil;
}
- (id<MTLRenderPipelineState>)newRenderPipelineStateWithDescriptor:(MTLRenderPipelineDescriptor *)d options:(MTLPipelineOption)o reflection:(MTLAutoreleasedRenderPipelineReflection *)r error:(NSError **)e {
  if (o & MTLPipelineOptionFailOnBinaryArchiveMiss) { if (e) *e = Missing(@"The pipeline is not in the archive."); return nil; }
  if (r) *r = [MTLRenderPipelineReflection new];
  return [self newRenderPipelineStateWithDescriptor:d error:e];
}
- (id<MTLComputePipelineState>)newComputePipelineStateWithFunction:(id<MTLFunction>)f error:(NSError **)e {
  MTLComputePipelineDescriptor *d = [MTLComputePipelineDescriptor new];
  d.computeFunction = f;
  if (f) return State(f.label, d);
  if (e) *e = Missing(@"A compute pipeline needs a function.");
  return nil;
}
- (id<MTLComputePipelineState>)newComputePipelineStateWithDescriptor:(MTLComputePipelineDescriptor *)d options:(MTLPipelineOption)o reflection:(MTLAutoreleasedComputePipelineReflection *)r error:(NSError **)e {
  if (o & MTLPipelineOptionFailOnBinaryArchiveMiss) { if (e) *e = Missing(@"The pipeline is not in the archive."); return nil; }
  if (r) *r = [MTLComputePipelineReflection new];
  return [self newComputePipelineStateWithFunction:d.computeFunction error:e];
}
- (id<MTLBinaryArchive>)newBinaryArchiveWithDescriptor:(MTLBinaryArchiveDescriptor *)d error:(NSError **)e {
  if (!d.url || [NSFileManager.defaultManager fileExistsAtPath:d.url.path]) return [SIMMTLArchive new];
  if (e) *e = Missing(@"The archive's file does not exist.");
  return nil;
}
@end
static id<MTLDevice> Device(void) {
  static SIMMTLDevice *d; static dispatch_once_t once;
  dispatch_once(&once, ^{ d = [SIMMTLDevice new]; });
  return d;
}
id<MTLDevice> MTLCreateSystemDefaultDevice(void) { return Device(); }

#pragma mark Layer

@interface SIMMTLDrawable : NSObject <CAMetalDrawable> { @public id<MTLTexture> _texture; __weak CAMetalLayer *_layer; NSUInteger _id; CFTimeInterval _shown; NSMutableArray *_handlers; }
@end
static CGImageRef Picture(SIMMTLTexture *t) {
  bool blue = t.pixelFormat == MTLPixelFormatBGRA8Unorm || t.pixelFormat == MTLPixelFormatBGRA8Unorm_sRGB;
  if (!blue && t.pixelFormat != MTLPixelFormatRGBA8Unorm && t.pixelFormat != MTLPixelFormatRGBA8Unorm_sRGB) return NULL;
  NSUInteger stride = t.width * 4;
  NSMutableData *d = [NSMutableData dataWithLength:stride * t.height];
  [t getBytes:d.mutableBytes bytesPerRow:stride fromRegion:MTLRegionMake2D(0, 0, t.width, t.height) mipmapLevel:0];
  CGDataProviderRef p = CGDataProviderCreateWithNSData(d);
  CGColorSpaceRef s = CGColorSpaceCreateDeviceRGB();
  CGBitmapInfo info = blue ? (CGBitmapInfo)kCGImageAlphaPremultipliedFirst | kCGBitmapByteOrder32Little : (CGBitmapInfo)kCGImageAlphaPremultipliedLast;
  CGImageRef i = CGImageCreate(t.width, t.height, 8, 32, stride, s, info, p, NULL, false, kCGRenderingIntentDefault);
  CGColorSpaceRelease(s); CGDataProviderRelease(p);
  return i;
}
@implementation SIMMTLDrawable
- (id<MTLTexture>)texture { return _texture; }
- (CAMetalLayer *)layer { return _layer; }
- (NSUInteger)drawableID { return _id; }
- (CFTimeInterval)presentedTime { return _shown; }
- (void)addPresentedHandler:(void (^)(id<MTLDrawable>))b { if (!_handlers) _handlers = [NSMutableArray array]; [_handlers addObject:[b copy]]; }
- (void)present {
  CGImageRef i = Picture((SIMMTLTexture *)_texture);  // now, as the app may reuse the texture
  id picture = (__bridge_transfer id)i;
  dispatch_block_t show = ^{
    self->_layer.contents = picture;
    self->_shown = CACurrentMediaTime();
    for (void (^h)(id<MTLDrawable>) in self->_handlers) h(self);
    self->_handlers = nil;
  };
  if (NSThread.isMainThread) show(); else dispatch_async(dispatch_get_main_queue(), show);
}
- (void)presentAtTime:(CFTimeInterval)t { [self present]; }
@end
@implementation CAMetalLayer { CGSize _size; NSUInteger _count; }
- (instancetype)init {
  if ((self = [super init])) { _pixelFormat = MTLPixelFormatBGRA8Unorm; _framebufferOnly = _allowsNextDrawableTimeout = YES; _maximumDrawableCount = 3; }
  return self;
}
- (void)dealloc { CGColorSpaceRelease(_colorspace); }
- (void)setColorspace:(CGColorSpaceRef)s { CGColorSpaceRetain(s); CGColorSpaceRelease(_colorspace); _colorspace = s; }
- (void)display {}  // the app puts pictures here itself
- (void)setDrawableSize:(CGSize)s { _size = s; }
- (CGSize)drawableSize {
  if (_size.width > 0 || _size.height > 0) return _size;
  CGSize s = self.bounds.size;
  return CGSizeMake(s.width * self.contentsScale, s.height * self.contentsScale);
}
- (id<CAMetalDrawable>)nextDrawable {
  CGSize s = self.drawableSize;
  if (!_device || !(s.width >= 1) || !(s.height >= 1)) return nil;
  MTLTextureDescriptor *d = [MTLTextureDescriptor texture2DDescriptorWithPixelFormat:_pixelFormat width:(NSUInteger)s.width height:(NSUInteger)s.height mipmapped:NO];
  d.usage = _framebufferOnly ? MTLTextureUsageRenderTarget : MTLTextureUsageRenderTarget | MTLTextureUsageShaderRead | MTLTextureUsageShaderWrite;
  SIMMTLTexture *t = Texture(d, NULL, 0, nil);
  if (!t) return nil;
  t->_framebufferOnly = _framebufferOnly;
  SIMMTLDrawable *o = [SIMMTLDrawable new];
  o->_texture = t; o->_layer = self; o->_id = ++_count;
  return o;
}
@end
