#import "UIKitPrivate.h"
#import "CALayerPrivate.h"

CAEmitterLayerEmitterShape const kCAEmitterLayerPoint = @"point", kCAEmitterLayerLine = @"line", kCAEmitterLayerRectangle = @"rectangle", kCAEmitterLayerCuboid = @"cuboid", kCAEmitterLayerCircle = @"circle", kCAEmitterLayerSphere = @"sphere";
CAEmitterLayerEmitterMode const kCAEmitterLayerPoints = @"points", kCAEmitterLayerOutline = @"outline", kCAEmitterLayerSurface = @"surface", kCAEmitterLayerVolume = @"volume";
CAEmitterLayerRenderMode const kCAEmitterLayerUnordered = @"unordered", kCAEmitterLayerOldestFirst = @"oldestFirst", kCAEmitterLayerOldestLast = @"oldestLast", kCAEmitterLayerBackToFront = @"backToFront", kCAEmitterLayerAdditive = @"additive";
static const NSUInteger kMostParticles = 2000;

@implementation CAEmitterCell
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
  c.color = _color; c.contentsRect = _contentsRect;
  return c;
}
@end

@interface SIMParticle : NSObject {
 @public
  CAEmitterCell *_cell;
  CALayer *_layer;
  double _born, _life, _x, _y, _vx, _vy, _scale, _spin, _color[4];
}
@end
@implementation SIMParticle
@end

@implementation CAEmitterLayer {
  NSMutableArray<SIMParticle *> *_particles;
  NSMutableArray<CALayer *> *_spare;
  NSMapTable<CAEmitterCell *, NSNumber *> *_owed;  // births due but not yet whole
  double _last;
  uint64_t _random;
}
- (instancetype)init {
  if ((self = [super init])) {
    _birthRate = _lifetime = _velocity = _scale = _spin = 1;
    _emitterShape = kCAEmitterLayerPoint; _emitterMode = kCAEmitterLayerVolume; _renderMode = kCAEmitterLayerUnordered;
    _particles = [NSMutableArray new]; _spare = [NSMutableArray new]; _owed = [NSMapTable strongToStrongObjectsMapTable];
    _random = 0x9E3779B97F4A7C15;
  }
  return self;
}
- (void)setSeed:(unsigned)s { _seed = s; _random = 0x9E3779B97F4A7C15 ^ s; }
- (double)any { _random ^= _random << 13; _random ^= _random >> 7; _random ^= _random << 17; return (double)(_random >> 11) / 9007199254740992.0; }
- (double)spread:(double)range { return ([self any] - 0.5) * range; }
- (void)simDisplayTree {
  [super simDisplayTree];
  if ((_emitterCells.count && _birthRate > 0) || _particles.count) SIMAddFrameClient((id<SIMFrameClient>)self);
}
- (BOOL)simNeverSettles { return YES; }
- (CGPoint)somewhere {
  double x = 0, y = 0, w = _emitterSize.width, h = _emitterSize.height;
  BOOL edge = [_emitterMode isEqual:kCAEmitterLayerOutline] || [_emitterMode isEqual:kCAEmitterLayerSurface], corner = [_emitterMode isEqual:kCAEmitterLayerPoints];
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
- (void)bear:(CAEmitterCell *)c at:(double)now {
  if (_particles.count >= kMostParticles) return;
  SIMParticle *p = [SIMParticle new];
  p->_cell = c; p->_born = now;
  p->_life = MAX(0, c.lifetime + [self spread:2 * c.lifetimeRange]) * _lifetime;
  if (p->_life <= 0) return;
  CGPoint at = [self somewhere];
  double angle = c.emissionLongitude + [self spread:2 * c.emissionRange], v = (c.velocity + [self spread:2 * c.velocityRange]) * _velocity;
  p->_x = at.x; p->_y = at.y; p->_vx = v * cos(angle) * cos(c.emissionLatitude); p->_vy = v * sin(angle) * cos(c.emissionLatitude);
  p->_scale = (c.scale + [self spread:2 * c.scaleRange]) * _scale;
  p->_spin = (c.spin + [self spread:2 * c.spinRange]) * _spin;
  const CGFloat *k = c.color ? CGColorGetComponents(c.color) : NULL;
  double range[4] = {c.redRange, c.greenRange, c.blueRange, c.alphaRange};
  for (int i = 0; i < 4; i++) p->_color[i] = (k ? k[i] : 1) + [self spread:2 * range[i]];
  CALayer *l = _spare.lastObject ?: [CALayer layer];
  [_spare removeLastObject];
  l.simFollowsViews = YES;  // no animations of its own
  l.contents = c.contents;
  CGImageRef image = (__bridge CGImageRef)c.contents;
  CGRect part = c.contentsRect;
  if (image) l.bounds = CGRectMake(0, 0, CGImageGetWidth(image) * part.size.width / MAX(c.contentsScale, 0.01), CGImageGetHeight(image) * part.size.height / MAX(c.contentsScale, 0.01));
  [l simSet:SR_CONTENTS_RECT values:(double[]){part.origin.x, part.origin.y, part.size.width, part.size.height} count:4];
  [l simSet:SR_BLEND_MODE number:[_renderMode isEqual:kCAEmitterLayerAdditive] ? SR_BLEND_PLUS_LIGHTER : SR_BLEND_NORMAL];
  p->_layer = l;
  [_particles addObject:p];
  if ([_renderMode isEqual:kCAEmitterLayerOldestLast]) [self insertSublayer:l atIndex:0]; else [self addSublayer:l];
}
- (void)place:(SIMParticle *)p at:(double)now {
  CAEmitterCell *c = p->_cell;
  double t = now - p->_born, speed[4] = {c.redSpeed, c.greenSpeed, c.blueSpeed, c.alphaSpeed}, k[4];
  for (int i = 0; i < 4; i++) k[i] = MAX(0, MIN(1, p->_color[i] + speed[i] * t));
  CALayer *l = p->_layer;
  l.position = CGPointMake(p->_x + p->_vx * t + c.xAcceleration * t * t / 2, p->_y + p->_vy * t + c.yAcceleration * t * t / 2);
  l.affineTransform = CGAffineTransformScale(CGAffineTransformMakeRotation(p->_spin * t), MAX(0, p->_scale + c.scaleSpeed * t), MAX(0, p->_scale + c.scaleSpeed * t));
  // The colour multiplies the picture.
  l.opacity = (float)k[3];
  if (k[0] < 1 || k[1] < 1 || k[2] < 1) [l simSet:SR_COLOR_MATRIX values:(double[]){k[0], 0, 0, 0, 0, 0, k[1], 0, 0, 0, 0, 0, k[2], 0, 0, 0, 0, 0, 1, 0} count:20];
  else [l simSet:SR_COLOR_MATRIX values:(double[]){1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0} count:20];
}
- (BOOL)simFrameAtTime:(NSTimeInterval)now {
  [SIMAnimationState push:nil];
  double dt = _last ? MIN(0.1, now - _last) : 1.0 / 60;
  _last = now;
  for (NSUInteger i = _particles.count; i-- > 0;) {
    SIMParticle *p = _particles[i];
    if (now - p->_born < p->_life) continue;
    [p->_layer removeFromSuperlayer];
    [_spare addObject:p->_layer];
    [_particles removeObjectAtIndex:i];
  }
  BOOL shown = self.simOnScreen;
  if (shown) for (CAEmitterCell *c in _emitterCells) {
    if (!c.enabled || c.birthRate * _birthRate <= 0) continue;
    double owed = [[_owed objectForKey:c] doubleValue] + c.birthRate * _birthRate * dt;
    for (int n = 0; owed >= 1; owed--, n++) [self bear:c at:now - dt * MIN(1, (owed - 1) / MAX(c.birthRate * _birthRate * dt, 1e-9))];
    [_owed setObject:@(owed) forKey:c];
  }
  for (SIMParticle *p in _particles) [self place:p at:now];
  [SIMAnimationState pop];
  BOOL more = shown && (_particles.count || (_emitterCells.count && _birthRate > 0));
  if (!more) _last = 0;
  return more;
}
@end
