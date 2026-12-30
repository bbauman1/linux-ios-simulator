// Clean-room Metal, written from public documentation. Everything runs on the CPU. Shaders run when they were compiled
// by metal/metalc into the bundle's default.metallib, or from source at run time. Otherwise what they draw stays blank.
#pragma once
#import <CoreFoundation/CoreFoundation.h>
#import <CoreGraphics/CoreGraphics.h>
#import <QuartzCore/QuartzCore.h>
#import <IOSurface/IOSurface.h>
#include <dispatch/dispatch.h>

#define MTL_EXTERN CG_EXTERN
#define MTL_INLINE static inline

NS_ASSUME_NONNULL_BEGIN

#pragma mark Values

typedef NS_ENUM(NSUInteger, MTLPixelFormat) {
  MTLPixelFormatInvalid = 0, MTLPixelFormatA8Unorm = 1, MTLPixelFormatR8Unorm = 10, MTLPixelFormatR8Unorm_sRGB NS_SWIFT_NAME(r8Unorm_srgb) = 11,
  MTLPixelFormatR8Snorm = 12, MTLPixelFormatR8Uint = 13, MTLPixelFormatR8Sint = 14, MTLPixelFormatR16Unorm = 20, MTLPixelFormatR16Snorm = 22,
  MTLPixelFormatR16Uint = 23, MTLPixelFormatR16Sint = 24, MTLPixelFormatR16Float = 25, MTLPixelFormatRG8Unorm = 30,
  MTLPixelFormatRG8Snorm = 32, MTLPixelFormatRG8Uint = 33, MTLPixelFormatRG8Sint = 34, MTLPixelFormatR32Uint = 53, MTLPixelFormatR32Sint = 54,
  MTLPixelFormatR32Float = 55, MTLPixelFormatRG16Unorm = 60, MTLPixelFormatRG16Snorm = 62, MTLPixelFormatRG16Uint = 63, MTLPixelFormatRG16Sint = 64,
  MTLPixelFormatRG16Float = 65, MTLPixelFormatRGBA8Unorm = 70, MTLPixelFormatRGBA8Unorm_sRGB NS_SWIFT_NAME(rgba8Unorm_srgb) = 71,
  MTLPixelFormatRGBA8Snorm = 72, MTLPixelFormatRGBA8Uint = 73, MTLPixelFormatRGBA8Sint = 74, MTLPixelFormatBGRA8Unorm = 80,
  MTLPixelFormatBGRA8Unorm_sRGB NS_SWIFT_NAME(bgra8Unorm_srgb) = 81, MTLPixelFormatRGB10A2Unorm = 90, MTLPixelFormatRG11B10Float = 92,
  MTLPixelFormatRG32Uint = 103, MTLPixelFormatRG32Sint = 104, MTLPixelFormatRG32Float = 105, MTLPixelFormatRGBA16Unorm = 110,
  MTLPixelFormatRGBA16Snorm = 112, MTLPixelFormatRGBA16Uint = 113, MTLPixelFormatRGBA16Sint = 114, MTLPixelFormatRGBA16Float = 115,
  MTLPixelFormatRGBA32Uint = 123, MTLPixelFormatRGBA32Sint = 124, MTLPixelFormatRGBA32Float = 125, MTLPixelFormatDepth16Unorm = 250,
  MTLPixelFormatDepth32Float = 252, MTLPixelFormatStencil8 = 253, MTLPixelFormatDepth32Float_Stencil8 = 260,
};
typedef NS_ENUM(NSUInteger, MTLTextureType) {
  MTLTextureType1D = 0, MTLTextureType1DArray, MTLTextureType2D, MTLTextureType2DArray, MTLTextureType2DMultisample, MTLTextureTypeCube,
  MTLTextureTypeCubeArray, MTLTextureType3D, MTLTextureType2DMultisampleArray, MTLTextureTypeTextureBuffer NS_SWIFT_NAME(typeTextureBuffer),
};
typedef NS_OPTIONS(NSUInteger, MTLTextureUsage) {
  MTLTextureUsageUnknown = 0, MTLTextureUsageShaderRead = 1, MTLTextureUsageShaderWrite = 2, MTLTextureUsageRenderTarget = 4, MTLTextureUsagePixelFormatView = 16,
};
typedef NS_ENUM(NSUInteger, MTLStorageMode) { MTLStorageModeShared = 0, MTLStorageModeManaged, MTLStorageModePrivate, MTLStorageModeMemoryless };
typedef NS_ENUM(NSUInteger, MTLCPUCacheMode) { MTLCPUCacheModeDefaultCache = 0, MTLCPUCacheModeWriteCombined };
typedef NS_ENUM(NSUInteger, MTLHazardTrackingMode) { MTLHazardTrackingModeDefault = 0, MTLHazardTrackingModeUntracked, MTLHazardTrackingModeTracked };
typedef NS_OPTIONS(NSUInteger, MTLResourceOptions) {
  // Swift hides an option that is 0, unless it has a Swift name.
  MTLResourceCPUCacheModeDefaultCache NS_SWIFT_NAME(cpuCacheModeDefaultCache) = 0, MTLResourceCPUCacheModeWriteCombined = 1, MTLResourceStorageModeShared NS_SWIFT_NAME(storageModeShared) = 0,
  MTLResourceStorageModeManaged = 1 << 4, MTLResourceStorageModePrivate = 2 << 4, MTLResourceStorageModeMemoryless = 3 << 4,
  MTLResourceHazardTrackingModeUntracked = 1 << 8,
};
typedef NS_ENUM(NSUInteger, MTLLoadAction) { MTLLoadActionDontCare = 0, MTLLoadActionLoad, MTLLoadActionClear };
typedef NS_ENUM(NSUInteger, MTLStoreAction) { MTLStoreActionDontCare = 0, MTLStoreActionStore, MTLStoreActionMultisampleResolve, MTLStoreActionStoreAndMultisampleResolve };
typedef NS_ENUM(NSUInteger, MTLBlendFactor) {
  MTLBlendFactorZero = 0, MTLBlendFactorOne, MTLBlendFactorSourceColor, MTLBlendFactorOneMinusSourceColor, MTLBlendFactorSourceAlpha,
  MTLBlendFactorOneMinusSourceAlpha, MTLBlendFactorDestinationColor, MTLBlendFactorOneMinusDestinationColor, MTLBlendFactorDestinationAlpha,
  MTLBlendFactorOneMinusDestinationAlpha, MTLBlendFactorSourceAlphaSaturated, MTLBlendFactorBlendColor, MTLBlendFactorOneMinusBlendColor,
  MTLBlendFactorBlendAlpha, MTLBlendFactorOneMinusBlendAlpha,
};
typedef NS_ENUM(NSUInteger, MTLBlendOperation) { MTLBlendOperationAdd = 0, MTLBlendOperationSubtract, MTLBlendOperationReverseSubtract, MTLBlendOperationMin, MTLBlendOperationMax };
typedef NS_OPTIONS(NSUInteger, MTLColorWriteMask) {
  MTLColorWriteMaskNone = 0, MTLColorWriteMaskAlpha = 1, MTLColorWriteMaskBlue = 2, MTLColorWriteMaskGreen = 4, MTLColorWriteMaskRed = 8, MTLColorWriteMaskAll = 15,
};
typedef NS_ENUM(NSUInteger, MTLPrimitiveType) { MTLPrimitiveTypePoint = 0, MTLPrimitiveTypeLine, MTLPrimitiveTypeLineStrip, MTLPrimitiveTypeTriangle, MTLPrimitiveTypeTriangleStrip };
typedef NS_ENUM(NSUInteger, MTLIndexType) { MTLIndexTypeUInt16 = 0, MTLIndexTypeUInt32 };
typedef NS_ENUM(NSUInteger, MTLCullMode) { MTLCullModeNone = 0, MTLCullModeFront, MTLCullModeBack };
typedef NS_ENUM(NSUInteger, MTLWinding) { MTLWindingClockwise = 0, MTLWindingCounterClockwise };
typedef NS_ENUM(NSUInteger, MTLCompareFunction) {
  MTLCompareFunctionNever = 0, MTLCompareFunctionLess, MTLCompareFunctionEqual, MTLCompareFunctionLessEqual, MTLCompareFunctionGreater,
  MTLCompareFunctionNotEqual, MTLCompareFunctionGreaterEqual, MTLCompareFunctionAlways,
};
typedef NS_ENUM(NSUInteger, MTLSamplerMinMagFilter) { MTLSamplerMinMagFilterNearest = 0, MTLSamplerMinMagFilterLinear };
typedef NS_ENUM(NSUInteger, MTLSamplerMipFilter) { MTLSamplerMipFilterNotMipmapped = 0, MTLSamplerMipFilterNearest, MTLSamplerMipFilterLinear };
typedef NS_ENUM(NSUInteger, MTLSamplerAddressMode) {
  MTLSamplerAddressModeClampToEdge = 0, MTLSamplerAddressModeMirrorClampToEdge, MTLSamplerAddressModeRepeat, MTLSamplerAddressModeMirrorRepeat, MTLSamplerAddressModeClampToZero,
};
typedef NS_ENUM(NSUInteger, MTLCommandBufferStatus) {
  MTLCommandBufferStatusNotEnqueued = 0, MTLCommandBufferStatusEnqueued, MTLCommandBufferStatusCommitted, MTLCommandBufferStatusScheduled,
  MTLCommandBufferStatusCompleted, MTLCommandBufferStatusError,
};
typedef NS_ENUM(NSInteger, MTLGPUFamily) {
  MTLGPUFamilyApple1 = 1001, MTLGPUFamilyApple2, MTLGPUFamilyApple3, MTLGPUFamilyApple4, MTLGPUFamilyApple5, MTLGPUFamilyApple6, MTLGPUFamilyApple7,
  MTLGPUFamilyApple8, MTLGPUFamilyApple9, MTLGPUFamilyMac2 = 2002, MTLGPUFamilyCommon1 = 3001, MTLGPUFamilyCommon2, MTLGPUFamilyCommon3, MTLGPUFamilyMetal3 = 5001,
};
typedef NS_ENUM(NSUInteger, MTLFunctionType) { MTLFunctionTypeVertex = 1, MTLFunctionTypeFragment, MTLFunctionTypeKernel };
typedef NS_ENUM(NSUInteger, MTLDataType) {
  MTLDataTypeNone = 0, MTLDataTypeFloat = 3, MTLDataTypeFloat2, MTLDataTypeFloat3, MTLDataTypeFloat4, MTLDataTypeInt = 29, MTLDataTypeInt2,
  MTLDataTypeInt3, MTLDataTypeInt4, MTLDataTypeUInt = 33, MTLDataTypeUInt2, MTLDataTypeUInt3, MTLDataTypeUInt4,
  MTLDataTypeHalf = 16, MTLDataTypeHalf2, MTLDataTypeHalf3, MTLDataTypeHalf4, MTLDataTypeShort = 37, MTLDataTypeShort2, MTLDataTypeShort3, MTLDataTypeShort4,
  MTLDataTypeUShort = 41, MTLDataTypeUShort2, MTLDataTypeUShort3, MTLDataTypeUShort4, MTLDataTypeChar = 45, MTLDataTypeChar2, MTLDataTypeChar3, MTLDataTypeChar4,
  MTLDataTypeUChar = 49, MTLDataTypeUChar2, MTLDataTypeUChar3, MTLDataTypeUChar4, MTLDataTypeBool = 53, MTLDataTypeBool2, MTLDataTypeBool3, MTLDataTypeBool4,
};
typedef NS_OPTIONS(NSUInteger, MTLPipelineOption) {
  MTLPipelineOptionNone = 0, MTLPipelineOptionArgumentInfo = 1, MTLPipelineOptionBufferTypeInfo = 2, MTLPipelineOptionFailOnBinaryArchiveMiss = 4,
};
typedef NS_ENUM(NSUInteger, MTLVertexFormat) {
  MTLVertexFormatInvalid = 0, MTLVertexFormatFloat = 28, MTLVertexFormatFloat2, MTLVertexFormatFloat3, MTLVertexFormatFloat4,
};
typedef NS_ENUM(NSUInteger, MTLVertexStepFunction) { MTLVertexStepFunctionConstant = 0, MTLVertexStepFunctionPerVertex, MTLVertexStepFunctionPerInstance };
typedef NS_OPTIONS(NSUInteger, MTLRenderStages) { MTLRenderStageVertex = 1, MTLRenderStageFragment = 2 };

typedef struct { NSUInteger x, y, z; } MTLOrigin;
typedef struct { NSUInteger width, height, depth; } MTLSize;
typedef struct { MTLOrigin origin; MTLSize size; } MTLRegion;
typedef struct { double red, green, blue, alpha; } MTLClearColor;
typedef struct { double originX, originY, width, height, znear, zfar; } MTLViewport;
typedef struct { NSUInteger x, y, width, height; } MTLScissorRect;
MTL_INLINE MTLOrigin MTLOriginMake(NSUInteger x, NSUInteger y, NSUInteger z) { return (MTLOrigin){x, y, z}; }
MTL_INLINE MTLSize MTLSizeMake(NSUInteger w, NSUInteger h, NSUInteger d) { return (MTLSize){w, h, d}; }
MTL_INLINE MTLRegion MTLRegionMake1D(NSUInteger x, NSUInteger w) { return (MTLRegion){{x, 0, 0}, {w, 1, 1}}; }
MTL_INLINE MTLRegion MTLRegionMake2D(NSUInteger x, NSUInteger y, NSUInteger w, NSUInteger h) { return (MTLRegion){{x, y, 0}, {w, h, 1}}; }
MTL_INLINE MTLRegion MTLRegionMake3D(NSUInteger x, NSUInteger y, NSUInteger z, NSUInteger w, NSUInteger h, NSUInteger d) { return (MTLRegion){{x, y, z}, {w, h, d}}; }
MTL_INLINE MTLClearColor MTLClearColorMake(double r, double g, double b, double a) { return (MTLClearColor){r, g, b, a}; }

#pragma mark Resources

@protocol MTLDevice, MTLTexture, MTLBuffer, MTLLibrary, MTLFunction, MTLCommandQueue, MTLCommandBuffer, MTLRenderCommandEncoder, MTLComputeCommandEncoder,
    MTLBlitCommandEncoder, MTLRenderPipelineState, MTLComputePipelineState, MTLSamplerState, MTLDepthStencilState, MTLBinaryArchive, MTLHeap;

@protocol MTLResource <NSObject>
@property(nonatomic, copy, nullable) NSString *label;
@property(nonatomic, readonly) id<MTLDevice> device;
@property(nonatomic, readonly) MTLStorageMode storageMode;
@property(nonatomic, readonly) MTLCPUCacheMode cpuCacheMode;
@property(nonatomic, readonly) MTLResourceOptions resourceOptions;
@property(nonatomic, readonly) NSUInteger allocatedSize;
@end

@interface MTLTextureDescriptor : NSObject <NSCopying>
+ (MTLTextureDescriptor *)texture2DDescriptorWithPixelFormat:(MTLPixelFormat)f width:(NSUInteger)w height:(NSUInteger)h mipmapped:(BOOL)mipmapped NS_SWIFT_NAME(texture2DDescriptor(pixelFormat:width:height:mipmapped:));
@property(nonatomic) MTLTextureType textureType;
@property(nonatomic) MTLPixelFormat pixelFormat;
@property(nonatomic) NSUInteger width, height, depth, mipmapLevelCount, sampleCount, arrayLength;
@property(nonatomic) MTLResourceOptions resourceOptions;
@property(nonatomic) MTLCPUCacheMode cpuCacheMode;
@property(nonatomic) MTLStorageMode storageMode;
@property(nonatomic) MTLHazardTrackingMode hazardTrackingMode;
@property(nonatomic) MTLTextureUsage usage;
@property(nonatomic) BOOL allowGPUOptimizedContents;
@end

@protocol MTLTexture <MTLResource>
@property(nonatomic, readonly) MTLTextureType textureType;
@property(nonatomic, readonly) MTLPixelFormat pixelFormat;
@property(nonatomic, readonly) NSUInteger width, height, depth, mipmapLevelCount, sampleCount, arrayLength;
@property(nonatomic, readonly) MTLTextureUsage usage;
@property(nonatomic, readonly, getter=isFramebufferOnly) BOOL framebufferOnly;
@property(nonatomic, readonly, nullable) IOSurfaceRef iosurface;
@property(nonatomic, readonly, nullable) id<MTLBuffer> buffer;
- (void)getBytes:(void *)bytes bytesPerRow:(NSUInteger)stride bytesPerImage:(NSUInteger)image fromRegion:(MTLRegion)r mipmapLevel:(NSUInteger)level slice:(NSUInteger)slice NS_SWIFT_NAME(getBytes(_:bytesPerRow:bytesPerImage:from:mipmapLevel:slice:));
- (void)getBytes:(void *)bytes bytesPerRow:(NSUInteger)stride fromRegion:(MTLRegion)r mipmapLevel:(NSUInteger)level NS_SWIFT_NAME(getBytes(_:bytesPerRow:from:mipmapLevel:));
- (void)replaceRegion:(MTLRegion)r mipmapLevel:(NSUInteger)level slice:(NSUInteger)slice withBytes:(const void *)bytes bytesPerRow:(NSUInteger)stride bytesPerImage:(NSUInteger)image NS_SWIFT_NAME(replace(region:mipmapLevel:slice:withBytes:bytesPerRow:bytesPerImage:));
- (void)replaceRegion:(MTLRegion)r mipmapLevel:(NSUInteger)level withBytes:(const void *)bytes bytesPerRow:(NSUInteger)stride NS_SWIFT_NAME(replace(region:mipmapLevel:withBytes:bytesPerRow:));
/// Shares this texture's memory. The new format must have as many bytes a pixel.
- (nullable id<MTLTexture>)newTextureViewWithPixelFormat:(MTLPixelFormat)f NS_SWIFT_NAME(makeTextureView(pixelFormat:));
@end

@protocol MTLBuffer <MTLResource>
@property(nonatomic, readonly) NSUInteger length;
- (void *)contents NS_RETURNS_INNER_POINTER;
- (nullable id<MTLTexture>)newTextureWithDescriptor:(MTLTextureDescriptor *)d offset:(NSUInteger)offset bytesPerRow:(NSUInteger)stride NS_SWIFT_NAME(makeTexture(descriptor:offset:bytesPerRow:));
@end

@interface MTLSamplerDescriptor : NSObject <NSCopying>
@property(nonatomic) MTLSamplerMinMagFilter minFilter, magFilter;
@property(nonatomic) MTLSamplerMipFilter mipFilter;
@property(nonatomic) NSUInteger maxAnisotropy;
@property(nonatomic) MTLSamplerAddressMode sAddressMode, tAddressMode, rAddressMode;
@property(nonatomic) BOOL normalizedCoordinates;
@property(nonatomic) float lodMinClamp, lodMaxClamp;
@property(nonatomic) MTLCompareFunction compareFunction;
@property(nonatomic, copy, nullable) NSString *label;
@end
@protocol MTLSamplerState <NSObject>
@property(nonatomic, readonly, nullable) NSString *label;
@property(nonatomic, readonly) id<MTLDevice> device;
@end

typedef NS_ENUM(NSUInteger, MTLStencilOperation) {
  MTLStencilOperationKeep = 0, MTLStencilOperationZero, MTLStencilOperationReplace, MTLStencilOperationIncrementClamp, MTLStencilOperationDecrementClamp,
  MTLStencilOperationInvert, MTLStencilOperationIncrementWrap, MTLStencilOperationDecrementWrap,
};
@interface MTLStencilDescriptor : NSObject <NSCopying>
@property(nonatomic) MTLCompareFunction stencilCompareFunction;
@property(nonatomic) MTLStencilOperation stencilFailureOperation, depthFailureOperation, depthStencilPassOperation;
@property(nonatomic) uint32_t readMask, writeMask;
@end
@interface MTLDepthStencilDescriptor : NSObject <NSCopying>
@property(nonatomic, copy, null_resettable) MTLStencilDescriptor *frontFaceStencil, *backFaceStencil;
@property(nonatomic) MTLCompareFunction depthCompareFunction;
@property(nonatomic, getter=isDepthWriteEnabled) BOOL depthWriteEnabled;
@property(nonatomic, copy, nullable) NSString *label;
@end
@protocol MTLDepthStencilState <NSObject>
@property(nonatomic, readonly, nullable) NSString *label;
@property(nonatomic, readonly) id<MTLDevice> device;
@end

#pragma mark Functions and pipelines

@interface MTLFunctionConstantValues : NSObject <NSCopying>
- (void)setConstantValue:(const void *)value type:(MTLDataType)type atIndex:(NSUInteger)i NS_SWIFT_NAME(setConstantValue(_:type:index:));
- (void)setConstantValue:(const void *)value type:(MTLDataType)type withName:(NSString *)name NS_SWIFT_NAME(setConstantValue(_:type:withName:));
- (void)reset;
@end
@interface MTLCompileOptions : NSObject <NSCopying>
@property(nonatomic) BOOL fastMathEnabled;
@property(nonatomic, copy, nullable) NSDictionary<NSString *, NSObject *> *preprocessorMacros;
@end

@protocol MTLFunction <NSObject>
@property(nonatomic, copy, nullable) NSString *label;
@property(nonatomic, readonly) id<MTLDevice> device;
@property(nonatomic, readonly) NSString *name;
@end
@protocol MTLLibrary <NSObject>
@property(nonatomic, copy, nullable) NSString *label;
@property(nonatomic, readonly) id<MTLDevice> device;
@property(nonatomic, readonly) NSArray<NSString *> *functionNames;
/// In a library that metalc didn't compile, any name gives a function, which draws nothing.
- (nullable id<MTLFunction>)newFunctionWithName:(NSString *)name NS_SWIFT_NAME(makeFunction(name:));
- (nullable id<MTLFunction>)newFunctionWithName:(NSString *)name constantValues:(MTLFunctionConstantValues *)values error:(NSError **)error NS_SWIFT_NAME(makeFunction(name:constantValues:));
@end

@interface MTLVertexAttributeDescriptor : NSObject <NSCopying>
@property(nonatomic) MTLVertexFormat format;
@property(nonatomic) NSUInteger offset, bufferIndex;
@end
@interface MTLVertexBufferLayoutDescriptor : NSObject <NSCopying>
@property(nonatomic) NSUInteger stride, stepRate;
@property(nonatomic) MTLVertexStepFunction stepFunction;
@end
@interface MTLVertexAttributeDescriptorArray : NSObject
- (MTLVertexAttributeDescriptor *)objectAtIndexedSubscript:(NSUInteger)i;
- (void)setObject:(nullable MTLVertexAttributeDescriptor *)d atIndexedSubscript:(NSUInteger)i;
@end
@interface MTLVertexBufferLayoutDescriptorArray : NSObject
- (MTLVertexBufferLayoutDescriptor *)objectAtIndexedSubscript:(NSUInteger)i;
- (void)setObject:(nullable MTLVertexBufferLayoutDescriptor *)d atIndexedSubscript:(NSUInteger)i;
@end
@interface MTLVertexDescriptor : NSObject <NSCopying>
+ (MTLVertexDescriptor *)vertexDescriptor;
@property(nonatomic, readonly) MTLVertexAttributeDescriptorArray *attributes;
@property(nonatomic, readonly) MTLVertexBufferLayoutDescriptorArray *layouts;
@end

@interface MTLRenderPipelineColorAttachmentDescriptor : NSObject <NSCopying>
@property(nonatomic) MTLPixelFormat pixelFormat;
@property(nonatomic, getter=isBlendingEnabled) BOOL blendingEnabled;
@property(nonatomic) MTLBlendFactor sourceRGBBlendFactor, destinationRGBBlendFactor, sourceAlphaBlendFactor, destinationAlphaBlendFactor;
@property(nonatomic) MTLBlendOperation rgbBlendOperation, alphaBlendOperation;
@property(nonatomic) MTLColorWriteMask writeMask;
@end
@interface MTLRenderPipelineColorAttachmentDescriptorArray : NSObject
- (null_unspecified MTLRenderPipelineColorAttachmentDescriptor *)objectAtIndexedSubscript:(NSUInteger)i;
- (void)setObject:(nullable MTLRenderPipelineColorAttachmentDescriptor *)d atIndexedSubscript:(NSUInteger)i;
@end
@interface MTLRenderPipelineDescriptor : NSObject <NSCopying>
@property(nonatomic, copy, nullable) NSString *label;
@property(nonatomic, strong, nullable) id<MTLFunction> vertexFunction, fragmentFunction;
@property(nonatomic, copy, nullable) MTLVertexDescriptor *vertexDescriptor;
@property(nonatomic) NSUInteger sampleCount, rasterSampleCount;
@property(nonatomic, getter=isAlphaToCoverageEnabled) BOOL alphaToCoverageEnabled;
@property(nonatomic, getter=isRasterizationEnabled) BOOL rasterizationEnabled;
@property(nonatomic, readonly) MTLRenderPipelineColorAttachmentDescriptorArray *colorAttachments;
@property(nonatomic) MTLPixelFormat depthAttachmentPixelFormat, stencilAttachmentPixelFormat;
@property(nonatomic, copy, nullable) NSArray<id<MTLBinaryArchive>> *binaryArchives;
- (void)reset;
@end
@interface MTLComputePipelineDescriptor : NSObject <NSCopying>
@property(nonatomic, copy, nullable) NSString *label;
@property(nonatomic, strong, nullable) id<MTLFunction> computeFunction;
@property(nonatomic) BOOL threadGroupSizeIsMultipleOfThreadExecutionWidth;
@property(nonatomic, copy, nullable) NSArray<id<MTLBinaryArchive>> *binaryArchives;
@end
@interface MTLRenderPipelineReflection : NSObject
@end
@interface MTLComputePipelineReflection : NSObject
@end
typedef MTLRenderPipelineReflection *__autoreleasing MTLAutoreleasedRenderPipelineReflection;
typedef MTLComputePipelineReflection *__autoreleasing MTLAutoreleasedComputePipelineReflection;

@protocol MTLRenderPipelineState <NSObject>
@property(nonatomic, readonly, nullable) NSString *label;
@property(nonatomic, readonly) id<MTLDevice> device;
@end
@protocol MTLComputePipelineState <NSObject>
@property(nonatomic, readonly, nullable) NSString *label;
@property(nonatomic, readonly) id<MTLDevice> device;
@property(nonatomic, readonly) NSUInteger maxTotalThreadsPerThreadgroup, threadExecutionWidth, staticThreadgroupMemoryLength;
@end

@interface MTLBinaryArchiveDescriptor : NSObject <NSCopying>
@property(nonatomic, copy, nullable) NSURL *url;
@end
/// Always empty. Writing one leaves an empty file.
@protocol MTLBinaryArchive <NSObject>
@property(nonatomic, copy, nullable) NSString *label;
@property(nonatomic, readonly) id<MTLDevice> device;
- (BOOL)addRenderPipelineFunctionsWithDescriptor:(MTLRenderPipelineDescriptor *)d error:(NSError **)error NS_SWIFT_NAME(addRenderPipelineFunctions(descriptor:));
- (BOOL)addComputePipelineFunctionsWithDescriptor:(MTLComputePipelineDescriptor *)d error:(NSError **)error NS_SWIFT_NAME(addComputePipelineFunctions(descriptor:));
- (BOOL)serializeToURL:(NSURL *)url error:(NSError **)error NS_SWIFT_NAME(serialize(to:));
@end

#pragma mark Device

MTL_EXTERN id<MTLDevice> _Nullable MTLCreateSystemDefaultDevice(void) NS_RETURNS_RETAINED;

@protocol MTLDevice <NSObject>
@property(nonatomic, readonly) NSString *name;
@property(nonatomic, readonly) uint64_t registryID;
@property(nonatomic, readonly) MTLSize maxThreadsPerThreadgroup;
@property(nonatomic, readonly) BOOL hasUnifiedMemory;
@property(nonatomic, readonly) NSUInteger maxBufferLength, currentAllocatedSize;
@property(nonatomic, readonly) uint64_t recommendedMaxWorkingSetSize;
/// Common 1 to 3 and Apple 1 to 3.
- (BOOL)supportsFamily:(MTLGPUFamily)family NS_SWIFT_NAME(supportsFamily(_:));
- (BOOL)supportsTextureSampleCount:(NSUInteger)n NS_SWIFT_NAME(supportsTextureSampleCount(_:));
- (NSUInteger)minimumLinearTextureAlignmentForPixelFormat:(MTLPixelFormat)f NS_SWIFT_NAME(minimumLinearTextureAlignment(for:));
- (NSUInteger)minimumTextureBufferAlignmentForPixelFormat:(MTLPixelFormat)f NS_SWIFT_NAME(minimumTextureBufferAlignment(for:));

- (nullable id<MTLCommandQueue>)newCommandQueue NS_SWIFT_NAME(makeCommandQueue());
- (nullable id<MTLCommandQueue>)newCommandQueueWithMaxCommandBufferCount:(NSUInteger)n NS_SWIFT_NAME(makeCommandQueue(maxCommandBufferCount:));
- (nullable id<MTLBuffer>)newBufferWithLength:(NSUInteger)n options:(MTLResourceOptions)o NS_SWIFT_NAME(makeBuffer(length:options:));
- (nullable id<MTLBuffer>)newBufferWithBytes:(const void *)bytes length:(NSUInteger)n options:(MTLResourceOptions)o NS_SWIFT_NAME(makeBuffer(bytes:length:options:));
- (nullable id<MTLBuffer>)newBufferWithBytesNoCopy:(void *)bytes length:(NSUInteger)n options:(MTLResourceOptions)o deallocator:(void (^_Nullable)(void *pointer, NSUInteger length))free NS_SWIFT_NAME(makeBuffer(bytesNoCopy:length:options:deallocator:));
- (nullable id<MTLTexture>)newTextureWithDescriptor:(MTLTextureDescriptor *)d NS_SWIFT_NAME(makeTexture(descriptor:));
- (nullable id<MTLTexture>)newTextureWithDescriptor:(MTLTextureDescriptor *)d iosurface:(IOSurfaceRef)s plane:(NSUInteger)plane NS_SWIFT_NAME(makeTexture(descriptor:iosurface:plane:));
- (nullable id<MTLSamplerState>)newSamplerStateWithDescriptor:(MTLSamplerDescriptor *)d NS_SWIFT_NAME(makeSamplerState(descriptor:));
- (nullable id<MTLDepthStencilState>)newDepthStencilStateWithDescriptor:(MTLDepthStencilDescriptor *)d NS_SWIFT_NAME(makeDepthStencilState(descriptor:));

/// Libraries stand for shaders without holding any, so these always work.
- (nullable id<MTLLibrary>)newDefaultLibrary NS_SWIFT_NAME(makeDefaultLibrary());
- (nullable id<MTLLibrary>)newDefaultLibraryWithBundle:(NSBundle *)bundle error:(NSError **)error NS_SWIFT_NAME(makeDefaultLibrary(bundle:));
- (nullable id<MTLLibrary>)newLibraryWithURL:(NSURL *)url error:(NSError **)error NS_SWIFT_NAME(makeLibrary(URL:));
- (nullable id<MTLLibrary>)newLibraryWithSource:(NSString *)source options:(nullable MTLCompileOptions *)o error:(NSError **)error NS_SWIFT_NAME(makeLibrary(source:options:));

- (nullable id<MTLRenderPipelineState>)newRenderPipelineStateWithDescriptor:(MTLRenderPipelineDescriptor *)d error:(NSError **)error NS_SWIFT_NAME(makeRenderPipelineState(descriptor:));
- (nullable id<MTLRenderPipelineState>)newRenderPipelineStateWithDescriptor:(MTLRenderPipelineDescriptor *)d options:(MTLPipelineOption)o reflection:(MTLAutoreleasedRenderPipelineReflection _Nullable *_Nullable)r error:(NSError **)error NS_SWIFT_NAME(makeRenderPipelineState(descriptor:options:reflection:));
- (nullable id<MTLComputePipelineState>)newComputePipelineStateWithFunction:(id<MTLFunction>)f error:(NSError **)error NS_SWIFT_NAME(makeComputePipelineState(function:));
- (nullable id<MTLComputePipelineState>)newComputePipelineStateWithDescriptor:(MTLComputePipelineDescriptor *)d options:(MTLPipelineOption)o reflection:(MTLAutoreleasedComputePipelineReflection _Nullable *_Nullable)r error:(NSError **)error NS_SWIFT_NAME(makeComputePipelineState(descriptor:options:reflection:));
- (nullable id<MTLBinaryArchive>)newBinaryArchiveWithDescriptor:(MTLBinaryArchiveDescriptor *)d error:(NSError **)error NS_SWIFT_NAME(makeBinaryArchive(descriptor:));
@end

#pragma mark Commands

@interface MTLRenderPassAttachmentDescriptor : NSObject <NSCopying>
@property(nonatomic, strong, nullable) id<MTLTexture> texture, resolveTexture;
@property(nonatomic) NSUInteger level, slice, depthPlane, resolveLevel, resolveSlice;
@property(nonatomic) MTLLoadAction loadAction;
@property(nonatomic) MTLStoreAction storeAction;
@end
@interface MTLRenderPassColorAttachmentDescriptor : MTLRenderPassAttachmentDescriptor
@property(nonatomic) MTLClearColor clearColor;
@end
@interface MTLRenderPassDepthAttachmentDescriptor : MTLRenderPassAttachmentDescriptor
@property(nonatomic) double clearDepth;
@end
@interface MTLRenderPassStencilAttachmentDescriptor : MTLRenderPassAttachmentDescriptor
@property(nonatomic) uint32_t clearStencil;
@end
@interface MTLRenderPassColorAttachmentDescriptorArray : NSObject
- (null_unspecified MTLRenderPassColorAttachmentDescriptor *)objectAtIndexedSubscript:(NSUInteger)i;
- (void)setObject:(nullable MTLRenderPassColorAttachmentDescriptor *)d atIndexedSubscript:(NSUInteger)i;
@end
@interface MTLRenderPassDescriptor : NSObject <NSCopying>
+ (MTLRenderPassDescriptor *)renderPassDescriptor;
@property(nonatomic, readonly) MTLRenderPassColorAttachmentDescriptorArray *colorAttachments;
@property(nonatomic, copy, null_resettable) MTLRenderPassDepthAttachmentDescriptor *depthAttachment;
@property(nonatomic, copy, null_resettable) MTLRenderPassStencilAttachmentDescriptor *stencilAttachment;
@property(nonatomic) NSUInteger renderTargetWidth, renderTargetHeight, renderTargetArrayLength;
@end

@protocol MTLDrawable <NSObject>
@property(nonatomic, readonly) NSUInteger drawableID;
@property(nonatomic, readonly) CFTimeInterval presentedTime;
- (void)present;
- (void)presentAtTime:(CFTimeInterval)t NS_SWIFT_NAME(present(at:));
- (void)addPresentedHandler:(void (^)(id<MTLDrawable>))block;
@end

@protocol MTLCommandQueue <NSObject>
@property(nonatomic, copy, nullable) NSString *label;
@property(nonatomic, readonly) id<MTLDevice> device;
- (nullable id<MTLCommandBuffer>)commandBuffer NS_SWIFT_NAME(makeCommandBuffer());
- (nullable id<MTLCommandBuffer>)commandBufferWithUnretainedReferences NS_SWIFT_NAME(makeCommandBufferWithUnretainedReferences());
@end

typedef void (^MTLCommandBufferHandler)(id<MTLCommandBuffer> buffer);
@protocol MTLCommandBuffer <NSObject>
@property(nonatomic, copy, nullable) NSString *label;
@property(nonatomic, readonly) id<MTLDevice> device;
@property(nonatomic, readonly) id<MTLCommandQueue> commandQueue;
@property(nonatomic, readonly) MTLCommandBufferStatus status;
@property(nonatomic, readonly, nullable) NSError *error;
@property(nonatomic, readonly) CFTimeInterval kernelStartTime, kernelEndTime;
@property(nonatomic, readonly) CFTimeInterval GPUStartTime NS_SWIFT_NAME(gpuStartTime);
@property(nonatomic, readonly) CFTimeInterval GPUEndTime NS_SWIFT_NAME(gpuEndTime);
- (void)enqueue;
- (void)commit;
- (void)addScheduledHandler:(MTLCommandBufferHandler)block;
- (void)addCompletedHandler:(MTLCommandBufferHandler)block;
- (void)presentDrawable:(id<MTLDrawable>)d NS_SWIFT_NAME(present(_:));
- (void)presentDrawable:(id<MTLDrawable>)d atTime:(CFTimeInterval)t NS_SWIFT_NAME(present(_:atTime:));
- (void)presentDrawable:(id<MTLDrawable>)d afterMinimumDuration:(CFTimeInterval)t NS_SWIFT_NAME(present(_:afterMinimumDuration:));
- (void)waitUntilScheduled;
- (void)waitUntilCompleted;
- (nullable id<MTLRenderCommandEncoder>)renderCommandEncoderWithDescriptor:(MTLRenderPassDescriptor *)d NS_SWIFT_NAME(makeRenderCommandEncoder(descriptor:));
- (nullable id<MTLComputeCommandEncoder>)computeCommandEncoder NS_SWIFT_NAME(makeComputeCommandEncoder());
- (nullable id<MTLBlitCommandEncoder>)blitCommandEncoder NS_SWIFT_NAME(makeBlitCommandEncoder());
- (void)pushDebugGroup:(NSString *)s;
- (void)popDebugGroup;
@end

@protocol MTLCommandEncoder <NSObject>
@property(nonatomic, copy, nullable) NSString *label;
@property(nonatomic, readonly) id<MTLDevice> device;
- (void)endEncoding;
- (void)pushDebugGroup:(NSString *)s;
- (void)popDebugGroup;
- (void)insertDebugSignpost:(NSString *)s;
@end

@protocol MTLRenderCommandEncoder <MTLCommandEncoder>
- (void)setRenderPipelineState:(id<MTLRenderPipelineState>)s;
- (void)setStencilReferenceValue:(uint32_t)v;
- (void)setDepthStencilState:(nullable id<MTLDepthStencilState>)s;
- (void)setViewport:(MTLViewport)v;
- (void)setScissorRect:(MTLScissorRect)r;
- (void)setCullMode:(MTLCullMode)m;
- (void)setFrontFacingWinding:(MTLWinding)w NS_SWIFT_NAME(setFrontFacing(_:));
- (void)setBlendColorRed:(float)r green:(float)g blue:(float)b alpha:(float)a NS_SWIFT_NAME(setBlendColor(red:green:blue:alpha:));
- (void)setVertexBytes:(const void *)bytes length:(NSUInteger)n atIndex:(NSUInteger)i NS_SWIFT_NAME(setVertexBytes(_:length:index:));
- (void)setVertexBuffer:(nullable id<MTLBuffer>)b offset:(NSUInteger)o atIndex:(NSUInteger)i NS_SWIFT_NAME(setVertexBuffer(_:offset:index:));
- (void)setVertexBufferOffset:(NSUInteger)o atIndex:(NSUInteger)i NS_SWIFT_NAME(setVertexBufferOffset(_:index:));
- (void)setVertexTexture:(nullable id<MTLTexture>)t atIndex:(NSUInteger)i NS_SWIFT_NAME(setVertexTexture(_:index:));
- (void)setVertexSamplerState:(nullable id<MTLSamplerState>)s atIndex:(NSUInteger)i NS_SWIFT_NAME(setVertexSamplerState(_:index:));
- (void)setFragmentBytes:(const void *)bytes length:(NSUInteger)n atIndex:(NSUInteger)i NS_SWIFT_NAME(setFragmentBytes(_:length:index:));
- (void)setFragmentBuffer:(nullable id<MTLBuffer>)b offset:(NSUInteger)o atIndex:(NSUInteger)i NS_SWIFT_NAME(setFragmentBuffer(_:offset:index:));
- (void)setFragmentBufferOffset:(NSUInteger)o atIndex:(NSUInteger)i NS_SWIFT_NAME(setFragmentBufferOffset(_:index:));
- (void)setFragmentTexture:(nullable id<MTLTexture>)t atIndex:(NSUInteger)i NS_SWIFT_NAME(setFragmentTexture(_:index:));
- (void)setFragmentSamplerState:(nullable id<MTLSamplerState>)s atIndex:(NSUInteger)i NS_SWIFT_NAME(setFragmentSamplerState(_:index:));
- (void)drawPrimitives:(MTLPrimitiveType)t vertexStart:(NSUInteger)start vertexCount:(NSUInteger)n NS_SWIFT_NAME(drawPrimitives(type:vertexStart:vertexCount:));
- (void)drawPrimitives:(MTLPrimitiveType)t vertexStart:(NSUInteger)start vertexCount:(NSUInteger)n instanceCount:(NSUInteger)k NS_SWIFT_NAME(drawPrimitives(type:vertexStart:vertexCount:instanceCount:));
- (void)drawPrimitives:(MTLPrimitiveType)t vertexStart:(NSUInteger)start vertexCount:(NSUInteger)n instanceCount:(NSUInteger)k baseInstance:(NSUInteger)first NS_SWIFT_NAME(drawPrimitives(type:vertexStart:vertexCount:instanceCount:baseInstance:));
- (void)drawIndexedPrimitives:(MTLPrimitiveType)t indexCount:(NSUInteger)n indexType:(MTLIndexType)it indexBuffer:(id<MTLBuffer>)b indexBufferOffset:(NSUInteger)o NS_SWIFT_NAME(drawIndexedPrimitives(type:indexCount:indexType:indexBuffer:indexBufferOffset:));
- (void)drawIndexedPrimitives:(MTLPrimitiveType)t indexCount:(NSUInteger)n indexType:(MTLIndexType)it indexBuffer:(id<MTLBuffer>)b indexBufferOffset:(NSUInteger)o instanceCount:(NSUInteger)k NS_SWIFT_NAME(drawIndexedPrimitives(type:indexCount:indexType:indexBuffer:indexBufferOffset:instanceCount:));
@end

@protocol MTLComputeCommandEncoder <MTLCommandEncoder>
- (void)setComputePipelineState:(id<MTLComputePipelineState>)s;
- (void)setBytes:(const void *)bytes length:(NSUInteger)n atIndex:(NSUInteger)i NS_SWIFT_NAME(setBytes(_:length:index:));
- (void)setBuffer:(nullable id<MTLBuffer>)b offset:(NSUInteger)o atIndex:(NSUInteger)i NS_SWIFT_NAME(setBuffer(_:offset:index:));
- (void)setBufferOffset:(NSUInteger)o atIndex:(NSUInteger)i NS_SWIFT_NAME(setBufferOffset(_:index:));
- (void)setTexture:(nullable id<MTLTexture>)t atIndex:(NSUInteger)i NS_SWIFT_NAME(setTexture(_:index:));
- (void)setSamplerState:(nullable id<MTLSamplerState>)s atIndex:(NSUInteger)i NS_SWIFT_NAME(setSamplerState(_:index:));
- (void)setThreadgroupMemoryLength:(NSUInteger)n atIndex:(NSUInteger)i NS_SWIFT_NAME(setThreadgroupMemoryLength(_:index:));
- (void)dispatchThreadgroups:(MTLSize)groups threadsPerThreadgroup:(MTLSize)size NS_SWIFT_NAME(dispatchThreadgroups(_:threadsPerThreadgroup:));
- (void)dispatchThreads:(MTLSize)threads threadsPerThreadgroup:(MTLSize)size NS_SWIFT_NAME(dispatchThreads(_:threadsPerThreadgroup:));
@end

@protocol MTLBlitCommandEncoder <MTLCommandEncoder>
- (void)copyFromTexture:(id<MTLTexture>)a sourceSlice:(NSUInteger)as sourceLevel:(NSUInteger)al sourceOrigin:(MTLOrigin)ao sourceSize:(MTLSize)size
              toTexture:(id<MTLTexture>)b destinationSlice:(NSUInteger)bs destinationLevel:(NSUInteger)bl destinationOrigin:(MTLOrigin)bo NS_SWIFT_NAME(copy(from:sourceSlice:sourceLevel:sourceOrigin:sourceSize:to:destinationSlice:destinationLevel:destinationOrigin:));
- (void)copyFromTexture:(id<MTLTexture>)a toTexture:(id<MTLTexture>)b NS_SWIFT_NAME(copy(from:to:));
- (void)copyFromBuffer:(id<MTLBuffer>)a sourceOffset:(NSUInteger)ao toBuffer:(id<MTLBuffer>)b destinationOffset:(NSUInteger)bo size:(NSUInteger)n NS_SWIFT_NAME(copy(from:sourceOffset:to:destinationOffset:size:));
- (void)copyFromBuffer:(id<MTLBuffer>)a sourceOffset:(NSUInteger)ao sourceBytesPerRow:(NSUInteger)stride sourceBytesPerImage:(NSUInteger)image sourceSize:(MTLSize)size
             toTexture:(id<MTLTexture>)b destinationSlice:(NSUInteger)bs destinationLevel:(NSUInteger)bl destinationOrigin:(MTLOrigin)bo NS_SWIFT_NAME(copy(from:sourceOffset:sourceBytesPerRow:sourceBytesPerImage:sourceSize:to:destinationSlice:destinationLevel:destinationOrigin:));
- (void)copyFromTexture:(id<MTLTexture>)a sourceSlice:(NSUInteger)as sourceLevel:(NSUInteger)al sourceOrigin:(MTLOrigin)ao sourceSize:(MTLSize)size
               toBuffer:(id<MTLBuffer>)b destinationOffset:(NSUInteger)bo destinationBytesPerRow:(NSUInteger)stride destinationBytesPerImage:(NSUInteger)image NS_SWIFT_NAME(copy(from:sourceSlice:sourceLevel:sourceOrigin:sourceSize:to:destinationOffset:destinationBytesPerRow:destinationBytesPerImage:));
- (void)fillBuffer:(id<MTLBuffer>)b range:(NSRange)r value:(uint8_t)v NS_SWIFT_NAME(fill(buffer:range:value:));
/// Does nothing: smaller levels stay as they are.
- (void)generateMipmapsForTexture:(id<MTLTexture>)t NS_SWIFT_NAME(generateMipmaps(for:));
@end

#pragma mark Layer

@class CAMetalLayer;
@protocol CAMetalDrawable <MTLDrawable>
@property(nonatomic, readonly) id<MTLTexture> texture;
@property(nonatomic, readonly) CAMetalLayer *layer;
@end
@interface CAMetalLayer : CALayer
@property(nonatomic, strong, nullable) id<MTLDevice> device;
@property(nonatomic) MTLPixelFormat pixelFormat;
@property(nonatomic) BOOL framebufferOnly, presentsWithTransaction, allowsNextDrawableTimeout, wantsExtendedDynamicRangeContent;
/// In pixels. Follows the layer's size until it is set.
@property(nonatomic) CGSize drawableSize;
@property(nonatomic) NSUInteger maximumDrawableCount;
@property(nonatomic, nullable) CGColorSpaceRef colorspace;
- (nullable id<CAMetalDrawable>)nextDrawable;
@end

NS_ASSUME_NONNULL_END
