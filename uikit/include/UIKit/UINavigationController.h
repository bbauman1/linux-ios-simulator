#pragma once
#import <UIKit/UIPresentationController.h>
#import <UIKit/UIControl.h>
#import <UIKit/UIImage.h>
#import <UIKit/UIBarItem.h>
#import <UIKit/UIOrientation.h>
NS_ASSUME_NONNULL_BEGIN
@class UIDeferredMenuElement;
@class UIBarButtonItemGroup;
typedef NS_ENUM(NSInteger, UIBarButtonItemStyle) { UIBarButtonItemStylePlain = 0, UIBarButtonItemStyleDone = 2, UIBarButtonItemStyleProminent = 2 };
typedef NS_ENUM(NSInteger, UIBarButtonSystemItem) {
  UIBarButtonSystemItemDone, UIBarButtonSystemItemCancel, UIBarButtonSystemItemEdit, UIBarButtonSystemItemSave, UIBarButtonSystemItemAdd,
  UIBarButtonSystemItemFlexibleSpace, UIBarButtonSystemItemFixedSpace, UIBarButtonSystemItemCompose, UIBarButtonSystemItemReply,
  UIBarButtonSystemItemAction, UIBarButtonSystemItemOrganize, UIBarButtonSystemItemBookmarks, UIBarButtonSystemItemSearch,
  UIBarButtonSystemItemRefresh, UIBarButtonSystemItemStop, UIBarButtonSystemItemCamera, UIBarButtonSystemItemTrash, UIBarButtonSystemItemPlay,
  UIBarButtonSystemItemPause, UIBarButtonSystemItemRewind, UIBarButtonSystemItemFastForward, UIBarButtonSystemItemUndo, UIBarButtonSystemItemRedo,
  UIBarButtonSystemItemPageCurl = 23, UIBarButtonSystemItemClose = 24,
  // Numbers that Apple doesn't list, but apps use for arrows above the keyboard. Swift on Linux knows only listed numbers.
  UIBarButtonSystemItemSimBack = 101, UIBarButtonSystemItemSimForward, UIBarButtonSystemItemSimUp, UIBarButtonSystemItemSimDown,
  UIBarButtonSystemItemSimLeft, UIBarButtonSystemItemSimRight,
};
/// A number, a text or a dot at the corner of a bar button. Colors and font that are nil are the system's.
@interface UIBarButtonItemBadge : NSObject <NSCopying>
+ (instancetype)badgeWithCount:(NSUInteger)count;
+ (instancetype)badgeWithString:(NSString *)string;
+ (instancetype)indicatorBadge;
@property(nullable, nonatomic, readonly, copy) NSString *stringValue;
@property(nullable, nonatomic, copy) UIColor *foregroundColor, *backgroundColor;
@property(nullable, nonatomic, copy) UIFont *font;
@end
@class UIBarButtonItemGroup;
@interface UIBarButtonItem : UIBarItem <UIPopoverPresentationControllerSourceItem>
- (CGRect)simPlaceIn:(UIView *)view NS_SWIFT_NAME(_place(in:));
- (instancetype)init NS_DESIGNATED_INITIALIZER;
- (nullable instancetype)initWithCoder:(NSCoder *)coder NS_DESIGNATED_INITIALIZER;
- (instancetype)initWithTitle:(nullable NSString *)title style:(UIBarButtonItemStyle)style target:(nullable id)target action:(nullable SEL)action;
- (instancetype)initWithImage:(nullable UIImage *)image style:(UIBarButtonItemStyle)style target:(nullable id)target action:(nullable SEL)action;
/// The second image is for a phone on its side.
- (instancetype)initWithImage:(nullable UIImage *)image landscapeImagePhone:(nullable UIImage *)landscapeImagePhone style:(UIBarButtonItemStyle)style target:(nullable id)target action:(nullable SEL)action;
/// Shows the image, and the title in menus. With a menu and an action, the menu opens when the button is held.
- (instancetype)initWithTitle:(nullable NSString *)title image:(nullable UIImage *)image target:(nullable id)target action:(nullable SEL)action menu:(nullable UIMenu *)menu;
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
@property(nullable, nonatomic, copy) NSString *identifier;
/// On iOS 26 and later: whether the button may be in one piece of glass with its neighbours, YES unless set, and whether it has no glass at all.
@property(nonatomic) BOOL sharesBackground, hidesSharedBackground;
@property(nullable, nonatomic, strong) UIColor *tintColor;
/// Kept for the app; these change nothing on screen, and the button is as wide as its title.
@property(nonatomic, getter=isSelected) BOOL selected;
@property(nonatomic) BOOL changesSelectionAsPrimaryAction;
@property(nullable, nonatomic, copy) NSSet<NSString *> *possibleTitles;
@property(nullable, nonatomic, copy) UIBarButtonItemBadge *badge;
@property(nonatomic) UIContextMenuConfigurationElementOrder preferredMenuElementOrder;
/// Kept for the app. Since iOS 7 the images are the app's business, and buttons stay where the bar puts them.
- (void)setBackgroundImage:(nullable UIImage *)backgroundImage forState:(UIControlState)state barMetrics:(UIBarMetrics)barMetrics;
- (nullable UIImage *)backgroundImageForState:(UIControlState)state barMetrics:(UIBarMetrics)barMetrics;
- (void)setBackButtonBackgroundImage:(nullable UIImage *)backgroundImage forState:(UIControlState)state barMetrics:(UIBarMetrics)barMetrics;
- (nullable UIImage *)backButtonBackgroundImageForState:(UIControlState)state barMetrics:(UIBarMetrics)barMetrics;
- (void)setTitlePositionAdjustment:(UIOffset)adjustment forBarMetrics:(UIBarMetrics)barMetrics NS_SWIFT_NAME(setTitlePositionAdjustment(_:for:));
- (UIOffset)titlePositionAdjustmentForBarMetrics:(UIBarMetrics)barMetrics NS_SWIFT_NAME(titlePositionAdjustment(for:));
- (void)setBackButtonBackgroundVerticalPositionAdjustment:(CGFloat)adjustment forBarMetrics:(UIBarMetrics)barMetrics NS_SWIFT_NAME(setBackButtonBackgroundVerticalPositionAdjustment(_:for:));
- (CGFloat)backButtonBackgroundVerticalPositionAdjustmentForBarMetrics:(UIBarMetrics)barMetrics NS_SWIFT_NAME(backButtonBackgroundVerticalPositionAdjustment(for:));
- (void)setBackButtonTitlePositionAdjustment:(UIOffset)adjustment forBarMetrics:(UIBarMetrics)barMetrics NS_SWIFT_NAME(setBackButtonTitlePositionAdjustment(_:for:));
- (UIOffset)backButtonTitlePositionAdjustmentForBarMetrics:(UIBarMetrics)barMetrics NS_SWIFT_NAME(backButtonTitlePositionAdjustment(for:));
- (void)setBackgroundVerticalPositionAdjustment:(CGFloat)adjustment forBarMetrics:(UIBarMetrics)barMetrics NS_SWIFT_NAME(setBackgroundVerticalPositionAdjustment(_:for:));
- (CGFloat)backgroundVerticalPositionAdjustmentForBarMetrics:(UIBarMetrics)barMetrics NS_SWIFT_NAME(backgroundVerticalPositionAdjustment(for:));
/// A group with only this button in it.
- (UIBarButtonItemGroup *)creatingFixedGroup;
- (UIBarButtonItemGroup *)creatingMovableGroupWithCustomizationIdentifier:(NSString *)customizationIdentifier NS_SWIFT_NAME(creatingMovableGroup(customizationIdentifier:));
- (UIBarButtonItemGroup *)creatingOptionalGroupWithCustomizationIdentifier:(NSString *)customizationIdentifier inDefaultCustomization:(BOOL)inDefaultCustomization NS_SWIFT_NAME(creatingOptionalGroup(customizationIdentifier:isInDefaultCustomization:));
/// What stands for the button in a menu.
@property(nullable, nonatomic, copy) UIMenuElement *menuRepresentation;
@end
/// Buttons that belong together.
@interface UIBarButtonItemGroup : NSObject
- (instancetype)initWithBarButtonItems:(NSArray<UIBarButtonItem *> *)barButtonItems representativeItem:(nullable UIBarButtonItem *)representativeItem;
+ (UIBarButtonItemGroup *)fixedGroupWithRepresentativeItem:(nullable UIBarButtonItem *)representativeItem items:(NSArray<UIBarButtonItem *> *)items NS_SWIFT_NAME(fixedGroup(representativeItem:items:));
+ (UIBarButtonItemGroup *)movableGroupWithCustomizationIdentifier:(NSString *)customizationIdentifier representativeItem:(nullable UIBarButtonItem *)representativeItem items:(NSArray<UIBarButtonItem *> *)items NS_SWIFT_NAME(movableGroup(customizationIdentifier:representativeItem:items:));
+ (UIBarButtonItemGroup *)optionalGroupWithCustomizationIdentifier:(NSString *)customizationIdentifier inDefaultCustomization:(BOOL)inDefaultCustomization representativeItem:(nullable UIBarButtonItem *)representativeItem items:(NSArray<UIBarButtonItem *> *)items NS_SWIFT_NAME(optionalGroup(customizationIdentifier:isInDefaultCustomization:representativeItem:items:));
@property(nonatomic, copy) NSArray<UIBarButtonItem *> *barButtonItems;
@property(nullable, nonatomic, strong) UIBarButtonItem *representativeItem;
@property(nonatomic) BOOL alwaysAvailable;
@property(nonatomic, getter=isHidden) BOOL hidden;
@end
typedef NS_ENUM(NSInteger, UINavigationItemBackButtonDisplayMode) { UINavigationItemBackButtonDisplayModeDefault, UINavigationItemBackButtonDisplayModeGeneric, UINavigationItemBackButtonDisplayModeMinimal };
typedef NS_ENUM(NSInteger, UINavigationItemStyle) { UINavigationItemStyleNavigator, UINavigationItemStyleBrowser, UINavigationItemStyleEditor };

typedef NS_ENUM(NSInteger, UINavigationItemLargeTitleDisplayMode) {
  UINavigationItemLargeTitleDisplayModeAutomatic, UINavigationItemLargeTitleDisplayModeAlways, UINavigationItemLargeTitleDisplayModeNever,
  /// A small title in the middle of the bar. Ours is there without a large one too, so it looks like never.
  UINavigationItemLargeTitleDisplayModeInline,
};
typedef NS_ENUM(NSInteger, UINavigationItemSearchBarPlacement) {
  UINavigationItemSearchBarPlacementAutomatic, UINavigationItemSearchBarPlacementInline, UINavigationItemSearchBarPlacementStacked,
  UINavigationItemSearchBarPlacementIntegrated, UINavigationItemSearchBarPlacementIntegratedCentered, UINavigationItemSearchBarPlacementIntegratedButton,
};
@class UIDocumentProperties, UIActivityViewController, UINavigationItem, UIDeferredMenuElement;
@protocol UIDragSession;
@protocol UINavigationItemRenameDelegate <NSObject>
- (void)navigationItem:(UINavigationItem *)navigationItem didEndRenamingWithTitle:(NSString *)title NS_SWIFT_NAME(navigationItem(_:didEndRenamingWith:));
@optional
- (BOOL)navigationItemShouldBeginRenaming:(UINavigationItem *)navigationItem;
- (NSString *)navigationItem:(UINavigationItem *)navigationItem willBeginRenamingWithSuggestedTitle:(NSString *)title selectedRange:(inout NSRange *)selectedRange NS_SWIFT_NAME(navigationItem(_:willBeginRenamingWith:selectedRange:));
- (BOOL)navigationItem:(UINavigationItem *)navigationItem shouldEndRenamingWithTitle:(NSString *)title NS_SWIFT_NAME(navigationItem(_:shouldEndRenamingWith:));
@end
@interface UIDocumentProperties : NSObject
- (instancetype)initWithURL:(NSURL *)url;
@property(nullable, nonatomic, copy) UIActivityViewController *(^activityViewControllerProvider)(void);
/// Kept for the app; the title can't be dragged.
@property(nullable, nonatomic, copy) NSArray *(^dragItemsProvider)(id<UIDragSession> session);
@property(nonatomic) BOOL wantsIconRepresentation;
@end
typedef NS_ENUM(NSInteger, UINavigationItemTitleAlignment) { UINavigationItemTitleAlignmentAutomatic, UINavigationItemTitleAlignmentLeading, UINavigationItemTitleAlignmentCenter };
typedef NS_ENUM(NSInteger, UIBarMinimizationBehavior) { UIBarMinimizationBehaviorAutomatic, UIBarMinimizationBehaviorNever, UIBarMinimizationBehaviorOnScrollDown, UIBarMinimizationBehaviorOnScrollUp };
typedef NS_ENUM(NSInteger, UIBarMinimizationRestorationBehavior) { UIBarMinimizationRestorationBehaviorAutomatic, UIBarMinimizationRestorationBehaviorAtScrollEdge };
typedef NS_ENUM(NSInteger, UIBarMinimizationSafeAreaAdjustment) { UIBarMinimizationSafeAreaAdjustmentAutomatic, UIBarMinimizationSafeAreaAdjustmentEnabled, UIBarMinimizationSafeAreaAdjustmentDisabled };
/// How a navigation bar gets out of the way while its page scrolls. Swift has a struct of this name.
NS_SWIFT_NAME(_UIBarMinimization) @interface UIBarMinimization : NSObject <NSCopying>
@property(nonatomic) UIBarMinimizationBehavior minimizationBehavior;
@property(nonatomic) UIBarMinimizationRestorationBehavior restorationBehavior;
@property(nonatomic) UIBarMinimizationSafeAreaAdjustment safeAreaAdjustment;
@end
@interface UINavigationItem : NSObject
/// Kept.
@property(nonatomic) BOOL searchBarPlacementAllowsToolbarIntegration, searchBarPlacementAllowsExternalIntegration;
@property(nonatomic) UINavigationItemTitleAlignment titleAlignment;
/// The button of the menu for what doesn't fit. Our bars have no such menu.
@property(nullable, nonatomic, readonly) id<UIPopoverPresentationControllerSourceItem> overflowPresentationSource;
- (instancetype)initWithTitle:(NSString *)title;
@property(nullable, nonatomic, copy) NSString *title, *backButtonTitle;
@property(nullable, nonatomic, strong) UIView *titleView;
/// The words of the large title, if they aren't those of `title`.
@property(nullable, nonatomic, copy) NSString *largeTitle;
/// Small text under the title. The large title shows `largeSubtitle`, and `subtitle` if there is none. A view stands in for the text.
/// The sizes are not measured yet.
@property(nullable, nonatomic, copy) NSString *subtitle, *largeSubtitle;
@property(nullable, nonatomic, strong) UIView *subtitleView, *largeSubtitleView;
/// These win over the plain ones.
@property(nullable, nonatomic, copy) NSAttributedString *attributedTitle NS_SWIFT_NAME(_attributedTitle);
@property(nullable, nonatomic, copy) NSAttributedString *attributedSubtitle NS_SWIFT_NAME(_attributedSubtitle);
@property(nullable, nonatomic, copy) NSAttributedString *largeAttributedSubtitle NS_SWIFT_NAME(_largeAttributedSubtitle);
/// Where the search field goes in a toolbar. The field takes all the room that the other buttons leave.
@property(nonatomic, readonly) UIBarButtonItem *searchBarPlacementBarButtonItem;
@property(nullable, nonatomic, strong) UIBarButtonItem *backBarButtonItem, *leftBarButtonItem, *rightBarButtonItem;
@property(nullable, nonatomic, copy) NSArray<UIBarButtonItem *> *leftBarButtonItems, *rightBarButtonItems;
@property(nonatomic) BOOL hidesBackButton, leftItemsSupplementBackButton;
- (void)setHidesBackButton:(BOOL)hides animated:(BOOL)animated;
/// How this page's title is shown on the back button of the next one.
@property(nonatomic) UINavigationItemBackButtonDisplayMode backButtonDisplayMode;
/// Runs in place of going back, and shows a back button on a first page too.
@property(nullable, nonatomic, copy) UIAction *backAction;
/// The other names of the left and right buttons, in reading order. Groups in the middle show on wide screens only, as on an iPhone.
@property(nonatomic, copy) NSArray<UIBarButtonItemGroup *> *leadingItemGroups, *trailingItemGroups, *centerItemGroups;
@property(nullable, nonatomic, strong) UIBarButtonItemGroup *pinnedTrailingGroup;
@property(nonatomic) UINavigationItemStyle style;
/// More for the menu at the end of the bar, on wide screens.
@property(nullable, nonatomic, copy) UIDeferredMenuElement *additionalOverflowItems;
/// Automatic is in the row of the buttons on an iPad, and below the titles or at the bottom of the screen on an iPhone.
@property(nonatomic) UINavigationItemSearchBarPlacement preferredSearchBarPlacement;
@property(nonatomic, readonly) UINavigationItemSearchBarPlacement searchBarPlacement;
/// Kept: people can't rearrange the buttons.
@property(nullable, nonatomic, copy) NSString *customizationIdentifier;
/// A line of small text above the title, which makes the bar taller.
@property(nullable, nonatomic, copy) NSString *prompt;
/// Opens from the title. The suggested actions are renaming, for an item with a rename delegate, and duplicate:, move:,
/// export: and print: where something in the responder chain has them.
@property(nullable, nonatomic, copy) UIMenu *_Nullable (^titleMenuProvider)(NSArray<UIMenuElement *> *suggestedActions);
@property(nullable, nonatomic, weak) id<UINavigationItemRenameDelegate> renameDelegate;
/// Names the document at the top of the title's menu, and shares it.
@property(nullable, nonatomic, strong) UIDocumentProperties *documentProperties;
@property(nonatomic) UINavigationItemLargeTitleDisplayMode largeTitleDisplayMode;
/// Kept: the bar stays as tall as it is while the page scrolls. iOS 27
@property(nonatomic, copy) UIBarMinimization *navigationBarMinimization NS_SWIFT_NAME(_navigationBarMinimization);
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
- (UIBarPosition)positionForBar:(id<UIBarPositioning>)bar NS_SWIFT_NAME(position(for:));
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
- (void)pushNavigationItem:(UINavigationItem *)item animated:(BOOL)animated NS_SWIFT_NAME(pushItem(_:animated:));
- (nullable UINavigationItem *)popNavigationItemAnimated:(BOOL)animated NS_SWIFT_NAME(popItem(animated:));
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
/// Moves the small title down by so many points. Only the default metrics count.
- (void)setTitleVerticalPositionAdjustment:(CGFloat)adjustment forBarMetrics:(UIBarMetrics)barMetrics NS_SWIFT_NAME(setTitleVerticalPositionAdjustment(_:for:));
- (CGFloat)titleVerticalPositionAdjustmentForBarMetrics:(UIBarMetrics)barMetrics NS_SWIFT_NAME(titleVerticalPositionAdjustment(for:));
@property(nullable, nonatomic, strong) UIImage *shadowImage, *backIndicatorImage, *backIndicatorTransitionMaskImage;
@end

@class UINavigationController, UIToolbar;
typedef NS_ENUM(NSInteger, UINavigationControllerOperation) { UINavigationControllerOperationNone, UINavigationControllerOperationPush, UINavigationControllerOperationPop };
@protocol UINavigationControllerDelegate <NSObject>
@optional
- (nullable id<UIViewControllerAnimatedTransitioning>)navigationController:(UINavigationController *)nav animationControllerForOperation:(UINavigationControllerOperation)operation fromViewController:(UIViewController *)from toViewController:(UIViewController *)to NS_SWIFT_NAME(navigationController(_:animationControllerFor:from:to:));
- (nullable id<UIViewControllerInteractiveTransitioning>)navigationController:(UINavigationController *)nav interactionControllerForAnimationController:(id<UIViewControllerAnimatedTransitioning>)animator NS_SWIFT_NAME(navigationController(_:interactionControllerFor:));
- (void)navigationController:(UINavigationController *)nav willShowViewController:(UIViewController *)vc animated:(BOOL)animated;
- (UIInterfaceOrientationMask)navigationControllerSupportedInterfaceOrientations:(UINavigationController *)nav NS_SWIFT_NAME(navigationControllerSupportedInterfaceOrientations(_:));
- (UIInterfaceOrientation)navigationControllerPreferredInterfaceOrientationForPresentation:(UINavigationController *)nav NS_SWIFT_NAME(navigationControllerPreferredInterfaceOrientationForPresentation(_:));
- (void)navigationController:(UINavigationController *)nav didShowViewController:(UIViewController *)vc animated:(BOOL)animated;
@end
/// How long the bars take to hide or show.
UIKIT_EXTERN const CGFloat UINavigationControllerHideShowBarDuration;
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
@property(null_unspecified, nonatomic, readonly) UIToolbar *toolbar;
@property(nonatomic, getter=isToolbarHidden) BOOL toolbarHidden;
- (void)setToolbarHidden:(BOOL)hidden animated:(BOOL)animated;
@property(nullable, nonatomic, readonly) UIGestureRecognizer *interactivePopGestureRecognizer;
/// Going back by a swipe that starts anywhere on the page. A swipe from the edge is the only one here, so this is that one.
@property(nullable, nonatomic, readonly) UIGestureRecognizer *interactiveContentPopGestureRecognizer;
/// Scrolling up hides the navigation bar and the toolbar, and scrolling down shows them.
@property(nonatomic) BOOL hidesBarsOnSwipe;
@property(nonatomic) BOOL hidesBarsOnTap;
@property(nonatomic) BOOL hidesBarsWhenKeyboardAppears;
/// Kept for the app: the screen is never short.
@property(nonatomic) BOOL hidesBarsWhenVerticallyCompact;
@property(nonatomic, readonly) UIPanGestureRecognizer *barHideOnSwipeGestureRecognizer;
@property(nonatomic, readonly) UITapGestureRecognizer *barHideOnTapGestureRecognizer;
@property(nullable, nonatomic, weak) id<UINavigationControllerDelegate> delegate;
@end
@interface UIViewController (UINavigationControllerItem)
@property(nonatomic, readonly, strong) UINavigationItem *navigationItem;
@property(nullable, nonatomic, readonly, strong) UINavigationController *navigationController;
@property(nullable, nonatomic, copy) NSArray<UIBarButtonItem *> *toolbarItems;
- (void)setToolbarItems:(nullable NSArray<UIBarButtonItem *> *)items animated:(BOOL)animated;
@end
NS_ASSUME_NONNULL_END
