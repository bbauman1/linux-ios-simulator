#import "UIKitPrivate.h"
#import "SIMDocuments.h"

NSErrorDomain const UIPrintErrorDomain = @"UIPrintErrorDomain";
@implementation UIPrintInfo
+ (UIPrintInfo *)printInfo { return [self new]; }
+ (UIPrintInfo *)printInfoWithDictionary:(NSDictionary *)d {
  UIPrintInfo *i = [self new];
  if ([d[@"jobName"] isKindOfClass:[NSString class]]) i.jobName = d[@"jobName"];
  i.printerID = d[@"printerID"]; i.outputType = [d[@"outputType"] integerValue]; i.orientation = [d[@"orientation"] integerValue]; i.duplex = [d[@"duplex"] integerValue];
  return i;
}
- (NSDictionary *)dictionaryRepresentation {
  NSMutableDictionary *d = [@{@"jobName" : _jobName ?: @"", @"outputType" : @(_outputType), @"orientation" : @(_orientation), @"duplex" : @(_duplex)} mutableCopy];
  if (_printerID) d[@"printerID"] = _printerID;
  return d;
}
- (instancetype)init { if ((self = [super init])) _jobName = @""; return self; }
- (id)copyWithZone:(NSZone *)z { return [self.class printInfoWithDictionary:self.dictionaryRepresentation]; }
@end

@interface UIPrintFormatter ()
@property(nullable, nonatomic, weak) UIPrintPageRenderer *printPageRenderer;
- (NSAttributedString *)simText;          // what a formatter of text shows
- (void)simForget;
@end
static void InLight(void (^block)(void)) { [[UITraitCollection traitCollectionWithUserInterfaceStyle:UIUserInterfaceStyleLight] performAsCurrentTraitCollection:block]; }
@implementation UIPrintFormatter {
 @protected
  NSString *_laidOutFor;
  NSInteger _pages;
  NSLayoutManager *_layout;
  NSTextStorage *_storage;
}
- (id)copyWithZone:(NSZone *)z {
  UIPrintFormatter *f = [self.class new];
  f.contentInsets = _contentInsets; f.perPageContentInsets = _perPageContentInsets; f.maximumContentHeight = _maximumContentHeight; f.maximumContentWidth = _maximumContentWidth; f.startPage = _startPage;
  return f;
}
- (void)removeFromPrintPageRenderer {
  UIPrintPageRenderer *r = _printPageRenderer;
  NSMutableArray *a = [r.printFormatters mutableCopy];
  [a removeObjectIdenticalTo:self];
  r.printFormatters = a;
}
- (NSAttributedString *)simText { return nil; }
- (void)simForget { _laidOutFor = nil; }
// Where the content of a page goes, at its full height.
- (CGRect)simAreaOfPage:(NSInteger)i {
  UIPrintPageRenderer *p = _printPageRenderer;
  CGRect r = p ? p.printableRect : CGRectZero;
  if (r.size.width <= 0 || r.size.height <= 0) return CGRectZero;
  UIEdgeInsets e = _perPageContentInsets;
  e.top += p.headerHeight; e.bottom += p.footerHeight; e.left += _contentInsets.left; e.right += _contentInsets.right;
  if (i == _startPage) e.top += _contentInsets.top;
  r = CGRectMake(r.origin.x + e.left, r.origin.y + e.top, r.size.width - e.left - e.right, r.size.height - e.top - e.bottom);
  if (_maximumContentWidth > 0) r.size.width = MIN(r.size.width, _maximumContentWidth);
  return r.size.width > 0 && r.size.height > 0 ? r : CGRectZero;
}
- (void)simLayOut {
  CGRect first = [self simAreaOfPage:_startPage], other = [self simAreaOfPage:_startPage + 1];
  NSString *key = [NSString stringWithFormat:@"%@ %@ %g", NSStringFromCGRect(first), NSStringFromCGRect(other), _maximumContentHeight];
  if ([key isEqual:_laidOutFor]) return;
  _laidOutFor = key;
  _pages = 0; _layout = nil; _storage = nil;
  if (CGRectIsEmpty(first) && CGRectIsEmpty(other)) return;
  InLight(^{ self->_pages = [self simPagesWithFirst:first.size other:other.size]; });
}
- (NSInteger)simPagesWithFirst:(CGSize)first other:(CGSize)other {
  NSAttributedString *s = [self simText];
  if (!s.length) return 0;
  _storage = [[NSTextStorage alloc] initWithAttributedString:s];
  _layout = [NSLayoutManager new];
  [_storage addLayoutManager:_layout];
  CGFloat left = _maximumContentHeight > 0 ? _maximumContentHeight : INFINITY;
  NSInteger used = 0, empty = 0;
  // Pages are added in growing groups, because each group lays the text out again.
  for (NSInteger more = 4;; more *= 2) {
    for (NSInteger k = 0; k < more && left > 0; k++) {
      CGSize z = _layout.textContainers.count ? other : first;
      z.height = MIN(z.height, left); left -= z.height;
      NSTextContainer *c = [[NSTextContainer alloc] initWithSize:z];
      c.lineFragmentPadding = 0;
      [_layout addTextContainer:c];
    }
    NSArray<NSTextContainer *> *all = _layout.textContainers;
    NSUInteger end = 0;
    used = empty = 0;
    for (NSTextContainer *c in all) {
      NSRange r = [_layout glyphRangeForTextContainer:c];
      if (r.length) { used += 1 + empty; empty = 0; end = NSMaxRange(r); } else empty++;
    }
    // Two empty pages at the end: nothing more fits, however many follow.
    if (end >= _layout.numberOfGlyphs || left <= 0 || empty > 1) return used;
  }
}
- (NSInteger)pageCount { [self simLayOut]; return _pages; }
- (CGRect)rectForPageAtIndex:(NSInteger)i {
  NSInteger n = self.pageCount, k = i - _startPage;
  if (k < 0 || k >= n) return CGRectZero;
  CGRect r = [self simAreaOfPage:i];
  if (_layout && k == n - 1) r.size.height = MIN(r.size.height, ceil(CGRectGetMaxY([_layout usedRectForTextContainer:_layout.textContainers[(NSUInteger)k]])));
  return r;
}
- (void)drawInRect:(CGRect)rect forPageAtIndex:(NSInteger)i {
  NSInteger k = i - _startPage;
  if (k < 0 || k >= self.pageCount || !_layout) return;
  NSRange g = [_layout glyphRangeForTextContainer:_layout.textContainers[(NSUInteger)k]];
  InLight(^{
    [self->_layout drawBackgroundForGlyphRange:g atPoint:rect.origin];
    [self->_layout drawGlyphsForGlyphRange:g atPoint:rect.origin];
  });
}
@end
@implementation UISimpleTextPrintFormatter
- (instancetype)init { if ((self = [super init])) _textAlignment = NSTextAlignmentNatural; return self; }
- (instancetype)initWithText:(NSString *)t { if ((self = [self init])) _text = [t copy]; return self; }
- (instancetype)initWithAttributedText:(NSAttributedString *)t { if ((self = [self init])) _attributedText = [t copy]; return self; }
- (void)setText:(NSString *)t { _text = [t copy]; _attributedText = nil; [self simForget]; }
- (void)setAttributedText:(NSAttributedString *)t { _attributedText = [t copy]; _text = nil; [self simForget]; }
- (void)setFont:(UIFont *)f { _font = f; [self simForget]; }
- (void)setColor:(UIColor *)c { _color = c; [self simForget]; }
- (void)setTextAlignment:(NSTextAlignment)a { _textAlignment = a; [self simForget]; }
- (NSAttributedString *)simText {
  if (_attributedText) return _attributedText;
  NSMutableParagraphStyle *p = [NSMutableParagraphStyle new];
  p.alignment = _textAlignment;
  return [[NSAttributedString alloc] initWithString:_text ?: @"" attributes:@{NSFontAttributeName : _font ?: [UIFont systemFontOfSize:12], NSForegroundColorAttributeName : _color ?: UIColor.blackColor, NSParagraphStyleAttributeName : p}];
}
- (id)copyWithZone:(NSZone *)z {
  UISimpleTextPrintFormatter *f = [super copyWithZone:z];
  f.text = _text; if (_attributedText) f.attributedText = _attributedText;
  f.font = _font; f.color = _color; f.textAlignment = _textAlignment;
  return f;
}
@end
@implementation UIMarkupTextPrintFormatter
- (instancetype)initWithMarkupText:(NSString *)t { if ((self = [super init])) _markupText = [t copy]; return self; }
- (void)setMarkupText:(NSString *)t { _markupText = [t copy]; [self simForget]; }
- (NSAttributedString *)simText { return _markupText.length ? SIMReadHTML(_markupText, nil) : nil; }
- (id)copyWithZone:(NSZone *)z { UIMarkupTextPrintFormatter *f = [super copyWithZone:z]; f.markupText = _markupText; return f; }
@end

@implementation UIViewPrintFormatter { UIView *_view; CGFloat _scale; }
- (instancetype)initWithSimView:(UIView *)v { if ((self = [super init])) { _view = v; _scale = 1; } return self; }
- (id)copyWithZone:(NSZone *)z { UIViewPrintFormatter *f = [super copyWithZone:z]; f->_view = _view; f->_scale = 1; return f; }
- (UIView *)view { return _view; }
- (NSAttributedString *)simText {
  if (![_view isKindOfClass:[UITextView class]]) return nil;
  NSAttributedString *s = ((UITextView *)_view).attributedText;
  return s;
}
- (CGSize)simContentSize { return [_view isKindOfClass:[UIScrollView class]] ? ((UIScrollView *)_view).contentSize : _view.bounds.size; }
- (void)simLayOut { if (![_view isKindOfClass:[UITextView class]]) [self simForget]; [super simLayOut]; }  // a view may change at any time
- (NSInteger)simPagesWithFirst:(CGSize)first other:(CGSize)other {
  if ([_view isKindOfClass:[UITextView class]]) return [super simPagesWithFirst:first other:other];
  CGSize z = [self simContentSize];
  if (z.width <= 0 || z.height <= 0) return 0;
  _scale = MIN(1, first.width / z.width);
  CGFloat h = z.height * _scale;
  if (self.maximumContentHeight > 0) h = MIN(h, self.maximumContentHeight);
  return h <= first.height ? 1 : 1 + (NSInteger)ceil((h - first.height) / other.height - 0.001);
}
- (void)drawInRect:(CGRect)r forPageAtIndex:(NSInteger)i {
  if ([_view isKindOfClass:[UITextView class]]) { [super drawInRect:r forPageAtIndex:i]; return; }
  NSInteger k = i - self.startPage;
  if (k < 0 || k >= self.pageCount) return;
  CGFloat first = [self simAreaOfPage:self.startPage].size.height, other = [self simAreaOfPage:self.startPage + 1].size.height;
  CGFloat from = k ? first + (k - 1) * other : 0, all = [self simContentSize].height * _scale;
  CGFloat h = MIN(k ? other : first, all - from);
  if (self.maximumContentHeight > 0) h = MIN(h, self.maximumContentHeight - from);
  CGContextRef c = UIGraphicsGetCurrentContext();
  CGContextSaveGState(c);
  CGContextClipToRect(c, CGRectMake(r.origin.x, r.origin.y, r.size.width, h));
  CGContextTranslateCTM(c, r.origin.x, r.origin.y - from);
  CGContextScaleCTM(c, _scale, _scale);
  [_view drawRect:CGRectMake(0, from / _scale, [self simContentSize].width, h / _scale) forViewPrintFormatter:self];
  CGContextRestoreGState(c);
}
@end
@implementation UIView (UIPrintFormatter)
- (UIViewPrintFormatter *)viewPrintFormatter { return [[UIViewPrintFormatter alloc] initWithSimView:self]; }
- (void)drawRect:(CGRect)r forViewPrintFormatter:(UIViewPrintFormatter *)f {
  // A scroll view is made as large as its content for a moment, so that every row and cell is there.
  UIScrollView *s = [self isKindOfClass:[UIScrollView class]] ? (UIScrollView *)self : nil;
  CGPoint at = s.contentOffset;
  CGRect was = self.bounds;
  if (s) [UIView performWithoutAnimation:^{ self.bounds = (CGRect){CGPointZero, s.contentSize}; [self layoutIfNeeded]; }];
  else [self layoutIfNeeded];
  [self.layer renderInContext:UIGraphicsGetCurrentContext()];
  if (s) [UIView performWithoutAnimation:^{ self.bounds = was; s.contentOffset = at; [self layoutIfNeeded]; }];
}
@end

@implementation UIPrintPageRenderer { NSArray<UIPrintFormatter *> *_formatters; CGRect _paper, _printable; }
- (CGRect)paperRect { return _paper; }
- (CGRect)printableRect { return _printable; }
// Both are read only, and yet every example that makes a PDF file sets them this way.
- (void)setValue:(id)v forKey:(NSString *)k {
  if ([k isEqual:@"paperRect"] || [k isEqual:@"printableRect"]) [self simSetRect:[v CGRectValue] forKey:k];
  else [super setValue:v forKey:k];
}
- (void)simSetRect:(CGRect)r forKey:(NSString *)k { if ([k isEqual:@"paperRect"]) _paper = r; else _printable = r; }
- (NSArray *)printFormatters { @synchronized(self) { return _formatters; } }
- (void)setPrintFormatters:(NSArray<UIPrintFormatter *> *)a {
  @synchronized(self) {
    for (UIPrintFormatter *f in _formatters) if (![a containsObject:f]) f.printPageRenderer = nil;
    _formatters = [a copy];
    for (UIPrintFormatter *f in a) f.printPageRenderer = self;
  }
}
- (void)addPrintFormatter:(UIPrintFormatter *)f startingAtPageAtIndex:(NSInteger)i {
  if (f.printPageRenderer && f.printPageRenderer != self) [f removeFromPrintPageRenderer];
  f.startPage = i;
  NSArray *a = self.printFormatters ?: @[];
  self.printFormatters = [a indexOfObjectIdenticalTo:f] == NSNotFound ? [a arrayByAddingObject:f] : a;
}
- (NSArray *)printFormattersForPageAtIndex:(NSInteger)i {
  NSMutableArray *a = [NSMutableArray new];
  for (UIPrintFormatter *f in self.printFormatters) if (i >= f.startPage && i < f.startPage + f.pageCount) [a addObject:f];
  return a;
}
- (NSInteger)numberOfPages {
  NSInteger n = 0;
  for (UIPrintFormatter *f in self.printFormatters) { NSInteger c = f.pageCount; if (c) n = MAX(n, f.startPage + c); }
  return n;
}
- (void)prepareForDrawingPages:(NSRange)r {}
- (void)drawPageAtIndex:(NSInteger)i inRect:(CGRect)r {
  CGFloat h = _headerHeight, f = _footerHeight;
  if (h > 0) [self drawHeaderForPageAtIndex:i inRect:CGRectMake(r.origin.x, r.origin.y, r.size.width, h)];
  for (UIPrintFormatter *p in [self printFormattersForPageAtIndex:i]) [self drawPrintFormatter:p forPageAtIndex:i];
  [self drawContentForPageAtIndex:i inRect:CGRectMake(r.origin.x, r.origin.y + h, r.size.width, MAX(0, r.size.height - h - f))];
  if (f > 0) [self drawFooterForPageAtIndex:i inRect:CGRectMake(r.origin.x, CGRectGetMaxY(r) - f, r.size.width, f)];
}
- (void)drawPrintFormatter:(UIPrintFormatter *)p forPageAtIndex:(NSInteger)i { [p drawInRect:[p rectForPageAtIndex:i] forPageAtIndex:i]; }
- (void)drawHeaderForPageAtIndex:(NSInteger)i inRect:(CGRect)r {}
- (void)drawContentForPageAtIndex:(NSInteger)i inRect:(CGRect)r {}
- (void)drawFooterForPageAtIndex:(NSInteger)i inRect:(CGRect)r {}
@end

@implementation UIPrintPaper
- (CGRect)printableRect { return (CGRect){CGPointZero, _paperSize}; }
+ (UIPrintPaper *)bestPaperForPageSize:(CGSize)z withPapersFromArray:(NSArray<UIPrintPaper *> *)a {
  // The smallest that holds the page either way round, or else the largest.
  UIPrintPaper *best = nil, *largest = nil;
  CGFloat s = MIN(z.width, z.height), l = MAX(z.width, z.height);
  for (UIPrintPaper *p in a) {
    CGFloat w = p.paperSize.width, h = p.paperSize.height, area = w * h;
    if (!largest || area > largest.paperSize.width * largest.paperSize.height) largest = p;
    if (MIN(w, h) >= s && MAX(w, h) >= l && (!best || area < best.paperSize.width * best.paperSize.height)) best = p;
  }
  return best ?: largest;
}
@end
@implementation UIPrintInteractionController
+ (BOOL)isPrintingAvailable { return NO; }
+ (UIPrintInteractionController *)sharedPrintController { static UIPrintInteractionController *c; static dispatch_once_t o; dispatch_once(&o, ^{ c = [self new]; }); return c; }
+ (BOOL)canPrintURL:(NSURL *)u { return NO; }
+ (BOOL)canPrintData:(NSData *)d { return NO; }
- (UIPrintPaper *)printPaper { return nil; }
- (BOOL)presentAnimated:(BOOL)a completionHandler:(UIPrintInteractionCompletionHandler)c { return NO; }
- (BOOL)presentFromRect:(CGRect)r inView:(UIView *)v animated:(BOOL)a completionHandler:(UIPrintInteractionCompletionHandler)c { return NO; }
- (void)dismissAnimated:(BOOL)a {}
@end
