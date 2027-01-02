#import "UIKitPrivate.h"


@implementation UIResponder { SIM_SWIFT_HALF }
- (UIResponder *)nextResponder { return nil; }
- (NSUserActivity *)userActivity { return objc_getAssociatedObject(self, @selector(userActivity)); }
- (void)setUserActivity:(NSUserActivity *)a { objc_setAssociatedObject(self, @selector(userActivity), a, OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (void)restoreUserActivityState:(NSUserActivity *)a {}
- (void)updateUserActivityState:(NSUserActivity *)a {}
- (UITextInputMode *)textInputMode { return UITextInputMode.currentInputMode; }
- (NSString *)textInputContextIdentifier { return nil; }
- (BOOL)canBecomeFirstResponder { return NO; }
- (BOOL)canResignFirstResponder { return YES; }
- (BOOL)isFirstResponder { return UIApplication.sharedApplication.simFirstResponder == self; }
- (BOOL)becomeFirstResponder {
  if (self.isFirstResponder) return YES;
  if (!self.canBecomeFirstResponder) return NO;
  UIResponder *old = UIApplication.sharedApplication.simFirstResponder;
  if (old && ![old resignFirstResponder]) return NO;
  UIApplication *app = UIApplication.sharedApplication;
  app.simFirstResponder = self;
  app.simSetAside = nil;
  UIWindow *w = [self isKindOfClass:[UIView class]] ? ((UIView *)self).window : nil;
  if (w && app.keyWindow && app.keyWindow != w) {
    if (app.simTouched == w) [w makeKeyWindow]; else app.simSetAside = w;
  }
  [NSNotificationCenter.defaultCenter postNotificationName:@"SIMFirstResponderDidChange" object:self];  // PencilKit's tools show with some responders
  return YES;
}
- (BOOL)resignFirstResponder {
  if (!self.isFirstResponder) return YES;
  if (!self.canResignFirstResponder) return NO;
  UIApplication.sharedApplication.simFirstResponder = nil;
  [NSNotificationCenter.defaultCenter postNotificationName:@"SIMFirstResponderDidChange" object:self];
  return YES;
}
- (void)touchesBegan:(NSSet *)t withEvent:(UIEvent *)e { [self.nextResponder touchesBegan:t withEvent:e]; }
- (void)touchesMoved:(NSSet *)t withEvent:(UIEvent *)e { [self.nextResponder touchesMoved:t withEvent:e]; }
- (void)touchesEnded:(NSSet *)t withEvent:(UIEvent *)e { [self.nextResponder touchesEnded:t withEvent:e]; }
- (void)touchesCancelled:(NSSet *)t withEvent:(UIEvent *)e { [self.nextResponder touchesCancelled:t withEvent:e]; }
- (void)touchesEstimatedPropertiesUpdated:(NSSet *)t {}
- (void)motionBegan:(UIEventSubtype)m withEvent:(UIEvent *)e { [self.nextResponder motionBegan:m withEvent:e]; }
- (void)motionEnded:(UIEventSubtype)m withEvent:(UIEvent *)e { [self.nextResponder motionEnded:m withEvent:e]; }
- (void)motionCancelled:(UIEventSubtype)m withEvent:(UIEvent *)e { [self.nextResponder motionCancelled:m withEvent:e]; }
- (void)remoteControlReceivedWithEvent:(UIEvent *)e { [self.nextResponder remoteControlReceivedWithEvent:e]; }
- (UIView *)inputView { return nil; }
- (UIView *)inputAccessoryView { return nil; }
- (void)reloadInputViews { if (self.isFirstResponder) SIMReloadKeyboard(); }
- (BOOL)canPerformAction:(SEL)a withSender:(id)s { return [self respondsToSelector:a]; }
- (id)targetForAction:(SEL)a withSender:(id)s {
  for (UIResponder *r = self; r; r = r.nextResponder) if ([r canPerformAction:a withSender:s]) return r;
  return nil;
}
- (NSArray<UIKeyCommand *> *)keyCommands { return nil; }
- (void)validateCommand:(UICommand *)c {}
- (void)buildMenuWithBuilder:(id<UIMenuBuilder>)b {}
/// A view that answers with the manager of a text view inside it gets that text view's own, as the question would go round in circles.
- (NSUndoManager *)undoManager {
  static char own, asked;
  if (objc_getAssociatedObject(self, &asked)) {
    NSUndoManager *m = objc_getAssociatedObject(self, &own);
    if (!m) { m = [NSUndoManager new]; objc_setAssociatedObject(self, &own, m, OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
    return m;
  }
  objc_setAssociatedObject(self, &asked, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
  NSUndoManager *m = self.nextResponder.undoManager;
  objc_setAssociatedObject(self, &asked, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
  return m;
}
- (UIEditingInteractionConfiguration)editingInteractionConfiguration { return UIEditingInteractionConfigurationDefault; }
- (void)simRunUndo:(dispatch_block_t)b { b(); }
- (void)dealloc {}  // its own, for apps that swap it
@end

// Swift apps have an undo manager of their own, which the Swift side reaches through this method.
@protocol SIMSwiftUndo
- (BOOL)simUndo:(NSInteger)step name:(NSString *)name run:(dispatch_block_t)run;
@end
BOOL SIMUndo(UIResponder *r, SIMUndoStep step, NSString *name, dispatch_block_t run) {
  if (!r) return NO;
  if ([r respondsToSelector:@selector(simUndo:name:run:)]) return [(id<SIMSwiftUndo>)r simUndo:step name:name ?: @"" run:run ?: ^{}];
  NSUndoManager *m = r.undoManager;
  if (!m) return NO;
  switch (step) {
    case SIMUndoRegister:
      [m registerUndoWithTarget:r selector:@selector(simRunUndo:) object:[run copy]];
      if (!m.isUndoing && !m.isRedoing) [m setActionName:name];
      return YES;
    case SIMUndoForget: [m removeAllActionsWithTarget:r]; return YES;
    case SIMUndoBack: if (!m.canUndo) return NO; [m undo]; return YES;
    case SIMUndoAgain: if (!m.canRedo) return NO; [m redo]; return YES;
  }
}
// What is typed after a document was saved is a step, and so a change, of its own.
static NSUInteger gSaves;
void SIMEndTypingSteps(void) { gSaves++; }
@implementation SIMTextUndo { NSUInteger _end, _saves; }
- (instancetype)initWithText:(UIResponder<SIMUndoableText> *)t { if ((self = [super init])) { _text = t; _end = NSNotFound; } return self; }
- (void)willReplace:(NSRange)r with:(NSString *)s {
  // Typing on where the last letter went belongs to the same step.
  BOOL on = r.length == 0 && r.location == _end && s.length && _saves == gSaves;
  _saves = gSaves;
  if (!on) [self keep:s.length ? @"Typing" : @"Delete"];
  _end = r.length || s.length ? (s.length ? r.location + s.length : NSNotFound) : _end;
}
- (void)keep:(NSString *)name {
  NSAttributedString *was = [_text.simUndoText copy];
  NSRange sel = _text.simUndoSelection;
  __weak SIMTextUndo *me = self;
  _used = YES;
  SIMUndo(_text, SIMUndoRegister, name, ^{
    SIMTextUndo *u = me;
    if (!u) return;
    [u keep:name];  // the opposite step
    u->_end = NSNotFound;
    [u.text simSetUndoText:was selection:sel];
  });
}
- (void)forget { _end = NSNotFound; if (_used) SIMUndo(_text, SIMUndoForget, nil, nil); _used = NO; }
@end

@implementation UITouch
- (UITouchType)type { return UITouchTypeDirect; }
- (NSNumber *)estimationUpdateIndex { return nil; }
- (UITouchProperties)estimatedProperties { return 0; }
- (UITouchProperties)estimatedPropertiesExpectingUpdates { return 0; }
- (CGFloat)rollAngle { return 0; }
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

#pragma mark - Apple's private parts
// Libraries read parts of Apple's views by their private names, and take nil for "not in this version". Here the names don't exist, and an
// exception would end the app.
static id PrivatePart(id me, NSString *key) {
  for (Class c = [me class]; c; c = class_getSuperclass(c)) {
    if (![NSStringFromClass(c) hasPrefix:@"UI"]) continue;
    static NSMutableSet *told;
    NSString *what = [NSString stringWithFormat:@"%@.%@", NSStringFromClass(c), key];
    if (![told containsObject:what]) { [(told = told ?: [NSMutableSet new]) addObject:what]; NSLog(@"tapsim: the app uses %@, which UIKit doesn't have here.", what); }
    return nil;
  }
  return nil;
}
@implementation UIResponder (SIMPrivateParts)
- (id)valueForUndefinedKey:(NSString *)key { return PrivatePart(self, key); }
// Setting one is ignored in UIKit's own classes. In an app's class it stays the error that a wrong outlet is.
- (void)setValue:(id)value forUndefinedKey:(NSString *)key {
  if ([NSStringFromClass([self class]) hasPrefix:@"UI"]) PrivatePart(self, key); else [super setValue:value forUndefinedKey:key];
}
@end
@implementation UIBarItem (SIMPrivateParts)
- (id)valueForUndefinedKey:(NSString *)key { return PrivatePart(self, key); }
@end
