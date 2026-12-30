#import "UIKitPrivate.h"
#import "CALayerPrivate.h"

CAEmitterLayerEmitterShape const kCAEmitterLayerPoint = @"point", kCAEmitterLayerLine = @"line", kCAEmitterLayerRectangle = @"rectangle", kCAEmitterLayerCuboid = @"cuboid", kCAEmitterLayerCircle = @"circle", kCAEmitterLayerSphere = @"sphere";
CAEmitterLayerEmitterMode const kCAEmitterLayerPoints = @"points", kCAEmitterLayerOutline = @"outline", kCAEmitterLayerSurface = @"surface", kCAEmitterLayerVolume = @"volume";
CAEmitterLayerRenderMode const kCAEmitterLayerUnordered = @"unordered", kCAEmitterLayerOldestFirst = @"oldestFirst", kCAEmitterLayerOldestLast = @"oldestLast", kCAEmitterLayerBackToFront = @"backToFront", kCAEmitterLayerAdditive = @"additive";
static const NSUInteger kMostParticles = 20000;

@implementation CAEmitterCell { NSMutableDictionary *_extra; }
@synthesize beginTime = _beginTime, duration = _duration, speed = _speed, timeOffset = _timeOffset, repeatCount = _repeatCount, repeatDuration = _repeatDuration, autoreverses = _autoreverses, fillMode = _fillMode;
+ (instancetype)emitterCell { return [self new]; }
- (instancetype)init {
  if ((self = [super init])) {
    _enabled = YES; _scale = _contentsScale = 1; _speed = 1; _duration = INFINITY; _contentsRect = CGRectMake(0, 0, 1, 1);
    _fillMode = kCAFillModeRemoved; _color = CGColorCreateSRGB(1, 1, 1, 1);
  }
  return self;
}
- (void)dealloc { CGColorRelease(_color); }
- (void)setColor:(CGColorRef)c { CGColorRetain(c); CGColorRelease(_color); _color = c; }
- (id)copyWithZone:(NSZone *)z {
  CAEmitterCell *c = [[self class] new];
  for (NSString *k in @[@"name", @"enabled", @"birthRate", @"lifetime", @"lifetimeRange", @"emissionLatitude", @"emissionLongitude", @"emissionRange", @"velocity", @"velocityRange", @"xAcceleration", @"yAcceleration", @"zAcceleration",
                        @"scale", @"scaleRange", @"scaleSpeed", @"spin", @"spinRange", @"redRange", @"greenRange", @"blueRange", @"alphaRange", @"redSpeed", @"greenSpeed", @"blueSpeed", @"alphaSpeed", @"contents", @"contentsScale", @"emitterCells",
                        @"beginTime", @"duration", @"speed", @"timeOffset", @"repeatCount", @"repeatDuration", @"autoreverses", @"fillMode"]) [c setValue:[self valueForKey:k] forKey:k];
  c.color = _color; c.contentsRect = _contentsRect; c->_extra = [_extra mutableCopy];
  return c;
}
// Like a layer, a cell keeps values under any name.
- (id)valueForUndefinedKey:(NSString *)k { return _extra[k]; }
- (void)setValue:(id)v forUndefinedKey:(NSString *)k { if (!_extra) _extra = [NSMutableDictionary new]; [_extra setValue:v forKey:k]; }
@end

// Changes particles while they live. Apps make them by name, since no header has them. Known here: values and colours over a life, and
// points that pull particles in or push them away. Others are kept without effect.
@interface CAEmitterBehavior : NSObject <NSCopying>
+ (instancetype)behaviorWithType:(NSString *)t;
- (instancetype)initWithType:(NSString *)t;
@property(nonatomic, readonly) NSString *type;
@property(nonatomic, copy) NSString *name;
@property(nonatomic, getter=isEnabled) BOOL enabled;
@end
@implementation CAEmitterBehavior { NSMutableDictionary *_inputs; }
+ (instancetype)behaviorWithType:(NSString *)t { return [[self alloc] initWithType:t]; }
- (instancetype)initWithType:(NSString *)t { if ((self = [super init])) { _type = [t copy]; _enabled = YES; _inputs = [NSMutableDictionary new]; } return self; }
- (id)valueForUndefinedKey:(NSString *)k { return _inputs[k]; }
- (void)setValue:(id)v forUndefinedKey:(NSString *)k { [_inputs setValue:v forKey:k]; }
- (id)copyWithZone:(NSZone *)z { CAEmitterBehavior *b = [[[self class] alloc] initWithType:_type]; b.name = _name; b.enabled = _enabled; [b->_inputs setDictionary:_inputs]; return b; }
@end

typedef struct { NSUInteger cell; double born, life, x, y, vx, vy, scale, spin, color[4]; } Particle;
// A behaviour's numbers, read once a frame
typedef struct { int kind, count; BOOL additive; int part; double at[16], values[16][4], x, y, radius, falloff, stiffness; } Rule;
enum { kValue, kColour, kPull };
static double Number(id v, double otherwise) { return [v respondsToSelector:@selector(doubleValue)] ? [v doubleValue] : otherwise; }
static double Mixed(const Rule *r, int part, double t) {
  if (t <= r->at[0]) return r->values[0][part];
  for (int i = 1; i < r->count; i++) if (t < r->at[i]) { const double k = (t - r->at[i - 1]) / MAX(r->at[i] - r->at[i - 1], 1e-9); return r->values[i - 1][part] * (1 - k) + r->values[i][part] * k; }
  return r->values[r->count - 1][part];
}

@implementation CAEmitterLayer {
  Particle *_all;
  NSUInteger _count, _room;
  NSMutableArray<CAEmitterCell *> *_known;  // cells that particles come from, by their number
  NSMutableDictionary<NSString *, NSValue *> *_coloured;  // pictures times a colour
  NSMapTable<CAEmitterCell *, NSNumber *> *_owed;  // births due but not yet whole
  CALayer *_drawn;
  NSArray *_behaviors, *_rects;
  double _last;
  uint64_t _random;
}
- (instancetype)init {
  if ((self = [super init])) {
    _birthRate = _lifetime = _velocity = _scale = _spin = 1;
    _emitterShape = kCAEmitterLayerPoint; _emitterMode = kCAEmitterLayerVolume; _renderMode = kCAEmitterLayerUnordered;
    _known = [NSMutableArray new]; _coloured = [NSMutableDictionary new]; _owed = [NSMapTable strongToStrongObjectsMapTable];
    _random = 0x9E3779B97F4A7C15;
  }
  return self;
}
- (void)simForgetPictures { for (NSValue *v in _coloured.allValues) sr_release(v.pointerValue); [_coloured removeAllObjects]; }
- (void)dealloc { [self simForgetPictures]; free(_all); }
- (void)setSeed:(unsigned)s { _seed = s; _random = 0x9E3779B97F4A7C15 ^ s; }
- (void)setEmitterBehaviors:(NSArray *)b { _behaviors = [[NSArray alloc] initWithArray:b copyItems:YES]; }
- (NSArray *)emitterBehaviors { return _behaviors; }
- (void)setEmitterRects:(NSArray *)r { _rects = [r copy]; }
- (NSArray *)emitterRects { return _rects; }
- (NSUInteger)simParticleCount { return _count; }
// "emitterCells.name.birthRate" and "emitterBehaviors.name.radius"
- (id)simNamed:(NSString *)path rest:(NSString **)rest {
  NSArray *parts = [path componentsSeparatedByString:@"."];
  if (parts.count < 3) return nil;
  NSArray *of = [parts[0] isEqual:@"emitterCells"] ? _emitterCells : [parts[0] isEqual:@"emitterBehaviors"] ? _behaviors : nil;
  for (id x in of) if ([[x name] isEqual:parts[1]]) { *rest = [[parts subarrayWithRange:NSMakeRange(2, parts.count - 2)] componentsJoinedByString:@"."]; return x; }
  return nil;
}
- (void)setValue:(id)v forKeyPath:(NSString *)p { NSString *rest; id x = [self simNamed:p rest:&rest]; if (x) [x setValue:v forKeyPath:rest]; else [super setValue:v forKeyPath:p]; }
- (id)valueForKeyPath:(NSString *)p { NSString *rest; id x = [self simNamed:p rest:&rest]; return x ? [x valueForKeyPath:rest] : [super valueForKeyPath:p]; }
- (double)any { _random ^= _random << 13; _random ^= _random >> 7; _random ^= _random << 17; return (double)(_random >> 11) / 9007199254740992.0; }
- (double)spread:(double)range { return ([self any] - 0.5) * range; }
- (void)simDisplayTree {
  [super simDisplayTree];
  if ((_emitterCells.count && _birthRate > 0) || _count) SIMAddFrameClient((id<SIMFrameClient>)self);
}
- (BOOL)simNeverSettles { return YES; }
- (CGPoint)somewhere {
  double x = 0, y = 0, w = _emitterSize.width, h = _emitterSize.height;
  BOOL edge = [_emitterMode isEqual:kCAEmitterLayerOutline] || [_emitterMode isEqual:kCAEmitterLayerSurface], corner = [_emitterMode isEqual:kCAEmitterLayerPoints];
  if ([_emitterShape isEqual:@"rectangles"] && _rects.count) {  // larger ones get more
    double area = 0;
    for (NSValue *v in _rects) area += v.CGRectValue.size.width * v.CGRectValue.size.height;
    double at = [self any] * area;
    for (NSValue *v in _rects) {
      const CGRect r = v.CGRectValue;
      if ((at -= r.size.width * r.size.height) <= 0 || v == _rects.lastObject) return CGPointMake(r.origin.x + [self any] * r.size.width, r.origin.y + [self any] * r.size.height);
    }
  }
  if ([_emitterShape isEqual:kCAEmitterLayerLine]) x = corner ? ([self any] < 0.5 ? -w / 2 : w / 2) : [self spread:w];
  else if ([_emitterShape isEqual:kCAEmitterLayerRectangle] || [_emitterShape isEqual:kCAEmitterLayerCuboid]) {
    x = [self spread:w]; y = [self spread:h];
    if (corner) { x = copysign(w / 2, x); y = copysign(h / 2, y); }
    else if (edge) { if ([self any] * (w + h) < w) y = copysign(h / 2, y); else x = copysign(w / 2, x); }
  } else if ([_emitterShape isEqual:kCAEmitterLayerCircle] || [_emitterShape isEqual:kCAEmitterLayerSphere]) {
    double a = [self any] * 2 * M_PI, r = w * (corner || edge ? 1 : sqrt([self any]));  // the width is the radius
    x = r * cos(a); y = r * sin(a);
  }
  return CGPointMake(_emitterPosition.x + x, _emitterPosition.y + y);
}
// The way that a longitude of 0 points. From a point it is to the right. From a line it is away from it, so up, and .pi is down: snow and confetti
// that fall from the upper edge of a view are written like that. From the rim of a circle it is outwards, as in bursts around a button.
- (double)directionAt:(CGPoint)at {
  if ([_emitterShape isEqual:kCAEmitterLayerLine]) return -M_PI_2;
  const BOOL rim = [_emitterMode isEqual:kCAEmitterLayerOutline] || [_emitterMode isEqual:kCAEmitterLayerSurface], round = [_emitterShape isEqual:kCAEmitterLayerCircle] || [_emitterShape isEqual:kCAEmitterLayerSphere];
  return rim && round && _emitterSize.width > 0 ? atan2(at.y - _emitterPosition.y, at.x - _emitterPosition.x) : 0;
}
- (void)bear:(CAEmitterCell *)c number:(NSUInteger)number at:(double)now {
  if (_count >= kMostParticles) return;
  Particle p = {.cell = number, .born = now};
  p.life = MAX(0, c.lifetime + [self spread:2 * c.lifetimeRange]) * _lifetime;
  if (p.life <= 0) return;
  CGPoint at = [self somewhere];
  double angle = [self directionAt:at] + c.emissionLongitude + [self spread:2 * c.emissionRange], v = (c.velocity + [self spread:2 * c.velocityRange]) * _velocity;
  p.x = at.x; p.y = at.y; p.vx = v * cos(angle) * cos(c.emissionLatitude); p.vy = v * sin(angle) * cos(c.emissionLatitude);
  p.scale = (c.scale + [self spread:2 * c.scaleRange]) * _scale;
  p.spin = (c.spin + [self spread:2 * c.spinRange]) * _spin;
  const CGFloat *k = c.color ? CGColorGetComponents(c.color) : NULL;
  const size_t parts = c.color ? CGColorGetNumberOfComponents(c.color) : 0;
  const double own[4] = {k ? k[0] : 1, k ? k[parts > 2 ? 1 : 0] : 1, k ? k[parts > 2 ? 2 : 0] : 1, k ? k[parts - 1] : 1}, range[4] = {c.redRange, c.greenRange, c.blueRange, c.alphaRange};
  for (int i = 0; i < 4; i++) p.color[i] = own[i] + [self spread:2 * range[i]];
  if (_count == _room) { _room = MAX(64, 2 * _room); _all = realloc(_all, _room * sizeof *_all); }
  _all[_count++] = p;
}
// The cell's picture times a colour, in 32 steps for each part
- (SrImage *)picture:(CAEmitterCell *)c number:(NSUInteger)number color:(const double *)k {
  CGImageRef image = (__bridge CGImageRef)c.contents;
  if (![c.contents isKindOfClass:[SIMCGImage class]]) return NULL;
  int r = (int)lround(k[0] * 31), g = (int)lround(k[1] * 31), b = (int)lround(k[2] * 31);
  if (r == 31 && g == 31 && b == 31) return SIMImage(image);
  NSValue *made = _coloured[[NSString stringWithFormat:@"%p %d %d %d", image, r, g, b]];
  // With very many colors the rest is made in 9 steps, so that no more than 729 are added for a picture.
  if (!made && _coloured.count > 512) r = MIN(31, (r + 2) / 4 * 4), g = MIN(31, (g + 2) / 4 * 4), b = MIN(31, (b + 2) / 4 * 4);
  NSString *key = [NSString stringWithFormat:@"%p %d %d %d", image, r, g, b];
  if (!made) made = _coloured[key];
  if (!made) {
    const int w = (int)CGImageGetWidth(image), h = (int)CGImageGetHeight(image);
    NSMutableData *px = [NSMutableData dataWithLength:(NSUInteger)w * h * 4];
    uint8_t *q = px.mutableBytes;
    if (!sr_image_read_rgba(SIMImage(image), q, w * 4, true)) return SIMImage(image);
    for (int i = 0; i < w * h; i++, q += 4) { q[0] = (uint8_t)(q[0] * r / 31); q[1] = (uint8_t)(q[1] * g / 31); q[2] = (uint8_t)(q[2] * b / 31); }
    made = _coloured[key] = [NSValue valueWithPointer:sr_image_create_rgba(px.bytes, w, h, w * 4, true, 1)];
  }
  return made.pointerValue;
}
- (int)rules:(Rule *)out most:(int)most {
  int n = 0;
  for (CAEmitterBehavior *b in _behaviors) {
    if (n == most || ![b isKindOfClass:[CAEmitterBehavior class]] || !b.enabled) continue;
    Rule r = {.kind = -1, .additive = [[b valueForKey:@"additive"] boolValue]};
    if ([b.type isEqual:@"valueOverLife"] || [b.type isEqual:@"colorOverLife"]) {
      const BOOL colour = [b.type isEqual:@"colorOverLife"];
      NSArray *v = [b valueForKey:colour ? @"colors" : @"values"], *at = [b valueForKey:@"locations"];
      const NSUInteger part = [@[@"color.red", @"color.green", @"color.blue", @"color.alpha", @"scale"] indexOfObject:[b valueForKey:@"keyPath"] ?: @""];
      if (!v.count || (!colour && part == NSNotFound)) continue;
      r.kind = colour ? kColour : kValue; r.part = (int)part; r.count = (int)MIN(v.count, 16);
      for (int i = 0; i < r.count; i++) {
        r.at[i] = i < (int)at.count ? Number(at[i], 0) : r.count > 1 ? (double)i / (r.count - 1) : 0;
        if (!colour) { r.values[i][0] = Number(v[i], 0); continue; }
        const SrColor k = SIMColor([v[i] isKindOfClass:[UIColor class]] ? [(UIColor *)v[i] CGColor] : (__bridge CGColorRef)v[i]);
        r.values[i][0] = k.r; r.values[i][1] = k.g; r.values[i][2] = k.b; r.values[i][3] = k.a;
      }
    } else if ([b.type isEqual:@"simpleAttractor"] || [b.type isEqual:@"attractor"]) {
      NSValue *p = [b valueForKey:@"position"];
      r.kind = kPull; r.stiffness = Number([b valueForKey:@"stiffness"], 0); r.radius = Number([b valueForKey:@"radius"], 0); r.falloff = Number([b valueForKey:@"falloff"], 0);
      if ([p isKindOfClass:[NSValue class]]) { r.x = p.CGPointValue.x; r.y = p.CGPointValue.y; }
      if (!r.stiffness) continue;
    } else continue;
    out[n++] = r;
  }
  return n;
}
- (void)drawAt:(double)now after:(double)dt {
  Rule rules[8];
  const int n = [self rules:rules most:8];
  const NSUInteger cells = _known.count;
  struct { double speed[4], grow, w, h, ax, ay; CGRect part; } look[cells + 1];
  for (NSUInteger i = 0; i < cells; i++) {
    CAEmitterCell *c = _known[i];
    CGImageRef image = (__bridge CGImageRef)c.contents;
    if (![c.contents isKindOfClass:[SIMCGImage class]]) image = NULL;
    look[i] = (typeof(look[0])){{c.redSpeed, c.greenSpeed, c.blueSpeed, c.alphaSpeed}, c.scaleSpeed, image ? CGImageGetWidth(image) / MAX(c.contentsScale, 0.01) : 0, image ? CGImageGetHeight(image) / MAX(c.contentsScale, 0.01) : 0, c.xAcceleration, c.yAcceleration, c.contentsRect};
  }
  double left = INFINITY, top = INFINITY, right = -INFINITY, bottom = -INFINITY;
  for (NSUInteger i = 0; i < _count; i++) {
    Particle *p = &_all[i];
    const double step = MIN(dt, now - p->born);
    p->vx += look[p->cell].ax * step; p->vy += look[p->cell].ay * step;
    for (int k = 0; k < n; k++) if (rules[k].kind == kPull) {
      const double dx = rules[k].x - p->x, dy = rules[k].y - p->y, far = hypot(dx, dy);
      if (far < 0.01 || (rules[k].radius > 0 && far > rules[k].radius)) continue;
      // Full at the point, and changed by the falloff out to the radius
      const double pull = rules[k].stiffness * MAX(0, rules[k].radius > 0 ? 1 - far / rules[k].radius : 1) * (rules[k].falloff < 0 ? -1 : 1);
      p->vx += dx * pull * step; p->vy += dy * pull * step;
    }
    p->x += p->vx * step; p->y += p->vy * step;
    const double reach = hypot(look[p->cell].w, look[p->cell].h) * MAX(0, fabs(p->scale) + fabs(look[p->cell].grow) * p->life) * 2 + 1;
    left = MIN(left, p->x - reach); top = MIN(top, p->y - reach); right = MAX(right, p->x + reach); bottom = MAX(bottom, p->y + reach);
  }
  if (!_drawn) { _drawn = [CALayer layer]; _drawn.simFollowsViews = YES; }
  if (_drawn.superlayer != self) [self addSublayer:_drawn];
  if (!_count) { sr_layer_set_picture(_drawn.srLayer, NULL); return; }
  _drawn.frame = CGRectMake(floor(left), floor(top), ceil(right) - floor(left), ceil(bottom) - floor(top));
  const BOOL adds = [_renderMode isEqual:kCAEmitterLayerAdditive], newestFirst = [_renderMode isEqual:kCAEmitterLayerOldestLast];
  [_drawn simSet:SR_BLEND_MODE number:adds ? SR_BLEND_PLUS_LIGHTER : SR_BLEND_NORMAL];
  SrContext *g = sr_context_create_recording_rect(sr_rect(0, 0, _drawn.bounds.size.width, _drawn.bounds.size.height));
  if (adds) sr_context_set_blend_mode(g, SR_BLEND_PLUS_LIGHTER);
  for (NSUInteger j = 0; j < _count; j++) {
    const Particle *p = &_all[newestFirst ? _count - 1 - j : j];
    const typeof(look[0]) *c = &look[p->cell];
    const double t = now - p->born, life = MIN(1, t / p->life);
    double k[4], scale = p->scale + c->grow * t;
    for (int i = 0; i < 4; i++) k[i] = p->color[i] + c->speed[i] * t;
    for (int i = 0; i < n; i++) {
      const Rule *r = &rules[i];
      if (r->kind == kColour) for (int q = 0; q < 4; q++) k[q] = r->additive ? k[q] + Mixed(r, q, life) : k[q] * Mixed(r, q, life);
      else if (r->kind == kValue) { double *to = r->part == 4 ? &scale : &k[r->part]; *to = r->additive ? *to + Mixed(r, 0, life) : Mixed(r, 0, life); }
    }
    for (int i = 0; i < 4; i++) k[i] = MAX(0, MIN(1, k[i]));
    if (k[3] < 1 / 255.0 || scale <= 0 || c->w <= 0) continue;
    SrImage *image = [self picture:_known[p->cell] number:p->cell color:k];
    if (!image) continue;
    const double turn = p->spin * t, w = c->w * c->part.size.width * scale, h = c->h * c->part.size.height * scale;
    const BOOL whole = CGRectEqualToRect(c->part, CGRectMake(0, 0, 1, 1));
    sr_context_save(g);
    sr_context_set_alpha(g, k[3]);
    sr_context_translate(g, p->x - floor(left), p->y - floor(top));
    if (turn) sr_context_rotate(g, turn);
    if (whole) sr_context_draw_image(g, image, sr_rect(-w / 2, -h / 2, w, h));
    else {
      sr_context_clip_rect(g, sr_rect(-w / 2, -h / 2, w, h));
      sr_context_draw_image(g, image, sr_rect(-w / 2 - c->part.origin.x * c->w * scale, -h / 2 - c->part.origin.y * c->h * scale, c->w * scale, c->h * scale));
    }
    sr_context_restore(g);
  }
  SrPicture *picture = sr_context_finish_recording(g);
  sr_layer_set_picture(_drawn.srLayer, picture);
  sr_release(picture); sr_release(g);
}
- (BOOL)simFrameAtTime:(NSTimeInterval)now {
  [SIMAnimationState push:nil];
  double dt = _last ? MIN(0.1, now - _last) : 1.0 / 60;
  _last = now;
  NSUInteger kept = 0;
  for (NSUInteger i = 0; i < _count; i++) if (now - _all[i].born < _all[i].life) _all[kept++] = _all[i];
  _count = kept;
  if (!_count) { [_known removeAllObjects]; [self simForgetPictures]; }
  BOOL shown = self.simOnScreen;
  if (shown) for (CAEmitterCell *c in _emitterCells) {
    if (!c.enabled || c.birthRate * _birthRate <= 0) continue;
    NSUInteger number = [_known indexOfObjectIdenticalTo:c];
    if (number == NSNotFound) { number = _known.count; [_known addObject:c]; }
    double owed = [[_owed objectForKey:c] doubleValue] + c.birthRate * _birthRate * dt;
    for (; owed >= 1; owed--) [self bear:c number:number at:now - dt * MIN(1, (owed - 1) / MAX(c.birthRate * _birthRate * dt, 1e-9))];
    [_owed setObject:@(owed) forKey:c];
  }
  [self drawAt:now after:dt];
  [SIMAnimationState pop];
  BOOL more = shown && (_count || (_emitterCells.count && _birthRate > 0));
  if (!more) _last = 0;
  return more;
}
@end
