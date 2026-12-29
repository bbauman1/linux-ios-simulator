// Clean-room subset of QuartzCore, written from public documentation.
#pragma once
#import <CoreGraphics/CoreGraphics.h>

NS_ASSUME_NONNULL_BEGIN

typedef struct CATransform3D {
  CGFloat m11, m12, m13, m14, m21, m22, m23, m24, m31, m32, m33, m34, m41, m42, m43, m44;
} CATransform3D;
CG_EXTERN const CATransform3D CATransform3DIdentity;
CG_EXTERN CATransform3D CATransform3DMakeTranslation(CGFloat tx, CGFloat ty, CGFloat tz);
CG_EXTERN CATransform3D CATransform3DMakeScale(CGFloat sx, CGFloat sy, CGFloat sz);
CG_EXTERN CATransform3D CATransform3DMakeRotation(CGFloat angle, CGFloat x, CGFloat y, CGFloat z);
/// The result applies a first, then b.
CG_EXTERN CATransform3D CATransform3DConcat(CATransform3D a, CATransform3D b);
CG_EXTERN CATransform3D CATransform3DMakeAffineTransform(CGAffineTransform m);
CG_EXTERN bool CATransform3DIsAffine(CATransform3D t);
CG_EXTERN CGAffineTransform CATransform3DGetAffineTransform(CATransform3D t);

CG_EXTERN CFTimeInterval CACurrentMediaTime(void);

typedef NSString *CALayerCornerCurve NS_STRING_ENUM;
CG_EXTERN CALayerCornerCurve const kCACornerCurveCircular;
CG_EXTERN CALayerCornerCurve const kCACornerCurveContinuous;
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
@end

@interface CALayer : NSObject
+ (instancetype)layer;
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
@property(nonatomic) CGFloat contentsScale;
@property(nonatomic, strong, nullable) CALayer *mask;
@property(nonatomic, copy, nullable) NSString *name;
@property(nonatomic, weak, nullable) id<CALayerDelegate> delegate;

@property(nonatomic, readonly, weak, nullable) CALayer *superlayer;
@property(nonatomic, copy, nullable) NSArray<__kindof CALayer *> *sublayers;
- (void)addSublayer:(CALayer *)layer;
- (void)insertSublayer:(CALayer *)layer atIndex:(unsigned)idx;
- (void)insertSublayer:(CALayer *)layer below:(nullable CALayer *)sibling;
- (void)insertSublayer:(CALayer *)layer above:(nullable CALayer *)sibling;
- (void)removeFromSuperlayer;

- (CGPoint)convertPoint:(CGPoint)p fromLayer:(nullable CALayer *)l;
- (CGPoint)convertPoint:(CGPoint)p toLayer:(nullable CALayer *)l;
- (CGRect)convertRect:(CGRect)r fromLayer:(nullable CALayer *)l;
- (CGRect)convertRect:(CGRect)r toLayer:(nullable CALayer *)l;
- (BOOL)containsPoint:(CGPoint)p;
/// A copy holding the values on screen now, with animations applied.
- (nullable instancetype)presentationLayer;

- (void)setNeedsLayout;
- (BOOL)needsLayout;
- (void)layoutIfNeeded;
- (void)layoutSublayers;
- (void)setNeedsDisplay;
- (BOOL)needsDisplay;
- (void)displayIfNeeded;
- (void)display;
- (void)drawInContext:(CGContextRef)ctx;
- (void)removeAllAnimations;
@end

NS_ASSUME_NONNULL_END
