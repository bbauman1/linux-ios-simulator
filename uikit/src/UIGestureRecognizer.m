#import "UIKitPrivate.h"

@interface SIMTargetAction : NSObject
@property(nonatomic, weak) id target;
@property(nonatomic) SEL action;
@end
@implementation SIMTargetAction
@end

@implementation UIGestureRecognizer { SIM_SWIFT_HALF
  NSMutableArray<SIMTargetAction *> *_targets;
  NSHashTable<UIGestureRecognizer *> *_mustFail, *_dependents, *_nowFail;  // _nowFail: for this touch only
  UIGestureRecognizerState _state, _held;  // _held: recognized, waiting for others to fail
  BOOL _isHeld;
  NSUInteger _turn;  // which one was held first
}
@synthesize simTouches = _simTouches;
- (instancetype)init { return [self initWithTarget:nil action:NULL]; }
- (instancetype)initWithTarget:(id)t action:(SEL)a {
  if ((self = [super init])) {
    _targets = [NSMutableArray new];
    _mustFail = [NSHashTable weakObjectsHashTable];
    _dependents = [NSHashTable weakObjectsHashTable];
    _simTouches = [NSMutableArray new];
    _enabled = _cancelsTouchesInView = YES;
    if (t && a) [self addTarget:t action:a];
  }
  return self;
}
- (void)addTarget:(id)t action:(SEL)a {
  SIMTargetAction *ta = [SIMTargetAction new];
  ta.target = t; ta.action = a;
  [_targets addObject:ta];
}
- (void)removeTarget:(id)t action:(SEL)a {
  for (SIMTargetAction *ta in [_targets copy])
    if ((!t || ta.target == t) && (!a || sel_isEqual(ta.action, a))) [_targets removeObject:ta];
}
- (void)requireGestureRecognizerToFail:(UIGestureRecognizer *)o { [_mustFail addObject:o]; [o->_dependents addObject:self]; }
- (void)setEnabled:(BOOL)e {
  _enabled = e;
  if (e) return;
  if (_state == UIGestureRecognizerStateBegan || _state == UIGestureRecognizerStateChanged) self.state = UIGestureRecognizerStateCancelled;
  else if (_state == UIGestureRecognizerStatePossible && _simTouches.count) self.state = UIGestureRecognizerStateFailed;
}
- (NSTimeInterval)simNow { return SIMNow(); }

#pragma mark State machine
- (UIGestureRecognizerState)state { return _state; }
- (BOOL)simFinished { return _state >= UIGestureRecognizerStateEnded; }
- (void)setState:(UIGestureRecognizerState)s {
  if (self.simFinished) return;
  if (_state == UIGestureRecognizerStatePossible && (s == UIGestureRecognizerStateBegan || s == UIGestureRecognizerStateEnded)) {
    if (![self simMayBegin]) { [self simFail]; return; }
    for (UIGestureRecognizer *g in [self simPeers])
      if (g.simBlocksDependents && [self simWaitsFor:g]) { _nowFail = _nowFail ?: [NSHashTable weakObjectsHashTable]; [_nowFail addObject:g]; [g->_dependents addObject:self]; }
    if ([self simIsBlocked]) { static NSUInteger turns; _isHeld = YES; _held = s; _turn = ++turns; return; }
    [self simPreventOthers];
  }
  if (_state == UIGestureRecognizerStatePossible && s == UIGestureRecognizerStateChanged) return;
  if (s == UIGestureRecognizerStateFailed || (s == UIGestureRecognizerStateCancelled && _state == UIGestureRecognizerStatePossible)) {
    [self simFail];
    return;
  }
  _state = s;
  for (SIMTargetAction *ta in [_targets copy]) { id t = ta.target; if (t) SIMPerform(t, ta.action, self, nil); }
  if (s == UIGestureRecognizerStateBegan || self.simFinished)
    for (UIGestureRecognizer *g in _dependents.allObjects) if (g->_isHeld && ([g->_mustFail containsObject:self] || [g->_nowFail containsObject:self])) [g simFail];
}
- (void)simFail {
  _isHeld = NO;
  _state = UIGestureRecognizerStateFailed;
  // Whoever recognized first goes first and prevents the rest: that is the innermost view's, as without the wait.
  for (UIGestureRecognizer *g in [_dependents.allObjects sortedArrayUsingComparator:^(UIGestureRecognizer *a, UIGestureRecognizer *b) { return a->_turn < b->_turn ? NSOrderedAscending : a->_turn > b->_turn ? NSOrderedDescending : NSOrderedSame; }])
    [g simDependencyFailed];
}
- (BOOL)simIsBlocked {
  for (UIGestureRecognizer *g in _mustFail) if (g.simBlocksDependents) return YES;
  for (UIGestureRecognizer *g in _nowFail) if (g.simBlocksDependents) return YES;
  return NO;
}
- (BOOL)simWaitsFor:(UIGestureRecognizer *)o {
  id<UIGestureRecognizerDelegate> a = self.delegate, b = o.delegate;
  return [self shouldRequireFailureOfGestureRecognizer:o] || [o shouldBeRequiredToFailByGestureRecognizer:self] ||
         ([a respondsToSelector:@selector(gestureRecognizer:shouldRequireFailureOfGestureRecognizer:)] && [a gestureRecognizer:self shouldRequireFailureOfGestureRecognizer:o]) ||
         ([b respondsToSelector:@selector(gestureRecognizer:shouldBeRequiredToFailByGestureRecognizer:)] && [b gestureRecognizer:o shouldBeRequiredToFailByGestureRecognizer:self]);
}
- (BOOL)shouldRequireFailureOfGestureRecognizer:(UIGestureRecognizer *)o { return NO; }
- (BOOL)shouldBeRequiredToFailByGestureRecognizer:(UIGestureRecognizer *)o { return NO; }
- (BOOL)canBePreventedByGestureRecognizer:(UIGestureRecognizer *)o { return YES; }
- (BOOL)simBlocksDependents { return _enabled && self.view && _state == UIGestureRecognizerStatePossible && _simInSequence; }
- (void)simDependencyFailed {
  if (!_isHeld) return;
  if ([self simIsBlocked]) return;
  _isHeld = NO;
  self.state = _held;
}
- (BOOL)simMayBegin {
  if (!_enabled) return NO;
  UIView *v = self.view;
  if (![v gestureRecognizerShouldBegin:self]) return NO;
  for (UITouch *t in _simTouches) if (t.view != v && ![t.view gestureRecognizerShouldBegin:self]) return NO;
  id<UIGestureRecognizerDelegate> d = self.delegate;
  if ([d respondsToSelector:@selector(gestureRecognizerShouldBegin:)] && ![d gestureRecognizerShouldBegin:self]) return NO;
  for (UIGestureRecognizer *g in [self simPeers]) {
    BOOL active = g->_state == UIGestureRecognizerStateBegan || g->_state == UIGestureRecognizerStateChanged || g->_state == UIGestureRecognizerStateEnded;
    if (active && [g canPreventGestureRecognizer:self] && [self canBePreventedByGestureRecognizer:g] && ![self simWorksWith:g]) return NO;
  }
  return YES;
}
- (NSSet *)simPeers {
  NSMutableSet *s = [NSMutableSet new];
  for (UITouch *t in _simTouches) [s addObjectsFromArray:t.gestureRecognizers ?: @[]];
  [s removeObject:self];
  return s;
}
- (BOOL)simWorksWith:(UIGestureRecognizer *)o {
  SEL q = @selector(gestureRecognizer:shouldRecognizeSimultaneouslyWithGestureRecognizer:);
  id<UIGestureRecognizerDelegate> a = self.delegate, b = o.delegate;
  return ([a respondsToSelector:q] && [a gestureRecognizer:self shouldRecognizeSimultaneouslyWithGestureRecognizer:o]) ||
         ([b respondsToSelector:q] && [b gestureRecognizer:o shouldRecognizeSimultaneouslyWithGestureRecognizer:self]);
}
- (void)simPreventOthers {
  for (UIGestureRecognizer *g in [self simPeers])
    if (g->_state == UIGestureRecognizerStatePossible && [self canPreventGestureRecognizer:g] && [g canBePreventedByGestureRecognizer:self] && ![self simWorksWith:g]) [g simFail];
}
- (BOOL)canPreventGestureRecognizer:(UIGestureRecognizer *)o { return YES; }

#pragma mark Touch delivery
- (void)simDeliver:(UITouch *)t event:(UIEvent *)e {
  if (t.phase == UITouchPhaseBegan) {
    // A finished recognizer sits out until every touch it saw has gone.
    if (self.simFinished && _simTouches.count) { [_simTouches addObject:t]; return; }
    if (self.simFinished) [self simReset];
    _simInSequence = YES;
    [_simTouches addObject:t];
    SIMAddFrameClient((id<SIMFrameClient>)self);
  } else if ([_simTouches indexOfObjectIdenticalTo:t] == NSNotFound) {
    return;
  }
  NSSet *set = [NSSet setWithObject:t];
  if (!self.simFinished && !_isHeld) {
    switch (t.phase) {
      case UITouchPhaseBegan: [self touchesBegan:set withEvent:e]; break;
      case UITouchPhaseMoved: [self touchesMoved:set withEvent:e]; break;
      case UITouchPhaseEnded: [self touchesEnded:set withEvent:e]; break;
      case UITouchPhaseCancelled: [self touchesCancelled:set withEvent:e]; break;
      default: break;
    }
  }
}
// Called by the window after the touch has been delivered everywhere.
- (void)simTouchGone:(UITouch *)t {
  [_simTouches removeObjectIdenticalTo:t];
  if (!_simTouches.count && self.simFinished) [self simReset];
}
- (void)simReset {
  _state = UIGestureRecognizerStatePossible;
  _isHeld = _simInSequence = NO;
  [_nowFail removeAllObjects];
  [self reset];
}
- (BOOL)simFrameAtTime:(NSTimeInterval)now {
  if (_simInSequence && !self.simFinished && !_isHeld) [self simTick:now];
  if (!_simTouches.count && self.simFinished) [self simReset];
  return _simInSequence;
}
- (void)simTick:(NSTimeInterval)now {}
- (void)reset {}
- (BOOL)shouldReceiveEvent:(UIEvent *)e { return YES; }
- (void)ignoreTouch:(UITouch *)t forEvent:(UIEvent *)e { [_simTouches removeObjectIdenticalTo:t]; }
- (void)touchesBegan:(NSSet *)t withEvent:(UIEvent *)e {}
- (void)touchesMoved:(NSSet *)t withEvent:(UIEvent *)e {}
- (void)touchesEnded:(NSSet *)t withEvent:(UIEvent *)e {}
- (void)touchesCancelled:(NSSet *)t withEvent:(UIEvent *)e { self.state = UIGestureRecognizerStateCancelled; }
- (void)touchesEstimatedPropertiesUpdated:(NSSet<UITouch *> *)touches {}

- (NSUInteger)numberOfTouches { return _simTouches.count; }
- (CGPoint)simWindowLocation {
  CGPoint p = CGPointZero;
  for (UITouch *t in _simTouches) { p.x += t.simLocation.x; p.y += t.simLocation.y; }
  if (_simTouches.count) { p.x /= _simTouches.count; p.y /= _simTouches.count; _simLast = p; }
  return _simLast;
}
- (CGPoint)simConvert:(CGPoint)p to:(UIView *)v { return v ? [v convertPoint:p fromView:nil] : p; }
- (CGPoint)locationInView:(UIView *)v { return [self simConvert:[self simWindowLocation] to:v]; }
- (CGPoint)locationOfTouch:(NSUInteger)i inView:(UIView *)v { return [_simTouches[i] locationInView:v]; }
- (void)dealloc {}  // its own, for apps that swap it
@end

#pragma mark Tap

static const NSTimeInterval kTapMaxDuration = 0.75, kMultiTapGap = 0.35;
static const CGFloat kTapSlop = 45, kPanSlop = 10;

@implementation UITapGestureRecognizer { NSUInteger _taps, _most; CGPoint _start; NSTimeInterval _downAt, _upAt; BOOL _down; }
- (instancetype)initWithTarget:(id)t action:(SEL)a {
  if ((self = [super initWithTarget:t action:a])) { _numberOfTapsRequired = _numberOfTouchesRequired = 1; _buttonMaskRequired = UIEventButtonMaskPrimary; }
  return self;
}
- (void)reset { _taps = _most = 0; _down = NO; }
- (void)touchesBegan:(NSSet *)t withEvent:(UIEvent *)e {
  // A finger counts as the first button, and there is no mouse with a second one.
  if (self.numberOfTouches > _numberOfTouchesRequired || (_buttonMaskRequired & ~UIEventButtonMaskPrimary)) { self.state = UIGestureRecognizerStateFailed; return; }
  if (!_down) { _down = YES; _downAt = self.simNow; }
  _most = MAX(_most, self.numberOfTouches);
  _start = [self locationInView:nil];
}
- (void)touchesMoved:(NSSet *)t withEvent:(UIEvent *)e {
  CGPoint p = [self locationInView:nil];
  if (hypot(p.x - _start.x, p.y - _start.y) > kTapSlop) self.state = UIGestureRecognizerStateFailed;
}
- (void)touchesEnded:(NSSet *)t withEvent:(UIEvent *)e {
  if (self.numberOfTouches > t.count) return;  // others are still down
  _down = NO;
  if (_most < _numberOfTouchesRequired) { self.state = UIGestureRecognizerStateFailed; return; }
  _most = 0;
  _upAt = self.simNow;
  if (++_taps >= _numberOfTapsRequired) self.state = UIGestureRecognizerStateEnded;
}
- (void)simTick:(NSTimeInterval)now {
  if (_down ? now - _downAt > kTapMaxDuration : now - _upAt > kMultiTapGap) self.state = UIGestureRecognizerStateFailed;
}
- (BOOL)canPreventGestureRecognizer:(UIGestureRecognizer *)o {
  // A single tap doesn't rule out a double tap; that takes requireGestureRecognizerToFail.
  return !([o isKindOfClass:[UITapGestureRecognizer class]] && ((UITapGestureRecognizer *)o).numberOfTapsRequired > _numberOfTapsRequired);
}
@end

#pragma mark Pan

// Swipes are quick and straight: a new one starts over unless it gets far enough in time.
static const CGFloat kSwipeDistance = 50, kSwipeDrift = 0.6;  // drift: sideways, as a part of the way gone
static const NSTimeInterval kSwipeTime = 0.5;
@implementation UISwipeGestureRecognizer { CGPoint _start; NSTimeInterval _began; }
- (instancetype)initWithTarget:(id)t action:(SEL)a {
  if ((self = [super initWithTarget:t action:a])) { _numberOfTouchesRequired = 1; _direction = UISwipeGestureRecognizerDirectionRight; }
  return self;
}
- (CGPoint)locationInView:(UIView *)v {  // where the swipe began, as Apple documents
  return self.state == UIGestureRecognizerStateEnded && self.view.window ? [self.view.window convertPoint:_start toView:v] : [super locationInView:v];
}
- (void)touchesBegan:(NSSet *)t withEvent:(UIEvent *)e {
  if (self.numberOfTouches > _numberOfTouchesRequired) { self.state = UIGestureRecognizerStateFailed; return; }
  _start = [super locationInView:nil]; _began = ((UITouch *)t.anyObject).timestamp;
}
- (void)touchesMoved:(NSSet *)t withEvent:(UIEvent *)e {
  if (self.state != UIGestureRecognizerStatePossible) return;
  if (((UITouch *)t.anyObject).timestamp - _began > kSwipeTime) { self.state = UIGestureRecognizerStateFailed; return; }
  CGPoint p = [super locationInView:nil];
  CGFloat dx = p.x - _start.x, dy = p.y - _start.y, ax = fabs(dx), ay = fabs(dy);
  if (MAX(ax, ay) < kSwipeDistance) return;
  UISwipeGestureRecognizerDirection d = ax > ay ? (dx > 0 ? UISwipeGestureRecognizerDirectionRight : UISwipeGestureRecognizerDirectionLeft) : dy > 0 ? UISwipeGestureRecognizerDirectionDown : UISwipeGestureRecognizerDirectionUp;
  BOOL ok = (_direction & d) && MIN(ax, ay) <= kSwipeDrift * MAX(ax, ay) && self.numberOfTouches == _numberOfTouchesRequired;
  self.state = ok ? UIGestureRecognizerStateEnded : UIGestureRecognizerStateFailed;
}
- (void)touchesEnded:(NSSet *)t withEvent:(UIEvent *)e { if (self.state == UIGestureRecognizerStatePossible) self.state = UIGestureRecognizerStateFailed; }
@end

@implementation UIPanGestureRecognizer {
  CGPoint _origin;
  struct { NSTimeInterval t; CGPoint p; } _samples[8];
  int _count;
  NSTimeInterval _at;  // when the finger moved, which may be before we heard of it
}
- (instancetype)initWithTarget:(id)t action:(SEL)a {
  if ((self = [super initWithTarget:t action:a])) { _minimumNumberOfTouches = 1; _maximumNumberOfTouches = NSUIntegerMax; }
  return self;
}
- (void)reset { _count = 0; }
- (void)sample {
  if (_count == 8) { memmove(_samples, _samples + 1, sizeof _samples[0] * 7); _count = 7; }
  _samples[_count].t = _at;
  _samples[_count++].p = [self locationInView:nil];
}
- (void)touchesBegan:(NSSet *)t withEvent:(UIEvent *)e {
  _at = ((UITouch *)t.anyObject).timestamp;
  if (self.numberOfTouches > _maximumNumberOfTouches) {
    if (self.state == UIGestureRecognizerStatePossible) self.state = UIGestureRecognizerStateFailed;
    return;
  }
  CGPoint p = [self locationInView:nil];
  if (self.state == UIGestureRecognizerStatePossible) _origin = p;
  else [self rebase:t.count added:YES];  // the centroid jumped; keep the translation steady
  _count = 0;
  [self sample];
}
- (void)rebase:(NSUInteger)n added:(BOOL)added {
  CGPoint before = _count ? _samples[_count - 1].p : _origin, now = [self locationInView:nil];
  _origin.x += now.x - before.x; _origin.y += now.y - before.y;
}
- (void)touchesMoved:(NSSet *)t withEvent:(UIEvent *)e {
  _at = ((UITouch *)t.anyObject).timestamp;
  [self sample];
  if (self.state != UIGestureRecognizerStatePossible) { self.state = UIGestureRecognizerStateChanged; return; }
  CGPoint p = [self locationInView:nil];
  CGFloat dx = p.x - _origin.x, dy = p.y - _origin.y, d = hypot(dx, dy);
  if (d < kPanSlop || self.numberOfTouches < _minimumNumberOfTouches) return;
  // Translation starts from where the finger is now, however far it came in one step. The
  // direction stays readable through velocityInView: for shouldBegin checks.
  _origin = p;
  self.state = UIGestureRecognizerStateBegan;
}
- (void)touchesEnded:(NSSet *)t withEvent:(UIEvent *)e {
  _at = ((UITouch *)t.anyObject).timestamp;
  if (self.state == UIGestureRecognizerStatePossible) { if (self.numberOfTouches <= t.count) self.state = UIGestureRecognizerStateFailed; return; }
  if (self.numberOfTouches <= t.count) { self.state = UIGestureRecognizerStateEnded; return; }
  // Drop the lifted finger from the centroid without moving the content.
  for (UITouch *x in t) [self.simTouches removeObjectIdenticalTo:x];
  [self rebase:t.count added:NO];
  _count = 0;
  [self sample];
}
- (CGPoint)translationInView:(UIView *)v {
  CGPoint a = [self simConvert:[self locationInView:nil] to:v], b = [self simConvert:_origin to:v];
  return CGPointMake(a.x - b.x, a.y - b.y);
}
- (void)setTranslation:(CGPoint)t inView:(UIView *)v {
  CGPoint p = [self locationInView:v];
  CGPoint o = CGPointMake(p.x - t.x, p.y - t.y);
  _origin = v ? [v convertPoint:o toView:nil] : o;
}
- (CGPoint)velocityInView:(UIView *)v {
  // Over the last 100 ms; a finger that has stopped has no velocity.
  NSTimeInterval now = _at;
  int first = _count - 1;
  if (_count < 2 || now - _samples[first].t > 0.1) return CGPointZero;
  while (first > 0 && now - _samples[first - 1].t <= 0.1) first--;
  NSTimeInterval dt = _samples[_count - 1].t - _samples[first].t;
  if (dt <= 0) dt = 1 / 60.0;  // two events in one frame still have a direction
  CGPoint a = [self simConvert:_samples[first].p to:v], b = [self simConvert:_samples[_count - 1].p to:v];
  return CGPointMake((b.x - a.x) / dt, (b.y - a.y) / dt);
}
@end

#pragma mark Long press

@implementation UILongPressGestureRecognizer { CGPoint _start; NSTimeInterval _downAt, _upAt; NSUInteger _taps; BOOL _down; }
- (instancetype)initWithTarget:(id)t action:(SEL)a {
  if ((self = [super initWithTarget:t action:a])) { _minimumPressDuration = 0.5; _allowableMovement = 10; _numberOfTouchesRequired = 1; }
  return self;
}
- (void)touchesBegan:(NSSet *)t withEvent:(UIEvent *)e {
  if (self.state != UIGestureRecognizerStatePossible) { for (UITouch *x in t) [self.simTouches removeObjectIdenticalTo:x]; return; }  // once it runs, other fingers don't matter
  if (self.numberOfTouches > _numberOfTouchesRequired) { self.state = UIGestureRecognizerStateFailed; return; }
  _start = [self locationInView:nil];
  _downAt = self.simNow;
  _down = self.numberOfTouches == _numberOfTouchesRequired;
  if (_down && _taps >= _numberOfTapsRequired && _minimumPressDuration <= 0) self.state = UIGestureRecognizerStateBegan;
}
- (void)touchesMoved:(NSSet *)t withEvent:(UIEvent *)e {
  if (self.state != UIGestureRecognizerStatePossible) { self.state = UIGestureRecognizerStateChanged; return; }
  CGPoint p = [self locationInView:nil];
  if (hypot(p.x - _start.x, p.y - _start.y) > _allowableMovement) self.state = UIGestureRecognizerStateFailed;
}
- (void)touchesEnded:(NSSet *)t withEvent:(UIEvent *)e {
  if (self.state != UIGestureRecognizerStatePossible) { self.state = UIGestureRecognizerStateEnded; return; }
  if (_taps >= _numberOfTapsRequired || self.simNow - _downAt > kTapMaxDuration) { self.state = UIGestureRecognizerStateFailed; return; }
  if (self.numberOfTouches > t.count) return;  // other fingers of this tap are still down
  if (!_down) { self.state = UIGestureRecognizerStateFailed; return; }
  _down = NO;
  _taps++;
  _upAt = self.simNow;
}
- (void)reset { [super reset]; _taps = 0; _down = NO; }
- (void)simTick:(NSTimeInterval)now {
  if (self.state != UIGestureRecognizerStatePossible) return;
  if (_down && _taps >= _numberOfTapsRequired) { if (now - _downAt >= _minimumPressDuration) self.state = UIGestureRecognizerStateBegan; }
  else if (_taps && !self.numberOfTouches && now - _upAt > kMultiTapGap) self.state = UIGestureRecognizerStateFailed;
}
@end

@implementation UIHoverGestureRecognizer
- (CGFloat)zOffset { return 0; }
- (CGFloat)altitudeAngle { return M_PI_2; }
- (CGFloat)rollAngle { return 0; }
- (CGFloat)azimuthAngleInView:(UIView *)v { return 0; }
- (CGVector)azimuthUnitVectorInView:(UIView *)v { return CGVectorMake(1, 0); }
@end
