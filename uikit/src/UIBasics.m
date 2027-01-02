#import "UIKitPrivate.h"
#import <objc/message.h>

const UIEdgeInsets UIEdgeInsetsZero = {0, 0, 0, 0};
const NSDirectionalEdgeInsets NSDirectionalEdgeInsetsZero = {0, 0, 0, 0};
NSString *NSStringFromCGPoint(CGPoint p) { return [NSString stringWithFormat:@"{%g, %g}", p.x, p.y]; }
NSString *NSStringFromCGSize(CGSize s) { return [NSString stringWithFormat:@"{%g, %g}", s.width, s.height]; }
NSString *NSStringFromCGRect(CGRect r) {
  return [NSString stringWithFormat:@"{{%g, %g}, {%g, %g}}", r.origin.x, r.origin.y, r.size.width, r.size.height];
}
NSString *NSStringFromUIEdgeInsets(UIEdgeInsets i) {
  return [NSString stringWithFormat:@"{%g, %g, %g, %g}", i.top, i.left, i.bottom, i.right];
}

#pragma mark Drawing context stack

CGContextRef UIGraphicsGetCurrentContext(void) { return (__bridge CGContextRef)SIMThreadStack(SIMStackContexts).lastObject; }
void UIGraphicsPushContext(CGContextRef c) { [SIMThreadStack(SIMStackContexts) addObject:(__bridge id)c]; }
void UIGraphicsPopContext(void) { [SIMThreadStack(SIMStackContexts) removeLastObject]; }

#pragma mark UIFont

const UIFontWeight UIFontWeightUltraLight = -0.8, UIFontWeightThin = -0.6, UIFontWeightLight = -0.4,
    UIFontWeightRegular = 0, UIFontWeightMedium = 0.23, UIFontWeightSemibold = 0.3, UIFontWeightBold = 0.4,
    UIFontWeightHeavy = 0.56, UIFontWeightBlack = 0.62;
#define STYLE(n) UIFontTextStyle const UIFontTextStyle##n = @"UICTFontTextStyle" #n;
// Storyboards hold these two by their other names.
UIFontTextStyle const UIFontTextStyleLargeTitle = @"UICTFontTextStyleTitle0", UIFontTextStyleSubheadline = @"UICTFontTextStyleSubhead";
STYLE(Title1) STYLE(Title2) STYLE(Title3) STYLE(Headline)
STYLE(Body) STYLE(Callout) STYLE(Footnote) STYLE(Caption1) STYLE(Caption2)
STYLE(ExtraLargeTitle) STYLE(ExtraLargeTitle2)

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
#define NAME(n, v) UIFontDescriptorAttributeName const UIFontDescriptor##n##Attribute = v;
NAME(Family, @"NSFontFamilyAttribute") NAME(Name, @"NSFontNameAttribute") NAME(Face, @"NSFontFaceAttribute") NAME(Size, @"NSFontSizeAttribute")
NAME(Matrix, @"NSCTFontMatrixAttribute") NAME(CharacterSet, @"NSCTFontCharacterSetAttribute") NAME(CascadeList, @"NSCTFontCascadeListAttribute")
NAME(FixedAdvance, @"NSCTFontFixedAdvanceAttribute") NAME(VisibleName, @"NSCTFontVisibleNameAttribute")
NAME(Traits, @"NSCTFontTraitsAttribute") NAME(FeatureSettings, @"NSCTFontFeatureSettingsAttribute") NAME(TextStyle, @"NSCTFontUIUsageAttribute")
UIFontDescriptorFeatureKey const UIFontFeatureTypeIdentifierKey = @"CTFeatureTypeIdentifier", UIFontFeatureSelectorIdentifierKey = @"CTFeatureSelectorIdentifier";
UIFontDescriptorTraitKey const UIFontSymbolicTrait = @"NSCTFontSymbolicTrait", UIFontWeightTrait = @"NSCTFontWeightTrait",
    UIFontWidthTrait = @"NSCTFontProportionTrait", UIFontSlantTrait = @"NSCTFontSlantTrait";
static UIFontWeight PublicWeight(double w) {
  static const double to[] = {-0.8, -0.6, -0.4, 0, 0.23, 0.3, 0.4, 0.56, 0.62};
  return to[(int)MIN(MAX(lround(w / 100) - 1, 0), 8)];
}
// The closest of the widths that there are fonts for.
static const char *WidthFamily(double x) { return x <= -0.25 ? "system-compressed" : x <= -0.1 ? "system-condensed" : x >= 0.1 ? "system-expanded" : "system"; }
static double FamilyWidth(NSString *f) {
  return [f isEqual:@"system-compressed"] ? -0.3 : [f isEqual:@"system-condensed"] ? -0.2 : [f isEqual:@"system-expanded"] ? 0.2 : 0;
}
static BOOL HasWidths(NSString *f) { return [f isEqual:@"system"] || FamilyWidth(f) != 0; }
@interface UIFont ()
+ (UIFont *)family:(const char *)f size:(CGFloat)s weight:(UIFontWeight)w italic:(bool)i;
@end

// _more holds the attributes that _family, _weight and _italic don't. _name is what an app asked for, such as "Menlo-Bold", until the look changes.
@implementation UIFontDescriptor { @package NSString *_family, *_name; double _weight; BOOL _italic; NSDictionary *_more; }
static UIFontDescriptor *Descriptor(NSString *family, CGFloat size, double weight, BOOL italic) {
  UIFontDescriptor *d = [UIFontDescriptor new];
  d->_family = family; d->_pointSize = size; d->_weight = weight; d->_italic = italic;
  return d;
}
+ (UIFontDescriptor *)preferredFontDescriptorWithTextStyle:(UIFontTextStyle)s compatibleWithTraitCollection:(UITraitCollection *)t { return [UIFont preferredFontForTextStyle:s compatibleWithTraitCollection:t].fontDescriptor; }
+ (UIFontDescriptor *)preferredFontDescriptorWithTextStyle:(UIFontTextStyle)s { return [UIFont preferredFontForTextStyle:s].fontDescriptor; }
- (id)copyWithZone:(NSZone *)z { return self; }
- (UIFontDescriptorSymbolicTraits)symbolicTraits {
  return (_italic ? UIFontDescriptorTraitItalic : 0) | (_weight >= 600 ? UIFontDescriptorTraitBold : 0) |
         ([_family isEqual:@"system-mono"] ? UIFontDescriptorTraitMonoSpace : 0) |
         (FamilyWidth(_family) < 0 ? UIFontDescriptorTraitCondensed : FamilyWidth(_family) > 0 ? UIFontDescriptorTraitExpanded : 0);
}
- (UIFontDescriptor *)fontDescriptorWithSymbolicTraits:(UIFontDescriptorSymbolicTraits)t {
  double w = t & UIFontDescriptorTraitBold ? MAX(_weight, 600) : _weight >= 600 ? 400 : _weight;
  UIFontDescriptorSymbolicTraits kind = t & UIFontDescriptorClassMask;
  BOOL serif = kind >= UIFontDescriptorClassOldStyleSerifs && kind <= UIFontDescriptorClassFreeformSerifs && [_family hasPrefix:@"system"];
  NSString *family = _family;
  if (HasWidths(family) && ((t ^ self.symbolicTraits) & (UIFontDescriptorTraitCondensed | UIFontDescriptorTraitExpanded)))
    family = @(WidthFamily(t & UIFontDescriptorTraitCondensed ? -0.2 : t & UIFontDescriptorTraitExpanded ? 0.2 : 0));
  return [self simCopy:Descriptor(serif ? @"system-serif" : family, _pointSize, w, (t & UIFontDescriptorTraitItalic) != 0)];
}
- (UIFontDescriptor *)fontDescriptorWithDesign:(UIFontDescriptorSystemDesign)d {
  if (![_family hasPrefix:@"system"]) return nil;
  NSString *f = @{UIFontDescriptorSystemDesignSerif : @"system-serif", UIFontDescriptorSystemDesignRounded : @"system-rounded",
                  UIFontDescriptorSystemDesignMonospaced : @"system-mono"}[d] ?: @"system";
  return [self simCopy:Descriptor(f, _pointSize, _weight, _italic)];
}
- (UIFontDescriptor *)fontDescriptorWithSize:(CGFloat)s { return [self simCopy:Descriptor(_family, s, _weight, _italic)]; }
- (UIFontDescriptor *)simCopy:(UIFontDescriptor *)d {
  d->_more = _more;
  if (d->_weight == _weight && d->_italic == _italic && [d->_family isEqual:_family]) d->_name = _name;
  return d;
}
- (UIFontDescriptor *)fontDescriptorWithFamily:(NSString *)f { return [self fontDescriptorByAddingAttributes:@{UIFontDescriptorFamilyAttribute : f}]; }
+ (UIFontDescriptor *)fontDescriptorWithFontAttributes:(NSDictionary *)a { return [Descriptor(@"system", 12, 400, NO) fontDescriptorByAddingAttributes:a]; }
+ (UIFontDescriptor *)fontDescriptorWithName:(NSString *)n size:(CGFloat)s {
  return [self fontDescriptorWithFontAttributes:@{UIFontDescriptorNameAttribute : n, UIFontDescriptorSizeAttribute : @(s)}];
}
+ (UIFontDescriptor *)fontDescriptorWithName:(NSString *)n matrix:(CGAffineTransform)m {
  return [self fontDescriptorWithFontAttributes:@{UIFontDescriptorNameAttribute : n, UIFontDescriptorMatrixAttribute : [NSValue valueWithCGAffineTransform:m]}];
}
- (UIFontDescriptor *)fontDescriptorWithMatrix:(CGAffineTransform)m { return [self fontDescriptorByAddingAttributes:@{UIFontDescriptorMatrixAttribute : [NSValue valueWithCGAffineTransform:m]}]; }
- (CGAffineTransform)matrix { NSValue *m = _more[UIFontDescriptorMatrixAttribute]; return m ? m.CGAffineTransformValue : CGAffineTransformIdentity; }
- (UIFontDescriptor *)fontDescriptorByAddingAttributes:(NSDictionary *)a {
  UIFontDescriptor *d = [self fontDescriptorWithSize:_pointSize];
  NSMutableDictionary *more = [NSMutableDictionary dictionaryWithDictionary:_more ?: @{}];
  [more addEntriesFromDictionary:a];
  NSNumber *size = a[UIFontDescriptorSizeAttribute];
  if (size) d->_pointSize = size.doubleValue;
  NSString *name = a[UIFontDescriptorNameAttribute], *family = a[UIFontDescriptorFamilyAttribute];
  UIFont *named = name ? [UIFont fontWithName:name size:MAX(d->_pointSize, 1)] : nil;
  if (name || family || a[UIFontDescriptorTraitsAttribute]) d->_name = nil;
  if (named) { UIFontDescriptor *n = named.fontDescriptor; d->_name = n->_name; d->_family = n->_family; d->_weight = n->_weight; d->_italic = n->_italic; }
  else if (family) d->_family = family;
  if ((name || family) && !a[UIFontDescriptorTextStyleAttribute]) [more removeObjectForKey:UIFontDescriptorTextStyleAttribute];
  NSDictionary *traits = a[UIFontDescriptorTraitsAttribute];
  NSNumber *symbolic = traits[UIFontSymbolicTrait], *weight = traits[UIFontWeightTrait], *slant = traits[UIFontSlantTrait];
  if (symbolic) {
    if (symbolic.unsignedIntValue & UIFontDescriptorTraitBold) d->_weight = MAX(d->_weight, 600);
    d->_italic = (symbolic.unsignedIntValue & UIFontDescriptorTraitItalic) != 0;
  }
  if (weight && !d->_name) d->_weight = RendererWeight(weight.doubleValue);
  NSNumber *width = traits[UIFontWidthTrait];
  if (width && HasWidths(d->_family)) d->_family = @(WidthFamily(width.doubleValue));
  if (slant) d->_italic = slant.doubleValue > 0;
  [more removeObjectsForKeys:@[ UIFontDescriptorSizeAttribute, UIFontDescriptorNameAttribute, UIFontDescriptorFamilyAttribute, UIFontDescriptorTraitsAttribute ]];
  d->_more = more.count ? more : nil;
  return d;
}
- (UIFont *)simFont { return _name ? [UIFont fontWithDescriptor:self size:0] : [UIFont family:_family.UTF8String size:_pointSize weight:PublicWeight(_weight) italic:_italic]; }
- (NSString *)postscriptName { return self.simFont.fontName; }
- (NSDictionary *)fontAttributes {
  NSMutableDictionary *a = [NSMutableDictionary dictionaryWithDictionary:_more ?: @{}];
  [a addEntriesFromDictionary:@{
    UIFontDescriptorSizeAttribute : @(_pointSize), UIFontDescriptorFamilyAttribute : self.simFont.familyName,
    UIFontDescriptorTraitsAttribute : @{UIFontWeightTrait : @(PublicWeight(_weight)), UIFontWidthTrait : @(FamilyWidth(_family)), UIFontSymbolicTrait : @(self.symbolicTraits)},
  }];
  if (_name) a[UIFontDescriptorNameAttribute] = _name;
  return a;
}
- (id)objectForKey:(UIFontDescriptorAttributeName)k { return [k isEqual:UIFontDescriptorNameAttribute] ? self.postscriptName : self.fontAttributes[k]; }
// The OpenType features that a descriptor asks for. Apple's numbers for them are from its own list of font features.
- (NSUInteger)simFeatures:(const char **)tags values:(int32_t *)values max:(NSUInteger)max {
  // type, selector, tag, value
  static const struct { int type, selector; const char *tag; int value; } known[] = {
    {1, 2, "liga", 1}, {1, 3, "liga", 0}, {1, 4, "dlig", 1}, {1, 5, "dlig", 0}, {1, 18, "clig", 1}, {1, 19, "clig", 0}, {1, 20, "hlig", 1}, {1, 21, "hlig", 0},
    {3, 3, "smcp", 1}, {6, 0, "tnum", 1}, {6, 1, "tnum", 0}, {6, 1, "pnum", 1},
    {10, 1, "sups", 1}, {10, 2, "subs", 1}, {10, 3, "ordn", 1}, {10, 4, "sinf", 1}, {11, 1, "afrc", 1}, {11, 2, "frac", 1}, {14, 4, "zero", 1}, {14, 5, "zero", 0},
    {21, 0, "onum", 1}, {21, 1, "lnum", 1}, {33, 0, "case", 1}, {33, 1, "case", 0}, {33, 2, "cpsp", 1}, {33, 3, "cpsp", 0},
    {36, 0, "calt", 1}, {36, 1, "calt", 0}, {36, 2, "swsh", 1}, {36, 3, "swsh", 0}, {36, 4, "cswh", 1}, {36, 5, "cswh", 0},
    {37, 1, "smcp", 1}, {37, 2, "pcap", 1}, {38, 1, "c2sc", 1}, {38, 2, "c2pc", 1},
  };
  static const char *sets[] = {"ss01", "ss02", "ss03", "ss04", "ss05", "ss06", "ss07", "ss08", "ss09", "ss10", "ss11", "ss12", "ss13", "ss14", "ss15", "ss16", "ss17", "ss18", "ss19", "ss20"};
  NSUInteger n = 0;
  for (NSDictionary *f in _more[UIFontDescriptorFeatureSettingsAttribute]) {
    if (![f isKindOfClass:[NSDictionary class]]) continue;
    NSString *tag = f[@"CTFeatureOpenTypeTag"];
    if ([tag isKindOfClass:[NSString class]] && tag.length == 4 && n < max) { tags[n] = tag.UTF8String; values[n++] = [f[@"CTFeatureOpenTypeValue"] ?: @1 intValue]; continue; }
    if (!f[UIFontFeatureTypeIdentifierKey] || !f[UIFontFeatureSelectorIdentifierKey]) continue;
    int type = [f[UIFontFeatureTypeIdentifierKey] intValue], selector = [f[UIFontFeatureSelectorIdentifierKey] intValue];
    if (type == 35 && selector >= 2 && selector < 42 && n < max) { tags[n] = sets[selector / 2 - 1]; values[n++] = selector % 2 == 0; }
    for (size_t i = 0; i < sizeof known / sizeof *known; i++)
      if (known[i].type == type && known[i].selector == selector && n < max) { tags[n] = known[i].tag; values[n++] = known[i].value; }
  }
  return n;
}
// Number spacing with digits of one width, which the system's font also has where the font file doesn't.
- (BOOL)simEvenDigits {
  for (NSDictionary *f in _more[UIFontDescriptorFeatureSettingsAttribute])
    if ([f[UIFontFeatureTypeIdentifierKey] intValue] == 6 && f[UIFontFeatureSelectorIdentifierKey] && [f[UIFontFeatureSelectorIdentifierKey] intValue] == 0) return YES;
  return NO;
}
@end

const UIFontWidth UIFontWidthCompressed = -0.3, UIFontWidthCondensed = -0.2, UIFontWidthStandard = 0, UIFontWidthExpanded = 0.2;
@implementation UIFont { SrFont *_font; SrFontMetrics _m; NSString *_family, *_name; NSDictionary *_more; }
// Takes over the caller's reference.
- (instancetype)initWithRenderer:(SrFont *)f {
  if ((self = [super init])) { _font = f; _m = sr_font_metrics(f); }
  return self;
}
- (void)dealloc { sr_release(_font); }
- (id)copyWithZone:(NSZone *)z { return self; }
- (SrFont *)srFont { return _font; }
+ (UIFont *)simFontWithRenderer:(const SrFont *)f { return [[self alloc] initWithRenderer:sr_retain((SrFont *)f)]; }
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
- (UIFontDescriptor *)fontDescriptor {
  UIFontDescriptor *d = Descriptor(_family ?: self.familyName, _m.size, sr_font_weight(_font), sr_font_is_italic(_font));
  d->_more = _more; d->_name = _name;
  return d;
}
+ (UIFont *)fontWithDescriptor:(UIFontDescriptor *)d size:(CGFloat)s {
  CGFloat size = s > 0 ? s : d.pointSize;
  SrFont *named = d->_name ? sr_font_create_postscript(d->_name.UTF8String, size) : NULL;
  UIFont *f = [[self alloc] initWithRenderer:named ?: sr_font_create(d->_family.UTF8String, size, d->_weight, d->_italic)];
  if (named) f->_name = d->_name;
  if (d.simEvenDigits) f = [[self alloc] initWithRenderer:sr_font_copy_monospaced_digits(f.srFont)];
  const char *tags[32]; int32_t values[32];
  const NSUInteger features = d->_more ? [d simFeatures:tags values:values max:32] : 0;
  if (features) { NSString *name = f->_name; f = [[self alloc] initWithRenderer:sr_font_copy_with_features(f.srFont, tags, values, (int32_t)features)]; f->_name = name; }
  f->_family = d->_family;
  f->_more = d->_more;
  return f;
}
+ (UIFont *)systemFontOfSize:(CGFloat)s { return [self family:"system" size:s weight:0 italic:false]; }
+ (UIFont *)systemFontOfSize:(CGFloat)s weight:(UIFontWeight)w { return [self family:"system" size:s weight:w italic:false]; }
+ (UIFont *)systemFontOfSize:(CGFloat)s weight:(UIFontWeight)w width:(UIFontWidth)x { return [self family:WidthFamily(x) size:s weight:w italic:false]; }
+ (UIFont *)boldSystemFontOfSize:(CGFloat)s { return [self family:"system" size:s weight:UIFontWeightSemibold italic:false]; }
+ (UIFont *)italicSystemFontOfSize:(CGFloat)s { return [self family:"system" size:s weight:0 italic:true]; }
+ (UIFont *)monospacedSystemFontOfSize:(CGFloat)s weight:(UIFontWeight)w { return [self family:"system-mono" size:s weight:w italic:false]; }
+ (UIFont *)fontWithName:(NSString *)name size:(CGFloat)s {
  SrFont *f = sr_font_create_postscript(name.UTF8String, s);
  if (!f && sr_font_family_exists(name.UTF8String)) f = sr_font_create(name.UTF8String, s, 400, false);
  UIFont *font = f ? [[self alloc] initWithRenderer:f] : nil;
  if (f && [font.fontName isEqual:name]) font->_name = [name copy];
  return font;
}
+ (UIFont *)preferredFontForTextStyle:(UIFontTextStyle)s { return SIMPreferredFont(s, nil); }
+ (UIFont *)preferredFontForTextStyle:(UIFontTextStyle)s compatibleWithTraitCollection:(UITraitCollection *)t { return SIMPreferredFont(s, t); }
// A system font that remembers the text style it is for.
- (void)simSetTextStyle:(NSString *)s { if (s) _more = @{UIFontDescriptorTextStyleAttribute : s}; }
- (UIFont *)simFontIn:(UITraitCollection *)t { return SIMFontIn(self, t); }
static NSString *FontString(const SrFont *f, size_t (*get)(const SrFont *, char *, size_t)) {
  char buf[256];
  size_t n = get(f, buf, sizeof buf);
  return [[NSString alloc] initWithBytes:buf length:MIN(n, sizeof buf - 1) encoding:NSUTF8StringEncoding] ?: @"";
}
- (NSString *)familyName { return FontString(_font, sr_font_family_name); }
- (NSString *)fontName { return FontString(_font, sr_font_postscript_name); }
- (UIFont *)fontWithSize:(CGFloat)s { return [UIFont fontWithDescriptor:self.fontDescriptor size:s]; }
+ (CGFloat)labelFontSize { return 17; }
+ (CGFloat)smallSystemFontSize { return 12; }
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
  return f == self || (f.pointSize == self.pointSize && f.simLineGap == _simLineGap && sr_font_weight(f->_font) == sr_font_weight(_font) &&
                       [f.fontName isEqualToString:self.fontName] &&
                       (f->_more[UIFontDescriptorFeatureSettingsAttribute] == _more[UIFontDescriptorFeatureSettingsAttribute] ||
                        [f->_more[UIFontDescriptorFeatureSettingsAttribute] isEqual:_more[UIFontDescriptorFeatureSettingsAttribute]]));
}
- (NSUInteger)hash { return self.fontName.hash ^ (NSUInteger)(self.pointSize * 100); }
static void AddFamily(void *names, const char *family) { [(__bridge NSMutableArray *)names addObject:@(family)]; }
+ (NSArray<NSString *> *)familyNames {
  NSMutableArray *a = [NSMutableArray new];
  sr_fonts_visit_families(AddFamily, (__bridge void *)a);
  return [a sortedArrayUsingSelector:@selector(compare:)];
}
+ (NSArray<NSString *> *)fontNamesForFamilyName:(NSString *)family {
  // The renderer gives the closest face to a weight, so asking for all of them finds each one
  NSMutableOrderedSet *names = [NSMutableOrderedSet new];
  if (!family || !sr_font_family_exists(family.UTF8String)) return @[];
  for (int italic = 0; italic < 2; italic++)
    for (int weight = 100; weight <= 900; weight += 100) {
      SrFont *f = sr_font_create(family.UTF8String, 12, weight, italic);
      char name[256];
      if (f && sr_font_postscript_name(f, name, sizeof name)) [names addObject:@(name)];
      if (f) sr_release(f);
    }
  return names.array;
}
@end

#pragma mark Text

#define KEY(n, v) NSAttributedStringKey const NS##n##AttributeName = @v;
KEY(Font, "NSFont") KEY(ParagraphStyle, "NSParagraphStyle") KEY(ForegroundColor, "NSColor") KEY(BackgroundColor, "NSBackgroundColor")
KEY(Kern, "NSKern") KEY(UnderlineStyle, "NSUnderline") KEY(StrikethroughStyle, "NSStrikethrough") KEY(UnderlineColor, "NSUnderlineColor")
KEY(StrikethroughColor, "NSStrikethroughColor") KEY(BaselineOffset, "NSBaselineOffset")
KEY(Shadow, "NSShadow") KEY(Attachment, "NSAttachment") KEY(Link, "NSLink") KEY(Ligature, "NSLigature") KEY(Tracking, "CTTracking")
KEY(StrokeColor, "NSStrokeColor") KEY(StrokeWidth, "NSStrokeWidth") KEY(Obliqueness, "NSObliqueness") KEY(Expansion, "NSExpansion")
KEY(TextEffect, "NSTextEffect") KEY(WritingDirection, "NSWritingDirection")
#undef KEY

static int32_t LineStyle(NSNumber *n) {
  NSInteger v = n.integerValue;
  if (!v) return SR_LINE_NONE;
  switch (v & 0x700) {
    case NSUnderlineStylePatternDot: return SR_LINE_DOTTED;
    case NSUnderlineStylePatternDash: return SR_LINE_DASHED;
    case NSUnderlineStylePatternDashDot: return SR_LINE_DASH_DOT;
    case NSUnderlineStylePatternDashDotDot: return SR_LINE_DASH_DOT_DOT;
  }
  return (v & 0xf) == NSUnderlineStyleDouble ? SR_LINE_DOUBLE : SR_LINE_SINGLE;
}
// Space that the style adds, on top of what a text style's font asks for.
static SrParagraphFormat Format(NSParagraphStyle *p, NSTextAlignment align, CGFloat gap, SrTabStop *tabs, int most) {
  SrParagraphFormat f = sr_paragraph_format_default();
  f.align = (SrTextAlign)align;
  if (align == NSTextAlignmentNatural && SIMAppIsRightToLeft() && (!p || p.baseWritingDirection == NSWritingDirectionNatural)) f.align = SR_ALIGN_RIGHT;
  f.line_spacing = gap;
  if (!p) return f;
  if (p.alignment != NSTextAlignmentNatural) f.align = (SrTextAlign)p.alignment;
  f.direction = p.baseWritingDirection == NSWritingDirectionRightToLeft ? SR_DIRECTION_RTL : p.baseWritingDirection == NSWritingDirectionLeftToRight ? SR_DIRECTION_LTR : SR_DIRECTION_NATURAL;
  f.line_spacing += p.lineSpacing; f.line_height_multiple = p.lineHeightMultiple;
  f.min_line_height = p.minimumLineHeight; f.max_line_height = p.maximumLineHeight;
  f.paragraph_spacing = p.paragraphSpacing; f.paragraph_spacing_before = p.paragraphSpacingBefore;
  f.first_line_indent = p.firstLineHeadIndent; f.head_indent = p.headIndent; f.tail_indent = p.tailIndent;
  f.default_tab_interval = p.defaultTabInterval;
  for (NSTextTab *t in p.tabStops) if (f.tab_count < most) tabs[f.tab_count++] = (SrTabStop){t.location, (SrTextAlign)t.alignment};
  f.tabs = tabs;
  return f;
}
__thread __unsafe_unretained NSTextContainer *SIMLaidOutContainer;
__thread NSUInteger SIMLaidOutFrom;
SrTextLayout *SIMCreateTextLayout(NSAttributedString *s, CGSize limit, NSInteger lines, NSTextAlignment align, NSLineBreakMode lineBreak) {
  static dispatch_once_t once;
  dispatch_once(&once, ^{ NSString *l = [NSLocale preferredLanguages].firstObject; if (l.length) sr_fonts_set_language(l.UTF8String); });  // for hyphens, and for characters that differ by language
  // Taken here, because a picture may lay out other text while it works out its size.
  NSTextContainer *container = SIMLaidOutContainer;
  NSUInteger start = SIMLaidOutFrom;
  SIMLaidOutContainer = nil; SIMLaidOutFrom = 0;
  CGFloat width = limit.width > 0 && container ? limit.width + 2 * container.lineFragmentPadding : limit.width;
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
    UIColor *fg = d[NSForegroundColorAttributeName], *bg = d[NSBackgroundColorAttributeName] ?: SIMHighlightColor(d);
    if (fg) a.color = SIMColor(fg.CGColor);
    if (bg) a.background = SIMColor(bg.CGColor);
    a.kern = [d[NSKernAttributeName] ?: d[NSTrackingAttributeName] doubleValue];
    a.baseline_offset = [d[NSBaselineOffsetAttributeName] doubleValue];
    a.underline = LineStyle(d[NSUnderlineStyleAttributeName]);
    a.strikethrough = LineStyle(d[NSStrikethroughStyleAttributeName]);
    UIColor *line = d[NSUnderlineColorAttributeName], *strike = d[NSStrikethroughColorAttributeName];
    if (line) a.underline_color = SIMColor(line.CGColor);
    if (strike) a.strikethrough_color = SIMColor(strike.CGColor);
    a.stroke_width = [d[NSStrokeWidthAttributeName] doubleValue];
    UIColor *stroke = d[NSStrokeColorAttributeName];
    if (stroke) a.stroke_color = SIMColor(stroke.CGColor);
    NSShadow *shadow = d[NSShadowAttributeName];
    if (shadow) {
      a.shadow_offset = (SrSize){shadow.shadowOffset.width, shadow.shadowOffset.height};
      a.shadow_blur = shadow.shadowBlurRadius;
      a.shadow_color = SIMColor([shadow.shadowColor isKindOfClass:[UIColor class]] ? [shadow.shadowColor CGColor] : [UIColor colorWithWhite:0 alpha:1.0 / 3].CGColor);
    }
    if (!para) para = d[NSParagraphStyleAttributeName];
    NSString *part = [s.string substringWithRange:run];
    NSTextAttachment *at = d[NSAttachmentAttributeName];
    if (at && [part characterAtIndex:0] == 0xFFFC) {
      for (NSUInteger k = 0; k < part.length; k++) {
        CGRect box; UIImage *image = [at simImageWithFont:font color:fg width:width in:container at:start + i + k box:&box];
        sr_text_append_attachment(t, sr_rect(box.origin.x, -CGRectGetMaxY(box), box.size.width, box.size.height), image.simUpright);
      }
    } else {
      NSData *utf8 = [part dataUsingEncoding:NSUTF8StringEncoding];
      sr_text_append(t, utf8.bytes, utf8.length, &a);
    }
    i = NSMaxRange(run);
  }
  SrParagraphStyle p = sr_paragraph_style_default();
  p.max_width = limit.width; p.max_height = limit.height;
  p.max_lines = (int32_t)lines;
  p.align = (SrTextAlign)align;
  p.line_break = (SrLineBreak)(para.lineBreakMode && (lineBreak == NSLineBreakByTruncatingTail || lineBreak == NSLineBreakByWordWrapping) ? para.lineBreakMode : lineBreak);
  p.line_spacing = gap;  // measured on a body label: lines are 22 points apart
  if (para) {
    NSString *all = s.string;
    for (NSUInteger i = 0; i < all.length;) {
      NSRange r = [all paragraphRangeForRange:NSMakeRange(i, 0)];
      if (!r.length) break;
      SrTabStop tabs[32];
      SrParagraphFormat f = Format([s attribute:NSParagraphStyleAttributeName atIndex:i effectiveRange:NULL], align, gap, tabs, 32);
      SrRange at = {(int64_t)i, (int64_t)(NSMaxRange(r) - i)};
      sr_text_set_paragraph_format(t, at, &f);
      float hyphens = ((NSParagraphStyle *)[s attribute:NSParagraphStyleAttributeName atIndex:i effectiveRange:NULL]).hyphenationFactor;
      if (hyphens > 0) sr_text_set_hyphenation(t, at, hyphens);
      i = NSMaxRange(r);
    }
  }
  // Natural is the side where the app's language begins.
  if (p.align == SR_ALIGN_NATURAL && SIMAppIsRightToLeft()) p.align = SR_ALIGN_RIGHT;
  SrTextLayout *l = sr_text_layout_create(t, &p);
  sr_release(t);
  SIMLaidOutContainer = container; SIMLaidOutFrom = start;
  return l;
}

#pragma mark Helpers

CGFloat SIMCeilToPixel(CGFloat v) {
  CGFloat s = UIScreen.mainScreen.scale;
  return ceil(v * s - 1e-6) / s;
}
void SIMPerform(id target, SEL action, id sender, UIEvent *event) {
  // The callee may declare fewer arguments; both our ABIs ignore the extra ones.
  // A target can also be a proxy that passes the message on, so nobody asks for its method here.
  ((void (*)(id, SEL, id, id))objc_msgSend)(target, action, sender, event);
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
+ (NSValue *)valueWithUIOffset:(UIOffset)v { return [NSValue valueWithBytes:&v objCType:@encode(UIOffset)]; }
- (UIOffset)UIOffsetValue { UIOffset v; [self getValue:&v]; return v; }
- (UIEdgeInsets)UIEdgeInsetsValue { UIEdgeInsets v; [self getValue:&v]; return v; }
+ (NSValue *)valueWithDirectionalEdgeInsets:(NSDirectionalEdgeInsets)v { return [NSValue valueWithBytes:&v objCType:@encode(NSDirectionalEdgeInsets)]; }
- (NSDirectionalEdgeInsets)directionalEdgeInsetsValue { NSDirectionalEdgeInsets v; [self getValue:&v]; return v; }
@end
