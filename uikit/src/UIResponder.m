#import "UIKitPrivate.h"


@implementation UIResponder { SIM_SWIFT_HALF }
- (UIResponder *)nextResponder { return nil; }
- (BOOL)canBecomeFirstResponder { return NO; }
- (BOOL)canResignFirstResponder { return YES; }
- (BOOL)isFirstResponder { return UIApplication.sharedApplication.simFirstResponder == self; }
- (BOOL)becomeFirstResponder {
  if (self.isFirstResponder) return YES;
  if (!self.canBecomeFirstResponder) return NO;
  UIResponder *old = UIApplication.sharedApplication.simFirstResponder;
  if (old && ![old resignFirstResponder]) return NO;
  UIApplication.sharedApplication.simFirstResponder = self;
  return YES;
}
- (BOOL)resignFirstResponder {
  if (!self.isFirstResponder) return YES;
  if (!self.canResignFirstResponder) return NO;
  UIApplication.sharedApplication.simFirstResponder = nil;
  return YES;
}
- (void)touchesBegan:(NSSet *)t withEvent:(UIEvent *)e { [self.nextResponder touchesBegan:t withEvent:e]; }
- (void)touchesMoved:(NSSet *)t withEvent:(UIEvent *)e { [self.nextResponder touchesMoved:t withEvent:e]; }
- (void)touchesEnded:(NSSet *)t withEvent:(UIEvent *)e { [self.nextResponder touchesEnded:t withEvent:e]; }
- (void)touchesCancelled:(NSSet *)t withEvent:(UIEvent *)e { [self.nextResponder touchesCancelled:t withEvent:e]; }
- (void)motionBegan:(UIEventSubtype)m withEvent:(UIEvent *)e { [self.nextResponder motionBegan:m withEvent:e]; }
- (void)motionEnded:(UIEventSubtype)m withEvent:(UIEvent *)e { [self.nextResponder motionEnded:m withEvent:e]; }
- (void)motionCancelled:(UIEventSubtype)m withEvent:(UIEvent *)e { [self.nextResponder motionCancelled:m withEvent:e]; }
- (void)remoteControlReceivedWithEvent:(UIEvent *)e { [self.nextResponder remoteControlReceivedWithEvent:e]; }
- (UIView *)inputView { return nil; }
- (UIView *)inputAccessoryView { return nil; }
- (void)reloadInputViews {}
- (BOOL)canPerformAction:(SEL)a withSender:(id)s { return [self respondsToSelector:a]; }
- (id)targetForAction:(SEL)a withSender:(id)s {
  for (UIResponder *r = self; r; r = r.nextResponder) if ([r canPerformAction:a withSender:s]) return r;
  return nil;
}
- (NSArray<UIKeyCommand *> *)keyCommands { return nil; }
- (void)buildMenuWithBuilder:(id<UIMenuBuilder>)b {}
@end

@implementation UITouch
- (UITouchType)type { return UITouchTypeDirect; }
- (CGFloat)majorRadius { return 20; }
- (CGFloat)majorRadiusTolerance { return 0; }
- (CGFloat)force { return 0; }
- (CGFloat)maximumPossibleForce { return 0; }
- (CGFloat)altitudeAngle { return M_PI_2; }
- (CGFloat)azimuthAngleInView:(UIView *)v { return 0; }
- (CGVector)azimuthUnitVectorInView:(UIView *)v { return CGVectorMake(1, 0); }
- (CGPoint)preciseLocationInView:(UIView *)v { return [self locationInView:v]; }
- (CGPoint)precisePreviousLocationInView:(UIView *)v { return [self previousLocationInView:v]; }
- (CGPoint)simPoint:(CGPoint)p in:(UIView *)v { return v && v != self.window ? [v convertPoint:p fromView:self.window] : p; }
- (CGPoint)locationInView:(UIView *)v { return [self simPoint:self.simLocation in:v]; }
- (CGPoint)previousLocationInView:(UIView *)v { return [self simPoint:self.simPrevious in:v]; }
@end

@implementation UIEvent
- (UIEventType)type { return UIEventTypeTouches; }
- (UIEventSubtype)subtype { return UIEventSubtypeNone; }
- (UIEventButtonMask)buttonMask { return 0; }
- (NSSet *)simTouches:(BOOL (^)(UITouch *))fits {
  NSSet *out = [self.allTouches objectsPassingTest:^BOOL(UITouch *t, BOOL *stop) { return fits(t); }];
  return out.count ? out : nil;
}
- (NSSet *)touchesForWindow:(UIWindow *)w { return [self simTouches:^BOOL(UITouch *t) { return t.window == w; }]; }
- (NSSet *)touchesForGestureRecognizer:(UIGestureRecognizer *)g { return [self simTouches:^BOOL(UITouch *t) { return [t.gestureRecognizers containsObject:g]; }]; }
- (NSArray *)coalescedTouchesForTouch:(UITouch *)t { return @[ t ]; }
- (NSArray *)predictedTouchesForTouch:(UITouch *)t { return @[]; }
- (NSSet *)touchesForView:(UIView *)v {
  NSMutableSet *out = [NSMutableSet new];
  for (UITouch *t in self.allTouches) if (t.view == v) [out addObject:t];
  return out.count ? out : nil;
}
@end
