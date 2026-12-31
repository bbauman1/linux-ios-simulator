#import <dlfcn.h>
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

@interface UIPrintPaper ()
@property(nonatomic) CGSize paperSize;
@end
@implementation UIPrintPaper { CGSize _paperSize; }
- (CGSize)paperSize { return _paperSize; }
- (void)setPaperSize:(CGSize)z { _paperSize = z; }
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

// There is no printer. The panel shows the first page, and Print writes a PDF file, whose place is in the log: the folder in
// SIM_PRINTER, or Printed in the app's folder for temporary files.
@interface SIMPrintPanel : UIViewController
@property(nonatomic, strong) UIImage *preview;
@property(nonatomic) NSInteger pages;
@property(nonatomic, copy) void (^done)(BOOL);
@end
@implementation SIMPrintPanel { UIImageView *_page; UILabel *_count; }
- (void)viewDidLoad {
  [super viewDidLoad];
  self.title = @"Print";
  self.view.backgroundColor = UIColor.systemGroupedBackgroundColor;
  self.navigationItem.leftBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemCancel target:self action:@selector(cancel)];
  self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithTitle:@"Print" style:UIBarButtonItemStyleDone target:self action:@selector(print)];
  _page = [[UIImageView alloc] initWithImage:_preview];
  _page.backgroundColor = UIColor.whiteColor;
  _page.contentMode = UIViewContentModeScaleAspectFit;
  _page.layer.shadowOpacity = 0.2; _page.layer.shadowRadius = 6; _page.layer.shadowOffset = CGSizeMake(0, 2);
  _page.isAccessibilityElement = YES; _page.accessibilityLabel = @"Page 1"; _page.accessibilityTraits = UIAccessibilityTraitImage;
  _count = [UILabel new];
  _count.text = _pages == 1 ? @"1 page" : [NSString stringWithFormat:@"%ld pages", (long)_pages];
  _count.font = [UIFont preferredFontForTextStyle:UIFontTextStyleFootnote]; _count.textColor = UIColor.secondaryLabelColor; _count.textAlignment = NSTextAlignmentCenter;
  [self.view addSubview:_page]; [self.view addSubview:_count];
}
- (void)viewDidLayoutSubviews {
  [super viewDidLayoutSubviews];
  CGRect r = CGRectInset(UIEdgeInsetsInsetRect(self.view.bounds, self.view.safeAreaInsets), 32, 24);
  CGSize z = _preview.size;
  r.size.height -= 32;
  CGFloat s = z.width > 0 && z.height > 0 ? MIN(r.size.width / z.width, r.size.height / z.height) : 0;
  _page.frame = CGRectMake(CGRectGetMidX(r) - z.width * s / 2, r.origin.y, z.width * s, z.height * s);
  _count.frame = CGRectMake(r.origin.x, CGRectGetMaxY(_page.frame) + 12, r.size.width, 20);
}
- (void)cancel { [self end:NO]; }
- (void)print { [self end:YES]; }
- (void)end:(BOOL)yes { void (^f)(BOOL) = _done; _done = nil; if (f) f(yes); }
// Pulled down
- (void)viewDidDisappear:(BOOL)a { [super viewDidDisappear:a]; [self end:NO]; }
@end

static UIImage *PrintableImage(id item) {
  if ([item isKindOfClass:[UIImage class]]) return item;
  NSData *d = [item isKindOfClass:[NSURL class]] ? [NSData dataWithContentsOfURL:item] : [item isKindOfClass:[NSData class]] ? item : nil;
  return d ? [UIImage imageWithData:d] : nil;
}
static NSData *PrintablePDF(id item) {
  NSData *d = [item isKindOfClass:[NSURL class]] ? [NSData dataWithContentsOfURL:item] : [item isKindOfClass:[NSData class]] ? item : nil;
  return d.length > 4 && !memcmp(d.bytes, "%PDF", 4) ? d : nil;
}
// How many pages a PDF file has, and a picture of its first one. The reader is frameworks/Sources/CPDF, which UIKit alone has no
// need of. Without it a file counts as one page with an empty picture.
static UIImage *PDFPicture(NSData *d, BOOL draw, int *count) {
  static void *lib;
  static dispatch_once_t once;
  dispatch_once(&once, ^{ lib = dlopen("libCPDF.so", RTLD_LAZY); });
  typedef struct { double a, b, c, d, tx, ty; } Matrix;
  void *(*open)(const void *, size_t, const char *, int *) = lib ? dlsym(lib, "sim_pdf_open") : NULL;
  void (*close)(void *) = lib ? dlsym(lib, "sim_pdf_close") : NULL, (*closePage)(void *) = lib ? dlsym(lib, "sim_pdf_page_close") : NULL;
  int (*pages)(void *) = lib ? dlsym(lib, "sim_pdf_count") : NULL;
  void *(*load)(void *, int) = lib ? dlsym(lib, "sim_pdf_page_load") : NULL;
  bool (*box)(void *, int, double *) = lib ? dlsym(lib, "sim_pdf_page_box") : NULL;
  bool (*paint)(void *, uint8_t *, int, int, int, Matrix, bool) = lib ? dlsym(lib, "sim_pdf_page_draw") : NULL;
  CGSize size = CGSizeMake(612, 792);
  *count = 1;
  UIImage *m = nil;
  int error = 0;
  void *doc = open && close && closePage && pages && load && box && paint ? open(d.bytes, d.length, NULL, &error) : NULL;
  if (doc) {
    *count = pages(doc);
    void *page = draw && *count > 0 ? load(doc, 0) : NULL;
    double r[4];  // left, bottom, right, top
    if (page && box(page, 5, r) && r[2] - r[0] >= 1 && r[3] - r[1] >= 1) {
      size = CGSizeMake(r[2] - r[0], r[3] - r[1]);
      double k = MIN(2, 3000 / MAX(size.width, size.height));
      int w = MAX(1, (int)(size.width * k)), h = MAX(1, (int)(size.height * k));
      NSMutableData *px = [NSMutableData dataWithLength:(NSUInteger)w * h * 4];
      memset(px.mutableBytes, 255, px.length);
      paint(page, px.mutableBytes, w, h, w * 4, (Matrix){k, 0, 0, -k, -r[0] * k, r[3] * k}, true);
      CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
      CGContextRef c = CGBitmapContextCreate(px.mutableBytes, w, h, 8, w * 4, space, kCGImageAlphaPremultipliedFirst | kCGBitmapByteOrder32Little);
      CGImageRef i = c ? CGBitmapContextCreateImage(c) : NULL;
      if (i) m = [UIImage imageWithCGImage:i scale:k orientation:UIImageOrientationUp];
      CGImageRelease(i); CGContextRelease(c); CGColorSpaceRelease(space);
    }
    if (page) closePage(page);
    close(doc);
  }
  if (m || !draw) return m;
  return [[[UIGraphicsImageRenderer alloc] initWithSize:size] imageWithActions:^(UIGraphicsImageRendererContext *x) {
    [UIColor.whiteColor setFill]; [x fillRect:(CGRect){CGPointZero, size}];
  }];
}
// Pictures on a page each, as large as they fit
@interface SIMPicturePages : UIPrintPageRenderer
@property(nonatomic, copy) NSArray<UIImage *> *pictures;
@end
@implementation SIMPicturePages
- (NSInteger)numberOfPages { return (NSInteger)_pictures.count; }
- (void)drawPageAtIndex:(NSInteger)i inRect:(CGRect)r {
  UIImage *m = _pictures[(NSUInteger)i];
  CGFloat s = MIN(r.size.width / m.size.width, r.size.height / m.size.height), w = m.size.width * s, h = m.size.height * s;
  [m drawInRect:CGRectMake(CGRectGetMidX(r) - w / 2, CGRectGetMidY(r) - h / 2, w, h)];
}
@end

@implementation UIPrintInteractionController { UIPrintPaper *_paper; __weak UIViewController *_panel; }
+ (BOOL)isPrintingAvailable { return YES; }
+ (UIPrintInteractionController *)sharedPrintController { static UIPrintInteractionController *c; static dispatch_once_t o; dispatch_once(&o, ^{ c = [self new]; }); return c; }
+ (BOOL)canPrintURL:(NSURL *)u { return u.isFileURL && (PrintablePDF(u) || PrintableImage(u)); }
+ (BOOL)canPrintData:(NSData *)d { return PrintablePDF(d) || PrintableImage(d); }
- (UIPrintPaper *)printPaper { return _paper; }
- (void)choosePaper {
  NSMutableArray *all = [NSMutableArray new];
  BOOL photo = _printInfo.outputType == UIPrintInfoOutputPhoto || _printInfo.outputType == UIPrintInfoOutputPhotoGrayscale;
  for (NSValue *v in @[ [NSValue valueWithCGSize:CGSizeMake(612, 792)], [NSValue valueWithCGSize:CGSizeMake(595, 842)], [NSValue valueWithCGSize:CGSizeMake(288, 432)] ]) {
    UIPrintPaper *p = [UIPrintPaper new];
    p.paperSize = v.CGSizeValue;
    [all addObject:p];
  }
  _paper = [_delegate respondsToSelector:@selector(printInteractionController:choosePaper:)] ? [_delegate printInteractionController:self choosePaper:all] : nil;
  if (!_paper) _paper = photo ? all.lastObject : all.firstObject;
}
/// What draws the pages, or nil if the job is a finished PDF file or has nothing to print.
- (UIPrintPageRenderer *)pagesOf:(NSArray *)items {
  UIPrintPageRenderer *r = nil;
  if (items.count) {
    NSMutableArray *all = [NSMutableArray new];
    for (id i in items) { UIImage *m = PrintableImage(i); if (m && m.size.width > 0 && m.size.height > 0) [all addObject:m]; }
    if (!all.count) return nil;
    SIMPicturePages *p = [SIMPicturePages new];
    p.pictures = all; r = p;
  } else if (_printPageRenderer) r = _printPageRenderer;
  else if (_printFormatter) { r = [UIPrintPageRenderer new]; [r addPrintFormatter:_printFormatter startingAtPageAtIndex:0]; }
  CGSize z = _paper.paperSize;
  if (_printInfo.orientation == UIPrintInfoOrientationLandscape) z = CGSizeMake(MAX(z.width, z.height), MIN(z.width, z.height));
  CGRect paper = {CGPointZero, z};
  [r simSetRect:paper forKey:@"paperRect"];
  // Printers leave a quarter of an inch free. Photos go to the edge.
  [r simSetRect:_printInfo.outputType == UIPrintInfoOutputPhoto ? paper : CGRectInset(paper, 18, 18) forKey:@"printableRect"];
  return r;
}
- (BOOL)presentAnimated:(BOOL)a completionHandler:(UIPrintInteractionCompletionHandler)c {
  if (_panel) return NO;
  NSArray *items = _printingItems ?: _printingItem ? @[ _printingItem ] : @[];
  NSMutableArray<NSData *> *files = [NSMutableArray new];
  for (id i in items) { NSData *d = PrintablePDF(i); if (d) [files addObject:d]; }
  [self choosePaper];
  UIPrintPageRenderer *pages = files.count ? nil : [self pagesOf:items];
  NSInteger count = 0;
  UIImage *first = nil;
  if (files.count) {
    for (NSData *d in files) {
      int n = 0;
      UIImage *m = PDFPicture(d, first == nil, &n);
      count += n;
      if (!first) first = m;
    }
  } else if ((count = pages.numberOfPages) > 0) {
    [pages prepareForDrawingPages:NSMakeRange(0, (NSUInteger)count)];
    first = [[[UIGraphicsImageRenderer alloc] initWithSize:pages.paperRect.size] imageWithActions:^(UIGraphicsImageRendererContext *x) {
      [UIColor.whiteColor setFill]; [x fillRect:pages.paperRect];
      InLight(^{ [pages drawPageAtIndex:0 inRect:pages.printableRect]; });
    }];
  }
  id<UIPrintInteractionControllerDelegate> d = _delegate;
  UIViewController *parent = [d respondsToSelector:@selector(printInteractionControllerParentViewController:)] ? [d printInteractionControllerParentViewController:self] : nil;
  if (!parent) { parent = UIApplication.sharedApplication.keyWindow.rootViewController; while (parent.presentedViewController && !parent.presentedViewController.isBeingDismissed) parent = parent.presentedViewController; }
  if (count <= 0 || !parent) {
    NSLog(@"[UIKit] Printing: %@", count <= 0 ? @"there is nothing to print" : @"no window to show the panel in");
    if (c) dispatch_async(dispatch_get_main_queue(), ^{ c(self, NO, [NSError errorWithDomain:UIPrintErrorDomain code:UIPrintNoContentError userInfo:nil]); });
    return NO;
  }
  SIMPrintPanel *panel = [SIMPrintPanel new];
  panel.preview = first; panel.pages = count;
  UINavigationController *n = [[UINavigationController alloc] initWithRootViewController:panel];
  n.modalPresentationStyle = UIModalPresentationFormSheet;
  _panel = n;
  __weak UINavigationController *shown = n;
  panel.done = ^(BOOL yes) {
    BOOL ok = yes;
    NSError *e = nil;
    if (yes) {
      if ([d respondsToSelector:@selector(printInteractionControllerWillStartJob:)]) [d printInteractionControllerWillStartJob:self];
      ok = [self write:pages files:files count:count error:&e];
      if ([d respondsToSelector:@selector(printInteractionControllerDidFinishJob:)]) [d printInteractionControllerDidFinishJob:self];
    }
    self->_panel = nil;
    void (^after)(void) = ^{
      if ([d respondsToSelector:@selector(printInteractionControllerDidDismissPrinterOptions:)]) [d printInteractionControllerDidDismissPrinterOptions:self];
      if (c) c(self, ok, e);
    };
    if ([d respondsToSelector:@selector(printInteractionControllerWillDismissPrinterOptions:)]) [d printInteractionControllerWillDismissPrinterOptions:self];
    if (shown.presentingViewController) [shown.presentingViewController dismissViewControllerAnimated:YES completion:after]; else after();
  };
  if ([d respondsToSelector:@selector(printInteractionControllerWillPresentPrinterOptions:)]) [d printInteractionControllerWillPresentPrinterOptions:self];
  [parent presentViewController:n animated:a completion:^{
    if ([d respondsToSelector:@selector(printInteractionControllerDidPresentPrinterOptions:)]) [d printInteractionControllerDidPresentPrinterOptions:self];
  }];
  return YES;
}
- (BOOL)presentFromRect:(CGRect)r inView:(UIView *)v animated:(BOOL)a completionHandler:(UIPrintInteractionCompletionHandler)c { return [self presentAnimated:a completionHandler:c]; }
- (void)dismissAnimated:(BOOL)a { [((UINavigationController *)_panel).viewControllers.firstObject cancel]; }
- (BOOL)write:(UIPrintPageRenderer *)pages files:(NSArray<NSData *> *)files count:(NSInteger)count error:(NSError **)error {
  const char *set = getenv("SIM_PRINTER");
  NSString *folder = set && *set ? @(set) : [NSTemporaryDirectory() stringByAppendingPathComponent:@"Printed"];
  NSString *name = [_printInfo.jobName stringByReplacingOccurrencesOfString:@"/" withString:@"-"];
  if (!name.length) name = @"Untitled";
  NSFileManager *m = NSFileManager.defaultManager;
  [m createDirectoryAtPath:folder withIntermediateDirectories:YES attributes:nil error:NULL];
  __block int number = 0;
  NSString *(^next)(void) = ^{  // never over an earlier job
    NSString *p;
    do { p = [folder stringByAppendingPathComponent:number ? [NSString stringWithFormat:@"%@ %d.pdf", name, number + 1] : [name stringByAppendingString:@".pdf"]]; number++; } while ([m fileExistsAtPath:p]);
    return p;
  };
  BOOL ok = YES;
  NSMutableArray *paths = [NSMutableArray new];
  if (files.count) for (NSData *d in files) { NSString *p = next(); ok = [d writeToFile:p atomically:YES] && ok; [paths addObject:p]; }
  else {
    NSString *p = next();
    ok = UIGraphicsBeginPDFContextToFile(p, pages.paperRect, @{@"Title" : name});
    if (ok) {
      InLight(^{ for (NSInteger i = 0; i < count; i++) { UIGraphicsBeginPDFPage(); [pages drawPageAtIndex:i inRect:pages.printableRect]; } });
      UIGraphicsEndPDFContext();
    }
    [paths addObject:p];
  }
  if (ok) NSLog(@"[UIKit] Printed %ld page%@ to %@", (long)count, count == 1 ? @"" : @"s", [paths componentsJoinedByString:@", "]);
  else { NSLog(@"[UIKit] Printing failed: %@ can't be written", paths.lastObject); *error = [NSError errorWithDomain:UIPrintErrorDomain code:UIPrintJobFailedError userInfo:nil]; }
  return ok;
}
@end
