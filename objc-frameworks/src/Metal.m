// The stand-in for Metal: textures and buffers in ordinary memory. A command buffer's work runs when it is committed, in order.
#import <Metal/Metal.h>
#import "SIMBridge.h"

#pragma mark IOSurface

#define NAME(k) const CFStringRef k = (__bridge const CFStringRef)@#k;
NAME(kIOSurfaceWidth) NAME(kIOSurfaceHeight) NAME(kIOSurfaceBytesPerElement) NAME(kIOSurfaceBytesPerRow) NAME(kIOSurfacePixelFormat) NAME(kIOSurfaceAllocSize) NAME(kIOSurfaceColorSpace)
enum { TypeSurface = 120 };
@interface SIMSurface : NSObject { @public size_t _w, _h, _stride, _bpp; uint32_t _format; void *_bytes; NSMutableDictionary *_values; }
@end
@implementation SIMSurface
SIM_TYPE_ID(TypeSurface)
- (void)dealloc { free(_bytes); }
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
int32_t IOSurfaceUnlock(IOSurfaceRef s, IOSurfaceLockOptions o, uint32_t *seed) { if (seed) *seed = 0; return 0; }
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
@implementation MTLFunctionConstantValues
- (void)setConstantValue:(const void *)v type:(MTLDataType)t atIndex:(NSUInteger)i {}
- (void)setConstantValue:(const void *)v type:(MTLDataType)t withName:(NSString *)n {}
- (void)reset {}
- (id)copyWithZone:(NSZone *)z { return [MTLFunctionConstantValues new]; }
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
- (NSUInteger)slices { return _d.arrayLength * (_d.textureType == MTLTextureTypeCube || _d.textureType == MTLTextureTypeCubeArray ? 6 : 1); }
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
// Between a rectangle of the texture and memory, in either direction.
- (void)move:(uint8_t *)bytes stride:(size_t)stride image:(size_t)image region:(MTLRegion)r level:(NSUInteger)level slice:(NSUInteger)slice in:(BOOL)in {
  uint8_t *p = [self at:r.origin level:level slice:slice];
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

// Samplers, depth states, pipelines, functions, libraries and archives have nothing to do but be there.
@interface SIMMTLState : NSObject <MTLSamplerState, MTLDepthStencilState, MTLRenderPipelineState, MTLComputePipelineState>
@property(nonatomic) NSString *label;
@end
@implementation SIMMTLState
- (id<MTLDevice>)device { return Device(); }
- (NSUInteger)maxTotalThreadsPerThreadgroup { return 1024; }
- (NSUInteger)threadExecutionWidth { return 32; }
- (NSUInteger)staticThreadgroupMemoryLength { return 0; }
@end
static SIMMTLState *State(NSString *label) { SIMMTLState *s = [SIMMTLState new]; s.label = label; return s; }

@interface SIMMTLFunction : NSObject <MTLFunction>
@property(nonatomic) NSString *name;
@end
@implementation SIMMTLFunction
RESOURCE
@end
@interface SIMMTLLibrary : NSObject <MTLLibrary>
@end
@implementation SIMMTLLibrary
RESOURCE
- (id<MTLFunction>)newFunctionWithName:(NSString *)name { if (!name.length) return nil; SIMMTLFunction *f = [SIMMTLFunction new]; f.name = name; return f; }
- (id<MTLFunction>)newFunctionWithName:(NSString *)name constantValues:(MTLFunctionConstantValues *)v error:(NSError **)e { return [self newFunctionWithName:name]; }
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

// Half a float: only what clearing needs, so no infinities.
static uint16_t Half(double v) {
  uint16_t sign = v < 0 ? 0x8000 : 0;
  v = fmin(fabs(v), 65504);
  if (v < 0x1p-14) return sign | (uint16_t)lrint(v * 0x1p24);
  int e; double m = frexp(v, &e);  // m in 0.5 ..< 1
  return sign | (uint16_t)(((e + 14) << 10) + lrint((m * 2 - 1) * 1024));
}
static size_t PixelFor(MTLPixelFormat f, MTLClearColor c, uint8_t out[16]) {
  double v[4] = {c.red, c.green, c.blue, c.alpha};
  bool swap = f == MTLPixelFormatBGRA8Unorm || f == MTLPixelFormatBGRA8Unorm_sRGB;
  if (swap) { v[0] = c.blue; v[2] = c.red; }
  bool srgb = f == MTLPixelFormatRGBA8Unorm_sRGB || f == MTLPixelFormatBGRA8Unorm_sRGB || f == MTLPixelFormatR8Unorm_sRGB;
  size_t size = PixelSize(f);
  memset(out, 0, 16);
  switch (f) {
    case MTLPixelFormatA8Unorm: v[0] = c.alpha;
    case MTLPixelFormatR8Unorm: case MTLPixelFormatR8Unorm_sRGB: case MTLPixelFormatRG8Unorm: case MTLPixelFormatRGBA8Unorm: case MTLPixelFormatRGBA8Unorm_sRGB:
    case MTLPixelFormatBGRA8Unorm: case MTLPixelFormatBGRA8Unorm_sRGB:
      for (size_t i = 0; i < size; i++) {
        double k = fmin(fmax(v[i], 0), 1);
        if (srgb && i < 3) k = k <= 0.0031308 ? k * 12.92 : 1.055 * pow(k, 1 / 2.4) - 0.055;
        out[i] = (uint8_t)lrint(k * 255);
      }
      return size;
    case MTLPixelFormatR16Float: case MTLPixelFormatRG16Float: case MTLPixelFormatRGBA16Float:
      for (size_t i = 0; i < size / 2; i++) ((uint16_t *)out)[i] = Half(v[i]);
      return size;
    case MTLPixelFormatR32Float: case MTLPixelFormatRG32Float: case MTLPixelFormatRGBA32Float:
      for (size_t i = 0; i < size / 4; i++) ((float *)out)[i] = (float)v[i];
      return size;
    default: return size;  // zeros
  }
}
static void Clear(SIMMTLTexture *t, NSUInteger level, NSUInteger slice, MTLClearColor c) {
  uint8_t *p = [t at:MTLOriginMake(0, 0, 0) level:level slice:slice], px[16];
  if (!p) return;
  size_t n = PixelFor(t.pixelFormat, c, px), stride = [t strideAt:level];
  MTLSize s = [t sizeAt:level];
  for (NSUInteger y = 0; y < s.height; y++) for (NSUInteger x = 0; x < s.width; x++) memcpy(p + y * stride + x * n, px, n);
}
static void Copy(SIMMTLTexture *a, NSUInteger as, NSUInteger al, MTLOrigin ao, MTLSize n, SIMMTLTexture *b, NSUInteger bs, NSUInteger bl, MTLOrigin bo) {
  if (!a || !b || a->_bpp != b->_bpp || !Fits(ao, n, [a sizeAt:al])) return;
  uint8_t *p = [a at:ao level:al slice:as];
  if (p) [b move:p stride:[a strideAt:al] image:[a strideAt:al] * [a sizeAt:al].height region:(MTLRegion){bo, n} level:bl slice:bs in:YES];
}

@interface SIMMTLCommandBuffer : NSObject <MTLCommandBuffer> { @public id<MTLCommandQueue> _queue; NSMutableArray<dispatch_block_t> *_work; NSMutableArray *_scheduled, *_completed; MTLCommandBufferStatus _status; dispatch_group_t _group; CFTimeInterval _start, _end; }
@end

@interface SIMMTLEncoder : NSObject <MTLRenderCommandEncoder, MTLComputeCommandEncoder, MTLBlitCommandEncoder> { @public SIMMTLCommandBuffer *_buffer; }
@end
static void Drew(void) {
  static dispatch_once_t once;
  dispatch_once(&once, ^{ NSLog(@"tapsim: this app draws with Metal shaders, which don't run yet. What they draw stays blank."); });
}
@implementation SIMMTLEncoder
RESOURCE
- (void)endEncoding {}
- (void)pushDebugGroup:(NSString *)s {}
- (void)popDebugGroup {}
- (void)insertDebugSignpost:(NSString *)s {}
- (void)setRenderPipelineState:(id<MTLRenderPipelineState>)s {}
- (void)setDepthStencilState:(id<MTLDepthStencilState>)s {}
- (void)setStencilReferenceValue:(uint32_t)v {}
- (void)setViewport:(MTLViewport)v {}
- (void)setScissorRect:(MTLScissorRect)r {}
- (void)setCullMode:(MTLCullMode)m {}
- (void)setFrontFacingWinding:(MTLWinding)w {}
- (void)setBlendColorRed:(float)r green:(float)g blue:(float)b alpha:(float)a {}
- (void)setVertexBytes:(const void *)b length:(NSUInteger)n atIndex:(NSUInteger)i {}
- (void)setVertexBuffer:(id<MTLBuffer>)b offset:(NSUInteger)o atIndex:(NSUInteger)i {}
- (void)setVertexBufferOffset:(NSUInteger)o atIndex:(NSUInteger)i {}
- (void)setVertexTexture:(id<MTLTexture>)t atIndex:(NSUInteger)i {}
- (void)setVertexSamplerState:(id<MTLSamplerState>)s atIndex:(NSUInteger)i {}
- (void)setFragmentBytes:(const void *)b length:(NSUInteger)n atIndex:(NSUInteger)i {}
- (void)setFragmentBuffer:(id<MTLBuffer>)b offset:(NSUInteger)o atIndex:(NSUInteger)i {}
- (void)setFragmentBufferOffset:(NSUInteger)o atIndex:(NSUInteger)i {}
- (void)setFragmentTexture:(id<MTLTexture>)t atIndex:(NSUInteger)i {}
- (void)setFragmentSamplerState:(id<MTLSamplerState>)s atIndex:(NSUInteger)i {}
- (void)drawPrimitives:(MTLPrimitiveType)t vertexStart:(NSUInteger)s vertexCount:(NSUInteger)n { Drew(); }
- (void)drawPrimitives:(MTLPrimitiveType)t vertexStart:(NSUInteger)s vertexCount:(NSUInteger)n instanceCount:(NSUInteger)k { Drew(); }
- (void)drawIndexedPrimitives:(MTLPrimitiveType)t indexCount:(NSUInteger)n indexType:(MTLIndexType)it indexBuffer:(id<MTLBuffer>)b indexBufferOffset:(NSUInteger)o { Drew(); }
- (void)drawIndexedPrimitives:(MTLPrimitiveType)t indexCount:(NSUInteger)n indexType:(MTLIndexType)it indexBuffer:(id<MTLBuffer>)b indexBufferOffset:(NSUInteger)o instanceCount:(NSUInteger)k { Drew(); }
- (void)setComputePipelineState:(id<MTLComputePipelineState>)s {}
- (void)setBytes:(const void *)b length:(NSUInteger)n atIndex:(NSUInteger)i {}
- (void)setBuffer:(id<MTLBuffer>)b offset:(NSUInteger)o atIndex:(NSUInteger)i {}
- (void)setTexture:(id<MTLTexture>)t atIndex:(NSUInteger)i {}
- (void)setSamplerState:(id<MTLSamplerState>)s atIndex:(NSUInteger)i {}
- (void)setThreadgroupMemoryLength:(NSUInteger)n atIndex:(NSUInteger)i {}
- (void)dispatchThreadgroups:(MTLSize)g threadsPerThreadgroup:(MTLSize)s { Drew(); }
- (void)dispatchThreads:(MTLSize)t threadsPerThreadgroup:(MTLSize)s { Drew(); }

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
- (void)generateMipmapsForTexture:(id<MTLTexture>)t {}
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
- (void)enqueue { @synchronized(self) { if (_status < MTLCommandBufferStatusEnqueued) _status = MTLCommandBufferStatusEnqueued; } }
- (void)commit {
  @synchronized(self) {
    if (_status >= MTLCommandBufferStatusCommitted) return;
    _status = MTLCommandBufferStatusCommitted;
  }
  _start = CACurrentMediaTime();
  @synchronized(_queue) { for (dispatch_block_t b in _work) b(); }
  _end = CACurrentMediaTime();
  _work = nil;
  @synchronized(self) { _status = MTLCommandBufferStatusCompleted; }
  NSArray *first = _scheduled, *then = _completed;
  _scheduled = _completed = nil;
  if (!first.count && !then.count) return;
  // Metal calls handlers on a thread of its own, and waitUntilCompleted returns after them.
  dispatch_group_async(_group, dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_HIGH, 0), ^{
    @autoreleasepool {
      for (MTLCommandBufferHandler h in first) h(self);
      for (MTLCommandBufferHandler h in then) h(self);
    }
  });
}
- (void)addScheduledHandler:(MTLCommandBufferHandler)b { [_scheduled addObject:[b copy]]; }
- (void)addCompletedHandler:(MTLCommandBufferHandler)b { [_completed addObject:[b copy]]; }
- (void)presentDrawable:(id<MTLDrawable>)d { if (d) [_work addObject:^{ [d present]; }]; }
- (void)presentDrawable:(id<MTLDrawable>)d atTime:(CFTimeInterval)t { [self presentDrawable:d]; }
- (void)presentDrawable:(id<MTLDrawable>)d afterMinimumDuration:(CFTimeInterval)t { [self presentDrawable:d]; }
- (void)waitUntilScheduled {}
- (void)waitUntilCompleted { dispatch_group_wait(_group, DISPATCH_TIME_FOREVER); }
- (SIMMTLEncoder *)encoder { if (!_work) return nil; SIMMTLEncoder *e = [SIMMTLEncoder new]; e->_buffer = self; return e; }
- (id<MTLRenderCommandEncoder>)renderCommandEncoderWithDescriptor:(MTLRenderPassDescriptor *)d {
  for (NSNumber *k in [d.colorAttachments used]) {
    MTLRenderPassColorAttachmentDescriptor *a = [d.colorAttachments[k.unsignedIntegerValue] copy];
    if (!a.texture) continue;
    [_work addObject:^{
      if (a.loadAction == MTLLoadActionClear) Clear((SIMMTLTexture *)a.texture, a.level, a.slice, a.clearColor);
      bool resolve = a.storeAction == MTLStoreActionMultisampleResolve || a.storeAction == MTLStoreActionStoreAndMultisampleResolve;
      if (resolve) Copy((SIMMTLTexture *)a.texture, a.slice, a.level, MTLOriginMake(0, 0, 0), [(SIMMTLTexture *)a.texture sizeAt:a.level], (SIMMTLTexture *)a.resolveTexture, a.resolveSlice, a.resolveLevel, MTLOriginMake(0, 0, 0));
    }];
  }
  return [self encoder];
}
- (id<MTLComputeCommandEncoder>)computeCommandEncoder { return [self encoder]; }
- (id<MTLBlitCommandEncoder>)blitCommandEncoder { return [self encoder]; }
- (void)pushDebugGroup:(NSString *)s {}
- (void)popDebugGroup {}
@end
@interface SIMMTLCommandQueue : NSObject <MTLCommandQueue>
@end
@implementation SIMMTLCommandQueue
RESOURCE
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
  return n && n <= self.maxBufferLength ? Buffer(calloc(1, n), n, o, ^(void *p, NSUInteger s) { free(p); }) : nil;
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
- (id<MTLSamplerState>)newSamplerStateWithDescriptor:(MTLSamplerDescriptor *)d { return State(d.label); }
- (id<MTLDepthStencilState>)newDepthStencilStateWithDescriptor:(MTLDepthStencilDescriptor *)d { return State(d.label); }
- (id<MTLLibrary>)newDefaultLibrary { return [SIMMTLLibrary new]; }
- (id<MTLLibrary>)newDefaultLibraryWithBundle:(NSBundle *)b error:(NSError **)e { return [SIMMTLLibrary new]; }
- (id<MTLLibrary>)newLibraryWithURL:(NSURL *)u error:(NSError **)e { return [SIMMTLLibrary new]; }
- (id<MTLLibrary>)newLibraryWithSource:(NSString *)s options:(MTLCompileOptions *)o error:(NSError **)e { return [SIMMTLLibrary new]; }
static NSError *Missing(NSString *what) { return [NSError errorWithDomain:@"MTLLibraryErrorDomain" code:3 userInfo:@{NSLocalizedDescriptionKey : what}]; }
- (id<MTLRenderPipelineState>)newRenderPipelineStateWithDescriptor:(MTLRenderPipelineDescriptor *)d error:(NSError **)e {
  if (d.vertexFunction) return State(d.label);
  if (e) *e = Missing(@"A render pipeline needs a vertex function.");
  return nil;
}
- (id<MTLRenderPipelineState>)newRenderPipelineStateWithDescriptor:(MTLRenderPipelineDescriptor *)d options:(MTLPipelineOption)o reflection:(MTLAutoreleasedRenderPipelineReflection *)r error:(NSError **)e {
  if (o & MTLPipelineOptionFailOnBinaryArchiveMiss) { if (e) *e = Missing(@"The pipeline is not in the archive."); return nil; }
  if (r) *r = [MTLRenderPipelineReflection new];
  return [self newRenderPipelineStateWithDescriptor:d error:e];
}
- (id<MTLComputePipelineState>)newComputePipelineStateWithFunction:(id<MTLFunction>)f error:(NSError **)e {
  if (f) return State(f.label);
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
