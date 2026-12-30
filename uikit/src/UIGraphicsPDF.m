// PDF contexts. A page is recorded, drawn on white paper to one picture, and that picture is the page.
#import "UIKitPrivate.h"
#import "SIMBridge.h"
#include <zlib.h>

@interface UIImage (SIMTaking)
- (instancetype)initTaking:(SrImage *)i;
@end

@interface SIMPDFPage : NSObject
@property(nonatomic) CGRect bounds;
@property(nonatomic) UIImage *picture;
@property(nonatomic) NSMutableArray<NSArray *> *links;   // rect, and an URL or the name of a destination
@end
@implementation SIMPDFPage
- (instancetype)init { if ((self = [super init])) _links = [NSMutableArray new]; return self; }
@end

@interface SIMPDFWriter : NSObject {
  CGRect _bounds;
  NSDictionary *_info;
  NSMutableArray<SIMPDFPage *> *_pages;
  NSMutableDictionary<NSString *, NSArray *> *_destinations;  // number of the page, and the point
  SIMCGContext *_context;
}
@end
@implementation SIMPDFWriter
- (instancetype)initWithBounds:(CGRect)b info:(NSDictionary *)info {
  if ((self = [super init])) {
    // An empty size stands for US Letter.
    _bounds = CGRectIsEmpty(b) ? CGRectMake(0, 0, 612, 792) : CGRectStandardize(b);
    _info = [info copy]; _pages = [NSMutableArray new]; _destinations = [NSMutableDictionary new];
    // What is drawn before the first page is lost.
    [self open:_bounds];
  }
  return self;
}
- (void)open:(CGRect)b {
  _context = [[SIMCGContext alloc] initTaking:sr_context_create_recording((SrSize){b.size.width, b.size.height})];
  UIGraphicsPushContext(_context.ref);
  CGContextTranslateCTM(_context.ref, -b.origin.x, -b.origin.y);
}
- (void)close {
  UIGraphicsPopContext();
  SrPicture *drawn = sr_context_finish_recording(_context->_c);
  SIMPDFPage *p = _pages.lastObject;
  if (p && drawn) {
    CGSize s = p.bounds.size;
    SrContext *paper = sr_context_create_recording((SrSize){s.width, s.height});
    sr_context_set_fill_color(paper, sr_rgba(1, 1, 1, 1));
    sr_context_fill_rect(paper, sr_rect(0, 0, s.width, s.height));
    sr_context_draw_picture(paper, drawn);
    SrPicture *page = sr_context_finish_recording(paper);
    sr_release(paper);
    double k = MIN(3, 8192 / MAX(s.width, s.height));
    p.picture = [[UIImage alloc] initTaking:sr_image_create_from_picture(page, (SrSize){s.width, s.height}, k, true)];
    sr_release(page);
  }
  if (drawn) sr_release(drawn);
}
- (CGContextRef)CGContext { return _context.ref; }
- (CGRect)bounds { return _pages.count ? _pages.lastObject.bounds : _bounds; }
- (void)beginPage:(CGRect)b {
  [self close];
  SIMPDFPage *p = [SIMPDFPage new];
  p.bounds = CGRectIsEmpty(b) ? _bounds : CGRectStandardize(b);
  [_pages addObject:p];
  [self open:p.bounds];
}
// The context's transform applies to links and destinations as it does to drawing.
- (CGPoint)onPage:(CGPoint)p { return CGPointApplyAffineTransform(p, CGContextGetCTM(_context.ref)); }
- (CGRect)rectOnPage:(CGRect)r { return CGRectApplyAffineTransform(r, CGContextGetCTM(_context.ref)); }
- (void)link:(id)target rect:(CGRect)r { if (_pages.count) [_pages.lastObject.links addObject:@[ [NSValue valueWithCGRect:[self rectOnPage:r]], target ]]; }
- (void)destination:(NSString *)name point:(CGPoint)p {
  if (_pages.count) _destinations[name] = @[ @(_pages.count - 1), [NSValue valueWithCGPoint:[self onPage:p]] ];
}

#pragma mark The file

// Text as UTF-16 in hex, which needs no escapes.
static NSString *Text(NSString *s) {
  NSMutableString *t = [NSMutableString stringWithString:@"<FEFF"];
  for (NSUInteger i = 0; i < s.length; i++) [t appendFormat:@"%04X", [s characterAtIndex:i]];
  [t appendString:@">"];
  return t;
}
// Bytes in hex, for addresses and names.
static NSString *Bytes(NSString *s) {
  NSMutableString *t = [NSMutableString stringWithString:@"<"];
  for (const uint8_t *b = (const uint8_t *)s.UTF8String; *b; b++) [t appendFormat:@"%02X", *b];
  [t appendString:@">"];
  return t;
}
// The picture's entries for a PDF image, and its rows, compressed.
static NSString *Picture(UIImage *i, NSData **rows) {
  SrImage *image = SIMImage(i.CGImage);
  int w = sr_image_pixel_width(image), h = sr_image_pixel_height(image);
  uint8_t *rgba = malloc((size_t)w * h * 4), *rgb = malloc((size_t)w * h * 3);
  sr_image_read_rgba(image, rgba, (int64_t)w * 4, true);
  for (size_t p = 0; p < (size_t)w * h; p++) memcpy(rgb + p * 3, rgba + p * 4, 3);
  uLongf length = compressBound((uLong)w * h * 3);
  NSMutableData *d = [NSMutableData dataWithLength:length];
  compress2(d.mutableBytes, &length, rgb, (uLong)w * h * 3, 3);
  d.length = length;
  free(rgba); free(rgb);
  *rows = d;
  return [NSString stringWithFormat:@"/Width %d /Height %d /ColorSpace /DeviceRGB /BitsPerComponent 8 /Filter /FlateDecode", w, h];
}
- (NSData *)finish {
  [self close];
  // A PDF has at least one page.
  if (!_pages.count) { [self open:_bounds]; [self beginPage:_bounds]; [self close]; }
  NSMutableData *file = [NSMutableData new];
  NSMutableDictionary<NSNumber *, NSNumber *> *places = [NSMutableDictionary new];
  void (^put)(NSString *) = ^(NSString *s) { [file appendData:[s dataUsingEncoding:NSASCIIStringEncoding]]; };
  void (^object)(NSUInteger, NSString *) = ^(NSUInteger n, NSString *s) {
    places[@(n)] = @(file.length);
    put([NSString stringWithFormat:@"%lu 0 obj\n%@\nendobj\n", (unsigned long)n, s]);
  };
  void (^stream)(NSUInteger, NSString *, NSData *) = ^(NSUInteger n, NSString *entries, NSData *d) {
    places[@(n)] = @(file.length);
    put([NSString stringWithFormat:@"%lu 0 obj\n<< %@ /Length %lu >>\nstream\n", (unsigned long)n, entries, (unsigned long)d.length]);
    [file appendData:d];
    put(@"\nendstream\nendobj\n");
  };
  put(@"%PDF-1.4\n");
  [file appendBytes:"%\xE2\xE3\xCF\xD3\n" length:6];
  // 1 is the catalog, 2 the list of pages, 3 the document's description; each page then has three objects.
  NSMutableString *kids = [NSMutableString new], *names = [NSMutableString new], *info = [NSMutableString new];
  for (NSUInteger i = 0; i < _pages.count; i++) [kids appendFormat:@"%lu 0 R ", (unsigned long)(4 + 3 * i)];
  for (NSString *name in [_destinations.allKeys sortedArrayUsingComparator:^(NSString *a, NSString *b) { return [Bytes(a) compare:Bytes(b)]; }]) {
    NSUInteger page = [_destinations[name][0] unsignedIntegerValue];
    CGPoint p = [_destinations[name][1] CGPointValue];
    [names appendFormat:@"%@ [%lu 0 R /XYZ %.3f %.3f null] ", Bytes(name), (unsigned long)(4 + 3 * page), p.x, _pages[page].bounds.size.height - p.y];
  }
  for (NSString *key in @[ @"Title", @"Author", @"Subject", @"Keywords", @"Creator" ]) {
    id v = _info[[@"kCGPDFContext" stringByAppendingString:key]];
    if ([v isKindOfClass:NSArray.class]) v = [v componentsJoinedByString:@", "];
    if ([v isKindOfClass:NSString.class]) [info appendFormat:@"/%@ %@ ", key, Text(v)];
  }
  object(1, [NSString stringWithFormat:@"<< /Type /Catalog /Pages 2 0 R /Names << /Dests << /Names [%@] >> >> >>", names]);
  object(2, [NSString stringWithFormat:@"<< /Type /Pages /Count %lu /Kids [%@] >>", (unsigned long)_pages.count, kids]);
  object(3, [NSString stringWithFormat:@"<< %@>>", info]);
  for (NSUInteger i = 0; i < _pages.count; i++) @autoreleasepool {
    SIMPDFPage *p = _pages[i];
    CGSize s = p.bounds.size;
    NSUInteger n = 4 + 3 * i;
    NSMutableString *links = [NSMutableString new];
    for (NSArray *l in p.links) {
      CGRect r = [l[0] CGRectValue];
      NSString *to = [l[1] isKindOfClass:NSURL.class] ? [NSString stringWithFormat:@"/A << /S /URI /URI %@ >>", Bytes([l[1] absoluteString])]
                                                      : [@"/Dest " stringByAppendingString:Bytes(l[1])];
      [links appendFormat:@"<< /Type /Annot /Subtype /Link /Border [0 0 0] /Rect [%.3f %.3f %.3f %.3f] %@ >> ",
          CGRectGetMinX(r), s.height - CGRectGetMaxY(r), CGRectGetMaxX(r), s.height - CGRectGetMinY(r), to];
    }
    object(n, [NSString stringWithFormat:@"<< /Type /Page /Parent 2 0 R /MediaBox [0 0 %.3f %.3f] /Resources << /XObject << /P %lu 0 R >> >> "
        "/Contents %lu 0 R /Annots [%@] >>", s.width, s.height, (unsigned long)(n + 2), (unsigned long)(n + 1), links]);
    stream(n + 1, @"", [[NSString stringWithFormat:@"q %.3f 0 0 %.3f 0 0 cm /P Do Q", s.width, s.height] dataUsingEncoding:NSASCIIStringEncoding]);
    NSData *rows = nil;
    NSString *entries = Picture(p.picture, &rows);
    stream(n + 2, [@"/Type /XObject /Subtype /Image " stringByAppendingString:entries], rows);
  }
  NSUInteger count = 4 + 3 * _pages.count, table = file.length;
  put([NSString stringWithFormat:@"xref\n0 %lu\n0000000000 65535 f \n", (unsigned long)count]);
  for (NSUInteger n = 1; n < count; n++) put([NSString stringWithFormat:@"%010lu 00000 n \n", places[@(n)].unsignedLongValue]);
  put([NSString stringWithFormat:@"trailer\n<< /Size %lu /Root 1 0 R /Info 3 0 R >>\nstartxref\n%lu\n%%%%EOF\n", (unsigned long)count, (unsigned long)table]);
  return file;
}
@end

#pragma mark Functions

// The open contexts, each with where its file goes.
static NSMutableArray<NSArray *> *gWriters;
static SIMPDFWriter *Writer(void) { return gWriters.lastObject[0]; }
static void Begin(id target, CGRect bounds, NSDictionary *info) {
  if (!gWriters) gWriters = [NSMutableArray new];
  [gWriters addObject:@[ [[SIMPDFWriter alloc] initWithBounds:bounds info:info], target ]];
}
BOOL UIGraphicsBeginPDFContextToFile(NSString *path, CGRect bounds, NSDictionary *info) {
  if (![NSData.data writeToFile:path atomically:NO]) return NO;
  Begin([path copy], bounds, info);
  return YES;
}
void UIGraphicsBeginPDFContextToData(NSMutableData *data, CGRect bounds, NSDictionary *info) { Begin(data, bounds, info); }
void UIGraphicsEndPDFContext(void) {
  if (!gWriters.count) return;
  NSData *file = [Writer() finish];
  id target = gWriters.lastObject[1];
  if ([target isKindOfClass:NSString.class]) [file writeToFile:target atomically:YES]; else [target setData:file];
  [gWriters removeLastObject];
}
void UIGraphicsBeginPDFPage(void) { [Writer() beginPage:CGRectZero]; }
void UIGraphicsBeginPDFPageWithInfo(CGRect bounds, NSDictionary *info) { [Writer() beginPage:bounds]; }
CGRect UIGraphicsGetPDFContextBounds(void) { return gWriters.count ? Writer().bounds : CGRectZero; }
void UIGraphicsSetPDFContextURLForRect(NSURL *url, CGRect r) { [Writer() link:url rect:r]; }
void UIGraphicsAddPDFContextDestinationAtPoint(NSString *name, CGPoint p) { [Writer() destination:name point:p]; }
void UIGraphicsSetPDFContextDestinationForRect(NSString *name, CGRect r) { [Writer() link:name rect:r]; }

#pragma mark The renderer

@interface UIGraphicsPDFRendererFormat ()
@property(nonatomic) CGRect bounds;
@end
@implementation UIGraphicsPDFRendererFormat
- (instancetype)init { if ((self = [super init])) _documentInfo = @{}; return self; }
+ (instancetype)defaultFormat { return [self new]; }
+ (instancetype)preferredFormat { return [self new]; }
- (id)copyWithZone:(NSZone *)z { UIGraphicsPDFRendererFormat *f = [self.class new]; f.documentInfo = _documentInfo; f.bounds = _bounds; return f; }
@end

@interface UIGraphicsPDFRendererContext () { @public SIMPDFWriter *_writer; }
@property(nonatomic) UIGraphicsPDFRendererFormat *format;
@end
@implementation UIGraphicsPDFRendererContext
- (CGContextRef)CGContext { return _writer.CGContext; }
- (CGRect)pdfContextBounds { return _writer.bounds; }
- (void)beginPage { [_writer beginPage:CGRectZero]; }
- (void)beginPageWithBounds:(CGRect)b pageInfo:(NSDictionary *)info { [_writer beginPage:b]; }
- (void)setURL:(NSURL *)url forRect:(CGRect)r { [_writer link:url rect:r]; }
- (void)addDestinationWithName:(NSString *)name atPoint:(CGPoint)p { [_writer destination:name point:p]; }
- (void)setDestinationWithName:(NSString *)name forRect:(CGRect)r { [_writer link:name rect:r]; }
- (void)fillRect:(CGRect)r { CGContextFillRect(self.CGContext, r); }
- (void)strokeRect:(CGRect)r { CGContextStrokeRect(self.CGContext, r); }
- (void)clipToRect:(CGRect)r { CGContextClipToRect(self.CGContext, r); }
@end

@implementation UIGraphicsPDFRenderer
- (instancetype)initWithBounds:(CGRect)b { return [self initWithBounds:b format:[UIGraphicsPDFRendererFormat new]]; }
- (instancetype)initWithBounds:(CGRect)b format:(UIGraphicsPDFRendererFormat *)f {
  if ((self = [super init])) { _format = [f copy]; _format.bounds = b; }
  return self;
}
- (NSData *)PDFDataWithActions:(void (NS_NOESCAPE ^)(UIGraphicsPDFRendererContext *))actions {
  UIGraphicsPDFRendererContext *c = [UIGraphicsPDFRendererContext new];
  c.format = _format;
  c->_writer = [[SIMPDFWriter alloc] initWithBounds:_format.bounds info:_format.documentInfo];
  actions(c);
  return [c->_writer finish];
}
- (BOOL)writePDFToURL:(NSURL *)url withActions:(void (NS_NOESCAPE ^)(UIGraphicsPDFRendererContext *))actions error:(NSError **)e {
  return [[self PDFDataWithActions:actions] writeToURL:url options:NSDataWritingAtomic error:e];
}
@end
