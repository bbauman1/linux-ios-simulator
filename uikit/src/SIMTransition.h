// What custom transitions of navigation controllers and presentations share.
#pragma once
#import "UIKitPrivate.h"
NS_ASSUME_NONNULL_BEGIN
/// The animations of an interactive transition, held still and moved by hand.
@interface SIMCapture : NSObject
@property(class, nonatomic, readonly, nullable) SIMCapture *current;  // while its block runs
@property(nonatomic) NSTimeInterval duration;
- (void)run:(void (NS_NOESCAPE ^)(void))block;
- (void)addAnimations:(void (^)(void))animations state:(nullable SIMAnimationState *)state duration:(NSTimeInterval)duration delay:(NSTimeInterval)delay completion:(void (^_Nullable)(BOOL finished))completion;
- (void)addAnimator:(UIViewPropertyAnimator *)animator delay:(NSTimeInterval)delay;
- (void)place:(double)fraction;
/// Goes on to the end, or back to the start.
- (void)goOnFrom:(double)fraction back:(BOOL)back speed:(double)speed;
@end
@interface SIMTransitionContext : NSObject <UIViewControllerContextTransitioning>
@property(nonatomic, getter=isInteractive) BOOL interactive;
@property(nonatomic, readonly) BOOL transitionWasCancelled;
@property(nonatomic, strong, nullable) SIMCapture *simCapture;
@property(nonatomic, strong, nullable) id<UIViewControllerAnimatedTransitioning> simAnimator;
@property(nonatomic, strong, nullable) id<UIViewControllerInteractiveTransitioning> simInteractor;
@property(nonatomic) UIEdgeInsets fromKept, toKept;  // what the pages leave free for bars
@property(nonatomic, weak) SIMTransitionCoordinator *simCoordinator;
@property(nonatomic, copy, nullable) void (^complete)(BOOL finished);
/// Runs the app's animator, by itself or under the interaction controller, with `alongside` next to it.
/// Forgets an earlier cancelled run.
- (void)simReset;
- (void)simStart:(NSTimeInterval)duration alongside:(void (^)(void))alongside;
@end
// A push, a pop or a switch of tabs by the app's own animator. The pages' views are loose in the container meanwhile.
@interface SIMPageTransition : SIMTransitionContext
@property(nonatomic) UIView *container;
@property(nonatomic) UIViewController *from, *to;
@end
NS_ASSUME_NONNULL_END
