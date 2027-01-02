#include <float.h>
#import <CoreGraphics/CoreGraphics.h>
#import <UIKit/UIKit.h>
#import "SIMBridge.h"

const CGPoint CGPointZero = {0, 0};
const CGSize CGSizeZero = {0, 0};
const CGRect CGRectZero = {{0, 0}, {0, 0}};
const CGRect CGRectNull = {{INFINITY, INFINITY}, {0, 0}};
const CGRect CGRectInfinite = {{-DBL_MAX / 2, -DBL_MAX / 2}, {DBL_MAX, DBL_MAX}};

CGRect CGRectStandardize(CGRect r) {
  if (r.size.width < 0) { r.origin.x += r.size.width; r.size.width = -r.size.width; }
  if (r.size.height < 0) { r.origin.y += r.size.height; r.size.height = -r.size.height; }
  return r;
}
CGFloat CGRectGetMinX(CGRect r) { return CGRectStandardize(r).origin.x; }
CGFloat CGRectGetMidX(CGRect r) { return r.origin.x + r.size.width / 2; }
CGFloat CGRectGetMaxX(CGRect r) { r = CGRectStandardize(r); return r.origin.x + r.size.width; }
CGFloat CGRectGetMinY(CGRect r) { return CGRectStandardize(r).origin.y; }
CGFloat CGRectGetMidY(CGRect r) { return r.origin.y + r.size.height / 2; }
CGFloat CGRectGetMaxY(CGRect r) { r = CGRectStandardize(r); return r.origin.y + r.size.height; }
CGFloat CGRectGetWidth(CGRect r) { return fabs(r.size.width); }
CGFloat CGRectGetHeight(CGRect r) { return fabs(r.size.height); }
bool CGRectIsInfinite(CGRect r) { return CGRectEqualToRect(r, CGRectInfinite); }
bool CGRectIsNull(CGRect r) { return isinf(r.origin.x) || isinf(r.origin.y); }
bool CGRectIsEmpty(CGRect r) { return CGRectIsNull(r) || r.size.width == 0 || r.size.height == 0; }
bool CGRectEqualToRect(CGRect a, CGRect b) {
  a = CGRectStandardize(a); b = CGRectStandardize(b);
  return CGPointEqualToPoint(a.origin, b.origin) && CGSizeEqualToSize(a.size, b.size);
}
bool CGRectContainsPoint(CGRect r, CGPoint p) {
  if (CGRectIsEmpty(r)) return false;
  return p.x >= CGRectGetMinX(r) && p.x < CGRectGetMaxX(r) &&
         p.y >= CGRectGetMinY(r) && p.y < CGRectGetMaxY(r);
}
bool CGRectContainsRect(CGRect a, CGRect b) { return CGRectEqualToRect(CGRectUnion(a, b), a); }
CGRect CGRectIntersection(CGRect a, CGRect b) {
  if (CGRectIsNull(a) || CGRectIsNull(b)) return CGRectNull;
  CGFloat x0 = MAX(CGRectGetMinX(a), CGRectGetMinX(b)), x1 = MIN(CGRectGetMaxX(a), CGRectGetMaxX(b));
  CGFloat y0 = MAX(CGRectGetMinY(a), CGRectGetMinY(b)), y1 = MIN(CGRectGetMaxY(a), CGRectGetMaxY(b));
  if (x1 < x0 || y1 < y0) return CGRectNull;
  return CGRectMake(x0, y0, x1 - x0, y1 - y0);
}
// Edges that only touch don't count. An empty rectangle does, unless it is at the other's far edge. Measured on macOS 27.2.
static bool Meet(CGFloat a, CGFloat b, CGFloat c, CGFloat d) { CGFloat at = MAX(a, c); return at <= MIN(b, d) && (a == b || at < b) && (c == d || at < d); }
bool CGRectIntersectsRect(CGRect a, CGRect b) {
  return !CGRectIsNull(a) && !CGRectIsNull(b) && Meet(CGRectGetMinX(a), CGRectGetMaxX(a), CGRectGetMinX(b), CGRectGetMaxX(b)) &&
         Meet(CGRectGetMinY(a), CGRectGetMaxY(a), CGRectGetMinY(b), CGRectGetMaxY(b));
}
CGRect CGRectUnion(CGRect a, CGRect b) {
  if (CGRectIsNull(a)) return b;
  if (CGRectIsNull(b)) return a;
  CGFloat x0 = MIN(CGRectGetMinX(a), CGRectGetMinX(b)), x1 = MAX(CGRectGetMaxX(a), CGRectGetMaxX(b));
  CGFloat y0 = MIN(CGRectGetMinY(a), CGRectGetMinY(b)), y1 = MAX(CGRectGetMaxY(a), CGRectGetMaxY(b));
  return CGRectMake(x0, y0, x1 - x0, y1 - y0);
}
void CGRectDivide(CGRect r, CGRect *slice, CGRect *rest, CGFloat amount, CGRectEdge edge) {
  r = CGRectStandardize(r);
  const BOOL across = edge == CGRectMinXEdge || edge == CGRectMaxXEdge, far = edge == CGRectMaxXEdge || edge == CGRectMaxYEdge;
  const CGFloat all = across ? r.size.width : r.size.height, cut = CGRectIsNull(r) ? 0 : MIN(MAX(amount, 0), all);
  CGRect a = r, b = r;
  if (!CGRectIsNull(r)) {
    if (across) { a.size.width = cut; b.size.width = all - cut; if (far) a.origin.x += all - cut; else b.origin.x += cut; }
    else { a.size.height = cut; b.size.height = all - cut; if (far) a.origin.y += all - cut; else b.origin.y += cut; }
  }
  if (slice) *slice = a;
  if (rest) *rest = b;
}
CGRect CGRectInset(CGRect r, CGFloat dx, CGFloat dy) {
  if (CGRectIsNull(r)) return r;
  r = CGRectStandardize(r);
  r.origin.x += dx; r.origin.y += dy; r.size.width -= 2 * dx; r.size.height -= 2 * dy;
  return (r.size.width < 0 || r.size.height < 0) ? CGRectNull : r;
}
CGRect CGRectOffset(CGRect r, CGFloat dx, CGFloat dy) {
  if (CGRectIsNull(r)) return r;
  r = CGRectStandardize(r); r.origin.x += dx; r.origin.y += dy; return r;
}
CGRect CGRectIntegral(CGRect r) {
  if (CGRectIsNull(r)) return r;
  CGFloat x = floor(CGRectGetMinX(r)), y = floor(CGRectGetMinY(r));
  return CGRectMake(x, y, ceil(CGRectGetMaxX(r)) - x, ceil(CGRectGetMaxY(r)) - y);
}

const CGAffineTransform CGAffineTransformIdentity = {1, 0, 0, 1, 0, 0};
CGAffineTransform CGAffineTransformMake(CGFloat a, CGFloat b, CGFloat c, CGFloat d, CGFloat tx, CGFloat ty) {
  return (CGAffineTransform){a, b, c, d, tx, ty};
}
CGAffineTransform CGAffineTransformMakeTranslation(CGFloat tx, CGFloat ty) { return (CGAffineTransform){1, 0, 0, 1, tx, ty}; }
CGAffineTransform CGAffineTransformMakeScale(CGFloat sx, CGFloat sy) { return (CGAffineTransform){sx, 0, 0, sy, 0, 0}; }
CGAffineTransform CGAffineTransformMakeRotation(CGFloat r) { return (CGAffineTransform){cos(r), sin(r), -sin(r), cos(r), 0, 0}; }
CGAffineTransform CGAffineTransformConcat(CGAffineTransform m, CGAffineTransform n) {
  return (CGAffineTransform){m.a * n.a + m.b * n.c, m.a * n.b + m.b * n.d,
                             m.c * n.a + m.d * n.c, m.c * n.b + m.d * n.d,
                             m.tx * n.a + m.ty * n.c + n.tx, m.tx * n.b + m.ty * n.d + n.ty};
}
CGAffineTransform CGAffineTransformTranslate(CGAffineTransform t, CGFloat x, CGFloat y) { return CGAffineTransformConcat(CGAffineTransformMakeTranslation(x, y), t); }
CGAffineTransform CGAffineTransformScale(CGAffineTransform t, CGFloat x, CGFloat y) { return CGAffineTransformConcat(CGAffineTransformMakeScale(x, y), t); }
CGAffineTransform CGAffineTransformRotate(CGAffineTransform t, CGFloat r) { return CGAffineTransformConcat(CGAffineTransformMakeRotation(r), t); }
CGAffineTransform CGAffineTransformInvert(CGAffineTransform t) {
  CGFloat det = t.a * t.d - t.b * t.c;
  if (det == 0) return t;
  return (CGAffineTransform){t.d / det, -t.b / det, -t.c / det, t.a / det,
                             (t.c * t.ty - t.d * t.tx) / det, (t.b * t.tx - t.a * t.ty) / det};
}
bool CGAffineTransformEqualToTransform(CGAffineTransform a, CGAffineTransform b) {
  return a.a == b.a && a.b == b.b && a.c == b.c && a.d == b.d && a.tx == b.tx && a.ty == b.ty;
}
bool CGAffineTransformIsIdentity(CGAffineTransform t) { return CGAffineTransformEqualToTransform(t, CGAffineTransformIdentity); }
CGPoint CGPointApplyAffineTransform(CGPoint p, CGAffineTransform t) {
  return CGPointMake(p.x * t.a + p.y * t.c + t.tx, p.x * t.b + p.y * t.d + t.ty);
}
CGSize CGSizeApplyAffineTransform(CGSize s, CGAffineTransform t) {
  return CGSizeMake(s.width * t.a + s.height * t.c, s.width * t.b + s.height * t.d);
}
CGRect CGRectApplyAffineTransform(CGRect r, CGAffineTransform t) {
  if (CGRectIsNull(r)) return r;
  CGFloat x0 = CGRectGetMinX(r), y0 = CGRectGetMinY(r), x1 = CGRectGetMaxX(r), y1 = CGRectGetMaxY(r);
  CGPoint p[4] = {{x0, y0}, {x1, y0}, {x0, y1}, {x1, y1}};
  CGFloat l = INFINITY, tp = INFINITY, rt = -INFINITY, bt = -INFINITY;
  for (int i = 0; i < 4; i++) {
    CGPoint q = CGPointApplyAffineTransform(p[i], t);
    l = MIN(l, q.x); rt = MAX(rt, q.x); tp = MIN(tp, q.y); bt = MAX(bt, q.y);
  }
  return CGRectMake(l, tp, rt - l, bt - tp);
}

@implementation SIMCGColor
SIM_TYPE_ID(SIMTypeColor)
@end
static SIMCGColor *Obj(CGColorRef c) { return (__bridge SIMCGColor *)(void *)c; }

CGColorRef CGColorCreateSRGB(CGFloat r, CGFloat g, CGFloat b, CGFloat a) {
  SIMCGColor *o = [SIMCGColor new];
  o->c[0] = r; o->c[1] = g; o->c[2] = b; o->c[3] = a;
  return (CGColorRef)(void *)(__bridge_retained void *)o;
}
CGColorRef CGColorRetain(CGColorRef c) { return c ? (CGColorRef)(void *)(__bridge_retained void *)Obj(c) : NULL; }
void CGColorRelease(CGColorRef c) { if (c) { id o = (__bridge_transfer id)(void *)c; (void)o; } }
size_t CGColorGetNumberOfComponents(CGColorRef c) { return c ? 4 : 0; }
const CGFloat *CGColorGetComponents(CGColorRef c) { return c ? Obj(c)->c : NULL; }
CGFloat CGColorGetAlpha(CGColorRef c) { return c ? Obj(c)->c[3] : 0; }
bool CGColorEqualToColor(CGColorRef a, CGColorRef b) {
  return a == b || (a && b && memcmp(Obj(a)->c, Obj(b)->c, sizeof(CGFloat) * 4) == 0);
}

#pragma mark Paths

@implementation SIMCGPath
SIM_TYPE_ID(SIMTypePath)
- (instancetype)initTaking:(SrPath *)p { if ((self = [super init])) _p = p; return self; }
- (void)dealloc { sr_release(_p); }
@end
#define P(path) ((__bridge SIMCGPath *)(void *)(path))->_p
static CGMutablePathRef Wrap(SrPath *p) { return (CGMutablePathRef)(__bridge_retained void *)[[SIMCGPath alloc] initTaking:p]; }
static CGPoint Map(const CGAffineTransform *m, CGFloat x, CGFloat y) {
  CGPoint p = CGPointMake(x, y);
  return m ? CGPointApplyAffineTransform(p, *m) : p;
}
static SrAffine Affine(CGAffineTransform t) { return (SrAffine){t.a, t.b, t.c, t.d, t.tx, t.ty}; }

SrPath *SIMPath(CGPathRef p) { return p ? P(p) : NULL; }
CGMutablePathRef CGPathCreateMutable(void) { return Wrap(sr_path_create()); }
CGMutablePathRef CGPathCreateMutableCopy(CGPathRef p) { return Wrap(sr_path_copy(P(p))); }
CGPathRef CGPathCreateCopy(CGPathRef p) { return CGPathCreateMutableCopy(p); }
CGPathRef CGPathCreateWithRect(CGRect r, const CGAffineTransform *m) { CGMutablePathRef p = CGPathCreateMutable(); CGPathAddRect(p, m, r); return p; }
CGPathRef CGPathCreateWithEllipseInRect(CGRect r, const CGAffineTransform *m) { CGMutablePathRef p = CGPathCreateMutable(); CGPathAddEllipseInRect(p, m, r); return p; }
CGPathRef CGPathCreateWithRoundedRect(CGRect r, CGFloat w, CGFloat h, const CGAffineTransform *m) { CGMutablePathRef p = CGPathCreateMutable(); CGPathAddRoundedRect(p, m, r, w, h); return p; }
CGPathRef CGPathRetain(CGPathRef p) { return p ? (CGPathRef)(__bridge_retained void *)(__bridge id)(void *)p : NULL; }
void CGPathRelease(CGPathRef p) { if (p) { id o = (__bridge_transfer id)(void *)p; (void)o; } }
void CGPathMoveToPoint(CGMutablePathRef p, const CGAffineTransform *m, CGFloat x, CGFloat y) { CGPoint a = Map(m, x, y); sr_path_move(P(p), a.x, a.y); }
void CGPathAddLineToPoint(CGMutablePathRef p, const CGAffineTransform *m, CGFloat x, CGFloat y) { CGPoint a = Map(m, x, y); sr_path_line(P(p), a.x, a.y); }
void CGPathAddLines(CGMutablePathRef p, const CGAffineTransform *m, const CGPoint *points, size_t count) {
  for (size_t i = 0; i < count; i++) (i ? CGPathAddLineToPoint : CGPathMoveToPoint)(p, m, points[i].x, points[i].y);
}
void CGPathAddQuadCurveToPoint(CGMutablePathRef p, const CGAffineTransform *m, CGFloat cx, CGFloat cy, CGFloat x, CGFloat y) {
  CGPoint c = Map(m, cx, cy), a = Map(m, x, y);
  sr_path_quad(P(p), c.x, c.y, a.x, a.y);
}
void CGPathAddCurveToPoint(CGMutablePathRef p, const CGAffineTransform *m, CGFloat ax, CGFloat ay, CGFloat bx, CGFloat by, CGFloat x, CGFloat y) {
  CGPoint a = Map(m, ax, ay), b = Map(m, bx, by), e = Map(m, x, y);
  sr_path_cubic(P(p), a.x, a.y, b.x, b.y, e.x, e.y);
}
static void Append(CGMutablePathRef p, const CGAffineTransform *m, void (^build)(SrPath *)) {
  if (!m) { build(P(p)); return; }
  SrPath *part = sr_path_create();
  build(part);
  sr_path_add_path(P(p), part, Affine(*m));
  sr_release(part);
}
void CGPathAddRect(CGMutablePathRef p, const CGAffineTransform *m, CGRect r) { Append(p, m, ^(SrPath *q) { sr_path_add_rect(q, SIMRect(r)); }); }
void CGPathAddEllipseInRect(CGMutablePathRef p, const CGAffineTransform *m, CGRect r) { Append(p, m, ^(SrPath *q) { sr_path_add_ellipse(q, SIMRect(r)); }); }
void CGPathAddRoundedRect(CGMutablePathRef p, const CGAffineTransform *m, CGRect r, CGFloat w, CGFloat h) { Append(p, m, ^(SrPath *q) { sr_path_add_rounded_rect(q, SIMRect(r), w, h); }); }
// Arcs join on to the current point and have a radius, so they are built in the path's own space.
static void Join(CGMutablePathRef p, const CGAffineTransform *m, void (^build)(SrPath *)) {
  if (!m) { build(P(p)); return; }
  SrPath *back = sr_path_copy_transformed(P(p), Affine(CGAffineTransformInvert(*m)));
  build(back);
  SIMCGPath *o = (__bridge SIMCGPath *)(void *)p;
  sr_release(o->_p);
  o->_p = sr_path_copy_transformed(back, Affine(*m));
  sr_release(back);
}
void CGPathAddArc(CGMutablePathRef p, const CGAffineTransform *m, CGFloat x, CGFloat y, CGFloat r, CGFloat a, CGFloat b, bool cw) {
  Join(p, m, ^(SrPath *q) { sr_path_add_arc(q, sr_point(x, y), r, a, b, !cw); });
}
void CGPathAddArcToPoint(CGMutablePathRef p, const CGAffineTransform *m, CGFloat x1, CGFloat y1, CGFloat x2, CGFloat y2, CGFloat r) {
  Join(p, m, ^(SrPath *q) { sr_path_add_arc_to(q, sr_point(x1, y1), sr_point(x2, y2), r); });
}
void CGPathAddPath(CGMutablePathRef p, const CGAffineTransform *m, CGPathRef o) { if (o) sr_path_add_path(P(p), P(o), Affine(m ? *m : CGAffineTransformIdentity)); }
void CGPathCloseSubpath(CGMutablePathRef p) { sr_path_close(P(p)); }
bool CGPathIsEmpty(CGPathRef p) { return sr_path_is_empty(P(p)); }
bool CGPathEqualToPath(CGPathRef a, CGPathRef b) { return a == b || (a && b && sr_path_equal(P(a), P(b))); }
CGPoint CGPathGetCurrentPoint(CGPathRef p) { SrPoint q = {0, 0}; sr_path_current_point(P(p), &q); return CGPointMake(q.x, q.y); }
static CGRect Rect(SrRect r) { return CGRectMake(r.origin.x, r.origin.y, r.size.width, r.size.height); }
CGRect CGPathGetBoundingBox(CGPathRef p) { return CGPathIsEmpty(p) ? CGRectNull : Rect(sr_path_control_bounds(P(p))); }
CGRect CGPathGetPathBoundingBox(CGPathRef p) { return CGPathIsEmpty(p) ? CGRectNull : Rect(sr_path_bounds(P(p))); }
bool CGPathContainsPoint(CGPathRef p, const CGAffineTransform *m, CGPoint q, bool eo) { return sr_path_contains(P(p), SIMPoint(Map(m, q.x, q.y)), eo); }

#pragma mark Images

@implementation SIMCGImage
SIM_TYPE_ID(SIMTypeImage)
- (instancetype)initTaking:(SrImage *)i { if ((self = [super init])) _i = i; return self; }
- (void)dealloc { sr_release(_i); }
@end
SrImage *SIMImage(CGImageRef i) { return i ? ((__bridge SIMCGImage *)(void *)i)->_i : NULL; }
CGImageRef CGImageRetain(CGImageRef i) { return i ? (CGImageRef)(__bridge_retained void *)(__bridge id)(void *)i : NULL; }
void CGImageRelease(CGImageRef i) { if (i) { id o = (__bridge_transfer id)(void *)i; (void)o; } }
size_t CGImageGetWidth(CGImageRef i) { return i ? sr_image_pixel_width(SIMImage(i)) : 0; }
size_t CGImageGetHeight(CGImageRef i) { return i ? sr_image_pixel_height(SIMImage(i)) : 0; }

#pragma mark Contexts

@implementation SIMCGContext
SIM_TYPE_ID(SIMTypeContext)
- (instancetype)initTaking:(SrContext *)c {
  if ((self = [super init])) { _c = c; _path = (__bridge_transfer SIMCGPath *)(void *)CGPathCreateMutable(); _text = CGAffineTransformIdentity; _textModes = [NSMutableArray arrayWithObject:@(kCGTextFill)]; }
  return self;
}
- (void)dealloc { sr_release(_c); }
- (CGContextRef)ref { return (__bridge CGContextRef)self; }
@end
SrContext *SIMContext(CGContextRef c) { return c ? ((__bridge SIMCGContext *)(void *)c)->_c : NULL; }
#define C(ctx) SIMContext(ctx)
#define O(ctx) ((__bridge SIMCGContext *)(void *)(ctx))
// The current path is kept in the context's base coordinates, because points
// go through the transform in force when they are added, not when drawn.
#define PATH(ctx) ((__bridge CGMutablePathRef)O(ctx)->_path)

// Not part of the graphics state that is saved and restored, as on iOS.
CGAffineTransform CGContextGetTextMatrix(CGContextRef c) { return c ? O(c)->_text : CGAffineTransformIdentity; }
void CGContextSetTextMatrix(CGContextRef c, CGAffineTransform t) { if (c) O(c)->_text = t; }
CGPoint CGContextGetTextPosition(CGContextRef c) { CGAffineTransform t = CGContextGetTextMatrix(c); return CGPointMake(t.tx, t.ty); }
void CGContextSetTextPosition(CGContextRef c, CGFloat x, CGFloat y) { if (c) { O(c)->_text.tx = x; O(c)->_text.ty = y; } }
CGAffineTransform CGContextGetCTM(CGContextRef c) {
  SrAffine t = sr_context_get_ctm(C(c));
  CGFloat h = O(c)->_flipped;
  return h ? CGAffineTransformMake(t.a, -t.b, t.c, -t.d, t.tx, h - t.ty) : CGAffineTransformMake(t.a, t.b, t.c, t.d, t.tx, t.ty);
}
// The renderer's own matrix leaves out how many pixels a point has.
static CGAffineTransform ToPixels(CGContextRef c) {
  CGFloat k = !c || O(c)->_flipped ? 1 : O(c)->_pixels ?: UIScreen.mainScreen.scale;
  return CGAffineTransformConcat(CGContextGetCTM(c), CGAffineTransformMakeScale(k, k));
}
CGAffineTransform CGContextGetUserSpaceToDeviceSpaceTransform(CGContextRef c) { return ToPixels(c); }
CGPoint CGContextConvertPointToDeviceSpace(CGContextRef c, CGPoint p) { return CGPointApplyAffineTransform(p, ToPixels(c)); }
CGPoint CGContextConvertPointToUserSpace(CGContextRef c, CGPoint p) { return CGPointApplyAffineTransform(p, CGAffineTransformInvert(ToPixels(c))); }
CGSize CGContextConvertSizeToDeviceSpace(CGContextRef c, CGSize s) { return CGSizeApplyAffineTransform(s, ToPixels(c)); }
CGSize CGContextConvertSizeToUserSpace(CGContextRef c, CGSize s) { return CGSizeApplyAffineTransform(s, CGAffineTransformInvert(ToPixels(c))); }
CGRect CGContextConvertRectToDeviceSpace(CGContextRef c, CGRect r) { return CGRectApplyAffineTransform(r, ToPixels(c)); }
CGRect CGContextConvertRectToUserSpace(CGContextRef c, CGRect r) { return CGRectApplyAffineTransform(r, CGAffineTransformInvert(ToPixels(c))); }
void CGContextSaveGState(CGContextRef c) { if (!c) return; sr_context_save(C(c));
  if (O(c)->_paints) { if (!O(c)->_savedPaints) O(c)->_savedPaints = [NSMutableDictionary dictionary]; O(c)->_savedPaints[@(O(c)->_textModes.count)] = O(c)->_paints; }
  [O(c)->_textModes addObject:O(c)->_textModes.lastObject];
}
void CGContextRestoreGState(CGContextRef c) { if (!c) return; sr_context_restore(C(c));
  if (O(c)->_textModes.count < 2) return;
  [O(c)->_textModes removeLastObject];
  if (O(c)->_paints || O(c)->_savedPaints.count) { NSNumber *depth = @(O(c)->_textModes.count); O(c)->_paints = O(c)->_savedPaints[depth]; [O(c)->_savedPaints removeObjectForKey:depth]; }
}
void CGContextSetTextDrawingMode(CGContextRef c, CGTextDrawingMode m) { if (c) O(c)->_textModes[O(c)->_textModes.count - 1] = @(m); }
CGTextDrawingMode SIMTextMode(CGContextRef c) { return O(c)->_textModes.lastObject.intValue; }
void CGContextTranslateCTM(CGContextRef c, CGFloat x, CGFloat y) { sr_context_translate(C(c), x, y); }
void CGContextScaleCTM(CGContextRef c, CGFloat x, CGFloat y) { sr_context_scale(C(c), x, y); }
void CGContextRotateCTM(CGContextRef c, CGFloat a) { sr_context_rotate(C(c), a); }
void CGContextConcatCTM(CGContextRef c, CGAffineTransform t) { sr_context_concat(C(c), Affine(t)); }
static __thread SrColor gFill;
// The colour last set to fill with, on this thread. Saved states are not followed.
SrColor SIMLastFillColor(void) { return gFill; }
void CGContextSetFillColorWithColor(CGContextRef c, CGColorRef k) { SIMForgetPattern(c, 0); gFill = SIMColor(k); sr_context_set_fill_color(C(c), SIMColor(k)); }
void CGContextSetStrokeColorWithColor(CGContextRef c, CGColorRef k) { SIMForgetPattern(c, 1); sr_context_set_stroke_color(C(c), SIMColor(k)); }
void CGContextSetRGBFillColor(CGContextRef c, CGFloat r, CGFloat g, CGFloat b, CGFloat a) { SIMForgetPattern(c, 0); gFill = sr_rgba(r, g, b, a); sr_context_set_fill_color(C(c), sr_rgba(r, g, b, a)); }
void CGContextSetGrayFillColor(CGContextRef c, CGFloat gray, CGFloat a) { CGContextSetRGBFillColor(c, gray, gray, gray, a); }
void CGContextSetGrayStrokeColor(CGContextRef c, CGFloat gray, CGFloat a) { CGContextSetRGBStrokeColor(c, gray, gray, gray, a); }
void CGContextSetRGBStrokeColor(CGContextRef c, CGFloat r, CGFloat g, CGFloat b, CGFloat a) { SIMForgetPattern(c, 1); sr_context_set_stroke_color(C(c), sr_rgba(r, g, b, a)); }
void CGContextSetLineWidth(CGContextRef c, CGFloat w) { sr_context_set_line_width(C(c), w); }
void CGContextSetLineCap(CGContextRef c, CGLineCap v) { sr_context_set_line_cap(C(c), (SrLineCap)v); }
void CGContextSetLineJoin(CGContextRef c, CGLineJoin v) { sr_context_set_line_join(C(c), (SrLineJoin)v); }
void CGContextSetMiterLimit(CGContextRef c, CGFloat v) { sr_context_set_miter_limit(C(c), v); }
void CGContextSetLineDash(CGContextRef c, CGFloat phase, const CGFloat *l, size_t n) { sr_context_set_line_dash(C(c), phase, l, (int32_t)n); }
void CGContextSetAlpha(CGContextRef c, CGFloat a) { SIMPaintsAlpha(c, a); sr_context_set_alpha(C(c), a); }
void CGContextSetBlendMode(CGContextRef c, CGBlendMode m) { sr_context_set_blend_mode(C(c), (SrBlendMode)m); }
void CGContextSetShadowWithColor(CGContextRef c, CGSize o, CGFloat blur, CGColorRef k) { sr_context_set_shadow(C(c), sr_size(o.width, O(c)->_flipped ? -o.height : o.height), blur, SIMColor(k)); }

void CGContextBeginPath(CGContextRef c) { O(c)->_path = (__bridge_transfer SIMCGPath *)(void *)CGPathCreateMutable(); }
#define T CGAffineTransform t = CGContextGetCTM(c)
void CGContextMoveToPoint(CGContextRef c, CGFloat x, CGFloat y) { T; CGPathMoveToPoint(PATH(c), &t, x, y); }
void CGContextAddLineToPoint(CGContextRef c, CGFloat x, CGFloat y) { T; CGPathAddLineToPoint(PATH(c), &t, x, y); }
void CGContextAddLines(CGContextRef c, const CGPoint *p, size_t n) {
  for (size_t i = 0; i < n; i++) i ? CGContextAddLineToPoint(c, p[i].x, p[i].y) : CGContextMoveToPoint(c, p[i].x, p[i].y);
}
void CGContextAddCurveToPoint(CGContextRef c, CGFloat a, CGFloat b, CGFloat d, CGFloat e, CGFloat x, CGFloat y) { T; CGPathAddCurveToPoint(PATH(c), &t, a, b, d, e, x, y); }
void CGContextAddQuadCurveToPoint(CGContextRef c, CGFloat a, CGFloat b, CGFloat x, CGFloat y) { T; CGPathAddQuadCurveToPoint(PATH(c), &t, a, b, x, y); }
void CGContextAddArcToPoint(CGContextRef c, CGFloat a, CGFloat b, CGFloat x, CGFloat y, CGFloat r) { T; CGPathAddArcToPoint(PATH(c), &t, a, b, x, y, r); }
void CGContextAddArc(CGContextRef c, CGFloat x, CGFloat y, CGFloat r, CGFloat a, CGFloat b, int cw) { T; CGPathAddArc(PATH(c), &t, x, y, r, a, b, cw != 0); }
void CGContextAddRect(CGContextRef c, CGRect r) { T; CGPathAddRect(PATH(c), &t, r); }
void CGContextAddEllipseInRect(CGContextRef c, CGRect r) { T; CGPathAddEllipseInRect(PATH(c), &t, r); }
void CGContextAddPath(CGContextRef c, CGPathRef p) { T; CGPathAddPath(PATH(c), &t, p); }
void CGContextClosePath(CGContextRef c) { CGPathCloseSubpath(PATH(c)); }
// Drawing and clipping use up the current path.
static void Use(CGContextRef c, void (^use)(SrPath *)) {
  SrPath *p = sr_path_copy_transformed(P(PATH(c)), Affine(CGAffineTransformInvert(CGContextGetCTM(c))));
  use(p);
  sr_release(p);
  CGContextBeginPath(c);
}
static void DrawPath(CGContextRef c, SrPath *p, uint32_t mode) {
  mode = SIMDrawPatterns(c, p, mode);
  if (mode & (SR_DRAW_FILL | SR_DRAW_STROKE)) sr_context_draw_path(C(c), p, mode);
}
static void Draw(CGContextRef c, uint32_t mode) { Use(c, ^(SrPath *p) { DrawPath(c, p, mode); }); }
static bool HasPattern(CGContextRef c, int i) { return O(c)->_paints && O(c)->_paints->_paint[i]; }
static void DrawRect(CGContextRef c, CGRect r, uint32_t mode) {
  SrPath *p = sr_path_create();
  sr_path_add_rect(p, SIMRect(r));
  DrawPath(c, p, mode);
  sr_release(p);
}
void CGContextDrawPath(CGContextRef c, CGPathDrawingMode m) {
  static const uint32_t modes[] = {SR_DRAW_FILL, SR_DRAW_FILL | SR_DRAW_EVEN_ODD, SR_DRAW_STROKE, SR_DRAW_FILL | SR_DRAW_STROKE, SR_DRAW_FILL | SR_DRAW_EVEN_ODD | SR_DRAW_STROKE};
  Draw(c, modes[m]);
}
bool CGContextIsPathEmpty(CGContextRef c) { return CGPathIsEmpty(PATH(c)); }
CGPoint CGContextGetPathCurrentPoint(CGContextRef c) { return CGPathIsEmpty(PATH(c)) ? CGPointZero : CGPointApplyAffineTransform(CGPathGetCurrentPoint(PATH(c)), CGAffineTransformInvert(CGContextGetCTM(c))); }
CGRect CGContextGetPathBoundingBox(CGContextRef c) { return CGPathIsEmpty(PATH(c)) ? CGRectNull : CGRectApplyAffineTransform(CGPathGetBoundingBox(PATH(c)), CGAffineTransformInvert(CGContextGetCTM(c))); }
bool CGContextPathContainsPoint(CGContextRef c, CGPoint p, CGPathDrawingMode m) {
  p = CGPointApplyAffineTransform(p, CGContextGetCTM(c));
  return CGPathContainsPoint(PATH(c), NULL, p, m == kCGPathEOFill || m == kCGPathEOFillStroke);
}
CGPathRef CGContextCopyPath(CGContextRef c) {
  if (CGPathIsEmpty(PATH(c))) return NULL;
  return Wrap(sr_path_copy_transformed(P(PATH(c)), Affine(CGAffineTransformInvert(CGContextGetCTM(c)))));
}
void CGContextReplacePathWithStrokedPath(CGContextRef c) {
  __block SrPath *outline = NULL;
  Use(c, ^(SrPath *p) { outline = sr_context_copy_stroke_outline(C(c), p); });
  SIMCGPath *o = [[SIMCGPath alloc] initTaking:outline ?: sr_path_create()];
  CGContextAddPath(c, (__bridge CGPathRef)o);
}
// The image is placed as CGContextDrawImage draws it.
void CGContextClipToMask(CGContextRef c, CGRect r, CGImageRef mask) { if (mask) sr_context_clip_image(C(c), SIMImage(mask), SIMRect(r), true); }
void CGContextResetClip(CGContextRef c) { sr_context_reset_clip(C(c)); }
void CGContextFillPath(CGContextRef c) { Draw(c, SR_DRAW_FILL); }
void CGContextEOFillPath(CGContextRef c) { Draw(c, SR_DRAW_FILL | SR_DRAW_EVEN_ODD); }
void CGContextStrokePath(CGContextRef c) { Draw(c, SR_DRAW_STROKE); }
void CGContextClip(CGContextRef c) { Use(c, ^(SrPath *p) { sr_context_clip_path(C(c), p, false); }); }
void CGContextEOClip(CGContextRef c) { Use(c, ^(SrPath *p) { sr_context_clip_path(C(c), p, true); }); }
void CGContextClipToRect(CGContextRef c, CGRect r) { sr_context_clip_rect(C(c), SIMRect(r)); }
void CGContextFillRect(CGContextRef c, CGRect r) { if (HasPattern(c, 0)) DrawRect(c, r, SR_DRAW_FILL); else sr_context_fill_rect(C(c), SIMRect(r)); }
void CGContextClearRect(CGContextRef c, CGRect r) { sr_context_clear_rect(C(c), SIMRect(r)); }
static void DrawEllipse(CGContextRef c, CGRect r, uint32_t mode) {
  SrPath *p = sr_path_create();
  sr_path_add_ellipse(p, SIMRect(r));
  DrawPath(c, p, mode);
  sr_release(p);
}
void CGContextFillRects(CGContextRef c, const CGRect *rects, size_t count) { for (size_t i = 0; rects && i < count; i++) CGContextFillRect(c, rects[i]); }
void CGContextStrokeRect(CGContextRef c, CGRect r) { if (HasPattern(c, 1)) DrawRect(c, r, SR_DRAW_STROKE); else sr_context_stroke_rect(C(c), SIMRect(r)); }
void CGContextStrokeRectWithWidth(CGContextRef c, CGRect r, CGFloat w) {
  CGContextSaveGState(c); CGContextSetLineWidth(c, w); CGContextStrokeRect(c, r); CGContextRestoreGState(c);
}
void CGContextFillEllipseInRect(CGContextRef c, CGRect r) { DrawEllipse(c, r, SR_DRAW_FILL); }
void CGContextStrokeEllipseInRect(CGContextRef c, CGRect r) { DrawEllipse(c, r, SR_DRAW_STROKE); }
void CGContextDrawImage(CGContextRef c, CGRect r, CGImageRef i) {
  if (!i) return;
  CGContextSaveGState(c);
  if (CGImageIsMask(i)) {
    CGContextClipToMask(c, r, i);
    CGContextFillRect(c, r);
    CGContextRestoreGState(c);
    return;
  }
  CGContextTranslateCTM(c, 0, 2 * r.origin.y + r.size.height);
  CGContextScaleCTM(c, 1, -1);
  sr_context_draw_image(C(c), SIMImage(i), SIMRect(r));
  CGContextRestoreGState(c);
}
void CGContextDrawTiledImage(CGContextRef c, CGRect r, CGImageRef i) {
  r = CGRectStandardize(r);
  CGRect clip = CGContextGetClipBoundingBox(c);
  if (!i || r.size.width <= 0 || r.size.height <= 0 || CGRectIsEmpty(clip) || CGRectIsInfinite(clip)) return;
  long x0 = (long)floor((CGRectGetMinX(clip) - r.origin.x) / r.size.width), x1 = (long)ceil((CGRectGetMaxX(clip) - r.origin.x) / r.size.width);
  long y0 = (long)floor((CGRectGetMinY(clip) - r.origin.y) / r.size.height), y1 = (long)ceil((CGRectGetMaxY(clip) - r.origin.y) / r.size.height);
  for (long y = y0; y < y1; y++) for (long x = x0; x < x1; x++) CGContextDrawImage(c, CGRectOffset(r, x * r.size.width, y * r.size.height), i);
}
