#pragma once
#import <UIKit/UIViewController.h>
#import <UIKit/UIBarItem.h>
NS_ASSUME_NONNULL_BEGIN
@class UITabBar, UITabBarController;

typedef NS_ENUM(NSInteger, UITabBarItemPositioning) { UITabBarItemPositioningAutomatic, UITabBarItemPositioningFill, UITabBarItemPositioningCentered };
typedef NS_ENUM(NSInteger, UITabBarSystemItem) {
  UITabBarSystemItemMore, UITabBarSystemItemFavorites, UITabBarSystemItemFeatured, UITabBarSystemItemTopRated, UITabBarSystemItemRecents, UITabBarSystemItemContacts,
  UITabBarSystemItemHistory, UITabBarSystemItemBookmarks, UITabBarSystemItemSearch, UITabBarSystemItemDownloads, UITabBarSystemItemMostRecent, UITabBarSystemItemMostViewed,
};
@interface UITabBarItem : UIBarItem
- (instancetype)init NS_DESIGNATED_INITIALIZER;
- (nullable instancetype)initWithCoder:(NSCoder *)coder NS_DESIGNATED_INITIALIZER;
- (instancetype)initWithTitle:(nullable NSString *)title image:(nullable UIImage *)image tag:(NSInteger)tag;
- (instancetype)initWithTitle:(nullable NSString *)title image:(nullable UIImage *)image selectedImage:(nullable UIImage *)selectedImage;
- (instancetype)initWithTabBarSystemItem:(UITabBarSystemItem)item tag:(NSInteger)tag;
@property(nullable, nonatomic, strong) UIImage *selectedImage;
@property(nullable, nonatomic, copy) NSString *badgeValue;
@property(nullable, nonatomic, copy) UIColor *badgeColor;
- (void)setBadgeTextAttributes:(nullable NSDictionary<NSAttributedStringKey, id> *)textAttributes forState:(UIControlState)state;
- (nullable NSDictionary<NSAttributedStringKey, id> *)badgeTextAttributesForState:(UIControlState)state;
/// Moves the image: positive values move an edge inwards.
@property(nonatomic) UIEdgeInsets imageInsets;
/// Moves the title.
@property(nonatomic) UIOffset titlePositionAdjustment;
@end

@protocol UITabBarDelegate <NSObject>
@optional
- (void)tabBar:(UITabBar *)tabBar didSelectItem:(UITabBarItem *)item;
// Rearranging the items of a bar isn't there yet, so nothing calls these.
- (void)tabBar:(UITabBar *)tabBar willBeginCustomizingItems:(NSArray<UITabBarItem *> *)items NS_SWIFT_NAME(tabBar(_:willBeginCustomizing:));
- (void)tabBar:(UITabBar *)tabBar didBeginCustomizingItems:(NSArray<UITabBarItem *> *)items NS_SWIFT_NAME(tabBar(_:didBeginCustomizing:));
- (void)tabBar:(UITabBar *)tabBar willEndCustomizingItems:(NSArray<UITabBarItem *> *)items changed:(BOOL)changed NS_SWIFT_NAME(tabBar(_:willEndCustomizing:changed:));
- (void)tabBar:(UITabBar *)tabBar didEndCustomizingItems:(NSArray<UITabBarItem *> *)items changed:(BOOL)changed NS_SWIFT_NAME(tabBar(_:didEndCustomizing:changed:));
@end
@interface UITabBar : UIView
@property(nullable, nonatomic, weak) id<UITabBarDelegate> delegate;
@property(nullable, nonatomic, copy) NSArray<UITabBarItem *> *items;
- (void)setItems:(nullable NSArray<UITabBarItem *> *)items animated:(BOOL)animated;
@property(nullable, nonatomic, weak) UITabBarItem *selectedItem;
@property(nullable, nonatomic, strong) UIColor *barTintColor;
@property(nullable, nonatomic, copy) UIColor *unselectedItemTintColor;
/// Kept. A bar is see-through or not by its colours.
@property(nonatomic, getter=isTranslucent) BOOL translucent;
/// An empty image takes the background or the line away.
@property(nullable, nonatomic, strong) UIImage *backgroundImage, *shadowImage;
/// Behind the selected tab, on iOS 18.
@property(nullable, nonatomic, strong) UIImage *selectionIndicatorImage;
/// Kept: the look of a bar follows light and dark mode, and a phone's tabs always fill it.
@property(nonatomic) UIBarStyle barStyle;
@property(nonatomic) UITabBarItemPositioning itemPositioning;
@property(nonatomic) CGFloat itemWidth, itemSpacing;
@end

typedef NS_ENUM(NSInteger, UITabBarMinimizeBehavior) { UITabBarMinimizeBehaviorAutomatic, UITabBarMinimizeBehaviorNever, UITabBarMinimizeBehaviorOnScrollDown, UITabBarMinimizeBehaviorOnScrollUp };
@class UITab, UITabGroup;
typedef NS_ENUM(NSInteger, UITabPlacement) { UITabPlacementAutomatic, UITabPlacementDefault, UITabPlacementOptional, UITabPlacementMovable, UITabPlacementPinned, UITabPlacementFixed, UITabPlacementSidebarOnly };
typedef UIViewController *_Nonnull (^UITabViewControllerProvider)(UITab *tab);
/// One tab of a tab bar controller. Its page is made when the tab is added.
@interface UITab : NSObject
- (instancetype)initWithTitle:(NSString *)title image:(nullable UIImage *)image identifier:(NSString *)identifier viewControllerProvider:(nullable UITabViewControllerProvider)provider;
@property(nonatomic, copy) NSString *title;
@property(nullable, nonatomic, strong) UIImage *image;
@property(nonatomic, readonly) NSString *identifier;
@property(nullable, nonatomic, copy) NSString *badgeValue;
@property(nullable, nonatomic, readonly) UIViewController *viewController;
@property(nullable, nonatomic, readonly, weak) UITabBarController *tabBarController;
@property(nonatomic, getter=isEnabled) BOOL enabled;
/// A hidden tab is left out of the bar.
@property(nonatomic, getter=isHidden) BOOL hidden;
@property(nullable, nonatomic, readonly, weak) UITabGroup *parent;
@property(nullable, nonatomic, strong) id userInfo;
/// Kept.
@property(nullable, nonatomic, copy) NSString *subtitle;
@property(nonatomic) UITabPlacement preferredPlacement;
@property(nonatomic) BOOL allowsHiding;
@end
/// Tabs that belong together. In a bar the group is one tab, which shows its own page, or else the selected child's.
@interface UITabGroup : UITab
- (instancetype)initWithTitle:(NSString *)title image:(nullable UIImage *)image identifier:(NSString *)identifier children:(NSArray<UITab *> *)children viewControllerProvider:(nullable UITabViewControllerProvider)provider;
@property(nonatomic, copy) NSArray<UITab *> *children;
@property(nullable, nonatomic, weak) UITab *selectedChild;
@property(nullable, nonatomic, copy) NSString *defaultChildIdentifier;
/// Shows the pages of the group and its selected child, one on the other.
@property(nullable, nonatomic, strong) UINavigationController *managingNavigationController;
@property(nonatomic) BOOL allowsReordering;
- (nullable UITab *)tabForIdentifier:(NSString *)identifier;
@end
/// Keeps its own button when the bar shrinks. Has a title and an image by itself.
@interface UISearchTab : UITab
- (instancetype)initWithViewControllerProvider:(nullable UITabViewControllerProvider)provider;
/// Choosing the tab also starts a search. The tab bar stays; it does not turn into the field yet.
@property(nonatomic) BOOL automaticallyActivatesSearch;
@end
/// A view above the tab bar, or inside it while the bar is small. Shown on iOS 26 and later.
@interface UITabAccessory : NSObject
- (instancetype)initWithContentView:(UIView *)contentView;
@property(nonatomic, readonly) UIView *contentView;
@end

@protocol UITabBarControllerDelegate <NSObject>
@optional
- (BOOL)tabBarController:(UITabBarController *)tabBarController shouldSelectViewController:(UIViewController *)viewController;
- (void)tabBarController:(UITabBarController *)tabBarController didSelectViewController:(UIViewController *)viewController;
- (BOOL)tabBarController:(UITabBarController *)tabBarController shouldSelectTab:(UITab *)tab NS_SWIFT_NAME(tabBarController(_:shouldSelectTab:));
- (void)tabBarController:(UITabBarController *)tabBarController didSelectTab:(UITab *)tab previousTab:(nullable UITab *)previousTab NS_SWIFT_NAME(tabBarController(_:didSelectTab:previousTab:));
/// An animation of the app's own between two tabs, as with navigation controllers; nil for none. Asked for every change of tab.
- (nullable id<UIViewControllerAnimatedTransitioning>)tabBarController:(UITabBarController *)tabBarController animationControllerForTransitionFromViewController:(UIViewController *)fromVC toViewController:(UIViewController *)toVC NS_SWIFT_NAME(tabBarController(_:animationControllerForTransitionFrom:to:));
- (nullable id<UIViewControllerInteractiveTransitioning>)tabBarController:(UITabBarController *)tabBarController interactionControllerForAnimationController:(id<UIViewControllerAnimatedTransitioning>)animationController NS_SWIFT_NAME(tabBarController(_:interactionControllerFor:));
- (UIInterfaceOrientation)tabBarControllerPreferredInterfaceOrientationForPresentation:(UITabBarController *)tabBarController NS_SWIFT_NAME(tabBarControllerPreferredInterfaceOrientationForPresentation(_:));
- (UIInterfaceOrientationMask)tabBarControllerSupportedInterfaceOrientations:(UITabBarController *)tabBarController NS_SWIFT_NAME(tabBarControllerSupportedInterfaceOrientations(_:));
// Nor is there a More screen in which to rearrange tabs.
- (void)tabBarController:(UITabBarController *)tabBarController willBeginCustomizingViewControllers:(NSArray<__kindof UIViewController *> *)viewControllers NS_SWIFT_NAME(tabBarController(_:willBeginCustomizing:));
- (void)tabBarController:(UITabBarController *)tabBarController willEndCustomizingViewControllers:(NSArray<__kindof UIViewController *> *)viewControllers changed:(BOOL)changed NS_SWIFT_NAME(tabBarController(_:willEndCustomizing:changed:));
- (void)tabBarController:(UITabBarController *)tabBarController didEndCustomizingViewControllers:(NSArray<__kindof UIViewController *> *)viewControllers changed:(BOOL)changed NS_SWIFT_NAME(tabBarController(_:didEndCustomizing:changed:));
@end
typedef NS_ENUM(NSInteger, UITabBarControllerMode) { UITabBarControllerModeAutomatic, UITabBarControllerModeTabBar, UITabBarControllerModeTabSidebar };
/// The list of tabs beside the page, in a wide window and with `mode` `.tabSidebar`. A phone never shows it.
@interface UITabBarControllerSidebar : NSObject
@property(nonatomic, getter=isHidden) BOOL hidden;
@end
/// On a phone the fifth place opens a list of the others if there are more than five.
@interface UITabBarController : UIViewController <UITabBarDelegate>
@property(nullable, nonatomic, copy) NSArray<__kindof UIViewController *> *viewControllers;
- (void)setViewControllers:(nullable NSArray<__kindof UIViewController *> *)viewControllers animated:(BOOL)animated;
@property(nullable, nonatomic, weak) __kindof UIViewController *selectedViewController;
/// NSNotFound without tabs.
@property(nonatomic) NSUInteger selectedIndex;
@property(nonatomic, readonly) UITabBar *tabBar;
@property(nullable, nonatomic, weak) id<UITabBarControllerDelegate> delegate;
@property(nonatomic, getter=isTabBarHidden) BOOL tabBarHidden;
- (void)setTabBarHidden:(BOOL)hidden animated:(BOOL)animated;
@property(nonatomic, copy) NSArray<UITab *> *tabs;
- (void)setTabs:(NSArray<UITab *> *)tabs animated:(BOOL)animated;
@property(nullable, nonatomic, strong) UITab *selectedTab;
- (nullable UITab *)tabForIdentifier:(NSString *)identifier;
@property(nonatomic) UITabBarControllerMode mode;
@property(nonatomic, readonly) UITabBarControllerSidebar *sidebar;
/// Which tabs a phone shows, in this order. Nil shows all.
@property(nullable, nonatomic, copy) NSArray<NSString *> *compactTabIdentifiers;
/// Pages that don't fit in the bar are shown in here.
@property(nonatomic, readonly) UINavigationController *moreNavigationController;
/// Kept: tabs can't be rearranged.
@property(nullable, nonatomic, copy) NSArray<__kindof UIViewController *> *customizableViewControllers;
/// Has an effect on iOS 26 and later.
@property(nonatomic) UITabBarMinimizeBehavior tabBarMinimizeBehavior;
@property(nullable, nonatomic, strong) UITabAccessory *bottomAccessory;
- (void)setBottomAccessory:(nullable UITabAccessory *)accessory animated:(BOOL)animated;
@end
@interface UIViewController (UITabBarControllerItem)
@property(null_resettable, nonatomic, strong) UITabBarItem *tabBarItem;
@property(nullable, nonatomic, readonly, strong) UITabBarController *tabBarController;
/// The tab that shows this controller or one around it.
@property(nullable, nonatomic, readonly, strong) UITab *tab;
@end
NS_ASSUME_NONNULL_END
