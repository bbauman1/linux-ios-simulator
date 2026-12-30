// An app's own symbols, from the SVG templates that the SF Symbols app exports. Asset catalogs keep them as they are, see
// contracts/compiled-assets.md. SwiftUI reads them in swiftui/Sources/SwiftUI/Host/CustomSymbol.swift; keep both alike.
#import "UIKitPrivate.h"
#import "SIMOwnSymbol.h"

static NSString *const kWeights[] = {@"Ultralight", @"Thin", @"Light", @"Regular", @"Medium", @"Semibold", @"Bold", @"Heavy", @"Black"};
static NSString *const kScales[] = {@"S", @"M", @"L"};

@implementation SIMOwnSymbol
- (instancetype)init {
  if ((self = [super init])) { _paths = [NSMutableArray new]; _levels = [NSMutableArray new]; _ink = CGRectNull; }
  return self;
}
- (void)add:(CGPathRef)p level:(int)level {
  [_paths addObject:[UIBezierPath bezierPathWithCGPath:p]]; [_levels addObject:@(level)];
  _ink = CGRectUnion(_ink, CGPathGetPathBoundingBox(p));
}
@end

static BOOL IsVariant(NSString *n) {
  NSArray *halves = [n componentsSeparatedByString:@"-"];
  if (halves.count != 2 || ![@[ @"S", @"M", @"L" ] containsObject:halves[1]]) return NO;
  for (int i = 0; i < 9; i++) if ([halves[0] isEqual:kWeights[i]]) return YES;
  return NO;
}
// The numbers up to the next letter that isn't an exponent. Returns where that is.
static const char *Numbers(const char *s, double *out, int most, int *count) {
  *count = 0;
  while (*s) {
    if (isalpha((unsigned char)*s) || *s == ')') break;
    if (!isdigit((unsigned char)*s) && !strchr("+-.", *s)) { s++; continue; }
    char *end;
    double v = strtod(s, &end);
    if (end == s) { s++; continue; }
    if (*count < most) out[(*count)++] = v;
    s = end;
  }
  return s;
}
static CGAffineTransform Transform(NSString *t) {
  const char *s = t.UTF8String, *open = s ? strchr(s, '(') : NULL;
  if (!open) return CGAffineTransformIdentity;
  double n[6]; int c;
  Numbers(open + 1, n, 6, &c);
  if ([t hasPrefix:@"matrix"] && c == 6) return CGAffineTransformMake(n[0], n[1], n[2], n[3], n[4], n[5]);
  if ([t hasPrefix:@"translate"] && c) return CGAffineTransformMakeTranslation(n[0], c > 1 ? n[1] : 0);
  if ([t hasPrefix:@"scale"] && c) return CGAffineTransformMakeScale(n[0], c > 1 ? n[1] : n[0]);
  return CGAffineTransformIdentity;
}
// Arcs become straight lines: the SF Symbols app writes none.
static CGMutablePathRef Outline(const char *s) {
  CGMutablePathRef p = CGPathCreateMutable();
  CGPoint at = CGPointZero, start = CGPointZero, control = CGPointZero;
  char before = 0;  // c or q when `control` can be mirrored
  double *n = malloc(4096 * sizeof(double));
  while (*s) {
    char command = *s++;
    if (!isalpha((unsigned char)command)) continue;
    int count;
    s = Numbers(s, n, 4096, &count);
    BOOL relative = islower((unsigned char)command) != 0;
    char kind = tolower((unsigned char)command);
    if (kind == 'z') { CGPathCloseSubpath(p); at = start; before = 0; continue; }
    int step = strchr("mlt", kind) ? 2 : strchr("hv", kind) ? 1 : kind == 'c' ? 6 : strchr("sq", kind) ? 4 : kind == 'a' ? 7 : 0;
    if (!step) continue;
    for (double *v = n; v + step <= n + count; v += step) {
      CGPoint a = relative ? at : CGPointZero;
#define POINT(i) CGPointMake(v[i] + a.x, v[(i) + 1] + a.y)
#define MIRRORED(k) (before == (k) ? CGPointMake(2 * at.x - control.x, 2 * at.y - control.y) : at)
      CGPoint next = at, handle = CGPointZero, first;
      char now = 0;
      switch (kind) {
        case 'm': next = POINT(0); if (v == n) { CGPathMoveToPoint(p, NULL, next.x, next.y); start = next; } else CGPathAddLineToPoint(p, NULL, next.x, next.y); break;
        case 'l': next = POINT(0); CGPathAddLineToPoint(p, NULL, next.x, next.y); break;
        case 'h': next.x = v[0] + a.x; CGPathAddLineToPoint(p, NULL, next.x, next.y); break;
        case 'v': next.y = v[0] + a.y; CGPathAddLineToPoint(p, NULL, next.x, next.y); break;
        case 'c': first = POINT(0); handle = POINT(2); next = POINT(4); now = 'c'; CGPathAddCurveToPoint(p, NULL, first.x, first.y, handle.x, handle.y, next.x, next.y); break;
        case 's': first = MIRRORED('c'); handle = POINT(0); next = POINT(2); now = 'c'; CGPathAddCurveToPoint(p, NULL, first.x, first.y, handle.x, handle.y, next.x, next.y); break;
        case 'q': handle = POINT(0); next = POINT(2); now = 'q'; CGPathAddQuadCurveToPoint(p, NULL, handle.x, handle.y, next.x, next.y); break;
        case 't': handle = MIRRORED('q'); next = POINT(0); now = 'q'; CGPathAddQuadCurveToPoint(p, NULL, handle.x, handle.y, next.x, next.y); break;
        default: next = POINT(5); CGPathAddLineToPoint(p, NULL, next.x, next.y);
      }
      at = next; control = handle; before = now;
    }
  }
  free(n);
  return p;
}

@interface SIMSymbolReader : NSObject <NSXMLParserDelegate> { @public NSMutableDictionary<NSString *, SIMOwnSymbol *> *found; }
@end
@implementation SIMSymbolReader {
  NSMutableArray<NSArray *> *_open;  // the groups around: which drawing they belong to, and their transform
  NSMutableDictionary<NSString *, NSDictionary *> *_lines;
  NSMutableDictionary<NSString *, NSNumber *> *_origins;
}
- (instancetype)init {
  if ((self = [super init])) { found = [NSMutableDictionary new]; _open = [NSMutableArray new]; _lines = [NSMutableDictionary new]; _origins = [NSMutableDictionary new]; }
  return self;
}
- (void)parser:(NSXMLParser *)x didStartElement:(NSString *)e namespaceURI:(NSString *)u qualifiedName:(NSString *)q attributes:(NSDictionary<NSString *, NSString *> *)a {
  CGAffineTransform around = _open.count ? [_open.lastObject[1] CGAffineTransformValue] : CGAffineTransformIdentity, t = CGAffineTransformConcat(Transform(a[@"transform"]), around);
  NSString *outer = _open.lastObject[0] ?: @"", *id_ = a[@"id"] ?: @"";
  if ([e isEqual:@"g"]) {
    BOOL variant = IsVariant(id_);
    if (variant) _origins[id_] = @(t.ty);
    [_open addObject:@[ variant ? id_ : outer, [NSValue valueWithCGAffineTransform:t] ]];
    return;
  }
  if ([e isEqual:@"line"] && id_.length) _lines[id_] = a;
  if (!outer.length) return;
#define N(k) [a[k] doubleValue]
  CGMutablePathRef p = NULL;
  if ([e isEqual:@"path"] && a[@"d"]) p = Outline([a[@"d"] UTF8String]);
  else if ([e isEqual:@"circle"]) { p = CGPathCreateMutable(); CGPathAddEllipseInRect(p, NULL, CGRectMake(N(@"cx") - N(@"r"), N(@"cy") - N(@"r"), 2 * N(@"r"), 2 * N(@"r"))); }
  else if ([e isEqual:@"ellipse"]) { p = CGPathCreateMutable(); CGPathAddEllipseInRect(p, NULL, CGRectMake(N(@"cx") - N(@"rx"), N(@"cy") - N(@"ry"), 2 * N(@"rx"), 2 * N(@"ry"))); }
  else if ([e isEqual:@"rect"]) { p = CGPathCreateMutable(); CGPathAddRoundedRect(p, NULL, CGRectMake(N(@"x"), N(@"y"), N(@"width"), N(@"height")), N(@"rx"), N(@"rx")); }
#undef N
  NSString *kind = a[@"class"] ?: @"";
  BOOL has = p && !CGPathIsEmpty(p), only = [kind containsString:@"SFSymbolsPreviewWireframe"] && ![kind containsString:@"hierarchical"] && ![kind containsString:@"monochrome"];
  if (has && !only) {
    CGPathRef placed = CGPathCreateCopyByTransformingPath(p, &t);
    if (!found[outer]) found[outer] = [SIMOwnSymbol new];
    [found[outer] add:placed level:[kind containsString:@":tertiary"] ? 2 : [kind containsString:@":secondary"] ? 1 : 0];
    CGPathRelease(placed);
  }
  CGPathRelease(p);
}
- (void)parser:(NSXMLParser *)x didEndElement:(NSString *)e namespaceURI:(NSString *)u qualifiedName:(NSString *)q { if ([e isEqual:@"g"]) [_open removeLastObject]; }
- (NSDictionary *)margin:(NSString *)side of:(NSString *)name {
  return _lines[[NSString stringWithFormat:@"%@-margin-%@", side, name]] ?: ([name isEqual:@"Regular-M"] ? _lines[[side stringByAppendingString:@"-margin"]] : nil);
}
// Moves each drawing so that its leading margin on the baseline is at the origin.
- (void)finish {
  // The margins are often given for one drawing only. The others keep the same room beside what is drawn.
  double before = 0, after = 0;
  for (NSString *n in found) {
    NSDictionary *l = [self margin:@"left" of:n], *r = [self margin:@"right" of:n];
    if (!l || !r) continue;
    before = CGRectGetMinX(found[n].ink) - [l[@"x1"] doubleValue]; after = [r[@"x1"] doubleValue] - CGRectGetMaxX(found[n].ink);
    if ([n isEqual:@"Regular-M"]) break;
  }
  for (NSString *n in found.allKeys) {
    SIMOwnSymbol *drawn = found[n], *moved = [SIMOwnSymbol new];
    NSDictionary *l = [self margin:@"left" of:n], *r = [self margin:@"right" of:n], *base = _lines[[@"Baseline-" stringByAppendingString:[n substringFromIndex:n.length - 1]]];
    double left = l ? [l[@"x1"] doubleValue] : CGRectGetMinX(drawn.ink) - before, right = r ? [r[@"x1"] doubleValue] : CGRectGetMaxX(drawn.ink) + after;
    double baseline = base ? [base[@"y1"] doubleValue] : _origins[n] ? [_origins[n] doubleValue] : CGRectGetMaxY(drawn.ink);
    CGAffineTransform t = CGAffineTransformMakeTranslation(-left, -baseline);
    for (NSUInteger i = 0; i < drawn.paths.count; i++) {
      CGPathRef p = CGPathCreateCopyByTransformingPath([drawn.paths[i] CGPath], &t);
      [moved add:p level:[drawn.levels[i] intValue]];
      CGPathRelease(p);
    }
    moved.width = right - left;
    found[n] = moved;
  }
}
@end

SIMOwnSymbol *SIMFindOwnSymbol(NSBundle *b, NSString *name, NSInteger weight, NSInteger scale, CGFloat *times) {
  static NSMutableDictionary<NSString *, NSDictionary *> *known;
  NSDictionary *assets = SIMAssets(b), *entry = assets[@"symbols"][name];
  NSString *file = [entry[@"renditions"] firstObject][@"file"];
  if (!file) return nil;
  NSString *path = [assets[@"root"] stringByAppendingPathComponent:file];
  NSDictionary<NSString *, SIMOwnSymbol *> *all;
  @synchronized([SIMOwnSymbol class]) {
    if (!known) known = [NSMutableDictionary new];
    if (!(all = known[path])) {
      SIMSymbolReader *reader = [SIMSymbolReader new];
      NSXMLParser *x = [[NSXMLParser alloc] initWithData:[NSData dataWithContentsOfFile:path] ?: [NSData data]];
      x.delegate = reader;
      [x parse];
      [reader finish];
      known[path] = all = reader->found;
      if (!all.count) NSLog(@"[UIKit] Can't read the symbol \"%@\" (%@)", name, file);
    }
  }
  // Templates may hold only the small ones. How the sizes compare is a rough figure from the system's symbols.
  static const double sizes[] = {0.79, 1, 1.28};
  int at = (int)MIN(MAX(scale, 1), 3) - 1, wanted = (int)MIN(MAX(weight ?: 4, 1), 9) - 1, places[] = {at, 1, 0, 2};
  for (int p = 0; p < 4; p++)
    for (int far = 0; far < 9; far++)
      for (int side = -1; side <= 1; side += 2) {
        int w = wanted + side * far;
        SIMOwnSymbol *s = w < 0 || w > 8 ? nil : all[[NSString stringWithFormat:@"%@-%@", kWeights[w], kScales[places[p]]]];
        if (s) { *times = sizes[at] / sizes[places[p]]; return s; }
      }
  return nil;
}
