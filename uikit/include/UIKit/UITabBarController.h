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
@end

@protocol UITabBarControllerDelegate <NSObject>
@optional
- (BOOL)tabBarController:(UITabBarController *)tabBarController shouldSelectViewController:(UIViewController *)viewController;
- (void)tabBarController:(UITabBarController *)tabBarController didSelectViewController:(UIViewController *)viewController;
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
@end
@interface UIViewController (UITabBarControllerItem)
@property(null_resettable, nonatomic, strong) UITabBarItem *tabBarItem;
@property(nullable, nonatomic, readonly, strong) UITabBarController *tabBarController;
@end
NS_ASSUME_NONNULL_END
