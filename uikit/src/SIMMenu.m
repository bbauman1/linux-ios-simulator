#import "SIMMenu.h"

// Every number here is measured from test-apps/09-menus-uikit on iOS 18.0, unless a comment says otherwise.
static const CGFloat kRow = 43 + 2.0 / 3, kGroupGap = 8, kRadius = 13, kEdge = 8, kPreviewGap = 16, kLift = 1.13;
// The look of iOS 27, measured from the same app on iOS 27.2.
static const CGFloat kGlassRow = 42, kGlassGap = 21, kGlassEnd = 10, kGlassRadius = 34;
static BOOL Glass(void) { return SIMSystemVersion() >= 26; }
// An iPad's menus, measured from test-apps/24-pad-uikit. On iOS 27 they are smaller, and submenus open beside their row.
static BOOL PadGlass(void) { return SIMIsPad() && Glass(); }
static const CGFloat kArrowRoom = 12, kBeside = 0.99;  // the arrow of a submenu widens an iPad's menu; the menus are a little smaller while one is open
static CGFloat Radius(void) { return PadGlass() ? 27 : Glass() ? kGlassRadius : kRadius; }
static CGFloat PX(CGFloat v) { CGFloat k = UIScreen.mainScreen.scale; return round(v * k) / k; }

static UIColor *Shade(CGFloat light, CGFloat dark, BOOL whiteInDark) {
  return [UIColor colorWithDynamicProvider:^UIColor *(UITraitCollection *t) {
    return t.userInterfaceStyle == UIUserInterfaceStyleDark ? [UIColor colorWithWhite:whiteInDark ? 1 : 0 alpha:dark] : [UIColor colorWithWhite:0 alpha:light];
  }];
}

@interface _UIContextMenuCell : UIControl
@property(nonatomic) UIMenuElement *element;
@property(nonatomic) BOOL header;
@property(nonatomic) CGFloat indent;
@property(nonatomic) BOOL opened;  // its submenu is open beside it
@property(nonatomic) CGFloat arrowRoom;
@property(nonatomic) UIMenuElementSize tile;  // small or medium: one of several beside each other. Large: a row
@property(nonatomic) BOOL palette;  // set before its size
@property(nonatomic) CGFloat band;  // height of the band before it, negative if that is below it now
@property(nonatomic, weak) UIView *bandView;
@end
/// Elements beside each other: up to four small ones, or three medium ones.
@interface _UIMenuTiles : NSObject { @package NSMutableArray<UIMenuElement *> *_elements; UIMenuElementSize _size; UIMenu *_of; }
@end
@implementation _UIMenuTiles
@end
static BOOL Tiled(UIMenu *m) { return m.options & UIMenuOptionsDisplayAsPalette || m.preferredElementSize == UIMenuElementSizeSmall || m.preferredElementSize == UIMenuElementSizeMedium; }
@implementation _UIContextMenuCell { UILabel *_label, *_sub; UIImageView *_mark, *_icon; UIView *_lit; BOOL _red, _on; }
- (instancetype)initWithElement:(UIMenuElement *)e header:(BOOL)header indent:(CGFloat)indent {
  if ((self = [super initWithFrame:CGRectZero])) {
    _element = e; _header = header; _indent = indent; _tile = UIMenuElementSizeLarge;
    UIAction *a = [e isKindOfClass:[UIAction class]] ? (UIAction *)e : nil;
    UIMenu *m = [e isKindOfClass:[UIMenu class]] ? (UIMenu *)e : nil;
    BOOL off = a.attributes & UIMenuElementAttributesDisabled, red = a.attributes & UIMenuElementAttributesDestructive || m.options & UIMenuOptionsDestructive;
    BOOL glass = Glass();
    UIColor *tint = glass ? (off ? Shade(0.31, 0.23, YES) : red ? UIColor.systemRedColor : Shade(0.96, 0.96, YES)) : off ? UIColor.secondaryLabelColor : red ? UIColor.systemRedColor : UIColor.labelColor;
    self.enabled = !off;
    UIFont *body = [UIFont preferredFontForTextStyle:PadGlass() ? UIFontTextStyleSubheadline : UIFontTextStyleBody];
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
    if (glass && [mark isEqual:@"checkmark"]) _mark = [self image:[UIImage systemImageNamed:mark] tint:tint config:[UIImageSymbolConfiguration configurationWithPointSize:SIMIsPad() ? 10 : 12 weight:UIImageSymbolWeightBlack]];
    else if (m && SIMIsPad() && !glass) _mark = [self image:[UIImage systemImageNamed:mark] tint:UIColor.tertiaryLabelColor config:[UIImageSymbolConfiguration configurationWithPointSize:13 weight:UIImageSymbolWeightSemibold]];
    else if (mark) _mark = [self image:[UIImage systemImageNamed:mark] tint:tint config:[UIImageSymbolConfiguration configurationWithPointSize:glass ? 12.5 : 14 weight:PadGlass() ? UIImageSymbolWeightBold : UIImageSymbolWeightSemibold]];
    UIImage *own = [e isKindOfClass:[UIAction class]] && ((UIAction *)e).state == UIMenuElementStateOn && ((UIAction *)e).selectedImage ? ((UIAction *)e).selectedImage : e.image;
    if (own) _icon = [self image:own tint:tint config:[UIImageSymbolConfiguration configurationWithPointSize:body.pointSize weight:header ? UIImageSymbolWeightSemibold : UIImageSymbolWeightRegular]];
    _red = glass && red && !off;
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
- (void)setOpened:(BOOL)o { _opened = o; [self simStateChanged]; }
- (void)simStateChanged {
  [super simStateChanged];
  const BOOL lit = self.highlighted || _opened;
  if (Glass()) {  // a capsule inside the card, measured on an iPad beside an open submenu
    if (!_lit && lit) {
      _lit = [UIView new];
      _lit.userInteractionEnabled = NO;
      _lit.layer.cornerCurve = kCACornerCurveContinuous;
      _lit.backgroundColor = SIMIsPad() ? Shade(0.12, 0.16, YES) : Shade(0.08, 0.12, YES);
      [self insertSubview:_lit atIndex:0];
      [self setNeedsLayout];
    }
    _lit.hidden = !lit;
    return;
  }
  if (SIMIsPad()) {  // also over the band before it
    if (!_lit && lit) { _lit = [UIView new]; _lit.userInteractionEnabled = NO; _lit.backgroundColor = Shade(0.09, 0.14, YES); [self insertSubview:_lit atIndex:0]; [self setNeedsLayout]; }
    _lit.hidden = !lit; _bandView.hidden = lit;
    return;
  }
  self.backgroundColor = lit || _on ? UIColor.systemFillColor : nil;
}
- (CGFloat)room:(CGFloat)w {
  if (PadGlass()) return MAX(0, w - _indent - 20 - _arrowRoom);
  if (Glass()) return MAX(0, w - _indent - (_mark && [_element isKindOfClass:[UIMenu class]] ? 48 : 24));
  return MAX(0, w - _indent - (_icon ? 48 : 16) - _arrowRoom);
}
- (void)setTile:(UIMenuElementSize)t {
  _tile = t;
  const BOOL small = t == UIMenuElementSizeSmall;
  _mark.hidden = _sub.hidden = YES;
  _label.hidden = small && _icon;
  _label.numberOfLines = 1;
  _label.textAlignment = NSTextAlignmentCenter;
  if (!small && !Glass()) _icon.preferredSymbolConfiguration = [UIImageSymbolConfiguration configurationWithFont:[UIFont preferredFontForTextStyle:UIFontTextStyleFootnote] scale:UIImageSymbolScaleMedium];
  if (!small) _label.font = [UIFont preferredFontForTextStyle:UIFontTextStyleFootnote];
  if ([_element isKindOfClass:[UIAction class]] && ((UIAction *)_element).state == UIMenuElementStateOn && !(_palette && !Glass())) { _on = YES; [self simStateChanged]; }
}
- (CGSize)sizeThatFits:(CGSize)s {
  // Measured from test-apps/27-parts-uikit on iOS 18.0. The heights on iOS 27 are guesses.
  if (_tile == UIMenuElementSizeSmall) return CGSizeMake(s.width, Glass() ? kGlassRow : _palette ? 54 : 155.0 / 3);
  if (_tile == UIMenuElementSizeMedium) return CGSizeMake(s.width, 64);
  CGFloat r = [self room:s.width], h = [_label sizeThatFits:CGSizeMake(r, 0)].height + (_sub ? [_sub sizeThatFits:CGSizeMake(r, 0)].height : 0);
  if (PadGlass()) return CGSizeMake(s.width, MAX(38, h + 20));
  if (Glass()) return CGSizeMake(s.width, MAX(kGlassRow, h + 65.0 / 3));
  return CGSizeMake(s.width, MAX(SIMIsPad() ? 43.5 : kRow, h + 70.0 / 3));
}
- (void)layoutSubviews {
  [self simMirrored:^{ [self simPlaceUIContextMenuCell]; }];
  // Red changes with what is behind the glass.
  if (_red) { SIMBlendOnGlass(_label, YES, NO); SIMBlendOnGlass(_icon, YES, NO); SIMBlendOnGlass(_mark, YES, NO); }
}
- (void)traitCollectionDidChange:(UITraitCollection *)old { [super traitCollectionDidChange:old]; if (_red) [self setNeedsLayout]; }
- (void)simPlaceUIContextMenuCell {
  [super layoutSubviews];
  CGSize b = self.bounds.size;
  if (_tile != UIMenuElementSizeLarge) {
    const CGFloat gap = 4, h = [_label sizeThatFits:CGSizeZero].height;
    const BOOL both = _icon && !_label.hidden;
    const CGFloat top = both ? (b.height - 24 - gap - h) / 2 : 0;
    CGSize s = _icon.intrinsicContentSize;
    if (!_icon.image.symbolImage && s.width > 0 && s.height > 0) { CGFloat k = MIN(1, MIN(24 / s.width, 24 / s.height)); s.width *= k; s.height *= k; }
    _icon.frame = CGRectMake(PX((b.width - s.width) / 2), PX(both ? (Glass() ? top + 12 : 24) - s.height / 2 : (b.height - s.height) / 2), s.width, s.height);
    _label.frame = CGRectMake(gap, PX(both ? (Glass() ? top + 24 + gap : 106.0 / 3) : (b.height - h) / 2), MAX(0, b.width - 2 * gap), h);
    _lit.frame = Glass() ? CGRectInset(self.bounds, 4, 0) : self.bounds;
    _lit.layer.cornerRadius = Glass() ? MIN(21, b.height / 2) : 0;
    return;
  }
  CGFloat r = [self room:b.width];
  CGSize t = [_label sizeThatFits:CGSizeMake(r, 0)], u = _sub ? [_sub sizeThatFits:CGSizeMake(r, 0)] : CGSizeZero;
  CGFloat y = PX((b.height - t.height - u.height) / 2 - (Glass() ? 1 / 3.0 : 0));
  _label.frame = CGRectMake(_indent, y, r, t.height);
  _sub.frame = CGRectMake(_indent, y + t.height, r, u.height);
  _lit.frame = Glass() ? CGRectInset(self.bounds, SIMIsPad() ? 8 : 10, 0) : CGRectMake(0, -MAX(_band, 0), b.width, b.height + fabs(_band));
  _lit.layer.cornerRadius = Glass() ? MIN(21, b.height / 2) : 0;
  const BOOL sub = [_element isKindOfClass:[UIMenu class]];
  if (PadGlass()) {
    [self place:_mark at:sub ? b.width - 23.5 : 22];
    [self place:_icon at:_indent - 22];
    return;
  }
  if (Glass()) {  // a submenu's arrow is at the far end, everything else before the text
    [self place:_mark at:[_element isKindOfClass:[UIMenu class]] ? b.width - 31 : 27.67];
    [self place:_icon at:_indent - 24];
    return;
  }
  [self place:_mark at:SIMIsPad() && sub ? b.width - 16.5 : 18.75];
  [self place:_icon at:b.width - 27.83 - _arrowRoom];
}
- (void)place:(UIImageView *)v at:(CGFloat)x {
  CGSize s = v.intrinsicContentSize;
  if (!v.image.symbolImage && s.width > 0 && s.height > 0) { CGFloat k = MIN(1, MIN(24 / s.width, 24 / s.height)); s.width *= k; s.height *= k; }
  v.frame = CGRectMake(PX(x - s.width / 2), PX((self.bounds.size.height - s.height) / 2), s.width, s.height);
}
- (NSString *)simAccessibilityRole { return @"button"; }
- (BOOL)isAccessibilityElement { return SIMSpeaks(self, YES); }
- (NSString *)accessibilityIdentifier { return super.accessibilityIdentifier ?: _element.accessibilityIdentifier; }
- (NSString *)accessibilityLabel { return _sub ? [NSString stringWithFormat:@"%@, %@", _label.text, _sub.text] : _label.text; }
- (NSArray *)simAccessibilityChildren { return @[]; }
@end

// One rounded card: a menu, or a submenu that lies over it.
@interface _UIContextMenuView : UIView <SIMFrameClient>
@property(nonatomic, readonly) UIView *card;
@property(nonatomic, readonly) UIScrollView *list;
@property(nonatomic, readonly) UIView *shadow;
@property(nonatomic, readonly) NSArray<_UIContextMenuCell *> *cells;
@property(nonatomic, readonly) CGFloat wanted;  // height of all rows
@property(nonatomic) BOOL shaded;
@property(nonatomic) CGFloat full;  // height once open; the rows keep their place in a card that is still growing
@property(nonatomic) BOOL centred;  // they grow from the middle, and not from the top
@property(nonatomic) CGFloat radius;
@property(nonatomic, readonly) CGFloat width;
@property(nonatomic) _UIContextMenuCell *opened;  // the row whose submenu is open
@property(nonatomic, copy) void (^late)(void);  // a deferred element has got its rows
// On glass a menu falls out of its button as a round drop, or goes back into it. Turned upside down for menus that open upwards.
- (void)simDropFrom:(CGRect)button to:(CGRect)place up:(BOOL)up leaving:(BOOL)leaving done:(void (^)(void))done;
@property(nonatomic, readonly) BOOL simDrops;
- (void)simEndDrop;
@end
// The way of a spring from 0 to 1, after `t` seconds.
static double SpringAt(double speed, double damping, double t) {
  if (t <= 0) return 0;
  if (damping >= 1) return 1 - (1 + speed * t) * exp(-speed * t);
  const double turn = speed * sqrt(1 - damping * damping);
  return 1 - exp(-damping * speed * t) * (cos(turn * t) + damping * speed / turn * sin(turn * t));
}
@implementation _UIContextMenuView {
  SIMGlassView *_glass; UIView *_shadow; CAShapeLayer *_hole; UIMenu *_menu; BOOL _isSub, _reversed;
  CGRect _button, _place;
  BOOL _drops, _up, _leaving;
  double _began, _fall, _away, _oldFall, _oldAway, _blur;  // _began: NAN until the first frame
  void (^_dropped)(void);
}
- (BOOL)simDrops { return _drops; }
- (void)simDropFrom:(CGRect)button to:(CGRect)place up:(BOOL)up leaving:(BOOL)leaving done:(void (^)(void))done {
  // Closing in the middle of opening goes on from where it is.
  _oldFall = _drops ? _fall : 0; _oldAway = _drops ? _away : leaving ? 0 : 1;
  _button = button; _place = place; _up = up; _leaving = leaving; _dropped = [done copy]; _began = NAN;
  self.full = place.size.height; self.centred = YES;
  if (!_drops) { _drops = YES; SIMAddFrameClient(self); }
  if (!leaving) [self simDrop:0];
}
- (void)simEndDrop {
  if (!_drops || _leaving) return;
  _drops = NO;
  [self simBlur:0];
  _list.alpha = 1; self.radius = Radius(); self.frame = _place;
}
- (void)simBlur:(double)r {
  if (fabs(r - _blur) < 0.05 && (r > 0) == (_blur > 0)) return;
  _blur = r;
  id b = r > 0 ? SIMFilter(@"gaussianBlur") : nil;
  [b setValue:@(r) forKey:@"inputRadius"];
  _list.layer.filters = b ? @[b] : nil;
}
// Measured on iOS 27.2 from the recordings of test-apps/09-menus-uikit. One spring makes the drop larger and moves it. A second
// one, a little later, takes back what it has fallen too far, and makes a panel of it. SwiftUI's Animator.drop is the same.
- (void)simDrop:(double)t {
  const CGRect f = _place, b = _button;
  const double H = f.size.height, W = f.size.width, start = 10;
  _away = _oldAway * (1 - SpringAt(_leaving ? 15.1 : 16.7, _leaving ? 1 : 0.76, t)) + (_leaving ? SpringAt(15.1, 1, t) : 0);
  _fall = _leaving ? 2 * MIN(H, 400) * (SpringAt(32.5, 1, t) - SpringAt(28.2, 1, t - 0.002)) : MIN(17 + 0.226 * H, 100) * (SpringAt(16.7, 0.76, t) - SpringAt(16.1, 0.69, t - 0.075));
  _fall += _oldFall * (1 + 30 * t) * exp(-30 * t);
  const double w = MAX(W + (start - W) * _away, start), left = 1 - w / W, shape = MAX(W / H, 1);
  // Wide menus begin round, so their height is ahead.
  const double h = MAX(H * (left > 0 ? 1 - pow(left, shape) : 1 - left / shape), start);
  const double x = CGRectGetMidX(f) + (CGRectGetMidX(b) - CGRectGetMidX(f)) * _away, y = CGRectGetMidY(f) + (CGRectGetMidY(b) - CGRectGetMidY(f)) * _away + (_up ? -_fall : _fall);
  [UIView performWithoutAnimation:^{
    self.radius = MAX(Radius() + self->_fall * (self->_leaving ? 0.7 : 3.9), 20);
    self.frame = CGRectMake(x - w / 2, y - h / 2, w, h);
    self.list.alpha = MAX(0, MIN(1, self->_leaving ? 1 - pow(MAX(2 * self->_away, 0), 1.3) : 1.3 - 1.2 * self->_away));
    [self simBlur:MAX(0, MIN(5, self->_leaving ? 7 * self->_away : 3 * self->_away + self->_fall / 20))];
    // At the end of its way back only the button is left.
    if (self->_leaving) self.alpha = MAX(0, MIN(1, MIN((0.97 - self->_away) / 0.2, 1.25 - self->_away)));
    [self layoutIfNeeded];
  }];
}
- (BOOL)simFrameAtTime:(NSTimeInterval)now {
  if (!_drops) return NO;
  if (isnan(_began)) _began = now;
  const double t = now - _began;
  if (t < (_leaving ? 0.45 : 0.75)) { [self simDrop:t]; return YES; }
  void (^done)(void) = _dropped;
  _dropped = nil;
  if (_leaving) _drops = NO; else [self simEndDrop];
  if (done) done();
  return NO;
}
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
    _radius = Radius();
    if (Glass()) {
      _glass = [[SIMGlassView alloc] initWithKind:SR_GLASS_FROSTED];
      [self addSubview:_glass];
    } else [self addSubview:_shadow];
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
- (void)simMaterial { if (!_glass)  SIMSetMaterial(_card.layer, SR_MATERIAL_REGULAR, self.traitCollection, YES); }
- (UIView *)shadow { return _shadow; }
- (void)setShaded:(BOOL)s { _shaded = s; _shadow.hidden = !s; }
- (void)collect:(UIMenu *)m into:(NSMutableArray<NSMutableArray *> *)groups {
  for (UIMenuElement *e in m.children) {
    NSArray *es = @[ e ];
    if ([e isKindOfClass:[UIDeferredMenuElement class]]) es = [(UIDeferredMenuElement *)e simElements:_late] ?: @[ [UIAction actionWithTitle:@"Loading…" image:nil identifier:@"loading" handler:^(UIAction *a) {}] ];
    for (UIMenuElement *each in es) {
      UIMenuElement *x = each;
      if ([x isKindOfClass:[UICommand class]]) {  // sends its action up the responder chain
        UICommand *c = SIMValidated((UICommand *)x);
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
        if (!Tiled(m)) { [groups.lastObject addObject:x]; continue; }
        // Measured on iOS 18.0: only the first four small ones share a row.
        if (!Glass() && !(m.options & UIMenuOptionsDisplayAsPalette) && m.preferredElementSize == UIMenuElementSizeSmall) {
          BOOL full = NO;
          for (id o in groups.lastObject) if ([o isKindOfClass:[_UIMenuTiles class]] && ((_UIMenuTiles *)o)->_of == m && ((_UIMenuTiles *)o)->_elements.count >= 4) full = YES;
          if (full) { [groups.lastObject addObject:x]; continue; }
        }
        _UIMenuTiles *t = groups.lastObject.lastObject;
        const UIMenuElementSize size = m.preferredElementSize == UIMenuElementSizeMedium ? UIMenuElementSizeMedium : UIMenuElementSizeSmall;
        if (![t isKindOfClass:[_UIMenuTiles class]] || t->_of != m || t->_elements.count >= (size == UIMenuElementSizeSmall ? 4 : 3)) {
          t = [_UIMenuTiles new];
          t->_elements = [NSMutableArray new]; t->_size = size; t->_of = m;
          [groups.lastObject addObject:t];
        }
        [t->_elements addObject:x];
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
  const BOOL glass = Glass();
  const BOOL pad = SIMIsPad();
  BOOL marks = _isSub && !pad, icons = NO, checks = NO, subs = NO;
  for (NSArray *g in groups)
    for (id e in g) {
      icons |= [e isKindOfClass:[UIMenuElement class]] && ((UIMenuElement *)e).image;
      checks |= [e isKindOfClass:[UIAction class]] && ((UIAction *)e).state != UIMenuElementStateOff;
      subs |= [e isKindOfClass:[UIMenu class]];
      marks |= (!pad && [e isKindOfClass:[UIMenu class]]) || ([e isKindOfClass:[UIAction class]] && ((UIAction *)e).state != UIMenuElementStateOff);
    }
  if (_reversed) {
    groups = [[groups.reverseObjectEnumerator allObjects] mutableCopy];
    for (NSUInteger i = 0; i < groups.count; i++) {  // a title stays above its rows
      NSMutableArray *g = [[groups[i].reverseObjectEnumerator allObjects] mutableCopy];
      if ([g.lastObject isKindOfClass:[NSString class]]) { [g insertObject:g.lastObject atIndex:0]; [g removeLastObject]; }
      groups[i] = g;
    }
  }
  NSMutableArray *cells = [NSMutableArray new];
  const CGFloat room = pad && subs ? kArrowRoom : 0, kWidth = _width = (pad && glass ? 224 : 250) + room;
  CGFloat y = 0, indent = marks ? 32 : 16, side = 16;
  if (pad && glass) { y = 8; side = 20; indent = icons ? (checks ? 67 : 55) : checks ? 32 : 20; }
  else if (glass) { y = kGlassEnd; side = 24; indent = icons ? (checks ? 82 : 64) : checks ? 43 : 28 + 1.0 / 3; }  // icons beside check marks are a guess
  const CGFloat hair = 1 / UIScreen.mainScreen.scale;
  UIColor *line = Shade(0.26, 0.29, YES), *gap = Shade(0.08, 0.16, NO);
#define BAND(h, c) { UIView *l = [UIView new]; l.userInteractionEnabled = NO; l.backgroundColor = c; l.frame = CGRectMake(0, y, kWidth, h); [_list addSubview:l]; y += h; }
  // A thin line with space around it takes the place of the bands on glass.
#define INSET { UIView *l = [UIView new]; l.userInteractionEnabled = NO; l.backgroundColor = Shade(0.08, 0.08, YES); l.frame = CGRectMake(side, y + (pad ? 8 : 10), kWidth - 2 * side, 1); [_list addSubview:l]; y += pad ? 17 : kGlassGap; }
  if (_isSub && !pad) {
    _UIContextMenuCell *c = [[_UIContextMenuCell alloc] initWithElement:_menu header:YES indent:glass ? (_menu.image ? 64 : 24) : indent];
    c.frame = CGRectMake(0, y, kWidth, [c sizeThatFits:CGSizeMake(kWidth, 0)].height);
    [_list addSubview:c]; [cells addObject:c];
    y = CGRectGetMaxY(c.frame);
    if (glass) { INSET y -= 1; }
    else if (groups.count) BAND(hair, line)
  }
  _UIContextMenuCell *last = nil;
  BOOL after = NO;
  for (NSArray *g in groups) {
    if (g != groups.firstObject && glass) INSET
    else if (after) BAND(hair, line)  // only a thin line below a palette
    else if (g != groups.firstObject) { BAND(kGroupGap, gap) if (_reversed) last.bandView = _list.subviews.lastObject; }
    UIView *band = g != groups.firstObject && !_reversed && !glass && !after ? _list.subviews.lastObject : nil;
    BOOL first = YES, tiles = NO;  // no line below tiles
    for (id e in g) {
      if (!first && !glass && !tiles) BAND(hair, line)
      first = NO; tiles = [e isKindOfClass:[_UIMenuTiles class]];
      if ([e isKindOfClass:[NSString class]]) {  // a guess
        UILabel *t = [UILabel new];
        t.text = e; t.font = [UIFont preferredFontForTextStyle:UIFontTextStyleCaption1]; t.textColor = UIColor.secondaryLabelColor; t.numberOfLines = 0;
        CGFloat h = [t sizeThatFits:CGSizeMake(kWidth - 2 * side, 0)].height;
        t.frame = CGRectMake(side, y + (!pad ? 8 : glass ? 6 : 10), kWidth - 2 * side, h);
        [_list addSubview:t];
        y += h + (!pad ? 16 : glass ? 12 : 18);
        continue;
      }
      if ([e isKindOfClass:[_UIMenuTiles class]]) {
        _UIMenuTiles *t = e;
        const BOOL palette = t->_of.options & UIMenuOptionsDisplayAsPalette;
        const CGFloat from = glass ? side - 8 : palette ? -13.0 / 3 : 0, wide = (kWidth - 2 * from) / t->_elements.count;
        CGFloat h = 0;
        for (NSUInteger i = 0; i < t->_elements.count; i++) {
          _UIContextMenuCell *c = [[_UIContextMenuCell alloc] initWithElement:t->_elements[i] header:NO indent:0];
          c.palette = palette; c.tile = t->_size;
          h = [c sizeThatFits:CGSizeZero].height;
          c.frame = CGRectMake(from + wide * (!self.simRTL ? i : t->_elements.count - 1 - i), y, wide, h);
          [_list addSubview:c]; [cells addObject:c];
        }
        y += h;
        continue;
      }
      _UIContextMenuCell *c = [[_UIContextMenuCell alloc] initWithElement:e header:NO indent:indent];
      c.arrowRoom = room; last = c;
      if (!glass && !_reversed && !after && g != groups.firstObject && e == g.firstObject) { c.band = kGroupGap; c.bandView = band; }
      if (!glass && _reversed && g != groups.lastObject && e == g.lastObject) c.band = -kGroupGap;
      CGFloat h = [c sizeThatFits:CGSizeMake(kWidth, 0)].height;
      c.frame = CGRectMake(0, y, kWidth, h);
      [_list addSubview:c]; [cells addObject:c];
      y += h;
    }
    after = !glass && !_reversed && [g.lastObject isKindOfClass:[_UIMenuTiles class]] && ((_UIMenuTiles *)g.lastObject)->_of.options & UIMenuOptionsDisplayAsPalette;
  }
#undef BAND
#undef INSET
  if (glass) y += pad ? 8 : kGlassEnd;
  _cells = cells;
  _wanted = y;
  _list.contentSize = CGSizeMake(kWidth, y);
}
- (void)layoutSubviews {
  [super layoutSubviews];
  CGRect b = self.bounds;
  _shadow.frame = _card.frame = b;
  CGFloat h = _full > 0 ? _full : b.size.height;
  _list.frame = _centred ? CGRectMake((b.size.width - _width) / 2, (b.size.height - h) / 2, _width, h) : CGRectMake(0, 0, _width, h);
  _list.scrollEnabled = _wanted > h + 0.5;
  if (_glass) {
    _glass.frame = b;
    _glass.radius = _card.layer.cornerRadius = MIN(_radius, MIN(b.size.width, b.size.height) / 2);
    [_glass layoutIfNeeded];
    return;
  }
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
  UIView *_backdrop, *_dim, *_held, *_copyOf, *_covered;  // _covered: what the menu grew out of and lies over
  CGRect _anchor, _place;  // _place: of a menu that came out of its button
  BOOL _up;
  CGSize _screen;
}
- (BOOL)simBlocksBehind { return !_shut; }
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
// A menu closes when the device turns.
- (void)layoutSubviews {
  [super layoutSubviews];
  CGSize s = self.bounds.size;
  if (_screen.width && !CGSizeEqualToSize(s, _screen) && self.window) {
    self.hidden = YES;
    dispatch_async(dispatch_get_main_queue(), ^{ [self closeWith:nil]; });
  }
  _screen = s;
}
- (CGRect)area {
  CGRect a = CGRectInset(UIEdgeInsetsInsetRect(self.bounds, self.window.safeAreaInsets), kEdge, 0);
  // The keyboard lies above menus. Measured on iOS 27.2 in a SwiftUI app: they end 8 points above it.
  CGFloat covered = SIMKeyboardOverlap(self);
  if (covered > 0) a.size.height = MAX(0, MIN(CGRectGetMaxY(a), CGRectGetMaxY(self.bounds) - covered - 8) - a.origin.y);
  return a;
}
- (_UIContextMenuView *)make:(UIMenu *)m submenu:(BOOL)sub {
  __weak _UIContextMenuContainerView *me = self;
  _UIContextMenuView *v = [[_UIContextMenuView alloc] initWithMenu:m submenu:sub reversed:_reversed && (!sub || SIMIsPad()) late:^{ [me refresh]; }];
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
  [v simEndDrop];
  CGRect a = self.area, f = v.frame;
  CGFloat h = MIN(v.wanted, a.size.height), bottom = CGRectGetMaxY(f);
  f.size.height = h;
  v.full = 0;
  f.origin.y = (Glass() ? _reversed : v.layer.anchorPoint.y > 0.5) ? bottom - h : MAX(CGRectGetMinY(a), MIN(f.origin.y, CGRectGetMaxY(a) - h));
  v.frame = f;
}
- (void)setMenu:(UIMenu *)m {
  _menu = m;
  if (!_open.count || _shut) return;
  [_open.firstObject simEndDrop];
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
// The menu of a held view grows out of a round drop in it, drifts a little too far and settles.
- (void)grow:(_UIContextMenuView *)v frame:(CGRect)f from:(CGRect)r {
  [UIView performWithoutAnimation:^{
    v.full = f.size.height; v.centred = YES;
    v.frame = r;
    [self addSubview:v];
    [self->_open addObject:v];
    [v layoutIfNeeded];
    v.list.alpha = 0;
  }];
  UISpringTimingParameters *p = [[UISpringTimingParameters alloc] initWithMass:1 stiffness:320 damping:27 initialVelocity:CGVectorMake(0, 0)];
  UIViewPropertyAnimator *a = [[UIViewPropertyAnimator alloc] initWithDuration:0 timingParameters:p];
  [a addAnimations:^{ v.frame = f; [v layoutIfNeeded]; }];
  [a startAnimation];
  [UIView animateWithDuration:0.18 delay:0.04 options:0 animations:^{ v.list.alpha = 1; } completion:nil];
}
- (void)drop:(_UIContextMenuView *)v frame:(CGRect)f from:(CGRect)r up:(BOOL)up {
  [UIView performWithoutAnimation:^{
    v.full = f.size.height; v.centred = YES;
    v.frame = f;
    [self addSubview:v];
    [self->_open addObject:v];
    [v layoutIfNeeded];
  }];
  _place = f; _up = up;
  UIView *under = _covered;
  if (!UIView.areAnimationsEnabled) { under.alpha = 0; return; }
  [v simDropFrom:r to:f up:up leaving:NO done:nil];
  [UIView animateWithDuration:0.05 animations:^{ under.alpha = 0; }];
}
// The card lies over the control, with one side and the top or bottom in the same place.
// The control, or the point that it names.
- (CGRect)placeOf:(UIView *)control {
  NSValue *p = [control isKindOfClass:[UIControl class]] ? [(UIControl *)control simMenuPointFor:nil] : nil;
  if (!p) return [control convertRect:control.bounds toView:self.window];
  return (CGRect){[control convertPoint:p.CGPointValue toView:self.window], CGSizeZero};
}
- (void)openOver:(UIView *)control reversible:(BOOL)reversible {
  CGRect r = [self placeOf:control], a = self.area;
  _UIContextMenuView *v = [self make:_menu submenu:NO];
  CGFloat below = CGRectGetMaxY(a) - CGRectGetMinY(r), above = CGRectGetMaxY(r) - CGRectGetMinY(a);
  BOOL down = below >= above;  // even where there is room below: measured on iOS 27.2
  if (!down && reversible) { _reversed = YES; v = [self make:_menu submenu:NO]; }
  CGFloat h = MIN(v.wanted, down ? below : above), x = CGRectGetMidX(r) > CGRectGetMidX(a) ? CGRectGetMaxX(r) - v.width : CGRectGetMinX(r);
  x = MAX(CGRectGetMinX(a), MIN(x, CGRectGetMaxX(a) - v.width));
  _anchor = r;
  _covered = control;
  [self drop:v frame:CGRectMake(PX(x), PX(down ? CGRectGetMinY(r) : CGRectGetMaxY(r) - h), v.width, h) from:r up:!down];
}
- (void)openFrom:(UIView *)control title:(CGRect)title gap:(CGFloat)gap reversible:(BOOL)reversible {
  UIWindow *w = control.window;
  _source = control;
  self.frame = w.bounds;
  [w addSubview:self];
  if (Glass()) { [self openOver:control reversible:reversible]; return; }
  CGRect r = [self placeOf:control], a = self.area;
  if (SIMIsPad()) { r = CGRectInset(r, 0, MAX(0, (r.size.height - 34.5) / 2)); a = CGRectInset(a, 24 - kEdge, 0); }  // from the title, however high the button is
  else if ([control isKindOfClass:[UIButton class]]) r = CGRectInset(r, 0, MIN(0, (r.size.height - 44) / 2));  // it can be touched 44 points high
  _UIContextMenuView *v = [self make:_menu submenu:NO];
  CGFloat below = CGRectGetMaxY(a) - CGRectGetMaxY(r) - gap, above = CGRectGetMinY(r) - gap - CGRectGetMinY(a);
  // Above a button in the lower half, also where there is room below. Measured on iOS 18.0, phones and iPads.
  BOOL down = v.wanted <= below && v.wanted <= above ? CGRectGetMidY(r) < CGRectGetMidY(a) - 0.5 : v.wanted <= below || below >= above;
  if (!down && reversible) { _reversed = YES; v = [self make:_menu submenu:NO]; }
  v.shaded = YES;
  CGFloat h = MIN(v.wanted, down ? below : above), x = CGRectGetMidX(r) - v.width / 2;
  if (title.size.width > 0) {  // the rows' text lines up with the button's
    CGRect t = [control convertRect:title toView:w];
    x = CGRectGetMidX(r) > CGRectGetMidX(a) ? CGRectGetMaxX(t) + 16 - v.width : CGRectGetMinX(t) - 16;
    if (!SIMIsPad() && (x < CGRectGetMinX(a) || x + v.width > CGRectGetMaxX(a))) x = CGRectGetMidX(r) - v.width / 2;  // no room for that
  }
  x = MAX(CGRectGetMinX(a), MIN(x, CGRectGetMaxX(a) - v.width));
  _anchor = r;
  [self show:v frame:CGRectMake(PX(x), PX(down ? CGRectGetMaxY(r) + gap : CGRectGetMinY(r) - gap - h), v.width, h) from:CGPointMake(CGRectGetMidX(r), down ? CGRectGetMaxY(r) : CGRectGetMinY(r))];
}
- (void)openWithPreview:(UITargetedPreview *)p content:(UIView *)content lift:(CGFloat)lift {
  UIView *from = p.view;
  UIWindow *w = from.window;
  _source = from;
  const BOOL plain = Glass() || SIMIsPad();  // no blur
  self.frame = w.bounds;
  CGRect r = [from convertRect:from.bounds toView:w], a = self.area;
  a = CGRectInset(UIEdgeInsetsInsetRect(self.bounds, w.safeAreaInsets), kEdge, kEdge);
  if (SIMKeyboardOverlap(w) > 0) a.size.height = MAX(0, MIN(CGRectGetMaxY(a), CGRectGetMaxY(self.bounds) - SIMKeyboardOverlap(w) - 8) - a.origin.y);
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
    l.shadowRadius = Glass() ? 20 : 13; l.shadowOffset = CGSizeZero; l.shadowOpacity = 0;
    from.alpha = 0;
    self->_backdrop = [[UIView alloc] initWithFrame:w.bounds];
    self->_backdrop.backgroundColor = UIColor.systemBackgroundColor;
    UIView *still = [w snapshotViewAfterScreenUpdates:YES];
    [self->_backdrop addSubview:still];
    self->_dim = [[UIView alloc] initWithFrame:w.bounds];
    self->_dim.backgroundColor = plain ? [UIColor colorWithWhite:0 alpha:self.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark ? 0.48 : 0.2] : [UIColor colorWithRed:24 / 255.0 green:19 / 255.0 blue:42 / 255.0 alpha:0.212];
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
  CGFloat gap = kPreviewGap + (SIMIsPad() && !Glass() ? 4.2 : 0);
  CGSize size = content ? content.bounds.size : r.size;
  _UIContextMenuView *v = _menu ? [self make:_menu submenu:NO] : nil;
  if (v && !v.cells.count) v = nil;
  v.shaded = NO;  // measured: only the held view has a shadow
  if (content) {
    CGSize want = content.simViewController.preferredContentSize;
    if (want.width <= 0 || want.height <= 0) want = CGSizeMake(a.size.width - 16, a.size.height * 0.6);
    size = CGSizeMake(MIN(want.width, a.size.width - 16), MIN(want.height, a.size.height - (v ? MIN(v.wanted, a.size.height / 2) + gap : 0)));
  }
  CGFloat k = content || size.width <= 0 ? 1 : MAX(MIN(1, a.size.width / size.width), MIN(kLift, a.size.width / size.width));
  CGFloat room = a.size.height - (v ? MIN(v.wanted, a.size.height / 2) + gap : 0);
  if (size.height * k > room && size.height > 0) k = room / size.height;
  CGFloat mh = v ? MIN(v.wanted, a.size.height / 2) : 0, ph = size.height * k, pw = size.width * k;
  CGFloat cy = CGRectGetMidY(r), cx = MAX(CGRectGetMinX(a) + pw / 2, MIN(CGRectGetMidX(r), CGRectGetMaxX(a) - pw / 2));
  BOOL fitsBelow = cy + ph / 2 + gap + mh <= CGRectGetMaxY(a), fitsAbove = cy - ph / 2 - gap - mh >= CGRectGetMinY(a);
  BOOL down = fitsBelow && fitsAbove ? cy < CGRectGetMidY(a) - 0.5 : fitsBelow || !fitsAbove;
  cy = down ? MIN(cy, CGRectGetMaxY(a) - mh - (v ? gap : 0) - ph / 2) : MAX(cy, CGRectGetMinY(a) + mh + gap + ph / 2);
  cy = MAX(CGRectGetMinY(a) + ph / 2, MIN(cy, CGRectGetMaxY(a) - ph / 2));
  _anchor = r;
  [UIView animateWithDuration:0.2 delay:0 options:UIViewAnimationOptionCurveEaseOut animations:^{
    self->_dim.alpha = 1;
    if (!plain) {  // on iOS 27 and on an iPad the screen behind only gets darker
      self->_backdrop.subviews.firstObject.transform = CGAffineTransformMakeScale(0.955, 0.955);
      sr_layer_set_number(self->_backdrop.subviews.firstObject.layer.srLayer, SR_BLUR_RADIUS, 10);
    }
    self->_held.layer.shadowOpacity = Glass() ? 0.3 : 0.36;
  } completion:nil];
  [UIView animateWithDuration:0.25 delay:0 options:UIViewAnimationOptionCurveEaseOut animations:^{
    self->_held.center = CGPointMake(cx, cy);
    if (content) { self->_held.transform = CGAffineTransformIdentity; self->_held.bounds = (CGRect){CGPointZero, size}; content.frame = self->_held.bounds; self->_held.layer.shadowPath = [UIBezierPath bezierPathWithRoundedRect:self->_held.bounds cornerRadius:kRadius].CGPath; }
    else self->_held.transform = CGAffineTransformMakeScale(k, k);
  } completion:nil];
  if (!v) return;
  if (!down && _nearestFirst) { _reversed = YES; v = [self make:_menu submenu:NO]; v.shaded = NO; }
  CGFloat x = MAX(CGRectGetMinX(a), MIN(cx - v.width / 2, CGRectGetMaxX(a) - v.width)), y = down ? cy + ph / 2 + gap : cy - ph / 2 - gap - mh;
  if (Glass()) { [self grow:v frame:CGRectMake(PX(x), PX(y), v.width, mh) from:CGRectMake(cx - 22, down ? cy + ph / 2 - 44 : cy - ph / 2, 44, 44)]; return; }
  [self show:v frame:CGRectMake(PX(x), PX(y), v.width, mh) from:CGPointMake(cx, down ? y : CGRectGetMaxY(self.bounds))];
}

#pragma mark Submenus
- (void)openSubmenu:(_UIContextMenuCell *)c {
  if (SIMIsPad()) { [self openBeside:c]; return; }
  _UIContextMenuView *under = _open.lastObject, *v = [self make:(UIMenu *)c.element submenu:YES];
  CGRect a = CGRectInset(self.area, 0, kEdge), row = [c convertRect:c.bounds toView:self];
  CGFloat h = MIN(v.wanted, a.size.height), y = MAX(CGRectGetMinY(a), MIN(row.origin.y - (Glass() ? 50 / 3.0 : 16.2), CGRectGetMaxY(a) - h));
  v.shaded = YES;
  under.opened = c;
  [_open addObject:v];
  if (Glass()) v.full = h;
  [UIView performWithoutAnimation:^{ v.frame = row; [self addSubview:v]; [v layoutIfNeeded]; }];
  under.userInteractionEnabled = NO;
  // Measured on iOS 18.0 and 27.2: 15.5 a second, damping 0.85.
  [UIView animateWithSpringDuration:2 * M_PI / 15.5 bounce:0.15 initialSpringVelocity:0 delay:0 options:0 animations:^{
    v.frame = CGRectMake(row.origin.x, y, v.width, h);
    [v layoutIfNeeded];
    [self sink:under to:Glass() ? 0.97 : 0.967];
  } completion:nil];
  // The menu below dims a little later.
  [UIView animateWithDuration:0.25 delay:0.13 options:0 animations:^{ under.list.alpha = 0.5; under.shadow.alpha = 0.5; } completion:nil];
}
// On an iPad the first row of a submenu is beside the one that opened it, which stays lit.
- (void)openBeside:(_UIContextMenuCell *)c {
  _UIContextMenuView *under = _open.lastObject, *v = [self make:(UIMenu *)c.element submenu:YES];
  CGRect a = CGRectInset(self.area, 0, kEdge);
  under.opened = c; c.opened = YES;
  under.userInteractionEnabled = NO;
  v.shaded = YES;
  [UIView performWithoutAnimation:^{ under.transform = CGAffineTransformMakeScale(kBeside, kBeside); }];
  CGRect row = [c convertRect:c.bounds toView:self], f = under.frame;
  CGFloat h = MIN(v.wanted, a.size.height), over = Glass() ? 9.4 : 21.5, w = v.width * kBeside, x = self.simRTL ? CGRectGetMinX(f) + over - w : CGRectGetMaxX(f) - over;
  if (x + w > CGRectGetMaxX(a)) x = CGRectGetMinX(f) + over - w; else if (x < CGRectGetMinX(a)) x = CGRectGetMaxX(f) - over;
  x = MAX(CGRectGetMinX(a), MIN(x, CGRectGetMaxX(a) - w));
  CGFloat y = MAX(CGRectGetMinY(a), MIN(row.origin.y + (Glass() ? 0.4 - 8 * kBeside : 1.1), CGRectGetMaxY(a) - h * kBeside)), side = CGRectGetMidX(row) < x + w / 2 ? 0 : 1;
  [UIView performWithoutAnimation:^{
    under.transform = CGAffineTransformIdentity;
    v.layer.anchorPoint = CGPointMake(side, 0);
    v.bounds = CGRectMake(0, 0, v.width, h);
    v.layer.position = CGPointMake(x + side * w, y);
    [self addSubview:v];
    [self->_open addObject:v];
    [v layoutIfNeeded];
    v.transform = CGAffineTransformMakeScale(0.2, 0.2);
    v.card.alpha = 0;
  }];
  Spring(^{ v.transform = under.transform = CGAffineTransformMakeScale(kBeside, kBeside); }, nil);
  [UIView animateWithDuration:0.12 animations:^{ v.card.alpha = 1; }];
}
// Shrinks towards the leading top corner, whichever point the card grew out of.
- (void)sink:(_UIContextMenuView *)v to:(CGFloat)k {
  CGSize s = v.bounds.size;
  CGPoint a = v.layer.anchorPoint;
  v.transform = k == 1 ? CGAffineTransformIdentity : CGAffineTransformMake(k, 0, 0, k, ((self.simRTL ? 1 : 0) - a.x) * s.width * (1 - k), -a.y * s.height * (1 - k));
}
- (void)closeSubmenu {
  if (_open.count < 2) return;
  _UIContextMenuView *v = _open.lastObject;
  [_open removeLastObject];
  _UIContextMenuView *under = _open.lastObject;
  _UIContextMenuCell *c = under.opened;
  under.opened = nil; c.opened = NO;
  under.userInteractionEnabled = YES;
  v.userInteractionEnabled = NO;
  if (SIMIsPad()) {
    [UIView animateWithDuration:0.17 delay:0 options:UIViewAnimationOptionCurveEaseIn animations:^{
      under.transform = _open.count > 1 ? under.transform : CGAffineTransformIdentity;
      v.transform = CGAffineTransformMakeScale(0.35, 0.35);
      v.alpha = 0;
    } completion:^(BOOL f) { [v removeFromSuperview]; }];
    return;
  }
  [UIView animateWithDuration:0.25 animations:^{
    under.list.alpha = 1; under.shadow.alpha = 1;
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
  if (_covered) {  // back into the control, which shows again half way
    UIView *under = _covered;
    _UIContextMenuView *v = _open.firstObject;
    if (!UIView.areAnimationsEnabled) { under.alpha = 1; gone(); return; }
    // A submenu that is open goes with it.
    [UIView animateWithDuration:0.1 animations:^{ for (_UIContextMenuView *o in self->_open) if (o != v) o.alpha = 0; }];
    if (!v.simDrops) _place.size.height = v.bounds.size.height, _place.origin.y = v.center.y + (0.5 - v.layer.anchorPoint.y) * v.bounds.size.height - _place.size.height / 2;
    [UIView performWithoutAnimation:^{ v.transform = CGAffineTransformIdentity; v.list.alpha = 1; }];
    [v simDropFrom:_anchor to:_place up:_up leaving:YES done:gone];
    // The drop throws its button back, which comes to rest from there.
    const CGFloat throw = _up ? 11 : -11;
    CAMediaTimingFunction *even = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionLinear];
    CABasicAnimation *seen = [CABasicAnimation animationWithKeyPath:@"opacity"];
    seen.fromValue = @0; seen.duration = 0.06; seen.beginTime = CACurrentMediaTime() + 0.16; seen.fillMode = kCAFillModeBackwards; seen.timingFunction = even;
    CASpringAnimation *rest = [CASpringAnimation animationWithKeyPath:@"transform.translation.y"];
    rest.mass = 1; rest.stiffness = 273; rest.damping = 33; rest.fromValue = @(throw); rest.toValue = @0;
    rest.duration = rest.settlingDuration; rest.beginTime = CACurrentMediaTime() + 0.22; rest.fillMode = kCAFillModeBackwards;
    under.alpha = 1;
    [under.layer addAnimation:seen forKey:@"simShown"];
    [under.layer addAnimation:rest forKey:@"simThrown"];
    return;
  }
  // The card falls back into where it came from in 0.15 s; a held view takes 0.25 s.
  [UIView animateWithDuration:0.17 delay:0 options:UIViewAnimationOptionCurveEaseIn animations:^{
    for (_UIContextMenuView *v in self->_open) { v.transform = CGAffineTransformMakeScale(0.35, 0.35); v.card.alpha = 0; if (!Glass()) v.alpha = 0; }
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
  // A third of a point. The rest makes halves go down, as measured below a button that is 34.33 high.
  [v openFrom:from title:title gap:0.36 reversible:reversible];
  return v;
}
