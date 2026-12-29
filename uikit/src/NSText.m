// Paragraph styles, text drawing and TextKit 1 on top of the renderer's text layout.
#import "UIKitPrivate.h"

#pragma mark Styles
@implementation NSShadow
- (id)copyWithZone:(NSZone *)z { NSShadow *s = [NSShadow new]; s->_shadowOffset = _shadowOffset; s->_shadowBlurRadius = _shadowBlurRadius; s->_shadowColor = _shadowColor; return s; }
- (BOOL)isEqual:(id)o { NSShadow *s = o; return [o isKindOfClass:[NSShadow class]] && CGSizeEqualToSize(s->_shadowOffset, _shadowOffset) && s->_shadowBlurRadius == _shadowBlurRadius && (s->_shadowColor == _shadowColor || [s->_shadowColor isEqual:_shadowColor]); }
- (NSUInteger)hash { return (NSUInteger)(_shadowBlurRadius * 16 + _shadowOffset.height); }
@end
@implementation NSTextTab
- (instancetype)initWithTextAlignment:(NSTextAlignment)a location:(CGFloat)l options:(NSDictionary *)o { if ((self = [super init])) { _alignment = a; _location = l; _options = [o copy] ?: @{}; } return self; }
- (id)copyWithZone:(NSZone *)z { return self; }
- (BOOL)isEqual:(id)o { return [o isKindOfClass:[NSTextTab class]] && ((NSTextTab *)o)->_alignment == _alignment && ((NSTextTab *)o)->_location == _location; }
- (NSUInteger)hash { return (NSUInteger)_location; }
@end

#define STYLE_FIELDS(F) \
  F(NSTextAlignment, alignment, Alignment) F(NSLineBreakMode, lineBreakMode, LineBreakMode) F(CGFloat, lineSpacing, LineSpacing) F(CGFloat, paragraphSpacing, ParagraphSpacing) \
  F(CGFloat, lineHeightMultiple, LineHeightMultiple) F(CGFloat, minimumLineHeight, MinimumLineHeight) F(CGFloat, maximumLineHeight, MaximumLineHeight) \
  F(CGFloat, paragraphSpacingBefore, ParagraphSpacingBefore) F(CGFloat, firstLineHeadIndent, FirstLineHeadIndent) F(CGFloat, headIndent, HeadIndent) F(CGFloat, tailIndent, TailIndent) \
  F(CGFloat, defaultTabInterval, DefaultTabInterval) F(NSWritingDirection, baseWritingDirection, BaseWritingDirection) F(float, hyphenationFactor, HyphenationFactor) \
  F(BOOL, usesDefaultHyphenation, UsesDefaultHyphenation) F(BOOL, allowsDefaultTighteningForTruncation, AllowsDefaultTighteningForTruncation) F(NSLineBreakStrategy, lineBreakStrategy, LineBreakStrategy)
@implementation NSParagraphStyle
#define GET(t, n, N) - (t)n { return _##n; }
STYLE_FIELDS(GET)
#undef GET
- (NSArray *)tabStops { return _tabStops; }
// Without stops of its own a paragraph has one every 28 points.
+ (NSArray *)simDefaultTabs {
  static NSArray *tabs;
  if (!tabs) { NSMutableArray *a = [NSMutableArray new]; for (int i = 1; i <= 12; i++) [a addObject:[[NSTextTab alloc] initWithTextAlignment:NSTextAlignmentLeft location:28 * i options:@{}]]; tabs = a; }
  return tabs;
}
+ (NSParagraphStyle *)defaultParagraphStyle { return [NSParagraphStyle new]; }
- (instancetype)init { if ((self = [super init])) { _alignment = NSTextAlignmentNatural; _baseWritingDirection = NSWritingDirectionNatural; _tabStops = [NSParagraphStyle simDefaultTabs]; } return self; }
- (void)simTake:(NSParagraphStyle *)p {
#define TAKE(t, n, N) _##n = p->_##n;
  STYLE_FIELDS(TAKE)
#undef TAKE
  _tabStops = p->_tabStops;
}
- (id)copyWithZone:(NSZone *)z { if ([self class] == [NSParagraphStyle class]) return self; NSParagraphStyle *p = [NSParagraphStyle new]; [p simTake:self]; return p; }
- (id)mutableCopyWithZone:(NSZone *)z { NSMutableParagraphStyle *p = [NSMutableParagraphStyle new]; [p simTake:self]; return p; }
- (BOOL)isEqual:(id)o {
  if (![o isKindOfClass:[NSParagraphStyle class]]) return NO;
  NSParagraphStyle *p = o;
#define SAME(t, n, N) if (p->_##n != _##n) return NO;
  STYLE_FIELDS(SAME)
#undef SAME
  return [p->_tabStops isEqual:_tabStops];
}
- (NSUInteger)hash { return (NSUInteger)(_alignment * 31 + _lineSpacing * 7 + _headIndent * 3 + _lineBreakMode); }
@end
@implementation NSMutableParagraphStyle
@dynamic alignment, lineBreakMode, lineSpacing, paragraphSpacing, lineHeightMultiple, minimumLineHeight, maximumLineHeight, paragraphSpacingBefore, firstLineHeadIndent,
    headIndent, tailIndent, defaultTabInterval, baseWritingDirection, tabStops, hyphenationFactor, usesDefaultHyphenation, allowsDefaultTighteningForTruncation, lineBreakStrategy;
#define SET(t, n, N) - (void)set##N:(t)v { _##n = v; }
STYLE_FIELDS(SET)
#undef SET
- (void)setTabStops:(NSArray *)t { _tabStops = [t copy] ?: [NSParagraphStyle simDefaultTabs]; }
- (void)addTabStop:(NSTextTab *)t { _tabStops = [_tabStops arrayByAddingObject:t]; }
- (void)setParagraphStyle:(NSParagraphStyle *)p { [self simTake:p]; }
@end

#pragma mark Attachments
@implementation NSTextAttachment { UIImage *_made; id _madeFor; }
- (instancetype)initWithData:(NSData *)d ofType:(NSString *)t { if ((self = [super init])) { _contents = [d copy]; _fileType = [t copy]; if (d) _image = [UIImage imageWithData:d]; } return self; }
- (instancetype)init { return [self initWithData:nil ofType:nil]; }
+ (NSTextAttachment *)textAttachmentWithImage:(UIImage *)i { NSTextAttachment *a = [self new]; a.image = i; return a; }
- (UIImage *)simImageWithFont:(UIFont *)f color:(UIColor *)c box:(CGRect *)box {
  UIImage *i = _image;
  if (i.isSymbolImage && !i.configuration && f) i = [i imageByApplyingSymbolConfiguration:[UIImageSymbolConfiguration configurationWithFont:f]];
  CGRect b = _bounds;
  if (CGRectIsEmpty(b)) { b = (CGRect){CGPointZero, i.size}; if (i.isSymbolImage) b.origin.y = -i.baselineOffsetFromBottom; }
  *box = b;
  if (!i) return nil;
  UIColor *tint = i.simTint ?: c ?: UIColor.labelColor;
  if (i.renderingMode != UIImageRenderingModeAlwaysTemplate && !(i.isSymbolImage && i.renderingMode != UIImageRenderingModeAlwaysOriginal)) return i;
  NSArray *key = @[ i, [UIColor colorWithCGColor:tint.CGColor] ];
  if (![key isEqual:_madeFor]) {
    _madeFor = key;
    _made = [[[UIGraphicsImageRenderer alloc] initWithSize:i.size] imageWithActions:^(UIGraphicsImageRendererContext *x) { [[i imageWithTintColor:tint renderingMode:UIImageRenderingModeAlwaysOriginal] drawAtPoint:CGPointZero]; }];
  }
  return _made;
}
@end
@implementation NSAttributedString (NSAttributedStringAttachmentConveniences)
+ (NSAttributedString *)attributedStringWithAttachment:(NSTextAttachment *)a { return [[NSAttributedString alloc] initWithString:@"\uFFFC" attributes:@{NSAttachmentAttributeName : a}]; }
@end

#pragma mark Drawing strings
@interface NSStringDrawingContext ()
@property(nonatomic) CGFloat actualScaleFactor;
@property(nonatomic) CGRect totalBounds;
@end
@implementation NSStringDrawingContext
- (instancetype)init { if ((self = [super init])) _actualScaleFactor = 1; return self; }
@end
static SrTextLayout *Lay(NSAttributedString *s, CGSize size, NSStringDrawingOptions o) {
  // Strings without a font are drawn at 12 points.
  NSMutableAttributedString *m = nil;
  for (NSUInteger i = 0; i < s.length;) {
    NSRange r;
    if (![s attributesAtIndex:i effectiveRange:&r][NSFontAttributeName]) { if (!m) m = [s mutableCopy]; [m addAttribute:NSFontAttributeName value:[UIFont systemFontOfSize:12] range:r]; }
    i = NSMaxRange(r);
  }
  BOOL many = o & NSStringDrawingUsesLineFragmentOrigin;
  CGSize limit = CGSizeMake(size.width > 0 && size.width < 1e6 ? size.width : 0, many && size.height > 0 && size.height < 1e6 && (o & NSStringDrawingTruncatesLastVisibleLine) ? size.height : 0);
  NSParagraphStyle *p = s.length ? [s attribute:NSParagraphStyleAttributeName atIndex:0 effectiveRange:NULL] : nil;
  return SIMCreateTextLayout(m ?: s, limit, many ? 0 : 1, NSTextAlignmentNatural, o & NSStringDrawingTruncatesLastVisibleLine ? NSLineBreakByTruncatingTail : p ? p.lineBreakMode : many ? NSLineBreakByWordWrapping : NSLineBreakByClipping);
}
@implementation NSAttributedString (NSStringDrawing)
- (CGSize)size { return [self boundingRectWithSize:CGSizeZero options:NSStringDrawingUsesLineFragmentOrigin context:nil].size; }
- (void)drawAtPoint:(CGPoint)p { [self drawWithRect:(CGRect){p, CGSizeZero} options:NSStringDrawingUsesLineFragmentOrigin context:nil]; }
- (void)drawInRect:(CGRect)r {
  CGContextRef c = UIGraphicsGetCurrentContext();
  CGContextSaveGState(c);
  CGContextClipToRect(c, r);
  [self drawWithRect:r options:NSStringDrawingUsesLineFragmentOrigin context:nil];
  CGContextRestoreGState(c);
}
- (void)drawWithRect:(CGRect)r options:(NSStringDrawingOptions)o context:(NSStringDrawingContext *)x {
  if (!self.length || !UIGraphicsGetCurrentContext()) return;
  SrTextLayout *l = Lay(self, r.size, o);
  // Without the option the rectangle's origin is the baseline's.
  SrTextLine line;
  CGFloat up = !(o & NSStringDrawingUsesLineFragmentOrigin) && sr_text_layout_line(l, 0, &line) ? line.baseline : 0;
  sr_context_draw_text(SIMContext(UIGraphicsGetCurrentContext()), l, sr_point(r.origin.x, r.origin.y - up));
  SrSize s = sr_text_layout_size(l);
  x.totalBounds = CGRectMake(r.origin.x, r.origin.y - up, s.width, s.height);
  sr_release(l);
}
- (CGRect)boundingRectWithSize:(CGSize)z options:(NSStringDrawingOptions)o context:(NSStringDrawingContext *)x {
  if (!self.length) return CGRectZero;
  SrTextLayout *l = Lay(self, z, o);
  SrSize s = sr_text_layout_size(l);
  SrTextLine line;
  CGFloat y = !(o & NSStringDrawingUsesLineFragmentOrigin) && sr_text_layout_line(l, 0, &line) ? -line.descent : 0;
  sr_release(l);
  return x.totalBounds = CGRectMake(0, y, s.width, s.height), CGRectMake(0, y, s.width, s.height);
}
@end
@implementation NSString (NSStringDrawing)
- (NSAttributedString *)simWith:(NSDictionary *)a { return [[NSAttributedString alloc] initWithString:self attributes:a ?: @{}]; }
- (CGSize)sizeWithAttributes:(NSDictionary *)a { return [[self simWith:a] size]; }
- (void)drawAtPoint:(CGPoint)p withAttributes:(NSDictionary *)a { [[self simWith:a] drawAtPoint:p]; }
- (void)drawInRect:(CGRect)r withAttributes:(NSDictionary *)a { [[self simWith:a] drawInRect:r]; }
- (void)drawWithRect:(CGRect)r options:(NSStringDrawingOptions)o attributes:(NSDictionary *)a context:(NSStringDrawingContext *)x { [[self simWith:a] drawWithRect:r options:o context:x]; }
- (CGRect)boundingRectWithSize:(CGSize)z options:(NSStringDrawingOptions)o attributes:(NSDictionary *)a context:(NSStringDrawingContext *)x { return [[self simWith:a] boundingRectWithSize:z options:o context:x]; }
@end

#pragma mark Storage
@implementation NSTextStorage { NSMutableAttributedString *_text; NSMutableArray<NSLayoutManager *> *_managers; int _nested; }
- (instancetype)init { return [self initWithString:@"" attributes:nil]; }
- (instancetype)initWithString:(NSString *)s { return [self initWithString:s attributes:nil]; }
- (instancetype)initWithString:(NSString *)s attributes:(NSDictionary *)a { return [self initWithAttributedString:[[NSAttributedString alloc] initWithString:s ?: @"" attributes:a]]; }
- (instancetype)initWithAttributedString:(NSAttributedString *)s {
  _text = [[NSMutableAttributedString alloc] initWithAttributedString:s ?: [NSAttributedString new]];
  _managers = [NSMutableArray new];
  _editedRange = NSMakeRange(NSNotFound, 0);
  return self;
}
- (NSString *)string { return _text.string; }
- (NSDictionary *)attributesAtIndex:(NSUInteger)i effectiveRange:(NSRange *)r { return [_text attributesAtIndex:i effectiveRange:r]; }
- (void)replaceCharactersInRange:(NSRange)r withString:(NSString *)s { [_text replaceCharactersInRange:r withString:s]; [self edited:NSTextStorageEditedCharacters range:r changeInLength:(NSInteger)s.length - (NSInteger)r.length]; }
- (void)replaceCharactersInRange:(NSRange)r withAttributedString:(NSAttributedString *)s {
  [_text replaceCharactersInRange:r withAttributedString:s];
  [self edited:NSTextStorageEditedCharacters | NSTextStorageEditedAttributes range:r changeInLength:(NSInteger)s.length - (NSInteger)r.length];
}
- (void)setAttributes:(NSDictionary *)a range:(NSRange)r { [_text setAttributes:a range:r]; [self edited:NSTextStorageEditedAttributes range:r changeInLength:0]; }
- (void)beginEditing { _nested++; }
- (void)endEditing { if (_nested && !--_nested && _editedMask) [self processEditing]; }
- (void)edited:(NSTextStorageEditActions)m range:(NSRange)r changeInLength:(NSInteger)d {
  NSRange now = NSMakeRange(r.location, (NSUInteger)((NSInteger)r.length + d));
  _editedMask |= m; _changeInLength += d;
  _editedRange = _editedRange.location == NSNotFound ? now : NSUnionRange(_editedRange, now);
  if (!_nested) [self processEditing];
}
- (void)processEditing {
  NSTextStorageEditActions m = _editedMask;
  _nested++;  // what the delegate changes belongs to the same edit
  if ([_delegate respondsToSelector:@selector(textStorage:willProcessEditing:range:changeInLength:)]) [_delegate textStorage:self willProcessEditing:m range:_editedRange changeInLength:_changeInLength];
  if ([_delegate respondsToSelector:@selector(textStorage:didProcessEditing:range:changeInLength:)]) [_delegate textStorage:self didProcessEditing:m range:_editedRange changeInLength:_changeInLength];
  _nested--;
  _editedMask = 0; _editedRange = NSMakeRange(NSNotFound, 0); _changeInLength = 0;
  for (NSLayoutManager *l in _managers) [l simStorageChanged];
}
- (NSArray *)layoutManagers { return [_managers copy]; }
- (void)addLayoutManager:(NSLayoutManager *)l { if ([_managers containsObject:l]) return; [_managers addObject:l]; l.simStorage = self; [l simStorageChanged]; }
- (void)removeLayoutManager:(NSLayoutManager *)l { [_managers removeObject:l]; l.simStorage = nil; [l simStorageChanged]; }
@end

@implementation NSTextContainer
- (instancetype)initWithSize:(CGSize)s { if ((self = [super init])) { _size = s; _lineFragmentPadding = 5; } return self; }
- (instancetype)init { return [self initWithSize:CGSizeZero]; }
- (void)setSize:(CGSize)s { if (CGSizeEqualToSize(s, _size)) return; _size = s; [_layoutManager simStorageChanged]; }
- (void)setLineFragmentPadding:(CGFloat)p { _lineFragmentPadding = p; [_layoutManager simStorageChanged]; }
- (void)setLineBreakMode:(NSLineBreakMode)m { _lineBreakMode = m; [_layoutManager simStorageChanged]; }
- (void)setMaximumNumberOfLines:(NSUInteger)n { _maximumNumberOfLines = n; [_layoutManager simStorageChanged]; }
@end

#pragma mark Layout
@implementation NSLayoutManager { NSMutableArray<NSTextContainer *> *_containers; SrTextLayout *_layout; __weak NSTextStorage *_textStorage; }
- (instancetype)init { if ((self = [super init])) { _containers = [NSMutableArray new]; _usesFontLeading = YES; } return self; }
- (void)dealloc { if (_layout) sr_release(_layout); }
- (NSTextStorage *)textStorage { return _textStorage; }
- (NSTextStorage *)simStorage { return _textStorage; }
- (void)setSimStorage:(NSTextStorage *)s { _textStorage = s; }
- (void)simStorageChanged {
  if (_layout) sr_release(_layout);
  _layout = NULL;
  for (NSTextContainer *c in _containers) [c.simView simTextChanged];
}
- (NSArray *)textContainers { return [_containers copy]; }
- (void)addTextContainer:(NSTextContainer *)c { [_containers addObject:c]; c.layoutManager = self; [self simStorageChanged]; }
- (void)removeTextContainerAtIndex:(NSUInteger)i { _containers[i].layoutManager = nil; [_containers removeObjectAtIndex:i]; [self simStorageChanged]; }
- (SrTextLayout *)simLayoutFor:(NSTextContainer *)c {
  if (_layout) return _layout;
  c = _containers.firstObject;
  NSAttributedString *s = _textStorage ?: [NSAttributedString new];
  CGFloat w = c.size.width > 0 && c.size.width < 1e6 ? MAX(1, c.size.width - 2 * c.lineFragmentPadding) : 0;
  s = [c.simView simShown:s] ?: s;
  return _layout = SIMCreateTextLayout(s, CGSizeMake(w, 0), (NSInteger)c.maximumNumberOfLines, NSTextAlignmentNatural, c.lineBreakMode);
}
- (SrTextLayout *)lay { return [self simLayoutFor:_containers.firstObject]; }
- (CGFloat)pad { return _containers.firstObject.lineFragmentPadding; }
- (NSUInteger)numberOfGlyphs { return _textStorage.length; }
- (void)ensureLayoutForTextContainer:(NSTextContainer *)c { [self lay]; }
- (void)invalidateLayoutForCharacterRange:(NSRange)r actualCharacterRange:(NSRange *)a { if (a) *a = r; [self simStorageChanged]; }
- (void)invalidateDisplayForCharacterRange:(NSRange)r { for (NSTextContainer *c in _containers) [c.simView simTextChanged]; }
- (NSRange)glyphRangeForTextContainer:(NSTextContainer *)c {
  if (c != _containers.firstObject) return NSMakeRange(0, 0);
  int32_t n = sr_text_layout_line_count([self lay]);
  SrTextLine line;
  return n && c.maximumNumberOfLines && sr_text_layout_line(_layout, n - 1, &line) ? NSMakeRange(0, (NSUInteger)(line.range.location + line.range.length)) : NSMakeRange(0, _textStorage.length);
}
- (NSRange)glyphRangeForCharacterRange:(NSRange)r actualCharacterRange:(NSRange *)a { if (a) *a = r; return r; }
- (NSRange)characterRangeForGlyphRange:(NSRange)r actualGlyphRange:(NSRange *)a { if (a) *a = r; return r; }
- (NSUInteger)glyphIndexForCharacterAtIndex:(NSUInteger)i { return i; }
- (NSUInteger)characterIndexForGlyphAtIndex:(NSUInteger)i { return i; }
- (CGRect)usedRectForTextContainer:(NSTextContainer *)c {
  SrSize s = sr_text_layout_size([self lay]);
  CGFloat h = s.height;
  if (!_textStorage.length) h = [c.simView.typingAttributes[NSFontAttributeName] lineHeight];
  return CGRectMake(0, 0, s.width + 2 * self.pad, h);
}
- (void)enumerateLineFragmentsForGlyphRange:(NSRange)r usingBlock:(void (^)(CGRect, CGRect, NSTextContainer *, NSRange, BOOL *))block {
  SrTextLayout *l = [self lay];
  NSTextContainer *c = _containers.firstObject;
  CGFloat full = c.size.width > 0 && c.size.width < 1e6 ? c.size.width : sr_text_layout_size(l).width + 2 * self.pad;
  BOOL stop = NO;
  for (int32_t i = 0; i < sr_text_layout_line_count(l) && !stop; i++) {
    SrTextLine line;
    if (!sr_text_layout_line(l, i, &line)) break;
    NSRange g = NSMakeRange((NSUInteger)line.range.location, (NSUInteger)line.range.length);
    if (NSMaxRange(g) <= r.location && !(g.location == r.location)) continue;
    if (g.location >= NSMaxRange(r)) break;
    block(CGRectMake(0, line.rect.origin.y, full, line.rect.size.height), CGRectMake(line.rect.origin.x, line.rect.origin.y, line.rect.size.width + 2 * self.pad, line.rect.size.height), c, g, &stop);
    if (l != _layout) break;  // the block changed the text
  }
}
- (CGRect)simLine:(NSUInteger)i used:(BOOL)used range:(NSRange *)out {
  __block CGRect found = CGRectZero;
  __block NSRange range = NSMakeRange(0, 0);
  [self enumerateLineFragmentsForGlyphRange:NSMakeRange(i, 1) usingBlock:^(CGRect a, CGRect b, NSTextContainer *c, NSRange g, BOOL *stop) { found = used ? b : a; range = g; *stop = YES; }];
  if (out) *out = range;
  return found;
}
- (CGRect)lineFragmentRectForGlyphAtIndex:(NSUInteger)i effectiveRange:(NSRange *)r { return [self simLine:i used:NO range:r]; }
- (CGRect)lineFragmentUsedRectForGlyphAtIndex:(NSUInteger)i effectiveRange:(NSRange *)r { return [self simLine:i used:YES range:r]; }
- (CGPoint)locationForGlyphAtIndex:(NSUInteger)i {
  SrTextLayout *l = [self lay];
  for (int32_t n = 0; n < sr_text_layout_line_count(l); n++) {
    SrTextLine line;
    if (sr_text_layout_line(l, n, &line) && (int64_t)i >= line.range.location && (int64_t)i < line.range.location + line.range.length)
      return CGPointMake(sr_text_layout_caret(l, (int64_t)i).origin.x + self.pad, line.baseline - line.rect.origin.y);
  }
  return CGPointZero;
}
- (void)enumerateEnclosingRectsForGlyphRange:(NSRange)r withinSelectedGlyphRange:(NSRange)s inTextContainer:(NSTextContainer *)c usingBlock:(void (^)(CGRect, BOOL *))block {
  SrTextLayout *l = [self lay];
  SrRange range = {(int64_t)r.location, (int64_t)r.length};
  int32_t n = sr_text_layout_rects(l, range, NULL, 0);
  if (n <= 0) return;
  SrRect *box = malloc(sizeof(SrRect) * (size_t)n);
  n = MIN(n, sr_text_layout_rects(l, range, box, n));
  BOOL stop = NO;
  for (int32_t i = 0; i < n && !stop; i++) block(CGRectMake(box[i].origin.x + self.pad, box[i].origin.y, box[i].size.width, box[i].size.height), &stop);
  free(box);
}
- (CGRect)boundingRectForGlyphRange:(NSRange)r inTextContainer:(NSTextContainer *)c {
  __block CGRect all = CGRectNull;
  [self enumerateEnclosingRectsForGlyphRange:r withinSelectedGlyphRange:r inTextContainer:c usingBlock:^(CGRect b, BOOL *stop) { all = CGRectUnion(all, b); }];
  return CGRectIsNull(all) ? CGRectZero : all;
}
- (NSUInteger)characterIndexForPoint:(CGPoint)p inTextContainer:(NSTextContainer *)c fractionOfDistanceBetweenInsertionPoints:(CGFloat *)f {
  SrTextLayout *l = [self lay];
  NSUInteger n = _textStorage.length;
  if (f) *f = 0;
  if (!n) return 0;
  double x = p.x - self.pad;
  // The nearest gap between characters, then the character on the point's side of it.
  int64_t at = sr_text_layout_index_at(l, sr_point(x, p.y));
  double gap = sr_text_layout_caret(l, at).origin.x;
  if (x < gap && at > 0) { double before = sr_text_layout_caret(l, at - 1).origin.x; if (before < gap) { at--; if (f) *f = MAX(0, MIN(1, (x - before) / (gap - before))); } }
  else if (at < (int64_t)n) { double after = sr_text_layout_caret(l, at + 1).origin.x; if (after > gap && f) *f = MAX(0, MIN(1, (x - gap) / (after - gap))); }
  if (at >= (int64_t)n) { at = (int64_t)n - 1; if (f) *f = 1; }
  return (NSUInteger)at;
}
- (NSUInteger)glyphIndexForPoint:(CGPoint)p inTextContainer:(NSTextContainer *)c { return [self characterIndexForPoint:p inTextContainer:c fractionOfDistanceBetweenInsertionPoints:NULL]; }
- (NSUInteger)glyphIndexForPoint:(CGPoint)p inTextContainer:(NSTextContainer *)c fractionOfDistanceThroughGlyph:(CGFloat *)f { return [self characterIndexForPoint:p inTextContainer:c fractionOfDistanceBetweenInsertionPoints:f]; }
- (void)drawBackgroundForGlyphRange:(NSRange)r atPoint:(CGPoint)o {}
- (void)drawGlyphsForGlyphRange:(NSRange)r atPoint:(CGPoint)o {
  CGContextRef c = UIGraphicsGetCurrentContext();
  if (!c || !r.length) return;
  BOOL part = r.location > 0 || NSMaxRange(r) < _textStorage.length;
  if (part) {
    CGContextSaveGState(c);
    CGMutablePathRef path = CGPathCreateMutable();
    [self enumerateEnclosingRectsForGlyphRange:r withinSelectedGlyphRange:r inTextContainer:_containers.firstObject usingBlock:^(CGRect b, BOOL *stop) { CGPathAddRect(path, NULL, CGRectOffset(b, o.x, o.y)); }];
    CGContextAddPath(c, path);
    CGPathRelease(path);
    CGContextClip(c);
  }
  sr_context_draw_text(SIMContext(c), [self lay], sr_point(o.x + self.pad, o.y));
  if (part) CGContextRestoreGState(c);
}
@end
