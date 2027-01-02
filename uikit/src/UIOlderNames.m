// Layout regions, and what apps used before UserNotifications and UIAlertController.
#import "UIKitPrivate.h"

const UIFloatRange UIFloatRangeZero = {0, 0}, UIFloatRangeInfinite = {-INFINITY, INFINITY};
BOOL UIFloatRangeIsInfinite(UIFloatRange r) { return r.minimum == -INFINITY && r.maximum == INFINITY; }

@implementation UIViewLayoutRegion { @package int _kind; NSUInteger _edge; CGFloat _extent; BOOL _directional; }
static UIViewLayoutRegion *LayoutRegion(int kind) { UIViewLayoutRegion *r = [UIViewLayoutRegion new]; r->_kind = kind; return r; }
+ (instancetype)safeAreaLayoutRegionWithCornerAdaptation:(UIViewLayoutRegionAdaptivityAxis)a { return LayoutRegion(0); }
+ (instancetype)marginsLayoutRegionWithCornerAdaptation:(UIViewLayoutRegionAdaptivityAxis)a { return LayoutRegion(1); }
+ (instancetype)readableContentLayoutRegionWithCornerAdaptation:(UIViewLayoutRegionAdaptivityAxis)a { return LayoutRegion(2); }
static UIViewLayoutRegion *BarRegion(NSUInteger edge, CGFloat extent, BOOL directional) {
  UIViewLayoutRegion *r = LayoutRegion(3);
  r->_edge = edge; r->_extent = extent; r->_directional = directional;
  return r;
}
+ (instancetype)layoutRegionForBarOnEdge:(UIRectEdge)e extent:(CGFloat)x { return BarRegion(e, x, NO); }
+ (instancetype)layoutRegionForBarOnEdge:(UIRectEdge)e { return BarRegion(e, 44, NO); }
+ (instancetype)layoutRegionForBarOnDirectionalEdge:(NSDirectionalRectEdge)e extent:(CGFloat)x { return BarRegion(e, x, YES); }
+ (instancetype)layoutRegionForBarOnDirectionalEdge:(NSDirectionalRectEdge)e { return BarRegion(e, 44, YES); }
- (id)copyWithZone:(NSZone *)z { return self; }
- (BOOL)isEqual:(UIViewLayoutRegion *)o { return [o isKindOfClass:[UIViewLayoutRegion class]] && o->_kind == _kind && o->_edge == _edge && o->_extent == _extent && o->_directional == _directional; }
- (NSUInteger)hash { return _kind + 4 * _edge; }
// The edge as left or right, in this view's direction.
- (UIRectEdge)simEdgeIn:(UIView *)v {
  if (!_directional || !(_edge & (NSDirectionalRectEdgeLeading | NSDirectionalRectEdgeTrailing))) return _edge == NSDirectionalRectEdgeBottom ? UIRectEdgeBottom : (UIRectEdge)_edge;
  BOOL turned = v.effectiveUserInterfaceLayoutDirection == UIUserInterfaceLayoutDirectionRightToLeft;
  return ((_edge & NSDirectionalRectEdgeLeading) != 0) != turned ? UIRectEdgeLeft : UIRectEdgeRight;
}
@end
@implementation UIView (UIViewLayoutRegion)
// A bar's guide hangs on the safe area's, so it follows when that changes.
- (UILayoutGuide *)simBarGuide:(UIViewLayoutRegion *)r {
  static char key;
  NSMutableDictionary *all = objc_getAssociatedObject(self, &key);
  if (!all) objc_setAssociatedObject(self, &key, all = [NSMutableDictionary new], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
  UILayoutGuide *g = all[r], *safe = self.safeAreaLayoutGuide;
  if (g) return g;
  all[r] = g = [UILayoutGuide new];
  [self addLayoutGuide:g];
  UIRectEdge e = [r simEdgeIn:self];
  BOOL side = e == UIRectEdgeLeft || e == UIRectEdgeRight;
  NSMutableArray *c = [NSMutableArray array];
  if (side) {
    [c addObjectsFromArray:@[[g.topAnchor constraintEqualToAnchor:safe.topAnchor], [g.bottomAnchor constraintEqualToAnchor:safe.bottomAnchor], [g.widthAnchor constraintEqualToConstant:r->_extent]]];
    UIEdgeInsets i = [self edgeInsetsForLayoutRegion:r];
    [c addObject:e == UIRectEdgeLeft ? [g.leftAnchor constraintEqualToAnchor:self.leftAnchor constant:i.left] : [g.rightAnchor constraintEqualToAnchor:self.rightAnchor constant:-i.right]];
  } else {
    [c addObjectsFromArray:@[[g.leftAnchor constraintEqualToAnchor:safe.leftAnchor], [g.rightAnchor constraintEqualToAnchor:safe.rightAnchor], [g.heightAnchor constraintEqualToConstant:r->_extent]]];
    [c addObject:e == UIRectEdgeTop ? [g.topAnchor constraintEqualToAnchor:safe.topAnchor] : [g.bottomAnchor constraintEqualToAnchor:safe.bottomAnchor]];
  }
  [NSLayoutConstraint activateConstraints:c];
  return g;
}
- (UILayoutGuide *)layoutGuideForLayoutRegion:(UIViewLayoutRegion *)r { return r->_kind == 3 ? [self simBarGuide:r] : r->_kind == 0 ? self.safeAreaLayoutGuide : r->_kind == 1 ? self.layoutMarginsGuide : self.readableContentGuide; }
- (UIEdgeInsets)edgeInsetsForLayoutRegion:(UIViewLayoutRegion *)r {
  if (r->_kind == 0) return self.safeAreaInsets;
  if (r->_kind == 3) {
    UIEdgeInsets s = self.safeAreaInsets;
    CGSize z = self.bounds.size;
    CGFloat x = r->_extent;
    switch ([r simEdgeIn:self]) {
      case UIRectEdgeTop: s.bottom = z.height - s.top - x; break;
      case UIRectEdgeLeft: if (s.left >= x) s.left = (s.left - x) / 2; s.right = z.width - s.left - x; break;
      case UIRectEdgeRight: if (s.right >= x) s.right = (s.right - x) / 2; s.left = z.width - s.right - x; break;
      default: s.top = z.height - s.bottom - x; break;
    }
    return s;
  }
  UIEdgeInsets i = self.simEffectiveMargins;
  CGFloat more = r->_kind == 2 ? MAX(0, (self.bounds.size.width - i.left - i.right - SIMReadableWidth()) / 2) : 0;
  return UIEdgeInsetsMake(i.top, i.left + more, i.bottom, i.right + more);
}
- (NSDirectionalEdgeInsets)directionalEdgeInsetsForLayoutRegion:(UIViewLayoutRegion *)r {
  UIEdgeInsets i = [self edgeInsetsForLayoutRegion:r];
  BOOL turned = self.effectiveUserInterfaceLayoutDirection == UIUserInterfaceLayoutDirectionRightToLeft;
  return NSDirectionalEdgeInsetsMake(i.top, turned ? i.right : i.left, i.bottom, turned ? i.left : i.right);
}
@end

#pragma mark Notification settings
@interface UIUserNotificationAction () { @package NSString *_identifier, *_title; UIUserNotificationActivationMode _activationMode; BOOL _authenticationRequired, _destructive; }
@end
@implementation UIUserNotificationAction
- (id)simCopyAs:(Class)c {
  UIUserNotificationAction *a = [c new];
  a->_identifier = _identifier; a->_title = _title; a->_activationMode = _activationMode; a->_authenticationRequired = _authenticationRequired; a->_destructive = _destructive;
  return a;
}
- (id)copyWithZone:(NSZone *)z { return [self simCopyAs:[UIUserNotificationAction class]]; }
- (id)mutableCopyWithZone:(NSZone *)z { return [self simCopyAs:[UIMutableUserNotificationAction class]]; }
@end
@implementation UIMutableUserNotificationAction
@dynamic identifier, title, activationMode, authenticationRequired, destructive;
- (void)setIdentifier:(NSString *)i { _identifier = [i copy]; }
- (void)setTitle:(NSString *)t { _title = [t copy]; }
- (void)setActivationMode:(UIUserNotificationActivationMode)m { _activationMode = m; }
- (void)setAuthenticationRequired:(BOOL)r { _authenticationRequired = r; }
- (void)setDestructive:(BOOL)d { _destructive = d; }
@end
@interface UIUserNotificationCategory () { @package NSString *_identifier; NSDictionary<NSNumber *, NSArray *> *_actions; }
@end
@implementation UIUserNotificationCategory
- (NSArray *)actionsForContext:(UIUserNotificationActionContext)c { return _actions[@(c)]; }
- (id)simCopyAs:(Class)k { UIUserNotificationCategory *c = [k new]; c->_identifier = _identifier; c->_actions = _actions; return c; }
- (id)copyWithZone:(NSZone *)z { return [self simCopyAs:[UIUserNotificationCategory class]]; }
- (id)mutableCopyWithZone:(NSZone *)z { return [self simCopyAs:[UIMutableUserNotificationCategory class]]; }
@end
@implementation UIMutableUserNotificationCategory
@dynamic identifier;
- (void)setIdentifier:(NSString *)i { _identifier = [i copy]; }
- (void)setActions:(NSArray *)a forContext:(UIUserNotificationActionContext)c {
  NSMutableDictionary *d = [NSMutableDictionary dictionaryWithDictionary:_actions ?: @{}];
  if (a) d[@(c)] = [[NSArray alloc] initWithArray:a copyItems:YES]; else [d removeObjectForKey:@(c)];
  _actions = d;
}
@end
@implementation UIUserNotificationSettings
+ (instancetype)settingsForTypes:(UIUserNotificationType)t categories:(NSSet *)c { UIUserNotificationSettings *s = [self new]; s->_types = t; s->_categories = [c copy]; return s; }
@end
@implementation UIApplication (UIUserNotificationSettings)
static UIUserNotificationSettings *gSettings;
- (UIUserNotificationSettings *)currentUserNotificationSettings { return gSettings ?: [UIUserNotificationSettings settingsForTypes:UIUserNotificationTypeNone categories:nil]; }
- (void)registerForRemoteNotificationTypes:(UIRemoteNotificationType)types { [self registerForRemoteNotifications]; }
- (void)registerUserNotificationSettings:(UIUserNotificationSettings *)s {
  gSettings = s;
  dispatch_async(dispatch_get_main_queue(), ^{
    id<UIApplicationDelegate> d = self.delegate;
    if ([d respondsToSelector:@selector(application:didRegisterUserNotificationSettings:)]) [d application:self didRegisterUserNotificationSettings:s];
  });
}
@end

#pragma mark Action sheets
@implementation UIActionSheet { NSMutableArray<NSString *> *_buttons; UIAlertController *_shown; NSInteger _firstOther; }
- (instancetype)initWithFrame:(CGRect)f {
  if ((self = [super initWithFrame:f])) { _buttons = [NSMutableArray new]; _cancelButtonIndex = _destructiveButtonIndex = _firstOther = -1; _title = @""; }
  return self;
}
- (instancetype)initWithTitle:(NSString *)t delegate:(id<UIActionSheetDelegate>)d cancelButtonTitle:(NSString *)c destructiveButtonTitle:(NSString *)r otherButtonTitles:(NSString *)o, ... {
  if ((self = [self initWithFrame:CGRectZero])) {
    _title = [t copy] ?: @""; _delegate = d;
    if (r) _destructiveButtonIndex = [self addButtonWithTitle:r];
    if (o) _firstOther = (NSInteger)_buttons.count;
    va_list list;
    va_start(list, o);
    for (NSString *b = o; b; b = va_arg(list, NSString *)) [self addButtonWithTitle:b];
    va_end(list);
    if (c) _cancelButtonIndex = [self addButtonWithTitle:c];
  }
  return self;
}
- (NSInteger)addButtonWithTitle:(NSString *)t { [_buttons addObject:t ?: @""]; return (NSInteger)_buttons.count - 1; }
- (NSString *)buttonTitleAtIndex:(NSInteger)i { return i >= 0 && i < (NSInteger)_buttons.count ? _buttons[(NSUInteger)i] : nil; }
- (NSInteger)numberOfButtons { return (NSInteger)_buttons.count; }
- (NSInteger)firstOtherButtonIndex { return _firstOther; }
- (BOOL)isVisible { return _shown != nil; }
- (void)showInView:(UIView *)v { [self showFromRect:CGRectNull inView:v animated:YES]; }
- (void)showFromToolbar:(UIToolbar *)bar { [self showInView:bar]; }
- (void)showFromTabBar:(UITabBar *)bar { [self showInView:bar]; }
- (void)showFromBarButtonItem:(UIBarButtonItem *)item animated:(BOOL)a { [self simShowFrom:item rect:CGRectNull view:nil animated:a]; }
- (void)showFromRect:(CGRect)r inView:(UIView *)v animated:(BOOL)animated { [self simShowFrom:nil rect:r view:v animated:animated]; }
- (void)simShowFrom:(UIBarButtonItem *)item rect:(CGRect)r view:(UIView *)v animated:(BOOL)animated {
  UIViewController *top = v.window.rootViewController ?: UIApplication.sharedApplication.keyWindow.rootViewController;  // the window of a bar above the keyboard has none
  while (top.presentedViewController) top = top.presentedViewController;
  if (!top || _shown) return;
  UIAlertController *a = [UIAlertController alertControllerWithTitle:_title.length ? _title : nil message:nil preferredStyle:UIAlertControllerStyleActionSheet];
  [_buttons enumerateObjectsUsingBlock:^(NSString *t, NSUInteger i, BOOL *stop) {
    UIAlertActionStyle style = (NSInteger)i == self->_cancelButtonIndex ? UIAlertActionStyleCancel : (NSInteger)i == self->_destructiveButtonIndex ? UIAlertActionStyleDestructive : UIAlertActionStyleDefault;
    [a addAction:[UIAlertAction actionWithTitle:t style:style handler:^(UIAlertAction *x) { [self simClicked:(NSInteger)i]; }]];  // holds the sheet while it is up
  }];
  if (item) a.popoverPresentationController.barButtonItem = item; else a.popoverPresentationController.sourceView = v;
  if (!CGRectIsNull(r)) a.popoverPresentationController.sourceRect = r;
  _shown = a;
  id<UIActionSheetDelegate> d = _delegate;
  if ([d respondsToSelector:@selector(willPresentActionSheet:)]) [d willPresentActionSheet:self];
  [top presentViewController:a animated:animated completion:^{ if ([d respondsToSelector:@selector(didPresentActionSheet:)]) [d didPresentActionSheet:self]; }];
}
- (void)simClicked:(NSInteger)i {
  id<UIActionSheetDelegate> d = _delegate;
  if ([d respondsToSelector:@selector(actionSheet:clickedButtonAtIndex:)]) [d actionSheet:self clickedButtonAtIndex:i];
  [self simGone:i];
}
- (void)simGone:(NSInteger)i {
  _shown = nil;
  id<UIActionSheetDelegate> d = _delegate;
  if ([d respondsToSelector:@selector(actionSheet:willDismissWithButtonIndex:)]) [d actionSheet:self willDismissWithButtonIndex:i];
  if ([d respondsToSelector:@selector(actionSheet:didDismissWithButtonIndex:)]) [d actionSheet:self didDismissWithButtonIndex:i];
}
- (void)dismissWithClickedButtonIndex:(NSInteger)i animated:(BOOL)a {
  if (!_shown) return;
  [_shown.presentingViewController dismissViewControllerAnimated:a completion:nil];
  [self simGone:i];
}
@end
