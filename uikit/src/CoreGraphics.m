#import <CoreGraphics/CoreGraphics.h>
#import "SIMBridge.h"

const CGPoint CGPointZero = {0, 0};
const CGSize CGSizeZero = {0, 0};
const CGRect CGRectZero = {{0, 0}, {0, 0}};
const CGRect CGRectNull = {{INFINITY, INFINITY}, {0, 0}};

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
bool CGRectIntersectsRect(CGRect a, CGRect b) { return !CGRectIsEmpty(CGRectIntersection(a, b)); }
CGRect CGRectUnion(CGRect a, CGRect b) {
  if (CGRectIsNull(a)) return b;
  if (CGRectIsNull(b)) return a;
  CGFloat x0 = MIN(CGRectGetMinX(a), CGRectGetMinX(b)), x1 = MAX(CGRectGetMaxX(a), CGRectGetMaxX(b));
  CGFloat y0 = MIN(CGRectGetMinY(a), CGRectGetMinY(b)), y1 = MAX(CGRectGetMaxY(a), CGRectGetMaxY(b));
  return CGRectMake(x0, y0, x1 - x0, y1 - y0);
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

@interface SIMCGColor : NSObject { @public CGFloat c[4]; }
@end
@implementation SIMCGColor
@end
static SIMCGColor *Obj(CGColorRef c) { return (__bridge SIMCGColor *)(void *)c; }

CGColorRef CGColorCreateSRGB(CGFloat r, CGFloat g, CGFloat b, CGFloat a) {
  SIMCGColor *o = [SIMCGColor new];
  o->c[0] = r; o->c[1] = g; o->c[2] = b; o->c[3] = a;
  return (CGColorRef)(__bridge_retained void *)o;
}
CGColorRef CGColorRetain(CGColorRef c) { return c ? (CGColorRef)(__bridge_retained void *)Obj(c) : NULL; }
void CGColorRelease(CGColorRef c) { if (c) { id o = (__bridge_transfer id)(void *)c; (void)o; } }
size_t CGColorGetNumberOfComponents(CGColorRef c) { return c ? 4 : 0; }
const CGFloat *CGColorGetComponents(CGColorRef c) { return c ? Obj(c)->c : NULL; }
CGFloat CGColorGetAlpha(CGColorRef c) { return c ? Obj(c)->c[3] : 0; }
bool CGColorEqualToColor(CGColorRef a, CGColorRef b) {
  return a == b || (a && b && memcmp(Obj(a)->c, Obj(b)->c, sizeof(CGFloat) * 4) == 0);
}

CGPathRef CGPathRetain(CGPathRef p) { return sr_retain((void *)p); }
void CGPathRelease(CGPathRef p) { sr_release((void *)p); }
void CGContextSaveGState(CGContextRef c) { sr_context_save(c); }
void CGContextRestoreGState(CGContextRef c) { sr_context_restore(c); }
void CGContextTranslateCTM(CGContextRef c, CGFloat x, CGFloat y) { sr_context_translate(c, x, y); }
void CGContextScaleCTM(CGContextRef c, CGFloat x, CGFloat y) { sr_context_scale(c, x, y); }
void CGContextRotateCTM(CGContextRef c, CGFloat a) { sr_context_rotate(c, a); }
void CGContextConcatCTM(CGContextRef c, CGAffineTransform t) { sr_context_concat(c, (SrAffine){t.a, t.b, t.c, t.d, t.tx, t.ty}); }
void CGContextClipToRect(CGContextRef c, CGRect r) { sr_context_clip_rect(c, SIMRect(r)); }
void CGContextSetFillColorWithColor(CGContextRef c, CGColorRef k) { sr_context_set_fill_color(c, SIMColor(k)); }
void CGContextSetStrokeColorWithColor(CGContextRef c, CGColorRef k) { sr_context_set_stroke_color(c, SIMColor(k)); }
void CGContextSetLineWidth(CGContextRef c, CGFloat w) { sr_context_set_line_width(c, w); }
void CGContextSetLineCap(CGContextRef c, CGLineCap v) { sr_context_set_line_cap(c, (SrLineCap)v); }
void CGContextSetLineJoin(CGContextRef c, CGLineJoin v) { sr_context_set_line_join(c, (SrLineJoin)v); }
void CGContextSetAlpha(CGContextRef c, CGFloat a) { sr_context_set_alpha(c, a); }
void CGContextFillRect(CGContextRef c, CGRect r) { sr_context_fill_rect(c, SIMRect(r)); }
void CGContextClearRect(CGContextRef c, CGRect r) { sr_context_clear_rect(c, SIMRect(r)); }
static void DrawShape(CGContextRef c, CGRect r, bool ellipse, uint32_t mode) {
  SrPath *p = sr_path_create();
  if (ellipse) sr_path_add_ellipse(p, SIMRect(r)); else sr_path_add_rect(p, SIMRect(r));
  sr_context_draw_path(c, p, mode);
  sr_release(p);
}
void CGContextStrokeRect(CGContextRef c, CGRect r) { DrawShape(c, r, false, SR_DRAW_STROKE); }
void CGContextFillEllipseInRect(CGContextRef c, CGRect r) { DrawShape(c, r, true, SR_DRAW_FILL); }
void CGContextStrokeEllipseInRect(CGContextRef c, CGRect r) { DrawShape(c, r, true, SR_DRAW_STROKE); }
