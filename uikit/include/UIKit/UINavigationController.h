#pragma once
#import <UIKit/UIPresentationController.h>
#import <UIKit/UIControl.h>
#import <UIKit/UIImage.h>
#import <UIKit/UIBarItem.h>
#import <UIKit/UIOrientation.h>
NS_ASSUME_NONNULL_BEGIN
typedef NS_ENUM(NSInteger, UIBarButtonItemStyle) { UIBarButtonItemStylePlain = 0, UIBarButtonItemStyleDone = 2, UIBarButtonItemStyleProminent = 2 };
typedef NS_ENUM(NSInteger, UIBarButtonSystemItem) {
  UIBarButtonSystemItemDone, UIBarButtonSystemItemCancel, UIBarButtonSystemItemEdit, UIBarButtonSystemItemSave, UIBarButtonSystemItemAdd,
  UIBarButtonSystemItemFlexibleSpace, UIBarButtonSystemItemFixedSpace, UIBarButtonSystemItemCompose, UIBarButtonSystemItemReply,
  UIBarButtonSystemItemAction, UIBarButtonSystemItemOrganize, UIBarButtonSystemItemBookmarks, UIBarButtonSystemItemSearch,
  UIBarButtonSystemItemRefresh, UIBarButtonSystemItemStop, UIBarButtonSystemItemCamera, UIBarButtonSystemItemTrash, UIBarButtonSystemItemPlay,
  UIBarButtonSystemItemPause, UIBarButtonSystemItemRewind, UIBarButtonSystemItemFastForward, UIBarButtonSystemItemUndo, UIBarButtonSystemItemRedo,
  UIBarButtonSystemItemClose = 24,
};
@interface UIBarButtonItem : UIBarItem <UIPopoverPresentationControllerSourceItem>
- (instancetype)initWithTitle:(nullable NSString *)title style:(UIBarButtonItemStyle)style target:(nullable id)target action:(nullable SEL)action;
- (instancetype)initWithImage:(nullable UIImage *)image style:(UIBarButtonItemStyle)style target:(nullable id)target action:(nullable SEL)action;
- (instancetype)initWithBarButtonSystemItem:(UIBarButtonSystemItem)item target:(nullable id)target action:(nullable SEL)action;
- (instancetype)initWithBarButtonSystemItem:(UIBarButtonSystemItem)item primaryAction:(nullable UIAction *)action;
- (instancetype)initWithPrimaryAction:(nullable UIAction *)action;
- (instancetype)initWithCustomView:(UIView *)view;
- (instancetype)initWithTitle:(nullable NSString *)title menu:(nullable UIMenu *)menu;
- (instancetype)initWithImage:(nullable UIImage *)image menu:(nullable UIMenu *)menu;
- (instancetype)initWithPrimaryAction:(nullable UIAction *)action menu:(nullable UIMenu *)menu;
- (instancetype)initWithBarButtonSystemItem:(UIBarButtonSystemItem)item menu:(nullable UIMenu *)menu;
+ (instancetype)flexibleSpaceItem;
+ (instancetype)fixedSpaceItemOfWidth:(CGFloat)width;
/// Splits the glass of the buttons around it.
+ (instancetype)fixedSpaceItem;
/// Opens on a tap, or when held if the item also has an action.
@property(nullable, nonatomic, copy) UIMenu *menu;
@property(nonatomic) UIBarButtonItemStyle style;
@property(nullable, nonatomic, weak) id target;
@property(nullable, nonatomic) SEL action;
@property(nullable, nonatomic, copy) UIAction *primaryAction;
@property(nullable, nonatomic, strong) UIView *customView;
@property(nonatomic, getter=isHidden) BOOL hidden;
@property(nonatomic) CGFloat width;
@property(nullable, nonatomic, strong) UIColor *tintColor;
@end

typedef NS_ENUM(NSInteger, UINavigationItemLargeTitleDisplayMode) {
  UINavigationItemLargeTitleDisplayModeAutomatic, UINavigationItemLargeTitleDisplayModeAlways, UINavigationItemLargeTitleDisplayModeNever,
};
@interface UINavigationItem : NSObject
- (instancetype)initWithTitle:(NSString *)title;
@property(nullable, nonatomic, copy) NSString *title, *backButtonTitle;
@property(nullable, nonatomic, strong) UIView *titleView;
@property(nullable, nonatomic, strong) UIBarButtonItem *backBarButtonItem, *leftBarButtonItem, *rightBarButtonItem;
@property(nullable, nonatomic, copy) NSArray<UIBarButtonItem *> *leftBarButtonItems, *rightBarButtonItems;
@property(nonatomic) BOOL hidesBackButton, leftItemsSupplementBackButton;
@property(nonatomic) UINavigationItemLargeTitleDisplayMode largeTitleDisplayMode;
- (void)setLeftBarButtonItem:(nullable UIBarButtonItem *)item animated:(BOOL)animated;
- (void)setLeftBarButtonItems:(nullable NSArray<UIBarButtonItem *> *)items animated:(BOOL)animated;
- (void)setRightBarButtonItems:(nullable NSArray<UIBarButtonItem *> *)items animated:(BOOL)animated;
- (void)setRightBarButtonItem:(nullable UIBarButtonItem *)item animated:(BOOL)animated;
@end

typedef NS_ENUM(NSInteger, UIBarPosition) { UIBarPositionAny, UIBarPositionBottom, UIBarPositionTop, UIBarPositionTopAttached };
@protocol UIBarPositioning <NSObject>
@property(nonatomic, readonly) UIBarPosition barPosition;
@end
@protocol UIBarPositioningDelegate <NSObject>
@optional
- (UIBarPosition)positionForBar:(id<UIBarPositioning>)bar;
@end
@class UINavigationBar;
/// Asked only by a bar that belongs to no navigation controller.
@protocol UINavigationBarDelegate <UIBarPositioningDelegate>
@optional
- (BOOL)navigationBar:(UINavigationBar *)navigationBar shouldPushItem:(UINavigationItem *)item;
- (void)navigationBar:(UINavigationBar *)navigationBar didPushItem:(UINavigationItem *)item;
- (BOOL)navigationBar:(UINavigationBar *)navigationBar shouldPopItem:(UINavigationItem *)item;
- (void)navigationBar:(UINavigationBar *)navigationBar didPopItem:(UINavigationItem *)item;
@end
@interface UINavigationBar : UIView <UIBarPositioning>
@property(nullable, nonatomic, weak) id<UINavigationBarDelegate> delegate;
- (void)pushNavigationItem:(UINavigationItem *)item animated:(BOOL)animated;
- (nullable UINavigationItem *)popNavigationItemAnimated:(BOOL)animated;
- (void)setItems:(nullable NSArray<UINavigationItem *> *)items animated:(BOOL)animated;
@property(nonatomic) BOOL prefersLargeTitles;
@property(nullable, nonatomic, readonly) UINavigationItem *topItem, *backItem;
@property(nullable, nonatomic, copy) NSArray<UINavigationItem *> *items;
@property(nullable, nonatomic, copy) NSDictionary<NSAttributedStringKey, id> *titleTextAttributes, *largeTitleTextAttributes;
/// Colours the bar behind the status bar too.
@property(nullable, nonatomic, strong) UIColor *barTintColor;
/// The black styles turn the bar dark and its titles white.
@property(nonatomic) UIBarStyle barStyle;
/// Kept. A bar is see-through or not by its colours.
@property(nonatomic, getter=isTranslucent) BOOL translucent;
/// An empty image takes the background away. One image is used for all metrics.
- (void)setBackgroundImage:(nullable UIImage *)image forBarMetrics:(UIBarMetrics)metrics;
- (void)setBackgroundImage:(nullable UIImage *)image forBarPosition:(UIBarPosition)position barMetrics:(UIBarMetrics)metrics;
- (nullable UIImage *)backgroundImageForBarMetrics:(UIBarMetrics)metrics;
@property(nullable, nonatomic, strong) UIImage *shadowImage, *backIndicatorImage, *backIndicatorTransitionMaskImage;
@end

@class UINavigationController, UIToolbar;
typedef NS_ENUM(NSInteger, UINavigationControllerOperation) { UINavigationControllerOperationNone, UINavigationControllerOperationPush, UINavigationControllerOperationPop };
@protocol UINavigationControllerDelegate <NSObject>
@optional
- (nullable id<UIViewControllerAnimatedTransitioning>)navigationController:(UINavigationController *)nav animationControllerForOperation:(UINavigationControllerOperation)operation fromViewController:(UIViewController *)from toViewController:(UIViewController *)to NS_SWIFT_NAME(navigationController(_:animationControllerFor:from:to:));
- (nullable id<UIViewControllerInteractiveTransitioning>)navigationController:(UINavigationController *)nav interactionControllerForAnimationController:(id<UIViewControllerAnimatedTransitioning>)animator NS_SWIFT_NAME(navigationController(_:interactionControllerFor:));
- (void)navigationController:(UINavigationController *)nav willShowViewController:(UIViewController *)vc animated:(BOOL)animated;
- (void)navigationController:(UINavigationController *)nav didShowViewController:(UIViewController *)vc animated:(BOOL)animated;
@end
@interface UINavigationController : UIViewController
- (instancetype)initWithRootViewController:(UIViewController *)root;
- (instancetype)initWithNavigationBarClass:(nullable Class)navigationBarClass toolbarClass:(nullable Class)toolbarClass;
- (void)pushViewController:(UIViewController *)vc animated:(BOOL)animated;
- (nullable UIViewController *)popViewControllerAnimated:(BOOL)animated;
- (nullable NSArray<__kindof UIViewController *> *)popToViewController:(UIViewController *)vc animated:(BOOL)animated;
- (nullable NSArray<__kindof UIViewController *> *)popToRootViewControllerAnimated:(BOOL)animated;
- (void)setViewControllers:(NSArray<UIViewController *> *)vcs animated:(BOOL)animated;
@property(nonatomic, copy) NSArray<__kindof UIViewController *> *viewControllers;
@property(nullable, nonatomic, readonly, strong) UIViewController *topViewController, *visibleViewController;
@property(nonatomic, readonly) UINavigationBar *navigationBar;
@property(nonatomic, getter=isNavigationBarHidden) BOOL navigationBarHidden;
- (void)setNavigationBarHidden:(BOOL)hidden animated:(BOOL)animated;
/// The bar at the bottom, with the shown controller's `toolbarItems`. Hidden until asked for.
@property(nonatomic, readonly) UIToolbar *toolbar;
@property(nonatomic, getter=isToolbarHidden) BOOL toolbarHidden;
- (void)setToolbarHidden:(BOOL)hidden animated:(BOOL)animated;
@property(nullable, nonatomic, readonly) UIGestureRecognizer *interactivePopGestureRecognizer;
@property(nullable, nonatomic, weak) id<UINavigationControllerDelegate> delegate;
@end
@interface UIViewController (UINavigationControllerItem)
@property(nonatomic, readonly, strong) UINavigationItem *navigationItem;
@property(nullable, nonatomic, readonly, strong) UINavigationController *navigationController;
@property(nullable, nonatomic, copy) NSArray<UIBarButtonItem *> *toolbarItems;
- (void)setToolbarItems:(nullable NSArray<UIBarButtonItem *> *)items animated:(BOOL)animated;
@end
NS_ASSUME_NONNULL_END
