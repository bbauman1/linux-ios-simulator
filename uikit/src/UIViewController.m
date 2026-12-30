#import "UIKitPrivate.h"
#import "SIMNib.h"

typedef NS_ENUM(int, Appearance) { Gone, Appearing, Shown, Disappearing };
@implementation UIViewController { UIView *_view; NSMutableArray<UIViewController *> *_children; Appearance _appearance; BOOL _animated; UIBarButtonItem *_editItem; }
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
  _view.simViewController = nil;
  _view = v;
  v.simViewController = self;
  if (_overrideUserInterfaceStyle) [v simUpdateTraits];
  v.layoutMargins = UIEdgeInsetsMake(0, 16, 0, 16);  // the system minimum on iPhone; the safe area is added to it
}
- (UIView *)viewIfLoaded { return _view; }
- (BOOL)isViewLoaded { return _view != nil; }
- (void)loadView { if (!SIMNibLoadView(self, _nibName, _nibBundle)) self.view = [[UIView alloc] initWithFrame:UIScreen.mainScreen.bounds]; }
- (void)loadViewIfNeeded {
  if (_view) return;
  [self loadView];
  if (!_view) [NSException raise:NSInternalInconsistencyException format:@"-[%@ loadView] didn't set a view", NSStringFromClass([self class])];
  [self viewDidLoad];
}
- (void)setTitle:(NSString *)t { _title = [t copy]; self.navigationItem.title = t; self.simTabItem.title = t; }
- (void)viewDidLoad {}
- (void)viewWillAppear:(BOOL)a {}
- (void)viewDidAppear:(BOOL)a {}
- (void)viewWillDisappear:(BOOL)a {}
- (void)viewDidDisappear:(BOOL)a {}
- (void)viewWillLayoutSubviews {}
- (void)viewDidLayoutSubviews {}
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
