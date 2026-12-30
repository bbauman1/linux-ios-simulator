#pragma once
// Orientation, status bar and key names. The device is always held upright and no status bar is drawn, so most of this is kept for the app to read.
#import <UIKit/UIApplication.h>
#import <UIKit/UIDevice.h>
#import <UIKit/UIViewController.h>
NS_ASSUME_NONNULL_BEGIN
typedef NS_ENUM(NSInteger, UIInterfaceOrientation) {
  UIInterfaceOrientationUnknown = UIDeviceOrientationUnknown, UIInterfaceOrientationPortrait = UIDeviceOrientationPortrait,
  UIInterfaceOrientationPortraitUpsideDown = UIDeviceOrientationPortraitUpsideDown,
  UIInterfaceOrientationLandscapeLeft = UIDeviceOrientationLandscapeRight, UIInterfaceOrientationLandscapeRight = UIDeviceOrientationLandscapeLeft,
};
typedef NS_OPTIONS(NSUInteger, UIInterfaceOrientationMask) {
  UIInterfaceOrientationMaskPortrait = 1 << UIInterfaceOrientationPortrait, UIInterfaceOrientationMaskPortraitUpsideDown = 1 << UIInterfaceOrientationPortraitUpsideDown,
  UIInterfaceOrientationMaskLandscapeLeft = 1 << UIInterfaceOrientationLandscapeLeft, UIInterfaceOrientationMaskLandscapeRight = 1 << UIInterfaceOrientationLandscapeRight,
  UIInterfaceOrientationMaskLandscape = UIInterfaceOrientationMaskLandscapeLeft | UIInterfaceOrientationMaskLandscapeRight,
  UIInterfaceOrientationMaskAllButUpsideDown = UIInterfaceOrientationMaskPortrait | UIInterfaceOrientationMaskLandscape,
  UIInterfaceOrientationMaskAll = UIInterfaceOrientationMaskAllButUpsideDown | UIInterfaceOrientationMaskPortraitUpsideDown,
};
static inline BOOL UIInterfaceOrientationIsPortrait(UIInterfaceOrientation o) { return o == UIInterfaceOrientationPortrait || o == UIInterfaceOrientationPortraitUpsideDown; }
static inline BOOL UIInterfaceOrientationIsLandscape(UIInterfaceOrientation o) { return o == UIInterfaceOrientationLandscapeLeft || o == UIInterfaceOrientationLandscapeRight; }
static inline BOOL UIDeviceOrientationIsPortrait(UIDeviceOrientation o) { return o == UIDeviceOrientationPortrait || o == UIDeviceOrientationPortraitUpsideDown; }
static inline BOOL UIDeviceOrientationIsLandscape(UIDeviceOrientation o) { return o == UIDeviceOrientationLandscapeLeft || o == UIDeviceOrientationLandscapeRight; }
typedef NS_ENUM(NSInteger, UIStatusBarStyle) { UIStatusBarStyleDefault = 0, UIStatusBarStyleLightContent = 1, UIStatusBarStyleDarkContent = 3, UIStatusBarStyleBlackTranslucent = 1, UIStatusBarStyleBlackOpaque = 2 };
typedef NS_ENUM(NSInteger, UIStatusBarAnimation) { UIStatusBarAnimationNone, UIStatusBarAnimationFade, UIStatusBarAnimationSlide };
typedef NS_ENUM(NSInteger, UIBarMetrics) { UIBarMetricsDefault, UIBarMetricsCompact, UIBarMetricsDefaultPrompt = 101, UIBarMetricsCompactPrompt };
typedef NS_ENUM(NSInteger, UIBarStyle) { UIBarStyleDefault = 0, UIBarStyleBlack = 1, UIBarStyleBlackOpaque = 1, UIBarStyleBlackTranslucent = 2 };
@interface UIViewController (UIOrientation)
@property(nonatomic, readonly) BOOL shouldAutorotate;
@property(nonatomic, readonly) UIInterfaceOrientationMask supportedInterfaceOrientations;
/// The way before iOS 6. Never asked.
- (BOOL)shouldAutorotateToInterfaceOrientation:(UIInterfaceOrientation)toInterfaceOrientation;
@property(nonatomic, readonly) UIInterfaceOrientation preferredInterfaceOrientationForPresentation, interfaceOrientation;
- (void)willRotateToInterfaceOrientation:(UIInterfaceOrientation)toInterfaceOrientation duration:(NSTimeInterval)duration;
- (void)willAnimateRotationToInterfaceOrientation:(UIInterfaceOrientation)toInterfaceOrientation duration:(NSTimeInterval)duration;
- (void)didRotateFromInterfaceOrientation:(UIInterfaceOrientation)fromInterfaceOrientation;
+ (void)attemptRotationToDeviceOrientation;
- (void)setNeedsUpdateOfSupportedInterfaceOrientations;
@property(nonatomic, readonly) UIStatusBarStyle preferredStatusBarStyle;
@property(nonatomic, readonly) BOOL prefersStatusBarHidden, prefersHomeIndicatorAutoHidden;
@property(nonatomic, readonly) UIStatusBarAnimation preferredStatusBarUpdateAnimation;
@property(nonatomic, readonly) UIRectEdge preferredScreenEdgesDeferringSystemGestures;
- (void)setNeedsStatusBarAppearanceUpdate;
- (void)setNeedsUpdateOfHomeIndicatorAutoHidden;
- (void)setNeedsUpdateOfScreenEdgesDeferringSystemGestures;
@end
@interface UIViewController (UIContainerEdges)
/// Kept, but not followed: views always reach under bars.
@property(nonatomic) BOOL extendedLayoutIncludesOpaqueBars, automaticallyAdjustsScrollViewInsets;
@property(nonatomic) UIRectEdge edgesForExtendedLayout;
@end
UIKIT_EXTERN NSNotificationName const UIApplicationDidChangeStatusBarOrientationNotification, UIApplicationWillChangeStatusBarOrientationNotification,
    UIApplicationDidChangeStatusBarFrameNotification, UIApplicationWillChangeStatusBarFrameNotification;
@interface UIApplication (UIOrientation)
- (void)setStatusBarStyle:(UIStatusBarStyle)style animated:(BOOL)animated;
- (void)setStatusBarHidden:(BOOL)hidden withAnimation:(UIStatusBarAnimation)animation;
@property(nonatomic, readonly) UIInterfaceOrientation statusBarOrientation;
@property(nonatomic, readonly) CGRect statusBarFrame;
@property(nonatomic, readonly) UIStatusBarStyle statusBarStyle;
@property(nonatomic, readonly, getter=isStatusBarHidden) BOOL statusBarHidden;
@end
NS_ASSUME_NONNULL_END
