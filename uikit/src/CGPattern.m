// Patterns and layers: drawings that are used again and again.
#import <UIKit/UIKit.h>
#import "SIMBridge.h"

@interface SIMCGPattern : NSObject { @public void *_info; CGPatternCallbacks _calls; CGRect _bounds; CGAffineTransform _matrix; CGFloat _dx, _dy; bool _colored; }
@end
@implementation SIMCGPattern
SIM_TYPE_ID(SIMTypePattern)
- (void)dealloc { if (_calls.releaseInfo) _calls.releaseInfo(_info); }
@end
static SIMCGPattern *Pattern(CGPatternRef p) { return (__bridge SIMCGPattern *)(void *)p; }
unsigned long CGPatternGetTypeID(void) { return SIMTypePattern; }
CGPatternRef CGPatternCreate(void *info, CGRect bounds, CGAffineTransform m, CGFloat dx, CGFloat dy, CGPatternTiling tiling, bool colored, const CGPatternCallbacks *calls) {
  bounds = CGRectStandardize(bounds);
  dx = fabs(dx) > 0 ? fabs(dx) : bounds.size.width; dy = fabs(dy) > 0 ? fabs(dy) : bounds.size.height;
  if (!calls || CGRectIsEmpty(bounds) || !(dx > 0) || !(dy > 0)) return NULL;
  SIMCGPattern *p = [SIMCGPattern new];
  p->_info = info; p->_calls = *calls; p->_bounds = bounds; p->_matrix = m; p->_dx = dx; p->_dy = dy; p->_colored = colored;
  return (CGPatternRef)(__bridge_retained void *)p;
}
CGPatternRef CGPatternRetain(CGPatternRef p) { return p ? (CGPatternRef)(__bridge_retained void *)Pattern(p) : NULL; }
void CGPatternRelease(CGPatternRef p) { if (p) { id o = (__bridge_transfer id)(void *)p; (void)o; } }

#pragma mark Painting

/// One pattern that is set to fill or stroke with. `color` is for patterns without colors of their own.
@interface SIMPatternPaint : NSObject { @public SIMCGPattern *_pattern; SrColor _color; CGFloat _alpha; }
@end
@implementation SIMPatternPaint
@end
@implementation SIMPaints
- (instancetype)init { if ((self = [super init])) _alpha = 1; return self; }
- (id)copyWithZone:(NSZone *)z {
  SIMPaints *p = [SIMPaints new];
  p->_paint[0] = _paint[0]; p->_paint[1] = _paint[1]; p->_space[0] = _space[0]; p->_space[1] = _space[1]; p->_phase = _phase; p->_alpha = _alpha;
  return p;
}
@end
#define O(c) ((__bridge SIMCGContext *)(void *)(c))
static SIMPaints *Change(CGContextRef c) { return O(c)->_paints = [O(c)->_paints copy] ?: [SIMPaints new]; }

/// The color that numbers in this space stand for. A pattern's space stands for the one below it.
static SrColor Color(id space, const CGFloat *k) {
  CGColorSpaceRef s = (__bridge CGColorSpaceRef)space, base = CGColorSpaceGetBaseColorSpace(s) ?: s;
  if (!base) return sr_rgba(k[0], k[0], k[0], k[1]);
  CGColorRef color = CGColorCreate(base, k);
  SrColor r = SIMColor(color);
  CGColorRelease(color);
  return r;
}
static void SetSpace(CGContextRef c, int i, CGColorSpaceRef s) {
  if (!c) return;
  if (i) CGContextSetRGBStrokeColor(c, 0, 0, 0, 1); else CGContextSetRGBFillColor(c, 0, 0, 0, 1);
  Change(c)->_space[i] = (__bridge id)(void *)s;
}
void CGContextSetFillColorSpace(CGContextRef c, CGColorSpaceRef s) { SetSpace(c, 0, s); }
void CGContextSetStrokeColorSpace(CGContextRef c, CGColorSpaceRef s) { SetSpace(c, 1, s); }
static void SetNumbers(CGContextRef c, int i, const CGFloat *k) {
  if (!c || !k) return;
  SrColor color = Color(O(c)->_paints ? O(c)->_paints->_space[i] : nil, k);
  CGColorRef made = CGColorCreateSRGB(color.r, color.g, color.b, color.a);
  if (i) CGContextSetStrokeColorWithColor(c, made); else CGContextSetFillColorWithColor(c, made);
  CGColorRelease(made);
}
void CGContextSetFillColor(CGContextRef c, const CGFloat *k) { SetNumbers(c, 0, k); }
void CGContextSetStrokeColor(CGContextRef c, const CGFloat *k) { SetNumbers(c, 1, k); }

static void SetPattern(CGContextRef c, int i, CGPatternRef p, const CGFloat *k) {
  if (!c || !p || !k) return;
  SIMPatternPaint *paint = [SIMPatternPaint new];
  paint->_pattern = Pattern(p);
  paint->_alpha = paint->_pattern->_colored ? k[0] : 1;
  SIMPaints *all = Change(c);
  if (!paint->_pattern->_colored) paint->_color = Color(all->_space[i], k);
  all->_paint[i] = paint;
}
void CGContextSetFillPattern(CGContextRef c, CGPatternRef p, const CGFloat *k) { SetPattern(c, 0, p, k); }
void CGContextSetStrokePattern(CGContextRef c, CGPatternRef p, const CGFloat *k) { SetPattern(c, 1, p, k); }
void CGContextSetPatternPhase(CGContextRef c, CGSize phase) { if (c) Change(c)->_phase = phase; }
void SIMPaintsAlpha(CGContextRef c, CGFloat a) { if (a != 1 || O(c)->_paints) Change(c)->_alpha = a; }
/// A color takes the place of a pattern.
void SIMForgetPattern(CGContextRef c, int i) { if (c && O(c)->_paints && O(c)->_paints->_paint[i]) Change(c)->_paint[i] = nil; }

static SrPicture *Cell(SIMPatternPaint *paint) {
  SIMCGPattern *p = paint->_pattern;
  SrContext *recorder = sr_context_create_recording_rect(SIMRect(p->_bounds));
  if (!recorder) return NULL;
  SIMCGContext *c = [[SIMCGContext alloc] initTaking:recorder];
  sr_context_clip_rect(recorder, SIMRect(p->_bounds));
  if (!p->_colored) { sr_context_set_fill_color(recorder, paint->_color); sr_context_set_stroke_color(recorder, paint->_color); }
  if (p->_calls.drawPattern) p->_calls.drawPattern(p->_info, c.ref);
  return sr_context_finish_recording(recorder);
}
static void Tile(CGContextRef c, SIMPatternPaint *paint, SrPath *area, bool evenOdd) {
  SrPicture *cell = Cell(paint);
  if (!cell) return;
  SIMCGPattern *p = paint->_pattern;
  SrContext *s = SIMContext(c);
  CGSize phase = O(c)->_paints->_phase;
  CGContextSaveGState(c);
  if (paint->_alpha < 1) sr_context_set_alpha(s, O(c)->_paints->_alpha * paint->_alpha);
  sr_context_clip_path(s, area, evenOdd);   // before the layer, so that `copy` leaves everything outside alone
  sr_context_begin_layer(s);
  // Patterns are fixed to the context's first coordinate system, not to the current one.
  CGContextConcatCTM(c, CGAffineTransformInvert(CGContextGetCTM(c)));
  CGContextTranslateCTM(c, phase.width, phase.height);
  CGContextConcatCTM(c, p->_matrix);
  SrRect clip = sr_context_get_clip_bounds(s);
  CGRect b = p->_bounds;
  double x0 = floor((clip.origin.x - CGRectGetMaxX(b)) / p->_dx), x1 = ceil((clip.origin.x + clip.size.width - b.origin.x) / p->_dx);
  double y0 = floor((clip.origin.y - CGRectGetMaxY(b)) / p->_dy), y1 = ceil((clip.origin.y + clip.size.height - b.origin.y) / p->_dy);
  if (clip.size.width > 0 && clip.size.height > 0 && (x1 - x0 + 1) * (y1 - y0 + 1) <= 1e6) {
    for (double y = y0; y <= y1; y++) for (double x = x0; x <= x1; x++) {
      sr_context_save(s);
      sr_context_translate(s, x * p->_dx, y * p->_dy);
      sr_context_draw_picture(s, cell);
      sr_context_restore(s);
    }
  }
  sr_context_end_layer(s);
  CGContextRestoreGState(c);
  sr_release(cell);
}
/// Draws the parts of `mode` that have a pattern, and returns the rest.
uint32_t SIMDrawPatterns(CGContextRef c, SrPath *path, uint32_t mode) {
  SIMPaints *all = O(c)->_paints;
  if (!all || !(all->_paint[0] || all->_paint[1])) return mode;
  if ((mode & SR_DRAW_FILL) && all->_paint[0]) { Tile(c, all->_paint[0], path, mode & SR_DRAW_EVEN_ODD); mode &= ~(uint32_t)SR_DRAW_FILL; }
  if ((mode & SR_DRAW_STROKE) && all->_paint[1]) {
    // A color under it has to go first.
    if (mode & SR_DRAW_FILL) { sr_context_draw_path(SIMContext(c), path, mode & ~(uint32_t)SR_DRAW_STROKE); mode &= ~(uint32_t)SR_DRAW_FILL; }
    SrPath *outline = sr_context_copy_stroke_outline(SIMContext(c), path);
    if (outline) { Tile(c, all->_paint[1], outline, false); sr_release(outline); }
    mode &= ~(uint32_t)SR_DRAW_STROKE;
  }
  return mode;
}

#pragma mark Layers

/// Kept as pixels, as many as the context it was made for shows.
@interface SIMCGLayer : NSObject { @public CGSize _size, _area; CGContextRef _context; }
@end
@implementation SIMCGLayer
SIM_TYPE_ID(SIMTypeLayer)
- (void)dealloc { CGContextRelease(_context); }
@end
static SIMCGLayer *Layer(CGLayerRef l) { return (__bridge SIMCGLayer *)(void *)l; }
unsigned long CGLayerGetTypeID(void) { return SIMTypeLayer; }
CGLayerRef CGLayerCreateWithContext(CGContextRef c, CGSize size, NSDictionary *info) {
  if (!c || !(size.width > 0) || !(size.height > 0)) return NULL;
  CGAffineTransform t = CGContextGetCTM(c);
  // The transform of UIKit's own contexts leaves out the screen's scale.
  double k = MAX(hypot(t.a, t.b), hypot(t.c, t.d)) * (O(c)->_flipped ? 1 : MAX(UIScreen.mainScreen.scale, 1));
  if (!(k > 0)) return NULL;
  CGColorSpaceRef rgb = CGColorSpaceCreateDeviceRGB();
  double w = ceil(size.width * k), h = ceil(size.height * k);
  CGContextRef own = CGBitmapContextCreate(NULL, (size_t)w, (size_t)h, 8, 0, rgb, kCGImageAlphaPremultipliedLast);
  CGColorSpaceRelease(rgb);
  if (!own) return NULL;
  CGContextScaleCTM(own, k, k);
  SIMCGLayer *l = [SIMCGLayer new];
  l->_size = size; l->_area = CGSizeMake(w / k, h / k); l->_context = own;
  return (CGLayerRef)(__bridge_retained void *)l;
}
CGLayerRef CGLayerRetain(CGLayerRef l) { return l ? (CGLayerRef)(__bridge_retained void *)Layer(l) : NULL; }
void CGLayerRelease(CGLayerRef l) { if (l) { id o = (__bridge_transfer id)(void *)l; (void)o; } }
CGSize CGLayerGetSize(CGLayerRef l) { return l ? Layer(l)->_size : CGSizeZero; }
CGContextRef CGLayerGetContext(CGLayerRef l) { return l ? Layer(l)->_context : NULL; }
void CGContextDrawLayerInRect(CGContextRef c, CGRect r, CGLayerRef l) {
  if (!c || !l) return;
  CGImageRef i = CGBitmapContextCreateImage(Layer(l)->_context);
  CGSize s = Layer(l)->_size, a = Layer(l)->_area;
  CGContextDrawImage(c, CGRectMake(r.origin.x, r.origin.y, r.size.width * a.width / s.width, r.size.height * a.height / s.height), i);
  CGImageRelease(i);
}
void CGContextDrawLayerAtPoint(CGContextRef c, CGPoint p, CGLayerRef l) {
  if (l) CGContextDrawLayerInRect(c, CGRectMake(p.x, p.y, Layer(l)->_size.width, Layer(l)->_size.height), l);
}
