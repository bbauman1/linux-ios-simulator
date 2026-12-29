#import "UIKitPrivate.h"

typedef NS_ENUM(int, Appearance) { Gone, Appearing, Shown, Disappearing };
@implementation UIViewController { UIView *_view; NSMutableArray<UIViewController *> *_children; Appearance _appearance; BOOL _animated; }
- (instancetype)initWithNibName:(NSString *)n bundle:(NSBundle *)b { return [self init]; }
- (void)simBeginAppear:(BOOL)a {
  if (_appearance == Appearing || _appearance == Shown) return;
  _appearance = Appearing; _animated = a;
  [self viewWillAppear:a];
}
- (void)simEndAppear { if (_appearance == Appearing) { _appearance = Shown; [self viewDidAppear:_animated]; } }
- (void)simBeginDisappear:(BOOL)a {
  if (_appearance == Disappearing || _appearance == Gone) return;
  _appearance = Disappearing; _animated = a;
  [self viewWillDisappear:a];
}
- (void)simEndDisappear { if (_appearance == Disappearing) { _appearance = Gone; [self viewDidDisappear:_animated]; } }
- (instancetype)init { if ((self = [super init])) { _children = [NSMutableArray new]; _modalPresentationStyle = UIModalPresentationAutomatic; } return self; }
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
- (void)setTitle:(NSString *)t { _title = [t copy]; self.navigationItem.title = t; }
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
