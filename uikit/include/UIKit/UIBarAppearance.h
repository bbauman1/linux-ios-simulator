#pragma once
#import <UIKit/UINavigationController.h>
#import <UIKit/UITabBarController.h>
#import <UIKit/UIToolbar.h>
#import <UIKit/UIVisualEffectView.h>
#import <UIKit/UIDevice.h>
NS_ASSUME_NONNULL_BEGIN
/// How a bar's background looks. Bars copy the appearances they are given.
@interface UIBarAppearance : NSObject <NSCopying, NSCoding>
- (instancetype)initWithIdiom:(UIUserInterfaceIdiom)idiom;
- (instancetype)initWithBarAppearance:(UIBarAppearance *)barAppearance;
- (nullable instancetype)initWithCoder:(NSCoder *)coder;
- (void)encodeWithCoder:(NSCoder *)coder;
@property(nonatomic, readonly) UIUserInterfaceIdiom idiom;
- (instancetype)copy;
/// Kept, but the bar follows its own style.
@property(nonatomic) UIUserInterfaceStyle overrideUserInterfaceStyle;
- (void)configureWithDefaultBackground;
- (void)configureWithOpaqueBackground;
- (void)configureWithTransparentBackground;
/// Every blur looks like the bar's own material.
@property(nullable, nonatomic, copy) UIBlurEffect *backgroundEffect;
@property(nullable, nonatomic, copy) UIColor *backgroundColor;
@property(nullable, nonatomic, strong) UIImage *backgroundImage;
@property(nonatomic) UIViewContentMode backgroundImageContentMode;
@property(nullable, nonatomic, copy) UIColor *shadowColor;
@property(nullable, nonatomic, strong) UIImage *shadowImage;
@end

/// The font and the foreground colour are used; offsets are kept but do nothing.
@interface UIBarButtonItemStateAppearance : NSObject
@property(nonatomic, copy) NSDictionary<NSAttributedStringKey, id> *titleTextAttributes;
@property(nonatomic) UIOffset titlePositionAdjustment;
@property(nullable, nonatomic, strong) UIImage *backgroundImage;
@property(nonatomic) UIOffset backgroundImagePositionAdjustment;
@end
@interface UIBarButtonItemAppearance : NSObject <NSCopying>
- (instancetype)initWithStyle:(UIBarButtonItemStyle)style;
- (void)configureWithDefaultForStyle:(UIBarButtonItemStyle)style;
@property(nonatomic, readonly, strong) UIBarButtonItemStateAppearance *normal, *highlighted, *disabled, *focused;
@end
@interface UINavigationBarAppearance : UIBarAppearance
@property(nonatomic, copy) NSDictionary<NSAttributedStringKey, id> *titleTextAttributes, *largeTitleTextAttributes, *subtitleTextAttributes, *largeSubtitleTextAttributes;
@property(nonatomic) UIOffset titlePositionAdjustment;
@property(nonatomic, copy) UIBarButtonItemAppearance *buttonAppearance, *doneButtonAppearance, *backButtonAppearance;
/// The name of doneButtonAppearance since iOS 26
@property(nonatomic, copy) UIBarButtonItemAppearance *prominentButtonAppearance;
@property(nonatomic, readonly, strong) UIImage *backIndicatorImage, *backIndicatorTransitionMaskImage;
- (void)setBackIndicatorImage:(nullable UIImage *)backIndicatorImage transitionMaskImage:(nullable UIImage *)backIndicatorTransitionMaskImage;
@end
@interface UIToolbarAppearance : UIBarAppearance
@property(nonatomic, copy) UIBarButtonItemAppearance *buttonAppearance, *doneButtonAppearance;
@property(nonatomic, copy) UIBarButtonItemAppearance *prominentButtonAppearance;
@end

typedef NS_ENUM(NSInteger, UITabBarItemAppearanceStyle) { UITabBarItemAppearanceStyleStacked, UITabBarItemAppearanceStyleInline, UITabBarItemAppearanceStyleCompactInline };
@interface UITabBarItemStateAppearance : NSObject
@property(nonatomic, copy) NSDictionary<NSAttributedStringKey, id> *titleTextAttributes, *badgeTextAttributes;
@property(nonatomic) UIOffset titlePositionAdjustment, badgePositionAdjustment, badgeTitlePositionAdjustment;
@property(nullable, nonatomic, copy) UIColor *iconColor, *badgeBackgroundColor;
@end
@interface UITabBarItemAppearance : NSObject <NSCopying>
- (instancetype)initWithStyle:(UITabBarItemAppearanceStyle)style;
- (void)configureWithDefaultForStyle:(UITabBarItemAppearanceStyle)style;
@property(nonatomic, readonly, strong) UITabBarItemStateAppearance *normal, *selected, *disabled, *focused;
@end
/// Tabs always use the stacked appearance.
@interface UITabBarAppearance : UIBarAppearance
/// Kept: tabs share the width of a phone evenly.
@property(nonatomic) UITabBarItemPositioning stackedItemPositioning;
@property(nonatomic) CGFloat stackedItemWidth, stackedItemSpacing;
@property(nonatomic, copy) UITabBarItemAppearance *stackedLayoutAppearance, *inlineLayoutAppearance, *compactInlineLayoutAppearance;
@property(nullable, nonatomic, copy) UIColor *selectionIndicatorTintColor;
@property(nullable, nonatomic, strong) UIImage *selectionIndicatorImage;
@end

/// The standard one shows while content is under the bar, the scroll edge one while none is. Without a scroll edge one, the
/// standard one shows there with no background. The compact ones are kept but not used.
@interface UINavigationBar (UIBarAppearance)
@property(nonatomic, copy) UINavigationBarAppearance *standardAppearance;
@property(nullable, nonatomic, copy) UINavigationBarAppearance *compactAppearance, *scrollEdgeAppearance, *compactScrollEdgeAppearance;
@end
/// These go before the bar's own.
@interface UINavigationItem (UIBarAppearance)
@property(nullable, nonatomic, copy) UINavigationBarAppearance *standardAppearance, *compactAppearance, *scrollEdgeAppearance, *compactScrollEdgeAppearance;
@end
@interface UIToolbar (UIBarAppearance)
@property(nonatomic, copy) UIToolbarAppearance *standardAppearance;
@property(nullable, nonatomic, copy) UIToolbarAppearance *compactAppearance, *scrollEdgeAppearance, *compactScrollEdgeAppearance;
@end
@interface UITabBar (UIBarAppearance)
@property(nonatomic, copy) UITabBarAppearance *standardAppearance;
@property(nullable, nonatomic, copy) UITabBarAppearance *scrollEdgeAppearance;
@end
@interface UITabBarItem (UIBarAppearance)
@property(nullable, nonatomic, copy) UITabBarAppearance *standardAppearance, *scrollEdgeAppearance;
@end
NS_ASSUME_NONNULL_END
