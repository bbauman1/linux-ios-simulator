// CAAnimation classes, and running them on a layer through the renderer.
#import "UIKitPrivate.h"

CAAnimationRotationMode const kCAAnimationRotateAuto = @"auto", kCAAnimationRotateAutoReverse = @"auto-reverse";
CAAnimationCalculationMode const kCAAnimationLinear = @"linear", kCAAnimationDiscrete = @"discrete", kCAAnimationPaced = @"paced",
    kCAAnimationCubic = @"cubic", kCAAnimationCubicPaced = @"cubicPaced";
CATransitionType const kCATransitionFade = @"fade", kCATransitionMoveIn = @"moveIn", kCATransitionPush = @"push", kCATransitionReveal = @"reveal";
CATransitionSubtype const kCATransitionFromRight = @"fromRight", kCATransitionFromLeft = @"fromLeft", kCATransitionFromTop = @"fromTop", kCATransitionFromBottom = @"fromBottom";

@implementation NSNull (CAActionAdditions)
- (void)runActionForKey:(NSString *)e object:(id)o arguments:(NSDictionary *)d {}
@end

#pragma mark Classes

@implementation CAAnimation { NSMutableDictionary *_extra; }
@synthesize beginTime = _beginTime, duration = _duration, speed = _speed, timeOffset = _timeOffset, repeatCount = _repeatCount,
            repeatDuration = _repeatDuration, autoreverses = _autoreverses, fillMode = _fillMode;
+ (instancetype)animation { return [self new]; }
- (instancetype)init {
  if ((self = [super init])) { _speed = 1; _removedOnCompletion = YES; _fillMode = kCAFillModeRemoved; }
  return self;
}
- (id)copyWithZone:(NSZone *)z {
  CAAnimation *a = [[self class] new];
  a.beginTime = _beginTime; a.duration = _duration; a.speed = _speed; a.timeOffset = _timeOffset; a.repeatCount = _repeatCount;
  a.repeatDuration = _repeatDuration; a.autoreverses = _autoreverses; a.fillMode = _fillMode; a.timingFunction = _timingFunction;
  a.delegate = _delegate; a.removedOnCompletion = _removedOnCompletion;
  a->_extra = [_extra mutableCopy];
  return a;
}
// Animations hold any value under any key, usually to tell them apart in the delegate.
- (id)valueForUndefinedKey:(NSString *)k { return _extra[k]; }
- (void)setValue:(id)v forUndefinedKey:(NSString *)k { if (!_extra) _extra = [NSMutableDictionary new]; [_extra setValue:v forKey:k]; }
- (void)runActionForKey:(NSString *)e object:(id)o arguments:(NSDictionary *)d { if ([o isKindOfClass:[CALayer class]]) [o addAnimation:self forKey:e]; }
@end

CAValueFunctionName const kCAValueFunctionRotateX = @"rotateX", kCAValueFunctionRotateY = @"rotateY", kCAValueFunctionRotateZ = @"rotateZ";
CAValueFunctionName const kCAValueFunctionScale = @"scale", kCAValueFunctionScaleX = @"scaleX", kCAValueFunctionScaleY = @"scaleY", kCAValueFunctionScaleZ = @"scaleZ";
CAValueFunctionName const kCAValueFunctionTranslate = @"translate", kCAValueFunctionTranslateX = @"translateX", kCAValueFunctionTranslateY = @"translateY", kCAValueFunctionTranslateZ = @"translateZ";
@implementation CAValueFunction
+ (instancetype)functionWithName:(CAValueFunctionName)n { CAValueFunction *f = [self new]; f->_name = [n copy]; return f; }
@end
static NSString *PathOf(CAPropertyAnimation *a) {
  NSString *f = a.valueFunction.name, *path = a.keyPath;
  // Swift calls `hidden` `isHidden`.
  if (path.length > 2 && [path hasPrefix:@"is"] && isupper([path characterAtIndex:2])) return [[path substringWithRange:NSMakeRange(2, 1)].lowercaseString stringByAppendingString:[path substringFromIndex:3]];
  if (!f || ![a.keyPath isEqual:@"transform"]) return a.keyPath;
  NSString *kind = [f hasPrefix:@"rotate"] ? @"rotation" : [f hasPrefix:@"scale"] ? @"scale" : @"translation", *axis = [f substringFromIndex:[f length] - 1].lowercaseString;
  return [@"xyz" containsString:axis] ? [NSString stringWithFormat:@"transform.%@.%@", kind, axis] : [@"transform.function." stringByAppendingString:f];
}
@implementation CAPropertyAnimation
+ (instancetype)animationWithKeyPath:(NSString *)p { CAPropertyAnimation *a = [self new]; a.keyPath = p; return a; }
- (id)copyWithZone:(NSZone *)z {
  CAPropertyAnimation *a = [super copyWithZone:z];
  a.valueFunction = _valueFunction; a.keyPath = _keyPath; a.additive = _additive; a.cumulative = _cumulative;
  return a;
}
@end
@implementation CABasicAnimation
- (id)copyWithZone:(NSZone *)z { CABasicAnimation *a = [super copyWithZone:z]; a.fromValue = _fromValue; a.toValue = _toValue; a.byValue = _byValue; return a; }
@end
@implementation CAKeyframeAnimation
- (instancetype)init { if ((self = [super init])) { _calculationMode = kCAAnimationLinear; _simPart = -1; } return self; }
- (void)dealloc { CGPathRelease(_path); }
- (void)setPath:(CGPathRef)p { CGPathRef c = p ? CGPathCreateCopy(p) : NULL; CGPathRelease(_path); _path = c; }
- (id)copyWithZone:(NSZone *)z {
  CAKeyframeAnimation *a = [super copyWithZone:z];
  a.values = _values; a.path = _path; a.keyTimes = _keyTimes; a.timingFunctions = _timingFunctions; a.calculationMode = _calculationMode; a.rotationMode = _rotationMode; a.simPart = _simPart;
  return a;
}
@end

void SIMSpringFor(double duration, double bounce, double *stiffness, double *damping) {
  double w = 2 * M_PI / MAX(duration, 1e-3);
  bounce = MAX(-0.99, MIN(1, bounce));
  double ratio = bounce >= 0 ? 1 - bounce : 1 / (1 + bounce);
  *stiffness = w * w;
  *damping = 2 * ratio * w;
}
@implementation CASpringAnimation
- (instancetype)init { if ((self = [super init])) { _mass = 1; _stiffness = 100; _damping = 10; } return self; }
- (instancetype)initWithPerceptualDuration:(CFTimeInterval)d bounce:(CGFloat)b {
  if ((self = [self init])) { double k, c; SIMSpringFor(d, b, &k, &c); _stiffness = k; _damping = c; _allowsOverdamping = b < 0; }
  return self;
}
- (id)copyWithZone:(NSZone *)z {
  CASpringAnimation *a = [super copyWithZone:z];
  a.mass = _mass; a.stiffness = _stiffness; a.damping = _damping; a.initialVelocity = _initialVelocity; a.allowsOverdamping = _allowsOverdamping;
  return a;
}
// Without allowsOverdamping, more damping than critical counts as critical.
- (double)simDamping { return _allowsOverdamping ? _damping : MIN(_damping, 2 * sqrt(_stiffness * _mass)); }
- (CFTimeInterval)settlingDuration { return sr_spring_settling_duration(_mass, _stiffness, self.simDamping, _initialVelocity); }
- (CFTimeInterval)perceptualDuration { return 2 * M_PI / sqrt(_stiffness / _mass); }
- (CGFloat)bounce { double r = self.simDamping / (2 * sqrt(_stiffness * _mass)); return r <= 1 ? 1 - r : 1 / r - 1; }
@end
@implementation CAAnimationGroup
- (id)copyWithZone:(NSZone *)z { CAAnimationGroup *a = [super copyWithZone:z]; a.animations = [[NSArray alloc] initWithArray:_animations ?: @[] copyItems:YES]; return a; }
@end
@implementation CATransition
- (instancetype)init { if ((self = [super init])) { _type = kCATransitionFade; _endProgress = 1; } return self; }
- (id)copyWithZone:(NSZone *)z { CATransition *a = [super copyWithZone:z]; a.type = _type; a.subtype = _subtype; a.startProgress = _startProgress; a.endProgress = _endProgress; return a; }
@end

#pragma mark Key paths and values

// What the renderer calls the thing at a key path: a whole property, or one number of it.
typedef struct { SrLayerProperty key; int count, part; } SIMKey;
static const struct { const char *name; SIMKey key; } kKeys[] = {
  {"bounds", {SR_BOUNDS, 4, -1}}, {"bounds.size", {SR_KEY_BOUNDS_SIZE, 2, -1}}, {"bounds.origin", {SR_KEY_BOUNDS_ORIGIN, 2, -1}},
  {"bounds.size.width", {SR_KEY_BOUNDS_SIZE, 2, 0}}, {"bounds.size.height", {SR_KEY_BOUNDS_SIZE, 2, 1}},
  {"bounds.origin.x", {SR_KEY_BOUNDS_ORIGIN, 2, 0}}, {"bounds.origin.y", {SR_KEY_BOUNDS_ORIGIN, 2, 1}},
  {"position", {SR_POSITION, 2, -1}}, {"position.x", {SR_KEY_POSITION_X, 1, -1}}, {"position.y", {SR_KEY_POSITION_Y, 1, -1}},
  {"anchorPoint", {SR_ANCHOR_POINT, 2, -1}}, {"zPosition", {SR_Z_POSITION, 1, -1}},
  {"transform", {SR_TRANSFORM, 16, -1}}, {"sublayerTransform", {SR_SUBLAYER_TRANSFORM, 16, -1}}, {"instanceTransform", {SR_INSTANCE_TRANSFORM, 16, -1}}, {"instanceColor", {SR_INSTANCE_COLOR, 4, -1}},
  {"transform.rotation", {SR_KEY_ROTATION_Z, 1, -1}}, {"transform.rotation.z", {SR_KEY_ROTATION_Z, 1, -1}},
  {"transform.rotation.x", {SR_KEY_ROTATION_X, 1, -1}}, {"transform.rotation.y", {SR_KEY_ROTATION_Y, 1, -1}},
  {"transform.scale", {SR_KEY_SCALE, 1, -1}}, {"transform.scale.x", {SR_KEY_SCALE_X, 1, -1}}, {"transform.scale.y", {SR_KEY_SCALE_Y, 1, -1}},
  {"transform.translation.x", {SR_KEY_TRANSLATION_X, 1, -1}}, {"transform.translation.y", {SR_KEY_TRANSLATION_Y, 1, -1}},
  {"sublayerTransform.rotation", {SR_KEY_SUBLAYERS_ROTATION_Z, 1, -1}}, {"sublayerTransform.rotation.z", {SR_KEY_SUBLAYERS_ROTATION_Z, 1, -1}},
  {"sublayerTransform.rotation.x", {SR_KEY_SUBLAYERS_ROTATION_X, 1, -1}}, {"sublayerTransform.rotation.y", {SR_KEY_SUBLAYERS_ROTATION_Y, 1, -1}},
  {"sublayerTransform.scale", {SR_KEY_SUBLAYERS_SCALE, 1, -1}}, {"sublayerTransform.scale.x", {SR_KEY_SUBLAYERS_SCALE_X, 1, -1}},
  {"sublayerTransform.scale.y", {SR_KEY_SUBLAYERS_SCALE_Y, 1, -1}}, {"sublayerTransform.translation.x", {SR_KEY_SUBLAYERS_TRANSLATION_X, 1, -1}},
  {"sublayerTransform.translation.y", {SR_KEY_SUBLAYERS_TRANSLATION_Y, 1, -1}},
  {"opacity", {SR_OPACITY, 1, -1}}, {"hidden", {SR_HIDDEN, 1, -1}}, {"backgroundColor", {SR_BACKGROUND_COLOR, 4, -1}},
  {"cornerRadius", {SR_CORNER_RADIUS, 1, -1}}, {"borderWidth", {SR_BORDER_WIDTH, 1, -1}}, {"borderColor", {SR_BORDER_COLOR, 4, -1}},
  {"shadowColor", {SR_SHADOW_COLOR, 4, -1}}, {"shadowOpacity", {SR_SHADOW_OPACITY, 1, -1}}, {"shadowRadius", {SR_SHADOW_RADIUS, 1, -1}},
  {"shadowOffset", {SR_SHADOW_OFFSET, 2, -1}}, {"shadowOffset.width", {SR_SHADOW_OFFSET, 2, 0}}, {"shadowOffset.height", {SR_SHADOW_OFFSET, 2, 1}},
  {"contentsRect", {SR_CONTENTS_RECT, 4, -1}}, {"contentsMultiplyColor", {SR_CONTENTS_MULTIPLY, 4, -1}},
  {"colors", {SR_GRADIENT_COLORS, 0, -1}}, {"locations", {SR_GRADIENT_LOCATIONS, 0, -1}}, {"startPoint", {SR_GRADIENT_START, 2, -1}}, {"endPoint", {SR_GRADIENT_END, 2, -1}},
  {"fillColor", {SR_FILL_COLOR, 4, -1}}, {"strokeColor", {SR_STROKE_COLOR, 4, -1}}, {"strokeStart", {SR_STROKE_START, 1, -1}}, {"strokeEnd", {SR_STROKE_END, 1, -1}},
  {"lineWidth", {SR_LINE_WIDTH, 1, -1}}, {"miterLimit", {SR_MITER_LIMIT, 1, -1}}, {"lineDashPhase", {SR_LINE_DASH_PHASE, 1, -1}},
  {"path", {SR_KEY_PATH, 0, -1}},
};
enum { kMax = 64 };
static BOOL KeyNamed(NSString *path, SIMKey *out) {
  if ([path hasSuffix:@"ransform.scale.xy"]) path = [path substringToIndex:path.length - 3];  // both at once, as libraries of pulses ask for
  const char *s = path.UTF8String;
  // The renderer blurs a layer by one number, whatever name the filter has.
  for (size_t i = 0; s && i < sizeof kKeys / sizeof *kKeys; i++) if (!strcmp(kKeys[i].name, s)) { *out = kKeys[i].key; return YES; }
  return NO;
}
// "filters.gaussianBlur.inputRadius": an input of the filter with that name.
static id FilterAt(CALayer *l, NSString *path, NSString **input) {
  NSArray *parts = [path componentsSeparatedByString:@"."];
  if (parts.count != 3 || ![parts[0] isEqual:@"filters"]) return nil;
  *input = parts[2];
  for (id f in l.filters) if ([[f valueForKey:@"name"] isEqual:parts[1]]) return f;
  return nil;
}
static BOOL FilterKey(CALayer *l, NSString *path, SIMKey *out) {
  NSString *input = nil, *type = [FilterAt(l, path, &input) valueForKey:@"type"];
  BOOL backdrop = [l isKindOfClass:[CABackdropLayer class]];
  if ([type isEqual:@"gaussianBlur"] && [input isEqual:@"inputRadius"]) *out = (SIMKey){backdrop ? SR_BACKDROP_BLUR_RADIUS : SR_BLUR_RADIUS, 1, -1};
  else if (backdrop && [type isEqual:@"colorSaturate"] && [input isEqual:@"inputAmount"]) *out = (SIMKey){SR_BACKDROP_SATURATION, 1, -1};
  else return NO;
  return YES;
}
NSString *SIMNameOfProperty(SrLayerProperty p) {
  for (size_t i = 0; i < sizeof kKeys / sizeof *kKeys; i++) if (kKeys[i].key.key == p && kKeys[i].key.part < 0) return @(kKeys[i].name);
  return nil;
}
static SrLayerProperty Whole(SrLayerProperty k) {
  switch ((int)k) {
    case SR_KEY_POSITION_X: case SR_KEY_POSITION_Y: return SR_POSITION;
    case SR_KEY_BOUNDS_ORIGIN: case SR_KEY_BOUNDS_SIZE: return SR_BOUNDS;
    default:
      if (k >= SR_KEY_SUBLAYERS_ROTATION_X && k <= SR_KEY_SUBLAYERS_TRANSLATION_Y) return SR_SUBLAYER_TRANSFORM;
      return k >= SR_KEY_ROTATION_X && k <= SR_KEY_TRANSLATION_Y ? SR_TRANSFORM : k;
  }
}
// The value now: on screen if `time` isn't NAN, else the model's.
static int Current(SrLayer *l, SrLayerProperty k, double time, double *out) {
  double v[kMax] = {0};
  int n = isnan(time) ? sr_layer_get(l, Whole(k), v, kMax) : sr_layer_get_presentation(l, Whole(k), time, v, kMax);
  if (n > kMax) return 0;
  if (Whole(k) == SR_SUBLAYER_TRANSFORM && k != SR_SUBLAYER_TRANSFORM) k -= SR_KEY_SUBLAYERS_ROTATION_X - SR_KEY_ROTATION_X;
#define ONE(x) out[0] = (x); return 1
#define TWO(x, y) out[0] = (x); out[1] = (y); return 2
  switch ((int)k) {
    case SR_KEY_POSITION_X: ONE(v[0]);
    case SR_KEY_POSITION_Y: ONE(v[1]);
    case SR_KEY_BOUNDS_ORIGIN: TWO(v[0], v[1]);
    case SR_KEY_BOUNDS_SIZE: TWO(v[2], v[3]);
    case SR_KEY_ROTATION_X: ONE(sr_transform_angle(v, 0));
    case SR_KEY_ROTATION_Y: ONE(sr_transform_angle(v, 1));
    case SR_KEY_ROTATION_Z: ONE(sr_transform_angle(v, 2));
    case SR_KEY_SCALE: case SR_KEY_SCALE_X: ONE(sqrt(v[0] * v[0] + v[1] * v[1] + v[2] * v[2]));
    case SR_KEY_SCALE_Y: ONE(sqrt(v[4] * v[4] + v[5] * v[5] + v[6] * v[6]));
    case SR_KEY_TRANSLATION_X: ONE(v[12]);
    case SR_KEY_TRANSLATION_Y: ONE(v[13]);
  }
  memcpy(out, v, sizeof(double) * n);
  return n;
}
// The numbers in an NSNumber, an NSValue with a geometry type, a CGColor or an array of those.
static int Numbers(id v, double *out, int room) {
  if ([v isKindOfClass:[NSArray class]]) {
    int n = 0;
    for (id e in v) { int k = Numbers(e, out + n, room - n); if (!k) return 0; n += k; }
    return n;
  }
  if ([v isKindOfClass:[NSNumber class]]) { if (room < 1) return 0; out[0] = [v doubleValue]; return 1; }
  if ([v isKindOfClass:[NSValue class]]) {
    NSUInteger size = 0;
    NSGetSizeAndAlignment([v objCType], &size, NULL);
    if (size % sizeof(double) || size / sizeof(double) > (NSUInteger)room) return 0;
    [v getValue:out];
    return (int)(size / sizeof(double));
  }
  if (!v || room < 4 || ![v isKindOfClass:[SIMCGColor class]]) return 0;
  SrColor c = SIMColor((__bridge CGColorRef)v);
  memcpy(out, &c, sizeof c);
  return 4;
}
static BOOL Value(id v, SIMKey k, const double *base, double *out, int *count) {
  double got[kMax];
  int n = Numbers(v, got, kMax);
  if (!n) return NO;
  if (k.key == SR_TRANSFORM && n == 6) {
    CGAffineTransform m; memcpy(&m, got, sizeof m);
    CATransform3D t = CATransform3DMakeAffineTransform(m);
    memcpy(got, &t, sizeof t); n = 16;
  }
  if (k.part >= 0) {
    if (n != 1) return NO;
    memcpy(out, base, sizeof(double) * k.count);
    out[k.part] = got[0];
    *count = k.count;
    return YES;
  }
  if (k.count && n != k.count) return NO;
  memcpy(out, got, sizeof(double) * n);
  *count = n;
  return YES;
}
static void SetCurve(SrAnimation *a, int segment, CAMediaTimingFunction *f) {
  if (!f) return;
  float p[2], q[2];
  [f getControlPointAtIndex:1 values:p]; [f getControlPointAtIndex:2 values:q];
  sr_animation_set_timing(a, segment, p[0], p[1], q[0], q[1]);
}

#pragma mark Building

typedef struct { SrPoint at, start; SrPoint points[4096]; int count, segments, ends[512]; } Walk;
static void AddPoint(Walk *w, SrPoint p) { if (w->count < 4096) w->points[w->count++] = p; w->at = p; }
static void WalkPath(void *user, SrPathElement e, const SrPoint *p) {
  Walk *w = user;
  SrPoint a = w->at;
  if (e == SR_PATH_MOVE) {
    w->start = p[0];
    if (!w->count) { AddPoint(w, p[0]); w->ends[0] = 0; w->segments = 0; } else w->at = p[0];
    return;
  }
  if (w->segments >= 510) return;
  SrPoint b = e == SR_PATH_CLOSE ? w->start : p[0], c = b, d = b;
  if (e == SR_PATH_CLOSE && a.x == b.x && a.y == b.y) return;
  if (e == SR_PATH_QUAD) {
    d = p[1];
    b = sr_point(a.x + (p[0].x - a.x) * 2 / 3, a.y + (p[0].y - a.y) * 2 / 3);
    c = sr_point(d.x + (p[0].x - d.x) * 2 / 3, d.y + (p[0].y - d.y) * 2 / 3);
  } else if (e == SR_PATH_CUBIC) { c = p[1]; d = p[2]; }
  int steps = e == SR_PATH_QUAD || e == SR_PATH_CUBIC ? 24 : 1;
  for (int i = 1; i <= steps; i++) {
    double t = (double)i / steps, u = 1 - t;
    if (steps == 1) { AddPoint(w, d); break; }
    AddPoint(w, sr_point(u * u * u * a.x + 3 * u * u * t * b.x + 3 * u * t * t * c.x + t * t * t * d.x,
                         u * u * u * a.y + 3 * u * u * t * b.y + 3 * u * t * t * c.y + t * t * t * d.y));
  }
  w->ends[++w->segments] = w->count - 1;
}
static double Bezier(double a, double b, double t) { double u = 1 - t; return 3 * u * u * t * a + 3 * u * t * t * b + t * t * t; }
static double Eased(CAMediaTimingFunction *f, double x) {
  if (!f || x <= 0 || x >= 1) return x;
  float p[2], q[2];
  [f getControlPointAtIndex:1 values:p]; [f getControlPointAtIndex:2 values:q];
  double lo = 0, hi = 1;
  for (int i = 0; i < 40; i++) { double m = (lo + hi) / 2; if (Bezier(p[0], q[0], m) < x) lo = m; else hi = m; }
  return Bezier(p[1], q[1], lo);
}
// `numbers` is 2 for a property that is a point, and 1 for one number of it, which simPart names.
static void AddPathKeys(SrAnimation *a, CAKeyframeAnimation *k, int numbers) {
  int part = numbers == 1 ? k.simPart : 0;
  Walk *w = calloc(1, sizeof *w);
  sr_path_visit(SIMPath(k.path), WalkPath, w);
  BOOL paced = [k.calculationMode isEqual:kCAAnimationPaced] || [k.calculationMode isEqual:kCAAnimationCubicPaced];
  if (paced) {
    double total = 0, run = 0;
    for (int i = 1; i < w->count; i++) total += hypot(w->points[i].x - w->points[i - 1].x, w->points[i].y - w->points[i - 1].y);
    for (int i = 0; i < w->count; i++) {
      if (i) run += hypot(w->points[i].x - w->points[i - 1].x, w->points[i].y - w->points[i - 1].y);
      sr_animation_add_keyframe(a, total > 0 ? run / total : 0, &w->points[i].x + part, numbers);
    }
    free(w);
    return;
  }
  // Stretches of the path for which there is no time aren't travelled. So a path that is closed only at the end keeps its times.
  NSArray *kt = k.keyTimes;
  BOOL own = kt.count > 1 && kt.count <= (NSUInteger)w->segments + 1;
  int segments = own ? (int)kt.count - 1 : w->segments, key = 0;
  if (w->count) sr_animation_add_keyframe(a, own ? [kt[0] doubleValue] : 0, &w->points[0].x + part, numbers);
  for (int s = 0; s < segments; s++) {
    double t0 = own ? [kt[s] doubleValue] : (double)s / segments, t1 = own ? [kt[s + 1] doubleValue] : (double)(s + 1) / segments;
    CAMediaTimingFunction *f = s < (int)k.timingFunctions.count ? k.timingFunctions[s] : nil;
    int lo = w->ends[s], steps = w->ends[s + 1] - lo;
    if (steps == 1) SetCurve(a, key, f);
    for (int i = 1; i <= steps; i++) {
      double at = steps == 1 ? 1 : MAX(0, MIN(1, Eased(f, (double)i / steps))) * steps;
      int n = MIN((int)at, steps - 1);
      SrPoint p = w->points[lo + n], q = w->points[lo + n + 1], v = sr_point(p.x + (q.x - p.x) * (at - n), p.y + (q.y - p.y) * (at - n));
      sr_animation_add_keyframe(a, MIN(1, t0 + (t1 - t0) * i / steps), &v.x + part, numbers);
      key++;
    }
  }
  if ([k.calculationMode isEqual:kCAAnimationDiscrete]) sr_animation_set_calculation_mode(a, SR_CALC_DISCRETE);
  free(w);
}
static CFTimeInterval DurationOf(CAAnimation *a, CFTimeInterval inherited) {
  if (a.duration > 0) return a.duration;
  return inherited > 0 ? inherited : CATransaction.animationDuration;
}
static void SetTiming(SrAnimation *a, CAAnimation *from, CFTimeInterval d) {
  if (from.speed != 1 || from.timeOffset != 0) sr_animation_set_speed(a, from.speed, from.timeOffset);
  double n = from.repeatCount;
  if (from.repeatDuration > 0) n = isinf(from.repeatDuration) ? INFINITY : from.repeatDuration / (d * (from.autoreverses ? 2 : 1));
  if (n > 1e6) n = INFINITY;  // HUGE_VALF, FLT_MAX and the like
  if (n > 0 || from.autoreverses) sr_animation_set_repeat(a, n > 0 ? n : 1, from.autoreverses);
}
static SrFillMode Fill(NSString *m) {
  return [m isEqual:kCAFillModeForwards] ? SR_FILL_FORWARDS : [m isEqual:kCAFillModeBackwards] ? SR_FILL_BACKWARDS : [m isEqual:kCAFillModeBoth] ? SR_FILL_BOTH : SR_FILL_REMOVED;
}
// +1, or NULL if the key path or the values aren't ones we know. `as` is what it moves, the property itself if 0.
static SrAnimation *Build(CAPropertyAnimation *p, CALayer *layer, CFTimeInterval inherited, SrLayerProperty as) {
  SrLayer *l = layer.srLayer;
  SIMKey k;
  if (!KeyNamed(PathOf(p), &k) && !FilterKey(layer, PathOf(p), &k)) return NULL;  // one of the app's own, see simPutOwnInto:
  CFTimeInterval d = DurationOf(p, inherited);
  double shown[kMax] = {0}, model[kMax] = {0};
  int n = 0;
  if (k.key != SR_KEY_PATH) {
    n = Current(l, k.key, NAN, model);
    if (Current(l, k.key, SIMNow(), shown) != n) memcpy(shown, model, sizeof shown);
    if (p.additive) { memset(shown, 0, sizeof shown); memset(model, 0, sizeof model); }
  }
  SrAnimation *a = sr_animation_create(as ?: k.key, d);
  int keys = 0;
  if ([p isKindOfClass:[CAKeyframeAnimation class]]) {
    CAKeyframeAnimation *f = (id)p;
    if (f.path && k.key != SR_KEY_PATH && ((k.count == 2 && k.part < 0) || (k.count == 1 && f.simPart >= 0))) { AddPathKeys(a, f, k.count); keys = 2; }
    else {
      NSUInteger count = f.values.count;
      BOOL discrete = [f.calculationMode isEqual:kCAAnimationDiscrete];
      BOOL own = f.keyTimes.count >= count;
      for (NSUInteger i = 0; i < count; i++) {
        double t = own ? [f.keyTimes[i] doubleValue] : discrete ? (double)i / count : count > 1 ? (double)i / (count - 1) : 0;
        // With one more time than values, each value has a start and an end. One that ends as it starts at the very end is never
        // shown, also not while the animation stays on its last frame. Lottie writes when a layer hides this way.
        if (discrete && keys && f.keyTimes.count > count && t >= 1) continue;
        double v[kMax]; int c = 0;
        if (k.key == SR_KEY_PATH) { sr_animation_add_path(a, t, SIMPath((__bridge CGPathRef)f.values[i])); keys++; }
        else if (Value(f.values[i], k, model, v, &c)) { sr_animation_add_keyframe(a, t, v, c); keys++; }
        if (i < f.timingFunctions.count) SetCurve(a, (int)i, f.timingFunctions[i]);
      }
      if (discrete) sr_animation_set_calculation_mode(a, SR_CALC_DISCRETE);
      else if ([f.calculationMode hasPrefix:@"cubic"]) sr_animation_set_calculation_mode(a, SR_CALC_CUBIC);
    }
  } else if ([p isKindOfClass:[CABasicAnimation class]]) {
    CABasicAnimation *b = (id)p;
    if (k.key == SR_KEY_PATH) {
      CGPathRef now = (__bridge CGPathRef)b.simModelPath;
      SrPath *from = SIMPath(b.fromValue ? (__bridge CGPathRef)b.fromValue : now), *to = SIMPath(b.toValue ? (__bridge CGPathRef)b.toValue : now);
      if (from && to) { sr_animation_add_path(a, 0, from); sr_animation_add_path(a, 1, to); keys = 2; }
    } else {
      double from[kMax], to[kMax], by[kMax], zero[kMax] = {0};
      int c = n;
      BOOL f = Value(b.fromValue, k, model, from, &c), t = Value(b.toValue, k, model, to, &c), y = Value(b.byValue, k, zero, by, &c);
      if (!f) for (int i = 0; i < c; i++) from[i] = t && y ? to[i] - by[i] : shown[i];
      if (!t) for (int i = 0; i < c; i++) to[i] = y ? from[i] + by[i] : model[i];
      if (c) { sr_animation_add_keyframe(a, 0, from, c); sr_animation_add_keyframe(a, 1, to, c); keys = 2; }
    }
    if ([p isKindOfClass:[CASpringAnimation class]]) {
      CASpringAnimation *s = (id)p;
      sr_animation_set_spring(a, s.mass, s.stiffness, s.simDamping, s.initialVelocity);
    }
  }
  if (!keys) { sr_release(a); return NULL; }
  SetCurve(a, -1, p.timingFunction);
  SetTiming(a, p, d);
  sr_animation_set_additive(a, p.additive);
  return a;
}

#pragma mark Running

// One animation added to a layer: the app's copy, and the renderer's animations that carry it out.
@interface SIMRecord : NSObject { @public CAAnimation *_animation; NSMutableArray<NSString *> *_parts; NSInteger _left; BOOL _finished, _named, _started, _awaited; NSArray *_own; double _begin; }
@end
@implementation SIMRecord
@end
static void TellStart(SIMRecord *r) {
  if (r->_started) return;
  r->_started = YES;
  CAAnimation *a = r->_animation;
  if ([a.delegate respondsToSelector:@selector(animationDidStart:)]) [a.delegate animationDidStart:a];
}
static void TellStop(SIMRecord *r) {
  CAAnimation *a = r->_animation;
  if ([a.delegate respondsToSelector:@selector(animationDidStop:finished:)]) [a.delegate animationDidStop:a finished:r->_finished];
}

// The renderer moves one number at a time for a translation, so an animation of both becomes two.
static CAPropertyAnimation *Half(CAPropertyAnimation *p, NSString *path, int part) {
  CAPropertyAnimation *h = [p copy];
  h.keyPath = path;
  id (^one)(id) = ^id(id v) { double n[kMax]; return Numbers(v, n, kMax) > part ? @(n[part]) : nil; };
  if ([h isKindOfClass:[CABasicAnimation class]]) {
    CABasicAnimation *b = (id)h;
    b.fromValue = one(b.fromValue); b.toValue = one(b.toValue); b.byValue = one(b.byValue);
  } else if ([h isKindOfClass:[CAKeyframeAnimation class]]) {
    CAKeyframeAnimation *k = (id)h;
    k.simPart = part;
    if (k.values) {
      NSMutableArray *v = [NSMutableArray new];
      for (id x in k.values) [v addObject:one(x) ?: @0];
      k.values = v;
    }
  }
  return h;
}
static NSArray<CAPropertyAnimation *> *Parts(CAPropertyAnimation *p) {
  if (![p.keyPath isEqual:@"transform.translation"] && ![p.keyPath isEqual:@"sublayerTransform.translation"]) return @[ p ];
  return @[ Half(p, [p.keyPath stringByAppendingString:@".x"], 0), Half(p, [p.keyPath stringByAppendingString:@".y"], 1) ];
}
// A group whose members differ in length, start or repetition, or lie in groups of their own, is worked out in steps and played as one.

// How one animation in a group counts its time from that of the group around it.
typedef struct { double begin, duration, speed, offset, count; BOOL back, before, after; } Level;
enum { kLevels = 6 };
static Level LevelOf(CAAnimation *a, CFTimeInterval inherited) {
  Level l = {a.beginTime, DurationOf(a, inherited), a.speed, a.timeOffset, MAX(1, a.repeatCount), a.autoreverses, NO, NO};
  if (a.repeatCount > 0 && a.repeatCount < 1) l.count = a.repeatCount;
  if (a.repeatDuration > 0) l.count = isinf(a.repeatDuration) ? INFINITY : a.repeatDuration / (l.duration * (l.back ? 2 : 1));
  SrFillMode f = Fill(a.fillMode);
  l.before = f == SR_FILL_BACKWARDS || f == SR_FILL_BOTH; l.after = f == SR_FILL_FORWARDS || f == SR_FILL_BOTH;
  return l;
}
// NO while the animation doesn't run.
static BOOL Inside(Level l, double t, double *out) {
  double x = (t - l.begin) * l.speed + l.offset, once = l.duration * (l.back ? 2 : 1);
  // Apps work out the lengths of a group and its members in different ways, so the last digits can differ. An end that is
  // shared is still inside: Lottie's pictures stay on their last frame this way.
  const double close = 1e-6;
  if (x < 0 && x > -close) x = 0;
  if (x > once * l.count && x < once * l.count + close) x = once * l.count;
  if (x < 0) { *out = 0; return l.before; }
  if (x > once * l.count) { *out = l.back ? 0 : l.duration; return l.after; }
  double c = x == once * l.count ? once : fmod(x, once);
  *out = l.back && c > l.duration ? once - c : c;
  return YES;
}
static BOOL OfItsOwn(CAAnimation *a, CALayer *layer) {
  if ([a isKindOfClass:[CAAnimationGroup class]]) { for (CAAnimation *c in ((CAAnimationGroup *)a).animations) if (OfItsOwn(c, layer)) return YES; return NO; }
  SIMKey k;
  if (![a isKindOfClass:[CAPropertyAnimation class]] || !((CAPropertyAnimation *)a).keyPath) return NO;
  NSString *p = PathOf((CAPropertyAnimation *)a);
  return ![p hasPrefix:@"transform.translation"] && ![p isEqual:@"sublayerTransform.translation"] && !KeyNamed(p, &k) && !FilterKey(layer, p, &k);
}
// One property animation somewhere in a group.
@interface SIMLeaf : NSObject { @public CAPropertyAnimation *_animation; SIMKey _key; Level _levels[kLevels]; int _depth; SrLayer *_spare; NSArray *_values; NSString *_name; BOOL _scalar; } @end
@implementation SIMLeaf
- (void)dealloc { sr_release(_spare); }
- (BOOL)takes:(double)d {
  for (int i = 0; i < _depth; i++) {
    Level l = _levels[i];
    if (l.begin != 0 || l.speed != 1 || l.offset != 0 || l.count != 1 || l.back || l.duration != d) return NO;
  }
  return YES;
}
- (BOOL)at:(double)t gives:(double *)own { for (int i = 0; i < _depth; i++) if (!Inside(_levels[i], t, &t)) return NO; *own = t; return YES; }
@end
// With `own`, only animations of names that the app made up; without, only the others.
static void Leaves(CAAnimation *a, CFTimeInterval inherited, const Level *around, int depth, NSMutableArray<SIMLeaf *> *into, CALayer *layer, BOOL own) {
  if (depth >= kLevels) return;
  Level l[kLevels];
  memcpy(l, around, sizeof(Level) * depth);
  l[depth] = LevelOf(a, inherited);
  if ([a isKindOfClass:[CAAnimationGroup class]]) { for (CAAnimation *c in ((CAAnimationGroup *)a).animations) Leaves(c, l[depth].duration, l, depth + 1, into, layer, own); return; }
  if (![a isKindOfClass:[CAPropertyAnimation class]]) return;
  for (CAPropertyAnimation *p in Parts((id)a)) {
    SIMLeaf *f = [SIMLeaf new];
    if (!p.keyPath || (!KeyNamed(PathOf(p), &f->_key) && !FilterKey(layer, PathOf(p), &f->_key)) != own) continue;
    if (own) f->_name = p.keyPath;
    CAPropertyAnimation *c = [p copy];
    if ([c isKindOfClass:[CABasicAnimation class]] && [layer isKindOfClass:[CAShapeLayer class]]) ((CABasicAnimation *)c).simModelPath = (__bridge id)((CAShapeLayer *)layer).path;
    c.beginTime = 0; c.speed = 1; c.timeOffset = 0; c.repeatCount = 0; c.repeatDuration = 0; c.autoreverses = NO; c.duration = l[depth].duration;
    f->_animation = c; f->_depth = depth + 1;
    memcpy(f->_levels, l, sizeof(Level) * (depth + 1));
    [into addObject:f];
  }
}
typedef struct { SrPathElement *elements; SrPoint *points; int count, used, room; } Outline;
static int PointsIn(SrPathElement e) { return e == SR_PATH_CLOSE ? 0 : e == SR_PATH_QUAD ? 2 : e == SR_PATH_CUBIC ? 3 : 1; }
static void AddElement(void *user, SrPathElement e, const SrPoint *p) {
  Outline *o = user;
  if (o->count == o->room) {
    o->room = MAX(64, o->room * 2);
    o->elements = realloc(o->elements, sizeof *o->elements * o->room); o->points = realloc(o->points, sizeof *o->points * o->room * 3);
  }
  int n = PointsIn(e);
  o->elements[o->count++] = e;
  memcpy(o->points + o->used, p, sizeof *p * n);
  o->used += n;
}
// +1. Between paths that aren't built alike it jumps, as Core Animation may.
static SrPath *Between(SrPath *a, SrPath *b, double f) {
  if (!a || !b) return a || b ? sr_path_copy(a ?: b) : sr_path_create();
  if (f <= 0 || a == b) return sr_path_copy(a);
  Outline x = {0}, y = {0};
  sr_path_visit(a, AddElement, &x); sr_path_visit(b, AddElement, &y);
  SrPath *out;
  if (x.count != y.count || (x.count && memcmp(x.elements, y.elements, sizeof *x.elements * x.count))) out = sr_path_copy(f < 1 ? a : b);
  else {
    out = sr_path_create();
    for (int i = 0, at = 0; i < x.count; i++) {
      SrPoint p[3];
      int n = PointsIn(x.elements[i]);
      for (int j = 0; j < n; j++) p[j] = sr_point(x.points[at + j].x + (y.points[at + j].x - x.points[at + j].x) * f, x.points[at + j].y + (y.points[at + j].y - x.points[at + j].y) * f);
      at += n;
      switch (x.elements[i]) {
        case SR_PATH_MOVE: sr_path_move(out, p[0].x, p[0].y); break;
        case SR_PATH_LINE: sr_path_line(out, p[0].x, p[0].y); break;
        case SR_PATH_QUAD: sr_path_quad(out, p[0].x, p[0].y, p[1].x, p[1].y); break;
        case SR_PATH_CUBIC: sr_path_cubic(out, p[0].x, p[0].y, p[1].x, p[1].y, p[2].x, p[2].y); break;
        default: sr_path_close(out);
      }
    }
  }
  free(x.elements); free(x.points); free(y.elements); free(y.points);
  return out;
}
static id Like(id v, const double *n) {
  if ([v isKindOfClass:[NSNumber class]]) return @(*n);
  if ([v isKindOfClass:[NSValue class]]) return [NSValue valueWithBytes:n objCType:[v objCType]];
  return (__bridge_transfer id)CGColorCreateSRGB(n[0], n[1], n[2], n[3]);
}
static id Mixed(id a, id b, double f) {
  double x[16], y[16];
  int n = Numbers(a, x, 16);
  if (!n || Numbers(b, y, 16) != n) return f < 1 ? a : b;
  for (int i = 0; i < n; i++) x[i] += (y[i] - x[i]) * f;
  return Like(a, x);
}
static id Sum(id a, id b) {
  double x[16], y[16];
  int n = Numbers(a, x, 16);
  if (!n || Numbers(b, y, 16) != n) return a;
  for (int i = 0; i < n; i++) x[i] += y[i];
  return Like(a, x);
}
// Runs a member on a layer of its own, so that its value can be asked for at any time. One number moves as a position, which has no limits.
static BOOL Prepare(SIMLeaf *f, CALayer *layer) {
  CAPropertyAnimation *p = f->_animation;
  double base[kMax];
  f->_scalar = f->_name || f->_key.key == SR_KEY_PATH || (f->_key.count == 1 && f->_key.part < 0);
  if (f->_name || f->_key.key == SR_KEY_PATH) {  // which of the values it is at
    CAPropertyAnimation *i;
    if ([p isKindOfClass:[CAKeyframeAnimation class]]) {
      CAKeyframeAnimation *k = [p copy];
      f->_values = k.values;
      NSMutableArray *n = [NSMutableArray new];
      for (NSUInteger j = 0; j < k.values.count; j++) [n addObject:@(j)];
      k.values = n;
      i = k;
    } else if ([p isKindOfClass:[CABasicAnimation class]]) {
      CABasicAnimation *b = [p copy];
      id now = f->_name ? [layer valueForKeyPath:f->_name] : b.simModelPath, from = b.fromValue ?: now, to = b.toValue ?: now;
      if (b.byValue && !b.toValue) to = Sum(from, b.byValue);
      else if (b.byValue && !b.fromValue) from = Mixed(to, Sum(to, b.byValue), -1);
      if (!from || !to) return NO;
      f->_values = @[ from, to ];
      b.fromValue = @0; b.toValue = @1; b.byValue = nil;
      i = b;
    } else return NO;
    if (!f->_values.count) return NO;
    i.keyPath = @"position.x"; i.valueFunction = nil; i.additive = NO;
    p = i;
  }
  f->_spare = sr_layer_create(f->_scalar ? SR_LAYER_PLAIN : [[layer class] simLayerKind]);
  if (!f->_scalar) {
    SrLayerProperty whole = Whole(f->_key.key);
    int n = sr_layer_get(layer.srLayer, whole, base, kMax);
    if (n < 1 || n > kMax) return NO;
    sr_layer_set(f->_spare, whole, base, n);
  }
  SrAnimation *a = Build(p, layer, p.duration, f->_scalar ? SR_KEY_POSITION_X : f->_key.key);
  if (!a) return NO;
  sr_animation_set_fill_mode(a, SR_FILL_BOTH, false);
  sr_layer_add_animation(f->_spare, a, NULL, 0);
  sr_release(a);
  return YES;
}
static int Ask(SIMLeaf *f, double t, double *out) { return Current(f->_spare, f->_scalar ? SR_KEY_POSITION_X : f->_key.key, MIN(t, f->_animation.duration - 1e-6), out); }

// Draws a layer again in every frame while a property of the app's own moves that the layer draws from.
@interface SIMRedraw : NSObject <SIMFrameClient> { @public __weak CALayer *_layer; double _last; } @end
@implementation SIMRedraw
- (BOOL)simFrameAtTime:(NSTimeInterval)now {
  CALayer *l = _layer;
  if (!l) return NO;
  double t = sr_layer_convert_time(l.srLayer, now);
  if (t != _last) [l setNeedsDisplay];
  _last = t;
  if (l.simOwnMoves) return YES;
  [l setNeedsDisplay];
  l.simRedraw = nil;
  return NO;
}
- (BOOL)simNeverSettles { return YES; }  // the animation itself is waited for
@end

@implementation CALayer (CALayerAnimations)
- (BOOL)simOwnMoves {
  for (SIMRecord *r in self.simRecords.allValues) for (SIMLeaf *f in r->_own) if ([[self class] needsDisplayForKey:f->_name]) return YES;
  return NO;
}
- (void)simPutOwnInto:(CALayer *)shown at:(double)now {
  if (!self.simRecords.count) return;
  double t = sr_layer_convert_time(self.srLayer, now);
  for (SIMRecord *r in self.simRecords.allValues)
    for (SIMLeaf *f in r->_own) {
      double own, at = 0;
      if (![f at:t - r->_begin gives:&own]) continue;
      Ask(f, own, &at);
      at = MAX(0, MIN(at, f->_values.count - 1.0));
      NSUInteger i = (NSUInteger)at;
      id v = Mixed(f->_values[i], f->_values[MIN(i + 1, f->_values.count - 1)], at - i);
      [shown setValue:f->_animation.additive ? Sum(v, [self valueForKeyPath:f->_name]) : v forKeyPath:f->_name];
    }
}
- (void)simStart:(SrAnimation *)a part:(int)i of:(SIMRecord *)r key:(NSString *)key begin:(double)begin {
  CAAnimation *owner = r->_animation;
  BOOL finite = !isinf(owner.repeatCount) && owner.repeatCount < 1e6 && !isinf(owner.repeatDuration);
  sr_animation_set_fill_mode(a, Fill(owner.fillMode), owner.removedOnCompletion);
  NSString *part = [NSString stringWithFormat:@"ca.%@.%d", key, i];
  [r->_parts addObject:part];
  r->_left++;
  __weak CALayer *weak = self;
  NSArray *states = SIMTransactionStates();
  if (states.count) r->_awaited = YES;
  [self simRun:a key:part.UTF8String begin:begin finite:finite states:states done:^(BOOL finished) {
    if (!finished) r->_finished = NO;
    if (--r->_left > 0) return;
    CALayer *me = weak;
    if ((owner.removedOnCompletion || !r->_finished) && me.simRecords[key] == r) [me.simRecords removeObjectForKey:key];
    if (r->_finished) { TellStart(r); TellStop(r); }
    else SIMAfterLayout(^{ TellStart(r); TellStop(r); });  // measured: one that is replaced or removed says so with the next frame, not at once
  }];
}
- (void)simPlay:(NSArray<SIMLeaf *> *)leaves of:(CAAnimationGroup *)g into:(SIMRecord *)r key:(NSString *)key begin:(double)begin part:(int)part {
  CFTimeInterval d = g.duration;
  SIMLeaf *first = leaves.firstObject;
  SIMKey k = first->_key;
  if (leaves.count == 1 && !g.timingFunction && [first takes:d]) {
    SrAnimation *a = Build(first->_animation, self, d, k.key);
    if (!a) return;
    SetTiming(a, g, d);
    [self simStart:a part:part of:r key:key begin:begin];
    sr_release(a);
    return;
  }
  BOOL discrete = YES, additive = YES;
  for (SIMLeaf *f in leaves) {
    if (!Prepare(f, self)) return;
    discrete = discrete && [f->_animation isKindOfClass:[CAKeyframeAnimation class]] && [((CAKeyframeAnimation *)f->_animation).calculationMode isEqual:kCAAnimationDiscrete];
    additive = additive && f->_scalar && f->_animation.additive;
  }
  int steps = MAX(2, MIN(1200, (int)ceil(d * 60)));
  SrAnimation *a = sr_animation_create(k.key, d);
  if (k.key == SR_KEY_PATH) {
    SrPath *model = [self isKindOfClass:[CAShapeLayer class]] ? SIMPath(((CAShapeLayer *)self).path) : NULL, *last = NULL;
    BOOL moves = NO;
    double lastAt = -2;
    for (int s = 0; s <= steps; s++) {
      SrPath *from = model, *to = model;
      double at = -1, t = 0, own;
      for (SIMLeaf *f in leaves.reverseObjectEnumerator)
        if ([f at:d * s / steps gives:&own]) {
          Ask(f, own, &t);
          t = MAX(0, MIN(t, f->_values.count - 1.0));
          NSUInteger i = (NSUInteger)t;
          from = SIMPath((__bridge CGPathRef)f->_values[i]); to = SIMPath((__bridge CGPathRef)f->_values[MIN(i + 1, f->_values.count - 1)]);
          at = [leaves indexOfObject:f] * 1e6 + t; t -= i;
          break;
        }
      if (s && at == lastAt && s < steps) continue;
      SrPath *now = Between(from, to, t);
      if (last) {
        if (!sr_path_equal(now, last)) moves = YES;
        if (s > 1 && moves) sr_animation_add_path(a, (s - 1.0) / steps, last);
      }
      if (!s || (moves && s == steps)) sr_animation_add_path(a, (double)s / steps, now);
      else if (s == steps) sr_animation_add_path(a, 1, now);
      sr_release(last);
      last = now; lastAt = at;
    }
    sr_release(last);
  } else {
    double (*v)[kMax] = calloc(steps + 1, sizeof *v), model[kMax] = {0};
    int n = Current(self.srLayer, k.key, NAN, model);
    if (additive) memset(model, 0, sizeof model);
    BOOL moves = NO;
    for (int s = 0; s <= steps && n > 0; s++) {
      double own, got[kMax];
      memcpy(v[s], model, sizeof model);
      for (SIMLeaf *f in leaves)
        if ([f at:d * s / steps gives:&own]) {
          int c = Ask(f, own, got);
          for (int i = 0; i < c && i < n; i++) v[s][i] = f->_scalar && f->_animation.additive ? v[s][i] + got[i] : got[i];
        }
      moves = moves || memcmp(v[s], v[0], sizeof(double) * n);
    }
    for (int s = 0; s <= steps && n > 0; s += moves ? 1 : steps) sr_animation_add_keyframe(a, (double)s / steps, v[s], n);
    free(v);
    if (n < 1) { sr_release(a); return; }
    sr_animation_set_additive(a, additive);
  }
  if (discrete) sr_animation_set_calculation_mode(a, SR_CALC_DISCRETE);
  SetCurve(a, -1, g.timingFunction);
  SetTiming(a, g, d);
  [self simStart:a part:part of:r key:key begin:begin];
  sr_release(a);
}
- (void)simAddGroup:(CAAnimationGroup *)g into:(SIMRecord *)r key:(NSString *)key begin:(double)begin {
  NSMutableArray<SIMLeaf *> *leaves = [NSMutableArray new];
  for (CAAnimation *c in g.animations) Leaves(c, g.duration, NULL, 0, leaves, self, NO);
  int part = 0;
  while (leaves.count) {
    SIMKey k = leaves.firstObject->_key;
    NSMutableArray *same = [NSMutableArray new];
    for (SIMLeaf *f in leaves) if (f->_key.key == k.key && f->_key.part == k.part) [same addObject:f];
    [leaves removeObjectsInArray:same];
    [self simPlay:same of:g into:r key:key begin:begin part:part++];
  }
}
- (void)addAnimation:(CAAnimation *)anim forKey:(NSString *)name {
  static int anonymous;
  NSString *key = name ?: [NSString stringWithFormat:@"%d", ++anonymous];
  if ([anim isKindOfClass:[CATransition class]]) { SIMRunTransition(self, (CATransition *)[anim copy]); return; }
  [self removeAnimationForKey:key];
  SIMRecord *r = [SIMRecord new];
  r->_animation = anim = [anim copy];
  if ([anim isKindOfClass:[CAPropertyAnimation class]] && !((CAPropertyAnimation *)anim).keyPath) ((CAPropertyAnimation *)anim).keyPath = name;
  if ([anim isKindOfClass:[CABasicAnimation class]] && [self isKindOfClass:[CAShapeLayer class]]) ((CABasicAnimation *)anim).simModelPath = (__bridge id)((CAShapeLayer *)self).path;
  if (!anim.timingFunction) anim.timingFunction = CATransaction.animationTimingFunction;
  if (anim.duration <= 0) anim.duration = DurationOf(anim, 0);
  r->_parts = [NSMutableArray new];
  r->_finished = YES;
  r->_named = name != nil;
  r->_left = 1;  // until all parts are in
  if (!self.simRecords) self.simRecords = [NSMutableDictionary new];
  self.simRecords[key] = r;
  double begin = anim.beginTime != 0 ? anim.beginTime : sr_layer_convert_time(self.srLayer, SIMNow());
  SIMAnimationsStartExactly = anim.beginTime != 0;
  if ([anim isKindOfClass:[CAAnimationGroup class]]) {
    [self simAddGroup:(id)anim into:r key:key begin:begin];
  } else if ([anim isKindOfClass:[CAPropertyAnimation class]]) {
    int i = 0;
    for (CAPropertyAnimation *p in Parts((id)anim)) {
      SrAnimation *a = Build(p, self, 0, 0);
      if (!a) continue;
      [self simStart:a part:i++ of:r key:key begin:begin];
      sr_release(a);
    }
  }
  if (OfItsOwn(anim, self)) {
    NSMutableArray<SIMLeaf *> *own = [NSMutableArray new];
    Leaves(anim, anim.duration, NULL, 0, own, self, YES);
    for (NSInteger i = own.count - 1; i >= 0; i--) { own[i]->_levels[0].begin = 0; if (!Prepare(own[i], self)) [own removeObjectAtIndex:i]; }
    r->_own = own;
    r->_begin = begin;
    if (self.simOwnMoves && !self.simRedraw) { SIMRedraw *d = [SIMRedraw new]; d->_layer = self; d->_last = NAN; self.simRedraw = d; SIMAddFrameClient(d); }
  }
  if (!r->_parts.count) {
    // Nothing for the renderer to show: it still takes its time, and the delegate hears when it is over.
    SrAnimation *a = sr_animation_create(SR_OPACITY, anim.duration);
    sr_animation_set_additive(a, true);
    double none = 0;
    sr_animation_add_keyframe(a, 0, &none, 1);
    sr_animation_add_keyframe(a, 1, &none, 1);
    SetTiming(a, anim, anim.duration);
    [self simStart:a part:0 of:r key:key begin:begin];
    sr_release(a);
  }
  SIMAnimationsStartExactly = NO;
  r->_left--;
  if (!r->_parts.count) { [self.simRecords removeObjectForKey:key]; return; }
  __weak CALayer *weak = self;
  SIMAfterLayout(^{
    CALayer *me = weak;
    if (!me || me.simRecords[key] != r) return;
    if (!me.simOnScreen && !Stays(r)) { [me removeAnimationForKey:key]; return; }  // nothing would move it
    TellStart(r);
  });
}
// Animations made by a UIView block are kept by property.
static BOOL ViewKey(CALayer *l, NSString *name, char *out, SIMKey *k) {
  if (!KeyNamed(name, k) || k->key >= SR_LAYER_PROPERTY_COUNT || k->part >= 0) return NO;
  snprintf(out, 16, "p%d", (int)k->key);
  return sr_layer_has_animation(l.srLayer, out);
}
- (CAAnimation *)animationForKey:(NSString *)key {
  if (self.modelLayer != self) return [self.modelLayer animationForKey:key];  // what is shown moves as its layer does
  SIMRecord *r = self.simRecords[key];
  if (r) return r->_animation;
  char view[16]; SIMKey k;
  if (!ViewKey(self, key, view, &k)) return nil;
  return [CABasicAnimation animationWithKeyPath:key];
}
- (NSArray *)animationKeys {
  if (self.modelLayer != self) return self.modelLayer.animationKeys;
  NSMutableArray *a = [NSMutableArray new];
  [self.simRecords enumerateKeysAndObjectsUsingBlock:^(id k, id v, BOOL *stop) { SIMRecord *r = v; if (r->_named) [a addObject:k]; }];
  for (size_t i = 0; i < sizeof kKeys / sizeof *kKeys; i++) {
    char view[16]; SIMKey k;
    NSString *name = @(kKeys[i].name);
    if (ViewKey(self, name, view, &k) && ![a containsObject:name]) [a addObject:name];
  }
  return a.count ? a : nil;
}
- (void)removeAnimationForKey:(NSString *)key {
  SIMRecord *r = self.simRecords[key];
  for (NSString *p in r ? [r->_parts copy] : nil) sr_layer_remove_animation(self.srLayer, p.UTF8String);
  if (r && self.simRecords[key] == r) [self.simRecords removeObjectForKey:key];  // one that had finished and stayed
  char view[16]; SIMKey k;
  if (!r && ViewKey(self, key, view, &k)) sr_layer_remove_animation(self.srLayer, view);
}
// Animations that are meant to stay (removedOnCompletion = NO) are still there when a layer comes back to the screen, as in
// the rows of a list. One that somebody waits for ends, because nothing moves it off the screen.
static BOOL Stays(SIMRecord *r) {
  CAAnimation *a = r->_animation;
  if (a.removedOnCompletion) return NO;
  return !r->_left || isinf(a.repeatCount) || a.repeatCount >= 1e6 || isinf(a.repeatDuration) || !(a.delegate || r->_awaited);
}
- (void)simRemovePassingAnimations {
  NSMutableArray *gone = [NSMutableArray new];
  __block BOOL stays = NO;
  [self.simRecords enumerateKeysAndObjectsUsingBlock:^(id k, id r, BOOL *stop) { if (Stays(r)) stays = YES; else [gone addObject:k]; }];
  if (!stays) { [self removeAllAnimations]; return; }
  for (NSString *k in gone) [self removeAnimationForKey:k];
  for (size_t i = 0; i < sizeof kKeys / sizeof *kKeys; i++) {
    char view[16]; SIMKey k;
    if (ViewKey(self, @(kKeys[i].name), view, &k)) sr_layer_remove_animation(self.srLayer, view);
  }
}
- (void)removeAllAnimations {
  sr_layer_remove_all_animations(self.srLayer);
  [self.simRecords removeAllObjects];
}

#pragma mark Actions
+ (id<CAAction>)defaultActionForKey:(NSString *)e { return nil; }
- (id<CAAction>)actionForKey:(NSString *)e {
  id a = nil;
  id<CALayerDelegate> d = self.delegate;
  if ([d respondsToSelector:@selector(actionForLayer:forKey:)]) a = [d actionForLayer:self forKey:e];
  if (!a) a = self.actions[e];
  if (!a) a = [[self class] defaultActionForKey:e];
  return a == (id)[NSNull null] ? nil : a ?: [self simDefaultActionForKey:e];
}
- (id<CAAction>)simDefaultActionForKey:(NSString *)e {
  SIMKey k;
  if (CATransaction.disableActions || !KeyNamed(e, &k) || k.part >= 0) return nil;
  CABasicAnimation *b = [CABasicAnimation animationWithKeyPath:e];
  b.duration = CATransaction.animationDuration;
  b.timingFunction = CATransaction.animationTimingFunction ?: [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionDefault];
  return b;
}

#pragma mark Values by key path
static double RowLength(const CATransform3D *t, int row) { const CGFloat *m = &t->m11 + row * 4; return sqrt(m[0] * m[0] + m[1] * m[1] + m[2] * m[2]); }
static BOOL SIMSetTransformPart(CATransform3D *t, NSString *part, id v) {
  if ([part isEqual:@"translation"] && [v isKindOfClass:[NSValue class]] && ![v isKindOfClass:[NSNumber class]]) { CGSize s = [v CGSizeValue]; t->m41 = s.width; t->m42 = s.height; return YES; }
  if (![v isKindOfClass:[NSNumber class]]) return NO;
  const double x = [v doubleValue];
  if ([part isEqual:@"translation.x"]) t->m41 = x;
  else if ([part isEqual:@"translation.y"]) t->m42 = x;
  else if ([part isEqual:@"translation.z"]) t->m43 = x;
  else if ([part isEqual:@"scale.z"]) {
    const double old = RowLength(t, 2);
    if (old > 1e-9) { t->m31 *= x / old; t->m32 *= x / old; t->m33 *= x / old; } else t->m33 = x;
  } else return NO;
  return YES;
}
// `transform.scale`, `position.x` and the like are not properties, but read and write as if they were.
- (id)valueForKeyPath:(NSString *)p {
  SIMKey k;
  NSString *input = nil;
  id filter = FilterAt(self, p, &input);
  if (filter) return [filter valueForKey:input];
  if ([p rangeOfString:@"."].length == 0 || !KeyNamed(p, &k)) return [super valueForKeyPath:p];
  double v[kMax];
  int n = Current(self.srLayer, k.key, NAN, v);
  if (k.part >= 0) return @(v[k.part]);
  return n == 1 ? @(v[0]) : [p isEqual:@"bounds.size"] ? [NSValue valueWithCGSize:CGSizeMake(v[0], v[1])] : [NSValue valueWithCGPoint:CGPointMake(v[0], v[1])];
}
- (void)setValue:(id)v forKeyPath:(NSString *)p {
  SIMKey k;
  NSString *input = nil;
  id filter = FilterAt(self, p, &input);
  if (filter) { [filter setValue:v forKey:input]; self.filters = self.filters; return; }
  if ([p hasPrefix:@"filters."]) return;  // no filter of that name
  double whole[kMax], old[kMax], x[kMax];
  int c = 0;
  if ([p rangeOfString:@"."].length == 0 || !KeyNamed(p, &k)) {
    // The rest of a transform's parts, which nothing animates
    NSRange dot = [p rangeOfString:@"."];
    NSString *whole = dot.length ? [p substringToIndex:dot.location] : nil, *part = dot.length ? [p substringFromIndex:NSMaxRange(dot)] : nil;
    CATransform3D t;
    if (![@[ @"transform", @"sublayerTransform", @"instanceTransform" ] containsObject:whole ?: @""] || ![self respondsToSelector:NSSelectorFromString(whole)] ||
        !SIMSetTransformPart((t = [[self valueForKey:whole] CATransform3DValue], &t), part, v)) { [super setValue:v forKeyPath:p]; return; }
    [self setValue:[NSValue valueWithCATransform3D:t] forKey:whole];
    return;
  }
  Current(self.srLayer, k.key, NAN, old);
  if (!Value(v, k, old, x, &c)) [NSException raise:NSInvalidArgumentException format:@"%@ is not a value for %@", v, p];
  // Let the renderer replace that part, as an animation of it would.
  SrLayer *l = sr_layer_create(SR_LAYER_PLAIN);
  SrLayerProperty all = Whole(k.key);
  int n = sr_layer_get(self.srLayer, all, whole, kMax);
  sr_layer_set(l, all, whole, n);
  SrAnimation *a = sr_animation_create(k.key, 1);
  sr_animation_add_keyframe(a, 0, x, c); sr_animation_add_keyframe(a, 1, x, c);
  sr_layer_add_animation(l, a, NULL, 0);
  sr_layer_get_presentation(l, all, 0.5, whole, kMax);
  sr_release(a); sr_release(l);
  if (all == SR_BOUNDS) self.bounds = CGRectMake(whole[0], whole[1], whole[2], whole[3]);
  else [self simSet:all values:whole count:n];
}
@end

#pragma mark Snapshots and transitions

// `draw` gets the layer as if it had no position, transform or opacity of its own.
static void Alone(CALayer *layer, void (^draw)(SrLayer *l)) {
  SrLayer *l = layer.srLayer;
  static const SrLayerProperty props[] = {SR_POSITION, SR_ANCHOR_POINT, SR_TRANSFORM, SR_OPACITY, SR_HIDDEN};
  static const double plain[][16] = {{0, 0}, {0, 0}, {1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1}, {1}, {0}};
  double old[5][16];
  int counts[5];
  for (int i = 0; i < 5; i++) { counts[i] = sr_layer_get(l, props[i], old[i], 16); sr_layer_set(l, props[i], plain[i], counts[i]); }
  draw(l);
  for (int i = 0; i < 5; i++) sr_layer_set(l, props[i], old[i], counts[i]);
}
SrImage *SIMCopyLayerImage(CALayer *layer) {
  CGRect b = layer.bounds;
  if (CGRectIsEmpty(b)) return NULL;
  __block SrImage *image = NULL;
  Alone(layer, ^(SrLayer *l) {
    SrSurface *s = sr_surface_create(b.size.width, b.size.height, UIScreen.mainScreen.scale);
    sr_surface_render(s, l, SIMNow(), sr_rgba(0, 0, 0, 0));
    image = sr_surface_copy_image(s);
    sr_release(s);
  });
  return image;
}
void SIMDrawLayer(CALayer *layer, SrContext *c) {
  CGRect b = layer.bounds;
  if (CGRectIsEmpty(b)) return;
  sr_context_save(c);
  sr_context_translate(c, b.origin.x, b.origin.y);
  Alone(layer, ^(SrLayer *l) { sr_layer_render(l, c, SIMNow()); });
  sr_context_restore(c);
}
static CALayer *Picture(CALayer *of, CGSize size) {
  CALayer *l = [CALayer new];
  l.simFollowsViews = YES;
  l.frame = CGRectMake(0, 0, size.width, size.height);
  SrImage *i = SIMCopyLayerImage(of);
  sr_layer_set_image(l.srLayer, i);
  if (i) sr_release(i);
  return l;
}
void SIMTransitionLayer(CALayer *layer, SIMTransitionKind kind, SIMAnimationState *state, dispatch_block_t changes) {
  CALayer *parent = layer.superlayer;
  if (!parent || !layer.simOnScreen || state.duration <= 0 || CGRectIsEmpty(layer.bounds)) { changes(); return; }
  CGSize size = layer.bounds.size;
  CALayer *old = Picture(layer, size);
  changes();
  [state retainPending];
  SIMAfterLayout(^{
    if (!layer.simOnScreen) { [state releasePendingFinished:NO]; return; }
    [layer layoutIfNeeded];
    [layer simDisplayTree];
    CGSize now = layer.bounds.size;
    CALayer *new = Picture(layer, now), *stage = [CALayer new];
    stage.simFollowsViews = stage.simIsScreenRoot = YES;
    stage.bounds = CGRectMake(0, 0, now.width, now.height);
    stage.anchorPoint = layer.anchorPoint; stage.position = layer.position; stage.transform = layer.transform;
    stage.opacity = layer.opacity;
    old.frame = CGRectMake(0, 0, now.width, now.height);
    [stage addSublayer:old]; [stage addSublayer:new];
    // Outside the tree that apps see, above the layer's siblings.
    sr_layer_insert(parent.srLayer, stage.srLayer, -1);

    // Until a delay is over, the picture before stands still.
    double wait = MAX(0, state.delay), all = wait + state.duration;
    SrAnimation *gone = sr_animation_create(SR_OPACITY, all);
    double zero = 0;
    sr_animation_add_keyframe(gone, 0, &zero, 1); sr_animation_add_keyframe(gone, 1, &zero, 1);
    [layer simRun:gone key:"transition" begin:sr_layer_convert_time(layer.srLayer, SIMNow()) finite:YES states:@[ state ] done:^(BOOL f) {
      stage.simIsScreenRoot = NO;
      sr_layer_remove_from_parent(stage.srLayer);
    }];
    sr_release(gone);
    [state releasePendingFinished:YES];  // `gone` holds it from here on

    CGFloat w = now.width, h = now.height;
    [SIMAnimationState push:nil];
    int half = kind >= SIMTransitionFlipFromLeft;
    CGPoint from = CGPointZero;
    if (kind == SIMTransitionFade) {
      // Both add up inside a group of their own, so what doesn't change doesn't dip.
      sr_layer_set_number(new.srLayer, SR_BLEND_MODE, SR_BLEND_PLUS_LIGHTER);
      stage.opacity = MIN(stage.opacity, 0.9999);
      new.opacity = 0;
    } else if (half) {
      CATransform3D eye = CATransform3DIdentity;
      eye.m34 = -1.0 / 1000;
      stage.sublayerTransform = eye;
      sr_layer_set_number(old.srLayer, SR_DOUBLE_SIDED, 0); sr_layer_set_number(new.srLayer, SR_DOUBLE_SIDED, 0);
    } else {
      stage.masksToBounds = YES;
      from = kind == SIMTransitionPushFromLeft || kind == SIMTransitionMoveInFromLeft || kind == SIMTransitionRevealFromLeft ? CGPointMake(-w, 0)
           : kind == SIMTransitionPushFromTop || kind == SIMTransitionMoveInFromTop || kind == SIMTransitionRevealFromTop ? CGPointMake(0, -h)
           : kind == SIMTransitionPushFromBottom || kind == SIMTransitionMoveInFromBottom || kind == SIMTransitionRevealFromBottom ? CGPointMake(0, h) : CGPointMake(w, 0);
      if (kind < SIMTransitionRevealFromRight) new.affineTransform = CGAffineTransformMakeTranslation(from.x, from.y);
      else [stage insertSublayer:old above:new];
    }
    [SIMAnimationState pop];
    if (half) {
      BOOL across = kind == SIMTransitionFlipFromLeft || kind == SIMTransitionFlipFromRight;
      double turn = kind == SIMTransitionFlipFromLeft || kind == SIMTransitionFlipFromBottom ? M_PI : -M_PI;
      for (CALayer *l in @[ old, new ]) {
        SrAnimation *a = sr_animation_create(across ? SR_KEY_ROTATION_Y : SR_KEY_ROTATION_X, all);
        double v0 = l == old ? 0 : -turn, v1 = l == old ? turn : 0;
        sr_animation_add_keyframe(a, 0, &v0, 1);
        if (wait > 0) sr_animation_add_keyframe(a, wait / all, &v0, 1);
        sr_animation_add_keyframe(a, 1, &v1, 1);
        sr_animation_set_timing(a, -1, state.c1x, state.c1y, state.c2x, state.c2y);
        [l simRun:a key:"flip" begin:sr_layer_convert_time(l.srLayer, SIMNow()) finite:YES states:@[] done:nil];
        sr_release(a);
      }
      return;
    }
    [SIMAnimationState push:state];
    if (kind == SIMTransitionFade) { old.opacity = 0; new.opacity = 1; }
    else {
      if (kind < SIMTransitionRevealFromRight) new.affineTransform = CGAffineTransformIdentity;
      if (kind < SIMTransitionMoveInFromRight) old.affineTransform = CGAffineTransformMakeTranslation(-from.x, -from.y);
      if (kind >= SIMTransitionRevealFromRight) old.affineTransform = CGAffineTransformMakeTranslation(-from.x, -from.y);
    }
    [SIMAnimationState pop];
  });
}
void SIMRunTransition(CALayer *layer, CATransition *t) {
  SIMAnimationState *s = [SIMAnimationState new];
  s.duration = DurationOf(t, 0);
  CAMediaTimingFunction *f = t.timingFunction ?: CATransaction.animationTimingFunction ?: [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionDefault];
  float p[2], q[2];
  [f getControlPointAtIndex:1 values:p]; [f getControlPointAtIndex:2 values:q];
  s.c1x = p[0]; s.c1y = p[1]; s.c2x = q[0]; s.c2y = q[1];
  id<CAAnimationDelegate> d = t.delegate;
  s.completion = ^(BOOL done) { if ([d respondsToSelector:@selector(animationDidStop:finished:)]) [d animationDidStop:t finished:done]; };
  [s retainPending];
  // Core Animation's "top" is the bottom of an iOS screen.
  int side = [t.subtype isEqual:kCATransitionFromLeft] ? 1 : [t.subtype isEqual:kCATransitionFromTop] ? 3 : [t.subtype isEqual:kCATransitionFromBottom] ? 2 : 0;
  int kind = [t.type isEqual:kCATransitionPush] ? SIMTransitionPushFromRight + side : [t.type isEqual:kCATransitionMoveIn] ? SIMTransitionMoveInFromRight + side
           : [t.type isEqual:kCATransitionReveal] ? SIMTransitionRevealFromRight + side : SIMTransitionFade;
  SIMTransitionLayer(layer, kind, s, ^{});
  SIMAfterLayout(^{ [s releasePendingFinished:YES]; });
}
