// Pointer styles are kept but never shown: the simulated iPhone has no pointer.
#import "UIKitPrivate.h"

@implementation UIPointerRegionRequest
@end
@implementation UIPointerInteraction
@synthesize view = _view;
- (instancetype)init { return [self initWithDelegate:nil]; }
- (instancetype)initWithDelegate:(id<UIPointerInteractionDelegate>)d { if ((self = [super init])) { _delegate = d; _enabled = YES; } return self; }
- (void)willMoveToView:(UIView *)v {}
- (void)didMoveToView:(UIView *)v { _view = v; }
- (void)invalidate {}
@end
@implementation UIPointerRegion
+ (instancetype)regionWithRect:(CGRect)r identifier:(id<NSObject>)i { UIPointerRegion *p = [self new]; p->_rect = r; p->_identifier = i; return p; }
- (id)copyWithZone:(NSZone *)z { UIPointerRegion *p = [[self class] regionWithRect:_rect identifier:_identifier]; p.latchingAxes = _latchingAxes; return p; }
- (BOOL)isEqual:(id)o { return [o isKindOfClass:[UIPointerRegion class]] && CGRectEqualToRect(_rect, [o rect]) && (_identifier == [o identifier] || [_identifier isEqual:[o identifier]]); }
- (NSUInteger)hash { return (NSUInteger)(_rect.origin.x * 31 + _rect.origin.y) ^ _identifier.hash; }
@end
@implementation UIPointerEffect
+ (instancetype)effectWithPreview:(UITargetedPreview *)p { UIPointerEffect *e = [self new]; e->_preview = [p copy]; return e; }
- (id)copyWithZone:(NSZone *)z { return [[self class] effectWithPreview:_preview]; }
@end
@implementation UIPointerHighlightEffect
@end
@implementation UIPointerLiftEffect
@end
@implementation UIPointerHoverEffect
- (instancetype)init { if ((self = [super init])) { _preferredTintMode = UIPointerEffectTintModeOverlay; _prefersScaledContent = YES; } return self; }
- (id)copyWithZone:(NSZone *)z {
  UIPointerHoverEffect *e = [super copyWithZone:z];
  e.preferredTintMode = _preferredTintMode; e.prefersShadow = _prefersShadow; e.prefersScaledContent = _prefersScaledContent;
  return e;
}
@end
// Nothing reads shapes or styles back, in UIKit's own interface either.
@implementation UIPointerShape
+ (instancetype)shapeWithPath:(UIBezierPath *)p { return [self new]; }
+ (instancetype)shapeWithRoundedRect:(CGRect)r { return [self new]; }
+ (instancetype)shapeWithRoundedRect:(CGRect)r cornerRadius:(CGFloat)c { return [self new]; }
+ (instancetype)beamWithPreferredLength:(CGFloat)l axis:(UIAxis)a { return [self new]; }
- (id)copyWithZone:(NSZone *)z { return self; }
@end
@implementation UIPointerStyle
+ (instancetype)styleWithEffect:(UIPointerEffect *)e shape:(UIPointerShape *)s { return [self new]; }
+ (instancetype)styleWithShape:(UIPointerShape *)s constrainedAxes:(UIAxis)a { return [self new]; }
+ (instancetype)hiddenPointerStyle { return [self new]; }
+ (instancetype)systemPointerStyle { return [self new]; }
- (instancetype)init { if ((self = [super init])) _accessories = @[]; return self; }
- (id)copyWithZone:(NSZone *)z { UIPointerStyle *s = [[self class] new]; s.accessories = _accessories; return s; }
@end
#define PLACE(name, turns) const UIPointerAccessoryPosition UIPointerAccessoryPosition##name = {21, turns * M_PI_4}
PLACE(Top, 0); PLACE(TopRight, 1); PLACE(Right, 2); PLACE(BottomRight, 3); PLACE(Bottom, 4); PLACE(BottomLeft, 5); PLACE(Left, 6); PLACE(TopLeft, 7);
@implementation UIPointerAccessory
+ (instancetype)accessoryWithShape:(UIPointerShape *)s position:(UIPointerAccessoryPosition)p { UIPointerAccessory *a = [self new]; a->_shape = s; a->_position = p; return a; }
+ (instancetype)arrowAccessoryWithPosition:(UIPointerAccessoryPosition)p {
  UIBezierPath *arrow = [UIBezierPath bezierPath];
  [arrow moveToPoint:CGPointMake(0, -4)]; [arrow addLineToPoint:CGPointMake(5, 4)]; [arrow addLineToPoint:CGPointMake(-5, 4)]; [arrow closePath];
  UIPointerAccessory *a = [self accessoryWithShape:[UIPointerShape shapeWithPath:arrow] position:p];
  a.orientationMatchesAngle = YES;
  return a;
}
- (id)copyWithZone:(NSZone *)z { UIPointerAccessory *a = [[self class] accessoryWithShape:_shape position:_position]; a.orientationMatchesAngle = _orientationMatchesAngle; return a; }
@end

@implementation UIToolTipConfiguration
+ (instancetype)configurationWithToolTip:(NSString *)t { return [self configurationWithToolTip:t inRect:CGRectNull]; }
+ (instancetype)configurationWithToolTip:(NSString *)t inRect:(CGRect)r { UIToolTipConfiguration *c = [self new]; c->_toolTip = [t copy]; c->_sourceRect = r; return c; }
@end
@implementation UIToolTipInteraction
@synthesize view = _view;
- (instancetype)init { if ((self = [super init])) _enabled = YES; return self; }
- (instancetype)initWithDefaultToolTip:(NSString *)t { if ((self = [self init])) _defaultToolTip = [t copy]; return self; }
- (void)willMoveToView:(UIView *)v { _view = v; }
- (void)didMoveToView:(UIView *)v {}
@end
@implementation UIControl (UIToolTip)
- (UIToolTipInteraction *)toolTipInteraction { for (id i in self.interactions) if ([i isKindOfClass:[UIToolTipInteraction class]]) return i; return nil; }
- (NSString *)toolTip { return self.toolTipInteraction.defaultToolTip; }
- (void)setToolTip:(NSString *)t {
  UIToolTipInteraction *i = self.toolTipInteraction;
  if (i && t) i.defaultToolTip = t;
  else if (i) [self removeInteraction:i];
  else if (t) [self addInteraction:[[UIToolTipInteraction alloc] initWithDefaultToolTip:t]];
}
@end
