// An Objective-C library that takes and hands over Metal's objects, as Swift sees it
#import <MetalKit/MetalKit.h>
#import <SceneKit/SceneKit.h>
#import <MetalPerformanceShaders/MetalPerformanceShaders.h>
#import <CoreVideo/CVMetalTexture.h>
#import <CoreImage/CoreImage.h>
NS_ASSUME_NONNULL_BEGIN
@interface Painter : NSObject <MTKViewDelegate, SCNSceneRendererDelegate>
- (instancetype)initWithDevice:(id<MTLDevice>)device;
@property(nonatomic, readonly) id<MTLDevice> device;
@property(nonatomic) MTLPixelFormat format;
@property(nonatomic) MTLClearColor color;
@property(nonatomic, readonly) int drawn;
- (nullable id<MTLTexture>)textureOfSize:(MTLSize)size usage:(MTLTextureUsage)usage error:(NSError **)error;
- (void)clear:(id<MTLTexture>)texture completed:(MTLCommandBufferHandler)done;
- (nullable NSArray<NSNumber *> *)twice:(NSArray<NSNumber *> *)numbers error:(NSError **)error;
- (BOOL)refusesBadSource;
- (BOOL)letsGo;
- (BOOL)drawsOnLayer:(CAMetalLayer *)layer drawable:(nullable id<CAMetalDrawable>)drawable;
- (nullable id<MTLTexture>)load:(CGImageRef)image options:(nullable NSDictionary<MTKTextureLoaderOption, id> *)options;
- (void)blur:(id<MTLTexture>)texture into:(id<MTLTexture>)other sigma:(float)sigma;
- (int)byteThroughTextureCache;
/// The picture in opposite colors, in a pixel buffer from a pool
- (nullable CVPixelBufferRef)invert:(CVPixelBufferRef)pixels CF_RETURNS_RETAINED;
- (size_t)widthOf:(nullable CVPixelBufferRef)pixels;
/// A red box of SceneKit's, drawn in a texture
- (id<MTLTexture>)boxIn:(SCNScene *)scene side:(NSUInteger)side;
@property(nonatomic, readonly) int updates;
@end
// Subclasses of classes that are Swift's here
@interface PaintFilter : CIFilter
@property(nonatomic, strong, nullable) CIImage *inputImage;
@property(nonatomic, strong, nullable) NSNumber *inputAmount;
@end
@interface PaintView : MTKView
@property(nonatomic, readonly) int painted;
@end
@interface PaintLayer : CAMetalLayer
@property(nonatomic, readonly) int asked;
@end
NS_ASSUME_NONNULL_END
