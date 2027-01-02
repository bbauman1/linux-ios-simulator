// Core Text on top of the renderer, which shapes each line. See CoreText.h.
#import <CoreText/CoreText.h>
#import "UIKitPrivate.h"
#include <objc/runtime.h>

@interface UIFont ()
- (instancetype)initWithRenderer:(SrFont *)taken;
@end

#define NAME(k, v) const CFStringRef k = (__bridge const CFStringRef)@v;
NAME(kCTFontAttributeName, "NSFont") NAME(kCTForegroundColorAttributeName, "CTForegroundColor") NAME(kCTForegroundColorFromContextAttributeName, "CTForegroundColorFromContext")
NAME(kCTBackgroundColorAttributeName, "CTBackgroundColor") NAME(kCTKernAttributeName, "NSKern") NAME(kCTTrackingAttributeName, "CTTracking")
NAME(kCTLigatureAttributeName, "NSLigature") NAME(kCTParagraphStyleAttributeName, "NSParagraphStyle") NAME(kCTStrokeWidthAttributeName, "NSStrokeWidth")
NAME(kCTStrokeColorAttributeName, "CTStrokeColor") NAME(kCTUnderlineStyleAttributeName, "NSUnderline") NAME(kCTUnderlineColorAttributeName, "CTUnderlineColor")
NAME(kCTSuperscriptAttributeName, "NSSuperScript") NAME(kCTBaselineOffsetAttributeName, "NSBaselineOffset") NAME(kCTRunDelegateAttributeName, "CTRunDelegate")
NAME(kCTRubyAnnotationAttributeName, "CTRubyAnnotation") NAME(kCTRubyAnnotationSizeFactorAttributeName, "CTRubyAnnotationSizeFactor") NAME(kCTRubyAnnotationScaleToFitAttributeName, "CTRubyAnnotationScaleToFit")
NAME(kCTLanguageAttributeName, "NSLanguage") NAME(kCTWritingDirectionAttributeName, "NSWritingDirection")
NAME(kCTFontNameAttribute, "NSFontNameAttribute") NAME(kCTFontFamilyNameAttribute, "NSFontFamilyAttribute") NAME(kCTFontStyleNameAttribute, "NSFontFaceAttribute")
NAME(kCTFontSizeAttribute, "NSFontSizeAttribute") NAME(kCTFontTraitsAttribute, "NSCTFontTraitsAttribute") NAME(kCTFontFeatureSettingsAttribute, "NSCTFontFeatureSettingsAttribute")
NAME(kCTFontSymbolicTrait, "NSCTFontSymbolicTrait") NAME(kCTFontWeightTrait, "NSCTFontWeightTrait") NAME(kCTFontWidthTrait, "NSCTFontProportionTrait") NAME(kCTFontSlantTrait, "NSCTFontSlantTrait")
NAME(kCTFontFeatureTypeIdentifierKey, "CTFeatureTypeIdentifier") NAME(kCTFontFeatureSelectorIdentifierKey, "CTFeatureSelectorIdentifier")
NAME(kCTFontOpenTypeFeatureTag, "CTFeatureOpenTypeTag") NAME(kCTFontOpenTypeFeatureValue, "CTFeatureOpenTypeValue")
NAME(kCTFontFamilyNameKey, "CTFontFamilyName") NAME(kCTFontFullNameKey, "CTFontFullName") NAME(kCTFontPostScriptNameKey, "CTFontPostScriptName") NAME(kCTFontStyleNameKey, "CTFontSubFamilyName")
#undef NAME
#define KEY(k) ((__bridge NSString *)k)
#define TAKE(T, ...) ((__bridge_retained T)(__VA_ARGS__))  // +1, for functions named Create or Copy
static const CGGlyph kNoGlyph = SR_NO_GLYPH;

#pragma mark Fonts
static UIFont *F(CTFontRef f) { return (__bridge UIFont *)(void *)f; }
static UIFontDescriptor *D(CTFontDescriptorRef d) { return (__bridge UIFontDescriptor *)(void *)d; }
// The renderer keeps fallback fonts for good and returns the same one for the same request.
static UIFont *Wrap(const SrFont *f) {
  static NSMapTable *made;
  @synchronized([UIFont class]) {
    if (!made) made = [NSMapTable mapTableWithKeyOptions:NSPointerFunctionsOpaqueMemory | NSPointerFunctionsOpaquePersonality valueOptions:NSPointerFunctionsStrongMemory];
    UIFont *u = (__bridge UIFont *)NSMapGet(made, f);
    if (!u) { u = [[UIFont alloc] initWithRenderer:(SrFont *)sr_retain((void *)f)]; NSMapInsert(made, f, (__bridge void *)u); }
    return u;
  }
}
static UIFont *Named(NSString *name, CGFloat size) {
  if (!(size > 0)) size = 12;
  UIFont *f = [UIFont fontWithName:name size:size];
  if (f) return f;
  static const struct { const char *word; double weight; } words[] = {{"ultralight", -0.8}, {"thin", -0.6}, {"light", -0.4}, {"medium", 0.23}, {"semibold", 0.3}, {"heavy", 0.56}, {"black", 0.62}, {"bold", 0.4}};
  NSString *low = name.lowercaseString;
  double weight = 0;
  for (size_t i = 0; i < sizeof words / sizeof *words; i++) if ([low rangeOfString:@(words[i].word)].length) { weight = words[i].weight; break; }
  f = [low rangeOfString:@"mono"].length || [low hasPrefix:@"menlo"] || [low hasPrefix:@"courier"] ? [UIFont monospacedSystemFontOfSize:size weight:weight] : [UIFont systemFontOfSize:size weight:weight];
  if (![low rangeOfString:@"italic"].length && ![low rangeOfString:@"oblique"].length) return f;
  return [UIFont fontWithDescriptor:[f.fontDescriptor fontDescriptorWithSymbolicTraits:f.fontDescriptor.symbolicTraits | UIFontDescriptorTraitItalic] size:size];
}
CTFontRef CTFontCreateWithName(CFStringRef n, CGFloat s, const CGAffineTransform *m) { return TAKE(CTFontRef, Named((__bridge NSString *)n, s)); }
CTFontRef CTFontCreateWithNameAndOptions(CFStringRef n, CGFloat s, const CGAffineTransform *m, CTFontOptions o) { return CTFontCreateWithName(n, s, m); }
CTFontRef CTFontCreateWithFontDescriptor(CTFontDescriptorRef d, CGFloat s, const CGAffineTransform *m) { return TAKE(CTFontRef, [UIFont fontWithDescriptor:D(d) size:s]); }
CTFontRef CTFontCreateWithFontDescriptorAndOptions(CTFontDescriptorRef d, CGFloat s, const CGAffineTransform *m, CTFontOptions o) { return CTFontCreateWithFontDescriptor(d, s, m); }
CTFontRef CTFontCreateUIFontForLanguage(CTFontUIFontType t, CGFloat s, CFStringRef l) {
  if (!(s > 0)) s = t == kCTFontUIFontSmallSystem || t == kCTFontUIFontSmallEmphasizedSystem ? 11 : t == kCTFontUIFontMiniSystem || t == kCTFontUIFontMiniEmphasizedSystem ? 9 : 13;
  BOOL bold = t == kCTFontUIFontEmphasizedSystem || t == kCTFontUIFontSmallEmphasizedSystem || t == kCTFontUIFontMiniEmphasizedSystem;
  return TAKE(CTFontRef, t == kCTFontUIFontUserFixedPitch ? [UIFont monospacedSystemFontOfSize:s weight:UIFontWeightRegular] : [UIFont systemFontOfSize:s weight:bold ? UIFontWeightBold : UIFontWeightRegular]);
}
CTFontRef CTFontCreateCopyWithAttributes(CTFontRef f, CGFloat s, const CGAffineTransform *m, CTFontDescriptorRef a) {
  UIFontDescriptor *d = F(f).fontDescriptor;
  if (!(s > 0)) s = F(f).pointSize;
  if (a) {
    // A descriptor made from a few attributes also knows the rest, which are not meant here.
    NSDictionary *asked = objc_getAssociatedObject(D(a), &kCTFontNameAttribute) ?: D(a).fontAttributes;
    d = [d fontDescriptorByAddingAttributes:asked];
  }
  return TAKE(CTFontRef, [UIFont fontWithDescriptor:d size:s]);
}
CTFontRef CTFontCreateCopyWithSymbolicTraits(CTFontRef f, CGFloat s, const CGAffineTransform *m, CTFontSymbolicTraits v, CTFontSymbolicTraits mask) {
  UIFontDescriptor *d = F(f).fontDescriptor;
  d = [d fontDescriptorWithSymbolicTraits:(UIFontDescriptorSymbolicTraits)((d.symbolicTraits & ~mask) | (v & mask))];
  return d ? TAKE(CTFontRef, [UIFont fontWithDescriptor:d size:s > 0 ? s : F(f).pointSize]) : NULL;
}
CGFloat CTFontGetSize(CTFontRef f) { return F(f).pointSize; }
CGAffineTransform CTFontGetMatrix(CTFontRef f) { return CGAffineTransformIdentity; }
CTFontSymbolicTraits CTFontGetSymbolicTraits(CTFontRef f) {
  return (CTFontSymbolicTraits)F(f).fontDescriptor.symbolicTraits | ([F(f).fontName rangeOfString:@"ColorEmoji"].length ? kCTFontTraitColorGlyphs : 0);
}
CFDictionaryRef CTFontCopyTraits(CTFontRef f) { return TAKE(CFDictionaryRef, F(f).fontDescriptor.fontAttributes[UIFontDescriptorTraitsAttribute] ?: @{}); }
CTFontDescriptorRef CTFontCopyFontDescriptor(CTFontRef f) { return TAKE(CTFontDescriptorRef, F(f).fontDescriptor); }
CFTypeRef CTFontCopyAttribute(CTFontRef f, CFStringRef a) { return CTFontDescriptorCopyAttribute((__bridge CTFontDescriptorRef)F(f).fontDescriptor, a); }
CFStringRef CTFontCopyPostScriptName(CTFontRef f) { return TAKE(CFStringRef, F(f).fontName); }
CFStringRef CTFontCopyFamilyName(CTFontRef f) { return TAKE(CFStringRef, F(f).familyName); }
static NSString *Style(CTFontRef f) { NSRange dash = [F(f).fontName rangeOfString:@"-" options:NSBackwardsSearch]; return dash.length ? [F(f).fontName substringFromIndex:NSMaxRange(dash)] : @"Regular"; }
CFStringRef CTFontCopyFullName(CTFontRef f) { NSString *s = Style(f); return TAKE(CFStringRef, [s isEqual:@"Regular"] ? F(f).familyName : [NSString stringWithFormat:@"%@ %@", F(f).familyName, s]); }
CFStringRef CTFontCopyDisplayName(CTFontRef f) { return CTFontCopyFullName(f); }
CFStringRef CTFontCopyName(CTFontRef f, CFStringRef k) {
  NSString *key = (__bridge NSString *)k;
  if ([key isEqual:KEY(kCTFontPostScriptNameKey)]) return CTFontCopyPostScriptName(f);
  if ([key isEqual:KEY(kCTFontFamilyNameKey)]) return CTFontCopyFamilyName(f);
  if ([key isEqual:KEY(kCTFontFullNameKey)]) return CTFontCopyFullName(f);
  if ([key isEqual:KEY(kCTFontStyleNameKey)]) return TAKE(CFStringRef, Style(f));
  return NULL;
}
CGFloat CTFontGetAscent(CTFontRef f) { return sr_font_metrics(F(f).srFont).ascent; }
CGFloat CTFontGetDescent(CTFontRef f) { return sr_font_metrics(F(f).srFont).descent; }
CGFloat CTFontGetLeading(CTFontRef f) { return sr_font_metrics(F(f).srFont).leading; }
CGFloat CTFontGetCapHeight(CTFontRef f) { return sr_font_metrics(F(f).srFont).cap_height; }
CGFloat CTFontGetXHeight(CTFontRef f) { return sr_font_metrics(F(f).srFont).x_height; }
CGFloat CTFontGetUnderlinePosition(CTFontRef f) { return -sr_font_metrics(F(f).srFont).underline_position; }
CGFloat CTFontGetUnderlineThickness(CTFontRef f) { return sr_font_metrics(F(f).srFont).underline_thickness; }
bool CTFontGetGlyphsForCharacters(CTFontRef f, const UniChar *c, CGGlyph *g, CFIndex n) { return sr_font_glyphs(F(f).srFont, c, g, (int32_t)n); }
double CTFontGetAdvancesForGlyphs(CTFontRef f, CTFontOrientation o, const CGGlyph *g, CGSize *out, CFIndex n) {
  double *a = calloc(MAX(n, 1), sizeof *a), sum = 0;
  sr_font_advances(F(f).srFont, g, a, (int32_t)n);
  for (CFIndex i = 0; i < n; i++) { if (g[i] == kNoGlyph) a[i] = 0; sum += a[i]; if (out) out[i] = CGSizeMake(a[i], 0); }
  free(a);
  return sum;
}
CGPathRef CTFontCreatePathForGlyph(CTFontRef f, CGGlyph g, const CGAffineTransform *m) {
  if (g == kNoGlyph) return NULL;
  SrPath *p = sr_font_copy_glyph_path(F(f).srFont, g);
  CGAffineTransform t = CGAffineTransformScale(m ? *m : CGAffineTransformIdentity, 1, -1);  // the renderer's y goes down
  SIMCGPath *made = [[SIMCGPath alloc] initTaking:sr_path_copy_transformed(p, (SrAffine){t.a, t.b, t.c, t.d, t.tx, t.ty})];
  sr_release(p);
  return (CGPathRef)(__bridge_retained void *)made;
}
static CGRect GlyphBox(UIFont *f, CGGlyph g) {
  if (g == kNoGlyph) return CGRectNull;
  SrPath *p = sr_font_copy_glyph_path(f.srFont, g);
  SrRect r = sr_path_bounds(p);
  sr_release(p);
  if (r.size.width > 0 && r.size.height > 0) return CGRectMake(r.origin.x, -r.origin.y - r.size.height, r.size.width, r.size.height);
  if (![f.fontName rangeOfString:@"ColorEmoji"].length) return CGRectNull;  // a space
  double w = 0;
  sr_font_advances(f.srFont, &g, &w, 1);
  return CGRectMake(0, f.descender, w, f.ascender - f.descender);
}
CGRect CTFontGetBoundingRectsForGlyphs(CTFontRef f, CTFontOrientation o, const CGGlyph *g, CGRect *out, CFIndex n) {
  CGRect all = CGRectNull;
  for (CFIndex i = 0; i < n; i++) {
    CGRect r = GlyphBox(F(f), g[i]);
    if (out) out[i] = CGRectIsNull(r) ? CGRectZero : r;
    all = CGRectUnion(all, r);
  }
  return CGRectIsNull(all) ? CGRectZero : all;
}

// A descriptor remembers what it was made from, because a UIFontDescriptor fills in the rest.
static CTFontDescriptorRef Describe(UIFontDescriptor *d, NSDictionary *asked) {
  objc_setAssociatedObject(d, &kCTFontNameAttribute, asked, OBJC_ASSOCIATION_RETAIN);
  return TAKE(CTFontDescriptorRef, d);
}
CTFontDescriptorRef CTFontDescriptorCreateWithAttributes(CFDictionaryRef a) {
  NSDictionary *d = (__bridge NSDictionary *)a;
  return Describe([UIFontDescriptor fontDescriptorWithFontAttributes:d], d);
}
CTFontDescriptorRef CTFontDescriptorCreateWithNameAndSize(CFStringRef n, CGFloat s) {
  return Describe(Named((__bridge NSString *)n, s).fontDescriptor, @{KEY(kCTFontNameAttribute) : (__bridge NSString *)n, KEY(kCTFontSizeAttribute) : @(s)});
}
CTFontDescriptorRef CTFontDescriptorCreateCopyWithAttributes(CTFontDescriptorRef d, CFDictionaryRef a) {
  NSDictionary *more = (__bridge NSDictionary *)a;
  NSMutableDictionary *all = [NSMutableDictionary dictionaryWithDictionary:objc_getAssociatedObject(D(d), &kCTFontNameAttribute) ?: D(d).fontAttributes];
  [all addEntriesFromDictionary:more];
  return Describe([D(d) fontDescriptorByAddingAttributes:more], all);
}
CFDictionaryRef CTFontDescriptorCopyAttributes(CTFontDescriptorRef d) { return TAKE(CFDictionaryRef, objc_getAssociatedObject(D(d), &kCTFontNameAttribute) ?: D(d).fontAttributes); }
CFTypeRef CTFontDescriptorCopyAttribute(CTFontDescriptorRef d, CFStringRef a) { id v = [D(d) objectForKey:(__bridge NSString *)a]; return v ? TAKE(CFTypeRef, v) : NULL; }
bool CTFontManagerRegisterFontsForURL(CFURLRef u, CTFontManagerScope s, CFErrorRef *e) {
  if (e) *e = NULL;
  return sr_fonts_register_file(((__bridge NSURL *)u).path.fileSystemRepresentation) > 0;
}

#pragma mark Font files
@interface SIMCGFont : NSObject {
@public
  NSData *_data;
  NSString *_name;
}
@end
@implementation SIMCGFont
@end
static uint32_t Number(NSData *d, NSUInteger at, int bytes) {
  const uint8_t *b = d.bytes; uint32_t n = 0;
  if (at + bytes > d.length) return 0;
  for (int i = 0; i < bytes; i++) n = n << 8 | b[at + i];
  return n;
}
/// The PostScript name in the font's table of names. Fonts have it for Windows in UTF-16 or for the Mac in one byte per letter.
static NSString *PostScriptName(NSData *d) {
  NSUInteger start = Number(d, 0, 4) == 'ttcf' ? Number(d, 12, 4) : 0;
  for (NSUInteger i = 0, n = Number(d, start + 4, 2); i < n; i++) {
    if (Number(d, start + 12 + i * 16, 4) != 'name') continue;
    NSUInteger table = Number(d, start + 20 + i * 16, 4), text = table + Number(d, table + 4, 2);
    for (NSUInteger k = 0, all = Number(d, table + 2, 2); k < all; k++) {
      NSUInteger r = table + 6 + k * 12, length = Number(d, r + 8, 2), from = text + Number(d, r + 10, 2);
      if (Number(d, r + 6, 2) != 6 || !length || from + length > d.length) continue;
      return [[NSString alloc] initWithData:[d subdataWithRange:NSMakeRange(from, length)] encoding:Number(d, r, 2) == 1 ? NSISOLatin1StringEncoding : NSUTF16BigEndianStringEncoding];
    }
  }
  return nil;
}
CGFontRef CGFontCreateWithDataProvider(CGDataProviderRef p) {
  SIMCGFont *f = [SIMCGFont new];
  f->_data = CGDataProviderCopyNSData(p); f->_name = PostScriptName(f->_data);
  return f->_name ? TAKE(CGFontRef, f) : NULL;
}
CGFontRef CGFontCreateWithFontName(CFStringRef name) {
  SrFont *found = name ? sr_font_create_postscript(((__bridge NSString *)name).UTF8String, 12) : NULL;
  if (!found) return NULL;
  sr_release(found);
  SIMCGFont *f = [SIMCGFont new]; f->_name = [(__bridge NSString *)name copy];
  return TAKE(CGFontRef, f);
}
static SIMCGFont *G(CGFontRef f) { return (__bridge SIMCGFont *)f; }
CFStringRef CGFontCopyPostScriptName(CGFontRef f) { return f ? TAKE(CFStringRef, G(f)->_name) : NULL; }
CGFontRef CGFontRetain(CGFontRef f) { return f ? TAKE(CGFontRef, G(f)) : NULL; }
void CGFontRelease(CGFontRef f) { if (f) (void)(__bridge_transfer id)f; }
bool CTFontManagerRegisterGraphicsFont(CGFontRef f, CFErrorRef *e) {
  if (e) *e = NULL;
  if (!f) return false;
  SIMCGFont *font = G(f);
  if (!font->_data) return true;  // came from a name that is registered
  bool done = sr_fonts_register_data(font->_data.bytes, font->_data.length) > 0;
  if (done) font->_data = nil;
  return done;
}
CTFontRef CTFontCreateWithGraphicsFont(CGFontRef f, CGFloat s, const CGAffineTransform *m, CTFontDescriptorRef d) {
  CTFontManagerRegisterGraphicsFont(f, NULL);
  UIFont *u = Named(G(f)->_name, s);
  return d ? CTFontCreateCopyWithAttributes((__bridge CTFontRef)u, s, m, d) : TAKE(CTFontRef, u);
}

#pragma mark Paragraph styles
CTTextTabRef CTTextTabCreate(CTTextAlignment a, double x, CFDictionaryRef o) {
  return TAKE(CTTextTabRef, [[NSTextTab alloc] initWithTextAlignment:a == kCTTextAlignmentRight ? NSTextAlignmentRight : a == kCTTextAlignmentCenter ? NSTextAlignmentCenter : (NSTextAlignment)a location:x options:(__bridge NSDictionary *)o ?: @{}]);
}
// Core Text numbers right and center the other way round.
static CTTextAlignment Align(NSTextAlignment a) { return a == NSTextAlignmentRight ? kCTTextAlignmentRight : a == NSTextAlignmentCenter ? kCTTextAlignmentCenter : (CTTextAlignment)a; }
static NSTextAlignment Unalign(CTTextAlignment a) { return a == kCTTextAlignmentRight ? NSTextAlignmentRight : a == kCTTextAlignmentCenter ? NSTextAlignmentCenter : (NSTextAlignment)a; }
CTTextAlignment CTTextTabGetAlignment(CTTextTabRef t) { return Align(((__bridge NSTextTab *)(void *)t).alignment); }
double CTTextTabGetLocation(CTTextTabRef t) { return ((__bridge NSTextTab *)(void *)t).location; }
#define LENGTHS(X) X(FirstLineHeadIndent, firstLineHeadIndent) X(HeadIndent, headIndent) X(TailIndent, tailIndent) X(DefaultTabInterval, defaultTabInterval) \
  X(LineHeightMultiple, lineHeightMultiple) X(MaximumLineHeight, maximumLineHeight) X(MinimumLineHeight, minimumLineHeight) X(LineSpacing, lineSpacing) \
  X(ParagraphSpacing, paragraphSpacing) X(ParagraphSpacingBefore, paragraphSpacingBefore) X(LineSpacingAdjustment, lineSpacing) X(MinimumLineSpacing, lineSpacing)
CTParagraphStyleRef CTParagraphStyleCreate(const CTParagraphStyleSetting *s, size_t n) {
  NSMutableParagraphStyle *p = [NSMutableParagraphStyle new];
  for (size_t i = 0; i < n; i++) {
    const void *v = s[i].value;
    if (!v) continue;
    switch (s[i].spec) {
      case kCTParagraphStyleSpecifierAlignment: p.alignment = Unalign(*(const CTTextAlignment *)v); break;
      case kCTParagraphStyleSpecifierLineBreakMode: p.lineBreakMode = (NSLineBreakMode)*(const CTLineBreakMode *)v; break;
      case kCTParagraphStyleSpecifierBaseWritingDirection: p.baseWritingDirection = (NSWritingDirection)*(const CTWritingDirection *)v; break;
      case kCTParagraphStyleSpecifierTabStops: p.tabStops = (__bridge NSArray *)*(void *const *)v; break;
#define SET(S, name) case kCTParagraphStyleSpecifier##S: p.name = *(const CGFloat *)v; break;
      LENGTHS(SET)
#undef SET
      default: break;
    }
  }
  return TAKE(CTParagraphStyleRef, [p copy]);
}
CTParagraphStyleRef CTParagraphStyleCreateCopy(CTParagraphStyleRef s) { return TAKE(CTParagraphStyleRef, [(__bridge NSParagraphStyle *)(void *)s copy]); }
bool CTParagraphStyleGetValueForSpecifier(CTParagraphStyleRef s, CTParagraphStyleSpecifier spec, size_t size, void *out) {
  NSParagraphStyle *p = (__bridge NSParagraphStyle *)(void *)s;
#define PUT(T, v) { T x = (v); if (size < sizeof x) return false; memcpy(out, &x, sizeof x); return true; }
  switch (spec) {
    case kCTParagraphStyleSpecifierAlignment: PUT(CTTextAlignment, Align(p.alignment))
    case kCTParagraphStyleSpecifierLineBreakMode: PUT(CTLineBreakMode, (CTLineBreakMode)p.lineBreakMode)
    case kCTParagraphStyleSpecifierBaseWritingDirection: PUT(CTWritingDirection, (CTWritingDirection)p.baseWritingDirection)
    case kCTParagraphStyleSpecifierTabStops: PUT(void *, (__bridge void *)p.tabStops)
#define GET(S, name) case kCTParagraphStyleSpecifier##S: PUT(CGFloat, p.name)
    LENGTHS(GET)
#undef GET
    default: return false;
  }
}

#pragma mark Run delegates
@interface SIMCTRunDelegate : NSObject { @package CTRunDelegateCallbacks _c; void *_ref; }
@end
@implementation SIMCTRunDelegate
- (void)dealloc { if (_c.dealloc) _c.dealloc(_ref); }
@end
CTRunDelegateRef CTRunDelegateCreate(const CTRunDelegateCallbacks *c, void *ref) {
  if (!c) return NULL;
  SIMCTRunDelegate *d = [SIMCTRunDelegate new];
  d->_c = *c; d->_ref = ref;
  return TAKE(CTRunDelegateRef, d);
}
void *CTRunDelegateGetRefCon(CTRunDelegateRef d) { return ((__bridge SIMCTRunDelegate *)(void *)d)->_ref; }

#pragma mark Ruby
@interface SIMCTRuby : NSObject { @package CTRubyAlignment _alignment; CTRubyOverhang _overhang; CGFloat _factor; NSString *_texts[kCTRubyPositionCount]; NSDictionary *_attributes; BOOL _fits; }
@end
@implementation SIMCTRuby
@end
static SIMCTRuby *Ruby(CTRubyAnnotationRef r) { return (__bridge SIMCTRuby *)(void *)r; }
static SIMCTRuby *NewRuby(CTRubyAlignment a, CTRubyOverhang o, CGFloat factor) { SIMCTRuby *r = [SIMCTRuby new]; r->_alignment = a; r->_overhang = o; r->_factor = factor; return r; }
CTRubyAnnotationRef CTRubyAnnotationCreate(CTRubyAlignment a, CTRubyOverhang o, CGFloat factor, CFStringRef text[]) {
  SIMCTRuby *r = NewRuby(a, o, factor);
  for (int i = 0; i < kCTRubyPositionCount; i++) r->_texts[i] = [(__bridge NSString *)text[i] copy];
  return TAKE(CTRubyAnnotationRef, r);
}
CTRubyAnnotationRef CTRubyAnnotationCreateWithAttributes(CTRubyAlignment a, CTRubyOverhang o, CTRubyPosition p, CFStringRef string, CFDictionaryRef attributes) {
  NSMutableDictionary *own = [(__bridge NSDictionary *)attributes mutableCopy] ?: [NSMutableDictionary new];
  NSNumber *factor = own[KEY(kCTRubyAnnotationSizeFactorAttributeName)];
  SIMCTRuby *r = NewRuby(a, o, factor ? factor.doubleValue : own[NSFontAttributeName] ? 0 : 0.5);  // a font without a factor keeps its own size
  r->_fits = [own[KEY(kCTRubyAnnotationScaleToFitAttributeName)] boolValue];
  [own removeObjectsForKeys:@[ KEY(kCTRubyAnnotationSizeFactorAttributeName), KEY(kCTRubyAnnotationScaleToFitAttributeName) ]];
  r->_attributes = own;
  if (p < kCTRubyPositionCount) r->_texts[p] = [(__bridge NSString *)string copy];
  return TAKE(CTRubyAnnotationRef, r);
}
CTRubyAnnotationRef CTRubyAnnotationCreateCopy(CTRubyAnnotationRef x) {
  SIMCTRuby *from = Ruby(x), *r = NewRuby(from->_alignment, from->_overhang, from->_factor);
  for (int i = 0; i < kCTRubyPositionCount; i++) r->_texts[i] = from->_texts[i];
  r->_attributes = from->_attributes; r->_fits = from->_fits;
  return TAKE(CTRubyAnnotationRef, r);
}
CTRubyAlignment CTRubyAnnotationGetAlignment(CTRubyAnnotationRef r) { return Ruby(r)->_alignment; }
CTRubyOverhang CTRubyAnnotationGetOverhang(CTRubyAnnotationRef r) { return Ruby(r)->_overhang; }
CGFloat CTRubyAnnotationGetSizeFactor(CTRubyAnnotationRef r) { return Ruby(r)->_factor; }
CFStringRef CTRubyAnnotationGetTextForPosition(CTRubyAnnotationRef r, CTRubyPosition p) { return p < kCTRubyPositionCount ? (__bridge CFStringRef)Ruby(r)->_texts[p] : NULL; }

/// A line of ruby, placed from where its run's first glyph is; y goes up.
@interface SIMSmallLine : NSObject { @package id _line; CGPoint _at; }
@end
@implementation SIMSmallLine
@end

#pragma mark Runs
@interface SIMCTRun : NSObject {
 @package
  UIFont *_font;
  NSDictionary *_attributes;
  CFIndex _count, _room;
  CGGlyph *_glyphs; CGPoint *_at; CGSize *_advances; CFIndex *_index;
  CFRange _range;
  BOOL _rtl, _token;  // _token: added by truncation, so not part of the line's text
  CGFloat _ascent, _descent, _leading;
  NSArray<SIMSmallLine *> *_ruby;  // on the first run of the text that it belongs to
}
@end
@implementation SIMCTRun
- (void)dealloc { free(_glyphs); free(_at); free(_advances); free(_index); }
- (void)reserve:(CFIndex)n {
  if (n <= _room) return;
  _room = MAX(n, _room * 2);
  _glyphs = realloc(_glyphs, _room * sizeof *_glyphs); _at = realloc(_at, _room * sizeof *_at);
  _advances = realloc(_advances, _room * sizeof *_advances); _index = realloc(_index, _room * sizeof *_index);
}
- (SIMCTRun *)movedBy:(CGFloat)dx token:(BOOL)token {
  SIMCTRun *r = [SIMCTRun new];
  [r reserve:_count];
  r->_font = _font; r->_attributes = _attributes; r->_count = _count; r->_range = _range; r->_rtl = _rtl; r->_token = token || _token;
  r->_ascent = _ascent; r->_descent = _descent; r->_leading = _leading; r->_ruby = _ruby;
  memcpy(r->_glyphs, _glyphs, _count * sizeof *_glyphs); memcpy(r->_advances, _advances, _count * sizeof *_advances); memcpy(r->_index, _index, _count * sizeof *_index);
  for (CFIndex i = 0; i < _count; i++) r->_at[i] = CGPointMake(_at[i].x + dx, _at[i].y);
  return r;
}
@end
#define R(r) ((__bridge SIMCTRun *)(void *)(r))
// A length of 0 means up to the end.
static CFRange Within(CFRange r, CFIndex n) {
  CFIndex a = MIN(MAX(r.location, 0), n), z = r.length ? MIN(a + r.length, n) : n;
  return CFRangeMake(a, z - a);
}
CFIndex CTRunGetGlyphCount(CTRunRef r) { return R(r)->_count; }
CFDictionaryRef CTRunGetAttributes(CTRunRef r) { return (__bridge CFDictionaryRef)R(r)->_attributes; }
CTRunStatus CTRunGetStatus(CTRunRef r) { return R(r)->_rtl ? kCTRunStatusRightToLeft : kCTRunStatusNoStatus; }
#define PART(What, T, field) \
  const T *CTRunGet##What##Ptr(CTRunRef r) { return R(r)->field; } \
  void CTRunGet##What(CTRunRef r, CFRange n, T *out) { CFRange w = Within(n, R(r)->_count); memcpy(out, R(r)->field + w.location, w.length * sizeof *out); }
PART(Glyphs, CGGlyph, _glyphs) PART(Positions, CGPoint, _at) PART(Advances, CGSize, _advances) PART(StringIndices, CFIndex, _index)
CFRange CTRunGetStringRange(CTRunRef r) { return R(r)->_range; }
CGAffineTransform CTRunGetTextMatrix(CTRunRef r) { return CGAffineTransformIdentity; }
double CTRunGetTypographicBounds(CTRunRef r, CFRange n, CGFloat *a, CGFloat *d, CGFloat *l) {
  CFRange w = Within(n, R(r)->_count);
  double sum = 0;
  for (CFIndex i = 0; i < w.length; i++) sum += R(r)->_advances[w.location + i].width;
  if (a) *a = R(r)->_ascent;
  if (d) *d = R(r)->_descent;
  if (l) *l = R(r)->_leading;
  return sum;
}
CGRect CTRunGetImageBounds(CTRunRef run, CGContextRef c, CFRange n) {
  SIMCTRun *r = R(run);
  CFRange w = Within(n, r->_count);
  CGRect all = CGRectNull;
  for (CFIndex i = w.location; i < w.location + w.length; i++) {
    CGRect b = GlyphBox(r->_font, r->_glyphs[i]);
    if (!CGRectIsNull(b)) all = CGRectUnion(all, CGRectOffset(b, r->_at[i].x, r->_at[i].y));
  }
  if (!w.location && w.length) for (SIMSmallLine *s in r->_ruby) {
    CGRect b = CTLineGetImageBounds((__bridge CTLineRef)s->_line, NULL);
    if (!CGRectIsNull(b)) all = CGRectUnion(all, CGRectOffset(b, r->_at[0].x + s->_at.x, s->_at.y));
  }
  if (CGRectIsNull(all)) return CGRectZero;
  CGPoint p = c ? CGContextGetTextPosition(c) : CGPointZero;
  return CGRectOffset(all, p.x, p.y);
}
// The renderer draws upright glyphs with y going down; text space has y going up. Between these calls the context is in
// the first, at the text position.
static SrContext *BeginText(CGContextRef c) {
  SrContext *g = SIMContext(c);
  CGAffineTransform m = CGContextGetTextMatrix(c);
  sr_context_save(g);
  sr_context_concat(g, (SrAffine){m.a, m.b, m.c, m.d, m.tx, m.ty});
  sr_context_scale(g, 1, -1);
  return g;
}
static void Glyphs(SrContext *g, const SrFont *f, const CGGlyph *glyphs, const CGPoint *at, CFIndex n) {
  SrPoint *p = malloc(MAX(n, 1) * sizeof *p);
  for (CFIndex i = 0; i < n;) {
    CFIndex k = 0;
    while (i + k < n && glyphs[i + k] != kNoGlyph) { p[k] = sr_point(at[i + k].x, -at[i + k].y); k++; }
    if (k) sr_context_draw_glyphs(g, f, glyphs + i, p, (int32_t)k);
    i += k + 1;
  }
  free(p);
}
void CTFontDrawGlyphs(CTFontRef f, const CGGlyph *glyphs, const CGPoint *at, size_t n, CGContextRef c) {
  Glyphs(BeginText(c), F(f).srFont, glyphs, at, (CFIndex)n);
  sr_context_restore(SIMContext(c));
}
static CGColorRef ColorOf(id v) { return [v isKindOfClass:[UIColor class]] ? [(UIColor *)v CGColor] : (__bridge CGColorRef)v; }
void CTRunDraw(CTRunRef run, CGContextRef c, CFRange n) {
  SIMCTRun *r = R(run);
  CFRange w = Within(n, r->_count);
  if (!w.length || !c) return;
  if (!w.location) for (SIMSmallLine *s in r->_ruby) {
    const CGAffineTransform old = CGContextGetTextMatrix(c);
    CGContextSetTextMatrix(c, CGAffineTransformTranslate(old, r->_at[0].x + s->_at.x, s->_at.y));
    CTLineDraw((__bridge CTLineRef)s->_line, c);
    CGContextSetTextMatrix(c, old);
  }
  NSDictionary *d = r->_attributes;
  SrContext *g = BeginText(c);
  const BOOL own = ![d[KEY(kCTForegroundColorFromContextAttributeName)] boolValue];
  id fill = d[KEY(kCTForegroundColorAttributeName)] ?: d[NSForegroundColorAttributeName];
  const SrColor color = fill ? SIMColor(ColorOf(fill)) : sr_rgba(0, 0, 0, 1);
  if (own) sr_context_set_fill_color(g, color);
  const double outline = [d[NSStrokeWidthAttributeName] doubleValue];  // percent of the size; below 0 fills too
  const CGTextDrawingMode mode = SIMTextMode(c) % 4;
  const BOOL modeStrokes = mode == kCGTextStroke || mode == kCGTextFillStroke;
  if (mode != kCGTextInvisible && mode != kCGTextStroke && outline <= 0) Glyphs(g, r->_font.srFont, r->_glyphs + w.location, r->_at + w.location, w.length);
  if (mode != kCGTextInvisible && (outline || modeStrokes)) {
    id stroke = d[KEY(kCTStrokeColorAttributeName)] ?: d[NSStrokeColorAttributeName];
    if (stroke) sr_context_set_stroke_color(g, SIMColor(ColorOf(stroke)));
    else if (own && outline) sr_context_set_stroke_color(g, color);
    if (outline) sr_context_set_line_width(g, fabs(outline) / 100 * r->_font.pointSize);
    for (CFIndex i = w.location; i < w.location + w.length; i++) {
      if (r->_glyphs[i] == kNoGlyph) continue;
      SrPath *p = sr_font_copy_glyph_path(r->_font.srFont, r->_glyphs[i]), *q = sr_path_copy_transformed(p, (SrAffine){1, 0, 0, 1, r->_at[i].x, -r->_at[i].y});
      sr_context_draw_path(g, q, SR_DRAW_STROKE);
      sr_release(q); sr_release(p);
    }
  }
  const int line = [d[NSUnderlineStyleAttributeName] intValue];
  if (line & 0xf) {
    id under = d[KEY(kCTUnderlineColorAttributeName)] ?: d[NSUnderlineColorAttributeName];
    if (under) sr_context_set_fill_color(g, SIMColor(ColorOf(under)));
    SrFontMetrics m = sr_font_metrics(r->_font.srFont);
    const double x = r->_at[w.location].x, wide = CTRunGetTypographicBounds(run, w, NULL, NULL, NULL), thick = m.underline_thickness * ((line & 0xf) == kCTUnderlineStyleThick ? 2 : 1);
    sr_context_fill_rect(g, sr_rect(x, m.underline_position, wide, thick));
    if ((line & 0xf) == kCTUnderlineStyleDouble) sr_context_fill_rect(g, sr_rect(x, m.underline_position + 2 * thick, wide, thick));
  }
  sr_context_restore(g);
  // Core Text leaves the text's color set, so a cut line's "…" that takes its color from the context looks like the text before it.
  if (own) sr_context_set_fill_color(g, color);
}

#pragma mark Lines
@interface SIMCTLine : NSObject {
 @package
  NSAttributedString *_text;  // nil for lines put together from others
  CFRange _range;
  NSArray *_runs;
  double _width, _trailing;
  CGFloat _ascent, _descent, _leading;
  BOOL _rtl;
}
@end
@implementation SIMCTLine
@end
#define L(l) ((__bridge SIMCTLine *)(void *)(l))
static BOOL IsNewline(unichar c) { return c == '\n' || c == '\r' || c == 0x85 || c == 0x0B || c == 0x0C || c == 0x2028 || c == 0x2029; }
static BOOL IsSpace(unichar c) { return c == ' ' || c == '\t' || c == 0x1680 || (c >= 0x2000 && c <= 0x200B && c != 0x2007) || c == 0x205F || c == 0x3000 || IsNewline(c); }
static void Measure(SIMCTLine *l) {
  l->_width = 0; l->_ascent = l->_descent = l->_leading = 0;
  for (SIMCTRun *r in l->_runs) {
    l->_width += CTRunGetTypographicBounds((__bridge CTRunRef)r, CFRangeMake(0, 0), NULL, NULL, NULL);
    l->_ascent = MAX(l->_ascent, r->_ascent); l->_descent = MAX(l->_descent, r->_descent); l->_leading = MAX(l->_leading, r->_leading);
  }
}
static size_t AddUTF8(char *out, const unichar *s, NSUInteger n) {
  size_t k = 0;
  for (NSUInteger i = 0; i < n; i++) {
    uint32_t c = s[i];
    if ((c & 0xFC00) == 0xD800 && i + 1 < n && (s[i + 1] & 0xFC00) == 0xDC00) c = 0x10000 + ((c - 0xD800) << 10) + (s[++i] - 0xDC00);
    else if ((c & 0xF800) == 0xD800) c = 0xFFFD;  // half of a pair
    if (c < 0x80) out[k++] = (char)c;
    else {
      const int more = c < 0x800 ? 1 : c < 0x10000 ? 2 : 3;
      out[k++] = (char)((more == 1 ? 0xC0 : more == 2 ? 0xE0 : 0xF0) | (c >> (6 * more)));
      for (int j = more - 1; j >= 0; j--) out[k++] = (char)(0x80 | ((c >> (6 * j)) & 0x3F));
    }
  }
  return k;
}
// The first letter decides.
static BOOL StartsRightToLeft(const unichar *s, NSUInteger n) {
  NSCharacterSet *letters = NSCharacterSet.letterCharacterSet;
  for (NSUInteger i = 0; i < n; i++) {
    const unichar c = s[i];
    if (c == 0x200F) return YES;
    if (c == 0x200E) return NO;
    if ([letters characterIsMember:c]) return (c >= 0x590 && c < 0x900) || (c >= 0xFB1D && c < 0xFE00) || (c >= 0xFE70 && c < 0xFF00);
  }
  return NO;
}
typedef struct { __unsafe_unretained NSMutableArray *runs, *dicts, *fonts; const int *owner; CFIndex offset, length; int last; const SrFont *lastFont; } Collect;
static void OnGlyphs(void *user, const SrGlyphRun *s) {
  Collect *c = user;
  for (int32_t i = 0; i < s->count; i++) {
    const int64_t at = s->indices[i];
    if (at >= c->length) continue;  // the mark at the end
    const int o = c->owner[at];
    const SrFont *f = s->glyphs[i] == kNoGlyph ? [(UIFont *)c->fonts[o] srFont] : s->font;
    SIMCTRun *r = c->runs.lastObject;
    if (!r || o != c->last || f != c->lastFont || r->_rtl != s->right_to_left) {
      r = [SIMCTRun new];
      UIFont *own = c->fonts[o];
      r->_font = f == own.srFont ? own : Wrap(f);
      r->_attributes = c->dicts[o];
      r->_rtl = s->right_to_left;
      if (r->_font != own) { NSMutableDictionary *d = [r->_attributes mutableCopy]; d[NSFontAttributeName] = r->_font; r->_attributes = d; }
      SrFontMetrics m = sr_font_metrics(f);
      r->_ascent = m.ascent; r->_descent = m.descent; r->_leading = m.leading;
      c->last = o; c->lastFont = f;
      [c->runs addObject:r];
    }
    [r reserve:r->_count + 1];
    r->_glyphs[r->_count] = s->glyphs[i];
    r->_at[r->_count] = CGPointMake(s->positions[i].x, -s->positions[i].y);
    r->_advances[r->_count] = CGSizeMake(s->advances[i], 0);
    r->_index[r->_count++] = c->offset + at;
  }
}
static void AddRuby(SIMCTLine *l);
static SIMCTLine *MakeLine(NSAttributedString *s, CFRange range) {
  SIMCTLine *l = [SIMCTLine new];
  const NSUInteger n = range.length;
  l->_text = s; l->_range = range; l->_runs = @[];
  if (!n) return l;
  unichar *chars = malloc(n * sizeof *chars);
  [s.string getCharacters:chars range:NSMakeRange(range.location, n)];
  int *owner = malloc(n * sizeof *owner);
  char *utf8 = malloc(n * 3 + 1);
  NSMutableArray *dicts = [NSMutableArray new], *fonts = [NSMutableArray new], *runs = [NSMutableArray new], *delegates = [NSMutableArray new];
  SrText *t = sr_text_create();
  BOOL tabs = NO;
  for (NSUInteger i = 0; i < n;) {
    NSRange r;
    NSDictionary *d = [s attributesAtIndex:range.location + i effectiveRange:&r];
    const NSUInteger end = MIN(NSMaxRange(r) - range.location, n);
    if (!dicts.count || ![dicts.lastObject isEqual:d]) {
      [dicts addObject:d];
      [fonts addObject:d[NSFontAttributeName] ?: [UIFont systemFontOfSize:12]];
      SIMCTRunDelegate *g = d[KEY(kCTRunDelegateAttributeName)];
      double up = 0, down = 0, wide = 0;
      if (g) {
        if (g->_c.getAscent) up = g->_c.getAscent(g->_ref);
        if (g->_c.getDescent) down = g->_c.getDescent(g->_ref);
        if (g->_c.getWidth) wide = g->_c.getWidth(g->_ref);
      }
      [delegates addObject:g ? @[ @(up), @(down), @(wide) ] : (id)NSNull.null];
    }
    NSArray *box = delegates.lastObject == NSNull.null ? nil : delegates.lastObject;
    SrTextAttributes a = sr_text_attributes_default();
    a.font = [(UIFont *)fonts.lastObject srFont];
    a.kern = [d[NSKernAttributeName] ?: d[NSTrackingAttributeName] doubleValue];
    for (NSUInteger k = i; k < end;) {
      owner[k] = (int)dicts.count - 1;
      if (box || IsNewline(chars[k]) || chars[k] == 0xFFFC) {  // takes its place in the line, without a glyph
        sr_text_append_attachment(t, sr_rect(0, 0, [box[2] doubleValue], 0), NULL);
        k++;
        continue;
      }
      NSUInteger z = k;
      while (z < end && !IsNewline(chars[z]) && chars[z] != 0xFFFC) { tabs |= chars[z] == '\t'; owner[z++] = (int)dicts.count - 1; }
      sr_text_append(t, utf8, AddUTF8(utf8, chars + k, z - k), &a);
      k = z;
    }
    i = end;
  }
  // The renderer leaves out spaces at the end of a line. This mark, of no width, makes them not the end.
  sr_text_append_attachment(t, sr_rect(0, 0, 0, 0), NULL);
  NSParagraphStyle *para = dicts[0][NSParagraphStyleAttributeName];
  SrParagraphStyle p = sr_paragraph_style_default();
  p.max_lines = 1; p.line_break = SR_BREAK_CLIP; p.align = SR_ALIGN_LEFT;
  p.direction = !para || para.baseWritingDirection == NSWritingDirectionNatural ? SR_DIRECTION_NATURAL : para.baseWritingDirection == NSWritingDirectionRightToLeft ? SR_DIRECTION_RTL : SR_DIRECTION_LTR;
  SrTabStop stops[32];
  if (tabs) {
    SrParagraphFormat f = sr_paragraph_format_default();
    f.align = SR_ALIGN_LEFT; f.direction = p.direction; f.default_tab_interval = para.defaultTabInterval;
    for (NSTextTab *x in (para ?: [NSParagraphStyle defaultParagraphStyle]).tabStops) if (f.tab_count < 32) stops[f.tab_count++] = (SrTabStop){x.location, (SrTextAlign)x.alignment};
    f.tabs = stops;
    sr_text_set_paragraph_format(t, (SrRange){0, sr_text_length(t)}, &f);
  }
  SrTextLayout *layout = sr_text_layout_create(t, &p);
  sr_release(t);
  Collect c = {runs, dicts, fonts, owner, range.location, (CFIndex)n, -1, NULL};
  sr_text_layout_visit_glyphs(layout, OnGlyphs, &c);
  sr_release(layout);

  // Each run's characters go up to where the next one, in reading order, begins.
  uint8_t *starts = calloc(n + 1, 1);
  starts[n] = 1;
  for (SIMCTRun *r in runs) for (CFIndex i = 0; i < r->_count; i++) starts[r->_index[i] - range.location] = 1;
  for (SIMCTRun *r in runs) {
    CFIndex lo = r->_index[0], hi = lo;
    for (CFIndex i = 1; i < r->_count; i++) { lo = MIN(lo, r->_index[i]); hi = MAX(hi, r->_index[i]); }
    hi -= range.location;
    do hi++; while (!starts[hi]);
    r->_range = CFRangeMake(lo, hi + range.location - lo);
    NSArray *box = delegates[owner[lo - range.location]];
    if ((id)box != NSNull.null) { r->_ascent = [box[0] doubleValue]; r->_descent = [box[1] doubleValue]; r->_leading = 0; }
  }
  l->_runs = runs;
  l->_rtl = p.direction == SR_DIRECTION_RTL;
  if (p.direction == SR_DIRECTION_NATURAL) l->_rtl = StartsRightToLeft(chars, n);
  AddRuby(l);
  Measure(l);
  for (NSUInteger i = n; i && IsSpace(chars[i - 1]); i--) starts[i - 1] = 2;
  for (SIMCTRun *r in runs) for (CFIndex i = 0; i < r->_count; i++) if (starts[r->_index[i] - range.location] == 2) l->_trailing += r->_advances[i].width;
  free(starts); free(chars); free(owner); free(utf8);
  return l;
}
// The text in the small font, with what it takes over from the text that it explains.
static SIMCTLine *RubyLine(SIMCTRuby *ruby, NSString *text, SIMCTRun *like, CGFloat scale, BOOL plain) {
  NSMutableDictionary *d = [like->_attributes mutableCopy];
  [d removeObjectsForKeys:@[ KEY(kCTRubyAnnotationAttributeName), KEY(kCTRunDelegateAttributeName), KEY(kCTUnderlineStyleAttributeName), KEY(kCTBackgroundColorAttributeName), KEY(kCTKernAttributeName), KEY(kCTTrackingAttributeName) ]];
  if (!plain) {
    if (ruby->_attributes) [d addEntriesFromDictionary:ruby->_attributes];
    UIFont *font = ruby->_attributes[NSFontAttributeName] ?: like->_font;
    d[NSFontAttributeName] = (__bridge_transfer UIFont *)CTFontCreateCopyWithAttributes((__bridge CTFontRef)font, (ruby->_factor > 0 ? like->_font.pointSize * ruby->_factor : font.pointSize) * scale, NULL, NULL);
  }
  return MakeLine([[NSAttributedString alloc] initWithString:text attributes:d], CFRangeMake(0, (CFIndex)text.length));
}
static void Shift(NSArray *runs, double x) { for (SIMCTRun *r in runs) for (CFIndex i = 0; i < r->_count; i++) r->_at[i].x += x; }
static void PlaceRuby(SIMCTLine *l, SIMCTRuby *ruby, NSArray *base, NSArray *later, BOOL left, BOOL right, BOOL atStart, BOOL atEnd) {
  SIMCTRun *model = base[0], *final = base.lastObject;
  NSMutableArray *small = [NSMutableArray new];
  const double edge = model->_at[0].x;
  double up = 0, down = 0, wide = 0;
  CFIndex count = 0;
  for (SIMCTRun *r in base) { up = MAX(up, r->_ascent); down = MAX(down, r->_descent); wide += CTRunGetTypographicBounds((__bridge CTRunRef)r, CFRangeMake(0, 0), NULL, NULL, NULL); count += r->_count; }
  void (^add)(SIMCTLine *, double, double) = ^(SIMCTLine *line, double x, double y) { SIMSmallLine *s = [SIMSmallLine new]; s->_line = line; s->_at = CGPointMake(x, y); [small addObject:s]; };
  for (int p = kCTRubyPositionBefore; p <= kCTRubyPositionAfter; p++) {
    NSString *text = ruby->_texts[p];
    if (!text.length) continue;
    SIMCTLine *line = RubyLine(ruby, text, model, 1, NO);
    if (ruby->_fits && line->_width > wide && wide > 0) line = RubyLine(ruby, text, model, wide / line->_width, NO);
    SIMCTRun *first = line->_runs.firstObject;
    const double reach = first->_font.pointSize / 2, over = line->_width - wide;
    if (over > 1e-6) {  // what can't reach over the neighbors pushes the letters apart
      const double kept = MIN(over, (left ? reach : 0) + (right ? reach : 0)), share = (over - kept) / count;
      double done = 0;
      for (SIMCTRun *r in base) for (CFIndex i = 0; i < r->_count; i++) { r->_at[i].x += (done + 0.5) * share; r->_advances[i].width += share; done++; }
      Shift(later, over - kept);
      wide += over - kept;
    }
    const double free = wide - line->_width;
    CTRubyAlignment how = ruby->_alignment;
    if (how == kCTRubyAlignmentLineEdge && atStart != atEnd) how = atStart != l->_rtl ? kCTRubyAlignmentStart : kCTRubyAlignmentEnd;
    double x = free / 2;
    if (free < -1e-6) x = left && right ? free / 2 : left ? free : 0;
    else if (how == kCTRubyAlignmentStart) x = l->_rtl ? free : 0;
    else if (how == kCTRubyAlignmentEnd) x = l->_rtl ? 0 : free;
    else if (how == kCTRubyAlignmentDistributeLetter || how == kCTRubyAlignmentDistributeSpace) {
      const CFIndex letters = CTLineGetGlyphCount((__bridge CTLineRef)line);
      if (letters > 1) {
        x = how == kCTRubyAlignmentDistributeLetter ? free / (2 * letters) : 0;
        const double gap = how == kCTRubyAlignmentDistributeLetter ? 2 * x : free / (letters - 1);
        double done = 0;
        for (SIMCTRun *r in line->_runs) for (CFIndex i = 0; i < r->_count; i++) r->_at[i].x += done++ * gap;
      }
    }
    add(line, edge + x, p == kCTRubyPositionBefore ? up + line->_descent : -down - line->_ascent);
    for (SIMCTRun *r in base) { if (p == kCTRubyPositionBefore) r->_ascent = MAX(r->_ascent, up + line->_ascent + line->_descent); else r->_descent = MAX(r->_descent, down + line->_ascent + line->_descent); }
  }
  // At the right of the text, its letters below one another, as Bopomofo is written.
  NSString *beside = ruby->_texts[kCTRubyPositionInterCharacter];
  if (beside.length) {
    NSMutableArray *letters = [NSMutableArray new];
    [beside enumerateSubstringsInRange:NSMakeRange(0, beside.length) options:NSStringEnumerationByComposedCharacterSequences usingBlock:^(NSString *c, NSRange a, NSRange b, BOOL *stop) { if (c) [letters addObject:c]; }];
    double high = 0, column = 0;
    for (NSString *c in letters) { SIMCTLine *one = RubyLine(ruby, c, model, 1, NO); high += one->_ascent + one->_descent; column = MAX(column, one->_width); }
    const double scale = high > 0 ? MIN(1, (up + down) / high) : 1;
    double y = (up - down) / 2 + high * scale / 2;
    for (NSString *c in letters) { SIMCTLine *one = RubyLine(ruby, c, model, scale, NO); y -= one->_ascent; add(one, edge + wide + (column * scale - one->_width) / 2, y); y -= one->_descent; }
    final->_advances[final->_count - 1].width += column * scale; wide += column * scale; Shift(later, column * scale);
  }
  NSString *after = ruby->_texts[kCTRubyPositionInline];
  if (after.length) {  // follows the text and looks like it
    SIMCTLine *line = RubyLine(ruby, after, model, 1, YES);
    add(line, edge + wide, 0);
    final->_advances[final->_count - 1].width += line->_width; Shift(later, line->_width);
  }
  for (SIMSmallLine *s in small) s->_at.x -= model->_at[0].x;
  model->_ruby = small;
}
// Gives the texts that have ruby their small lines, and the room that these need.
static void AddRuby(SIMCTLine *l) {
  NSArray *runs = l->_runs;
  const NSUInteger n = runs.count;
  SIMCTRuby * (^of)(NSUInteger) = ^SIMCTRuby *(NSUInteger i) { return i < n ? ((SIMCTRun *)runs[i])->_attributes[KEY(kCTRubyAnnotationAttributeName)] : nil; };
  for (NSUInteger first = 0, end; first < n; first = end) {
    SIMCTRuby *ruby = of(first);
    end = first + 1;
    if (!ruby) continue;
    while (end < n && of(end) == ruby) end++;
    // Small text may reach over its neighbors, unless they have small text too.
    const CTRubyOverhang o = ruby->_overhang;
    const BOOL left = first && !of(first - 1) && (o == kCTRubyOverhangAuto || o == (l->_rtl ? kCTRubyOverhangEnd : kCTRubyOverhangStart));
    const BOOL right = end < n && !of(end) && (o == kCTRubyOverhangAuto || o == (l->_rtl ? kCTRubyOverhangStart : kCTRubyOverhangEnd));
    PlaceRuby(l, ruby, [runs subarrayWithRange:NSMakeRange(first, end - first)], [runs subarrayWithRange:NSMakeRange(end, n - end)], left, right, !first, end == n);
  }
}
CTLineRef CTLineCreateWithAttributedString(CFAttributedStringRef s) {
  NSAttributedString *a = [(__bridge NSAttributedString *)(void *)s copy];
  return TAKE(CTLineRef, MakeLine(a, CFRangeMake(0, (CFIndex)a.length)));
}
CFIndex CTLineGetGlyphCount(CTLineRef l) { CFIndex n = 0; for (SIMCTRun *r in L(l)->_runs) n += r->_count; return n; }
CFArrayRef CTLineGetGlyphRuns(CTLineRef l) { return (__bridge CFArrayRef)L(l)->_runs; }
CFRange CTLineGetStringRange(CTLineRef l) { return L(l)->_range; }
double CTLineGetTrailingWhitespaceWidth(CTLineRef l) { return L(l)->_trailing; }
double CTLineGetTypographicBounds(CTLineRef l, CGFloat *a, CGFloat *d, CGFloat *g) {
  if (a) *a = L(l)->_ascent;
  if (d) *d = L(l)->_descent;
  if (g) *g = L(l)->_leading;
  return L(l)->_width;
}
double CTLineGetPenOffsetForFlush(CTLineRef l, CGFloat flush, double width) { return MAX(0, width - (L(l)->_width - L(l)->_trailing)) * MIN(MAX(flush, 0), 1); }
void CTLineDraw(CTLineRef l, CGContextRef c) { for (SIMCTRun *r in L(l)->_runs) CTRunDraw((__bridge CTRunRef)r, c, CFRangeMake(0, 0)); }
CGRect CTLineGetImageBounds(CTLineRef l, CGContextRef c) {
  CGRect all = CGRectNull;
  for (SIMCTRun *r in L(l)->_runs) { CGRect b = CTRunGetImageBounds((__bridge CTRunRef)r, c, CFRangeMake(0, 0)); if (!CGRectIsEmpty(b)) all = CGRectUnion(all, b); }
  return all;
}
CGRect CTLineGetBoundsWithOptions(CTLineRef l, CTLineBoundsOptions o) {
  if (o & kCTLineBoundsUseGlyphPathBounds) { CGRect r = CTLineGetImageBounds(l, NULL); return CGRectIsNull(r) ? CGRectZero : r; }
  SIMCTLine *x = L(l);
  const CGFloat lead = o & kCTLineBoundsExcludeTypographicLeading ? 0 : x->_leading;
  return CGRectMake(0, -x->_descent - lead, x->_width, x->_ascent + x->_descent + lead);
}
static SIMCTLine *Join(SIMCTLine *like, NSArray *parts, NSIndexSet *tokens) {
  SIMCTLine *l = [SIMCTLine new];
  NSMutableArray *runs = [NSMutableArray new];
  double x = 0;
  for (NSUInteger i = 0; i < parts.count; i++) {
    SIMCTLine *p = parts[i];
    for (SIMCTRun *r in p->_runs) [runs addObject:[r movedBy:x token:[tokens containsIndex:i]]];
    x += p->_width;
  }
  l->_range = like->_range; l->_rtl = like->_rtl; l->_runs = runs;
  Measure(l);
  return l;
}
// Width of each character of `range`; a group that shares glyphs has it all on its first.
static double *CharacterWidths(SIMCTLine *l) {
  double *w = calloc(l->_range.length + 1, sizeof *w);
  for (SIMCTRun *r in l->_runs) if (!r->_token) for (CFIndex i = 0; i < r->_count; i++) w[r->_index[i] - l->_range.location] += r->_advances[i].width;
  return w;
}
static uint8_t *BreakFlags(NSString *s, CFRange r) {
  unichar *chars = malloc((r.length + 1) * sizeof *chars);
  uint8_t *flags = calloc(r.length + 1, 1);
  [s getCharacters:chars range:NSMakeRange(r.location, r.length)];
  sr_text_break_flags(chars, (int32_t)r.length, flags);
  free(chars);
  flags[r.length] = SR_BREAK_BEFORE_LINE | SR_BREAK_BEFORE_CHARACTER;
  return flags;
}
CTLineRef CTLineCreateTruncatedLine(CTLineRef line, double width, CTLineTruncationType type, CTLineRef token) {
  SIMCTLine *l = L(line), *t = token ? L(token) : nil;
  if (l->_width - l->_trailing <= width + 1e-6 || !l->_text) return TAKE(CTLineRef, l);
  const double room = width - (t ? t->_width : 0);
  if (room < 0) return NULL;
  const CFIndex n = l->_range.length;
  double *w = CharacterWidths(l);
  uint8_t *f = BreakFlags(l->_text.string, l->_range);
  CFIndex head = 0, tail = n;
  double used = 0, wait = 0;
  // Whole characters, as long as they fit; for the middle, one from each end in turn.
  if (type != kCTLineTruncationStart) {
    const double most = type == kCTLineTruncationMiddle ? room / 2 : room;
    for (CFIndex i = 0; i < n; i++) { wait += w[i]; if (used + wait > most + 1e-6) break; if (f[i + 1] & SR_BREAK_BEFORE_CHARACTER) { head = i + 1; used += wait; wait = 0; } }
  }
  if (type != kCTLineTruncationEnd) {
    wait = 0;
    for (CFIndex i = n - 1; i >= head; i--) { wait += w[i]; if (used + wait > room + 1e-6) break; if (f[i] & SR_BREAK_BEFORE_CHARACTER) { tail = i; used += wait; wait = 0; } }
  }
  free(w); free(f);
  NSMutableArray *parts = [NSMutableArray new];
  NSMutableIndexSet *tokens = [NSMutableIndexSet new];
  if (head) [parts addObject:MakeLine(l->_text, CFRangeMake(l->_range.location, head))];
  if (t) { [tokens addIndex:parts.count]; [parts addObject:t]; }
  if (tail < n) [parts addObject:MakeLine(l->_text, CFRangeMake(l->_range.location + tail, n - tail))];
  if (l->_rtl) {
    NSMutableIndexSet *turned = [NSMutableIndexSet new];
    if (tokens.count) [turned addIndex:parts.count - 1 - tokens.firstIndex];
    return TAKE(CTLineRef, Join(l, parts.reverseObjectEnumerator.allObjects, turned));
  }
  return TAKE(CTLineRef, Join(l, parts, tokens));
}
CTLineRef CTLineCreateJustifiedLine(CTLineRef line, CGFloat factor, double width) {
  SIMCTLine *l = L(line);
  const double extra = (width - (l->_width - l->_trailing)) * MIN(MAX(factor, 0), 1);
  if (!l->_text || extra <= 0) return TAKE(CTLineRef, l);
  NSString *s = l->_text.string;
  CFIndex end = l->_range.location + l->_range.length, gaps = 0;
  while (end > l->_range.location && IsSpace([s characterAtIndex:end - 1])) end--;
  for (SIMCTRun *r in l->_runs) for (CFIndex i = 0; i < r->_count; i++) gaps += r->_index[i] < end && IsSpace([s characterAtIndex:r->_index[i]]);
  if (!gaps) return NULL;
  SIMCTLine *j = Join(l, @[ l ], nil);
  double x = 0;
  for (SIMCTRun *r in j->_runs) for (CFIndex i = 0; i < r->_count; i++) {
    r->_at[i].x += x;
    if (r->_index[i] < end && IsSpace([s characterAtIndex:r->_index[i]])) { x += extra / gaps; r->_advances[i].width += extra / gaps; }
  }
  Measure(j);
  j->_trailing = l->_trailing;
  return TAKE(CTLineRef, j);
}

// The groups of characters that share glyphs, from left to right.
typedef struct { CFIndex start, end; double left, right; BOOL rtl; } Cluster;
static Cluster *Clusters(SIMCTLine *l, CFIndex *count) {
  Cluster *c = malloc((CTLineGetGlyphCount((__bridge CTLineRef)l) + 1) * sizeof *c);
  CFIndex n = 0;
  double x = 0;
  for (SIMCTRun *r in l->_runs) {
    const CFIndex first = n;
    for (CFIndex i = 0; i < r->_count; i++) {
      const double wide = r->_advances[i].width;
      if (r->_token) { x += wide; continue; }
      if (n > first && c[n - 1].start == r->_index[i]) c[n - 1].right += wide;
      else c[n++] = (Cluster){r->_index[i], 0, x, x + wide, r->_rtl};
      x += wide;
    }
    for (CFIndex i = first; i < n; i++) {
      if (r->_rtl) c[i].end = i > first ? c[i - 1].start : r->_range.location + r->_range.length;
      else c[i].end = i + 1 < n ? c[i + 1].start : r->_range.location + r->_range.length;
    }
  }
  *count = n;
  return c;
}
CFIndex CTLineGetStringIndexForPosition(CTLineRef line, CGPoint p) {
  SIMCTLine *l = L(line);
  CFIndex n;
  Cluster *c = Clusters(l, &n);
  CFIndex found = l->_range.length || n ? l->_range.location : kCFNotFound;
  for (CFIndex i = 0; i < n; i++) {
    if (p.x >= c[i].right && i + 1 < n) continue;
    const BOOL left = p.x < (c[i].left + c[i].right) / 2;
    // Several characters in one glyph, such as "fi", share its width. Those of an emoji don't.
    CFIndex units = c[i].end - c[i].start;
    if (units > 1 && l->_text && p.x > c[i].left && p.x < c[i].right) {
      uint8_t *f = BreakFlags(l->_text.string, CFRangeMake(c[i].start, units));
      CFIndex parts = 0, at = 0;
      for (CFIndex k = 0; k < units; k++) parts += (f[k] & SR_BREAK_BEFORE_CHARACTER) != 0;
      double share = (p.x - c[i].left) / (c[i].right - c[i].left);
      CFIndex want = lround((c[i].rtl ? 1 - share : share) * parts);
      while (at < units && (want || !(f[at] & SR_BREAK_BEFORE_CHARACTER))) { if (f[at] & SR_BREAK_BEFORE_CHARACTER) want--; at++; }
      free(f);
      found = c[i].start + at;
    } else found = left != c[i].rtl ? c[i].start : c[i].end;
    break;
  }
  free(c);
  return found;
}
CGFloat CTLineGetOffsetForStringIndex(CTLineRef line, CFIndex at, CGFloat *second) {
  SIMCTLine *l = L(line);
  CFIndex n;
  Cluster *c = Clusters(l, &n);
  double leading = NAN, trailing = NAN;  // the edge where the character begins, and where the one before it ends
  for (CFIndex i = 0; i < n; i++) {
    const double from = c[i].rtl ? c[i].right : c[i].left, to = c[i].rtl ? c[i].left : c[i].right;
    if (c[i].end == at) trailing = to;
    if (at < c[i].start || at >= c[i].end) continue;
    leading = from;
    if (at > c[i].start && l->_text) {
      uint8_t *f = BreakFlags(l->_text.string, CFRangeMake(c[i].start, c[i].end - c[i].start));
      double parts = 0, before = 0;
      for (CFIndex k = 0; k < c[i].end - c[i].start; k++) if (f[k] & SR_BREAK_BEFORE_CHARACTER) { parts++; if (c[i].start + k < at) before++; }
      if (f[at - c[i].start] & SR_BREAK_BEFORE_CHARACTER) leading = from + (to - from) * before / parts;
      free(f);
    }
  }
  free(c);
  if (isnan(leading)) leading = !isnan(trailing) ? trailing : at <= l->_range.location ? (l->_rtl ? l->_width : 0) : l->_rtl ? 0 : l->_width;
  if (second) *second = isnan(trailing) ? leading : trailing;
  return leading;
}
void CTLineEnumerateCaretOffsets(CTLineRef line, void (^block)(double, CFIndex, bool, bool *)) {
  CFIndex n;
  Cluster *c = Clusters(L(line), &n);
  bool stop = false;
  for (CFIndex i = 0; i < n && !stop; i++) {
    block(c[i].left, c[i].start, !c[i].rtl, &stop);
    if (!stop) block(c[i].right, c[i].start, c[i].rtl, &stop);
  }
  free(c);
}

#pragma mark Typesetters
// Shapes one paragraph at a time, when it is asked about.
@interface SIMCTTypesetter : NSObject {
 @package
  NSAttributedString *_text;
  SIMCTLine *_whole;  // the last paragraph asked about
  double *_widths;
  uint8_t *_flags;
}
@end
@implementation SIMCTTypesetter
- (void)dealloc { free(_widths); free(_flags); }
- (void)paragraphAt:(CFIndex)i {
  @synchronized(self) {
    if (_whole && i >= _whole->_range.location && i < _whole->_range.location + _whole->_range.length) return;
    NSString *s = _text.string;
    NSUInteger a = i, z = i, n = s.length;
    while (a && !IsNewline([s characterAtIndex:a - 1])) a--;
    while (z < n && !IsNewline([s characterAtIndex:z])) z++;
    if (z < n) z += [s characterAtIndex:z] == '\r' && z + 1 < n && [s characterAtIndex:z + 1] == '\n' ? 2 : 1;
    free(_widths); free(_flags);
    _whole = MakeLine(_text, CFRangeMake(a, z - a));
    _widths = CharacterWidths(_whole);
    _flags = BreakFlags(s, _whole->_range);
  }
}
- (CFIndex)breakFrom:(CFIndex)start width:(double)width words:(BOOL)words {
  if (start < 0 || start >= (CFIndex)_text.length) return 0;
  @synchronized(self) {
    [self paragraphAt:start];
    NSString *s = _text.string;
    const CFIndex base = _whole->_range.location, n = _whole->_range.length;
    CFIndex from = start - base, word = 0, character = 0;
    double used = 0;
    for (CFIndex i = from; i < n; i++) {
      if (i > from && (_flags[i] & SR_BREAK_BEFORE_CHARACTER)) character = i;
      if (i > from && (_flags[i] & SR_BREAK_BEFORE_LINE)) word = i;
      used += _widths[i];
      // Spaces may hang over the end.
      if (used <= width + 1e-6 || IsSpace([s characterAtIndex:base + i])) continue;
      if (words && word) return word - from;
      if (character) return character - from;
      do i++; while (!(_flags[i] & SR_BREAK_BEFORE_CHARACTER));  // at least one goes on each line
      while (i < n && IsSpace([s characterAtIndex:base + i])) i++;
      return i - from;
    }
    return n - from;
  }
}
- (SIMCTLine *)line:(CFRange)r {
  r = Within(r, (CFIndex)_text.length);
  @synchronized(self) {
    if (_whole && _whole->_range.location == r.location && _whole->_range.length == r.length) return _whole;
  }
  return MakeLine(_text, r);
}
@end
#define T(t) ((__bridge SIMCTTypesetter *)(void *)(t))
CTTypesetterRef CTTypesetterCreateWithAttributedString(CFAttributedStringRef s) {
  SIMCTTypesetter *t = [SIMCTTypesetter new];
  t->_text = [(__bridge NSAttributedString *)(void *)s copy];
  return TAKE(CTTypesetterRef, t);
}
CTTypesetterRef CTTypesetterCreateWithAttributedStringAndOptions(CFAttributedStringRef s, CFDictionaryRef o) { return CTTypesetterCreateWithAttributedString(s); }
CTLineRef CTTypesetterCreateLineWithOffset(CTTypesetterRef t, CFRange r, double offset) { return TAKE(CTLineRef, [T(t) line:r]); }
CTLineRef CTTypesetterCreateLine(CTTypesetterRef t, CFRange r) { return CTTypesetterCreateLineWithOffset(t, r, 0); }
CFIndex CTTypesetterSuggestLineBreakWithOffset(CTTypesetterRef t, CFIndex i, double w, double o) { return [T(t) breakFrom:i width:w words:YES]; }
CFIndex CTTypesetterSuggestLineBreak(CTTypesetterRef t, CFIndex i, double w) { return CTTypesetterSuggestLineBreakWithOffset(t, i, w, 0); }
CFIndex CTTypesetterSuggestClusterBreakWithOffset(CTTypesetterRef t, CFIndex i, double w, double o) { return [T(t) breakFrom:i width:w words:NO]; }
CFIndex CTTypesetterSuggestClusterBreak(CTTypesetterRef t, CFIndex i, double w) { return CTTypesetterSuggestClusterBreakWithOffset(t, i, w, 0); }

#pragma mark Frames
@interface SIMCTFrame : NSObject {
 @package
  id _path;
  NSDictionary *_attributes;
  CFRange _range, _visible;
  NSMutableArray *_lines;
  NSMutableData *_origins;  // from the lower left corner of the path's box
  CGSize _used;
}
@end
@implementation SIMCTFrame
@end
#define FR(f) ((__bridge SIMCTFrame *)(void *)(f))
static SIMCTFrame *Fill(SIMCTTypesetter *t, CFRange range, CGSize box) {
  SIMCTFrame *f = [SIMCTFrame new];
  f->_lines = [NSMutableArray new];
  f->_origins = [NSMutableData new];
  f->_range = range = Within(range, (CFIndex)t->_text.length);
  NSString *s = t->_text.string;
  const CFIndex end = range.location + range.length;
  double y = 0, used = 0, widest = 0;
  CFIndex i = range.location;
  while (i < end) {
    NSParagraphStyle *p = [t->_text attribute:NSParagraphStyleAttributeName atIndex:i effectiveRange:NULL] ?: [NSParagraphStyle defaultParagraphStyle];
    const BOOL first = i == 0 || IsNewline([s characterAtIndex:i - 1]);
    const double indent = first ? p.firstLineHeadIndent : p.headIndent;
    const double right = p.tailIndent > 0 ? p.tailIndent : box.width + p.tailIndent, room = MAX(right - indent, 0);
    const BOOL one = p.lineBreakMode >= NSLineBreakByClipping;
    CFIndex n = [t breakFrom:i width:one ? INFINITY : room words:p.lineBreakMode != NSLineBreakByCharWrapping];
    n = MIN(n, end - i);
    SIMCTLine *l = [t line:CFRangeMake(i, n)];
    if (p.lineBreakMode > NSLineBreakByClipping && l->_width - l->_trailing > room) {
      SIMCTLine *dots = MakeLine([[NSAttributedString alloc] initWithString:@"\u2026" attributes:[t->_text attributesAtIndex:i effectiveRange:NULL]], CFRangeMake(0, 1));
      const CTLineTruncationType how = p.lineBreakMode == NSLineBreakByTruncatingHead ? kCTLineTruncationStart : p.lineBreakMode == NSLineBreakByTruncatingMiddle ? kCTLineTruncationMiddle : kCTLineTruncationEnd;
      l = (__bridge_transfer SIMCTLine *)(void *)CTLineCreateTruncatedLine((__bridge CTLineRef)l, room, how, (__bridge CTLineRef)dots) ?: l;
    }
    double up = l->_ascent, tall = l->_ascent + l->_descent;
    if (p.lineHeightMultiple > 0) { up += tall * (p.lineHeightMultiple - 1); tall *= p.lineHeightMultiple; }
    if (p.minimumLineHeight > tall) { up += p.minimumLineHeight - tall; tall = p.minimumLineHeight; }
    if (p.maximumLineHeight > 0 && p.maximumLineHeight < tall) { up += p.maximumLineHeight - tall; tall = p.maximumLineHeight; }
    const double top = y + (first && f->_lines.count ? p.paragraphSpacingBefore : 0);
    if (top + tall > box.height + 1e-6) break;
    const BOOL last = i + n >= (CFIndex)s.length || IsNewline([s characterAtIndex:i + n - 1]);
    NSTextAlignment align = p.alignment == NSTextAlignmentNatural || (p.alignment == NSTextAlignmentJustified && last) ? (l->_rtl ? NSTextAlignmentRight : NSTextAlignmentLeft) : p.alignment;
    if (align == NSTextAlignmentJustified && isfinite(room)) l = (__bridge_transfer SIMCTLine *)(void *)CTLineCreateJustifiedLine((__bridge CTLineRef)l, 1, room) ?: l;
    double x = indent;
    if (isfinite(room)) x += CTLineGetPenOffsetForFlush((__bridge CTLineRef)l, align == NSTextAlignmentRight ? 1 : align == NSTextAlignmentCenter ? 0.5 : 0, room);
    CGPoint at = CGPointMake(x, top + up);
    [f->_origins appendBytes:&at length:sizeof at];
    [f->_lines addObject:l];
    widest = MAX(widest, indent + l->_width - l->_trailing);
    used = top + tall;
    y = used + l->_leading + MAX(0, p.lineSpacing) + (last ? p.paragraphSpacing : 0);
    i += n;
  }
  f->_visible = CFRangeMake(range.location, i - range.location);
  f->_used = CGSizeMake(widest, used);
  return f;
}
CTFramesetterRef CTFramesetterCreateWithTypesetter(CTTypesetterRef t) { return TAKE(CTFramesetterRef, T(t)); }
CTFramesetterRef CTFramesetterCreateWithAttributedString(CFAttributedStringRef s) { return (CTFramesetterRef)(void *)CTTypesetterCreateWithAttributedString(s); }
CTTypesetterRef CTFramesetterGetTypesetter(CTFramesetterRef f) { return (CTTypesetterRef)(void *)f; }
CTFrameRef CTFramesetterCreateFrame(CTFramesetterRef s, CFRange r, CGPathRef path, CFDictionaryRef a) {
  const CGRect box = CGPathGetBoundingBox(path);
  SIMCTFrame *f = Fill(T(s), r, CGRectIsNull(box) ? CGSizeZero : box.size);
  f->_path = (__bridge id)(void *)path; f->_attributes = (__bridge NSDictionary *)a;
  CGPoint *o = f->_origins.mutableBytes;
  for (NSUInteger i = 0; i < f->_lines.count; i++) o[i].y = box.size.height - o[i].y;
  return TAKE(CTFrameRef, f);
}
CGSize CTFramesetterSuggestFrameSizeWithConstraints(CTFramesetterRef s, CFRange r, CFDictionaryRef a, CGSize box, CFRange *fit) {
  // 0 and the largest numbers mean no limit.
  if (!(box.width > 0) || box.width > 1e7) box.width = INFINITY;
  if (!(box.height > 0) || box.height > 1e7) box.height = INFINITY;
  SIMCTFrame *f = Fill(T(s), r, box);
  if (fit) *fit = f->_visible;
  return f->_used;
}
CFRange CTFrameGetStringRange(CTFrameRef f) { return FR(f)->_range; }
CFRange CTFrameGetVisibleStringRange(CTFrameRef f) { return FR(f)->_visible; }
CGPathRef CTFrameGetPath(CTFrameRef f) { return (__bridge CGPathRef)FR(f)->_path; }
CFDictionaryRef CTFrameGetFrameAttributes(CTFrameRef f) { return (__bridge CFDictionaryRef)FR(f)->_attributes; }
CFArrayRef CTFrameGetLines(CTFrameRef f) { return (__bridge CFArrayRef)FR(f)->_lines; }
void CTFrameGetLineOrigins(CTFrameRef f, CFRange r, CGPoint *out) {
  CFRange w = Within(r, (CFIndex)FR(f)->_lines.count);
  memcpy(out, (const CGPoint *)FR(f)->_origins.bytes + w.location, w.length * sizeof *out);
}
void CTFrameDraw(CTFrameRef f, CGContextRef c) {
  const CGPoint base = CGPathGetBoundingBox(CTFrameGetPath(f)).origin, *o = FR(f)->_origins.bytes;
  NSUInteger i = 0;
  for (SIMCTLine *l in FR(f)->_lines) {
    CGContextSetTextPosition(c, base.x + o[i].x, base.y + o[i].y);
    CTLineDraw((__bridge CTLineRef)l, c);
    i++;
  }
}

CTFontRef CTFontCreateForString(CTFontRef f, CFStringRef s, CFRange r) {
  NSString *part = [(__bridge NSString *)s substringWithRange:NSMakeRange(r.location, r.length)];
  if (part.length) {
    SIMCTLine *l = MakeLine([[NSAttributedString alloc] initWithString:part attributes:@{NSFontAttributeName : F(f)}], CFRangeMake(0, (CFIndex)part.length));
    for (SIMCTRun *x in l->_runs) if (x->_range.location == 0) return TAKE(CTFontRef, x->_font);
  }
  return TAKE(CTFontRef, F(f));
}
