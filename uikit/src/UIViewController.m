#import "UIKitPrivate.h"
#import <objc/runtime.h>
#import "SIMNib.h"

typedef NS_ENUM(int, Appearance) { Gone, Appearing, Shown, Disappearing };
@implementation UIViewController { UIView *_view; NSMutableArray<UIViewController *> *_children; Appearance _appearance; BOOL _editing, _animated, _tellAppearing, _ownMargins, _byHand; UIBarButtonItem *_editItem; }
SIM_FOCUS(self.viewIfLoaded ? @[ self.viewIfLoaded ] : @[])
- (BOOL)isEditing { return _editing; }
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
BOOL SIMAppearsQuietly;  // while a page only moves from a card into a sheet or back
- (void)simBeginAppear:(BOOL)a {
  BOOL told = _appearance == Appearing || _appearance == Shown;
  if (told && !_byHand) return;
  if (!told) {
    _appearance = Appearing; _animated = a; _tellAppearing = !SIMAppearsQuietly; _byHand = NO;
    if (!SIMAppearsQuietly) [self viewWillAppear:a];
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
  [self simTakeInput];
}
// As on iOS, a page that can be the first responder becomes it without asking, which is how a bar above the keyboard (inputAccessoryView)
// comes up with its page.
- (void)simTakeInput {
  if (!UIApplication.sharedApplication.simFirstResponder && _view.window && self.canBecomeFirstResponder) [self becomeFirstResponder];
}
- (void)simWillLayout { [self simIsAppearing]; }
- (void)simClearMoves { _beingPresented = _beingDismissed = _movingToParentViewController = _movingFromParentViewController = NO; }
- (void)simEndAppear {
  if (_appearance == Appearing || (_appearance == Shown && _byHand)) {
    if (_appearance == Appearing) { [self simIsAppearing]; _appearance = Shown; if (!SIMAppearsQuietly) { [self viewDidAppear:_animated]; [self simTakeInput]; } }
    _byHand = NO;
    for (UIViewController *c in [self simForwarded]) if ([c.viewIfLoaded isDescendantOfView:_view]) [c simEndAppear];
  }
  [self simClearMoves];
}
- (void)simBeginDisappear:(BOOL)a {
  if (_appearance == Disappearing || _appearance == Gone) return;
  _appearance = Disappearing; _animated = a;
  if (!SIMAppearsQuietly) {  // a page that only changes its place keeps the keyboard
    [self viewWillDisappear:a];
    if (self.isFirstResponder) [self resignFirstResponder];
    SIMDropBarOf(self);
  }
  for (UIViewController *c in [self simForwarded]) [c simBeginDisappear:a];
}
- (void)simEndDisappear { if (_appearance == Disappearing) { _appearance = Gone; if (!SIMAppearsQuietly) [self viewDidDisappear:_animated]; for (UIViewController *c in [self simForwarded]) [c simEndDisappear]; } [self simClearMoves]; }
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
  self = ((id(*)(id, SEL, id, id))SIMSystemMethod(self, s))(self, s, SIMNibCreationValue(coder, @"nibName"), nil);
  if (self) SIMNibDecode(coder, self);
  return self;
}
- (void)encodeWithCoder:(NSCoder *)coder { (void)coder; }  // for apps that override it; nothing of its own is written
- (void)showViewController:(UIViewController *)vc sender:(id)sender {
  UIViewController *p = [_parentViewController targetViewControllerForAction:_cmd sender:sender];
  if (p) { [p showViewController:vc sender:sender]; return; }
  [self presentViewController:vc animated:YES completion:nil];
}
- (UIViewController *)targetViewControllerForAction:(SEL)a sender:(id)sender {
  IMP plain = class_getMethodImplementation([UIViewController class], a);
  for (UIViewController *p = self; p; p = p.parentViewController)
    if ([p respondsToSelector:a] && (![UIViewController instancesRespondToSelector:a] || class_getMethodImplementation(object_getClass(p), a) != plain) && [p canPerformAction:a withSender:sender]) return p;
  return nil;
}
- (NSDirectionalEdgeInsets)systemMinimumLayoutMargins { CGFloat side = SIMIsPad() && self.traitCollection.horizontalSizeClass != UIUserInterfaceSizeClassCompact ? 20 : 16; return NSDirectionalEdgeInsetsMake(0, side, 0, side); }
- (BOOL)viewRespectsSystemMinimumLayoutMargins { return !_ownMargins; }
- (void)setViewRespectsSystemMinimumLayoutMargins:(BOOL)r { _ownMargins = !r; if (r && _view) _view.layoutMargins = _view.simOwnMargins; }
- (void)viewLayoutMarginsDidChange {}
- (void)showDetailViewController:(UIViewController *)vc sender:(id)sender {
  UISplitViewController *s = self.splitViewController;
  if (s && (!s.collapsed || s.simCarriesPages)) { [s showDetailViewController:vc sender:sender]; return; }
  [self showViewController:vc sender:sender];
}
- (UIView *)view { [self loadViewIfNeeded]; return _view; }
- (void)setView:(UIView *)v {
  UIView *old = _view, *parent = v && old && v != old && ![v isDescendantOfView:old] && ![old isDescendantOfView:v] ? old.superview : nil;
  old.simViewController = nil;
  _view = v;
  v.layoutMargins = UIEdgeInsetsMake(0, 16, 0, 16);  // the system minimum on iPhone; the safe area is added to it
  v.simViewController = self;
  if (parent) {  // on screen already: the new one takes its place
    v.frame = old.frame; v.autoresizingMask = old.autoresizingMask; v.simBarInsets = old.simBarInsets;
    [parent insertSubview:v aboveSubview:old];
    [old removeFromSuperview];
  }
  if (_overrideUserInterfaceStyle || SIMAnyOverrides) [v simUpdateTraits];
}
- (UIView *)viewIfLoaded { return _view; }
- (BOOL)isViewLoaded { return _view != nil; }
- (void)loadView { if (!SIMNibLoadView(self, _nibName, _nibBundle)) self.view = [[UIView alloc] initWithFrame:SIMWindowBounds()]; }
- (void)loadViewIfNeeded {
  if (_view) return;
  [self loadView];
  if (!_view) [NSException raise:NSInternalInconsistencyException format:@"-[%@ loadView] didn't set a view", NSStringFromClass([self class])];
  if ([self methodForSelector:@selector(updateViewConstraints)] != [UIViewController instanceMethodForSelector:@selector(updateViewConstraints)]) [self.view setNeedsUpdateConstraints];
  [self viewDidLoad];
}
- (void)setTitle:(NSString *)t { _title = [t copy]; self.navigationItem.title = t; self.simTabItem.title = t; }
- (void)viewWillUnload {}
- (void)viewDidUnload {}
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
// A page's container hears of the change, or whoever presents the page.
- (void)setPreferredContentSize:(CGSize)s {
  if (CGSizeEqualToSize(s, _preferredContentSize)) return;
  _preferredContentSize = s;
  if (self.parentViewController) [self.parentViewController preferredContentSizeDidChangeForChildContentContainer:self];
  else if (self.presentingViewController) [self.presentationController preferredContentSizeDidChangeForChildContentContainer:self];
}
- (void)viewWillTransitionToSize:(CGSize)s withTransitionCoordinator:(id<UIViewControllerTransitionCoordinator>)c { for (UIViewController *v in self.childViewControllers) [v viewWillTransitionToSize:s withTransitionCoordinator:c]; }
- (void)willTransitionToTraitCollection:(UITraitCollection *)t withTransitionCoordinator:(id<UIViewControllerTransitionCoordinator>)c { for (UIViewController *v in self.childViewControllers) [v willTransitionToTraitCollection:t withTransitionCoordinator:c]; }
- (void)viewSafeAreaInsetsDidChange {}
- (void)setAdditionalSafeAreaInsets:(UIEdgeInsets)i {
  if (UIEdgeInsetsEqualToEdgeInsets(i, _additionalSafeAreaInsets)) return;
  _additionalSafeAreaInsets = i;
  if (_view) [_view simSafeAreaChanged]; else [self viewSafeAreaInsetsDidChange];
}
- (UITraitCollection *)traitCollection {
  if (_view) return _view.traitCollection;
  UITraitCollection *t = [UITraitCollection simStyle:_overrideUserInterfaceStyle ?: SIMSystemStyle() elevated:NO];
  return SIMAnyOverrides ? [t simWith:SIMOverridesOf(self, NO).simValues] : t;
}
- (void)traitCollectionDidChange:(UITraitCollection *)old {}
- (void)simWidthClassChanged {}
- (void)simUpdateTraits { [_view simUpdateTraits]; }
- (void)setOverrideUserInterfaceStyle:(UIUserInterfaceStyle)s { _overrideUserInterfaceStyle = s; [_view simUpdateTraits]; [_view.superview simContentStyleChanged]; }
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

#pragma mark Names that apps use now and then
- (void)updateProperties {}
- (void)setNeedsUpdateProperties { [self.viewIfLoaded setNeedsUpdateProperties]; }
- (void)updatePropertiesIfNeeded { [self.viewIfLoaded updatePropertiesIfNeeded]; }
- (NSMutableArray<UIKeyCommand *> *)simAddedCommands:(BOOL)make {
  static char key;
  NSMutableArray *a = objc_getAssociatedObject(self, &key);
  if (!a && make) objc_setAssociatedObject(self, &key, a = [NSMutableArray new], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
  return a;
}
- (void)addKeyCommand:(UIKeyCommand *)c { [[self simAddedCommands:YES] addObject:c]; }
- (void)removeKeyCommand:(UIKeyCommand *)c { [[self simAddedCommands:NO] removeObject:c]; }
- (NSArray<UIKeyCommand *> *)keyCommands { return [[self simAddedCommands:NO] copy]; }
- (UIPresentationController *)activePresentationController {
  UIViewController *v = self;
  while (v.parentViewController) v = v.parentViewController;
  return v.presentingViewController ? v.presentationController : nil;
}
- (BOOL)prefersPointerLocked { return NO; }
- (UIViewController *)childViewControllerForPointerLock { return nil; }
- (void)setNeedsUpdateOfPrefersPointerLocked {}
- (BOOL)prefersInterfaceOrientationLocked { return NO; }
- (UIViewController *)childViewControllerForInterfaceOrientationLock { return nil; }
- (void)setNeedsUpdateOfPrefersInterfaceOrientationLocked {}
- (BOOL)restoresFocusAfterTransition { NSNumber *n = objc_getAssociatedObject(self, @selector(restoresFocusAfterTransition)); return n ? n.boolValue : YES; }
- (void)setRestoresFocusAfterTransition:(BOOL)v { objc_setAssociatedObject(self, @selector(restoresFocusAfterTransition), @(v), OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (BOOL)performsActionsWhilePresentingModally { NSNumber *n = objc_getAssociatedObject(self, @selector(performsActionsWhilePresentingModally)); return n ? n.boolValue : YES; }
- (void)setPerformsActionsWhilePresentingModally:(BOOL)v { objc_setAssociatedObject(self, @selector(performsActionsWhilePresentingModally), @(v), OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
static char kContentUnder;
- (UIRectEdge)simContentUnder { return [objc_getAssociatedObject(self, &kContentUnder) unsignedIntegerValue]; }
// From SwiftUI's hosting controllers, whose scroll views aren't UIKit's. The bars become solid over the content.
- (void)simShowContentUnder:(NSNumber *)edges {
  if (self.simContentUnder == edges.unsignedIntegerValue) return;
  objc_setAssociatedObject(self, &kContentUnder, edges, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
  [self.navigationController.viewIfLoaded setNeedsLayout];
  [self.tabBarController.viewIfLoaded setNeedsLayout];
}
- (void)setContentScrollView:(UIScrollView *)s { [self setContentScrollView:s forEdge:NSDirectionalRectEdgeAll]; }
- (void)setContentScrollView:(UIScrollView *)s forEdge:(NSDirectionalRectEdge)e {
  NSMutableDictionary *all = [objc_getAssociatedObject(self, @selector(contentScrollViewForEdge:)) mutableCopy] ?: [NSMutableDictionary new];
  for (NSUInteger bit = 1; bit < 16; bit <<= 1) if (e & bit) all[@(bit)] = s;
  objc_setAssociatedObject(self, @selector(contentScrollViewForEdge:), all, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
  // The bars follow it from now on.
  [self.navigationController.viewIfLoaded setNeedsLayout];
  [self.tabBarController.viewIfLoaded setNeedsLayout];
}
- (UIScrollView *)contentScrollViewForEdge:(NSDirectionalRectEdge)e {
  NSDictionary *all = objc_getAssociatedObject(self, @selector(contentScrollViewForEdge:));
  for (NSUInteger bit = 1; bit < 16; bit <<= 1) if (e & bit) return all[@(bit)];
  return nil;
}
- (CGSize)sizeForChildContentContainer:(id<UIContentContainer>)c withParentContainerSize:(CGSize)s { return s; }
- (void)systemLayoutFittingSizeDidChangeForChildContentContainer:(id<UIContentContainer>)c {}
- (void)dealloc {}  // its own, for apps that swap it
@end
