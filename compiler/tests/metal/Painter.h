// An Objective-C library that takes and hands over Metal's objects, as Swift sees it
#import <MetalKit/MetalKit.h>
#import <MetalPerformanceShaders/MetalPerformanceShaders.h>
#import <CoreVideo/CVMetalTexture.h>
NS_ASSUME_NONNULL_BEGIN
@interface Painter : NSObject <MTKViewDelegate>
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
@end
// Subclasses of classes that are Swift's here
@interface PaintView : MTKView
@property(nonatomic, readonly) int painted;
@end
@interface PaintLayer : CAMetalLayer
@property(nonatomic, readonly) int asked;
@end
NS_ASSUME_NONNULL_END
