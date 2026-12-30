// Views that fall, bounce, push and hang together.
#pragma once
#import <UIKit/UIView.h>
#import <UIKit/UIBezierPath.h>
#import <UIKit/UICollectionView.h>
NS_ASSUME_NONNULL_BEGIN
@class UIDynamicAnimator, UICollisionBehavior;
typedef NS_ENUM(NSUInteger, UIDynamicItemCollisionBoundsType) { UIDynamicItemCollisionBoundsTypeRectangle, UIDynamicItemCollisionBoundsTypeEllipse, UIDynamicItemCollisionBoundsTypePath };
@protocol UIDynamicItem <NSObject>
@property(nonatomic) CGPoint center;
@property(nonatomic, readonly) CGRect bounds;
@property(nonatomic) CGAffineTransform transform;
@optional
@property(nonatomic, readonly) UIDynamicItemCollisionBoundsType collisionBoundsType;
/// Around the item's centre; only convex shapes.
@property(nonatomic, readonly) UIBezierPath *collisionBoundingPath;
@end
@interface UIView (UIDynamicItem) <UIDynamicItem>
@property(nonatomic, readonly) UIDynamicItemCollisionBoundsType collisionBoundsType;
@property(nonatomic, readonly) UIBezierPath *collisionBoundingPath;
@end
@interface UICollectionViewLayoutAttributes (UIDynamicItem) <UIDynamicItem>
@end
/// Lets several items move as one.
@interface UIDynamicItemGroup : NSObject <UIDynamicItem>
- (instancetype)initWithItems:(NSArray<id<UIDynamicItem>> *)items;
@property(nonatomic, readonly, copy) NSArray<id<UIDynamicItem>> *items;
@end

@interface UIDynamicBehavior : NSObject
- (void)addChildBehavior:(UIDynamicBehavior *)behavior;
- (void)removeChildBehavior:(UIDynamicBehavior *)behavior;
@property(nonatomic, readonly, copy) NSArray<__kindof UIDynamicBehavior *> *childBehaviors;
/// Called at every step while the behavior is at work.
@property(nullable, nonatomic, copy) void (^action)(void);
- (void)willMoveToAnimator:(nullable UIDynamicAnimator *)dynamicAnimator;
@property(nullable, nonatomic, readonly) UIDynamicAnimator *dynamicAnimator;
@end

@protocol UIDynamicAnimatorDelegate <NSObject>
@optional
- (void)dynamicAnimatorWillResume:(UIDynamicAnimator *)animator;
- (void)dynamicAnimatorDidPause:(UIDynamicAnimator *)animator;
@end
@interface UIDynamicAnimator : NSObject
- (instancetype)init;
- (instancetype)initWithReferenceView:(UIView *)view;
- (instancetype)initWithCollectionViewLayout:(UICollectionViewLayout *)layout;
- (void)addBehavior:(UIDynamicBehavior *)behavior;
- (void)removeBehavior:(UIDynamicBehavior *)behavior;
- (void)removeAllBehaviors;
/// Tells the animator that the app moved an item.
- (void)updateItemUsingCurrentState:(id<UIDynamicItem>)item;
- (NSArray<id<UIDynamicItem>> *)itemsInRect:(CGRect)rect;
@property(nullable, nonatomic, readonly) UIView *referenceView;
@property(nonatomic, readonly, copy) NSArray<__kindof UIDynamicBehavior *> *behaviors;
@property(nonatomic, readonly, getter=isRunning) BOOL running;
@property(nonatomic, readonly) NSTimeInterval elapsedTime;
@property(nullable, nonatomic, weak) id<UIDynamicAnimatorDelegate> delegate;
- (nullable UICollectionViewLayoutAttributes *)layoutAttributesForCellAtIndexPath:(NSIndexPath *)indexPath;
@end

@interface UIGravityBehavior : UIDynamicBehavior
- (instancetype)initWithItems:(NSArray<id<UIDynamicItem>> *)items;
- (void)addItem:(id<UIDynamicItem>)item;
- (void)removeItem:(id<UIDynamicItem>)item;
@property(nonatomic, readonly, copy) NSArray<id<UIDynamicItem>> *items;
/// 1 is 1000 points per second squared.
@property(nonatomic) CGVector gravityDirection;
@property(nonatomic) CGFloat angle, magnitude;
- (void)setAngle:(CGFloat)angle magnitude:(CGFloat)magnitude;
@end

typedef NS_OPTIONS(NSUInteger, UICollisionBehaviorMode) { UICollisionBehaviorModeItems = 1 << 0, UICollisionBehaviorModeBoundaries = 1 << 1, UICollisionBehaviorModeEverything = NSUIntegerMax } NS_SWIFT_NAME(UICollisionBehavior.Mode);
@protocol UICollisionBehaviorDelegate <NSObject>
@optional
- (void)collisionBehavior:(UICollisionBehavior *)behavior beganContactForItem:(id<UIDynamicItem>)item1 withItem:(id<UIDynamicItem>)item2 atPoint:(CGPoint)p;
- (void)collisionBehavior:(UICollisionBehavior *)behavior endedContactForItem:(id<UIDynamicItem>)item1 withItem:(id<UIDynamicItem>)item2;
/// No identifier means an edge of the reference view.
- (void)collisionBehavior:(UICollisionBehavior *)behavior beganContactForItem:(id<UIDynamicItem>)item withBoundaryIdentifier:(nullable id<NSCopying>)identifier atPoint:(CGPoint)p;
- (void)collisionBehavior:(UICollisionBehavior *)behavior endedContactForItem:(id<UIDynamicItem>)item withBoundaryIdentifier:(nullable id<NSCopying>)identifier;
@end
@interface UICollisionBehavior : UIDynamicBehavior
- (instancetype)initWithItems:(NSArray<id<UIDynamicItem>> *)items;
- (void)addItem:(id<UIDynamicItem>)item;
- (void)removeItem:(id<UIDynamicItem>)item;
@property(nonatomic, readonly, copy) NSArray<id<UIDynamicItem>> *items;
@property(nonatomic) UICollisionBehaviorMode collisionMode;
@property(nonatomic) BOOL translatesReferenceBoundsIntoBoundary;
- (void)setTranslatesReferenceBoundsIntoBoundaryWithInsets:(UIEdgeInsets)insets NS_SWIFT_NAME(setTranslatesReferenceBoundsIntoBoundary(with:));
- (void)addBoundaryWithIdentifier:(id<NSCopying>)identifier forPath:(UIBezierPath *)bezierPath;
- (void)addBoundaryWithIdentifier:(id<NSCopying>)identifier fromPoint:(CGPoint)p1 toPoint:(CGPoint)p2;
- (nullable UIBezierPath *)boundaryWithIdentifier:(id<NSCopying>)identifier;
- (void)removeBoundaryWithIdentifier:(id<NSCopying>)identifier;
@property(nullable, nonatomic, readonly, copy) NSArray<id<NSCopying>> *boundaryIdentifiers;
- (void)removeAllBoundaries;
@property(nullable, nonatomic, weak) id<UICollisionBehaviorDelegate> collisionDelegate;
@end

typedef NS_ENUM(NSInteger, UIAttachmentBehaviorType) { UIAttachmentBehaviorTypeItems, UIAttachmentBehaviorTypeAnchor } NS_SWIFT_NAME(UIAttachmentBehavior.AttachmentType);
@interface UIAttachmentBehavior : UIDynamicBehavior
- (instancetype)initWithItem:(id<UIDynamicItem>)item attachedToAnchor:(CGPoint)point;
- (instancetype)initWithItem:(id<UIDynamicItem>)item offsetFromCenter:(UIOffset)offset attachedToAnchor:(CGPoint)point;
- (instancetype)initWithItem:(id<UIDynamicItem>)item1 attachedToItem:(id<UIDynamicItem>)item2;
- (instancetype)initWithItem:(id<UIDynamicItem>)item1 offsetFromCenter:(UIOffset)offset1 attachedToItem:(id<UIDynamicItem>)item2 offsetFromCenter:(UIOffset)offset2;
/// A rope: the distance can be shorter but not longer than at first.
+ (instancetype)limitAttachmentWithItem:(id<UIDynamicItem>)item1 offsetFromCenter:(UIOffset)offset1 attachedToItem:(id<UIDynamicItem>)item2 offsetFromCenter:(UIOffset)offset2;
/// Both items turn around one point.
+ (instancetype)pinAttachmentWithItem:(id<UIDynamicItem>)item1 attachedToItem:(id<UIDynamicItem>)item2 attachmentAnchor:(CGPoint)point;
+ (instancetype)fixedAttachmentWithItem:(id<UIDynamicItem>)item1 attachedToItem:(id<UIDynamicItem>)item2 attachmentAnchor:(CGPoint)point;
/// The first item moves along a line through the anchor and doesn't turn. The line turns with the second item.
+ (instancetype)slidingAttachmentWithItem:(id<UIDynamicItem>)item1 attachedToItem:(id<UIDynamicItem>)item2 attachmentAnchor:(CGPoint)point axisOfTranslation:(CGVector)axis;
+ (instancetype)slidingAttachmentWithItem:(id<UIDynamicItem>)item attachmentAnchor:(CGPoint)point axisOfTranslation:(CGVector)axis;
@property(nonatomic, readonly, copy) NSArray<id<UIDynamicItem>> *items;
@property(nonatomic, readonly) UIAttachmentBehaviorType attachedBehaviorType;
@property(nonatomic) CGPoint anchorPoint;
@property(nonatomic) CGFloat length;
/// 0 frequency is a stiff rod; otherwise a spring.
@property(nonatomic) CGFloat damping, frequency;
/// How hard it is to turn around a pin. Its scale is a guess.
@property(nonatomic) CGFloat frictionTorque;
/// How far the first item may slide from where it was, in points along the axis, or turn around a pin, in radians.
@property(nonatomic) UIFloatRange attachmentRange;
@end

@interface UISnapBehavior : UIDynamicBehavior
- (instancetype)initWithItem:(id<UIDynamicItem>)item snapToPoint:(CGPoint)point;
@property(nonatomic) CGPoint snapPoint;
/// 0 swings the most, 1 the least.
@property(nonatomic) CGFloat damping;
@end

typedef NS_ENUM(NSInteger, UIPushBehaviorMode) { UIPushBehaviorModeContinuous, UIPushBehaviorModeInstantaneous } NS_SWIFT_NAME(UIPushBehavior.Mode);
@interface UIPushBehavior : UIDynamicBehavior
- (instancetype)initWithItems:(NSArray<id<UIDynamicItem>> *)items mode:(UIPushBehaviorMode)mode;
- (void)addItem:(id<UIDynamicItem>)item;
- (void)removeItem:(id<UIDynamicItem>)item;
@property(nonatomic, readonly, copy) NSArray<id<UIDynamicItem>> *items;
- (UIOffset)targetOffsetFromCenterForItem:(id<UIDynamicItem>)item;
- (void)setTargetOffsetFromCenter:(UIOffset)offset forItem:(id<UIDynamicItem>)item;
@property(nonatomic, readonly) UIPushBehaviorMode mode;
/// An instantaneous push turns itself off; YES pushes again.
@property(nonatomic) BOOL active;
/// 1 speeds a view of 100 by 100 points up by 100 points per second squared.
@property(nonatomic) CGFloat angle, magnitude;
@property(nonatomic) CGVector pushDirection;
- (void)setAngle:(CGFloat)angle magnitude:(CGFloat)magnitude;
@end

@interface UIDynamicItemBehavior : UIDynamicBehavior
- (instancetype)initWithItems:(NSArray<id<UIDynamicItem>> *)items;
- (void)addItem:(id<UIDynamicItem>)item;
- (void)removeItem:(id<UIDynamicItem>)item;
@property(nonatomic, readonly, copy) NSArray<id<UIDynamicItem>> *items;
@property(nonatomic) CGFloat elasticity, friction, density, resistance, angularResistance, charge;
@property(nonatomic, getter=isAnchored) BOOL anchored;
@property(nonatomic) BOOL allowsRotation;
- (void)addLinearVelocity:(CGPoint)velocity forItem:(id<UIDynamicItem>)item;
- (CGPoint)linearVelocityForItem:(id<UIDynamicItem>)item;
- (void)addAngularVelocity:(CGFloat)velocity forItem:(id<UIDynamicItem>)item;
- (CGFloat)angularVelocityForItem:(id<UIDynamicItem>)item;
@end

/// Where a field works. The origin is the field's position.
@interface UIRegion : NSObject <NSCopying>
@property(class, nonatomic, readonly, strong) UIRegion *infiniteRegion NS_SWIFT_NAME(infinite);
- (instancetype)initWithRadius:(CGFloat)radius;
- (instancetype)initWithSize:(CGSize)size;
- (instancetype)inverseRegion NS_SWIFT_NAME(inverse());
- (instancetype)regionByUnionWithRegion:(UIRegion *)region NS_SWIFT_NAME(byUnion(with:));
- (instancetype)regionByDifferenceFromRegion:(UIRegion *)region NS_SWIFT_NAME(byDifference(from:));
- (instancetype)regionByIntersectionWithRegion:(UIRegion *)region NS_SWIFT_NAME(byIntersection(with:));
- (BOOL)containsPoint:(CGPoint)point;
@end
@interface UIFieldBehavior : UIDynamicBehavior
- (instancetype)init NS_UNAVAILABLE;
- (void)addItem:(id<UIDynamicItem>)item;
- (void)removeItem:(id<UIDynamicItem>)item;
@property(nonatomic, readonly, copy) NSArray<id<UIDynamicItem>> *items;
@property(nonatomic) CGPoint position;
@property(nonatomic, strong) UIRegion *region;
@property(nonatomic) CGFloat strength, falloff, minimumRadius;
@property(nonatomic) CGVector direction;
@property(nonatomic) CGFloat smoothness, animationSpeed;
+ (instancetype)dragField;
+ (instancetype)vortexField;
+ (instancetype)radialGravityFieldWithPosition:(CGPoint)position NS_SWIFT_NAME(radialGravityField(position:));
+ (instancetype)linearGravityFieldWithVector:(CGVector)direction NS_SWIFT_NAME(linearGravityField(direction:));
+ (instancetype)velocityFieldWithVector:(CGVector)direction NS_SWIFT_NAME(velocityField(direction:));
+ (instancetype)noiseFieldWithSmoothness:(CGFloat)smoothness animationSpeed:(CGFloat)speed NS_SWIFT_NAME(noiseField(smoothness:animationSpeed:));
+ (instancetype)springField;
+ (instancetype)electricField;
+ (instancetype)fieldWithEvaluationBlock:(CGVector (^)(UIFieldBehavior *field, CGPoint position, CGVector velocity, CGFloat mass, CGFloat charge, NSTimeInterval deltaTime))block;
@end
NS_ASSUME_NONNULL_END
