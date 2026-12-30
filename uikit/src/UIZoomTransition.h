// The zoom transition, as an animator that navigation controllers and presentations use.
#pragma once
#import "UIKitPrivate.h"
NS_ASSUME_NONNULL_BEGIN
@interface SIMZoom : NSObject <UIViewControllerAnimatedTransitioning, UIViewControllerInteractiveTransitioning, UIGestureRecognizerDelegate>
/// Nil unless the page prefers to zoom.
+ (nullable SIMZoom *)zoomFor:(nullable UIViewController *)page;
@property(nonatomic, readonly) BOOL pulled;  // a finger started it
@property(nullable, nonatomic, readonly) id<UIViewControllerInteractiveTransitioning> interactor;
@end
NS_ASSUME_NONNULL_END
