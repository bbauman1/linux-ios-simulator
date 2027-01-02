// Clean-room subset of QuartzCore, written from public documentation.
#pragma once
#import <CoreGraphics/CoreGraphics.h>
#ifdef __OBJC__  // code in C and C++ uses the transforms and the clock
#import <QuartzCore/CAAnimation.h>

NS_ASSUME_NONNULL_BEGIN
#endif

#if defined(__OBJC__) && __has_attribute(objc_boxable)
#define CA_BOXABLE __attribute__((objc_boxable))  // for @(transform)
#else
#define CA_BOXABLE
#endif
typedef struct CA_BOXABLE CATransform3D {
  CGFloat m11, m12, m13, m14, m21, m22, m23, m24, m31, m32, m33, m34, m41, m42, m43, m44;
} CATransform3D;
CG_EXTERN const CATransform3D CATransform3DIdentity;
CG_EXTERN CATransform3D CATransform3DMakeTranslation(CGFloat tx, CGFloat ty, CGFloat tz);
CG_EXTERN CATransform3D CATransform3DMakeScale(CGFloat sx, CGFloat sy, CGFloat sz);
CG_EXTERN CATransform3D CATransform3DMakeRotation(CGFloat angle, CGFloat x, CGFloat y, CGFloat z);
CG_EXTERN CATransform3D CATransform3DTranslate(CATransform3D t, CGFloat tx, CGFloat ty, CGFloat tz);
CG_EXTERN CATransform3D CATransform3DScale(CATransform3D t, CGFloat sx, CGFloat sy, CGFloat sz);
CG_EXTERN CATransform3D CATransform3DRotate(CATransform3D t, CGFloat angle, CGFloat x, CGFloat y, CGFloat z);
/// The result applies a first, then b.
CG_EXTERN CATransform3D CATransform3DConcat(CATransform3D a, CATransform3D b);
CG_EXTERN CATransform3D CATransform3DMakeAffineTransform(CGAffineTransform m);
CG_EXTERN bool CATransform3DIsAffine(CATransform3D t);
CG_EXTERN bool CATransform3DIsIdentity(CATransform3D t);
CG_EXTERN bool CATransform3DEqualToTransform(CATransform3D a, CATransform3D b);
/// The transform itself if it can't be undone.
CG_EXTERN CATransform3D CATransform3DInvert(CATransform3D t);
CG_EXTERN CGAffineTransform CATransform3DGetAffineTransform(CATransform3D t);
CG_EXTERN CFTimeInterval CACurrentMediaTime(void);

#ifdef __OBJC__
@interface NSValue (CATransform3DAdditions)
+ (NSValue *)valueWithCATransform3D:(CATransform3D)t;
@property(readonly) CATransform3D CATransform3DValue;
@end

typedef NSString *CALayerCornerCurve NS_STRING_ENUM;
CG_EXTERN CALayerCornerCurve const kCACornerCurveCircular;
CG_EXTERN CALayerCornerCurve const kCACornerCurveContinuous;
typedef NSString *CALayerContentsGravity NS_TYPED_ENUM;
CG_EXTERN CALayerContentsGravity const kCAGravityResize, kCAGravityResizeAspect, kCAGravityResizeAspectFill, kCAGravityCenter,
    kCAGravityTop, kCAGravityBottom, kCAGravityLeft, kCAGravityRight, kCAGravityTopLeft, kCAGravityTopRight,
    kCAGravityBottomLeft, kCAGravityBottomRight;
typedef NS_OPTIONS(NSUInteger, CACornerMask) {
  kCALayerMinXMinYCorner = 1, kCALayerMaxXMinYCorner = 2,
  kCALayerMinXMaxYCorner = 4, kCALayerMaxXMaxYCorner = 8,
};

@class CALayer;
@protocol CALayerDelegate <NSObject>
@optional
- (void)displayLayer:(CALayer *)layer;
- (void)drawLayer:(CALayer *)layer inContext:(CGContextRef)ctx;
- (void)layoutSublayersOfLayer:(CALayer *)layer;
- (nullable id<CAAction>)actionForLayer:(CALayer *)layer forKey:(NSString *)event;
@end

typedef NS_OPTIONS(unsigned int, CAEdgeAntialiasingMask) { kCALayerLeftEdge = 1U << 0, kCALayerRightEdge = 1U << 1, kCALayerBottomEdge = 1U << 2, kCALayerTopEdge = 1U << 3 };
typedef NSString *CALayerContentsFilter NS_TYPED_ENUM;
CG_EXTERN CALayerContentsFilter const kCAFilterNearest NS_SWIFT_NAME(CALayerContentsFilter.nearest);
CG_EXTERN CALayerContentsFilter const kCAFilterLinear NS_SWIFT_NAME(CALayerContentsFilter.linear);
CG_EXTERN CALayerContentsFilter const kCAFilterTrilinear NS_SWIFT_NAME(CALayerContentsFilter.trilinear);
typedef NSString *CALayerContentsFormat NS_TYPED_ENUM;
CG_EXTERN CALayerContentsFormat const kCAContentsFormatRGBA8Uint NS_SWIFT_NAME(CALayerContentsFormat.RGBA8Uint);
CG_EXTERN CALayerContentsFormat const kCAContentsFormatRGBA16Float NS_SWIFT_NAME(CALayerContentsFormat.RGBA16Float);
CG_EXTERN CALayerContentsFormat const kCAContentsFormatGray8Uint NS_SWIFT_NAME(CALayerContentsFormat.gray8Uint);
typedef NSString *CADynamicRange NS_TYPED_ENUM NS_SWIFT_NAME(CALayer.DynamicRange);
CG_EXTERN CADynamicRange const CADynamicRangeAutomatic NS_SWIFT_NAME(CADynamicRange.automatic);
CG_EXTERN CADynamicRange const CADynamicRangeStandard NS_SWIFT_NAME(CADynamicRange.standard);
CG_EXTERN CADynamicRange const CADynamicRangeConstrainedHigh NS_SWIFT_NAME(CADynamicRange.constrainedHigh);
CG_EXTERN CADynamicRange const CADynamicRangeHigh NS_SWIFT_NAME(CADynamicRange.high);
typedef NSString *CAToneMapMode NS_TYPED_ENUM NS_SWIFT_NAME(CALayer.ToneMapMode);
CG_EXTERN CAToneMapMode const CAToneMapModeAutomatic NS_SWIFT_NAME(CAToneMapMode.automatic);
CG_EXTERN CAToneMapMode const CAToneMapModeNever NS_SWIFT_NAME(CAToneMapMode.never);
CG_EXTERN CAToneMapMode const CAToneMapModeIfSupported NS_SWIFT_NAME(CAToneMapMode.ifSupported);
@interface CALayer : NSObject <NSSecureCoding, CAMediaTiming>
+ (instancetype)layer;
- (instancetype)init;
/// Makes the copies that presentationLayer returns. Override to copy your own properties.
- (instancetype)initWithLayer:(id)layer;
@property(nonatomic) CGRect bounds;
@property(nonatomic) CGPoint position;
@property(nonatomic) CGPoint anchorPoint;
@property(nonatomic) CGFloat zPosition;
@property(nonatomic) CGRect frame;
@property(nonatomic) CATransform3D transform;
- (CGAffineTransform)affineTransform;
- (void)setAffineTransform:(CGAffineTransform)m;
@property(nonatomic) float opacity;
@property(nonatomic, getter=isHidden) BOOL hidden;
@property(nonatomic) BOOL masksToBounds;
/// The size of its bounds; a text layer gives the size of its text.
- (CGSize)preferredFrameSize;
/// A promise about the contents. Only layers that show OpenGL use it.
@property(nonatomic, getter=isOpaque) BOOL opaque;
@property(nonatomic, nullable) CGColorRef backgroundColor;
@property(nonatomic) CGFloat cornerRadius;
@property(nonatomic) CACornerMask maskedCorners;
@property(nonatomic, copy) CALayerCornerCurve cornerCurve;
@property(nonatomic) CGFloat borderWidth;
@property(nonatomic, nullable) CGColorRef borderColor;
@property(nonatomic, nullable) CGColorRef shadowColor;
@property(nonatomic) float shadowOpacity;
@property(nonatomic) CGSize shadowOffset;
@property(nonatomic) CGFloat shadowRadius;
@property(nonatomic) CATransform3D sublayerTransform;
/// Smooths the edges of rotated square layers.
@property(nonatomic) BOOL allowsEdgeAntialiasing;
/// Kept: only when a layer is drawn could change, not how it looks.
@property(nonatomic) BOOL drawsAsynchronously;
/// Kept, but nothing is cached as a picture: layers are always drawn sharp.
@property(nonatomic) BOOL shouldRasterize;
@property(nonatomic) CGFloat rasterizationScale;
/// Kept, but not followed: all four edges are smoothed or none is.
@property(nonatomic) CAEdgeAntialiasingMask edgeAntialiasingMask;
/// Draws again when the size changes, instead of stretching the picture.
@property(nonatomic) BOOL needsDisplayOnBoundsChange;
/// Always in effect, as it is by default.
@property(nonatomic) BOOL allowsGroupOpacity;
@property(nonatomic, nullable) CGPathRef shadowPath;
/// A CGImageRef.
@property(nonatomic, strong, nullable) id contents;
@property(nonatomic, copy) CALayerContentsGravity contentsGravity;
@property(nonatomic) CGFloat contentsScale;
/// The part of the contents to show, and the part that stretches, in unit coordinates.
@property(nonatomic) CGRect contentsRect, contentsCenter;
/// Nearest shows hard pixels, anything else is smooth. The two can't differ: the last one set counts.
@property(nonatomic, copy) CALayerContentsFilter magnificationFilter, minificationFilter;
/// Kept, without effect.
@property(nonatomic) float minificationFilterBias;
/// Kept, but not followed: contents have 8 bits a channel.
@property(nonatomic, copy) CALayerContentsFormat contentsFormat;
/// Kept, but not followed: the screen here shows nothing brighter than white.
@property(nonatomic, copy) CADynamicRange preferredDynamicRange;
@property(nonatomic, copy) CAToneMapMode toneMapMode;
/// Kept: pictures here have no brightness above white.
@property BOOL wantsExtendedDynamicRangeContent;
@property(nonatomic) CGFloat contentsHeadroom;
/// Whether a layer that is turned away still shows.
@property(nonatomic, getter=isDoubleSided) BOOL doubleSided;
@property(nonatomic, strong, nullable) CALayer *mask;
@property(nonatomic, copy, nullable) NSString *name;
@property(nonatomic, weak, nullable) id<CALayerDelegate> delegate;

@property(nonatomic, readonly, weak, nullable) CALayer *superlayer;
@property(nonatomic, copy, nullable) NSArray<__kindof CALayer *> *sublayers;
- (void)addSublayer:(CALayer *)layer;
- (void)insertSublayer:(CALayer *)layer atIndex:(unsigned)idx;
- (void)insertSublayer:(CALayer *)layer below:(nullable CALayer *)sibling;
- (void)insertSublayer:(CALayer *)layer above:(nullable CALayer *)sibling;
- (void)replaceSublayer:(CALayer *)oldLayer with:(CALayer *)newLayer;
- (void)removeFromSuperlayer;

- (CGPoint)convertPoint:(CGPoint)p fromLayer:(nullable CALayer *)l;
- (CGPoint)convertPoint:(CGPoint)p toLayer:(nullable CALayer *)l;
- (CGRect)convertRect:(CGRect)r fromLayer:(nullable CALayer *)l;
- (CGRect)convertRect:(CGRect)r toLayer:(nullable CALayer *)l;
- (BOOL)containsPoint:(CGPoint)p;
/// The deepest visible layer at a point, which is in the superlayer's coordinates. What presentationLayer gives finds layers where they are now.
- (nullable __kindof CALayer *)hitTest:(CGPoint)p;
/// A copy holding the values on screen now, with animations applied.
- (nullable instancetype)presentationLayer;
- (instancetype)modelLayer;
- (CFTimeInterval)convertTime:(CFTimeInterval)t fromLayer:(nullable CALayer *)l;
- (CFTimeInterval)convertTime:(CFTimeInterval)t toLayer:(nullable CALayer *)l;

- (void)setNeedsLayout;
- (BOOL)needsLayout;
- (void)layoutIfNeeded;
- (void)layoutSublayers;
- (void)setNeedsDisplay;
- (BOOL)needsDisplay;
- (void)displayIfNeeded;
- (void)display;
- (void)drawInContext:(CGContextRef)ctx;
- (void)renderInContext:(CGContextRef)ctx;

@property(nullable, nonatomic, copy) NSDictionary<NSString *, id<CAAction>> *actions;
@end

CG_EXTERN NSString *const kCAOnOrderIn, *const kCAOnOrderOut, *const kCATransition;
@interface CALayer (CALayerDefaults)
/// Kept: turning around a point in front of the layer isn't drawn.
@property(nonatomic) CGFloat anchorPointZ;
/// Kept, but not drawn: y always points down.
@property(getter=isGeometryFlipped) BOOL geometryFlipped;
/// Whether an odd number of layers from here up have their geometry flipped.
- (BOOL)contentsAreFlipped;
/// What a property holds in a new layer. nil for plain zeros.
+ (nullable id)defaultValueForKey:(NSString *)key;
/// For subclasses: whether a change of this property needs a new picture. NO here, and only asked by apps so far.
+ (BOOL)needsDisplayForKey:(NSString *)key;
/// Of the filters made with CAFilter, gaussianBlur, colorMatrix, colorSaturate, colorInvert and luminanceToAlpha are drawn. The rest are kept.
@property(nullable, nonatomic, copy) NSArray *filters;
/// Kept, but not drawn.
@property(nullable, nonatomic, copy) NSArray *backgroundFilters;
@property(nullable, nonatomic, strong) id compositingFilter;
@end
@interface CALayer (CALayerAnimations)
- (void)addAnimation:(CAAnimation *)anim forKey:(nullable NSString *)key;
- (nullable __kindof CAAnimation *)animationForKey:(NSString *)key;
- (nullable NSArray<NSString *> *)animationKeys;
- (void)removeAnimationForKey:(NSString *)key;
- (void)removeAllAnimations;
/// What happens when a property of a layer without a view changes: a quarter-second animation unless one of these says otherwise.
+ (nullable id<CAAction>)defaultActionForKey:(NSString *)event;
- (nullable id<CAAction>)actionForKey:(NSString *)event;
@end

typedef NSString *CAGradientLayerType NS_TYPED_ENUM;
CG_EXTERN CAGradientLayerType const kCAGradientLayerAxial, kCAGradientLayerRadial, kCAGradientLayerConic;
/// Holds layers in three dimensions without flattening them, and shows nothing itself.
@interface CATransformLayer : CALayer
@end
typedef NSString *CATextLayerTruncationMode NS_TYPED_ENUM;
typedef NSString *CATextLayerAlignmentMode NS_TYPED_ENUM;
CG_EXTERN CATextLayerTruncationMode const kCATruncationNone NS_SWIFT_NAME(CATextLayerTruncationMode.none);
CG_EXTERN CATextLayerTruncationMode const kCATruncationStart NS_SWIFT_NAME(CATextLayerTruncationMode.start);
CG_EXTERN CATextLayerTruncationMode const kCATruncationEnd NS_SWIFT_NAME(CATextLayerTruncationMode.end);
CG_EXTERN CATextLayerTruncationMode const kCATruncationMiddle NS_SWIFT_NAME(CATextLayerTruncationMode.middle);
CG_EXTERN CATextLayerAlignmentMode const kCAAlignmentNatural NS_SWIFT_NAME(CATextLayerAlignmentMode.natural);
CG_EXTERN CATextLayerAlignmentMode const kCAAlignmentLeft NS_SWIFT_NAME(CATextLayerAlignmentMode.left);
CG_EXTERN CATextLayerAlignmentMode const kCAAlignmentRight NS_SWIFT_NAME(CATextLayerAlignmentMode.right);
CG_EXTERN CATextLayerAlignmentMode const kCAAlignmentCenter NS_SWIFT_NAME(CATextLayerAlignmentMode.center);
CG_EXTERN CATextLayerAlignmentMode const kCAAlignmentJustified NS_SWIFT_NAME(CATextLayerAlignmentMode.justified);
/// Shows a text. `string` is an NSString, or an NSAttributedString, which ignores the other properties of the text's look.
@interface CATextLayer : CALayer
@property(nullable, nonatomic, copy) id string;
/// A UIFont, a CGFont or the name of a font. Its size comes from `fontSize`.
#ifdef __swift__
@property(nullable, nonatomic, strong) id font;
#else
@property(nullable, nonatomic) const void *font;  // a CFTypeRef, which the layer keeps
#endif
@property(nonatomic) CGFloat fontSize;
@property(nullable, nonatomic) CGColorRef foregroundColor;
@property(nonatomic, getter=isWrapped) BOOL wrapped;
@property(nonatomic, copy) CATextLayerTruncationMode truncationMode;
@property(nonatomic, copy) CATextLayerAlignmentMode alignmentMode;
@property(nonatomic) BOOL allowsFontSubpixelQuantization;
@end
typedef NSString *CAScrollLayerScrollMode NS_TYPED_ENUM;
CG_EXTERN CAScrollLayerScrollMode const kCAScrollNone NS_SWIFT_NAME(CAScrollLayerScrollMode.none);
CG_EXTERN CAScrollLayerScrollMode const kCAScrollVertically NS_SWIFT_NAME(CAScrollLayerScrollMode.vertically);
CG_EXTERN CAScrollLayerScrollMode const kCAScrollHorizontally NS_SWIFT_NAME(CAScrollLayerScrollMode.horizontally);
CG_EXTERN CAScrollLayerScrollMode const kCAScrollBoth NS_SWIFT_NAME(CAScrollLayerScrollMode.both);
@interface CAScrollLayer : CALayer
@property(nonatomic, copy) CAScrollLayerScrollMode scrollMode;
- (void)scrollToPoint:(CGPoint)point;
- (void)scrollToRect:(CGRect)rect;
@end
@interface CALayer (CALayerScrolling)
- (void)scrollPoint:(CGPoint)point;
- (void)scrollRectToVisible:(CGRect)rect;
@property(nonatomic, readonly) CGRect visibleRect;
@end
/// Draws itself in tiles, as they come into view and again for each step of zoom. The tiles are drawn on the main thread.
@interface CATiledLayer : CALayer
+ (CFTimeInterval)fadeDuration;
@property(nonatomic) size_t levelsOfDetail, levelsOfDetailBias;
/// In pixels.
@property(nonatomic) CGSize tileSize;
@end
@interface CAGradientLayer : CALayer
/// CGColorRefs.
@property(nonatomic, copy, nullable) NSArray *colors;
@property(nonatomic, copy, nullable) NSArray<NSNumber *> *locations;
@property(nonatomic) CGPoint startPoint, endPoint;
@property(nonatomic, copy) CAGradientLayerType type;
@end

/// Shows its sublayers several times, each copy changed a little from the one before.
@interface CAReplicatorLayer : CALayer
@property(nonatomic) NSInteger instanceCount;
@property(nonatomic) BOOL preservesDepth;
@property(nonatomic) CFTimeInterval instanceDelay;
/// About the middle of the layer.
@property(nonatomic) CATransform3D instanceTransform;
@property(nonatomic, nullable) CGColorRef instanceColor;
@property(nonatomic) float instanceRedOffset, instanceGreenOffset, instanceBlueOffset, instanceAlphaOffset;
@end

typedef NSString *CAShapeLayerFillRule NS_TYPED_ENUM;
typedef NSString *CAShapeLayerLineCap NS_TYPED_ENUM;
typedef NSString *CAShapeLayerLineJoin NS_TYPED_ENUM;
CG_EXTERN CAShapeLayerFillRule const kCAFillRuleNonZero, kCAFillRuleEvenOdd;
CG_EXTERN CAShapeLayerLineCap const kCALineCapButt, kCALineCapRound, kCALineCapSquare;
CG_EXTERN CAShapeLayerLineJoin const kCALineJoinMiter, kCALineJoinRound, kCALineJoinBevel;
@interface CAShapeLayer : CALayer
@property(nonatomic, nullable) CGPathRef path;
@property(nonatomic, nullable) CGColorRef fillColor, strokeColor;
@property(nonatomic, copy) CAShapeLayerFillRule fillRule;
@property(nonatomic) CGFloat strokeStart, strokeEnd, lineWidth, miterLimit, lineDashPhase;
@property(nonatomic, copy) CAShapeLayerLineCap lineCap;
@property(nonatomic, copy) CAShapeLayerLineJoin lineJoin;
@property(nonatomic, copy, nullable) NSArray<NSNumber *> *lineDashPattern;
@end

NS_ASSUME_NONNULL_END
#if __has_include(<OpenGLES/EAGLDrawable.h>)
#import <OpenGLES/EAGLDrawable.h>
#endif
#import <QuartzCore/CAEmitterLayer.h>
#endif
