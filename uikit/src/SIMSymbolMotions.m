#import "SIMSymbolMotions.h"
#if SIM_HAS_SYMBOLS
#include "simsymbols_simrender.h"

static const NSTimeInterval kSettled = 1000;  // long after anything has ended

@interface SIMSymbolMotion : NSObject {
@public
  SimSymbolEffect e;
  NSTimeInterval start, stop;  // negative before the first frame, and while it is on
  BOOL started, stopping;
  void (^done)(BOOL);
}
@end
@implementation SIMSymbolMotion
/// Stays as it is when it has arrived.
- (BOOL)holds { return !stopping && (e.kind == SIM_EFFECT_DISAPPEAR || e.kind == SIM_EFFECT_DRAW_OFF || e.kind == SIM_EFFECT_SCALE); }
- (void)tell:(BOOL)finished { void (^d)(BOOL) = done; done = nil; if (d) d(finished); }
@end

@implementation SIMSymbolMotions {
  NSMutableArray<SIMSymbolMotion *> *_all;
  CALayer *_layer;
  NSTimeInterval _now;
  UIImage *_old;
  NSTimeInterval _since;
  BOOL _replacing, _magic, _going;
  NSInteger _style;
  double _speed;
  void (^_replaced)(BOOL);
}
- (instancetype)init { if ((self = [super init])) { _all = [NSMutableArray new]; _layer = [CALayer layer]; _layer.simFollowsViews = YES; _layer.actions = @{@"bounds" : NSNull.null, @"position" : NSNull.null, @"contents" : NSNull.null}; _now = -1; } return self; }
- (void)dealloc { [_layer removeFromSuperlayer]; }
- (BOOL)moves { return _going; }
- (BOOL)empty { return !_all.count && !_replacing; }
- (BOOL)endless {
  for (SIMSymbolMotion *m in _all) if (!m.holds && !m->stopping && m->e.count == 0 && m->e.kind != SIM_EFFECT_APPEAR && m->e.kind != SIM_EFFECT_DRAW_ON) return YES;
  return NO;
}
- (void)drop:(SIMSymbolMotion *)m finished:(BOOL)f { [_all removeObjectIdenticalTo:m]; [m tell:f]; }

- (void)add:(NSInteger)kind numbers:(NSArray<NSNumber *> *)n animated:(BOOL)animated completion:(void (^)(BOOL))done {
  BOOL comes = kind == SIM_EFFECT_APPEAR || kind == SIM_EFFECT_DRAW_ON, goes = kind == SIM_EFFECT_DISAPPEAR || kind == SIM_EFFECT_DRAW_OFF;
  for (SIMSymbolMotion *m in [_all copy]) {
    BOOL shows = m->e.kind == SIM_EFFECT_APPEAR || m->e.kind == SIM_EFFECT_DRAW_ON || m->e.kind == SIM_EFFECT_DISAPPEAR || m->e.kind == SIM_EFFECT_DRAW_OFF;
    if (m->e.kind == kind || ((comes || goes) && shows)) [self drop:m finished:NO];
  }
  // Without animation only effects that hold a look have anything to show.
  if (!animated && !comes && !goes && kind != SIM_EFFECT_SCALE) { _going = YES; if (done) done(YES); return; }
  SIMSymbolMotion *m = [SIMSymbolMotion new];
  m->e = (SimSymbolEffect){.kind = (SimSymbolEffectKind)kind, .direction = n[0].intValue, .scope = n[1].intValue, .angle = n[2].doubleValue, .speed = n[3].doubleValue,
                           .count = n[4].intValue, .delay = n[5].doubleValue, .plain = n[6].boolValue, .cumulative = n[7].boolValue, .reverses = n[8].boolValue,
                           .hides_inactive = n[9].boolValue};
  m->done = [done copy];
  [_all addObject:m];
  _going = YES;
  // Shows from now on what it shows before its first frame.
  if (!animated) { m->started = YES; m->start = -kSettled; }
}
- (BOOL)remove:(NSInteger)kind animated:(BOOL)animated completion:(void (^)(BOOL))done {
  BOOL any = NO;
  for (SIMSymbolMotion *m in [_all copy]) {
    if ((kind >= 0 && m->e.kind != kind) || m->stopping) continue;
    if (!animated || !m->started) { [self drop:m finished:YES]; continue; }
    [m tell:YES];
    any = YES; _going = YES;
    m->stopping = YES; m->stop = _now;
    m->done = [done copy]; done = nil;
  }
  return any;
}
- (void)replace:(UIImage *)old style:(NSInteger)style magic:(BOOL)magic speed:(double)speed completion:(void (^)(BOOL))done {
  void (^before)(BOOL) = _replaced;
  _old = old; _style = style; _magic = magic; _speed = speed; _replaced = [done copy]; _since = -1; _replacing = YES; _going = YES;
  if (before) before(NO);
}

// Where the motion of an effect is now, on top of what `motions` has.
- (BOOL)apply:(SIMSymbolMotion *)m to:(const SimSymbol *)s colored:(BOOL)colored motions:(SimSymbolMotion *)motions {
  double t = m->started ? _now - m->start : 0, stop = m->stopping ? m->stop - m->start : -1;
  // In UIKit `drawOn` draws a symbol when it is added. In the library it holds back what it draws once it stops.
  if (m->e.kind == SIM_EFFECT_DRAW_ON) return sim_symbol_effect_at(s, colored, &m->e, kSettled + t, kSettled, motions);
  return sim_symbol_effect_at(s, colored, &m->e, t, stop, motions);
}
- (BOOL)runTo:(NSTimeInterval)now {
  _now = now;
  SimSymbol s;
  SrColor paints[3];
  if (!_image.symbolImage) { for (SIMSymbolMotion *m in [_all copy]) [self drop:m finished:NO]; return _going = NO; }
  BOOL colored = [_image simSymbol:&s paints:paints] > 1, moves = NO;
  SimSymbolMotion motions[SIM_SYMBOL_MOST_PIECES];
  for (SIMSymbolMotion *m in [_all copy]) {
    if (!m->started) { m->started = YES; m->start = now; }
    sim_symbol_rest(motions, SIM_SYMBOL_MOST_PIECES);
    if ([self apply:m to:&s colored:colored motions:motions]) { moves = YES; continue; }
    if (m.holds) [m tell:YES]; else [self drop:m finished:YES];
  }
  if (_replacing) {
    if (_since < 0) _since = now;
    SimSymbol old;
    SimSymbolMotion other[SIM_SYMBOL_MOST_PIECES];
    [_old simSymbol:&old paints:paints];
    if ([self replaceFrom:&old to:&s colored:colored old:other new:motions]) moves = YES;
    else {
      void (^done)(BOOL) = _replaced;
      _replaced = nil; _replacing = NO; _old = nil;
      if (done) done(YES);
      if (_replacing) moves = YES;  // it started another one
    }
  }
  return _going = moves || _going && [self startsSoon];
}
// A completion may have added something.
- (BOOL)startsSoon { for (SIMSymbolMotion *m in _all) if (!m->started) return YES; return NO; }
- (BOOL)replaceFrom:(SimSymbol *)old to:(SimSymbol *)s colored:(BOOL)colored old:(SimSymbolMotion *)a new:(SimSymbolMotion *)b {
  const char *names[2] = {_old.simSymbolName.UTF8String, _image.simSymbolName.UTF8String};
  return sim_symbol_replace_at(old, s, colored, _magic && names[0] && names[1] ? names : NULL, (SimSymbolReplaceStyle)_style, _speed, _since < 0 ? 0 : _now - _since, a, b);
}

static CGRect Placed(CGSize s, CGRect b, UIViewContentMode m) {
  double kx = 1, ky = 1;
  if (m == UIViewContentModeScaleToFill || m == UIViewContentModeRedraw) { kx = b.size.width / s.width; ky = b.size.height / s.height; }
  else if (m == UIViewContentModeScaleAspectFit) kx = ky = MIN(b.size.width / s.width, b.size.height / s.height);
  else if (m == UIViewContentModeScaleAspectFill) kx = ky = MAX(b.size.width / s.width, b.size.height / s.height);
  CGSize z = CGSizeMake(s.width * kx, s.height * ky);
  double x = (b.size.width - z.width) / 2, y = (b.size.height - z.height) / 2;
  if (m == UIViewContentModeLeft || m == UIViewContentModeTopLeft || m == UIViewContentModeBottomLeft) x = 0;
  if (m == UIViewContentModeRight || m == UIViewContentModeTopRight || m == UIViewContentModeBottomRight) x = b.size.width - z.width;
  if (m == UIViewContentModeTop || m == UIViewContentModeTopLeft || m == UIViewContentModeTopRight) y = 0;
  if (m == UIViewContentModeBottom || m == UIViewContentModeBottomLeft || m == UIViewContentModeBottomRight) y = b.size.height - z.height;
  return CGRectMake(b.origin.x + x, b.origin.y + y, z.width, z.height);
}
- (void)draw:(UIImage *)i symbol:(SimSymbol *)s paints:(SrColor *)paints count:(int)count motions:(SimSymbolMotion *)motions on:(SrContext *)c view:(UIImageView *)view {
  CGSize z = i.size;
  if (z.width <= 0 || z.height <= 0) return;
  CGRect r = Placed(z, view.bounds, view.contentMode);
  sr_context_save(c);
  sr_context_translate(c, r.origin.x, r.origin.y);
  sr_context_scale(c, r.size.width / z.width, r.size.height / z.height);
  if (_mirrored) { sr_context_translate(c, z.width, 0); sr_context_scale(c, -1, 1); }
  if (i.simSymbolName) sim_symbol_draw_moving(c, s, paints, count, motions);
  else if (motions[0].opacity > 0 && motions[0].drawn > 0) {
    // The square's motion around the middle of the app's symbol
    SimSymbolMotion m = motions[0];
    SimSymbolPoint p = sim_symbol_piece_middle(s, false, 0);
    double mx = m.a * p.x + m.c * p.y + m.x - p.x, my = m.b * p.x + m.d * p.y + m.y - p.y;
    sr_context_translate(c, z.width / 2 + mx, z.height / 2 + my);
    sr_context_concat(c, (SrAffine){m.a, m.b, m.c, m.d, 0, 0});
    sr_context_translate(c, -z.width / 2, -z.height / 2);
    sr_context_set_alpha(c, m.opacity);
    UIImage *painted = i.renderingMode == UIImageRenderingModeAlwaysOriginal || !_tint ? i : [i imageWithTintColor:_tint];
    sr_context_draw_image(c, painted.simUpright, (SrRect){{0, 0}, {z.width, z.height}});
  }
  sr_context_restore(c);
}
- (BOOL)drawIn:(UIImageView *)view {
  if (!_image.symbolImage) { sr_layer_set_picture(_layer.srLayer, NULL); return NO; }
  CGRect b = view.bounds;
  if (_layer.superlayer != view.layer) [view.layer insertSublayer:_layer atIndex:0];
  // Symbols grow and move beyond their view, and a layer shows a picture only within its bounds.
  double room = ceil(MAX(MAX(b.size.width, b.size.height), MAX(_image.size.width, _image.size.height)) / 2);
  _layer.frame = CGRectInset(b, -room, -room);
  SimSymbol s, old;
  SrColor paints[3], before[3];
  int count = [_image simSymbol:&s paints:paints], olds = 0;
  SrColor tint = SIMColor([_tint ?: UIColor.labelColor resolvedColorWithTraitCollection:view.traitCollection].CGColor);
  SimSymbolMotion motions[SIM_SYMBOL_MOST_PIECES], other[SIM_SYMBOL_MOST_PIECES];
  sim_symbol_rest(motions, SIM_SYMBOL_MOST_PIECES);
  if (!count) { count = 1; paints[0] = tint; }
  if (_replacing) {
    olds = [_old simSymbol:&old paints:before];
    if (!olds) { olds = 1; before[0] = tint; }
    [self replaceFrom:&old to:&s colored:count > 1 old:other new:motions];
  }
  for (SIMSymbolMotion *m in _all) {
    [self apply:m to:&s colored:count > 1 motions:motions];
    if (_replacing) [self apply:m to:&old colored:count > 1 motions:other];
  }
  SrContext *c = sr_context_create_recording((SrSize){b.size.width + 2 * room, b.size.height + 2 * room});
  sr_context_translate(c, room - b.origin.x, room - b.origin.y);
  if (_replacing) [self draw:_old symbol:&old paints:before count:count > 1 ? olds : 1 motions:other on:c view:view];
  [self draw:_image symbol:&s paints:paints count:count motions:motions on:c view:view];
  SrPicture *p = sr_context_finish_recording(c);
  sr_layer_set_picture(_layer.srLayer, p);
  sr_release(p); sr_release(c);
  return YES;
}
@end
#else
@implementation SIMSymbolMotions
- (void)add:(NSInteger)kind numbers:(NSArray<NSNumber *> *)numbers animated:(BOOL)animated completion:(void (^)(BOOL))done { if (done) done(NO); }
- (BOOL)remove:(NSInteger)kind animated:(BOOL)animated completion:(void (^)(BOOL))done { return NO; }
- (void)replace:(UIImage *)old style:(NSInteger)style magic:(BOOL)magic speed:(double)speed completion:(void (^)(BOOL))done { if (done) done(YES); }
- (BOOL)runTo:(NSTimeInterval)now { return NO; }
- (BOOL)drawIn:(UIImageView *)view { return NO; }
- (BOOL)empty { return YES; }
@end
#endif
