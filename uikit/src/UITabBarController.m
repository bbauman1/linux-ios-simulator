#import <objc/runtime.h>
#import "UIKitPrivate.h"
#import "SIMNib.h"
#import "SIMTransition.h"
#import "UIBarAppearancePrivate.h"

// Measured on iOS 18.0 and 27.2 with test-apps/06-store-uikit.
static BOOL Glass(void) { return SIMSystemVersion() >= 26; }
static const CGFloat kGlassTab = 94, kGlassStep = 86 + 2.0 / 3, kGlassHeight = 62;
// The small bar: circles of this size, this far from the edges of the screen and from the accessory. Measured with test-apps/14-glass-uikit.
static const CGFloat kSmall = 48, kSmallMargin = 28, kSmallGap = 14, kAccessoryUp = 56;
// The accessory where the tabs are at the top. Measured with test-apps/24-pad-uikit.
static const CGFloat kPadAccessory = 64, kPadAccessoryMargin = 20;

@interface UITabBar ()
@property(nonatomic, readonly) CGFloat simSideHeight;  // as a bar at the side of a folding iPhone
- (void)simReload;
- (UIView *)simButtonOf:(UITabBarItem *)item;
@property(nonatomic) BOOL simWide, simShrinks;      // as wide as the screen allows, for an accessory; may become small
@property(nonatomic, readonly) BOOL simSmall;
@property(nonatomic, weak) UITabBarItem *simSearchItem;
@property(nonatomic) BOOL simParts;                  // the search tab is a round button next to the bar
@property(nonatomic, strong) UITabBarItem *simKept;  // while the bar is a search field: the tab left as a round button
@property(nonatomic, readonly) CGRect simSearchButton;
- (void)simSetKept:(UITabBarItem *)kept animated:(BOOL)a;
- (void)simShowSearchButton:(BOOL)on;
@property(nonatomic, strong) UIView *simAccessory;  // the app's view
@property(nonatomic, copy) void (^simExpand)(void);
- (void)simSetSmall:(BOOL)small with:(void (^)(void))also;
@property(nonatomic) BOOL simShowsBackground;
@property(nonatomic, copy) void (^simTapped)(UITabBarItem *item);  // the tab bar controller's
@property(nonatomic, copy) dispatch_block_t simReloaded;  // its row of tabs at the top shows the same items
@end
@interface UITabBarItem ()
@property(nonatomic, weak) UITabBar *simBar;
/// Whether symbols are drawn filled before iOS 26 too, as those of a UITab are.
@property(nonatomic) BOOL simFills;
@end

@implementation UITabBarItem { NSMutableDictionary<NSNumber *, NSDictionary *> *_badgeLooks; }
- (instancetype)initWithTitle:(NSString *)t image:(UIImage *)i tag:(NSInteger)n { if ((self = [self init])) { self.title = t; self.image = i; self.tag = n; } return self; }
- (instancetype)initWithTitle:(NSString *)t image:(UIImage *)i selectedImage:(UIImage *)s { if ((self = [self initWithTitle:t image:i tag:0])) self.selectedImage = s; return self; }
- (void)simBecomeSystemItem:(UITabBarSystemItem)n {
  NSArray<NSArray<NSString *> *> *all = @[ @[ @"More", @"ellipsis" ], @[ @"Favorites", @"star.fill" ], @[ @"Featured", @"star.fill" ], @[ @"Top Rated", @"star.fill" ], @[ @"Recents", @"clock.fill" ],
    @[ @"Contacts", @"person.crop.circle.fill" ], @[ @"History", @"clock.fill" ], @[ @"Bookmarks", @"book.fill" ], @[ @"Search", @"magnifyingglass" ], @[ @"Downloads", @"square.and.arrow.down.fill" ],
    @[ @"Most Recent", @"clock.fill" ], @[ @"Most Viewed", @"list.number" ] ];
  NSArray<NSString *> *d = (NSUInteger)n < all.count ? all[(NSUInteger)n] : @[ @"", @"" ];
  self.title = d[0]; self.image = [UIImage systemImageNamed:d[1]];
}
- (instancetype)initWithTabBarSystemItem:(UITabBarSystemItem)n tag:(NSInteger)tag {
  if ((self = [self initWithTitle:nil image:nil tag:tag])) [self simBecomeSystemItem:n];
  return self;
}
- (instancetype)init { return [super init]; }
- (instancetype)initWithCoder:(NSCoder *)coder {
  NSNumber *n = SIMNibCreationValue(coder, @"systemItem");
  if (!(self = [super init])) return nil;
  if (n) [self simBecomeSystemItem:n.integerValue];
  SIMNibDecode(coder, self);
  return self;
}
- (void)simChanged { [_simBar simReload]; }
- (void)setSelectedImage:(UIImage *)i { _selectedImage = i; [self simChanged]; }
- (void)setBadgeValue:(NSString *)v { _badgeValue = [v copy]; [self simChanged]; }
- (void)simAppearanceChanged { if ([_simBar respondsToSelector:@selector(simAppearanceChanged)]) [(id<SIMAppearanceOwner>)_simBar simAppearanceChanged]; }
- (void)setBadgeTextAttributes:(NSDictionary *)a forState:(UIControlState)s { if (!_badgeLooks) _badgeLooks = [NSMutableDictionary new]; _badgeLooks[@(s)] = [a copy]; [self simChanged]; }
- (NSDictionary *)badgeTextAttributesForState:(UIControlState)s { return _badgeLooks[@(s)]; }
- (void)setBadgeColor:(UIColor *)c { _badgeColor = c; [self simChanged]; }
- (void)setAccessibilityIdentifier:(NSString *)i { [super setAccessibilityIdentifier:i]; [self simChanged]; }
- (void)setAccessibilityLabel:(NSString *)l { [super setAccessibilityLabel:l]; [self simChanged]; }
@end

@interface _UITabBarButton : UIControl
@end
// Measured on iOS 18.0 with the store on a phone on its side: a bar of 32 points, with each title beside its symbol.
static BOOL Low(void) { return !Glass() && SIMSizeClass(YES) == UIUserInterfaceSizeClassCompact; }
// The bar is at the side of a folding iPhone.
static BOOL AtSide(void) { return Glass() && SIMHasVerticalBar(); }
static CGFloat SideHeight(NSUInteger tabs) { return tabs ? kSideTabStep * (tabs - 1) + kSideTabPill + 4 : 0; }
static CGFloat TabHeight(void) { return AtSide() ? 0 : Low() ? 32 : Glass() && SIMOnPad() ? 57 : 49; }  // in a narrow window of an iPad, whose safe area is lower than a phone's
// Symbols and titles blur as they come and go on glass.
static void Appear(UIView *v, BOOL on) {
  if ((v.alpha > 0) == on) return;
  v.alpha = on ? 1 : 0;
  NSTimeInterval d = UIView.inheritedAnimationDuration;
  if (!Glass() || d <= 0 || !UIView.areAnimationsEnabled) return;
  id blur = SIMFilter(@"gaussianBlur");
  [blur setValue:@0 forKey:@"inputRadius"];
  v.layer.filters = @[ blur ];
  CABasicAnimation *a = [CABasicAnimation animationWithKeyPath:@"filters.gaussianBlur.inputRadius"];
  a.fromValue = @(on ? 8 : 0); a.toValue = @(on ? 0 : 8);
  a.duration = d;
  a.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseOut];
  [v.layer addAnimation:a forKey:@"simAppear"];
}
@implementation _UITabBarButton { @package BOOL _folded, _gone; UITabBarItem *_item; UIImageView *_icon, *_behind; UILabel *_label, *_badge; UIView *_dot; }
- (instancetype)initWithItem:(UITabBarItem *)item {
  if ((self = [super initWithFrame:CGRectZero])) {
    _item = item;
    _icon = [UIImageView new];
    _icon.preferredSymbolConfiguration = [UIImageSymbolConfiguration configurationWithPointSize:Low() ? 13 : 18 weight:UIImageSymbolWeightMedium scale:UIImageSymbolScaleLarge];
    _label = [UILabel new];
    _label.text = item.title;
    _label.font = Low() ? [UIFont systemFontOfSize:13] : [UIFont systemFontOfSize:10 weight:UIFontWeightMedium];
    _icon.contentMode = UIViewContentModeScaleAspectFit;  // imageInsets can make the frame another shape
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
- (void)simShow:(BOOL)on lit:(BOOL)lit tint:(UIColor *)tint other:(UIColor *)other look:(UITabBarItemAppearance *)look {
  self.selected = on;
  on = lit;
  if (Glass()) { _label.font = [UIFont systemFontOfSize:10 weight:on ? UIFontWeightSemibold : UIFontWeightMedium]; [self setNeedsLayout]; }
  SIMBlendOnGlass(_icon, Glass() && on && self.enabled, NO);
  SIMBlendOnGlass(_label, Glass() && on && self.enabled, NO);
  _icon.image = on && _item.selectedImage ? _item.selectedImage : Glass() || _item.simFills ? _item.image.simFilled : _item.image;
  if (Low() && _item.landscapeImagePhone) _icon.image = _item.landscapeImagePhone;
  _icon.image = SIMTinted(_icon.image);
  _icon.tintColor = _label.textColor = !self.enabled ? UIColor.tertiaryLabelColor : on ? tint : other;
  UIControlState state = !self.enabled ? UIControlStateDisabled : on ? UIControlStateSelected : UIControlStateNormal;
  UITabBarItemStateAppearance *part = [look simState:state];
  if (part.iconColor) _icon.tintColor = part.iconColor;
  UITabBar *bar = (UITabBar *)self.superview;
  UIImage *behind = Glass() || !on || ![bar isKindOfClass:[UITabBar class]] ? nil : bar.selectionIndicatorImage;
  if (behind && !_behind) { _behind = [UIImageView new]; [self insertSubview:_behind atIndex:0]; }
  if (_behind.image != behind) { _behind.image = behind; [self setNeedsLayout]; }
  _dot.backgroundColor = _item.badgeColor ?: part.badgeBackgroundColor ?: UIColor.systemRedColor;
  NSDictionary *number = [_item badgeTextAttributesForState:state] ?: [_item badgeTextAttributesForState:UIControlStateNormal] ?: part.badgeTextAttributes;
  _badge.textColor = number[NSForegroundColorAttributeName] ?: UIColor.whiteColor;
  _badge.font = number[NSFontAttributeName] ?: [UIFont systemFontOfSize:13];
  NSMutableDictionary *a = [NSMutableDictionary dictionaryWithDictionary:[look simAttributesFor:state] ?: @{}];
  [a addEntriesFromDictionary:[_item simTitleAttributesFor:state in:self.superview] ?: @{}];
  if (a[NSFontAttributeName]) { _label.font = a[NSFontAttributeName]; [self setNeedsLayout]; }
  if (a[NSForegroundColorAttributeName]) _label.textColor = a[NSForegroundColorAttributeName];
}
- (void)layoutSubviews {
  [super layoutSubviews];
  CGSize i = _icon.intrinsicContentSize, t = _label.intrinsicContentSize;
  if (_behind) { CGSize z = _behind.image.size; _behind.frame = CGRectMake((self.bounds.size.width - z.width) / 2, 0, z.width, z.height); }
  CGFloat mid = CGRectGetMidX(self.bounds), k = UIScreen.mainScreen.scale, y = _folded ? self.bounds.size.height / 2 : Glass() ? 20 : 18;
  // Each part fades by itself: a group with an opacity would hide the glass from the parts that blend with it.
  Appear(_icon, !_gone);
  Appear(_label, !_folded);
  _dot.alpha = _folded ? 0 : 1;
  CGFloat x = round((mid - i.width / 2) * k) / k;
  if (!_item.image) i = CGSizeZero;
  _icon.frame = UIEdgeInsetsInsetRect(CGRectMake(x, round((y - i.height / 2) * k) / k, i.width, i.height), _item.imageInsets);
  t.width = MIN(t.width, self.bounds.size.width);
  _label.frame = CGRectMake(round((mid - t.width / 2) * k) / k, round(((Glass() ? 41 : 40.5) - t.height / 2) * k) / k, t.width, t.height);
  if (!Low()) _label.frame = CGRectOffset(_label.frame, _item.titlePositionAdjustment.horizontal, _item.titlePositionAdjustment.vertical);
  if (Low()) {
    CGFloat all = i.width + (i.width > 0 && t.width > 0 ? 6 : 0) + t.width, at = mid - all / 2;
    _icon.frame = UIEdgeInsetsInsetRect(CGRectMake(round(at * k) / k, round((15 - i.height / 2) * k) / k, i.width, i.height), _item.landscapeImagePhoneInsets);
    _label.frame = CGRectMake(round((mid + all / 2 - t.width) * k) / k, round((15 - t.height / 2) * k) / k, t.width, t.height);
    if (self.simRTL) [self simMirrorParts:@[ _icon, _label ]];
    mid = CGRectGetMaxX(_icon.frame) - 11;
  }
  CGSize b = _badge.intrinsicContentSize;
  CGFloat w = MAX(18, b.width + 10);
  _dot.frame = CGRectMake(round((mid + 11) * k) / k, 2, w, 18);
  _badge.frame = CGRectMake((w - b.width) / 2, (18 - b.height) / 2, b.width, b.height);
}
- (NSString *)simAccessibilityRole { return @"radioButton"; }
- (BOOL)isAccessibilityElement { return SIMSpeaks(self, YES); }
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
  UIView *_bar, *_base, *_glow, *_over, *_overBase, *_room;
  SIMGlassView *_lens, *_below, *_tail, *_accessoryGlass;  // the lens; the search button that splits off
  CAShapeLayer *_hole;
  NSArray<_UITabBarButton *> *_overs;
  CADisplayLink *_link;
  Spring _lift, _place;
  CGFloat _step, _tab, _from, _start, _to;
  BOOL _down, _moving, _noButton;
}
- (void)setSelectionIndicatorImage:(UIImage *)i { _selectionIndicatorImage = i; [self simColors]; }
- (void)setTranslucent:(BOOL)t { if (t != _translucent) { _translucent = t; [self.superview setNeedsLayout]; } }
- (instancetype)initWithFrame:(CGRect)f {
  if ((self = [super initWithFrame:f])) {
    _translucent = YES;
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
      _below = [[SIMGlassView alloc] initWithKind:SR_GLASS_LENS_BELOW];
      _hole = [CAShapeLayer new];
      _hole.simFollowsViews = YES;
      _hole.fillRule = kCAFillRuleEvenOdd;
      [self addSubview:_bar];
      _tab = kGlassTab;
      _tail = [[SIMGlassView alloc] initWithKind:SR_GLASS_REGULAR];
      _tail.hidden = YES;
      for (UIView *v in @[ _back, _tail, _below, _base, _over, _lens ]) [_bar addSubview:v];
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
- (void)setSelectedItem:(UITabBarItem *)i { _selectedItem = i; if (!Glass()) [self simBackground]; [self simColors]; [self setNeedsLayout]; }
- (void)setBarTintColor:(UIColor *)c { _barTintColor = c; [self simBackground]; }
- (void)setUnselectedItemTintColor:(UIColor *)c { _unselectedItemTintColor = c; [self simColors]; }
- (void)setSimShowsBackground:(BOOL)s { if (s != _simShowsBackground) { _simShowsBackground = s; [self simBackground]; if (SIMBarLook(self, _selectedItem, YES)) [self simColors]; } }
- (void)traitCollectionDidChange:(UITraitCollection *)o { [super traitCollectionDidChange:o]; [self simBackground]; }
- (void)tintColorDidChange { [super tintColorDidChange]; [self simColors]; }
- (void)setBackgroundImage:(UIImage *)i { _backgroundImage = i; [self simBackground]; }
- (void)setShadowImage:(UIImage *)i { _shadowImage = i; [self simBackground]; }
- (UITabBarAppearance *)simLookFor:(UITabBarItem *)i { return (UITabBarAppearance *)SIMBarLook(self, i, _simShowsBackground || Glass()); }
- (void)simAppearanceChanged { [self simBackground]; [self simColors]; }
- (void)simBackground {
  UIBarAppearance *look = [self simLookFor:_selectedItem];
  if (Glass()) {
    ((SIMGlassView *)_back).glassTint = look.backgroundColor ?: _barTintColor;
    SIMBlendOnGlass(_pill, YES, YES);
    [self simColors];
    return;
  }
  if (!look && (_backgroundImage || _shadowImage)) {
    look = [UIBarAppearance new];
    if (_backgroundImage) { [look configureWithTransparentBackground]; look.backgroundImage = _backgroundImage.size.width > 0 ? _backgroundImage : nil; look.shadowColor = UIColor.separatorColor; }
    else if (!_simShowsBackground) [look configureWithTransparentBackground];
    if (_shadowImage) { look.shadowColor = nil; look.shadowImage = _shadowImage.size.width > 0 ? _shadowImage : nil; }
    look.backgroundColor = _barTintColor;
  }
  SIMApplyBarLook(_back, _line, look, SR_MATERIAL_BAR, self.traitCollection);
  if (look) return;
  _back.backgroundColor = _barTintColor;
  _line.backgroundColor = UIColor.separatorColor;
  SIMSetMaterial(_back.layer, SR_MATERIAL_BAR, self.traitCollection, _simShowsBackground && !_barTintColor);
  _line.alpha = _simShowsBackground ? 1 : 0;
}
- (void)simReload {
  // New buttons take the place of the old ones, below the views that an app has put over them.
  UIView *into = _base ?: self;
  NSUInteger at = _buttons.count ? [into.subviews indexOfObjectIdenticalTo:_buttons[0]] : NSNotFound;
  for (UIView *v in _buttons) [v removeFromSuperview];
  for (UIView *v in _overs) [v removeFromSuperview];
  NSMutableArray *o = [NSMutableArray new];
  NSMutableArray *a = [NSMutableArray new];
  for (UITabBarItem *i in _items) {
    _UITabBarButton *b = [[_UITabBarButton alloc] initWithItem:i];
    [b addTarget:self action:@selector(simTap:) forControlEvents:UIControlEventTouchUpInside];
    if (at == NSNotFound) [into addSubview:b]; else [into insertSubview:b atIndex:at++];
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
  if (_simReloaded) _simReloaded();
}
- (void)simColors {
  UIColor *other = _unselectedItemTintColor ?: (Glass() ? UIColor.labelColor : UIColor.systemGrayColor);
  for (_UITabBarButton *b in _buttons) [b simShow:b->_item == _selectedItem lit:b->_item == _selectedItem && !_link tint:self.tintColor other:other look:[self simLookFor:b->_item].stackedLayoutAppearance];
  for (_UITabBarButton *b in _overs) [b simShow:b->_item == _selectedItem lit:YES tint:self.tintColor other:other look:[self simLookFor:b->_item].stackedLayoutAppearance];
}
- (void)simTap:(_UITabBarButton *)b {
  UITabBarItem *i = b->_item;
  if (_simTapped) { _simTapped(i); return; }
  self.selectedItem = i;
  if ([_delegate respondsToSelector:@selector(tabBar:didSelectItem:)]) [_delegate tabBar:self didSelectItem:i];
}

#pragma mark Lens
// The tabs in the capsule: all but a search tab that has its own button.
- (NSArray<_UITabBarButton *> *)simInside {
  if (!_simParts) return _buttons;
  NSMutableArray *a = [NSMutableArray new];
  for (_UITabBarButton *b in _buttons) if (b->_item != _simSearchItem) [a addObject:b];
  return a;
}
- (UIView *)simButtonOf:(UITabBarItem *)i { for (_UITabBarButton *b in _buttons) if (b->_item == i) return b; return nil; }
- (_UITabBarButton *)simSearchView { for (_UITabBarButton *b in _buttons) if (_simSearchItem && b->_item == _simSearchItem) return b; return nil; }
- (NSInteger)simSelected { NSArray<_UITabBarButton *> *in = self.simInside; for (NSUInteger i = 0; i < in.count; i++) if (in[i]->_item == _selectedItem) return (NSInteger)i; return -1; }
- (BOOL)simTiny { return _simSmall || _simKept; }
- (CGFloat)simMiddle:(NSInteger)i { return 4 + _tab / 2 + _step * MAX(i, 0); }  // from the leading side
- (CGFloat)simInBar:(UITouch *)t { return [_bar simAcross:[t locationInView:self].x - (_bar.center.x - _bar.bounds.size.width / 2)]; }
// Where a touch is when the bar is laid out from the left.
- (CGPoint)simPlaceOf:(UITouch *)t { CGPoint p = [t locationInView:self]; p.x = [self simAcross:p.x]; return p; }
- (void)simPlaceLens {
  CGFloat up = MIN(MAX(_lift.at, 0), 1.1), w = _tab + 2 * kLensOut * up, h = 54 + 2 * kLensOut * up;
  CGRect r = CGRectMake([_bar simAcross:_place.at] - w / 2, (kGlassHeight - h) / 2, w, h);
  BOOL on = _link != nil;
  _pill.hidden = self.simSelected < 0;
  if (self.simTiny) {
    _pill.frame = _back.bounds;
    _pill.layer.cornerRadius = kSmall / 2;
    _pill.alpha = _glow.alpha = 0;
    _over.hidden = _lens.hidden = _below.hidden = YES;
    _base.layer.mask = nil;
    return;
  }
  _pill.frame = r;
  _pill.layer.cornerRadius = _over.layer.cornerRadius = h / 2;
  CGFloat clear = MIN(MAX((up - 0.2) / 0.6, 0), 1);
  _pill.alpha = 1 - clear;
  _glow.alpha = MIN(up, 1);
  _over.hidden = _lens.hidden = _below.hidden = !on;
  CGFloat s = 1 + (kBarGrow - 1) * up, g = 1 + (kLensGrow - 1) * up;
  _bar.transform = on ? CGAffineTransformMakeScale(s, s) : CGAffineTransformIdentity;
  if (_simParts) {  // the search button beside it stays as it is
    UIView *b = self.simSearchView;
    CGFloat dx = (_bar.bounds.size.width / 2 - _tail.center.x) * (1 - 1 / s);
    CGAffineTransform t = on ? CGAffineTransformScale(CGAffineTransformMakeTranslation(dx, 0), 1 / s, 1 / s) : CGAffineTransformIdentity;
    _tail.transform = b.transform = t;
  }
  if (!on) { _base.layer.mask = nil; return; }
  _over.frame = _lens.frame = _below.frame = r;
  _overBase.frame = CGRectMake(-r.origin.x, -r.origin.y, _bar.bounds.size.width, kGlassHeight);
  for (UIView *b in _overs) b.transform = CGAffineTransformMakeScale(g, g);
  _lens.alpha = clear;
  // Under the lens, only the tinted tabs show.
  UIBezierPath *p = [UIBezierPath bezierPathWithRect:CGRectInset(_bar.bounds, _simParts ? -1000 : -20, -20)];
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
  if (!Glass() || AtSide()) { [super touchesBegan:t withEvent:e]; return; }
  if (self.simTiny || (_simParts && CGRectContainsPoint(self.simSearchButton, [self simPlaceOf:t.anyObject]))) return;
  NSArray<_UITabBarButton *> *in = self.simInside;
  CGFloat x = [self simInBar:t.anyObject];
  NSInteger i = MIN(MAX((NSInteger)round((x - [self simMiddle:0]) / MAX(_step, 1)), 0), (NSInteger)in.count - 1);
  if (_down || i < 0 || !in[i].enabled) return;
  _down = YES;
  _start = x;
  _from = _to = [self simMiddle:i];
  [self simStartLens];
}
- (void)touchesMoved:(NSSet<UITouch *> *)t withEvent:(UIEvent *)e {
  if (!_down) { [super touchesMoved:t withEvent:e]; return; }
  CGFloat x = [self simInBar:t.anyObject];
  _to = MIN(MAX(_from + x - _start, [self simMiddle:0]), [self simMiddle:(NSInteger)self.simInside.count - 1]);
}
- (void)touchesEnded:(NSSet<UITouch *> *)t withEvent:(UIEvent *)e {
  if (AtSide()) {
    for (_UITabBarButton *b in _buttons) if (b.enabled && CGRectContainsPoint(CGRectInset(b.frame, 0, 4), [t.anyObject locationInView:_bar])) { [self simTap:b]; break; }
    return;
  }
  CGPoint at = [self simPlaceOf:t.anyObject];
  if (Glass() && !_down && _simParts && !self.simTiny && CGRectContainsPoint(self.simSearchButton, at)) { [self simTap:self.simSearchView]; return; }
  if (Glass() && _simKept) {
    if (CGRectContainsPoint(self.simSmallTab, at) && _simTapped) _simTapped(_simKept);
    return;
  }
  if (Glass() && _simSmall) {
    CGPoint p = at;
    BOOL search = self.simSplits && CGRectContainsPoint([self simSmallSearch], p);
    if (search || CGRectContainsPoint([self simSmallTab], p)) {
      if (search) [self simTap:self.simSearchView];
      if (_simExpand) _simExpand();
    }
    return;
  }
  if (!_down) { [super touchesEnded:t withEvent:e]; return; }
  _down = NO;
  NSArray<_UITabBarButton *> *in = self.simInside;
  NSInteger i = (NSInteger)round((_to - [self simMiddle:0]) / MAX(_step, 1));
  if (i >= 0 && i < (NSInteger)in.count && in[i].enabled) [self simTap:in[i]];
  _to = [self simMiddle:self.simSelected];
}
- (void)touchesCancelled:(NSSet<UITouch *> *)t withEvent:(UIEvent *)e {
  if (!_down) { [super touchesCancelled:t withEvent:e]; return; }
  _down = NO;
  _to = [self simMiddle:self.simSelected];
}

#pragma mark Small bar
- (BOOL)simSplits { return _simSearchItem && _simSearchItem != _selectedItem; }
- (CGRect)simSmallTab { return CGRectMake(kSmallMargin, (kGlassHeight - kSmall) / 2, kSmall, kSmall); }
- (CGRect)simSmallSearch { return CGRectMake(self.bounds.size.width - kSmallMargin - kSmall, (kGlassHeight - kSmall) / 2, kSmall, kSmall); }
- (CGRect)simSearchButton { return self.simTiny ? self.simSmallSearch : CGRectMake(self.bounds.size.width - 21 - kGlassHeight, 0, kGlassHeight, kGlassHeight); }
- (void)setSimParts:(BOOL)p { if (p != _simParts) { _simParts = p; _tail.hidden = !p; [self setNeedsLayout]; } }
// While the bar is a field, the field's own glass takes the button's place.
- (void)simShowSearchButton:(BOOL)on { _noButton = !on; _tail.hidden = !on || !(_simParts || self.simSplits); [self setNeedsLayout]; [self layoutIfNeeded]; }
- (void)simSetKept:(UITabBarItem *)kept animated:(BOOL)a {
  if (kept == _simKept) return;
  _simKept = kept;
  [self setNeedsLayout];
  if (a) [self layoutIfNeeded];
}
- (void)setSimWide:(BOOL)w { _simWide = w; [self setNeedsLayout]; }
- (void)setSimAccessory:(UIView *)v {
  if (v == _simAccessory) return;
  [_simAccessory removeFromSuperview];
  _simAccessory = v;
  if (v && !_accessoryGlass) {
    _accessoryGlass = [[SIMGlassView alloc] initWithKind:SR_GLASS_REGULAR];
    _room = [UIView new];
    [self addSubview:_accessoryGlass];
    [self addSubview:_room];
  }
  _accessoryGlass.hidden = _room.hidden = !v;
  [self simTellAccessory];
  if (v) [_room addSubview:v];
  [self setNeedsLayout];
}
- (void)simTellAccessory {
  if (_room) [SIMOverridesOf(_room, YES) simSetValue:@(_simSmall ? UITabAccessoryEnvironmentInline : UITabAccessoryEnvironmentRegular) forTrait:@"tabAccessoryEnvironment"];
}
// The bar shrinks to a circle with the selected tab, the search tab's button splits off, and the accessory moves between them.
- (void)simSetSmall:(BOOL)small with:(void (^)(void))also {
  if (small == _simSmall) return;
  [self layoutIfNeeded];
  _simSmall = small;
  _moving = YES;
  _tail.hidden = _noButton || !(_simParts || self.simSplits);
  sr_layer_set_number(_bar.layer.srLayer, SR_GLASS_SPACING, 8);
  [UIView animateWithSpringDuration:0.35 bounce:0.1 initialSpringVelocity:0 delay:0 options:UIViewAnimationOptionBeginFromCurrentState | UIViewAnimationOptionAllowUserInteraction animations:^{
    [self simTellAccessory];
    [self setNeedsLayout];
    [self layoutIfNeeded];
    if (also) also();
  } completion:^(BOOL done) {
    if (self->_simSmall != small || !done) return;
    self->_moving = NO;
    if (small) return;
    self->_tail.hidden = self->_noButton || !self->_simParts;
    sr_layer_set_number(self->_bar.layer.srLayer, SR_GLASS_SPACING, 0);
  }];
}
- (CGSize)sizeThatFits:(CGSize)s { return CGSizeMake(s.width, TabHeight() + (self.window ? self.window.safeAreaInsets.bottom : SIMScreenSafeArea().bottom)); }
- (CGSize)intrinsicContentSize { return CGSizeMake(UIViewNoIntrinsicMetric, TabHeight()); }
- (CGFloat)simSideHeight { return AtSide() && !self.hidden ? SideHeight(_buttons.count) : 0; }
- (void)layoutSubviews { [self simMirrored:^{ [self simPlaceUITabBar]; }]; }
- (void)simPlaceUITabBar {
  [super layoutSubviews];
  CGFloat w = self.bounds.size.width, h = self.bounds.size.height;
  NSUInteger n = _buttons.count;
  if (AtSide()) {
    const CGFloat tall = SideHeight(n);
    _bar.transform = CGAffineTransformIdentity;
    _bar.bounds = CGRectMake(0, 0, kSideSize, tall);
    _bar.center = CGPointMake(self.simRTL ? kSideMiddle : w - kSideMiddle, self.superview.bounds.size.height - self.frame.origin.y - kSideBottom - tall / 2);
    _bar.hidden = !n;
    _base.frame = _back.frame = _bar.bounds;
    _glow.alpha = 0;
    _over.hidden = _lens.hidden = _below.hidden = _tail.hidden = YES;
    _base.layer.mask = nil;
    NSUInteger chosen = [_buttons indexOfObjectPassingTest:^BOOL(_UITabBarButton *b, NSUInteger i, BOOL *s) { return b->_item == self->_selectedItem; }];
    _pill.hidden = chosen == NSNotFound || !n;
    _pill.alpha = 1;
    _pill.layer.cornerRadius = 22;
    if (!_pill.hidden) _pill.frame = CGRectMake(2, 2 + kSideTabStep * chosen, kSideSize - 4, kSideTabPill);
    for (NSUInteger i = 0; i < n; i++) {
      _UITabBarButton *b = _buttons[i];
      b->_folded = YES; b->_gone = NO;
      b.transform = CGAffineTransformIdentity;
      b.frame = CGRectMake(0, 2 + kSideTabStep * i, kSideSize, kSideTabPill);
      [b setNeedsLayout];
    }
    return;
  }
  for (_UITabBarButton *b in _buttons) if (!_simParts && !self.simTiny) b->_folded = NO;  // after the side
  if (Glass()) {
    NSArray<_UITabBarButton *> *in = self.simInside;
    BOOL tiny = self.simTiny;
    n = in.count;
    w -= _simParts ? kGlassHeight + 14 : 0;  // how close the capsule may come to the search button is a guess
    CGFloat step = _simWide && n ? (w - 42 - 18) / n : SIMOnPad() ? 78 : kGlassStep;
    _tab = _simWide ? step + 10 : kGlassTab;
    CGFloat wide = 8 + _tab + step * (n ? n - 1 : 0);
    if (wide > w - 42 && n) {  // Tabs that come closer get narrower pills, which overlap as much as before.
      wide = w - 42;
      step = (wide - 8 - (_tab - step)) / n;
      _tab = wide - 8 - step * (n - 1);
    }
    CGFloat x = _simParts ? 21 : (w - wide) / 2;
    w = self.bounds.size.width;
    _bar.bounds = CGRectMake(0, 0, wide, kGlassHeight);
    _bar.center = CGPointMake(x + wide / 2, kGlassHeight / 2);
    CGRect tab = CGRectOffset(self.simSmallTab, -x, 0), search = CGRectOffset(self.simSmallSearch, -x, 0);
    _base.frame = _bar.bounds;
    _back.frame = tiny ? tab : _bar.bounds;
    _glow.frame = _back.bounds;
    _glow.layer.cornerRadius = _back.bounds.size.height / 2;
    // Before it splits off, the search button's glass is hidden inside the bar's.
    CGRect button = CGRectOffset(self.simSearchButton, -x, 0);
    _tail.transform = self.simSearchView.transform = CGAffineTransformIdentity;
    _tail.frame = tiny ? search : _simParts ? button : CGRectMake(wide - kSmall - 7, 7, kSmall, kSmall);
    _bar.hidden = !n;
    _step = step;
    if (_simParts) {
      _UITabBarButton *b = self.simSearchView;
      b->_folded = YES;
      b->_gone = _noButton;
      b.frame = tiny ? search : button;
      [b setNeedsLayout];
      for (_UITabBarButton *o in _overs) if (o->_item == _simSearchItem) o.hidden = YES;
    }
    for (NSUInteger i = 0; i < n; i++) {
      _UITabBarButton *b = in[i], *over = _overs[[_buttons indexOfObjectIdenticalTo:b]];
      BOOL kept = _simKept ? b->_item == _simKept : b->_item == _selectedItem || b->_item == _simSearchItem;
      b->_folded = tiny;
      b->_gone = tiny && !kept;
      b.frame = !tiny ? CGRectMake(round(x + 4 + step * i) - x, 4, _tab, 54) : b->_item == _simSearchItem && self.simSplits ? search : tab;
      [b setNeedsLayout];
      over.bounds = CGRectMake(0, 0, _tab, 54);
      over.center = CGPointMake(round(x + 4 + step * i) - x + _tab / 2, 31);
    }
    [_bar simMirrorParts:_buttons];
    [_overBase simMirrorParts:_overs];
    [_bar simMirrorParts:@[ _back, _tail ]];
    if (_simAccessory) {
      CGFloat left = kSmallMargin + kSmall + kSmallGap;
      _room.frame = _accessoryGlass.frame = _simSmall ? CGRectMake(left, 7, w - left - (self.simSplits ? left : kSmallMargin), kSmall) : CGRectMake(x, -kAccessoryUp, wide, kSmall);
      _simAccessory.frame = _room.bounds;
    }
    if (!_link) { _to = [self simMiddle:self.simSelected]; _place = (Spring){_to, 0}; }
    [self simPlaceLens];
    return;
  }
  _back.frame = self.bounds;
  _line.frame = CGRectMake(0, -1 / UIScreen.mainScreen.scale, w, 1 / UIScreen.mainScreen.scale);
  UIEdgeInsets e = self.safeAreaInsets;
  w -= e.left + e.right;
  CGFloat slot = n ? w / n : w, x = e.left;
  if (Low() && slot > 302) { slot = 302; x = (self.bounds.size.width - slot * n) / 2; }  // seen with two tabs
  for (NSUInteger i = 0; i < n; i++) {
    CGFloat a = x + round(slot * i + 2), b = x + round(slot * (i + 1) - 2);
    _buttons[i].frame = CGRectMake(a, 1, b - a, MIN(TabHeight() - 1, h));
  }
}
- (BOOL)pointInside:(CGPoint)p withEvent:(UIEvent *)e { 
  if (!Glass()) return [super pointInside:p withEvent:e];
  if (AtSide()) return CGRectContainsPoint(_bar.frame, p);
  if (_simAccessory && CGRectContainsPoint(_room.frame, p)) return YES;
  if (!_simKept && !_simSmall && CGRectContainsPoint(_bar.frame, p)) return YES;
  p.x = [self simAcross:p.x];
  if (_simKept) return CGRectContainsPoint(self.simSmallTab, p);
  if (!_simSmall) return _simParts && CGRectContainsPoint(self.simSearchButton, p);
  return CGRectContainsPoint(self.simSmallTab, p) || (self.simSplits && CGRectContainsPoint(self.simSmallSearch, p));
}
- (NSString *)accessibilityLabel { return super.accessibilityLabel ?: @"Tab Bar"; }
- (NSString *)simAccessibilityRole { return @"group"; }
- (NSArray *)simAccessibilityChildren {
  NSMutableArray *a = [NSMutableArray new];
  if (_simAccessory && !_simSmall) [a addObject:_simAccessory];
  for (_UITabBarButton *b in _buttons) if (!b->_gone) [a addObject:b];
  if (_simAccessory && _simSmall) [a addObject:_simAccessory];
  return a;
}
@end

@interface UITab ()
- (UIViewController *)simController:(UITabBarController *)in;
@end
@interface UITabBarController (SIMTabs)
- (void)simTabsChanged;
- (void)simShowTop;
- (void)simRemakeSidebar;
- (BOOL)simOverflows:(NSUInteger)index;
@end
@interface UITab ()
- (UIViewController *)simController:(UITabBarController *)in;
- (void)simSetParent:(UITabGroup *)parent;
- (void)simSetOwner:(UITabBarController *)owner;
- (UITab *)simFind:(NSString *)identifier;
@end
// The button of a tab or of its item, for popovers. The row of tabs at the top of an iPad has none to give.
UIView *SIMViewOfTab(id tab) {
  UITabBarItem *item = [tab isKindOfClass:[UITab class]] ? [tab viewController].tabBarItem : [tab isKindOfClass:[UITabBarItem class]] ? tab : nil;
  if (!item.simBar) return nil;
  for (NSMutableArray<UIView *> *all = [NSMutableArray arrayWithObject:item.simBar]; all.count; [all removeObjectAtIndex:0]) {
    if ([all[0] isKindOfClass:[_UITabBarButton class]] && ((_UITabBarButton *)all[0])->_item == item) return all[0];
    [all addObjectsFromArray:all[0].subviews];
  }
  return nil;
}
@implementation UITab { @package UITabViewControllerProvider _provider; NSString *_ident; }
- (UITabGroup *)managingTabGroup { UITabGroup *g = _parent; while (g && !g.managingNavigationController) g = g.parent; return g; }
- (BOOL)hasVisiblePlacement {
  if (_hidden || !_tabBarController) return NO;
  return _tabBarController.sidebar.available || (!_parent && _preferredPlacement != UITabPlacementSidebarOnly && _preferredPlacement != UITabPlacementOptional);
}
- (void)setHiddenByDefault:(BOOL)h { if (h == _hiddenByDefault) return; _hiddenByDefault = h; self.hidden = h; }
- (void)setSelectedImage:(UIImage *)i { _selectedImage = i; _viewController.tabBarItem.selectedImage = i; }
- (void)setPreferredPlacement:(UITabPlacement)p { if (p != _preferredPlacement) { _preferredPlacement = p; [_tabBarController simTabsChanged]; } }
- (instancetype)initWithTitle:(NSString *)t image:(UIImage *)i identifier:(NSString *)n viewControllerProvider:(UITabViewControllerProvider)p {
  if ((self = [super init])) { _title = [t copy]; _image = i; _identifier = [n copy]; _provider = [p copy]; _enabled = YES; }
  return self;
}
- (UIViewController *)simController:(UITabBarController *)in {
  _tabBarController = in;
  if (_viewController) return _viewController;
  _viewController = _provider ? _provider(self) : nil;
  if (!_viewController) _viewController = [UIViewController new];
  UITabBarItem *i = [[UITabBarItem alloc] initWithTitle:_title image:_image tag:0];
  i.simFills = YES;
  if (_selectedImage) i.selectedImage = _selectedImage;
  i.badgeValue = _badgeValue;
  i.enabled = _enabled;
  i.accessibilityIdentifier = self.accessibilityIdentifier;
  _viewController.tabBarItem = i;
  return _viewController;
}
- (UIView *)simButton { return [_tabBarController.tabBar simButtonOf:_viewController.tabBarItem]; }
- (CGRect)simPlaceIn:(UIView *)v { UIView *b = self.simButton; return b ? [b simPlaceIn:v] : CGRectNull; }
- (void)setTitle:(NSString *)t { _title = [t copy]; _viewController.tabBarItem.title = t; }
- (void)setImage:(UIImage *)i { _image = i; _viewController.tabBarItem.image = i; }
- (void)setBadgeValue:(NSString *)b { _badgeValue = [b copy]; _viewController.tabBarItem.badgeValue = b; }
- (void)setEnabled:(BOOL)e { _enabled = e; _viewController.tabBarItem.enabled = e; }
- (NSString *)accessibilityIdentifier { return _ident; }
- (void)setAccessibilityIdentifier:(NSString *)i { _ident = [i copy]; _viewController.tabBarItem.accessibilityIdentifier = i; }
- (void)setHidden:(BOOL)h { if (h == _hidden) return; _hidden = h; [_tabBarController simTabsChanged]; }
- (void)simSetParent:(UITabGroup *)g { _parent = g; }
- (void)simSetOwner:(UITabBarController *)o { _tabBarController = o; }
- (UITab *)simFind:(NSString *)n { return [_identifier isEqualToString:n] ? self : nil; }
@end
@implementation UITabGroup
- (NSArray<UITab *> *)displayOrder {
  if (!_displayOrderIdentifiers.count) return _children ?: @[];
  NSMutableArray *a = [NSMutableArray new];
  for (NSString *n in _displayOrderIdentifiers) for (UITab *t in _children) if ([t.identifier isEqualToString:n] && ![a containsObject:t]) [a addObject:t];
  for (UITab *t in _children) if (![a containsObject:t]) [a addObject:t];
  return a;
}
- (void)setDisplayOrderIdentifiers:(NSArray *)n { _displayOrderIdentifiers = [n copy]; [self.tabBarController simShowTop]; }
- (void)setSidebarActions:(NSArray *)a { _sidebarActions = [a copy]; [self.tabBarController simShowTop]; }
- (void)setSidebarAppearance:(UITabGroupSidebarAppearance)a { _sidebarAppearance = a; [self.tabBarController simShowTop]; }
- (void)setSidebarDestination:(BOOL)d { _sidebarDestination = d; [self.tabBarController simShowTop]; }
- (instancetype)initWithTitle:(NSString *)t image:(UIImage *)i identifier:(NSString *)n children:(NSArray *)c viewControllerProvider:(UITabViewControllerProvider)p {
  if ((self = [super initWithTitle:t image:i identifier:n viewControllerProvider:p])) self.children = c;
  return self;
}
- (void)setChildren:(NSArray<UITab *> *)c {
  for (UITab *t in _children) [t simSetParent:nil];
  _children = [c copy];
  for (UITab *t in c) [t simSetParent:self];
  if (![c containsObject:_selectedChild]) _selectedChild = nil;
  [self.tabBarController simShowTop];
}
- (UITab *)tabForIdentifier:(NSString *)n { for (UITab *t in _children) { UITab *f = [t simFind:n]; if (f) return f; } return nil; }
- (UITab *)simFind:(NSString *)n { return [super simFind:n] ?: [self tabForIdentifier:n]; }
- (UITab *)simChosen { return _selectedChild ?: (_defaultChildIdentifier ? [self tabForIdentifier:_defaultChildIdentifier] : nil) ?: _children.firstObject; }
- (NSArray *)simStackIn:(UITabBarController *)in {
  UITab *child = _selectedChild ?: (_provider ? nil : self.simChosen);
  NSMutableArray *a = [NSMutableArray new];
  if (_provider) [a addObject:[super simController:in]];
  if (child) [a addObject:[child simController:in]];
  id<UITabBarControllerDelegate> d = in.delegate;
  if ([d respondsToSelector:@selector(tabBarController:displayedViewControllersForTab:proposedViewControllers:)]) return [d tabBarController:in displayedViewControllersForTab:child ?: self proposedViewControllers:a];
  return a;
}
- (UIViewController *)simController:(UITabBarController *)in {
  UINavigationController *n = _managingNavigationController;
  [self simSetOwner:in];
  if (n) {
    if (!n.viewControllers.count) n.viewControllers = [self simStackIn:in];
  }
  UIViewController *c = n ?: _provider ? [super simController:in] : [self.simChosen simController:in];
  if (!c) return [super simController:in];
  if (!_provider || n) {
    UITabBarItem *i = [[UITabBarItem alloc] initWithTitle:self.title image:self.image tag:0];
    i.badgeValue = self.badgeValue;
    i.accessibilityIdentifier = self.accessibilityIdentifier;
    c.tabBarItem = i;
  }
  return c;
}
- (UIViewController *)viewController { return _managingNavigationController ?: super.viewController ?: _selectedChild.viewController; }
- (void)setSelectedChild:(UITab *)t {
  if (t == _selectedChild) return;
  _selectedChild = t;
  UITabBarController *in = self.tabBarController;
  if (!in) return;
  if (_managingNavigationController) [_managingNavigationController setViewControllers:[self simStackIn:in] animated:YES];
  else [in simTabsChanged];
}
@end
@interface UITabBarControllerSidebar ()
@property(nonatomic, weak) UITabBarController *simOwner;
@property(nonatomic) BOOL simQuiet;  // hidden, without telling the owner
@end
@interface UITabBarController (SIMWide)
- (void)simSidebar:(BOOL)on;
- (SIMTabSidebar *)simSide;
- (void)simSidebarMoved;
@end
@interface _UISidebarAnimator : NSObject <UITabBarControllerSidebarAnimating>
@property(nonatomic, readonly) NSMutableArray<dispatch_block_t> *animations, *completions;
@end
@implementation _UISidebarAnimator
- (instancetype)init { if ((self = [super init])) { _animations = [NSMutableArray new]; _completions = [NSMutableArray new]; } return self; }
- (void)addAnimations:(dispatch_block_t)b { [_animations addObject:[b copy]]; }
- (void)addCompletion:(dispatch_block_t)b { [_completions addObject:[b copy]]; }
@end
@implementation UITabBarControllerSidebar
- (BOOL)isAvailable { return _simOwner.simSide != nil; }
- (void)setPreferredLayout:(UITabBarControllerSidebarLayout)l { if (l != _preferredLayout) { _preferredLayout = l; [_simOwner simSidebarMoved]; } }
- (void)setPreferredPlacement:(UITabBarControllerSidebarPlacement)p { if (p != _preferredPlacement) { _preferredPlacement = p; [_simOwner simSidebarMoved]; } }
- (void)setHeaderContentConfiguration:(id<UIContentConfiguration>)c { _headerContentConfiguration = [(id)c copy]; [_simOwner.simSide simEnds]; }
- (void)setFooterContentConfiguration:(id<UIContentConfiguration>)c { _footerContentConfiguration = [(id)c copy]; [_simOwner.simSide simEnds]; }
- (void)setBottomBarView:(UIView *)v { if (v == _bottomBarView) return; [_bottomBarView removeFromSuperview]; _bottomBarView = v; [_simOwner.simSide simEnds]; }
- (void)setDelegate:(id<UITabBarControllerSidebarDelegate>)d { _delegate = d; [_simOwner simRemakeSidebar]; }
- (void)reconfigureItemForTab:(UITab *)t { [_simOwner simRemakeSidebar]; }
- (void)scrollToHeaderAnimated:(BOOL)a { [_simOwner.simSide simScrollTo:0 animated:a]; }
- (void)scrollToFooterAnimated:(BOOL)a { [_simOwner.simSide simScrollTo:CGFLOAT_MAX animated:a]; }
- (void)scrollToTab:(UITab *)t animated:(BOOL)a { [_simOwner.simSide simScrollToTab:t animated:a]; }
- (BOOL)simQuiet { return _hidden; }
- (void)setSimQuiet:(BOOL)h { _hidden = h; }
- (void)setHidden:(BOOL)h { if (h == _hidden) return; _hidden = h; [_simOwner simSidebar:!h]; }
@end
@implementation UISearchTab
- (void)setAutomaticallyActivatesSearch:(BOOL)a { if (a != _automaticallyActivatesSearch) { _automaticallyActivatesSearch = a; [self.tabBarController simTabsChanged]; } }
- (instancetype)initWithViewControllerProvider:(UITabViewControllerProvider)p {
  return [super initWithTitle:@"Search" image:[UIImage systemImageNamed:@"magnifyingglass"] identifier:@"search" viewControllerProvider:p];
}
@end
@implementation UITabAccessory
- (instancetype)initWithContentView:(UIView *)v { if ((self = [super init])) _contentView = v; return self; }
@end

// The texts start after a column as wide as the widest icon.
@interface _UIMoreListCell : UITableViewCell
@property(nonatomic) CGFloat column;
@end
@implementation _UIMoreListCell
- (void)layoutSubviews {
  [super layoutSubviews];
  if (self.effectiveUserInterfaceLayoutDirection == UIUserInterfaceLayoutDirectionRightToLeft) return;
  self.imageView.center = CGPointMake(15 + _column / 2, self.imageView.center.y);
  CGRect f = self.textLabel.frame;
  f.origin.x = _column > 0 ? 30 + _column : 15;
  self.textLabel.frame = f;
}
@end
// The list behind the last tab.
@interface _UIMoreListController : UITableViewController
@property(nonatomic, copy) NSArray<UIViewController *> *pages;
@property(nonatomic, copy) void (^chosen)(UIViewController *page);
@end
@implementation _UIMoreListController
- (void)viewDidLoad { [super viewDidLoad]; self.tableView.simStartsWithLine = YES; }
- (void)setPages:(NSArray *)p { _pages = [p copy]; [self.viewIfLoaded layoutIfNeeded]; if (self.viewIfLoaded) [self.tableView reloadData]; }
- (UIImage *)iconOf:(UITabBarItem *)i { return Glass() || i.simFills ? i.image.simFilled : i.image; }
- (NSInteger)tableView:(UITableView *)t numberOfRowsInSection:(NSInteger)s { return (NSInteger)_pages.count; }
- (UITableViewCell *)tableView:(UITableView *)t cellForRowAtIndexPath:(NSIndexPath *)p {
  _UIMoreListCell *c = [t dequeueReusableCellWithIdentifier:@"page"] ?: [[_UIMoreListCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:@"page"];
  UITabBarItem *i = _pages[(NSUInteger)p.row].tabBarItem;
  c.textLabel.text = i.title;
  c.imageView.image = [self iconOf:i];
  CGFloat w = 0;
  for (UIViewController *o in _pages) w = MAX(w, [self iconOf:o.tabBarItem].size.width);
  c.column = w;
  c.separatorInset = UIEdgeInsetsMake(0, w > 0 ? 30 + w : 15, 0, Glass() ? 16 : 0);
  c.imageView.alpha = 0.8;
  c.detailTextLabel.text = i.badgeValue;
  c.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
  return c;
}
- (void)tableView:(UITableView *)t didSelectRowAtIndexPath:(NSIndexPath *)p { _chosen(_pages[(NSUInteger)p.row]); }
@end

/// Opens from Edit in the "More" list: all tabs that may move, above the bar that they are dragged to.
/// There is no picture of Apple's page yet, so its sizes are a guess.
@interface _UITabArrangeItem : UIView
@property(nonatomic, strong) UIViewController *page;
@end
@implementation _UITabArrangeItem
- (instancetype)initWithPage:(UIViewController *)c {
  if ((self = [super initWithFrame:CGRectMake(0, 0, 76, 60)])) {
    _page = c;
    UITabBarItem *item = c.tabBarItem;
    UIImage *image = Glass() || item.simFills ? item.image.simFilled : item.image;
    if (image.symbolImage) image = [image imageByApplyingSymbolConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:22 weight:UIImageSymbolWeightMedium]];
    UIImageView *i = [[UIImageView alloc] initWithImage:image];
    i.frame = CGRectMake(20, 2, 36, 36);
    i.contentMode = image.symbolImage ? UIViewContentModeCenter : UIViewContentModeScaleAspectFit;
    UILabel *l = [[UILabel alloc] initWithFrame:CGRectMake(0, 42, 76, 14)];
    l.text = item.title;
    l.font = [UIFont systemFontOfSize:11 weight:UIFontWeightMedium];
    l.textAlignment = NSTextAlignmentCenter;
    for (UIView *v in @[ i, l ]) [self addSubview:v];
    self.accessibilityLabel = item.accessibilityLabel ?: item.title;
  }
  return self;
}
- (BOOL)isAccessibilityElement { return YES; }
- (NSString *)simAccessibilityRole { return @"button"; }
@end

@interface _UITabArrangeController : UIViewController
@property(nonatomic, copy) NSArray<UIViewController *> *movable;
@property(nonatomic, copy) void (^dropped)(UIViewController *page, CGPoint inWindow);
@property(nonatomic, copy) dispatch_block_t finished;
@end
@implementation _UITabArrangeController { NSMutableArray<_UITabArrangeItem *> *_items; UILabel *_hint; _UITabArrangeItem *_carried; }
- (void)viewDidLoad {
  [super viewDidLoad];
  self.view.backgroundColor = UIColor.systemBackgroundColor;
  _items = [NSMutableArray new];
  for (UIViewController *c in _movable) {
    _UITabArrangeItem *i = [[_UITabArrangeItem alloc] initWithPage:c];
    [i addGestureRecognizer:[[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(simCarry:)]];
    [_items addObject:i];
    [self.view addSubview:i];
  }
  _hint = [UILabel new];
  _hint.text = @"Drag the icons to\norganize tabs.";
  _hint.numberOfLines = 2;
  _hint.textAlignment = NSTextAlignmentCenter;
  _hint.textColor = UIColor.secondaryLabelColor;
  _hint.font = [UIFont systemFontOfSize:17];
  [self.view addSubview:_hint];
}
- (void)viewDidLayoutSubviews {
  [super viewDidLayoutSubviews];
  CGFloat w = self.view.bounds.size.width, top = self.view.safeAreaInsets.top + 20, cell = (w - 32) / 4;
  for (NSUInteger n = 0; n < _items.count; n++) {
    NSUInteger column = self.view.simRTL ? 3 - n % 4 : n % 4;
    _items[n].center = CGPointMake(16 + cell * (column + 0.5), top + 30 + 84 * (n / 4));
  }
  _hint.frame = CGRectMake(16, top + 84 * ((_items.count + 3) / 4) + 24, w - 32, 44);
}
- (void)simCarry:(UIPanGestureRecognizer *)g {
  UIView *over = self.view.window;
  CGPoint p = [g locationInView:over];
  if (g.state == UIGestureRecognizerStateBegan) {
    _carried = [[_UITabArrangeItem alloc] initWithPage:((_UITabArrangeItem *)g.view).page];
    _carried.transform = CGAffineTransformMakeScale(1.2, 1.2);
    _carried.userInteractionEnabled = NO;
    [over addSubview:_carried];
  }
  _carried.center = CGPointMake(p.x, p.y - 20);
  if (g.state == UIGestureRecognizerStateBegan || g.state == UIGestureRecognizerStateChanged) return;
  UIViewController *c = _carried.page;
  [_carried removeFromSuperview];
  _carried = nil;
  if (c && g.state == UIGestureRecognizerStateEnded) _dropped(c, p);
}
- (void)simDone { _finished(); }
@end

@interface UITabBarController () <UINavigationControllerDelegate>
@end
@implementation UITabBarController { SIMGlassView *_padGlass; UIView *_padRoom; NSHashTable<UITabBarItem *> *_visited; NSInteger _batch; BOOL _batchChanged; CGFloat _kept, _insetFor; __weak UIViewController *_keptBy; dispatch_block_t _endSwitch; __weak UIViewController *_inFront;  // whose view is in the container
  UINavigationController *_more; _UIMoreListController *_moreList; UITabBarItem *_moreItem; BOOL _inMore; UINavigationController *_arranging; NSMutableArray<UIViewController *> *_order; UIViewController *_lent; __weak UIViewController *_lastOfMore; NSArray<UIViewController *> *_lentStack; UITabBarControllerSidebar *_sidebar; UIView *_container; UIView *_carrier; NSUInteger _index; CGFloat _scrolled; UITabBarItem *_last; UISearchBar *_field; BOOL _starts; SIMTopTabs *_top; SIMTabSidebar *_side; UIControl *_shade; int _turn; }
- (UIViewController *)childViewControllerForStatusBarStyle { return self.selectedViewController; }
- (UIViewController *)childViewControllerForStatusBarHidden { return self.selectedViewController; }
@synthesize viewControllers = _viewControllers;
- (instancetype)initWithNibName:(NSString *)n bundle:(NSBundle *)b {
  if ((self = [super initWithNibName:n bundle:b])) {
    _index = NSNotFound;
    self.tabBar = [UITabBar new];
    _tabs = @[];
  }
  return self;
}
// Read-only for apps, but storyboards name a class for it, and apps set it with setValue(bar, forKey: "tabBar").
- (void)setTabBar:(UITabBar *)b {
  UITabBar *old = _tabBar;
  if (b == old || !b) return;
  _tabBar = b;
  __weak UITabBarController *me = self;
  b.simTapped = ^(UITabBarItem *i) { [me simEndCarrying]; [me simTap:i]; };
  b.simExpand = ^{ [me simShrink:NO]; };
  if (!old) return;
  b.simReloaded = old.simReloaded;
  if (old.items) { b.items = old.items; b.selectedItem = old.selectedItem; }
  if (!old.superview) return;
  b.frame = old.frame; b.hidden = old.hidden;
  [old.superview insertSubview:b aboveSubview:old];
  [old removeFromSuperview];
  [self.view setNeedsLayout];
}
- (instancetype)initWithTabs:(NSArray<UITab *> *)t { if ((self = [self initWithNibName:nil bundle:nil])) self.tabs = t; return self; }
- (UILayoutGuide *)contentLayoutGuide { (void)self.view; return _container.safeAreaLayoutGuide; }
- (void)performBatchUpdates:(void (NS_NOESCAPE ^)(void))updates {
  _batch++;
  updates();
  if (--_batch == 0 && _batchChanged) { _batchChanged = NO; [self simTabsChanged]; }
}
- (void)setProminentTabIdentifier:(NSString *)n animated:(BOOL)a { self.prominentTabIdentifier = n; }
- (void)loadView {
  UIView *v = [[UIView alloc] initWithFrame:SIMWindowBounds()];
  // iOS 27.2 shows the system background where a page has none of its own (test-apps/14-glass-uikit).
  if (Glass()) v.backgroundColor = UIColor.systemBackgroundColor;
  _container = [[UIView alloc] initWithFrame:v.bounds];
  _container.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
  [v addSubview:_container];
  // Pages that load now can already ask how high the bar is. The space below it comes with the window.
  _tabBar.frame = CGRectMake(0, v.bounds.size.height - TabHeight(), v.bounds.size.width, TabHeight());
  [v addSubview:_tabBar];
  self.view = v;
  if (SIMIsPad() && self.traitCollection.horizontalSizeClass == UIUserInterfaceSizeClassRegular) [self simMakeWide];
  [self simShow];
}
#pragma mark In a wide window
- (void)simMakeWide {
  __weak UITabBarController *me = self;
  _top = [SIMTopTabs new];
  _top.tapped = ^(UITabBarItem *i) { [me simTap:i]; };
  _top.moved = ^{ UIViewController *c = me.selectedViewController; if ([c isKindOfClass:[UINavigationController class]]) [((UINavigationController *)c).navigationBar setNeedsLayout]; };
  _tabBar.simReloaded = ^{ [me simShowTop]; };
  [self.view addSubview:_top];
  // Seen on iOS 18.0: automatic has the sidebar too, in an app with a group of tabs. Without one it is a guess.
  if (!self.simWantsSide) { [self simPutAccessory]; return; }
  (void)self.sidebar;
  _shade = [UIControl new];
  _shade.backgroundColor = [UIColor colorWithDynamicProvider:^(UITraitCollection *t) { return [UIColor colorWithWhite:0 alpha:t.userInterfaceStyle == UIUserInterfaceStyleDark ? 0.48 : 0.2]; }];
  _shade.accessibilityLabel = @"dismiss popup"; _shade.accessibilityIdentifier = @"PopoverDismissRegion";
  [_shade addTarget:self action:@selector(simCloseSidebar) forControlEvents:UIControlEventTouchUpInside];
  [self.view addSubview:_shade];
  _side = [SIMTabSidebar new];
  _side.owner = self;
  _side.tapped = ^(UITab *t) { [me simPick:t]; };
  _side.toggle = ^{ [me simCloseSidebar]; };
  _top.toggle = ^{ me.sidebar.hidden = NO; };
  [self.view addSubview:_side];
  [self simPutAccessory];
  [_side simEnds];
  [self simAvailable];
}
- (BOOL)simWantsSide {
  BOOL groups = NO;
  for (UITab *t in _tabs) groups |= [t isKindOfClass:[UITabGroup class]];
  return _mode == UITabBarControllerModeTabSidebar || (_mode == UITabBarControllerModeAutomatic && groups);
}
// Many apps set the mode and the tabs in viewDidLoad.
- (void)simRemakeWide {
  if (!_top || self.simWantsSide == (_side != nil)) return;
  BOOL had = _side != nil;
  UITabBarItem *selected = _top.selectedItem;
  for (UIView *v in @[ _top, _shade ?: _top, _side ?: _top ]) [v removeFromSuperview];
  _shade = nil; _side = nil; _turn = 0;
  [self simMakeWide];
  _top.selectedItem = selected;
  if (had) [self simAvailable];
  [self simShowTabs];
  [self.view setNeedsLayout];
  [self simInsetAll];
}
- (void)setMode:(UITabBarControllerMode)m { _mode = m; [self simRemakeWide]; }
- (SIMTabSidebar *)simSide { return _side; }
- (void)simAvailable {
  id<UITabBarControllerSidebarDelegate> d = _sidebar.delegate;
  if ([d respondsToSelector:@selector(tabBarController:sidebarAvailabilityDidChange:)]) [d tabBarController:self sidebarAvailabilityDidChange:_sidebar];
}
// The app wants it elsewhere, or open or closed at first.
- (void)simSidebarMoved { _turn = 0; [self.viewIfLoaded setNeedsLayout]; [self simPlaceWide]; [self simInsetAll]; }
/// The window became wide or narrow: the tabs move between its top and its bottom.
- (void)simWidthClassChanged {
  BOOL wide = SIMIsPad() && self.traitCollection.horizontalSizeClass == UIUserInterfaceSizeClassRegular;
  if (!self.viewIfLoaded || wide == (_top != nil)) return;
  if (_endSwitch) _endSwitch();
  if (wide) [self simMakeWide];
  else {
    for (UIView *v in @[ _top, _shade ?: _top, _side ?: _top ]) [v removeFromSuperview];
    BOOL had = _side != nil;
    _top = nil; _shade = nil; _side = nil; _turn = 0;
    [self simPutAccessory];
    if (had) [self simAvailable];
    _container.frame = self.view.bounds;
    _container.simBarInsets = UIEdgeInsetsZero;
  }
  // Narrow windows can have other tabs, and a list behind the last one if there are more than five.
  if (_tabs.count) [self simTabsChanged]; else [self setViewControllers:_viewControllers];
  [self simInsetAll];
}
- (void)simCloseSidebar { self.sidebar.hidden = YES; }
// Upright there is no room beside the page.
- (BOOL)simCovers {
  if (_sidebar.preferredLayout) return _sidebar.preferredLayout == UITabBarControllerSidebarLayoutOverlap;
  return self.simUpright;
}
- (BOOL)simUpright { CGSize z = self.view.bounds.size; return z.width < z.height; }
- (BOOL)simSideShows { return _side && !_sidebar.hidden && !_tabBarHidden; }
- (CGFloat)simTabsStart { return self.simTopShows && _top.bounds.size.width > 0 ? _top.simStart : 0; }
- (BOOL)simTopShows { return _top && !_tabBarHidden && !self.simSideShows; }
- (void)simSidebar:(BOOL)on {
  if (!_side) return;
  _UISidebarAnimator *with = [_UISidebarAnimator new];
  id<UITabBarControllerSidebarDelegate> d = _sidebar.delegate;
  if ([d respondsToSelector:@selector(tabBarController:sidebarVisibilityWillChange:animator:)]) [d tabBarController:self sidebarVisibilityWillChange:_sidebar animator:with];
  [self simInsetAll];
  [UIView animateWithDuration:0.4 delay:0 usingSpringWithDamping:1 initialSpringVelocity:0 options:UIViewAnimationOptionAllowUserInteraction animations:^{
    [self simPlaceWide]; [self->_container layoutIfNeeded];
    for (dispatch_block_t b in with.animations) b();
  } completion:^(BOOL f) { for (dispatch_block_t b in with.completions) b(); }];
}
- (void)simPick:(UITab *)t {
  UITab *was = self.selectedTab;
  if ([_delegate respondsToSelector:@selector(tabBarController:shouldSelectTab:)] && ![_delegate tabBarController:self shouldSelectTab:t]) return;
  if ([t isKindOfClass:[UITabGroup class]]) ((UITabGroup *)t).selectedChild = nil;  // its own page
  self.selectedTab = t;
  if ([_delegate respondsToSelector:@selector(tabBarController:didSelectTab:previousTab:)]) [_delegate tabBarController:self didSelectTab:t previousTab:was];
  if (self.simCovers) [self simCloseSidebar];
}
// On its side the sidebar is open at first, upright it isn't.
- (void)simTurned {
  int turn = self.simUpright ? 1 : 2;
  if (!_side || turn == _turn) return;
  _turn = turn;
  UITabBarControllerSidebarPlacement p = _sidebar.preferredPlacement;
  _sidebar.simQuiet = p == UITabBarControllerSidebarPlacementTabBar || self.simCovers || (turn == 1 && p != UITabBarControllerSidebarPlacementSidebar);
  [self simInsetAll];
}
// A search field can take the place of the tabs.
- (void)simShowTabs { if (_top) _top.alpha = self.simTopShows && !self.simNav.navigationBar.simTabsAway ? 1 : 0; }
- (void)simPlaceWide {
  if (!_top) return;
  [self simTurned];
  CGRect b = self.view.bounds;
  CGFloat w = SIMTabSidebar.width, x = self.simSideShows ? w : 0;
  BOOL rtl = self.view.simRTL;
  // The page goes on behind the sidebar, and keeps its content beside it.
  CGFloat beside = self.simCovers ? 0 : x;
  _container.frame = b;
  _container.simBarInsets = UIEdgeInsetsMake(0, rtl ? 0 : beside, 0, rtl ? beside : 0);
  _side.covers = self.simCovers;
  _shade.frame = b;
  [self simPlaceAccessory];
  _shade.alpha = x && self.simCovers ? 1 : 0;
  _shade.accessibilityElementsHidden = !_shade.alpha;
  _top.frame = CGRectMake(0, self.view.safeAreaInsets.top, b.size.width, SIMTopTabsRow);
  [self simShowTop];
  _side.accessibilityElementsHidden = !self.simSideShows;
  CGRect side = CGRectMake(rtl ? b.size.width - x : x - w, 0, w, b.size.height);
  // Off the screen it has no safe area.
  if (!CGRectEqualToRect(side, _side.frame)) { _side.frame = side; [_side setNeedsLayout]; }
  _side.accessibilityElementsHidden = !x;
}
- (CGFloat)simBarHeight { return _top ? (self.simPadAccessory ? kPadAccessory : 0) : _tabBarHidden ? 0 : self.simTabRoom + (_tabBar.simAccessory && !_tabBar.simSmall ? kAccessoryUp : 0); }
- (CGFloat)simLargeHeight { return 0; }
- (CGFloat)simSearchFold { return 0; }
- (UINavigationController *)simNav { UIViewController *c = self.simFront; return [c isKindOfClass:[UINavigationController class]] ? (UINavigationController *)c : nil; }
- (BOOL)simBarAway { return _tabBar.hidden; }

#pragma mark Small bar and accessory
- (void)setTabs:(NSArray *)t { [self setTabs:t animated:NO]; }
- (void)setTabs:(NSArray<UITab *> *)t animated:(BOOL)a {
  _tabs = [t copy];
  NSMutableArray *pages = [NSMutableArray new];
  UITabBarItem *search = nil;
  BOOL parts = NO;
  for (UITab *i in self.simBarTabs) {
    [pages addObject:[i simController:self]];
    if ([i isKindOfClass:[UISearchTab class]]) { search = i.viewController.tabBarItem; parts = Glass() && ((UISearchTab *)i).automaticallyActivatesSearch; }
  }
  _tabBar.simSearchItem = search;
  _tabBar.simParts = parts;
  _tabBar.simWide = _bottomAccessory != nil;
  [self setViewControllers:pages animated:a];
  [self simRemakeWide];
}
- (void)simTabsChanged { if (_batch) { _batchChanged = YES; return; } [self setTabs:_tabs animated:NO]; }
- (NSArray<UITab *> *)simBarTabs {
  NSMutableArray *a = [NSMutableArray new];
  if (_compactTabIdentifiers && self.traitCollection.horizontalSizeClass != UIUserInterfaceSizeClassRegular) for (NSString *n in _compactTabIdentifiers) { UITab *t = [self tabForIdentifier:n]; if (t && !t.hidden) [a addObject:t]; }
  else {
    // Tabs that are only for the sidebar are here too, as a narrow window has none. A wide one leaves them out of its bar (simShowTop).
    for (UITab *t in _tabs) if (!t.hidden && ![t isKindOfClass:[UISearchTab class]]) [a addObject:t];
    for (UITab *t in _tabs) if (!t.hidden && [t isKindOfClass:[UISearchTab class]]) [a addObject:t];  // always last
    // If the last place is for the list of the others, pinned tabs and search keep theirs on iOS 27.2. Before, it is just the first four.
    NSUInteger places = self.simRoom - 1;
    if (Glass() && a.count > self.simRoom) {
      NSMutableArray *kept = [NSMutableArray new], *first = [NSMutableArray new];
      for (UITab *t in a) if (t.preferredPlacement == UITabPlacementPinned && kept.count + ([a.lastObject isKindOfClass:[UISearchTab class]] ? 1 : 0) < places) [kept addObject:t];
      if ([a.lastObject isKindOfClass:[UISearchTab class]]) [kept addObject:a.lastObject];
      [a removeObjectsInArray:kept];
      while (first.count + kept.count < places) { [first addObject:a[0]]; [a removeObjectAtIndex:0]; }
      a = [[[first arrayByAddingObjectsFromArray:kept] arrayByAddingObjectsFromArray:a] mutableCopy];
    }
  }
  return a;
}
- (void)setCompactTabIdentifiers:(NSArray *)n { _compactTabIdentifiers = [n copy]; if (_tabs.count) [self simTabsChanged]; }
- (UITab *)tabForIdentifier:(NSString *)n { for (UITab *t in _tabs) { UITab *f = [t simFind:n]; if (f) return f; } return nil; }
- (UITabBarControllerSidebar *)sidebar { if (!_sidebar) { _sidebar = [UITabBarControllerSidebar new]; _sidebar.hidden = YES; _sidebar.simOwner = self; } return _sidebar; }
- (UITab *)simTabOf:(UIViewController *)c { for (UITab *t in self.simBarTabs) if (c && t.viewController == c) return t; return nil; }
- (UITab *)selectedTab {
  UITab *t = [self simTabOf:self.selectedViewController];
  return [t isKindOfClass:[UITabGroup class]] ? ((UITabGroup *)t).selectedChild ?: t : t;
}
- (void)setSelectedTab:(UITab *)t {
  UITabGroup *g = t.parent;
  if (g && ![self.simBarTabs containsObject:t]) { g.selectedChild = t; self.selectedTab = g; return; }
  if (t.viewController) self.selectedViewController = t.viewController; }
- (void)setBottomAccessory:(UITabAccessory *)a { [self setBottomAccessory:a animated:NO]; }
- (void)setBottomAccessory:(UITabAccessory *)a animated:(BOOL)animated {
  _bottomAccessory = a;
  if (!Glass()) return;
  _tabBar.simWide = a != nil;
  [self simPutAccessory];
  [self simInsetAll];
}
- (UIView *)simPadAccessory { return _top && Glass() && !_tabBarHidden ? _bottomAccessory.contentView : nil; }
// With the tabs at the top, the app's view is on a capsule of its own at the bottom of the page.
- (void)simPutAccessory {
  UIView *v = self.simPadAccessory;
  if (!v) { [_padGlass removeFromSuperview]; [_padRoom removeFromSuperview]; _padGlass = nil; _padRoom = nil; _tabBar.simAccessory = _bottomAccessory.contentView; return; }
  _tabBar.simAccessory = nil;
  if (!_padRoom) {
    _padGlass = [[SIMGlassView alloc] initWithKind:SR_GLASS_REGULAR];
    _padRoom = [UIView new];
    _padRoom.clipsToBounds = YES;
    [SIMOverridesOf(_padRoom, YES) simSetValue:@(UITabAccessoryEnvironmentRegular) forTrait:@"tabAccessoryEnvironment"];
  }
  // The shade beside a sidebar doesn't dim it.
  [self.view insertSubview:_padGlass aboveSubview:_shade ?: _container];
  [self.view insertSubview:_padRoom aboveSubview:_padGlass];
  if (v.superview != _padRoom) { for (UIView *s in _padRoom.subviews) [s removeFromSuperview]; [_padRoom addSubview:v]; }
  [self simPlaceAccessory];
}
- (void)simPlaceAccessory {
  if (!_padRoom) return;
  // Beside the sidebar, also where that one covers the page.
  CGSize b = self.view.bounds.size;
  CGFloat side = self.simSideShows ? SIMTabSidebar.width : 0;
  _padRoom.frame = _padGlass.frame = CGRectMake(kPadAccessoryMargin + (self.view.simRTL ? 0 : side), b.height - self.view.safeAreaInsets.bottom - kPadAccessory, b.width - side - 2 * kPadAccessoryMargin, kPadAccessory);
  _padGlass.radius = _padRoom.layer.cornerRadius = kPadAccessory / 2;
  _padRoom.subviews.firstObject.frame = _padRoom.bounds;
}
- (void)simInsetAll { for (UIViewController *c in _viewControllers) if (c.viewIfLoaded) [self simInset:c]; }
- (void)setTabBarMinimizeBehavior:(UITabBarMinimizeBehavior)b { _tabBarMinimizeBehavior = b; if (b != UITabBarMinimizeBehaviorOnScrollDown && b != UITabBarMinimizeBehaviorOnScrollUp) [self simShrink:NO]; }
- (void)simShrink:(BOOL)small {
  if (!Glass() || small == _tabBar.simSmall) return;
  _scrolled = 0;
  [_tabBar simSetSmall:small with:^{ [self simInsetAll]; }];
}
// Only a drag that ends at the top, or a tap on the small button, brings the bar back. Scrolling up elsewhere does not (iOS 27.2).
- (void)simScrolled:(UIScrollView *)s by:(CGFloat)by {
  if (!s.window || _tabBar.hidden) return;
  if (_tabBarMinimizeBehavior != UITabBarMinimizeBehaviorOnScrollDown && _tabBarMinimizeBehavior != UITabBarMinimizeBehaviorOnScrollUp) return;
  CGFloat top = -s.adjustedContentInset.top - s.simTopSlack, y = s.contentOffset.y;
  BOOL down = _tabBarMinimizeBehavior == UITabBarMinimizeBehaviorOnScrollDown;
  if (down && y <= top + 0.5) { [self simShrink:NO]; return; }
  // The bar starts to shrink after about 40 points in one direction.
  // A page that is still moving when the bar comes back does not shrink it again.
  _scrolled = y <= top || (down ? by < 0 : by > 0) || (!s.dragging && _scrolled == 0) ? 0 : _scrolled + fabs(by);
  if (_scrolled > 40) [self simShrink:YES];
}

#pragma mark Search field
// iOS 27.2 turns the bar into a field if the search tab starts a search by itself. Measured with test-apps/14-glass-uikit.
- (BOOL)simFieldIn:(UINavigationController *)n {
  return _tabBar.simParts && !_tabBarHidden && n && n == self.simNav && n.tabBarItem == _tabBar.simSearchItem && n.topViewController.navigationItem.searchController;
}
- (void)simUpdateField { [self simUpdateField:NO]; }
// Where the search button is, for a search bar that starts as it or ends as it. Both lay themselves out from the leading side.
- (CGRect)simButtonIn:(UISearchBar *)bar {
  CGRect (^across)(UIView *, CGRect) = ^CGRect(UIView *v, CGRect r) { if (v.simRTL) r.origin.x = [v simAcross:CGRectGetMaxX(r)]; return r; };
  return across(bar, [_tabBar convertRect:across(_tabBar, _tabBar.simSearchButton) toView:bar]);
}
- (void)simUpdateField:(BOOL)start {
  if (!Glass() || !self.viewIfLoaded) return;
  UINavigationController *n = self.simNav;
  UISearchController *search = [self simFieldIn:n] ? n.topViewController.navigationItem.searchController : nil;
  UISearchBar *bar = search.searchBar, *was = _field;
  if (bar == was) return;
  _field = bar;
  BOOL seen = self.view.window != nil;
  __weak UITabBarController *me = self;
  if (bar) {
    search.simClosed = ^{ [me simLeaveField]; };
    [UIView performWithoutAnimation:^{
      bar.simLeaving = NO;
      bar.simButton = CGRectNull;
      [n.view layoutIfNeeded];
      if (start) search.active = YES;
      [n.view layoutIfNeeded];
      [self simPlaceBar];
      [self->_tabBar layoutIfNeeded];
      bar.alpha = 1;
      if (seen) bar.simButton = [self simButtonIn:bar];
      [bar layoutIfNeeded];
      [self->_tabBar simShowSearchButton:NO];
    }];
  }
  UITabBarItem *kept = _last ?: _tabBar.items.firstObject;
  if (was && !bar) {
    was.simLeaving = YES;
    [UIView performWithoutAnimation:^{ if (was.superview != self.view) [self.view addSubview:was]; }];
  }
  void (^move)(void) = ^{
    [self->_tabBar simSetKept:bar ? kept : nil animated:YES];
    if (bar) { bar.simButton = CGRectNull; [bar layoutIfNeeded]; return; }
    if (!was) return;
    // The keyboard may have been up.
    CGFloat h = self.view.bounds.size.height, low = self.view.safeAreaInsets.bottom > 0 ? 28 : 16;
    was.frame = CGRectMake(self.view.simRTL ? low : low + 60, h - low - 48, self.view.bounds.size.width - 2 * low - 60, 48);
    was.simButton = [self simButtonIn:was];
    [was layoutIfNeeded];
  };
  void (^done)(BOOL) = ^(BOOL f) {
    if (self->_field) return;
    if (was.simLeaving) { was.simLeaving = NO; [was removeFromSuperview]; was.simButton = CGRectNull; }
    [self->_tabBar simShowSearchButton:YES];
  };
  if (!seen) { [UIView performWithoutAnimation:move]; done(YES); return; }
  [UIView animateWithSpringDuration:0.35 bounce:0.1 initialSpringVelocity:0 delay:0 options:UIViewAnimationOptionBeginFromCurrentState | UIViewAnimationOptionAllowUserInteraction animations:move completion:done];
}
// The close button goes back to the tab that was open before.
- (void)simLeaveField {
  UITabBarItem *i = _tabBar.simKept;
  if (i) [self simTap:i];
}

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
  _customizableViewControllers = [v copy];
  NSUInteger room = self.simRoom;
  if (_inMore || _lent) [self simLeaveMore];
  if (v.count > room) {
    (void)self.moreNavigationController;
    _moreList.pages = [v subarrayWithRange:NSMakeRange(room - 1, v.count - room + 1)];
    [self simOfferEdit];
    [items removeObjectsInRange:NSMakeRange(room - 1, items.count - room + 1)];
    [items addObject:_moreItem];
  } else _moreList.pages = @[];
  _tabBar.items = items;
  NSUInteger n = was ? [v indexOfObjectIdenticalTo:was] : NSNotFound;
  _index = n != NSNotFound ? n : v.count ? 0 : NSNotFound;
  [self simShow];
}
- (NSUInteger)selectedIndex { return _index; }
#pragma mark More
- (void)setCustomizableViewControllers:(NSArray *)c { _customizableViewControllers = [c copy]; [self simOfferEdit]; }
- (void)simOfferEdit { _moreList.navigationItem.rightBarButtonItem = _customizableViewControllers.count ? [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemEdit target:self action:@selector(simArrange)] : nil; }
// The bar stays in front and shows each change. The pages themselves move when the person is done.
- (void)simArrange {
  if (_arranging) return;
  NSMutableArray *movable = [NSMutableArray new];
  for (UIViewController *c in _viewControllers) if ([_customizableViewControllers containsObject:c]) [movable addObject:c];
  if ([self.delegate respondsToSelector:@selector(tabBarController:willBeginCustomizingViewControllers:)]) [self.delegate tabBarController:self willBeginCustomizingViewControllers:movable];
  _order = [_viewControllers mutableCopy];
  _UITabArrangeController *page = [_UITabArrangeController new];
  page.movable = movable;
  page.navigationItem.title = @"Configure";
  page.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemDone target:page action:@selector(simDone)];
  __weak UITabBarController *me = self;
  page.dropped = ^(UIViewController *c, CGPoint p) { [me simDrop:c at:p]; };
  page.finished = ^{ [me simEndArranging]; };
  _arranging = [[UINavigationController alloc] initWithRootViewController:page];
  [self addChildViewController:_arranging];
  UIView *v = _arranging.view;
  v.frame = self.view.bounds;
  v.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
  [self.view insertSubview:v aboveSubview:_container];
  [_arranging didMoveToParentViewController:self];
  _tabBar.userInteractionEnabled = NO;
  v.transform = CGAffineTransformMakeTranslation(0, v.bounds.size.height);
  [UIView animateWithDuration:0.4 delay:0 options:UIViewAnimationOptionCurveEaseOut animations:^{ v.transform = CGAffineTransformIdentity; } completion:^(BOOL f) { if (self->_arranging) self->_container.hidden = YES; }];
}
- (void)simDrop:(UIViewController *)c at:(CGPoint)p {
  if (!_order || ![_tabBar pointInside:[_tabBar convertPoint:p fromView:nil] withEvent:nil]) return;
  NSUInteger from = [_order indexOfObjectIdenticalTo:c], places = self.simRoom - 1, to = NSNotFound;
  CGFloat best = CGFLOAT_MAX;
  for (NSUInteger n = 0; n < places && n < _order.count; n++) {
    UIView *b = [_tabBar simButtonOf:_order[n].tabBarItem];
    if (!b) continue;
    CGFloat away = fabs([b convertPoint:CGPointMake(CGRectGetMidX(b.bounds), 0) toView:nil].x - p.x);
    if (away < best) { best = away; to = n; }
  }
  if (from == NSNotFound || to == NSNotFound || from == to || ![_customizableViewControllers containsObject:_order[to]]) return;
  [_order exchangeObjectAtIndex:from withObjectAtIndex:to];
  NSMutableArray *items = [NSMutableArray new];
  for (NSUInteger n = 0; n < places; n++) [items addObject:_order[n].tabBarItem];
  [items addObject:_moreItem];
  _tabBar.items = items;
  _tabBar.selectedItem = _moreItem;
}
- (void)simEndArranging {
  if (!_arranging) return;
  NSArray<UIViewController *> *order = _order;
  const BOOL changed = ![order isEqualToArray:_viewControllers];
  _order = nil;
  if ([self.delegate respondsToSelector:@selector(tabBarController:willEndCustomizingViewControllers:changed:)]) [self.delegate tabBarController:self willEndCustomizingViewControllers:order changed:changed];
  if (changed) {
    NSArray *movable = _customizableViewControllers;
    if (_tabs.count) {
      _tabs = [_tabs sortedArrayUsingComparator:^NSComparisonResult(UITab *a, UITab *b) {
        NSUInteger x = [order indexOfObject:a.viewController], y = [order indexOfObject:b.viewController];
        return x < y ? NSOrderedAscending : x > y ? NSOrderedDescending : NSOrderedSame;
      }];
    }
    self.viewControllers = order;
    self.customizableViewControllers = movable;
    [self simShowMore];
  }
  UINavigationController *n = _arranging;
  _arranging = nil;
  _tabBar.userInteractionEnabled = YES;
  _container.hidden = NO;
  [UIView animateWithDuration:0.35 delay:0 options:UIViewAnimationOptionCurveEaseIn animations:^{ n.view.transform = CGAffineTransformMakeTranslation(0, n.view.bounds.size.height); } completion:^(BOOL f) {
    [n willMoveToParentViewController:nil];
    [n.view removeFromSuperview];
    [n removeFromParentViewController];
  }];
  if ([self.delegate respondsToSelector:@selector(tabBarController:didEndCustomizingViewControllers:changed:)]) [self.delegate tabBarController:self didEndCustomizingViewControllers:order changed:changed];
}
// How many places the bar has. The last one opens the list if there are more pages.
- (NSUInteger)simRoom { return self.traitCollection.horizontalSizeClass == UIUserInterfaceSizeClassRegular ? NSUIntegerMax : 5; }
- (BOOL)simOverflows:(NSUInteger)i { return i != NSNotFound && _viewControllers.count > self.simRoom && i >= self.simRoom - 1; }
- (UINavigationController *)moreNavigationController {
  if (_more) return _more;
  _moreItem = [[UITabBarItem alloc] initWithTitle:@"More" image:[UIImage systemImageNamed:@"ellipsis"] tag:0];
  _moreList = [_UIMoreListController new];
  _moreList.title = @"More";
  __weak UITabBarController *me = self;
  _moreList.chosen = ^(UIViewController *c) { [me simPushMore:c animated:YES]; };
  _more = [[UINavigationController alloc] initWithRootViewController:_moreList];
  _more.tabBarItem = _moreItem;
  _more.delegate = self;
  [self addChildViewController:_more];
  [_more didMoveToParentViewController:self];
  return _more;
}
// A navigation controller lends its pages, so that there is only one bar with one way back.
- (void)simPushMore:(UIViewController *)c animated:(BOOL)a {
  [self simReturn];
  _index = [_viewControllers indexOfObjectIdenticalTo:c];
  _lent = _lastOfMore = c;
  if ([c isKindOfClass:[UINavigationController class]]) {
    _lentStack = ((UINavigationController *)c).viewControllers;
    [(UINavigationController *)c setViewControllers:@[] animated:NO];
    [_more setViewControllers:[@[ _moreList ] arrayByAddingObjectsFromArray:_lentStack] animated:a];
  } else {
    [c willMoveToParentViewController:nil];
    [c removeFromParentViewController];
    [_more pushViewController:c animated:a];
  }
}
- (void)simReturn {
  UIViewController *c = _lent;
  if (!c) return;
  _lent = nil;
  NSArray *stack = [_more.viewControllers subarrayWithRange:NSMakeRange(1, _more.viewControllers.count - 1)];
  if (stack.count) [_more setViewControllers:@[ _moreList ] animated:NO];
  if ([c isKindOfClass:[UINavigationController class]]) [(UINavigationController *)c setViewControllers:stack.count ? stack : @[ _lentStack[0] ] animated:NO];
  else { [self addChildViewController:c]; [c didMoveToParentViewController:self]; }
  _lentStack = nil;
}
- (void)simLeaveMore { [self simReturn]; _inMore = NO; }
- (void)navigationController:(UINavigationController *)n didShowViewController:(UIViewController *)c animated:(BOOL)a { if (c == _moreList && _lent) { [self simReturn]; _index = NSNotFound; _lastOfMore = nil; } }
- (void)setSelectedIndex:(NSUInteger)i { [self simSelectIndex:i]; }
- (void)simSelectIndex:(NSUInteger)i {
  if (i >= _viewControllers.count || i == _index) return;
  if ([self simOverflows:i]) { _inMore = YES; [self simPushMore:_viewControllers[i] animated:NO]; }
  else { [self simLeaveMore]; _index = i; }
  [self simShow];
}
// What the container holds.
- (UIViewController *)simFront { return _inMore ? _more : self.selectedViewController; }
- (UIViewController *)selectedViewController { return _index < _viewControllers.count ? _viewControllers[_index] : _inMore ? _more : nil; }
- (void)setSelectedViewController:(UIViewController *)c {
  if (c && c == _more && _viewControllers.count > self.simRoom) { [self simShowMore]; return; }
  NSUInteger i = [_viewControllers indexOfObjectIdenticalTo:c];
  if (i == NSNotFound) [NSException raise:NSInvalidArgumentException format:@"-[UITabBarController setSelectedViewController:] only a view controller in the tab bar controller's list of view controllers can be selected."];
  [self simSelectIndex:i];
}
- (void)simShowMore { [self simReturn]; _inMore = YES; _index = NSNotFound; [self simShow]; }
- (void)simRemakeSidebar { [_side simForget]; [self simShowTop]; }
- (void)simShowTop {
  if (_top) {
    NSMutableArray<UITabBarItem *> *first = [NSMutableArray new], *middle = [NSMutableArray new], *last = [NSMutableArray new], *icons = [NSMutableArray new];
    UITabBarItem *search = _tabBar.simSearchItem, *shown = self.simFront.tabBarItem;
    // Once chosen, iOS 27.2 keeps a tab of the sidebar in the bar.
    if (!_visited) _visited = [NSHashTable weakObjectsHashTable];
    if (Glass() && shown) [_visited addObject:shown];
    NSArray<UITab *> *tabs = _tabs.count ? self.simBarTabs : nil;
    for (UITabBarItem *i in _tabBar.items) {
      if (i == search) continue;
      UITabPlacement p = UITabPlacementAutomatic;
      for (UITab *t in tabs) if (t.viewController.tabBarItem == i) p = t.preferredPlacement;
      // The bar always has the page that is shown.
      if ((p == UITabPlacementOptional || p == UITabPlacementSidebarOnly) && i != shown && ![_visited containsObject:i]) continue;
      [p == UITabPlacementFixed ? first : p == UITabPlacementPinned ? last : middle addObject:i];
      if (p == UITabPlacementPinned && i.image) [icons addObject:i];
    }
    if (search && [_tabBar.items containsObject:search]) { [last addObject:search]; [icons addObject:search]; }
    [_top showItems:[[first arrayByAddingObjectsFromArray:middle] arrayByAddingObjectsFromArray:last] icons:icons];
  }
  if (_side) [_side showTabs:_tabs selected:self.selectedTab];
}
- (void)simShow {
  if (!_inMore && [self simOverflows:_index]) { _inMore = YES; [self simPushMore:_viewControllers[_index] animated:NO]; }
  UIViewController *c = self.simFront;
  if (_more && c != _more) [_more.viewIfLoaded removeFromSuperview];
  _tabBar.selectedItem = _top.selectedItem = c.tabBarItem;
  [self simShowTop];
  if (c.tabBarItem != _tabBar.simSearchItem) _last = c.tabBarItem;
  if (!self.viewIfLoaded) return;
  dispatch_block_t end = _endSwitch;
  if (end) end();
  UIViewController *from = _inFront;
  _inFront = c;
  if (from != c && [self simSwitchFrom:from to:c]) return;
  for (UIViewController *o in _viewControllers) if (o != c && o != _lent) { [o.viewIfLoaded removeFromSuperview]; SIMScrollOf(o).simBarOwner = SIMScrollOf(o).simBarOwner == self ? nil : SIMScrollOf(o).simBarOwner; }
  if (c && c.view.superview != _container) {
    [self simInset:c];
    c.view.frame = [self simFrameFor:c];
    c.view.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [_container addSubview:c.view];
  }
  [self simSettleBar];
  [self simUpdateField:_starts];
  [self.view setNeedsLayout];
}
// The app's own animation between two tabs. The delegate is asked for taps and for changes in code alike.
- (BOOL)simSwitchFrom:(UIViewController *)from to:(UIViewController *)to {
  id<UITabBarControllerDelegate> d = _delegate;
  if (!from || !to || from.viewIfLoaded.superview != _container || !self.view.window || !UIView.areAnimationsEnabled) return NO;
  if (![d respondsToSelector:@selector(tabBarController:animationControllerForTransitionFromViewController:toViewController:)]) return NO;
  id<UIViewControllerAnimatedTransitioning> own = [d tabBarController:self animationControllerForTransitionFromViewController:from toViewController:to];
  if (!own) return NO;
  SIMPageTransition *x = [SIMPageTransition new];
  x.container = _container; x.from = from; x.to = to; x.simAnimator = own;
  if ([d respondsToSelector:@selector(tabBarController:interactionControllerForAnimationController:)]) x.simInteractor = [d tabBarController:self interactionControllerForAnimationController:own];
  NSTimeInterval time = [own transitionDuration:x];
  from.simInTransition = to.simInTransition = YES;
  [from simBeginDisappear:YES];
  [self simInset:to];
  to.view.frame = [self simFrameFor:to];
  to.view.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
  [to simBeginAppear:YES];
  SIMTransitionCoordinator *k = [SIMTransitionCoordinator beginIn:_container from:from to:to animated:YES duration:time];
  x.simCoordinator = k;
  UIScrollView *s = SIMScrollOf(from);
  if (s.simBarOwner == self) s.simBarOwner = nil;
  _container.userInteractionEnabled = NO;
  __weak UITabBarController *me = self;
  __block BOOL ended = NO;
  _endSwitch = ^{
    UITabBarController *t = me;
    if (!t || ended) return;
    ended = YES;
    t->_endSwitch = nil;
    BOOL undo = x.transitionWasCancelled;
    UIViewController *stay = undo ? from : to, *go = undo ? to : from;
    if (undo) { [to simBeginDisappear:YES]; [from simBeginAppear:YES]; }
    [go.viewIfLoaded removeFromSuperview];
    if (stay.view.superview != t->_container) [t->_container addSubview:stay.view];
    stay.view.frame = [t simFrameFor:stay];
    t->_container.userInteractionEnabled = YES;
    if ([own respondsToSelector:@selector(animationEnded:)]) [own animationEnded:!undo];
    from.simInTransition = to.simInTransition = NO;
    [go simEndDisappear]; [stay simEndAppear];
    NSUInteger back = [t->_viewControllers indexOfObjectIdenticalTo:from];
    if (undo && back != NSNotFound) {
      t->_index = back; t->_inFront = from;
      t->_tabBar.selectedItem = t->_last = from.tabBarItem;
      [t simUpdateField:NO];
    }
    [t simSettleBar];
    [t.view setNeedsLayout];
    [k end];
  };
  x.complete = ^(BOOL f) { UITabBarController *t = me; dispatch_block_t end = t && !ended ? t->_endSwitch : nil; if (end) end(); };
  [self simUpdateField:_starts];
  [self.view setNeedsLayout];
  [x simStart:time alongside:^{ [k run]; }];
  return YES;
}
// The height that a page leaves to the bar and the safe area under it: if the bar isn't translucent, or the page says so.
- (CGFloat)simKeptFrom:(UIViewController *)c {
  if ([c isKindOfClass:[UINavigationController class]] || !self.simBarHeight) return 0;
  if ((c.edgesForExtendedLayout & UIRectEdgeBottom) && (_tabBar.translucent || c.extendedLayoutIncludesOpaqueBars)) return 0;
  return self.simBarHeight + (self.view.window ? self.view.safeAreaInsets.bottom : SIMScreenSafeArea().bottom);
}
- (CGRect)simFrameFor:(UIViewController *)c { return UIEdgeInsetsInsetRect(_container.bounds, UIEdgeInsetsMake(0, 0, [self simKeptFrom:c], 0)); }
// A navigation controller gives each of its pages the bar's space by itself.
- (void)simInset:(UIViewController *)c {
  // The bars of a split view are a little closer to the tabs on iOS 18.
  CGFloat row = SIMTopTabsRow - (SIMSystemVersion() < 26 && self.simTopShows && [c isKindOfClass:[UISplitViewController class]] ? 25 / 6.0 : 0);
  if (![c isKindOfClass:[UINavigationController class]]) c.view.simBarInsets = UIEdgeInsetsMake(self.simTopShows || self.simSideShows ? row : 0, 0, [self simKeptFrom:c] > 0 || (!_tabBar.translucent && c.extendedLayoutIncludesOpaqueBars) ? 0 : self.simBarHeight, 0);
  else { ((UINavigationController *)c).navigationBar.simUnderTabs = self.simTopShows || (SIMSystemVersion() >= 26 && self.simSideShows && self.simCovers); ((UINavigationController *)c).navigationBar.simTallRow = _top && !_tabBarHidden; [c.viewIfLoaded setNeedsLayout]; }
}
- (void)simTap:(UITabBarItem *)i {
  UITab *was = self.selectedTab;
  if (i == _moreItem) {
    if ([_delegate respondsToSelector:@selector(tabBarController:shouldSelectViewController:)] && ![_delegate tabBarController:self shouldSelectViewController:_more]) return;
    NSUInteger last = _lastOfMore ? [_viewControllers indexOfObjectIdenticalTo:_lastOfMore] : NSNotFound;
    // The tab returns to the page that was open, and a second tap leads to the list.
    if (_inMore) [self simAgain:_more]; else if ([self simOverflows:last]) self.selectedIndex = last; else [self simShowMore];
    if ([_delegate respondsToSelector:@selector(tabBarController:didSelectViewController:)]) [_delegate tabBarController:self didSelectViewController:_more];
    return;
  }
  NSUInteger n = [_tabBar.items indexOfObjectIdenticalTo:i];
  if (n >= _viewControllers.count) return;
  UIViewController *c = _viewControllers[n];
  if ([_delegate respondsToSelector:@selector(tabBarController:shouldSelectViewController:)] && ![_delegate tabBarController:self shouldSelectViewController:c]) return;
  UITab *tab = [self simTabOf:c];
  if (tab && [_delegate respondsToSelector:@selector(tabBarController:shouldSelectTab:)] && ![_delegate tabBarController:self shouldSelectTab:tab]) return;
  if (n != _index) {
    UIViewController *top = [c isKindOfClass:[UINavigationController class]] ? ((UINavigationController *)c).topViewController : c;
    // Leaving for another tab ends the search, so that no keyboard stays behind.
    if (_field) self.simNav.topViewController.navigationItem.searchController.active = NO;
    _starts = [tab isKindOfClass:[UISearchTab class]] && ((UISearchTab *)tab).automaticallyActivatesSearch;
    self.selectedViewController = c;  // not the index: apps that override the two count on that
    _starts = NO;
    if ([tab isKindOfClass:[UISearchTab class]] && ((UISearchTab *)tab).automaticallyActivatesSearch) top.navigationItem.searchController.active = YES;
  }
  else if ([c isKindOfClass:[UINavigationController class]]) [self simAgain:(UINavigationController *)c];
  if ([_delegate respondsToSelector:@selector(tabBarController:didSelectViewController:)]) [_delegate tabBarController:self didSelectViewController:c];
  if (tab && [_delegate respondsToSelector:@selector(tabBarController:didSelectTab:previousTab:)]) [_delegate tabBarController:self didSelectTab:tab previousTab:was];
}
// A second tap goes back to the first page, and there to its top.
- (void)simAgain:(UINavigationController *)n {
  if (n.viewControllers.count > 1) { [n popToRootViewControllerAnimated:YES]; return; }
  UIScrollView *s = SIMScrollOf(n.topViewController);
  if (s) [s setContentOffset:CGPointMake(s.contentOffset.x, -s.adjustedContentInset.top - s.simTopSlack) animated:YES];
}

#pragma mark Bar
/// A card in the middle of an iPad has no safe area below, so the bar stays as far from its edge as from its sides.
- (CGFloat)simTabRoom { return Glass() && SIMIsPad() && self.view.window && self.view.safeAreaInsets.bottom < 1 ? 62 + 21 : TabHeight(); }
- (void)simPlaceBar {
  UIView *in = _tabBar.superview;
  CGFloat h = self.simTabRoom + (self.view.window ? self.view.safeAreaInsets.bottom : SIMScreenSafeArea().bottom);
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
- (void)simEndCarrying { if (_carrier) [self.simNav simFinishNow]; }
- (void)simSettleBar {
  if (!self.viewIfLoaded) return;
  _carrier = nil;
  if (_tabBar.superview != self.view) [self.view addSubview:_tabBar];
  UINavigationController *n = self.simNav;
  _tabBar.hidden = _tabBarHidden || _top || (n && [n simHidesTabs:n.simShown ?: n.topViewController]);
  [self simPlaceBar];
  [self simUpdateBackground];
}
- (void)simUpdateBackground {
  if (_tabBar.hidden) return;
  UINavigationController *n = self.simNav;
  UIScrollView *s = SIMScrollOf(n ? n.simShown : self.simFront);
  // Clear as long as nothing lies under the bar.
  if (_carrier) return;
  _tabBar.simShowsBackground = s && s.contentSize.height - s.contentOffset.y > s.bounds.size.height - s.adjustedContentInset.bottom + 0.5;
}
- (void)simContentScrolled:(UIScrollView *)s { [self simUpdateBackground]; }
- (void)viewDidLayoutSubviews {
  [super viewDidLayoutSubviews];
  UIViewController *c = self.simFront;
  if (!self.simNav) { UIScrollView *s = SIMScrollOf(c); if (s && !s.simBarOwner) s.simBarOwner = self; }
  CGFloat kept = [self simKeptFrom:c];
  if ((kept != _kept || c != _keptBy) && !c.simInTransition) {
    BOOL was = c == _keptBy && _kept > 0;
    _kept = kept; _keptBy = c;
    if ((was || kept > 0) && c.viewIfLoaded.superview == _container) { [self simInset:c]; c.view.frame = [self simFrameFor:c]; }
  }
  // The room depends on the safe area, which comes with the window.
  CGFloat room = self.simBarHeight;
  if (room != _insetFor && SIMIsPad()) { _insetFor = room; [self simInsetAll]; }
  [self simPlaceBar];
  [self simPlaceWide];
  [self simUpdateBackground];
}
- (void)setTabBarHidden:(BOOL)h { [self setTabBarHidden:h animated:NO]; }
- (void)setTabBarHidden:(BOOL)h animated:(BOOL)a {
  if (h == _tabBarHidden) return;
  _tabBarHidden = h;
  [self simInsetAll];
  [self simSettleBar];
}
@end

@implementation UIViewController (UITabBarControllerItem)
static char kItem;
- (UITab *)tab {
  UITabBarController *t = self.tabBarController;
  for (UIViewController *c = self; c && t; c = c.parentViewController) { UITab *found = [t simTabOf:c]; if (found) return found; }
  return nil;
}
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
  // A page behind the More tab has no item in the bar.
  if ([t simOverflows:n]) { t.viewControllers = t.viewControllers; return; }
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
CGFloat SIMSideTabsHeight(UIView *v) {
  UIResponder *r = v;
  while (r && ![r isKindOfClass:[UITabBarController class]]) r = r.nextResponder;
  UITabBarController *tabs = (UITabBarController *)r;
  const CGFloat tall = tabs.tabBarHidden ? 0 : tabs.tabBar.simSideHeight;
  return tall > 0 ? tall + kSideGap : 0;
}
