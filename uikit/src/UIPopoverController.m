#import <objc/runtime.h>
#import "UIKitPrivate.h"

NSString *const UIApplicationStatusBarFrameUserInfoKey = @"UIApplicationStatusBarFrameUserInfoKey", *const UIApplicationStatusBarOrientationUserInfoKey = @"UIApplicationStatusBarOrientationUserInfoKey";
NSString *const UITextAttributeFont = @"NSFont", *const UITextAttributeTextColor = @"NSColor", *const UITextAttributeTextShadowColor = @"UITextAttributeTextShadowColor", *const UITextAttributeTextShadowOffset = @"UITextAttributeTextShadowOffset";

@interface UIPopoverController () <UIPopoverPresentationControllerDelegate>
@end
@implementation UIPopoverController
- (instancetype)initWithContentViewController:(UIViewController *)v { if ((self = [super init])) { _contentViewController = v; _popoverContentSize = v.preferredContentSize; } return self; }
- (UIPopoverPresentationController *)simShown { return self.popoverVisible ? _contentViewController.popoverPresentationController : nil; }
- (void)setContentViewController:(UIViewController *)v { [self setContentViewController:v animated:NO]; }
- (void)setContentViewController:(UIViewController *)v animated:(BOOL)a { if (!self.popoverVisible) _contentViewController = v; }
- (void)setPopoverContentSize:(CGSize)s { [self setPopoverContentSize:s animated:NO]; }
- (void)setPopoverContentSize:(CGSize)s animated:(BOOL)a { _popoverContentSize = s; if (self.popoverVisible) _contentViewController.preferredContentSize = s; }
- (BOOL)isPopoverVisible { return _contentViewController.presentingViewController != nil; }
- (UIPopoverArrowDirection)popoverArrowDirection { return self.simShown ? self.simShown.arrowDirection : UIPopoverArrowDirectionUnknown; }
- (void)simPresentIn:(UIView *)v arrows:(UIPopoverArrowDirection)arrows animated:(BOOL)a with:(void (^)(UIPopoverPresentationController *))place {
  if (self.popoverVisible) return;
  UIViewController *root = v.window.rootViewController, *c = _contentViewController;
  while (root.presentedViewController) root = root.presentedViewController;
  if (!root) [NSException raise:NSInvalidArgumentException format:@"Popovers cannot be presented from a view which does not have a window."];
  c.modalPresentationStyle = UIModalPresentationPopover;
  if (_popoverContentSize.width > 0) c.preferredContentSize = _popoverContentSize;
  UIPopoverPresentationController *p = c.popoverPresentationController;
  p.delegate = self;
  p.permittedArrowDirections = arrows;
  p.passthroughViews = _passthroughViews;
  p.backgroundColor = _backgroundColor;
  p.popoverLayoutMargins = _popoverLayoutMargins;
  p.popoverBackgroundViewClass = _popoverBackgroundViewClass;
  place(p);
  [root presentViewController:c animated:a completion:nil];
}
- (void)presentPopoverFromRect:(CGRect)r inView:(UIView *)v permittedArrowDirections:(UIPopoverArrowDirection)d animated:(BOOL)a {
  [self simPresentIn:v arrows:d animated:a with:^(UIPopoverPresentationController *p) { p.sourceView = v; p.sourceRect = r; }];
}
- (void)presentPopoverFromBarButtonItem:(UIBarButtonItem *)i permittedArrowDirections:(UIPopoverArrowDirection)d animated:(BOOL)a {
  UIWindow *w = UIApplication.sharedApplication.windows.firstObject;
  for (UIWindow *o in UIApplication.sharedApplication.windows) if (o.isKeyWindow) w = o;
  [self simPresentIn:w arrows:d animated:a with:^(UIPopoverPresentationController *p) { p.barButtonItem = i; }];
}
- (void)dismissPopoverAnimated:(BOOL)a { if (self.popoverVisible) [_contentViewController dismissViewControllerAnimated:a completion:nil]; }
- (UIModalPresentationStyle)adaptivePresentationStyleForPresentationController:(UIPresentationController *)c { return UIModalPresentationNone; }
- (BOOL)presentationControllerShouldDismiss:(UIPresentationController *)c { return ![_delegate respondsToSelector:@selector(popoverControllerShouldDismissPopover:)] || [_delegate popoverControllerShouldDismissPopover:self]; }
- (void)presentationControllerDidDismiss:(UIPresentationController *)c { if ([_delegate respondsToSelector:@selector(popoverControllerDidDismissPopover:)]) [_delegate popoverControllerDidDismissPopover:self]; }
@end
@implementation UIViewController (UIPopoverController)
- (CGSize)contentSizeForViewInPopover { return self.preferredContentSize; }
- (void)setContentSizeForViewInPopover:(CGSize)s { self.preferredContentSize = s; }
- (BOOL)wantsFullScreenLayout { return [objc_getAssociatedObject(self, @selector(wantsFullScreenLayout)) boolValue]; }
- (void)setWantsFullScreenLayout:(BOOL)w { objc_setAssociatedObject(self, @selector(wantsFullScreenLayout), @(w), OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
@end
@implementation UIStoryboardPopoverSegue { UIPopoverController *_popover; }
- (UIPopoverController *)popoverController { return _popover ?: (_popover = [[UIPopoverController alloc] initWithContentViewController:self.destinationViewController]); }
@end
