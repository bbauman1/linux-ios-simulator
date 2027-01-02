#pragma once
#import <UIKit/UIViewController.h>
#import <UIKit/UIViewPropertyAnimator.h>
NS_ASSUME_NONNULL_BEGIN
@class UITraitOverrides;
@class UIPresentationController, UIBarButtonItem;
typedef NSString *UITransitionContextViewControllerKey NS_TYPED_ENUM;
extern UITransitionContextViewControllerKey const UITransitionContextFromViewControllerKey;
extern UITransitionContextViewControllerKey const UITransitionContextToViewControllerKey;
typedef NSString *UITransitionContextViewKey NS_TYPED_ENUM;
extern UITransitionContextViewKey const UITransitionContextFromViewKey;
extern UITransitionContextViewKey const UITransitionContextToViewKey;

#pragma mark Transitions
@protocol UIViewControllerContextTransitioning <NSObject>
@property(nonatomic, readonly) UIView *containerView;
@property(nonatomic, readonly, getter=isAnimated) BOOL animated;
@property(nonatomic, readonly, getter=isInteractive) BOOL interactive;
@property(nonatomic, readonly) BOOL transitionWasCancelled;
@property(nonatomic, readonly) UIModalPresentationStyle presentationStyle;
- (void)completeTransition:(BOOL)didComplete;
- (void)updateInteractiveTransition:(CGFloat)percentComplete;
- (void)finishInteractiveTransition;
- (void)cancelInteractiveTransition;
- (void)pauseInteractiveTransition;
- (nullable __kindof UIViewController *)viewControllerForKey:(UITransitionContextViewControllerKey)key;
- (nullable __kindof UIView *)viewForKey:(UITransitionContextViewKey)key;
- (CGRect)initialFrameForViewController:(UIViewController *)controller;
- (CGRect)finalFrameForViewController:(UIViewController *)controller;
@end
@protocol UIViewControllerAnimatedTransitioning <NSObject>
- (NSTimeInterval)transitionDuration:(nullable id<UIViewControllerContextTransitioning>)context NS_SWIFT_NAME(transitionDuration(using:));
- (void)animateTransition:(id<UIViewControllerContextTransitioning>)context NS_SWIFT_NAME(animateTransition(using:));
@optional
- (void)animationEnded:(BOOL)completed;
- (id<UIViewImplicitlyAnimating>)interruptibleAnimatorForTransition:(id<UIViewControllerContextTransitioning>)context NS_SWIFT_NAME(interruptibleAnimator(using:));
@end
@protocol UIViewControllerInteractiveTransitioning <NSObject>
- (void)startInteractiveTransition:(id<UIViewControllerContextTransitioning>)context;
@optional
@property(nonatomic, readonly) CGFloat completionSpeed;
@property(nonatomic, readonly) UIViewAnimationCurve completionCurve;
@property(nonatomic, readonly) BOOL wantsInteractiveStart;
@end
/// Runs an animator's animations by hand. Keyframe animations go straight to their end.
@interface UIPercentDrivenInteractiveTransition : NSObject <UIViewControllerInteractiveTransitioning>
@property(nonatomic, readonly) CGFloat duration, percentComplete;
@property(nonatomic) CGFloat completionSpeed;
@property(nonatomic) UIViewAnimationCurve completionCurve;
@property(nonatomic) BOOL wantsInteractiveStart;
- (void)updateInteractiveTransition:(CGFloat)percentComplete NS_SWIFT_NAME(update(_:));
- (void)pauseInteractiveTransition NS_SWIFT_NAME(pause());
- (void)finishInteractiveTransition NS_SWIFT_NAME(finish());
- (void)cancelInteractiveTransition NS_SWIFT_NAME(cancel());
@end
@protocol UIViewControllerTransitionCoordinatorContext <NSObject>
@property(nonatomic, readonly, getter=isAnimated) BOOL animated;
@property(nonatomic, readonly) UIModalPresentationStyle presentationStyle;
@property(nonatomic, readonly) BOOL initiallyInteractive;
@property(nonatomic, readonly, getter=isInteractive) BOOL interactive;
@property(nonatomic, readonly, getter=isCancelled) BOOL cancelled;
@property(nonatomic, readonly) NSTimeInterval transitionDuration;
@property(nonatomic, readonly) UIView *containerView;
/// How far a finger has brought the transition, 0 to 1.
@property(nonatomic, readonly) CGFloat percentComplete;
@property(nonatomic, readonly) CGFloat completionVelocity;
@property(nonatomic, readonly) UIViewAnimationCurve completionCurve;
@property(nonatomic, readonly) BOOL isInterruptible;
/// How the interface turns while the device does, else nothing.
@property(nonatomic, readonly) CGAffineTransform targetTransform;
- (nullable __kindof UIViewController *)viewControllerForKey:(UITransitionContextViewControllerKey)key;
- (nullable __kindof UIView *)viewForKey:(UITransitionContextViewKey)key;
@end
@protocol UIViewControllerTransitionCoordinator <UIViewControllerTransitionCoordinatorContext>
- (BOOL)animateAlongsideTransition:(void (^_Nullable)(id<UIViewControllerTransitionCoordinatorContext> context))animation completion:(void (^_Nullable)(id<UIViewControllerTransitionCoordinatorContext> context))completion;
- (void)notifyWhenInteractionChangesUsingBlock:(void (^)(id<UIViewControllerTransitionCoordinatorContext> context))handler;
@end
@protocol UIViewControllerTransitioningDelegate <NSObject>
@optional
- (nullable id<UIViewControllerAnimatedTransitioning>)animationControllerForPresentedController:(UIViewController *)presented presentingController:(UIViewController *)presenting sourceController:(UIViewController *)source NS_SWIFT_NAME(animationController(forPresented:presenting:source:));
- (nullable id<UIViewControllerAnimatedTransitioning>)animationControllerForDismissedController:(UIViewController *)dismissed NS_SWIFT_NAME(animationController(forDismissed:));
- (nullable id<UIViewControllerInteractiveTransitioning>)interactionControllerForPresentation:(id<UIViewControllerAnimatedTransitioning>)animator NS_SWIFT_NAME(interactionControllerForPresentation(using:));
- (nullable id<UIViewControllerInteractiveTransitioning>)interactionControllerForDismissal:(id<UIViewControllerAnimatedTransitioning>)animator NS_SWIFT_NAME(interactionControllerForDismissal(using:));
- (nullable UIPresentationController *)presentationControllerForPresentedViewController:(UIViewController *)presented presentingViewController:(nullable UIViewController *)presenting sourceViewController:(UIViewController *)source NS_SWIFT_NAME(presentationController(forPresented:presenting:source:));
@end

#pragma mark Presentation controllers
@protocol UIAdaptivePresentationControllerDelegate <NSObject>
@optional
- (UIModalPresentationStyle)adaptivePresentationStyleForPresentationController:(UIPresentationController *)controller;
- (UIModalPresentationStyle)adaptivePresentationStyleForPresentationController:(UIPresentationController *)controller traitCollection:(UITraitCollection *)traitCollection;
- (nullable UIViewController *)presentationController:(UIPresentationController *)controller viewControllerForAdaptivePresentationStyle:(UIModalPresentationStyle)style;
/// A popover is about to be shown as a sheet, or the like: set that sheet up here.
- (void)presentationController:(UIPresentationController *)presentationController prepareAdaptivePresentationController:(UIPresentationController *)adaptivePresentationController NS_SWIFT_NAME(presentationController(_:prepare:));
/// The style is UIModalPresentationNone where the one that was asked for is used.
- (void)presentationController:(UIPresentationController *)presentationController willPresentWithAdaptiveStyle:(UIModalPresentationStyle)style transitionCoordinator:(nullable id<UIViewControllerTransitionCoordinator>)transitionCoordinator NS_SWIFT_NAME(presentationController(_:willPresentWithAdaptiveStyle:transitionCoordinator:));
- (BOOL)presentationControllerShouldDismiss:(UIPresentationController *)presentationController;
- (void)presentationControllerWillDismiss:(UIPresentationController *)presentationController;
- (void)presentationControllerDidDismiss:(UIPresentationController *)presentationController;
- (void)presentationControllerDidAttemptToDismiss:(UIPresentationController *)presentationController NS_SWIFT_NAME(presentationControllerDidAttemptToDismiss(_:));
@end
@interface UIPresentationController : NSObject <UITraitEnvironment, UIContentContainer>
- (instancetype)initWithPresentedViewController:(UIViewController *)presented presentingViewController:(nullable UIViewController *)presenting NS_DESIGNATED_INITIALIZER;
- (instancetype)init NS_UNAVAILABLE;
@property(nonatomic, readonly, strong) UIViewController *presentingViewController;
@property(nonatomic, readonly, strong) UIViewController *presentedViewController;
@property(nonatomic, readonly) UIModalPresentationStyle presentationStyle;
@property(nullable, nonatomic, readonly, strong) UIView *containerView;
/// Those of the presented controller.
@property(nonatomic, readonly) UITraitOverrides *traitOverrides;
@property(nullable, nonatomic, weak) id<UIAdaptivePresentationControllerDelegate> delegate;
@property(nonatomic, readonly) UIModalPresentationStyle adaptivePresentationStyle;
- (UIModalPresentationStyle)adaptivePresentationStyleForTraitCollection:(UITraitCollection *)traitCollection;
- (void)viewWillTransitionToSize:(CGSize)size withTransitionCoordinator:(id<UIViewControllerTransitionCoordinator>)coordinator;
- (void)willTransitionToTraitCollection:(UITraitCollection *)newCollection withTransitionCoordinator:(id<UIViewControllerTransitionCoordinator>)coordinator;
/// For controllers that size their page by what it asks for. This one only lays out again when the page's preferred size changes.
@property(nonatomic, readonly) CGSize preferredContentSize;
- (void)preferredContentSizeDidChangeForChildContentContainer:(id<UIContentContainer>)container;
- (CGSize)sizeForChildContentContainer:(id<UIContentContainer>)container withParentContainerSize:(CGSize)parentSize NS_SWIFT_NAME(size(forChildContentContainer:withParentContainerSize:));
- (void)systemLayoutFittingSizeDidChangeForChildContentContainer:(id<UIContentContainer>)container NS_SWIFT_NAME(systemLayoutFittingSizeDidChange(forChildContentContainer:));
- (void)containerViewWillLayoutSubviews;
- (void)containerViewDidLayoutSubviews;
@property(nullable, nonatomic, readonly) UIView *presentedView;
@property(nonatomic, readonly) CGRect frameOfPresentedViewInContainerView;
@property(nonatomic, readonly) BOOL shouldPresentInFullscreen;
@property(nonatomic, readonly) BOOL shouldRemovePresentersView;
- (void)presentationTransitionWillBegin;
- (void)presentationTransitionDidEnd:(BOOL)completed;
- (void)dismissalTransitionWillBegin;
- (void)dismissalTransitionDidEnd:(BOOL)completed;
@end

#pragma mark Sheets
typedef NSString *UISheetPresentationControllerDetentIdentifier NS_TYPED_EXTENSIBLE_ENUM;
extern UISheetPresentationControllerDetentIdentifier const UISheetPresentationControllerDetentIdentifierMedium;
extern UISheetPresentationControllerDetentIdentifier const UISheetPresentationControllerDetentIdentifierLarge;
/// Returned by a resolver to leave its detent out.
extern CGFloat const UISheetPresentationControllerDetentInactive;
@protocol UISheetPresentationControllerDetentResolutionContext <NSObject>
@property(nonatomic, readonly) UITraitCollection *containerTraitCollection;
@property(nonatomic, readonly) CGFloat maximumDetentValue;
@end
@interface UISheetPresentationControllerDetent : NSObject
+ (instancetype)mediumDetent;
+ (instancetype)largeDetent;
+ (instancetype)customDetentWithIdentifier:(nullable UISheetPresentationControllerDetentIdentifier)identifier resolver:(CGFloat (^)(id<UISheetPresentationControllerDetentResolutionContext> context))resolver;
@property(nonatomic, readonly) UISheetPresentationControllerDetentIdentifier identifier;
- (CGFloat)resolvedValueInContext:(id<UISheetPresentationControllerDetentResolutionContext>)context;
@end
@class UISheetPresentationController;
@protocol UISheetPresentationControllerDelegate <UIAdaptivePresentationControllerDelegate>
@optional
- (void)sheetPresentationControllerDidChangeSelectedDetentIdentifier:(UISheetPresentationController *)sheetPresentationController;
@end
typedef NS_ENUM(NSInteger, UISheetPresentationControllerPlacement) { UISheetPresentationControllerPlacementAutomatic, UISheetPresentationControllerPlacementBottom, UISheetPresentationControllerPlacementLeading, UISheetPresentationControllerPlacementTrailing };
@interface UISheetPresentationController : UIPresentationController
/// Kept.
@property(nonatomic) UISheetPresentationControllerPlacement preferredPlacement;
@property(nonatomic) BOOL prefersPageSizing;
@property(nullable, nonatomic, weak) id<UISheetPresentationControllerDelegate> delegate;
@property(nullable, nonatomic, strong) UIView *sourceView;
@property(nonatomic) BOOL prefersEdgeAttachedInCompactHeight;
@property(nonatomic) BOOL widthFollowsPreferredContentSizeWhenEdgeAttached;
@property(nonatomic) BOOL prefersGrabberVisible;
/// UISheetPresentationControllerAutomaticDimension keeps the system's radius.
@property(nonatomic) CGFloat preferredCornerRadius NS_SWIFT_NAME(_cornerRadius);  // Swift apps see one that may be nil
@property(nonatomic, copy) NSArray<UISheetPresentationControllerDetent *> *detents;
@property(nullable, nonatomic, copy) UISheetPresentationControllerDetentIdentifier selectedDetentIdentifier;
/// The screen behind stays bright and usable up to this height.
@property(nullable, nonatomic, copy) UISheetPresentationControllerDetentIdentifier largestUndimmedDetentIdentifier;
@property(nonatomic) BOOL prefersScrollingExpandsWhenScrolledToEdge;
- (void)animateChanges:(void (NS_NOESCAPE ^)(void))changes;
- (void)invalidateDetents;
@end
extern CGFloat const UISheetPresentationControllerAutomaticDimension;

#pragma mark Popovers
typedef NS_OPTIONS(NSUInteger, UIPopoverArrowDirection) {
  UIPopoverArrowDirectionUp = 1, UIPopoverArrowDirectionDown = 2, UIPopoverArrowDirectionLeft = 4, UIPopoverArrowDirectionRight = 8,
  UIPopoverArrowDirectionAny = 15, UIPopoverArrowDirectionUnknown = NSUIntegerMax,
};
@class UIPopoverPresentationController;
@protocol UIPopoverPresentationControllerDelegate <UIAdaptivePresentationControllerDelegate>
@optional
- (void)prepareForPopoverPresentation:(UIPopoverPresentationController *)popoverPresentationController NS_SWIFT_NAME(prepareForPopoverPresentation(_:));
@end
@protocol UIPopoverBackgroundViewMethods
+ (CGFloat)arrowBase;
+ (CGFloat)arrowHeight;
+ (UIEdgeInsets)contentViewInsets;
@end
/// Subclasses draw a popover's bubble with its arrow, and implement the three class methods.
@interface UIPopoverBackgroundView : UIView <UIPopoverBackgroundViewMethods>
/// From the middle of the view to the middle of the arrow.
@property(nonatomic) CGFloat arrowOffset;
@property(nonatomic) UIPopoverArrowDirection arrowDirection;
/// Kept; contents get no inner shadow or rounded corners either way.
@property(class, nonatomic, readonly) BOOL wantsDefaultContentAppearance;
@end
/// On an iPhone a popover becomes a sheet unless the delegate's adaptivePresentationStyle... returns UIModalPresentationNone.
@interface UIPopoverPresentationController : UIPresentationController
@property(nullable, nonatomic, weak) id<UIPopoverPresentationControllerDelegate> delegate;
@property(nonatomic) UIPopoverArrowDirection permittedArrowDirections;
@property(nullable, nonatomic, strong) UIView *sourceView;
@property(nonatomic) CGRect sourceRect;
@property(nullable, nonatomic, strong) id<UIPopoverPresentationControllerSourceItem> sourceItem;
@property(nullable, nonatomic, strong) UIBarButtonItem *barButtonItem;
@property(nonatomic) BOOL canOverlapSourceViewRect;
@property(nonatomic, readonly) UIPopoverArrowDirection arrowDirection;
@property(nullable, nonatomic, copy) NSArray<UIView *> *passthroughViews;
@property(nullable, nonatomic, copy) UIColor *backgroundColor;
@property(nonatomic) UIEdgeInsets popoverLayoutMargins;
/// Draws the bubble in place of the system's: a subclass of UIPopoverBackgroundView.
@property(nullable, nonatomic, strong) Class<UIPopoverBackgroundViewMethods> popoverBackgroundViewClass;
@property(nonatomic, readonly, strong) UISheetPresentationController *adaptiveSheetPresentationController;
@end

@interface UIViewController (UIPresentationController)
@property(nullable, nonatomic, weak) id<UIViewControllerTransitioningDelegate> transitioningDelegate;
@property(nullable, nonatomic, readonly) UIPresentationController *presentationController;
@property(nullable, nonatomic, readonly) UISheetPresentationController *sheetPresentationController;
@property(nullable, nonatomic, readonly) UIPopoverPresentationController *popoverPresentationController;
@property(nullable, nonatomic, readonly) id<UIViewControllerTransitionCoordinator> transitionCoordinator;
@end
NS_ASSUME_NONNULL_END
