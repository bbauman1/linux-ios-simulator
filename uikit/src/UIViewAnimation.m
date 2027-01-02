// UIView's other ways to animate: springs by duration and bounce, transitions, keyframes, snapshots, and UIViewPropertyAnimator.
#import "UIKitPrivate.h"
#import "SIMTransition.h"

static const double kCurves[4][4] = {{0.42, 0, 0.58, 1}, {0.42, 0, 1, 1}, {0, 0, 0.58, 1}, {0, 0, 1, 1}};
static SIMAnimationState *StateFor(UIViewAnimationOptions o, NSTimeInterval d) {
  SIMAnimationState *s = [SIMAnimationState new];
  const double *k = kCurves[(o >> 16) & 3];
  s.c1x = k[0]; s.c1y = k[1]; s.c2x = k[2]; s.c2y = k[3];
  s.duration = UIView.areAnimationsEnabled ? MAX(0, d) : 0;
  return s;
}

// The changes made in a block, by layer and property.
@interface SIMTrack : NSObject { @public CALayer *_layer; int _property, _count; NSMutableArray<NSNumber *> *_times; NSMutableArray<NSData *> *_values; }
@end
@implementation SIMTrack
- (void)at:(double)t value:(const double *)v { [_times addObject:@(t)]; [_values addObject:[NSData dataWithBytes:v length:sizeof(double) * _count]]; }
@end
static SIMTrack *TrackFor(NSMutableArray<SIMTrack *> *all, CALayer *l, int property, int count) {
  for (SIMTrack *t in all) if (t->_layer == l && t->_property == property && t->_count == count) return t;
  SIMTrack *t = [SIMTrack new];
  t->_layer = l; t->_property = property; t->_count = count; t->_times = [NSMutableArray new]; t->_values = [NSMutableArray new];
  [all addObject:t];
  return t;
}

// The keyframe animation whose block is running.
static NSMutableArray<SIMTrack *> *gKeyframes;

// One beginAnimations that has not been committed.
@interface SIMOldAnimation : NSObject
@property(nonatomic) SIMAnimationState *state;
@property(nonatomic, copy) NSString *name;
@property(nonatomic) void *context;
@property(nonatomic) id delegate;
@property(nonatomic) SEL willStart, didStop;
@end
@implementation SIMOldAnimation
@end
static NSMutableArray<SIMOldAnimation *> *gOld;

@implementation UIView (UIViewAnimation)
+ (void)beginAnimations:(NSString *)name context:(void *)context {
  SIMOldAnimation *o = [SIMOldAnimation new];
  o.name = name; o.context = context;
  o.state = [SIMAnimationState new];
  if (!gOld) gOld = [NSMutableArray new];
  [gOld addObject:o];
  [self setAnimationCurve:UIViewAnimationCurveEaseInOut];
  [self setAnimationDuration:0.2];
  [o.state retainPending];
  [SIMAnimationState push:o.state];
}
+ (void)commitAnimations {
  SIMOldAnimation *o = gOld.lastObject;
  if (!o) return;
  [gOld removeLastObject];
  [SIMAnimationState pop];
  id d = o.delegate;
  o.state.completion = ^(BOOL done) {
    if (o.didStop && [d respondsToSelector:o.didStop]) ((void (*)(id, SEL, NSString *, NSNumber *, void *))[d methodForSelector:o.didStop])(d, o.didStop, o.name, @(done), o.context);
  };
  SIMAfterLayout(^{
    if (o.willStart && [d respondsToSelector:o.willStart]) ((void (*)(id, SEL, NSString *, void *))[d methodForSelector:o.willStart])(d, o.willStart, o.name, o.context);
    [o.state releasePendingFinished:YES];
  });
}
+ (void)setAnimationDelegate:(id)d { gOld.lastObject.delegate = d; }
+ (void)setAnimationWillStartSelector:(SEL)s { gOld.lastObject.willStart = s; }
+ (void)setAnimationDidStopSelector:(SEL)s { gOld.lastObject.didStop = s; }
+ (void)setAnimationDuration:(NSTimeInterval)d { gOld.lastObject.state.duration = UIView.areAnimationsEnabled ? MAX(0, d) : 0; }
+ (void)setAnimationDelay:(NSTimeInterval)d { gOld.lastObject.state.delay = UIView.areAnimationsEnabled ? MAX(0, d) : 0; }
+ (void)setAnimationStartDate:(NSDate *)d { [self setAnimationDelay:d.timeIntervalSinceNow]; }
+ (void)setAnimationCurve:(UIViewAnimationCurve)c {
  static const double curves[4][4] = {{0.42, 0, 0.58, 1}, {0.42, 0, 1, 1}, {0, 0, 0.58, 1}, {0, 0, 1, 1}};
  const double *k = curves[c & 3];
  SIMAnimationState *s = gOld.lastObject.state;
  s.c1x = k[0]; s.c1y = k[1]; s.c2x = k[2]; s.c2y = k[3];
}
+ (void)setAnimationRepeatCount:(float)n {
  SIMAnimationState *s = gOld.lastObject.state;
  s.repeats = isinf(n) || n >= 1e6;
  s.repeatCount = s.repeats ? 0 : MAX(0, n);
}
+ (void)setAnimationRepeatAutoreverses:(BOOL)b { gOld.lastObject.state.autoreverses = b; }
+ (void)setAnimationBeginsFromCurrentState:(BOOL)b { gOld.lastObject.state.beginFromCurrentState = b; }
+ (void)setAnimationTransition:(UIViewAnimationTransition)t forView:(UIView *)v cache:(BOOL)cache {
  SIMAnimationState *s = gOld.lastObject.state;
  if (!s || t == UIViewAnimationTransitionNone) return;
  // The picture before is taken now, the one after once the changes are laid out.
  SIMTransitionLayer(v.layer, t == UIViewAnimationTransitionFlipFromLeft ? SIMTransitionFlipFromLeft : t == UIViewAnimationTransitionFlipFromRight ? SIMTransitionFlipFromRight : SIMTransitionFade, s, ^{});
}
@end

@implementation UIView (UIViewMoreAnimations)
+ (void)animateWithSpringDuration:(NSTimeInterval)d bounce:(CGFloat)b initialSpringVelocity:(CGFloat)v delay:(NSTimeInterval)delay options:(UIViewAnimationOptions)o
                       animations:(void (^)(void))a completion:(void (^)(BOOL))c {
  SIMAnimationState *s = [SIMAnimationState new];
  if (d > 0) {
    double k, damping;
    SIMSpringFor(d, b, &k, &damping);
    s.spring = YES; s.stiffness = k; s.damping = damping; s.initialVelocity = v;
    d = sr_spring_settling_duration(1, k, damping, v);
    if (!(d < 60)) d = 60;
  }
  [self simAnimate:s duration:d delay:delay options:o animations:a completion:c];
}

#pragma mark Transitions
+ (void)transitionWithView:(UIView *)view duration:(NSTimeInterval)d options:(UIViewAnimationOptions)o animations:(void (^)(void))a completion:(void (^)(BOOL))c {
  static const int kinds[8] = {-1, SIMTransitionFlipFromLeft, SIMTransitionFlipFromRight, SIMTransitionFade, SIMTransitionFade, SIMTransitionFade, SIMTransitionFlipFromTop, SIMTransitionFlipFromBottom};
  int kind = kinds[(o >> 20) & 7];
  if (kind < 0) { [self animateWithDuration:d delay:0 options:o animations:a ?: ^{} completion:c]; return; }
  SIMAnimationState *s = StateFor(o, d);
  s.completion = c;
  [s retainPending];
  SIMTransitionLayer(view.layer, kind, s, ^{ if (a) [UIView performWithoutAnimation:a]; });
  SIMAfterLayout(^{ [s releasePendingFinished:YES]; });
}
+ (void)transitionFromView:(UIView *)from toView:(UIView *)to duration:(NSTimeInterval)d options:(UIViewAnimationOptions)o completion:(void (^)(BOOL))c {
  UIView *parent = from.superview;
  if (!parent) { if (c) SIMAfterLayout(^{ c(NO); }); return; }
  [self transitionWithView:parent duration:d options:o animations:^{
    if (o & UIViewAnimationOptionShowHideTransitionViews) { from.hidden = YES; to.hidden = NO; return; }
    [parent insertSubview:to aboveSubview:from];
    [from removeFromSuperview];
  } completion:c];
}

#pragma mark Keyframes
+ (void)animateKeyframesWithDuration:(NSTimeInterval)d delay:(NSTimeInterval)delay options:(UIViewKeyframeAnimationOptions)o animations:(void (^)(void))a completion:(void (^)(BOOL))c {
  if (SIMCapture.current && d > 0) { NSMutableArray *outer = gKeyframes; gKeyframes = nil; [SIMCapture.current addAnimations:a state:nil duration:d delay:delay completion:c]; gKeyframes = outer; return; }
  SIMAnimationState *s = StateFor((UIViewAnimationOptions)o, d);
  s.delay = delay;
  s.completion = c;
  [s retainPending];
  NSMutableArray *outer = gKeyframes, *tracks = gKeyframes = [NSMutableArray new];
  // Changes outside any keyframe take the whole time.
  void (^record)(id, int, const double *, const double *, int) = ^(id l, int p, const double *from, const double *to, int n) {
    SIMTrack *t = TrackFor(tracks, l, p, n);
    if (!t->_times.count) [t at:0 value:from];
    [t at:1 value:to];
  };
  SIMAnimationState *whole = [SIMAnimationState new];
  whole.recorder = record;
  [SIMAnimationState push:whole];
  @try { a(); } @finally { [SIMAnimationState pop]; gKeyframes = outer; }
  double count = (o & UIViewKeyframeAnimationOptionRepeat) ? INFINITY : 1;
  int mode = (int)(o >> 10) & 7;
  for (SIMTrack *t in tracks) {
    if (s.duration + s.delay <= 0 || !t->_layer.simOnScreen) continue;
    SrAnimation *k = sr_animation_create((SrLayerProperty)t->_property, s.duration);
    for (NSUInteger i = 0; i < t->_times.count; i++) sr_animation_add_keyframe(k, t->_times[i].doubleValue, t->_values[i].bytes, t->_count);
    if (t->_times.lastObject.doubleValue < 1) sr_animation_add_keyframe(k, 1, t->_values.lastObject.bytes, t->_count);
    sr_animation_set_timing(k, -1, s.c1x, s.c1y, s.c2x, s.c2y);
    sr_animation_set_calculation_mode(k, mode == 1 ? SR_CALC_DISCRETE : mode >= 3 ? SR_CALC_CUBIC : SR_CALC_LINEAR);
    sr_animation_set_repeat(k, count, (o & UIViewKeyframeAnimationOptionAutoreverse) != 0);
    sr_animation_set_fill_mode(k, SR_FILL_BACKWARDS, true);
    char key[16];
    snprintf(key, sizeof key, "p%d", t->_property);
    [t->_layer simRun:k key:key begin:sr_layer_convert_time(t->_layer.srLayer, SIMNow()) + s.delay finite:count == 1 states:@[ s ] done:nil];
    sr_release(k);
  }
  SIMAfterLayout(^{ [s releasePendingFinished:YES]; });
}
+ (void)addKeyframeWithRelativeStartTime:(double)start relativeDuration:(double)length animations:(void (^)(void))a {
  NSMutableArray *tracks = gKeyframes;
  if (!tracks) { a(); return; }
  start = MAX(0, MIN(1, start));
  double end = length > 0 ? MIN(1, start + length) : start;
  SIMAnimationState *s = [SIMAnimationState new];
  s.recorder = ^(id l, int p, const double *from, const double *to, int n) {
    SIMTrack *t = TrackFor(tracks, l, p, n);
    if (!t->_times.count && start > 0) [t at:0 value:from];
    double last = t->_times.count ? t->_times.lastObject.doubleValue : -1;
    if (start > last) [t at:start value:from];
    [t at:MAX(end, last) value:to];
  };
  [SIMAnimationState push:s];
  @try { a(); } @finally { [SIMAnimationState pop]; }
}

#pragma mark Snapshots
- (UIView *)snapshotViewAfterScreenUpdates:(BOOL)after {
  UIView *v = [[UIView alloc] initWithFrame:self.bounds];
  [UIView performWithoutAnimation:^{ v.frame = (CGRect){CGPointZero, self.bounds.size}; }];
  if (after) { [self layoutIfNeeded]; [self.layer simDisplayTree]; }
  SrImage *i = SIMCopyLayerImage(self.layer);
  sr_layer_set_image(v.layer.srLayer, i);
  if (i) sr_release(i);
  return v;
}
- (UIView *)resizableSnapshotViewFromRect:(CGRect)r afterScreenUpdates:(BOOL)after withCapInsets:(UIEdgeInsets)i {
  UIView *all = [self snapshotViewAfterScreenUpdates:after], *v = [[UIView alloc] initWithFrame:CGRectZero];
  [UIView performWithoutAnimation:^{
    v.frame = (CGRect){CGPointZero, r.size};
    v.clipsToBounds = YES;
    all.frame = CGRectMake(-r.origin.x, -r.origin.y, self.bounds.size.width, self.bounds.size.height);
    [v addSubview:all];
  }];
  return v;
}
- (BOOL)drawViewHierarchyInRect:(CGRect)r afterScreenUpdates:(BOOL)after {
  CGContextRef c = UIGraphicsGetCurrentContext();
  if (!c) return NO;
  if (after) { [self layoutIfNeeded]; [self.layer simDisplayTree]; }
  SrImage *i = SIMCopyLayerImage(self.layer);
  if (!i) return NO;
  sr_context_draw_image(SIMContext(c), i, SIMRect(r));
  sr_release(i);
  return YES;
}
- (id<CAAction>)actionForLayer:(CALayer *)l forKey:(NSString *)e {
  SIMAnimationState *s = [SIMAnimationState current];
  if (!s || s.recorder || s.duration <= 0) return (id)[NSNull null];
  CABasicAnimation *b = [CABasicAnimation animationWithKeyPath:e];
  b.duration = s.duration;
  b.timingFunction = [CAMediaTimingFunction functionWithControlPoints:s.c1x :s.c1y :s.c2x :s.c2y];
  return b;
}
@end

#pragma mark Timing parameters

@implementation UICubicTimingParameters
- (instancetype)init { return [self initWithAnimationCurve:UIViewAnimationCurveEaseInOut]; }
- (instancetype)initWithAnimationCurve:(UIViewAnimationCurve)c {
  const double *k = kCurves[c & 3];
  if ((self = [self initWithControlPoint1:CGPointMake(k[0], k[1]) controlPoint2:CGPointMake(k[2], k[3])])) { _animationCurve = c; _timingCurveType = UITimingCurveTypeBuiltin; }
  return self;
}
- (instancetype)initWithControlPoint1:(CGPoint)a controlPoint2:(CGPoint)b {
  if ((self = [super init])) { _controlPoint1 = a; _controlPoint2 = b; _timingCurveType = UITimingCurveTypeCubic; }
  return self;
}
@synthesize timingCurveType = _timingCurveType;
- (UICubicTimingParameters *)cubicTimingParameters { return self; }
- (UISpringTimingParameters *)springTimingParameters { return nil; }
- (id)copyWithZone:(NSZone *)z { return self; }
@end

@interface UISpringTimingParameters () { @public double _ratio, _stiffness, _damping; }  // a ratio, or the rest with a mass of 1
@end
@implementation UISpringTimingParameters
// The system's own spring.
- (instancetype)init { return [self initWithMass:3 stiffness:1000 damping:500 initialVelocity:CGVectorMake(0, 0)]; }
- (instancetype)initWithDampingRatio:(CGFloat)r { return [self initWithDampingRatio:r initialVelocity:CGVectorMake(0, 0)]; }
- (instancetype)initWithDampingRatio:(CGFloat)r initialVelocity:(CGVector)v { if ((self = [super init])) { _ratio = MAX(0.01, r); _initialVelocity = v; } return self; }
- (instancetype)initWithMass:(CGFloat)m stiffness:(CGFloat)k damping:(CGFloat)c initialVelocity:(CGVector)v {
  if ((self = [super init])) { _stiffness = k / m; _damping = c / m; _initialVelocity = v; }
  return self;
}
- (instancetype)initWithDuration:(NSTimeInterval)d bounce:(CGFloat)b { return [self initWithDuration:d bounce:b initialVelocity:CGVectorMake(0, 0)]; }
- (instancetype)initWithDuration:(NSTimeInterval)d bounce:(CGFloat)b initialVelocity:(CGVector)v {
  if ((self = [super init])) { SIMSpringFor(d, b, &_stiffness, &_damping); _initialVelocity = v; }
  return self;
}
- (UITimingCurveType)timingCurveType { return UITimingCurveTypeSpring; }
- (UICubicTimingParameters *)cubicTimingParameters { return nil; }
- (UISpringTimingParameters *)springTimingParameters { return self; }
- (id)copyWithZone:(NSZone *)z { return self; }
@end

#pragma mark UIViewPropertyAnimator

@implementation UIViewPropertyAnimator {
  NSMutableArray *_blocks;       // [block, delay factor]
  NSMutableArray *_completions;
  NSMutableArray<SIMTrack *> *_tracks;
  double _length;   // of the whole animation; a spring's is its settling time
  double _fraction; // where it stands while it isn't running, from the start
  double _started;  // when it would have been at fraction 0, on the media clock
  int _generation;  // tells callbacks of replaced animations from current ones
}
@synthesize state = _state, running = _running, reversed = _reversed;
- (instancetype)init { return [self initWithDuration:0.25 timingParameters:[UICubicTimingParameters new]]; }
- (instancetype)initWithDuration:(NSTimeInterval)d timingParameters:(id<UITimingCurveProvider>)p {
  if ((self = [super init])) {
    _duration = d; _timingParameters = [p copyWithZone:NULL];
    _blocks = [NSMutableArray new]; _completions = [NSMutableArray new];
    _userInteractionEnabled = _interruptible = _scrubsLinearly = YES;
  }
  return self;
}
- (instancetype)initWithDuration:(NSTimeInterval)d curve:(UIViewAnimationCurve)c animations:(void (^)(void))a {
  if ((self = [self initWithDuration:d timingParameters:[[UICubicTimingParameters alloc] initWithAnimationCurve:c]]) && a) [self addAnimations:a];
  return self;
}
- (instancetype)initWithDuration:(NSTimeInterval)d controlPoint1:(CGPoint)p controlPoint2:(CGPoint)q animations:(void (^)(void))a {
  if ((self = [self initWithDuration:d timingParameters:[[UICubicTimingParameters alloc] initWithControlPoint1:p controlPoint2:q]]) && a) [self addAnimations:a];
  return self;
}
- (instancetype)initWithDuration:(NSTimeInterval)d dampingRatio:(CGFloat)r animations:(void (^)(void))a {
  if ((self = [self initWithDuration:d timingParameters:[[UISpringTimingParameters alloc] initWithDampingRatio:r]]) && a) [self addAnimations:a];
  return self;
}
+ (instancetype)runningPropertyAnimatorWithDuration:(NSTimeInterval)d delay:(NSTimeInterval)delay options:(UIViewAnimationOptions)o animations:(void (^)(void))a completion:(void (^)(UIViewAnimatingPosition))c {
  UIViewPropertyAnimator *p = [[self alloc] initWithDuration:d curve:(UIViewAnimationCurve)((o >> 16) & 3) animations:a];
  if (c) [p addCompletion:c];
  [p startAnimationAfterDelay:delay];
  return p;
}
- (id)copyWithZone:(NSZone *)z {
  UIViewPropertyAnimator *p = [[[self class] alloc] initWithDuration:_duration timingParameters:_timingParameters];
  [p->_blocks addObjectsFromArray:_blocks];
  return p;
}
- (void)addAnimations:(void (^)(void))a { [self addAnimations:a delayFactor:0]; }
- (void)addAnimations:(void (^)(void))a delayFactor:(CGFloat)f {
  if (_state == UIViewAnimatingStateStopped) [NSException raise:NSInternalInconsistencyException format:@"Animations can't be added to a stopped animator"];
  NSArray *entry = @[ [a copy], @(MAX(0, MIN(1, f))) ];
  [_blocks addObject:entry];
  if (_state == UIViewAnimatingStateInactive) return;
  BOOL ran = _running;
  double at = self.simFraction;
  [self simRecord:entry from:MAX(at, f)];
  [self simPlace:at running:ran delay:0];
}
- (void)addCompletion:(void (^)(UIViewAnimatingPosition))c { [_completions addObject:[c copy]]; }

- (void)simRecord:(NSArray *)entry from:(double)start {
  SIMAnimationState *s = [SIMAnimationState new];
  NSMutableArray *tracks = _tracks;
  s.recorder = ^(id l, int p, const double *from, const double *to, int n) {
    SIMTrack *t = TrackFor(tracks, l, p, n);
    if (!t->_times.count) { [t at:0 value:from]; if (start > 0) [t at:start value:from]; }
    else if (t->_times.count > 1 && t->_times.lastObject.doubleValue >= 1) { [t->_times removeLastObject]; [t->_values removeLastObject]; }
    [t at:1 value:to];
  };
  [SIMAnimationState push:s];
  @try { ((void (^)(void))entry[0])(); } @finally { [SIMAnimationState pop]; }
}
- (void)simActivate {
  if (_state == UIViewAnimatingStateStopped) [NSException raise:NSInternalInconsistencyException format:@"A stopped animator must be finished before it starts again"];
  if (_state == UIViewAnimatingStateActive) return;
  _state = UIViewAnimatingStateActive;
  _tracks = [NSMutableArray new];
  _fraction = 0;
  _length = UIView.areAnimationsEnabled ? MAX(_duration, 1e-3) : 1e-3;
  UISpringTimingParameters *p = _timingParameters.springTimingParameters;
  if (p && p->_ratio == 0) _length = MIN(60, sr_spring_settling_duration(1, p->_stiffness, p->_damping, hypot(p.initialVelocity.dx, p.initialVelocity.dy)));
  for (NSArray *e in [_blocks copy]) [self simRecord:e from:[e[1] doubleValue]];
}
// How far along, from the start whichever way it runs.
- (double)simFraction {
  if (!_running) return _fraction;
  double f = MAX(0, MIN(1, (SIMNow() - _started) / _length));
  return _reversed ? 1 - f : f;
}
// Nobody else has to keep an animator while it runs.
- (void)simStayAlive:(BOOL)yes {
  static NSMutableSet *running;
  if (!running) running = [NSMutableSet new];
  if (yes) [running addObject:self]; else [running removeObject:self];
}
// Puts every change at a fraction of the way, still or moving from there.
- (void)simPlace:(double)at running:(BOOL)run delay:(double)delay {
  int generation = ++_generation;
  _fraction = at;
  _running = run;
  [self simStayAlive:run];
  double done = _reversed ? 1 - at : at;
  _started = SIMNow() + delay - done * _length;
  UISpringTimingParameters *p = _timingParameters.springTimingParameters;
  UICubicTimingParameters *c = _timingParameters.cubicTimingParameters;
  __weak UIViewPropertyAnimator *weak = self;
  SIMAnimationState *all = [SIMAnimationState new];
  all.completion = ^(BOOL finished) {
    UIViewPropertyAnimator *me = weak;
    if (me && me->_generation == generation && me->_running) [me simEnd];
  };
  [all retainPending];
  for (SIMTrack *t in _tracks) {
    if (!t->_layer.simOnScreen) continue;
    SrAnimation *a = sr_animation_create((SrLayerProperty)t->_property, _length);
    for (NSUInteger i = 0; i < t->_times.count; i++) sr_animation_add_keyframe(a, t->_times[i].doubleValue, t->_values[i].bytes, t->_count);
    if (run || !_scrubsLinearly) {
      if (p) {
        double k = p->_stiffness, damping = p->_damping;
        if (p->_ratio > 0) {
          double r = MIN(1, p->_ratio), w = (r < 1 ? log(1000) : 9.2334) / (r * _length);
          k = w * w; damping = 2 * r * w;
        }
        sr_animation_set_spring(a, 1, k, damping, hypot(p.initialVelocity.dx, p.initialVelocity.dy));
      } else if (c) sr_animation_set_timing(a, -1, c.controlPoint1.x, c.controlPoint1.y, c.controlPoint2.x, c.controlPoint2.y);
    }
    double now = sr_layer_convert_time(t->_layer.srLayer, SIMNow()), begin = now;
    if (!run) {
      sr_animation_set_speed(a, 0, MIN(at, 1 - 1e-9) * _length);  // stands still there
      sr_animation_set_repeat(a, INFINITY, false);
    } else if (_reversed) {  // the way back of an animation that goes there and back
      sr_animation_set_repeat(a, 1, true);
      begin = now + delay - (2 - at) * _length;
    } else begin = now + delay - at * _length;
    sr_animation_set_fill_mode(a, SR_FILL_BOTH, true);
    char key[16];
    snprintf(key, sizeof key, "p%d", t->_property);
    [t->_layer simRun:a key:key begin:begin finite:run states:@[ all ] done:nil];
    sr_release(a);
  }
  if (all.pending > 1 && run) {
    const double started = _started;
    SIMWhenFreshAnimationsStart(^(double later) {
      UIViewPropertyAnimator *me = weak;
      if (me && me->_generation == generation) me->_started = started + later;
    });
  }
  if (all.pending > 1 || !run) { SIMAfterLayout(^{ [all releasePendingFinished:YES]; }); return; }
  // Nothing on screen changes, but it still takes its time.
  dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)((delay + (1 - done) * _length) * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{ [all releasePendingFinished:YES]; });
}
- (void)simEnd {
  UIViewAnimatingPosition where = _reversed ? UIViewAnimatingPositionStart : UIViewAnimatingPositionEnd;
  if (_pausesOnCompletion) { [self simPlace:_reversed ? 0 : 1 running:NO delay:0]; return; }
  [self simFinish:where];
}
- (void)simFinish:(UIViewAnimatingPosition)where {
  __attribute__((objc_precise_lifetime)) UIViewPropertyAnimator *me = self;  // the set below may be its last owner
  (void)me;
  double at = self.simFraction;
  NSArray *tracks = _tracks, *completions = _completions;
  _generation++;
  _running = NO;
  [self simStayAlive:NO];
  _tracks = nil;
  _completions = [NSMutableArray new];
  [_blocks removeAllObjects];
  _fraction = 0;
  _state = UIViewAnimatingStateInactive;
  for (SIMTrack *t in tracks) {
    char key[16];
    snprintf(key, sizeof key, "p%d", t->_property);
    double v[64];
    const double *to = where == UIViewAnimatingPositionStart ? t->_values.firstObject.bytes : t->_values.lastObject.bytes;
    if (where == UIViewAnimatingPositionCurrent && at < 1 && sr_layer_get_presentation(t->_layer.srLayer, (SrLayerProperty)t->_property, SIMNow(), v, 64) == t->_count) to = v;
    [SIMAnimationState push:nil];
    [t->_layer simSet:(SrLayerProperty)t->_property values:to count:t->_count];
    [SIMAnimationState pop];
    sr_layer_remove_animation(t->_layer.srLayer, key);
  }
  for (void (^c)(UIViewAnimatingPosition) in completions) c(where);
}

- (BOOL)isRunning { return _running; }
- (CGFloat)fractionComplete { double f = self.simFraction; return _reversed ? 1 - f : f; }
- (void)setFractionComplete:(CGFloat)f {
  [self simActivate];
  f = MAX(0, MIN(1, f));
  [self simPlace:_reversed ? 1 - f : f running:NO delay:0];
}
- (void)setReversed:(BOOL)r {
  if (r == _reversed) return;
  double at = self.simFraction;
  _reversed = r;
  if (_state == UIViewAnimatingStateActive) [self simPlace:at running:_running delay:0];
}
- (void)startAnimation { [self startAnimationAfterDelay:0]; }
- (void)startAnimationAfterDelay:(NSTimeInterval)d {
  if (SIMCapture.current) { [SIMCapture.current addAnimator:self delay:d]; return; }
  [self simActivate];
  if (_running) return;
  _delay = d;
  [self simPlace:_fraction running:YES delay:d];
}
- (void)pauseAnimation { [self simActivate]; [self simPlace:self.simFraction running:NO delay:0]; }
- (void)continueAnimationWithTimingParameters:(id<UITimingCurveProvider>)p durationFactor:(CGFloat)f {
  [self simActivate];
  double at = self.simFraction;
  if (p) _timingParameters = [p copyWithZone:NULL];
  double left = _reversed ? at : 1 - at;
  if (f > 0 && left > 1e-3) _length = f * _duration / left;
  [self simPlace:at running:YES delay:0];
}
- (void)stopAnimation:(BOOL)without {
  if (_state != UIViewAnimatingStateActive) return;
  if (without) { [_completions removeAllObjects]; [self simFinish:UIViewAnimatingPositionCurrent]; return; }
  [self simPlace:self.simFraction running:NO delay:0];
  _state = UIViewAnimatingStateStopped;
}
- (void)finishAnimationAtPosition:(UIViewAnimatingPosition)where {
  if (_state != UIViewAnimatingStateStopped) [NSException raise:NSInternalInconsistencyException format:@"Only a stopped animator can be finished"];
  [self simFinish:where];
}
@end

// How much slower animations run while the simulator's Slow Animations are on. Some packages ask for it by this name.
float UIAnimationDragCoefficient(void) { return 1; }
