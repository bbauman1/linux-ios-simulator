#import "UIKitPrivate.h"
NSNotificationName const UIMenuControllerWillShowMenuNotification = @"UIMenuControllerWillShowMenuNotification", UIMenuControllerDidShowMenuNotification = @"UIMenuControllerDidShowMenuNotification",
    UIMenuControllerWillHideMenuNotification = @"UIMenuControllerWillHideMenuNotification", UIMenuControllerDidHideMenuNotification = @"UIMenuControllerDidHideMenuNotification",
    UIMenuControllerMenuFrameDidChangeNotification = @"UIMenuControllerMenuFrameDidChangeNotification";
@implementation UIMenuItem
- (instancetype)initWithTitle:(NSString *)t action:(SEL)a { if ((self = [super init])) { _title = [t copy]; _action = a; } return self; }
@end
@implementation UIMenuController
+ (UIMenuController *)sharedMenuController { static UIMenuController *c; static dispatch_once_t once; dispatch_once(&once, ^{ c = [UIMenuController new]; }); return c; }
// Never visible, so that an app doesn't wait for a menu nobody can see.
- (BOOL)isMenuVisible { return NO; }
- (void)setMenuVisible:(BOOL)v {}
- (void)setMenuVisible:(BOOL)v animated:(BOOL)a {}
- (void)setTargetRect:(CGRect)r inView:(UIView *)v {}
- (void)showMenuFromView:(UIView *)v rect:(CGRect)r {}
- (void)hideMenuFromView:(UIView *)v {}
- (void)hideMenu {}
- (void)update {}
- (CGRect)menuFrame { return CGRectZero; }
@end
