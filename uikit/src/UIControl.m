#import "UIKitPrivate.h"
#import "SIMMenu.h"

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

@protocol SIMBoxedValue - (BOOL)simIsBoxedValue; @end
@implementation UIControl { NSMutableArray<SIMControlTarget *> *_targets; UITouch *_touch; UIContextMenuInteraction *_menuInteraction; _UIContextMenuContainerView *_shown; BOOL _menuTook; UIContextMenuConfiguration *_opening; }
- (UIContextMenuInteraction *)contextMenuInteraction { return _menuInteraction; }
- (BOOL)isContextMenuInteractionEnabled { return _menuInteraction != nil; }
- (void)setContextMenuInteractionEnabled:(BOOL)on {
  if (on == (_menuInteraction != nil)) return;
  if (!on) { [self removeInteraction:_menuInteraction]; _menuInteraction = nil; return; }
  [self addInteraction:_menuInteraction = [[UIContextMenuInteraction alloc] initWithDelegate:self]];
}
- (UIContextMenuConfiguration *)contextMenuInteraction:(UIContextMenuInteraction *)i configurationForMenuAtLocation:(CGPoint)p { return nil; }
- (UITargetedPreview *)contextMenuInteraction:(UIContextMenuInteraction *)i configuration:(UIContextMenuConfiguration *)c highlightPreviewForItemWithIdentifier:(id<NSCopying>)n { return nil; }
- (UITargetedPreview *)contextMenuInteraction:(UIContextMenuInteraction *)i configuration:(UIContextMenuConfiguration *)c dismissalPreviewForItemWithIdentifier:(id<NSCopying>)n { return nil; }
- (UITargetedPreview *)contextMenuInteraction:(UIContextMenuInteraction *)i previewForHighlightingMenuWithConfiguration:(UIContextMenuConfiguration *)c { return nil; }
- (UITargetedPreview *)contextMenuInteraction:(UIContextMenuInteraction *)i previewForDismissingMenuWithConfiguration:(UIContextMenuConfiguration *)c { return nil; }
- (CGPoint)menuAttachmentPointForConfiguration:(UIContextMenuConfiguration *)c { return CGPointMake(CGRectGetMidX(self.bounds), CGRectGetMaxY(self.bounds)); }
// Where the app put the menu, if it did.
- (NSValue *)simMenuPointFor:(UIContextMenuConfiguration *)c {
  SEL s = @selector(menuAttachmentPointForConfiguration:);
  if ([self methodForSelector:s] == [UIControl instanceMethodForSelector:s]) return nil;
  return [NSValue valueWithCGPoint:[self menuAttachmentPointForConfiguration:c ?: _opening ?: [UIContextMenuConfiguration configurationWithIdentifier:nil previewProvider:nil actionProvider:nil]]];
}
// Buttons have their own way; other controls answer for the menu by overriding the methods above.
- (BOOL)simOpenOwnMenu:(UITouch *)t {
  if (!_showsMenuAsPrimaryAction || !_menuInteraction || _shown) return NO;
  UIContextMenuConfiguration *c = [self contextMenuInteraction:_menuInteraction configurationForMenuAtLocation:[t locationInView:self]];
  UIMenu *m = c.simMenu;
  if (!m) return NO;
  __weak UIControl *me = self;
  _opening = c;
  _shown = SIMShowMenu(m, self, CGRectZero, NO, ^(UIAction *a) { [me sendAction:a]; }, ^{ UIControl *us = me; if (us) { us->_shown = nil; [us->_menuInteraction simClosed]; } });
  _opening = nil;
  [_menuInteraction simOpened:_shown configuration:c];
  return _shown != nil;
}
- (void)contextMenuInteraction:(UIContextMenuInteraction *)i willDisplayMenuForConfiguration:(UIContextMenuConfiguration *)c animator:(id<UIContextMenuInteractionAnimating>)a {}
- (void)contextMenuInteraction:(UIContextMenuInteraction *)i willEndForConfiguration:(UIContextMenuConfiguration *)c animator:(id<UIContextMenuInteractionAnimating>)a {}
- (UIControlContentHorizontalAlignment)effectiveContentHorizontalAlignment {
  UIControlContentHorizontalAlignment a = _contentHorizontalAlignment;
  if (a < UIControlContentHorizontalAlignmentLeading) return a;
  BOOL turned = self.effectiveUserInterfaceLayoutDirection == UIUserInterfaceLayoutDirectionRightToLeft;
  return (a == UIControlContentHorizontalAlignmentLeading) != turned ? UIControlContentHorizontalAlignmentLeft : UIControlContentHorizontalAlignmentRight;
}
- (instancetype)initWithFrame:(CGRect)f {
  if ((self = [super initWithFrame:f])) { _targets = [NSMutableArray new]; _enabled = YES; }
  return self;
}
- (instancetype)initWithFrame:(CGRect)f primaryAction:(UIAction *)a { if ((self = [self initWithFrame:f])) [self simPrimary:a]; return self; }
- (void)simPrimary:(UIAction *)a { if (a) [self addAction:a forControlEvents:UIControlEventPrimaryActionTriggered]; }
// What a control with a value does first of all is change it.
- (void)simValueChanged { [self sendActionsForControlEvents:UIControlEventValueChanged]; [self sendActionsForControlEvents:UIControlEventPrimaryActionTriggered]; }
- (UIControlState)state {
  return (_highlighted ? UIControlStateHighlighted : 0) | (_enabled ? 0 : UIControlStateDisabled) | (_selected ? UIControlStateSelected : 0);
}
- (void)setEnabled:(BOOL)e { _enabled = e; self.userInteractionEnabled = e; [self simStateChanged]; }
- (void)setSelected:(BOOL)s { _selected = s; [self simStateChanged]; }
- (void)setHighlighted:(BOOL)h { if (h != _highlighted) { _highlighted = h; [self simStateChanged]; } }
- (void)simStateChanged { [self setNeedsLayout]; }

- (void)addTarget:(id)t action:(SEL)a forControlEvents:(UIControlEvents)e {
  // `self` in the closure that makes a `let` property is a Swift function, not the object. Controls hold targets weakly, so on
  // iOS that value is gone by the time of a tap, and the action goes up the responder chain. Many apps rely on it.
  if ([t respondsToSelector:@selector(simIsBoxedValue)]) t = nil;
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
- (void)simRemove:(BOOL (^)(UIAction *))is events:(UIControlEvents)e {
  for (SIMControlTarget *x in [_targets copy]) if (x.action && is(x.action)) { x.events &= ~e; if (!x.events) [_targets removeObject:x]; }
}
- (void)removeAction:(UIAction *)a forControlEvents:(UIControlEvents)e { [self simRemove:^BOOL(UIAction *x) { return x == a || [x.identifier isEqual:a.identifier]; } events:e]; }
- (void)removeActionForIdentifier:(NSString *)i forControlEvents:(UIControlEvents)e { [self simRemove:^BOOL(UIAction *x) { return [x.identifier isEqual:i]; } events:e]; }
- (void)sendAction:(UIAction *)a { [a simPerformFrom:self]; }
- (void)enumerateEventHandlers:(void (NS_NOESCAPE ^)(UIAction *, id, SEL, UIControlEvents, BOOL *))each {
  BOOL stop = NO;
  for (SIMControlTarget *x in [_targets copy]) { each(x.action, x.target, x.selector, x.events, &stop); if (stop) return; }
}
- (UIControlEvents)allControlEvents { UIControlEvents e = 0; for (SIMControlTarget *x in _targets) e |= x.events; return e; }
- (void)performPrimaryAction { [self sendActionsForControlEvents:UIControlEventPrimaryActionTriggered]; }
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
    if (x.action) [x.action simPerformFrom:keep];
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
  if ([self simOpenOwnMenu:t]) { [_shown trackTo:[t locationInView:nil] ended:NO]; [self simSend:UIControlEventMenuActionTriggered event:e]; }
  _menuTook = _shown || self.simMenuOpen;
  [self simSend:t.tapCount > 1 ? UIControlEventTouchDown | UIControlEventTouchDownRepeat : UIControlEventTouchDown event:e];
}
- (void)touchesMoved:(NSSet *)ts withEvent:(UIEvent *)e {
  if (!_touch || ![ts containsObject:_touch]) return;
  [_shown trackTo:[_touch locationInView:nil] ended:NO];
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
  [_shown trackTo:[_touch locationInView:nil] ended:YES];
  [self endTrackingWithTouch:_touch withEvent:e];
  [self simStop];
  // A menu that opens under the finger takes the touch: the control's tap must not happen as well.
  if (_menuTook) { _menuTook = NO; [self simSend:UIControlEventTouchCancel event:e]; return; }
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
- (BOOL)simMenuOpen { return NO; }
// A tap recognizer further up doesn't steal taps from an enabled control.
- (BOOL)gestureRecognizerShouldBegin:(UIGestureRecognizer *)g {
  return g.view == self || !_enabled || ![g isKindOfClass:[UITapGestureRecognizer class]];
}
- (void)dealloc {}  // its own, for apps that swap it
@end
