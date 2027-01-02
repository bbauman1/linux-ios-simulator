// The tabs of a wide window, as on an iPad: names in a capsule at the top, or a list in a sidebar.
#import "UIKitPrivate.h"
#import "UICollectionViewPrivate.h"

static BOOL Glass(void) { return SIMSystemVersion() >= 26; }
static const CGFloat kInset = 4, kToggle = 56;
static const CGFloat kBeside = 146;  // at both sides. On an 11-inch iPad held upright, 513 points still fit and 565 don't.
static const CGFloat kArrow = 26.5;
#define kHeight (Glass() ? 44.0 : 40.5)
#define kSidebar (Glass() ? 280.0 : 320.0)
#define kBar (Glass() ? 54.0 : 50.0)  // of a navigation bar, which has its buttons beside the tabs
CGFloat SIMTopRow(void) { return Glass() ? 54 : 64; }  // under the status bar; the buttons of a navigation bar share it

static UIColor *Pair(UIColor *light, UIColor *dark) { return [UIColor colorWithDynamicProvider:^(UITraitCollection *t) { return t.userInterfaceStyle == UIUserInterfaceStyleDark ? dark : light; }]; }
// The symbol beside the names is smaller than in other bars.
static UIImage *Medium(NSString *n, UIImageSymbolWeight w) {
  UIImage *i = [UIImage systemImageNamed:n];
  return [i imageByApplyingSymbolConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:17 weight:w scale:UIImageSymbolScaleMedium]];
}
static UIButton *SidebarButton(dispatch_block_t tapped) {
  UIButton *b = [UIButton buttonWithType:UIButtonTypeSystem];
  [b setImage:Medium(@"sidebar.leading", UIImageSymbolWeightRegular) forState:UIControlStateNormal];
  b.accessibilityLabel = @"Toggle sidebar"; b.accessibilityIdentifier = @"ToggleSidebar";
  [b addAction:[UIAction actionWithHandler:^(UIAction *a) { tapped(); }] forControlEvents:UIControlEventTouchUpInside];
  return b;
}

@interface _UITopTab : UIControl
@property(nonatomic) UITabBarItem *item;
@property(nonatomic) BOOL icon;
@end
@implementation _UITopTab { UIView *_pill; UILabel *_label, *_badge; UIImageView *_image; }
- (instancetype)initWithItem:(UITabBarItem *)i icon:(BOOL)icon {
  if ((self = [super initWithFrame:CGRectZero])) {
    _item = i; _icon = icon;
    self.enabled = i.enabled;
    self.layer.cornerRadius = kHeight / 2 - kInset;
    self.accessibilityLabel = i.title;
    // A view of its own, because it blends with the glass behind it and its label does so in another way.
    if (Glass()) { [self addSubview:_pill = [UIView new]]; _pill.userInteractionEnabled = NO; _pill.backgroundColor = UIColor.blackColor; _pill.layer.cornerRadius = kHeight / 2 - kInset; }
    if (icon) { [self addSubview:_image = [[UIImageView alloc] initWithImage:i.image]]; if (Glass()) _image.preferredSymbolConfiguration = [UIImageSymbolConfiguration configurationWithPointSize:17 weight:UIImageSymbolWeightSemibold scale:UIImageSymbolScaleMedium]; _image.contentMode = UIViewContentModeCenter; }
    else { [self addSubview:_label = [UILabel new]]; _label.text = i.title; }
    if (i.badgeValue) {
      [self addSubview:_badge = [UILabel new]];
      _badge.text = i.badgeValue; _badge.font = [UIFont systemFontOfSize:13]; _badge.textColor = UIColor.whiteColor; _badge.textAlignment = NSTextAlignmentCenter;
      _badge.backgroundColor = i.badgeColor ?: UIColor.systemRedColor; _badge.clipsToBounds = YES; _badge.layer.cornerRadius = 9;
      self.accessibilityValue = i.badgeValue;
    }
    [self simLook];
  }
  return self;
}
- (BOOL)isAccessibilityElement { return SIMSpeaks(self, YES); }
- (NSString *)simAccessibilityRole { return @"button"; }
- (void)setSelected:(BOOL)s { [super setSelected:s]; [self simLook]; }
- (void)tintColorDidChange { [super tintColorDidChange]; [self simLook]; }
- (void)traitCollectionDidChange:(UITraitCollection *)o { [super traitCollectionDidChange:o]; if (Glass()) [self simLook]; }
- (void)simLook {
  BOOL s = self.selected;
  _label.font = [UIFont systemFontOfSize:17 weight:s ? UIFontWeightSemibold : UIFontWeightMedium];
  _label.textColor = _image.tintColor = !self.enabled ? UIColor.tertiaryLabelColor : s ? self.tintColor : UIColor.labelColor;
  if (Glass()) { _pill.hidden = !s; SIMBlendOnGlass(_pill, YES, YES); if (_label) SIMBlendOnGlass(_label, s && self.enabled, NO); if (_image) SIMBlendOnGlass(_image, s && self.enabled, NO); }
  else {
    self.backgroundColor = s ? Pair(UIColor.whiteColor, UIColor.systemGray2Color) : nil;
    self.layer.shadowOpacity = s ? 0.08 : 0; self.layer.shadowRadius = 4; self.layer.shadowOffset = CGSizeMake(0, 2);
  }
  [self setNeedsLayout];
}
// As wide as its name before it is chosen, so that choosing it moves nothing.
- (CGFloat)simWidth { return _icon ? (Glass() ? 48.5 : 48) : MAX(48, SIMCeilToPixel([_item.title sizeWithAttributes:@{ NSFontAttributeName : [UIFont systemFontOfSize:17 weight:UIFontWeightMedium] }].width) + 32); }
- (void)layoutSubviews {
  [super layoutSubviews];
  _pill.frame = self.bounds;
  _label.textAlignment = NSTextAlignmentCenter;
  _label.frame = _image.frame = self.bounds;
  CGFloat w = MAX(18, ceil([_badge sizeThatFits:CGSizeMake(100, 18)].width) + 8);
  _badge.frame = CGRectMake(self.bounds.size.width - w + 2, Glass() ? -2 : -6, w, 18);
}
@end

// Names that don't fit are on pages, with an arrow at each end that has more. The button and the icons are always there.
@implementation SIMTopTabs { UIButton *_back, *_next; NSUInteger _anchor; BOOL _fromEnd; NSRange _shown; NSArray *_showing; UIView *_plate; SIMGlassView *_glass; BOOL _look; NSArray<_UITopTab *> *_tabs; UIButton *_button; }
- (instancetype)initWithFrame:(CGRect)f {
  if ((self = [super initWithFrame:f])) {
    [self addSubview:_plate = [UIView new]];
    _plate.layer.cornerRadius = kHeight / 2;
    if (Glass()) { _glass = [[SIMGlassView alloc] initWithKind:SR_GLASS_REGULAR]; _glass.radius = kHeight / 2; [_plate addSubview:_glass]; }
    __weak SIMTopTabs *me = self;
    UIButton *(^arrow)(NSString *, NSString *, dispatch_block_t) = ^(NSString *n, NSString *label, dispatch_block_t turn) {
      UIButton *b = [UIButton buttonWithType:UIButtonTypeSystem];
      [b setImage:[[UIImage systemImageNamed:n] imageByApplyingSymbolConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:17 weight:UIImageSymbolWeightSemibold]] forState:UIControlStateNormal];
      b.accessibilityLabel = label; b.tintColor = UIColor.labelColor; b.hidden = YES;
      [b addAction:[UIAction actionWithHandler:^(UIAction *a) { turn(); }] forControlEvents:UIControlEventTouchUpInside];
      [self addSubview:b];
      return b;
    };
    _back = arrow(@"chevron.backward", @"Previous Page", ^{ [me simTurn:NO]; });
    _next = arrow(@"chevron.forward", @"Next Page", ^{ [me simTurn:YES]; });
    for (NSNumber *d in @[ @(UISwipeGestureRecognizerDirectionLeft), @(UISwipeGestureRecognizerDirectionRight) ]) {
      UISwipeGestureRecognizer *s = [[UISwipeGestureRecognizer alloc] initWithTarget:self action:@selector(simSwiped:)];
      s.direction = d.unsignedIntegerValue;
      [self addGestureRecognizer:s];
    }
  }
  return self;
}
- (void)simSwiped:(UISwipeGestureRecognizer *)s { [self simTurn:(s.direction == UISwipeGestureRecognizerDirectionLeft) != self.simRTL]; }
- (void)simTurn:(BOOL)forwards {
  if ((forwards ? _next : _back).hidden) return;
  _anchor = forwards ? NSMaxRange(_shown) : _shown.location - 1;
  _fromEnd = !forwards;
  [self setNeedsLayout];
}
// The names on the page that begins or ends with the anchor. A page with room left takes more from the other side.
- (NSRange)simPage:(NSArray<_UITopTab *> *)names room:(CGFloat)room {
  NSUInteger n = names.count;
  BOOL (^fits)(NSUInteger, NSUInteger) = ^BOOL(NSUInteger from, NSUInteger to) {
    CGFloat w = (from > 0 ? kArrow : 0) + (to < n ? kArrow : 0);
    for (NSUInteger i = from; i < to; i++) w += names[i].simWidth;
    return w <= room;
  };
  if (!n || fits(0, n)) return NSMakeRange(0, n);
  NSUInteger from = MIN(_anchor, n - 1), to = from + 1;
  for (int side = 0; side < 2; side++) {
    if ((side == 0) == _fromEnd) while (from > 0 && fits(from - 1, to)) from--;
    else while (to < n && fits(from, to + 1)) to++;
  }
  return NSMakeRange(from, to - from);
}
// Asked for by bars that are being laid out, so this places only the tabs, not the views around them.
- (CGFloat)simStart { if (self.layer.needsLayout) [self layoutSubviews]; return _plate.frame.origin.x; }
- (NSString *)accessibilityLabel { return @"Tab Bar"; }
- (NSString *)simAccessibilityRole { return @"group"; }
- (void)simMaterial { if (!_glass) _plate.backgroundColor = UIColor.tertiarySystemFillColor; }
- (void)didMoveToWindow { [super didMoveToWindow]; [self simMaterial]; }
- (void)traitCollectionDidChange:(UITraitCollection *)o { [super traitCollectionDidChange:o]; [self simMaterial]; }
- (void)showItems:(NSArray<UITabBarItem *> *)items icons:(NSArray<UITabBarItem *> *)icons {
  // Every layout of the page comes here. New tabs each time would ask for the next layout, without end.
  NSMutableArray *now = [NSMutableArray new];
  for (UITabBarItem *i in items) [now addObject:@[ i, @([icons containsObject:i]), @(i.enabled), i.title ?: @"", i.image ?: NSNull.null, i.badgeValue ?: NSNull.null, i.badgeColor ?: NSNull.null ]];
  if ([now isEqual:_showing]) return;
  _showing = now;
  for (UIView *v in _tabs) [v removeFromSuperview];
  NSMutableArray *a = [NSMutableArray new];
  for (UITabBarItem *i in items) {
    _UITopTab *t = [[_UITopTab alloc] initWithItem:i icon:[icons containsObject:i]];
    t.selected = i == _selectedItem;
    [t addTarget:self action:@selector(simTap:) forControlEvents:UIControlEventTouchUpInside];
    [self addSubview:t];
    [a addObject:t];
  }
  _tabs = a;
  _look = YES;
  [self setNeedsLayout];
}
- (void)setSelectedItem:(UITabBarItem *)i { if (i != _selectedItem) { _look = YES; [self setNeedsLayout]; } _selectedItem = i; for (_UITopTab *t in _tabs) t.selected = t.item == i; }
- (void)setToggle:(dispatch_block_t)t {
  _toggle = [t copy];
  [_button removeFromSuperview];
  _button = nil;
  if (t) { [self addSubview:_button = SidebarButton(t)]; _button.tintColor = UIColor.labelColor; }
  [self setNeedsLayout];
}
- (void)simTap:(_UITopTab *)t { if (_tapped) _tapped(t.item); }
- (void)layoutSubviews {
  [super layoutSubviews];
  CGFloat w = 2 * kInset + (_button ? kToggle : 0), W = self.bounds.size.width, y = Glass() ? 0 : 5;
  NSMutableArray<_UITopTab *> *names = [NSMutableArray new];
  for (_UITopTab *t in _tabs) { if (t.icon) w += t.simWidth; else [names addObject:t]; }
  CGFloat room = MAX(200, W - 2 * kBeside) - w;
  _shown = [self simPage:names room:room];
  NSUInteger chosen = [names indexOfObjectPassingTest:^BOOL(_UITopTab *t, NSUInteger i, BOOL *stop) { return t.selected; }];
  if (_look && chosen != NSNotFound && !NSLocationInRange(chosen, _shown)) { _anchor = chosen; _fromEnd = NO; _shown = [self simPage:names room:room]; }
  _look = NO;
  _back.hidden = _shown.location == 0;
  _next.hidden = NSMaxRange(_shown) == names.count;
  [names enumerateObjectsUsingBlock:^(_UITopTab *t, NSUInteger i, BOOL *stop) { t.hidden = !NSLocationInRange(i, self->_shown); }];
  for (_UITopTab *t in names) if (!t.hidden) w += t.simWidth;
  w += (_back.hidden ? 0 : kArrow) + (_next.hidden ? 0 : kArrow);
  CGFloat k = Glass() ? UIScreen.mainScreen.scale : 1, x = round((W - w) / 2 * k) / k;
  const BOOL moved = _plate.frame.origin.x != x;
  _plate.frame = CGRectMake(x, y, w, kHeight);
  if (moved && _moved) _moved();
  _glass.frame = _plate.bounds;
  [self simMirrored:^{
    __block CGFloat at = x + kInset;
    void (^put)(UIView *, CGFloat) = ^(UIView *v, CGFloat width) { if (v && !v.hidden) { v.frame = CGRectMake(at, y + kInset, width, kHeight - 2 * kInset); at += width; } };
    put(self->_back, kArrow);
    put(self->_button, kToggle);
    for (_UITopTab *t in self->_tabs) put(t, t.simWidth);
    put(self->_next, kArrow);
  }];
}
// The bar of the page below gets the touches beside the tabs.
- (BOOL)pointInside:(CGPoint)p withEvent:(UIEvent *)e { return CGRectContainsPoint(_plate.frame, p); }
@end

// Shown beside a sidebar's bar button: a window with its tabs at the top.
static UIImage *TabsImage(void) {
  UIGraphicsImageRenderer *r = [[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(25, 19.5)];
  return [[r imageWithActions:^(UIGraphicsImageRendererContext *c) {
    UIBezierPath *p = [UIBezierPath bezierPathWithRoundedRect:CGRectMake(0.75, 0.75, 23.5, 18) cornerRadius:2.5];
    [p moveToPoint:CGPointMake(7.75, 3.75)]; [p addLineToPoint:CGPointMake(17.25, 3.75)];
    p.lineWidth = 1.5; p.lineCapStyle = kCGLineCapRound;
    [UIColor.blackColor setStroke];
    [p stroke];
  }] imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
}
static const CGFloat kRow = 44, kSide = 16;
@interface _UITabSidebarRow : UIControl
@property(nonatomic, strong) UITab *tab;
@end
@implementation _UITabSidebarRow { UIView *_box; UIImageView *_icon; UILabel *_label, *_badge; }
- (instancetype)initWithTab:(UITab *)t {
  if ((self = [super initWithFrame:CGRectZero])) {
    _tab = t;
    [self addSubview:_box = [UIView new]];
    _box.layer.cornerRadius = 10; _box.userInteractionEnabled = NO;
    _box.backgroundColor = Pair(UIColor.whiteColor, [UIColor colorWithWhite:1 alpha:0.1]);
    if (Glass()) { _box.layer.cornerRadius = kRow / 2; _box.backgroundColor = self.tintColor; } else _box.layer.shadowOpacity = 0.1;
    _box.layer.shadowRadius = 12; _box.layer.shadowOffset = CGSizeMake(0, 3);
    [self addSubview:_icon = [[UIImageView alloc] initWithImage:t.image]];
    _icon.preferredSymbolConfiguration = [UIImageSymbolConfiguration configurationWithPointSize:17 weight:UIImageSymbolWeightRegular scale:UIImageSymbolScaleLarge];
    _icon.contentMode = UIViewContentModeCenter;
    [self addSubview:_label = [UILabel new]];
    _label.text = t.title; _label.font = [UIFont systemFontOfSize:17];
    [self addSubview:_badge = [UILabel new]];
    _badge.text = t.badgeValue; _badge.font = _label.font; _badge.textColor = UIColor.secondaryLabelColor;
    self.accessibilityLabel = t.badgeValue.length ? [NSString stringWithFormat:@"%@, %@", t.title, t.badgeValue] : t.title;
    self.accessibilityIdentifier = t.identifier;
    self.selected = NO;
  }
  return self;
}
- (BOOL)isAccessibilityElement { return SIMSpeaks(self, YES); }
- (NSString *)simAccessibilityRole { return @"button"; }
- (void)setSelected:(BOOL)s { [super setSelected:s]; _box.hidden = !s; _label.textColor = !s ? UIColor.labelColor : Glass() ? UIColor.whiteColor : self.tintColor;
  if (Glass()) { _label.font = [UIFont systemFontOfSize:17 weight:s ? UIFontWeightMedium : UIFontWeightRegular]; _box.backgroundColor = self.tintColor; _icon.tintColor = s ? UIColor.whiteColor : nil; _badge.textColor = s ? UIColor.whiteColor : SIMSidebarHeaderColor(); }
}
- (void)tintColorDidChange { [super tintColorDidChange]; self.selected = self.selected; }
- (void)layoutSubviews {
  [super layoutSubviews];
  CGSize z = self.bounds.size, n = _badge.intrinsicContentSize, l = _label.intrinsicContentSize;
  _box.frame = self.bounds;
  _box.layer.shadowPath = [UIBezierPath bezierPathWithRoundedRect:self.bounds cornerRadius:10].CGPath;
  CGFloat in = Glass() ? 8 : 0;  // everything is that much further in
  _icon.frame = CGRectMake(in, 0, 44, z.height);
  _badge.frame = CGRectMake(z.width - 8 - in - n.width, 12, n.width, n.height);
  _label.frame = CGRectMake(46 + in, 12, MAX(0, MIN(l.width, _badge.frame.origin.x - 54 - in)), l.height);
  if (self.simRTL) [self simMirrorParts:@[ _icon, _label, _badge ]];
}
@end
@interface UITabSidebarItemRequest ()
@property(nullable, nonatomic) UITab *tab;
@property(nullable, nonatomic) UIAction *action;
@end
@implementation UITabSidebarItemRequest
@end
@interface UITabSidebarItem ()
@property(nullable, nonatomic) UITab *tab;
@property(nullable, nonatomic) UIAction *action;
@property(nonatomic) UICellConfigurationState *configurationState;
@end
@implementation UITabSidebarItem
+ (instancetype)itemFromRequest:(UITabSidebarItemRequest *)r { UITabSidebarItem *i = [self new]; i.tab = r.tab; i.action = r.action; return i; }
- (instancetype)init { if ((self = [super init])) { _accessories = @[]; _configurationState = [[UICellConfigurationState alloc] initWithTraitCollection:UITraitCollection.currentTraitCollection]; } return self; }
- (id)copyWithZone:(NSZone *)z {
  UITabSidebarItem *i = [[self class] new];
  i.tab = _tab; i.action = _action; i.contentConfiguration = _contentConfiguration; i.backgroundConfiguration = _backgroundConfiguration; i.accessories = _accessories; i.configurationState = _configurationState;
  return i;
}
- (UIListContentConfiguration *)defaultContentConfiguration {
  UIListContentConfiguration *c = [UIListContentConfiguration sidebarCellConfiguration];
  c.text = _tab ? _tab.title : _action.title; c.image = _tab ? _tab.image : _action.image;
  if (_tab.subtitle.length) c.secondaryText = _tab.subtitle;
  return c;
}
- (UIBackgroundConfiguration *)defaultBackgroundConfiguration { return [UIBackgroundConfiguration listSidebarCellConfiguration]; }
@end
// A row that the app gave a look of its own. A cell draws it.
@interface _UITabSidebarOwnRow : UIControl
@property(nonatomic, strong) UITabSidebarItem *item;
@end
@implementation _UITabSidebarOwnRow { @package UICollectionViewListCell *_cell; }
- (instancetype)initWithItem:(UITabSidebarItem *)i selected:(BOOL)s {
  if ((self = [super initWithFrame:CGRectZero])) {
    _item = i;
    [self addSubview:_cell = [[UICollectionViewListCell alloc] initWithFrame:CGRectMake(0, 0, kSidebar - 2 * kSide, kRow)]];
    _cell.contentConfiguration = i.contentConfiguration ?: i.defaultContentConfiguration;
    _cell.backgroundConfiguration = i.backgroundConfiguration ?: i.defaultBackgroundConfiguration;
    _cell.accessories = i.accessories;
    SIMListRow r = {0};
    r.on = YES; r.look = UICollectionLayoutListAppearanceSidebar;
    _cell.simRow = r;
    _cell.selected = s;
    self.selected = s;
    self.accessibilityLabel = i.tab ? i.tab.title : i.action.title;
    self.accessibilityIdentifier = i.tab.identifier;
  }
  return self;
}
- (BOOL)isAccessibilityElement { return YES; }
- (NSString *)simAccessibilityRole { return @"button"; }
- (CGFloat)simHeightFor:(CGFloat)w {
  UICollectionViewLayoutAttributes *a = [UICollectionViewLayoutAttributes layoutAttributesForCellWithIndexPath:[NSIndexPath indexPathForItem:0 inSection:0]];
  a.size = CGSizeMake(w, kRow); a.simSelfHeight = YES;
  return MAX(kRow, [_cell preferredLayoutAttributesFittingAttributes:a].size.height);
}
- (void)layoutSubviews { [super layoutSubviews]; _cell.frame = self.bounds; }
// Buttons inside the row get their own touches.
- (UIView *)hitTest:(CGPoint)p withEvent:(UIEvent *)e { UIView *v = [super hitTest:p withEvent:e]; return !v || [v isKindOfClass:[UIControl class]] ? v : self; }
@end
// Below the tabs of a group.
@interface _UITabSidebarAction : UIControl
@property(nonatomic, strong) UIAction *action;
@end
@implementation _UITabSidebarAction { UILabel *_label; UIImageView *_icon; }
- (instancetype)initWithAction:(UIAction *)a {
  if ((self = [super initWithFrame:CGRectZero])) {
    _action = a;
    self.enabled = !(a.attributes & UIMenuElementAttributesDisabled);
    [self addSubview:_icon = [[UIImageView alloc] initWithImage:a.image]];
    _icon.preferredSymbolConfiguration = [UIImageSymbolConfiguration configurationWithPointSize:17 weight:UIImageSymbolWeightRegular scale:UIImageSymbolScaleLarge];
    _icon.contentMode = UIViewContentModeCenter;
    [self addSubview:_label = [UILabel new]];
    _label.text = a.title; _label.font = [UIFont systemFontOfSize:17];
    self.accessibilityLabel = a.title;
    [self tintColorDidChange];
  }
  return self;
}
- (BOOL)isAccessibilityElement { return YES; }
- (NSString *)simAccessibilityRole { return @"button"; }
- (void)tintColorDidChange { [super tintColorDidChange]; _label.textColor = self.enabled ? self.tintColor : UIColor.tertiaryLabelColor; _icon.tintColor = self.enabled ? nil : UIColor.tertiaryLabelColor; }
- (void)layoutSubviews {
  [super layoutSubviews];
  CGSize z = self.bounds.size, l = _label.intrinsicContentSize;
  CGFloat in = Glass() ? 8 : 0;
  _icon.frame = CGRectMake(in, 0, 44, z.height);
  _label.frame = CGRectMake((_action.image ? 46 : 8) + in, 12, MAX(0, MIN(l.width, z.width - 54 - in)), l.height);
  if (self.simRTL) [self simMirrorParts:@[ _icon, _label ]];
}
@end
// Above the tabs of a group. A tap folds them away.
@interface _UITabSidebarHeader : UIControl
@property(nonatomic) BOOL folded;
@property(nonatomic, strong) UITabGroup *destination;  // chosen by a tap on the title
@end
@implementation _UITabSidebarHeader { UILabel *_label; UIImageView *_arrow; }
- (instancetype)initWithTitle:(NSString *)t {
  if ((self = [super initWithFrame:CGRectZero])) {
    [self addSubview:_label = [UILabel new]];
    _label.text = t; _label.font = [UIFont systemFontOfSize:17 weight:UIFontWeightMedium]; _label.textColor = SIMSidebarHeaderColor();
    [self addSubview:_arrow = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"chevron.right"]]];
    _arrow.preferredSymbolConfiguration = [UIImageSymbolConfiguration configurationWithPointSize:13 weight:UIImageSymbolWeightSemibold];
    _arrow.contentMode = UIViewContentModeCenter; if (Glass()) _arrow.tintColor = SIMSidebarHeaderColor();
    self.accessibilityLabel = t; self.accessibilityTraits = UIAccessibilityTraitHeader | UIAccessibilityTraitButton;
  }
  return self;
}
- (BOOL)isAccessibilityElement { return SIMSpeaks(self, YES); }
- (void)setFolded:(BOOL)f { _folded = f; _arrow.transform = f ? (self.simRTL ? CGAffineTransformMakeScale(-1, 1) : CGAffineTransformIdentity) : CGAffineTransformMakeRotation(M_PI_2); }
- (void)layoutSubviews {
  [super layoutSubviews];
  CGSize l = _label.intrinsicContentSize;
  _label.frame = CGRectMake(Glass() ? 16 : 8, 12, l.width, l.height);
  _arrow.bounds = CGRectMake(0, 0, 14, 14);
  _arrow.center = CGPointMake(self.bounds.size.width - (Glass() ? 22.75 : 14.75), self.bounds.size.height / 2);
  if (self.simRTL) [self simMirrorParts:@[ _label, _arrow ]];
}
@end

// Measured on an 11-inch iPad with iOS 18.0 and 27.2. Over the page when the iPad is upright, beside it when it is on its side.
@implementation SIMTabSidebar { UIScrollView *_list; UIButton *_button, *_edit; UIView *_line; NSArray<SIMGlassView *> *_glass; NSMutableArray<UIView *> *_parts; NSArray *_showing; UIView *_above, *_below, *_bottom; NSMutableSet<NSString *> *_seen; NSMutableSet<NSString *> *_folded; NSArray<UITab *> *_tabs; UITab *_selected; }
+ (CGFloat)width { return kSidebar; }
- (instancetype)initWithFrame:(CGRect)f {
  if ((self = [super initWithFrame:f])) {
    _parts = [NSMutableArray new]; _folded = [NSMutableSet new]; _seen = [NSMutableSet new];
    [self addSubview:_list = [UIScrollView new]];
    _list.alwaysBounceVertical = YES;
    __weak SIMTabSidebar *me = self;
    _button = [UIButton buttonWithType:UIButtonTypeSystem];
    [_button setImage:TabsImage() forState:UIControlStateNormal];
    _button.accessibilityLabel = @"Hide Sidebar"; _button.accessibilityIdentifier = @"ToggleSidebar";
    [_button addAction:[UIAction actionWithHandler:^(UIAction *a) { if (me.toggle) me.toggle(); }] forControlEvents:UIControlEventTouchUpInside];
    if (Glass()) {
      _glass = @[ [[SIMGlassView alloc] initWithKind:SR_GLASS_REGULAR], [[SIMGlassView alloc] initWithKind:SR_GLASS_REGULAR] ];
      for (SIMGlassView *g in _glass) { g.radius = 22; [self addSubview:g]; }
    }
    [self addSubview:_button];
    // Apple's lets people hide and move tabs. Here it does nothing yet.
    _edit = [UIButton buttonWithType:UIButtonTypeSystem];
    [_edit setTitle:@"Edit" forState:UIControlStateNormal];
    _edit.titleLabel.font = [UIFont systemFontOfSize:17 weight:Glass() ? UIFontWeightMedium : UIFontWeightRegular];
    if (Glass()) _button.tintColor = _edit.tintColor = UIColor.labelColor;
    [self addSubview:_edit];
    [self addSubview:_line = [UIView new]];
    _line.backgroundColor = UIColor.separatorColor;
    [self simMaterial];
  }
  return self;
}
- (void)simMaterial { if (Glass()) SIMSetSidebar(self, _covers); else SIMSetMaterial(self.layer, SR_MATERIAL_THICK, self.traitCollection, YES); }
- (void)traitCollectionDidChange:(UITraitCollection *)o { [super traitCollectionDidChange:o]; [self simMaterial]; [self simForget]; }
- (void)setCovers:(BOOL)c { if (c != _covers) { _covers = c; [self simMaterial]; [self setNeedsLayout]; } }
// What a tab's rows show. They are made again only when it changes, because every layout of the page asks.
- (void)simNote:(UITab *)t in:(NSMutableArray *)a {
  [a addObject:@[ t, @(t.hidden), t.title ?: @"", t.subtitle ?: @"", t.image ?: NSNull.null, t.badgeValue ?: NSNull.null ]];
  if (![t isKindOfClass:[UITabGroup class]]) return;
  UITabGroup *g = (UITabGroup *)t;
  [a addObject:@[ @(g.sidebarAppearance), @(g.sidebarDestination), @(g.identifier && [_folded containsObject:g.identifier]), @(g.displayOrder.count) ]];
  for (UITab *c in g.displayOrder) [self simNote:c in:a];
  for (UIAction *x in g.sidebarActions) [a addObject:@[ x, @(x.attributes), x.title ?: @"", x.image ?: NSNull.null ]];
}
// The app's delegate may give the rows another look.
- (void)simForget { _showing = nil; }
// A group is a section of its own, with its tabs.
- (void)showTabs:(NSArray<UITab *> *)tabs selected:(UITab *)selected {
  NSMutableArray *now = [NSMutableArray arrayWithObject:selected ?: (id)NSNull.null];
  for (UITab *t in tabs) [self simNote:t in:now];
  if ([now isEqual:_showing]) return;
  _showing = now;
  _tabs = [tabs copy]; _selected = selected;
  for (UIView *v in _parts) [v removeFromSuperview];
  [_parts removeAllObjects];
  NSMutableArray<UITabGroup *> *groups = [NSMutableArray new];
  for (UITab *t in tabs) {
    if (t.hidden) continue;
    UITabGroup *g = [t isKindOfClass:[UITabGroup class]] ? (UITabGroup *)t : nil;
    if (!g) [self simAdd:t];
    else if (g.sidebarAppearance == UITabGroupSidebarAppearanceInline) [self simAddChildren:g];
    else [groups addObject:g];
  }
  for (UITabGroup *g in groups) {
    if (![_seen containsObject:g.identifier]) { [_seen addObject:g.identifier]; if (g.collapsedByDefault) [_folded addObject:g.identifier]; }
    _UITabSidebarHeader *h = [[_UITabSidebarHeader alloc] initWithTitle:g.title];
    h.folded = [_folded containsObject:g.identifier];
    [h addTarget:self action:@selector(simHeader:event:) forControlEvents:UIControlEventTouchUpInside];
    if (g.sidebarDestination) h.destination = g;
    h.accessibilityIdentifier = g.identifier;
    [_list addSubview:h]; [_parts addObject:h];
    if (!h.folded) [self simAddChildren:g];
  }
  [self setNeedsLayout];
}
- (void)simAddChildren:(UITabGroup *)g {
  for (UITab *t in g.displayOrder) {
    if (t.hidden) continue;
    if ([t isKindOfClass:[UITabGroup class]] && ((UITabGroup *)t).sidebarAppearance == UITabGroupSidebarAppearanceInline) [self simAddChildren:(UITabGroup *)t];
    else [self simAdd:t];
  }
  for (UIAction *a in g.sidebarActions) {
    if (a.attributes & UIMenuElementAttributesHidden) continue;
    UIControl *r = [self simOwn:nil action:a] ?: [[_UITabSidebarAction alloc] initWithAction:a];
    [r addTarget:self action:@selector(simAct:) forControlEvents:UIControlEventTouchUpInside];
    [_list addSubview:r]; [_parts addObject:r];
  }
}
- (void)simAct:(UIControl *)r { UIAction *a = [r isKindOfClass:[_UITabSidebarAction class]] ? ((_UITabSidebarAction *)r).action : ((_UITabSidebarOwnRow *)r).item.action; [a performWithSender:r target:nil]; }
// Nil where the app leaves the look to the system.
- (_UITabSidebarOwnRow *)simOwn:(UITab *)t action:(UIAction *)a {
  UITabBarControllerSidebar *s = _owner.sidebar;
  id<UITabBarControllerSidebarDelegate> d = s.delegate;
  BOOL makes = [d respondsToSelector:@selector(tabBarController:sidebar:itemForRequest:)], updates = [d respondsToSelector:@selector(tabBarController:sidebar:updateItem:)];
  if (!makes && !updates) return nil;
  UITabSidebarItemRequest *r = [UITabSidebarItemRequest new];
  r.tab = t; r.action = a;
  UITabSidebarItem *i = makes ? [d tabBarController:_owner sidebar:s itemForRequest:r] : [UITabSidebarItem itemFromRequest:r];
  i.configurationState = [[UICellConfigurationState alloc] initWithTraitCollection:self.traitCollection];
  i.configurationState.selected = t && t == _selected;
  if (updates) [d tabBarController:_owner sidebar:s updateItem:i];
  if (!i.contentConfiguration && !i.backgroundConfiguration && !i.accessories.count) return nil;
  return [[_UITabSidebarOwnRow alloc] initWithItem:i selected:i.configurationState.selected];
}
- (UITab *)simTabOf:(UIView *)r { return [r isKindOfClass:[_UITabSidebarRow class]] ? ((_UITabSidebarRow *)r).tab : [r isKindOfClass:[_UITabSidebarOwnRow class]] ? ((_UITabSidebarOwnRow *)r).item.tab : nil; }
- (UIContextMenuConfiguration *)contextMenuInteraction:(UIContextMenuInteraction *)i configurationForMenuAtLocation:(CGPoint)p {
  UITab *t = [self simTabOf:i.view];
  return t ? [_owner.sidebar.delegate tabBarController:_owner sidebar:_owner.sidebar contextMenuConfigurationForTab:t] : nil;
}
// The app's views above and below the rows, and the one that stays at the bottom.
- (void)simEnds {
  [_above removeFromSuperview]; [_below removeFromSuperview]; [_bottom removeFromSuperview];
  UITabBarControllerSidebar *s = _owner.sidebar;
  _above = [s.headerContentConfiguration makeContentView]; _below = [s.footerContentConfiguration makeContentView]; _bottom = s.bottomBarView;
  if (_above) [_list addSubview:_above];
  if (_below) [_list addSubview:_below];
  if (_bottom) [self addSubview:_bottom];
  [self setNeedsLayout];
}
static CGFloat Fits(UIView *v, CGFloat w) {
  if ([v isKindOfClass:[UIListContentView class]]) return ceil(SIMFitHeight(v, w));
  return ceil([v systemLayoutSizeFittingSize:CGSizeMake(w, 0) withHorizontalFittingPriority:UILayoutPriorityRequired verticalFittingPriority:UILayoutPriorityFittingSizeLevel].height);
}
- (void)simScrollTo:(CGFloat)y animated:(BOOL)a {
  [self layoutIfNeeded];
  UIEdgeInsets i = _list.adjustedContentInset;
  CGFloat end = MAX(-i.top, _list.contentSize.height + i.bottom - _list.bounds.size.height);
  [_list setContentOffset:CGPointMake(0, MIN(end, MAX(-i.top, y - i.top))) animated:a];
}
- (void)simScrollToTab:(UITab *)t animated:(BOOL)a {
  [self layoutIfNeeded];
  for (UIView *v in _parts) if ([self simTabOf:v] == t) [_list scrollRectToVisible:v.frame animated:a];
}
- (void)simAdd:(UITab *)t {
  UIControl *own = [self simOwn:t action:nil];
  if (own) [own addTarget:self action:@selector(simTap:) forControlEvents:UIControlEventTouchUpInside];
  if (own) { [_list addSubview:own]; [_parts addObject:own]; [self simMenu:own]; return; }
  _UITabSidebarRow *r = [[_UITabSidebarRow alloc] initWithTab:t];
  r.selected = t == _selected;
  [r addTarget:self action:@selector(simTap:) forControlEvents:UIControlEventTouchUpInside];
  [_list addSubview:r]; [_parts addObject:r];
  [self simMenu:r];
}
- (void)simMenu:(UIView *)r {
  if ([_owner.sidebar.delegate respondsToSelector:@selector(tabBarController:sidebar:contextMenuConfigurationForTab:)]) [r addInteraction:[[UIContextMenuInteraction alloc] initWithDelegate:(id)self]];
}
- (void)simHeader:(_UITabSidebarHeader *)h event:(UIEvent *)e {
  CGFloat x = [e.allTouches.anyObject locationInView:h].x, w = h.bounds.size.width;
  BOOL arrow = self.simRTL ? x < kRow : x > w - kRow;
  if (h.destination && !(e && arrow)) { if (_tapped) _tapped(h.destination); } else [self simFold:h];
}
- (void)simFold:(_UITabSidebarHeader *)h {
  NSString *n = h.accessibilityIdentifier;
  if ([_folded containsObject:n]) [_folded removeObject:n]; else [_folded addObject:n];
  [self showTabs:_tabs selected:_selected];
}
- (void)simTap:(UIView *)r { if (_tapped) _tapped([self simTabOf:r]); }
- (void)layoutSubviews {
  [super layoutSubviews];
  CGSize z = self.bounds.size;
  CGFloat top = self.safeAreaInsets.top, px = 1 / UIScreen.mainScreen.scale, bar = _covers ? kBar : SIMTopTabsRow, y = 0;
  _button.frame = CGRectMake(12, top + 3, 49.5, 44);
  _edit.frame = CGRectMake(z.width - 49.5, top + 3, 37.5, 44);
  if (Glass()) {
    CGFloat w = SIMCeilToPixel(_edit.titleLabel.intrinsicContentSize.width) + 33, end = _covers ? 16 : 10;
    _edit.frame = CGRectMake(10, top, w, 44);
    _button.frame = CGRectMake(z.width - end - 44, top, 44, 44);
    _glass[0].frame = _edit.frame; _glass[1].frame = _button.frame;
    y = 9;
  }
  _list.frame = CGRectMake(0, top + bar, z.width, MAX(0, z.height - top - bar));
  if (_bottom) {
    CGFloat h = Fits(_bottom, z.width), safe = self.safeAreaInsets.bottom;
    _bottom.frame = CGRectMake(0, z.height - safe - h, z.width, h);
    _list.contentInset = UIEdgeInsetsMake(0, 0, h, 0);
  } else _list.contentInset = UIEdgeInsetsZero;
  if (_above) { CGFloat w = z.width - 2 * kSide, h = Fits(_above, w); _above.frame = CGRectMake(kSide, y, w, h); y += h; }
  for (UIView *v in _parts) {
    if ([v isKindOfClass:[_UITabSidebarHeader class]]) y += 10;
    CGFloat w = z.width - 2 * kSide - (Glass() ? 4 : 0), h = [v isKindOfClass:[_UITabSidebarOwnRow class]] ? [(_UITabSidebarOwnRow *)v simHeightFor:w] : kRow;
    v.frame = CGRectMake(kSide + (Glass() ? 4 : 0), y, w, h);
    y += h;
  }
  if (_below) { CGFloat w = z.width - 2 * kSide, h = Fits(_below, w); _below.frame = CGRectMake(kSide, y, w, h); y += h; }
  _list.contentSize = CGSizeMake(z.width, y);
  _line.frame = CGRectMake(z.width - px, 0, px, z.height);
  _line.hidden = _covers || Glass();
  if (self.simRTL) [self simMirrorParts:[@[ _button, _edit, _line ] arrayByAddingObjectsFromArray:_glass ?: @[]]];
}
@end
