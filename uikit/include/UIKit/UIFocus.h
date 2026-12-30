#pragma once
// The focus that moves between views with a keyboard or a remote. On a phone without them nothing has focus, so apps can
// say what they want of it, and nothing asks.
#import <UIKit/UIViewController.h>
#import <UIKit/UIBezierPath.h>
#import <UIKit/UIVisualEffectView.h>
#import <UIKit/NSLayoutConstraint.h>
NS_ASSUME_NONNULL_BEGIN
@class UIFocusUpdateContext, UIFocusAnimationCoordinator, UIFocusSystem, UIFocusMovementHint;
typedef NS_OPTIONS(NSUInteger, UIFocusHeading) {
  UIFocusHeadingNone = 0, UIFocusHeadingUp = 1 << 0, UIFocusHeadingDown = 1 << 1, UIFocusHeadingLeft = 1 << 2, UIFocusHeadingRight = 1 << 3,
  UIFocusHeadingNext = 1 << 4, UIFocusHeadingPrevious = 1 << 5, UIFocusHeadingFirst = 1 << 8, UIFocusHeadingLast = 1 << 9,
};
@protocol UIFocusEnvironment <NSObject>
@property(nonatomic, copy, readonly) NSArray<id<UIFocusEnvironment>> *preferredFocusEnvironments;
- (void)setNeedsFocusUpdate;
- (void)updateFocusIfNeeded;
- (BOOL)shouldUpdateFocusInContext:(UIFocusUpdateContext *)context;
- (void)didUpdateFocusInContext:(UIFocusUpdateContext *)context withAnimationCoordinator:(UIFocusAnimationCoordinator *)coordinator;
@end
@interface UIView (UIFocus)
@property(nonatomic, copy, readonly) NSArray<id<UIFocusEnvironment>> *preferredFocusEnvironments;
- (void)setNeedsFocusUpdate;
- (void)updateFocusIfNeeded;
- (BOOL)shouldUpdateFocusInContext:(UIFocusUpdateContext *)context;
- (void)didUpdateFocusInContext:(UIFocusUpdateContext *)context withAnimationCoordinator:(UIFocusAnimationCoordinator *)coordinator;
@end
@interface UIViewController (UIFocus)
@property(nonatomic, copy, readonly) NSArray<id<UIFocusEnvironment>> *preferredFocusEnvironments;
- (void)setNeedsFocusUpdate;
- (void)updateFocusIfNeeded;
- (BOOL)shouldUpdateFocusInContext:(UIFocusUpdateContext *)context;
- (void)didUpdateFocusInContext:(UIFocusUpdateContext *)context withAnimationCoordinator:(UIFocusAnimationCoordinator *)coordinator;
@end
@interface UIFocusUpdateContext : NSObject
@property(nonatomic, readonly) UIFocusHeading focusHeading;
@property(nonatomic, readonly, weak, nullable) UIView *previouslyFocusedView, *nextFocusedView;
@end
@interface UIFocusAnimationCoordinator : NSObject
- (void)addCoordinatedAnimations:(void (^_Nullable)(void))animations completion:(void (^_Nullable)(void))completion;
@end
@interface UIFocusSystem : NSObject
/// nil, as on an iPhone without a keyboard.
+ (nullable UIFocusSystem *)focusSystemForEnvironment:(id)environment;
- (void)requestFocusUpdateToEnvironment:(id)environment;
- (void)updateFocusIfNeeded;
@end
@interface UIFocusEffect : NSObject <NSCopying>
+ (instancetype)effect;
@end
@interface UIFocusHaloEffect : UIFocusEffect
+ (instancetype)effectWithRect:(CGRect)rect;
+ (instancetype)effectWithRoundedRect:(CGRect)rect cornerRadius:(CGFloat)cornerRadius curve:(CALayerCornerCurve)curve;
+ (instancetype)effectWithPath:(UIBezierPath *)path;
@property(nonatomic, weak, nullable) UIView *containerView, *referenceView;
@end
@interface UIFocusGuide : UILayoutGuide
@property(nonatomic, getter=isEnabled) BOOL enabled;
@property(null_resettable, nonatomic, copy) NSArray<id<UIFocusEnvironment>> *preferredFocusEnvironments;
@end
@interface UIView (UIFocusEffect)
@property(nullable, nonatomic, copy) UIFocusEffect *focusEffect;
@end
NS_ASSUME_NONNULL_END
