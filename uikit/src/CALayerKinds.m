// Layers that draw something of their own: text, tiles, and a part of something larger.
#import "UIKitPrivate.h"
CATextLayerTruncationMode const kCATruncationNone = @"none", kCATruncationStart = @"start", kCATruncationEnd = @"end", kCATruncationMiddle = @"middle";
CATextLayerAlignmentMode const kCAAlignmentNatural = @"natural", kCAAlignmentLeft = @"left", kCAAlignmentRight = @"right", kCAAlignmentCenter = @"center", kCAAlignmentJustified = @"justified";
CAScrollLayerScrollMode const kCAScrollNone = @"none", kCAScrollVertically = @"vertically", kCAScrollHorizontally = @"horizontally", kCAScrollBoth = @"both";

@implementation CATextLayer
@synthesize foregroundColor = _foregroundColor;
- (instancetype)init {
  if ((self = [super init])) {
    _fontSize = 36; _truncationMode = kCATruncationNone; _alignmentMode = kCAAlignmentNatural;
    self.foregroundColor = UIColor.whiteColor.CGColor;
    self.needsDisplayOnBoundsChange = YES;
  }
  return self;
}
- (void)dealloc { CGColorRelease(_foregroundColor); }
#define REDRAWS(type, name, set, kept) - (void)set:(type)v { name = kept; [self setNeedsDisplay]; }
REDRAWS(id, _string, setString, [v copy])
REDRAWS(id, _font, setFont, v)
REDRAWS(CGFloat, _fontSize, setFontSize, v)
REDRAWS(BOOL, _wrapped, setWrapped, v)
REDRAWS(NSString *, _truncationMode, setTruncationMode, [v copy])
REDRAWS(NSString *, _alignmentMode, setAlignmentMode, [v copy])
- (CGColorRef)foregroundColor { return _foregroundColor; }
- (void)setForegroundColor:(CGColorRef)c { CGColorRetain(c); CGColorRelease(_foregroundColor); _foregroundColor = c; [self setNeedsDisplay]; }
- (UIFont *)simFont {
  if ([_font isKindOfClass:[UIFont class]]) return [_font fontWithSize:_fontSize];
  NSString *name = [_font isKindOfClass:[NSString class]] ? _font : [_font respondsToSelector:@selector(fontName)] ? [_font fontName] : nil;
  return (name ? [UIFont fontWithName:name size:_fontSize] : nil) ?: [UIFont systemFontOfSize:_fontSize];
}
- (NSAttributedString *)simText {
  NSMutableAttributedString *s;
  if ([_string isKindOfClass:[NSAttributedString class]]) s = [_string mutableCopy];
  else s = [[NSMutableAttributedString alloc] initWithString:[_string description] ?: @"" attributes:@{NSFontAttributeName : self.simFont, NSForegroundColorAttributeName : _foregroundColor ? [UIColor colorWithCGColor:_foregroundColor] : UIColor.clearColor}];
  NSRange all = NSMakeRange(0, s.length);
  if (!all.length) return s;
  NSMutableParagraphStyle *p = [[s attribute:NSParagraphStyleAttributeName atIndex:0 effectiveRange:NULL] mutableCopy] ?: [NSMutableParagraphStyle new];
  NSDictionary *sides = @{kCAAlignmentLeft : @(NSTextAlignmentLeft), kCAAlignmentRight : @(NSTextAlignmentRight), kCAAlignmentCenter : @(NSTextAlignmentCenter), kCAAlignmentJustified : @(NSTextAlignmentJustified)};
  if (sides[_alignmentMode]) p.alignment = [sides[_alignmentMode] integerValue];
  if (!_wrapped) p.lineBreakMode = [_truncationMode isEqual:kCATruncationEnd] ? NSLineBreakByTruncatingTail : [_truncationMode isEqual:kCATruncationStart] ? NSLineBreakByTruncatingHead : [_truncationMode isEqual:kCATruncationMiddle] ? NSLineBreakByTruncatingMiddle : NSLineBreakByClipping;
  else p.lineBreakMode = NSLineBreakByWordWrapping;
  [s addAttribute:NSParagraphStyleAttributeName value:p range:all];
  return s;
}
- (CGSize)preferredFrameSize {
  CGFloat most = _wrapped && self.bounds.size.width > 0 ? self.bounds.size.width : CGFLOAT_MAX;
  CGRect r = [self.simText boundingRectWithSize:CGSizeMake(most, CGFLOAT_MAX) options:NSStringDrawingUsesLineFragmentOrigin context:nil];
  return CGSizeMake(ceil(r.size.width), ceil(r.size.height));
}
- (void)drawInContext:(CGContextRef)c {
  UIGraphicsPushContext(c);
  CGRect b = self.bounds;
  NSAttributedString *s = self.simText;
  if (_wrapped) [s drawWithRect:b options:NSStringDrawingUsesLineFragmentOrigin | ([_truncationMode isEqual:kCATruncationEnd] ? NSStringDrawingTruncatesLastVisibleLine : 0) context:nil];
  // Without wrapping, every line of the text gets one line.
  else for (NSUInteger i = 0; i < s.length;) {
    NSUInteger end, next;
    [s.string getLineStart:NULL end:&next contentsEnd:&end forRange:NSMakeRange(i, 0)];
    NSParagraphStyle *p = [s attribute:NSParagraphStyleAttributeName atIndex:i effectiveRange:NULL];
    NSAttributedString *line = [s attributedSubstringFromRange:end > i ? NSMakeRange(i, end - i) : NSMakeRange(i, 1)];
    SrTextLayout *l = SIMCreateTextLayout(line, CGSizeMake(b.size.width, 0), 1, p.alignment, p.lineBreakMode);
    sr_context_draw_text(SIMContext(c), l, sr_point(b.origin.x, b.origin.y));
    b.origin.y += sr_text_layout_size(l).height;
    sr_release(l);
    i = next;
  }
  UIGraphicsPopContext();
}
@end

@implementation CAScrollLayer
- (instancetype)init { if ((self = [super init])) { _scrollMode = kCAScrollBoth; self.masksToBounds = YES; } return self; }
- (void)scrollToPoint:(CGPoint)p {
  CGRect b = self.bounds;
  if ([_scrollMode isEqual:kCAScrollBoth] || [_scrollMode isEqual:kCAScrollHorizontally]) b.origin.x = p.x;
  if ([_scrollMode isEqual:kCAScrollBoth] || [_scrollMode isEqual:kCAScrollVertically]) b.origin.y = p.y;
  self.bounds = b;
}
- (void)scrollToRect:(CGRect)r {
  CGRect b = self.bounds;
  CGPoint p = b.origin;
  if (CGRectGetMaxX(r) > CGRectGetMaxX(b)) p.x = CGRectGetMaxX(r) - b.size.width;
  if (r.origin.x < p.x) p.x = r.origin.x;
  if (CGRectGetMaxY(r) > CGRectGetMaxY(b)) p.y = CGRectGetMaxY(r) - b.size.height;
  if (r.origin.y < p.y) p.y = r.origin.y;
  [self scrollToPoint:p];
}
@end
static char kRange;
@implementation CALayer (CALayerDynamicRange)
- (BOOL)wantsExtendedDynamicRangeContent { return [objc_getAssociatedObject(self, &kRange) boolValue]; }
- (void)setWantsExtendedDynamicRangeContent:(BOOL)v { objc_setAssociatedObject(self, &kRange, v ? @YES : nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
@end
@implementation CALayer (CALayerScrolling)
- (CAScrollLayer *)simScroller { CALayer *l = self; while (l && ![l isKindOfClass:[CAScrollLayer class]]) l = l.superlayer; return (CAScrollLayer *)l; }
- (void)scrollPoint:(CGPoint)p { CAScrollLayer *s = self.simScroller; if (s) [s scrollToPoint:[self convertPoint:p toLayer:s]]; }
- (void)scrollRectToVisible:(CGRect)r { CAScrollLayer *s = self.simScroller; if (s) [s scrollToRect:[self convertRect:r toLayer:s]]; }
- (CGRect)visibleRect {
  CGRect r = self.bounds;
  for (CALayer *l = self.superlayer; l && !CGRectIsEmpty(r); l = l.superlayer) if (l.masksToBounds) r = CGRectIntersection(r, [self convertRect:l.bounds fromLayer:l]);
  return CGRectIsNull(r) ? CGRectZero : r;
}
@end

@interface CATiledLayer () <SIMFrameClient>
@end
@implementation CATiledLayer { NSMutableDictionary<NSString *, NSValue *> *_tiles; NSSet *_showing; BOOL _watched; }
+ (CFTimeInterval)fadeDuration { return 0.25; }
- (instancetype)init { if ((self = [super init])) { _tileSize = CGSizeMake(256, 256); _levelsOfDetail = 1; _tiles = [NSMutableDictionary new]; } return self; }
- (void)dealloc { for (NSValue *v in _tiles.allValues) sr_release(v.pointerValue); }
- (void)simForget { for (NSValue *v in _tiles.allValues) sr_release(v.pointerValue); [_tiles removeAllObjects]; _showing = nil; }
- (void)setBounds:(CGRect)b { BOOL same = CGRectEqualToRect(b, self.bounds); [super setBounds:b]; if (!same) [self setNeedsDisplay]; }  // tiles are cut at the edges
- (void)setTileSize:(CGSize)s { _tileSize = s; [self setNeedsDisplay]; }
- (void)setLevelsOfDetail:(size_t)n { _levelsOfDetail = MAX(n, 1u); [self setNeedsDisplay]; }
- (void)setLevelsOfDetailBias:(size_t)n { _levelsOfDetailBias = n; [self setNeedsDisplay]; }
- (void)display {
  [self simForget];
  [self simFill];
  if (!_watched) { _watched = YES; SIMAddFrameClient(self); }
}
- (BOOL)simNeverSettles { return YES; }
- (BOOL)simFrameAtTime:(NSTimeInterval)now {
  if (!self.simOnScreen) { _watched = NO; [self simForget]; [self setNeedsDisplay]; return NO; }
  if (!self.needsDisplay) [self simFill];
  return YES;
}
// Draws the tiles that came into view, and puts all of them together.
- (void)simFill {
  CALayer *top = self;
  while (top.superlayer) top = top.superlayer;
  CGRect b = self.bounds, screen = [self convertRect:top.bounds fromLayer:top], seen = CGRectIntersection(self.visibleRect, screen);
  if (CGRectIsNull(seen) || CGRectIsEmpty(seen) || _tileSize.width < 1 || _tileSize.height < 1) return;
  // Each step of zoom has tiles of its own, half as large.
  CGFloat zoom = screen.size.width > 0 ? top.bounds.size.width / screen.size.width : 1;
  int step = (int)floor(log2(MAX(zoom, 1e-6)) + 0.01), most = (int)_levelsOfDetailBias, least = most - (int)_levelsOfDetail + 1;
  CGFloat scale = (self.contentsScale ?: 1) * exp2(MAX(least, MIN(most, step)));
  CGFloat w = _tileSize.width / scale, h = _tileSize.height / scale;
  NSMutableSet *now = [NSMutableSet new];
  for (long y = (long)floor((seen.origin.y - b.origin.y) / h); y * h < CGRectGetMaxY(seen) - b.origin.y; y++)
    for (long x = (long)floor((seen.origin.x - b.origin.x) / w); x * w < CGRectGetMaxX(seen) - b.origin.x; x++) {
      NSString *key = [NSString stringWithFormat:@"%g %ld %ld", scale, x, y];
      [now addObject:key];
      if (_tiles[key]) continue;
      CGRect r = CGRectIntersection(CGRectMake(b.origin.x + x * w, b.origin.y + y * h, w, h), b);
      SIMCGContext *c = [[SIMCGContext alloc] initTaking:sr_context_create_recording_rect(sr_rect(r.origin.x * scale, r.origin.y * scale, r.size.width * scale, r.size.height * scale))];
      // Apps read the step of zoom from the context's matrix.
      CGContextScaleCTM(c.ref, scale, scale);
      CGContextClipToRect(c.ref, r);
      [self drawInContext:c.ref];
      _tiles[key] = [NSValue valueWithPointer:sr_context_finish_recording(c->_c)];
    }
  if ([now isEqual:_showing]) return;
  _showing = now;
  if (_tiles.count > 4 * now.count + 16)
    for (NSString *k in _tiles.allKeys) if (![now containsObject:k]) { sr_release(_tiles[k].pointerValue); [_tiles removeObjectForKey:k]; }
  SrContext *all = sr_context_create_recording_rect(SIMRect(b));
  sr_context_scale(all, 1 / scale, 1 / scale);
  for (NSString *k in now) sr_context_draw_picture(all, _tiles[k].pointerValue);
  SrPicture *p = sr_context_finish_recording(all);
  sr_layer_set_picture(self.srLayer, p);
  sr_release(p); sr_release(all);
}
@end
