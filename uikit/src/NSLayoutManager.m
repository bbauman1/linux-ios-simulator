// TextKit 1 layout. The renderer lays text out; this cuts it into pieces where the text has to go around something.
#import "UIKitPrivate.h"

/// Text that one of the renderer's layouts holds: usually all of it, otherwise one line.
@interface SIMTextPiece : NSObject {
 @public
  SrTextLayout *_layout;
  NSRange _chars;
  CGPoint _at;  // of the layout's corner in the container
}
@end
@implementation SIMTextPiece
- (void)dealloc { if (_layout) sr_release(_layout); }
@end
typedef struct { NSUInteger piece; int32_t index; NSUInteger container; NSRange range; CGRect fragment, used; CGFloat baseline; } SIMTextLine;  // baseline from the fragment's top

#pragma mark Container
typedef struct { double top, bottom, left, right; SrPoint at, from; } SIMBand;
static void BandLine(SIMBand *b, SrPoint q) {
  SrPoint p = b->at;
  b->at = q;
  if (MAX(p.y, q.y) < b->top || MIN(p.y, q.y) > b->bottom) return;
  double x[2] = {p.x, q.x}, y[2] = {p.y, q.y};
  for (int i = 0; i < 2; i++) {
    double at = MAX(b->top, MIN(b->bottom, y[i])), v = y[0] == y[1] ? x[i] : x[0] + (x[1] - x[0]) * (at - y[0]) / (y[1] - y[0]);
    b->left = MIN(b->left, v); b->right = MAX(b->right, v);
  }
}
static void BandVisit(void *user, SrPathElement e, const SrPoint *q) {
  SIMBand *b = user;
  SrPoint p = b->at;
  switch (e) {
    case SR_PATH_MOVE: b->at = b->from = q[0]; break;
    case SR_PATH_LINE: BandLine(b, q[0]); break;
    case SR_PATH_CLOSE: BandLine(b, b->from); break;
    case SR_PATH_QUAD: for (int i = 1; i <= 16; i++) { double t = i / 16.0, u = 1 - t; BandLine(b, sr_point(u * u * p.x + 2 * u * t * q[0].x + t * t * q[1].x, u * u * p.y + 2 * u * t * q[0].y + t * t * q[1].y)); } break;
    case SR_PATH_CUBIC:
      for (int i = 1; i <= 24; i++) {
        double t = i / 24.0, u = 1 - t, a = u * u * u, c = 3 * u * u * t, d = 3 * u * t * t, f = t * t * t;
        BandLine(b, sr_point(a * p.x + c * q[0].x + d * q[1].x + f * q[2].x, a * p.y + c * q[0].y + d * q[1].y + f * q[2].y));
      }
      break;
  }
}
@implementation NSTextContainer
- (instancetype)initWithSize:(CGSize)s { if ((self = [super init])) { _size = s; _lineFragmentPadding = 5; _exclusionPaths = @[]; } return self; }
- (instancetype)init { return [self initWithSize:CGSizeZero]; }
- (void)setSize:(CGSize)s { if (CGSizeEqualToSize(s, _size)) return; _size = s; [_layoutManager textContainerChangedGeometry:self]; }
- (void)setLineFragmentPadding:(CGFloat)p { _lineFragmentPadding = p; [_layoutManager textContainerChangedGeometry:self]; }
- (void)setLineBreakMode:(NSLineBreakMode)m { _lineBreakMode = m; [_layoutManager textContainerChangedGeometry:self]; }
- (void)setMaximumNumberOfLines:(NSUInteger)n { _maximumNumberOfLines = n; [_layoutManager textContainerChangedGeometry:self]; }
- (void)setExclusionPaths:(NSArray *)p { _exclusionPaths = [p copy] ?: @[]; [_layoutManager textContainerChangedGeometry:self]; }
- (void)replaceLayoutManager:(NSLayoutManager *)l {
  NSLayoutManager *old = _layoutManager;
  if (l == old) return;
  NSTextStorage *s = old.textStorage;
  for (NSTextContainer *c in old.textContainers) { [old removeTextContainerAtIndex:0]; [l addTextContainer:c]; }
  if (s) { [s removeLayoutManager:old]; [s addLayoutManager:l]; }
}
- (BOOL)isSimpleRectangularTextContainer { return !_exclusionPaths.count && ![self simShapesLines]; }
- (BOOL)simShapesLines {
  SEL s = @selector(lineFragmentRectForProposedRect:atIndex:writingDirection:remainingRect:);
  return [self methodForSelector:s] != [NSTextContainer instanceMethodForSelector:s];
}
- (CGRect)lineFragmentRectForProposedRect:(CGRect)r atIndex:(NSUInteger)i writingDirection:(NSWritingDirection)d remainingRect:(CGRect *)rest {
  if (rest) *rest = CGRectZero;
  double left = r.origin.x, right = CGRectGetMaxX(r), end = right;
  if (_size.width > 0 && _size.width < 1e6) { left = MAX(left, 0); end = right = MIN(right, _size.width); }
  if (_size.height > 0 && _size.height < 1e6 && CGRectGetMaxY(r) > _size.height + 1e-6) return CGRectZero;
  // Each path takes away everything between its leftmost and rightmost point beside the line.
  NSUInteger n = _exclusionPaths.count;
  SIMBand *bands = calloc(MAX(n, 1), sizeof *bands);
  for (NSUInteger k = 0; k < n; k++) {
    bands[k] = (SIMBand){.top = r.origin.y, .bottom = CGRectGetMaxY(r), .left = INFINITY, .right = -INFINITY};
    sr_path_visit(SIMPath([_exclusionPaths[k] CGPath]), BandVisit, &bands[k]);
    BandLine(&bands[k], bands[k].from);
  }
  const double least = 2 * _lineFragmentPadding + 10;
  for (BOOL again = YES; again;) {
    again = NO;
    right = end;
    for (NSUInteger k = 0; k < n; k++) if (bands[k].right > left && bands[k].left < right) {
      if (bands[k].left - left < least) { left = bands[k].right; again = YES; break; }
      right = bands[k].left;
    }
  }
  free(bands);
  if (right - left < MIN(least, r.size.width)) return CGRectZero;
  if (rest && right < end) *rest = CGRectMake(right, r.origin.y, end - right, r.size.height);
  return CGRectMake(left, r.origin.y, right - left, r.size.height);
}
@end

#pragma mark Layout manager
@implementation NSLayoutManager {
  NSMutableArray<NSTextContainer *> *_containers;
  NSDictionary<NSNumber *, NSAttributedString *> *_markers;  // of lists, by where their paragraph starts
  NSMutableArray<SIMTextPiece *> *_pieces;  // nil: to be made
  NSMutableData *_lines;
  CGGlyph *_glyphs;
  NSGlyphProperty *_properties;
  NSUInteger _glyphCount, _laidTo;
  BOOL _glyphsReady, _busy, _making;
  __weak NSTextStorage *_textStorage;
}
- (instancetype)init { if ((self = [super init])) { _containers = [NSMutableArray new]; _usesFontLeading = YES; _lines = [NSMutableData new]; } return self; }
- (void)dealloc { free(_glyphs); free(_properties); }
- (NSTextStorage *)textStorage { return _textStorage; }
- (NSTextStorage *)simStorage { return _textStorage; }
- (void)setSimStorage:(NSTextStorage *)s { _textStorage = s; }
- (void)setDelegate:(id<NSLayoutManagerDelegate>)d { _delegate = d; [self simStorageChanged]; }
- (void)setTextStorage:(NSTextStorage *)s { if (s) [s addLayoutManager:self]; else [_textStorage removeLayoutManager:self]; }
- (void)replaceTextStorage:(NSTextStorage *)s { for (NSLayoutManager *l in _textStorage.layoutManagers) { [l.textStorage removeLayoutManager:l]; [s addLayoutManager:l]; } }
- (void)simDropLayout { _pieces = nil; _lines.length = 0; _laidTo = 0; }
- (void)simStorageChanged {
  _glyphsReady = NO;
  [self simDropLayout];
  if ([_delegate respondsToSelector:@selector(layoutManagerDidInvalidateLayout:)]) [_delegate layoutManagerDidInvalidateLayout:self];
  for (NSTextContainer *c in _containers) [c.simView simTextChanged];
}
- (void)processEditingForTextStorage:(NSTextStorage *)s edited:(NSTextStorageEditActions)m range:(NSRange)r changeInLength:(NSInteger)d invalidatedRange:(NSRange)i { [self simStorageChanged]; }
- (void)textContainerChangedGeometry:(NSTextContainer *)c { [self simStorageChanged]; }
- (NSArray *)textContainers { return [_containers copy]; }
- (void)addTextContainer:(NSTextContainer *)c { [self insertTextContainer:c atIndex:_containers.count]; }
- (void)insertTextContainer:(NSTextContainer *)c atIndex:(NSUInteger)i { [_containers insertObject:c atIndex:i]; c.layoutManager = self; [self simStorageChanged]; }
- (void)removeTextContainerAtIndex:(NSUInteger)i { _containers[i].layoutManager = nil; [_containers removeObjectAtIndex:i]; [self simStorageChanged]; }

#pragma mark Glyphs
// Glyphs stand for UTF-16 units one to one; the second half of a pair has a null glyph.
- (void)makeGlyphs {
  if (_glyphsReady || _making) return;
  _making = YES;
  NSString *s = _textStorage.string;
  NSUInteger n = _glyphCount = s.length;
  _glyphs = realloc(_glyphs, MAX(n, 1) * sizeof *_glyphs);
  _properties = realloc(_properties, MAX(n, 1) * sizeof *_properties);
  unichar *c = malloc(MAX(n, 1) * sizeof *c);
  NSUInteger *index = malloc(MAX(n, 1) * sizeof *index);
  [s getCharacters:c range:NSMakeRange(0, n)];
  BOOL asks = [_delegate respondsToSelector:@selector(layoutManager:shouldGenerateGlyphs:properties:characterIndexes:font:forGlyphRange:)];
  for (NSUInteger i = 0; i < n; i++) {
    unichar u = c[i];
    index[i] = i;
    _properties[i] = u < 32 || (u >= 0x7F && u < 0xA0) || u == 0x2028 || u == 0x2029 || u == NSAttachmentCharacter ? NSGlyphPropertyControlCharacter : u == ' ' || u == 0xA0 || u == 0x3000 ? NSGlyphPropertyElastic : u >= 0xDC00 && u < 0xE000 ? NSGlyphPropertyNull : 0;
  }
  for (NSUInteger i = 0; i < n;) {
    NSRange r;
    UIFont *f = [_textStorage attribute:NSFontAttributeName atIndex:i longestEffectiveRange:&r inRange:NSMakeRange(i, n - i)] ?: [UIFont systemFontOfSize:12];
    sr_font_glyphs(f.srFont, c + r.location, _glyphs + r.location, (int32_t)r.length);
    for (NSUInteger k = r.location; k < NSMaxRange(r); k++) if (_properties[k] & (NSGlyphPropertyNull | NSGlyphPropertyControlCharacter)) _glyphs[k] = 0;
    // The delegate answers by calling setGlyphs:… for the range, or with 0 to leave it as it is.
    if (asks) {
      CGGlyph *g = malloc(r.length * sizeof *g);
      NSGlyphProperty *p = malloc(r.length * sizeof *p);
      memcpy(g, _glyphs + r.location, r.length * sizeof *g); memcpy(p, _properties + r.location, r.length * sizeof *p);
      [_delegate layoutManager:self shouldGenerateGlyphs:g properties:p characterIndexes:index + r.location font:f forGlyphRange:r];
      free(g); free(p);
    }
    i = NSMaxRange(r);
  }
  free(c); free(index);
  _making = NO; _glyphsReady = YES;
}
- (void)setGlyphs:(const CGGlyph *)g properties:(const NSGlyphProperty *)p characterIndexes:(const NSUInteger *)c font:(UIFont *)f forGlyphRange:(NSRange)r {
  NSUInteger next = r.location;
  for (NSUInteger i = 0; i < r.length; i++) {
    if (c[i] >= _glyphCount) break;
    for (; next < c[i]; next++) { _glyphs[next] = 0; _properties[next] = NSGlyphPropertyNull; }  // characters without a glyph
    _glyphs[c[i]] = g[i]; _properties[c[i]] = p[i];
    next = c[i] + 1;
  }
}
- (NSUInteger)numberOfGlyphs { return _textStorage.length; }
- (BOOL)notShownAttributeForGlyphAtIndex:(NSUInteger)i { return NO; }
- (BOOL)isValidGlyphIndex:(NSUInteger)i { return i < _textStorage.length; }
- (CGGlyph)CGGlyphAtIndex:(NSUInteger)i { return [self CGGlyphAtIndex:i isValidIndex:NULL]; }
- (CGGlyph)CGGlyphAtIndex:(NSUInteger)i isValidIndex:(BOOL *)v { [self makeGlyphs]; BOOL ok = i < _glyphCount; if (v) *v = ok; return ok ? _glyphs[i] : 0; }
- (NSGlyphProperty)propertyForGlyphAtIndex:(NSUInteger)i { [self makeGlyphs]; return i < _glyphCount ? _properties[i] : 0; }
- (NSUInteger)getGlyphsInRange:(NSRange)r glyphs:(CGGlyph *)g properties:(NSGlyphProperty *)p characterIndexes:(NSUInteger *)c bidiLevels:(unsigned char *)b {
  [self makeGlyphs];
  r = NSIntersectionRange(r, NSMakeRange(0, _glyphCount));
  for (NSUInteger i = 0; i < r.length; i++) {
    if (g) g[i] = _glyphs[r.location + i];
    if (p) p[i] = _properties[r.location + i];
    if (c) c[i] = r.location + i;
    if (b) b[i] = 0;
  }
  return r.length;
}
- (void)invalidateGlyphsForCharacterRange:(NSRange)r changeInLength:(NSInteger)d actualCharacterRange:(NSRange *)a { if (a) *a = r; _glyphsReady = NO; [self simDropLayout]; }

// The text to lay out, after the delegate's changes to glyphs.
- (NSAttributedString *)shownText {
  NSAttributedString *s = _textStorage ?: [NSAttributedString new];
  s = [_containers.firstObject.simView simShown:s] ?: s;
  id<NSLayoutManagerDelegate> d = _delegate;
  BOOL acts = [d respondsToSelector:@selector(layoutManager:shouldUseAction:forControlCharacterAtIndex:)], sizes = [d respondsToSelector:@selector(layoutManager:boundingBoxForControlGlyphAtIndex:forTextContainer:proposedLineFragment:glyphPosition:characterIndex:)];
  if (!acts && ![d respondsToSelector:@selector(layoutManager:shouldGenerateGlyphs:properties:characterIndexes:font:forGlyphRange:)]) return s;
  [self makeGlyphs];
  NSMutableAttributedString *m = nil;
  for (NSUInteger i = 0; i < MIN(_glyphCount, s.length); i++) {
    unichar u = [s.string characterAtIndex:i];
    NSGlyphProperty p = _properties[i];
    if (!(p & (NSGlyphPropertyNull | NSGlyphPropertyControlCharacter)) || (u == NSAttachmentCharacter && !(p & NSGlyphPropertyNull)) || (u >= 0xDC00 && u < 0xE000 && i && !(_properties[i - 1] & NSGlyphPropertyNull))) continue;
    BOOL end = u == '\n' || u == '\r' || u == 0x2029;
    NSControlCharacterAction usual = end ? NSControlCharacterActionParagraphBreak : u == '\t' ? NSControlCharacterActionHorizontalTab : u == 0x2028 || u == '\v' ? NSControlCharacterActionLineBreak : u == '\f' ? NSControlCharacterActionContainerBreak : NSControlCharacterActionZeroAdvancement, a = usual;
    if (!(p & NSGlyphPropertyNull) && acts) a = [d layoutManager:self shouldUseAction:usual forControlCharacterAtIndex:i];
    if (a == usual && (end || u == '\t' || u == 0x2028) && !(p & NSGlyphPropertyNull)) continue;
    if (!m) m = [s mutableCopy];
    NSString *to = p & NSGlyphPropertyNull || a & NSControlCharacterActionZeroAdvancement ? @"\u200B" : a & NSControlCharacterActionWhitespace ? @" " : a & NSControlCharacterActionHorizontalTab ? @"\t" : a & NSControlCharacterActionLineBreak ? @"\u2028" : a & NSControlCharacterActionParagraphBreak ? @"\n" : @"\u200B";
    NSRange one = NSMakeRange(i, 1);
    [m replaceCharactersInRange:one withString:to];
    if ([to isEqualToString:@" "] && sizes) {
      UIFont *f = [m attribute:NSFontAttributeName atIndex:i effectiveRange:NULL] ?: [UIFont systemFontOfSize:12];
      CGFloat w = [d layoutManager:self boundingBoxForControlGlyphAtIndex:i forTextContainer:_containers.firstObject proposedLineFragment:(CGRect){CGPointZero, _containers.firstObject.size} glyphPosition:CGPointZero characterIndex:i].size.width;
      uint16_t space = ' ', g; double natural = 0;
      if (sr_font_glyphs(f.srFont, &space, &g, 1)) sr_font_advances(f.srFont, &g, &natural, 1);
      [m addAttribute:NSKernAttributeName value:@(w - natural) range:one];
    }
  }
  return m ?: s;
}

#pragma mark Laying out
static double Limit(double v) { return v > 0 && v < 1e6 ? v : 0; }
static BOOL Cuts(NSLineBreakMode m) { return m == NSLineBreakByTruncatingHead || m == NSLineBreakByTruncatingMiddle || m == NSLineBreakByTruncatingTail; }
- (void)addLine:(SIMTextLine)l { [_lines appendBytes:&l length:sizeof l]; }
- (const SIMTextLine *)lineTable:(NSUInteger *)n { [self lay]; *n = _lines.length / sizeof(SIMTextLine); return _lines.bytes; }
// Room for the markers of lists, and what they say. 36 points a level, with the marker 25 before the text: from memory, as AppKit does.
static const CGFloat kListStep = 36, kListGap = 25;
- (NSAttributedString *)simListed:(NSAttributedString *)s {
  _markers = nil;
  if (!_simDrawsLists) return s;
  __block BOOL any = NO;
  [s enumerateAttribute:NSParagraphStyleAttributeName inRange:NSMakeRange(0, s.length) options:0 usingBlock:^(NSParagraphStyle *p, NSRange r, BOOL *stop) { if (p.textLists.count) any = *stop = YES; }];
  if (!any) return s;
  NSMutableAttributedString *m = [s mutableCopy];
  NSMutableDictionary<NSNumber *, id> *found = [NSMutableDictionary new];
  NSMutableArray<NSNumber *> *counts = [NSMutableArray new];
  NSArray<NSTextList *> *before = @[];
  for (NSUInteger at = 0; at < s.length;) {
    NSRange para = [s.string paragraphRangeForRange:NSMakeRange(at, 0)];
    NSDictionary *a = [s attributesAtIndex:para.location effectiveRange:NULL];
    NSParagraphStyle *style = a[NSParagraphStyleAttributeName];
    NSArray<NSTextList *> *lists = style.textLists ?: @[];
    // An item counts on from the one before if that is in the same list, however deep.
    NSUInteger same = 0;
    while (same < lists.count && same < before.count && [lists[same] isEqual:before[same]]) same++;
    if (counts.count > same) [counts removeObjectsInRange:NSMakeRange(same, counts.count - same)];
    if (lists.count && same == lists.count) counts[same - 1] = @(counts[same - 1].integerValue + 1);
    for (NSUInteger i = same; i < lists.count; i++) [counts addObject:@(lists[i].startingItemNumber)];
    before = lists;
    at = NSMaxRange(para);
    // Text imported from elsewhere can have its markers already, between tabs.
    if (!lists.count || [s.string characterAtIndex:para.location] == '\t') continue;
    NSMutableParagraphStyle *p = [style mutableCopy];
    CGFloat room = kListStep * lists.count;
    p.firstLineHeadIndent = MAX(p.firstLineHeadIndent, room);
    p.headIndent = MAX(p.headIndent, room);
    [m addAttribute:NSParagraphStyleAttributeName value:p range:para];
    NSMutableDictionary *look = [NSMutableDictionary new];
    for (NSString *k in @[ NSFontAttributeName, NSForegroundColorAttributeName ]) look[k] = a[k];
    found[@(para.location)] = [[NSAttributedString alloc] initWithString:[lists.lastObject markerForItemNumber:counts.lastObject.integerValue] attributes:look];
  }
  _markers = found;
  return m;
}
- (void)simDrawMarkers:(NSRange)r at:(CGPoint)o {
  for (NSNumber *k in _markers) {
    NSUInteger i = k.unsignedIntegerValue;
    if (!NSLocationInRange(i, r)) continue;
    for (SIMTextPiece *p in _pieces) {
      if (!NSLocationInRange(i, p->_chars)) continue;
      int64_t in = (int64_t)(i - p->_chars.location);
      SrTextLine line;
      int32_t n = 0;
      while (sr_text_layout_line(p->_layout, n, &line) && in >= line.range.location + line.range.length) n++;
      CGFloat x = sr_text_layout_caret(p->_layout, in).origin.x;
      NSAttributedString *mark = _markers[k];
      UIFont *f = [mark attribute:NSFontAttributeName atIndex:0 effectiveRange:NULL] ?: [UIFont systemFontOfSize:12];
      CGFloat wide = mark.size.width;
      // Right-to-left text starts at its right end. A long number grows away from the text.
      BOOL flip = x > line.rect.origin.x + line.rect.size.width / 2 && line.rect.size.width > 0;
      CGFloat gap = MAX(kListGap, wide + 5);
      [mark drawAtPoint:CGPointMake(o.x + p->_at.x + (flip ? x + gap - wide : x - gap), o.y + p->_at.y + line.baseline - f.ascender)];
      break;
    }
  }
}
- (void)lay {
  if (_pieces || _busy) return;
  _busy = YES;
  _pieces = [NSMutableArray new];
  _lines.length = 0;
  id<NSLayoutManagerDelegate> d = _delegate;
  NSAttributedString *s = [self simListed:[self shownText]];
  NSTextContainer *c = _containers.firstObject;
  BOOL simple = _containers.count < 2 && !c.exclusionPaths.count && ![c simShapesLines]
      && ![d respondsToSelector:@selector(layoutManager:shouldSetLineFragmentRect:lineFragmentUsedRect:baselineOffset:inTextContainer:forGlyphRange:)]
      && ![d respondsToSelector:@selector(layoutManager:lineSpacingAfterGlyphAtIndex:withProposedLineFragmentRect:)]
      && ![d respondsToSelector:@selector(layoutManager:paragraphSpacingAfterGlyphAtIndex:withProposedLineFragmentRect:)]
      && ![d respondsToSelector:@selector(layoutManager:paragraphSpacingBeforeGlyphAtIndex:withProposedLineFragmentRect:)];
  SIMLaidOutFrom = 0;
  if (c && simple) {
    SIMLaidOutContainer = c;
    double w = Limit(c.size.width), pad = c.lineFragmentPadding;
    SIMTextPiece *p = [SIMTextPiece new];
    p->_layout = SIMCreateTextLayout(s, CGSizeMake(w ? MAX(1, w - 2 * pad) : 0, Limit(c.size.height)), (NSInteger)c.maximumNumberOfLines, NSTextAlignmentNatural, c.lineBreakMode);
    p->_chars = NSMakeRange(0, s.length);
    p->_at = CGPointMake(pad, 0);
    [_pieces addObject:p];
    double full = w ?: SIMTextWidth(p->_layout, s.string, 0, YES) + 2 * pad;
    SrTextLine t;
    for (int32_t i = 0; sr_text_layout_line(p->_layout, i, &t); i++) {
      if (!t.range.length && s.length) continue;  // the empty line after a final newline
      _laidTo = (NSUInteger)(t.range.location + t.range.length);
      [self addLine:(SIMTextLine){0, i, 0, NSMakeRange((NSUInteger)t.range.location, (NSUInteger)t.range.length), CGRectMake(0, t.rect.origin.y, full, t.rect.size.height), CGRectMake(t.rect.origin.x, t.rect.origin.y, t.rect.size.width + 2 * pad, t.rect.size.height), t.baseline - t.rect.origin.y}];
    }
    // Spacing below a line belongs to the line.
    SIMTextLine *all = _lines.mutableBytes;
    for (NSUInteger k = 0; k + 1 < _lines.length / sizeof *all; k++) all[k].fragment.size.height = all[k + 1].fragment.origin.y - all[k].fragment.origin.y;
  } else if (c) [self layLines:s];
  SIMLaidOutContainer = nil; SIMLaidOutFrom = 0;
  _busy = NO;
  if ([d respondsToSelector:@selector(layoutManager:didCompleteLayoutForTextContainer:atEnd:)])
    for (NSTextContainer *x in _containers.copy) [d layoutManager:self didCompleteLayoutForTextContainer:x atEnd:x == _containers.lastObject || NSMaxRange([self glyphRangeForTextContainer:x]) >= s.length];
}
// The rest of a paragraph, as text of its own.
static NSAttributedString *Rest(NSAttributedString *s, NSUInteger from, NSRange para) {
  NSMutableAttributedString *m = [[s attributedSubstringFromRange:NSMakeRange(from, NSMaxRange(para) - from)] mutableCopy];
  NSParagraphStyle *old = [s attribute:NSParagraphStyleAttributeName atIndex:para.location effectiveRange:NULL];
  if (!old) return m;
  NSMutableParagraphStyle *p = [old mutableCopy];
  p.paragraphSpacingBefore = p.paragraphSpacing = p.lineSpacing = 0;
  if (from > para.location) p.firstLineHeadIndent = p.headIndent;
  [m addAttribute:NSParagraphStyleAttributeName value:p range:NSMakeRange(0, m.length)];
  return m;
}
// One line at a time, each in the space that its container gives it.
- (void)layLines:(NSAttributedString *)s {
  id<NSLayoutManagerDelegate> d = _delegate;
  BOOL sets = [d respondsToSelector:@selector(layoutManager:shouldSetLineFragmentRect:lineFragmentUsedRect:baselineOffset:inTextContainer:forGlyphRange:)],
      between = [d respondsToSelector:@selector(layoutManager:lineSpacingAfterGlyphAtIndex:withProposedLineFragmentRect:)],
      after = [d respondsToSelector:@selector(layoutManager:paragraphSpacingAfterGlyphAtIndex:withProposedLineFragmentRect:)],
      before = [d respondsToSelector:@selector(layoutManager:paragraphSpacingBeforeGlyphAtIndex:withProposedLineFragmentRect:)];
  NSUInteger at = 0, n = s.length;
  for (NSUInteger ci = 0; ci < _containers.count && at < n; ci++) {
    NSTextContainer *c = _containers[ci];
    double w = Limit(c.size.width) ?: 1e5, h = Limit(c.size.height) ?: INFINITY, pad = c.lineFragmentPadding, y = 0, row = 0;
    BOOL last = ci + 1 == _containers.count;
    NSUInteger rows = 0;
    CGRect rest = CGRectZero;
    for (int tries = 0; at < n && tries < 100000; tries++) {
      NSRange para = [s.string paragraphRangeForRange:NSMakeRange(at, 0)];
      NSParagraphStyle *style = [s attribute:NSParagraphStyleAttributeName atIndex:para.location effectiveRange:NULL];
      NSAttributedString *text = Rest(s, at, para);
      if (CGRectIsEmpty(rest)) {
        if (at == para.location && at > 0 && rows > 0 && row == 0) y += before ? [d layoutManager:self paragraphSpacingBeforeGlyphAtIndex:at withProposedLineFragmentRect:CGRectMake(0, y, w, 0)] : style.paragraphSpacingBefore;
        row = -1;  // paragraph spacing is added once
      }
      // The line's height decides what is beside it.
      SIMLaidOutContainer = c; SIMLaidOutFrom = at;
      SrTextLayout *l = SIMCreateTextLayout(text, CGSizeMake(MAX(1, w - 2 * pad), 0), 1, NSTextAlignmentNatural, NSLineBreakByCharWrapping);
      SrTextLine t;
      double tall = sr_text_layout_line(l, 0, &t) ? t.rect.size.height : 0;
      sr_release(l);
      if (tall <= 0 || y + tall > h + 1e-6) break;
      CGRect more = CGRectZero, box = [c lineFragmentRectForProposedRect:CGRectIsEmpty(rest) ? CGRectMake(0, y, w, tall) : rest atIndex:at writingDirection:NSWritingDirectionLeftToRight remainingRect:&more];
      if (box.size.width < 2 * pad + 1) {
        if (CGRectIsEmpty(rest)) y += 1; else { y += MAX(row, 0); rest = CGRectZero; rows++; row = 0; }
        continue;
      }
      BOOL firstInRow = CGRectIsEmpty(rest);
      if (box.origin.y != y && firstInRow) y = box.origin.y;
      // The last line that fits shows where text is missing.
      BOOL cut = last && Cuts(c.lineBreakMode) && CGRectIsEmpty(more) && ((c.maximumNumberOfLines && rows + 1 >= c.maximumNumberOfLines) || y + 2 * tall > h);
      SIMTextPiece *p = [SIMTextPiece new];
      NSAttributedString *shown = cut ? [s attributedSubstringFromRange:NSMakeRange(at, n - at)] : text;
      p->_layout = SIMCreateTextLayout(shown, CGSizeMake(box.size.width - 2 * pad, 0), 1, NSTextAlignmentNatural, cut ? c.lineBreakMode : NSLineBreakByWordWrapping);
      if (!sr_text_layout_line(p->_layout, 0, &t) || t.range.length <= 0) break;
      if (!cut) {
        // A layout's last line may claim the text that it leaves out, so a layout with one more line says where this one ends.
        SrTextLayout *two = SIMCreateTextLayout(text, CGSizeMake(box.size.width - 2 * pad, 0), 2, NSTextAlignmentNatural, NSLineBreakByWordWrapping);
        SrTextLine first;
        if (sr_text_layout_line(two, 0, &first) && first.range.length > 0) t.range.length = MIN(t.range.length, first.range.length);
        sr_release(two);
      }
      NSUInteger length = MIN((NSUInteger)t.range.length, n - at);
      BOOL ends = at + length >= NSMaxRange(para);
      CGRect fragment = CGRectMake(box.origin.x, y, box.size.width, t.rect.size.height);
      double extra = 0;
      if (at + length < n) {
        UIFont *f = [s attribute:NSFontAttributeName atIndex:at effectiveRange:NULL];
        extra = between ? [d layoutManager:self lineSpacingAfterGlyphAtIndex:at + length - 1 withProposedLineFragmentRect:fragment] : MAX(0, style.lineSpacing) + f.simLineGap;
        if (ends) extra += after ? [d layoutManager:self paragraphSpacingAfterGlyphAtIndex:at + length - 1 withProposedLineFragmentRect:fragment] : style.paragraphSpacing;
      }
      CGRect used = CGRectMake(box.origin.x + t.rect.origin.x, y, t.rect.size.width + 2 * pad, t.rect.size.height);
      fragment.size.height += extra;
      CGFloat base = t.baseline - t.rect.origin.y, was = base;
      if (sets) [d layoutManager:self shouldSetLineFragmentRect:&fragment lineFragmentUsedRect:&used baselineOffset:&base inTextContainer:c forGlyphRange:NSMakeRange(at, length)];
      p->_chars = NSMakeRange(at, length);
      p->_at = CGPointMake(used.origin.x - t.rect.origin.x + pad, fragment.origin.y - t.rect.origin.y + base - was);
      [_pieces addObject:p];
      [self addLine:(SIMTextLine){_pieces.count - 1, 0, ci, p->_chars, fragment, used, base}];
      at += length;
      _laidTo = at;
      row = MAX(row, fragment.size.height);
      if (!CGRectIsEmpty(more) && !ends) { rest = more; continue; }
      y = MAX(y + row, CGRectGetMaxY(fragment));
      rest = CGRectZero; row = 0; rows++;
      if (c.maximumNumberOfLines && rows >= c.maximumNumberOfLines) break;
    }
  }
}

#pragma mark What the text view asks
- (NSUInteger)lineOf:(NSUInteger)i {
  NSUInteger n;
  const SIMTextLine *l = [self lineTable:&n];
  for (NSUInteger k = 0; k < n; k++) if (i < NSMaxRange(l[k].range)) return k;
  return n ? n - 1 : NSNotFound;
}
- (SIMTextPiece *)pieceOf:(NSUInteger)i {
  NSUInteger k = [self lineOf:i];
  return k == NSNotFound ? _pieces.firstObject : _pieces[((const SIMTextLine *)_lines.bytes)[k].piece];
}
- (CGRect)simCaretAt:(NSUInteger)i {
  SIMTextPiece *p = [self pieceOf:i];
  if (!p) return CGRectZero;
  SrRect r = sr_text_layout_caret(p->_layout, (int64_t)(i - MIN(i, p->_chars.location)));
  return CGRectMake(p->_at.x + r.origin.x, p->_at.y + r.origin.y, r.size.width, r.size.height);
}
- (CGRect)simAttachmentFrame:(NSUInteger)i room:(NSTextAttachment *)a {
  NSUInteger k = [self lineOf:i], n;
  const SIMTextLine *l = [self lineTable:&n];
  if (k == NSNotFound || !NSLocationInRange(i, l[k].range)) return CGRectNull;
  CGRect b = a.bounds;
  return CGRectMake([self simCaretAt:i].origin.x + b.origin.x, l[k].fragment.origin.y + l[k].baseline - b.origin.y - b.size.height, b.size.width, b.size.height);
}
- (NSRange)simWordAt:(NSUInteger)i {
  SIMTextPiece *p = [self pieceOf:i];
  if (!p) return NSMakeRange(i, 0);
  SrRange w = sr_text_layout_word_at(p->_layout, (int64_t)(i - MIN(i, p->_chars.location)));
  return NSMakeRange((NSUInteger)w.location + p->_chars.location, (NSUInteger)w.length);
}
- (NSUInteger)simIndexAt:(CGPoint)q in:(NSTextContainer *)c {
  NSUInteger n, ci = [_containers indexOfObjectIdenticalTo:c];
  const SIMTextLine *l = [self lineTable:&n];
  SIMTextPiece *p = _pieces.firstObject;
  if (_pieces.count > 1) {
    double best = INFINITY;
    for (NSUInteger k = 0; k < n; k++) {
      if (l[k].container != ci) continue;
      CGRect f = l[k].fragment;
      double dy = MAX(0, MAX(f.origin.y - q.y, q.y - CGRectGetMaxY(f))), dx = MAX(0, MAX(f.origin.x - q.x, q.x - CGRectGetMaxX(f))), far = dy * 1e4 + dx;
      if (far < best) { best = far; p = _pieces[l[k].piece]; }
    }
  }
  if (!p) return 0;
  int64_t i = sr_text_layout_index_at(p->_layout, sr_point(q.x - p->_at.x, q.y - p->_at.y));
  return p->_chars.location + MIN((NSUInteger)MAX(0, i), p->_chars.length);
}

#pragma mark Questions
- (NSUInteger)firstUnlaidCharacterIndex { return _pieces ? _laidTo : 0; }
- (NSUInteger)firstUnlaidGlyphIndex { return self.firstUnlaidCharacterIndex; }
- (BOOL)hasNonContiguousLayout { return NO; }
- (void)ensureGlyphsForCharacterRange:(NSRange)r { [self makeGlyphs]; }
- (void)ensureGlyphsForGlyphRange:(NSRange)r { [self makeGlyphs]; }
- (void)ensureLayoutForCharacterRange:(NSRange)r { [self lay]; }
- (void)ensureLayoutForGlyphRange:(NSRange)r { [self lay]; }
- (void)ensureLayoutForBoundingRect:(CGRect)b inTextContainer:(NSTextContainer *)c { [self lay]; }
- (void)ensureLayoutForTextContainer:(NSTextContainer *)c { [self lay]; }
- (void)invalidateLayoutForCharacterRange:(NSRange)r actualCharacterRange:(NSRange *)a { if (a) *a = r; [self simStorageChanged]; }
- (void)invalidateDisplayForCharacterRange:(NSRange)r { for (NSTextContainer *c in _containers) [c.simView simTextChanged]; }
- (void)invalidateDisplayForGlyphRange:(NSRange)r { [self invalidateDisplayForCharacterRange:r]; }
- (NSRange)glyphRangeForTextContainer:(NSTextContainer *)c {
  NSUInteger n, ci = [_containers indexOfObjectIdenticalTo:c];
  const SIMTextLine *l = [self lineTable:&n];
  NSRange all = NSMakeRange(0, 0);
  for (NSUInteger k = 0; k < n; k++) if (l[k].container == ci) all = all.length ? NSUnionRange(all, l[k].range) : l[k].range;
  return all;
}
- (NSRange)glyphRangeForCharacterRange:(NSRange)r actualCharacterRange:(NSRange *)a { if (a) *a = r; return r; }
- (NSRange)characterRangeForGlyphRange:(NSRange)r actualGlyphRange:(NSRange *)a { if (a) *a = r; return r; }
- (NSUInteger)glyphIndexForCharacterAtIndex:(NSUInteger)i { return i; }
- (NSUInteger)characterIndexForGlyphAtIndex:(NSUInteger)i { return i; }
- (NSTextContainer *)textContainerForGlyphAtIndex:(NSUInteger)i effectiveRange:(NSRange *)r {
  NSUInteger k = [self lineOf:i], n;
  const SIMTextLine *l = [self lineTable:&n];
  if (k == NSNotFound || !NSLocationInRange(i, l[k].range)) { if (r) *r = NSMakeRange(0, 0); return nil; }
  NSTextContainer *c = _containers[l[k].container];
  if (r) *r = [self glyphRangeForTextContainer:c];
  return c;
}
- (NSTextContainer *)textContainerForGlyphAtIndex:(NSUInteger)i effectiveRange:(NSRange *)r withoutAdditionalLayout:(BOOL)w { return [self textContainerForGlyphAtIndex:i effectiveRange:r]; }
- (CGFloat)simEmptyHeight:(NSTextContainer *)c { UIFont *f = c.simView.typingAttributes[NSFontAttributeName] ?: [UIFont systemFontOfSize:12]; return f.lineHeight + f.simLineGap; }
- (CGRect)usedRectForTextContainer:(NSTextContainer *)c {
  NSUInteger n, ci = [_containers indexOfObjectIdenticalTo:c];
  const SIMTextLine *l = [self lineTable:&n];
  if (!_textStorage.length) return CGRectMake(0, 0, 2 * c.lineFragmentPadding, [self simEmptyHeight:c]);
  // A text style's font has room below every line, also the last.
  CGFloat gap = self.extraLineFragmentTextContainer ? 0 : ((UIFont *)[_textStorage attribute:NSFontAttributeName atIndex:_textStorage.length - 1 effectiveRange:NULL]).simLineGap;
  if (_pieces.count == 1 && _containers.count == 1 && CGPointEqualToPoint(_pieces[0]->_at, CGPointMake(c.lineFragmentPadding, 0))) {
    SrSize s = sr_text_layout_size(_pieces[0]->_layout);
    double room = Limit(c.size.width);
    s.width = SIMTextWidth(_pieces[0]->_layout, _textStorage.string, room ? MAX(1, room - 2 * c.lineFragmentPadding) : 0, YES);
    return CGRectMake(0, 0, s.width + 2 * c.lineFragmentPadding, s.height + gap);
  }
  CGRect all = CGRectNull;
  for (NSUInteger k = 0; k < n; k++) if (l[k].container == ci) all = CGRectUnion(all, l[k].used);
  if (ci + 1 == _containers.count && self.extraLineFragmentTextContainer) all = CGRectUnion(all, self.extraLineFragmentUsedRect);
  if (CGRectIsNull(all)) return CGRectZero;
  return CGRectMake(MIN(0, all.origin.x), 0, CGRectGetMaxX(all) - MIN(0, all.origin.x), CGRectGetMaxY(all) + (ci + 1 == _containers.count ? gap : 0));
}
// The empty line at the end of a text that is empty or ends with a newline.
- (CGRect)extraLineFragmentRect {
  NSUInteger n, length = _textStorage.length;
  const SIMTextLine *l = [self lineTable:&n];
  NSTextContainer *c = _containers.lastObject;
  if (!c || (length && (![NSCharacterSet.newlineCharacterSet characterIsMember:[_textStorage.string characterAtIndex:length - 1]] || !n || NSMaxRange(l[n - 1].range) < length))) return CGRectZero;
  CGFloat h = n ? l[n - 1].used.size.height : [(UIFont *)(c.simView.typingAttributes[NSFontAttributeName] ?: [UIFont systemFontOfSize:12]) lineHeight], y = length ? CGRectGetMaxY(l[n - 1].fragment) : 0;
  CGRect line = CGRectMake(0, y, Limit(c.size.width) ?: 2 * c.lineFragmentPadding, h), rest;
  return c.simpleRectangularTextContainer ? line : [c lineFragmentRectForProposedRect:line atIndex:length writingDirection:NSWritingDirectionNatural remainingRect:&rest];
}
- (CGRect)extraLineFragmentUsedRect { CGRect r = [self extraLineFragmentRect]; if (r.size.height > 0) r.size.width = 2 * _containers.lastObject.lineFragmentPadding; return r; }
- (NSTextContainer *)extraLineFragmentTextContainer { return [self extraLineFragmentRect].size.height > 0 ? _containers.lastObject : nil; }
- (void)enumerateLineFragmentsForGlyphRange:(NSRange)r usingBlock:(void (^)(CGRect, CGRect, NSTextContainer *, NSRange, BOOL *))block {
  NSUInteger n;
  [self lineTable:&n];
  NSData *table = [_lines copy];  // the block may change the text
  const SIMTextLine *l = table.bytes;
  NSArray *now = _pieces;
  BOOL stop = NO;
  for (NSUInteger k = 0; k < n && !stop && now == _pieces; k++) {
    if (NSMaxRange(l[k].range) <= r.location && l[k].range.location != r.location) continue;
    if (l[k].range.location >= NSMaxRange(r)) break;
    block(l[k].fragment, l[k].used, _containers[l[k].container], l[k].range, &stop);
  }
}
- (CGRect)simLine:(NSUInteger)i used:(BOOL)used range:(NSRange *)out {
  NSUInteger k = [self lineOf:i], n;
  const SIMTextLine *l = [self lineTable:&n];
  BOOL ok = k != NSNotFound && NSLocationInRange(i, l[k].range);
  if (out) *out = ok ? l[k].range : NSMakeRange(0, 0);
  return !ok ? CGRectZero : used ? l[k].used : l[k].fragment;
}
- (CGRect)lineFragmentRectForGlyphAtIndex:(NSUInteger)i effectiveRange:(NSRange *)r { return [self simLine:i used:NO range:r]; }
- (CGRect)lineFragmentUsedRectForGlyphAtIndex:(NSUInteger)i effectiveRange:(NSRange *)r { return [self simLine:i used:YES range:r]; }
- (CGRect)lineFragmentRectForGlyphAtIndex:(NSUInteger)i effectiveRange:(NSRange *)r withoutAdditionalLayout:(BOOL)w { return [self simLine:i used:NO range:r]; }
- (CGRect)lineFragmentUsedRectForGlyphAtIndex:(NSUInteger)i effectiveRange:(NSRange *)r withoutAdditionalLayout:(BOOL)w { return [self simLine:i used:YES range:r]; }
- (CGPoint)locationForGlyphAtIndex:(NSUInteger)i {
  NSUInteger k = [self lineOf:i], n;
  const SIMTextLine *l = [self lineTable:&n];
  if (k == NSNotFound || !NSLocationInRange(i, l[k].range)) return CGPointZero;
  return CGPointMake([self simCaretAt:i].origin.x - l[k].fragment.origin.x, l[k].baseline);
}
- (CGSize)attachmentSizeForGlyphAtIndex:(NSUInteger)i {
  if (i >= _textStorage.length || ![_textStorage attribute:NSAttachmentAttributeName atIndex:i effectiveRange:NULL]) return CGSizeMake(-1, -1);
  return [self boundingRectForGlyphRange:NSMakeRange(i, 1) inTextContainer:_containers.firstObject].size;
}
- (NSRange)truncatedGlyphRangeInLineFragmentForGlyphAtIndex:(NSUInteger)i {
  NSUInteger k = [self lineOf:i], n;
  const SIMTextLine *l = [self lineTable:&n];
  if (k == NSNotFound || k + 1 != n || !NSLocationInRange(i, l[k].range)) return NSMakeRange(NSNotFound, 0);
  SIMTextPiece *p = _pieces[l[k].piece];
  if (!sr_text_layout_is_truncated(p->_layout) || !Cuts(_containers[l[k].container].lineBreakMode)) return NSMakeRange(NSNotFound, 0);
  // The ellipsis has the index of the first character that it hides.
  __block int64_t cut = -1;
  int32_t line = l[k].index;
  void (^see)(const SrGlyphRun *) = ^(const SrGlyphRun *r) { if (r->line == line) for (int32_t g = 0; g < r->count; g++) cut = MAX(cut, r->indices[g]); };
  sr_text_layout_visit_glyphs(p->_layout, VisitBlock, (__bridge void *)see);
  if (cut < 0) return NSMakeRange(NSNotFound, 0);
  NSUInteger from = (NSUInteger)cut + p->_chars.location;
  return NSMakeRange(from, MAX(_textStorage.length, from) - from);
}
static void VisitBlock(void *user, const SrGlyphRun *r) { ((__bridge void (^)(const SrGlyphRun *))user)(r); }
- (NSRange)glyphRangeForBoundingRect:(CGRect)b inTextContainer:(NSTextContainer *)c {
  NSUInteger n, ci = [_containers indexOfObjectIdenticalTo:c];
  const SIMTextLine *l = [self lineTable:&n];
  NSRange all = NSMakeRange(0, 0);
  for (NSUInteger k = 0; k < n; k++) if (l[k].container == ci && CGRectIntersectsRect(l[k].fragment, b)) all = all.length ? NSUnionRange(all, l[k].range) : l[k].range;
  return all;
}
- (NSRange)glyphRangeForBoundingRectWithoutAdditionalLayout:(CGRect)b inTextContainer:(NSTextContainer *)c { return [self glyphRangeForBoundingRect:b inTextContainer:c]; }
- (void)enumerateEnclosingRectsForGlyphRange:(NSRange)r withinSelectedGlyphRange:(NSRange)s inTextContainer:(NSTextContainer *)c usingBlock:(void (^)(CGRect, BOOL *))block {
  [self lay];
  NSUInteger ci = [_containers indexOfObjectIdenticalTo:c], n;
  const SIMTextLine *l = [self lineTable:&n];
  NSMutableIndexSet *mine = [NSMutableIndexSet new];
  for (NSUInteger k = 0; k < n; k++) if (l[k].container == ci || ci == NSNotFound) [mine addIndex:l[k].piece];
  NSArray<SIMTextPiece *> *pieces = [_pieces copy];
  BOOL stop = NO;
  for (NSUInteger k = 0; k < pieces.count && !stop; k++) {
    SIMTextPiece *p = pieces[k];
    NSRange in = NSIntersectionRange(r, p->_chars);
    if (!in.length || ![mine containsIndex:k]) continue;
    SrRange range = {(int64_t)(in.location - p->_chars.location), (int64_t)in.length};
    int32_t m = sr_text_layout_rects(p->_layout, range, NULL, 0);
    if (m <= 0) continue;
    SrRect *box = malloc(sizeof(SrRect) * (size_t)m);
    m = MIN(m, sr_text_layout_rects(p->_layout, range, box, m));
    for (int32_t i = 0; i < m && !stop; i++) block(CGRectMake(box[i].origin.x + p->_at.x, box[i].origin.y + p->_at.y, box[i].size.width, box[i].size.height), &stop);
    free(box);
  }
}
- (CGRect)boundingRectForGlyphRange:(NSRange)r inTextContainer:(NSTextContainer *)c {
  __block CGRect all = CGRectNull;
  [self enumerateEnclosingRectsForGlyphRange:r withinSelectedGlyphRange:r inTextContainer:c usingBlock:^(CGRect b, BOOL *stop) { all = CGRectUnion(all, b); }];
  return CGRectIsNull(all) ? CGRectZero : all;
}
- (NSUInteger)characterIndexForPoint:(CGPoint)q inTextContainer:(NSTextContainer *)c fractionOfDistanceBetweenInsertionPoints:(CGFloat *)f {
  NSUInteger n = _textStorage.length;
  if (f) *f = 0;
  if (!n) return 0;
  // The nearest gap between characters, then the character on the point's side of it.
  NSUInteger at = [self simIndexAt:q in:c];
  SIMTextPiece *p = [self pieceOf:at];
  if (at == NSMaxRange(p->_chars) || at > n) p = [self pieceOf:at ? at - 1 : 0];
  CGFloat (^edge)(NSUInteger) = ^(NSUInteger i) { return p->_at.x + sr_text_layout_caret(p->_layout, (int64_t)(i - p->_chars.location)).origin.x; };
  double gap = at >= p->_chars.location ? edge(at) : q.x;
  if (q.x < gap && at > p->_chars.location) { double before = edge(at - 1); if (before < gap) { at--; if (f) *f = MAX(0, MIN(1, (q.x - before) / (gap - before))); } }
  else if (at < NSMaxRange(p->_chars)) { double after = edge(at + 1); if (after > gap && f) *f = MAX(0, MIN(1, (q.x - gap) / (after - gap))); }
  if (at >= n) { at = n - 1; if (f) *f = 1; }
  return at;
}
- (NSUInteger)glyphIndexForPoint:(CGPoint)p inTextContainer:(NSTextContainer *)c { return [self characterIndexForPoint:p inTextContainer:c fractionOfDistanceBetweenInsertionPoints:NULL]; }
- (NSUInteger)glyphIndexForPoint:(CGPoint)p inTextContainer:(NSTextContainer *)c fractionOfDistanceThroughGlyph:(CGFloat *)f { return [self characterIndexForPoint:p inTextContainer:c fractionOfDistanceBetweenInsertionPoints:f]; }
- (CGFloat)fractionOfDistanceThroughGlyphForPoint:(CGPoint)p inTextContainer:(NSTextContainer *)c { CGFloat f; [self characterIndexForPoint:p inTextContainer:c fractionOfDistanceBetweenInsertionPoints:&f]; return f; }

#pragma mark Drawing
- (void)drawBackgroundForGlyphRange:(NSRange)r atPoint:(CGPoint)o {}
static void ClipTo(CGContextRef c, CGPathRef p) { CGContextAddPath(c, p); CGPathRelease(p); CGContextClip(c); }
- (void)drawGlyphsForGlyphRange:(NSRange)r atPoint:(CGPoint)o {
  CGContextRef c = UIGraphicsGetCurrentContext();
  if (!c || !r.length) return;
  [self lay];
  SEL now = @selector(showCGGlyphs:positions:count:font:textMatrix:attributes:inContext:), older = @selector(showCGGlyphs:positions:count:font:matrix:attributes:inContext:);
  BOOL own = [self methodForSelector:now] != [NSLayoutManager instanceMethodForSelector:now] || [self methodForSelector:older] != [NSLayoutManager instanceMethodForSelector:older];
  for (SIMTextPiece *p in [_pieces copy]) {
    NSRange in = NSIntersectionRange(r, p->_chars);
    if (!in.length) continue;
    SrPoint at = sr_point(o.x + p->_at.x, o.y + p->_at.y);
    BOOL part = in.length < p->_chars.length;
    if (own) { [self showPiece:p range:in at:CGPointMake(at.x, at.y) in:c]; continue; }
    if (part) {
      CGContextSaveGState(c);
      CGMutablePathRef path = CGPathCreateMutable();
      for (NSTextContainer *x in _containers) [self enumerateEnclosingRectsForGlyphRange:in withinSelectedGlyphRange:in inTextContainer:x usingBlock:^(CGRect b, BOOL *stop) { CGPathAddRect(path, NULL, CGRectOffset(b, o.x, o.y)); }];
      ClipTo(c, path);
    }
    sr_context_draw_text(SIMContext(c), p->_layout, at);
    if (part) CGContextRestoreGState(c);
  }
  if (_markers.count) [self simDrawMarkers:r at:o];
}
// Hands the glyphs to a subclass that draws them itself. Underlines and backgrounds are left out.
- (void)showPiece:(SIMTextPiece *)p range:(NSRange)in at:(CGPoint)at in:(CGContextRef)c {
  NSTextStorage *s = _textStorage;
  void (^show)(const SrGlyphRun *) = ^(const SrGlyphRun *r) {
    SrTextLine line;
    if (!sr_text_layout_line(p->_layout, r->line, &line)) return;
    CGGlyph *g = malloc((size_t)r->count * sizeof *g);
    CGPoint *q = malloc((size_t)r->count * sizeof *q);
    for (int32_t i = 0; i < r->count;) {
      NSUInteger k = (NSUInteger)r->indices[i] + p->_chars.location;
      NSRange same = NSMakeRange(0, 0);
      NSDictionary *a = k < s.length ? [s attributesAtIndex:k effectiveRange:&same] : @{};
      int32_t n = 0;
      if (r->glyphs[i] == SR_NO_GLYPH) {
        if (a[NSAttachmentAttributeName] && NSLocationInRange(k, in)) {
          CGContextSaveGState(c);
          CGContextClipToRect(c, CGRectMake(at.x + r->positions[i].x, at.y + line.rect.origin.y, r->advances[i], line.rect.size.height));
          sr_context_draw_text(SIMContext(c), p->_layout, sr_point(at.x, at.y));
          CGContextRestoreGState(c);
        }
        i++;
        continue;
      }
      int32_t first = i;
      for (; i < r->count && r->glyphs[i] != SR_NO_GLYPH; i++) {
        NSUInteger ch = (NSUInteger)r->indices[i] + p->_chars.location;
        if (i > first && !NSLocationInRange(ch, same)) break;
        if (!NSLocationInRange(ch, in)) continue;
        g[n] = r->glyphs[i];
        q[n++] = CGPointMake(at.x + r->positions[i].x, at.y + line.baseline + r->positions[i].y);
      }
      if (!n) continue;
      UIFont *f = [UIFont simFontWithRenderer:r->font];
      CGContextSaveGState(c);
      CGContextSetFillColorWithColor(c, [(UIColor *)(a[NSForegroundColorAttributeName] ?: UIColor.blackColor) CGColor]);
      [self showCGGlyphs:g positions:q count:n font:f textMatrix:CGAffineTransformMake(1, 0, 0, -1, 0, 0) attributes:a inContext:c];
      CGContextRestoreGState(c);
    }
    free(g); free(q);
  };
  sr_text_layout_visit_glyphs(p->_layout, VisitBlock, (__bridge void *)show);
}
- (void)showCGGlyphs:(const CGGlyph *)g positions:(const CGPoint *)p count:(NSInteger)n font:(UIFont *)f textMatrix:(CGAffineTransform)m attributes:(NSDictionary *)a inContext:(CGContextRef)c { [self showCGGlyphs:g positions:p count:(NSUInteger)n font:f matrix:m attributes:a inContext:c]; }
- (void)showCGGlyphs:(const CGGlyph *)g positions:(const CGPoint *)p count:(NSUInteger)n font:(UIFont *)f matrix:(CGAffineTransform)m attributes:(NSDictionary *)a inContext:(CGContextRef)c {
  SrPoint *q = malloc(MAX(n, 1) * sizeof *q);
  for (NSUInteger i = 0; i < n; i++) q[i] = sr_point(p[i].x, p[i].y);
  sr_context_draw_glyphs(SIMContext(c), f.srFont, g, q, (int32_t)n);
  free(q);
}
@end
