#import "UIKitPrivate.h"
NSNotificationName const UIMenuControllerWillShowMenuNotification = @"UIMenuControllerWillShowMenuNotification", UIMenuControllerDidShowMenuNotification = @"UIMenuControllerDidShowMenuNotification",
    UIMenuControllerWillHideMenuNotification = @"UIMenuControllerWillHideMenuNotification", UIMenuControllerDidHideMenuNotification = @"UIMenuControllerDidHideMenuNotification",
    UIMenuControllerMenuFrameDidChangeNotification = @"UIMenuControllerMenuFrameDidChangeNotification";
@implementation UIMenuItem
- (instancetype)initWithTitle:(NSString *)t action:(SEL)a { if ((self = [super init])) { _title = [t copy]; _action = a; } return self; }
@end
@implementation UIMenuController { __weak SIMEditMenu *_menu; __weak UIView *_view; CGRect _rect; }
+ (UIMenuController *)sharedMenuController { static UIMenuController *c; static dispatch_once_t once; dispatch_once(&once, ^{ c = [UIMenuController new]; }); return c; }
- (void)simPost:(NSNotificationName)n { [NSNotificationCenter.defaultCenter postNotificationName:n object:self]; }
- (BOOL)isMenuVisible { return _menu && _menu == SIMEditMenu.open; }
- (void)setMenuVisible:(BOOL)v { [self setMenuVisible:v animated:NO]; }
- (void)setMenuVisible:(BOOL)v animated:(BOOL)a { if (v) { if (_view) [self showMenuFromView:_view rect:_rect]; } else [self hideMenu]; }
- (void)setTargetRect:(CGRect)r inView:(UIView *)v { _rect = r; _view = v; if (self.menuVisible) [_menu move:[v convertRect:r toView:nil]]; }
- (void)showMenuFromView:(UIView *)v rect:(CGRect)r {
  _view = v; _rect = r;
  UIResponder *first = UIApplication.sharedApplication.simFirstResponder;
  NSArray *all = [SIMEditMenu standardActionsFor:first ?: v];
  if (!all.count || !v.window) return;
  __weak UIMenuController *me = self;
  [self simPost:UIMenuControllerWillShowMenuNotification];
  _menu = [SIMEditMenu showElements:all at:[v convertRect:r toView:nil] in:v arrow:(UIEditMenuArrowDirection)_arrowDirection closed:^{ [me simPost:UIMenuControllerWillHideMenuNotification]; [me simPost:UIMenuControllerDidHideMenuNotification]; }];
  [self simPost:UIMenuControllerDidShowMenuNotification];
}
- (void)hideMenuFromView:(UIView *)v { if (_menu.view == v) [self hideMenu]; }
- (void)hideMenu { [_menu close]; _menu = nil; }
- (void)update { if (self.menuVisible) [self showMenuFromView:_view rect:_rect]; }
- (CGRect)menuFrame { return self.menuVisible ? _menu.frame : CGRectZero; }
@end
