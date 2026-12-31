// PDF contexts. A page is recorded, and the renderer writes the recordings to a file with real text and shapes (rendering/src/pdf.cpp).
#import "UIKitPrivate.h"
#import "SIMBridge.h"

@interface SIMPDFWriter : NSObject {
  CGRect _bounds, _page;
  SrPdf *_pdf;
  BOOL _inPage, _hasPages;
  SIMCGContext *_context;
}
@end
@implementation SIMPDFWriter
- (instancetype)initWithBounds:(CGRect)b info:(NSDictionary *)info {
  if ((self = [super init])) {
    // An empty size stands for US Letter.
    _bounds = CGRectIsEmpty(b) ? CGRectMake(0, 0, 612, 792) : CGRectStandardize(b);
    NSString * (^about)(NSString *) = ^NSString *(NSString *key) {
      id v = info[[@"kCGPDFContext" stringByAppendingString:key]];
      if ([v isKindOfClass:NSArray.class]) v = [v componentsJoinedByString:@", "];
      return [v isKindOfClass:NSString.class] ? v : nil;
    };
    _pdf = sr_pdf_create(about(@"Title").UTF8String, about(@"Author").UTF8String, about(@"Subject").UTF8String,
                         about(@"Keywords").UTF8String, about(@"Creator").UTF8String);
    // What is drawn before the first page is lost.
    [self open:_bounds];
  }
  return self;
}
- (void)dealloc { if (_pdf) sr_pdf_finish(_pdf, Drop, NULL); }
static void Drop(void *user, const void *bytes, size_t count) {}
- (void)open:(CGRect)b {
  _page = b;
  _context = [[SIMCGContext alloc] initTaking:sr_context_create_page((SrSize){b.size.width, b.size.height})];
  UIGraphicsPushContext(_context.ref);
  CGContextTranslateCTM(_context.ref, -b.origin.x, -b.origin.y);
}
- (void)close {
  UIGraphicsPopContext();
  SrPicture *drawn = sr_context_finish_recording(_context->_c);
  if (_inPage) sr_pdf_add_page(_pdf, drawn, (SrSize){_page.size.width, _page.size.height});
  _inPage = NO;
  if (drawn) sr_release(drawn);
}
- (CGContextRef)CGContext { return _context.ref; }
- (CGRect)bounds { return _page; }
- (void)beginPage:(CGRect)b {
  [self close];
  [self open:CGRectIsEmpty(b) ? _bounds : CGRectStandardize(b)];
  _inPage = _hasPages = YES;
}
// The context's transform applies to links and destinations as it does to drawing.
- (void)link:(id)target rect:(CGRect)r {
  if (!_inPage) return;
  r = CGRectApplyAffineTransform(r, CGContextGetCTM(_context.ref));
  SrRect place = sr_rect(r.origin.x, r.origin.y, r.size.width, r.size.height);
  if ([target isKindOfClass:NSURL.class]) sr_pdf_link(_pdf, place, [target absoluteString].UTF8String);
  else sr_pdf_link_to_destination(_pdf, place, [target UTF8String]);
}
- (void)destination:(NSString *)name point:(CGPoint)p {
  if (!_inPage) return;
  p = CGPointApplyAffineTransform(p, CGContextGetCTM(_context.ref));
  sr_pdf_destination(_pdf, (SrPoint){p.x, p.y}, name.UTF8String);
}
static void Append(void *user, const void *bytes, size_t count) { [(__bridge NSMutableData *)user appendBytes:bytes length:count]; }
- (NSData *)finish {
  if (!_hasPages) [self beginPage:_bounds];  // a PDF has at least one page
  [self close];
  NSMutableData *file = [NSMutableData new];
  sr_pdf_finish(_pdf, Append, (__bridge void *)file);
  _pdf = NULL;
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

@implementation UIGraphicsPDFRendererFormat
+ (instancetype)defaultFormat { return [super defaultFormat]; }
+ (instancetype)preferredFormat { return [super preferredFormat]; }
- (instancetype)init { if ((self = [super init])) _documentInfo = @{}; return self; }
- (id)copyWithZone:(NSZone *)z { UIGraphicsPDFRendererFormat *f = [super copyWithZone:z]; f.documentInfo = _documentInfo; return f; }
@end

@interface UIGraphicsPDFRendererContext () { @public SIMPDFWriter *_writer; }
@end
@implementation UIGraphicsPDFRendererContext
- (CGContextRef)CGContext { return _writer.CGContext; }
- (CGRect)pdfContextBounds { return _writer.bounds; }
- (void)beginPage { [_writer beginPage:CGRectZero]; }
- (void)beginPageWithBounds:(CGRect)b pageInfo:(NSDictionary *)info { [_writer beginPage:b]; }
- (void)setURL:(NSURL *)url forRect:(CGRect)r { [_writer link:url rect:r]; }
- (void)addDestinationWithName:(NSString *)name atPoint:(CGPoint)p { [_writer destination:name point:p]; }
- (void)setDestinationWithName:(NSString *)name forRect:(CGRect)r { [_writer link:name rect:r]; }
@end

@implementation UIGraphicsPDFRenderer
- (instancetype)initWithBounds:(CGRect)b { return [self initWithBounds:b format:[UIGraphicsPDFRendererFormat new]]; }
- (instancetype)initWithBounds:(CGRect)b format:(UIGraphicsPDFRendererFormat *)f {
  if ((self = [super initWithBounds:b])) { self.format = [f copy]; [self.format setBounds:b]; }
  return self;
}
- (NSData *)PDFDataWithActions:(void (NS_NOESCAPE ^)(UIGraphicsPDFRendererContext *))actions {
  UIGraphicsPDFRendererContext *c = [UIGraphicsPDFRendererContext new];
  UIGraphicsPDFRendererFormat *_format = self.format;
  c.format = _format;
  c->_writer = [[SIMPDFWriter alloc] initWithBounds:_format.bounds info:_format.documentInfo];
  actions(c);
  return [c->_writer finish];
}
- (BOOL)writePDFToURL:(NSURL *)url withActions:(void (NS_NOESCAPE ^)(UIGraphicsPDFRendererContext *))actions error:(NSError **)e {
  return [[self PDFDataWithActions:actions] writeToURL:url options:NSDataWritingAtomic error:e];
}
@end
