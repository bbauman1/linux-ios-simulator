#import "UIKitPrivate.h"

@interface UIAction ()
@property(nonatomic, copy) UIActionHandler simHandler;
@property(nonatomic, weak) id sender;
@end
@implementation UIAction
+ (instancetype)actionWithHandler:(UIActionHandler)h { UIAction *a = [self new]; a.simHandler = h; return a; }
+ (instancetype)actionWithTitle:(NSString *)t image:(UIImage *)i identifier:(NSString *)n handler:(UIActionHandler)h {
  UIAction *a = [self actionWithHandler:h];
  a.title = t; a.image = i;
  if (n) a->_identifier = [n copy];
  return a;
}
- (instancetype)init { if ((self = [super init])) { _title = @""; _identifier = NSUUID.UUID.UUIDString; } return self; }
- (id)copyWithZone:(NSZone *)z {
  UIAction *a = [UIAction actionWithTitle:_title image:_image identifier:_identifier handler:self.simHandler];
  return a;
}
- (void)simPerformFrom:(id)s { self.sender = s; if (self.simHandler) self.simHandler(self); }
@end

@interface SIMControlTarget : NSObject
@property(nonatomic, weak) id target;
@property(nonatomic) BOOL toResponderChain;  // the target was nil
@property(nonatomic) SEL selector;
@property(nonatomic, strong) UIAction *action;
@property(nonatomic) UIControlEvents events;
@end
@implementation SIMControlTarget
@end

static const CGFloat kTouchSlop = 70;  // how far a finger may stray and stay "inside"

@implementation UIControl { NSMutableArray<SIMControlTarget *> *_targets; UITouch *_touch; }
- (instancetype)initWithFrame:(CGRect)f {
  if ((self = [super initWithFrame:f])) { _targets = [NSMutableArray new]; _enabled = YES; }
  return self;
}
- (UIControlState)state {
  return (_highlighted ? UIControlStateHighlighted : 0) | (_enabled ? 0 : UIControlStateDisabled) | (_selected ? UIControlStateSelected : 0);
}
- (void)setEnabled:(BOOL)e { _enabled = e; self.userInteractionEnabled = e; [self simStateChanged]; }
- (void)setSelected:(BOOL)s { _selected = s; [self simStateChanged]; }
- (void)setHighlighted:(BOOL)h { if (h != _highlighted) { _highlighted = h; [self simStateChanged]; } }
- (void)simStateChanged { [self setNeedsLayout]; }

- (void)addTarget:(id)t action:(SEL)a forControlEvents:(UIControlEvents)e {
  for (SIMControlTarget *x in _targets)
    if (!x.action && x.target == t && x.toResponderChain == !t && sel_isEqual(x.selector, a)) { x.events |= e; return; }
  SIMControlTarget *x = [SIMControlTarget new];
  x.target = t; x.toResponderChain = !t; x.selector = a; x.events = e;
  [_targets addObject:x];
}
- (void)removeTarget:(id)t action:(SEL)a forControlEvents:(UIControlEvents)e {
  for (SIMControlTarget *x in [_targets copy]) {
    if (x.action || (t && x.target != t) || (a && !sel_isEqual(x.selector, a))) continue;
    x.events &= ~e;
    if (!x.events) [_targets removeObject:x];
  }
}
- (void)addAction:(UIAction *)a forControlEvents:(UIControlEvents)e {
  SIMControlTarget *x = [SIMControlTarget new];
  x.action = a; x.events = e;
  [_targets addObject:x];
}
- (NSSet *)allTargets {
  NSMutableSet *s = [NSMutableSet new];
  for (SIMControlTarget *x in _targets) if (!x.action) [s addObject:x.target ?: (id)[NSNull null]];
  return s;
}
- (NSArray *)actionsForTarget:(id)t forControlEvent:(UIControlEvents)e {
  NSMutableArray *a = [NSMutableArray new];
  for (SIMControlTarget *x in _targets)
    if (!x.action && x.target == t && (x.events & e)) [a addObject:NSStringFromSelector(x.selector)];
  return a.count ? a : nil;
}
- (void)sendAction:(SEL)a to:(id)t forEvent:(UIEvent *)e {
  [UIApplication.sharedApplication sendAction:a to:t from:self forEvent:e];
}
- (void)sendActionsForControlEvents:(UIControlEvents)e { [self simSend:e event:nil]; }
- (void)simSend:(UIControlEvents)e event:(UIEvent *)event {
  UIControl *keep = self;  // a handler may remove the control
  for (SIMControlTarget *x in [keep->_targets copy]) {
    if (!(x.events & e)) continue;
    if (x.action) { x.action.sender = keep; x.action.simHandler(x.action); }
    else if (x.target || x.toResponderChain) [keep sendAction:x.selector to:x.target forEvent:event];
  }
}

- (BOOL)beginTrackingWithTouch:(UITouch *)t withEvent:(UIEvent *)e { return YES; }
- (BOOL)continueTrackingWithTouch:(UITouch *)t withEvent:(UIEvent *)e { return YES; }
- (void)endTrackingWithTouch:(UITouch *)t withEvent:(UIEvent *)e {}
- (void)cancelTrackingWithEvent:(UIEvent *)e {}

- (void)touchesBegan:(NSSet *)ts withEvent:(UIEvent *)e {
  if (_touch) return;
  UITouch *t = ts.anyObject;
  if (![self beginTrackingWithTouch:t withEvent:e]) return;
  _touch = t;
  _tracking = _touchInside = YES;
  self.highlighted = YES;
  [self simSend:t.tapCount > 1 ? UIControlEventTouchDown | UIControlEventTouchDownRepeat : UIControlEventTouchDown event:e];
}
- (void)touchesMoved:(NSSet *)ts withEvent:(UIEvent *)e {
  if (!_touch || ![ts containsObject:_touch]) return;
  if (![self continueTrackingWithTouch:_touch withEvent:e]) { [self simStop]; return; }
  BOOL was = _touchInside;
  _touchInside = CGRectContainsPoint(CGRectInset(self.bounds, -kTouchSlop, -kTouchSlop), [_touch locationInView:self]);
  if (was != _touchInside) {
    self.highlighted = _touchInside;
    [self simSend:_touchInside ? UIControlEventTouchDragEnter : UIControlEventTouchDragExit event:e];
  }
  [self simSend:_touchInside ? UIControlEventTouchDragInside : UIControlEventTouchDragOutside event:e];
}
- (void)touchesEnded:(NSSet *)ts withEvent:(UIEvent *)e {
  if (!_touch || ![ts containsObject:_touch]) return;
  BOOL inside = _touchInside;
  [self endTrackingWithTouch:_touch withEvent:e];
  [self simStop];
  [self simSend:inside ? UIControlEventTouchUpInside : UIControlEventTouchUpOutside event:e];
  if (inside && self.simPrimaryOnTap) [self simSend:UIControlEventPrimaryActionTriggered event:e];
}
- (void)touchesCancelled:(NSSet *)ts withEvent:(UIEvent *)e {
  if (!_touch || ![ts containsObject:_touch]) return;
  [self cancelTrackingWithEvent:e];
  [self simStop];
  [self simSend:UIControlEventTouchCancel event:e];
}
- (void)simStop { _touch = nil; _tracking = _touchInside = NO; self.highlighted = NO; }
- (BOOL)simPrimaryOnTap { return NO; }
// A tap recognizer further up doesn't steal taps from an enabled control.
- (BOOL)gestureRecognizerShouldBegin:(UIGestureRecognizer *)g {
  return g.view == self || !_enabled || ![g isKindOfClass:[UITapGestureRecognizer class]];
}
@end
