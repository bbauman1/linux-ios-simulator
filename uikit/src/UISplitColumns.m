// The columns of a split view in a wide window, as on an iPad. In a narrow one UISplitViewController shows them as pages.
#import "UIKitPrivate.h"

static const CGFloat kWidth = 320, kSecond = 375;  // of a column, unless the app asks for another
static const CGFloat kRegular = 500;  // a last column narrower than this counts as compact

@interface UIView (SIMColumn)
- (void)simColumnChanged;
@end
@interface _UISplitColumnHolder : UIView
@property(nonatomic) BOOL floats;
@end
@implementation _UISplitColumnHolder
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
- (void)simMaterial { SIMSetMaterial(self.layer, SR_MATERIAL_REGULAR, self.traitCollection, _floats); }
- (void)traitCollectionDidChange:(UITraitCollection *)o { [super traitCollectionDidChange:o]; [self simMaterial]; }
@end
CGFloat SIMReadableWidth(void) { return SIMIsPad() ? 664 : 672; }  // measured on an 11-inch iPad with iOS 18.0; the other from memory
BOOL SIMInFloatingColumn(UIView *v) {
  if (!SIMIsPad()) return NO;
  for (; v; v = v.superview) if ([v isKindOfClass:[_UISplitColumnHolder class]]) return ((_UISplitColumnHolder *)v).floats;
  return NO;
}

@implementation SIMSplitColumns { __weak UISplitViewController *_owner; NSMutableDictionary<NSNumber *, UIViewController *> *_shown; _UISplitColumnHolder *_holders[3]; UIView *_lines[2]; UIControl *_dim; UIScreenEdgePanGestureRecognizer *_edge; CGSize _laid; }
- (instancetype)initWithOwner:(UISplitViewController *)o {
  if ((self = [super initWithFrame:CGRectZero])) {
    _owner = o;
    self.backgroundColor = UIColor.systemBackgroundColor;  // seen through the lines
    _shown = [NSMutableDictionary new];
    _dim = [UIControl new];
    _dim.backgroundColor = [UIColor colorWithWhite:0 alpha:0.2];
    _dim.alpha = 0;
    _dim.accessibilityLabel = @"dismiss popup"; _dim.accessibilityIdentifier = @"PopoverDismissRegion";
    [_dim addTarget:self action:@selector(simDismiss) forControlEvents:UIControlEventTouchUpInside];
    for (int c = 2; c >= 0; c--) {
      _holders[c] = [_UISplitColumnHolder new];
      _holders[c].clipsToBounds = YES;
      [self addSubview:_holders[c]];
      if (c == 2) { [self addSubview:_dim]; continue; }
      _lines[c] = [UIView new];
      _lines[c].backgroundColor = UIColor.separatorColor;
      _lines[c].userInteractionEnabled = NO;
      [self addSubview:_lines[c]];
    }
    _edge = [[UIScreenEdgePanGestureRecognizer alloc] initWithTarget:self action:@selector(simEdge:)];
    _edge.edges = UIRectEdgeLeft;
    [self addGestureRecognizer:_edge];
  }
  return self;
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
  if (!self.sideways) return UISplitViewControllerSplitBehaviorOverlay;
  return UISplitViewControllerSplitBehaviorTile;  // on an 11-inch iPad that leaves 514 points for the last of three
}
- (UISplitViewControllerDisplayMode)simOne { return self.behavior == UISplitViewControllerSplitBehaviorOverlay ? UISplitViewControllerDisplayModeOneOverSecondary : UISplitViewControllerDisplayModeOneBesideSecondary; }
- (UISplitViewControllerDisplayMode)simTwo {
  UISplitViewControllerSplitBehavior b = self.behavior;
  return !self.three ? self.simOne : b == UISplitViewControllerSplitBehaviorOverlay ? UISplitViewControllerDisplayModeTwoOverSecondary : b == UISplitViewControllerSplitBehaviorTile ? UISplitViewControllerDisplayModeTwoBesideSecondary : UISplitViewControllerDisplayModeTwoDisplaceSecondary;
}
- (NSInteger)mode {
  UISplitViewControllerDisplayMode m = _chosen ?: _owner.preferredDisplayMode;
  if (m == UISplitViewControllerDisplayModeAutomatic) return self.sideways || _owner.preferredSplitBehavior == UISplitViewControllerSplitBehaviorTile ? self.simOne : UISplitViewControllerDisplayModeSecondaryOnly;
  if (!self.three && m > UISplitViewControllerDisplayModeOneOverSecondary) return self.simOne;
  return m;
}
- (void)setChosen:(NSInteger)m { [self setChosen:m animated:NO]; }
- (void)setChosen:(NSInteger)m animated:(BOOL)a {
  UISplitViewControllerDisplayMode was = self.mode;
  _chosen = m;
  if (self.mode == was) return;
  id<UISplitViewControllerDelegate> d = _owner.delegate;
  if ([d respondsToSelector:@selector(splitViewController:willChangeToDisplayMode:)]) [d splitViewController:_owner willChangeToDisplayMode:self.mode];
  [self simToggles];
  if (!a || !self.window) { [self simPlace]; return; }
  [UIView animateWithDuration:0.4 delay:0 usingSpringWithDamping:1 initialSpringVelocity:0 options:UIViewAnimationOptionBeginFromCurrentState | UIViewAnimationOptionAllowUserInteraction animations:^{ [self simPlace]; } completion:nil];
}
- (void)simDismiss { [self setChosen:self.behavior == UISplitViewControllerSplitBehaviorDisplace ? UISplitViewControllerDisplayModeOneBesideSecondary : UISplitViewControllerDisplayModeSecondaryOnly animated:YES]; }
/// The button in the bar: one more column, and from the last step back.
- (void)next {
  UISplitViewControllerDisplayMode m = self.mode;
  BOOL one = m == UISplitViewControllerDisplayModeOneBesideSecondary || m == UISplitViewControllerDisplayModeOneOverSecondary;
  if (m == UISplitViewControllerDisplayModeSecondaryOnly) m = self.simOne;
  else if (one) m = self.three ? self.simTwo : UISplitViewControllerDisplayModeSecondaryOnly;
  else m = m == UISplitViewControllerDisplayModeTwoOverSecondary ? UISplitViewControllerDisplayModeSecondaryOnly : self.simOne;
  [self setChosen:m animated:YES];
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
- (CGFloat)widthOf:(int)c {
  if (!_shown[@(c)]) return 0;
  UISplitViewController *o = _owner;
  CGFloat f = o.preferredPrimaryColumnWidthFraction, all = self.bounds.size.width;
  if (c == 0) return MIN(all, Width(o.preferredPrimaryColumnWidth != UISplitViewControllerAutomaticDimension || f == UISplitViewControllerAutomaticDimension ? o.preferredPrimaryColumnWidth : f * all, o.minimumPrimaryColumnWidth, o.maximumPrimaryColumnWidth, self.classic && self.sideways ? kSecond : kWidth));
  return MIN(all, Width(o.preferredSupplementaryColumnWidth, o.minimumSupplementaryColumnWidth, o.maximumSupplementaryColumnWidth, kSecond));
}
- (void)simPlace {
  CGFloat W = self.bounds.size.width, H = self.bounds.size.height, a = [self widthOf:0], b = [self widthOf:1], px = 1 / UIScreen.mainScreen.scale;
  BOOL first = [self shows:0], second = [self shows:1];
  UISplitViewControllerDisplayMode m = self.mode;
  BOOL over = m == UISplitViewControllerDisplayModeOneOverSecondary || m == UISplitViewControllerDisplayModeTwoOverSecondary, displaced = m == UISplitViewControllerDisplayModeTwoDisplaceSecondary;
  // Between columns beside each other is a line.
  CGFloat gap = over || SIMSystemVersion() >= 26 ? 0 : px, taken = (first ? a + gap : 0) + (second ? b + gap : 0), start = over ? 0 : taken, wide = over ? W : displaced ? W - b : W - taken;
  CGRect r[3] = {CGRectMake(first ? 0 : -a, 0, a, H), CGRectMake(second ? (first ? a + gap : 0) : -b, 0, b, H), CGRectMake(start, 0, MAX(wide, 0), H)};
  _dim.frame = CGRectMake(taken, 0, W, H);  // not behind the columns, whose material would show it
  _dim.alpha = (over && !self.classic) || displaced ? 1 : 0;
  _dim.hidden = self.classic && !over;
  UIViewController *last = _shown[@2];
  BOOL narrow = wide < kRegular;
  if (last && narrow != ([_owner overrideTraitCollectionForChildViewController:last].horizontalSizeClass == UIUserInterfaceSizeClassCompact)) [_owner setOverrideTraitCollection:narrow ? [UITraitCollection traitCollectionWithHorizontalSizeClass:UIUserInterfaceSizeClassCompact] : nil forChildViewController:last];
  for (int c = 0; c < 3; c++) {
    CGRect f = r[c];
    if (self.simRTL) f.origin.x = W - CGRectGetMaxX(f);
    _holders[c].frame = f;
    _holders[c].accessibilityElementsHidden = ![self shows:c];
    _holders[c].floats = c < 2 && over && !self.classic && SIMSystemVersion() < 26;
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
/// The first column that shows has the button in its bar, but not one that lies over the page. There a touch beside it closes it,
/// and the second column has a button back to the first.
- (void)simToggles {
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
    if (has != (bar.simToggle != nil)) bar.simToggle = has ? ^{ [me next]; } : nil;
  }
}
@end
