#import "SIMMenu.h"

// Every number here is measured from test-apps/09-menus-uikit on iOS 18.0, unless a comment says otherwise.
static const CGFloat kWidth = 250, kRow = 43 + 2.0 / 3, kGroupGap = 8, kRadius = 13, kEdge = 8, kButtonGap = 16.0 / 3, kPreviewGap = 16, kLift = 1.13;
static CGFloat PX(CGFloat v) { CGFloat k = UIScreen.mainScreen.scale; return round(v * k) / k; }

@interface _UIContextMenuCell : UIControl
@property(nonatomic) UIMenuElement *element;
@property(nonatomic) BOOL header;
@property(nonatomic) CGFloat indent;
@end
@implementation _UIContextMenuCell { UILabel *_label, *_sub; UIImageView *_mark, *_icon; }
- (instancetype)initWithElement:(UIMenuElement *)e header:(BOOL)header indent:(CGFloat)indent {
  if ((self = [super initWithFrame:CGRectZero])) {
    _element = e; _header = header; _indent = indent;
    UIAction *a = [e isKindOfClass:[UIAction class]] ? (UIAction *)e : nil;
    UIMenu *m = [e isKindOfClass:[UIMenu class]] ? (UIMenu *)e : nil;
    BOOL off = a.attributes & UIMenuElementAttributesDisabled, red = a.attributes & UIMenuElementAttributesDestructive || m.options & UIMenuOptionsDestructive;
    UIColor *tint = off ? UIColor.secondaryLabelColor : red ? UIColor.systemRedColor : UIColor.labelColor;
    self.enabled = !off;
    UIFont *body = [UIFont preferredFontForTextStyle:UIFontTextStyleBody];
    _label = [UILabel new];
    _label.text = e.title;
    _label.font = header ? [UIFont systemFontOfSize:body.pointSize weight:UIFontWeightSemibold] : body;
    _label.textColor = tint;
    _label.numberOfLines = SIMAccessibilitySizes() ? 0 : 2;
    [self addSubview:_label];
    if (e.subtitle.length) {
      _sub = [UILabel new];
      _sub.text = e.subtitle;
      _sub.font = [UIFont preferredFontForTextStyle:UIFontTextStyleSubheadline];  // a guess
      _sub.textColor = UIColor.secondaryLabelColor;
      _sub.numberOfLines = 0;
      [self addSubview:_sub];
    }
    NSString *mark = m ? (header ? @"chevron.down" : @"chevron.forward") : a.state == UIMenuElementStateOn ? @"checkmark" : a.state == UIMenuElementStateMixed ? @"minus" : nil;
    if (mark) _mark = [self image:[UIImage systemImageNamed:mark] tint:tint config:[UIImageSymbolConfiguration configurationWithPointSize:14 weight:UIImageSymbolWeightSemibold]];
    if (e.image) _icon = [self image:e.image tint:tint config:[UIImageSymbolConfiguration configurationWithPointSize:body.pointSize weight:header ? UIImageSymbolWeightSemibold : UIImageSymbolWeightRegular]];
  }
  return self;
}
- (UIImageView *)image:(UIImage *)i tint:(UIColor *)c config:(UIImageSymbolConfiguration *)k {
  UIImageView *v = [[UIImageView alloc] initWithImage:i];
  v.preferredSymbolConfiguration = k;
  v.tintColor = c;
  v.contentMode = i.symbolImage ? UIViewContentModeCenter : UIViewContentModeScaleAspectFit;
  [self addSubview:v];
  return v;
}
- (void)simStateChanged { [super simStateChanged]; self.backgroundColor = self.highlighted ? UIColor.systemFillColor : nil; }
- (CGFloat)room:(CGFloat)w { return MAX(0, w - _indent - (_icon ? 48 : 16)); }
- (CGSize)sizeThatFits:(CGSize)s {
  CGFloat r = [self room:s.width], h = [_label sizeThatFits:CGSizeMake(r, 0)].height + (_sub ? [_sub sizeThatFits:CGSizeMake(r, 0)].height : 0);
  return CGSizeMake(s.width, MAX(kRow, h + 70.0 / 3));
}
- (void)layoutSubviews {
  [super layoutSubviews];
  CGSize b = self.bounds.size;
  CGFloat r = [self room:b.width];
  CGSize t = [_label sizeThatFits:CGSizeMake(r, 0)], u = _sub ? [_sub sizeThatFits:CGSizeMake(r, 0)] : CGSizeZero;
  CGFloat y = PX((b.height - t.height - u.height) / 2);
  _label.frame = CGRectMake(_indent, y, r, t.height);
  _sub.frame = CGRectMake(_indent, y + t.height, r, u.height);
  [self place:_mark at:18.75];
  [self place:_icon at:b.width - 27.83];
}
- (void)place:(UIImageView *)v at:(CGFloat)x {
  CGSize s = v.intrinsicContentSize;
  if (!v.image.symbolImage && s.width > 0 && s.height > 0) { CGFloat k = MIN(1, MIN(24 / s.width, 24 / s.height)); s.width *= k; s.height *= k; }
  v.frame = CGRectMake(PX(x - s.width / 2), PX((self.bounds.size.height - s.height) / 2), s.width, s.height);
}
- (NSString *)simAccessibilityRole { return @"button"; }
- (BOOL)isAccessibilityElement { return YES; }
- (NSString *)accessibilityLabel { return _sub ? [NSString stringWithFormat:@"%@, %@", _label.text, _sub.text] : _label.text; }
- (NSArray *)simAccessibilityChildren { return @[]; }
@end

// One rounded card: a menu, or a submenu that lies over it.
@interface _UIContextMenuView : UIView
@property(nonatomic, readonly) UIView *card;
@property(nonatomic, readonly) UIScrollView *list;
@property(nonatomic, readonly) NSArray<_UIContextMenuCell *> *cells;
@property(nonatomic, readonly) CGFloat wanted;  // height of all rows
@property(nonatomic) BOOL shaded;
@property(nonatomic) _UIContextMenuCell *opened;  // the row whose submenu is open
@property(nonatomic, copy) void (^late)(void);  // a deferred element has got its rows
@end
@implementation _UIContextMenuView { UIView *_shadow; CAShapeLayer *_hole; UIMenu *_menu; BOOL _isSub, _reversed; }
- (instancetype)initWithMenu:(UIMenu *)m submenu:(BOOL)sub reversed:(BOOL)reversed late:(void (^)(void))late {
  if ((self = [super initWithFrame:CGRectZero])) {
    _menu = m; _isSub = sub; _reversed = reversed; _late = [late copy];
    _shadow = [UIView new];
    _shadow.userInteractionEnabled = NO;
    // Fitted to Apple's menus. The blend mode is made for this shadow.
    _shadow.layer.shadowOpacity = 0.087; _shadow.layer.shadowRadius = 37.5; _shadow.layer.shadowOffset = CGSizeZero;
    [_shadow.layer simSet:SR_BLEND_MODE number:SR_BLEND_MENU_SHADOW];
    // The card's material would show a shadow under it, so there is none.
    _hole = [CAShapeLayer new];
    _hole.fillRule = kCAFillRuleEvenOdd;
    _shadow.layer.mask = _hole;
    _card = [UIView new];
    _card.layer.cornerRadius = kRadius; _card.layer.cornerCurve = kCACornerCurveContinuous;
    _card.clipsToBounds = YES;
    _list = [UIScrollView new];
    _list.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
    [_card addSubview:_list];
    [self addSubview:_shadow];
    [self addSubview:_card];
    [self simFill];
  }
  return self;
}
- (void)traitCollectionDidChange:(UITraitCollection *)old { [super traitCollectionDidChange:old]; [self simMaterial]; }
- (void)didMoveToWindow { [super didMoveToWindow]; [self simMaterial]; }
// Disabled rows and gaps take touches and do nothing.
- (void)touchesBegan:(NSSet *)t withEvent:(UIEvent *)e {}
- (void)touchesEnded:(NSSet *)t withEvent:(UIEvent *)e {}
- (void)simMaterial { SIMSetMaterial(_card.layer, SR_MATERIAL_REGULAR, self.traitCollection, YES); }
- (void)setShaded:(BOOL)s { _shaded = s; _shadow.hidden = !s; }
static UIColor *Shade(CGFloat light, CGFloat dark, BOOL whiteInDark) {
  return [UIColor colorWithDynamicProvider:^UIColor *(UITraitCollection *t) {
    return t.userInterfaceStyle == UIUserInterfaceStyleDark ? [UIColor colorWithWhite:whiteInDark ? 1 : 0 alpha:dark] : [UIColor colorWithWhite:0 alpha:light];
  }];
}
- (void)collect:(UIMenu *)m into:(NSMutableArray<NSMutableArray *> *)groups {
  for (UIMenuElement *e in m.children) {
    NSArray *es = @[ e ];
    if ([e isKindOfClass:[UIDeferredMenuElement class]]) es = [(UIDeferredMenuElement *)e simElements:_late] ?: @[ [UIAction actionWithTitle:@"Loading…" image:nil identifier:@"loading" handler:^(UIAction *a) {}] ];
    for (UIMenuElement *each in es) {
      UIMenuElement *x = each;
      if ([x isKindOfClass:[UICommand class]]) {  // sends its action up the responder chain
        UICommand *c = (UICommand *)x;
        UIAction *a = [UIAction actionWithTitle:c.title image:c.image identifier:nil handler:^(UIAction *a) { SIMSendCommand(c, nil); }];
        a.subtitle = c.subtitle; a.attributes = c.attributes; a.state = c.state;
        x = a;
      }
      UIMenu *sub = [x isKindOfClass:[UIMenu class]] ? (UIMenu *)x : nil;
      if (sub.options & UIMenuOptionsDisplayInline) {
        [groups addObject:[NSMutableArray new]];
        if (sub.title.length) [groups.lastObject addObject:sub.title];
        [self collect:sub into:groups];
        [groups addObject:[NSMutableArray new]];
      } else if (![x isKindOfClass:[UIAction class]] || !(((UIAction *)x).attributes & UIMenuElementAttributesHidden)) {
        if ([x isKindOfClass:[UIAction class]] && [((UIAction *)x).identifier isEqual:@"loading"]) ((UIAction *)x).attributes = UIMenuElementAttributesDisabled;
        [groups.lastObject addObject:x];
      }
    }
  }
}
- (void)simFill {
  for (UIView *v in [_list.subviews copy]) [v removeFromSuperview];
  NSMutableArray<NSMutableArray *> *groups = [@[ [NSMutableArray new] ] mutableCopy];
  if (_menu.title.length && !_isSub) [groups.lastObject addObject:_menu.title];
  [self collect:_menu into:groups];
  [groups filterUsingPredicate:[NSPredicate predicateWithBlock:^BOOL(NSArray *g, NSDictionary *x) { return g.count > 0; }]];
  BOOL marks = _isSub;
  for (NSArray *g in groups)
    for (id e in g) marks |= [e isKindOfClass:[UIMenu class]] || ([e isKindOfClass:[UIAction class]] && ((UIAction *)e).state != UIMenuElementStateOff);
  if (_reversed) {
    groups = [[groups.reverseObjectEnumerator allObjects] mutableCopy];
    for (NSUInteger i = 0; i < groups.count; i++) {  // a title stays above its rows
      NSMutableArray *g = [[groups[i].reverseObjectEnumerator allObjects] mutableCopy];
      if ([g.lastObject isKindOfClass:[NSString class]]) { [g insertObject:g.lastObject atIndex:0]; [g removeLastObject]; }
      groups[i] = g;
    }
  }
  NSMutableArray *cells = [NSMutableArray new];
  CGFloat y = 0, indent = marks ? 32 : 16;
  const CGFloat hair = 1 / UIScreen.mainScreen.scale;
  UIColor *line = Shade(0.26, 0.29, YES), *gap = Shade(0.08, 0.16, NO);
#define BAND(h, c) { UIView *l = [UIView new]; l.userInteractionEnabled = NO; l.backgroundColor = c; l.frame = CGRectMake(0, y, kWidth, h); [_list addSubview:l]; y += h; }
  if (_isSub) {
    _UIContextMenuCell *c = [[_UIContextMenuCell alloc] initWithElement:_menu header:YES indent:indent];
    c.frame = CGRectMake(0, 0, kWidth, [c sizeThatFits:CGSizeMake(kWidth, 0)].height);
    [_list addSubview:c]; [cells addObject:c];
    y = c.frame.size.height;
    if (groups.count) BAND(hair, line)
  }
  for (NSArray *g in groups) {
    if (g != groups.firstObject) BAND(kGroupGap, gap)
    BOOL first = YES;
    for (id e in g) {
      if (!first) BAND(hair, line)
      first = NO;
      if ([e isKindOfClass:[NSString class]]) {  // a guess
        UILabel *t = [UILabel new];
        t.text = e; t.font = [UIFont preferredFontForTextStyle:UIFontTextStyleCaption1]; t.textColor = UIColor.secondaryLabelColor; t.numberOfLines = 0;
        CGFloat h = [t sizeThatFits:CGSizeMake(kWidth - 32, 0)].height;
        t.frame = CGRectMake(16, y + 8, kWidth - 32, h);
        [_list addSubview:t];
        y += h + 16;
        continue;
      }
      _UIContextMenuCell *c = [[_UIContextMenuCell alloc] initWithElement:e header:NO indent:indent];
      CGFloat h = [c sizeThatFits:CGSizeMake(kWidth, 0)].height;
      c.frame = CGRectMake(0, y, kWidth, h);
      [_list addSubview:c]; [cells addObject:c];
      y += h;
    }
  }
#undef BAND
  _cells = cells;
  _wanted = y;
  _list.contentSize = CGSizeMake(kWidth, y);
}
- (void)layoutSubviews {
  [super layoutSubviews];
  CGRect b = self.bounds;
  _shadow.frame = _card.frame = b;
  _list.frame = CGRectMake(0, 0, kWidth, b.size.height);
  _list.scrollEnabled = _wanted > b.size.height + 0.5;
  UIBezierPath *shape = [UIBezierPath bezierPathWithRoundedRect:b cornerRadius:kRadius], *hole = [UIBezierPath bezierPathWithRect:CGRectInset(b, -400, -400)];
  _shadow.layer.shadowPath = [UIBezierPath bezierPathWithRect:CGRectInset(b, -44.4, -44.4)].CGPath;
  [hole appendPath:shape];
  _hole.path = hole.CGPath;
}
@end

@implementation _UIContextMenuContainerView {
  NSMutableArray<_UIContextMenuView *> *_open;
  CGPoint _origin;       // of the main menu
  CGPoint _firstTouch;
  BOOL _tracking, _moved, _shut, _reversed;
  UIView *_backdrop, *_dim, *_held, *_copyOf;
  CGRect _anchor;
}
- (instancetype)initWithFrame:(CGRect)f {
  if ((self = [super initWithFrame:f])) { _open = [NSMutableArray new]; self.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight; }
  return self;
}
- (void)touchesBegan:(NSSet *)t withEvent:(UIEvent *)e {}
- (void)touchesEnded:(NSSet *)t withEvent:(UIEvent *)e {
  CGPoint p = [[t anyObject] locationInView:self];
  if (_held && _previewTapped && CGRectContainsPoint(_held.frame, p)) { _previewTapped(); return; }
  if (_open.count > 1 && CGRectContainsPoint(_open[_open.count - 2].frame, p)) [self closeSubmenu]; else [self closeWith:nil];
}
- (CGRect)area { return CGRectInset(UIEdgeInsetsInsetRect(self.bounds, self.window.safeAreaInsets), kEdge, 0); }
- (_UIContextMenuView *)make:(UIMenu *)m submenu:(BOOL)sub {
  __weak _UIContextMenuContainerView *me = self;
  _UIContextMenuView *v = [[_UIContextMenuView alloc] initWithMenu:m submenu:sub reversed:_reversed && !sub late:^{ [me refresh]; }];
  [self hook:v];
  return v;
}
// The pictures of the screen and the held view don't follow light and dark by themselves.
- (void)traitCollectionDidChange:(UITraitCollection *)old {
  [super traitCollectionDidChange:old];
  if (!_held || _shut) return;
  void (^take)(UIView *, UIView *) = ^(UIView *picture, UIView *of) {
    [of layoutIfNeeded]; [of.layer simDisplayTree];
    SrImage *i = SIMCopyLayerImage(of.layer);
    sr_layer_set_image(picture.layer.srLayer, i);
    if (i) sr_release(i);
  };
  if (_copyOf) take(_copyOf, _source);
  [UIView performWithoutAnimation:^{ self.hidden = YES; take(self->_backdrop.subviews.firstObject, self.window); self.hidden = NO; }];
}
- (void)hook:(_UIContextMenuView *)v { for (_UIContextMenuCell *c in v.cells) [c addTarget:self action:@selector(pick:) forControlEvents:UIControlEventTouchUpInside]; }
- (void)refresh {
  if (_shut || !_open.count) return;
  _UIContextMenuView *v = _open.firstObject;
  if (_open.count > 1) [self closeSubmenu];
  [v simFill];
  [self hook:v];
  CGRect a = self.area, f = v.frame;
  CGFloat h = MIN(v.wanted, a.size.height), bottom = CGRectGetMaxY(f);
  f.size.height = h;
  f.origin.y = v.layer.anchorPoint.y > 0.5 ? bottom - h : MAX(CGRectGetMinY(a), MIN(f.origin.y, CGRectGetMaxY(a) - h));
  v.frame = f;
}
- (void)setMenu:(UIMenu *)m {
  _menu = m;
  if (!_open.count || _shut) return;
  _UIContextMenuView *old = _open.firstObject, *v = [self make:m submenu:NO];
  while (_open.count > 1) { [_open.lastObject removeFromSuperview]; [_open removeLastObject]; }
  v.layer.anchorPoint = old.layer.anchorPoint; v.shaded = old.shaded; v.frame = old.frame;
  [self insertSubview:v aboveSubview:old];
  [old removeFromSuperview];
  _open[0] = v;
  [self refresh];
}
static void Forget(UIMenu *m) {
  for (UIMenuElement *e in m.children) if ([e isKindOfClass:[UIDeferredMenuElement class]]) [(UIDeferredMenuElement *)e simForget]; else if ([e isKindOfClass:[UIMenu class]]) Forget((UIMenu *)e);
}
// The opening spring overshoots by 2% after 0.23 s.
static void Spring(void (^changes)(void), void (^done)(void)) {
  UISpringTimingParameters *p = [[UISpringTimingParameters alloc] initWithMass:1 stiffness:475 damping:34 initialVelocity:CGVectorMake(0, 0)];
  UIViewPropertyAnimator *a = [[UIViewPropertyAnimator alloc] initWithDuration:0 timingParameters:p];
  [a addAnimations:changes];
  if (done) [a addCompletion:^(UIViewAnimatingPosition x) { done(); }];
  [a startAnimation];
}
- (void)show:(_UIContextMenuView *)v frame:(CGRect)f from:(CGPoint)from {
  [UIView performWithoutAnimation:^{
    v.layer.anchorPoint = CGPointMake(MAX(0, MIN(1, (from.x - f.origin.x) / f.size.width)), from.y <= f.origin.y ? 0 : 1);
    v.frame = f;
    [self addSubview:v];
    [self->_open addObject:v];
    [self layoutIfNeeded];
    v.transform = CGAffineTransformMakeScale(0.2, 0.2);
    v.card.alpha = 0;
  }];
  Spring(^{ v.transform = CGAffineTransformIdentity; }, nil);
  [UIView animateWithDuration:0.12 animations:^{ v.card.alpha = 1; }];
}
- (void)openFrom:(UIView *)control title:(CGRect)title gap:(CGFloat)gap reversible:(BOOL)reversible {
  UIWindow *w = control.window;
  _source = control;
  self.frame = w.bounds;
  [w addSubview:self];
  CGRect r = [control convertRect:control.bounds toView:w], a = self.area;
  _UIContextMenuView *v = [self make:_menu submenu:NO];
  CGFloat below = CGRectGetMaxY(a) - CGRectGetMaxY(r) - gap, above = CGRectGetMinY(r) - gap - CGRectGetMinY(a);
  BOOL down = v.wanted <= below || below >= above;
  if (!down && reversible) { _reversed = YES; v = [self make:_menu submenu:NO]; }
  v.shaded = YES;
  CGFloat h = MIN(v.wanted, down ? below : above), x = CGRectGetMidX(r) - kWidth / 2;
  if (title.size.width > 0) {  // the rows' text lines up with the button's
    CGRect t = [control convertRect:title toView:w];
    x = CGRectGetMidX(r) > CGRectGetMidX(a) ? CGRectGetMaxX(t) + 16 - kWidth : CGRectGetMinX(t) - 16;
  }
  x = MAX(CGRectGetMinX(a), MIN(x, CGRectGetMaxX(a) - kWidth));
  _anchor = r;
  [self show:v frame:CGRectMake(PX(x), PX(down ? CGRectGetMaxY(r) + gap : CGRectGetMinY(r) - gap - h), kWidth, h) from:CGPointMake(CGRectGetMidX(r), down ? CGRectGetMaxY(r) : CGRectGetMinY(r))];
}
- (void)openWithPreview:(UITargetedPreview *)p content:(UIView *)content lift:(CGFloat)lift {
  UIView *from = p.view;
  UIWindow *w = from.window;
  _source = from;
  self.frame = w.bounds;
  CGRect r = [from convertRect:from.bounds toView:w], a = self.area;
  a = CGRectInset(UIEdgeInsetsInsetRect(self.bounds, w.safeAreaInsets), kEdge, kEdge);
  [UIView performWithoutAnimation:^{
    [from.layer removeAllAnimations];  // it was growing under the finger
    UIView *copy = [from snapshotViewAfterScreenUpdates:NO];
    if (!content) self->_copyOf = copy;
    self->_held = [[UIView alloc] initWithFrame:r];
    self->_held.isAccessibilityElement = NO;
    if (content) { content.frame = self->_held.bounds; content.clipsToBounds = YES; content.layer.cornerRadius = kRadius; [self->_held addSubview:content]; copy = nil; }
    if (copy) { copy.backgroundColor = p.parameters.backgroundColor; [self->_held addSubview:copy]; }
    CGFloat radius = MAX(from.layer.cornerRadius, content ? kRadius : 0);
    UIBezierPath *path = p.parameters.visiblePath;
    if (path && copy) { CAShapeLayer *m = [CAShapeLayer new]; m.path = path.CGPath; copy.layer.mask = m; }
    CALayer *l = self->_held.layer;
    l.shadowPath = (p.parameters.shadowPath ?: path ?: [UIBezierPath bezierPathWithRoundedRect:self->_held.bounds cornerRadius:radius]).CGPath;
    l.shadowRadius = 13; l.shadowOffset = CGSizeZero; l.shadowOpacity = 0;
    from.alpha = 0;
    self->_backdrop = [[UIView alloc] initWithFrame:w.bounds];
    self->_backdrop.backgroundColor = UIColor.systemBackgroundColor;
    UIView *still = [w snapshotViewAfterScreenUpdates:YES];
    [self->_backdrop addSubview:still];
    self->_dim = [[UIView alloc] initWithFrame:w.bounds];
    self->_dim.backgroundColor = [UIColor colorWithRed:24 / 255.0 green:19 / 255.0 blue:42 / 255.0 alpha:0.212];
    self->_dim.alpha = 0;
    self->_backdrop.userInteractionEnabled = self->_dim.userInteractionEnabled = self->_held.userInteractionEnabled = NO;
    [self addSubview:self->_backdrop];
    [self addSubview:self->_dim];
    [self addSubview:self->_held];
    [w addSubview:self];
    [self layoutIfNeeded];
    self->_held.transform = CGAffineTransformMakeScale(lift, lift);
  }];
  // As large as the screen has room for, up to 1.13 times.
  CGSize size = content ? content.bounds.size : r.size;
  _UIContextMenuView *v = _menu ? [self make:_menu submenu:NO] : nil;
  if (v && !v.cells.count) v = nil;
  v.shaded = NO;  // measured: only the held view has a shadow
  if (content) {
    CGSize want = content.simViewController.preferredContentSize;
    if (want.width <= 0 || want.height <= 0) want = CGSizeMake(a.size.width - 16, a.size.height * 0.6);
    size = CGSizeMake(MIN(want.width, a.size.width - 16), MIN(want.height, a.size.height - (v ? MIN(v.wanted, a.size.height / 2) + kPreviewGap : 0)));
  }
  CGFloat k = content || size.width <= 0 ? 1 : MAX(MIN(1, a.size.width / size.width), MIN(kLift, a.size.width / size.width));
  CGFloat room = a.size.height - (v ? MIN(v.wanted, a.size.height / 2) + kPreviewGap : 0);
  if (size.height * k > room && size.height > 0) k = room / size.height;
  CGFloat mh = v ? MIN(v.wanted, a.size.height / 2) : 0, ph = size.height * k, pw = size.width * k;
  CGFloat cy = CGRectGetMidY(r), cx = MAX(CGRectGetMinX(a) + pw / 2, MIN(CGRectGetMidX(r), CGRectGetMaxX(a) - pw / 2));
  BOOL fitsBelow = cy + ph / 2 + kPreviewGap + mh <= CGRectGetMaxY(a), fitsAbove = cy - ph / 2 - kPreviewGap - mh >= CGRectGetMinY(a);
  BOOL down = fitsBelow && fitsAbove ? cy < CGRectGetMidY(a) : fitsBelow || !fitsAbove;
  cy = down ? MIN(cy, CGRectGetMaxY(a) - mh - (v ? kPreviewGap : 0) - ph / 2) : MAX(cy, CGRectGetMinY(a) + mh + kPreviewGap + ph / 2);
  cy = MAX(CGRectGetMinY(a) + ph / 2, MIN(cy, CGRectGetMaxY(a) - ph / 2));
  _anchor = r;
  [UIView animateWithDuration:0.2 delay:0 options:UIViewAnimationOptionCurveEaseOut animations:^{
    self->_dim.alpha = 1;
    self->_backdrop.subviews.firstObject.transform = CGAffineTransformMakeScale(0.955, 0.955);
    sr_layer_set_number(self->_backdrop.subviews.firstObject.layer.srLayer, SR_BLUR_RADIUS, 10);
    self->_held.layer.shadowOpacity = 0.36;
  } completion:nil];
  [UIView animateWithDuration:0.25 delay:0 options:UIViewAnimationOptionCurveEaseOut animations:^{
    self->_held.center = CGPointMake(cx, cy);
    if (content) { self->_held.transform = CGAffineTransformIdentity; self->_held.bounds = (CGRect){CGPointZero, size}; content.frame = self->_held.bounds; self->_held.layer.shadowPath = [UIBezierPath bezierPathWithRoundedRect:self->_held.bounds cornerRadius:kRadius].CGPath; }
    else self->_held.transform = CGAffineTransformMakeScale(k, k);
  } completion:nil];
  if (!v) return;
  CGFloat x = MAX(CGRectGetMinX(a), MIN(cx - kWidth / 2, CGRectGetMaxX(a) - kWidth)), y = down ? cy + ph / 2 + kPreviewGap : cy - ph / 2 - kPreviewGap - mh;
  [self show:v frame:CGRectMake(PX(x), PX(y), kWidth, mh) from:CGPointMake(cx, down ? y : CGRectGetMaxY(self.bounds))];
}

#pragma mark Submenus
- (void)openSubmenu:(_UIContextMenuCell *)c {
  _UIContextMenuView *under = _open.lastObject, *v = [self make:(UIMenu *)c.element submenu:YES];
  CGRect a = CGRectInset(self.area, 0, kEdge), row = [c convertRect:c.bounds toView:self];
  CGFloat h = MIN(v.wanted, a.size.height), y = MAX(CGRectGetMinY(a), MIN(row.origin.y - 16.2, CGRectGetMaxY(a) - h));
  v.shaded = YES;
  under.opened = c;
  [_open addObject:v];
  [UIView performWithoutAnimation:^{ v.frame = row; [self addSubview:v]; [v layoutIfNeeded]; }];
  under.userInteractionEnabled = NO;
  Spring(^{
    v.frame = CGRectMake(row.origin.x, y, kWidth, h);
    [v layoutIfNeeded];
    under.list.alpha = 0.5;
    [self sink:under to:0.967];
  }, nil);
}
// Shrinks towards the top left corner, whichever point the card grew out of.
- (void)sink:(_UIContextMenuView *)v to:(CGFloat)k {
  CGSize s = v.bounds.size;
  CGPoint a = v.layer.anchorPoint;
  v.transform = k == 1 ? CGAffineTransformIdentity : CGAffineTransformMake(k, 0, 0, k, -a.x * s.width * (1 - k), -a.y * s.height * (1 - k));
}
- (void)closeSubmenu {
  if (_open.count < 2) return;
  _UIContextMenuView *v = _open.lastObject;
  [_open removeLastObject];
  _UIContextMenuView *under = _open.lastObject;
  _UIContextMenuCell *c = under.opened;
  under.opened = nil;
  under.userInteractionEnabled = YES;
  v.userInteractionEnabled = NO;
  [UIView animateWithDuration:0.25 animations:^{
    under.list.alpha = 1;
    [self sink:under to:1];
    v.frame = [c convertRect:c.bounds toView:self];
    [v layoutIfNeeded];
    v.card.alpha = 0;
  } completion:^(BOOL f) { [v removeFromSuperview]; }];
}

#pragma mark Picking
- (void)pick:(_UIContextMenuCell *)c {
  if (_shut) return;
  if (c.header) { [self closeSubmenu]; return; }
  if ([c.element isKindOfClass:[UIMenu class]]) { [self openSubmenu:c]; return; }
  UIAction *a = (UIAction *)c.element;
  if (![a isKindOfClass:[UIAction class]]) return;
  if (!(a.attributes & UIMenuElementAttributesKeepsMenuPresented)) [self closeWith:a];
  if (_chosen) _chosen(a);
}
- (void)trackTo:(CGPoint)p ended:(BOOL)ended {
  if (_shut) return;
  if (!_tracking) { _tracking = YES; _firstTouch = p; }
  if (hypot(p.x - _firstTouch.x, p.y - _firstTouch.y) > 10) _moved = YES;
  if (!_moved) return;
  _UIContextMenuCell *at = nil;
  for (_UIContextMenuCell *c in _open.lastObject.cells) {
    BOOL on = c.enabled && [c pointInside:[c convertPoint:p fromView:self.window] withEvent:nil] && !ended;
    if (c.enabled && [c pointInside:[c convertPoint:p fromView:self.window] withEvent:nil]) at = c;
    if (c.highlighted != on) c.highlighted = on;
  }
  if (ended && at) [self pick:at];
}
- (void)closeWith:(UIAction *)picked {
  if (_shut) return;
  _shut = YES;
  self.userInteractionEnabled = NO;
  Forget(_menu);
  if (self.closing) self.closing(picked);
  void (^gone)(void) = ^{
    self.source.alpha = self->_held ? 1 : self.source.alpha;
    [self removeFromSuperview];
    if (self.closed) self.closed();
    self.chosen = nil; self.closing = nil; self.closed = nil; self.previewTapped = nil;
  };
  // The card falls back into where it came from in 0.15 s; a held view takes 0.25 s.
  [UIView animateWithDuration:0.17 delay:0 options:UIViewAnimationOptionCurveEaseIn animations:^{
    for (_UIContextMenuView *v in self->_open) { v.transform = CGAffineTransformMakeScale(0.35, 0.35); v.card.alpha = 0; v.alpha = 0; }
  } completion:^(BOOL f) { if (!self->_held) gone(); }];
  if (!_held) return;
  [UIView animateWithDuration:0.12 animations:^{
    self->_dim.alpha = 0;
    self->_held.layer.shadowOpacity = 0;
    self->_backdrop.subviews.firstObject.transform = CGAffineTransformIdentity;
    sr_layer_set_number(self->_backdrop.subviews.firstObject.layer.srLayer, SR_BLUR_RADIUS, 0);
  }];
  [UIView animateWithDuration:0.25 delay:0 options:UIViewAnimationOptionCurveEaseOut animations:^{
    self->_held.transform = CGAffineTransformIdentity;
    self->_held.center = CGPointMake(CGRectGetMidX(self->_anchor), CGRectGetMidY(self->_anchor));
  } completion:^(BOOL f) { gone(); }];
}
@end

_UIContextMenuContainerView *SIMShowMenu(UIMenu *menu, UIControl *from, CGRect title, BOOL reversible, void (^chosen)(UIAction *), void (^closing)(void)) {
  if (!from.window || !menu.children.count) return nil;
  _UIContextMenuContainerView *v = [[_UIContextMenuContainerView alloc] initWithFrame:from.window.bounds];
  v.menu = menu;
  v.chosen = chosen;
  if (closing) v.closing = ^(UIAction *a) { closing(); };
  [v openFrom:from title:title gap:[from isKindOfClass:[UIButton class]] ? kButtonGap : 1.0 / 3 reversible:reversible];
  return v;
}
