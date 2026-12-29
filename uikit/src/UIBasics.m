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

static NSMutableArray<NSValue *> *gContexts;
CGContextRef UIGraphicsGetCurrentContext(void) { return gContexts.lastObject.pointerValue; }
void UIGraphicsPushContext(CGContextRef c) {
  if (!gContexts) gContexts = [NSMutableArray new];
  [gContexts addObject:[NSValue valueWithPointer:c]];
}
void UIGraphicsPopContext(void) { [gContexts removeLastObject]; }

#pragma mark UIColor

@implementation UIColor { CGColorRef _c; }
- (instancetype)initWithRed:(CGFloat)r green:(CGFloat)g blue:(CGFloat)b alpha:(CGFloat)a {
  if ((self = [super init])) _c = CGColorCreateSRGB(r, g, b, a);
  return self;
}
- (instancetype)initWithWhite:(CGFloat)w alpha:(CGFloat)a { return [self initWithRed:w green:w blue:w alpha:a]; }
- (void)dealloc { CGColorRelease(_c); }
- (id)copyWithZone:(NSZone *)zone { return self; }
- (CGColorRef)CGColor { return _c; }
- (BOOL)isEqual:(id)o { return [o isKindOfClass:[UIColor class]] && CGColorEqualToColor(_c, ((UIColor *)o)->_c); }
- (NSUInteger)hash {
  const CGFloat *k = CGColorGetComponents(_c);
  return (NSUInteger)(k[0] * 255) << 24 ^ (NSUInteger)(k[1] * 255) << 16 ^ (NSUInteger)(k[2] * 255) << 8 ^ (NSUInteger)(k[3] * 255);
}
- (NSString *)description {
  const CGFloat *k = CGColorGetComponents(_c);
  return [NSString stringWithFormat:@"<UIColor sRGB %g %g %g %g>", k[0], k[1], k[2], k[3]];
}
+ (UIColor *)colorWithRed:(CGFloat)r green:(CGFloat)g blue:(CGFloat)b alpha:(CGFloat)a { return [[self alloc] initWithRed:r green:g blue:b alpha:a]; }
+ (UIColor *)colorWithWhite:(CGFloat)w alpha:(CGFloat)a { return [[self alloc] initWithWhite:w alpha:a]; }
+ (UIColor *)colorWithHue:(CGFloat)h saturation:(CGFloat)s brightness:(CGFloat)v alpha:(CGFloat)a {
  CGFloat (^f)(CGFloat) = ^(CGFloat n) {
    CGFloat k = fmod(n + h * 6, 6);
    return v - v * s * MAX(0, MIN(MIN(k, 4 - k), 1));
  };
  return [self colorWithRed:f(5) green:f(3) blue:f(1) alpha:a];
}
+ (UIColor *)colorWithCGColor:(CGColorRef)c {
  const CGFloat *k = CGColorGetComponents(c);
  return k ? [self colorWithRed:k[0] green:k[1] blue:k[2] alpha:k[3]] : self.clearColor;
}
- (UIColor *)colorWithAlphaComponent:(CGFloat)a {
  const CGFloat *k = CGColorGetComponents(_c);
  return [UIColor colorWithRed:k[0] green:k[1] blue:k[2] alpha:a];
}
- (BOOL)getRed:(CGFloat *)r green:(CGFloat *)g blue:(CGFloat *)b alpha:(CGFloat *)a {
  const CGFloat *k = CGColorGetComponents(_c);
  if (r) *r = k[0]; if (g) *g = k[1]; if (b) *b = k[2]; if (a) *a = k[3];
  return YES;
}
- (void)setFill { CGContextRef c = UIGraphicsGetCurrentContext(); if (c) CGContextSetFillColorWithColor(c, _c); }
- (void)setStroke { CGContextRef c = UIGraphicsGetCurrentContext(); if (c) CGContextSetStrokeColorWithColor(c, _c); }
- (void)set { [self setFill]; [self setStroke]; }

#define COLOR(name, r, g, b, a) + (UIColor *)name { \
  static UIColor *c; static dispatch_once_t once; \
  dispatch_once(&once, ^{ c = [[UIColor alloc] initWithRed:(r) / 255.0 green:(g) / 255.0 blue:(b) / 255.0 alpha:a]; }); return c; }
COLOR(blackColor, 0, 0, 0, 1)            COLOR(whiteColor, 255, 255, 255, 1)
COLOR(clearColor, 0, 0, 0, 0)            COLOR(grayColor, 127.5, 127.5, 127.5, 1)
COLOR(darkGrayColor, 85, 85, 85, 1)      COLOR(lightGrayColor, 170, 170, 170, 1)
COLOR(redColor, 255, 0, 0, 1)            COLOR(greenColor, 0, 255, 0, 1)
COLOR(blueColor, 0, 0, 255, 1)           COLOR(cyanColor, 0, 255, 255, 1)
COLOR(yellowColor, 255, 255, 0, 1)       COLOR(magentaColor, 255, 0, 255, 1)
COLOR(orangeColor, 255, 127.5, 0, 1)     COLOR(purpleColor, 127.5, 0, 127.5, 1)
COLOR(brownColor, 153, 102, 51, 1)
// Light appearance values. Dark mode needs trait collections, which come later.
COLOR(systemRedColor, 255, 59, 48, 1)    COLOR(systemGreenColor, 52, 199, 89, 1)
COLOR(systemBlueColor, 0, 122, 255, 1)   COLOR(systemOrangeColor, 255, 149, 0, 1)
COLOR(systemYellowColor, 255, 204, 0, 1) COLOR(systemPinkColor, 255, 45, 85, 1)
COLOR(systemPurpleColor, 175, 82, 222, 1) COLOR(systemTealColor, 48, 176, 199, 1)
COLOR(systemIndigoColor, 88, 86, 214, 1)
COLOR(systemGrayColor, 142, 142, 147, 1) COLOR(systemGray2Color, 174, 174, 178, 1)
COLOR(systemGray3Color, 199, 199, 204, 1) COLOR(systemGray4Color, 209, 209, 214, 1)
COLOR(systemGray5Color, 229, 229, 234, 1) COLOR(systemGray6Color, 242, 242, 247, 1)
COLOR(labelColor, 0, 0, 0, 1)            COLOR(secondaryLabelColor, 60, 60, 67, 0.6)
COLOR(tertiaryLabelColor, 60, 60, 67, 0.3) COLOR(separatorColor, 60, 60, 67, 0.29)
COLOR(systemBackgroundColor, 255, 255, 255, 1) COLOR(secondarySystemBackgroundColor, 242, 242, 247, 1)
COLOR(tertiarySystemBackgroundColor, 255, 255, 255, 1) COLOR(systemGroupedBackgroundColor, 242, 242, 247, 1)
#undef COLOR
@end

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

@implementation UIFont { SrFont *_font; SrFontMetrics _m; }
// Takes over the caller's reference.
- (instancetype)initWithRenderer:(SrFont *)f {
  if ((self = [super init])) { _font = f; _m = sr_font_metrics(f); }
  return self;
}
- (void)dealloc { sr_release(_font); }
- (id)copyWithZone:(NSZone *)z { return self; }
- (SrFont *)srFont { return _font; }
+ (UIFont *)family:(const char *)f size:(CGFloat)s weight:(UIFontWeight)w italic:(bool)i {
  return [[self alloc] initWithRenderer:sr_font_create(f, s, RendererWeight(w), i)];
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
// Sizes at the default ("Large") content size category, from the Human Interface Guidelines.
+ (UIFont *)preferredFontForTextStyle:(UIFontTextStyle)style {
  static NSDictionary<NSString *, NSNumber *> *sizes; static dispatch_once_t once;
  dispatch_once(&once, ^{
    sizes = @{UIFontTextStyleLargeTitle : @34, UIFontTextStyleTitle1 : @28, UIFontTextStyleTitle2 : @22,
              UIFontTextStyleTitle3 : @20, UIFontTextStyleHeadline : @17, UIFontTextStyleBody : @17,
              UIFontTextStyleCallout : @16, UIFontTextStyleSubheadline : @15, UIFontTextStyleFootnote : @13,
              UIFontTextStyleCaption1 : @12, UIFontTextStyleCaption2 : @11};
  });
  NSNumber *n = sizes[style];
  BOOL heavy = [style isEqualToString:UIFontTextStyleHeadline];
  return [self systemFontOfSize:n ? n.doubleValue : 17 weight:heavy ? UIFontWeightSemibold : UIFontWeightRegular];
}
static NSString *FontString(const SrFont *f, size_t (*get)(const SrFont *, char *, size_t)) {
  char buf[256];
  size_t n = get(f, buf, sizeof buf);
  return [[NSString alloc] initWithBytes:buf length:MIN(n, sizeof buf - 1) encoding:NSUTF8StringEncoding] ?: @"";
}
- (NSString *)familyName { return FontString(_font, sr_font_family_name); }
- (NSString *)fontName { return FontString(_font, sr_font_postscript_name); }
- (UIFont *)fontWithSize:(CGFloat)s {
  return [[UIFont alloc] initWithRenderer:sr_font_create(self.familyName.UTF8String, s, sr_font_weight(_font), sr_font_is_italic(_font))];
}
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

NSString *const NSFontAttributeName = @"NSFont";
NSString *const NSForegroundColorAttributeName = @"NSColor";
NSString *const NSBackgroundColorAttributeName = @"NSBackgroundColor";
NSString *const NSKernAttributeName = @"NSKern";
NSString *const NSUnderlineStyleAttributeName = @"NSUnderline";
NSString *const NSStrikethroughStyleAttributeName = @"NSStrikethrough";
NSString *const NSBaselineOffsetAttributeName = @"NSBaselineOffset";

SrTextLayout *SIMCreateTextLayout(NSAttributedString *s, CGSize limit, NSInteger lines, NSTextAlignment align, NSLineBreakMode lineBreak) {
  SrText *t = sr_text_create();
  for (NSUInteger i = 0; i < s.length;) {
    NSRange run;
    NSDictionary *d = [s attributesAtIndex:i effectiveRange:&run];
    run = NSMakeRange(i, NSMaxRange(run) - i);
    SrTextAttributes a = sr_text_attributes_default();
    UIFont *font = d[NSFontAttributeName];
    if (font) a.font = font.srFont;
    UIColor *fg = d[NSForegroundColorAttributeName], *bg = d[NSBackgroundColorAttributeName];
    if (fg) a.color = SIMColor(fg.CGColor);
    if (bg) a.background = SIMColor(bg.CGColor);
    a.kern = [d[NSKernAttributeName] doubleValue];
    a.baseline_offset = [d[NSBaselineOffsetAttributeName] doubleValue];
    a.underline = [d[NSUnderlineStyleAttributeName] intValue] ? SR_LINE_SINGLE : SR_LINE_NONE;
    a.strikethrough = [d[NSStrikethroughStyleAttributeName] intValue] ? SR_LINE_SINGLE : SR_LINE_NONE;
    NSData *utf8 = [[s.string substringWithRange:run] dataUsingEncoding:NSUTF8StringEncoding];
    sr_text_append(t, utf8.bytes, utf8.length, &a);
    i = NSMaxRange(run);
  }
  SrParagraphStyle p = sr_paragraph_style_default();
  p.max_width = limit.width; p.max_height = limit.height;
  p.max_lines = (int32_t)lines;
  p.align = (SrTextAlign)align;
  p.line_break = (SrLineBreak)lineBreak;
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
BOOL SIMFrameWorkIsIdle(void) { return !gClients.count && !gAfterLayout.count; }
void SIMRunAfterLayout(void) {
  NSArray *blocks = [gAfterLayout copy];
  [gAfterLayout removeAllObjects];
  for (dispatch_block_t b in blocks) b();
}
