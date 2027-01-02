// The bubble with Cut, Copy and Paste, and the handles at the ends of selected text.
#import "UIKitPrivate.h"

// Measured on iOS 18.0.
static const CGFloat kArrow = 8, kPad = 16, kBall = 8;
// On iOS 27.2 the menu is a glass capsule without an arrow. Measured with test-apps/12-text-uikit.
static BOOL Glass(void) { return SIMSystemVersion() >= 26; }
static CGFloat Height(void) { return Glass() ? 44 : 40; }
static CGFloat PageButton(void) { return Glass() ? 36 : 33.67; }
static CGFloat Inset(void) { return Glass() ? 4 : 0; }

@interface _UIEditMenuPanel : UIView
@property(nonatomic) CGFloat tip;    // where the arrow points, in the panel
@property(nonatomic) BOOL below;     // the panel is below its target
@end
@implementation _UIEditMenuPanel { UIView *_fill; }
- (instancetype)initWithFrame:(CGRect)f {
  if ((self = [super initWithFrame:f])) {
    _fill = Glass() ? [[SIMGlassView alloc] initWithKind:SR_GLASS_REGULAR] : [UIView new];
    _fill.userInteractionEnabled = NO;
    [self addSubview:_fill];
    if (!Glass()) self.layer.shadowOpacity = 0.17; self.layer.shadowRadius = 13; self.layer.shadowOffset = CGSizeMake(0, 3);
  }
  return self;
}
- (UIBezierPath *)simShape {
  CGFloat w = self.bounds.size.width, top = _below ? kArrow : 0, s = _below ? -1 : 1, base = _below ? kArrow : Height(), x = MIN(MAX(_tip, 22), w - 22);
  UIBezierPath *p = [UIBezierPath bezierPathWithRoundedRect:CGRectMake(0, top, w, Height()) cornerRadius:12];
  // Around the same way as the rectangle, so that the overlap is filled.
  [p moveToPoint:CGPointMake(x + s * 10.5, base - s)];
  [p addLineToPoint:CGPointMake(x + s * 10.5, base)];
  [p addCurveToPoint:CGPointMake(x + s * 5.3, base + s * 2.3) controlPoint1:CGPointMake(x + s * 8, base) controlPoint2:CGPointMake(x + s * 6.6, base + s)];
  [p addLineToPoint:CGPointMake(x + s * 1.4, base + s * 6.4)];
  [p addQuadCurveToPoint:CGPointMake(x - s * 1.4, base + s * 6.4) controlPoint:CGPointMake(x, base + s * 8.3)];
  [p addLineToPoint:CGPointMake(x - s * 5.3, base + s * 2.3)];
  [p addCurveToPoint:CGPointMake(x - s * 10.5, base) controlPoint1:CGPointMake(x - s * 6.6, base + s) controlPoint2:CGPointMake(x - s * 8, base)];
  [p addLineToPoint:CGPointMake(x - s * 10.5, base - s)];
  [p closePath];
  return p;
}
- (void)layoutSubviews {
  [super layoutSubviews];
  _fill.frame = self.bounds;
  if (Glass()) return;
  UIBezierPath *p = [self simShape];
  _fill.backgroundColor = [UIColor colorWithDynamicProvider:^(UITraitCollection *t) { return [UIColor colorWithWhite:(t.userInterfaceStyle == UIUserInterfaceStyleDark ? 31 : 246) / 255.0 alpha:1]; }];
  CAShapeLayer *m = [CAShapeLayer new];
  m.path = p.CGPath;
  _fill.layer.mask = m;
  self.layer.shadowPath = p.CGPath;
}
// Glass fades by itself: a group with an opacity would hide from it what is behind.
- (void)simFade:(CGFloat)a { if (Glass()) for (UIView *v in self.subviews) v.alpha = a; else self.alpha = a; }
@end

@interface _UIEditMenuItem : UIView
@property(nonatomic) UILabel *label;
@property(nonatomic) UIImageView *image;
@property(nonatomic) UIView *line;
@property(nonatomic) BOOL round;  // on glass, the button to another page
@property(nonatomic, copy) void (^chosen)(void);
@end
@implementation _UIEditMenuItem
- (BOOL)isAccessibilityElement { return SIMSpeaks(self, YES); }
- (void)simLit:(BOOL)on { self.backgroundColor = on ? [UIColor.labelColor colorWithAlphaComponent:0.12] : _round ? UIColor.quaternarySystemFillColor : nil; }
- (void)touchesBegan:(NSSet *)t withEvent:(UIEvent *)e { [self simLit:YES]; }
- (void)touchesMoved:(NSSet *)t withEvent:(UIEvent *)e { [self simLit:[self pointInside:[[t anyObject] locationInView:self] withEvent:e]]; }
- (void)touchesCancelled:(NSSet *)t withEvent:(UIEvent *)e { [self simLit:NO]; }
- (void)touchesEnded:(NSSet *)t withEvent:(UIEvent *)e {
  [self simLit:NO];
  if ([self pointInside:[[t anyObject] locationInView:self] withEvent:e] && _chosen) _chosen();
}
@end

@interface SIMEditMenu ()
@end
static __weak SIMEditMenu *gOpen;
static NSTimeInterval gClosedAt;

@implementation SIMEditMenu {
  __weak UIView *_view;
  _UIEditMenuPanel *_panel; UIView *_items;
  NSArray<UIMenuElement *> *_all;
  NSUInteger _from;  // the first element on this page
  CGRect _target;
  UIEditMenuArrowDirection _way;
  void (^_closed)(void);
}
+ (SIMEditMenu *)open { return gOpen; }
+ (NSTimeInterval)closedAt { return gClosedAt; }
+ (void)touchBeganAt:(CGPoint)p {
  SIMEditMenu *m = gOpen;
  if (m && !CGRectContainsPoint(m->_panel.frame, p)) [m close];
}
// Inline groups become items of their own.
static void Flatten(NSArray<UIMenuElement *> *from, NSMutableArray *to) {
  for (UIMenuElement *e in from) {
    if ([e isKindOfClass:[UIMenu class]] && (((UIMenu *)e).options & UIMenuOptionsDisplayInline || !e.title.length)) { Flatten(((UIMenu *)e).children, to); continue; }
    UIMenuElementAttributes a = [e isKindOfClass:[UIAction class]] ? ((UIAction *)e).attributes : [e isKindOfClass:[UICommand class]] ? ((UICommand *)e).attributes : 0;
    if (a & (UIMenuElementAttributesHidden | UIMenuElementAttributesDisabled)) continue;
    if ([e isKindOfClass:[UIAction class]] || [e isKindOfClass:[UICommand class]] || [e isKindOfClass:[UIMenu class]]) [to addObject:e];
  }
}
+ (instancetype)showElements:(NSArray<UIMenuElement *> *)elements at:(CGRect)target in:(UIView *)view arrow:(UIEditMenuArrowDirection)way closed:(void (^)(void))closed {
  NSMutableArray *all = [NSMutableArray new];
  Flatten(elements, all);
  [gOpen close];
  if (!all.count || !view.window) return nil;
  SIMEditMenu *m = [self new];
  m->_view = view; m->_all = all; m->_way = way; m->_closed = [closed copy];
  m->_panel = [_UIEditMenuPanel new];
  m->_items = [UIView new];
  [m->_panel addSubview:m->_items];
  objc_setAssociatedObject(m->_panel, @selector(open), m, OBJC_ASSOCIATION_RETAIN_NONATOMIC);  // lives as long as it shows
  m->_target = target;
  gOpen = m;
  [UIView performWithoutAnimation:^{ [m simBuild]; [view.window addSubview:m->_panel]; [m->_panel simFade:0]; [m->_panel layoutIfNeeded]; }];
  [UIView animateWithDuration:0.15 animations:^{ [m->_panel simFade:1]; }];
  return m;
}
- (UIView *)view { return _view; }
- (UIView *)panel { return _panel; }
- (CGRect)frame { return _panel.frame; }
- (void)move:(CGRect)target { if (!CGRectEqualToRect(target, _target)) { _target = target; [UIView performWithoutAnimation:^{ [self simPlace]; }]; } }
- (void)close {
  if (gOpen != self) return;
  gOpen = nil;
  gClosedAt = SIMNow();
  _UIEditMenuPanel *p = _panel;
  p.userInteractionEnabled = NO;
  [UIView animateWithDuration:0.15 animations:^{ [p simFade:0]; } completion:^(BOOL f) { [p removeFromSuperview]; }];
  if (_closed) _closed();
}
- (_UIEditMenuItem *)simItem:(NSString *)title image:(UIImage *)image label:(NSString *)name {
  _UIEditMenuItem *i = [_UIEditMenuItem new];
  i.accessibilityLabel = name;
  if (title.length) {
    i.label = [UILabel new];
    i.label.text = title;
    i.label.font = [UIFont systemFontOfSize:15];
    i.label.isAccessibilityElement = NO;
    [i addSubview:i.label];
  } else {
    i.image = [[UIImageView alloc] initWithImage:image];
    i.image.tintColor = UIColor.labelColor;
    i.image.isAccessibilityElement = NO;
    [i addSubview:i.image];
  }
  return i;
}
- (void)simBuild {
  for (UIView *v in _items.subviews.copy) [v removeFromSuperview];
  CGFloat most = _view.window.bounds.size.width - 32 - 2 * Inset(), x = Inset();
  NSMutableArray<_UIEditMenuItem *> *shown = [NSMutableArray new];
  NSMutableArray<NSNumber *> *widths = [NSMutableArray new];
  __weak SIMEditMenu *me = self;
  CGFloat all = 0;
  for (NSUInteger n = _from; n < _all.count; n++) {
    UIMenuElement *e = _all[n];
    _UIEditMenuItem *i = [self simItem:e.title image:e.image label:e.title];
    if ([e isKindOfClass:[UIAction class]] && ((UIAction *)e).attributes & UIMenuElementAttributesDestructive) i.label.textColor = UIColor.systemRedColor;
    i.chosen = ^{ [me simChoose:e]; };
    CGFloat w = SIMCeilToPixel((i.label ? i.label.intrinsicContentSize.width : i.image.intrinsicContentSize.width)) + 2 * kPad;
    [shown addObject:i]; [widths addObject:@(w)];
    all += w;
  }
  BOOL back = _from > 0;
  NSUInteger count = shown.count;
  if (all + (back ? PageButton() : 0) > most) {
    CGFloat room = most - PageButton() - (back ? PageButton() : 0), used = 0;
    for (count = 0; count < shown.count && (used + widths[count].doubleValue <= room || !count); count++) used += widths[count].doubleValue;
  }
  NSUInteger next = _from + count;
  UIImage *(^chevron)(NSString *) = ^(NSString *n) { return [[UIImage systemImageNamed:n] imageByApplyingSymbolConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:Glass() ? 17 : 15 weight:UIImageSymbolWeightSemibold]]; };
  [shown removeObjectsInRange:NSMakeRange(count, shown.count - count)];
  if (back) {
    _UIEditMenuItem *b = [self simItem:nil image:chevron(@"chevron.backward") label:Glass() ? @"Previous Page" : @"Back"];
    b.chosen = ^{ [me simPage:0]; };
    [shown insertObject:b atIndex:0]; [widths insertObject:@(PageButton()) atIndex:0];
  }
  if (next < _all.count) {
    _UIEditMenuItem *f = [self simItem:nil image:chevron(@"chevron.forward") label:Glass() ? @"Next Page" : @"Forward"];
    f.chosen = ^{ [me simPage:next]; };
    [widths removeObjectsInRange:NSMakeRange(shown.count, widths.count - shown.count)];
    [shown addObject:f]; [widths addObject:@(PageButton())];
  }
  CGFloat px = 1 / UIScreen.mainScreen.scale;
  for (NSUInteger n = 0; n < shown.count; n++) {
    _UIEditMenuItem *i = shown[n];
    CGFloat w = widths[n].doubleValue;
    i.frame = CGRectMake(x, 0, w, Height());
    UIView *in = i.label ?: i.image;
    CGSize s = in.intrinsicContentSize;
    in.frame = CGRectMake((w - s.width) / 2, i.label ? 11 : (Height() - s.height) / 2, s.width, s.height);
    if (Glass()) {
      if (i.image && ((back && !n) || (next < _all.count && n + 1 == shown.count))) {
        // A round button to more items.
        i.frame = CGRectMake(x - (n ? 2 : 0), 4, w, w);
        i.layer.cornerRadius = w / 2;
        i.backgroundColor = UIColor.quaternarySystemFillColor;
        i.round = YES;
        in.frame = CGRectMake((w - s.width) / 2, (w - s.height) / 2, s.width, s.height);
        x -= 2;
      } else {
        in.frame = CGRectMake((w - s.width) / 2, (Height() - s.height) / 2, s.width, s.height);
        if (n && !shown[n - 1].round) {
          i.line = [[UIView alloc] initWithFrame:CGRectMake(0, 13, 1, 18)];
          i.line.backgroundColor = [UIColor colorWithDynamicProvider:^(UITraitCollection *t) { return t.userInterfaceStyle == UIUserInterfaceStyleDark ? [UIColor colorWithRed:118 / 255.0 green:118 / 255.0 blue:128 / 255.0 alpha:0.3] : [UIColor colorWithRed:60 / 255.0 green:60 / 255.0 blue:67 / 255.0 alpha:0.12]; }];
          [i addSubview:i.line];
        }
      }
    } else if (n) {
      i.line = [[UIView alloc] initWithFrame:CGRectMake(0, 0, px, Height())];
      i.line.backgroundColor = [UIColor colorWithDynamicProvider:^(UITraitCollection *t) { return [UIColor colorWithWhite:(t.userInterfaceStyle == UIUserInterfaceStyleDark ? 97 : 200) / 255.0 alpha:1]; }];
      [i addSubview:i.line];
    }
    [_items addSubview:i];
    x += w;
  }
  x += Inset();
  if (SIMAppIsRightToLeft()) for (_UIEditMenuItem *i in shown) {  // the lines are on the side of the item before
    i.frame = CGRectMake(x - CGRectGetMaxX(i.frame), 0, i.frame.size.width, Height());
    i.line.frame = CGRectMake(i.frame.size.width - px, 0, px, Height());
  }
  _items.layer.cornerRadius = Glass() ? Height() / 2 : 12;
  _items.clipsToBounds = YES;
  _items.frame = CGRectMake(0, 0, x, Height());
  [self simPlace];
}
- (void)simPlace {
  UIWindow *w = _view.window;
  CGFloat k = UIScreen.mainScreen.scale, width = _items.frame.size.width, mid = CGRectGetMidX(_target);
  CGFloat x = MIN(MAX(mid - width / 2, kPad), w.bounds.size.width - kPad - width), away = Glass() ? 15 : 6 + kArrow, y = _target.origin.y - away - Height();
  CGFloat bottom = w.bounds.size.height - MAX(SIMScreenSafeArea().bottom, SIMKeyboardHeight());
  BOOL fitsAbove = y >= SIMScreenSafeArea().top, fitsBelow = CGRectGetMaxY(_target) + away + Height() <= bottom;
  _panel.below = _way == UIEditMenuArrowDirectionUp ? fitsBelow || !fitsAbove : !fitsAbove && fitsBelow;
  if (_panel.below) y = CGRectGetMaxY(_target) + (Glass() ? away : 6);
  y = MAX(y, SIMScreenSafeArea().top);
  _panel.frame = CGRectMake(round(x * k) / k, round(y * k) / k, width, Height() + (Glass() ? 0 : kArrow));
  _panel.tip = mid - _panel.frame.origin.x;
  _items.frame = CGRectMake(0, _panel.below && !Glass() ? kArrow : 0, width, Height());
  [_panel setNeedsLayout];
}
- (void)simPage:(NSUInteger)from { _from = from; [UIView performWithoutAnimation:^{ [self simBuild]; }]; }
- (void)simChoose:(UIMenuElement *)e {
  UIView *v = _view;
  if ([e isKindOfClass:[UIMenu class]]) {
    NSMutableArray *all = [NSMutableArray new];
    Flatten(((UIMenu *)e).children, all);
    if (all.count) { _all = all; [self simPage:0]; }
    return;
  }
  [self close];
  if ([e isKindOfClass:[UIAction class]]) [(UIAction *)e simPerformFrom:v];
  else SIMSendCommand((UICommand *)e, v.isFirstResponder ? v : UIApplication.sharedApplication.simFirstResponder ?: v);
}

static UIMenu *Inline(UIMenuIdentifier name, NSString *title, void (^does)(UIResponder *from)) {
  UIAction *a = [UIAction actionWithTitle:title image:nil identifier:nil handler:^(UIAction *x) { does([x.sender isKindOfClass:[UIResponder class]] ? x.sender : UIApplication.sharedApplication.simFirstResponder); }];
  return [UIMenu menuWithTitle:@"" image:nil identifier:name options:UIMenuOptionsDisplayInline children:@[ a ]];
}
static void Present(UIViewController *c, UIResponder *from) {
  while (from && ![from isKindOfClass:[UIViewController class]]) from = from.nextResponder;
  if ([from isKindOfClass:[UIViewController class]]) [(UIViewController *)from presentViewController:c animated:YES completion:nil];
}
// What the system adds for text, in its order. Translate and Search Web are left out. AutoFill has nothing to offer here.
static void AddForText(UIView<UITextInput> *t, NSMutableArray *out) {
  BOOL field = [t isKindOfClass:[UITextField class]], view = [t isKindOfClass:[UITextView class]];
  if (!field && !view) return;
  if (t.isFirstResponder && (field || ((UITextView *)t).isEditable)) [out addObject:Inline(UIMenuAutoFill, @"AutoFill", ^(UIResponder *from) {})];
  NSString *chosen = t.isSecureTextEntry || !t.selectedTextRange || t.selectedTextRange.isEmpty ? nil : [t textInRange:t.selectedTextRange];
  if (!chosen.length) return;
  [out addObject:Inline(UIMenuLookup, @"Look Up", ^(UIResponder *from) { Present([[UIReferenceLibraryViewController alloc] initWithTerm:chosen], from); })];
  [out addObject:Inline(UIMenuShare, @"Share…", ^(UIResponder *from) { Present([[UIActivityViewController alloc] initWithActivityItems:@[ chosen ] applicationActivities:nil], from); })];
}
+ (NSArray<UIMenuElement *> *)standardActionsFor:(UIResponder *)r {
  NSArray *titles = @[ @"Cut", @"Copy", @"Paste", @"Select", @"Select All" ];
  // Written out, because a selector looked up by name lacks its types here, and == then says it is another one.
  const SEL actions[] = {@selector(cut:), @selector(copy:), @selector(paste:), @selector(select:), @selector(selectAll:)};
  NSMutableArray *edit = [NSMutableArray new], *out = [NSMutableArray new];
  for (int i = 0; i < 5; i++) {
    SEL s = actions[i];
    // The responder chain is asked, as it will be when the action is sent.
    if ([r targetForAction:s withSender:UIMenuController.sharedMenuController]) [edit addObject:[UICommand commandWithTitle:titles[i] image:nil action:s propertyList:nil]];
  }
  if (edit.count) [out addObject:[UIMenu menuWithTitle:@"" image:nil identifier:UIMenuStandardEdit options:UIMenuOptionsDisplayInline children:edit]];
  if ([r conformsToProtocol:@protocol(UITextInput)]) AddForText((UIView<UITextInput> *)r, out);
  for (UIMenuItem *i in UIMenuController.sharedMenuController.menuItems)
    if ([r targetForAction:i.action withSender:UIMenuController.sharedMenuController]) [out addObject:[UICommand commandWithTitle:i.title image:nil action:i.action propertyList:nil]];
  return out;
}
@end

#pragma mark Selected text

// The system's blue has measured colours of its own; those of other tints are derived.
static BOOL SystemBlue(UIColor *c, UIView *v) { return [[c resolvedColorWithTraitCollection:v.traitCollection] isEqual:[UIColor.systemBlueColor resolvedColorWithTraitCollection:v.traitCollection]]; }
@implementation _UITextHandle { UIView *_stem, *_ball; }
@synthesize customShape = _customShape;
- (NSDirectionalRectEdge)direction { return _start ? NSDirectionalRectEdgeTop : NSDirectionalRectEdgeBottom; }
- (void)setDirection:(NSDirectionalRectEdge)d { _start = d == NSDirectionalRectEdgeTop || d == NSDirectionalRectEdgeLeading; }
- (BOOL)isVertical { return YES; }
- (CGRect)preferredFrameForRect:(CGRect)caret { return CGRectMake(CGRectGetMidX(caret) - kBall - 12, CGRectGetMidY(caret) - caret.size.height / 2 - kBall - 12, 2 * kBall + 24, caret.size.height + 2 * kBall + 24); }
- (instancetype)initWithFrame:(CGRect)f {
  if ((self = [super initWithFrame:f])) {
    _stem = [UIView new]; _ball = [UIView new];
    _ball.layer.cornerRadius = kBall;
    _ball.layer.shadowOpacity = 0.2; _ball.layer.shadowRadius = 4; _ball.layer.shadowOffset = CGSizeMake(0, 2);
    _stem.userInteractionEnabled = _ball.userInteractionEnabled = NO;
    [self addSubview:_stem]; [self addSubview:_ball];
  }
  return self;
}
- (void)touchesBegan:(NSSet *)t withEvent:(UIEvent *)e { if (_moved) _moved(self, [t anyObject]); }
- (void)touchesMoved:(NSSet *)t withEvent:(UIEvent *)e { if (_moved) _moved(self, [t anyObject]); }
- (void)touchesEnded:(NSSet *)t withEvent:(UIEvent *)e { if (_moved) _moved(self, [t anyObject]); }
- (void)touchesCancelled:(NSSet *)t withEvent:(UIEvent *)e { if (_moved) _moved(self, [t anyObject]); }
// The stem's middle is at the view's middle.
- (void)simShow:(CGRect)caret color:(UIColor *)c {
  self.bounds = CGRectMake(0, 0, 2 * kBall + 24, caret.size.height + 2 * kBall + 24);
  self.center = CGPointMake(caret.origin.x + 1, CGRectGetMidY(caret));
  CGFloat x = self.bounds.size.width / 2, top = kBall + 12, end = top + caret.size.height;
  _stem.frame = CGRectMake(x - 1, top, 2, caret.size.height);
  _stem.layer.cornerRadius = 1;
  _ball.frame = CGRectMake(x - kBall, (_start ? top - 5.67 : end + 5.67) - kBall, 2 * kBall, 2 * kBall);
  CGFloat r, g, b, a;
  [[c resolvedColorWithTraitCollection:self.traitCollection] getRed:&r green:&g blue:&b alpha:&a];
  _stem.backgroundColor = _ball.backgroundColor = SystemBlue(c, self) ? [UIColor colorWithRed:20 / 255.0 green:111 / 255.0 blue:225 / 255.0 alpha:1] : [UIColor colorWithRed:r * 0.79 + 0.08 green:g * 0.75 + 0.07 blue:b * 0.79 + 0.08 alpha:a];
}
@end

UIColor *SIMSelectionColor(UIView *v) {
  BOOL dark = v.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark;
  if (Glass() && SystemBlue(v.tintColor, v)) return dark ? [UIColor colorWithRed:0 green:116 / 255.0 blue:232 / 255.0 alpha:0.25] : [UIColor colorWithRed:0 green:85 / 255.0 blue:165 / 255.0 alpha:0.2];
  if (v.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark) return [v.tintColor colorWithAlphaComponent:0.2];
  CGFloat r, g, b, a;
  [[v.tintColor resolvedColorWithTraitCollection:v.traitCollection] getRed:&r green:&g blue:&b alpha:&a];
  return [UIColor colorWithRed:r * 0.7 green:g * 0.7 blue:b * 0.7 alpha:0.2];
}

@interface SIMEditMenuAnimator : NSObject <UIEditMenuInteractionAnimating>
@end
@implementation SIMEditMenuAnimator { NSMutableArray<void (^)(void)> *_during, *_after; }
- (instancetype)init { if ((self = [super init])) _during = [NSMutableArray new], _after = [NSMutableArray new]; return self; }
- (void)addAnimations:(void (^)(void))a { [_during addObject:[a copy]]; }
- (void)addCompletion:(void (^)(void))c { [_after addObject:[c copy]]; }
- (void)run {
  NSArray<void (^)(void)> *during = _during, *after = _after;
  if (!during.count && !after.count) return;
  [UIView animateWithDuration:0.2 animations:^{ for (void (^a)(void) in during) a(); } completion:^(BOOL done) { for (void (^c)(void) in after) c(); }];
}
@end
@interface SIMTextSelection () <SIMFrameClient>
@end
@implementation SIMTextSelection {
  __weak UIView<UITextInput> *_view;
  _UITextHandle *_start, *_end;
  __weak SIMEditMenu *_menu;
  NSRange _shownRange;   // what the menu is about
  NSUInteger _length;
  NSInteger _anchor;     // the other end while a handle is dragged
  CGPoint _grip;
  BOOL _framing;
}
- (instancetype)initWithView:(UIView<UITextInput> *)v {
  if ((self = [super init])) {
    _view = v;
    UILongPressGestureRecognizer *g = [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(simHeld:)];
    g.delegate = (id)self;
    [v addGestureRecognizer:g];
    _drags = [[SIMTextDrag alloc] initWithView:v menu:self];
  }
  return self;
}
- (void)dealloc { UIView *a = _start, *b = _end; [a removeFromSuperview]; [b removeFromSuperview]; }
- (NSRange)simRange { return _view.selectedTextRange.simRange; }
- (NSUInteger)simLength { return (NSUInteger)_view.endOfDocument->_at; }
- (BOOL)gestureRecognizerShouldBegin:(UIGestureRecognizer *)g {
  if ([_view isKindOfClass:[UITextView class]] && [(UITextView *)_view simHoldsItemAt:[g locationInView:_view]]) return NO;  // it has a menu of its own
  return _view.canBecomeFirstResponder && ![_drags selectionAt:[g locationInView:_view]];
}
- (void)simHeld:(UIGestureRecognizer *)g {
  UIView<UITextInput> *v = _view;
  if (g.state == UIGestureRecognizerStateBegan && ![v becomeFirstResponder]) return;
  if (g.state == UIGestureRecognizerStateBegan || g.state == UIGestureRecognizerStateChanged) {
    NSInteger at = [v closestPositionToPoint:[g locationInView:v]]->_at;
    BOOL edits = ![v respondsToSelector:@selector(isEditable)] || [(UITextView *)v isEditable];
    if (edits) v.selectedTextRange = SIMTextRange(NSMakeRange((NSUInteger)at, 0));
    else if (g.state == UIGestureRecognizerStateBegan) v.selectedTextRange = SIMTextRange([(id<SIMKeyboardClient>)v simWordRangeAt:(NSUInteger)at]);
  } else if (g.state == UIGestureRecognizerStateEnded) [self showMenu];
}
- (void)tapped:(BOOL)same { if (same && SIMNow() - SIMEditMenu.closedAt > 0.4) [self showMenu]; }
- (CGRect)simCaret:(BOOL)end { NSRange r = self.simRange; return [_view caretRectForPosition:SIMPosition((NSInteger)(end ? NSMaxRange(r) : r.location))]; }
- (CGRect)simTarget {
  CGRect a = [self simCaret:NO], b = [self simCaret:YES], all;
  if (fabs(a.origin.y - b.origin.y) < 2) all = CGRectUnion(a, b);
  else all = CGRectMake(0, MIN(a.origin.y, b.origin.y), _view.bounds.size.width, CGRectGetMaxY(CGRectUnion(a, b)) - MIN(a.origin.y, b.origin.y));
  if ([_view isKindOfClass:[UIScrollView class]]) { CGRect in = CGRectIntersection(all, _view.bounds); if (!CGRectIsNull(in)) all = in; }
  return [_view convertRect:all toView:nil];
}
- (void)showMenu {
  UIView<UITextInput> *v = _view;
  if (!v.isFirstResponder || !v.window) return;
  NSArray *suggested = [SIMEditMenu standardActionsFor:v];
  NSRange r = self.simRange;
  UIMenu *own = [(id<SIMKeyboardClient>)v simEditMenuFor:r suggested:suggested];
  _shownRange = r; _length = self.simLength;
  __weak UIView<UITextInput> *weakView = v;
  _menu = [SIMEditMenu showElements:own ? own.children : suggested at:self.simTarget in:v arrow:UIEditMenuArrowDirectionAutomatic closed:^{
    UIView<UITextInput> *was = weakView;
    SIMEditMenuAnimator *b = [SIMEditMenuAnimator new];
    if ([was respondsToSelector:@selector(willDismissEditMenuWithAnimator:)]) [was willDismissEditMenuWithAnimator:b];
    [b run];
  }];
  if (_menu && [v respondsToSelector:@selector(willPresentEditMenuWithAnimator:)]) {
    SIMEditMenuAnimator *a = [SIMEditMenuAnimator new];
    [v willPresentEditMenuWithAnimator:a];
    [a run];
  }
  [self update];
}
- (void)update {
  UIView<UITextInput> *v = _view;
  BOOL on = v.isFirstResponder && v.window && self.simRange.length;
  if (on && !_start) {
    _start = [_UITextHandle new]; _start.start = YES;
    _end = [_UITextHandle new];
    __weak SIMTextSelection *me = self;
    _start.moved = _end.moved = ^(_UITextHandle *h, UITouch *t) { [me simDrag:h by:t]; };
  }
  if (!on) { [_start removeFromSuperview]; [_end removeFromSuperview]; }
  else [self simPlace];
  if ((on || _menu) && !_framing) { _framing = YES; SIMAddFrameClient(self); }
}
- (void)simPlace {
  UIView<UITextInput> *v = _view;
  UIWindow *w = v.window;
  for (_UITextHandle *h in @[ _start, _end ]) {
    CGRect c = [self simCaret:h == _end];
    // Scrolled out of the text's own view
    BOOL out = CGRectGetMidY(c) < v.bounds.origin.y - 4 || CGRectGetMidY(c) > CGRectGetMaxY(v.bounds) + 4 || c.origin.x < v.bounds.origin.x - 4 || c.origin.x > CGRectGetMaxX(v.bounds) + 4;
    [UIView performWithoutAnimation:^{
      h.hidden = out;
      if (h.superview != w) { SIMEditMenu *m = self->_menu; if (m.panel.superview == w) [w insertSubview:h belowSubview:m.panel]; else [w addSubview:h]; }
      CGRect at = [v convertRect:c toView:nil];
      at.size.width = 2;
      [h simShow:at color:v.tintColor];
    }];
  }
}
- (BOOL)simNeverSettles { return YES; }
// Whatever moves the text moves these, and an edit closes the menu.
- (BOOL)simFrameAtTime:(NSTimeInterval)now {
  UIView<UITextInput> *v = _view;
  SIMEditMenu *m = _menu;
  if (m && m != SIMEditMenu.open) m = _menu = nil;
  if (m && (!v.isFirstResponder || !v.window || !NSEqualRanges(self.simRange, _shownRange) || self.simLength != _length)) { [m close]; m = _menu = nil; }
  if (m) [m move:self.simTarget];
  BOOL on = v.isFirstResponder && v.window && self.simRange.length;
  if (on && _start) [self simPlace]; else { [_start removeFromSuperview]; [_end removeFromSuperview]; }
  _framing = on || m;
  return _framing;
}
- (void)simDrag:(_UITextHandle *)h by:(UITouch *)g {
  UIView<UITextInput> *v = _view;
  NSRange r = self.simRange;
  CGPoint p = [g locationInView:v];
  BOOL end = h == _end;
  if (g.phase == UITouchPhaseBegan) {
    CGRect c = [self simCaret:end];
    _anchor = (NSInteger)(end ? r.location : NSMaxRange(r));
    _grip = CGPointMake(c.origin.x - p.x, CGRectGetMidY(c) - p.y);
    [_menu close];
  }
  if (g.phase == UITouchPhaseMoved) {
    NSInteger at = [v closestPositionToPoint:CGPointMake(p.x + _grip.x, p.y + _grip.y)]->_at;
    // One character always stays selected, and the ends don't cross.
    if (end ? at <= _anchor : at >= _anchor) at = end ? _anchor + 1 : _anchor - 1;
    v.selectedTextRange = SIMTextRange(NSMakeRange((NSUInteger)MIN(at, _anchor), (NSUInteger)labs(at - _anchor)));
  }
  if (g.phase == UITouchPhaseEnded) [self showMenu];
}
@end

#pragma mark For apps

@implementation UIEditMenuConfiguration
+ (instancetype)configurationWithIdentifier:(id<NSCopying>)i sourcePoint:(CGPoint)p { UIEditMenuConfiguration *c = [self new]; c->_identifier = i ? [(id)i copy] : NSUUID.UUID; c->_sourcePoint = p; return c; }
@end
@implementation UIEditMenuInteraction { __weak SIMEditMenu *_menu; UIEditMenuConfiguration *_shown; }
@synthesize view = _view;
- (instancetype)initWithDelegate:(id<UIEditMenuInteractionDelegate>)d { if ((self = [super init])) _delegate = d; return self; }
- (void)willMoveToView:(UIView *)v { if (!v) [self dismissMenu]; }
- (void)didMoveToView:(UIView *)v { _view = v; }
- (CGRect)simTarget {
  UIView *v = _view;
  CGRect r = [_delegate respondsToSelector:@selector(editMenuInteraction:targetRectForConfiguration:)] ? [_delegate editMenuInteraction:self targetRectForConfiguration:_shown] : CGRectNull;
  if (CGRectIsNull(r)) r = (CGRect){_shown.sourcePoint, CGSizeZero};
  return [v convertRect:r toView:nil];
}
- (void)presentEditMenuWithConfiguration:(UIEditMenuConfiguration *)c {
  UIView *v = _view;
  if (!v.window) return;
  _shown = c;
  NSArray *suggested = [SIMEditMenu standardActionsFor:UIApplication.sharedApplication.simFirstResponder ?: v];
  if ([_delegate respondsToSelector:@selector(editMenuInteraction:menuForConfiguration:suggestedActions:)]) {
    UIMenu *m = [_delegate editMenuInteraction:self menuForConfiguration:c suggestedActions:suggested];
    if (m) suggested = m.children;
  }
  if ([_delegate respondsToSelector:@selector(editMenuInteraction:willPresentMenuForConfiguration:animator:)]) {
    SIMEditMenuAnimator *a = [SIMEditMenuAnimator new];
    [_delegate editMenuInteraction:self willPresentMenuForConfiguration:c animator:a];
    [a run];
  }
  __weak UIEditMenuInteraction *weakSelf = self;
  _menu = [SIMEditMenu showElements:suggested at:self.simTarget in:v arrow:c.preferredArrowDirection closed:^{
    UIEditMenuInteraction *me = weakSelf;
    id<UIEditMenuInteractionDelegate> d = me.delegate;
    if (![d respondsToSelector:@selector(editMenuInteraction:willDismissMenuForConfiguration:animator:)]) return;
    SIMEditMenuAnimator *a = [SIMEditMenuAnimator new];
    [d editMenuInteraction:me willDismissMenuForConfiguration:c animator:a];
    [a run];
  }];
}
- (void)dismissMenu { [_menu close]; _menu = nil; }
- (void)reloadVisibleMenu { if (_menu) [self presentEditMenuWithConfiguration:_shown]; }
- (void)updateVisibleMenuPositionAnimated:(BOOL)a { if (_menu) [_menu move:self.simTarget]; }
- (CGPoint)locationInView:(UIView *)v { return _shown ? [_view convertPoint:_shown.sourcePoint toView:v] : CGPointZero; }
@end
