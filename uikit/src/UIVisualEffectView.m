#import <objc/runtime.h>
#import "UIKitPrivate.h"
#import "SIMNib.h"

@implementation UIVisualEffect
- (id)copyWithZone:(NSZone *)z { return self; }
@end
@implementation UIBlurEffect { @package UIBlurEffectStyle _style; }
+ (UIBlurEffect *)effectWithStyle:(UIBlurEffectStyle)s { UIBlurEffect *e = [self new]; e->_style = s; return e; }
- (BOOL)isEqual:(id)o { return [o isKindOfClass:[UIBlurEffect class]] && ((UIBlurEffect *)o)->_style == _style; }
- (NSUInteger)hash { return (NSUInteger)_style; }
@end
@implementation UIColorEffect { @package UIColor *_color; }
+ (UIColorEffect *)effectWithColor:(UIColor *)c { UIColorEffect *e = [self new]; e->_color = c; return e; }
- (BOOL)isEqual:(id)o { return [o isKindOfClass:[UIColorEffect class]] && (((UIColorEffect *)o)->_color == _color || [((UIColorEffect *)o)->_color isEqual:_color]); }
- (NSUInteger)hash { return _color.hash; }
@end
// The styles that are light or dark whatever is around them.
static UITraitCollection *TraitsOf(UIBlurEffect *b, UITraitCollection *t) {
  UIBlurEffectStyle s = b->_style;
  BOOL light = s == UIBlurEffectStyleExtraLight || s == UIBlurEffectStyleLight || (s >= UIBlurEffectStyleSystemUltraThinMaterialLight && s <= UIBlurEffectStyleSystemChromeMaterialLight);
  BOOL dark = s == UIBlurEffectStyleDark || s >= UIBlurEffectStyleSystemUltraThinMaterialDark;
  return light || dark ? [UITraitCollection simStyle:dark ? UIUserInterfaceStyleDark : UIUserInterfaceStyleLight elevated:NO] : t;
}
@implementation UIVibrancyEffect { @package UIBlurEffect *_blur; UIVibrancyEffectStyle _style; }
+ (UIVibrancyEffect *)effectForBlurEffect:(UIBlurEffect *)b { return [self effectForBlurEffect:b style:UIVibrancyEffectStyleLabel]; }
+ (UIVibrancyEffect *)effectForBlurEffect:(UIBlurEffect *)b style:(UIVibrancyEffectStyle)s { UIVibrancyEffect *e = [self new]; e->_blur = b; e->_style = s; return e; }
- (UIColor *)simColorIn:(UITraitCollection *)t {
  UIColor *c = nil;
  switch (_style) {
    case UIVibrancyEffectStyleSecondaryLabel: c = UIColor.secondaryLabelColor; break;
    case UIVibrancyEffectStyleTertiaryLabel: c = UIColor.tertiaryLabelColor; break;
    case UIVibrancyEffectStyleQuaternaryLabel: c = UIColor.quaternaryLabelColor; break;
    case UIVibrancyEffectStyleFill: c = UIColor.systemFillColor; break;
    case UIVibrancyEffectStyleSecondaryFill: c = UIColor.secondarySystemFillColor; break;
    case UIVibrancyEffectStyleTertiaryFill: c = UIColor.tertiarySystemFillColor; break;
    case UIVibrancyEffectStyleSeparator: c = UIColor.separatorColor; break;
    default: c = UIColor.labelColor;
  }
  return [c resolvedColorWithTraitCollection:_blur ? TraitsOf(_blur, t) : t];
}
@end
@implementation UIGlassEffect { @package UIGlassEffectStyle _style; }
+ (UIGlassEffect *)effectWithStyle:(UIGlassEffectStyle)s { UIGlassEffect *e = [self new]; e->_style = s; return e; }
- (id)copyWithZone:(NSZone *)z { UIGlassEffect *e = [UIGlassEffect effectWithStyle:_style]; e.interactive = _interactive; e.tintColor = _tintColor; return e; }
@end
@implementation UIGlassContainerEffect
- (id)copyWithZone:(NSZone *)z { UIGlassContainerEffect *e = [UIGlassContainerEffect new]; e.spacing = _spacing; return e; }
@end

void SIMSetGlass(UIView *v, SrGlass kind, UIColor *tint) {
  CALayer *l = v.layer;
  sr_layer_set_number(l.srLayer, SR_GLASS, kind);
  if (kind == SR_GLASS_NONE) return;
  [l simSet:SR_GLASS_DARK number:v.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark];
  [l simSet:SR_GLASS_TINT color:tint ? [tint resolvedColorWithTraitCollection:v.traitCollection].CGColor : NULL];
}
void SIMBlendOnGlass(UIView *v, BOOL on, BOOL fill) {
  BOOL dark = v.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark;
  sr_layer_set_number(v.layer.srLayer, SR_BLEND_MODE, !on ? SR_BLEND_NORMAL : fill ? (dark ? SR_BLEND_GLASS_FILL_DARK : SR_BLEND_GLASS_FILL_LIGHT) : dark ? SR_BLEND_GLASS_TINT_DARK : SR_BLEND_GLASS_TINT_LIGHT);
}
SrBlendMode SIMGlassBlend(UIView *view, UIColor *color) {
  if (!color.simFollowsGlass) return SR_BLEND_NORMAL;
  for (UIView *v = view.superview; v; v = v.superview)
    if (([v isKindOfClass:UIVisualEffectView.class] && [((UIVisualEffectView *)v).effect isKindOfClass:UIGlassEffect.class]) || SIMIsOnBarGlass(v))
      return view.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark ? SR_BLEND_GLASS_TINT_DARK : SR_BLEND_GLASS_TINT_LIGHT;
  return SR_BLEND_NORMAL;
}

@implementation SIMGlassView
- (instancetype)initWithKind:(SrGlass)k {
  if ((self = [super initWithFrame:CGRectZero])) { _kind = k; _radius = _bottomRadius = -1; self.userInteractionEnabled = NO; self.layer.cornerCurve = kCACornerCurveContinuous; SIMSetGlass(self, k, nil); }
  return self;
}
- (void)setRadius:(CGFloat)r { _radius = r; [self setNeedsLayout]; }
- (void)setBottomRadius:(CGFloat)r { _bottomRadius = r; [self.layer simSet:SR_GLASS_BOTTOM_RADIUS number:r]; }
- (void)pointTo:(UIPopoverArrowDirection)side along:(CGFloat)along height:(CGFloat)height {
  double v[3] = {side == UIPopoverArrowDirectionUnknown ? 0 : side, along, height};
  [self.layer simSet:SR_GLASS_ARROW values:v count:3];
}
- (void)setGlassTint:(UIColor *)c { _glassTint = c; SIMSetGlass(self, _kind, c); }
- (void)traitCollectionDidChange:(UITraitCollection *)o { [super traitCollectionDidChange:o]; SIMSetGlass(self, _kind, _glassTint); }
- (void)layoutSubviews { [super layoutSubviews]; if (_kind != SR_GLASS_FROSTED || _radius >= 0) self.layer.cornerRadius = _radius >= 0 ? _radius : MIN(self.bounds.size.width, self.bounds.size.height) / 2; }
@end

@implementation UICornerRadius { @package CGFloat _least; BOOL _concentric; }
- (instancetype)initWithFixedRadius:(CGFloat)r { if ((self = [super init])) _least = r; return self; }
+ (instancetype)fixedRadius:(CGFloat)r { return [[self alloc] initWithFixedRadius:r]; }
+ (instancetype)containerConcentricRadius { return [self containerConcentricRadiusWithMinimum:0]; }
+ (instancetype)containerConcentricRadiusWithMinimum:(CGFloat)m { UICornerRadius *c = [self fixedRadius:m]; c->_concentric = YES; return c; }
- (BOOL)isEqual:(UICornerRadius *)o { return [o isKindOfClass:[UICornerRadius class]] && o->_least == _least && o->_concentric == _concentric; }
- (NSUInteger)hash { return (NSUInteger)_least * 2 + _concentric; }
@end
@implementation UICornerConfiguration { @package BOOL _capsule; CGFloat _most; UICornerRadius *_four[4]; }
+ (instancetype)capsuleConfiguration { return [self capsuleConfigurationWithMaximumRadius:CGFLOAT_MAX]; }
+ (instancetype)capsuleConfigurationWithMaximumRadius:(CGFloat)m { UICornerConfiguration *c = [self new]; c->_capsule = YES; c->_most = m; return c; }
+ (instancetype)configurationWithUniformRadius:(UICornerRadius *)r { return [self configurationWithTopLeftRadius:r topRightRadius:r bottomLeftRadius:r bottomRightRadius:r]; }
+ (instancetype)configurationWithRadius:(UICornerRadius *)r { return [self configurationWithUniformRadius:r]; }
+ (instancetype)configurationWithUniformTopRadius:(UICornerRadius *)t uniformBottomRadius:(UICornerRadius *)b { return [self uniformEdgesWithTopRadius:t bottomRadius:b]; }
+ (instancetype)configurationWithUniformLeftRadius:(UICornerRadius *)l uniformRightRadius:(UICornerRadius *)r { return [self uniformEdgesWithLeftRadius:l rightRadius:r]; }
+ (instancetype)uniformCornersWithRadius:(UICornerRadius *)r { return [self configurationWithUniformRadius:r]; }
+ (instancetype)uniformEdgesWithTopRadius:(UICornerRadius *)t bottomRadius:(UICornerRadius *)b { return [self configurationWithTopLeftRadius:t topRightRadius:t bottomLeftRadius:b bottomRightRadius:b]; }
+ (instancetype)uniformEdgesWithLeftRadius:(UICornerRadius *)l rightRadius:(UICornerRadius *)r { return [self configurationWithTopLeftRadius:l topRightRadius:r bottomLeftRadius:l bottomRightRadius:r]; }
+ (instancetype)configurationWithTopLeftRadius:(UICornerRadius *)a topRightRadius:(UICornerRadius *)b bottomLeftRadius:(UICornerRadius *)c bottomRightRadius:(UICornerRadius *)d {
  UICornerConfiguration *k = [self new];
  k->_four[0] = a; k->_four[1] = b; k->_four[2] = c; k->_four[3] = d;
  return k;
}
- (id)copyWithZone:(NSZone *)z { return self; }
- (BOOL)isEqual:(UICornerConfiguration *)o {
  if (![o isKindOfClass:[UICornerConfiguration class]] || o->_capsule != _capsule || o->_most != _most) return NO;
  for (int i = 0; i < 4; i++) if (o->_four[i] != _four[i] && ![o->_four[i] isEqual:_four[i]]) return NO;
  return YES;
}
- (NSUInteger)hash { return _capsule + 2 * _four[0].hash; }
@end
static char kCorners;
static BOOL gCorners;  // Whether any view has a configuration: a layout should cost nothing without one.
static const CACornerMask kMasks[4] = {kCALayerMinXMinYCorner, kCALayerMaxXMinYCorner, kCALayerMinXMaxYCorner, kCALayerMaxXMaxYCorner};
// Corners in the order of `kMasks`.
static CGFloat RadiusOf(UIView *v, int corner) {
  UICornerConfiguration *c = objc_getAssociatedObject(v, &kCorners);
  CGSize s = v.bounds.size;
  CGFloat half = MIN(s.width, s.height) / 2;
  if (!c) return v.layer.maskedCorners & kMasks[corner] ? MIN(half, v.layer.cornerRadius) : 0;
  if (c->_capsule) return MIN(half, c->_most);
  UICornerRadius *r = c->_four[corner];
  if (!r) return 0;
  CGFloat radius = r->_least;
  if (r->_concentric) {
    UIView *around = v.superview;
    while (around && !objc_getAssociatedObject(around, &kCorners) && !(around.layer.cornerRadius > 0) && ![around isKindOfClass:[UIWindow class]]) around = around.superview;
    if (around) {
      CGSize outer = around.bounds.size;
      CGFloat its = RadiusOf(around, corner);
      // The corners of the display itself, for views near the edge of the screen.
      if (its == 0 && [around isKindOfClass:[UIWindow class]] && SIMScreenSafeArea().bottom > 0 && CGSizeEqualToSize(outer, SIMWindowBounds().size)) its = SIMSystemVersion() >= 27 ? 62 : 55;
      CGRect f = [v convertRect:v.bounds toView:around];
      CGFloat x = corner & 1 ? outer.width - CGRectGetMaxX(f) : f.origin.x, y = corner & 2 ? outer.height - CGRectGetMaxY(f) : f.origin.y;
      radius = MAX(radius, its - MAX(0, MAX(x, y)));
    }
  }
  return MIN(half, radius);
}
void SIMRoundCorners(UIView *v) {
  if (!gCorners || !objc_getAssociatedObject(v, &kCorners)) return;
  CGFloat most = 0;
  CACornerMask m = 0;
  for (int i = 0; i < 4; i++) { CGFloat r = RadiusOf(v, i); if (r > 0) m |= kMasks[i]; most = MAX(most, r); }
  v.layer.cornerRadius = most;
  v.layer.maskedCorners = most > 0 ? m : 15;
}
static NSHashTable *gConcentric;  // the views whose corners depend on the views around them
void SIMMovedCorners(UIView *v) {
  if (!gCorners) return;
  for (UIView *c in gConcentric) if ([c isDescendantOfView:v]) [c setNeedsLayout];
}
@implementation UIView (UICornerConfiguration)
- (UICornerConfiguration *)cornerConfiguration { return objc_getAssociatedObject(self, &kCorners) ?: [UICornerConfiguration configurationWithUniformRadius:[UICornerRadius fixedRadius:0]]; }
- (void)setCornerConfiguration:(UICornerConfiguration *)c {
  if (!c && objc_getAssociatedObject(self, &kCorners)) { self.layer.cornerRadius = 0; self.layer.maskedCorners = 15; }
  gCorners |= c != nil;
  objc_setAssociatedObject(self, &kCorners, c, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
  BOOL follows = NO;
  for (int i = 0; c && i < 4; i++) follows |= c->_four[i] && c->_four[i]->_concentric;
  if (follows && !gConcentric) gConcentric = [NSHashTable weakObjectsHashTable];
  if (follows) [gConcentric addObject:self]; else [gConcentric removeObject:self];
  [self setNeedsLayout];
  SIMMovedCorners(self);
}
- (CGFloat)effectiveRadiusForCorner:(UIRectCorner)corner {
  CGFloat r = CGFLOAT_MAX;
  for (int i = 0; i < 4; i++) if (corner & (1u << i)) r = MIN(r, RadiusOf(self, i));
  return r == CGFLOAT_MAX ? 0 : r;
}
@end

@interface UIVisualEffectBackdropView : UIView @end
@implementation UIVisualEffectBackdropView
+ (Class)layerClass { return CABackdropLayer.class; }
@end
// What interactive glass does under a finger, as measured on test-apps/14-glass-uikit, `-page press`, on iOS 27.2: it grows and
// lights up, with everything on it. The stretch towards a finger that moves away, a point or two, is left out.
static char kLight;
void SIMReactToTouch(UIView *v, BOOL down, CGFloat radius, CGFloat tint) {
  if (!v) return;  // the glass was let go while a finger lay on it
  CALayer *l = v.layer;
  NSArray<CALayer *> *lights = objc_getAssociatedObject(v, &kLight);
  CGSize z = l.bounds.size;
  CGFloat longer = MAX(z.width, z.height), shorter = MIN(z.width, z.height);
  if (longer <= 0 || (!down && !lights)) return;
  // The longer side gains 16 points, a little less where it is long (14 on a tab bar), and 4 where the glass is large.
  CGFloat most = 16 - 0.0055 * longer, gain = (most + (4 - most) * MIN(MAX((shorter - 62) / (160 - 62), 0), 1)) / longer;
  // On top of the scale that the app gave it.
  CGFloat own = [[l valueForKeyPath:@"transform.scale"] doubleValue], now = [l animationForKey:@"simPress"] ? [[l.presentationLayer valueForKeyPath:@"transform.scale"] doubleValue] - own : 0;
  // Released, small pieces swing further.
  CGFloat speed = down ? 25 : 21, damping = down ? 0.62 : 0.62 - 0.25 * MIN(MAX((gain - 0.095) / 0.175, 0), 1);
  CASpringAnimation *a = [CASpringAnimation animationWithKeyPath:@"transform.scale"];
  a.mass = 1; a.stiffness = speed * speed; a.damping = 2 * damping * speed;
  a.additive = YES;
  a.fromValue = @(now); a.toValue = @(down ? own * gain : 0);
  a.duration = a.settlingDuration;
  a.removedOnCompletion = !down;
  a.fillMode = down ? kCAFillModeForwards : kCAFillModeRemoved;
  [l addAnimation:a forKey:@"simPress"];
  // A white veil, which turns dark labels gray, most on small pieces, and light added on top. The stronger its tint, the more of it is light.
  CGFloat small = MIN(MAX((160 - longer) / 60, 0), 1), large = MIN(MAX((longer - 160) / 160, 0), 1);
  CGFloat veil = (1 - tint) * (0.093 + 0.294 * small - 0.033 * large), added = tint * 0.106 + (1 - tint) * (0.052 - 0.027 * small - 0.044 * large);
  [CATransaction begin];
  [CATransaction setDisableActions:YES];
  if (!lights) {
    lights = @[ [CALayer layer], [CALayer layer] ];
    lights[1].compositingFilter = @"plusL";
    for (CALayer *light in lights) { light.backgroundColor = UIColor.whiteColor.CGColor; light.zPosition = 1000; light.opacity = 0; }
    objc_setAssociatedObject(v, &kLight, lights, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
  }
  [CATransaction setCompletionBlock:^{ for (CALayer *light in lights) if (light.opacity == 0) [light removeFromSuperlayer]; }];
  for (CALayer *light in lights) {
    if (down) {
      light.frame = l.bounds;
      light.cornerRadius = radius;
      light.cornerCurve = kCACornerCurveContinuous;
      if (light.superlayer != l) [l addSublayer:light];
    }
    float from = [light animationForKey:@"simPress"] ? light.presentationLayer.opacity : light.opacity;
    light.opacity = !down ? 0 : light == lights[0] ? veil : added;
    CABasicAnimation *o = [CABasicAnimation animationWithKeyPath:@"opacity"];
    o.fromValue = @(from); o.toValue = @(light.opacity);
    o.duration = down ? 0.08 : 0.45;
    o.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseOut];
    [light addAnimation:o forKey:@"simPress"];
  }
  [CATransaction commit];
}
// Watches the touches on interactive glass without taking part.
@interface SIMGlassPress : UIGestureRecognizer @property(nonatomic, weak) UIView *back; @end
@implementation SIMGlassPress { NSUInteger _fingers; }
- (instancetype)init { if ((self = [super initWithTarget:nil action:NULL])) { self.cancelsTouchesInView = self.delaysTouchesBegan = self.delaysTouchesEnded = NO; } return self; }
- (BOOL)canPreventGestureRecognizer:(UIGestureRecognizer *)o { return NO; }
- (BOOL)canBePreventedByGestureRecognizer:(UIGestureRecognizer *)o { return NO; }
- (void)grow:(BOOL)up { UIVisualEffect *e = [self.view isKindOfClass:UIVisualEffectView.class] ? ((UIVisualEffectView *)self.view).effect : nil;
  SIMReactToTouch(self.view, up, self.back.layer.cornerRadius, [e isKindOfClass:UIGlassEffect.class] && ((UIGlassEffect *)e).tintColor ? CGColorGetAlpha([((UIGlassEffect *)e).tintColor resolvedColorWithTraitCollection:self.view.traitCollection].CGColor) : 0);  }
- (void)touchesBegan:(NSSet<UITouch *> *)t withEvent:(UIEvent *)e { if (!_fingers) [self grow:YES]; _fingers += t.count; }
- (void)simGone:(NSUInteger)n { if (!_fingers) return; _fingers -= MIN(n, _fingers); if (!_fingers) { [self grow:NO]; self.state = UIGestureRecognizerStateFailed; } }
- (void)touchesEnded:(NSSet<UITouch *> *)t withEvent:(UIEvent *)e { [self simGone:t.count]; }
- (void)touchesCancelled:(NSSet<UITouch *> *)t withEvent:(UIEvent *)e { [self simGone:t.count]; }
- (void)reset { [super reset]; [self simGone:_fingers]; }
@end

@implementation UIVisualEffectView { UIView *_back; BOOL _capsule; SIMGlassPress *_press; NSString *_group; }
// Private in UIKit, used by key: effects of one group see the same picture behind them. Only kept.
- (NSString *)_groupName { return _group; }
- (void)_setGroupName:(NSString *)n { _group = [n copy]; }
- (NSString *)groupName { return _group; }
- (void)setGroupName:(NSString *)n { _group = [n copy]; }
- (instancetype)initWithFrame:(CGRect)f { if ((self = [super initWithFrame:f])) [self simSetUp:nil]; return self; }
- (instancetype)initWithEffect:(UIVisualEffect *)e { if ((self = [super initWithFrame:CGRectZero])) [self simSetUp:e]; return self; }
- (instancetype)initWithCoder:(NSCoder *)coder {
  if ((self = [super initWithCoder:coder])) {  // by way of initWithFrame:
    NSNumber *blur = SIMNibCreationValue(coder, @"blurEffectStyle"), *vibrancy = SIMNibCreationValue(coder, @"vibrancyEffectStyle");
    if (blur) {
      UIBlurEffect *b = [UIBlurEffect effectWithStyle:blur.integerValue];
      self.effect = vibrancy ? [UIVibrancyEffect effectForBlurEffect:b style:vibrancy.integerValue] : b;
    }
  }
  return self;
}
- (void)simSetUp:(UIVisualEffect *)e {
  // The effect sits on a view of its own, so that the content is always above it.
  _back = [[UIVisualEffectBackdropView alloc] initWithFrame:self.bounds];
  _back.userInteractionEnabled = NO;
  _contentView = [[UIView alloc] initWithFrame:self.bounds];
  _contentView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
  [self addSubview:_back];
  [self addSubview:_contentView];
  _effect = [e copy];
  if (e) [self simOffer];
  [self simEffect];
}
- (void)setEffect:(UIVisualEffect *)e { _effect = [e copy]; [self simOffer]; [self simEffect]; [self setNeedsLayout]; [_contentView simPaintOnGlass]; }
- (void)traitCollectionDidChange:(UITraitCollection *)o { [super traitCollectionDidChange:o]; [self simEffect]; }
// A blur's parts can be read from its layer, and an app can keep just some of them.
- (void)simOffer {
  CABackdropLayer *l = (CABackdropLayer *)_back.layer;
  if (l.simOwnFilters) l.filters = nil;
  if ([_effect isKindOfClass:[UIBlurEffect class]]) [l simOfferFilters];
  else [l simKeepFilters:nil];
}
- (void)simEffect {
  BOOL glass = [_effect isKindOfClass:[UIGlassEffect class]], blur = [_effect isKindOfClass:[UIBlurEffect class]];
  UIGlassEffect *g = glass ? (UIGlassEffect *)_effect : nil;
  SIMSetGlass(_back, !glass ? SR_GLASS_NONE : g->_style == UIGlassEffectStyleClear ? SR_GLASS_CLEAR : SR_GLASS_REGULAR, g.tintColor);
  UIColor *plain = [_effect isKindOfClass:[UIColorEffect class]] ? ((UIColorEffect *)_effect)->_color : nil;
  if (_back.backgroundColor != plain) _back.backgroundColor = plain;
  BOOL presses = g.interactive && SIMSystemVersion() >= 26;
  if (presses && !_press) { _press = [SIMGlassPress new]; _press.back = _back; [self addGestureRecognizer:_press]; }
  else if (!presses && _press) { [self removeGestureRecognizer:_press]; SIMReactToTouch(self, NO, 0, 0); _press = nil; }
  UITraitCollection *t = self.traitCollection;
  SrMaterialKind kind = SR_MATERIAL_REGULAR;
  if (blur) {
    static const SrMaterialKind kinds[] = {SR_MATERIAL_ULTRA_THIN, SR_MATERIAL_THIN, SR_MATERIAL_REGULAR, SR_MATERIAL_THICK, SR_MATERIAL_BAR};
    UIBlurEffectStyle s = ((UIBlurEffect *)_effect)->_style;
    if (s >= UIBlurEffectStyleSystemUltraThinMaterial) kind = kinds[(s - UIBlurEffectStyleSystemUltraThinMaterial) % 5];
    // The styles from before iOS 13 are not measured. They look roughly like these.
    else kind = s == UIBlurEffectStyleExtraLight || s == UIBlurEffectStyleProminent ? SR_MATERIAL_THICK : SR_MATERIAL_REGULAR;
    t = TraitsOf((UIBlurEffect *)_effect, t);
  }
  SIMSetMaterial(_back.layer, kind, t, blur && !((CABackdropLayer *)_back.layer).simOwnFilters);
  // Vibrancy keeps only the shape of the content and gives it a colour of its own.
  double m[20] = {1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0};
  if ([_effect isKindOfClass:[UIVibrancyEffect class]]) {
    CGFloat c[4];
    [[(UIVibrancyEffect *)_effect simColorIn:t] getRed:&c[0] green:&c[1] blue:&c[2] alpha:&c[3]];
    m[0] = m[6] = m[12] = 0;
    m[4] = c[0]; m[9] = c[1]; m[14] = c[2]; m[18] = c[3];
  }
  [_contentView.layer simSet:SR_COLOR_MATRIX values:m count:20];
  BOOL container = [_effect isKindOfClass:[UIGlassContainerEffect class]];
  // Zero would mean no container.
  [_contentView.layer simSet:SR_GLASS_SPACING number:container ? MAX(((UIGlassContainerEffect *)_effect).spacing, 0.01) : 0];
}
- (void)layoutSubviews {
  [super layoutSubviews];
  CGRect b = self.bounds;
  _back.frame = b;
  CALayer *l = self.layer, *k = _back.layer;
  BOOL glass = [_effect isKindOfClass:[UIGlassEffect class]];
  k.cornerRadius = l.cornerRadius > 0 || !glass ? l.cornerRadius : MIN(b.size.width, b.size.height) / 2;
  k.cornerCurve = l.cornerCurve;
  k.maskedCorners = l.maskedCorners;
}
- (NSArray *)simAccessibilityChildren { return @[ _contentView ]; }
@end
