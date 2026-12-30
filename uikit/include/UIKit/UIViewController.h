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
@protocol UIContentContainer <NSObject>
@property(nonatomic, readonly) CGSize preferredContentSize;
- (void)preferredContentSizeDidChangeForChildContentContainer:(id<UIContentContainer>)container;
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
/// Switched by `editButtonItem`, which reads Edit or Done.
@property(nonatomic, getter=isEditing) BOOL editing;
- (void)setEditing:(BOOL)editing animated:(BOOL)animated;
@property(nonatomic, readonly) UIBarButtonItem *editButtonItem;
- (void)addChildViewController:(UIViewController *)child;
- (void)removeFromParentViewController;
/// Both must be children already. `animations` runs with the new view in place.
- (void)transitionFromViewController:(UIViewController *)from toViewController:(UIViewController *)to duration:(NSTimeInterval)duration options:(UIViewAnimationOptions)options animations:(void (^_Nullable)(void))animations completion:(void (^_Nullable)(BOOL finished))completion;
@property(nullable, nonatomic, readonly) UIViewController *childViewControllerForStatusBarStyle, *childViewControllerForStatusBarHidden,
    *childViewControllerForHomeIndicatorAutoHidden, *childViewControllerForScreenEdgesDeferringSystemGestures;
- (void)willMoveToParentViewController:(nullable UIViewController *)parent;
- (void)didMoveToParentViewController:(nullable UIViewController *)parent;
@end
@interface UIViewController (UIViewControllerPresentation)
@property(nullable, nonatomic, readonly) UIViewController *presentedViewController;
@property(nullable, nonatomic, readonly) UIViewController *presentingViewController;
- (void)presentViewController:(UIViewController *)controller animated:(BOOL)animated completion:(void (^_Nullable)(void))completion;
- (void)dismissViewControllerAnimated:(BOOL)animated completion:(void (^_Nullable)(void))completion;
@end
@protocol UILayoutSupport;
@interface UIViewController (UILayoutSupport)
@property(nonatomic, readonly, strong) id<UILayoutSupport> topLayoutGuide, bottomLayoutGuide;
@end
NS_ASSUME_NONNULL_END
