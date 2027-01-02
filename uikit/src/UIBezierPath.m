#import "UIKitPrivate.h"

typedef struct { CGPathElementType kind; CGPoint p[3]; } SIMStep;
static void CollectStep(void *info, const CGPathElement *e) {
  SIMStep s = {e->type, {CGPointZero, CGPointZero, CGPointZero}};
  int n = e->type == kCGPathElementAddCurveToPoint ? 3 : e->type == kCGPathElementAddQuadCurveToPoint ? 2 : e->type == kCGPathElementCloseSubpath ? 0 : 1;
  for (int i = 0; i < n; i++) s.p[i] = e->points[i];
  [(__bridge NSMutableData *)info appendBytes:&s length:sizeof s];
}
static CGPoint StepEnd(const SIMStep *s) { return s->p[s->kind == kCGPathElementAddCurveToPoint ? 2 : s->kind == kCGPathElementAddQuadCurveToPoint ? 1 : 0]; }
@implementation UIBezierPath { CGMutablePathRef _p; NSArray<NSNumber *> *_dash; CGFloat _dashPhase; }
- (instancetype)init { return [self initTaking:CGPathCreateMutable()]; }
- (instancetype)initTaking:(CGMutablePathRef)p {
  if ((self = [super init])) { _p = p; _lineWidth = 1; _miterLimit = 10; }
  return self;
}
- (void)dealloc { CGPathRelease(_p); }
- (id)copyWithZone:(NSZone *)z {
  UIBezierPath *b = [[UIBezierPath alloc] initTaking:CGPathCreateMutableCopy(_p)];
  b->_lineWidth = _lineWidth; b->_miterLimit = _miterLimit; b->_lineCapStyle = _lineCapStyle; b->_lineJoinStyle = _lineJoinStyle;
  b->_usesEvenOddFillRule = _usesEvenOddFillRule; b->_dash = _dash; b->_dashPhase = _dashPhase;
  return b;
}
- (UIBezierPath *)bezierPathByReversingPath {
  NSMutableData *d = [NSMutableData new];
  CGPathApply(_p, (__bridge void *)d, CollectStep);
  const SIMStep *s = d.bytes;
  NSInteger n = d.length / sizeof *s;
  UIBezierPath *b = [self copy];
  [b removeAllPoints];
  for (NSInteger end = n; end > 0;) {  // subpaths from the last to the first
    NSInteger from = end - 1;
    while (from > 0 && s[from].kind != kCGPathElementMoveToPoint) from--;
    BOOL closed = s[end - 1].kind == kCGPathElementCloseSubpath;
    NSInteger last = closed ? end - 2 : end - 1;
    if (last >= from) {
      [b moveToPoint:StepEnd(&s[last])];
      for (NSInteger i = last; i > from; i--) {
        CGPoint to = StepEnd(&s[i - 1]);
        if (s[i].kind == kCGPathElementAddCurveToPoint) [b addCurveToPoint:to controlPoint1:s[i].p[1] controlPoint2:s[i].p[0]];
        else if (s[i].kind == kCGPathElementAddQuadCurveToPoint) [b addQuadCurveToPoint:to controlPoint:s[i].p[0]];
        else [b addLineToPoint:to];
      }
      if (closed) [b closePath];
    }
    end = from;
  }
  return b;
}
+ (instancetype)bezierPath { return [self new]; }
+ (instancetype)bezierPathWithRect:(CGRect)r { UIBezierPath *b = [self new]; CGPathAddRect(b->_p, NULL, r); return b; }
+ (instancetype)bezierPathWithOvalInRect:(CGRect)r { UIBezierPath *b = [self new]; CGPathAddEllipseInRect(b->_p, NULL, r); return b; }
+ (instancetype)bezierPathWithRoundedRect:(CGRect)r cornerRadius:(CGFloat)c { return [self bezierPathWithRoundedRect:r byRoundingCorners:UIRectCornerAllCorners cornerRadii:CGSizeMake(c, c)]; }
+ (instancetype)bezierPathWithRoundedRect:(CGRect)r byRoundingCorners:(UIRectCorner)k cornerRadii:(CGSize)c {
  UIBezierPath *b = [self new];
  sr_path_add_corner_rect(SIMPath(b->_p), SIMRect(r), c.width, (uint32_t)(k & 15), SR_CORNER_BEZIER_PATH);
  return b;
}
+ (instancetype)bezierPathWithArcCenter:(CGPoint)c radius:(CGFloat)r startAngle:(CGFloat)s endAngle:(CGFloat)e clockwise:(BOOL)w {
  UIBezierPath *b = [self new];
  [b addArcWithCenter:c radius:r startAngle:s endAngle:e clockwise:w];
  return b;
}
+ (instancetype)bezierPathWithCGPath:(CGPathRef)p { return [[self alloc] initTaking:CGPathCreateMutableCopy(p)]; }
// A copy that outlives this path, as in `[UIBezierPath bezierPathWithRect:r].CGPath` kept in a variable. Later changes of this path don't change it.
- (CGPathRef)CGPath { __autoreleasing id kept = (__bridge_transfer id)(void *)CGPathCreateCopy(_p); return (CGPathRef)(__bridge void *)kept; }
- (void)setCGPath:(CGPathRef)p { CGMutablePathRef c = CGPathCreateMutableCopy(p); CGPathRelease(_p); _p = c; }
- (void)moveToPoint:(CGPoint)p { CGPathMoveToPoint(_p, NULL, p.x, p.y); }
- (void)addLineToPoint:(CGPoint)p { CGPathAddLineToPoint(_p, NULL, p.x, p.y); }
- (void)addCurveToPoint:(CGPoint)p controlPoint1:(CGPoint)a controlPoint2:(CGPoint)b { CGPathAddCurveToPoint(_p, NULL, a.x, a.y, b.x, b.y, p.x, p.y); }
- (void)addQuadCurveToPoint:(CGPoint)p controlPoint:(CGPoint)c { CGPathAddQuadCurveToPoint(_p, NULL, c.x, c.y, p.x, p.y); }
- (void)addArcWithCenter:(CGPoint)c radius:(CGFloat)r startAngle:(CGFloat)s endAngle:(CGFloat)e clockwise:(BOOL)w { CGPathAddArc(_p, NULL, c.x, c.y, r, s, e, !w); }
- (void)closePath { CGPathCloseSubpath(_p); }
- (void)removeAllPoints { CGPathRelease(_p); _p = CGPathCreateMutable(); }
- (void)appendPath:(UIBezierPath *)b { CGPathAddPath(_p, NULL, b->_p); }
- (void)applyTransform:(CGAffineTransform)t { CGMutablePathRef n = CGPathCreateMutable(); CGPathAddPath(n, &t, _p); CGPathRelease(_p); _p = n; }
- (BOOL)containsPoint:(CGPoint)p { return CGPathContainsPoint(_p, NULL, p, _usesEvenOddFillRule); }
- (BOOL)isEmpty { return CGPathIsEmpty(_p); }
- (CGRect)bounds { return CGPathGetPathBoundingBox(_p); }
- (CGPoint)currentPoint { return CGPathGetCurrentPoint(_p); }
- (void)setLineDash:(const CGFloat *)d count:(NSInteger)n phase:(CGFloat)p {
  NSMutableArray *a = [NSMutableArray new];
  for (NSInteger i = 0; d && i < n; i++) [a addObject:@(d[i])];
  _dash = a.count ? a : nil;
  _dashPhase = p;
}
- (void)fill { [self simDraw:NO mode:kCGBlendModeNormal alpha:1]; }
- (void)stroke { [self simDraw:YES mode:kCGBlendModeNormal alpha:1]; }
- (void)fillWithBlendMode:(CGBlendMode)m alpha:(CGFloat)a { [self simDraw:NO mode:m alpha:a]; }
- (void)strokeWithBlendMode:(CGBlendMode)m alpha:(CGFloat)a { [self simDraw:YES mode:m alpha:a]; }
- (void)simDraw:(BOOL)stroke mode:(CGBlendMode)m alpha:(CGFloat)a {
  CGContextRef c = UIGraphicsGetCurrentContext();
  if (!c) return;
  CGContextSaveGState(c);
  if (m != kCGBlendModeNormal || a != 1) { CGContextSetBlendMode(c, m); CGContextSetAlpha(c, a); }
  CGContextBeginPath(c);
  CGContextAddPath(c, _p);
  if (stroke) {
    CGFloat d[MAX(_dash.count, 1)];
    for (NSUInteger i = 0; i < _dash.count; i++) d[i] = _dash[i].doubleValue;
    CGContextSetLineWidth(c, _lineWidth); CGContextSetLineCap(c, _lineCapStyle); CGContextSetLineJoin(c, _lineJoinStyle);
    CGContextSetMiterLimit(c, _miterLimit); CGContextSetLineDash(c, _dashPhase, d, _dash.count);
    CGContextStrokePath(c);
  } else if (_usesEvenOddFillRule) CGContextEOFillPath(c);
  else CGContextFillPath(c);
  CGContextRestoreGState(c);
}
- (void)addClip {
  CGContextRef c = UIGraphicsGetCurrentContext();
  if (!c) return;
  CGContextBeginPath(c);
  CGContextAddPath(c, _p);
  if (_usesEvenOddFillRule) CGContextEOClip(c); else CGContextClip(c);
}
@end
