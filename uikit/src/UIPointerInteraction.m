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
- (id)copyWithZone:(NSZone *)z { return self; }
@end
