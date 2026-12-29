#import "UIKitPrivate.h"

@implementation UIViewController { UIView *_view; NSMutableArray<UIViewController *> *_children; }
- (instancetype)init { if ((self = [super init])) _children = [NSMutableArray new]; return self; }
- (UIView *)view { [self loadViewIfNeeded]; return _view; }
- (void)setView:(UIView *)v {
  _view.simViewController = nil;
  _view = v;
  v.simViewController = self;
  if (_overrideUserInterfaceStyle) [v simUpdateTraits];
  v.layoutMargins = UIEdgeInsetsMake(0, 16, 0, 16);  // the system minimum on iPhone; the safe area is added to it
}
- (UIView *)viewIfLoaded { return _view; }
- (BOOL)isViewLoaded { return _view != nil; }
- (void)loadView { self.view = [[UIView alloc] initWithFrame:UIScreen.mainScreen.bounds]; }
- (void)loadViewIfNeeded {
  if (_view) return;
  [self loadView];
  if (!_view) [NSException raise:NSInternalInconsistencyException format:@"-[%@ loadView] didn't set a view", NSStringFromClass([self class])];
  [self viewDidLoad];
}
- (void)viewDidLoad {}
- (void)viewWillAppear:(BOOL)a {}
- (void)viewDidAppear:(BOOL)a {}
- (void)viewWillDisappear:(BOOL)a {}
- (void)viewDidDisappear:(BOOL)a {}
- (void)viewWillLayoutSubviews {}
- (void)viewDidLayoutSubviews {}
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
  return [UITraitCollection traitCollectionWithUserInterfaceStyle:_overrideUserInterfaceStyle ?: SIMSystemStyle()];
}
- (void)traitCollectionDidChange:(UITraitCollection *)old {}
- (void)setOverrideUserInterfaceStyle:(UIUserInterfaceStyle)s { _overrideUserInterfaceStyle = s; [_view simUpdateTraits]; }
- (NSArray *)childViewControllers { return [_children copy]; }
- (void)addChildViewController:(UIViewController *)c {
  [c.parentViewController removeFromParentViewController];
  [c willMoveToParentViewController:self];
  [_children addObject:c];
  c->_parentViewController = self;
}
- (void)removeFromParentViewController {
  UIViewController *p = _parentViewController, *me = self;
  if (!p) return;
  me->_parentViewController = nil;
  [p->_children removeObjectIdenticalTo:me];
  [me didMoveToParentViewController:nil];
}
- (void)willMoveToParentViewController:(UIViewController *)p {}
- (void)didMoveToParentViewController:(UIViewController *)p {}
- (UIResponder *)nextResponder { return _view.superview; }
@end
