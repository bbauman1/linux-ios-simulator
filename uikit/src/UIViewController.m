#import "UIKitPrivate.h"
#import "SIMNib.h"

typedef NS_ENUM(int, Appearance) { Gone, Appearing, Shown, Disappearing };
@implementation UIViewController { UIView *_view; NSMutableArray<UIViewController *> *_children; Appearance _appearance; BOOL _animated, _tellAppearing, _byHand; UIBarButtonItem *_editItem; }
SIM_FOCUS(self.viewIfLoaded ? @[ self.viewIfLoaded ] : @[])
- (void)setEditing:(BOOL)e { [self setEditing:e animated:NO]; }
- (void)setEditing:(BOOL)e animated:(BOOL)a {
  _editing = e;
  _editItem.title = e ? @"Done" : @"Edit";
  _editItem.style = e ? UIBarButtonItemStyleDone : UIBarButtonItemStylePlain;
}
- (UIBarButtonItem *)editButtonItem {
  if (!_editItem) {
    _editItem = [[UIBarButtonItem alloc] initWithTitle:_editing ? @"Done" : @"Edit" style:_editing ? UIBarButtonItemStyleDone : UIBarButtonItemStylePlain target:self action:@selector(simToggleEditing)];
    _editItem.accessibilityIdentifier = @"Edit";
  }
  return _editItem;
}
- (void)simToggleEditing { [self setEditing:!self.editing animated:YES]; }
- (void)simBeginAppear:(BOOL)a {
  BOOL told = _appearance == Appearing || _appearance == Shown;
  if (told && !_byHand) return;
  if (!told) {
    _appearance = Appearing; _animated = a; _tellAppearing = YES; _byHand = NO;
    [self viewWillAppear:a];
  }
  for (UIViewController *c in [self simForwarded]) if ([c.viewIfLoaded isDescendantOfView:_view]) [c simBeginAppear:a];
  SIMAfterLayout(^{ [self simIsAppearing]; });  // when nothing in it needs a new layout
}
// Children that hear of appearing and disappearing through this controller.
- (NSArray<UIViewController *> *)simForwarded {
  if (!_children.count || !self.shouldAutomaticallyForwardAppearanceMethods) return nil;
  NSMutableArray *all = [NSMutableArray new];
  for (UIViewController *c in _children) if (!c.simInTransition) [all addObject:c];
  return all;
}
- (void)simIsAppearing {
  if (!_tellAppearing || _appearance != Appearing || !_view.window) return;
  _tellAppearing = NO;
  [self viewIsAppearing:_animated];
}
- (void)simWillLayout { [self simIsAppearing]; }
- (void)simClearMoves { _beingPresented = _beingDismissed = _movingToParentViewController = _movingFromParentViewController = NO; }
- (void)simEndAppear {
  if (_appearance == Appearing || (_appearance == Shown && _byHand)) {
    if (_appearance == Appearing) { [self simIsAppearing]; _appearance = Shown; [self viewDidAppear:_animated]; }
    _byHand = NO;
    for (UIViewController *c in [self simForwarded]) if ([c.viewIfLoaded isDescendantOfView:_view]) [c simEndAppear];
  }
  [self simClearMoves];
}
- (void)simBeginDisappear:(BOOL)a {
  if (_appearance == Disappearing || _appearance == Gone) return;
  _appearance = Disappearing; _animated = a;
  [self viewWillDisappear:a];
  for (UIViewController *c in [self simForwarded]) [c simBeginDisappear:a];
}
- (void)simEndDisappear { if (_appearance == Disappearing) { _appearance = Gone; [self viewDidDisappear:_animated]; for (UIViewController *c in [self simForwarded]) [c simEndDisappear]; } [self simClearMoves]; }
- (BOOL)shouldAutomaticallyForwardAppearanceMethods { return YES; }
- (void)beginAppearanceTransition:(BOOL)in animated:(BOOL)a { if (in) [self simBeginAppear:a]; else [self simBeginDisappear:a]; }
- (void)endAppearanceTransition { if (_appearance == Appearing) [self simEndAppear]; else [self simEndDisappear]; }
- (BOOL)disablesAutomaticKeyboardDismissal { return _modalPresentationStyle == UIModalPresentationFormSheet; }
- (UIViewController *)childViewControllerForStatusBarStyle { return nil; }
- (UIViewController *)childViewControllerForStatusBarHidden { return nil; }
- (UIViewController *)childViewControllerForHomeIndicatorAutoHidden { return nil; }
- (UIViewController *)childViewControllerForScreenEdgesDeferringSystemGestures { return nil; }
- (void)transitionFromViewController:(UIViewController *)from toViewController:(UIViewController *)to duration:(NSTimeInterval)d options:(UIViewAnimationOptions)o animations:(void (^)(void))animations completion:(void (^)(BOOL))done {
  if (from.parentViewController != self || to.parentViewController != self)
    [NSException raise:NSInvalidArgumentException format:@"%@ and %@ must both be children of %@", from, to, self];
  UIView *box = from.view.superview ?: self.view;
  BOOL seen = box.window && self.shouldAutomaticallyForwardAppearanceMethods;
  from.simInTransition = to.simInTransition = YES;
  if (seen) { [from simBeginDisappear:d > 0]; [to simBeginAppear:d > 0]; }
  void (^end)(BOOL) = ^(BOOL f) {
    [from.view removeFromSuperview];
    from.simInTransition = to.simInTransition = NO;
    if (seen) { [from simEndDisappear]; [to simEndAppear]; }
    if (done) done(f);
  };
  if ((o >> 20) & 7) {
    [UIView transitionWithView:box duration:d options:o animations:^{ [box addSubview:to.view]; from.view.hidden = YES; if (animations) animations(); }
                    completion:^(BOOL f) { from.view.hidden = NO; end(f); }];
    return;
  }
  [box addSubview:to.view];
  [UIView animateWithDuration:d delay:0 options:o animations:animations ?: ^{} completion:end];
}
- (instancetype)init { return [self initWithNibName:nil bundle:nil]; }
- (instancetype)initWithNibName:(NSString *)n bundle:(NSBundle *)b {
  if ((self = [super init])) { _children = [NSMutableArray new]; _modalPresentationStyle = UIModalPresentationAutomatic; _nibName = [n copy]; _nibBundle = b; }
  return self;
}
- (instancetype)initWithCoder:(NSCoder *)coder {
  SEL s = @selector(initWithNibName:bundle:);
  self = ((id(*)(id, SEL, id, id))SIMSystemMethod(self, s))(self, s, nil, nil);
  if (self) SIMNibDecode(coder, self);
  return self;
}
- (void)encodeWithCoder:(NSCoder *)coder { [NSException raise:NSInvalidArgumentException format:@"%@ cannot be archived", [self class]]; }
- (void)showViewController:(UIViewController *)vc sender:(id)sender {
  for (UIViewController *p = _parentViewController; p; p = p.parentViewController)
    if ([p respondsToSelector:@selector(showViewController:sender:)] && [p isKindOfClass:[UINavigationController class]]) { [p showViewController:vc sender:sender]; return; }
  [self presentViewController:vc animated:YES completion:nil];
}
- (void)showDetailViewController:(UIViewController *)vc sender:(id)sender { [self showViewController:vc sender:sender]; }
- (UIView *)view { [self loadViewIfNeeded]; return _view; }
- (void)setView:(UIView *)v {
  UIView *old = _view, *parent = v && v != old && ![v isDescendantOfView:old] && ![old isDescendantOfView:v] ? old.superview : nil;
  old.simViewController = nil;
  _view = v;
  v.simViewController = self;
  if (parent) {  // on screen already: the new one takes its place
    v.frame = old.frame; v.autoresizingMask = old.autoresizingMask; v.simBarInsets = old.simBarInsets;
    [parent insertSubview:v aboveSubview:old];
    [old removeFromSuperview];
  }
  if (_overrideUserInterfaceStyle || SIMAnyOverrides) [v simUpdateTraits];
  v.layoutMargins = UIEdgeInsetsMake(0, 16, 0, 16);  // the system minimum on iPhone; the safe area is added to it
}
- (UIView *)viewIfLoaded { return _view; }
- (BOOL)isViewLoaded { return _view != nil; }
- (void)loadView { if (!SIMNibLoadView(self, _nibName, _nibBundle)) self.view = [[UIView alloc] initWithFrame:UIScreen.mainScreen.bounds]; }
- (void)loadViewIfNeeded {
  if (_view) return;
  [self loadView];
  if (!_view) [NSException raise:NSInternalInconsistencyException format:@"-[%@ loadView] didn't set a view", NSStringFromClass([self class])];
  if ([self methodForSelector:@selector(updateViewConstraints)] != [UIViewController instanceMethodForSelector:@selector(updateViewConstraints)]) [self.view setNeedsUpdateConstraints];
  [self viewDidLoad];
}
- (void)setTitle:(NSString *)t { _title = [t copy]; self.navigationItem.title = t; self.simTabItem.title = t; }
- (void)viewDidLoad {}
- (void)didReceiveMemoryWarning {}
// A container that says these itself is the one who tells: measured on iOS 27.2, UIKit then doesn't say them again when the view
// comes to the screen. (Measured for appearing; disappearing is taken to be the same.)
- (void)viewWillAppear:(BOOL)a { if (_appearance == Gone || _appearance == Disappearing) { _appearance = Appearing; _animated = a; _tellAppearing = _byHand = YES; } }
- (void)viewIsAppearing:(BOOL)a {}
- (void)viewDidAppear:(BOOL)a { if (_appearance != Shown) { _appearance = Shown; _byHand = YES; } }
- (void)viewWillDisappear:(BOOL)a { if (_appearance == Appearing || _appearance == Shown) { _appearance = Disappearing; _animated = a; } }
- (void)viewDidDisappear:(BOOL)a { _appearance = Gone; }
- (void)viewWillLayoutSubviews {}
- (void)viewDidLayoutSubviews {}
- (void)updateViewConstraints { [self.view updateConstraints]; }
- (void)preferredContentSizeDidChangeForChildContentContainer:(id<UIContentContainer>)c {}
- (void)viewWillTransitionToSize:(CGSize)s withTransitionCoordinator:(id<UIViewControllerTransitionCoordinator>)c { for (UIViewController *v in self.childViewControllers) [v viewWillTransitionToSize:s withTransitionCoordinator:c]; }
- (void)willTransitionToTraitCollection:(UITraitCollection *)t withTransitionCoordinator:(id<UIViewControllerTransitionCoordinator>)c { for (UIViewController *v in self.childViewControllers) [v willTransitionToTraitCollection:t withTransitionCoordinator:c]; }
- (void)viewSafeAreaInsetsDidChange {}
- (void)setAdditionalSafeAreaInsets:(UIEdgeInsets)i {
  if (UIEdgeInsetsEqualToEdgeInsets(i, _additionalSafeAreaInsets)) return;
  _additionalSafeAreaInsets = i;
  [self viewSafeAreaInsetsDidChange];
  [_view safeAreaInsetsDidChange];
  [_view setNeedsLayout];
}
- (UITraitCollection *)traitCollection {
  if (_view) return _view.traitCollection;
  UITraitCollection *t = [UITraitCollection simStyle:_overrideUserInterfaceStyle ?: SIMSystemStyle() elevated:NO];
  return SIMAnyOverrides ? [t simWith:SIMOverridesOf(self, NO).simValues] : t;
}
- (void)traitCollectionDidChange:(UITraitCollection *)old {}
- (void)simUpdateTraits { [_view simUpdateTraits]; }
- (void)setOverrideUserInterfaceStyle:(UIUserInterfaceStyle)s { _overrideUserInterfaceStyle = s; [_view simUpdateTraits]; }
- (NSArray *)childViewControllers { return [_children copy]; }
- (void)addChildViewController:(UIViewController *)c {
  [c.parentViewController removeFromParentViewController];
  [c willMoveToParentViewController:self];
  [_children addObject:c];
  c.movingToParentViewController = YES;
  c.movingFromParentViewController = NO;
  c->_parentViewController = self;
}
- (void)removeFromParentViewController {
  UIViewController *p = _parentViewController, *me = self;
  if (!p) return;
  me->_parentViewController = nil;
  me->_movingToParentViewController = NO;
  me->_movingFromParentViewController = _appearance != Gone;
  [p->_children removeObjectIdenticalTo:me];
  [me didMoveToParentViewController:nil];
}
- (void)willMoveToParentViewController:(UIViewController *)p {}
- (void)didMoveToParentViewController:(UIViewController *)p {}
- (UIResponder *)nextResponder { return _view.superview; }
@end
