#define _GNU_SOURCE  // dladdr
#import <UIKit/UIGeometry.h>
#import "CALayerPrivate.h"
#import <pthread.h>
#import <dlfcn.h>
#include <time.h>

#pragma mark Clock

static double gClock = NAN;
void SIMSetClockOverride(double t) { gClock = t; }
double SIMNow(void) {
  if (!isnan(gClock)) return gClock;
  struct timespec ts;
  clock_gettime(CLOCK_MONOTONIC, &ts);
  return ts.tv_sec + ts.tv_nsec / 1e9;
}
CFTimeInterval CACurrentMediaTime(void) { return SIMNow(); }

#pragma mark Animation state

// NSNull marks a stretch where animation is disabled. Main thread only.
static pthread_key_t gStacks;
static void DropStacks(void *stacks) { (void)(__bridge_transfer id)stacks; }
NSMutableArray *SIMThreadStack(SIMStackKind kind) {
  static dispatch_once_t once;
  dispatch_once(&once, ^{ pthread_key_create(&gStacks, DropStacks); });
  void *all = pthread_getspecific(gStacks);
  if (!all) {
    NSMutableArray *made = [NSMutableArray new];
    for (int i = 0; i < SIMStackCount; i++) [made addObject:[NSMutableArray new]];
    pthread_setspecific(gStacks, all = (__bridge_retained void *)made);
  }
  return ((__bridge NSArray *)all)[kind];
}
#define gStates SIMThreadStack(SIMStackAnimations)

@implementation SIMAnimationState
+ (SIMAnimationState *)current {
  id top = gStates.lastObject;
  return top == (id)[NSNull null] ? nil : top;
}
+ (void)push:(SIMAnimationState *)state {
  [gStates addObject:state ?: (id)[NSNull null]];
}
+ (void)pop { [gStates removeLastObject]; }
- (instancetype)init {
  if ((self = [super init])) { _allFinished = YES; _c1x = 0.42; _c2x = 0.58; _c2y = 1; }
  return self;
}
- (void)retainPending { _pending++; }
- (void)releasePendingFinished:(BOOL)finished {
  if (!finished) _allFinished = NO;
  if (--_pending > 0 || !_completion) return;
  void (^done)(BOOL) = _completion;
  _completion = nil;
  done(_allFinished);
}
@end

#pragma mark Transforms

const CATransform3D CATransform3DIdentity = {1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1};
CATransform3D CATransform3DMakeTranslation(CGFloat x, CGFloat y, CGFloat z) {
  CATransform3D t = CATransform3DIdentity; t.m41 = x; t.m42 = y; t.m43 = z; return t;
}
CATransform3D CATransform3DMakeScale(CGFloat x, CGFloat y, CGFloat z) {
  CATransform3D t = CATransform3DIdentity; t.m11 = x; t.m22 = y; t.m33 = z; return t;
}
CATransform3D CATransform3DMakeRotation(CGFloat a, CGFloat x, CGFloat y, CGFloat z) {
  CGFloat len = sqrt(x * x + y * y + z * z);
  CATransform3D t = CATransform3DIdentity;
  if (len == 0) return t;
  x /= len; y /= len; z /= len;
  CGFloat c = cos(a), s = sin(a), k = 1 - c;
  t.m11 = c + x * x * k;     t.m12 = x * y * k + z * s; t.m13 = x * z * k - y * s;
  t.m21 = x * y * k - z * s; t.m22 = c + y * y * k;     t.m23 = y * z * k + x * s;
  t.m31 = x * z * k + y * s; t.m32 = y * z * k - x * s; t.m33 = c + z * z * k;
  return t;
}
CATransform3D CATransform3DConcat(CATransform3D a, CATransform3D b) {
  const CGFloat *p = &a.m11, *q = &b.m11;
  CATransform3D out; CGFloat *o = &out.m11;
  for (int r = 0; r < 4; r++)
    for (int c = 0; c < 4; c++) {
      o[r * 4 + c] = 0;
      for (int k = 0; k < 4; k++) o[r * 4 + c] += p[r * 4 + k] * q[k * 4 + c];
    }
  return out;
}
CATransform3D CATransform3DTranslate(CATransform3D t, CGFloat x, CGFloat y, CGFloat z) { return CATransform3DConcat(CATransform3DMakeTranslation(x, y, z), t); }
CATransform3D CATransform3DScale(CATransform3D t, CGFloat x, CGFloat y, CGFloat z) { return CATransform3DConcat(CATransform3DMakeScale(x, y, z), t); }
CATransform3D CATransform3DRotate(CATransform3D t, CGFloat a, CGFloat x, CGFloat y, CGFloat z) { return CATransform3DConcat(CATransform3DMakeRotation(a, x, y, z), t); }
CATransform3D CATransform3DMakeAffineTransform(CGAffineTransform m) {
  CATransform3D t = CATransform3DIdentity;
  t.m11 = m.a; t.m12 = m.b; t.m21 = m.c; t.m22 = m.d; t.m41 = m.tx; t.m42 = m.ty;
  return t;
}
bool CATransform3DIsAffine(CATransform3D t) {
  return t.m13 == 0 && t.m14 == 0 && t.m23 == 0 && t.m24 == 0 && t.m31 == 0 && t.m32 == 0 &&
         t.m33 == 1 && t.m34 == 0 && t.m43 == 0 && t.m44 == 1;
}
CGAffineTransform CATransform3DGetAffineTransform(CATransform3D t) {
  return CGAffineTransformMake(t.m11, t.m12, t.m21, t.m22, t.m41, t.m42);
}

CALayerCornerCurve const kCACornerCurveCircular = @"circular";
CALayerCornerCurve const kCACornerCurveContinuous = @"continuous";

#define G(n) CALayerContentsGravity const kCAGravity##n
G(Resize) = @"resize"; G(ResizeAspect) = @"resizeAspect"; G(ResizeAspectFill) = @"resizeAspectFill"; G(Center) = @"center";
G(Top) = @"top"; G(Bottom) = @"bottom"; G(Left) = @"left"; G(Right) = @"right"; G(TopLeft) = @"topLeft"; G(TopRight) = @"topRight";
G(BottomLeft) = @"bottomLeft"; G(BottomRight) = @"bottomRight";
#undef G

@implementation NSValue (CATransform3DAdditions)
+ (NSValue *)valueWithCATransform3D:(CATransform3D)t { return [NSValue valueWithBytes:&t objCType:@encode(CATransform3D)]; }
- (CATransform3D)CATransform3DValue { CATransform3D t; [self getValue:&t]; return t; }
// Core Animation lets key paths go on into a transform, a point, a size and a rectangle: "transform.scale.z", "center.x".
- (id)simPart:(NSString *)p {
  const char *type = self.objCType;
  if ([self isKindOfClass:[NSNumber class]] || !type) return nil;
  if (!strncmp(type, "{CGPoint", 8)) { CGPoint v = self.CGPointValue; return [p isEqual:@"x"] ? @(v.x) : [p isEqual:@"y"] ? @(v.y) : nil; }
  if (!strncmp(type, "{CGSize", 7)) { CGSize v = self.CGSizeValue; return [p isEqual:@"width"] ? @(v.width) : [p isEqual:@"height"] ? @(v.height) : nil; }
  if (!strncmp(type, "{CGRect", 7)) {
    CGRect v = self.CGRectValue;
    if ([p hasPrefix:@"origin"]) return p.length == 6 ? [NSValue valueWithCGPoint:v.origin] : [[NSValue valueWithCGPoint:v.origin] simPart:[p substringFromIndex:7]];
    if ([p hasPrefix:@"size"]) return p.length == 4 ? [NSValue valueWithCGSize:v.size] : [[NSValue valueWithCGSize:v.size] simPart:[p substringFromIndex:5]];
    return nil;
  }
  if (strncmp(type, "{CATransform3D", 14)) return nil;
  CATransform3D t = self.CATransform3DValue;
  if ([p isEqual:@"translation"]) return [NSValue valueWithCGSize:CGSizeMake(t.m41, t.m42)];
  if ([p isEqual:@"translation.x"]) return @(t.m41);
  if ([p isEqual:@"translation.y"]) return @(t.m42);
  if ([p isEqual:@"translation.z"]) return @(t.m43);
  if ([p isEqual:@"scale"] || [p isEqual:@"scale.x"]) return @(sqrt(t.m11 * t.m11 + t.m12 * t.m12 + t.m13 * t.m13));
  if ([p isEqual:@"scale.y"]) return @(sqrt(t.m21 * t.m21 + t.m22 * t.m22 + t.m23 * t.m23));
  if ([p isEqual:@"scale.z"]) return @(sqrt(t.m31 * t.m31 + t.m32 * t.m32 + t.m33 * t.m33));
  if ([p isEqual:@"rotation"] || [p isEqual:@"rotation.z"]) return @(sr_transform_angle(&t.m11, 2));
  if ([p isEqual:@"rotation.x"]) return @(sr_transform_angle(&t.m11, 0));
  if ([p isEqual:@"rotation.y"]) return @(sr_transform_angle(&t.m11, 1));
  return nil;
}
- (id)valueForKey:(NSString *)k { return [self simPart:k] ?: [super valueForKey:k]; }
- (id)valueForKeyPath:(NSString *)p { return [self simPart:p] ?: [super valueForKeyPath:p]; }
@end

#pragma mark Layer

NSInteger SIMFiniteAnimations;
@interface SIMRunning : NSObject { @public NSArray<SIMAnimationState *> *_states; BOOL _finite; void (^_done)(BOOL); }
@end
@implementation SIMRunning
@end
static void AnimationDone(void *user, bool finished) {
  SIMRunning *r = (__bridge_transfer SIMRunning *)user;
  if (r->_finite) SIMFiniteAnimations--;
  if (r->_done) r->_done(finished);
  for (SIMAnimationState *s in r->_states) [s releasePendingFinished:finished];
}

CALayerContentsFilter const kCAFilterNearest = @"nearest", kCAFilterLinear = @"linear", kCAFilterTrilinear = @"trilinear";
CALayerContentsFormat const kCAContentsFormatRGBA8Uint = @"RGBA8", kCAContentsFormatRGBA16Float = @"RGBAh", kCAContentsFormatGray8Uint = @"Gray8";
CADynamicRange const CADynamicRangeAutomatic = @"automatic", CADynamicRangeStandard = @"standard", CADynamicRangeConstrainedHigh = @"constrainedHigh", CADynamicRangeHigh = @"high";
CAToneMapMode const CAToneMapModeAutomatic = @"automatic", CAToneMapModeNever = @"never", CAToneMapModeIfSupported = @"ifSupported";
static NSHashTable<CALayer *> *gLive;  // layers with SIMLiveContents
@interface CALayer (Live)
- (void)simRefresh;
- (void)simShowPicture:(id)c;
@end
@implementation CALayer { SIM_SWIFT_HALF  // must stay the first
  BOOL _live; CGRect _liveRect; uint64_t _liveSeen;
  SrLayer *_sr;
  NSMutableArray<CALayer *> *_subs;
  CGColorRef _background, _border, _shadow;
  CGPathRef _shadowPath;
  CALayerContentsGravity _gravity;
  BOOL _geometryFlipped, _flips; CATransform3D _ownSublayerTransform;  // the second says that the renderer's sublayer transform has the flip in it
  BOOL _needsLayout, _marksBelow, _isLayingOut, _needsDisplay, _hasPicture, _shown, _trilinear, _ordered;
  NSMutableDictionary *_extra;
  CALayer *_model;  // of a presentation copy
  NSMutableDictionary<NSNumber *, NSNumber *> *_later;  // how many delayed animations wait behind a running one, by property
  __weak CALayer *_superlayer;
  __weak CALayer *_masked;  // the layer that this one is the mask of
}
@synthesize simIsScreenRoot = _simIsScreenRoot, simFollowsViews = _simFollowsViews, simRecords = _simRecords, simRedraw = _simRedraw;
@synthesize duration = _duration, repeatCount = _repeatCount, repeatDuration = _repeatDuration, autoreverses = _autoreverses, fillMode = _fillMode;
+ (instancetype)layer { return [self new]; }
+ (SrLayerKind)simLayerKind { return SR_LAYER_PLAIN; }

- (instancetype)init {
  if ((self = [super init])) {
    _sr = sr_layer_create([[self class] simLayerKind]);
    _subs = [NSMutableArray new];
    _contentsScale = 1; _contentsFormat = kCAContentsFormatRGBA8Uint; _preferredDynamicRange = CADynamicRangeAutomatic; _toneMapMode = CAToneMapModeAutomatic;
    _allowsGroupOpacity = YES;
    // What Apple's simulator draws for a plain cornerRadius isn't quite a circle.
    sr_layer_set_number(_sr, SR_CORNER_CURVE, SR_CORNER_UIKIT);
    sr_layer_set_number(_sr, SR_EDGE_ANTIALIASING, 0);
    _border = CGColorCreateSRGB(0, 0, 0, 1);
    _shadow = CGColorCreateSRGB(0, 0, 0, 1);
    _needsLayout = YES;
  }
  return self;
}
- (void)dealloc {
  for (CALayer *l in _subs) l->_superlayer = nil;
  sr_layer_remove_from_parent(_sr);
  sr_release(_sr);
  CGColorRelease(_background); CGColorRelease(_border); CGColorRelease(_shadow); CGPathRelease(_shadowPath);
}
- (SrLayer *)srLayer { return _sr; }
- (BOOL)simOnScreen {
  CALayer *l = self;
  for (CALayer *up; (up = l->_superlayer ?: l->_masked); ) l = up;
  return l.simIsScreenRoot;
}
// Tells a tree's layers that they came on the screen or left it. As measured on iOS 27.2: at once, children first, hidden ones too, and
// not while actions are off. Only layers that could have an answer are asked.
- (void)simTellOrder:(BOOL)on {
  const BOOL changed = _ordered != on;
  _ordered = on;
  if (_subs.count) for (CALayer *l in [_subs copy]) if (l->_superlayer == self) [l simTellOrder:on];
  if (!changed || _ordered != on || CATransaction.disableActions) return;
  static IMP plain, none, view; static dispatch_once_t once;
  dispatch_once(&once, ^{
    plain = [CALayer instanceMethodForSelector:@selector(actionForKey:)];
    none = [CALayer methodForSelector:@selector(defaultActionForKey:)];
    view = [NSClassFromString(@"UIView") instanceMethodForSelector:@selector(actionForLayer:forKey:)];
  });
  NSObject *d = (NSObject *)self.delegate;
  if (!self.actions && [self methodForSelector:@selector(actionForKey:)] == plain && [[self class] methodForSelector:@selector(defaultActionForKey:)] == none &&
      (![d respondsToSelector:@selector(actionForLayer:forKey:)] || [d methodForSelector:@selector(actionForLayer:forKey:)] == view)) return;
  NSString *key = on ? kCAOnOrderIn : kCAOnOrderOut;
  [[self actionForKey:key] runActionForKey:key object:self arguments:nil];
}
- (void)simCancelTree {
  [self simRemovePassingAnimations];
  for (CALayer *l in [_subs copy]) [l simCancelTree];
  [_mask simCancelTree];
}

// Every animatable property goes through here, so UIView animation blocks work
// for all of them. Several properties can change in one block; each gets its
// own animation, keyed by property so that a later change replaces it.
- (void)simSet:(SrLayerProperty)prop values:(const double *)v count:(int32_t)n {
  enum { kMax = 64 };  // enough for 16 gradient stops; longer lists aren't animated
  double old[kMax], shown[kMax];
  int32_t had = sr_layer_get(_sr, prop, old, kMax);
  if (had == n && n <= kMax && memcmp(old, v, sizeof(double) * n) == 0) return;
  if (had != n || n > kMax) { sr_layer_set(_sr, prop, v, n); return; }
  if (!_simFollowsViews) { [self simSetAlone:prop from:old to:v count:n]; return; }
  SIMAnimationState *state = [SIMAnimationState current];
  if (state.recorder) {
    sr_layer_set(_sr, prop, v, n);
    state.recorder(self, prop, old, v, n);
    return;
  }
  // Off screen, nothing ticks the animation, so it would never complete.
  if (!state || state.duration + state.delay <= 0 || !self.simOnScreen) {
    sr_layer_set(_sr, prop, v, n);
    return;
  }
  char key[24];
  snprintf(key, sizeof key, "p%d", (int)prop);
  double now = SIMNow();
  int later = _later[@(prop)].intValue;
  bool live = sr_layer_has_animation(_sr, key);
  for (int i = 0; i < later && !live; i++) { char k[24]; snprintf(k, sizeof k, "p%d+%d", (int)prop, i); live = sr_layer_has_animation(_sr, k); }
  // A change that comes later leaves alone what moves now: a message slides in, stays and slides out again.
  SrAnimation *until = live && state.delay > 0 ? [self simUntil:state.delay property:prop from:old now:now to:shown count:n] : NULL;
  // Start from what is on screen, so an interrupted animation doesn't jump.
  if (!until && (!live || sr_layer_get_presentation(_sr, prop, now, shown, kMax) != n)) memcpy(shown, old, sizeof shown);
  if (until) {
    snprintf(key, sizeof key, "p%d+%d", (int)prop, later);
    if (!_later) _later = [NSMutableDictionary new];
    _later[@(prop)] = @(later + 1);
  } else if (later) {
    for (int i = 0; i < later; i++) {
      char k[24];
      snprintf(k, sizeof k, "p%d+%d", (int)prop, i); sr_layer_remove_animation(_sr, k);
      snprintf(k, sizeof k, "p%d-%d", (int)prop, i); sr_layer_remove_animation(_sr, k);
    }
    [_later removeObjectForKey:@(prop)];
  }
  sr_layer_set(_sr, prop, v, n);
  SrAnimation *a = sr_animation_create(prop, state.duration);
  sr_animation_add_keyframe(a, 0, shown, n);
  sr_animation_add_keyframe(a, 1, v, n);
  if (state.spring) sr_animation_set_spring(a, 1, state.stiffness, state.damping, state.initialVelocity);
  else sr_animation_set_timing(a, -1, state.c1x, state.c1y, state.c2x, state.c2y);
  if (state.repeats) sr_animation_set_repeat(a, INFINITY, state.autoreverses);
  else if (state.autoreverses || state.repeatCount > 0) sr_animation_set_repeat(a, state.repeatCount ?: 1, state.autoreverses);
  sr_animation_set_fill_mode(a, SR_FILL_BACKWARDS, true);  // hold the start value during the delay
  NSArray *states = [@[ state ] arrayByAddingObjectsFromArray:SIMTransactionStates() ?: @[]];
  [self simRun:a key:key begin:sr_layer_convert_time(_sr, now) + state.delay finite:!state.repeats states:states done:nil];
  sr_release(a);
  if (until) {  // added last, so it covers the start value that the new one holds until then
    snprintf(key, sizeof key, "p%d-%d", (int)prop, later);
    [self simRun:until key:key begin:sr_layer_convert_time(_sr, now) finite:YES states:@[] done:nil];
    sr_release(until);
  }
}
// What a property does in the next `d` seconds, as an animation of its own, and the value that it has then. NULL when that never comes to rest.
- (SrAnimation *)simUntil:(double)d property:(SrLayerProperty)prop from:(const double *)model now:(double)now to:(double *)end count:(int32_t)n {
  const double step = 1 / 60.0;
  SrAnimation *a = sr_animation_create(prop, d);
  for (int i = 0; ; i++) {
    double t = i * step;
    if (i > 600) { sr_release(a); return NULL; }
    if (t > d) t = d;
    if (sr_layer_get_presentation(_sr, prop, now + t, end, 64) != n) { sr_release(a); return NULL; }
    sr_animation_add_keyframe(a, t / d, end, n);
    if (t >= d) return a;
    if (i && memcmp(end, model, sizeof(double) * (size_t)n) == 0) { sr_animation_add_keyframe(a, 1, end, n); return a; }
  }
}
// An animation starts with the frame that shows it first, as in Core Animation. What the app does between adding it and that frame can
// take longer than the whole animation.
static struct Fresh { SrAnimation *animation; SrLayer *layer; double added; } *gFresh;
static int gFreshCount, gFreshRoom;
BOOL SIMAnimationsStartExactly;
static NSMutableArray<void (^)(double)> *gFreshClocks;
void SIMWhenFreshAnimationsStart(void (^clock)(double)) {
  const double added = SIMNow();
  if (!gFreshClocks) gFreshClocks = [NSMutableArray new];
  [gFreshClocks addObject:^(double now) { clock(now - added); }];
}
void SIMStartFreshAnimations(void) {
  const double now = SIMNow();
  if (gFreshClocks.count) {
    NSArray<void (^)(double)> *clocks = gFreshClocks;
    gFreshClocks = nil;
    for (void (^clock)(double) in clocks) clock(now);
  }
  for (int i = 0; i < gFreshCount; i++) {
    struct Fresh f = gFresh[i];
    sr_animation_delay(f.animation, sr_layer_convert_time(f.layer, now) - sr_layer_convert_time(f.layer, f.added));
    sr_release(f.animation); sr_release(f.layer);
  }
  gFreshCount = 0;
}
- (void)simRun:(SrAnimation *)a key:(const char *)key begin:(double)begin finite:(BOOL)finite states:(NSArray *)states done:(void (^)(BOOL))done {
  SIMRunning *r = [SIMRunning new];
  r->_states = states;
  // On a stopped clock it never ends by itself, so there is nothing to wait for.
  r->_finite = finite && sr_layer_convert_time(_sr, 1) != sr_layer_convert_time(_sr, 0);
  r->_done = [done copy];
  for (SIMAnimationState *s in states) [s retainPending];
  if (r->_finite) SIMFiniteAnimations++;
  sr_animation_set_completion(a, AnimationDone, (__bridge_retained void *)r);
  sr_layer_add_animation(_sr, a, key, begin);
  if (SIMAnimationsStartExactly || !NSThread.isMainThread) return;
  if (gFreshCount == gFreshRoom) gFresh = realloc(gFresh, sizeof *gFresh * (size_t)(gFreshRoom = gFreshRoom * 2 + 16));
  gFresh[gFreshCount++] = (struct Fresh){sr_retain(a), sr_retain(_sr), SIMNow()};
}
// A layer without a view animates every change by itself once it has been on screen, unless told not to.
- (void)simSetAlone:(SrLayerProperty)prop from:(const double *)old to:(const double *)v count:(int32_t)n {
  NSString *name = _shown ? SIMNameOfProperty(prop) : nil;
  id<CAAction> action = name && !CATransaction.disableActions && self.simOnScreen ? [self actionForKey:name] : nil;
  // The animation reads where to start from the screen and where to end from the model.
  double shown[64];
  if (action) sr_layer_get_presentation(_sr, prop, SIMNow(), shown, 64);
  if (![(id)action isKindOfClass:[CABasicAnimation class]] || ((CABasicAnimation *)action).fromValue || ((CABasicAnimation *)action).toValue || ((CABasicAnimation *)action).byValue) {
    sr_layer_set(_sr, prop, v, n);
    [action runActionForKey:name object:self arguments:nil];
    return;
  }
  CABasicAnimation *b = [(CABasicAnimation *)action copy];
  NSMutableArray *from = [NSMutableArray new];
  for (int i = 0; i < n; i++) [from addObject:@(shown[i])];
  b.fromValue = from;
  sr_layer_set(_sr, prop, v, n);
  [b runActionForKey:name object:self arguments:nil];
}
- (void)simSet:(SrLayerProperty)p number:(double)v { [self simSet:p values:&v count:1]; }
- (double)simNumber:(SrLayerProperty)p { double v = 0; sr_layer_get(_sr, p, &v, 1); return v; }
- (void)simSet:(SrLayerProperty)p color:(CGColorRef)c {
  SrColor k = SIMColor(c);
  [self simSet:p values:&k.r count:4];
}

- (CGRect)bounds { double v[4] = {0}; sr_layer_get(_sr, SR_BOUNDS, v, 4); return CGRectMake(v[0], v[1], v[2], v[3]); }
- (void)setBounds:(CGRect)b {
  CGRect old = self.bounds;
  if (CGRectEqualToRect(old, b)) return;
  double v[4] = {b.origin.x, b.origin.y, b.size.width, b.size.height};
  [self simSet:SR_BOUNDS values:v count:4];
  if (!CGSizeEqualToSize(old.size, b.size)) {
    [self setNeedsLayout];
    if (_needsDisplayOnBoundsChange) [self setNeedsDisplay];
  }
}
- (CGPoint)position { double v[2] = {0}; sr_layer_get(_sr, SR_POSITION, v, 2); return CGPointMake(v[0], v[1]); }
- (void)setPosition:(CGPoint)p { double v[2] = {p.x, p.y}; [self simSet:SR_POSITION values:v count:2]; }
- (CGPoint)anchorPoint { double v[2] = {0}; sr_layer_get(_sr, SR_ANCHOR_POINT, v, 2); return CGPointMake(v[0], v[1]); }
- (void)setAnchorPoint:(CGPoint)p { double v[2] = {p.x, p.y}; [self simSet:SR_ANCHOR_POINT values:v count:2]; }
- (CATransform3D)transform { CATransform3D t; sr_layer_get(_sr, SR_TRANSFORM, &t.m11, 16); return t; }
- (void)setTransform:(CATransform3D)t { [self simSet:SR_TRANSFORM values:&t.m11 count:16]; }
- (CGAffineTransform)affineTransform { return CATransform3DGetAffineTransform(self.transform); }
- (void)setAffineTransform:(CGAffineTransform)m { self.transform = CATransform3DMakeAffineTransform(m); }

- (CGRect)frame {
  CGRect b = self.bounds; CGPoint p = self.position, a = self.anchorPoint;
  CGRect local = CGRectMake(-a.x * b.size.width, -a.y * b.size.height, b.size.width, b.size.height);
  CATransform3D t = self.transform;
  if (t.m14 == 0 && t.m24 == 0 && t.m44 == 1) return CGRectOffset(CGRectApplyAffineTransform(local, self.affineTransform), p.x, p.y);
  // Seen in perspective: the outline of the four corners
  CGFloat x0 = INFINITY, y0 = INFINITY, x1 = -INFINITY, y1 = -INFINITY;
  for (int i = 0; i < 4; i++) {
    CGFloat x = i & 1 ? CGRectGetMaxX(local) : CGRectGetMinX(local), y = i & 2 ? CGRectGetMaxY(local) : CGRectGetMinY(local);
    CGFloat w = MAX(t.m14 * x + t.m24 * y + t.m44, 1e-3), a = (t.m11 * x + t.m21 * y + t.m41) / w, b = (t.m12 * x + t.m22 * y + t.m42) / w;
    x0 = MIN(x0, a); x1 = MAX(x1, a); y0 = MIN(y0, b); y1 = MAX(y1, b);
  }
  return CGRectMake(p.x + x0, p.y + y0, x1 - x0, y1 - y0);
}
- (void)setFrame:(CGRect)f {
  f = CGRectStandardize(f);
  CGAffineTransform t = self.affineTransform;
  CGPoint a = self.anchorPoint;
  CGRect b = self.bounds;
  if (CGAffineTransformIsIdentity(t)) {
    b.size = f.size;
    self.bounds = b;
    self.position = CGPointMake(f.origin.x + a.x * f.size.width, f.origin.y + a.y * f.size.height);
    return;
  }
  // With a transform the documentation leaves frame undefined; do the sensible thing.
  CGRect s = CGRectApplyAffineTransform(CGRectMake(0, 0, f.size.width, f.size.height), CGAffineTransformInvert(t));
  b.size = s.size;
  self.bounds = b;
  CGRect now = self.frame;
  CGPoint p = self.position;
  self.position = CGPointMake(p.x + f.origin.x - now.origin.x, p.y + f.origin.y - now.origin.y);
}

#define NUMBER(type, get, set, prop) \
  - (type)get { return (type)[self simNumber:prop]; } \
  - (void)set:(type)v { [self simSet:prop number:v]; }
- (CGFloat)zPosition { return [self simNumber:SR_Z_POSITION]; }
- (void)setZPosition:(CGFloat)z {
  [self simSet:SR_Z_POSITION number:z];
  // The tiles of a view with a pattern as its colour stay below this layer.
  if (z < 0 && !self.simInternal) for (CALayer *l in _superlayer.simSublayers) if ([l valueForKey:@"simPattern"]) [_superlayer setNeedsLayout];
}
NUMBER(float, opacity, setOpacity, SR_OPACITY)
NUMBER(CGFloat, cornerRadius, setCornerRadius, SR_CORNER_RADIUS)
NUMBER(CGFloat, borderWidth, setBorderWidth, SR_BORDER_WIDTH)
NUMBER(float, shadowOpacity, setShadowOpacity, SR_SHADOW_OPACITY)
NUMBER(CGFloat, shadowRadius, setShadowRadius, SR_SHADOW_RADIUS)
#undef NUMBER

// Not interpolated: always set at once.
- (BOOL)isHidden { return [self simNumber:SR_HIDDEN] != 0; }
- (void)setHidden:(BOOL)h { sr_layer_set_number(_sr, SR_HIDDEN, h ? 1 : 0); }
- (BOOL)masksToBounds { return [self simNumber:SR_MASKS_TO_BOUNDS] != 0; }
- (void)setMasksToBounds:(BOOL)m { sr_layer_set_number(_sr, SR_MASKS_TO_BOUNDS, m ? 1 : 0); }
- (CACornerMask)maskedCorners { return (CACornerMask)[self simNumber:SR_CORNER_MASK]; }
- (void)setMaskedCorners:(CACornerMask)m { sr_layer_set_number(_sr, SR_CORNER_MASK, m); }
- (CALayerCornerCurve)cornerCurve {
  return [self simNumber:SR_CORNER_CURVE] == SR_CORNER_CONTINUOUS ? kCACornerCurveContinuous : kCACornerCurveCircular;
}
- (void)setCornerCurve:(CALayerCornerCurve)c {
  sr_layer_set_number(_sr, SR_CORNER_CURVE, [c isEqualToString:kCACornerCurveContinuous] ? SR_CORNER_CONTINUOUS : SR_CORNER_UIKIT);
}

#define COLOR(get, set, ivar, prop) \
  - (CGColorRef)get { return ivar; } \
  - (void)set:(CGColorRef)c { \
    CGColorRetain(c); CGColorRelease(ivar); ivar = c; \
    [self simSet:prop color:c]; \
  }
COLOR(backgroundColor, setBackgroundColor, _background, SR_BACKGROUND_COLOR)
COLOR(borderColor, setBorderColor, _border, SR_BORDER_COLOR)
COLOR(shadowColor, setShadowColor, _shadow, SR_SHADOW_COLOR)
#undef COLOR
- (BOOL)allowsEdgeAntialiasing { return [self simNumber:SR_EDGE_ANTIALIASING] != 0; }
- (void)setAllowsEdgeAntialiasing:(BOOL)a { sr_layer_set_number(_sr, SR_EDGE_ANTIALIASING, a); }
- (CATransform3D)sublayerTransform { if (_flips) return _ownSublayerTransform; CATransform3D t; sr_layer_get(_sr, SR_SUBLAYER_TRANSFORM, &t.m11, 16); return t; }
- (BOOL)isGeometryFlipped { return _geometryFlipped; }
- (void)setGeometryFlipped:(BOOL)f { if (f != _geometryFlipped) { _geometryFlipped = f; [self simFlip]; } }
// Upside down with everything in it. Pictures and texts would have to stay upright, so it is only done for layers that hold nothing but shapes.
- (void)simFlip {
  BOOL flips = _geometryFlipped && _subs.count && CATransform3DIsIdentity(self.sublayerTransform);
  for (CALayer *l in _subs) if (![l isKindOfClass:[CAShapeLayer class]] || l->_subs.count || l->_contents) flips = NO;
  if (flips == _flips) return;
  CATransform3D own = self.sublayerTransform, t = own;
  // It turns around the anchor, which may not be the middle.
  if (flips) { t = CATransform3DMakeScale(1, -1, 1); t.m42 = self.bounds.size.height * (1 - 2 * self.anchorPoint.y); }
  _flips = flips; _ownSublayerTransform = own;
  [self simSet:SR_SUBLAYER_TRANSFORM values:&t.m11 count:16];
}
- (void)setSublayerTransform:(CATransform3D)t { _flips = NO; [self simSet:SR_SUBLAYER_TRANSFORM values:&t.m11 count:16]; }
- (CGPathRef)shadowPath { return _shadowPath; }
- (void)setShadowPath:(CGPathRef)p {
  CGPathRef copy = p ? CGPathCreateCopy(p) : NULL;
  CGPathRelease(_shadowPath);
  _shadowPath = copy;
  sr_layer_set_shadow_path(_sr, SIMPath(copy));
}
- (void)setContents:(id)c {
  BOOL live = [c respondsToSelector:@selector(simCopyImageIn:)];
  if (live != _live) {
    CGRect part = self.contentsRect;
    _live = live;
    if (live) {
      static dispatch_once_t once;
      dispatch_once(&once, ^{ gLive = [NSHashTable weakObjectsHashTable]; });
      [gLive addObject:self];
      sr_layer_set(_sr, SR_CONTENTS_RECT, (double[]){0, 0, 1, 1}, 4);  // the picture is only the part itself
    } else [gLive removeObject:self];
    self.contentsRect = part;
  }
  _contents = c;
  if (live) { _liveSeen = 0; return; }
  [self simShowPicture:c];
}
- (void)simRefresh {
  uint64_t now = [_contents simChanges] + 1;
  if (now == _liveSeen) return;
  _liveSeen = now;
  [self simShowPicture:(__bridge_transfer id)[_contents simCopyImageIn:_liveRect]];
}
void SIMRefreshLiveContents(void) { for (CALayer *l in gLive.allObjects) [l simRefresh]; }
- (void)simShowPicture:(id)c {
  SrImage *i = [c isKindOfClass:[SIMCGImage class]] ? ((SIMCGImage *)c)->_i : NULL;
  // A CGImage has no scale of its own; the layer says how many of its pixels make a point.
  if (i && _contentsScale > 0 && _contentsScale != 1 && sr_image_scale(i) == 1) {
    SrImage *scaled = sr_image_copy_with_scale(i, _contentsScale);
    sr_layer_set_image(_sr, scaled);
    sr_release(scaled);
  } else sr_layer_set_image(_sr, i);
}
- (void)setContentsScale:(CGFloat)k { if (k != _contentsScale) { _contentsScale = k; if (_contents) self.contents = _contents; } }
static NSArray<NSString *> *Gravities(void) {  // in SrGravity's order
  static NSArray *a; static dispatch_once_t once;
  // Core Animation names edges in a y-up world, so on iOS its "top" is the bottom of the screen.
  dispatch_once(&once, ^{ a = @[ kCAGravityResize, kCAGravityResizeAspect, kCAGravityResizeAspectFill, kCAGravityCenter, kCAGravityBottom, kCAGravityTop,
                                 kCAGravityLeft, kCAGravityRight, kCAGravityBottomLeft, kCAGravityBottomRight, kCAGravityTopLeft, kCAGravityTopRight ]; });
  return a;
}
- (CALayerContentsGravity)contentsGravity { return _gravity ?: kCAGravityResize; }
- (void)setContentsGravity:(CALayerContentsGravity)g {
  _gravity = [g copy];
  NSUInteger i = [Gravities() indexOfObject:g];
  sr_layer_set_number(_sr, SR_CONTENTS_GRAVITY, i == NSNotFound ? 0 : i);
}
- (CGRect)contentsRect { if (_live) return _liveRect; double v[4] = {0, 0, 1, 1}; sr_layer_get(_sr, SR_CONTENTS_RECT, v, 4); return CGRectMake(v[0], v[1], v[2], v[3]); }
- (void)setContentsRect:(CGRect)r { if (_live) { _liveRect = r; _liveSeen = 0; return; } double v[4] = {r.origin.x, r.origin.y, r.size.width, r.size.height}; [self simSet:SR_CONTENTS_RECT values:v count:4]; }
- (CGRect)contentsCenter { double v[4] = {0, 0, 1, 1}; sr_layer_get(_sr, SR_CONTENTS_CENTER, v, 4); return CGRectMake(v[0], v[1], v[2], v[3]); }
- (void)setContentsCenter:(CGRect)r { double v[4] = {r.origin.x, r.origin.y, r.size.width, r.size.height}; sr_layer_set(_sr, SR_CONTENTS_CENTER, v, 4); }
- (CALayerContentsFilter)magnificationFilter { return [self simNumber:SR_CONTENTS_FILTER] == SR_FILTER_NONE ? kCAFilterNearest : kCAFilterLinear; }
- (void)setMagnificationFilter:(CALayerContentsFilter)f { sr_layer_set_number(_sr, SR_CONTENTS_FILTER, [f isEqualToString:kCAFilterNearest] ? SR_FILTER_NONE : [f isEqualToString:kCAFilterTrilinear] ? SR_FILTER_HIGH : SR_FILTER_LINEAR); }
// One filter for both directions. When a picture grows, trilinear is the same as linear.
- (CALayerContentsFilter)minificationFilter { return _trilinear ? kCAFilterTrilinear : self.magnificationFilter; }
- (void)setMinificationFilter:(CALayerContentsFilter)f { self.magnificationFilter = f; _trilinear = [f isEqualToString:kCAFilterTrilinear]; }
- (BOOL)isDoubleSided { return [self simNumber:SR_DOUBLE_SIDED] != 0; }
- (void)setDoubleSided:(BOOL)d { sr_layer_set_number(_sr, SR_DOUBLE_SIDED, d); }
- (CGSize)shadowOffset { double v[2] = {0}; sr_layer_get(_sr, SR_SHADOW_OFFSET, v, 2); return CGSizeMake(v[0], v[1]); }
- (void)setShadowOffset:(CGSize)s { double v[2] = {s.width, s.height}; [self simSet:SR_SHADOW_OFFSET values:v count:2]; }
// Tells the layers above that something here waits for layout.
static void MarkAbove(CALayer *l) { for (CALayer *p = l->_superlayer ?: l->_masked; p && !p->_marksBelow; p = p->_superlayer ?: p->_masked) p->_marksBelow = YES; }
- (void)setMask:(CALayer *)m {
  if (m != _mask && _mask && _mask->_masked == self) { [_mask simCancelTree]; _mask->_masked = nil; }
  if (m != _mask) [m removeFromSuperlayer];  // a layer is in one place: as a mask it no longer draws itself
  if (m) { m->_masked = self; if (m->_needsLayout || m->_marksBelow) { _marksBelow = YES; MarkAbove(self); } }
  _mask = m; SIMLayoutStamp++; sr_layer_set_mask(_sr, m ? m->_sr : NULL);
}
- (void)setName:(NSString *)n { _name = [n copy]; sr_layer_set_name(_sr, n.UTF8String); }

#pragma mark Tree
// As on iOS, a mask's superlayer is the layer that it masks.
- (CALayer *)superlayer { return _superlayer ?: _masked; }
- (NSArray *)simSublayers { return [_subs copy] ?: @[]; }
- (NSArray *)sublayers {
  NSArray *all = _subs.count ? [_subs copy] : nil;
  for (CALayer *l in all) if (l->_simInternal) {
    NSMutableArray *a = [NSMutableArray arrayWithCapacity:all.count];
    for (CALayer *x in all) if (!x->_simInternal) [a addObject:x];
    return a.count ? a : nil;
  }
  return all;
}
- (void)setSublayers:(NSArray *)layers {
  for (CALayer *l in self.sublayers) [l removeFromSuperlayer];
  for (CALayer *l in layers) [self addSublayer:l];
}
- (void)simInsert:(CALayer *)l at:(NSUInteger)i {
  NSParameterAssert(l && l != self);
  if (l->_superlayer == self && [_subs indexOfObjectIdenticalTo:l] < i) i--;
  CALayer *keep = l;
  // Its animations go on if it only moves on the screen, for example when its order changes.
  [l removeFromSuperlayer];
  i = MIN(i, _subs.count);
  [_subs insertObject:keep atIndex:i];
  keep->_superlayer = self;
  if (keep->_needsLayout || keep->_marksBelow) { _marksBelow = YES; MarkAbove(self); }
  sr_layer_insert(_sr, keep->_sr, (int32_t)i);
  if (_geometryFlipped) [self simFlip];
  [_simFilterSources hideIn:self];
  if (keep->_ordered != self.simOnScreen) [keep simTellOrder:!keep->_ordered];
  // A layout that adds new layers each time would otherwise go on and on.
  if (!_isLayingOut) [self setNeedsLayout];
}
- (void)addSublayer:(CALayer *)l { [self simInsert:l at:_subs.count]; }
- (void)insertSublayer:(CALayer *)l atIndex:(unsigned)i {
  NSUInteger at = 0;
  for (; at < _subs.count && (_subs[at]->_simInternal || i); at++) if (!_subs[at]->_simInternal) i--;
  [self simInsert:l at:at];
}
- (void)insertSublayer:(CALayer *)l below:(CALayer *)s {
  NSUInteger i = s ? [_subs indexOfObjectIdenticalTo:s] : 0;
  [self simInsert:l at:i == NSNotFound ? 0 : i];
}
- (void)replaceSublayer:(CALayer *)old with:(CALayer *)l {
  NSUInteger i = [_subs indexOfObjectIdenticalTo:old];
  if (i == NSNotFound || old == l) return;
  [old removeFromSuperlayer];
  if (l) [self simInsert:l at:i];
}
- (void)insertSublayer:(CALayer *)l above:(CALayer *)s {
  NSUInteger i = s ? [_subs indexOfObjectIdenticalTo:s] : NSNotFound;
  [self simInsert:l at:i == NSNotFound ? _subs.count : i + 1];
}
- (void)removeFromSuperlayer {
  CALayer *parent = _superlayer;
  if (!parent) return;
  // Measured: a layer that is put somewhere else before the next frame goes on with its animations.
  // One that is taken out of a tree that has just left the screen isn't reached from there any more.
  static int leaving;
  if ((leaving && NSThread.isMainThread) || self.simOnScreen) { leaving++; SIMAfterLayout(^{ leaving--; if (!self.simOnScreen) [self simCancelTree]; }); }
  _superlayer = nil;
  sr_layer_remove_from_parent(_sr);
  CALayer *me = self;
  [parent->_subs removeObjectIdenticalTo:me];
  if (me->_ordered) [me simTellOrder:NO];
}

#pragma mark Geometry
// A presentation layer has no superlayer of its own: its model's place at this moment says where it is.
static CGPoint Convert(CGPoint p, CALayer *from, CALayer *to) {
  CALayer *a = from ? from->_model ?: from : nil, *b = to ? to->_model ?: to : nil;
  double then = from && from->_model ? SIMNow() : NAN, now = to && to->_model ? SIMNow() : NAN;
  SrPoint out = {p.x, p.y};
  if (!isnan(then) == !isnan(now)) sr_layer_convert_point(a ? a->_sr : NULL, b ? b->_sr : NULL, out, then, &out);
  else {
    if (a) sr_layer_convert_point(a->_sr, NULL, out, then, &out);
    if (b) sr_layer_convert_point(NULL, b->_sr, out, now, &out);
  }
  return CGPointMake(out.x, out.y);
}
- (CGPoint)convertPoint:(CGPoint)p fromLayer:(CALayer *)l { return Convert(p, l, self); }
- (CGPoint)convertPoint:(CGPoint)p toLayer:(CALayer *)l { return Convert(p, self, l); }
static CGRect ConvertRect(CGRect r, CGPoint (^f)(CGPoint)) {
  CGFloat x0 = CGRectGetMinX(r), y0 = CGRectGetMinY(r), x1 = CGRectGetMaxX(r), y1 = CGRectGetMaxY(r);
  CGPoint q[4] = {f(CGPointMake(x0, y0)), f(CGPointMake(x1, y0)), f(CGPointMake(x0, y1)), f(CGPointMake(x1, y1))};
  CGFloat l = q[0].x, rt = l, t = q[0].y, b = t;
  for (int i = 1; i < 4; i++) { l = MIN(l, q[i].x); rt = MAX(rt, q[i].x); t = MIN(t, q[i].y); b = MAX(b, q[i].y); }
  return CGRectMake(l, t, rt - l, b - t);
}
- (CGRect)convertRect:(CGRect)r fromLayer:(CALayer *)l { return ConvertRect(r, ^(CGPoint p) { return [self convertPoint:p fromLayer:l]; }); }
- (CGRect)convertRect:(CGRect)r toLayer:(CALayer *)l { return ConvertRect(r, ^(CGPoint p) { return [self convertPoint:p toLayer:l]; }); }
- (BOOL)containsPoint:(CGPoint)p { return CGRectContainsPoint(self.bounds, p); }
- (CALayer *)hitTest:(CGPoint)p {
  if (self.hidden) return nil;
  // A presentation layer has no superlayer of its own, so its model's place says how to get here, at this moment.
  CALayer *place = _model ?: self, *parent = place.superlayer;
  SrPoint at = {p.x, p.y};
  sr_layer_convert_point(parent ? parent->_sr : NULL, place->_sr, SIMPoint(p), _model ? SIMNow() : NAN, &at);
  CGPoint q = CGPointMake(at.x, at.y);
  BOOL inside = [self containsPoint:q];
  if (!inside && self.masksToBounds) return nil;
  NSArray<CALayer *> *all = [(_model ?: self).sublayers sortedArrayWithOptions:NSSortStable usingComparator:^NSComparisonResult(CALayer *a, CALayer *b) { return a.zPosition < b.zPosition ? NSOrderedAscending : a.zPosition > b.zPosition ? NSOrderedDescending : NSOrderedSame; }];
  for (CALayer *l in all.reverseObjectEnumerator) {
    CALayer *hit = [_model ? l.presentationLayer : l hitTest:q];
    if (hit) return hit;
  }
  return inside ? self : nil;
}

// Subclasses in apps needn't have a plain init, and one in Swift that lacks it stops the app. So this runs the init of the
// closest class of ours.
static id OwnInit(CALayer *l) {
  static void *ours; Dl_info at;
  if (!ours && dladdr((void *)OwnInit, &at)) ours = at.dli_fbase;
  IMP init = NULL;
  for (Class k = object_getClass(l); k; k = class_getSuperclass(k)) {
    init = class_getMethodImplementation(k, @selector(init));
    if (dladdr((void *)init, &at) && at.dli_fbase == ours) break;
  }
  typedef id (*Init)(id __attribute__((ns_consumed)), SEL) __attribute__((ns_returns_retained));
  return ((Init)init)(l, @selector(init));
}
// Not in the header, as in Apple's: Swift only takes `required init?(coder:)` in subclasses if the protocol alone asks for it.
// Gives a new layer, because the ones in archives aren't read.
- (instancetype)initWithCoder:(NSCoder *)coder { return OwnInit(self); }
- (void)encodeWithCoder:(NSCoder *)coder {}
+ (BOOL)supportsSecureCoding { return YES; }
static __unsafe_unretained CALayer *gShown;  // the one that -presentationLayer copies
- (instancetype)initWithLayer:(id)other {
  if ((self = OwnInit(self)) && other == gShown) { _model = other; gShown = nil; }  // what the app's own init sets is no change
  if (self && [other isKindOfClass:[CALayer class]]) _extra = [((CALayer *)other)->_extra mutableCopy];
  return self;
}
- (instancetype)presentationLayer {
  if (_model) return self;
  gShown = self;
  CALayer *copy = [[[self class] alloc] initWithLayer:self];
  gShown = nil;
  double v[64], now = SIMNow();
  for (int p = 0; p < SR_LAYER_PROPERTY_COUNT; p++) {
    if (p == SR_SPEED || p == SR_TIME_OFFSET || p == SR_BEGIN_TIME) continue;
    int32_t n = sr_layer_get_presentation(_sr, (SrLayerProperty)p, now, v, 64);
    if (n > 0 && n <= 64) sr_layer_set(copy->_sr, (SrLayerProperty)p, v, n);
  }
  SrColor c;
  if (_background && sr_layer_get(copy->_sr, SR_BACKGROUND_COLOR, &c.r, 4) == 4) copy->_background = CGColorCreateSRGB(c.r, c.g, c.b, c.a);
  CGColorRelease(copy->_border); CGColorRelease(copy->_shadow);
  sr_layer_get(copy->_sr, SR_BORDER_COLOR, &c.r, 4); copy->_border = CGColorCreateSRGB(c.r, c.g, c.b, c.a);
  sr_layer_get(copy->_sr, SR_SHADOW_COLOR, &c.r, 4); copy->_shadow = CGColorCreateSRGB(c.r, c.g, c.b, c.a);
  copy->_model = self;
  [self simPutOwnInto:copy at:now];
  return copy;
}
- (instancetype)modelLayer { return _model ?: self; }

#pragma mark Clock
- (float)speed { return [self simNumber:SR_SPEED]; }
- (void)setSpeed:(float)s { sr_layer_set_number(_sr, SR_SPEED, s); }
- (CFTimeInterval)timeOffset { return [self simNumber:SR_TIME_OFFSET]; }
- (void)setTimeOffset:(CFTimeInterval)t { sr_layer_set_number(_sr, SR_TIME_OFFSET, t); }
- (CFTimeInterval)beginTime { return [self simNumber:SR_BEGIN_TIME]; }
- (void)setBeginTime:(CFTimeInterval)t { sr_layer_set_number(_sr, SR_BEGIN_TIME, t); }
// A layer's clock is a straight line over the root's.
static double Unconvert(CALayer *l, double t) {
  if (!l) return t;
  double now = SIMNow(), at = sr_layer_convert_time(l->_sr, now), rate = sr_layer_convert_time(l->_sr, now + 1) - at;
  return rate != 0 ? now + (t - at) / rate : now;
}
- (CFTimeInterval)convertTime:(CFTimeInterval)t fromLayer:(CALayer *)l { return sr_layer_convert_time(_sr, Unconvert(l, t)); }
- (CFTimeInterval)convertTime:(CFTimeInterval)t toLayer:(CALayer *)l { t = Unconvert(self, t); return l ? sr_layer_convert_time(l->_sr, t) : t; }

#pragma mark Other values
// Layers hold any value under any key.
// Colors and paths come here too, because GNUstep's key-value coding doesn't know properties of Core Graphics types.
static SEL GraphicsAccessor(Class c, NSString *k, BOOL sets) {
  objc_property_t p = class_getProperty(c, k.UTF8String);
  const char *type = p ? property_getAttributes(p) : NULL;
  if (!type || strncmp(type, "T^{CG", 5)) return NULL;
  return sets ? NSSelectorFromString([NSString stringWithFormat:@"set%@%@:", [k substringToIndex:1].uppercaseString, [k substringFromIndex:1]]) : NSSelectorFromString(k);
}
- (id)valueForUndefinedKey:(NSString *)k {
  SEL get = GraphicsAccessor(self.class, k, NO);
  return get && [self respondsToSelector:get] ? (__bridge id)((void *(*)(id, SEL))[self methodForSelector:get])(self, get) : _extra[k];
}
- (void)setNilValueForKey:(NSString *)k { if (GraphicsAccessor(self.class, k, YES)) [self setValue:nil forUndefinedKey:k]; else [super setNilValueForKey:k]; }
- (void)setValue:(id)v forUndefinedKey:(NSString *)k {
  SEL set = GraphicsAccessor(self.class, k, YES);
  if (set && [self respondsToSelector:set]) { ((void (*)(id, SEL, void *))[self methodForSelector:set])(self, set, v == NSNull.null ? NULL : (__bridge void *)v); return; }
  if (!_extra) _extra = [NSMutableDictionary new];
  [_extra setValue:v forKey:k];
  // Has no property on iOS either: apps recolour text and pictures with it through key-value coding.
  if ([k isEqualToString:@"contentsMultiplyColor"]) { SrColor c = v && v != NSNull.null ? SIMColor((__bridge CGColorRef)v) : (SrColor){1, 1, 1, 1}; [self simSet:SR_CONTENTS_MULTIPLY values:&c.r count:4]; }
}

#pragma mark Layout and display
- (CGSize)preferredFrameSize { return self.bounds.size; }
NSUInteger SIMLayoutStamp;
- (void)setNeedsLayout { if (!_needsLayout) { SIMLayoutStamp++; _needsLayout = YES; } MarkAbove(self); }
- (BOOL)needsLayout { return _needsLayout; }
- (BOOL)simIsLayingOut { return _isLayingOut; }
- (void)layoutSublayers {
  id<CALayerDelegate> d = self.delegate;
  if ([d respondsToSelector:@selector(layoutSublayersOfLayer:)]) [d layoutSublayersOfLayer:self];
}
// Lays out the subtree, starting at the topmost ancestor that needs it.
- (void)layoutIfNeeded {
  CALayer *top = self;
  // Up to the first one that needs no layout. What waits further up may be in the middle of its own update.
  // Nor into one that is being laid out now: a page that changes a constraint and then lays out a subview would start over each time.
  for (CALayer *p = _superlayer; p && p->_needsLayout && !p->_isLayingOut; p = p->_superlayer) top = p;
  [top simLayoutTree];
}
static BOOL gRestless;  // the last layout ended at its limit
// The layers of this subtree that need layout, as iOS orders them (measured): each before its sublayers, and the last sublayer's branch first.
// Branches where nothing is marked are left out. NO if there are none.
- (BOOL)simCollect:(NSMutableArray<CALayer *> *)list {
  if (_needsLayout) [list addObject:self];
  if (_marksBelow) {
    BOOL any = NO;
    for (NSUInteger k = _subs.count; k-- > 0;) any |= [_subs[k] simCollect:list];
    any |= [_mask simCollect:list];  // outside the tree, but laid out and drawn with it
    _marksBelow = any;
  }
  return _needsLayout || _marksBelow;
}
- (BOOL)simRestless { return gRestless; }
- (void)simLayoutTree {
  // What is marked while others are laid out waits for the next round, unless its turn is still to come. A layer may mark itself again
  // each time; the limit keeps that from hanging.
  NSMutableArray<CALayer *> *list = [NSMutableArray new];
  int round = 0;
  for (; round < 100 && [self simCollect:list]; round++) {
    for (CALayer *l in list) {
      if (!l->_needsLayout || (l != self && !l->_superlayer && !l->_masked)) continue;  // laid out or taken away meanwhile
      l->_needsLayout = NO; l->_isLayingOut = YES; [l layoutSublayers]; l->_isLayingOut = NO;
    }
    if (round < 99) [list removeAllObjects];
  }
  gRestless = round == 100;
  if (round == 100) {
    for (CALayer *l in list) if (l->_needsLayout && getenv("SIM_FRAME_TIMES")) fprintf(stderr, "slow: the layout of %s asks for another one each time\n", object_getClassName(l.delegate ?: l));
  }
}
- (void)setNeedsDisplay { _needsDisplay = YES; }
- (void)setNeedsDisplayInRect:(CGRect)r { [self setNeedsDisplay]; }
- (BOOL)needsDisplay { return _needsDisplay; }
- (void)displayIfNeeded {
  if (!_needsDisplay) return;
  // A layer without a size waits until it has one. Lottie starts its animations in -display and needs the sizes there.
  if (CGRectIsEmpty(self.bounds)) { if (_hasPicture) { _hasPicture = NO; sr_layer_set_picture(_sr, NULL); } return; }
  _needsDisplay = NO; [self display];
}
- (void)simDisplayTree {
  _shown = YES;
  [self displayIfNeeded];
  if (_simFilterSources) { [_simFilterSources hideIn:self]; [_simFilterSources maskIn:self]; }
  for (CALayer *l in [_subs copy]) [l simDisplayTree];
  [_mask simDisplayTree];
}
- (void)display {
  id<CALayerDelegate> d = self.delegate;
  if ([d respondsToSelector:@selector(displayLayer:)]) { [d displayLayer:self]; return; }
  CGRect b = self.bounds;
  if (CGRectIsEmpty(b)) { sr_layer_set_picture(_sr, NULL); return; }
  SIMCGContext *c = [[SIMCGContext alloc] initTaking:sr_context_create_recording_rect(SIMRect(b))];
  // As it looks now, if it draws from properties that are moving.
  [_simRedraw && self.simOwnMoves ? self.presentationLayer : self drawInContext:c.ref];
  SrPicture *p = sr_context_finish_recording(c->_c);
  sr_layer_set_picture(_sr, p); _hasPicture = YES;
  sr_release(p);
}
- (void)drawInContext:(CGContextRef)c {
  id<CALayerDelegate> d = self.delegate ?: _model.delegate;
  if ([d respondsToSelector:@selector(drawLayer:inContext:)]) [d drawLayer:self inContext:c];
}
- (void)renderInContext:(CGContextRef)c {
  [self layoutIfNeeded];  // Apps draw views that were never on screen this way, and rely on their layout.
  [self simDisplayTree];
  if (sr_context_is_page(SIMContext(c))) { SIMDrawLayer(self, SIMContext(c)); return; }  // a PDF keeps the text
  SrImage *i = SIMCopyLayerImage(self);
  if (!i) return;
  sr_context_draw_image(SIMContext(c), i, SIMRect(self.bounds));
  sr_release(i);
}
@end

#pragma mark Transform
@implementation CATransformLayer
- (void)setBackgroundColor:(CGColorRef)c {}
- (void)setContents:(id)c {}
- (void)setBorderWidth:(CGFloat)w {}
- (void)setShadowOpacity:(float)o {}
- (void)setMasksToBounds:(BOOL)m {}
- (void)display {}
@end

#pragma mark Gradient

CAGradientLayerType const kCAGradientLayerAxial = @"axial", kCAGradientLayerRadial = @"radial", kCAGradientLayerConic = @"conic";
@implementation CAGradientLayer
+ (SrLayerKind)simLayerKind { return SR_LAYER_GRADIENT; }
- (void)setColors:(NSArray *)cs {
  _colors = [cs copy];
  double v[4 * MAX(cs.count, 1)];
  for (NSUInteger i = 0; i < cs.count; i++) {
    SrColor c = SIMColor((__bridge CGColorRef)cs[i]);
    memcpy(v + 4 * i, &c, sizeof c);
  }
  [self simSet:SR_GRADIENT_COLORS values:v count:(int32_t)(4 * cs.count)];
}
- (void)setLocations:(NSArray *)ls {
  _locations = [ls copy];
  double v[MAX(ls.count, 1)];
  for (NSUInteger i = 0; i < ls.count; i++) v[i] = [ls[i] doubleValue];
  [self simSet:SR_GRADIENT_LOCATIONS values:v count:(int32_t)ls.count];
}
- (CGPoint)startPoint { double v[2] = {0}; sr_layer_get(self.srLayer, SR_GRADIENT_START, v, 2); return CGPointMake(v[0], v[1]); }
- (void)setStartPoint:(CGPoint)p { double v[2] = {p.x, p.y}; [self simSet:SR_GRADIENT_START values:v count:2]; }
- (CGPoint)endPoint { double v[2] = {0}; sr_layer_get(self.srLayer, SR_GRADIENT_END, v, 2); return CGPointMake(v[0], v[1]); }
- (void)setEndPoint:(CGPoint)p { double v[2] = {p.x, p.y}; [self simSet:SR_GRADIENT_END values:v count:2]; }
- (CAGradientLayerType)type {
  int t = (int)[self simNumber:SR_GRADIENT_TYPE];
  return t == SR_GRADIENT_RADIAL ? kCAGradientLayerRadial : t == SR_GRADIENT_CONIC ? kCAGradientLayerConic : kCAGradientLayerAxial;
}
- (void)setType:(CAGradientLayerType)t {
  sr_layer_set_number(self.srLayer, SR_GRADIENT_TYPE, [t isEqual:kCAGradientLayerRadial] ? SR_GRADIENT_RADIAL : [t isEqual:kCAGradientLayerConic] ? SR_GRADIENT_CONIC : SR_GRADIENT_LINEAR);
}
@end

#pragma mark Shape

CAShapeLayerFillRule const kCAFillRuleNonZero = @"non-zero", kCAFillRuleEvenOdd = @"even-odd";
CAShapeLayerLineCap const kCALineCapButt = @"butt", kCALineCapRound = @"round", kCALineCapSquare = @"square";
CAShapeLayerLineJoin const kCALineJoinMiter = @"miter", kCALineJoinRound = @"round", kCALineJoinBevel = @"bevel";
@implementation CAShapeLayer
+ (SrLayerKind)simLayerKind { return SR_LAYER_SHAPE; }
- (instancetype)init {
  if ((self = [super init])) {
    _fillColor = CGColorCreateSRGB(0, 0, 0, 1);
    _fillRule = kCAFillRuleNonZero; _lineCap = kCALineCapButt; _lineJoin = kCALineJoinMiter;
  }
  return self;
}
- (void)dealloc { CGPathRelease(_path); CGColorRelease(_fillColor); CGColorRelease(_strokeColor); }
- (void)setPath:(CGPathRef)p { CGPathRef c = p ? CGPathCreateCopy(p) : NULL; CGPathRelease(_path); _path = c; sr_layer_set_path(self.srLayer, SIMPath(c)); }
- (void)setFillColor:(CGColorRef)c { CGColorRetain(c); CGColorRelease(_fillColor); _fillColor = c; [self simSet:SR_FILL_COLOR color:c]; }
- (void)setStrokeColor:(CGColorRef)c { CGColorRetain(c); CGColorRelease(_strokeColor); _strokeColor = c; [self simSet:SR_STROKE_COLOR color:c]; }
- (void)setFillRule:(CAShapeLayerFillRule)r { _fillRule = [r copy]; sr_layer_set_number(self.srLayer, SR_FILL_EVEN_ODD, [r isEqual:kCAFillRuleEvenOdd]); }
#define NUMBER(get, set, prop) - (CGFloat)get { return [self simNumber:prop]; } - (void)set:(CGFloat)v { [self simSet:prop number:v]; }
NUMBER(strokeStart, setStrokeStart, SR_STROKE_START)
NUMBER(strokeEnd, setStrokeEnd, SR_STROKE_END)
NUMBER(lineWidth, setLineWidth, SR_LINE_WIDTH)
NUMBER(miterLimit, setMiterLimit, SR_MITER_LIMIT)
NUMBER(lineDashPhase, setLineDashPhase, SR_LINE_DASH_PHASE)
#undef NUMBER
- (void)setLineCap:(CAShapeLayerLineCap)c { _lineCap = [c copy]; sr_layer_set_number(self.srLayer, SR_LINE_CAP, [c isEqual:kCALineCapRound] ? SR_CAP_ROUND : [c isEqual:kCALineCapSquare] ? SR_CAP_SQUARE : SR_CAP_BUTT); }
- (void)setLineJoin:(CAShapeLayerLineJoin)j { _lineJoin = [j copy]; sr_layer_set_number(self.srLayer, SR_LINE_JOIN, [j isEqual:kCALineJoinRound] ? SR_JOIN_ROUND : [j isEqual:kCALineJoinBevel] ? SR_JOIN_BEVEL : SR_JOIN_MITER); }
- (void)setLineDashPattern:(NSArray *)d {
  _lineDashPattern = [d copy];
  double v[MAX(d.count, 1)];
  for (NSUInteger i = 0; i < d.count; i++) v[i] = [d[i] doubleValue];
  sr_layer_set(self.srLayer, SR_LINE_DASH_PATTERN, v, (int32_t)d.count);
}
@end
