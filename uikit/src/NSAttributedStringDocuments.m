#import "SIMDocuments.h"
#import "UIKitPrivate.h"
#define TYPE(n, v) NSAttributedStringDocumentType const n = v
#define KEY(n, v) NSAttributedStringDocumentAttributeKey const n = v
TYPE(NSPlainTextDocumentType, @"NSPlainText"); TYPE(NSRTFTextDocumentType, @"NSRTF"); TYPE(NSRTFDTextDocumentType, @"NSRTFD"); TYPE(NSHTMLTextDocumentType, @"NSHTML");
KEY(NSDocumentTypeDocumentAttribute, @"DocumentType"); KEY(NSCharacterEncodingDocumentAttribute, @"CharacterEncoding"); KEY(NSDefaultAttributesDocumentAttribute, @"DefaultAttributes");
KEY(NSPaperSizeDocumentAttribute, @"PaperSize"); KEY(NSPaperMarginDocumentAttribute, @"PaperMargin"); KEY(NSViewSizeDocumentAttribute, @"ViewSize"); KEY(NSViewZoomDocumentAttribute, @"ViewZoom");
KEY(NSViewModeDocumentAttribute, @"ViewMode"); KEY(NSReadOnlyDocumentAttribute, @"ReadOnly"); KEY(NSBackgroundColorDocumentAttribute, @"BackgroundColor");
KEY(NSHyphenationFactorDocumentAttribute, @"HyphenationFactor"); KEY(NSDefaultTabIntervalDocumentAttribute, @"DefaultTabInterval");
NSAttributedStringDocumentReadingOptionKey const NSDocumentTypeDocumentOption = @"DocumentType", NSDefaultAttributesDocumentOption = @"DefaultAttributes", NSCharacterEncodingDocumentOption = @"CharacterEncoding";

NSInteger SIMWeightOf(UIFont *f) {
  double w = [[f.fontDescriptor objectForKey:UIFontDescriptorTraitsAttribute][UIFontWeightTrait] doubleValue];
  static const double at[] = {-0.8, -0.6, -0.4, 0, 0.23, 0.3, 0.4, 0.56, 0.62};
  int best = 3;
  for (int i = 0; i < 9; i++) if (fabs(at[i] - w) < fabs(at[best] - w)) best = i;
  return (best + 1) * 100;
}
static UIFontWeight Weight(NSInteger css) {
  static const double at[] = {-0.8, -0.6, -0.4, 0, 0.23, 0.3, 0.4, 0.56, 0.62};
  return at[MAX(0, MIN(8, css / 100 - 1))];
}
UIFont *SIMDocumentFont(NSArray<NSString *> *families, CGFloat size, NSInteger weight, BOOL italic) {
  UIFont *f = nil;
  size = MAX(size, 1);
  for (NSString *n in families) {
    NSString *l = n.lowercaseString;
    if ([l hasPrefix:@"-apple-system"] || [l isEqual:@"system-ui"] || [l isEqual:@"blinkmacsystemfont"] || [l hasPrefix:@".sfui"] || [l hasPrefix:@".applesystemui"] || [l hasPrefix:@"ui-sans"]) { f = [UIFont systemFontOfSize:size weight:Weight(weight)]; break; }
    f = [UIFont fontWithName:n size:size];
    if (f) break;
    BOOL mono = [l containsString:@"mono"] || [l hasPrefix:@"courier"] || [l hasPrefix:@"menlo"], serif = [l isEqual:@"serif"] || [l isEqual:@"ui-serif"] || [l hasPrefix:@"times"] || [l hasPrefix:@"georgia"];
    if (mono || serif || [l isEqual:@"sans-serif"] || [l hasPrefix:@"helvetica"] || [l hasPrefix:@"arial"]) {
      UIFont *plain = [UIFont systemFontOfSize:size];
      UIFontDescriptor *d = mono ? [plain.fontDescriptor fontDescriptorWithDesign:UIFontDescriptorSystemDesignMonospaced] : serif ? [plain.fontDescriptor fontDescriptorWithDesign:UIFontDescriptorSystemDesignSerif] : nil;
      f = d ? [UIFont fontWithDescriptor:d size:size] : plain;
      break;
    }
  }
  if (!f) f = [UIFont systemFontOfSize:size];
  if (weight != SIMWeightOf(f) && (weight >= 600 || SIMWeightOf(f) >= 600 || weight != 400))
    f = [UIFont fontWithDescriptor:[f.fontDescriptor fontDescriptorByAddingAttributes:@{UIFontDescriptorTraitsAttribute : @{UIFontWeightTrait : @(Weight(weight))}}] size:size];
  if (italic) {
    UIFontDescriptor *d = [f.fontDescriptor fontDescriptorWithSymbolicTraits:f.fontDescriptor.symbolicTraits | UIFontDescriptorTraitItalic];
    if (d) f = [UIFont fontWithDescriptor:d size:size];
  }
  return f;
}

static BOOL Fail(NSError **e, NSInteger code) { if (e) *e = [NSError errorWithDomain:NSCocoaErrorDomain code:code userInfo:nil]; return NO; }
static NSString *Decode(NSData *d, NSStringEncoding e) { return [[NSString alloc] initWithData:d encoding:e] ?: [[NSString alloc] initWithData:d encoding:NSWindowsCP1252StringEncoding] ?: [[NSString alloc] initWithData:d encoding:NSISOLatin1StringEncoding]; }
static NSAttributedString *Read(NSData *data, NSURL *base, NSDictionary *options, NSDictionary **attributes, NSError **error) {
  if (!data) { Fail(error, 260); return nil; }
  const unsigned char *b = data.bytes;
  NSString *type = options[NSDocumentTypeDocumentOption];
  NSMutableDictionary *found = [NSMutableDictionary new];
  BOOL marked = data.length >= 3 && b[0] == 0xEF && b[1] == 0xBB && b[2] == 0xBF, wide = data.length >= 2 && ((b[0] == 0xFF && b[1] == 0xFE) || (b[0] == 0xFE && b[1] == 0xFF));
  NSUInteger skip = marked ? 3 : 0, look = MIN(data.length - skip, (NSUInteger)1024);
  NSString *start = [[[[NSString alloc] initWithBytes:b + skip length:wide ? look & ~(NSUInteger)1 : look encoding:wide ? NSUTF16StringEncoding : NSISOLatin1StringEncoding] stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet] lowercaseString];
  if (!type) type = [start hasPrefix:@"{\\rtf"] ? NSRTFTextDocumentType : [start hasPrefix:@"<!doctype html"] || [start hasPrefix:@"<html"] || [start hasPrefix:@"<head"] || [start hasPrefix:@"<body"] ? NSHTMLTextDocumentType : NSPlainTextDocumentType;
  NSStringEncoding enc = [options[NSCharacterEncodingDocumentOption] unsignedIntegerValue];
  if (wide) enc = NSUTF16StringEncoding;
  if (marked) { enc = NSUTF8StringEncoding; data = [data subdataWithRange:NSMakeRange(3, data.length - 3)]; }
  NSAttributedString *s = nil;
  if ([type isEqual:NSRTFTextDocumentType]) {
    if (![start hasPrefix:@"{\\rtf"]) { Fail(error, 259); return nil; }
    s = SIMReadRTF(data, found);
  } else if ([type isEqual:NSHTMLTextDocumentType]) {
    if (!enc) enc = [start rangeOfString:@"charset=[\"']?utf-?8" options:NSRegularExpressionSearch].length ? NSUTF8StringEncoding : NSWindowsCP1252StringEncoding;
    s = SIMReadHTML(Decode(data, enc), base);
  } else if ([type isEqual:NSPlainTextDocumentType]) {
    if (!enc) enc = NSUTF8StringEncoding;
    NSString *text = Decode(data, enc);
    s = text ? [[NSAttributedString alloc] initWithString:text attributes:options[NSDefaultAttributesDocumentOption] ?: @{NSFontAttributeName : SIMDocumentFont(@[ @"Helvetica" ], 12, 400, NO)}] : nil;
  }
  if (!s) { Fail(error, 259); return nil; }
  if (options[NSDefaultAttributesDocumentOption] && s.length) {
    NSMutableAttributedString *m = [s mutableCopy];
    NSDictionary *plain = options[NSDefaultAttributesDocumentOption];
    [s enumerateAttributesInRange:NSMakeRange(0, s.length) options:0 usingBlock:^(NSDictionary *a, NSRange r, BOOL *stop) {
      for (NSString *k in plain) if (!a[k]) [m addAttribute:k value:plain[k] range:r];
    }];
    s = m;
  }
  if (attributes) {
    found[NSDocumentTypeDocumentAttribute] = type;
    if (enc) found[NSCharacterEncodingDocumentAttribute] = @(enc);
    *attributes = found;
  }
  return s;
}
@implementation NSAttributedString (NSAttributedStringDocumentFormats)
- (instancetype)initWithData:(NSData *)d options:(NSDictionary *)o documentAttributes:(NSDictionary<NSAttributedStringDocumentAttributeKey, id> **)a error:(NSError **)e {
  NSAttributedString *s = Read(d, nil, o, a, e);
  return s ? [self initWithAttributedString:s] : nil;
}
- (instancetype)initWithURL:(NSURL *)u options:(NSDictionary *)o documentAttributes:(NSDictionary<NSAttributedStringDocumentAttributeKey, id> **)a error:(NSError **)e {
  NSData *d = [NSData dataWithContentsOfURL:u];
  if (!d) Fail(e, 260);
  NSAttributedString *s = d ? Read(d, u, o, a, e) : nil;
  return s ? [self initWithAttributedString:s] : nil;
}
- (NSData *)dataFromRange:(NSRange)r documentAttributes:(NSDictionary *)a error:(NSError **)e {
  if (NSMaxRange(r) > self.length) [NSException raise:NSRangeException format:@"dataFromRange: %@ is out of bounds", NSStringFromRange(r)];
  NSAttributedString *s = [self attributedSubstringFromRange:r];
  NSString *type = a[NSDocumentTypeDocumentAttribute];
  NSStringEncoding enc = [a[NSCharacterEncodingDocumentAttribute] unsignedIntegerValue] ?: NSUTF8StringEncoding;
  if ([type isEqual:NSRTFTextDocumentType]) return [SIMWriteRTF(s) dataUsingEncoding:NSASCIIStringEncoding allowLossyConversion:YES];
  if ([type isEqual:NSHTMLTextDocumentType]) return [SIMWriteHTML(s) dataUsingEncoding:NSUTF8StringEncoding];
  if ([type isEqual:NSPlainTextDocumentType]) return [s.string dataUsingEncoding:enc];
  Fail(e, 66062);
  return nil;
}
@end
@implementation NSMutableAttributedString (NSMutableAttributedStringDocumentFormats)
- (BOOL)readFromData:(NSData *)d options:(NSDictionary *)o documentAttributes:(NSDictionary<NSAttributedStringDocumentAttributeKey, id> **)a error:(NSError **)e {
  NSAttributedString *s = Read(d, nil, o, a, e);
  if (s) [self setAttributedString:s];
  return s != nil;
}
- (BOOL)readFromURL:(NSURL *)u options:(NSDictionary *)o documentAttributes:(NSDictionary<NSAttributedStringDocumentAttributeKey, id> **)a error:(NSError **)e {
  NSAttributedString *s = Read([NSData dataWithContentsOfURL:u], u, o, a, e);
  if (s) [self setAttributedString:s];
  return s != nil;
}
@end
