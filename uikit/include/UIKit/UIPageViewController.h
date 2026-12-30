#pragma once
#import <UIKit/UIViewController.h>
NS_ASSUME_NONNULL_BEGIN
typedef NS_ENUM(NSInteger, UIPageViewControllerNavigationOrientation) { UIPageViewControllerNavigationOrientationHorizontal, UIPageViewControllerNavigationOrientationVertical };
typedef NS_ENUM(NSInteger, UIPageViewControllerSpineLocation) { UIPageViewControllerSpineLocationNone, UIPageViewControllerSpineLocationMin, UIPageViewControllerSpineLocationMid, UIPageViewControllerSpineLocationMax };
typedef NS_ENUM(NSInteger, UIPageViewControllerNavigationDirection) { UIPageViewControllerNavigationDirectionForward, UIPageViewControllerNavigationDirectionReverse };
typedef NS_ENUM(NSInteger, UIPageViewControllerTransitionStyle) { UIPageViewControllerTransitionStylePageCurl, UIPageViewControllerTransitionStyleScroll };
typedef NSString *UIPageViewControllerOptionsKey NS_TYPED_ENUM;
UIKIT_EXTERN UIPageViewControllerOptionsKey const UIPageViewControllerOptionSpineLocationKey, UIPageViewControllerOptionInterPageSpacingKey;
@class UIPageViewController;
@protocol UIPageViewControllerDelegate <NSObject>
@optional
- (void)pageViewController:(UIPageViewController *)pageViewController willTransitionToViewControllers:(NSArray<UIViewController *> *)pendingViewControllers;
- (void)pageViewController:(UIPageViewController *)pageViewController didFinishAnimating:(BOOL)finished previousViewControllers:(NSArray<UIViewController *> *)previousViewControllers transitionCompleted:(BOOL)completed;
@end
@protocol UIPageViewControllerDataSource <NSObject>
- (nullable UIViewController *)pageViewController:(UIPageViewController *)pageViewController viewControllerBeforeViewController:(UIViewController *)viewController;
- (nullable UIViewController *)pageViewController:(UIPageViewController *)pageViewController viewControllerAfterViewController:(UIViewController *)viewController;
@optional
/// With both of these, a row of dots shows below the pages.
- (NSInteger)presentationCountForPageViewController:(UIPageViewController *)pageViewController;
- (NSInteger)presentationIndexForPageViewController:(UIPageViewController *)pageViewController;
@end
/// Pages that slide. The page curl style slides too, one page at a time.
@interface UIPageViewController : UIViewController
- (instancetype)initWithTransitionStyle:(UIPageViewControllerTransitionStyle)style navigationOrientation:(UIPageViewControllerNavigationOrientation)navigationOrientation options:(nullable NSDictionary<UIPageViewControllerOptionsKey, id> *)options;
@property(nullable, nonatomic, weak) id<UIPageViewControllerDelegate> delegate;
@property(nullable, nonatomic, weak) id<UIPageViewControllerDataSource> dataSource;
@property(nonatomic, readonly) UIPageViewControllerTransitionStyle transitionStyle;
@property(nonatomic, readonly) UIPageViewControllerNavigationOrientation navigationOrientation;
@property(nonatomic, readonly) UIPageViewControllerSpineLocation spineLocation;
@property(nonatomic, getter=isDoubleSided) BOOL doubleSided;
@property(nonatomic, readonly) NSArray<__kindof UIGestureRecognizer *> *gestureRecognizers;
@property(nullable, nonatomic, readonly) NSArray<__kindof UIViewController *> *viewControllers;
- (void)setViewControllers:(nullable NSArray<UIViewController *> *)viewControllers direction:(UIPageViewControllerNavigationDirection)direction animated:(BOOL)animated completion:(void (^_Nullable)(BOOL finished))completion;
@end
NS_ASSUME_NONNULL_END
