// GLKView alone: no GLKMath, effects or texture loader yet. Clean room, from public documentation.
#pragma once
#import <UIKit/UIKit.h>
#import <OpenGLES/EAGL.h>
#import <OpenGLES/EAGLDrawable.h>
#import <OpenGLES/ES2/gl.h>
#import <OpenGLES/ES2/glext.h>
NS_ASSUME_NONNULL_BEGIN
typedef NS_ENUM(GLint, GLKViewDrawableColorFormat) { GLKViewDrawableColorFormatRGBA8888, GLKViewDrawableColorFormatRGB565, GLKViewDrawableColorFormatSRGBA8888 };
typedef NS_ENUM(GLint, GLKViewDrawableDepthFormat) { GLKViewDrawableDepthFormatNone, GLKViewDrawableDepthFormat16, GLKViewDrawableDepthFormat24 };
typedef NS_ENUM(GLint, GLKViewDrawableStencilFormat) { GLKViewDrawableStencilFormatNone, GLKViewDrawableStencilFormat8 };
typedef NS_ENUM(GLint, GLKViewDrawableMultisample) { GLKViewDrawableMultisampleNone, GLKViewDrawableMultisample4X };

@class GLKView;
@protocol GLKViewDelegate <NSObject>
- (void)glkView:(GLKView *)view drawInRect:(CGRect)rect;
@end

@interface GLKView : UIView
- (instancetype)initWithFrame:(CGRect)frame context:(EAGLContext *)context;
@property(nullable, nonatomic, weak) IBOutlet id<GLKViewDelegate> delegate;
@property(nonatomic, strong) EAGLContext *context;
@property(nonatomic, readonly) NSInteger drawableWidth, drawableHeight;
@property(nonatomic) GLKViewDrawableColorFormat drawableColorFormat;  // always drawn as RGBA8888
@property(nonatomic) GLKViewDrawableDepthFormat drawableDepthFormat;
@property(nonatomic) GLKViewDrawableStencilFormat drawableStencilFormat;
@property(nonatomic) GLKViewDrawableMultisample drawableMultisample;
@property(nonatomic) BOOL enableSetNeedsDisplay;
/// The view's framebuffer, with the viewport set to all of it.
- (void)bindDrawable;
- (void)deleteDrawable;
@property(readonly, strong) UIImage *snapshot;
- (void)display;
@end
NS_ASSUME_NONNULL_END
