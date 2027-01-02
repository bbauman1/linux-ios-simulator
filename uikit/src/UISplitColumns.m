// The columns of a split view in a wide window, as on an iPad. In a narrow one UISplitViewController shows them as pages.
#import "UIKitPrivate.h"

static BOOL Glass(void) { return SIMSystemVersion() >= 26; }

/// Beside a page it is a flat color. Over one, colors of the page shine through.
void SIMSetSidebar(UIView *v, BOOL over) {
  v.backgroundColor = over ? nil : SIMSidebarColor();
  SIMSetMaterial(v.layer, SR_MATERIAL_SIDEBAR, v.traitCollection, over);
}
UIColor *SIMSidebarColor(void) {
  return [UIColor colorWithDynamicProvider:^(UITraitCollection *t) {
    BOOL dark = t.userInterfaceStyle == UIUserInterfaceStyleDark;
    int r = dark ? 24 : 230, g = dark ? 29 : 234, b = dark ? 32 : 238;
    return [UIColor colorWithRed:r / 255.0 green:g / 255.0 blue:b / 255.0 alpha:1];
  }];
}
UIColor *SIMSidebarHeaderColor(void) {
  if (SIMSystemVersion() < 26) return UIColor.secondaryLabelColor;
  return [UIColor colorWithDynamicProvider:^(UITraitCollection *t) { return t.userInterfaceStyle == UIUserInterfaceStyleDark ? [UIColor colorWithWhite:1 alpha:0.35] : [UIColor.secondaryLabelColor resolvedColorWithTraitCollection:t]; }];
}
static const CGFloat kWidth = 320, kSecond = 375;  // of a column, unless the app asks for another
// iOS 27 measured on 27.2: the first column is a gray panel and is narrower beside a second one.
static const CGFloat kGlassFirstOfThree = 280, kGlassSecond = 340, kGlassInspector = 280;
static const CGFloat kGlassRegular = 400;  // from what SwiftUI keeps free there
static const CGFloat kRegular = 500;  // a last column narrower than this counts as compact

@interface UIView (SIMColumn)
- (void)simColumnChanged;
@end
@interface _UISplitColumnHolder : UIView
@property(nonatomic) BOOL floats;
@property(nonatomic) int panel;  // the gray sidebar of iOS 27: 1 beside the page, 2 over it
@end
@implementation _UISplitColumnHolder
- (void)setPanel:(int)p {
  if (p == _panel) return;
  BOOL was = _panel > 0;
  _panel = p;
  [self simMaterial];
  if (!was) [self simTell:self];
}
- (void)setFloats:(BOOL)f {
  if (f == _floats) return;
  _floats = f;
  [self simMaterial];
  [self simTell:self];
}
// Lists in the column look for this when they get into a window, and here when it changes.
- (void)simTell:(UIView *)v {
  if ([v respondsToSelector:@selector(simColumnChanged)]) [(id)v simColumnChanged];
  for (UIView *s in v.subviews) [self simTell:s];
}
- (void)simMaterial {
  if (_panel) SIMSetSidebar(self, _panel == 2); else SIMSetMaterial(self.layer, SR_MATERIAL_REGULAR, self.traitCollection, _floats);
}
- (void)traitCollectionDidChange:(UITraitCollection *)o { [super traitCollectionDidChange:o]; [self simMaterial]; }
@end
CGFloat SIMReadableWidth(void) { return !SIMIsPad() ? 672 : Glass() ? 896 : 664; }  // measured on an 11-inch iPad with iOS 18.0 and 27.2; the other from memory
BOOL SIMInFloatingColumn(UIView *v) {
  if (!SIMIsPad()) return NO;
  for (; v; v = v.superview) if ([v isKindOfClass:[_UISplitColumnHolder class]]) return ((_UISplitColumnHolder *)v).floats || ((_UISplitColumnHolder *)v).panel;
  return NO;
}

@implementation SIMSplitColumns { __weak UISplitViewController *_owner; NSMutableDictionary<NSNumber *, UIViewController *> *_shown; _UISplitColumnHolder *_holders[4]; UIView *_lines[2]; UIControl *_dim; UIScreenEdgePanGestureRecognizer *_edge; CGSize _laid; }
- (instancetype)initWithOwner:(UISplitViewController *)o {
  if ((self = [super initWithFrame:CGRectZero])) {
    _owner = o;
    self.backgroundColor = UIColor.systemBackgroundColor;  // seen through the lines
    _shown = [NSMutableDictionary new];
    _dim = [UIControl new];
    _dim.backgroundColor = [UIColor colorWithDynamicProvider:^(UITraitCollection *t) { return [UIColor colorWithWhite:0 alpha:t.userInterfaceStyle == UIUserInterfaceStyleDark ? 0.48 : 0.2]; }];
    _dim.alpha = 0;
    _dim.accessibilityLabel = @"dismiss popup"; _dim.accessibilityIdentifier = @"PopoverDismissRegion";
    [_dim addTarget:self action:@selector(simDismiss) forControlEvents:UIControlEventTouchUpInside];
    for (int c = 2; c >= 0; c--) {
      _holders[c] = [_UISplitColumnHolder new];
      _holders[c].clipsToBounds = YES;
      [self addSubview:_holders[c]];
      if (c == 2) { [self addSubview:_dim]; continue; }
      _lines[c] = [UIView new];
      _lines[c].backgroundColor = !Glass() ? UIColor.separatorColor : [UIColor colorWithDynamicProvider:^(UITraitCollection *t) { return t.userInterfaceStyle == UIUserInterfaceStyleDark ? [UIColor colorWithWhite:38 / 255.0 alpha:1] : [UIColor colorWithWhite:231 / 255.0 alpha:1]; }];
      _lines[c].userInteractionEnabled = NO;
      [self addSubview:_lines[c]];
    }
    _holders[3] = [_UISplitColumnHolder new];
    _holders[3].clipsToBounds = YES; _holders[3].hidden = YES;
    [self insertSubview:_holders[3] belowSubview:_dim];
    _edge = [[UIScreenEdgePanGestureRecognizer alloc] initWithTarget:self action:@selector(simEdge:)];
    _edge.edges = UIRectEdgeLeft;
    [self addGestureRecognizer:_edge];
  }
  return self;
}
- (void)didMoveToWindow {
  [super didMoveToWindow];
  [NSNotificationCenter.defaultCenter removeObserver:self name:@"UISimHingeMoved" object:nil];
  if (self.window) [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(setNeedsLayout) name:@"UISimHingeMoved" object:nil];
}
- (UIViewController *)simIn:(int)c { return _shown[@(c)]; }
- (void)put:(UIViewController *)vc in:(int)c {
  UIViewController *old = _shown[@(c)];
  if (old == vc) return;
  if (old) { [old willMoveToParentViewController:nil]; [old.viewIfLoaded removeFromSuperview]; [old removeFromParentViewController]; }
  _shown[@(c)] = vc;
  if (!vc) { [self setNeedsLayout]; return; }
  [_owner addChildViewController:vc];
  if (c != 2) [_owner setOverrideTraitCollection:[UITraitCollection traitCollectionWithHorizontalSizeClass:UIUserInterfaceSizeClassCompact] forChildViewController:vc];
  vc.view.frame = _holders[c].bounds;
  vc.view.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
  [_holders[c] insertSubview:vc.view atIndex:0];
  [vc didMoveToParentViewController:_owner];
  [self setNeedsLayout];
  [self simToggles];
}

#pragma mark What shows
// Made without a style, with two view controllers: the list lies over the page without shading it.
- (BOOL)classic { return _owner.style == UISplitViewControllerStyleUnspecified; }
- (BOOL)three { return _shown[@1] != nil; }
- (BOOL)sideways { return self.bounds.size.width > self.bounds.size.height; }
- (NSInteger)behavior {
  UISplitViewControllerSplitBehavior b = _owner.preferredSplitBehavior;
  if (b == UISplitViewControllerSplitBehaviorDisplace && !self.three) b = UISplitViewControllerSplitBehaviorTile;
  if (b) return b;
  if (!self.sideways && !(Glass() && !self.three)) return UISplitViewControllerSplitBehaviorOverlay;
  if (Glass() && !self.three && self.bounds.size.width - [self widthOf:0] < kGlassRegular) return UISplitViewControllerSplitBehaviorOverlay;  // a window 701 points wide opens without the list
  return UISplitViewControllerSplitBehaviorTile;  // on an 11-inch iPad that leaves 514 points for the last of three
}
- (UISplitViewControllerDisplayMode)simOne { if (Glass() && self.three) return UISplitViewControllerDisplayModeOneBesideSecondary; return self.behavior == UISplitViewControllerSplitBehaviorOverlay ? UISplitViewControllerDisplayModeOneOverSecondary : UISplitViewControllerDisplayModeOneBesideSecondary; }
- (UISplitViewControllerDisplayMode)simTwo {
  UISplitViewControllerSplitBehavior b = self.behavior;
  return !self.three ? self.simOne : b == UISplitViewControllerSplitBehaviorOverlay ? UISplitViewControllerDisplayModeTwoOverSecondary : b == UISplitViewControllerSplitBehaviorTile ? UISplitViewControllerDisplayModeTwoBesideSecondary : UISplitViewControllerDisplayModeTwoDisplaceSecondary;
}
- (NSInteger)mode {
  UISplitViewControllerDisplayMode m = _chosen ?: _owner.preferredDisplayMode;
  if (m == UISplitViewControllerDisplayModeAutomatic && Glass()) return self.three ? (self.behavior == UISplitViewControllerSplitBehaviorTile ? self.simTwo : self.simOne) : self.behavior == UISplitViewControllerSplitBehaviorOverlay ? UISplitViewControllerDisplayModeSecondaryOnly : self.simOne;
  if (m == UISplitViewControllerDisplayModeAutomatic) return self.sideways || _owner.preferredSplitBehavior == UISplitViewControllerSplitBehaviorTile ? self.simOne : UISplitViewControllerDisplayModeSecondaryOnly;
  if (!self.three && m > UISplitViewControllerDisplayModeOneOverSecondary) return self.simOne;
  return m;
}
- (void)setChosen:(NSInteger)m { [self setChosen:m animated:NO]; }
- (void)setChosen:(NSInteger)m animated:(BOOL)a { [self setChosen:m from:self.mode animated:a]; }
- (void)setChosen:(NSInteger)m from:(UISplitViewControllerDisplayMode)was animated:(BOOL)a {
  _chosen = m;
  if (self.mode == was) return;
  id<UISplitViewControllerDelegate> d = _owner.delegate;
  BOOL first, second;
  UISplitViewControllerDisplayMode now = _chosen;
  _chosen = was; first = [self shows:0]; second = [self shows:1];
  _chosen = now;
  void (^tell)(BOOL) = ^(BOOL did) { if (first != [self shows:0]) [self->_owner simTellColumn:0 shows:!first did:did]; if (second != [self shows:1]) [self->_owner simTellColumn:1 shows:!second did:did]; };
  tell(NO);
  if ([d respondsToSelector:@selector(splitViewController:willChangeToDisplayMode:)]) [d splitViewController:_owner willChangeToDisplayMode:self.mode];
  [self simToggles];
  if (!a || !self.window) { [self simPlace]; tell(YES); return; }
  [UIView animateWithDuration:0.4 delay:0 usingSpringWithDamping:1 initialSpringVelocity:0 options:UIViewAnimationOptionBeginFromCurrentState | UIViewAnimationOptionAllowUserInteraction animations:^{ [self simPlace]; } completion:^(BOOL f) { tell(YES); }];
}
- (void)simDismiss { [self setChosen:self.behavior == UISplitViewControllerSplitBehaviorDisplace || (Glass() && self.three) ? UISplitViewControllerDisplayModeOneBesideSecondary : UISplitViewControllerDisplayModeSecondaryOnly animated:YES]; }
/// The button in the bar: one more column, and from the last step back.
- (void)next {
  UISplitViewControllerDisplayMode m = self.mode;
  BOOL one = m == UISplitViewControllerDisplayModeOneBesideSecondary || m == UISplitViewControllerDisplayModeOneOverSecondary;
  if (m == UISplitViewControllerDisplayModeSecondaryOnly) m = self.simOne;
  else if (one) m = self.three ? self.simTwo : UISplitViewControllerDisplayModeSecondaryOnly;
  else m = m == UISplitViewControllerDisplayModeTwoOverSecondary && !Glass() ? UISplitViewControllerDisplayModeSecondaryOnly : self.simOne;
  [self setChosen:m animated:YES];
}
- (void)setInspects:(BOOL)on animated:(BOOL)a {
  if (on == _inspects) return;
  if (on) { if (a) [self simPlace]; _holders[3].hidden = NO; }
  _inspects = on;
  if (!a || !self.window) { [self simPlace]; _holders[3].hidden = !on; return; }
  [UIView animateWithDuration:0.4 delay:0 usingSpringWithDamping:1 initialSpringVelocity:0 options:UIViewAnimationOptionBeginFromCurrentState | UIViewAnimationOptionAllowUserInteraction animations:^{ [self simPlace]; } completion:^(BOOL f) { self->_holders[3].hidden = !self->_inspects; }];
}
- (void)show:(int)c { if (c == 0) [self setChosen:self.simTwo animated:YES]; else if (c == 1 && ![self shows:1]) [self setChosen:self.simOne animated:YES]; }
- (void)hide:(int)c { if (c < 2 && [self shows:c]) [self setChosen:c == 0 && self.three ? self.simOne : UISplitViewControllerDisplayModeSecondaryOnly animated:YES]; }
- (BOOL)shows:(int)c {
  UISplitViewControllerDisplayMode m = self.mode;
  if (c == 2) return YES;
  if (m == UISplitViewControllerDisplayModeSecondaryOnly || !_shown[@(c)]) return NO;
  BOOL one = m == UISplitViewControllerDisplayModeOneBesideSecondary || m == UISplitViewControllerDisplayModeOneOverSecondary;
  return !one || c == (self.three ? 1 : 0);
}
- (void)simEdge:(UIScreenEdgePanGestureRecognizer *)g {
  if (g.state == UIGestureRecognizerStateEnded && _owner.presentsWithGesture && [g translationInView:self].x > 40 && self.mode == UISplitViewControllerDisplayModeSecondaryOnly) [self setChosen:self.simOne animated:YES];
}

#pragma mark Places
static CGFloat Width(CGFloat wanted, CGFloat low, CGFloat high, CGFloat plain) {
  CGFloat w = wanted == UISplitViewControllerAutomaticDimension ? plain : wanted;
  if (high != UISplitViewControllerAutomaticDimension) w = MIN(w, high);
  if (low != UISplitViewControllerAutomaticDimension) w = MAX(w, low);
  return w;
}
static CGFloat Wanted(CGFloat width, CGFloat fraction, CGFloat all) { return width == UISplitViewControllerAutomaticDimension && fraction != UISplitViewControllerAutomaticDimension ? fraction * all : width; }
/// The fold of a half open iPhone, which two columns go around, as in SwiftUI.
- (CGRect)simFold { return Glass() && !self.three && self.sideways ? [self reservedRegionsWithKind:UIViewReservedRegionKindDivision].firstObject.frame : CGRectZero; }
- (CGFloat)widthOf:(int)c {
  if (!_shown[@(c)]) return 0;
  if (c == 0) { CGRect fold = self.simFold; if (fold.size.width > 0) return self.simRTL ? self.bounds.size.width - CGRectGetMaxX(fold) : fold.origin.x; }
  UISplitViewController *o = _owner;
  CGFloat f = o.preferredPrimaryColumnWidthFraction, all = self.bounds.size.width;
  if (c == 3) return MIN(all, Width(Wanted(o.preferredInspectorColumnWidth, o.preferredInspectorColumnWidthFraction, all), o.minimumInspectorColumnWidth, o.maximumInspectorColumnWidth, kGlassInspector));
  if (c == 0) return MIN(all, Width(o.preferredPrimaryColumnWidth != UISplitViewControllerAutomaticDimension || f == UISplitViewControllerAutomaticDimension ? o.preferredPrimaryColumnWidth : f * all, o.minimumPrimaryColumnWidth, o.maximumPrimaryColumnWidth, Glass() && self.three ? kGlassFirstOfThree : self.classic && self.sideways && !Glass() ? kSecond : kWidth));
  return MIN(all, Width(Wanted(o.preferredSupplementaryColumnWidth, o.preferredSupplementaryColumnWidthFraction, all), o.minimumSupplementaryColumnWidth, o.maximumSupplementaryColumnWidth, Glass() ? kGlassSecond : kSecond));
}
/// iOS 27: the page goes on behind a sidebar beside it, and keeps its content clear of it. A sidebar that covers dims what is behind.
- (void)simPlaceGlass {
  CGFloat W = self.bounds.size.width, H = self.bounds.size.height, a = [self widthOf:0], b = [self widthOf:1];
  BOOL first = [self shows:0], second = [self shows:1], covers = first && self.simCovers;
  CGFloat right = _inspects ? [self widthOf:3] : 0, d = [self widthOf:3];
  CGFloat beside = first && !covers ? a + self.simFold.size.width : 0, start = second ? beside + b + 1 : 0;
  CGRect r[3] = {CGRectMake(first ? 0 : -a, 0, a, H), CGRectMake(second ? 0 : -b, 0, beside + b, H), CGRectMake(start, 0, MAX(W - start, 0), H)};
  // Measured on iOS 27.2: under the tabs of a tab bar controller, all bars are lower while the sidebar is open.
  CGFloat lower = first && [_owner.parentViewController isKindOfClass:[UITabBarController class]] && ((UITabBarController *)_owner.parentViewController).simTopShows ? 10 : 0;
  _dim.frame = self.bounds;
  _dim.alpha = covers ? 1 : 0;
  [self simNarrow:r[2].size.width - (second ? 0 : beside) - right < kGlassRegular];
  for (int c = 0; c < 3; c++) {
    CGRect f = r[c];
    BOOL rtl = self.simRTL;
    if (rtl) f.origin.x = W - CGRectGetMaxX(f);
    CGFloat in = c == 1 || (c == 2 && !second) ? beside : 0;
    _holders[c].frame = f;
    _holders[c].simBarInsets = UIEdgeInsetsMake(lower, rtl ? (c == 2 ? right : 0) : in, 0, rtl ? in : c == 2 ? right : 0);
    _holders[c].accessibilityElementsHidden = ![self shows:c];
    _holders[c].panel = c ? 0 : covers ? 2 : 1;
    [_holders[c] layoutIfNeeded];
    if (c < 2) { _lines[c].frame = CGRectMake(rtl ? f.origin.x - 1 : CGRectGetMaxX(f), 0, 1, H); _lines[c].alpha = c == 1 && second ? 1 : 0; }
  }
  // Measured with SwiftUI's: the page goes on behind this one too, and keeps its content clear of it.
  _holders[3].frame = CGRectMake(self.simRTL ? right - d : W - right, 0, d, H);
  _holders[3].accessibilityElementsHidden = !_inspects;
  _holders[3].panel = 1;
  [_holders[3] layoutIfNeeded];
  // Only the sidebar is over the dimmed part.
  [self insertSubview:_dim belowSubview:_holders[0]];
}
/// Whether the first column lies over the others.
- (BOOL)simCovers {
  UISplitViewControllerDisplayMode m = self.mode;
  return m == UISplitViewControllerDisplayModeOneOverSecondary || m == UISplitViewControllerDisplayModeTwoOverSecondary || m == UISplitViewControllerDisplayModeTwoDisplaceSecondary;
}
- (void)simNarrow:(BOOL)narrow {
  UIViewController *last = _shown[@2];
  if (last && narrow != ([_owner overrideTraitCollectionForChildViewController:last].horizontalSizeClass == UIUserInterfaceSizeClassCompact)) [_owner setOverrideTraitCollection:narrow ? [UITraitCollection traitCollectionWithHorizontalSizeClass:UIUserInterfaceSizeClassCompact] : nil forChildViewController:last];
}
- (void)simPlace {
  if (Glass()) { [self simPlaceGlass]; return; }
  CGFloat W = self.bounds.size.width, H = self.bounds.size.height, a = [self widthOf:0], b = [self widthOf:1], px = 1 / UIScreen.mainScreen.scale;
  BOOL first = [self shows:0], second = [self shows:1];
  UISplitViewControllerDisplayMode m = self.mode;
  BOOL over = m == UISplitViewControllerDisplayModeOneOverSecondary || m == UISplitViewControllerDisplayModeTwoOverSecondary, displaced = m == UISplitViewControllerDisplayModeTwoDisplaceSecondary;
  // Between columns beside each other is a line.
  CGFloat gap = over ? 0 : px, taken = (first ? a + gap : 0) + (second ? b + gap : 0), start = over ? 0 : taken, wide = over ? W : displaced ? W - b : W - taken;
  CGRect r[3] = {CGRectMake(first ? 0 : -a, 0, a, H), CGRectMake(second ? (first ? a + gap : 0) : -b, 0, b, H), CGRectMake(start, 0, MAX(wide, 0), H)};
  _dim.frame = CGRectMake(taken, 0, W, H);  // not behind the columns, whose material would show it
  _dim.alpha = (over && !self.classic) || displaced ? 1 : 0;
  _dim.hidden = self.classic && !over;
  [self simNarrow:wide < kRegular];
  for (int c = 0; c < 3; c++) {
    CGRect f = r[c];
    if (self.simRTL) f.origin.x = W - CGRectGetMaxX(f);
    _holders[c].frame = f;
    _holders[c].accessibilityElementsHidden = ![self shows:c];
    _holders[c].floats = c < 2 && over && !self.classic;
    [_holders[c] layoutIfNeeded];
    if (c < 2) { _lines[c].frame = CGRectMake(self.simRTL ? f.origin.x - gap : CGRectGetMaxX(f) - px + gap, 0, px, H); _lines[c].alpha = [self shows:c] ? 1 : 0; }
  }
}
- (void)layoutSubviews {
  [super layoutSubviews];
  if (!CGSizeEqualToSize(_laid, self.bounds.size)) { if (_laid.width > 0) _chosen = 0; _laid = self.bounds.size; }
  [self simPlace];
  [self simToggles];
}
/// iOS 27: the sidebar has a button at the end of its bar, the first column beside it one at the start while the sidebar is closed or lies over it.
- (void)simGlassToggles {
  __weak SIMSplitColumns *me = self;
  BOOL open = [self shows:0], covers = open && self.simCovers;
  int next = [self shows:1] ? 1 : 2;
  for (int c = 0; c < 3; c++) {
    UINavigationController *v = (id)_shown[@(c)];
    if (![v isKindOfClass:[UINavigationController class]]) continue;
    UINavigationBar *bar = v.navigationBar;
    BOOL has = _owner.presentsWithGesture && _shown[@0] && (c == 0 ? open : c == next && (!open || covers));
    bar.simPanel = c ? 0 : covers ? 2 : 1;
    NSString *label = open ? @"Hide Sidebar" : @"Show Sidebar";
    if (has && ![label isEqual:bar.simToggleLabel]) bar.simToggleLabel = label;
    if (has != (bar.simToggle != nil)) bar.simToggle = has ? ^{ [me next]; } : nil;
  }
}
/// The first column that shows has the button in its bar, but not one that lies over the page. There a touch beside it closes it,
/// and the second column has a button back to the first.
- (void)simToggles {
  if (Glass()) { [self simGlassToggles]; return; }
  if (self.classic) return;
  UISplitViewControllerDisplayMode m = self.mode;
  BOOL over = m == UISplitViewControllerDisplayModeOneOverSecondary || m == UISplitViewControllerDisplayModeTwoOverSecondary, first = [self shows:0], second = [self shows:1];
  int holder = over && !(first && self.sideways) ? 2 : first ? 0 : second ? 1 : 2;
  __weak SIMSplitColumns *me = self;
  for (int c = 0; c < 3; c++) {
    UINavigationController *v = (id)_shown[@(c)];
    if (![v isKindOfClass:[UINavigationController class]]) continue;
    UINavigationBar *bar = v.navigationBar;
    bar.simMargin = c == 0 ? 24 : c == 1 ? 16 : 0;
    BOOL back = c == 1 && second && !first && over && _shown[@0];
    BOOL has = back || (c == holder && _owner.presentsWithGesture);
    UIViewController *under = _shown[@0];
    NSString *title = !back ? nil : ([under isKindOfClass:[UINavigationController class]] ? ((UINavigationController *)under).topViewController.navigationItem.title : under.title) ?: @"Back";
    if (title != bar.simToggleTitle && ![title isEqual:bar.simToggleTitle]) bar.simToggleTitle = title;
    NSString *label = first ? @"Hide Sidebar" : @"Show Sidebar";
    if (has && ![label isEqual:bar.simToggleLabel]) bar.simToggleLabel = label;
    if (has != (bar.simToggle != nil)) bar.simToggle = has ? ^{ [me next]; } : nil;
  }
}
@end
