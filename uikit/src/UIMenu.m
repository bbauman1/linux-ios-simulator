#import "UIKitPrivate.h"

@implementation UIMenuElement { @protected NSString *_title; UIImage *_image; }
- (instancetype)init { if ((self = [super init])) _title = @""; return self; }
- (NSString *)title { return _title; }
- (UIImage *)image { return _image; }
- (id)copyWithZone:(NSZone *)z { return self; }
@end

@interface UIAction ()
@property(nonatomic, copy) UIActionHandler simHandler;
@property(nonatomic, weak) id sender;
@end
@implementation UIAction
@dynamic title, image;
+ (instancetype)actionWithHandler:(UIActionHandler)h { UIAction *a = [self new]; a.simHandler = h; return a; }
+ (instancetype)actionWithTitle:(NSString *)t image:(UIImage *)i identifier:(NSString *)n handler:(UIActionHandler)h {
  UIAction *a = [self actionWithHandler:h];
  a.title = t; a.image = i;
  if (n) a->_identifier = [n copy];
  return a;
}
- (instancetype)init { if ((self = [super init])) _identifier = NSUUID.UUID.UUIDString; return self; }
- (void)setTitle:(NSString *)t { _title = [t copy] ?: @""; }
- (void)setImage:(UIImage *)i { _image = i; }
- (id)copyWithZone:(NSZone *)z {
  UIAction *a = [UIAction actionWithTitle:self.title image:self.image identifier:_identifier handler:self.simHandler];
  a.attributes = _attributes; a.state = _state; a.subtitle = self.subtitle;
  return a;
}
- (void)simPerformFrom:(id)s { self.sender = s; if (self.simHandler) self.simHandler(self); }
@end

@implementation UIMenu
+ (instancetype)menuWithChildren:(NSArray *)c { return [self menuWithTitle:@"" image:nil identifier:nil options:0 children:c]; }
+ (instancetype)menuWithTitle:(NSString *)t children:(NSArray *)c { return [self menuWithTitle:t image:nil identifier:nil options:0 children:c]; }
+ (instancetype)menuWithTitle:(NSString *)t image:(UIImage *)i identifier:(NSString *)n options:(UIMenuOptions)o children:(NSArray *)c {
  UIMenu *m = [self new];
  m->_title = [t copy] ?: @""; m->_image = i; m->_identifier = [n copy] ?: NSUUID.UUID.UUIDString; m->_options = o; m->_children = [c copy];
  return m;
}
- (UIMenu *)menuByReplacingChildren:(NSArray *)c { return [UIMenu menuWithTitle:self.title image:self.image identifier:_identifier options:_options children:c]; }
- (NSArray<UIAction *> *)simActions {
  NSMutableArray *a = [NSMutableArray new];
  for (UIMenuElement *e in _children) {
    if ([e isKindOfClass:[UIMenu class]]) [a addObjectsFromArray:((UIMenu *)e).simActions];
    else if ([e isKindOfClass:[UIAction class]] && !(((UIAction *)e).attributes & UIMenuElementAttributesHidden)) [a addObject:e];
  }
  return a;
}
@end

#pragma mark On screen
// Laid out from general knowledge of iOS 18; no reference shows an open menu yet.

@interface _UIContextMenuCell : UIControl
@property(nonatomic) UILabel *label;
@property(nonatomic) UIImageView *check, *image;
@property(nonatomic) UIView *line;
@property(nonatomic) UIAction *action;
@end
@implementation _UIContextMenuCell
- (void)simStateChanged { [super simStateChanged]; self.backgroundColor = self.highlighted ? UIColor.systemFillColor : nil; }
- (void)layoutSubviews {
  [super layoutSubviews];
  CGSize b = self.bounds.size, s = _label.intrinsicContentSize;
  CGFloat k = UIScreen.mainScreen.scale, x = _check ? 32 : 16;
  _label.frame = CGRectMake(x, round((b.height - s.height) / 2 * k) / k, MAX(0, b.width - x - (_image ? 48 : 16)), s.height);
  _check.frame = CGRectMake(8, 0, 20, b.height);
  _image.frame = CGRectMake(b.width - 40, 0, 24, b.height);
  _line.frame = CGRectMake(0, b.height - 1 / k, b.width, 1 / k);
}
- (NSString *)simAccessibilityRole { return @"button"; }
- (BOOL)isAccessibilityElement { return YES; }
- (NSString *)accessibilityLabel { return _label.text; }
- (NSArray *)simAccessibilityChildren { return @[]; }
@end
@interface _UIContextMenuContainerView : UIView
@property(nonatomic) UIView *panel;
@property(nonatomic, weak) UIControl *source;
@property(nonatomic, copy) void (^chosen)(UIAction *);
@end
@implementation _UIContextMenuContainerView
- (void)touchesBegan:(NSSet *)t withEvent:(UIEvent *)e {}
- (void)touchesEnded:(NSSet *)t withEvent:(UIEvent *)e { [self close]; }
- (void)close {
  self.userInteractionEnabled = NO;
  [UIView animateWithDuration:0.2 animations:^{ self.panel.alpha = 0; self.panel.transform = CGAffineTransformMakeScale(0.3, 0.3); } completion:^(BOOL f) { [self removeFromSuperview]; }];
}
- (void)pick:(_UIContextMenuCell *)c {
  if (!(c.action.attributes & UIMenuElementAttributesKeepsMenuPresented)) [self close];
  if (_chosen) _chosen(c.action);
}
@end

void SIMShowMenu(UIMenu *menu, UIControl *from, void (^chosen)(UIAction *)) {
  UIWindow *w = from.window;
  NSArray<UIAction *> *as = menu.simActions;
  if (!w || !as.count) return;
  BOOL checks = NO;
  for (UIAction *a in as) checks |= a.state != UIMenuElementStateOff;
  _UIContextMenuContainerView *v = [[_UIContextMenuContainerView alloc] initWithFrame:w.bounds];
  v.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
  v.source = from; v.chosen = chosen;
  UIView *shade = [UIView new], *p = [UIView new];
  v.panel = shade;
  shade.layer.shadowOpacity = 0.2; shade.layer.shadowRadius = 32; shade.layer.shadowOffset = CGSizeMake(0, 8);
  p.backgroundColor = [UIColor.secondarySystemGroupedBackgroundColor colorWithAlphaComponent:0.92];
  sr_layer_set_number(p.layer.srLayer, SR_BACKDROP_BLUR_RADIUS, 20);
  p.layer.cornerRadius = 13; p.layer.cornerCurve = kCACornerCurveContinuous;
  p.clipsToBounds = YES;
  CGFloat y = 0, wide = 250;
  if (menu.title.length) {
    UILabel *t = [UILabel new];
    t.text = menu.title;
    t.font = [UIFont systemFontOfSize:12];
    t.textColor = UIColor.secondaryLabelColor;
    t.frame = CGRectMake(16, 8, wide - 32, 15);
    [p addSubview:t];
    y = 31;
  }
  for (UIAction *a in as) {
    _UIContextMenuCell *c = [_UIContextMenuCell new];
    BOOL off = a.attributes & UIMenuElementAttributesDisabled;
    UIColor *tint = off ? UIColor.tertiaryLabelColor : a.attributes & UIMenuElementAttributesDestructive ? UIColor.systemRedColor : UIColor.labelColor;
    c.action = a;
    c.label = [UILabel new];
    c.label.text = a.title;
    c.label.font = [UIFont preferredFontForTextStyle:UIFontTextStyleBody];
    c.label.textColor = tint;
    [c addSubview:c.label];
    if (checks) {
      c.check = [[UIImageView alloc] initWithImage:a.state == UIMenuElementStateOn ? [UIImage systemImageNamed:@"checkmark"] : nil];
      c.check.preferredSymbolConfiguration = [UIImageSymbolConfiguration configurationWithPointSize:13 weight:UIImageSymbolWeightSemibold];
      c.check.contentMode = UIViewContentModeCenter;
      c.check.tintColor = tint;
      [c addSubview:c.check];
    }
    if (a.image) { c.image = [[UIImageView alloc] initWithImage:a.image]; c.image.contentMode = UIViewContentModeCenter; c.image.tintColor = tint; [c addSubview:c.image]; }
    if (a != as.lastObject) { c.line = [UIView new]; c.line.userInteractionEnabled = NO; c.line.backgroundColor = UIColor.separatorColor; [c addSubview:c.line]; }
    c.enabled = !off;
    c.frame = CGRectMake(0, y, wide, 44);
    [c addTarget:v action:@selector(pick:) forControlEvents:UIControlEventTouchUpInside];
    [p addSubview:c];
    y += 44;
  }
  CGRect r = [from convertRect:from.bounds toView:w], b = UIEdgeInsetsInsetRect(w.bounds, w.safeAreaInsets);
  CGFloat x = MAX(8, MIN(CGRectGetMidX(r) < CGRectGetMidX(b) ? CGRectGetMinX(r) : CGRectGetMaxX(r) - wide, b.size.width - 8 - wide));
  CGFloat top = CGRectGetMaxY(r) + 8 + y <= CGRectGetMaxY(b) ? CGRectGetMaxY(r) + 8 : MAX(CGRectGetMinY(b), CGRectGetMinY(r) - 8 - y);
  [UIView performWithoutAnimation:^{
    // Grows out of the button.
    shade.layer.anchorPoint = CGPointMake(MAX(0, MIN(1, (CGRectGetMidX(r) - x) / wide)), top > r.origin.y ? 0 : 1);
    shade.frame = CGRectMake(x, top, wide, y);
    p.frame = shade.bounds;
    [shade addSubview:p];
    [v addSubview:shade];
    [w addSubview:v];
    [v layoutIfNeeded];
    shade.transform = CGAffineTransformMakeScale(0.3, 0.3);
    shade.alpha = 0;
  }];
  [UIView animateWithDuration:0.25 animations:^{ shade.transform = CGAffineTransformIdentity; shade.alpha = 1; }];
}
