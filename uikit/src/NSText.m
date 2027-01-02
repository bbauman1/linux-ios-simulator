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

NSTextTabOptionKey const NSTabColumnTerminatorsAttributeName = @"NSTabColumnTerminatorsAttributeName";
#define MARKER(name, text) NSTextListMarkerFormat const NSTextListMarker##name = @"{" text "}";
MARKER(Box, "box") MARKER(Check, "check") MARKER(Circle, "circle") MARKER(Diamond, "diamond") MARKER(Disc, "disc") MARKER(Hyphen, "hyphen") MARKER(Square, "square") MARKER(LowercaseHexadecimal, "lower-hexadecimal")
MARKER(UppercaseHexadecimal, "upper-hexadecimal") MARKER(Octal, "octal") MARKER(LowercaseAlpha, "lower-alpha") MARKER(UppercaseAlpha, "upper-alpha") MARKER(LowercaseLatin, "lower-latin")
MARKER(UppercaseLatin, "upper-latin") MARKER(LowercaseRoman, "lower-roman") MARKER(UppercaseRoman, "upper-roman") MARKER(Decimal, "decimal")
@implementation NSTextList
- (instancetype)initWithMarkerFormat:(NSString *)f options:(NSUInteger)o { return [self initWithMarkerFormat:f options:o startingItemNumber:1]; }
- (instancetype)initWithMarkerFormat:(NSString *)f options:(NSTextListOptions)o startingItemNumber:(NSInteger)n { if ((self = [super init])) { _markerFormat = [f copy]; _listOptions = o; _startingItemNumber = n; } return self; }
- (id)copyWithZone:(NSZone *)z { return [[NSTextList alloc] initWithMarkerFormat:_markerFormat options:_listOptions startingItemNumber:_startingItemNumber]; }
- (BOOL)isEqual:(NSTextList *)o { return [o isKindOfClass:[NSTextList class]] && [o.markerFormat isEqual:_markerFormat] && o.listOptions == _listOptions && o.startingItemNumber == _startingItemNumber; }
- (NSUInteger)hash { return _markerFormat.hash; }
static NSString *Counted(NSString *kind, NSInteger n) {
  NSDictionary *signs = @{@"box" : @"\u25A1", @"check" : @"\u2713", @"circle" : @"\u25E6", @"diamond" : @"\u25C6", @"disc" : @"\u2022", @"hyphen" : @"\u2043", @"square" : @"\u25AA"};
  if (signs[kind]) return signs[kind];
  if ([kind isEqual:@"decimal"]) return [NSString stringWithFormat:@"%ld", (long)n];
  if ([kind isEqual:@"octal"]) return [NSString stringWithFormat:@"%lo", (long)n];
  if ([kind isEqual:@"lower-hexadecimal"]) return [NSString stringWithFormat:@"%lx", (long)n];
  if ([kind isEqual:@"upper-hexadecimal"]) return [NSString stringWithFormat:@"%lX", (long)n];
  BOOL letters = [kind hasSuffix:@"alpha"] || [kind hasSuffix:@"latin"], roman = [kind hasSuffix:@"roman"];
  if (!letters && !roman) return nil;
  if (n < 1) return [NSString stringWithFormat:@"%ld", (long)n];
  NSMutableString *s = [NSMutableString new];
  if (letters) for (; n > 0; n = (n - 1) / 26) [s insertString:[NSString stringWithFormat:@"%c", (char)('a' + (n - 1) % 26)] atIndex:0];
  else {
    static const int values[] = {1000, 900, 500, 400, 100, 90, 50, 40, 10, 9, 5, 4, 1};
    NSArray *names = @[ @"m", @"cm", @"d", @"cd", @"c", @"xc", @"l", @"xl", @"x", @"ix", @"v", @"iv", @"i" ];
    for (int i = 0; i < 13; i++) for (; n >= values[i]; n -= values[i]) [s appendString:names[i]];
  }
  return [kind hasPrefix:@"upper"] ? s.uppercaseString : s;
}
// "{decimal}." is a number with a full stop.
- (NSRange)simKind { NSRange a = [_markerFormat rangeOfString:@"{"], b = [_markerFormat rangeOfString:@"}"]; return a.length && b.length && b.location > a.location ? NSMakeRange(a.location, NSMaxRange(b) - a.location) : NSMakeRange(NSNotFound, 0); }
- (BOOL)isOrdered { NSRange r = self.simKind; return r.length && ![Counted([_markerFormat substringWithRange:NSMakeRange(r.location + 1, r.length - 2)], 1) isEqual:Counted([_markerFormat substringWithRange:NSMakeRange(r.location + 1, r.length - 2)], 2)]; }
- (NSString *)markerForItemNumber:(NSInteger)n {
  NSRange r = self.simKind;
  NSString *m = r.length ? Counted([_markerFormat substringWithRange:NSMakeRange(r.location + 1, r.length - 2)], n) : nil;
  return m ? [_markerFormat stringByReplacingCharactersInRange:r withString:m] : _markerFormat;
}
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
- (NSArray *)textLists { return _textLists ?: @[]; }
// Without stops of its own a paragraph has one every 28 points.
+ (NSArray *)simDefaultTabs {
  static NSArray *tabs;
  if (!tabs) { NSMutableArray *a = [NSMutableArray new]; for (int i = 1; i <= 12; i++) [a addObject:[[NSTextTab alloc] initWithTextAlignment:NSTextAlignmentLeft location:28 * i options:@{}]]; tabs = a; }
  return tabs;
}
+ (NSParagraphStyle *)defaultParagraphStyle { return [NSParagraphStyle new]; }
+ (NSWritingDirection)defaultWritingDirectionForLanguage:(NSString *)l {
  if (!l) return SIMAppIsRightToLeft() ? NSWritingDirectionRightToLeft : NSWritingDirectionLeftToRight;
  return [NSLocale characterDirectionForLanguage:l] == NSLocaleLanguageDirectionRightToLeft ? NSWritingDirectionRightToLeft : NSWritingDirectionLeftToRight;
}
- (instancetype)init { if ((self = [super init])) { _alignment = NSTextAlignmentNatural; _baseWritingDirection = NSWritingDirectionNatural; _tabStops = [NSParagraphStyle simDefaultTabs]; } return self; }
- (void)simTake:(NSParagraphStyle *)p {
#define TAKE(t, n, N) _##n = p->_##n;
  STYLE_FIELDS(TAKE)
#undef TAKE
  _tabStops = p->_tabStops; _textLists = p->_textLists;
}
- (id)copyWithZone:(NSZone *)z { if ([self class] == [NSParagraphStyle class]) return self; NSParagraphStyle *p = [NSParagraphStyle new]; [p simTake:self]; return p; }
- (id)mutableCopyWithZone:(NSZone *)z { NSMutableParagraphStyle *p = [NSMutableParagraphStyle new]; [p simTake:self]; return p; }
- (BOOL)isEqual:(id)o {
  if (![o isKindOfClass:[NSParagraphStyle class]]) return NO;
  NSParagraphStyle *p = o;
#define SAME(t, n, N) if (p->_##n != _##n) return NO;
  STYLE_FIELDS(SAME)
#undef SAME
  return [p->_tabStops isEqual:_tabStops] && [p.textLists isEqual:self.textLists];
}
- (NSUInteger)hash { return (NSUInteger)(_alignment * 31 + _lineSpacing * 7 + _headIndent * 3 + _lineBreakMode); }
@end
@implementation NSMutableParagraphStyle
@dynamic alignment, lineBreakMode, lineSpacing, paragraphSpacing, lineHeightMultiple, minimumLineHeight, maximumLineHeight, paragraphSpacingBefore, firstLineHeadIndent,
    headIndent, tailIndent, defaultTabInterval, baseWritingDirection, tabStops, textLists, hyphenationFactor, usesDefaultHyphenation, allowsDefaultTighteningForTruncation, lineBreakStrategy;
#define SET(t, n, N) - (void)set##N:(t)v { _##n = v; }
STYLE_FIELDS(SET)
#undef SET
- (void)setTextLists:(NSArray *)l { _textLists = l.count ? [l copy] : nil; }
- (void)setTabStops:(NSArray *)t { _tabStops = [t copy] ?: [NSParagraphStyle simDefaultTabs]; }
- (void)addTabStop:(NSTextTab *)t { _tabStops = [_tabStops arrayByAddingObject:t]; }
- (void)setParagraphStyle:(NSParagraphStyle *)p { [self simTake:p]; }
@end

#pragma mark Attachments
@implementation NSTextAttachment { UIImage *_made; id _madeFor; }
- (instancetype)initWithData:(NSData *)d ofType:(NSString *)t { if ((self = [super init])) { _contents = [d copy]; _fileType = [t copy]; if (d) _image = [UIImage imageWithData:d]; } return self; }
- (instancetype)init { return [self initWithData:nil ofType:nil]; }
+ (NSTextAttachment *)textAttachmentWithImage:(UIImage *)i { NSTextAttachment *a = [self new]; a.image = i; return a; }
- (CGRect)attachmentBoundsForTextContainer:(NSTextContainer *)c proposedLineFragment:(CGRect)r glyphPosition:(CGPoint)p characterIndex:(NSUInteger)i { return _bounds; }
- (UIImage *)imageForBounds:(CGRect)b textContainer:(NSTextContainer *)c characterIndex:(NSUInteger)i { return _image; }
- (UIImage *)simImageWithFont:(UIFont *)f color:(UIColor *)c width:(CGFloat)w in:(NSTextContainer *)in at:(NSUInteger)at box:(CGRect *)box {
  if (!(w > 0 && w < 1e7)) w = 1e7;  // no limit
  CGRect b = [self attachmentBoundsForTextContainer:in proposedLineFragment:CGRectMake(0, 0, w, f.lineHeight) glyphPosition:CGPointMake(in.lineFragmentPadding, f.ascender) characterIndex:at];
  UIImage *i = [self imageForBounds:b textContainer:in characterIndex:at];
  if (i.isSymbolImage && !i.configuration && f) i = [i imageByApplyingSymbolConfiguration:[UIImageSymbolConfiguration configurationWithFont:f]];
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
double SIMTextWidth(const SrTextLayout *l, NSString *s, double limit, BOOL always) {
  double most = SIMSystemVersion() >= 27 ? sr_text_layout_width_with_spaces(l) : sr_text_layout_size(l).width;
  NSCharacterSet *spaces = NSCharacterSet.whitespaceCharacterSet;
  BOOL starts = YES;  // whether the line begins a paragraph
  SrTextLine line;
  for (int32_t i = 0, n = sr_text_layout_line_count(l); i < n && sr_text_layout_line(l, i, &line); i++) {
    NSUInteger from = (NSUInteger)line.range.location, to = MIN(from + (NSUInteger)line.range.length, s.length);
    BOOL breaks = to > from && [NSCharacterSet.newlineCharacterSet characterIsMember:[s characterAtIndex:to - 1]];
    if (breaks) to--;
    if ((breaks || i == n - 1) && (starts || always) && to > from && [spaces characterIsMember:[s characterAtIndex:to - 1]])
      most = MAX(most, fabs(sr_text_layout_caret(l, (int64_t)to).origin.x - sr_text_layout_caret(l, (int64_t)from).origin.x));
    starts = breaks;
  }
  return limit > 0 ? MIN(limit, most) : most;
}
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
  s.width = SIMTextWidth(l, self.string, z.width, NO);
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
NSNotificationName const NSTextStorageWillProcessEditingNotification = @"NSTextStorageWillProcessEditingNotification";
NSNotificationName const NSTextStorageDidProcessEditingNotification = @"NSTextStorageDidProcessEditingNotification";
@implementation NSTextStorage { NSMutableAttributedString *_text; NSMutableArray<NSLayoutManager *> *_managers; int _nested, _processing; NSRange _edits; }
// None of these calls another one: a Swift subclass has only those that it writes itself
static id SIMStorageStart(NSTextStorage *t, NSAttributedString *s) {
  t->_text = [[NSMutableAttributedString alloc] initWithAttributedString:s ?: [NSAttributedString new]];
  t->_managers = [NSMutableArray new];
  t->_editedRange = NSMakeRange(NSNotFound, 0);
  return t;
}
- (instancetype)init { return SIMStorageStart(self, nil); }
- (instancetype)initWithString:(NSString *)s { return SIMStorageStart(self, [[NSAttributedString alloc] initWithString:s ?: @""]); }
- (instancetype)initWithString:(NSString *)s attributes:(NSDictionary *)a { return SIMStorageStart(self, [[NSAttributedString alloc] initWithString:s ?: @"" attributes:a]); }
- (instancetype)initWithAttributedString:(NSAttributedString *)s { return SIMStorageStart(self, s); }
- (NSString *)string { return _text.string; }
- (NSDictionary *)attributesAtIndex:(NSUInteger)i effectiveRange:(NSRange *)r { return [_text attributesAtIndex:i effectiveRange:r]; }
- (void)replaceCharactersInRange:(NSRange)r withString:(NSString *)s { [_text replaceCharactersInRange:r withString:s]; [self edited:NSTextStorageEditedCharacters range:r changeInLength:(NSInteger)s.length - (NSInteger)r.length]; }
- (void)replaceCharactersInRange:(NSRange)r withAttributedString:(NSAttributedString *)s {
  SEL replace = @selector(replaceCharactersInRange:withString:);
  if ([self methodForSelector:replace] != [NSTextStorage instanceMethodForSelector:replace]) {  // it keeps the text itself
    [self beginEditing];
    [self replaceCharactersInRange:r withString:s.string];
    for (NSUInteger i = 0; i < s.length;) {
      NSRange run;
      NSDictionary *a = [s attributesAtIndex:i effectiveRange:&run];
      [self setAttributes:a range:NSMakeRange(r.location + run.location, run.length)];
      i = NSMaxRange(run);
    }
    [self endEditing];
    return;
  }
  [_text replaceCharactersInRange:r withAttributedString:s];
  [self edited:NSTextStorageEditedCharacters | NSTextStorageEditedAttributes range:r changeInLength:(NSInteger)s.length - (NSInteger)r.length];
}
- (void)setAttributes:(NSDictionary *)a range:(NSRange)r { [_text setAttributes:a range:r]; [self edited:NSTextStorageEditedAttributes range:r changeInLength:0]; }
- (void)beginEditing { _nested++; }
- (void)endEditing { if (_nested && !--_nested && _editedMask) [self simProcess]; }
- (BOOL)fixesAttributesLazily { return NO; }
- (void)invalidateAttributesInRange:(NSRange)r {}
- (void)ensureAttributesAreFixedInRange:(NSRange)r {}
// What a storage changes in its own processEditing, before super, belongs to the same edit
- (void)simProcess { _nested++; _processing++; [self processEditing]; _processing--; _nested--; }
// How often it was edited, and how many of these edits came from a delegate or a subclass while it processed another one.
// Swift's live text of a storage (TextStorage.swift) sees from this when to copy again.
- (NSRange)simEdits { return _edits; }
- (void)edited:(NSTextStorageEditActions)m range:(NSRange)r changeInLength:(NSInteger)d {
  NSRange now = NSMakeRange(r.location, (NSUInteger)((NSInteger)r.length + d));
  _editedMask |= m; _changeInLength += d;
  _edits.location++; _edits.length += _processing > 0;
  _editedRange = _editedRange.location == NSNotFound ? now : NSUnionRange(_editedRange, now);
  if (!_nested) [self simProcess];
}
- (void)processEditing {
  NSTextStorageEditActions m = _editedMask;
  _nested++;  // what the delegate changes belongs to the same edit
  NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
  [center postNotificationName:NSTextStorageWillProcessEditingNotification object:self];
  if ([_delegate respondsToSelector:@selector(textStorage:willProcessEditing:range:changeInLength:)]) [_delegate textStorage:self willProcessEditing:m range:_editedRange changeInLength:_changeInLength];
  if ([_delegate respondsToSelector:@selector(textStorage:didProcessEditing:range:changeInLength:)]) [_delegate textStorage:self didProcessEditing:m range:_editedRange changeInLength:_changeInLength];
  [center postNotificationName:NSTextStorageDidProcessEditingNotification object:self];
  _nested--;
  NSRange range = _editedRange;
  NSInteger change = _changeInLength;
  _editedMask = 0; _editedRange = NSMakeRange(NSNotFound, 0); _changeInLength = 0;
  for (NSLayoutManager *l in [_managers copy]) [l processEditingForTextStorage:self edited:m range:range changeInLength:change invalidatedRange:range];
}
- (NSArray *)layoutManagers { return [_managers copy]; }
- (void)addLayoutManager:(NSLayoutManager *)l { if ([_managers containsObject:l]) return; [_managers addObject:l]; l.simStorage = self; [l simStorageChanged]; }
- (void)removeLayoutManager:(NSLayoutManager *)l { [_managers removeObject:l]; l.simStorage = nil; [l simStorageChanged]; }
@end
