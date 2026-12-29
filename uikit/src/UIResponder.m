#import "UIKitPrivate.h"

NSNotificationName const UIKeyboardWillShowNotification = @"UIKeyboardWillShowNotification";
NSNotificationName const UIKeyboardDidShowNotification = @"UIKeyboardDidShowNotification";
NSNotificationName const UIKeyboardWillHideNotification = @"UIKeyboardWillHideNotification";
NSNotificationName const UIKeyboardDidHideNotification = @"UIKeyboardDidHideNotification";
NSNotificationName const UIKeyboardWillChangeFrameNotification = @"UIKeyboardWillChangeFrameNotification";
NSNotificationName const UIKeyboardDidChangeFrameNotification = @"UIKeyboardDidChangeFrameNotification";
NSString *const UIKeyboardFrameBeginUserInfoKey = @"UIKeyboardFrameBeginUserInfoKey";
NSString *const UIKeyboardFrameEndUserInfoKey = @"UIKeyboardFrameEndUserInfoKey";
NSString *const UIKeyboardAnimationDurationUserInfoKey = @"UIKeyboardAnimationDurationUserInfoKey";
NSString *const UIKeyboardAnimationCurveUserInfoKey = @"UIKeyboardAnimationCurveUserInfoKey";
NSString *const UIKeyboardIsLocalUserInfoKey = @"UIKeyboardIsLocalUserInfoKey";

@implementation UIResponder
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
- (CGPoint)simPoint:(CGPoint)p in:(UIView *)v { return v && v != self.window ? [v convertPoint:p fromView:self.window] : p; }
- (CGPoint)locationInView:(UIView *)v { return [self simPoint:self.simLocation in:v]; }
- (CGPoint)previousLocationInView:(UIView *)v { return [self simPoint:self.simPrevious in:v]; }
@end

@implementation UIEvent
- (UIEventType)type { return UIEventTypeTouches; }
- (NSSet *)touchesForView:(UIView *)v {
  NSMutableSet *out = [NSMutableSet new];
  for (UITouch *t in self.allTouches) if (t.view == v) [out addObject:t];
  return out.count ? out : nil;
}
@end
