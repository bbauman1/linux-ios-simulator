// Clean-room MetalKit on the stand-in Metal. See Metal/Metal.h.
#pragma once
#import <Metal/Metal.h>
#import <UIKit/UIKit.h>
NS_ASSUME_NONNULL_BEGIN
@class MTKView;
@protocol MTKViewDelegate <NSObject>
- (void)mtkView:(MTKView *)view drawableSizeWillChange:(CGSize)size;
- (void)drawInMTKView:(MTKView *)view NS_SWIFT_NAME(draw(in:));
@end
/// Calls its delegate, or drawRect:, once a frame. Also without a delegate, for subclasses that draw themselves.
@interface MTKView : UIView
- (instancetype)initWithFrame:(CGRect)frame device:(nullable id<MTLDevice>)device NS_DESIGNATED_INITIALIZER;
- (nullable instancetype)initWithCoder:(NSCoder *)coder NS_DESIGNATED_INITIALIZER;
- (instancetype)initWithFrame:(CGRect)frame;
@property(nonatomic, weak, nullable) id<MTKViewDelegate> delegate;
@property(nonatomic, strong, nullable) id<MTLDevice> device;
@property(nonatomic, readonly, nullable) id<CAMetalDrawable> currentDrawable;
@property(nonatomic, readonly, nullable) MTLRenderPassDescriptor *currentRenderPassDescriptor;
@property(nonatomic) BOOL framebufferOnly, presentsWithTransaction, enableSetNeedsDisplay, autoResizeDrawable;
@property(nonatomic) MTLPixelFormat colorPixelFormat, depthStencilPixelFormat;
@property(nonatomic) NSUInteger sampleCount;
@property(nonatomic) MTLClearColor clearColor;
@property(nonatomic) double clearDepth;
@property(nonatomic) NSInteger preferredFramesPerSecond;
@property(nonatomic) CGSize drawableSize;
@property(nonatomic, getter=isPaused) BOOL paused;
- (void)draw;
- (void)releaseDrawables;
@end

typedef NSString *MTKTextureLoaderOption NS_TYPED_ENUM NS_SWIFT_NAME(MTKTextureLoader.Option);
typedef NSString *MTKTextureLoaderOrigin NS_TYPED_ENUM NS_SWIFT_NAME(MTKTextureLoader.Origin);
CG_EXTERN MTKTextureLoaderOption const MTKTextureLoaderOptionAllocateMipmaps, MTKTextureLoaderOptionGenerateMipmaps, MTKTextureLoaderOptionSRGB,
    MTKTextureLoaderOptionTextureUsage, MTKTextureLoaderOptionTextureCPUCacheMode, MTKTextureLoaderOptionTextureStorageMode, MTKTextureLoaderOptionOrigin;
CG_EXTERN MTKTextureLoaderOrigin const MTKTextureLoaderOriginTopLeft, MTKTextureLoaderOriginBottomLeft, MTKTextureLoaderOriginFlippedVertically;
@interface MTKTextureLoader : NSObject
- (instancetype)initWithDevice:(id<MTLDevice>)device NS_SWIFT_NAME(init(device:));
@property(nonatomic, readonly) id<MTLDevice> device;
- (nullable id<MTLTexture>)newTextureWithCGImage:(CGImageRef)image options:(nullable NSDictionary<MTKTextureLoaderOption, id> *)o error:(NSError **)error NS_SWIFT_NAME(newTexture(cgImage:options:));
- (nullable id<MTLTexture>)newTextureWithData:(NSData *)data options:(nullable NSDictionary<MTKTextureLoaderOption, id> *)o error:(NSError **)error NS_SWIFT_NAME(newTexture(data:options:));
- (nullable id<MTLTexture>)newTextureWithContentsOfURL:(NSURL *)url options:(nullable NSDictionary<MTKTextureLoaderOption, id> *)o error:(NSError **)error NS_SWIFT_NAME(newTexture(URL:options:));
@end
NS_ASSUME_NONNULL_END
