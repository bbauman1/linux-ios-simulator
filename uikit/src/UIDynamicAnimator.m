// A small rigid body engine. Lengths are points, angles turn the way CGAffineTransform's do, and a view of 100 by 100 has mass 1.
// Contacts and rods are solved as impulses, a few rounds for each of four steps per frame.
#import "UIKitPrivate.h"
#import <UIKit/UIDynamicAnimator.h>

typedef struct { double x, y; } V;
static inline V Mk(double x, double y) { return (V){x, y}; }
static inline V Add(V a, V b) { return (V){a.x + b.x, a.y + b.y}; }
static inline V Sub(V a, V b) { return (V){a.x - b.x, a.y - b.y}; }
static inline V Mul(V a, double k) { return (V){a.x * k, a.y * k}; }
static inline double Dot(V a, V b) { return a.x * b.x + a.y * b.y; }
static inline double Cross(V a, V b) { return a.x * b.y - a.y * b.x; }
static inline double Len(V a) { return hypot(a.x, a.y); }
static inline V Turn(V a, double t) { double c = cos(t), s = sin(t); return (V){c * a.x - s * a.y, s * a.x + c * a.y}; }
static inline V FromPoint(CGPoint p) { return (V){p.x, p.y}; }

#define MOST 24
@interface SIMBody : NSObject { @public
  id<UIDynamicItem> item;  // nil for a boundary
  id<NSCopying> name;
  V at, v; double angle, w, im, ii;  // position, speed, turn, turning speed, one over mass and inertia
  V shape[MOST], world[MOST]; int n; double radius;  // one point with a radius is a circle
  double elasticity, friction, density, resistance, angularResistance, charge; BOOL fixed, turns;
  V push;  // this step's acceleration
}
@end
@implementation SIMBody
- (void)place { for (int i = 0; i < n; i++) world[i] = Add(at, Turn(shape[i], angle)); }
- (double)mass { return im > 0 ? 1 / im : 0; }
@end

static int Outline(UIBezierPath *p, V *out, int most) {
  NSMutableArray *points = [NSMutableArray new];
  CGPathApplyWithBlock(p.CGPath, ^(const CGPathElement *e) {
    CGPoint last = [points.lastObject CGPointValue];
#define PUT(q) [points addObject:[NSValue valueWithCGPoint:q]]
    if (e->type == kCGPathElementMoveToPoint || e->type == kCGPathElementAddLineToPoint) PUT(e->points[0]);
    else if (e->type == kCGPathElementAddQuadCurveToPoint) for (int i = 1; i <= 4; i++) { CGFloat t = i / 4.0, u = 1 - t; PUT(CGPointMake(u * u * last.x + 2 * u * t * e->points[0].x + t * t * e->points[1].x, u * u * last.y + 2 * u * t * e->points[0].y + t * t * e->points[1].y)); }
    else if (e->type == kCGPathElementAddCurveToPoint) for (int i = 1; i <= 6; i++) {
      CGFloat t = i / 6.0, u = 1 - t, a = u * u * u, b = 3 * u * u * t, c = 3 * u * t * t, d = t * t * t;
      PUT(CGPointMake(a * last.x + b * e->points[0].x + c * e->points[1].x + d * e->points[2].x, a * last.y + b * e->points[0].y + c * e->points[1].y + d * e->points[2].y));
    } else if (e->type == kCGPathElementCloseSubpath && points.count) PUT([points[0] CGPointValue]);
  });
  int n = 0;
  NSUInteger step = MAX(1, (points.count + (NSUInteger)most - 1) / (NSUInteger)most);
  for (NSUInteger i = 0; i < points.count && n < most; i += step) out[n++] = FromPoint([points[i] CGPointValue]);
  return n;
}
static double Area(const V *p, int n) { double a = 0; for (int i = 0; i < n; i++) a += Cross(p[i], p[(i + 1) % n]); return a / 2; }

typedef struct { V at, n; double depth; } Touch;  // the normal points from a to b
// The side of `a` that `b` is furthest from. A boundary line has two points, and its side is the one that `from` is on.
static double Gap(const V *a, int na, const V *b, int nb, V from, int *side, V *normal) {
  double best = -INFINITY;
  for (int i = 0; i < (na == 2 ? 1 : na); i++) {
    V e = Sub(a[(i + 1) % na], a[i]);
    double l = Len(e);
    if (l < 1e-9) continue;
    V n = Mk(e.y / l, -e.x / l);
    if (na == 2 && Dot(n, Sub(from, a[0])) < 0) n = Mul(n, -1);
    double low = INFINITY;
    for (int k = 0; k < nb; k++) low = MIN(low, Dot(n, Sub(b[k], a[i])));
    if (low > best) { best = low; *side = i; *normal = n; }
  }
  return best;
}
static int Clip(V *p, int n, V normal, double limit) {
  if (n < 2) return n;
  double a = Dot(normal, p[0]) - limit, b = Dot(normal, p[1]) - limit;
  if (a > 0 && b > 0) return 0;
  if (a > 0) p[0] = Add(p[0], Mul(Sub(p[1], p[0]), a / (a - b)));
  else if (b > 0) p[1] = Add(p[1], Mul(Sub(p[0], p[1]), b / (b - a)));
  return 2;
}
static int Meet(SIMBody *a, SIMBody *b, Touch *out) {
  if (a->n == 1 && b->n == 1) {
    V d = Sub(b->at, a->at);
    double l = Len(d), r = a->radius + b->radius;
    if (l >= r) return 0;
    V n = l > 1e-9 ? Mul(d, 1 / l) : Mk(0, 1);
    out[0] = (Touch){Add(a->at, Mul(n, a->radius)), n, r - l};
    return 1;
  }
  if (a->n == 1) {
    int k = Meet(b, a, out);
    for (int i = 0; i < k; i++) out[i].n = Mul(out[i].n, -1);
    return k;
  }
  if (b->n == 1) {  // the point of the shape that is nearest to the circle's middle
    int side = 0; V n;
    double in = Gap(a->world, a->n, &b->at, 1, b->at, &side, &n);
    if (in >= b->radius) return 0;
    if (in < 0) { out[0] = (Touch){b->at, n, b->radius - in}; return 1; }
    double best = INFINITY; V near = b->at;
    for (int i = 0; i < a->n; i++) {
      V p = a->world[i], e = Sub(a->world[(i + 1) % a->n], p);
      double t = MAX(0, MIN(1, Dot(Sub(b->at, p), e) / MAX(1e-9, Dot(e, e))));
      V q = Add(p, Mul(e, t));
      double l = Len(Sub(b->at, q));
      if (l < best) { best = l; near = q; }
    }
    if (best >= b->radius) return 0;
    out[0] = (Touch){near, best > 1e-9 ? Mul(Sub(b->at, near), 1 / best) : n, b->radius - best};
    return 1;
  }
  int sa = 0, sb = 0; V na, nb;
  double ga = Gap(a->world, a->n, b->world, b->n, b->at, &sa, &na);
  if (ga >= 0) return 0;
  double gb = Gap(b->world, b->n, a->world, a->n, a->at, &sb, &nb);
  if (gb >= 0) return 0;
  BOOL mine = a->n == 2 || (b->n != 2 && ga > gb - 0.05);  // a line decides, so that nothing is pushed out through its end
  if (a->n == 2 && gb > ga + 0.5 && gb > -2) mine = NO;
  if (b->n == 2 && ga > gb + 0.5 && ga > -2) mine = YES;
  SIMBody *r = mine ? a : b, *o = mine ? b : a;
  V n = mine ? na : nb;
  int s = mine ? sa : sb, facing = 0;
  double low = INFINITY;
  for (int i = 0; i < o->n; i++) {
    V e = Sub(o->world[(i + 1) % o->n], o->world[i]);
    double l = Len(e);
    if (l < 1e-9) continue;
    double d = Dot(Mk(e.y / l, -e.x / l), n);
    if (o->n == 2) d = -fabs(d);
    if (d < low) { low = d; facing = i; }
  }
  V p[2] = {o->world[facing], o->world[(facing + 1) % o->n]}, r0 = r->world[s], r1 = r->world[(s + 1) % r->n], along = Mul(Sub(r1, r0), 1 / Len(Sub(r1, r0)));
  int k = Clip(p, 2, along, Dot(along, r1));
  k = Clip(p, k, Mul(along, -1), -Dot(along, r0));
  int found = 0;
  for (int i = 0; i < k; i++) {
    double d = Dot(n, Sub(p[i], r0));
    if (d < 0) out[found++] = (Touch){p[i], mine ? n : Mul(n, -1), -d};
  }
  return found;
}

typedef struct { __unsafe_unretained SIMBody *a; __unsafe_unretained SIMBody *b;  // a strong one must not live in memory from realloc
  V ra, rb, n; double mn, mt, bias, bounce, jn, jt, friction; } Contact;
static void Impulse(SIMBody *b, V r, V j) { b->v = Add(b->v, Mul(j, b->im)); b->w += b->ii * Cross(r, j); }
static V SpeedAt(SIMBody *b, V r) { return Add(b->v, Mk(-b->w * r.y, b->w * r.x)); }

#pragma mark Behaviors
// The list of items lives in the first class, which doesn't show it.
#pragma clang diagnostic ignored "-Wincomplete-implementation"

@interface UIDynamicAnimator ()
- (void)wake;
- (SIMBody *)bodyOf:(id<UIDynamicItem>)item;
@end
@interface UIDynamicBehavior () { @package NSMutableArray<UIDynamicBehavior *> *_children; __weak UIDynamicAnimator *_animator; __weak UIDynamicBehavior *_parent; NSMutableArray<id<UIDynamicItem>> *_list; }
@end
@implementation UIDynamicBehavior
- (instancetype)init { if ((self = [super init])) { _children = [NSMutableArray new]; _list = [NSMutableArray new]; } return self; }
- (instancetype)initWithItems:(NSArray *)items { if ((self = [self init])) [_list addObjectsFromArray:items]; return self; }
- (NSArray *)items { return [_list copy]; }
- (void)addItem:(id<UIDynamicItem>)i { if ([_list indexOfObjectIdenticalTo:i] == NSNotFound) [_list addObject:i]; [self.dynamicAnimator wake]; }
- (void)removeItem:(id<UIDynamicItem>)i { [_list removeObjectIdenticalTo:i]; [self.dynamicAnimator wake]; }
- (NSArray *)childBehaviors { return [_children copy]; }
- (void)addChildBehavior:(UIDynamicBehavior *)b {
  if (b->_parent || [_children containsObject:b]) return;
  b->_parent = self;
  if (self.dynamicAnimator) [b simMoveTo:self.dynamicAnimator];
  [_children addObject:b];
  [self.dynamicAnimator wake];
}
- (void)removeChildBehavior:(UIDynamicBehavior *)b {
  if (![_children containsObject:b]) return;
  if (self.dynamicAnimator) [b simMoveTo:nil];
  b->_parent = nil;
  [_children removeObject:b];
  [self.dynamicAnimator wake];
}
- (void)simMoveTo:(UIDynamicAnimator *)a { [self willMoveToAnimator:a]; _animator = a; for (UIDynamicBehavior *c in [_children copy]) [c simMoveTo:a]; }
- (void)willMoveToAnimator:(UIDynamicAnimator *)a {}
- (UIDynamicAnimator *)dynamicAnimator { return _animator; }
- (void)simChanged { [_animator wake]; }
@end

@implementation UIGravityBehavior
@dynamic items;
- (instancetype)init { if ((self = [super init])) _gravityDirection = CGVectorMake(0, 1); return self; }
- (void)setGravityDirection:(CGVector)g { _gravityDirection = g; [self simChanged]; }
- (CGFloat)angle { return atan2(_gravityDirection.dy, _gravityDirection.dx); }
- (CGFloat)magnitude { return hypot(_gravityDirection.dx, _gravityDirection.dy); }
- (void)setAngle:(CGFloat)a { [self setAngle:a magnitude:self.magnitude]; }
- (void)setMagnitude:(CGFloat)m { [self setAngle:self.angle magnitude:m]; }
- (void)setAngle:(CGFloat)a magnitude:(CGFloat)m { self.gravityDirection = CGVectorMake(m * cos(a), m * sin(a)); }
@end

@interface UICollisionBehavior () { @package NSMutableDictionary<id<NSCopying>, UIBezierPath *> *_paths; UIEdgeInsets _insets; NSArray<SIMBody *> *_walls; CGRect _wallsFor; NSMutableDictionary *_touching; }
@end
@implementation UICollisionBehavior
@dynamic items;
- (instancetype)init { if ((self = [super init])) { _paths = [NSMutableDictionary new]; _touching = [NSMutableDictionary new]; _collisionMode = UICollisionBehaviorModeEverything; } return self; }
- (void)setCollisionMode:(UICollisionBehaviorMode)m { _collisionMode = m; [self simChanged]; }
- (void)setTranslatesReferenceBoundsIntoBoundary:(BOOL)t { _translatesReferenceBoundsIntoBoundary = t; _insets = UIEdgeInsetsZero; _walls = nil; [self simChanged]; }
- (void)setTranslatesReferenceBoundsIntoBoundaryWithInsets:(UIEdgeInsets)i { _translatesReferenceBoundsIntoBoundary = YES; _insets = i; _walls = nil; [self simChanged]; }
- (void)addBoundaryWithIdentifier:(id)n forPath:(UIBezierPath *)p { _paths[n] = [p copy]; _walls = nil; [self simChanged]; }
- (void)addBoundaryWithIdentifier:(id)n fromPoint:(CGPoint)a toPoint:(CGPoint)b { UIBezierPath *p = [UIBezierPath bezierPath]; [p moveToPoint:a]; [p addLineToPoint:b]; [self addBoundaryWithIdentifier:n forPath:p]; }
- (UIBezierPath *)boundaryWithIdentifier:(id)n { return _paths[n]; }
- (void)removeBoundaryWithIdentifier:(id)n { [_paths removeObjectForKey:n]; _walls = nil; [self simChanged]; }
- (NSArray *)boundaryIdentifiers { return _paths.count ? _paths.allKeys : nil; }
- (void)removeAllBoundaries { [_paths removeAllObjects]; _walls = nil; [self simChanged]; }
static SIMBody *Wall(id name, V a, V b) {
  SIMBody *w = [SIMBody new];
  w->name = name; w->fixed = YES; w->n = 2; w->shape[0] = w->world[0] = a; w->shape[1] = w->world[1] = b; w->at = Mul(Add(a, b), 0.5);
  return w;
}
- (NSArray<SIMBody *> *)wallsIn:(CGRect)bounds {
  if (_walls && CGRectEqualToRect(bounds, _wallsFor)) return _walls;
  NSMutableArray *all = [NSMutableArray new];
  if (_translatesReferenceBoundsIntoBoundary) {
    // Thick, so that nothing gets through however fast it is.
    CGRect r = UIEdgeInsetsInsetRect(bounds, _insets);
    double x0 = CGRectGetMinX(r), y0 = CGRectGetMinY(r), x1 = CGRectGetMaxX(r), y1 = CGRectGetMaxY(r), t = 2000;
    CGRect sides[4] = {CGRectMake(x0 - t, y1, x1 - x0 + 2 * t, t), CGRectMake(x0 - t, y0 - t, x1 - x0 + 2 * t, t), CGRectMake(x0 - t, y0 - t, t, y1 - y0 + 2 * t), CGRectMake(x1, y0 - t, t, y1 - y0 + 2 * t)};
    for (int i = 0; i < 4; i++) {
      SIMBody *w = [SIMBody new];
      CGRect s = sides[i];
      w->fixed = YES; w->n = 4; w->at = Mk(CGRectGetMidX(s), CGRectGetMidY(s));
      V p[4] = {{CGRectGetMinX(s), CGRectGetMinY(s)}, {CGRectGetMaxX(s), CGRectGetMinY(s)}, {CGRectGetMaxX(s), CGRectGetMaxY(s)}, {CGRectGetMinX(s), CGRectGetMaxY(s)}};
      for (int k = 0; k < 4; k++) { w->world[k] = p[k]; w->shape[k] = Sub(p[k], w->at); }
      [all addObject:w];
    }
  }
  for (id n in _paths) {
    V p[256];
    int k = Outline(_paths[n], p, 256);
    for (int i = 0; i + 1 < k; i++) if (Len(Sub(p[i], p[i + 1])) > 0.01) [all addObject:Wall(n, p[i], p[i + 1])];
  }
  _wallsFor = bounds;
  return _walls = all;
}
@end

typedef NS_ENUM(NSInteger, SIMLink) { SIMLinkRod, SIMLinkRope, SIMLinkPin, SIMLinkFixed, SIMLinkSlide };
@interface UIAttachmentBehavior () { @package SIMLink _kind; UIOffset _offA, _offB; double _turn; V _axis; }  // the axis as the second item sees it
@end
@implementation UIAttachmentBehavior
@dynamic items;
static V Where(id<UIDynamicItem> i, UIOffset o) { CGAffineTransform t = i.transform; return Add(FromPoint(i.center), Turn(Mk(o.horizontal, o.vertical), atan2(t.b, t.a))); }
- (instancetype)initWithItem:(id<UIDynamicItem>)i attachedToAnchor:(CGPoint)p { return [self initWithItem:i offsetFromCenter:UIOffsetZero attachedToAnchor:p]; }
- (instancetype)initWithItem:(id<UIDynamicItem>)i offsetFromCenter:(UIOffset)o attachedToAnchor:(CGPoint)p {
  if ((self = [super initWithItems:@[ i ]])) { _offA = o; _anchorPoint = p; _attachedBehaviorType = UIAttachmentBehaviorTypeAnchor; _length = Len(Sub(FromPoint(p), Where(i, o))); }
  return self;
}
- (instancetype)initWithItem:(id<UIDynamicItem>)a attachedToItem:(id<UIDynamicItem>)b { return [self initWithItem:a offsetFromCenter:UIOffsetZero attachedToItem:b offsetFromCenter:UIOffsetZero]; }
- (instancetype)initWithItem:(id<UIDynamicItem>)a offsetFromCenter:(UIOffset)o attachedToItem:(id<UIDynamicItem>)b offsetFromCenter:(UIOffset)p {
  if ((self = [super initWithItems:@[ a, b ]])) { _offA = o; _offB = p; _length = Len(Sub(Where(b, p), Where(a, o))); }
  return self;
}
+ (instancetype)limitAttachmentWithItem:(id<UIDynamicItem>)a offsetFromCenter:(UIOffset)o attachedToItem:(id<UIDynamicItem>)b offsetFromCenter:(UIOffset)p {
  UIAttachmentBehavior *x = [[self alloc] initWithItem:a offsetFromCenter:o attachedToItem:b offsetFromCenter:p];
  x->_kind = SIMLinkRope;
  return x;
}
static UIOffset OffsetTo(CGPoint p, id<UIDynamicItem> i) { CGAffineTransform t = i.transform; V d = Turn(Sub(FromPoint(p), FromPoint(i.center)), -atan2(t.b, t.a)); return UIOffsetMake(d.x, d.y); }
+ (instancetype)pinAttachmentWithItem:(id<UIDynamicItem>)a attachedToItem:(id<UIDynamicItem>)b attachmentAnchor:(CGPoint)p {
  UIAttachmentBehavior *x = [[self alloc] initWithItem:a offsetFromCenter:OffsetTo(p, a) attachedToItem:b offsetFromCenter:OffsetTo(p, b)];
  x->_kind = SIMLinkPin; x->_anchorPoint = p; x->_attachmentRange = UIFloatRangeInfinite; x->_turn = TurnOf(b) - TurnOf(a);
  return x;
}
+ (instancetype)fixedAttachmentWithItem:(id<UIDynamicItem>)a attachedToItem:(id<UIDynamicItem>)b attachmentAnchor:(CGPoint)p {
  UIAttachmentBehavior *x = [self pinAttachmentWithItem:a attachedToItem:b attachmentAnchor:p];
  CGAffineTransform s = a.transform, t = b.transform;
  x->_kind = SIMLinkFixed; x->_turn = atan2(t.b, t.a) - atan2(s.b, s.a);
  return x;
}
static double TurnOf(id<UIDynamicItem> i) { CGAffineTransform t = i.transform; return atan2(t.b, t.a); }
- (instancetype)initSliding:(NSArray<id<UIDynamicItem>> *)a at:(CGPoint)p along:(CGVector)d {
  if (!(self = [super initWithItems:a])) return nil;
  double l = hypot(d.dx, d.dy), other = a.count > 1 ? TurnOf(a[1]) : 0;
  _kind = SIMLinkSlide; _anchorPoint = p; _attachmentRange = UIFloatRangeInfinite;
  _attachedBehaviorType = a.count > 1 ? UIAttachmentBehaviorTypeItems : UIAttachmentBehaviorTypeAnchor;
  _axis = Turn(l > 0 ? Mk(d.dx / l, d.dy / l) : Mk(1, 0), -other);
  _turn = other - TurnOf(a[0]);
  _offA = OffsetTo(p, a[0]);
  if (a.count > 1) _offB = OffsetTo(p, a[1]);
  return self;
}
+ (instancetype)slidingAttachmentWithItem:(id<UIDynamicItem>)a attachedToItem:(id<UIDynamicItem>)b attachmentAnchor:(CGPoint)p axisOfTranslation:(CGVector)d { return [[self alloc] initSliding:@[ a, b ] at:p along:d]; }
+ (instancetype)slidingAttachmentWithItem:(id<UIDynamicItem>)a attachmentAnchor:(CGPoint)p axisOfTranslation:(CGVector)d { return [[self alloc] initSliding:@[ a ] at:p along:d]; }
- (void)setAttachmentRange:(UIFloatRange)r { _attachmentRange = r; [self simChanged]; }
- (void)setFrictionTorque:(CGFloat)t { _frictionTorque = t; [self simChanged]; }
- (void)setAnchorPoint:(CGPoint)p { _anchorPoint = p; [self simChanged]; }
- (void)setLength:(CGFloat)l { _length = l; [self simChanged]; }
- (void)setDamping:(CGFloat)d { _damping = d; [self simChanged]; }
- (void)setFrequency:(CGFloat)f { _frequency = f; [self simChanged]; }
@end

@implementation UISnapBehavior
- (instancetype)initWithItem:(id<UIDynamicItem>)i snapToPoint:(CGPoint)p { if ((self = [super initWithItems:@[ i ]])) { _snapPoint = p; _damping = 0.5; } return self; }
- (void)setSnapPoint:(CGPoint)p { _snapPoint = p; [self simChanged]; }
- (void)setDamping:(CGFloat)d { _damping = MAX(0, MIN(1, d)); }
@end

@implementation UIPushBehavior { NSMapTable<id, NSValue *> *_offsets; }
@dynamic items;
- (instancetype)initWithItems:(NSArray *)i mode:(UIPushBehaviorMode)m { if ((self = [super initWithItems:i])) { _mode = m; _active = YES; _offsets = [NSMapTable strongToStrongObjectsMapTable]; } return self; }
- (UIOffset)targetOffsetFromCenterForItem:(id<UIDynamicItem>)i { NSValue *v = [_offsets objectForKey:i]; return v ? v.UIOffsetValue : UIOffsetZero; }
- (void)setTargetOffsetFromCenter:(UIOffset)o forItem:(id<UIDynamicItem>)i { [_offsets setObject:[NSValue valueWithUIOffset:o] forKey:i]; }
- (void)setActive:(BOOL)a { _active = a; [self simChanged]; }
- (void)setPushDirection:(CGVector)d { _pushDirection = d; [self simChanged]; }
- (CGFloat)angle { return atan2(_pushDirection.dy, _pushDirection.dx); }
- (CGFloat)magnitude { return hypot(_pushDirection.dx, _pushDirection.dy); }
- (void)setAngle:(CGFloat)a { [self setAngle:a magnitude:self.magnitude]; }
- (void)setMagnitude:(CGFloat)m { [self setAngle:self.angle magnitude:m]; }
- (void)setAngle:(CGFloat)a magnitude:(CGFloat)m { self.pushDirection = CGVectorMake(m * cos(a), m * sin(a)); }
@end

@interface UIDynamicItemBehavior () { @package NSMutableArray<void (^)(void)> *_waiting; NSMutableSet *_set; }
@end
@implementation UIDynamicItemBehavior
@dynamic items;
- (instancetype)init { if ((self = [super init])) { _density = 1; _allowsRotation = YES; _waiting = [NSMutableArray new]; _set = [NSMutableSet new]; } return self; }
// Only what an app has set counts, so that two behaviors for one item don't undo each other.
#define SET(type, name, Name) - (void)set##Name:(type)v { _##name = v; [_set addObject:@#name]; [self simChanged]; }
SET(CGFloat, elasticity, Elasticity) SET(CGFloat, friction, Friction) SET(CGFloat, density, Density) SET(CGFloat, resistance, Resistance)
SET(CGFloat, angularResistance, AngularResistance) SET(CGFloat, charge, Charge) SET(BOOL, anchored, Anchored) SET(BOOL, allowsRotation, AllowsRotation)
// Speeds given before the behavior is added wait for it.
- (void)later:(void (^)(void))change { if (self.dynamicAnimator) change(); else [_waiting addObject:[change copy]]; [self simChanged]; }
- (void)willMoveToAnimator:(UIDynamicAnimator *)a { [super willMoveToAnimator:a]; }
- (void)simMoveTo:(UIDynamicAnimator *)a { [super simMoveTo:a]; if (a) { for (void (^x)(void) in _waiting) x(); [_waiting removeAllObjects]; } }
- (void)addLinearVelocity:(CGPoint)v forItem:(id<UIDynamicItem>)i { __weak UIDynamicItemBehavior *me = self; [self later:^{ SIMBody *b = [me.dynamicAnimator bodyOf:i]; if (b) b->v = Add(b->v, FromPoint(v)); }]; }
- (void)addAngularVelocity:(CGFloat)w forItem:(id<UIDynamicItem>)i { __weak UIDynamicItemBehavior *me = self; [self later:^{ SIMBody *b = [me.dynamicAnimator bodyOf:i]; if (b) b->w += w; }]; }
- (CGPoint)linearVelocityForItem:(id<UIDynamicItem>)i { SIMBody *b = [self.dynamicAnimator bodyOf:i]; return b ? CGPointMake(b->v.x, b->v.y) : CGPointZero; }
- (CGFloat)angularVelocityForItem:(id<UIDynamicItem>)i { SIMBody *b = [self.dynamicAnimator bodyOf:i]; return b ? b->w : 0; }
@end

@implementation UIRegion { BOOL (^_has)(CGPoint); }
static UIRegion *Region(BOOL (^has)(CGPoint)) { UIRegion *r = [UIRegion new]; r->_has = [has copy]; return r; }
+ (UIRegion *)infiniteRegion { return Region(^BOOL(CGPoint p) { return YES; }); }
- (instancetype)initWithRadius:(CGFloat)r { if ((self = [super init])) _has = ^BOOL(CGPoint p) { return hypot(p.x, p.y) <= r; }; return self; }
- (instancetype)initWithSize:(CGSize)s { if ((self = [super init])) _has = ^BOOL(CGPoint p) { return fabs(p.x) <= s.width / 2 && fabs(p.y) <= s.height / 2; }; return self; }
- (id)copyWithZone:(NSZone *)z { return self; }
- (UIRegion *)inverseRegion { return Region(^BOOL(CGPoint p) { return ![self containsPoint:p]; }); }
- (UIRegion *)regionByUnionWithRegion:(UIRegion *)o { return Region(^BOOL(CGPoint p) { return [self containsPoint:p] || [o containsPoint:p]; }); }
- (UIRegion *)regionByDifferenceFromRegion:(UIRegion *)o { return Region(^BOOL(CGPoint p) { return [self containsPoint:p] && ![o containsPoint:p]; }); }
- (UIRegion *)regionByIntersectionWithRegion:(UIRegion *)o { return Region(^BOOL(CGPoint p) { return [self containsPoint:p] && [o containsPoint:p]; }); }
- (BOOL)containsPoint:(CGPoint)p { return _has ? _has(p) : NO; }
@end
typedef V (^SIMForce)(UIFieldBehavior *f, V to, SIMBody *b, double dt, double now);
@interface UIFieldBehavior () { @package SIMForce _force; }
@end
@implementation UIFieldBehavior
@dynamic items;
static UIFieldBehavior *Field(SIMForce force) {
  UIFieldBehavior *f = [[UIFieldBehavior alloc] initWithItems:@[]];
  f->_force = [force copy]; f->_strength = 1; f->_region = UIRegion.infiniteRegion; f->_minimumRadius = 1;
  return f;
}
- (void)setStrength:(CGFloat)s { _strength = s; [self simChanged]; }
- (void)setPosition:(CGPoint)p { _position = p; [self simChanged]; }
- (void)setDirection:(CGVector)d { _direction = d; [self simChanged]; }
static double Fades(UIFieldBehavior *f, V to) { return f.falloff == 0 ? 1 : pow(MAX(f.minimumRadius, Len(to)) / 100, -f.falloff); }
static V Unit(V a) { double l = Len(a); return l > 1e-6 ? Mul(a, 1 / l) : Mk(0, 0); }
+ (instancetype)dragField { return Field(^V(UIFieldBehavior *f, V to, SIMBody *b, double dt, double now) { return Mul(b->v, -f.strength * Fades(f, to)); }); }
+ (instancetype)vortexField { return Field(^V(UIFieldBehavior *f, V to, SIMBody *b, double dt, double now) { V u = Unit(to); return Mul(Mk(u.y, -u.x), 1000 * f.strength * Fades(f, to)); }); }
+ (instancetype)radialGravityFieldWithPosition:(CGPoint)p {
  UIFieldBehavior *x = Field(^V(UIFieldBehavior *f, V to, SIMBody *b, double dt, double now) { return Mul(Unit(to), 1000 * f.strength * Fades(f, to)); });
  x.position = p;
  return x;
}
+ (instancetype)linearGravityFieldWithVector:(CGVector)d {
  UIFieldBehavior *x = Field(^V(UIFieldBehavior *f, V to, SIMBody *b, double dt, double now) { return Mul(Mk(f.direction.dx, f.direction.dy), 1000 * f.strength * Fades(f, to)); });
  x.direction = d;
  return x;
}
+ (instancetype)velocityFieldWithVector:(CGVector)d {
  UIFieldBehavior *x = Field(^V(UIFieldBehavior *f, V to, SIMBody *b, double dt, double now) { return Mul(Sub(Mul(Mk(f.direction.dx, f.direction.dy), 100 * f.strength), b->v), 1 / dt); });
  x.direction = d;
  return x;
}
+ (instancetype)noiseFieldWithSmoothness:(CGFloat)s animationSpeed:(CGFloat)v {
  UIFieldBehavior *x = Field(^V(UIFieldBehavior *f, V to, SIMBody *b, double dt, double now) {
    double k = 0.01 + 0.05 * (1 - MIN(1, f.smoothness)), t = now * f.animationSpeed;
    return Mul(Mk(sin(b->at.y * k + t) + sin(b->at.x * k * 1.7 - t * 1.3), cos(b->at.x * k + t * 1.1) + sin(b->at.y * k * 1.9 + t)), 500 * f.strength * Fades(f, to));
  });
  x.smoothness = s; x.animationSpeed = v;
  return x;
}
+ (instancetype)springField { return Field(^V(UIFieldBehavior *f, V to, SIMBody *b, double dt, double now) { return Mul(to, 10 * f.strength); }); }
+ (instancetype)electricField { return Field(^V(UIFieldBehavior *f, V to, SIMBody *b, double dt, double now) { return Mul(Unit(to), -1000 * f.strength * b->charge * b->im * Fades(f, to)); }); }
+ (instancetype)fieldWithEvaluationBlock:(CGVector (^)(UIFieldBehavior *, CGPoint, CGVector, CGFloat, CGFloat, NSTimeInterval))e {
  e = [e copy];
  return Field(^V(UIFieldBehavior *f, V to, SIMBody *b, double dt, double now) { CGVector a = e(f, CGPointMake(-to.x, -to.y), CGVectorMake(b->v.x, b->v.y), b.mass, b->charge, dt); return Mul(Mk(a.dx, a.dy), 100 * b->im * f.strength); });
}
@end

#pragma mark Items

@implementation UIView (UIDynamicItem)
- (UIDynamicItemCollisionBoundsType)collisionBoundsType { return UIDynamicItemCollisionBoundsTypeRectangle; }
- (UIBezierPath *)collisionBoundingPath { return [UIBezierPath bezierPathWithRect:CGRectMake(-self.bounds.size.width / 2, -self.bounds.size.height / 2, self.bounds.size.width, self.bounds.size.height)]; }
@end
@implementation UICollectionViewLayoutAttributes (UIDynamicItem)
@end
@implementation UIDynamicItemGroup { NSArray<NSValue *> *_places; CGPoint _center; CGSize _size; CGAffineTransform _transform; }
- (instancetype)initWithItems:(NSArray<id<UIDynamicItem>> *)a {
  if (!(self = [super init])) return nil;
  _items = [a copy];
  CGRect r = CGRectNull;
  for (id<UIDynamicItem> i in a) { CGSize s = i.bounds.size; r = CGRectUnion(r, CGRectMake(i.center.x - s.width / 2, i.center.y - s.height / 2, s.width, s.height)); }
  _center = CGPointMake(CGRectGetMidX(r), CGRectGetMidY(r)); _size = r.size; _transform = CGAffineTransformIdentity;
  NSMutableArray *p = [NSMutableArray new];
  for (id<UIDynamicItem> i in a) [p addObject:[NSValue valueWithCGPoint:CGPointMake(i.center.x - _center.x, i.center.y - _center.y)]];
  _places = p;
  return self;
}
- (CGRect)bounds { return (CGRect){CGPointZero, _size}; }
- (CGPoint)center { return _center; }
- (CGAffineTransform)transform { return _transform; }
- (void)spread { for (NSUInteger i = 0; i < _items.count; i++) { CGPoint p = CGPointApplyAffineTransform(_places[i].CGPointValue, _transform); _items[i].center = CGPointMake(_center.x + p.x, _center.y + p.y); _items[i].transform = _transform; } }
- (void)setCenter:(CGPoint)c { _center = c; [self spread]; }
- (void)setTransform:(CGAffineTransform)t { _transform = t; [self spread]; }
@end

#pragma mark The animator

@interface UIDynamicAnimator ()
- (BOOL)simFrameAtTime:(NSTimeInterval)now;
- (BOOL)simNeverSettles;
@end
// The clock keeps what it calls, but an animator that its app lets go must stop.
@interface SIMAnimatorTick : NSObject <SIMFrameClient> { @public __weak UIDynamicAnimator *animator; }
@end
@implementation SIMAnimatorTick
- (BOOL)simFrameAtTime:(NSTimeInterval)now { UIDynamicAnimator *a = animator; return a ? [a simFrameAtTime:now] : NO; }
- (BOOL)simNeverSettles { UIDynamicAnimator *a = animator; return a ? a.simNeverSettles : YES; }
@end
@implementation UIDynamicAnimator {
  NSMutableArray<UIDynamicBehavior *> *_behaviors;
  NSMapTable<id, SIMBody *> *_bodies;
  UICollectionViewLayout *__weak _layout;
  NSTimeInterval _last, _rest; double _calm, _awake;
  BOOL _running;
  SIMAnimatorTick *_tick;
}
- (instancetype)init {
  if ((self = [super init])) { _behaviors = [NSMutableArray new]; _bodies = [NSMapTable mapTableWithKeyOptions:NSPointerFunctionsStrongMemory | NSPointerFunctionsObjectPointerPersonality valueOptions:NSPointerFunctionsStrongMemory]; }
  return self;
}
- (instancetype)initWithReferenceView:(UIView *)v { if ((self = [self init])) _referenceView = v; return self; }
- (instancetype)initWithCollectionViewLayout:(UICollectionViewLayout *)l { if ((self = [self init])) _layout = l; return self; }
- (NSArray *)behaviors { return [_behaviors copy]; }
- (void)addBehavior:(UIDynamicBehavior *)b { if (!b || [_behaviors containsObject:b]) return; [b.dynamicAnimator removeBehavior:b]; [_behaviors addObject:b]; [self gather]; [b simMoveTo:self]; [self wake]; }
- (void)removeBehavior:(UIDynamicBehavior *)b { if (![_behaviors containsObject:b]) return; [b simMoveTo:nil]; [_behaviors removeObject:b]; [self gather]; [self wake]; }
- (void)removeAllBehaviors { for (UIDynamicBehavior *b in [_behaviors copy]) [self removeBehavior:b]; }
- (BOOL)isRunning { return _running; }
- (void)wake {
  _calm = 0;
  if (_running) return;
  if (!_behaviors.count) return;
  if ([_delegate respondsToSelector:@selector(dynamicAnimatorWillResume:)]) [_delegate dynamicAnimatorWillResume:self];
  _running = YES; _last = 0; _rest = 0; _awake = 0;
  if (!_tick) { _tick = [SIMAnimatorTick new]; _tick->animator = self; }
  SIMAddFrameClient(_tick);
}
static void Flatten(NSArray *from, NSMutableArray *to) { for (UIDynamicBehavior *b in from) { [to addObject:b]; Flatten(b->_children, to); } }
- (NSArray<UIDynamicBehavior *> *)all { NSMutableArray *a = [NSMutableArray new]; Flatten(_behaviors, a); return a; }
- (SIMBody *)bodyOf:(id<UIDynamicItem>)i { return i ? [_bodies objectForKey:i] : nil; }
- (void)read:(SIMBody *)b {
  id<UIDynamicItem> i = b->item;
  CGAffineTransform t = i.transform;
  CGSize s = i.bounds.size;
  UIDynamicItemCollisionBoundsType kind = [i respondsToSelector:@selector(collisionBoundsType)] ? i.collisionBoundsType : UIDynamicItemCollisionBoundsTypeRectangle;
  b->at = FromPoint(i.center); b->angle = atan2(t.b, t.a); b->radius = 0;
  if (kind == UIDynamicItemCollisionBoundsTypeEllipse && fabs(s.width - s.height) < 0.5) { b->n = 1; b->shape[0] = Mk(0, 0); b->radius = s.width / 2; }
  else if (kind == UIDynamicItemCollisionBoundsTypeEllipse) { b->n = MOST; for (int k = 0; k < MOST; k++) b->shape[k] = Mk(s.width / 2 * cos(k * 2 * M_PI / MOST), s.height / 2 * sin(k * 2 * M_PI / MOST)); }
  else if (kind == UIDynamicItemCollisionBoundsTypePath && (b->n = Outline(i.collisionBoundingPath, b->shape, MOST)) >= 3) {
    if (Len(Sub(b->shape[0], b->shape[b->n - 1])) < 0.01) b->n--;
    if (Area(b->shape, b->n) < 0) for (int k = 0; k < b->n / 2; k++) { V x = b->shape[k]; b->shape[k] = b->shape[b->n - 1 - k]; b->shape[b->n - 1 - k] = x; }
  } else { double w = s.width / 2, h = s.height / 2; b->n = 4; b->shape[0] = Mk(-w, -h); b->shape[1] = Mk(w, -h); b->shape[2] = Mk(w, h); b->shape[3] = Mk(-w, h); }
}
// Bodies for everything the behaviors mention, with what the item behaviors say about them.
- (NSArray<SIMBody *> *)gather {
  NSArray *all = [self all];
  NSMapTable *old = _bodies;
  _bodies = [NSMapTable mapTableWithKeyOptions:NSPointerFunctionsStrongMemory | NSPointerFunctionsObjectPointerPersonality valueOptions:NSPointerFunctionsStrongMemory];
  NSMutableArray<SIMBody *> *list = [NSMutableArray new];
  for (UIDynamicBehavior *b in all) for (id<UIDynamicItem> i in b->_list) {
    if ([_bodies objectForKey:i]) continue;
    SIMBody *x = [old objectForKey:i];
    if (!x) { x = [SIMBody new]; x->item = i; [self read:x]; }
    x->elasticity = x->friction = x->resistance = x->angularResistance = x->charge = 0; x->density = 1; x->fixed = NO; x->turns = YES;
    [_bodies setObject:x forKey:i];
    [list addObject:x];
  }
  for (UIDynamicItemBehavior *b in all) if ([b isKindOfClass:[UIDynamicItemBehavior class]]) for (id i in b->_list) {
    SIMBody *x = [_bodies objectForKey:i];
#define TAKE(name, to) if ([b->_set containsObject:@#name]) x->to = b.name;
    TAKE(elasticity, elasticity) TAKE(friction, friction) TAKE(density, density) TAKE(resistance, resistance) TAKE(angularResistance, angularResistance) TAKE(charge, charge) TAKE(allowsRotation, turns)
    if ([b->_set containsObject:@"anchored"]) x->fixed = b.anchored;
  }
  for (SIMBody *x in list) {
    CGSize s = x->item.bounds.size;
    double area = x->n == 1 ? M_PI * x->radius * x->radius : fabs(Area(x->shape, x->n)), m = MAX(1e-4, x->density * area / 10000);
    double inertia = x->n == 1 ? m * x->radius * x->radius / 2 : m * (s.width * s.width + s.height * s.height) / 12;
    x->im = x->fixed ? 0 : 1 / m;
    x->ii = x->fixed || !x->turns ? 0 : 1 / MAX(1e-4, inertia);
    if (x->fixed) { x->v = Mk(0, 0); x->w = 0; }
    if (!x->turns) x->w = 0;
  }
  return list;
}
- (void)updateItemUsingCurrentState:(id<UIDynamicItem>)i { SIMBody *b = [self bodyOf:i]; if (b) { [self read:b]; b->v = Mk(0, 0); b->w = 0; } [self wake]; }
- (NSArray *)itemsInRect:(CGRect)r {
  NSMutableArray *a = [NSMutableArray new];
  for (id<UIDynamicItem> i in _bodies.keyEnumerator) { CGSize s = i.bounds.size; if (CGRectIntersectsRect(r, CGRectMake(i.center.x - s.width / 2, i.center.y - s.height / 2, s.width, s.height))) [a addObject:i]; }
  return a;
}
- (UICollectionViewLayoutAttributes *)layoutAttributesForCellAtIndexPath:(NSIndexPath *)p {
  for (id i in _bodies.keyEnumerator) if ([i isKindOfClass:[UICollectionViewLayoutAttributes class]] && [((UICollectionViewLayoutAttributes *)i).indexPath isEqual:p] && ((UICollectionViewLayoutAttributes *)i).representedElementCategory == UICollectionElementCategoryCell) return i;
  return nil;
}

- (BOOL)simFrameAtTime:(NSTimeInterval)now {
  if (!_running) return NO;
  double dt = _last > 0 ? MIN(0.05, now - _last) : 0;
  _last = now; _awake += dt;
  NSArray<UIDynamicBehavior *> *all = [self all];
  if (!all.count) { [self pause]; return NO; }
  NSArray<SIMBody *> *bodies = [self gather];
  const double h = 1 / 240.0;
  for (_rest += dt; _rest >= h - 1e-9; _rest -= h) { _elapsedTime += h; [self step:h with:all bodies:bodies]; }
  BOOL still = YES;
  for (SIMBody *b in bodies) {
    if (b->fixed) continue;
    if (Len(b->v) > 3 || fabs(b->w) > 0.05) still = NO;
    CGPoint c = CGPointMake(b->at.x, b->at.y);
    if (!CGPointEqualToPoint(c, b->item.center)) b->item.center = c;
    if (b->turns) {
      CGAffineTransform t = b->item.transform;
      if (fabs(remainder(atan2(t.b, t.a) - b->angle, 2 * M_PI)) > 1e-6) b->item.transform = CGAffineTransformMakeRotation(b->angle);
    }
  }
  UICollectionViewLayout *l = _layout;
  if (l) [l invalidateLayout];
  for (UIDynamicBehavior *b in all) if (b.action && b.dynamicAnimator == self) b.action();
  _calm = still ? _calm + dt : 0;
  if (_calm > 0.5) { [self pause]; return NO; }
  return _running;
}
// Something that swings for a long time is not worth waiting for.
- (BOOL)simNeverSettles { return _awake > 5; }
- (void)pause { _running = NO; if ([_delegate respondsToSelector:@selector(dynamicAnimatorDidPause:)]) [_delegate dynamicAnimatorDidPause:self]; }

// A rod, rope or spring between two points, as one impulse along the line.
static void Hold(SIMBody *a, V ra, SIMBody *b, V rb, V n, double error, double h, double frequency, double damping) {
  double k = a->im + a->ii * Cross(ra, n) * Cross(ra, n) + b->im + b->ii * Cross(rb, n) * Cross(rb, n);
  if (k <= 0) return;
  double soft = 0, bias = 0.2 / h * error;
  if (frequency > 0) {
    double m = 1 / k, w = 2 * M_PI * frequency, c = 2 * m * damping * w, s = m * w * w, g = h * (c + h * s);
    soft = g > 0 ? 1 / g : 0; bias = error * h * s * soft;
  }
  double rel = Dot(n, Sub(SpeedAt(b, rb), SpeedAt(a, ra)));
  V j = Mul(n, -(rel + bias) / (k + soft));
  Impulse(b, rb, j); Impulse(a, ra, Mul(j, -1));
}
- (void)turn:(SIMBody *)a with:(SIMBody *)b by:(double)j { b->w += b->ii * j; a->w -= a->ii * j; }
- (void)link:(UIAttachmentBehavior *)x step:(double)h {
  static SIMBody *ground;
  if (!ground) ground = [SIMBody new];
  SIMBody *a = [self bodyOf:x->_list[0]], *b = x->_list.count > 1 ? [self bodyOf:x->_list[1]] : ground;
  V ra = Turn(Mk(x->_offA.horizontal, x->_offA.vertical), a->angle), rb = Turn(Mk(x->_offB.horizontal, x->_offB.vertical), b->angle);
  UIFloatRange range = x.attachmentRange;
  double both = a->ii + b->ii, turned = remainder(b->angle - a->angle - x->_turn, 2 * M_PI);  // of the second item
  V d = Sub(b == ground ? FromPoint(x.anchorPoint) : Add(b->at, rb), Add(a->at, ra));
  if (x->_kind == SIMLinkPin || x->_kind == SIMLinkFixed) {
    Hold(a, ra, b, rb, Mk(1, 0), d.x, h, x.frequency, x.damping); Hold(a, ra, b, rb, Mk(0, 1), d.y, h, x.frequency, x.damping);
    if (both <= 0) return;
    double off = x->_kind == SIMLinkFixed ? turned : -turned < range.minimum ? turned + range.minimum : -turned > range.maximum ? turned + range.maximum : 0;
    if (x->_kind == SIMLinkFixed || off) [self turn:a with:b by:-(b->w - a->w + 0.2 / h * off) / both];
    else if (x.frictionTorque > 0) { double most = x.frictionTorque * 10000 * h; [self turn:a with:b by:MAX(-most, MIN(most, -(b->w - a->w) / both))]; }
    return;
  }
  if (x->_kind == SIMLinkSlide) {
    V u = Turn(x->_axis, b->angle), n = Mk(-u.y, u.x);
    double at = -Dot(d, u);
    Hold(a, ra, b, rb, n, Dot(d, n), h, 0, 0);
    if (at < range.minimum || at > range.maximum) Hold(a, ra, b, rb, u, (at < range.minimum ? range.minimum : range.maximum) - at, h, 0, 0);
    if (both > 0) [self turn:a with:b by:-(b->w - a->w + 0.2 / h * turned) / both];
    return;
  }
  double l = Len(d);
  if (x->_kind == SIMLinkRope && l <= x.length) return;
  if (l < 1e-6 && x.length < 1e-6) { Hold(a, ra, b, rb, Mk(1, 0), 0, h, x.frequency, x.damping); Hold(a, ra, b, rb, Mk(0, 1), 0, h, x.frequency, x.damping); return; }
  Hold(a, ra, b, rb, l > 1e-6 ? Mul(d, 1 / l) : Mk(0, 1), l - x.length, h, x.frequency, x.damping);
  if (x.length < 1 && l > 1e-6) Hold(a, ra, b, rb, Mk(-d.y / l, d.x / l), 0, h, x.frequency, x.damping);
}
- (void)step:(double)h with:(NSArray<UIDynamicBehavior *> *)all bodies:(NSArray<SIMBody *> *)bodies {
  for (SIMBody *b in bodies) b->push = Mk(0, 0);
  for (UIDynamicBehavior *x in all) {
    if ([x isKindOfClass:[UIGravityBehavior class]]) {
      CGVector g = ((UIGravityBehavior *)x).gravityDirection;
      for (id i in x->_list) { SIMBody *b = [self bodyOf:i]; b->push = Add(b->push, Mk(1000 * g.dx, 1000 * g.dy)); }
    } else if ([x isKindOfClass:[UIPushBehavior class]]) {
      UIPushBehavior *p = (UIPushBehavior *)x;
      if (!p.active) continue;
      BOOL once = p.mode == UIPushBehaviorModeInstantaneous;
      V force = Mul(Mk(p.pushDirection.dx, p.pushDirection.dy), 100 * (once ? 1 : h));
      for (id i in x->_list) { SIMBody *b = [self bodyOf:i]; UIOffset o = [p targetOffsetFromCenterForItem:i]; if (!b->fixed) Impulse(b, Turn(Mk(o.horizontal, o.vertical), b->angle), force); }
      if (once) p.active = NO;
    } else if ([x isKindOfClass:[UISnapBehavior class]]) {
      UISnapBehavior *s = (UISnapBehavior *)x;
      SIMBody *b = [self bodyOf:x->_list[0]];
      const double w = 16; double z = 0.25 + 0.75 * s.damping;
      b->push = Add(b->push, Add(Mul(Sub(FromPoint(s.snapPoint), b->at), w * w), Mul(b->v, -2 * z * w)));
      if (b->ii > 0) b->w += h * (-w * w * remainder(b->angle, 2 * M_PI) - 2 * z * w * b->w);
    } else if ([x isKindOfClass:[UIFieldBehavior class]]) {
      UIFieldBehavior *f = (UIFieldBehavior *)x;
      for (id i in x->_list) {
        SIMBody *b = [self bodyOf:i];
        V to = Sub(FromPoint(f.position), b->at);
        if ([f.region containsPoint:CGPointMake(-to.x, -to.y)]) b->push = Add(b->push, f->_force(f, to, b, h, _elapsedTime));
      }
    }
  }
  for (SIMBody *b in bodies) {
    if (b->fixed) continue;
    b->v = Mul(Add(b->v, Mul(b->push, h)), 1 / (1 + h * b->resistance));
    b->w *= 1 / (1 + h * b->angularResistance);
    [b place];
  }
  // Who touches whom.
  static Contact *list; static size_t room;
  size_t n = 0;
  CGRect bounds = _referenceView ? _referenceView.bounds : (CGRect){CGPointZero, _layout.collectionViewContentSize};
  NSMutableArray<void (^)(void)> *news = nil;
  for (UICollisionBehavior *c in all) {
    if (![c isKindOfClass:[UICollisionBehavior class]]) continue;
    NSArray<SIMBody *> *walls = c.collisionMode & UICollisionBehaviorModeBoundaries ? [c wallsIn:bounds] : @[];
    NSMutableDictionary *now = [NSMutableDictionary new];
    NSUInteger count = c->_list.count;
    for (NSUInteger i = 0; i < count; i++) {
      SIMBody *a = [self bodyOf:c->_list[i]];
      if (a->fixed) [a place];
      double reach = a->radius;
      for (int k = 0; k < a->n; k++) reach = MAX(reach, Len(a->shape[k]));
      for (NSUInteger k = i + 1; k < count + walls.count; k++) {
        SIMBody *b = k < count ? [self bodyOf:c->_list[k]] : walls[k - count];
        if (k < count) {
          if (!(c.collisionMode & UICollisionBehaviorModeItems)) { k = count - 1; continue; }
          double far = b->radius;
          for (int q = 0; q < b->n; q++) far = MAX(far, Len(b->shape[q]));
          if (Len(Sub(a->at, b->at)) > reach + far) continue;
        }
        if (a->im + b->im == 0) continue;
        Touch t[2];
        int found = Meet(a, b, t);
        if (!found) continue;
        id key = k < count ? @[ @((uintptr_t)a), @((uintptr_t)b) ] : @[ @((uintptr_t)a), b->name ?: (id)NSNull.null ];
        if (!now[key]) now[key] = k < count ? @[ a->item, b->item ] : @[ a->item, b->name ?: (id)NSNull.null ];
        if (!c->_touching[key]) {
          CGPoint at = CGPointMake(t[0].at.x, t[0].at.y);
          id<UICollisionBehaviorDelegate> d = c.collisionDelegate;
          c->_touching[key] = now[key];
          if (!news) news = [NSMutableArray new];
          if (k < count) { if ([d respondsToSelector:@selector(collisionBehavior:beganContactForItem:withItem:atPoint:)]) [news addObject:^{ [d collisionBehavior:c beganContactForItem:a->item withItem:b->item atPoint:at]; }]; }
          else if ([d respondsToSelector:@selector(collisionBehavior:beganContactForItem:withBoundaryIdentifier:atPoint:)]) [news addObject:^{ [d collisionBehavior:c beganContactForItem:a->item withBoundaryIdentifier:b->name atPoint:at]; }];
        }
        for (int q = 0; q < found; q++) {
          if (n == room) list = realloc(list, (room = room ? room * 2 : 64) * sizeof(Contact));
          Contact *x = &list[n++];
          *x = (Contact){.a = a, .b = b, .n = t[q].n};
          x->ra = Sub(t[q].at, a->at); x->rb = Sub(t[q].at, b->at);
          V s = Mk(-x->n.y, x->n.x);
          double rn = Cross(x->ra, x->n), qn = Cross(x->rb, x->n), rt = Cross(x->ra, s), qt = Cross(x->rb, s);
          x->mn = 1 / (a->im + b->im + a->ii * rn * rn + b->ii * qn * qn);
          x->mt = 1 / (a->im + b->im + a->ii * rt * rt + b->ii * qt * qt);
          x->bias = 0.2 / h * MAX(0, t[q].depth - 0.2);
          double closing = -Dot(x->n, Sub(SpeedAt(b, x->rb), SpeedAt(a, x->ra)));
          BOOL wall = k >= count;
          x->bounce = closing > 40 ? closing * MIN(1, wall ? a->elasticity : MAX(a->elasticity, b->elasticity)) : 0;
          x->friction = wall ? a->friction : sqrt(a->friction * b->friction);
        }
      }
    }
    for (id key in c->_touching.allKeys) {
      if (now[key]) continue;
      NSArray *pair = c->_touching[key];
      id<UICollisionBehaviorDelegate> d = c.collisionDelegate;
      [c->_touching removeObjectForKey:key];
      if (!news) news = [NSMutableArray new];
      if ([key[1] isKindOfClass:[NSNumber class]] && [pair[1] conformsToProtocol:@protocol(UIDynamicItem)]) { if ([d respondsToSelector:@selector(collisionBehavior:endedContactForItem:withItem:)]) [news addObject:^{ [d collisionBehavior:c endedContactForItem:pair[0] withItem:pair[1]]; }]; }
      else if ([d respondsToSelector:@selector(collisionBehavior:endedContactForItem:withBoundaryIdentifier:)]) [news addObject:^{ [d collisionBehavior:c endedContactForItem:pair[0] withBoundaryIdentifier:pair[1] == NSNull.null ? nil : pair[1]]; }];
    }
  }
  for (int round = 0; round < 10; round++) {
    for (UIAttachmentBehavior *x in all) if ([x isKindOfClass:[UIAttachmentBehavior class]]) [self link:x step:h];
    for (size_t i = 0; i < n; i++) {
      Contact *x = &list[i];
      V s = Mk(-x->n.y, x->n.x), rel = Sub(SpeedAt(x->b, x->rb), SpeedAt(x->a, x->ra));
      double j = x->mn * (MAX(x->bias, x->bounce) - Dot(rel, x->n)), was = x->jn;
      x->jn = MAX(0, was + j); j = x->jn - was;
      Impulse(x->b, x->rb, Mul(x->n, j)); Impulse(x->a, x->ra, Mul(x->n, -j));
      rel = Sub(SpeedAt(x->b, x->rb), SpeedAt(x->a, x->ra));
      double t = -x->mt * Dot(rel, s), most = x->friction * x->jn;
      was = x->jt; x->jt = MAX(-most, MIN(most, was + t)); t = x->jt - was;
      Impulse(x->b, x->rb, Mul(s, t)); Impulse(x->a, x->ra, Mul(s, -t));
    }
  }
  for (SIMBody *b in bodies) if (!b->fixed) { b->at = Add(b->at, Mul(b->v, h)); b->angle += b->w * h; }
  for (void (^tell)(void) in news) tell();
}
@end
