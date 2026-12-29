#pragma once
#import <UIKit/UIView.h>
NS_ASSUME_NONNULL_BEGIN
typedef NS_ENUM(NSInteger, UIModalPresentationStyle) {
  UIModalPresentationFullScreen, UIModalPresentationPageSheet, UIModalPresentationFormSheet, UIModalPresentationCurrentContext, UIModalPresentationCustom,
  UIModalPresentationOverFullScreen, UIModalPresentationOverCurrentContext, UIModalPresentationPopover, UIModalPresentationNone = -1, UIModalPresentationAutomatic = -2,
};
typedef NS_ENUM(NSInteger, UIModalTransitionStyle) { UIModalTransitionStyleCoverVertical, UIModalTransitionStyleFlipHorizontal, UIModalTransitionStyleCrossDissolve, UIModalTransitionStylePartialCurl };
@interface UIViewController : UIResponder <NSCoding, UITraitEnvironment>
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
- (void)viewWillAppear:(BOOL)animated;
- (void)viewDidAppear:(BOOL)animated;
- (void)viewWillDisappear:(BOOL)animated;
- (void)viewDidDisappear:(BOOL)animated;
- (void)viewWillLayoutSubviews;
- (void)viewDidLayoutSubviews;
- (void)viewSafeAreaInsetsDidChange;
@property(nonatomic) UIEdgeInsets additionalSafeAreaInsets;
/// For popovers, previews and containers.
@property(nonatomic) CGSize preferredContentSize;
/// The tab bar slides away while this controller, or one pushed after it, is on top.
@property(nonatomic) BOOL hidesBottomBarWhenPushed;
@property(nullable, nonatomic, weak, readonly) UIViewController *parentViewController;
@property(nonatomic, readonly) NSArray<__kindof UIViewController *> *childViewControllers;
/// Full screen, sheets (full height only) and alerts. Popovers are shown as sheets, as on an iPhone.
@property(nonatomic) UIModalPresentationStyle modalPresentationStyle;
@property(nonatomic) UIModalTransitionStyle modalTransitionStyle;
/// YES stops a sheet from being dragged away.
@property(nonatomic, getter=isModalInPresentation) BOOL modalInPresentation;
- (void)addChildViewController:(UIViewController *)child;
- (void)removeFromParentViewController;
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
