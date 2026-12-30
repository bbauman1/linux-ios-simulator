// The wide, faint shadow of a menu, which cards and popovers have in a wide window too.
#import "UIKitPrivate.h"

@implementation SIMPanelShadow { UIView *_view; CAShapeLayer *_hole; BOOL _small, _green; }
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
// Of a card on iOS 27.2: wider and a little green.
- (void)green {
  _green = YES;
  _view.layer.shadowRadius = 40; _view.layer.shadowOpacity = 0.108;
  _view.layer.shadowColor = [UIColor colorWithRed:0.055 green:0.205 blue:0 alpha:1].CGColor;
  [_view.layer simSet:SR_BLEND_MODE number:SR_BLEND_NORMAL];
}
- (void)small {
  _small = YES;
  _view.layer.shadowRadius = 12; _view.layer.shadowOffset = CGSizeMake(0, 3); _view.layer.shadowOpacity = 0.1;
  [_view.layer simSet:SR_BLEND_MODE number:SR_BLEND_NORMAL];
}
- (void)around:(UIBezierPath *)shape in:(CGRect)frame {
  self.frame = frame;
  _view.frame = self.bounds;
  _view.layer.shadowPath = (_small ? shape : [UIBezierPath bezierPathWithRect:CGRectInset(shape.bounds, _green ? -40 : -44.4, _green ? -40 : -44.4)]).CGPath;
  UIBezierPath *all = [UIBezierPath bezierPathWithRect:CGRectInset(self.bounds, -400, -400)];
  [all appendPath:shape];
  _hole.path = all.CGPath;
}
@end
