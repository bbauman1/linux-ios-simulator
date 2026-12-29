#pragma once
#import <OpenGLES/EAGL.h>
#import <QuartzCore/QuartzCore.h>
NS_ASSUME_NONNULL_BEGIN
extern NSString *const kEAGLDrawablePropertyRetainedBacking, *const kEAGLDrawablePropertyColorFormat;
extern NSString *const kEAGLColorFormatRGBA8, *const kEAGLColorFormatRGB565, *const kEAGLColorFormatSRGBA8;
@protocol EAGLDrawable <NSObject>
@property(nullable, copy) NSDictionary<NSString *, id> *drawableProperties;
@end

/// Shows what presentRenderbuffer: is given.
@interface CAEAGLLayer : CALayer <EAGLDrawable>
@property BOOL presentsWithTransaction;
@end

@interface EAGLContext (EAGLContextDrawableAdditions)
/// Gives the bound renderbuffer the layer's size in pixels.
- (BOOL)renderbufferStorage:(NSUInteger)target fromDrawable:(nullable id<EAGLDrawable>)drawable;
/// Copies the bound renderbuffer to its layer. The framebuffer it is attached to must be bound, as is usual.
- (BOOL)presentRenderbuffer:(NSUInteger)target;
@end
NS_ASSUME_NONNULL_END
