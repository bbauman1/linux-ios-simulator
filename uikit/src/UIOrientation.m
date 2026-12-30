#import "UIKitPrivate.h"
#import <objc/runtime.h>
@implementation UIViewController (UIOrientation)
- (BOOL)shouldAutorotate { return YES; }
- (BOOL)shouldAutorotateToInterfaceOrientation:(UIInterfaceOrientation)o { return o == UIInterfaceOrientationPortrait; }
- (UIInterfaceOrientationMask)supportedInterfaceOrientations { return UIInterfaceOrientationMaskAllButUpsideDown; }
- (UIInterfaceOrientation)preferredInterfaceOrientationForPresentation { return UIInterfaceOrientationPortrait; }
- (UIInterfaceOrientation)interfaceOrientation { return SIMOrientation(); }
- (void)willRotateToInterfaceOrientation:(UIInterfaceOrientation)o duration:(NSTimeInterval)d {}
- (void)willAnimateRotationToInterfaceOrientation:(UIInterfaceOrientation)o duration:(NSTimeInterval)d {}
- (void)didRotateFromInterfaceOrientation:(UIInterfaceOrientation)o {}
+ (void)attemptRotationToDeviceOrientation { SIMTurnIfNeeded(); }
- (void)setNeedsUpdateOfSupportedInterfaceOrientations { SIMTurnIfNeeded(); }
- (UIStatusBarStyle)preferredStatusBarStyle { return UIStatusBarStyleDefault; }
- (BOOL)prefersStatusBarHidden { return NO; }
- (BOOL)prefersHomeIndicatorAutoHidden { return NO; }
- (BOOL)prefersInterfaceOrientationLocked { return NO; }
- (UIViewController *)childViewControllerForInterfaceOrientationLock { return nil; }
- (void)setNeedsUpdateOfPrefersInterfaceOrientationLocked {}
- (UIStatusBarAnimation)preferredStatusBarUpdateAnimation { return UIStatusBarAnimationFade; }
- (UIRectEdge)preferredScreenEdgesDeferringSystemGestures { return UIRectEdgeNone; }
- (void)setNeedsStatusBarAppearanceUpdate { SIMStatusBarChanged(); }
- (void)setNeedsUpdateOfHomeIndicatorAutoHidden { SIMStatusBarChanged(); }
- (void)setNeedsUpdateOfScreenEdgesDeferringSystemGestures {}
@end
NSNotificationName const UIApplicationDidChangeStatusBarOrientationNotification = @"UIApplicationDidChangeStatusBarOrientationNotification",
    UIApplicationWillChangeStatusBarOrientationNotification = @"UIApplicationWillChangeStatusBarOrientationNotification",
    UIApplicationDidChangeStatusBarFrameNotification = @"UIApplicationDidChangeStatusBarFrameNotification",
    UIApplicationWillChangeStatusBarFrameNotification = @"UIApplicationWillChangeStatusBarFrameNotification";
NSRunLoopMode const UITrackingRunLoopMode = @"UITrackingRunLoopMode";
@implementation UIViewController (UIContainerEdges)
- (BOOL)extendedLayoutIncludesOpaqueBars { return [objc_getAssociatedObject(self, @selector(extendedLayoutIncludesOpaqueBars)) boolValue]; }
- (void)setExtendedLayoutIncludesOpaqueBars:(BOOL)v { objc_setAssociatedObject(self, @selector(extendedLayoutIncludesOpaqueBars), @(v), OBJC_ASSOCIATION_RETAIN_NONATOMIC); [(self.navigationController ?: self.tabBarController).viewIfLoaded setNeedsLayout]; }
- (BOOL)automaticallyAdjustsScrollViewInsets { return [objc_getAssociatedObject(self, @selector(automaticallyAdjustsScrollViewInsets)) ?: @YES boolValue]; }
- (void)setAutomaticallyAdjustsScrollViewInsets:(BOOL)v { objc_setAssociatedObject(self, @selector(automaticallyAdjustsScrollViewInsets), @(v), OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (UIRectEdge)edgesForExtendedLayout { return [objc_getAssociatedObject(self, @selector(edgesForExtendedLayout)) ?: @(UIRectEdgeAll) unsignedIntegerValue]; }
- (void)setEdgesForExtendedLayout:(UIRectEdge)v { objc_setAssociatedObject(self, @selector(edgesForExtendedLayout), @(v), OBJC_ASSOCIATION_RETAIN_NONATOMIC); }  // counts from the next layout on
@end
@implementation UIApplication (UIOrientation)
- (void)setStatusBarStyle:(UIStatusBarStyle)s animated:(BOOL)a { SIMSetAppStatusBar(s, SIMOwnStatusBarHidden()); }
- (void)setStatusBarStyle:(UIStatusBarStyle)s { [self setStatusBarStyle:s animated:NO]; }
- (void)setStatusBarHidden:(BOOL)h withAnimation:(UIStatusBarAnimation)a { extern void SIMStatusBarWay(UIStatusBarAnimation way); SIMSetAppStatusBar(SIMOwnStatusBarStyle(), h); SIMStatusBarWay(a); }
- (void)setStatusBarHidden:(BOOL)h { [self setStatusBarHidden:h withAnimation:UIStatusBarAnimationNone]; }
- (UIInterfaceOrientation)statusBarOrientation { return SIMSceneOrientation(); }
- (CGRect)statusBarFrame { return CGRectMake(0, 0, SIMWindowBounds().size.width, SIMAppStatusBarHidden() ? 0 : SIMStatusBarHeight()); }
- (UIStatusBarStyle)statusBarStyle { return SIMAppStatusBarStyle(); }
- (BOOL)isStatusBarHidden { return SIMAppStatusBarHidden(); }
@end
// These two ask their delegate, not their pages.
@implementation UINavigationController (UIOrientation)
- (UIInterfaceOrientationMask)supportedInterfaceOrientations {
  id<UINavigationControllerDelegate> d = self.delegate;
  return [d respondsToSelector:@selector(navigationControllerSupportedInterfaceOrientations:)] ? [d navigationControllerSupportedInterfaceOrientations:self] : [super supportedInterfaceOrientations];
}
@end
@implementation UITabBarController (UIOrientation)
- (UIInterfaceOrientationMask)supportedInterfaceOrientations {
  id<UITabBarControllerDelegate> d = self.delegate;
  return [d respondsToSelector:@selector(tabBarControllerSupportedInterfaceOrientations:)] ? [d tabBarControllerSupportedInterfaceOrientations:self] : [super supportedInterfaceOrientations];
}
@end
