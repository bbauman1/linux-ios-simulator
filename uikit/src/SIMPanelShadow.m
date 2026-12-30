// The wide, faint shadow of a menu, which cards and popovers have in a wide window too.
#import "UIKitPrivate.h"

@implementation SIMPanelShadow { UIView *_view; CAShapeLayer *_hole; BOOL _small; }
- (instancetype)initWithFrame:(CGRect)f {
  if ((self = [super initWithFrame:f])) {
    self.userInteractionEnabled = NO;
    _view = [UIView new];
    // Fitted to Apple's menus. The blend mode is made for this shadow.
    _view.layer.shadowRadius = 37.5; _view.layer.shadowOffset = CGSizeZero;
    [_view.layer simSet:SR_BLEND_MODE number:SR_BLEND_MENU_SHADOW];
    _hole = [CAShapeLayer new];
    _hole.fillRule = kCAFillRuleEvenOdd;
    _view.layer.mask = _hole;
    [self addSubview:_view];
    self.strength = 1;
  }
  return self;
}
- (void)setStrength:(CGFloat)s { _strength = s; _view.layer.shadowOpacity = 0.087 * s; }
- (void)small {
  _small = YES;
  _view.layer.shadowRadius = 12; _view.layer.shadowOffset = CGSizeMake(0, 3); _view.layer.shadowOpacity = 0.1;
  [_view.layer simSet:SR_BLEND_MODE number:SR_BLEND_NORMAL];
}
- (void)around:(UIBezierPath *)shape in:(CGRect)frame {
  self.frame = frame;
  _view.frame = self.bounds;
  _view.layer.shadowPath = (_small ? shape : [UIBezierPath bezierPathWithRect:CGRectInset(shape.bounds, -44.4, -44.4)]).CGPath;
  UIBezierPath *all = [UIBezierPath bezierPathWithRect:CGRectInset(self.bounds, -400, -400)];
  [all appendPath:shape];
  _hole.path = all.CGPath;
}
@end
