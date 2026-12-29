#import "CALayerPrivate.h"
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
static NSMutableArray *gStates;

@implementation SIMAnimationState
+ (SIMAnimationState *)current {
  id top = gStates.lastObject;
  return top == (id)[NSNull null] ? nil : top;
}
+ (void)push:(SIMAnimationState *)state {
  if (!gStates) gStates = [NSMutableArray new];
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

#pragma mark Layer

NSInteger SIMFiniteAnimations;
static void AnimationDone(void *user, bool finished) {
  SIMAnimationState *state = (__bridge_transfer SIMAnimationState *)user;
  if (!state.repeats) SIMFiniteAnimations--;
  [state releasePendingFinished:finished];
}

@implementation CALayer {
  SrLayer *_sr;
  NSMutableArray<CALayer *> *_subs;
  CGColorRef _background, _border, _shadow;
  BOOL _needsLayout, _needsDisplay;
}
@synthesize simIsScreenRoot = _simIsScreenRoot;
+ (instancetype)layer { return [self new]; }
+ (SrLayerKind)simLayerKind { return SR_LAYER_PLAIN; }

- (instancetype)init {
  if ((self = [super init])) {
    _sr = sr_layer_create([[self class] simLayerKind]);
    _subs = [NSMutableArray new];
    _contentsScale = 1;
    // What Apple's simulator draws for a plain cornerRadius isn't quite a circle.
    sr_layer_set_number(_sr, SR_CORNER_CURVE, SR_CORNER_UIKIT);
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
  CGColorRelease(_background); CGColorRelease(_border); CGColorRelease(_shadow);
}
- (SrLayer *)srLayer { return _sr; }
- (BOOL)simOnScreen {
  CALayer *l = self;
  while (l->_superlayer) l = l->_superlayer;
  return l.simIsScreenRoot;
}
- (void)simCancelTree {
  sr_layer_remove_all_animations(_sr);
  for (CALayer *l in [_subs copy]) [l simCancelTree];
}

// Every animatable property goes through here, so UIView animation blocks work
// for all of them. Several properties can change in one block; each gets its
// own animation, keyed by property so that a later change replaces it.
- (void)simSet:(SrLayerProperty)prop values:(const double *)v count:(int32_t)n {
  double old[20], shown[20];
  if (sr_layer_get(_sr, prop, old, 20) == n && memcmp(old, v, sizeof(double) * n) == 0) return;
  SIMAnimationState *state = [SIMAnimationState current];
  char key[16];
  snprintf(key, sizeof key, "p%d", (int)prop);
  // Off screen, nothing ticks the animation, so it would never complete.
  if (!state || state.duration + state.delay <= 0 || !self.simOnScreen) {
    sr_layer_set(_sr, prop, v, n);
    return;
  }
  double now = SIMNow();
  bool live = sr_layer_has_animation(_sr, key);
  // Start from what is on screen, so an interrupted animation doesn't jump.
  if (!live || sr_layer_get_presentation(_sr, prop, now, shown, 20) != n) memcpy(shown, old, sizeof shown);
  sr_layer_set(_sr, prop, v, n);
  SrAnimation *a = sr_animation_create(prop, state.duration);
  sr_animation_add_keyframe(a, 0, shown, n);
  sr_animation_add_keyframe(a, 1, v, n);
  if (state.spring) sr_animation_set_spring(a, 1, state.stiffness, state.damping, state.initialVelocity);
  else sr_animation_set_timing(a, -1, state.c1x, state.c1y, state.c2x, state.c2y);
  if (state.repeats) sr_animation_set_repeat(a, INFINITY, state.autoreverses);
  else if (state.autoreverses) sr_animation_set_repeat(a, 1, true);
  sr_animation_set_fill_mode(a, SR_FILL_BACKWARDS, true);  // hold the start value during the delay
  [state retainPending];
  if (!state.repeats) SIMFiniteAnimations++;
  sr_animation_set_completion(a, AnimationDone, (__bridge_retained void *)state);
  sr_layer_add_animation(_sr, a, key, now + state.delay);
  sr_release(a);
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
  if (!CGSizeEqualToSize(old.size, b.size)) [self setNeedsLayout];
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
  return CGRectOffset(CGRectApplyAffineTransform(local, self.affineTransform), p.x, p.y);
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
NUMBER(CGFloat, zPosition, setZPosition, SR_Z_POSITION)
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
- (CGSize)shadowOffset { double v[2] = {0}; sr_layer_get(_sr, SR_SHADOW_OFFSET, v, 2); return CGSizeMake(v[0], v[1]); }
- (void)setShadowOffset:(CGSize)s { double v[2] = {s.width, s.height}; [self simSet:SR_SHADOW_OFFSET values:v count:2]; }
- (void)setMask:(CALayer *)m { _mask = m; sr_layer_set_mask(_sr, m ? m->_sr : NULL); }
- (void)setName:(NSString *)n { _name = [n copy]; sr_layer_set_name(_sr, n.UTF8String); }

#pragma mark Tree
- (NSArray *)sublayers { return _subs.count ? [_subs copy] : nil; }
- (void)setSublayers:(NSArray *)layers {
  for (CALayer *l in [_subs copy]) [l removeFromSuperlayer];
  for (CALayer *l in layers) [self addSublayer:l];
}
- (void)simInsert:(CALayer *)l at:(NSUInteger)i {
  NSParameterAssert(l && l != self);
  if (l->_superlayer == self && [_subs indexOfObjectIdenticalTo:l] < i) i--;
  CALayer *keep = l;
  [l removeFromSuperlayer];
  i = MIN(i, _subs.count);
  [_subs insertObject:keep atIndex:i];
  keep->_superlayer = self;
  sr_layer_insert(_sr, keep->_sr, (int32_t)i);
  [self setNeedsLayout];
}
- (void)addSublayer:(CALayer *)l { [self simInsert:l at:_subs.count]; }
- (void)insertSublayer:(CALayer *)l atIndex:(unsigned)i { [self simInsert:l at:i]; }
- (void)insertSublayer:(CALayer *)l below:(CALayer *)s {
  NSUInteger i = s ? [_subs indexOfObjectIdenticalTo:s] : 0;
  [self simInsert:l at:i == NSNotFound ? 0 : i];
}
- (void)insertSublayer:(CALayer *)l above:(CALayer *)s {
  NSUInteger i = s ? [_subs indexOfObjectIdenticalTo:s] : NSNotFound;
  [self simInsert:l at:i == NSNotFound ? _subs.count : i + 1];
}
- (void)removeFromSuperlayer {
  CALayer *parent = _superlayer;
  if (!parent) return;
  if (self.simOnScreen) [self simCancelTree];
  _superlayer = nil;
  sr_layer_remove_from_parent(_sr);
  [parent->_subs removeObjectIdenticalTo:self];
}

#pragma mark Geometry
- (CGPoint)convertPoint:(CGPoint)p fromLayer:(CALayer *)l {
  SrPoint out = {p.x, p.y};
  sr_layer_convert_point(l ? l->_sr : NULL, _sr, SIMPoint(p), NAN, &out);
  return CGPointMake(out.x, out.y);
}
- (CGPoint)convertPoint:(CGPoint)p toLayer:(CALayer *)l {
  SrPoint out = {p.x, p.y};
  sr_layer_convert_point(_sr, l ? l->_sr : NULL, SIMPoint(p), NAN, &out);
  return CGPointMake(out.x, out.y);
}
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

- (instancetype)presentationLayer {
  static const SrLayerProperty props[] = {SR_BOUNDS, SR_POSITION, SR_ANCHOR_POINT, SR_TRANSFORM, SR_OPACITY,
                                          SR_BACKGROUND_COLOR, SR_CORNER_RADIUS, SR_BORDER_WIDTH};
  CALayer *copy = [[self class] new];
  double v[20], now = SIMNow();
  for (size_t i = 0; i < sizeof props / sizeof *props; i++) {
    int32_t n = sr_layer_get_presentation(_sr, props[i], now, v, 20);
    if (n > 0 && n <= 20) sr_layer_set(copy->_sr, props[i], v, n);
  }
  SrColor c;
  if (sr_layer_get(copy->_sr, SR_BACKGROUND_COLOR, &c.r, 4) == 4) copy->_background = CGColorCreateSRGB(c.r, c.g, c.b, c.a);
  return copy;
}

#pragma mark Layout and display
NSUInteger SIMLayoutStamp;
- (void)setNeedsLayout { if (!_needsLayout) SIMLayoutStamp++; _needsLayout = YES; }
- (BOOL)needsLayout { return _needsLayout; }
- (void)layoutSublayers {
  id<CALayerDelegate> d = self.delegate;
  if ([d respondsToSelector:@selector(layoutSublayersOfLayer:)]) [d layoutSublayersOfLayer:self];
}
// Lays out the subtree, starting at the topmost ancestor that needs it.
- (void)layoutIfNeeded {
  CALayer *top = self;
  for (CALayer *p = _superlayer; p; p = p->_superlayer) if (p->_needsLayout) top = p;
  [top simLayoutTree];
}
- (void)simLayoutTree {
  // A layout pass may dirty its own layer again; bound that so a bug can't hang.
  for (int i = 0; _needsLayout && i < 100; i++) { _needsLayout = NO; [self layoutSublayers]; }
  for (CALayer *l in [_subs copy]) [l simLayoutTree];
}
- (void)setNeedsDisplay { _needsDisplay = YES; }
- (BOOL)needsDisplay { return _needsDisplay; }
- (void)displayIfNeeded { if (_needsDisplay) { _needsDisplay = NO; [self display]; } }
- (void)simDisplayTree {
  [self displayIfNeeded];
  for (CALayer *l in [_subs copy]) [l simDisplayTree];
}
- (void)display {
  id<CALayerDelegate> d = self.delegate;
  if ([d respondsToSelector:@selector(displayLayer:)]) { [d displayLayer:self]; return; }
  CGRect b = self.bounds;
  if (CGRectIsEmpty(b)) { sr_layer_set_picture(_sr, NULL); return; }
  SrContext *c = sr_context_create_recording_rect(SIMRect(b));
  [self drawInContext:c];
  SrPicture *p = sr_context_finish_recording(c);
  sr_layer_set_picture(_sr, p);
  sr_release(p); sr_release(c);
}
- (void)drawInContext:(CGContextRef)c {
  id<CALayerDelegate> d = self.delegate;
  if ([d respondsToSelector:@selector(drawLayer:inContext:)]) [d drawLayer:self inContext:c];
}
- (void)removeAllAnimations { sr_layer_remove_all_animations(_sr); }
@end
