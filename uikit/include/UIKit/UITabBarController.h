#pragma once
#import <UIKit/UIViewController.h>
#import <UIKit/UIBarItem.h>
NS_ASSUME_NONNULL_BEGIN
@class UITabBar, UITabBarController;

typedef NS_ENUM(NSInteger, UITabBarSystemItem) {
  UITabBarSystemItemMore, UITabBarSystemItemFavorites, UITabBarSystemItemFeatured, UITabBarSystemItemTopRated, UITabBarSystemItemRecents, UITabBarSystemItemContacts,
  UITabBarSystemItemHistory, UITabBarSystemItemBookmarks, UITabBarSystemItemSearch, UITabBarSystemItemDownloads, UITabBarSystemItemMostRecent, UITabBarSystemItemMostViewed,
};
@interface UITabBarItem : UIBarItem
- (instancetype)initWithTitle:(nullable NSString *)title image:(nullable UIImage *)image tag:(NSInteger)tag;
- (instancetype)initWithTitle:(nullable NSString *)title image:(nullable UIImage *)image selectedImage:(nullable UIImage *)selectedImage;
- (instancetype)initWithTabBarSystemItem:(UITabBarSystemItem)item tag:(NSInteger)tag;
@property(nullable, nonatomic, strong) UIImage *selectedImage;
@property(nullable, nonatomic, copy) NSString *badgeValue;
@property(nullable, nonatomic, copy) UIColor *badgeColor;
/// Moves the image: positive values move an edge inwards.
@property(nonatomic) UIEdgeInsets imageInsets;
@end

@protocol UITabBarDelegate <NSObject>
@optional
- (void)tabBar:(UITabBar *)tabBar didSelectItem:(UITabBarItem *)item;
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
@end

typedef NS_ENUM(NSInteger, UITabBarMinimizeBehavior) { UITabBarMinimizeBehaviorAutomatic, UITabBarMinimizeBehaviorNever, UITabBarMinimizeBehaviorOnScrollDown, UITabBarMinimizeBehaviorOnScrollUp };
@class UITab;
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
- (BOOL)tabBarController:(UITabBarController *)tabBarController shouldSelectTab:(UITab *)tab;
- (void)tabBarController:(UITabBarController *)tabBarController didSelectTab:(UITab *)tab previousTab:(nullable UITab *)previousTab;
@end
/// Shows every tab in the bar; there is no "More" tab yet.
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
/// Has an effect on iOS 26 and later.
@property(nonatomic) UITabBarMinimizeBehavior tabBarMinimizeBehavior;
@property(nullable, nonatomic, strong) UITabAccessory *bottomAccessory;
- (void)setBottomAccessory:(nullable UITabAccessory *)accessory animated:(BOOL)animated;
@end
@interface UIViewController (UITabBarControllerItem)
@property(null_resettable, nonatomic, strong) UITabBarItem *tabBarItem;
@property(nullable, nonatomic, readonly, strong) UITabBarController *tabBarController;
@end
NS_ASSUME_NONNULL_END
