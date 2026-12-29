#import "UIKitPrivate.h"
@implementation UIViewController (UIOrientation)
- (BOOL)shouldAutorotate { return YES; }
- (UIInterfaceOrientationMask)supportedInterfaceOrientations { return UIInterfaceOrientationMaskAllButUpsideDown; }
- (UIInterfaceOrientation)preferredInterfaceOrientationForPresentation { return UIInterfaceOrientationPortrait; }
- (UIInterfaceOrientation)interfaceOrientation { return UIInterfaceOrientationPortrait; }
- (void)willRotateToInterfaceOrientation:(UIInterfaceOrientation)o duration:(NSTimeInterval)d {}
- (void)willAnimateRotationToInterfaceOrientation:(UIInterfaceOrientation)o duration:(NSTimeInterval)d {}
- (void)didRotateFromInterfaceOrientation:(UIInterfaceOrientation)o {}
+ (void)attemptRotationToDeviceOrientation {}
- (void)setNeedsUpdateOfSupportedInterfaceOrientations {}
- (UIStatusBarStyle)preferredStatusBarStyle { return UIStatusBarStyleDefault; }
- (BOOL)prefersStatusBarHidden { return NO; }
- (BOOL)prefersHomeIndicatorAutoHidden { return NO; }
- (UIStatusBarAnimation)preferredStatusBarUpdateAnimation { return UIStatusBarAnimationFade; }
- (UIRectEdge)preferredScreenEdgesDeferringSystemGestures { return UIRectEdgeNone; }
- (void)setNeedsStatusBarAppearanceUpdate {}
- (void)setNeedsUpdateOfHomeIndicatorAutoHidden {}
- (void)setNeedsUpdateOfScreenEdgesDeferringSystemGestures {}
@end
@implementation UIApplication (UIOrientation)
- (UIInterfaceOrientation)statusBarOrientation { return UIInterfaceOrientationPortrait; }
- (CGRect)statusBarFrame { return CGRectMake(0, 0, UIScreen.mainScreen.bounds.size.width, self.keyWindow.safeAreaInsets.top); }
- (UIStatusBarStyle)statusBarStyle { return UIStatusBarStyleDefault; }
- (BOOL)isStatusBarHidden { return NO; }
@end
