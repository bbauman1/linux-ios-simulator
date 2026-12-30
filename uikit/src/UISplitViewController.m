#import "UIKitPrivate.h"

const CGFloat UISplitViewControllerAutomaticDimension = -CGFLOAT_MAX;

@implementation UIViewController (UISplitViewController)
- (UISplitViewController *)splitViewController {
  UIViewController *c = self.parentViewController;
  while (c && ![c isKindOfClass:[UISplitViewController class]]) c = c.parentViewController;
  return (UISplitViewController *)c;
}
@end

@implementation UISplitViewController { NSMutableDictionary<NSNumber *, UIViewController *> *_columns; UIViewController *_shown; UINavigationController *_nav; UIBarButtonItem *_modeButton; }
- (instancetype)initWithNibName:(NSString *)n bundle:(NSBundle *)b { return self = [super initWithNibName:n bundle:b] ? [self simSetUp:UISplitViewControllerStyleUnspecified] : nil; }
- (instancetype)initWithStyle:(UISplitViewControllerStyle)s { return self = [super initWithNibName:nil bundle:nil] ? [self simSetUp:s] : nil; }
- (instancetype)simSetUp:(UISplitViewControllerStyle)s {
  _style = s;
  _columns = [NSMutableDictionary new];
  _presentsWithGesture = YES;
  _preferredPrimaryColumnWidthFraction = _preferredPrimaryColumnWidth = _minimumPrimaryColumnWidth = _maximumPrimaryColumnWidth = UISplitViewControllerAutomaticDimension;
  _preferredSupplementaryColumnWidth = _minimumSupplementaryColumnWidth = _maximumSupplementaryColumnWidth = UISplitViewControllerAutomaticDimension;
  return self;
}
- (BOOL)isCollapsed { return YES; }
- (UISplitViewControllerDisplayMode)displayMode { return _preferredDisplayMode ?: UISplitViewControllerDisplayModeSecondaryOnly; }
- (UIBarButtonItem *)displayModeButtonItem {
  if (!_modeButton) _modeButton = [[UIBarButtonItem alloc] initWithCustomView:[UIView new]];
  return _modeButton;
}
- (UISplitViewControllerSplitBehavior)splitBehavior { return _preferredSplitBehavior ?: UISplitViewControllerSplitBehaviorTile; }

#pragma mark Columns
- (UIViewController *)viewControllerForColumn:(UISplitViewControllerColumn)c { return _columns[@(c)]; }
- (void)setViewController:(UIViewController *)vc forColumn:(UISplitViewControllerColumn)c {
  BOOL showing = [self simShowing:c];
  _columns[@(c)] = vc;
  if (!self.isViewLoaded) return;
  // A new secondary page replaces the one on screen, and otherwise waits until it is shown
  if (showing || c == UISplitViewControllerColumnCompact || c == UISplitViewControllerColumnPrimary) [self simShowUpTo:showing ? c : [self simFirstColumn] animated:NO];
}
- (NSArray *)viewControllers {
  if (_shown && !_nav) return @[ _shown ];
  NSMutableArray *a = [NSMutableArray new];
  for (int c = 0; c < 3; c++) if (_columns[@(c)]) [a addObject:_columns[@(c)]];
  return a;
}
- (void)setViewControllers:(NSArray *)v {
  [_columns removeAllObjects];
  if (v.count) _columns[@(UISplitViewControllerColumnPrimary)] = v[0];
  if (v.count > 2) _columns[@(UISplitViewControllerColumnSupplementary)] = v[1];
  if (v.count > 1) _columns[@(UISplitViewControllerColumnSecondary)] = v.lastObject;
  if (self.isViewLoaded) [self simShowUpTo:[self simFirstColumn] animated:NO];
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
    _nav = [first isKindOfClass:[UINavigationController class]] ? (UINavigationController *)first : [[UINavigationController alloc] initWithRootViewController:first];
  NSMutableArray *pages = [NSMutableArray new];
  for (int c = 0; c <= (int)top && c < 3; c++) {
    UIViewController *v = _columns[@(c)];
    if (!v) continue;
    UIViewController *page = v == _nav ? _nav.viewControllers.firstObject : [self simPage:v];
    if (!page) continue;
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
  [self simShowUpTo:[self simFirstColumn] animated:NO];
  if ([_delegate respondsToSelector:@selector(splitViewControllerDidCollapse:)]) [_delegate splitViewControllerDidCollapse:self];
}
- (void)showColumn:(UISplitViewControllerColumn)c { if (self.isViewLoaded) [self simShowUpTo:c animated:YES]; }
- (void)hideColumn:(UISplitViewControllerColumn)c {
  if (self.isViewLoaded && c != UISplitViewControllerColumnPrimary && [self simShowing:c]) [self simShowUpTo:c == UISplitViewControllerColumnSecondary && _columns[@1] ? UISplitViewControllerColumnSupplementary : UISplitViewControllerColumnPrimary animated:YES];
}

#pragma mark Showing pages
- (void)showViewController:(UIViewController *)vc sender:(id)sender {
  if ([_delegate respondsToSelector:@selector(splitViewController:showViewController:sender:)] && [_delegate splitViewController:self showViewController:vc sender:sender]) return;
  if (_nav) [_nav pushViewController:[self simDetach:vc] animated:YES]; else [_shown showViewController:vc sender:sender];
}
- (void)showDetailViewController:(UIViewController *)vc sender:(id)sender {
  if ([_delegate respondsToSelector:@selector(splitViewController:showDetailViewController:sender:)] && [_delegate splitViewController:self showDetailViewController:vc sender:sender]) return;
  if (!_nav) { [_shown showDetailViewController:vc sender:sender]; return; }
  _columns[@(UISplitViewControllerColumnSecondary)] = vc;
  [_nav pushViewController:[self simDetach:vc] animated:YES];
}
- (UIViewController *)simDetach:(UIViewController *)vc {
  UIViewController *page = [self simPage:vc];
  if (page != vc && page.navigationController == vc) [(UINavigationController *)vc setViewControllers:@[]];
  return page;
}
- (UIViewController *)childViewControllerForStatusBarStyle { return _shown; }
@end
