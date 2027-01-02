#import "UIKitPrivate.h"

static UIColor *Pair(UIColor *l, UIColor *d) { return [UIColor colorWithDynamicProvider:^(UITraitCollection *t) { return t.userInterfaceStyle == UIUserInterfaceStyleDark ? d : l; }]; }

#pragma mark Alerts

// Names without a header that many apps reach by value(forKey:) and setValue(_:forKey:), so they can't stop an app here.
@interface UIAlertAction ()
@property(nonatomic) UIColor *titleTextColor, *imageTintColor;
@property(nonatomic) UIImage *image;  // kept, not drawn
@property(nonatomic) BOOL checked;    // the same
@end
@interface UIAlertController ()
@property(nonatomic, copy) NSAttributedString *attributedTitle, *attributedMessage;
@property(nonatomic) UIViewController *contentViewController;  // stands between the text and the buttons, as high as it prefers
@end
@implementation UIAlertAction { @package void (^_handler)(UIAlertAction *); __weak UIControl *_button; }
+ (instancetype)actionWithTitle:(NSString *)t style:(UIAlertActionStyle)s handler:(void (^)(UIAlertAction *))h {
  UIAlertAction *a = [self new];
  a->_title = [t copy]; a->_style = s; a->_handler = [h copy]; a->_enabled = YES;
  return a;
}
- (void)setEnabled:(BOOL)e { _enabled = e; _button.enabled = e; }
- (void)setTitleTextColor:(UIColor *)c { _titleTextColor = c; [_button tintColorDidChange]; }
/// The view that shows the action. Apps give it an accessibility identifier.
- (UIView *)__representer { return _button; }
@end
@interface _UIAlertButton : UIControl
@property(nonatomic) UILabel *label;
@property(nonatomic) UIAlertAction *action;
@property(nonatomic) BOOL simGlass;  // the look of iOS 26 and later
@property(nonatomic) BOOL simPreferred;
@end
@implementation _UIAlertButton
- (void)simStateChanged {
  [super simStateChanged];
  // Measured on iOS 27.2, except for the look while pressed.
  SIMBlendOnGlass(_label, self.simGlass && _action.style == UIAlertActionStyleDestructive, NO);
  if (self.simPreferred) {
    // Measured on iOS 27.2 with the blue tint: (0, 136, 255) is (0, 130, 247) here, and in dark mode (0, 145, 255) is (24, 169, 255).
    UIColor *tint = self.tintColor;
    CGFloat alpha = self.highlighted ? 0.8 : 1;
    self.backgroundColor = [UIColor colorWithDynamicProvider:^UIColor *(UITraitCollection *t) {
      BOOL dark = t.userInterfaceStyle == UIUserInterfaceStyleDark;
      CGFloat r = 0, g = 0, b = 0, a = 1;
      [[tint resolvedColorWithTraitCollection:t] getRed:&r green:&g blue:&b alpha:&a];
      if (dark) return [UIColor colorWithRed:MIN(r + 0.094, 1) green:MIN(g + 0.094, 1) blue:MIN(b + 0.094, 1) alpha:a * alpha];
      return [UIColor colorWithRed:r * 0.965 green:g * 0.965 blue:b * 0.968 alpha:a * alpha];
    }];
  }
  else if (self.simGlass) self.backgroundColor = [UIColor.labelColor colorWithAlphaComponent:self.highlighted ? 0.2 : 0.12];
  else self.backgroundColor = self.highlighted ? UIColor.systemFillColor : nil;
  [self tintColorDidChange];
}
- (void)traitCollectionDidChange:(UITraitCollection *)o { [super traitCollectionDidChange:o]; [self simStateChanged]; }
- (void)tintColorDidChange { _label.textColor = self.simPreferred && self.enabled ? UIColor.whiteColor : !self.enabled ? UIColor.tertiaryLabelColor : _action.titleTextColor ?: (_action.style == UIAlertActionStyleDestructive ? UIColor.systemRedColor : self.simGlass ? UIColor.labelColor : self.tintColor); }
- (void)layoutSubviews {
  [super layoutSubviews];
  CGSize s = _label.intrinsicContentSize, b = self.bounds.size;
  CGFloat k = UIScreen.mainScreen.scale, w = MIN(s.width, b.width - 16);
  _label.frame = CGRectMake(round((b.width - w) / 2 * k) / k, round((b.height - s.height) / 2 * k) / k, w, s.height);
}
- (NSString *)simAccessibilityRole { return @"button"; }
- (BOOL)isAccessibilityElement { return SIMSpeaks(self, YES); }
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
// Measured on iOS 27.2: how wide an action sheet is beside its source.
static CGFloat GlassBubble(void) { return SIMIsPad() ? 288 : 240; }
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
- (void)setMessage:(NSString *)m { _message = [m copy]; _messageLabel.text = m; [self simSpace]; [self.viewIfLoaded setNeedsLayout]; }
- (void)setTitle:(NSString *)t { [super setTitle:t]; _titleLabel.text = t; [self simSpace]; [self.viewIfLoaded setNeedsLayout]; }
// Lines stand 22 and 16 points apart in an alert on iOS 18, measured with test-apps/17-notices-uikit.
- (void)simSpace {
  if (self.simGlass || _preferredStyle != UIAlertControllerStyleAlert) return;
  for (UILabel *l in @[ _titleLabel ?: (id)NSNull.null, _messageLabel ?: (id)NSNull.null ]) {
    if (![l isKindOfClass:[UILabel class]] || !l.text.length) continue;
    NSMutableParagraphStyle *p = [NSMutableParagraphStyle new];
    p.alignment = NSTextAlignmentCenter;
    p.lineSpacing = l == _titleLabel ? 2 : 0.5;
    l.attributedText = [[NSAttributedString alloc] initWithString:l.text attributes:@{ NSFontAttributeName : l.font, NSForegroundColorAttributeName : l.textColor, NSParagraphStyleAttributeName : p }];
  }
}
- (void)setAttributedTitle:(NSAttributedString *)t { _attributedTitle = [t copy]; [self simStyle]; }
- (void)setAttributedMessage:(NSAttributedString *)t { _attributedMessage = [t copy]; [self simStyle]; }
- (void)simStyle {
  if (_attributedTitle) _titleLabel.attributedText = _attributedTitle;
  if (_attributedMessage) _messageLabel.attributedText = _attributedMessage;
  [self.viewIfLoaded setNeedsLayout];
}
- (void)setContentViewController:(UIViewController *)c {
  if (c == _contentViewController) return;
  [_contentViewController willMoveToParentViewController:nil]; [_contentViewController.viewIfLoaded removeFromSuperview]; [_contentViewController removeFromParentViewController];
  _contentViewController = c;
  if (self.viewIfLoaded) [self simAddContent];
}
- (void)simAddContent {
  if (!_contentViewController) return;
  [self addChildViewController:_contentViewController]; [_panel addSubview:_contentViewController.view]; [_contentViewController didMoveToParentViewController:self];
  [self.view setNeedsLayout];
}
- (void)preferredContentSizeDidChangeForChildContentContainer:(id<UIContentContainer>)c { [super preferredContentSizeDidChangeForChildContentContainer:c]; if (c == _contentViewController) [self.view setNeedsLayout]; }
// Puts the content at y and returns where it ends.
- (CGFloat)simPlaceContent:(CGFloat)y width:(CGFloat)w {
  CGFloat h = _contentViewController.preferredContentSize.height;
  _contentViewController.view.frame = CGRectMake(0, y, w, h);
  return y + h;
}
- (void)addAction:(UIAlertAction *)a {
  if (a.style == UIAlertActionStyleCancel) for (UIAlertAction *b in _actions) if (b.style == UIAlertActionStyleCancel) [NSException raise:NSInternalInconsistencyException format:@"UIAlertController can only have one action with a style of UIAlertActionStyleCancel"];
  [_actions addObject:a];
  [self simChanged];
}
- (void)setPreferredAction:(UIAlertAction *)a { _preferredAction = a; [self simChanged]; }
- (void)simChanged { if (_buttons) { [self simFill]; [self.view setNeedsLayout]; } }
- (void)addTextFieldWithConfigurationHandler:(void (^)(UITextField *))h {
  if (_preferredStyle != UIAlertControllerStyleAlert) [NSException raise:NSInternalInconsistencyException format:@"Text fields can only be added to an alert controller of style UIAlertControllerStyleAlert"];
  UITextField *f = [UITextField new];
  f.font = [UIFont systemFontOfSize:SIMSystemVersion() >= 26 ? 17 : 13];
  f.simInAlert = YES;
  f.borderStyle = UITextBorderStyleRoundedRect;
  [_fields addObject:f];
  if (h) h(f);
  [self simChanged];
}
// On iOS 27 an action sheet is a popover beside its source. Without a source it stands in the middle, like an alert, with a plain title.
- (BOOL)simGlass { return SIMSystemVersion() >= 26; }
- (BOOL)simInPopover { return (self.simGlass || SIMIsPad()) && _preferredStyle == UIAlertControllerStyleActionSheet && SIMHasSource(self.popoverPresentationController); }
- (CGSize)preferredContentSize {
  if (!self.simInPopover) return [super preferredContentSize];
  [self loadViewIfNeeded];
  return self.simGlass ? CGSizeMake(GlassBubble(), [self simLayoutGlass]) : CGSizeMake(304, [self simLayoutRows]);
}
- (UILabel *)simLabel:(NSString *)t size:(CGFloat)z weight:(UIFontWeight)w {
  UILabel *l = [UILabel new];
  l.numberOfLines = 0;
  l.textAlignment = self.simGlass ? _simIsSystems ? NSTextAlignmentLeft : NSTextAlignmentNatural : NSTextAlignmentCenter;
  l.font = [UIFont systemFontOfSize:z weight:w];
  if (_preferredStyle == UIAlertControllerStyleActionSheet && !self.simGlass) l.textColor = UIColor.secondaryLabelColor;
  l.text = t;
  [_panel addSubview:l];
  return l;
}
- (void)loadView {
  _UIAlertControllerView *v = [[_UIAlertControllerView alloc] initWithFrame:SIMWindowBounds()];
  v.owner = self;
  self.view = v;
  BOOL sheet = _preferredStyle == UIAlertControllerStyleActionSheet && !self.simGlass, bubble = self.simInPopover;
  if (bubble) [v addSubview:_panel = [UIView new]]; else _panel = Panel(v, sheet ? 13 : 14);
  _titleLabel = [self simLabel:self.title size:sheet ? 13 : 17 weight:UIFontWeightSemibold];
  if (self.simGlass && !bubble && _preferredStyle == UIAlertControllerStyleActionSheet) { _titleLabel.font = [UIFont systemFontOfSize:17]; _titleLabel.textAlignment = NSTextAlignmentCenter; }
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
  [self simSpace];
  [self simStyle];
  [self simAddContent];
  [self simFill];
}
// The fields and buttons. Apps may add them as late as in viewDidLoad.
- (void)simFill {
  for (UITextField *f in _fields) [_panel addSubview:f];
  for (UIView *b in _buttons) [b removeFromSuperview];
  for (UIView *l in _lines) [l removeFromSuperview];
  [_bottom removeFromSuperview]; _bottom = nil;
  _buttons = [NSMutableArray new]; _lines = [NSMutableArray new];
  BOOL sheet = _preferredStyle == UIAlertControllerStyleActionSheet && !self.simGlass, bubble = self.simInPopover;
  // Cancel goes last in a list and first in a pair.
  NSMutableArray<UIAlertAction *> *order = [_actions mutableCopy];
  UIAlertAction *cancel = nil;
  for (UIAlertAction *a in _actions) if (a.style == UIAlertActionStyleCancel) cancel = a;
  if (cancel && bubble) { [order removeObject:cancel]; cancel = nil; }  // touching outside does that
  if (cancel) { [order removeObject:cancel]; [order insertObject:cancel atIndex:!sheet && _actions.count == 2 ? 0 : order.count]; }
  for (UIAlertAction *a in order) {
    _UIAlertButton *b = [_UIAlertButton new];
    b.action = a;
    b.label = [UILabel new];
    b.label.text = a.title;
    b.label.font = [UIFont systemFontOfSize:sheet ? 20 : 17 weight:self.simGlass ? UIFontWeightMedium : a == (_preferredAction ?: cancel) ? UIFontWeightSemibold : UIFontWeightRegular];
    b.simGlass = self.simGlass;
    b.simPreferred = self.simGlass && a == _preferredAction && a.style != UIAlertActionStyleDestructive;
    [b addSubview:b.label];
    a->_button = b;
    b.enabled = a.enabled;
    [b simStateChanged];
    [b addTarget:self action:@selector(simChoose:) forControlEvents:UIControlEventTouchUpInside];
    if (sheet && a == cancel) { _bottom = Panel(self.view, 13); _bottom.backgroundColor = UIColor.secondarySystemGroupedBackgroundColor; [_bottom addSubview:b]; }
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
  UIAlertAction *cancel = nil;
  for (UIAlertAction *a in _actions) if (a.style == UIAlertActionStyleCancel) cancel = a;
  if (cancel || self.simInPopover) [self dismissViewControllerAnimated:YES completion:^{ if (cancel && cancel->_handler) cancel->_handler(cancel); }];
}
- (void)viewDidLayoutSubviews {
  if (_fields.count) SIMFollowKeyboard(self.view);
  [super viewDidLayoutSubviews];
  if (self.simGlass) [self simLayoutGlass]; else [self simLayoutRows];
}
// Returns the height, for a popover.
- (CGFloat)simLayoutRows {
  BOOL sheet = _preferredStyle == UIAlertControllerStyleActionSheet;
  CGRect b = self.view.bounds;
  UIEdgeInsets safe = self.view.window ? self.view.window.safeAreaInsets : SIMScreenSafeArea();
  CGFloat px = 1 / UIScreen.mainScreen.scale, w = self.simInPopover ? 304 : sheet ? b.size.width - 16 : 270, m = 16, y;
  // Measured on iOS 18.0: 19 2/3 above the title, 3 2/3 between, 20 2/3 below.
  CGSize t = _titleLabel.text.length ? [_titleLabel sizeThatFits:CGSizeMake(w - 2 * m, 0)] : CGSizeZero, s = _messageLabel.text.length ? [_messageLabel sizeThatFits:CGSizeMake(w - 2 * m, 0)] : CGSizeZero;
  y = sheet ? 44 / 3.0 : 59 / 3.0;
  _titleLabel.frame = CGRectMake(m, y, w - 2 * m, t.height);
  y += t.height + (t.height && s.height ? (sheet ? 19 / 3.0 : 11 / 3.0) : 0);
  _messageLabel.frame = CGRectMake(m, y, w - 2 * m, s.height);
  y += s.height;
  for (UITextField *f in _fields) { y += f == _fields.firstObject ? 62 / 3.0 : 6; f.frame = CGRectMake(15, y, w - 30, 92 / 3.0); y += 92 / 3.0; }
  if (t.height || s.height || _fields.count) y = ceil((y + (sheet ? (t.height && s.height ? 74 : 44) : _fields.count ? 36 : 62) / 3.0) / px - 1e-3) * px; else y = 0;
  if (_contentViewController) y = [self simPlaceContent:y width:w];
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
  if (self.simInPopover) { _panel.frame = CGRectMake(self.view.simBarInsets.left, self.view.simBarInsets.top, w, y); return y; }
  if (sheet) {
    CGFloat end = b.size.height - MAX(8, safe.bottom);
    if (_bottom) { _bottom.frame = CGRectMake(8, end - row, w, row); end -= row + 8; }
    _panel.frame = CGRectMake(8, end - y, w, y);
    _panel.hidden = y == 0;
  } else {
    CGFloat mid = (safe.top + b.size.height - MAX(safe.bottom, SIMKeyboardOverlap(self.view))) / 2;
    _panel.frame = CGRectMake(ceil((b.size.width - w) / 2 / px) * px, floor((mid - y / 2) / px) * px, w, y);
  }
  return y;
}
// Measured on iOS 27.2 with test-apps/04-settings-uikit and 11-sheets-uikit. Returns the height.
- (CGFloat)simLayoutGlass {
  BOOL bubble = self.simInPopover;
  CGFloat px = 1 / UIScreen.mainScreen.scale, w = bubble ? GlassBubble() : 320, m = 30, y = 22;
  CGSize t = _titleLabel.text.length ? [_titleLabel sizeThatFits:CGSizeMake(w - 2 * m, 0)] : CGSizeZero, s = _messageLabel.text.length ? [_messageLabel sizeThatFits:CGSizeMake(w - 2 * m, 0)] : CGSizeZero;
  _titleLabel.frame = CGRectMake(m, y, w - 2 * m, t.height);
  y += t.height + (t.height && s.height ? round(22 / 3.0 / px) * px : 0);
  _messageLabel.frame = CGRectMake(m, y, w - 2 * m, s.height);
  y += s.height;
  for (UITextField *f in _fields) { y += f == _fields.firstObject ? 16 : 8; f.frame = CGRectMake(15, y, w - 30, 48); y += 48; }
  y = _fields.count ? y + 20 : t.height || s.height ? round((y + 61 / 3.0) / px) * px : 16;
  if (_contentViewController) y = [self simPlaceContent:y width:w];
  BOOL pair = _buttons.count == 2 && !bubble;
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
  if (bubble) { _panel.frame = CGRectMake(self.view.simBarInsets.left, self.view.simBarInsets.top, w, y); return y; }
  CGRect b = self.view.bounds;
  UIEdgeInsets safe = self.view.window ? self.view.window.safeAreaInsets : SIMScreenSafeArea();
  CGFloat mid = (safe.top + b.size.height - MAX(safe.bottom, SIMKeyboardOverlap(self.view))) / 2;
  _panel.frame = CGRectMake((b.size.width - w) / 2, floor((mid - y / 2) / px + 0.5) * px, w, y);
  return y;
}
- (NSArray<UIView *> *)simParts { NSMutableArray *a = [NSMutableArray arrayWithObject:_panel]; if (_bottom) [a addObject:_bottom]; return a; }
@end
@implementation _UIAlertControllerView
- (NSString *)simAccessibilityRole { return @"sheet"; }
- (BOOL)isAccessibilityElement { return SIMSpeaks(self, YES); }
- (NSString *)accessibilityLabel { return _owner.title ?: _owner.message; }
- (NSArray *)simAccessibilityChildren { return [_owner simParts]; }
- (CGRect)simAccessibilityRect { CGRect r = CGRectNull; for (UIView *v in [_owner simParts]) r = CGRectUnion(r, v.frame); return r; }
@end
