#pragma once
// Pictures that can be loaded, cropped, moved, layered and drawn back. Filters by name (blur, perspective) leave the picture unchanged,
// and detectors find nothing. Clean room, from public documentation.
#import <Foundation/Foundation.h>
#import <CoreFoundation/CoreFoundation.h>
#import <CoreGraphics/CoreGraphics.h>
#import <CoreVideo/CoreVideo.h>
#import <ImageIO/ImageIO.h>
NS_ASSUME_NONNULL_BEGIN
@class UIImage, UIColor, EAGLContext;
typedef int CIFormat NS_TYPED_ENUM;
typedef NSString *CIContextOption NS_TYPED_ENUM;
typedef NSString *CIImageOption NS_TYPED_ENUM;
FOUNDATION_EXPORT CIImageOption const kCIImageColorSpace, kCIImageProperties, kCIImageApplyOrientationProperty;
@protocol MTLDevice, MTLCommandQueue, MTLTexture, MTLCommandBuffer;
FOUNDATION_EXPORT CIFormat const kCIFormatRGBA8 NS_SWIFT_NAME(RGBA8), kCIFormatBGRA8 NS_SWIFT_NAME(BGRA8), kCIFormatARGB8 NS_SWIFT_NAME(ARGB8);
FOUNDATION_EXPORT CIContextOption const kCIContextWorkingColorSpace, kCIContextOutputColorSpace, kCIContextUseSoftwareRenderer, kCIContextCacheIntermediates, kCIContextPriorityRequestLow, kCIContextName, kCIContextWorkingFormat;
FOUNDATION_EXPORT NSString *const kCIInputImageKey, *const kCIInputRadiusKey, *const kCIInputBackgroundImageKey, *const kCIInputMaskImageKey, *const kCIInputScaleKey, *const kCIInputSharpnessKey, *const kCIInputContrastKey, *const kCIInputAspectRatioKey,
    *const kCIInputIntensityKey, *const kCIInputSaturationKey, *const kCIInputBrightnessKey, *const kCIInputCenterKey, *const kCIInputAngleKey, *const kCIInputColorKey, *const kCIInputTransformKey, *const kCIInputExtentKey, *const kCIOutputImageKey;
@interface CIColor : NSObject <NSCopying>
+ (instancetype)colorWithRed:(CGFloat)r green:(CGFloat)g blue:(CGFloat)b;
+ (instancetype)colorWithRed:(CGFloat)r green:(CGFloat)g blue:(CGFloat)b alpha:(CGFloat)a;
+ (instancetype)colorWithCGColor:(CGColorRef)color;
@property(class, strong, readonly) CIColor *blackColor, *whiteColor, *grayColor, *redColor, *greenColor, *blueColor, *clearColor;
- (instancetype)initWithColor:(UIColor *)color;
@property(readonly) CGFloat red, green, blue, alpha;
@end
@interface CIVector : NSObject <NSCopying>
+ (instancetype)vectorWithX:(CGFloat)x Y:(CGFloat)y;
+ (instancetype)vectorWithX:(CGFloat)x Y:(CGFloat)y Z:(CGFloat)z W:(CGFloat)w;
+ (instancetype)vectorWithCGPoint:(CGPoint)p;
+ (instancetype)vectorWithCGRect:(CGRect)r;
+ (instancetype)vectorWithValues:(const CGFloat *)values count:(size_t)count;
- (instancetype)initWithValues:(const CGFloat *)values count:(size_t)count;
@property(readonly) size_t count;
- (CGFloat)valueAtIndex:(size_t)index;
@property(readonly) CGFloat X, Y, Z, W;
@property(readonly) CGPoint CGPointValue;
@property(readonly) CGRect CGRectValue;
@end
@interface CIImage : NSObject <NSCopying>
+ (CIImage *)imageWithCGImage:(CGImageRef)image;
+ (CIImage *)imageWithCVPixelBuffer:(CVPixelBufferRef)buffer;
+ (nullable CIImage *)imageWithData:(NSData *)data;
+ (nullable CIImage *)imageWithContentsOfURL:(NSURL *)url;
+ (CIImage *)imageWithColor:(CIColor *)color;
+ (CIImage *)emptyImage;
- (instancetype)initWithCGImage:(CGImageRef)image;
- (instancetype)initWithCGImage:(CGImageRef)image options:(nullable NSDictionary<CIImageOption, id> *)options;
- (instancetype)initWithCVPixelBuffer:(CVPixelBufferRef)buffer;
- (instancetype)initWithCVPixelBuffer:(CVPixelBufferRef)buffer options:(nullable NSDictionary<CIImageOption, id> *)options;
- (instancetype)initWithCVImageBuffer:(CVImageBufferRef)buffer;
- (instancetype)initWithCVImageBuffer:(CVImageBufferRef)buffer options:(nullable NSDictionary<CIImageOption, id> *)options;
- (nullable instancetype)initWithData:(NSData *)data;
/// Always nil: textures can't be read back.
- (nullable instancetype)initWithMTLTexture:(id<MTLTexture>)texture options:(nullable NSDictionary<CIImageOption, id> *)options NS_SWIFT_NAME(init(mtlTexture:options:));
- (nullable instancetype)initWithImage:(UIImage *)image;
- (instancetype)initWithColor:(CIColor *)color;
@property(readonly) CGRect extent;
@property(readonly) NSDictionary<NSString *, id> *properties;
@property(readonly, nullable) CGImageRef CGImage;
@property(readonly, nullable) CVPixelBufferRef pixelBuffer;
@property(readonly, nullable) CGColorSpaceRef colorSpace;
- (CIImage *)imageByApplyingTransform:(CGAffineTransform)transform NS_SWIFT_NAME(transformed(by:));
/// Sampling is always linear.
- (CIImage *)imageBySamplingLinear NS_SWIFT_NAME(samplingLinear());
- (CIImage *)imageByApplyingTransform:(CGAffineTransform)transform highQualityDownsample:(BOOL)highQualityDownsample NS_SWIFT_NAME(transformed(by:highQualityDownsample:));
- (CIImage *)imageByApplyingOrientation:(int)orientation NS_SWIFT_NAME(oriented(forExifOrientation:));
- (CIImage *)imageByApplyingCGOrientation:(CGImagePropertyOrientation)orientation NS_SWIFT_NAME(oriented(_:));
/// Not blurred, like the filters.
- (CIImage *)imageByApplyingGaussianBlurWithSigma:(double)sigma NS_SWIFT_NAME(applyingGaussianBlur(sigma:));
- (CIImage *)imageByCroppingToRect:(CGRect)rect NS_SWIFT_NAME(cropped(to:));
- (CIImage *)imageByCompositingOverImage:(CIImage *)dest NS_SWIFT_NAME(composited(over:));
- (CIImage *)imageByClampingToExtent NS_SWIFT_NAME(clampedToExtent());
- (CIImage *)imageByApplyingFilter:(NSString *)name withInputParameters:(nullable NSDictionary<NSString *, id> *)params NS_SWIFT_NAME(applyingFilter(_:parameters:));
- (CIImage *)imageByApplyingFilter:(NSString *)name NS_SWIFT_NAME(applyingFilter(_:));
@end
/// A place to draw to. Only pixel buffers work.
@interface CIRenderDestination : NSObject
- (instancetype)initWithMTLTexture:(id<MTLTexture>)texture commandBuffer:(nullable id<MTLCommandBuffer>)commandBuffer NS_SWIFT_NAME(init(mtlTexture:commandBuffer:));
- (instancetype)initWithPixelBuffer:(CVPixelBufferRef)pixelBuffer;
@property(nullable, nonatomic) CGColorSpaceRef colorSpace;
@property(nonatomic, getter=isFlipped) BOOL flipped;
@end
@interface CIRenderTask : NSObject
@end
@interface CIContext : NSObject
- (nullable CIRenderTask *)startTaskToRender:(CIImage *)image toDestination:(CIRenderDestination *)destination error:(NSError *_Nullable *_Nullable)error NS_SWIFT_NAME(startTask(toRender:to:));
+ (instancetype)context;
+ (instancetype)contextWithOptions:(nullable NSDictionary<CIContextOption, id> *)options;
- (instancetype)initWithOptions:(nullable NSDictionary<CIContextOption, id> *)options;
+ (CIContext *)contextWithMTLDevice:(id<MTLDevice>)device;
+ (CIContext *)contextWithMTLDevice:(id<MTLDevice>)device options:(nullable NSDictionary<CIContextOption, id> *)options;
+ (CIContext *)contextWithCGContext:(CGContextRef)context options:(nullable NSDictionary<CIContextOption, id> *)options;
/// 8 bits per channel, premultiplied.
- (void)render:(CIImage *)image toBitmap:(void *)data rowBytes:(ptrdiff_t)rowBytes bounds:(CGRect)bounds format:(CIFormat)format colorSpace:(nullable CGColorSpaceRef)space;
+ (instancetype)contextWithEAGLContext:(EAGLContext *)context;
+ (instancetype)contextWithEAGLContext:(EAGLContext *)context options:(nullable NSDictionary<CIContextOption, id> *)options;
- (nullable CGImageRef)createCGImage:(CIImage *)image fromRect:(CGRect)rect CF_RETURNS_RETAINED;
- (BOOL)writeJPEGRepresentationOfImage:(CIImage *)image toURL:(NSURL *)url colorSpace:(CGColorSpaceRef)space options:(NSDictionary *)options error:(NSError *_Nullable *_Nullable)error;
- (nullable NSData *)JPEGRepresentationOfImage:(CIImage *)image colorSpace:(CGColorSpaceRef)space options:(NSDictionary *)options;
- (void)render:(CIImage *)image toCVPixelBuffer:(CVPixelBufferRef)buffer;
- (void)render:(CIImage *)image toCVPixelBuffer:(CVPixelBufferRef)buffer bounds:(CGRect)bounds colorSpace:(nullable CGColorSpaceRef)space;
/// Draws only into a context made from a Core Graphics context.
- (void)drawImage:(CIImage *)image inRect:(CGRect)inRect fromRect:(CGRect)fromRect;
- (void)clearCaches;
@end
@interface CIFilter : NSObject
+ (nullable CIFilter *)filterWithName:(NSString *)name;
@property(readonly) NSString *name;
@property(readonly, nullable) CIImage *outputImage;
- (void)setDefaults;
@end
@interface CIFeature : NSObject
@property(readonly) NSString *type;
@property(readonly) CGRect bounds;
@end
@interface CIFaceFeature : CIFeature
@property(readonly) BOOL hasLeftEyePosition, hasRightEyePosition, hasMouthPosition, hasFaceAngle, hasSmile, leftEyeClosed, rightEyeClosed;
@property(readonly) CGPoint leftEyePosition, rightEyePosition, mouthPosition;
@property(readonly) float faceAngle;
@end
@interface CIRectangleFeature : CIFeature
@property(readonly) CGPoint topLeft, topRight, bottomLeft, bottomRight;
@end
@interface CIQRCodeFeature : CIFeature
@property(readonly, nullable) NSString *messageString;
@end
FOUNDATION_EXPORT NSString *const CIDetectorTypeFace, *const CIDetectorTypeRectangle, *const CIDetectorTypeQRCode, *const CIDetectorAccuracy, *const CIDetectorAccuracyLow, *const CIDetectorAccuracyHigh, *const CIDetectorMinFeatureSize, *const CIDetectorTracking, *const CIDetectorImageOrientation;
@interface CIDetector : NSObject
+ (nullable CIDetector *)detectorOfType:(NSString *)type context:(nullable CIContext *)context options:(nullable NSDictionary<NSString *, id> *)options;
- (NSArray<CIFeature *> *)featuresInImage:(CIImage *)image;
- (NSArray<CIFeature *> *)featuresInImage:(CIImage *)image options:(nullable NSDictionary<NSString *, id> *)options;
@end
NS_ASSUME_NONNULL_END
