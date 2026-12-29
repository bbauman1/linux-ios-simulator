#import "UIKitPrivate.h"

// How far the fingers move before the gesture begins. Estimates, not measured against Apple's yet.
static const CGFloat kPinchSlop = 8, kTurnSlop = 0.1, kEdge = 20;

// The line between the first two fingers, on the screen.
static CGPoint Span(UIGestureRecognizer *g) {
  CGPoint a = [g locationOfTouch:0 inView:nil], b = [g locationOfTouch:1 inView:nil];
  return CGPointMake(b.x - a.x, b.y - a.y);
}
static NSTimeInterval TimeOf(NSSet *touches) { return ((UITouch *)touches.anyObject).timestamp; }
// Both fingers have to stay down; the gesture ends when either lifts.
static void Lift(UIGestureRecognizer *g) { g.state = g.state == UIGestureRecognizerStatePossible ? UIGestureRecognizerStateFailed : UIGestureRecognizerStateEnded; }

@implementation UIPinchGestureRecognizer { CGFloat _length; NSTimeInterval _at; }
- (instancetype)initWithTarget:(id)t action:(SEL)a { if ((self = [super initWithTarget:t action:a])) _scale = 1; return self; }
- (void)reset { [super reset]; _length = _velocity = 0; _scale = 1; }
- (void)touchesBegan:(NSSet *)t withEvent:(UIEvent *)e {
  if (self.numberOfTouches != 2 || _length) return;
  CGPoint s = Span(self);
  _length = MAX(1, hypot(s.x, s.y)); _at = TimeOf(t);
}
- (void)touchesMoved:(NSSet *)t withEvent:(UIEvent *)e {
  if (self.numberOfTouches < 2 || !_length) return;
  CGPoint s = Span(self);
  CGFloat now = MAX(1, hypot(s.x, s.y));
  if (self.state == UIGestureRecognizerStatePossible) {
    if (fabs(now - _length) < kPinchSlop) return;
    _length = now; _at = TimeOf(t);  // starts at 1, so that content doesn't jump
    self.state = UIGestureRecognizerStateBegan;
    return;
  }
  CGFloat old = _scale;
  NSTimeInterval dt = TimeOf(t) - _at;
  _scale *= now / _length; _length = now;
  if (dt > 0) { _velocity = (_scale - old) / dt; _at += dt; }
  self.state = UIGestureRecognizerStateChanged;
}
- (void)touchesEnded:(NSSet *)t withEvent:(UIEvent *)e { Lift(self); }
@end

@implementation UIRotationGestureRecognizer { CGFloat _angle; BOOL _down; NSTimeInterval _at; }
- (void)reset { [super reset]; _down = NO; _rotation = _velocity = 0; }
- (void)touchesBegan:(NSSet *)t withEvent:(UIEvent *)e {
  if (self.numberOfTouches != 2 || _down) return;
  CGPoint s = Span(self);
  _angle = atan2(s.y, s.x); _down = YES; _at = TimeOf(t);
}
- (void)touchesMoved:(NSSet *)t withEvent:(UIEvent *)e {
  if (self.numberOfTouches < 2 || !_down) return;
  CGPoint s = Span(self);
  CGFloat now = atan2(s.y, s.x), turn = remainder(now - _angle, 2 * M_PI);
  NSTimeInterval dt = TimeOf(t) - _at;
  if (self.state == UIGestureRecognizerStatePossible) {
    if (fabs(turn) < kTurnSlop) return;
    _angle = now; _at += dt;
    self.state = UIGestureRecognizerStateBegan;
    return;
  }
  _angle = now; _rotation += turn;
  if (dt > 0) { _velocity = turn / dt; _at += dt; }
  self.state = UIGestureRecognizerStateChanged;
}
- (void)touchesEnded:(NSSet *)t withEvent:(UIEvent *)e { Lift(self); }
@end

@implementation UIScreenEdgePanGestureRecognizer
- (void)touchesBegan:(NSSet *)t withEvent:(UIEvent *)e {
  if (self.state == UIGestureRecognizerStatePossible) {
    CGPoint p = [self locationInView:nil];
    CGSize s = UIScreen.mainScreen.bounds.size;
    UIRectEdge at = (p.x < kEdge ? UIRectEdgeLeft : 0) | (p.x > s.width - kEdge ? UIRectEdgeRight : 0) | (p.y < kEdge ? UIRectEdgeTop : 0) | (p.y > s.height - kEdge ? UIRectEdgeBottom : 0);
    if (!(at & _edges)) { self.state = UIGestureRecognizerStateFailed; return; }
  }
  [super touchesBegan:t withEvent:e];
}
@end
