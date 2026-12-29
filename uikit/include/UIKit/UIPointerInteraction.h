#pragma once
#import <UIKit/UIView.h>
#import <UIKit/UIContextMenuInteraction.h>
NS_ASSUME_NONNULL_BEGIN
// What a view does under a trackpad's pointer. An iPhone has none, so apps can set all of this up but nothing calls it.
@class UIPointerInteraction, UIPointerRegion, UIPointerStyle, UIPointerShape, UIPointerEffect, UIBezierPath;
typedef NS_OPTIONS(NSUInteger, UIAxis) { UIAxisNeither = 0, UIAxisHorizontal = 1 << 0, UIAxisVertical = 1 << 1, UIAxisBoth = 3 };
typedef NS_ENUM(NSInteger, UIPointerEffectTintMode) { UIPointerEffectTintModeNone, UIPointerEffectTintModeOverlay, UIPointerEffectTintModeUnderlay };

@interface UIPointerRegionRequest : NSObject
@property(nonatomic, readonly) CGPoint location;
@end
@protocol UIPointerInteractionAnimating <NSObject>
- (void)addAnimations:(void (^)(void))animations;
- (void)addCompletion:(void (^)(BOOL finished))completion;
@end
@protocol UIPointerInteractionDelegate <NSObject>
@optional
- (nullable UIPointerRegion *)pointerInteraction:(UIPointerInteraction *)interaction regionForRequest:(UIPointerRegionRequest *)request defaultRegion:(UIPointerRegion *)defaultRegion;
- (nullable UIPointerStyle *)pointerInteraction:(UIPointerInteraction *)interaction styleForRegion:(UIPointerRegion *)region;
- (void)pointerInteraction:(UIPointerInteraction *)interaction willEnterRegion:(UIPointerRegion *)region animator:(id<UIPointerInteractionAnimating>)animator;
- (void)pointerInteraction:(UIPointerInteraction *)interaction willExitRegion:(UIPointerRegion *)region animator:(id<UIPointerInteractionAnimating>)animator;
@end
@interface UIPointerInteraction : NSObject <UIInteraction>
- (instancetype)initWithDelegate:(nullable id<UIPointerInteractionDelegate>)delegate NS_DESIGNATED_INITIALIZER;
- (instancetype)init;
@property(nullable, nonatomic, weak, readonly) id<UIPointerInteractionDelegate> delegate;
@property(nonatomic, getter=isEnabled) BOOL enabled;
- (void)invalidate;
@end
@interface UIPointerRegion : NSObject <NSCopying>
+ (instancetype)regionWithRect:(CGRect)rect identifier:(nullable id<NSObject>)identifier;
@property(nonatomic, readonly) CGRect rect;
@property(nullable, nonatomic, readonly) id<NSObject> identifier;
@property(nonatomic) UIAxis latchingAxes;
@end
@interface UIPointerEffect : NSObject <NSCopying>
+ (instancetype)effectWithPreview:(UITargetedPreview *)preview;
@property(nonatomic, readonly, copy) UITargetedPreview *preview;
@end
@interface UIPointerHighlightEffect : UIPointerEffect
@end
@interface UIPointerLiftEffect : UIPointerEffect
@end
@interface UIPointerHoverEffect : UIPointerEffect
@property(nonatomic) UIPointerEffectTintMode preferredTintMode;
@property(nonatomic) BOOL prefersShadow, prefersScaledContent;
@end
@interface UIPointerShape : NSObject <NSCopying>
+ (instancetype)shapeWithPath:(UIBezierPath *)path;
+ (instancetype)shapeWithRoundedRect:(CGRect)rect;
+ (instancetype)shapeWithRoundedRect:(CGRect)rect cornerRadius:(CGFloat)cornerRadius;
+ (instancetype)beamWithPreferredLength:(CGFloat)length axis:(UIAxis)axis;
@end
@interface UIPointerStyle : NSObject <NSCopying>
+ (instancetype)styleWithEffect:(UIPointerEffect *)effect shape:(nullable UIPointerShape *)shape;
+ (instancetype)styleWithShape:(UIPointerShape *)shape constrainedAxes:(UIAxis)axes;
+ (instancetype)hiddenPointerStyle;
+ (instancetype)systemPointerStyle;
@end
NS_ASSUME_NONNULL_END
