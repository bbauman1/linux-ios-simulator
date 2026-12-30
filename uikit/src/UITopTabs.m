// The tabs of a wide window, as on an iPad: names in a capsule at the top, or a list in a sidebar.
#import "UIKitPrivate.h"

static BOOL Glass(void) { return SIMSystemVersion() >= 26; }
static const CGFloat kHeight = 40.5, kInset = 4, kSidebar = 320, kToggle = 56;
static const CGFloat kBar = 50;  // of a navigation bar, which has its buttons beside the tabs
const CGFloat SIMTopTabsRow = 64;  // under the status bar; the buttons of a navigation bar share it

static UIColor *Pair(UIColor *light, UIColor *dark) { return [UIColor colorWithDynamicProvider:^(UITraitCollection *t) { return t.userInterfaceStyle == UIUserInterfaceStyleDark ? dark : light; }]; }
static UIButton *SidebarButton(dispatch_block_t tapped) {
  UIButton *b = [UIButton buttonWithType:UIButtonTypeSystem];
  [b setImage:[UIImage systemImageNamed:@"sidebar.leading"] forState:UIControlStateNormal];
  b.accessibilityLabel = @"Toggle sidebar"; b.accessibilityIdentifier = @"ToggleSidebar";
  [b addAction:[UIAction actionWithHandler:^(UIAction *a) { tapped(); }] forControlEvents:UIControlEventTouchUpInside];
  return b;
}

@interface _UITopTab : UIControl
@property(nonatomic) UITabBarItem *item;
@property(nonatomic) BOOL icon;
@end
@implementation _UITopTab { UILabel *_label, *_badge; UIImageView *_image; }
- (instancetype)initWithItem:(UITabBarItem *)i icon:(BOOL)icon {
  if ((self = [super initWithFrame:CGRectZero])) {
    _item = i; _icon = icon;
    self.enabled = i.enabled;
    self.layer.cornerRadius = kHeight / 2 - kInset;
    self.accessibilityLabel = i.title;
    if (icon) { [self addSubview:_image = [[UIImageView alloc] initWithImage:i.image]]; _image.contentMode = UIViewContentModeCenter; }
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
- (BOOL)isAccessibilityElement { return YES; }
- (NSString *)simAccessibilityRole { return @"button"; }
- (void)setSelected:(BOOL)s { [super setSelected:s]; [self simLook]; }
- (void)tintColorDidChange { [super tintColorDidChange]; [self simLook]; }
- (void)simLook {
  BOOL s = self.selected;
  _label.font = [UIFont systemFontOfSize:17 weight:s ? UIFontWeightSemibold : UIFontWeightMedium];
  _label.textColor = _image.tintColor = !self.enabled ? UIColor.tertiaryLabelColor : s ? self.tintColor : UIColor.labelColor;
  if (Glass()) self.backgroundColor = s ? UIColor.secondarySystemFillColor : nil;
  else {
    self.backgroundColor = s ? Pair(UIColor.whiteColor, UIColor.systemGray2Color) : nil;
    self.layer.shadowOpacity = s ? 0.08 : 0; self.layer.shadowRadius = 4; self.layer.shadowOffset = CGSizeMake(0, 2);
  }
  [self setNeedsLayout];
}
// As wide as its bold name, so that choosing it moves nothing.
- (CGFloat)simWidth { return _icon ? 48 : ceil([_item.title sizeWithAttributes:@{ NSFontAttributeName : [UIFont systemFontOfSize:17 weight:UIFontWeightSemibold] }].width) + 32; }
- (void)layoutSubviews {
  [super layoutSubviews];
  _label.textAlignment = NSTextAlignmentCenter;
  _label.frame = _image.frame = self.bounds;
  CGFloat w = MAX(18, ceil([_badge sizeThatFits:CGSizeMake(100, 18)].width) + 8);
  _badge.frame = CGRectMake(self.bounds.size.width - w + 2, -6, w, 18);
}
@end

@implementation SIMTopTabs { UIView *_plate; SIMGlassView *_glass; NSArray<_UITopTab *> *_tabs; UIButton *_button; }
- (instancetype)initWithFrame:(CGRect)f {
  if ((self = [super initWithFrame:f])) {
    [self addSubview:_plate = [UIView new]];
    _plate.layer.cornerRadius = kHeight / 2;
    if (Glass()) { _glass = [[SIMGlassView alloc] initWithKind:SR_GLASS_REGULAR]; _glass.radius = kHeight / 2; [_plate addSubview:_glass]; }
  }
  return self;
}
- (NSString *)accessibilityLabel { return @"Tab Bar"; }
- (NSString *)simAccessibilityRole { return @"group"; }
- (void)simMaterial { if (!_glass) _plate.backgroundColor = UIColor.tertiarySystemFillColor; }
- (void)didMoveToWindow { [super didMoveToWindow]; [self simMaterial]; }
- (void)traitCollectionDidChange:(UITraitCollection *)o { [super traitCollectionDidChange:o]; [self simMaterial]; }
- (void)showItems:(NSArray<UITabBarItem *> *)items search:(UITabBarItem *)search {
  for (UIView *v in _tabs) [v removeFromSuperview];
  NSMutableArray *a = [NSMutableArray new];
  if (search && [items containsObject:search]) { NSMutableArray *last = [items mutableCopy]; [last removeObject:search]; [last addObject:search]; items = last; }
  for (UITabBarItem *i in items) {
    _UITopTab *t = [[_UITopTab alloc] initWithItem:i icon:i == search];
    t.selected = i == _selectedItem;
    [t addTarget:self action:@selector(simTap:) forControlEvents:UIControlEventTouchUpInside];
    [self addSubview:t];
    [a addObject:t];
  }
  _tabs = a;
  [self setNeedsLayout];
}
- (void)setSelectedItem:(UITabBarItem *)i { _selectedItem = i; for (_UITopTab *t in _tabs) t.selected = t.item == i; }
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
  CGFloat w = 2 * kInset + (_button ? kToggle : 0), W = self.bounds.size.width, y = 5;
  for (_UITopTab *t in _tabs) w += t.simWidth;
  CGFloat x = round((W - w) / 2);
  _plate.frame = CGRectMake(x, y, w, kHeight);
  _glass.frame = _plate.bounds;
  x += kInset;
  [self simMirrored:^{
    CGFloat at = x;
    if (self->_button) { self->_button.frame = CGRectMake(at, y + kInset, kToggle, kHeight - 2 * kInset); at += kToggle; }
    for (_UITopTab *t in self->_tabs) { t.frame = CGRectMake(at, y + kInset, t.simWidth, kHeight - 2 * kInset); at += t.simWidth; }
  }];
}
// The bar of the page below gets the touches beside the tabs.
- (BOOL)pointInside:(CGPoint)p withEvent:(UIEvent *)e { return CGRectContainsPoint(_plate.frame, p); }
@end

@interface _UITabSidebarCell : UITableViewCell
@end
@implementation _UITabSidebarCell
@end
@interface SIMTabSidebar () <UITableViewDataSource, UITableViewDelegate>
@end
@implementation SIMTabSidebar { UITableView *_list; UIButton *_button; UIView *_line; NSArray<NSArray<UITab *> *> *_rows; NSArray<NSString *> *_titles; }
+ (CGFloat)width { return kSidebar; }
- (instancetype)initWithFrame:(CGRect)f {
  if ((self = [super initWithFrame:f])) {
    self.backgroundColor = UIColor.systemGroupedBackgroundColor;
    [self addSubview:_list = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStyleInsetGrouped]];
    _list.dataSource = self; _list.delegate = self;
    _list.separatorStyle = UITableViewCellSeparatorStyleNone;
    __weak SIMTabSidebar *me = self;
    [self addSubview:_button = SidebarButton(^{ if (me.toggle) me.toggle(); })];
    [self addSubview:_line = [UIView new]];
    _line.backgroundColor = UIColor.separatorColor;
  }
  return self;
}
// A group is a section of its own, with its tabs.
- (void)showTabs:(NSArray<UITab *> *)tabs selected:(UITab *)selected {
  NSMutableArray *rows = [NSMutableArray arrayWithObject:[NSMutableArray new]], *titles = [NSMutableArray arrayWithObject:@""];
  for (UITab *t in tabs) {
    if (t.hidden) continue;
    if ([t isKindOfClass:[UITabGroup class]]) { [rows addObject:[((UITabGroup *)t).children mutableCopy]]; [titles addObject:t.title ?: @""]; }
    else [rows[0] addObject:t];
  }
  _rows = rows; _titles = titles;
  [_list reloadData];
  for (NSUInteger s = 0; s < _rows.count; s++) {
    NSUInteger i = [_rows[s] indexOfObjectIdenticalTo:selected];
    if (selected && i != NSNotFound) [_list selectRowAtIndexPath:[NSIndexPath indexPathForRow:(NSInteger)i inSection:(NSInteger)s] animated:NO scrollPosition:UITableViewScrollPositionNone];
  }
}
- (NSInteger)numberOfSectionsInTableView:(UITableView *)t { return (NSInteger)_rows.count; }
- (NSInteger)tableView:(UITableView *)t numberOfRowsInSection:(NSInteger)s { return (NSInteger)_rows[(NSUInteger)s].count; }
- (NSString *)tableView:(UITableView *)t titleForHeaderInSection:(NSInteger)s { return s ? _titles[(NSUInteger)s] : nil; }
- (UITableViewCell *)tableView:(UITableView *)t cellForRowAtIndexPath:(NSIndexPath *)p {
  UITableViewCell *c = [t dequeueReusableCellWithIdentifier:@"tab"] ?: [[_UITabSidebarCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:@"tab"];
  UITab *tab = _rows[(NSUInteger)p.section][(NSUInteger)p.row];
  UIListContentConfiguration *n = [UIListContentConfiguration sidebarCellConfiguration];
  n.text = tab.title; n.image = tab.image; n.secondaryText = tab.badgeValue;
  n.prefersSideBySideTextAndSecondaryText = YES;
  c.contentConfiguration = n;
  c.backgroundConfiguration = [UIBackgroundConfiguration listSidebarCellConfiguration];
  return c;
}
- (void)tableView:(UITableView *)t didSelectRowAtIndexPath:(NSIndexPath *)p { if (_tapped) _tapped(_rows[(NSUInteger)p.section][(NSUInteger)p.row]); }
- (void)layoutSubviews {
  [super layoutSubviews];
  CGSize z = self.bounds.size;
  CGFloat top = self.safeAreaInsets.top, px = 1 / UIScreen.mainScreen.scale;
  _button.frame = CGRectMake(self.simRTL ? z.width - 60 : 8, top + (kBar - 44) / 2, 52, 44);
  _list.frame = CGRectMake(0, top + kBar, z.width, MAX(0, z.height - top - kBar));
  _line.frame = CGRectMake(self.simRTL ? 0 : z.width - px, 0, px, z.height);
}
@end
