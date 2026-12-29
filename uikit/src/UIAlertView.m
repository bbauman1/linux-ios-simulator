#import "UIKitPrivate.h"

@implementation UIAlertView { NSMutableArray<NSString *> *_buttons; UIAlertController *_shown; NSArray<UITextField *> *_fields; BOOL _hasOthers; }
- (instancetype)initWithFrame:(CGRect)f {
  if ((self = [super initWithFrame:f])) { _buttons = [NSMutableArray new]; _cancelButtonIndex = -1; _title = @""; }
  return self;
}
- (instancetype)initWithTitle:(NSString *)t message:(NSString *)m delegate:(id<UIAlertViewDelegate>)d cancelButtonTitle:(NSString *)c otherButtonTitles:(NSString *)o, ... {
  if ((self = [self initWithFrame:CGRectZero])) {
    _title = [t copy] ?: @""; _message = [m copy]; _delegate = d;
    if (c) _cancelButtonIndex = [self addButtonWithTitle:c];
    va_list list;
    va_start(list, o);
    for (NSString *b = o; b; b = va_arg(list, NSString *)) { [self addButtonWithTitle:b]; _hasOthers = YES; }
    va_end(list);
  }
  return self;
}
- (NSInteger)addButtonWithTitle:(NSString *)t { [_buttons addObject:t ?: @""]; return _buttons.count - 1; }
- (NSString *)buttonTitleAtIndex:(NSInteger)i { return i >= 0 && i < (NSInteger)_buttons.count ? _buttons[i] : nil; }
- (NSInteger)numberOfButtons { return _buttons.count; }
- (NSInteger)firstOtherButtonIndex { return _hasOthers ? (_cancelButtonIndex == 0 ? 1 : 0) : -1; }
- (BOOL)isVisible { return _shown != nil; }
- (UITextField *)textFieldAtIndex:(NSInteger)i { [self simMake]; NSArray *f = _shown.textFields ?: _fields; return i >= 0 && i < (NSInteger)f.count ? f[i] : nil; }
- (void)simMake {
  if (_shown) return;
  UIAlertController *a = [UIAlertController alertControllerWithTitle:_title message:_message preferredStyle:UIAlertControllerStyleAlert];
  if (_alertViewStyle == UIAlertViewStylePlainTextInput || _alertViewStyle == UIAlertViewStyleLoginAndPasswordInput) [a addTextFieldWithConfigurationHandler:nil];
  if (_alertViewStyle == UIAlertViewStyleSecureTextInput || _alertViewStyle == UIAlertViewStyleLoginAndPasswordInput) [a addTextFieldWithConfigurationHandler:^(UITextField *f) { f.secureTextEntry = YES; }];
  [_buttons enumerateObjectsUsingBlock:^(NSString *t, NSUInteger i, BOOL *stop) {
    // Holds the alert view while it is up: apps don't keep one themselves.
    [a addAction:[UIAlertAction actionWithTitle:t style:(NSInteger)i == self->_cancelButtonIndex ? UIAlertActionStyleCancel : UIAlertActionStyleDefault handler:^(UIAlertAction *x) { [self simClicked:i]; }]];
  }];
  _shown = a;
}
- (void)show {
  UIViewController *top = UIApplication.sharedApplication.keyWindow.rootViewController;
  while (top.presentedViewController) top = top.presentedViewController;
  if (!top) return;
  [self simMake];
  id<UIAlertViewDelegate> d = _delegate;
  if ([d respondsToSelector:@selector(willPresentAlertView:)]) [d willPresentAlertView:self];
  [top presentViewController:_shown animated:YES completion:^{ if ([d respondsToSelector:@selector(didPresentAlertView:)]) [d didPresentAlertView:self]; }];
}
- (void)simClicked:(NSInteger)i {
  id<UIAlertViewDelegate> d = _delegate;
  if ([d respondsToSelector:@selector(alertView:clickedButtonAtIndex:)]) [d alertView:self clickedButtonAtIndex:i];
  [self simGone:i];
}
- (void)simGone:(NSInteger)i {
  _fields = _shown.textFields; _shown = nil;
  id<UIAlertViewDelegate> d = _delegate;
  if ([d respondsToSelector:@selector(alertView:willDismissWithButtonIndex:)]) [d alertView:self willDismissWithButtonIndex:i];
  if ([d respondsToSelector:@selector(alertView:didDismissWithButtonIndex:)]) [d alertView:self didDismissWithButtonIndex:i];
}
- (void)dismissWithClickedButtonIndex:(NSInteger)i animated:(BOOL)a {
  if (!_shown) return;
  [_shown.presentingViewController dismissViewControllerAnimated:a completion:nil];
  [self simGone:i];
}
@end
