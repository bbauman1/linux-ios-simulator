// The image filters some apps use beside Metal. They don't filter yet: where source and destination have the same size, the
// picture is copied unchanged, and otherwise nothing is written. Histograms stay empty.
#pragma once
#import <Metal/Metal.h>
NS_ASSUME_NONNULL_BEGIN
MTL_EXTERN BOOL MPSSupportsMTLDevice(id<MTLDevice> _Nullable device);
typedef NS_ENUM(NSUInteger, MPSImageEdgeMode) { MPSImageEdgeModeZero = 0, MPSImageEdgeModeClamp };
typedef struct { double scaleX, scaleY, translateX, translateY; } MPSScaleTransform;
@interface MPSKernel : NSObject
- (instancetype)initWithDevice:(id<MTLDevice>)device;
@property(nonatomic, readonly) id<MTLDevice> device;
@property(nonatomic, copy, nullable) NSString *label;
@end
@interface MPSUnaryImageKernel : MPSKernel
@property(nonatomic) MPSImageEdgeMode edgeMode;
@property(nonatomic) MTLRegion clipRect;
- (void)encodeToCommandBuffer:(id<MTLCommandBuffer>)b sourceTexture:(id<MTLTexture>)s destinationTexture:(id<MTLTexture>)d NS_SWIFT_NAME(encode(commandBuffer:sourceTexture:destinationTexture:));
@end
@interface MPSImageGaussianBlur : MPSUnaryImageKernel
- (instancetype)initWithDevice:(id<MTLDevice>)device sigma:(float)sigma;
@property(nonatomic, readonly) float sigma;
@end
@interface MPSImageConvolution : MPSUnaryImageKernel
- (instancetype)initWithDevice:(id<MTLDevice>)device kernelWidth:(NSUInteger)w kernelHeight:(NSUInteger)h weights:(const float *)weights;
@property(nonatomic) float bias;
@end
@interface MPSImageScale : MPSUnaryImageKernel
@property(nonatomic, nullable) const MPSScaleTransform *scaleTransform;
@end
@interface MPSImageBilinearScale : MPSImageScale
@end
@interface MPSImageLanczosScale : MPSImageScale
@end
typedef __attribute__((ext_vector_type(4))) float vector_float4;
typedef struct {
  NSUInteger numberOfHistogramEntries;
  BOOL histogramForAlpha;
  vector_float4 minPixelValue, maxPixelValue;
} MPSImageHistogramInfo;
@interface MPSImageHistogram : MPSKernel
- (instancetype)initWithDevice:(id<MTLDevice>)device histogramInfo:(const MPSImageHistogramInfo *)info;
@property(nonatomic) MTLRegion clipRectSource;
@property(nonatomic) BOOL zeroHistogram;
@property(nonatomic, readonly) MPSImageHistogramInfo histogramInfo;
- (size_t)histogramSizeForSourceFormat:(MTLPixelFormat)format NS_SWIFT_NAME(histogramSize(forSourceFormat:));
- (void)encodeToCommandBuffer:(id<MTLCommandBuffer>)b sourceTexture:(id<MTLTexture>)s histogram:(id<MTLBuffer>)h histogramOffset:(NSUInteger)o NS_SWIFT_NAME(encode(to:sourceTexture:histogram:histogramOffset:));
@end
NS_ASSUME_NONNULL_END
