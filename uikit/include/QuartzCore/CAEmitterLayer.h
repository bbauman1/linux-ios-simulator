// Particles, such as confetti and snow. Included by QuartzCore.h.
#pragma once
NS_ASSUME_NONNULL_BEGIN
typedef NSString *CAEmitterLayerEmitterShape NS_TYPED_ENUM;
typedef NSString *CAEmitterLayerEmitterMode NS_TYPED_ENUM;
typedef NSString *CAEmitterLayerRenderMode NS_TYPED_ENUM;
extern CAEmitterLayerEmitterShape const kCAEmitterLayerPoint, kCAEmitterLayerLine, kCAEmitterLayerRectangle, kCAEmitterLayerCuboid, kCAEmitterLayerCircle, kCAEmitterLayerSphere;
extern CAEmitterLayerEmitterMode const kCAEmitterLayerPoints, kCAEmitterLayerOutline, kCAEmitterLayerSurface, kCAEmitterLayerVolume;
extern CAEmitterLayerRenderMode const kCAEmitterLayerUnordered, kCAEmitterLayerOldestFirst, kCAEmitterLayerOldestLast, kCAEmitterLayerBackToFront, kCAEmitterLayerAdditive;
/// One kind of particle. Cells inside a cell are kept but not emitted yet.
@interface CAEmitterCell : NSObject <CAMediaTiming, NSCopying>
+ (instancetype)emitterCell;
@property(nullable, nonatomic, copy) NSString *name;
@property(nonatomic, getter=isEnabled) BOOL enabled;
@property(nonatomic) float birthRate, lifetime, lifetimeRange;
@property(nonatomic) CGFloat emissionLatitude, emissionLongitude, emissionRange;
@property(nonatomic) CGFloat velocity, velocityRange, xAcceleration, yAcceleration, zAcceleration;
@property(nonatomic) CGFloat scale, scaleRange, scaleSpeed, spin, spinRange;
@property(nullable, nonatomic) CGColorRef color;
@property(nonatomic) float redRange, greenRange, blueRange, alphaRange, redSpeed, greenSpeed, blueSpeed, alphaSpeed;
@property(nullable, nonatomic, strong) id contents;
@property(nonatomic) CGRect contentsRect;
@property(nonatomic) CGFloat contentsScale;
@property(nullable, nonatomic, copy) NSArray<CAEmitterCell *> *emitterCells;
@end
@interface CAEmitterLayer : CALayer
@property(nullable, nonatomic, copy) NSArray<CAEmitterCell *> *emitterCells;
/// Each multiplies the cells' own value.
@property(nonatomic) float birthRate, lifetime, velocity, scale, spin;
@property(nonatomic) CGPoint emitterPosition;
@property(nonatomic) CGFloat emitterZPosition, emitterDepth;
@property(nonatomic) CGSize emitterSize;
@property(nonatomic, copy) CAEmitterLayerEmitterShape emitterShape;
@property(nonatomic, copy) CAEmitterLayerEmitterMode emitterMode;
@property(nonatomic, copy) CAEmitterLayerRenderMode renderMode;
/// Kept, but not followed: particles have no depth.
@property(nonatomic) BOOL preservesDepth;
@property(nonatomic) unsigned int seed;
@end
NS_ASSUME_NONNULL_END
