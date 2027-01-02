#pragma once
#import <UIKit/UIView.h>
NS_ASSUME_NONNULL_BEGIN
typedef NS_ENUM(NSInteger, UIModalPresentationStyle) {
  UIModalPresentationFullScreen, UIModalPresentationPageSheet, UIModalPresentationFormSheet, UIModalPresentationCurrentContext, UIModalPresentationCustom,
  UIModalPresentationOverFullScreen, UIModalPresentationOverCurrentContext, UIModalPresentationPopover, UIModalPresentationNone = -1, UIModalPresentationAutomatic = -2,
};
typedef NS_ENUM(NSInteger, UIModalTransitionStyle) { UIModalTransitionStyleCoverVertical, UIModalTransitionStyleFlipHorizontal, UIModalTransitionStyleCrossDissolve, UIModalTransitionStylePartialCurl };
@protocol UIViewControllerTransitionCoordinator;
@class UIBarButtonItem, UITraitCollection;
@class UIKeyCommand, UIPresentationController, UIScrollView;
@protocol UIContentContainer <NSObject>
@property(nonatomic, readonly) CGSize preferredContentSize;
- (void)preferredContentSizeDidChangeForChildContentContainer:(id<UIContentContainer>)container;
/// For containers that size their children themselves. Only the app's own code calls these.
- (CGSize)sizeForChildContentContainer:(id<UIContentContainer>)container withParentContainerSize:(CGSize)parentSize NS_SWIFT_NAME(size(forChildContentContainer:withParentContainerSize:));
- (void)systemLayoutFittingSizeDidChangeForChildContentContainer:(id<UIContentContainer>)container NS_SWIFT_NAME(systemLayoutFittingSizeDidChange(forChildContentContainer:));
/// Nothing turns or resizes the screen yet, so only the app's own code calls these.
- (void)viewWillTransitionToSize:(CGSize)size withTransitionCoordinator:(id<UIViewControllerTransitionCoordinator>)coordinator;
- (void)willTransitionToTraitCollection:(UITraitCollection *)newCollection withTransitionCoordinator:(id<UIViewControllerTransitionCoordinator>)coordinator;
@end
@interface UIViewController : UIResponder <NSCoding, UITraitEnvironment, UIContentContainer, UIFocusEnvironment>
@property(nonatomic) UIUserInterfaceStyle overrideUserInterfaceStyle;
- (instancetype)initWithNibName:(nullable NSString *)nib bundle:(nullable NSBundle *)bundle;
- (nullable instancetype)initWithCoder:(NSCoder *)coder;
@property(nullable, nonatomic, readonly, copy) NSString *nibName;
@property(nullable, nonatomic, readonly, strong) NSBundle *nibBundle;
/// Pushes inside a navigation controller, presents anywhere else.
- (void)showViewController:(UIViewController *)controller sender:(nullable id)sender;
- (void)showDetailViewController:(UIViewController *)controller sender:(nullable id)sender;
- (instancetype)init;
@property(null_resettable, nonatomic, strong) UIView *view;
@property(nullable, nonatomic, readonly, strong) UIView *viewIfLoaded;
@property(nonatomic, readonly, getter=isViewLoaded) BOOL viewLoaded;
@property(nullable, nonatomic, copy) NSString *title;
- (void)loadView;
- (void)loadViewIfNeeded;
- (void)viewDidLoad;
/// Never called since iOS 6, but old apps still pass it on to super.
- (void)viewWillUnload NS_SWIFT_UNAVAILABLE("Views are no longer unloaded");
- (void)viewDidUnload NS_SWIFT_UNAVAILABLE("Views are no longer unloaded");
/// Never called: the simulator has no memory warnings.
- (void)didReceiveMemoryWarning;
- (void)viewWillAppear:(BOOL)animated;
/// Once per appearance: the view is in the window with its traits and size, and hasn't laid out yet.
- (void)viewIsAppearing:(BOOL)animated;
- (void)viewDidAppear:(BOOL)animated;
/// YES inside the appearance methods of the change they name.
@property(nonatomic, readonly, getter=isBeingPresented) BOOL beingPresented;
@property(nonatomic, readonly, getter=isBeingDismissed) BOOL beingDismissed;
@property(nonatomic, readonly, getter=isMovingToParentViewController) BOOL movingToParentViewController;
@property(nonatomic, readonly, getter=isMovingFromParentViewController) BOOL movingFromParentViewController;
/// Containers that return NO send their children's appearance methods themselves, with the two below.
@property(nonatomic, readonly) BOOL shouldAutomaticallyForwardAppearanceMethods;
- (void)beginAppearanceTransition:(BOOL)isAppearing animated:(BOOL)animated;
- (void)endAppearanceTransition;
/// Kept for the app; presenting always covers the whole screen.
@property(nonatomic) BOOL definesPresentationContext, providesPresentationContextTransitionStyle;
/// Kept for the app; no status bar is drawn.
@property(nonatomic) BOOL modalPresentationCapturesStatusBarAppearance;
@property(nonatomic, readonly) BOOL disablesAutomaticKeyboardDismissal;
- (void)viewWillDisappear:(BOOL)animated;
- (void)viewDidDisappear:(BOOL)animated;
- (void)viewWillLayoutSubviews;
- (void)viewDidLayoutSubviews;
/// Calls updateConstraints of the view. Runs before the first layout, and after setNeedsUpdateConstraints of the view.
- (void)updateViewConstraints;
- (void)viewSafeAreaInsetsDidChange;
- (void)viewLayoutMarginsDidChange;
/// The view's margins at the sides are never smaller than these while the second is YES, as it is unless set.
@property(nonatomic, readonly) NSDirectionalEdgeInsets systemMinimumLayoutMargins;
@property(nonatomic) BOOL viewRespectsSystemMinimumLayoutMargins;
/// This controller or the nearest one around it that has its own version of the method.
- (nullable UIViewController *)targetViewControllerForAction:(SEL)action sender:(nullable id)sender NS_SWIFT_NAME(targetViewController(forAction:sender:));
/// Kept: nothing has focus.
@property(nullable, nonatomic, copy) NSString *focusGroupIdentifier;
@property(nonatomic) UIEdgeInsets additionalSafeAreaInsets;
/// For popovers, previews and containers.
@property(nonatomic) CGSize preferredContentSize;
/// The tab bar slides away while this controller, or one pushed after it, is on top.
@property(nonatomic) BOOL hidesBottomBarWhenPushed;
@property(nullable, nonatomic, weak, readonly) UIViewController *parentViewController;
@property(nonatomic, readonly) NSArray<__kindof UIViewController *> *childViewControllers;
@property(nonatomic) UIModalPresentationStyle modalPresentationStyle;
@property(nonatomic) UIModalTransitionStyle modalTransitionStyle;
/// YES stops a sheet from being dragged away.
@property(nonatomic, getter=isModalInPresentation) BOOL modalInPresentation;
- (void)addChildViewController:(UIViewController *)child;
- (void)removeFromParentViewController;
/// Both must be children already. `animations` runs with the new view in place.
- (void)transitionFromViewController:(UIViewController *)from toViewController:(UIViewController *)to duration:(NSTimeInterval)duration options:(UIViewAnimationOptions)options animations:(void (^_Nullable)(void))animations completion:(void (^_Nullable)(BOOL finished))completion;
/// Set colors and texts here. Runs before layout, once at first and then after `setNeedsUpdateProperties`.
- (void)updateProperties;
- (void)setNeedsUpdateProperties;
- (void)updatePropertiesIfNeeded;
/// More commands for the keyboard, next to those of `keyCommands`.
- (void)addKeyCommand:(UIKeyCommand *)keyCommand;
- (void)removeKeyCommand:(UIKeyCommand *)keyCommand;
/// The presentation that shows this controller now, or nil.
@property(nullable, nonatomic, readonly) UIPresentationController *activePresentationController;
/// For subclasses to override. A phone has no pointer to lock, and turns no focus or restoring on.
@property(nonatomic, readonly) BOOL prefersPointerLocked;
@property(nullable, nonatomic, readonly) UIViewController *childViewControllerForPointerLock;
- (void)setNeedsUpdateOfPrefersPointerLocked;
@property(nonatomic, readonly) BOOL prefersInterfaceOrientationLocked;
@property(nullable, nonatomic, readonly) UIViewController *childViewControllerForInterfaceOrientationLock NS_SWIFT_NAME(childForInterfaceOrientationLock);
- (void)setNeedsUpdateOfPrefersInterfaceOrientationLocked;
@property(nonatomic) BOOL restoresFocusAfterTransition, performsActionsWhilePresentingModally;
/// The scroll view that a bar at an edge follows. Kept: bars find the page's scroll view themselves.
- (void)setContentScrollView:(nullable UIScrollView *)scrollView;
- (void)setContentScrollView:(nullable UIScrollView *)scrollView forEdge:(NSDirectionalRectEdge)edge NS_SWIFT_NAME(setContentScrollView(_:for:));
- (nullable UIScrollView *)contentScrollViewForEdge:(NSDirectionalRectEdge)edge NS_SWIFT_NAME(contentScrollView(for:));
@property(nullable, nonatomic, readonly) UIViewController *childViewControllerForStatusBarStyle, *childViewControllerForStatusBarHidden,
    *childViewControllerForHomeIndicatorAutoHidden, *childViewControllerForScreenEdgesDeferringSystemGestures;
- (void)willMoveToParentViewController:(nullable UIViewController *)parent;
- (void)didMoveToParentViewController:(nullable UIViewController *)parent;
@end
// Not in the class itself, or a subclass with a property `editing` of its own would get no variable for it.
@interface UIViewController (UIViewControllerEditing)
/// Switched by `editButtonItem`, which reads Edit or Done.
@property(nonatomic, getter=isEditing) BOOL editing;
- (void)setEditing:(BOOL)editing animated:(BOOL)animated;
@property(nonatomic, readonly) UIBarButtonItem *editButtonItem;
@end
@interface UIViewController (UIViewControllerPresentation)
@property(nullable, nonatomic, readonly) UIViewController *presentedViewController;
@property(nullable, nonatomic, readonly) UIViewController *presentingViewController;
- (void)presentViewController:(UIViewController *)controller animated:(BOOL)animated completion:(void (^_Nullable)(void))completion;
- (void)dismissViewControllerAnimated:(BOOL)animated completion:(void (^_Nullable)(void))completion;
// The names from before iOS 6, which Objective-C still knows.
- (void)presentModalViewController:(UIViewController *)modalViewController animated:(BOOL)animated NS_SWIFT_UNAVAILABLE("use present(_:animated:completion:)");
- (void)dismissModalViewControllerAnimated:(BOOL)animated NS_SWIFT_UNAVAILABLE("use dismiss(animated:completion:)");
@end
@protocol UILayoutSupport;
@interface UIViewController (UILayoutSupport)
@property(nonatomic, readonly, strong) id<UILayoutSupport> topLayoutGuide, bottomLayoutGuide;
@end
NS_ASSUME_NONNULL_END
