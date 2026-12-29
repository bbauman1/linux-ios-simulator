#import <objc/runtime.h>
#import "UIKitPrivate.h"

static BOOL Dark(UIView *v) { return v.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark; }
static UIColor *Pair(UIColor *l, UIColor *d) { return [UIColor colorWithDynamicProvider:^(UITraitCollection *t) { return t.userInterfaceStyle == UIUserInterfaceStyleDark ? d : l; }]; }

@interface UIDimmingView : UIView
@property(nonatomic, copy) dispatch_block_t tapped;
@end
@implementation UIDimmingView
- (void)touchesBegan:(NSSet *)t withEvent:(UIEvent *)e {}
- (void)touchesEnded:(NSSet *)t withEvent:(UIEvent *)e { if (_tapped) _tapped(); }
@end

// One presentation: the views it adds to the window, and what it did to the screen below.
@interface SIMPresentation : NSObject <UIGestureRecognizerDelegate>
@property(nonatomic) UIViewController *shown;
@property(nonatomic, weak) UIViewController *below;
@property(nonatomic) UIView *stage, *card;
@property(nonatomic) UIDimmingView *dim;
@property(nonatomic) UIModalPresentationStyle style;
@property(nonatomic) UIPanGestureRecognizer *pan;
@property(nonatomic) BOOL busy;
@property(nonatomic) dispatch_block_t finish;
@end
@interface UIViewController (SIMPresenting)
@property(nonatomic) SIMPresentation *simPresentation;  // of what this controller presents
@property(nonatomic, weak) UIViewController *simPresenter;
@end

@implementation SIMPresentation
- (BOOL)sheet { return _style == UIModalPresentationPageSheet; }
- (UIView *)behind { UIView *v = _below.view; return v.superview ?: v; }
// Measured on iOS 18.0: the sheet starts 10 points below the safe area, and the
// screen behind shrinks to the safe area's top with 16 points free at each side.
- (CGFloat)top { return _stage.window.safeAreaInsets.top + 10; }
- (void)place:(BOOL)open {
  CGRect b = _stage.bounds;
  BOOL alert = [_shown isKindOfClass:[UIAlertController class]];
  if (alert) {
    BOOL bottom = ((UIAlertController *)_shown).preferredStyle == UIAlertControllerStyleActionSheet;
    _card.frame = b;
    _card.alpha = open || bottom ? 1 : 0;
    _shown.view.transform = open ? CGAffineTransformIdentity : bottom ? CGAffineTransformMakeTranslation(0, b.size.height / 2) : CGAffineTransformMakeScale(1.15, 1.15);
  } else {
    CGFloat t = self.sheet ? self.top : 0;
    _card.frame = CGRectMake(0, open ? t : b.size.height, b.size.width, b.size.height - t);
  }
  _dim.frame = b;
  _dim.alpha = open ? 1 : 0;
  if (self.sheet) [self shrink:open ? 1 : 0];
}
- (void)shrink:(CGFloat)f {
  UIView *v = self.behind;
  CGFloat w = _stage.bounds.size.width, h = _stage.bounds.size.height, k = 1 - f * 32 / w;
  if ([self stacked]) return;
  v.transform = f <= 0 ? CGAffineTransformIdentity : CGAffineTransformConcat(CGAffineTransformMakeScale(k, k), CGAffineTransformMakeTranslation(0, f * _stage.window.safeAreaInsets.top - h * (1 - k) / 2));
  v.layer.cornerRadius = f > 0 ? 10 : 0;
  v.clipsToBounds = f > 0;
}
- (BOOL)stacked { return _below.simPresenter != nil; }  // a sheet over a sheet leaves the lower one in place
- (void)drag:(UIPanGestureRecognizer *)g {
  CGFloat y = MAX(0, [g translationInView:nil].y), h = _card.bounds.size.height;
  if (g.state == UIGestureRecognizerStateChanged) {
    if (_shown.modalInPresentation) y = y / 5;
    _card.frame = CGRectMake(0, self.top + y, _card.bounds.size.width, h);
    _dim.alpha = 1 - y / h;
    [self shrink:1 - y / h];
  } else if (g.state == UIGestureRecognizerStateEnded && !_shown.modalInPresentation && (y > h / 2 || [g velocityInView:nil].y > 700)) [_shown dismissViewControllerAnimated:YES completion:nil];
  else if (g.state >= UIGestureRecognizerStateEnded) [UIView animateWithDuration:0.3 animations:^{ [self place:YES]; }];
}
- (BOOL)gestureRecognizerShouldBegin:(UIGestureRecognizer *)g {
  CGPoint v = [_pan velocityInView:nil];
  if (v.y <= fabs(v.x)) return NO;
  // A scroll view inside goes first unless it is at its top.
  for (UIView *u = [_card hitTest:[_pan locationInView:_card] withEvent:nil]; u && u != _card; u = u.superview)
    if ([u isKindOfClass:[UIScrollView class]] && ((UIScrollView *)u).contentOffset.y > -((UIScrollView *)u).adjustedContentInset.top) return NO;
  return !_busy;
}
@end

@implementation UIViewController (SIMPresenting)
- (SIMPresentation *)simPresentation { return objc_getAssociatedObject(self, @selector(simPresentation)); }
- (void)setSimPresentation:(SIMPresentation *)p { objc_setAssociatedObject(self, @selector(simPresentation), p, OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
// Not retained: cleared when the presentation ends.
- (UIViewController *)simPresenter { return objc_getAssociatedObject(self, @selector(simPresenter)); }
- (void)setSimPresenter:(UIViewController *)p { objc_setAssociatedObject(self, @selector(simPresenter), p, OBJC_ASSOCIATION_ASSIGN); }
- (UIViewController *)simRoot { UIViewController *r = self; while (r.parentViewController) r = r.parentViewController; return r; }
@end

@implementation UIViewController (UIViewControllerPresentation)
- (UIViewController *)presentedViewController {
  for (UIViewController *v = self; v; v = v.parentViewController) if (v.simPresentation) return v.simPresentation.shown;
  return nil;
}
- (UIViewController *)presentingViewController { return self.simRoot.simPresenter; }
- (void)presentViewController:(UIViewController *)vc animated:(BOOL)a completion:(void (^)(void))done {
  UIViewController *root = self.simRoot;
  UIWindow *w = root.viewIfLoaded.window;
  if (!w || root.simPresentation) {
    NSLog(@"Attempt to present %@ on %@ %@", vc, self, w ? @"which is already presenting something" : @"whose view is not in the window hierarchy");
    return;
  }
  if (vc.parentViewController || vc.simPresenter) [NSException raise:NSInvalidArgumentException format:@"Application tried to present modally a view controller that is already being presented or has a parent (%@)", vc];
  [w endEditingForPresentation];
  SIMPresentation *p = [SIMPresentation new];
  p.shown = vc; p.below = root;
  BOOL alert = [vc isKindOfClass:[UIAlertController class]];
  UIModalPresentationStyle s = vc.modalPresentationStyle;
  p.style = alert ? UIModalPresentationOverFullScreen
      : s == UIModalPresentationFullScreen || s == UIModalPresentationCurrentContext || s == UIModalPresentationCustom ? UIModalPresentationFullScreen
      : s == UIModalPresentationOverFullScreen || s == UIModalPresentationOverCurrentContext ? UIModalPresentationOverFullScreen : UIModalPresentationPageSheet;
  root.simPresentation = p;
  vc.simPresenter = root;
  UIViewAutoresizing fill = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
  p.stage = [[UITransitionView alloc] initWithFrame:w.bounds];
  p.stage.autoresizingMask = fill;
  if (alert || p.sheet) {
    p.dim = [UIDimmingView new];
    p.dim.backgroundColor = Pair([UIColor colorWithWhite:0 alpha:alert ? 0.2 : 0.12], [UIColor colorWithWhite:0 alpha:alert ? 0.48 : 0.28]);
    [p.stage addSubview:p.dim];
    __weak UIViewController *weak = vc;
    if (alert) p.dim.tapped = ^{ [(UIAlertController *)weak simTappedOutside]; };
    else p.dim.tapped = ^{ if (!weak.modalInPresentation) [weak dismissViewControllerAnimated:YES completion:nil]; };
  }
  p.card = alert ? [SIMPassThrough new] : [UIDropShadowView new];
  p.card.simElevated = p.sheet;
  if (p.sheet) {
    p.card.layer.cornerRadius = 10;
    p.card.layer.cornerCurve = kCACornerCurveContinuous;
    p.card.layer.maskedCorners = kCALayerMinXMinYCorner | kCALayerMaxXMinYCorner;
    p.card.clipsToBounds = YES;
    p.pan = [[UIPanGestureRecognizer alloc] initWithTarget:p action:@selector(drag:)];
    p.pan.delegate = p;
    [p.card addGestureRecognizer:p.pan];
  }
  [p.stage addSubview:p.card];
  BOOL covers = p.style == UIModalPresentationFullScreen;
  a = a && UIView.areAnimationsEnabled;
  [UIView performWithoutAnimation:^{
    [w addSubview:p.stage];
    p.card.frame = p.sheet ? CGRectMake(0, p.top, w.bounds.size.width, w.bounds.size.height - p.top) : p.stage.bounds;
    vc.simInTransition = YES;
    if (covers) root.simInTransition = YES;
    vc.view.frame = p.card.bounds;
    if (!alert) vc.view.autoresizingMask = fill;
    if (covers) [root simBeginDisappear:a];
    [vc simBeginAppear:a];
    [p.card addSubview:vc.view];
    [p.card layoutIfNeeded];
    [p place:NO];
  }];
  p.busy = YES;
  void (^show)(void) = ^{ [p place:YES]; if (p.sheet && ![p stacked]) p.behind.simElevated = YES; if (alert || p.sheet) p.behind.tintAdjustmentMode = UIViewTintAdjustmentModeDimmed; };
  void (^end)(BOOL) = ^(BOOL f) {
    if (!p.busy) return;
    p.busy = NO;
    vc.simInTransition = root.simInTransition = NO;
    if (covers) { [root simEndDisappear]; p.behind.hidden = YES; }
    [vc simEndAppear];
    if (done) done();
    dispatch_block_t next = p.finish;
    p.finish = nil;
    if (next) next();
  };
  if (a) [UIView animateWithDuration:alert ? 0.25 : 0.4 animations:show completion:end];
  else [UIView performWithoutAnimation:^{ show(); end(YES); }];
}
- (void)dismissViewControllerAnimated:(BOOL)a completion:(void (^)(void))done {
  // Whoever presents something dismisses that; otherwise ask to be dismissed.
  UIViewController *root = self.simRoot;
  if (!root.simPresentation) root = root.simPresenter;
  SIMPresentation *p = root.simPresentation;
  if (!p) return;
  if (p.busy) { p.finish = ^{ [root dismissViewControllerAnimated:a completion:done]; }; return; }
  if (p.shown.simPresentation) [p.shown dismissViewControllerAnimated:NO completion:nil];
  UIViewController *vc = p.shown;
  BOOL covers = p.style == UIModalPresentationFullScreen;
  a = a && UIView.areAnimationsEnabled;
  p.busy = YES;
  p.stage.userInteractionEnabled = NO;
  vc.simInTransition = YES;
  [vc.view.window endEditingForPresentation];
  if (covers) { p.behind.hidden = NO; root.simInTransition = YES; }
  [vc simBeginDisappear:a];
  if (covers) [root simBeginAppear:a];
  void (^hide)(void) = ^{ [p place:NO]; if (p.sheet && ![p stacked]) p.behind.simElevated = NO; p.behind.tintAdjustmentMode = UIViewTintAdjustmentModeAutomatic; };
  void (^end)(BOOL) = ^(BOOL f) {
    [p.stage removeFromSuperview];
    [vc.view removeFromSuperview];
    vc.view.transform = CGAffineTransformIdentity;
    vc.simPresenter = nil;
    root.simPresentation = nil;
    vc.simInTransition = root.simInTransition = NO;
    [vc simEndDisappear];
    if (covers) [root simEndAppear];
    if (done) done();
  };
  if (a) [UIView animateWithDuration:[vc isKindOfClass:[UIAlertController class]] ? 0.2 : 0.35 animations:hide completion:end];
  else [UIView performWithoutAnimation:^{ hide(); end(YES); }];
}
@end

#pragma mark Alerts

@implementation UIAlertAction { @package void (^_handler)(UIAlertAction *); __weak UIControl *_button; }
+ (instancetype)actionWithTitle:(NSString *)t style:(UIAlertActionStyle)s handler:(void (^)(UIAlertAction *))h {
  UIAlertAction *a = [self new];
  a->_title = [t copy]; a->_style = s; a->_handler = [h copy]; a->_enabled = YES;
  return a;
}
- (void)setEnabled:(BOOL)e { _enabled = e; _button.enabled = e; }
@end
@interface _UIAlertButton : UIControl
@property(nonatomic) UILabel *label;
@property(nonatomic) UIAlertAction *action;
@property(nonatomic) BOOL simGlass;  // the look of iOS 26 and later
@end
@implementation _UIAlertButton
- (void)simStateChanged {
  [super simStateChanged];
  // Measured on iOS 27.2, except for the look while pressed.
  SIMBlendOnGlass(_label, self.simGlass && _action.style == UIAlertActionStyleDestructive, NO);
  if (self.simGlass) self.backgroundColor = [UIColor.labelColor colorWithAlphaComponent:self.highlighted ? 0.2 : 0.12];
  else self.backgroundColor = self.highlighted ? UIColor.systemFillColor : nil;
  [self tintColorDidChange];
}
- (void)tintColorDidChange { _label.textColor = !self.enabled ? UIColor.tertiaryLabelColor : _action.style == UIAlertActionStyleDestructive ? UIColor.systemRedColor : self.simGlass ? UIColor.labelColor : self.tintColor; }
- (void)layoutSubviews {
  [super layoutSubviews];
  CGSize s = _label.intrinsicContentSize, b = self.bounds.size;
  CGFloat k = UIScreen.mainScreen.scale, w = MIN(s.width, b.width - 16);
  _label.frame = CGRectMake(round((b.width - w) / 2 * k) / k, round((b.height - s.height) / 2 * k) / k, w, s.height);
}
- (NSString *)simAccessibilityRole { return @"button"; }
- (BOOL)isAccessibilityElement { return YES; }
- (NSString *)accessibilityLabel { return _label.text; }
- (NSArray *)simAccessibilityChildren { return @[]; }
@end
@implementation SIMPassThrough
- (UIView *)hitTest:(CGPoint)p withEvent:(UIEvent *)e { UIView *v = [super hitTest:p withEvent:e]; return v == self ? nil : v; }
@end
@interface _UIAlertControllerView : SIMPassThrough
@property(nonatomic, weak) UIAlertController *owner;
@end

static UIView *Panel(UIView *into, CGFloat radius) {
  if (SIMSystemVersion() >= 26) {
    SIMGlassView *g = [[SIMGlassView alloc] initWithKind:SR_GLASS_FROSTED];
    g.userInteractionEnabled = YES;
    g.layer.cornerRadius = 34;
    [into addSubview:g];
    return g;
  }
  UIView *v = [UIView new];
  v.backgroundColor = Pair([UIColor colorWithRed:0.945 green:0.945 blue:0.94 alpha:0.94], [UIColor colorWithWhite:0.155 alpha:0.94]);
  sr_layer_set_number(v.layer.srLayer, SR_BACKDROP_BLUR_RADIUS, 20);
  v.layer.cornerRadius = radius;
  v.layer.cornerCurve = kCACornerCurveContinuous;
  v.clipsToBounds = YES;
  [into addSubview:v];
  return v;
}
@implementation UIAlertController {
  NSMutableArray<UIAlertAction *> *_actions; NSMutableArray<UITextField *> *_fields;
  UIView *_panel, *_bottom; UILabel *_titleLabel, *_messageLabel; NSMutableArray<_UIAlertButton *> *_buttons; NSMutableArray<UIView *> *_lines;
}
+ (instancetype)alertControllerWithTitle:(NSString *)t message:(NSString *)m preferredStyle:(UIAlertControllerStyle)s {
  UIAlertController *c = [self new];
  c->_preferredStyle = s;
  c.title = t; c.message = m;
  return c;
}
- (instancetype)init { if ((self = [super init])) { _actions = [NSMutableArray new]; _fields = [NSMutableArray new]; } return self; }
- (NSArray *)actions { return [_actions copy]; }
- (NSArray *)textFields { return _fields.count ? [_fields copy] : nil; }
- (void)setMessage:(NSString *)m { _message = [m copy]; _messageLabel.text = m; [self.viewIfLoaded setNeedsLayout]; }
- (void)setTitle:(NSString *)t { [super setTitle:t]; _titleLabel.text = t; [self.viewIfLoaded setNeedsLayout]; }
- (void)addAction:(UIAlertAction *)a {
  if (a.style == UIAlertActionStyleCancel) for (UIAlertAction *b in _actions) if (b.style == UIAlertActionStyleCancel) [NSException raise:NSInternalInconsistencyException format:@"UIAlertController can only have one action with a style of UIAlertActionStyleCancel"];
  [_actions addObject:a];
}
- (void)addTextFieldWithConfigurationHandler:(void (^)(UITextField *))h {
  if (_preferredStyle != UIAlertControllerStyleAlert) [NSException raise:NSInternalInconsistencyException format:@"Text fields can only be added to an alert controller of style UIAlertControllerStyleAlert"];
  UITextField *f = [UITextField new];
  f.font = [UIFont systemFontOfSize:13];
  f.borderStyle = UITextBorderStyleRoundedRect;
  [_fields addObject:f];
  if (h) h(f);
}
// The look of action sheets on iOS 27 has not been measured; they keep the older layout, on glass.
- (BOOL)simGlass { return SIMSystemVersion() >= 26 && _preferredStyle == UIAlertControllerStyleAlert; }
- (UILabel *)simLabel:(NSString *)t size:(CGFloat)z weight:(UIFontWeight)w {
  UILabel *l = [UILabel new];
  l.numberOfLines = 0;
  l.textAlignment = self.simGlass ? NSTextAlignmentNatural : NSTextAlignmentCenter;
  l.font = [UIFont systemFontOfSize:z weight:w];
  if (_preferredStyle == UIAlertControllerStyleActionSheet) l.textColor = UIColor.secondaryLabelColor;
  l.text = t;
  [_panel addSubview:l];
  return l;
}
- (void)loadView {
  _UIAlertControllerView *v = [[_UIAlertControllerView alloc] initWithFrame:UIScreen.mainScreen.bounds];
  v.owner = self;
  self.view = v;
  BOOL sheet = _preferredStyle == UIAlertControllerStyleActionSheet;
  _panel = Panel(v, sheet ? 13 : 14);
  _titleLabel = [self simLabel:self.title size:sheet ? 13 : 17 weight:UIFontWeightSemibold];
  _messageLabel = [self simLabel:_message size:self.simGlass ? 15 : 13 weight:UIFontWeightRegular];
  if (self.simGlass && _message) {
    NSMutableParagraphStyle *p = [NSMutableParagraphStyle new];
    p.lineSpacing = 1.6;
    // A last line never holds a single word: the two last words stay together.
    NSRange r = [_message rangeOfString:@" " options:NSBackwardsSearch];
    NSString *t = r.length ? [_message stringByReplacingCharactersInRange:r withString:@"\u00a0"] : _message;
    UIColor *c = Pair([UIColor colorWithRed:60 / 255.0 green:60 / 255.0 blue:67 / 255.0 alpha:0.6], [UIColor colorWithWhite:1 alpha:0.36]);
    _messageLabel.attributedText = [[NSAttributedString alloc] initWithString:t attributes:@{ NSFontAttributeName : _messageLabel.font, NSForegroundColorAttributeName : c, NSParagraphStyleAttributeName : p }];
    _messageLabel.accessibilityLabel = _message;
  }
  for (UITextField *f in _fields) [_panel addSubview:f];
  _buttons = [NSMutableArray new]; _lines = [NSMutableArray new];
  // Cancel goes last in a list and first in a pair.
  NSMutableArray<UIAlertAction *> *order = [_actions mutableCopy];
  UIAlertAction *cancel = nil;
  for (UIAlertAction *a in _actions) if (a.style == UIAlertActionStyleCancel) cancel = a;
  if (cancel) { [order removeObject:cancel]; [order insertObject:cancel atIndex:!sheet && _actions.count == 2 ? 0 : order.count]; }
  for (UIAlertAction *a in order) {
    _UIAlertButton *b = [_UIAlertButton new];
    b.action = a;
    b.label = [UILabel new];
    b.label.text = a.title;
    b.label.font = [UIFont systemFontOfSize:sheet ? 20 : 17 weight:self.simGlass ? UIFontWeightMedium : a == cancel || a == _preferredAction ? UIFontWeightSemibold : UIFontWeightRegular];
    b.simGlass = self.simGlass;
    [b addSubview:b.label];
    a->_button = b;
    b.enabled = a.enabled;
    [b simStateChanged];
    [b addTarget:self action:@selector(simChoose:) forControlEvents:UIControlEventTouchUpInside];
    if (sheet && a == cancel) { _bottom = Panel(v, 13); _bottom.backgroundColor = UIColor.secondarySystemGroupedBackgroundColor; [_bottom addSubview:b]; }
    else [_panel addSubview:b];
    [_buttons addObject:b];
    UIView *l = [UIView new];
    l.backgroundColor = Pair([UIColor colorWithWhite:0 alpha:0.26], [UIColor colorWithWhite:1 alpha:0.3]);
    [_panel addSubview:l];
    [_lines addObject:l];
  }
}
- (void)viewDidAppear:(BOOL)a { [super viewDidAppear:a]; [_fields.firstObject becomeFirstResponder]; }
- (void)simChoose:(_UIAlertButton *)b {
  UIAlertAction *a = b.action;
  [self dismissViewControllerAnimated:YES completion:^{ if (a->_handler) a->_handler(a); }];
}
- (void)simTappedOutside {
  if (_preferredStyle != UIAlertControllerStyleActionSheet) return;
  for (_UIAlertButton *b in _buttons) if (b.action.style == UIAlertActionStyleCancel) { [self simChoose:b]; return; }
}
- (void)viewDidLayoutSubviews {
  [super viewDidLayoutSubviews];
  if (self.simGlass) { [self simLayoutGlass]; return; }
  BOOL sheet = _preferredStyle == UIAlertControllerStyleActionSheet;
  CGRect b = self.view.bounds;
  UIEdgeInsets safe = self.view.window ? self.view.window.safeAreaInsets : SIMScreenSafeArea();
  CGFloat px = 1 / UIScreen.mainScreen.scale, w = sheet ? b.size.width - 16 : 270, m = 16, y;
  // Measured on iOS 18.0: 19 2/3 above the title, 3 2/3 between, 20 2/3 below.
  CGSize t = _titleLabel.text.length ? [_titleLabel sizeThatFits:CGSizeMake(w - 2 * m, 0)] : CGSizeZero, s = _messageLabel.text.length ? [_messageLabel sizeThatFits:CGSizeMake(w - 2 * m, 0)] : CGSizeZero;
  y = sheet ? 14 : 59 * px;
  _titleLabel.frame = CGRectMake(m, y, w - 2 * m, t.height);
  y += t.height + (t.height && s.height ? (sheet ? 4 : 11 * px) : 0);
  _messageLabel.frame = CGRectMake(m, y, w - 2 * m, s.height);
  y += s.height;
  for (UITextField *f in _fields) { y += f == _fields.firstObject ? 16 : 6; f.frame = CGRectMake(m, y, w - 2 * m, 30); y += 30; }
  if (t.height || s.height || _fields.count) y = ceil(y + (sheet ? 14 : 62 * px) - 1e-6); else y = 0;
  CGFloat row = sheet ? 57 : 44;
  BOOL pair = !sheet && _buttons.count == 2 && ({ BOOL fit = YES; for (_UIAlertButton *q in _buttons) fit &= q.label.intrinsicContentSize.width <= w / 2 - 16; fit; });
  for (NSUInteger i = 0; i < _buttons.count; i++) {
    _UIAlertButton *q = _buttons[i];
    UIView *l = _lines[i];
    if (q.superview == _bottom) { q.frame = CGRectMake(0, 0, w, row); l.hidden = YES; continue; }
    if (pair) {
      q.frame = i ? CGRectMake(w / 2 + px, y + px, w / 2 - px, row) : CGRectMake(0, y + px, w / 2, row);
      l.frame = i ? CGRectMake(w / 2, y + px, px, row) : CGRectMake(0, y, w, px);
      continue;
    }
    l.frame = CGRectMake(0, y, w, px);
    l.hidden = y == 0;
    if (y > 0) y += px;
    q.frame = CGRectMake(0, y, w, row);
    y += row;
  }
  if (pair) y += px + row;
  if (sheet) {
    CGFloat end = b.size.height - MAX(8, safe.bottom);
    if (_bottom) { _bottom.frame = CGRectMake(8, end - row, w, row); end -= row + 8; }
    _panel.frame = CGRectMake(8, end - y, w, y);
    _panel.hidden = y == 0;
  } else {
    CGFloat mid = (safe.top + b.size.height - safe.bottom) / 2;
    _panel.frame = CGRectMake(ceil((b.size.width - w) / 2 / px) * px, floor((mid - y / 2) / px) * px, w, y);
  }
}
// Measured on iOS 27.2 with test-apps/04-settings-uikit. Text fields are a guess.
- (void)simLayoutGlass {
  CGFloat px = 1 / UIScreen.mainScreen.scale, w = 320, m = 30, y = 22;
  CGSize t = _titleLabel.text.length ? [_titleLabel sizeThatFits:CGSizeMake(w - 2 * m, 0)] : CGSizeZero, s = _messageLabel.text.length ? [_messageLabel sizeThatFits:CGSizeMake(w - 2 * m, 0)] : CGSizeZero;
  _titleLabel.frame = CGRectMake(m, y, w - 2 * m, t.height);
  y += t.height + (t.height && s.height ? 22 * px : 0);
  _messageLabel.frame = CGRectMake(m, y, w - 2 * m, s.height);
  y += s.height;
  for (UITextField *f in _fields) { y += f == _fields.firstObject ? 16 : 8; f.frame = CGRectMake(16, y, w - 32, 36); y += 36; }
  y = t.height || s.height || _fields.count ? round((y + 61 * px) / px) * px : 16;
  BOOL pair = _buttons.count == 2;
  for (_UIAlertButton *q in _buttons) pair = pair && q.label.intrinsicContentSize.width <= 140 - 24;
  for (UIView *l in _lines) l.hidden = YES;
  for (NSUInteger i = 0; i < _buttons.count; i++) {
    _UIAlertButton *q = _buttons[i];
    q.layer.cornerRadius = 24;
    q.layer.cornerCurve = kCACornerCurveContinuous;
    q.frame = pair ? CGRectMake(16 + 148 * i, y, 140, 48) : CGRectMake(16, y, w - 32, 48);
    if (!pair || i) y += 48 + (i + 1 < _buttons.count ? 8 : 0);
  }
  y += 16;
  CGRect b = self.view.bounds;
  UIEdgeInsets safe = self.view.window ? self.view.window.safeAreaInsets : SIMScreenSafeArea();
  CGFloat mid = (safe.top + b.size.height - safe.bottom) / 2;
  _panel.frame = CGRectMake((b.size.width - w) / 2, floor((mid - y / 2) / px + 0.5) * px, w, y);
}
- (NSArray<UIView *> *)simParts { NSMutableArray *a = [NSMutableArray arrayWithObject:_panel]; if (_bottom) [a addObject:_bottom]; return a; }
@end
@implementation _UIAlertControllerView
- (NSString *)simAccessibilityRole { return @"sheet"; }
- (BOOL)isAccessibilityElement { return YES; }
- (NSString *)accessibilityLabel { return _owner.title ?: _owner.message; }
- (NSArray *)simAccessibilityChildren { return [_owner simParts]; }
- (CGRect)simAccessibilityRect { CGRect r = CGRectNull; for (UIView *v in [_owner simParts]) r = CGRectUnion(r, v.frame); return r; }
@end
