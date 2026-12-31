#pragma once
#import <UIKit/UIViewController.h>
#import <UIKit/UIBarItem.h>
NS_ASSUME_NONNULL_BEGIN
@class UITabBar, UITabBarController, UIAction, UIMenuElement, UIDeferredMenuElement, UICellAccessory, UIBackgroundConfiguration, UIListContentConfiguration, UICellConfigurationState, UIContextMenuConfiguration, UILayoutGuide;
@protocol UIContentConfiguration;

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
@interface UITab : NSObject <UIPopoverPresentationControllerSourceItem>
- (CGRect)simPlaceIn:(UIView *)view NS_SWIFT_NAME(_place(in:));
- (instancetype)initWithTitle:(NSString *)title image:(nullable UIImage *)image identifier:(NSString *)identifier viewControllerProvider:(nullable UITabViewControllerProvider)provider;
@property(nonatomic, copy) NSString *title;
@property(nullable, nonatomic, strong) UIImage *image;
@property(nullable, nonatomic, strong) UIImage *selectedImage;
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
/// Where a wide window shows the tab: always in the sidebar, and in the bar by its placement. Tabs inside a group are only in the sidebar so far.
@property(nonatomic) UITabPlacement preferredPlacement;
/// Kept: people can't hide tabs yet.
@property(nonatomic) BOOL allowsHiding;
/// Hides the tab at first.
@property(nonatomic, getter=isHiddenByDefault) BOOL hiddenByDefault;
/// The bar or the sidebar has a place for the tab.
@property(nonatomic, readonly) BOOL hasVisiblePlacement;
/// The nearest group around it with a navigation controller of its own.
@property(nullable, nonatomic, readonly, weak) UITabGroup *managingTabGroup;
@end
typedef NS_ENUM(NSUInteger, UITabGroupSidebarAppearance) { UITabGroupSidebarAppearanceAutomatic, UITabGroupSidebarAppearanceInline, UITabGroupSidebarAppearanceRootSection };
/// Tabs that belong together. In a bar the group is one tab, which shows its own page, or else the selected child's.
@interface UITabGroup : UITab
- (instancetype)initWithTitle:(NSString *)title image:(nullable UIImage *)image identifier:(NSString *)identifier children:(NSArray<UITab *> *)children viewControllerProvider:(nullable UITabViewControllerProvider)provider;
@property(nonatomic, copy) NSArray<UITab *> *children;
@property(nullable, nonatomic, weak) UITab *selectedChild;
@property(nullable, nonatomic, copy) NSString *defaultChildIdentifier;
/// Shows the pages of the group and its selected child, one on the other.
@property(nullable, nonatomic, strong) UINavigationController *managingNavigationController;
/// Kept: people can't move tabs yet.
@property(nonatomic) BOOL allowsReordering;
/// The order of the children in the sidebar. Those it doesn't name come last.
@property(nonatomic, copy) NSArray<NSString *> *displayOrderIdentifiers;
@property(nonatomic, readonly) NSArray<UITab *> *displayOrder;
/// Below the tabs of the group.
@property(nonatomic, copy) NSArray<UIAction *> *sidebarActions;
/// A section with a title, or only the children among the group's neighbours.
@property(nonatomic) UITabGroupSidebarAppearance sidebarAppearance;
@property(nonatomic, getter=isCollapsedByDefault) BOOL collapsedByDefault;
/// A tap on the title chooses the group itself. Its arrow still folds it.
@property(nonatomic, getter=isSidebarDestination) BOOL sidebarDestination;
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
- (NSArray<UIViewController *> *)tabBarController:(UITabBarController *)tabBarController displayedViewControllersForTab:(UITab *)tab proposedViewControllers:(NSArray<UIViewController *> *)proposedViewControllers NS_SWIFT_NAME(tabBarController(_:displayedViewControllersFor:proposedViewControllers:));
// People can't rearrange or hide tabs yet, so nothing calls these.
- (void)tabBarControllerWillBeginEditing:(UITabBarController *)tabBarController NS_SWIFT_NAME(tabBarControllerWillBeginEditing(_:));
- (void)tabBarControllerDidEndEditing:(UITabBarController *)tabBarController NS_SWIFT_NAME(tabBarControllerDidEndEditing(_:));
- (void)tabBarController:(UITabBarController *)tabBarController visibilityDidChangeForTabs:(NSArray<UITab *> *)tabs NS_SWIFT_NAME(tabBarController(_:visibilityDidChangeFor:));
- (void)tabBarController:(UITabBarController *)tabBarController displayOrderDidChangeForGroup:(UITabGroup *)group NS_SWIFT_NAME(tabBarController(_:displayOrderDidChangeFor:));
// Nor is there a More screen in which to rearrange tabs.
- (void)tabBarController:(UITabBarController *)tabBarController willBeginCustomizingViewControllers:(NSArray<__kindof UIViewController *> *)viewControllers NS_SWIFT_NAME(tabBarController(_:willBeginCustomizing:));
- (void)tabBarController:(UITabBarController *)tabBarController willEndCustomizingViewControllers:(NSArray<__kindof UIViewController *> *)viewControllers changed:(BOOL)changed NS_SWIFT_NAME(tabBarController(_:willEndCustomizing:changed:));
- (void)tabBarController:(UITabBarController *)tabBarController didEndCustomizingViewControllers:(NSArray<__kindof UIViewController *> *)viewControllers changed:(BOOL)changed NS_SWIFT_NAME(tabBarController(_:didEndCustomizing:changed:));
@end
typedef NS_ENUM(NSInteger, UITabBarControllerMode) { UITabBarControllerModeAutomatic, UITabBarControllerModeTabBar, UITabBarControllerModeTabSidebar };
/// The list of tabs beside the page, in a wide window and with `mode` `.tabSidebar`. A phone never shows it.
typedef NS_ENUM(NSInteger, UITabBarControllerSidebarLayout) { UITabBarControllerSidebarLayoutAutomatic, UITabBarControllerSidebarLayoutOverlap, UITabBarControllerSidebarLayoutTile };
typedef NS_ENUM(NSInteger, UITabBarControllerSidebarPlacement) { UITabBarControllerSidebarPlacementAutomatic, UITabBarControllerSidebarPlacementSidebar, UITabBarControllerSidebarPlacementTabBar };
@class UITabBarControllerSidebar;
/// What a row of the sidebar is for: a tab, or an action of a group.
@interface UITabSidebarItemRequest : NSObject
@property(nullable, nonatomic, readonly) UITab *tab;
@property(nullable, nonatomic, readonly) UIAction *action;
@end
/// A row of the sidebar. Without a configuration of its own it has the look of the system.
@interface UITabSidebarItem : NSObject <NSCopying>
+ (instancetype)itemFromRequest:(UITabSidebarItemRequest *)request NS_SWIFT_NAME(init(request:));
@property(nullable, nonatomic, readonly) UITab *tab;
@property(nullable, nonatomic, readonly) UIAction *action;
@property(nullable, nonatomic, copy) id<UIContentConfiguration> contentConfiguration;
@property(nullable, nonatomic, copy) UIBackgroundConfiguration *backgroundConfiguration;
/// Labels and views at the end of the row are shown.
@property(nonatomic, copy) NSArray<UICellAccessory *> *accessories;
@property(nonatomic, readonly) UICellConfigurationState *configurationState;
- (UIListContentConfiguration *)defaultContentConfiguration;
- (UIBackgroundConfiguration *)defaultBackgroundConfiguration;
@end
@protocol UITabBarControllerSidebarAnimating <NSObject>
- (void)addAnimations:(void (^)(void))animations;
- (void)addCompletion:(void (^)(void))completion;
@end
@protocol UITabBarControllerSidebarDelegate <NSObject>
@optional
- (void)tabBarController:(UITabBarController *)tabBarController sidebarAvailabilityDidChange:(UITabBarControllerSidebar *)sidebar NS_SWIFT_NAME(tabBarController(_:sidebarAvailabilityDidChange:));
- (void)tabBarController:(UITabBarController *)tabBarController sidebarVisibilityWillChange:(UITabBarControllerSidebar *)sidebar animator:(id<UITabBarControllerSidebarAnimating>)animator NS_SWIFT_NAME(tabBarController(_:sidebarVisibilityWillChange:animator:));
- (UITabSidebarItem *)tabBarController:(UITabBarController *)tabBarController sidebar:(UITabBarControllerSidebar *)sidebar itemForRequest:(UITabSidebarItemRequest *)request NS_SWIFT_NAME(tabBarController(_:sidebar:itemFor:));
/// Before a row is shown, also when its tab was chosen.
- (void)tabBarController:(UITabBarController *)tabBarController sidebar:(UITabBarControllerSidebar *)sidebar updateItem:(UITabSidebarItem *)item NS_SWIFT_NAME(tabBarController(_:sidebar:update:));
- (nullable UIContextMenuConfiguration *)tabBarController:(UITabBarController *)tabBarController sidebar:(UITabBarControllerSidebar *)sidebar contextMenuConfigurationForTab:(UITab *)tab NS_SWIFT_NAME(tabBarController(_:sidebar:contextMenuConfigurationFor:));
@end
@interface UITabBarControllerSidebar : NSObject
@property(nullable, nonatomic, weak) id<UITabBarControllerSidebarDelegate> delegate;
@property(nonatomic, getter=isHidden) BOOL hidden;
/// The window is wide, and the mode and the tabs call for a sidebar.
@property(nonatomic, readonly, getter=isAvailable) BOOL available;
/// Over the page or beside it. Automatic goes by the shape of the window.
@property(nonatomic) UITabBarControllerSidebarLayout preferredLayout;
/// What is shown at first.
@property(nonatomic) UITabBarControllerSidebarPlacement preferredPlacement;
/// Above and below all rows, and scrolls with them.
@property(nullable, nonatomic, copy) id<UIContentConfiguration> headerContentConfiguration;
@property(nullable, nonatomic, copy) id<UIContentConfiguration> footerContentConfiguration;
/// Stays at the bottom. As wide as the sidebar, as high as its content.
@property(nullable, nonatomic, strong) UIView *bottomBarView;
/// Kept.
@property(nullable, nonatomic, strong) UIDeferredMenuElement *navigationOverflowItems;
- (void)reconfigureItemForTab:(UITab *)tab NS_SWIFT_NAME(reconfigureItem(for:));
// Swift apps have scroll(to:animated:).
- (void)scrollToHeaderAnimated:(BOOL)animated NS_SWIFT_NAME(_scrollToHeader(animated:));
- (void)scrollToFooterAnimated:(BOOL)animated NS_SWIFT_NAME(_scrollToFooter(animated:));
- (void)scrollToTab:(UITab *)tab animated:(BOOL)animated NS_SWIFT_NAME(_scroll(toTab:animated:));
@end
/// On a phone the fifth place opens a list of the others if there are more than five.
@interface UITabBarController : UIViewController <UITabBarDelegate>
- (instancetype)initWithTabs:(NSArray<UITab *> *)tabs;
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
/// Changes several tabs at once.
- (void)performBatchUpdates:(void (NS_NOESCAPE ^)(void))updates NS_SWIFT_NAME(performBatchUpdates(_:));
/// The part of the page that bars and the sidebar leave free.
@property(nonatomic, readonly) UILayoutGuide *contentLayoutGuide;
/// Kept.
@property(nullable, nonatomic, copy) NSString *customizationIdentifier;
/// Kept: the tab looks like the others.
@property(nullable, nonatomic, copy) NSString *prominentTabIdentifier;
- (void)setProminentTabIdentifier:(nullable NSString *)identifier animated:(BOOL)animated;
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
