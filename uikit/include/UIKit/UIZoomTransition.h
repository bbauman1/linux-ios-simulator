#pragma once
#import <UIKit/UIViewController.h>
#import <UIKit/UIVisualEffectView.h>
NS_ASSUME_NONNULL_BEGIN
@interface UIZoomTransitionInteractionContext : NSObject
@property(nonatomic, readonly) CGPoint location;
@property(nonatomic, readonly) CGVector velocity;
/// What happens if the block returns this.
@property(nonatomic, readonly) BOOL willBegin;
@end
@interface UIZoomTransitionAlignmentRectContext : NSObject
@property(nonatomic, readonly) UIView *sourceView;
@property(nonatomic, readonly) UIViewController *zoomedViewController;
@end
@interface UIZoomTransitionSourceViewProviderContext : NSObject
@property(nonatomic, readonly) UIViewController *sourceViewController;
@property(nonatomic, readonly) UIViewController *zoomedViewController;
@end
@interface UIZoomTransitionOptions : NSObject <NSCopying>
@property(nullable, nonatomic, copy) BOOL (^interactiveDismissShouldBegin)(UIZoomTransitionInteractionContext *context);
/// The part of the page, in its view's coordinates, that lies over the source while small.
@property(nullable, nonatomic, copy) CGRect (^alignmentRectProvider)(UIZoomTransitionAlignmentRectContext *context) NS_SWIFT_NAME(_alignmentRectProvider);
@property(nullable, nonatomic, copy) UIColor *dimmingColor;
/// Kept, but only the colour is shown.
@property(nullable, nonatomic, copy) UIVisualEffect *dimmingVisualEffect;
@end
/// How a page comes and goes, whether pushed or presented. Zooming follows iOS 18 from memory, not measurements.
@interface UIViewControllerTransition : NSObject
- (instancetype)init NS_UNAVAILABLE;
/// The page grows out of a view of the page before, and can be pulled back into it. Without a view it grows from the middle.
+ (instancetype)zoomWithOptions:(nullable UIZoomTransitionOptions *)options sourceViewProvider:(UIView *_Nullable (^)(UIZoomTransitionSourceViewProviderContext *context))sourceViewProvider NS_SWIFT_NAME(zoom(options:sourceViewProvider:));
+ (instancetype)coverVerticalTransition NS_SWIFT_NAME(coverVertical());
+ (instancetype)flipHorizontalTransition NS_SWIFT_NAME(flipHorizontal());
+ (instancetype)crossDissolveTransition NS_SWIFT_NAME(crossDissolve());
+ (instancetype)partialCurlTransition NS_SWIFT_NAME(partialCurl());
@end
@interface UIViewController (UIViewControllerTransition)
@property(nullable, nonatomic, strong) UIViewControllerTransition *preferredTransition;
@end
NS_ASSUME_NONNULL_END
