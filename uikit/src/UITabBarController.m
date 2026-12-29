#import <objc/runtime.h>
#import "UIKitPrivate.h"
#import "SIMNib.h"

// Measured on iOS 18.0 and 27.2 with test-apps/06-store-uikit.
static BOOL Glass(void) { return SIMSystemVersion() >= 26; }
static const CGFloat kGlassTab = 94, kGlassStep = 86 + 2.0 / 3, kGlassHeight = 62;

@interface UITabBar ()
- (void)simReload;
@property(nonatomic) BOOL simShowsBackground;
@property(nonatomic, copy) void (^simTapped)(UITabBarItem *item);  // the tab bar controller's
@end
@interface UITabBarItem ()
@property(nonatomic, weak) UITabBar *simBar;
@end

@implementation UITabBarItem
- (instancetype)initWithTitle:(NSString *)t image:(UIImage *)i tag:(NSInteger)n { if ((self = [self init])) { self.title = t; self.image = i; self.tag = n; } return self; }
- (instancetype)initWithTitle:(NSString *)t image:(UIImage *)i selectedImage:(UIImage *)s { if ((self = [self initWithTitle:t image:i tag:0])) self.selectedImage = s; return self; }
- (instancetype)initWithTabBarSystemItem:(UITabBarSystemItem)n tag:(NSInteger)tag {
  NSArray<NSArray<NSString *> *> *all = @[ @[ @"More", @"ellipsis" ], @[ @"Favorites", @"star.fill" ], @[ @"Featured", @"star.fill" ], @[ @"Top Rated", @"star.fill" ], @[ @"Recents", @"clock.fill" ],
    @[ @"Contacts", @"person.crop.circle.fill" ], @[ @"History", @"clock.fill" ], @[ @"Bookmarks", @"book.fill" ], @[ @"Search", @"magnifyingglass" ], @[ @"Downloads", @"square.and.arrow.down.fill" ],
    @[ @"Most Recent", @"clock.fill" ], @[ @"Most Viewed", @"list.number" ] ];
  NSArray<NSString *> *d = (NSUInteger)n < all.count ? all[(NSUInteger)n] : @[ @"", @"" ];
  return [self initWithTitle:d[0] image:[UIImage systemImageNamed:d[1]] tag:tag];
}
- (instancetype)initWithCoder:(NSCoder *)coder {
  NSNumber *n = SIMNibCreationValue(coder, @"systemItem");
  self = n ? [self initWithTabBarSystemItem:n.integerValue tag:0] : [self init];
  if (self) SIMNibDecode(coder, self);
  return self;
}
- (void)simChanged { [_simBar simReload]; }
- (void)setSelectedImage:(UIImage *)i { _selectedImage = i; [self simChanged]; }
- (void)setBadgeValue:(NSString *)v { _badgeValue = [v copy]; [self simChanged]; }
- (void)setBadgeColor:(UIColor *)c { _badgeColor = c; [self simChanged]; }
- (void)setAccessibilityIdentifier:(NSString *)i { [super setAccessibilityIdentifier:i]; [self simChanged]; }
- (void)setAccessibilityLabel:(NSString *)l { [super setAccessibilityLabel:l]; [self simChanged]; }
@end

@interface _UITabBarButton : UIControl
@end
@implementation _UITabBarButton { @package UITabBarItem *_item; UIImageView *_icon; UILabel *_label, *_badge; UIView *_dot; }
- (instancetype)initWithItem:(UITabBarItem *)item {
  if ((self = [super initWithFrame:CGRectZero])) {
    _item = item;
    _icon = [UIImageView new];
    _icon.preferredSymbolConfiguration = [UIImageSymbolConfiguration configurationWithPointSize:18 weight:UIImageSymbolWeightMedium scale:UIImageSymbolScaleLarge];
    _label = [UILabel new];
    _label.text = item.title;
    _label.font = [UIFont systemFontOfSize:10 weight:UIFontWeightMedium];
    [self addSubview:_icon];
    [self addSubview:_label];
    if (item.badgeValue) {
      _dot = [UIView new];
      _dot.backgroundColor = item.badgeColor ?: UIColor.systemRedColor;
      _dot.layer.cornerRadius = 9;
      _dot.userInteractionEnabled = NO;
      _badge = [UILabel new];
      _badge.text = item.badgeValue;
      _badge.font = [UIFont systemFontOfSize:13];
      _badge.textColor = UIColor.whiteColor;
      [_dot addSubview:_badge];
      [self addSubview:_dot];
    }
    self.enabled = item.enabled;
    self.accessibilityIdentifier = item.accessibilityIdentifier;
    self.accessibilityLabel = item.accessibilityLabel ?: item.title;
  }
  return self;
}
// `lit`: drawn as the selected tab, which on glass only the part under the lens is while a finger is down.
- (void)simShow:(BOOL)on lit:(BOOL)lit tint:(UIColor *)tint other:(UIColor *)other {
  self.selected = on;
  on = lit;
  if (Glass()) { _label.font = [UIFont systemFontOfSize:10 weight:on ? UIFontWeightSemibold : UIFontWeightMedium]; [self setNeedsLayout]; }
  SIMBlendOnGlass(_icon, Glass() && on && self.enabled, NO);
  SIMBlendOnGlass(_label, Glass() && on && self.enabled, NO);
  _icon.image = on && _item.selectedImage ? _item.selectedImage : _item.image;
  _icon.tintColor = _label.textColor = !self.enabled ? UIColor.tertiaryLabelColor : on ? tint : other;
  NSDictionary *a = [_item simTitleAttributesFor:!self.enabled ? UIControlStateDisabled : on ? UIControlStateSelected : UIControlStateNormal in:self.superview];
  if (a[NSFontAttributeName]) { _label.font = a[NSFontAttributeName]; [self setNeedsLayout]; }
  if (a[NSForegroundColorAttributeName]) _label.textColor = a[NSForegroundColorAttributeName];
}
- (void)layoutSubviews {
  [super layoutSubviews];
  CGSize i = _icon.intrinsicContentSize, t = _label.intrinsicContentSize;
  CGFloat mid = CGRectGetMidX(self.bounds), k = UIScreen.mainScreen.scale, y = Glass() ? 20 : 18;
  CGFloat x = round((mid - i.width / 2) * k) / k;
  if (!_item.image) i = CGSizeZero;
  _icon.frame = CGRectMake(x, round((y - i.height / 2) * k) / k, i.width, i.height);
  t.width = MIN(t.width, self.bounds.size.width);
  _label.frame = CGRectMake(round((mid - t.width / 2) * k) / k, round(((Glass() ? 41 : 40.5) - t.height / 2) * k) / k, t.width, t.height);
  CGSize b = _badge.intrinsicContentSize;
  CGFloat w = MAX(18, b.width + 10);
  _dot.frame = CGRectMake(round((mid + 11) * k) / k, 2, w, 18);
  _badge.frame = CGRectMake((w - b.width) / 2, (18 - b.height) / 2, b.width, b.height);
}
- (NSString *)simAccessibilityRole { return @"radioButton"; }
- (BOOL)isAccessibilityElement { return YES; }
- (NSString *)accessibilityValue { return self.selected ? @"1" : @"0"; }
@end

// The selection on glass is a grey capsule. Under a finger it lifts into a clear lens, which follows the finger and shows the
// tabs under it larger and in the tint colour. Measured on iOS 27.2 with tab-drag-light.mp4 of test-apps/06-store-uikit.
static const CGFloat kLensOut = 8.6, kLensGrow = 1.15, kBarGrow = 1.0765, kLensSpeed = 32;
typedef struct { CGFloat at, speed; } Spring;
static void Step(Spring *s, CGFloat to, CGFloat w, CGFloat t) {  // critically damped
  CGFloat d = s->at - to, c = s->speed + w * d, e = exp(-w * t);
  s->at = to + (d + c * t) * e;
  s->speed = (s->speed - w * c * t) * e;
}
@implementation UITabBar {
  UIView *_back, *_line, *_pill;
  NSArray<_UITabBarButton *> *_buttons;
  // Glass only. _bar holds the rest: _back, the tabs, the same tabs again as seen through the lens, and the lens.
  UIView *_bar, *_base, *_glow, *_over, *_overBase;
  SIMGlassView *_lens;
  CAShapeLayer *_hole;
  NSArray<_UITabBarButton *> *_overs;
  CADisplayLink *_link;
  Spring _lift, _place;
  CGFloat _step, _from, _start, _to;
  BOOL _down;
}
- (instancetype)initWithFrame:(CGRect)f {
  if ((self = [super initWithFrame:f])) {
    _back = Glass() ? [[SIMGlassView alloc] initWithKind:SR_GLASS_REGULAR] : [UIView new];
    _back.userInteractionEnabled = NO;
    if (!Glass()) [self addSubview:_back];
    if (Glass()) {
      _bar = [UIView new]; _base = [UIView new]; _over = [UIView new]; _overBase = [UIView new]; _glow = [UIView new];
      _bar.userInteractionEnabled = NO;
      _over.clipsToBounds = YES;
      _over.layer.cornerCurve = kCACornerCurveContinuous;
      [_over addSubview:_overBase];
      // Brightens the glass by a twentieth and keeps its colours.
      _glow.backgroundColor = [UIColor colorWithWhite:0.05 alpha:1];
      sr_layer_set_number(_glow.layer.srLayer, SR_BLEND_MODE, SR_BLEND_COLOR_DODGE);
      _glow.layer.cornerRadius = kGlassHeight / 2;
      _glow.layer.cornerCurve = kCACornerCurveContinuous;
      _lens = [[SIMGlassView alloc] initWithKind:SR_GLASS_LENS];
      _hole = [CAShapeLayer new];
      _hole.simFollowsViews = YES;
      _hole.fillRule = kCAFillRuleEvenOdd;
      [self addSubview:_bar];
      for (UIView *v in @[ _back, _base, _over, _lens ]) [_bar addSubview:v];
      [_back addSubview:_glow];
      _pill = [UIView new];
      _pill.layer.cornerRadius = 27;
      _pill.layer.cornerCurve = kCACornerCurveContinuous;
      _pill.backgroundColor = UIColor.blackColor;
      [_back addSubview:_pill];
    } else {
      _line = [UIView new];
      _line.backgroundColor = UIColor.separatorColor;
      [_back addSubview:_line];
    }
    [self simBackground];
  }
  return self;
}
- (void)setItems:(NSArray *)i { [self setItems:i animated:NO]; }
- (void)setItems:(NSArray<UITabBarItem *> *)items animated:(BOOL)a {
  for (UITabBarItem *i in _items) i.simBar = nil;
  _items = [items copy];
  for (UITabBarItem *i in _items) i.simBar = self;
  if (![_items containsObject:_selectedItem]) _selectedItem = nil;
  [self simReload];
}
- (void)setSelectedItem:(UITabBarItem *)i { _selectedItem = i; [self simColors]; [self setNeedsLayout]; }
- (void)setBarTintColor:(UIColor *)c { _barTintColor = c; [self simBackground]; }
- (void)setUnselectedItemTintColor:(UIColor *)c { _unselectedItemTintColor = c; [self simColors]; }
- (void)setSimShowsBackground:(BOOL)s { if (s != _simShowsBackground) { _simShowsBackground = s; [self simBackground]; } }
- (void)traitCollectionDidChange:(UITraitCollection *)o { [super traitCollectionDidChange:o]; [self simBackground]; }
- (void)tintColorDidChange { [super tintColorDidChange]; [self simColors]; }
- (void)simBackground {
  if (Glass()) {
    ((SIMGlassView *)_back).glassTint = _barTintColor;
    SIMBlendOnGlass(_pill, YES, YES);
    [self simColors];
    return;
  }
  _back.backgroundColor = _barTintColor;
  SIMSetMaterial(_back.layer, SR_MATERIAL_BAR, self.traitCollection, _simShowsBackground && !_barTintColor);
  _line.alpha = _simShowsBackground ? 1 : 0;
}
- (void)simReload {
  for (UIView *v in _buttons) [v removeFromSuperview];
  for (UIView *v in _overs) [v removeFromSuperview];
  NSMutableArray *o = [NSMutableArray new];
  NSMutableArray *a = [NSMutableArray new];
  for (UITabBarItem *i in _items) {
    _UITabBarButton *b = [[_UITabBarButton alloc] initWithItem:i];
    [b addTarget:self action:@selector(simTap:) forControlEvents:UIControlEventTouchUpInside];
    [_base ?: self addSubview:b];
    [a addObject:b];
    if (!Glass()) continue;
    b = [[_UITabBarButton alloc] initWithItem:i];
    [_overBase addSubview:b];
    [o addObject:b];
  }
  _buttons = a;
  _overs = o;
  [self simColors];
  [self setNeedsLayout];
}
- (void)simColors {
  UIColor *other = _unselectedItemTintColor ?: (Glass() ? UIColor.labelColor : UIColor.systemGrayColor);
  for (_UITabBarButton *b in _buttons) [b simShow:b->_item == _selectedItem lit:b->_item == _selectedItem && !_link tint:self.tintColor other:other];
  for (_UITabBarButton *b in _overs) [b simShow:b->_item == _selectedItem lit:YES tint:self.tintColor other:other];
}
- (void)simTap:(_UITabBarButton *)b {
  UITabBarItem *i = b->_item;
  if (_simTapped) { _simTapped(i); return; }
  self.selectedItem = i;
  if ([_delegate respondsToSelector:@selector(tabBar:didSelectItem:)]) [_delegate tabBar:self didSelectItem:i];
}

#pragma mark Lens
- (NSInteger)simSelected { for (NSUInteger i = 0; i < _buttons.count; i++) if (_buttons[i]->_item == _selectedItem) return (NSInteger)i; return -1; }
- (CGFloat)simMiddle:(NSInteger)i { return 4 + kGlassTab / 2 + _step * MAX(i, 0); }
- (void)simPlaceLens {
  CGFloat up = MIN(MAX(_lift.at, 0), 1.1), w = kGlassTab + 2 * kLensOut * up, h = 54 + 2 * kLensOut * up;
  CGRect r = CGRectMake(_place.at - w / 2, (kGlassHeight - h) / 2, w, h);
  BOOL on = _link != nil;
  _pill.hidden = self.simSelected < 0;
  _pill.frame = r;
  _pill.layer.cornerRadius = _over.layer.cornerRadius = h / 2;
  CGFloat clear = MIN(MAX((up - 0.2) / 0.6, 0), 1);
  _pill.alpha = 1 - clear;
  _glow.alpha = MIN(up, 1);
  _over.hidden = _lens.hidden = !on;
  CGFloat s = 1 + (kBarGrow - 1) * up, g = 1 + (kLensGrow - 1) * up;
  _bar.transform = on ? CGAffineTransformMakeScale(s, s) : CGAffineTransformIdentity;
  if (!on) { _base.layer.mask = nil; return; }
  _over.frame = _lens.frame = r;
  _overBase.frame = CGRectMake(-r.origin.x, -r.origin.y, _bar.bounds.size.width, kGlassHeight);
  for (UIView *b in _overs) b.transform = CGAffineTransformMakeScale(g, g);
  _lens.alpha = clear;
  // Under the lens, only the tinted tabs show.
  UIBezierPath *p = [UIBezierPath bezierPathWithRect:CGRectInset(_bar.bounds, -20, -20)];
  [p appendPath:[UIBezierPath bezierPathWithRoundedRect:r cornerRadius:h / 2]];
  _hole.path = p.CGPath;
  if (_base.layer.mask != _hole) _base.layer.mask = _hole;
}
- (void)simStartLens {
  if (_link) return;
  _link = [CADisplayLink displayLinkWithTarget:self selector:@selector(simLensFrame:)];
  [_link addToRunLoop:NSRunLoop.mainRunLoop forMode:NSRunLoopCommonModes];
  [self simColors];
}
- (void)simLensFrame:(CADisplayLink *)l {
  // After a tap the lens stays up until it is nearly there.
  BOOL up = _down || fabs(_place.at - _to) > 12;
  Step(&_lift, up ? 1 : 0, kLensSpeed, l.duration);
  Step(&_place, _to, _down ? 60 : kLensSpeed, l.duration);
  if (!up && _lift.at < 0.003 && fabs(_place.at - _to) < 0.1) {
    [_link invalidate];
    _link = nil;
    _lift = (Spring){0, 0};
    _place = (Spring){_to, 0};
    [self simColors];
  }
  [self simPlaceLens];
}
- (void)touchesBegan:(NSSet<UITouch *> *)t withEvent:(UIEvent *)e {
  if (!Glass()) { [super touchesBegan:t withEvent:e]; return; }
  CGFloat x = [t.anyObject locationInView:self].x - (_bar.center.x - _bar.bounds.size.width / 2);
  NSInteger i = MIN(MAX((NSInteger)round((x - [self simMiddle:0]) / MAX(_step, 1)), 0), (NSInteger)_buttons.count - 1);
  if (_down || i < 0 || !_buttons[i].enabled) return;
  _down = YES;
  _start = x;
  _from = _to = [self simMiddle:i];
  [self simStartLens];
}
- (void)touchesMoved:(NSSet<UITouch *> *)t withEvent:(UIEvent *)e {
  if (!_down) { [super touchesMoved:t withEvent:e]; return; }
  CGFloat x = [t.anyObject locationInView:self].x - (_bar.center.x - _bar.bounds.size.width / 2);
  _to = MIN(MAX(_from + x - _start, [self simMiddle:0]), [self simMiddle:(NSInteger)_buttons.count - 1]);
}
- (void)touchesEnded:(NSSet<UITouch *> *)t withEvent:(UIEvent *)e {
  if (!_down) { [super touchesEnded:t withEvent:e]; return; }
  _down = NO;
  NSInteger i = (NSInteger)round((_to - [self simMiddle:0]) / MAX(_step, 1));
  if (i >= 0 && i < (NSInteger)_buttons.count && _buttons[i].enabled) [self simTap:_buttons[i]];
  _to = [self simMiddle:self.simSelected];
}
- (void)touchesCancelled:(NSSet<UITouch *> *)t withEvent:(UIEvent *)e {
  if (!_down) { [super touchesCancelled:t withEvent:e]; return; }
  _down = NO;
  _to = [self simMiddle:self.simSelected];
}
- (CGSize)sizeThatFits:(CGSize)s { return CGSizeMake(s.width, 49 + (self.window ? self.window.safeAreaInsets.bottom : SIMScreenSafeArea().bottom)); }
- (CGSize)intrinsicContentSize { return CGSizeMake(UIViewNoIntrinsicMetric, 49); }
- (void)layoutSubviews {
  [super layoutSubviews];
  CGFloat w = self.bounds.size.width, h = self.bounds.size.height;
  NSUInteger n = _buttons.count;
  if (Glass()) {
    CGFloat step = kGlassStep, wide = 8 + kGlassTab + step * (n ? n - 1 : 0);
    if (wide > w - 42 && n) { step = (w - 42 - 8 - kGlassTab) / MAX(1, n - 1); wide = w - 42; }
    CGFloat x = (w - wide) / 2;
    _bar.bounds = CGRectMake(0, 0, wide, kGlassHeight);
    _bar.center = CGPointMake(x + wide / 2, kGlassHeight / 2);
    _back.frame = _glow.frame = _base.frame = _bar.bounds;
    _bar.hidden = !n;
    _step = step;
    for (NSUInteger i = 0; i < n; i++) {
      _buttons[i].frame = CGRectMake(round(x + 4 + step * i) - x, 4, kGlassTab, 54);
      _overs[i].bounds = CGRectMake(0, 0, kGlassTab, 54);
      _overs[i].center = _buttons[i].center;
    }
    if (!_link) { _to = [self simMiddle:self.simSelected]; _place = (Spring){_to, 0}; }
    [self simPlaceLens];
    return;
  }
  _back.frame = self.bounds;
  _line.frame = CGRectMake(0, -1 / UIScreen.mainScreen.scale, w, 1 / UIScreen.mainScreen.scale);
  CGFloat slot = n ? w / n : w;
  for (NSUInteger i = 0; i < n; i++) {
    CGFloat a = round(slot * i + 2), b = round(slot * (i + 1) - 2);
    _buttons[i].frame = CGRectMake(a, 1, b - a, MIN(48, h));
  }
}
- (BOOL)pointInside:(CGPoint)p withEvent:(UIEvent *)e { return Glass() ? CGRectContainsPoint(_bar.frame, p) : [super pointInside:p withEvent:e]; }
- (NSString *)accessibilityLabel { return super.accessibilityLabel ?: @"Tab Bar"; }
- (NSString *)simAccessibilityRole { return @"group"; }
- (NSArray *)simAccessibilityChildren { return _buttons ?: @[]; }
@end

@implementation UITabBarController { UIView *_container; UIView *_carrier; NSUInteger _index; }
@synthesize viewControllers = _viewControllers;
- (instancetype)initWithNibName:(NSString *)n bundle:(NSBundle *)b {
  if ((self = [super initWithNibName:n bundle:b])) {
    _index = NSNotFound;
    _tabBar = [UITabBar new];
    __weak UITabBarController *me = self;
    _tabBar.simTapped = ^(UITabBarItem *i) { [me simTap:i]; };
  }
  return self;
}
- (void)loadView {
  UIView *v = [[UIView alloc] initWithFrame:UIScreen.mainScreen.bounds];
  _container = [[UIView alloc] initWithFrame:v.bounds];
  _container.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
  [v addSubview:_container];
  [v addSubview:_tabBar];
  self.view = v;
  [self simShow];
}
- (CGFloat)simBarHeight { return _tabBarHidden ? 0 : 49; }
- (CGFloat)simLargeHeight { return 0; }
- (UINavigationController *)simNav { UIViewController *c = self.selectedViewController; return [c isKindOfClass:[UINavigationController class]] ? (UINavigationController *)c : nil; }
- (BOOL)simBarAway { return _tabBar.hidden; }

#pragma mark Tabs
- (NSArray *)viewControllers { return _viewControllers; }
- (void)setViewControllers:(NSArray *)v { [self setViewControllers:v animated:NO]; }
- (void)setViewControllers:(NSArray<UIViewController *> *)v animated:(BOOL)a {
  UIViewController *was = self.selectedViewController;
  for (UIViewController *c in _viewControllers) if (![v containsObject:c]) {
    [c willMoveToParentViewController:nil];
    [c.viewIfLoaded removeFromSuperview];
    [c removeFromParentViewController];
  }
  NSArray *old = _viewControllers;
  _viewControllers = [v copy];
  NSMutableArray *items = [NSMutableArray new];
  for (UIViewController *c in v) {
    if (![old containsObject:c]) { [self addChildViewController:c]; [c didMoveToParentViewController:self]; }
    [items addObject:c.tabBarItem];
  }
  _tabBar.items = items;
  NSUInteger n = was ? [v indexOfObjectIdenticalTo:was] : NSNotFound;
  _index = n != NSNotFound ? n : v.count ? 0 : NSNotFound;
  [self simShow];
}
- (NSUInteger)selectedIndex { return _index; }
- (void)setSelectedIndex:(NSUInteger)i { if (i < _viewControllers.count && i != _index) { _index = i; [self simShow]; } }
- (UIViewController *)selectedViewController { return _index < _viewControllers.count ? _viewControllers[_index] : nil; }
- (void)setSelectedViewController:(UIViewController *)c {
  NSUInteger i = [_viewControllers indexOfObjectIdenticalTo:c];
  if (i == NSNotFound) [NSException raise:NSInvalidArgumentException format:@"-[UITabBarController setSelectedViewController:] only a view controller in the tab bar controller's list of view controllers can be selected."];
  self.selectedIndex = i;
}
- (void)simShow {
  UIViewController *c = self.selectedViewController;
  _tabBar.selectedItem = c.tabBarItem;
  if (!self.viewIfLoaded) return;
  for (UIViewController *o in _viewControllers) if (o != c) { [o.viewIfLoaded removeFromSuperview]; SIMScrollOf(o).simBarOwner = SIMScrollOf(o).simBarOwner == self ? nil : SIMScrollOf(o).simBarOwner; }
  if (c && c.view.superview != _container) {
    [self simInset:c];
    c.view.frame = _container.bounds;
    c.view.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [_container addSubview:c.view];
  }
  [self simSettleBar];
  [self.view setNeedsLayout];
}
// A navigation controller gives each of its pages the bar's space by itself.
- (void)simInset:(UIViewController *)c {
  if (![c isKindOfClass:[UINavigationController class]]) c.view.simBarInsets = UIEdgeInsetsMake(0, 0, self.simBarHeight, 0);
  else [c.viewIfLoaded setNeedsLayout];
}
- (void)simTap:(UITabBarItem *)i {
  NSUInteger n = [_tabBar.items indexOfObjectIdenticalTo:i];
  if (n >= _viewControllers.count) return;
  UIViewController *c = _viewControllers[n];
  if ([_delegate respondsToSelector:@selector(tabBarController:shouldSelectViewController:)] && ![_delegate tabBarController:self shouldSelectViewController:c]) return;
  if (n != _index) self.selectedIndex = n;
  else if ([c isKindOfClass:[UINavigationController class]]) [self simAgain:(UINavigationController *)c];
  if ([_delegate respondsToSelector:@selector(tabBarController:didSelectViewController:)]) [_delegate tabBarController:self didSelectViewController:c];
}
// A second tap goes back to the first page, and there to its top.
- (void)simAgain:(UINavigationController *)n {
  if (n.viewControllers.count > 1) { [n popToRootViewControllerAnimated:YES]; return; }
  UIScrollView *s = SIMScrollOf(n.topViewController);
  if (s) [s setContentOffset:CGPointMake(s.contentOffset.x, -s.adjustedContentInset.top - s.simTopSlack) animated:YES];
}

#pragma mark Bar
- (void)simPlaceBar {
  UIView *in = _tabBar.superview;
  CGFloat h = 49 + (self.view.window ? self.view.safeAreaInsets.bottom : SIMScreenSafeArea().bottom);
  _tabBar.frame = CGRectMake(0, in.bounds.size.height - h, in.bounds.size.width, h);
}
- (void)simCarryBar:(UIView *)page {
  if (!page) return;
  [UIView performWithoutAnimation:^{
    self->_carrier = page;
    self->_tabBar.hidden = NO;
    [page addSubview:self->_tabBar];
    [self simPlaceBar];
    [self->_tabBar layoutIfNeeded];
  }];
}
- (void)simSettleBar {
  if (!self.viewIfLoaded) return;
  _carrier = nil;
  if (_tabBar.superview != self.view) [self.view addSubview:_tabBar];
  UINavigationController *n = self.simNav;
  _tabBar.hidden = _tabBarHidden || (n && [n simHidesTabs:n.simShown ?: n.topViewController]);
  [self simPlaceBar];
  [self simUpdateBackground];
}
- (void)simUpdateBackground {
  if (_tabBar.hidden) return;
  UINavigationController *n = self.simNav;
  UIScrollView *s = SIMScrollOf(n ? n.simShown : self.selectedViewController);
  // Clear as long as nothing lies under the bar.
  if (_carrier) return;
  _tabBar.simShowsBackground = s && s.contentSize.height - s.contentOffset.y > s.bounds.size.height - s.adjustedContentInset.bottom + 0.5;
}
- (void)simContentScrolled:(UIScrollView *)s { [self simUpdateBackground]; }
- (void)viewDidLayoutSubviews {
  [super viewDidLayoutSubviews];
  UIViewController *c = self.selectedViewController;
  if (!self.simNav) { UIScrollView *s = SIMScrollOf(c); if (s && !s.simBarOwner) s.simBarOwner = self; }
  [self simPlaceBar];
  [self simUpdateBackground];
}
- (void)setTabBarHidden:(BOOL)h { [self setTabBarHidden:h animated:NO]; }
- (void)setTabBarHidden:(BOOL)h animated:(BOOL)a {
  if (h == _tabBarHidden) return;
  _tabBarHidden = h;
  for (UIViewController *c in _viewControllers) if (c.viewIfLoaded) [self simInset:c];
  [self simSettleBar];
}
@end

@implementation UIViewController (UITabBarControllerItem)
static char kItem;
- (UITabBarItem *)simTabItem { return objc_getAssociatedObject(self, &kItem); }
- (UITabBarItem *)tabBarItem {
  UITabBarItem *i = self.simTabItem;
  if (i) return i;
  // A navigation controller shows its first page's item.
  UIViewController *root = [self isKindOfClass:[UINavigationController class]] ? ((UINavigationController *)self).viewControllers.firstObject : nil;
  if (root) return root.tabBarItem;
  i = [[UITabBarItem alloc] initWithTitle:self.title image:nil tag:0];
  objc_setAssociatedObject(self, &kItem, i, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
  return i;
}
- (void)setTabBarItem:(UITabBarItem *)i {
  objc_setAssociatedObject(self, &kItem, i, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
  UITabBarController *t = self.tabBarController;
  NSUInteger n = [t.viewControllers indexOfObjectIdenticalTo:self];
  if (!t || n == NSNotFound) return;
  NSMutableArray *a = [t.tabBar.items mutableCopy];
  a[n] = self.tabBarItem;
  t.tabBar.items = a;
  t.tabBar.selectedItem = t.selectedViewController.tabBarItem;
}
- (UITabBarController *)tabBarController {
  for (UIViewController *p = self.parentViewController; p; p = p.parentViewController) if ([p isKindOfClass:[UITabBarController class]]) return (id)p;
  return nil;
}
@end
