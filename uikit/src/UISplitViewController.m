#import "UIKitPrivate.h"
#import "SIMNib.h"

const CGFloat UISplitViewControllerAutomaticDimension = -CGFLOAT_MAX;

@implementation UIViewController (UISplitViewController)
- (UISplitViewController *)splitViewController {
  UIViewController *c = self.parentViewController;
  while (c && ![c isKindOfClass:[UISplitViewController class]]) c = c.parentViewController;
  return (UISplitViewController *)c;
}
@end

@implementation UISplitViewController { NSMutableDictionary<NSNumber *, UIViewController *> *_columns; UIViewController *_shown; UINavigationController *_nav; UIBarButtonItem *_modeButton; BOOL _inspects; SIMSplitColumns *_wide; NSMutableDictionary<NSNumber *, UINavigationController *> *_wraps; NSDictionary<NSNumber *, UIViewController *> *_was; }
- (instancetype)initWithNibName:(NSString *)n bundle:(NSBundle *)b { return self = [super initWithNibName:n bundle:b] ? [self simSetUp:UISplitViewControllerStyleUnspecified] : nil; }
- (instancetype)initWithCoder:(NSCoder *)c {
  if ((self = [super initWithCoder:c])) [self simSetUp:[SIMNibCreationValue(c, @"style") integerValue]];
  return self;
}
- (instancetype)initWithStyle:(UISplitViewControllerStyle)s { return self = [super initWithNibName:nil bundle:nil] ? [self simSetUp:s] : nil; }
- (instancetype)simSetUp:(UISplitViewControllerStyle)s {
  _style = s;
  _columns = [NSMutableDictionary new];
  _presentsWithGesture = YES;
  _preferredPrimaryColumnWidthFraction = _preferredPrimaryColumnWidth = _minimumPrimaryColumnWidth = _maximumPrimaryColumnWidth = UISplitViewControllerAutomaticDimension;
  _preferredSecondaryColumnWidth = _preferredSecondaryColumnWidthFraction = _minimumSecondaryColumnWidth = _preferredSupplementaryColumnWidthFraction = _preferredInspectorColumnWidthFraction = UISplitViewControllerAutomaticDimension;
  _preferredInspectorColumnWidth = _minimumInspectorColumnWidth = _maximumInspectorColumnWidth = UISplitViewControllerAutomaticDimension;
  _preferredSupplementaryColumnWidth = _minimumSupplementaryColumnWidth = _maximumSupplementaryColumnWidth = UISplitViewControllerAutomaticDimension;
  return self;
}
- (BOOL)isCollapsed { return self.isViewLoaded ? !_wide : self.traitCollection.horizontalSizeClass != UIUserInterfaceSizeClassRegular; }
- (void)setPreferredDisplayMode:(UISplitViewControllerDisplayMode)m {
  UISplitViewControllerDisplayMode was = _wide.mode;
  _preferredDisplayMode = m;
  if (_wide && _wide.chosen != m) [_wide setChosen:m from:was animated:NO];
}
- (UISplitViewControllerDisplayMode)displayMode { return _wide ? _wide.mode : _preferredDisplayMode ?: UISplitViewControllerDisplayModeSecondaryOnly; }
- (UIBarButtonItem *)displayModeButtonItem {
  if (!_modeButton) _modeButton = self.collapsed ? [[UIBarButtonItem alloc] initWithCustomView:[UIView new]] : [[UIBarButtonItem alloc] initWithImage:[UIImage systemImageNamed:_style == UISplitViewControllerStyleUnspecified ? @"chevron.backward" : @"sidebar.leading"] style:UIBarButtonItemStylePlain target:self action:@selector(simNextMode)];
  // In Apple's pictures of iOS 27.2 this button is there without an icon: the split view's own button does the work.
  if (SIMSystemVersion() >= 26 && !self.collapsed && _style == UISplitViewControllerStyleUnspecified) _modeButton.image = [[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(20, 20)] imageWithActions:^(UIGraphicsImageRendererContext *c) {}];
  return _modeButton;
}
- (void)simNextMode { [_wide next]; }
- (void)simWidthsChanged { [_wide setNeedsLayout]; }
#define WIDTH(name, Name) - (void)set##Name:(CGFloat)w { _##name = w; [self simWidthsChanged]; }
WIDTH(preferredPrimaryColumnWidthFraction, PreferredPrimaryColumnWidthFraction)
WIDTH(preferredPrimaryColumnWidth, PreferredPrimaryColumnWidth)
WIDTH(minimumPrimaryColumnWidth, MinimumPrimaryColumnWidth)
WIDTH(maximumPrimaryColumnWidth, MaximumPrimaryColumnWidth)
WIDTH(preferredSupplementaryColumnWidth, PreferredSupplementaryColumnWidth)
WIDTH(preferredSupplementaryColumnWidthFraction, PreferredSupplementaryColumnWidthFraction)
WIDTH(preferredInspectorColumnWidth, PreferredInspectorColumnWidth)
WIDTH(preferredInspectorColumnWidthFraction, PreferredInspectorColumnWidthFraction)
WIDTH(minimumInspectorColumnWidth, MinimumInspectorColumnWidth)
WIDTH(maximumInspectorColumnWidth, MaximumInspectorColumnWidth)
WIDTH(minimumSupplementaryColumnWidth, MinimumSupplementaryColumnWidth)
WIDTH(maximumSupplementaryColumnWidth, MaximumSupplementaryColumnWidth)
- (CGFloat)primaryColumnWidth { return [_wide widthOf:0]; }
- (CGFloat)supplementaryColumnWidth { return [_wide widthOf:1]; }
- (void)setPreferredSplitBehavior:(UISplitViewControllerSplitBehavior)b { _preferredSplitBehavior = b; [self simWidthsChanged]; }
- (UISplitViewControllerSplitBehavior)splitBehavior { return _wide ? _wide.behavior : _preferredSplitBehavior ?: UISplitViewControllerSplitBehaviorTile; }

#pragma mark Columns
- (UIViewController *)viewControllerForColumn:(UISplitViewControllerColumn)c { return _columns[@(c)]; }
// In a wide window every column has a navigation controller, also one that the app gave as a plain page.
- (UIViewController *)simColumn:(UIViewController *)vc {
  if (!vc || _style == UISplitViewControllerStyleUnspecified || [vc isKindOfClass:[UINavigationController class]]) return vc;
  if (vc.navigationController) return vc.navigationController;
  UINavigationController *n = [[UINavigationController alloc] initWithRootViewController:vc];
  objc_setAssociatedObject(n, @selector(simColumn:), @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
  return n;
}
- (void)simPutAll { for (int c = 0; c < 3; c++) [_wide put:[self simColumn:_columns[@(c)]] in:c]; }
// A plain page gets a navigation controller at once: apps set its delegate before anything shows. A narrow window shows the
// first column's, and the other pages move into it.
- (void)simWrap:(UISplitViewControllerColumn)c {
  UIViewController *v = _columns[@(c)];
  if (_style == UISplitViewControllerStyleUnspecified || c == UISplitViewControllerColumnCompact) return;
  if (!_wraps) _wraps = [NSMutableDictionary new];
  _wraps[@(c)] = v && ![v isKindOfClass:[UINavigationController class]] && !v.navigationController ? (id)[self simColumn:v] : nil;
}
// From a storyboard, which has three columns if it names a supplementary one.
- (void)simSetFromNib:(UIViewController *)vc column:(UISplitViewControllerColumn)c {
  if (c == UISplitViewControllerColumnSupplementary) _style = UISplitViewControllerStyleTripleColumn;
  _columns[@(c)] = vc;
  for (int i = 0; i < 3; i++) if (!_wraps[@(i)]) [self simWrap:i];
}
- (void)setViewController:(UIViewController *)vc forColumn:(UISplitViewControllerColumn)c {
  if (c == UISplitViewControllerColumnInspector) { [self simInspect:vc]; return; }
  BOOL showing = [self simShowing:c];
  _columns[@(c)] = vc;
  // The app may ask for the page's navigation controller before anything shows.
  // A plain page takes the place of the last one in the column's own navigation controller, whose settings stay.
  UINavigationController *own = _wide ? (id)[_wide simIn:c] : nil;
  if (vc && own && [objc_getAssociatedObject(own, @selector(simColumn:)) boolValue] && ![vc isKindOfClass:[UINavigationController class]] && !vc.navigationController) { [own setViewControllers:@[ vc ]]; return; }
  // Not on iOS 27: in Apple's pictures from an iPad a toolbar that an app shows this way right after setting its column is missing.
  if (!_wide && !self.collapsed && c != UISplitViewControllerColumnCompact && SIMSystemVersion() >= 26) return;
  if (!self.collapsed && c != UISplitViewControllerColumnCompact) { UIViewController *n = [self simColumn:vc]; if (_wide) [_wide put:n in:c]; else if (n) objc_setAssociatedObject(vc, @selector(simColumn:), n, OBJC_ASSOCIATION_RETAIN_NONATOMIC); return; }
  if (!self.isViewLoaded) [self simWrap:c];
  if (!self.isViewLoaded) return;
  // A new secondary page replaces the one on screen, and otherwise waits until it is shown
  if (showing || c == UISplitViewControllerColumnCompact || c == UISplitViewControllerColumnPrimary) [self simShowUpTo:showing ? c : [self simFirstColumn] animated:NO];
}
- (NSArray *)viewControllers {
  if (_shown && !_nav) return @[ _shown ];
  if (_wide) { NSMutableArray *a = [NSMutableArray new]; for (int c = 0; c < 3; c++) if ([_wide simIn:c]) [a addObject:[_wide simIn:c]]; return a; }
  // Collapsed, the classic style answers only with its first one.
  if (_style == UISplitViewControllerStyleUnspecified && self.simCarriesPages && _columns[@(UISplitViewControllerColumnPrimary)]) return @[ _columns[@(UISplitViewControllerColumnPrimary)] ];
  NSMutableArray *a = [NSMutableArray new];
  for (int c = 0; c < 3; c++) if (_columns[@(c)]) [a addObject:_columns[@(c)]];
  return a;
}
- (void)setViewControllers:(NSArray *)v {
  [_columns removeAllObjects];
  if (v.count) _columns[@(UISplitViewControllerColumnPrimary)] = v[0];
  if (v.count > 2) _columns[@(UISplitViewControllerColumnSupplementary)] = v[1];
  if (v.count > 1) _columns[@(UISplitViewControllerColumnSecondary)] = v.lastObject;
  if (_wide) [self simPutAll]; else if (self.isViewLoaded) [self simShowUpTo:[self simFirstColumn] animated:NO];
}
- (BOOL)simShowing:(UISplitViewControllerColumn)c {
  UIViewController *v = _columns[@(c)];
  if (!v || !_nav) return NO;
  return [_nav.viewControllers containsObject:[self simPage:v]];
}
// Which column is on top when the split view first shows. The delegate can change it.
- (UISplitViewControllerColumn)simFirstColumn {
  UIViewController *primary = _columns[@0], *secondary = _columns[@2];
  if (_style == UISplitViewControllerStyleUnspecified) {
    if (!primary || !secondary) return secondary ? UISplitViewControllerColumnSecondary : UISplitViewControllerColumnPrimary;
    BOOL handled = [_delegate respondsToSelector:@selector(splitViewController:collapseSecondaryViewController:ontoPrimaryViewController:)] &&
                   [_delegate splitViewController:self collapseSecondaryViewController:secondary ontoPrimaryViewController:primary];
    return handled ? UISplitViewControllerColumnPrimary : UISplitViewControllerColumnSecondary;
  }
  UISplitViewControllerColumn c = _columns[@(UISplitViewControllerColumnCompact)] ? UISplitViewControllerColumnCompact : secondary ? UISplitViewControllerColumnSecondary : UISplitViewControllerColumnPrimary;
  if (c != UISplitViewControllerColumnCompact && [_delegate respondsToSelector:@selector(splitViewController:topColumnForCollapsingToProposedTopColumn:)])
    c = [_delegate splitViewController:self topColumnForCollapsingToProposedTopColumn:c];
  return c;
}
// A column that is a navigation controller gives its first page to the common one.
- (UIViewController *)simPage:(UIViewController *)c {
  if (![c isKindOfClass:[UINavigationController class]]) return c;
  static char kPage;
  UIViewController *p = ((UINavigationController *)c).viewControllers.firstObject;
  if (p) objc_setAssociatedObject(c, &kPage, p, OBJC_ASSOCIATION_RETAIN);
  return p ?: objc_getAssociatedObject(c, &kPage) ?: c;
}
- (void)simShowUpTo:(UISplitViewControllerColumn)top animated:(BOOL)animated {
  UIViewController *compact = _columns[@(UISplitViewControllerColumnCompact)];
  if (compact) { _nav = nil; [self simPut:compact]; return; }
  // The first column's own navigation controller carries all of them, so its bar's settings stay
  UIViewController *first = _columns[@0] ?: _columns[@1] ?: _columns[@2];
  if (!first) { _nav = nil; [self simPut:nil]; return; }
  if (!_nav || (_nav != first && [first isKindOfClass:[UINavigationController class]]))
    _nav = [first isKindOfClass:[UINavigationController class]] ? (UINavigationController *)first : first.navigationController ?: [[UINavigationController alloc] initWithRootViewController:first];
  NSMutableArray *pages = [NSMutableArray new];
  for (int c = 0; c <= (int)top && c < 3; c++) {
    UIViewController *v = _columns[@(c)];
    if (!v) continue;
    UIViewController *page = v == _nav ? _nav.viewControllers.firstObject : [self simPage:v];
    if (!page) continue;
    UINavigationController *wrap = _wraps[@(c)];
    if (wrap && wrap != _nav && page.navigationController == wrap) [wrap setViewControllers:@[]];
    if (v != _nav && [v isKindOfClass:[UINavigationController class]] && page != v && page.navigationController == v) [(UINavigationController *)v setViewControllers:@[]];
    [pages addObject:page];
  }
  // An empty navigation controller in the first column gets its pages later
  if (!pages.count && first != _nav) [pages addObject:[self simPage:first]];
  if (pages.count) [_nav setViewControllers:pages animated:animated];
  [self simPut:_nav];
}
- (void)simPut:(UIViewController *)c {
  if (_shown == c) return;
  if (_shown) { [_shown willMoveToParentViewController:nil]; [_shown.view removeFromSuperview]; [_shown removeFromParentViewController]; }
  _shown = c;
  if (!c) return;
  [self addChildViewController:c];
  c.view.frame = self.view.bounds;
  c.view.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
  [self.view addSubview:c.view];
  [c didMoveToParentViewController:self];
}
- (void)viewDidLoad {
  [super viewDidLoad];
  if (self.traitCollection.horizontalSizeClass == UIUserInterfaceSizeClassRegular) {
    [self simMakeWide];
    [self simPutAll];
    if ([_delegate respondsToSelector:@selector(splitViewControllerDidExpand:)]) [_delegate splitViewControllerDidExpand:self];
    return;
  }
  [self simShowUpTo:[self simFirstColumn] animated:NO];
  if ([_delegate respondsToSelector:@selector(splitViewControllerDidCollapse:)]) [_delegate splitViewControllerDidCollapse:self];
}
- (void)simMakeWide {
  _wide = [[SIMSplitColumns alloc] initWithOwner:self];
  _wide.frame = self.view.bounds;
  _wide.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
  [self.view addSubview:_wide];
  // Before iOS 26 there was no such column.
  UIViewController *vc = SIMSystemVersion() >= 26 ? _columns[@(UISplitViewControllerColumnInspector)] : nil;
  if (vc.presentingViewController) { [vc.presentingViewController dismissViewControllerAnimated:NO completion:nil]; _inspects = YES; }
  if (vc) [_wide put:vc in:3];
  [_wide setInspects:vc && _inspects animated:NO];
}

#pragma mark While the window's width changes
- (void)simWidthClassChanged {
  BOOL wide = self.traitCollection.horizontalSizeClass == UIUserInterfaceSizeClassRegular;
  if (!self.viewIfLoaded || wide == (_wide != nil)) return;
  _modeButton.hidden = !wide;  // the pages have back buttons then
  if (wide) [self simExpand]; else [self simCollapse];
}
/// The pages of all columns up to the one that the delegate wants on top go into the first column's navigation controller.
- (void)simCollapse {
  UISplitViewControllerColumn top = [self simFirstColumn];
  NSMutableDictionary *was = [NSMutableDictionary new];
  for (int c = 0; c < 3; c++) {
    UIViewController *v = [_wide simIn:c];
    if (!v) continue;
    was[@(c)] = v;
    if ([v isKindOfClass:[UINavigationController class]]) { UINavigationBar *b = ((UINavigationController *)v).navigationBar; b.simToggle = nil; b.simToggleTitle = nil; b.simMargin = 0; b.simPanel = 0; }
    [self setOverrideTraitCollection:nil forChildViewController:v];
    [_wide put:nil in:c];
  }
  // As on iOS 27.2 with SwiftUI's, this column closes when the window gets narrow. As a sheet it would cover the page.
  UIViewController *side = [_wide simIn:3];
  if (side) { [self setOverrideTraitCollection:nil forChildViewController:side]; [_wide put:nil in:3]; side.view.autoresizingMask = UIViewAutoresizingNone; _inspects = NO; }
  [_wide removeFromSuperview];
  _wide = nil;
  _was = was;
  UIViewController *first = was[@0] ?: was[@1] ?: was[@2], *compact = _columns[@(UISplitViewControllerColumnCompact)];
  if (compact || !first) [self simPut:compact];
  else {
    NSMutableArray *pages = [NSMutableArray new];
    for (int c = 0; c <= (int)top && c < 3; c++) {
      UIViewController *v = was[@(c)];
      if (!v) continue;
      if (![v isKindOfClass:[UINavigationController class]]) { [pages addObject:v]; continue; }
      (void)[self simPage:v];  // remembers it, to find the column's part again
      [pages addObjectsFromArray:((UINavigationController *)v).viewControllers];
      if (v != first) [(UINavigationController *)v setViewControllers:@[]];
    }
    _nav = [first isKindOfClass:[UINavigationController class]] ? (id)first : [UINavigationController new];
    [_nav setViewControllers:pages];
    [self simPut:_nav];
  }
  if ([_delegate respondsToSelector:@selector(splitViewControllerDidCollapse:)]) [_delegate splitViewControllerDidCollapse:self];
}
/// Every column takes its pages back, with those that were pushed on top of them.
- (void)simExpand {
  NSMutableDictionary<NSNumber *, NSMutableArray *> *parts = [NSMutableDictionary new];
  NSArray *stack = _nav.viewControllers;
  int at = _columns[@0] ? 0 : _columns[@1] ? 1 : 2;
  for (UIViewController *page in stack) {
    for (int c = at + 1; c < 3; c++) if (_columns[@(c)] && (page == _columns[@(c)] || page == [self simPage:_columns[@(c)]])) at = c;
    if (!parts[@(at)]) parts[@(at)] = [NSMutableArray new];
    [parts[@(at)] addObject:page];
  }
  UINavigationController *nav = _nav;
  _nav = nil;
  [self simPut:nil];
  [nav setViewControllers:@[]];
  [self simMakeWide];
  for (int c = 0; c < 3; c++) {
    UIViewController *own = _columns[@(c)];
    if (!own) continue;
    UIViewController *v = _was[@(c)] ?: [own isKindOfClass:[UINavigationController class]] ? own : _wraps[@(c)];
    // Set to another page while the window was narrow.
    BOOL known = v == own || (parts[@(c)] && [v isKindOfClass:[UINavigationController class]]) || own.navigationController == v;
    if (!v || !known) v = [self simColumn:own];
    if (parts[@(c)] && [v isKindOfClass:[UINavigationController class]]) [(UINavigationController *)v setViewControllers:parts[@(c)]];
    [_wide put:v in:c];
  }
  _was = nil;
  if ([_delegate respondsToSelector:@selector(splitViewController:displayModeForExpandingToProposedDisplayMode:)]) _wide.chosen = [_delegate splitViewController:self displayModeForExpandingToProposedDisplayMode:_wide.mode];
  if ([_delegate respondsToSelector:@selector(splitViewControllerDidExpand:)]) [_delegate splitViewControllerDidExpand:self];
}
#pragma mark The column on the right
- (void)simInspect:(UIViewController *)vc {
  UIViewController *old = _columns[@(UISplitViewControllerColumnInspector)];
  if (old == vc) return;
  _columns[@(UISplitViewControllerColumnInspector)] = vc;
  if (!_wide && old.presentingViewController) [old.presentingViewController dismissViewControllerAnimated:NO completion:nil];
  [_wide put:vc in:3];
  if (!vc) { _inspects = NO; [_wide setInspects:NO animated:NO]; } else if (!_wide && _inspects) [self simInspectSheet:NO];
}
// In a narrow window it is a sheet over the pages.
- (void)simInspectSheet:(BOOL)a {
  UIViewController *vc = _columns[@(UISplitViewControllerColumnInspector)];
  if (vc && !vc.presentingViewController && self.viewIfLoaded.window) { [self presentViewController:vc animated:a completion:nil]; }
}
- (void)simShowInspector:(BOOL)on {
  UIViewController *vc = _columns[@(UISplitViewControllerColumnInspector)];
  if (!vc || on == [self isShowingColumn:UISplitViewControllerColumnInspector]) return;
  _inspects = on;
  [self simTellColumn:UISplitViewControllerColumnInspector shows:on did:NO];
  if (_wide) [_wide setInspects:on animated:YES];
  else if (on) [self simInspectSheet:YES];
  else [vc.presentingViewController dismissViewControllerAnimated:YES completion:nil];
  [self simTellColumn:UISplitViewControllerColumnInspector shows:on did:YES];
}
- (void)simTellColumn:(UISplitViewControllerColumn)c shows:(BOOL)on did:(BOOL)did {
  id<UISplitViewControllerDelegate> d = _delegate;
  if (on && !did && [d respondsToSelector:@selector(splitViewController:willShowColumn:)]) [d splitViewController:self willShowColumn:c];
  if (on && did && [d respondsToSelector:@selector(splitViewController:didShowColumn:)]) [d splitViewController:self didShowColumn:c];
  if (!on && !did && [d respondsToSelector:@selector(splitViewController:willHideColumn:)]) [d splitViewController:self willHideColumn:c];
  if (!on && did && [d respondsToSelector:@selector(splitViewController:didHideColumn:)]) [d splitViewController:self didHideColumn:c];
}
- (BOOL)isShowingColumn:(UISplitViewControllerColumn)c {
  if (c == UISplitViewControllerColumnInspector) { UIViewController *vc = _columns[@(c)]; return vc && (_wide ? _wide.inspects : self.collapsed ? vc.presentingViewController != nil : _inspects); }
  if (_wide) return _columns[@(c)] && [_wide shows:(int)c];
  if (_shown && !_nav) return _shown == _columns[@(c)];
  UIViewController *v = _columns[@(c)];  // only the page on top is seen
  return v && _nav && [_nav.viewControllers containsObject:[self simPage:v]] && ![self simShowingAbove:c];
}
- (BOOL)simShowingAbove:(UISplitViewControllerColumn)c {
  for (int up = (int)c + 1; up < 3; up++) if ([self simShowing:(UISplitViewControllerColumn)up]) return YES;
  return NO;
}
- (void)showColumn:(UISplitViewControllerColumn)c { if (c == UISplitViewControllerColumnInspector) [self simShowInspector:YES]; else if (_wide) [_wide show:(int)c]; else if (self.isViewLoaded) [self simShowUpTo:c animated:YES]; }
- (void)hideColumn:(UISplitViewControllerColumn)c {
  if (c == UISplitViewControllerColumnInspector) { [self simShowInspector:NO]; return; }
  if (_wide) { [_wide hide:(int)c]; return; }
  if (self.isViewLoaded && c != UISplitViewControllerColumnPrimary && [self simShowing:c]) [self simShowUpTo:c == UISplitViewControllerColumnSecondary && _columns[@1] ? UISplitViewControllerColumnSupplementary : UISplitViewControllerColumnPrimary animated:YES];
}

#pragma mark Showing pages
- (void)showViewController:(UIViewController *)vc sender:(id)sender {
  if ([_delegate respondsToSelector:@selector(splitViewController:showViewController:sender:)] && [_delegate splitViewController:self showViewController:vc sender:sender]) return;
  if (_wide) { [self setViewController:vc forColumn:UISplitViewControllerColumnPrimary]; return; }
  if (_nav) [_nav pushViewController:[self simDetach:vc] animated:YES]; else [_shown showViewController:vc sender:sender];
}
// Narrow, one navigation controller carries the pages of all columns.
- (BOOL)simCarriesPages { return !_wide && _nav; }
- (void)showDetailViewController:(UIViewController *)vc sender:(id)sender {
  if ([_delegate respondsToSelector:@selector(splitViewController:showDetailViewController:sender:)] && [_delegate splitViewController:self showDetailViewController:vc sender:sender]) return;
  if (_wide) { [self setViewController:vc forColumn:UISplitViewControllerColumnSecondary]; return; }
  if (!_nav) { [_shown showDetailViewController:vc sender:sender]; return; }
  _columns[@(UISplitViewControllerColumnSecondary)] = vc;
  [_nav pushViewController:[self simDetach:vc] animated:YES];
}
- (UIViewController *)simDetach:(UIViewController *)vc {
  UIViewController *page = [self simPage:vc];
  if (page != vc && page.navigationController == vc) [(UINavigationController *)vc setViewControllers:@[]];
  return page;
}
- (UIViewController *)childViewControllerForStatusBarStyle { return _wide ? [_wide simIn:2] : _shown; }
@end
