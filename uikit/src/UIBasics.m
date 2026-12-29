#import "UIKitPrivate.h"

const UIEdgeInsets UIEdgeInsetsZero = {0, 0, 0, 0};
NSString *NSStringFromCGPoint(CGPoint p) { return [NSString stringWithFormat:@"{%g, %g}", p.x, p.y]; }
NSString *NSStringFromCGSize(CGSize s) { return [NSString stringWithFormat:@"{%g, %g}", s.width, s.height]; }
NSString *NSStringFromCGRect(CGRect r) {
  return [NSString stringWithFormat:@"{{%g, %g}, {%g, %g}}", r.origin.x, r.origin.y, r.size.width, r.size.height];
}
NSString *NSStringFromUIEdgeInsets(UIEdgeInsets i) {
  return [NSString stringWithFormat:@"{%g, %g, %g, %g}", i.top, i.left, i.bottom, i.right];
}

#pragma mark Drawing context stack

static NSMutableArray *gContexts;  // SIMCGContext
CGContextRef UIGraphicsGetCurrentContext(void) { return (__bridge CGContextRef)gContexts.lastObject; }
void UIGraphicsPushContext(CGContextRef c) {
  if (!gContexts) gContexts = [NSMutableArray new];
  [gContexts addObject:(__bridge id)c];
}
void UIGraphicsPopContext(void) { [gContexts removeLastObject]; }

#pragma mark UIFont

const UIFontWeight UIFontWeightUltraLight = -0.8, UIFontWeightThin = -0.6, UIFontWeightLight = -0.4,
    UIFontWeightRegular = 0, UIFontWeightMedium = 0.23, UIFontWeightSemibold = 0.3, UIFontWeightBold = 0.4,
    UIFontWeightHeavy = 0.56, UIFontWeightBlack = 0.62;
#define STYLE(n) UIFontTextStyle const UIFontTextStyle##n = @"UICTFontTextStyle" #n;
STYLE(LargeTitle) STYLE(Title1) STYLE(Title2) STYLE(Title3) STYLE(Headline) STYLE(Subheadline)
STYLE(Body) STYLE(Callout) STYLE(Footnote) STYLE(Caption1) STYLE(Caption2)

// UIKit weights are -1...1; the renderer takes 100...900.
static double RendererWeight(UIFontWeight w) {
  static const double from[] = {-0.8, -0.6, -0.4, 0, 0.23, 0.3, 0.4, 0.56, 0.62};
  if (w <= from[0]) return 100;
  for (int i = 1; i < 9; i++)
    if (w <= from[i]) return 100 * i + 100 * (w - from[i - 1]) / (from[i] - from[i - 1]);
  return 900;
}

UIFontDescriptorSystemDesign const UIFontDescriptorSystemDesignDefault = @"NSCTFontUIFontDesignDefault",
    UIFontDescriptorSystemDesignSerif = @"NSCTFontUIFontDesignSerif", UIFontDescriptorSystemDesignRounded = @"NSCTFontUIFontDesignRounded",
    UIFontDescriptorSystemDesignMonospaced = @"NSCTFontUIFontDesignMonospaced";
@implementation UIFontDescriptor { @package NSString *_family; double _weight; BOOL _italic; }
static UIFontDescriptor *Descriptor(NSString *family, CGFloat size, double weight, BOOL italic) {
  UIFontDescriptor *d = [UIFontDescriptor new];
  d->_family = family; d->_pointSize = size; d->_weight = weight; d->_italic = italic;
  return d;
}
+ (UIFontDescriptor *)preferredFontDescriptorWithTextStyle:(UIFontTextStyle)s { return [UIFont preferredFontForTextStyle:s].fontDescriptor; }
- (id)copyWithZone:(NSZone *)z { return self; }
- (UIFontDescriptorSymbolicTraits)symbolicTraits {
  return (_italic ? UIFontDescriptorTraitItalic : 0) | (_weight >= 600 ? UIFontDescriptorTraitBold : 0) |
         ([_family isEqual:@"system-mono"] ? UIFontDescriptorTraitMonoSpace : 0);
}
- (UIFontDescriptor *)fontDescriptorWithSymbolicTraits:(UIFontDescriptorSymbolicTraits)t {
  double w = t & UIFontDescriptorTraitBold ? MAX(_weight, 600) : _weight >= 600 ? 400 : _weight;
  return Descriptor(_family, _pointSize, w, (t & UIFontDescriptorTraitItalic) != 0);
}
- (UIFontDescriptor *)fontDescriptorWithDesign:(UIFontDescriptorSystemDesign)d {
  if (![_family hasPrefix:@"system"]) return nil;
  NSString *f = @{UIFontDescriptorSystemDesignSerif : @"system-serif", UIFontDescriptorSystemDesignRounded : @"system-rounded",
                  UIFontDescriptorSystemDesignMonospaced : @"system-mono"}[d] ?: @"system";
  return Descriptor(f, _pointSize, _weight, _italic);
}
- (UIFontDescriptor *)fontDescriptorWithSize:(CGFloat)s { return Descriptor(_family, s, _weight, _italic); }
@end

@implementation UIFont { SrFont *_font; SrFontMetrics _m; NSString *_family; }
// Takes over the caller's reference.
- (instancetype)initWithRenderer:(SrFont *)f {
  if ((self = [super init])) { _font = f; _m = sr_font_metrics(f); }
  return self;
}
- (void)dealloc { sr_release(_font); }
- (id)copyWithZone:(NSZone *)z { return self; }
- (SrFont *)srFont { return _font; }
+ (UIFont *)family:(const char *)f size:(CGFloat)s weight:(UIFontWeight)w italic:(bool)i {
  UIFont *font = [[self alloc] initWithRenderer:sr_font_create(f, s, RendererWeight(w), i)];
  font->_family = @(f);
  return font;
}
+ (UIFont *)monospacedDigitSystemFontOfSize:(CGFloat)s weight:(UIFontWeight)w {
  UIFont *plain = [self systemFontOfSize:s weight:w];
  UIFont *font = [[self alloc] initWithRenderer:sr_font_copy_monospaced_digits(plain.srFont)];
  font->_family = plain->_family;
  return font;
}
- (UIFontDescriptor *)fontDescriptor { return Descriptor(_family ?: self.familyName, _m.size, sr_font_weight(_font), sr_font_is_italic(_font)); }
+ (UIFont *)fontWithDescriptor:(UIFontDescriptor *)d size:(CGFloat)s {
  UIFont *f = [[self alloc] initWithRenderer:sr_font_create(d->_family.UTF8String, s > 0 ? s : d.pointSize, d->_weight, d->_italic)];
  f->_family = d->_family;
  return f;
}
+ (UIFont *)systemFontOfSize:(CGFloat)s { return [self family:"system" size:s weight:0 italic:false]; }
+ (UIFont *)systemFontOfSize:(CGFloat)s weight:(UIFontWeight)w { return [self family:"system" size:s weight:w italic:false]; }
+ (UIFont *)boldSystemFontOfSize:(CGFloat)s { return [self family:"system" size:s weight:UIFontWeightSemibold italic:false]; }
+ (UIFont *)italicSystemFontOfSize:(CGFloat)s { return [self family:"system" size:s weight:0 italic:true]; }
+ (UIFont *)monospacedSystemFontOfSize:(CGFloat)s weight:(UIFontWeight)w { return [self family:"system-mono" size:s weight:w italic:false]; }
+ (UIFont *)fontWithName:(NSString *)name size:(CGFloat)s {
  SrFont *f = sr_font_create_postscript(name.UTF8String, s);
  if (!f && sr_font_family_exists(name.UTF8String)) f = sr_font_create(name.UTF8String, s, 400, false);
  return f ? [[self alloc] initWithRenderer:f] : nil;
}
// Sizes and leading at the default ("Large") content size category, from the Human Interface Guidelines.
+ (UIFont *)preferredFontForTextStyle:(UIFontTextStyle)style {
  static NSDictionary<NSString *, NSNumber *> *sizes, *lines; static dispatch_once_t once;
  dispatch_once(&once, ^{
    sizes = @{UIFontTextStyleLargeTitle : @34, UIFontTextStyleTitle1 : @28, UIFontTextStyleTitle2 : @22,
              UIFontTextStyleTitle3 : @20, UIFontTextStyleHeadline : @17, UIFontTextStyleBody : @17,
              UIFontTextStyleCallout : @16, UIFontTextStyleSubheadline : @15, UIFontTextStyleFootnote : @13,
              UIFontTextStyleCaption1 : @12, UIFontTextStyleCaption2 : @11};
    lines = @{UIFontTextStyleLargeTitle : @41, UIFontTextStyleTitle1 : @34, UIFontTextStyleTitle2 : @28,
              UIFontTextStyleTitle3 : @25, UIFontTextStyleHeadline : @22, UIFontTextStyleBody : @22,
              UIFontTextStyleCallout : @21, UIFontTextStyleSubheadline : @20, UIFontTextStyleFootnote : @18,
              UIFontTextStyleCaption1 : @16, UIFontTextStyleCaption2 : @13};
  });
  NSNumber *n = sizes[style];
  BOOL heavy = [style isEqualToString:UIFontTextStyleHeadline];
  UIFont *f = [self systemFontOfSize:n ? n.doubleValue : 17 weight:heavy ? UIFontWeightSemibold : UIFontWeightRegular];
  f.simLineGap = MAX(0, (n ? lines[style].doubleValue : 22) - f.lineHeight);
  return f;
}
static NSString *FontString(const SrFont *f, size_t (*get)(const SrFont *, char *, size_t)) {
  char buf[256];
  size_t n = get(f, buf, sizeof buf);
  return [[NSString alloc] initWithBytes:buf length:MIN(n, sizeof buf - 1) encoding:NSUTF8StringEncoding] ?: @"";
}
- (NSString *)familyName { return FontString(_font, sr_font_family_name); }
- (NSString *)fontName { return FontString(_font, sr_font_postscript_name); }
- (UIFont *)fontWithSize:(CGFloat)s { return [UIFont fontWithDescriptor:self.fontDescriptor size:s]; }
+ (CGFloat)labelFontSize { return 17; }
+ (CGFloat)buttonFontSize { return 18; }
+ (CGFloat)systemFontSize { return 14; }
- (CGFloat)pointSize { return _m.size; }
- (CGFloat)ascender { return _m.ascent; }
- (CGFloat)descender { return -_m.descent; }
- (CGFloat)capHeight { return _m.cap_height; }
- (CGFloat)xHeight { return _m.x_height; }
- (CGFloat)leading { return _m.leading; }
- (CGFloat)lineHeight { return _m.ascent + _m.descent; }
- (BOOL)isEqual:(id)o {
  if (![o isKindOfClass:[UIFont class]]) return NO;
  UIFont *f = o;
  return f == self || (f.pointSize == self.pointSize && sr_font_weight(f->_font) == sr_font_weight(_font) &&
                       [f.fontName isEqualToString:self.fontName]);
}
- (NSUInteger)hash { return self.fontName.hash ^ (NSUInteger)(self.pointSize * 100); }
@end

#pragma mark Text

#define KEY(n, v) NSAttributedStringKey const NS##n##AttributeName = @v;
KEY(Font, "NSFont") KEY(ParagraphStyle, "NSParagraphStyle") KEY(ForegroundColor, "NSColor") KEY(BackgroundColor, "NSBackgroundColor")
KEY(Kern, "NSKern") KEY(UnderlineStyle, "NSUnderline") KEY(StrikethroughStyle, "NSStrikethrough") KEY(UnderlineColor, "NSUnderlineColor")
KEY(StrikethroughColor, "NSStrikethroughColor") KEY(BaselineOffset, "NSBaselineOffset")
#undef KEY

@implementation NSParagraphStyle
@synthesize alignment = _alignment, lineBreakMode = _lineBreakMode, lineSpacing = _lineSpacing, paragraphSpacing = _paragraphSpacing,
            lineHeightMultiple = _lineHeightMultiple, minimumLineHeight = _minimumLineHeight, maximumLineHeight = _maximumLineHeight;
+ (NSParagraphStyle *)defaultParagraphStyle { return [NSParagraphStyle new]; }
- (instancetype)init { if ((self = [super init])) _alignment = NSTextAlignmentNatural; return self; }
- (id)simCopyAs:(Class)c {
  NSParagraphStyle *p = [c new];
  p->_alignment = _alignment; p->_lineBreakMode = _lineBreakMode; p->_lineSpacing = _lineSpacing; p->_paragraphSpacing = _paragraphSpacing;
  p->_lineHeightMultiple = _lineHeightMultiple; p->_minimumLineHeight = _minimumLineHeight; p->_maximumLineHeight = _maximumLineHeight;
  return p;
}
- (id)copyWithZone:(NSZone *)z { return [self class] == [NSParagraphStyle class] ? self : [self simCopyAs:[NSParagraphStyle class]]; }
- (id)mutableCopyWithZone:(NSZone *)z { return [self simCopyAs:[NSMutableParagraphStyle class]]; }
- (BOOL)isEqual:(id)o {
  if (![o isKindOfClass:[NSParagraphStyle class]]) return NO;
  NSParagraphStyle *p = o;
  return p->_alignment == _alignment && p->_lineBreakMode == _lineBreakMode && p->_lineSpacing == _lineSpacing && p->_paragraphSpacing == _paragraphSpacing &&
         p->_lineHeightMultiple == _lineHeightMultiple && p->_minimumLineHeight == _minimumLineHeight && p->_maximumLineHeight == _maximumLineHeight;
}
- (NSUInteger)hash { return (NSUInteger)(_alignment * 31 + _lineSpacing * 7 + _lineBreakMode); }
@end
@implementation NSMutableParagraphStyle
@dynamic alignment, lineBreakMode, lineSpacing, paragraphSpacing, lineHeightMultiple, minimumLineHeight, maximumLineHeight;
- (void)setAlignment:(NSTextAlignment)v { _alignment = v; }
- (void)setLineBreakMode:(NSLineBreakMode)v { _lineBreakMode = v; }
- (void)setLineSpacing:(CGFloat)v { _lineSpacing = v; }
- (void)setParagraphSpacing:(CGFloat)v { _paragraphSpacing = v; }
- (void)setLineHeightMultiple:(CGFloat)v { _lineHeightMultiple = v; }
- (void)setMinimumLineHeight:(CGFloat)v { _minimumLineHeight = v; }
- (void)setMaximumLineHeight:(CGFloat)v { _maximumLineHeight = v; }
@end

static int32_t LineStyle(NSNumber *n) {
  NSInteger v = n.integerValue;
  if (!v) return SR_LINE_NONE;
  if (v & NSUnderlineStylePatternDot) return SR_LINE_DOTTED;
  if (v & NSUnderlineStylePatternDash) return SR_LINE_DASHED;
  return (v & 0xf) == NSUnderlineStyleDouble ? SR_LINE_DOUBLE : SR_LINE_SINGLE;
}
SrTextLayout *SIMCreateTextLayout(NSAttributedString *s, CGSize limit, NSInteger lines, NSTextAlignment align, NSLineBreakMode lineBreak) {
  SrText *t = sr_text_create();
  NSParagraphStyle *para = nil;
  CGFloat gap = 0;
  for (NSUInteger i = 0; i < s.length;) {
    NSRange run;
    NSDictionary *d = [s attributesAtIndex:i effectiveRange:&run];
    run = NSMakeRange(i, NSMaxRange(run) - i);
    SrTextAttributes a = sr_text_attributes_default();
    UIFont *font = d[NSFontAttributeName];
    if (font) a.font = font.srFont;
    if (!i) gap = font.simLineGap;
    UIColor *fg = d[NSForegroundColorAttributeName], *bg = d[NSBackgroundColorAttributeName];
    if (fg) a.color = SIMColor(fg.CGColor);
    if (bg) a.background = SIMColor(bg.CGColor);
    a.kern = [d[NSKernAttributeName] doubleValue];
    a.baseline_offset = [d[NSBaselineOffsetAttributeName] doubleValue];
    a.underline = LineStyle(d[NSUnderlineStyleAttributeName]);
    a.strikethrough = LineStyle(d[NSStrikethroughStyleAttributeName]);
    UIColor *line = d[NSUnderlineColorAttributeName], *strike = d[NSStrikethroughColorAttributeName];
    if (line) a.underline_color = SIMColor(line.CGColor);
    if (strike) a.strikethrough_color = SIMColor(strike.CGColor);
    if (!para) para = d[NSParagraphStyleAttributeName];
    NSData *utf8 = [[s.string substringWithRange:run] dataUsingEncoding:NSUTF8StringEncoding];
    sr_text_append(t, utf8.bytes, utf8.length, &a);
    i = NSMaxRange(run);
  }
  SrParagraphStyle p = sr_paragraph_style_default();
  p.max_width = limit.width; p.max_height = limit.height;
  p.max_lines = (int32_t)lines;
  p.align = (SrTextAlign)align;
  p.line_break = (SrLineBreak)lineBreak;
  p.line_spacing = gap;  // measured on a body label: lines are 22 points apart
  if (para) {
    if (para.alignment != NSTextAlignmentNatural) p.align = (SrTextAlign)para.alignment;
    p.line_spacing += para.lineSpacing; p.paragraph_spacing = para.paragraphSpacing; p.line_height_multiple = para.lineHeightMultiple;
    p.min_line_height = para.minimumLineHeight; p.max_line_height = para.maximumLineHeight;
  }
  SrTextLayout *l = sr_text_layout_create(t, &p);
  sr_release(t);
  return l;
}

#pragma mark Helpers

CGFloat SIMCeilToPixel(CGFloat v) {
  CGFloat s = UIScreen.mainScreen.scale;
  return ceil(v * s - 1e-6) / s;
}
void SIMPerform(id target, SEL action, id sender, UIEvent *event) {
  // The callee may declare fewer arguments; both our ABIs ignore the extra ones.
  IMP imp = [target methodForSelector:action];
  ((void (*)(id, SEL, id, id))imp)(target, action, sender, event);
}

static NSMutableArray *gClients;
static NSMutableArray *gAfterLayout;
void SIMAddFrameClient(id<SIMFrameClient> c) {
  if (!gClients) gClients = [NSMutableArray new];
  if ([gClients indexOfObjectIdenticalTo:c] == NSNotFound) [gClients addObject:c];
}
void SIMRunFrameClients(NSTimeInterval now) {
  for (id<SIMFrameClient> c in [gClients copy])
    if (![c simFrameAtTime:now]) [gClients removeObjectIdenticalTo:c];
}
void SIMAfterLayout(dispatch_block_t b) {
  if (!gAfterLayout) gAfterLayout = [NSMutableArray new];
  [gAfterLayout addObject:[b copy]];
}
BOOL SIMFrameWorkIsIdle(void) {
  for (id<SIMFrameClient> c in gClients) if (![c respondsToSelector:@selector(simNeverSettles)] || !c.simNeverSettles) return NO;
  return !gAfterLayout.count;
}
void SIMRunAfterLayout(void) {
  NSArray *blocks = [gAfterLayout copy];
  [gAfterLayout removeAllObjects];
  for (dispatch_block_t b in blocks) b();
}

@implementation NSValue (UIGeometryExtensions)
+ (NSValue *)valueWithCGPoint:(CGPoint)v { return [NSValue valueWithBytes:&v objCType:@encode(CGPoint)]; }
- (CGPoint)CGPointValue { CGPoint v; [self getValue:&v]; return v; }
+ (NSValue *)valueWithCGSize:(CGSize)v { return [NSValue valueWithBytes:&v objCType:@encode(CGSize)]; }
- (CGSize)CGSizeValue { CGSize v; [self getValue:&v]; return v; }
+ (NSValue *)valueWithCGRect:(CGRect)v { return [NSValue valueWithBytes:&v objCType:@encode(CGRect)]; }
- (CGRect)CGRectValue { CGRect v; [self getValue:&v]; return v; }
+ (NSValue *)valueWithCGVector:(CGVector)v { return [NSValue valueWithBytes:&v objCType:@encode(CGVector)]; }
- (CGVector)CGVectorValue { CGVector v; [self getValue:&v]; return v; }
+ (NSValue *)valueWithCGAffineTransform:(CGAffineTransform)v { return [NSValue valueWithBytes:&v objCType:@encode(CGAffineTransform)]; }
- (CGAffineTransform)CGAffineTransformValue { CGAffineTransform v; [self getValue:&v]; return v; }
+ (NSValue *)valueWithUIEdgeInsets:(UIEdgeInsets)v { return [NSValue valueWithBytes:&v objCType:@encode(UIEdgeInsets)]; }
- (UIEdgeInsets)UIEdgeInsetsValue { UIEdgeInsets v; [self getValue:&v]; return v; }
+ (NSValue *)valueWithDirectionalEdgeInsets:(NSDirectionalEdgeInsets)v { return [NSValue valueWithBytes:&v objCType:@encode(NSDirectionalEdgeInsets)]; }
- (NSDirectionalEdgeInsets)directionalEdgeInsetsValue { NSDirectionalEdgeInsets v; [self getValue:&v]; return v; }
@end
