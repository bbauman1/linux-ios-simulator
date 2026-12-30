#import <objc/runtime.h>
#import "UIKitPrivate.h"

@implementation UIVisualEffect
- (id)copyWithZone:(NSZone *)z { return self; }
@end
@implementation UIBlurEffect { @package UIBlurEffectStyle _style; }
+ (UIBlurEffect *)effectWithStyle:(UIBlurEffectStyle)s { UIBlurEffect *e = [self new]; e->_style = s; return e; }
- (BOOL)isEqual:(id)o { return [o isKindOfClass:[UIBlurEffect class]] && ((UIBlurEffect *)o)->_style == _style; }
- (NSUInteger)hash { return (NSUInteger)_style; }
@end
@implementation UIVibrancyEffect
+ (UIVibrancyEffect *)effectForBlurEffect:(UIBlurEffect *)b { return [self new]; }
+ (UIVibrancyEffect *)effectForBlurEffect:(UIBlurEffect *)b style:(UIVibrancyEffectStyle)s { return [self new]; }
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

@implementation UICornerRadius
+ (instancetype)fixedRadius:(CGFloat)r { UICornerRadius *c = [self new]; c->_simRadius = r; return c; }
+ (instancetype)containerConcentricRadius { return [self fixedRadius:0]; }
+ (instancetype)containerConcentricRadiusWithMinimum:(CGFloat)m { return [self fixedRadius:m]; }
@end
@implementation UICornerConfiguration { @package BOOL _capsule; CGFloat _most; UICornerRadius *_all; }
+ (instancetype)capsuleConfiguration { return [self capsuleConfigurationWithMaximumRadius:CGFLOAT_MAX]; }
+ (instancetype)capsuleConfigurationWithMaximumRadius:(CGFloat)m { UICornerConfiguration *c = [self new]; c->_capsule = YES; c->_most = m; return c; }
+ (instancetype)configurationWithUniformRadius:(UICornerRadius *)r { UICornerConfiguration *c = [self new]; c->_all = r; return c; }
- (id)copyWithZone:(NSZone *)z { return self; }
- (CGFloat)simRadiusFor:(CGSize)s { CGFloat half = MIN(s.width, s.height) / 2; return _capsule ? MIN(half, _most) : MIN(half, _all.simRadius); }
@end
@implementation UIView (UICornerConfiguration)
static char kCorners;
- (UICornerConfiguration *)cornerConfiguration { return objc_getAssociatedObject(self, &kCorners); }
- (void)setCornerConfiguration:(UICornerConfiguration *)c { objc_setAssociatedObject(self, &kCorners, c, OBJC_ASSOCIATION_RETAIN_NONATOMIC); [self setNeedsLayout]; }
@end

@interface UIVisualEffectBackdropView : UIView @end
@implementation UIVisualEffectBackdropView
+ (Class)layerClass { return CABackdropLayer.class; }
@end
@implementation UIVisualEffectView { UIView *_back; BOOL _capsule; }
- (instancetype)initWithFrame:(CGRect)f { return [self initSim:nil frame:f]; }
- (instancetype)initWithEffect:(UIVisualEffect *)e { return [self initSim:e frame:CGRectZero]; }
- (instancetype)initSim:(UIVisualEffect *)e frame:(CGRect)f {
  if ((self = [super initWithFrame:f])) {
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
  return self;
}
- (void)setEffect:(UIVisualEffect *)e { _effect = [e copy]; [self simOffer]; [self simEffect]; [self setNeedsLayout]; }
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
  UITraitCollection *t = self.traitCollection;
  SrMaterialKind kind = SR_MATERIAL_REGULAR;
  if (blur) {
    static const SrMaterialKind kinds[] = {SR_MATERIAL_ULTRA_THIN, SR_MATERIAL_THIN, SR_MATERIAL_REGULAR, SR_MATERIAL_THICK, SR_MATERIAL_BAR};
    UIBlurEffectStyle s = ((UIBlurEffect *)_effect)->_style;
    if (s >= UIBlurEffectStyleSystemUltraThinMaterial) kind = kinds[(s - UIBlurEffectStyleSystemUltraThinMaterial) % 5];
    // The styles from before iOS 13 are not measured. They look roughly like these.
    else kind = s == UIBlurEffectStyleExtraLight || s == UIBlurEffectStyleProminent ? SR_MATERIAL_THICK : SR_MATERIAL_REGULAR;
    BOOL light = s == UIBlurEffectStyleExtraLight || s == UIBlurEffectStyleLight || (s >= UIBlurEffectStyleSystemUltraThinMaterialLight && s <= UIBlurEffectStyleSystemChromeMaterialLight);
    BOOL dark = s == UIBlurEffectStyleDark || s >= UIBlurEffectStyleSystemUltraThinMaterialDark;
    if (light || dark) t = [UITraitCollection simStyle:dark ? UIUserInterfaceStyleDark : UIUserInterfaceStyleLight elevated:NO];
  }
  SIMSetMaterial(_back.layer, kind, t, blur && !((CABackdropLayer *)_back.layer).simOwnFilters);
  BOOL container = [_effect isKindOfClass:[UIGlassContainerEffect class]];
  // Zero would mean no container.
  [_contentView.layer simSet:SR_GLASS_SPACING number:container ? MAX(((UIGlassContainerEffect *)_effect).spacing, 0.01) : 0];
}
- (void)layoutSubviews {
  [super layoutSubviews];
  CGRect b = self.bounds;
  _back.frame = b;
  if (self.cornerConfiguration) self.layer.cornerRadius = [self.cornerConfiguration simRadiusFor:b.size];
  CALayer *l = self.layer, *k = _back.layer;
  BOOL glass = [_effect isKindOfClass:[UIGlassEffect class]];
  k.cornerRadius = l.cornerRadius > 0 || !glass ? l.cornerRadius : MIN(b.size.width, b.size.height) / 2;
  k.cornerCurve = l.cornerCurve;
  k.maskedCorners = l.maskedCorners;
}
- (NSArray *)simAccessibilityChildren { return @[ _contentView ]; }
@end
