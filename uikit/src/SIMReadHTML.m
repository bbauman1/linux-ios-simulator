// HTML to attributed strings: the tags and the CSS that text needs. There is no layout, so tables become lines and nothing floats.
// Sizes and margins are the ones a browser starts with, at the 12 points that iOS uses here.
#import "SIMDocuments.h"

@interface SIMHTMLStyle : NSObject <NSCopying> {
 @public
  NSArray<NSString *> *_families;
  CGFloat _size, _shift, _kern, _lineHeight, _indent, _firstIndent;
  BOOL _lineTimes;  // the line height is a multiple
  NSInteger _weight;
  BOOL _italic, _under, _strike, _pre, _hidden, _upper, _lower;
  NSTextAlignment _align;
  BOOL _rtl;
  UIColor *_color, *_back;
  id _link;
}
@end
@implementation SIMHTMLStyle
- (instancetype)init {
  if ((self = [super init])) { _families = @[ @"Times New Roman" ]; _size = 12; _weight = 400; _align = NSTextAlignmentNatural; _color = [UIColor colorWithRed:0 green:0 blue:0 alpha:1]; }
  return self;
}
- (id)copyWithZone:(NSZone *)z {
  SIMHTMLStyle *s = [SIMHTMLStyle new];
  s->_families = _families; s->_size = _size; s->_shift = _shift; s->_kern = _kern; s->_lineHeight = _lineHeight; s->_lineTimes = _lineTimes; s->_indent = _indent; s->_firstIndent = _firstIndent; s->_weight = _weight;
  s->_italic = _italic; s->_under = _under; s->_strike = _strike; s->_pre = _pre; s->_hidden = _hidden; s->_upper = _upper; s->_lower = _lower; s->_align = _align; s->_rtl = _rtl;
  s->_color = _color; s->_back = _back; s->_link = _link;
  return s;
}
@end
@interface SIMHTMLElement : NSObject {
 @public
  NSString *_tag, *_ident;
  NSSet<NSString *> *_classes;
  SIMHTMLStyle *_style;
  CGFloat _below;
  BOOL _block;
  NSInteger _number;  // of the next item in a list
}
@end
@implementation SIMHTMLElement
@end
@interface SIMCSSRule : NSObject {
 @public
  NSArray<NSArray *> *_parts;  // from outside in: tag, id, classes
  NSInteger _weight;
  NSArray<NSArray<NSString *> *> *_values;
}
@end
@implementation SIMCSSRule
@end

static NSString *Trim(NSString *s) { return [s stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet]; }
static NSSet *Set(NSString *words) { return [NSSet setWithArray:[words componentsSeparatedByString:@" "]]; }
static NSDictionary *Colors(void) {
  static NSDictionary *d;
  if (!d) {
    NSMutableDictionary *m = [NSMutableDictionary new];
    for (NSString *p in [@"black 000000 white ffffff red ff0000 green 008000 blue 0000ff yellow ffff00 orange ffa500 purple 800080 gray 808080 grey 808080 silver c0c0c0 maroon 800000 navy 000080 teal 008080 olive 808000 lime 00ff00 aqua 00ffff cyan 00ffff fuchsia ff00ff magenta ff00ff pink ffc0cb brown a52a2a gold ffd700 indigo 4b0082 violet ee82ee crimson dc143c coral ff7f50 salmon fa8072 tomato ff6347 khaki f0e68c orchid da70d6 plum dda0dd tan d2b48c beige f5f5dc ivory fffff0 lavender e6e6fa turquoise 40e0d0 darkblue 00008b darkgreen 006400 darkred 8b0000 darkgray a9a9a9 darkgrey a9a9a9 dimgray 696969 dimgrey 696969 lightgray d3d3d3 lightgrey d3d3d3 lightblue add8e6 lightgreen 90ee90 skyblue 87ceeb steelblue 4682b4 royalblue 4169e1 dodgerblue 1e90ff slategray 708090 hotpink ff69b4 deeppink ff1493 firebrick b22222 chocolate d2691e whitesmoke f5f5f5 forestgreen 228b22 seagreen 2e8b57 darkorange ff8c00" componentsSeparatedByString:@" "]) m[@(m.count)] = p;
    NSMutableDictionary *out = [NSMutableDictionary new];
    for (NSUInteger i = 0; i + 1 < m.count; i += 2) out[m[@(i)]] = m[@(i + 1)];
    d = out;
  }
  return d;
}
static UIColor *Color(NSString *v) {
  v = Trim(v).lowercaseString;
  if ([v isEqual:@"transparent"]) return UIColor.clearColor;
  NSString *hex = Colors()[v] ?: [v hasPrefix:@"#"] ? [v substringFromIndex:1] : nil;
  if (hex) {
    if (hex.length == 3 || hex.length == 4) {
      NSMutableString *w = [NSMutableString new];
      for (NSUInteger i = 0; i < hex.length; i++) [w appendFormat:@"%C%C", [hex characterAtIndex:i], [hex characterAtIndex:i]];
      hex = w;
    }
    if (hex.length != 6 && hex.length != 8) return nil;
    unsigned long long n = strtoull(hex.UTF8String, NULL, 16);
    double a = 1;
    if (hex.length == 8) { a = (n & 255) / 255.0; n >>= 8; }
    return [UIColor colorWithRed:((n >> 16) & 255) / 255.0 green:((n >> 8) & 255) / 255.0 blue:(n & 255) / 255.0 alpha:a];
  }
  NSRange open = [v rangeOfString:@"("], close = [v rangeOfString:@")"];
  if (!open.length || !close.length || close.location < open.location) return nil;
  NSString *f = [v substringToIndex:open.location];
  NSMutableArray<NSString *> *n = [NSMutableArray new];
  for (NSString *p in [[v substringWithRange:NSMakeRange(open.location + 1, close.location - open.location - 1)] componentsSeparatedByCharactersInSet:[NSCharacterSet characterSetWithCharactersInString:@", /"]]) if (p.length) [n addObject:p];
  if (n.count < 3) return nil;
  double a = n.count > 3 ? n[3].doubleValue / ([n[3] hasSuffix:@"%"] ? 100 : 1) : 1, c[3];
  if ([f hasPrefix:@"rgb"]) { for (int i = 0; i < 3; i++) c[i] = n[i].doubleValue / ([n[i] hasSuffix:@"%"] ? 100 : 255); return [UIColor colorWithRed:c[0] green:c[1] blue:c[2] alpha:a]; }
  if ([f hasPrefix:@"hsl"]) {
    double h = fmod(fmod(n[0].doubleValue, 360) + 360, 360) / 30, s = n[1].doubleValue / 100, l = n[2].doubleValue / 100, k[3] = {0, 8, 4};
    for (int i = 0; i < 3; i++) { double q = fmod(k[i] + h, 12); c[i] = l - s * MIN(l, 1 - l) * MAX(-1, MIN(MIN(q - 3, 9 - q), 1)); }
    return [UIColor colorWithRed:c[0] green:c[1] blue:c[2] alpha:a];
  }
  return nil;
}
// A CSS length in points, one for each pixel. NAN if it isn't one.
static CGFloat Length(NSString *v, CGFloat em) {
  v = Trim(v).lowercaseString;
  double n; char unit[8] = "";
  if (sscanf(v.UTF8String, "%lf%7s", &n, unit) < 1) return NAN;
  if (!strcmp(unit, "px") || !unit[0]) return n;
  if (!strcmp(unit, "pt")) return n * 4 / 3;
  if (!strcmp(unit, "em")) return n * em;
  if (!strcmp(unit, "rem")) return n * 12;
  if (!strcmp(unit, "%")) return n * em / 100;
  return NAN;
}
static CGFloat FontSize(NSString *v, CGFloat em) {
  NSDictionary *named = @{@"xx-small" : @(6.75), @"x-small" : @(7.5), @"small" : @(9.75), @"medium" : @12, @"large" : @(13.5), @"x-large" : @18, @"xx-large" : @24};
  NSString *l = Trim(v).lowercaseString;
  if (named[l]) return [named[l] doubleValue];
  if ([l isEqual:@"smaller"]) return em / 1.2;
  if ([l isEqual:@"larger"]) return em * 1.2;
  return Length(l, em);
}
static NSArray<NSString *> *Families(NSString *v) {
  NSMutableArray *a = [NSMutableArray new];
  for (NSString *f in [v componentsSeparatedByString:@","]) { NSString *n = [Trim(f) stringByTrimmingCharactersInSet:[NSCharacterSet characterSetWithCharactersInString:@"\"' "]]; if (n.length) [a addObject:n]; }
  return a;
}
static NSArray<NSArray<NSString *> *> *Declarations(NSString *css) {
  NSMutableArray *a = [NSMutableArray new];
  for (NSString *d in [css componentsSeparatedByString:@";"]) {
    NSRange c = [d rangeOfString:@":"];
    if (c.length) [a addObject:@[ Trim([d substringToIndex:c.location]).lowercaseString, Trim([[d substringFromIndex:c.location + 1] stringByReplacingOccurrencesOfString:@"!important" withString:@""]) ]];
  }
  return a;
}
static NSString *Entity(NSString *n) {
  static NSDictionary *d;
  if (!d) d = @{@"amp" : @"&", @"lt" : @"<", @"gt" : @">", @"quot" : @"\"", @"apos" : @"'", @"nbsp" : @"\u00A0", @"copy" : @"©", @"reg" : @"®", @"trade" : @"™", @"hellip" : @"…", @"mdash" : @"—", @"ndash" : @"–",
    @"lsquo" : @"‘", @"rsquo" : @"’", @"sbquo" : @"‚", @"ldquo" : @"“", @"rdquo" : @"”", @"bdquo" : @"„", @"laquo" : @"«", @"raquo" : @"»", @"lsaquo" : @"‹", @"rsaquo" : @"›", @"bull" : @"•", @"middot" : @"·", @"deg" : @"°", @"plusmn" : @"±",
    @"times" : @"×", @"divide" : @"÷", @"frac12" : @"½", @"frac14" : @"¼", @"frac34" : @"¾", @"sup1" : @"¹", @"sup2" : @"²", @"sup3" : @"³", @"euro" : @"€", @"pound" : @"£", @"yen" : @"¥", @"cent" : @"¢", @"sect" : @"§", @"para" : @"¶",
    @"larr" : @"←", @"rarr" : @"→", @"uarr" : @"↑", @"darr" : @"↓", @"harr" : @"↔", @"infin" : @"∞", @"ne" : @"≠", @"le" : @"≤", @"ge" : @"≥", @"asymp" : @"≈", @"minus" : @"−", @"micro" : @"µ", @"iexcl" : @"¡", @"iquest" : @"¿", @"szlig" : @"ß",
    @"agrave" : @"à", @"aacute" : @"á", @"acirc" : @"â", @"atilde" : @"ã", @"auml" : @"ä", @"aring" : @"å", @"aelig" : @"æ", @"ccedil" : @"ç", @"egrave" : @"è", @"eacute" : @"é", @"ecirc" : @"ê", @"euml" : @"ë", @"igrave" : @"ì", @"iacute" : @"í",
    @"icirc" : @"î", @"iuml" : @"ï", @"ntilde" : @"ñ", @"ograve" : @"ò", @"oacute" : @"ó", @"ocirc" : @"ô", @"otilde" : @"õ", @"ouml" : @"ö", @"oslash" : @"ø", @"ugrave" : @"ù", @"uacute" : @"ú", @"ucirc" : @"û", @"uuml" : @"ü", @"yacute" : @"ý",
    @"Agrave" : @"À", @"Aacute" : @"Á", @"Auml" : @"Ä", @"Aring" : @"Å", @"AElig" : @"Æ", @"Ccedil" : @"Ç", @"Egrave" : @"È", @"Eacute" : @"É", @"Ntilde" : @"Ñ", @"Oacute" : @"Ó", @"Ouml" : @"Ö", @"Oslash" : @"Ø", @"Uuml" : @"Ü", @"oelig" : @"œ",
    @"ensp" : @"\u2002", @"emsp" : @"\u2003", @"thinsp" : @"\u2009", @"zwnj" : @"\u200C", @"zwj" : @"\u200D", @"shy" : @"\u00AD", @"hearts" : @"♥", @"check" : @"✓"};
  if ([n hasPrefix:@"#"] && n.length > 1) {
    BOOL hex = [n characterAtIndex:1] == 'x' || [n characterAtIndex:1] == 'X';
    uint32_t c = (uint32_t)strtoul([n substringFromIndex:hex ? 2 : 1].UTF8String, NULL, hex ? 16 : 10);
    if (!c || c > 0x10FFFF || (c >= 0xD800 && c < 0xE000)) c = 0xFFFD;
    return [[NSString alloc] initWithBytes:&c length:4 encoding:NSUTF32LittleEndianStringEncoding];
  }
  return d[n];
}
static NSString *Unescape(NSString *s) {
  if (![s containsString:@"&"]) return s;
  NSMutableString *o = [NSMutableString new];
  NSUInteger i = 0, n = s.length;
  while (i < n) {
    NSRange a = [s rangeOfString:@"&" options:0 range:NSMakeRange(i, n - i)];
    if (!a.length) { [o appendString:[s substringFromIndex:i]]; break; }
    [o appendString:[s substringWithRange:NSMakeRange(i, a.location - i)]];
    NSUInteger e = a.location + 1;
    while (e < n && e - a.location < 12 && (isalnum([s characterAtIndex:e]) || [s characterAtIndex:e] == '#')) e++;
    NSString *t = Entity([s substringWithRange:NSMakeRange(a.location + 1, e - a.location - 1)]);
    [o appendString:t ?: @"&"];
    i = !t ? a.location + 1 : e < n && [s characterAtIndex:e] == ';' ? e + 1 : e;
  }
  return o;
}

@interface SIMHTMLReader : NSObject {
 @public
  NSURL *_base;
  NSMutableAttributedString *_out;
  NSMutableArray<SIMHTMLElement *> *_open;
  NSMutableArray<SIMCSSRule *> *_rules;
  BOOL _space;             // white space that shows only if something follows on the line
  NSUInteger _line;        // where the current paragraph starts
  CGFloat _above, _below;  // margins before the next paragraph, and after the last one
  NSString *_marker;       // of a list item, shown before its first text
}
@end
@implementation SIMHTMLReader
- (SIMHTMLStyle *)style { return _open.lastObject->_style; }
- (NSDictionary *)attributes:(SIMHTMLStyle *)s {
  NSMutableParagraphStyle *p = [NSMutableParagraphStyle new];
  p.alignment = s->_align;
  p.baseWritingDirection = s->_rtl ? NSWritingDirectionRightToLeft : NSWritingDirectionNatural;
  p.headIndent = p.firstLineHeadIndent = s->_indent;
  p.paragraphSpacingBefore = MAX(0, _above - _below);
  if (s->_lineHeight > 0) { if (s->_lineTimes) p.minimumLineHeight = p.maximumLineHeight = s->_lineHeight * s->_size; else p.minimumLineHeight = p.maximumLineHeight = s->_lineHeight; }
  if (s->_firstIndent) p.firstLineHeadIndent += s->_firstIndent;
  if (_marker || (_line < _out.length && [_out attribute:@"SIMListItem" atIndex:_line effectiveRange:NULL])) {
    p.firstLineHeadIndent = 0;
    p.tabStops = @[ [[NSTextTab alloc] initWithTextAlignment:NSTextAlignmentLeft location:s->_indent - 25 options:@{}], [[NSTextTab alloc] initWithTextAlignment:NSTextAlignmentNatural location:s->_indent options:@{}] ];
  }
  NSMutableDictionary *a = [NSMutableDictionary dictionaryWithDictionary:@{
    NSFontAttributeName : SIMDocumentFont(s->_families, s->_size, s->_weight, s->_italic), NSForegroundColorAttributeName : s->_color, NSParagraphStyleAttributeName : p, NSKernAttributeName : @(s->_kern),
  }];
  if (s->_back) a[NSBackgroundColorAttributeName] = s->_back;
  if (s->_under) a[NSUnderlineStyleAttributeName] = @(NSUnderlineStyleSingle);
  if (s->_strike) a[NSStrikethroughStyleAttributeName] = @(NSUnderlineStyleSingle);
  if (s->_shift) a[NSBaselineOffsetAttributeName] = @(s->_shift);
  if (s->_link) a[NSLinkAttributeName] = s->_link;
  return a;
}
- (void)put:(NSString *)t {
  SIMHTMLStyle *s = [self style];
  if (_marker) {
    SIMHTMLStyle *plain = [s copy];
    plain->_link = nil; plain->_under = plain->_strike = NO; plain->_back = nil; plain->_shift = 0;
    NSMutableDictionary *a = [[self attributes:plain] mutableCopy];
    a[@"SIMListItem"] = @YES;
    NSString *m = _marker;
    [_out appendAttributedString:[[NSAttributedString alloc] initWithString:[NSString stringWithFormat:@"\t%@\t", m] attributes:a]];
    _marker = nil;
  }
  [_out appendAttributedString:[[NSAttributedString alloc] initWithString:t attributes:[self attributes:s]]];
}
- (BOOL)empty { return _out.length == _line; }
- (void)text:(NSString *)t {
  SIMHTMLStyle *s = [self style];
  if (s->_hidden) return;
  if (s->_upper) t = t.uppercaseString;
  if (s->_lower) t = t.lowercaseString;
  if (s->_pre) {
    t = [t stringByReplacingOccurrencesOfString:@"\r\n" withString:@"\n"];
    if (_space && t.length && ![self empty]) [self put:@" "];
    _space = NO;
    if (t.length) [self put:[t stringByReplacingOccurrencesOfString:@"\n" withString:@"\u2028"]];
    return;
  }
  NSMutableString *o = [NSMutableString new];
  for (NSUInteger i = 0; i < t.length; i++) {
    unichar c = [t characterAtIndex:i];
    if (c == ' ' || c == '\n' || c == '\t' || c == '\r' || c == '\f') { _space = YES; continue; }
    if (_space && (o.length || (![self empty] && [_out.string characterAtIndex:_out.length - 1] != 0x2028))) [o appendString:@" "];
    _space = NO;
    [o appendFormat:@"%C", c];
  }
  if (o.length) [self put:o];
}
// Ends the paragraph, if there is anything in it.
- (void)endLine {
  _space = NO;
  if (_marker) [self put:@""];
  if ([self empty]) return;
  NSDictionary *a = [_out attributesAtIndex:_out.length - 1 effectiveRange:NULL];
  NSMutableDictionary *m = [a mutableCopy];
  [m removeObjectForKey:NSLinkAttributeName]; [m removeObjectForKey:NSAttachmentAttributeName];
  [_out appendAttributedString:[[NSAttributedString alloc] initWithString:@"\n" attributes:m]];
  // A paragraph has one style: the one it began with.
  id p = [_out attribute:NSParagraphStyleAttributeName atIndex:_line effectiveRange:NULL];
  if (p) [_out addAttribute:NSParagraphStyleAttributeName value:p range:NSMakeRange(_line, _out.length - _line)];
  _line = _out.length;
  _above = _below = 0;
}
- (void)addBelow:(CGFloat)v {
  if (v <= _below || !_line || _out.length != _line) return;
  _below = v;
  NSRange r = [_out.string paragraphRangeForRange:NSMakeRange(_line - 1, 0)];
  NSMutableParagraphStyle *p = [[_out attribute:NSParagraphStyleAttributeName atIndex:r.location effectiveRange:NULL] mutableCopy];
  p.paragraphSpacing = v;
  [_out addAttribute:NSParagraphStyleAttributeName value:p range:r];
}
#pragma mark CSS
- (void)addRules:(NSString *)css {
  css = [css stringByReplacingOccurrencesOfString:@"(?s)/\\*.*?\\*/|<!--|-->" withString:@"" options:NSRegularExpressionSearch range:NSMakeRange(0, css.length)];
  NSUInteger i = 0, n = css.length;
  while (i < n) {
    NSRange o = [css rangeOfString:@"{" options:0 range:NSMakeRange(i, n - i)];
    if (!o.length) break;
    NSString *head = Trim([css substringWithRange:NSMakeRange(i, o.location - i)]);
    NSUInteger e = o.location + 1, depth = 1;
    while (e < n && depth) { unichar c = [css characterAtIndex:e++]; if (c == '{') depth++; if (c == '}') depth--; }
    NSString *body = [css substringWithRange:NSMakeRange(o.location + 1, e - o.location - (depth ? 1 : 2))];
    i = e;
    if ([head hasPrefix:@"@"]) continue;  // fonts, and rules for some screens only
    NSArray *values = Declarations(body);
    for (NSString *one in [head componentsSeparatedByString:@","]) {
      if ([one rangeOfCharacterFromSet:[NSCharacterSet characterSetWithCharactersInString:@":[+~"]].length) continue;
      SIMCSSRule *r = [SIMCSSRule new];
      NSMutableArray *parts = [NSMutableArray new];
      for (NSString *w in [[one stringByReplacingOccurrencesOfString:@">" withString:@" "] componentsSeparatedByCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet]) {
        if (!w.length) continue;
        NSMutableArray *classes = [NSMutableArray new];
        NSString *tag = @"", *ident = @"";
        NSUInteger k = 0;
        while (k < w.length) {
          unichar lead = [w characterAtIndex:k];
          NSUInteger b = lead == '.' || lead == '#' ? k + 1 : k, z = b;
          while (z < w.length && [w characterAtIndex:z] != '.' && [w characterAtIndex:z] != '#') z++;
          NSString *name = [w substringWithRange:NSMakeRange(b, z - b)];
          if (lead == '.') { [classes addObject:name]; r->_weight += 100; } else if (lead == '#') { ident = name; r->_weight += 10000; } else if (![name isEqual:@"*"]) { tag = name.lowercaseString; r->_weight++; }
          k = MAX(z, k + 1);
        }
        [parts addObject:@[ tag, ident, [NSSet setWithArray:classes] ]];
      }
      if (!parts.count) continue;
      r->_parts = parts; r->_values = values;
      NSUInteger at = _rules.count;
      while (at > 0 && _rules[at - 1]->_weight > r->_weight) at--;  // the most exact last, so that it wins
      [_rules insertObject:r atIndex:at];
    }
  }
}
static BOOL Fits(NSArray *p, SIMHTMLElement *e) { return (![p[0] length] || [p[0] isEqual:e->_tag]) && (![p[1] length] || [p[1] isEqual:e->_ident]) && [p[2] isSubsetOfSet:e->_classes ?: [NSSet set]]; }
- (BOOL)rule:(SIMCSSRule *)r fits:(SIMHTMLElement *)e {
  NSInteger p = (NSInteger)r->_parts.count - 1;
  if (!Fits(r->_parts[p], e)) return NO;
  p--;
  for (NSInteger i = (NSInteger)_open.count - 1; i >= 0 && p >= 0; i--) if (Fits(r->_parts[p], _open[i])) p--;
  return p < 0;
}
- (void)apply:(NSArray *)values to:(SIMHTMLElement *)e above:(CGFloat *)above parent:(SIMHTMLStyle *)up {
  SIMHTMLStyle *s = e->_style;
  for (NSArray<NSString *> *d in values) {
    NSString *k = d[0], *v = d[1], *l = v.lowercaseString;
    if ([k isEqual:@"color"]) s->_color = Color(v) ?: s->_color;
    else if ([k isEqual:@"background-color"] || [k isEqual:@"background"]) { UIColor *c = Color(v) ?: Color([v componentsSeparatedByString:@" "].firstObject); if (c) s->_back = c == UIColor.clearColor ? nil : c; }
    else if ([k isEqual:@"font-family"]) { NSArray *f = Families(v); if (f.count) s->_families = f; }
    else if ([k isEqual:@"font-size"]) { CGFloat z = FontSize(v, up->_size); if (z > 0) s->_size = z; }
    else if ([k isEqual:@"font-weight"]) s->_weight = [l isEqual:@"bold"] ? 700 : [l isEqual:@"normal"] ? 400 : [l isEqual:@"bolder"] ? MAX(700, up->_weight) : [l isEqual:@"lighter"] ? 300 : v.integerValue ?: s->_weight;
    else if ([k isEqual:@"font-style"]) s->_italic = [l isEqual:@"italic"] || [l hasPrefix:@"oblique"];
    else if ([k isEqual:@"font"]) {
      NSRange size = [v rangeOfString:@"[0-9.]+(px|pt|em|rem|%)(/[0-9.a-z%]+)?" options:NSRegularExpressionSearch];
      if (!size.length) continue;
      NSString *head = [l substringToIndex:size.location];
      NSArray<NSString *> *z = [[v substringWithRange:size] componentsSeparatedByString:@"/"];
      s->_size = FontSize(z[0], up->_size);
      s->_italic = [head containsString:@"italic"];
      NSRange w = [head rangeOfString:@"[1-9]00" options:NSRegularExpressionSearch];
      s->_weight = [head containsString:@"bold"] ? 700 : w.length ? [head substringWithRange:w].integerValue : 400;
      NSArray *f = Families([v substringFromIndex:NSMaxRange(size)]);
      if (f.count) s->_families = f;
      if (z.count > 1) [self apply:@[ @[ @"line-height", z[1] ] ] to:e above:above parent:up];
    }
    else if ([k isEqual:@"text-align"]) s->_align = [l isEqual:@"center"] ? NSTextAlignmentCenter : [l isEqual:@"right"] || [l isEqual:@"end"] ? NSTextAlignmentRight : [l isEqual:@"justify"] ? NSTextAlignmentJustified : NSTextAlignmentLeft;
    else if ([k hasPrefix:@"text-decoration"]) { if ([l containsString:@"none"]) s->_under = s->_strike = NO; if ([l containsString:@"underline"]) s->_under = YES; if ([l containsString:@"line-through"]) s->_strike = YES; }
    else if ([k isEqual:@"text-transform"]) { s->_upper = [l isEqual:@"uppercase"]; s->_lower = [l isEqual:@"lowercase"]; }
    else if ([k isEqual:@"text-indent"]) { CGFloat z = Length(v, s->_size); if (!isnan(z)) s->_firstIndent = z; }
    else if ([k isEqual:@"letter-spacing"]) { CGFloat z = Length(v, s->_size); s->_kern = isnan(z) ? 0 : z; }
    else if ([k isEqual:@"line-height"]) {
      BOOL bare = [v rangeOfString:@"^[0-9.]+$" options:NSRegularExpressionSearch].length > 0;
      CGFloat z = bare ? v.doubleValue : Length(v, s->_size);
      s->_lineHeight = isnan(z) ? 0 : z; s->_lineTimes = bare;
    }
    else if ([k isEqual:@"white-space"]) s->_pre = [l hasPrefix:@"pre"];
    else if ([k isEqual:@"direction"]) s->_rtl = [l isEqual:@"rtl"];
    else if ([k isEqual:@"display"]) { if ([l isEqual:@"none"]) s->_hidden = YES; else e->_block = ![l hasPrefix:@"inline"]; }
    else if ([k isEqual:@"visibility"]) s->_hidden = s->_hidden || [l isEqual:@"hidden"];
    else if ([k isEqual:@"vertical-align"]) { if ([l isEqual:@"super"]) s->_shift = up->_size / 3; else if ([l isEqual:@"sub"]) s->_shift = -up->_size / 5; else if ([l isEqual:@"baseline"]) s->_shift = 0; }
    else if ([k isEqual:@"margin-top"]) { CGFloat z = Length(v, s->_size); if (!isnan(z)) *above = z; }
    else if ([k isEqual:@"margin-bottom"]) { CGFloat z = Length(v, s->_size); if (!isnan(z)) e->_below = z; }
    else if ([k isEqual:@"margin-left"] || [k isEqual:@"padding-left"]) { CGFloat z = Length(v, s->_size); if (!isnan(z) && e->_block) s->_indent = up->_indent + MAX(0, z); }
    else if ([k isEqual:@"margin"]) {
      NSMutableArray *w = [NSMutableArray new];
      for (NSString *p in [v componentsSeparatedByCharactersInSet:NSCharacterSet.whitespaceCharacterSet]) if (p.length) [w addObject:p];
      if (!w.count) continue;
      CGFloat t = Length(w[0], s->_size), b = Length(w[w.count > 2 ? 2 : 0], s->_size), side = Length(w[w.count > 3 ? 3 : w.count > 1 ? 1 : 0], s->_size);
      if (!isnan(t)) *above = t;
      if (!isnan(b)) e->_below = b;
      if (!isnan(side) && e->_block) s->_indent = up->_indent + MAX(0, side);
    }
  }
}
#pragma mark Tags
- (void)start:(NSString *)tag with:(NSDictionary<NSString *, NSString *> *)a {
  static NSSet *blocks, *closesP;
  if (!blocks) {
    blocks = Set(@"p div h1 h2 h3 h4 h5 h6 ul ol li dl dt dd blockquote pre center table tr td th caption section article header footer nav main aside figure figcaption address form fieldset hr details summary");
    closesP = Set(@"p div h1 h2 h3 h4 h5 h6 ul ol dl blockquote pre center table section article header footer nav main aside figure hr form");
  }
  SIMHTMLStyle *up = [self style];
  if ([tag isEqual:@"br"]) {
    if (up->_hidden) return;
    _space = NO;
    [self put:@"\u2028"];
    return;
  }
  if ([tag isEqual:@"img"]) { [self image:a]; return; }
  if ([closesP containsObject:tag]) for (NSInteger i = (NSInteger)_open.count - 1; i > 0; i--) { NSString *t = _open[i]->_tag; if ([t isEqual:@"p"]) { [self end:@"p"]; break; } if ([blocks containsObject:t]) break; }
  if ([tag isEqual:@"li"]) for (NSInteger i = (NSInteger)_open.count - 1; i > 0; i--) { NSString *t = _open[i]->_tag; if ([t isEqual:@"li"]) { [self end:@"li"]; break; } if ([t isEqual:@"ul"] || [t isEqual:@"ol"]) break; }
  if ([tag isEqual:@"td"] || [tag isEqual:@"th"] || [tag isEqual:@"tr"]) for (NSInteger i = (NSInteger)_open.count - 1; i > 0; i--) { NSString *t = _open[i]->_tag; if ([t isEqual:@"td"] || [t isEqual:@"th"] || ([tag isEqual:@"tr"] && [t isEqual:@"tr"])) { [self end:t]; if (![tag isEqual:@"tr"]) break; } if ([t isEqual:@"table"]) break; }
  up = [self style];
  SIMHTMLElement *e = [SIMHTMLElement new];
  e->_tag = tag; e->_ident = a[@"id"]; e->_block = [blocks containsObject:tag];
  if (a[@"class"]) e->_classes = [NSSet setWithArray:[a[@"class"] componentsSeparatedByCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet]];
  SIMHTMLStyle *s = e->_style = [up copy];
  CGFloat above = 0;
  unichar c0 = [tag characterAtIndex:0];
  if ([tag isEqual:@"p"] || [tag isEqual:@"dl"]) above = e->_below = s->_size;
  else if (tag.length == 2 && c0 == 'h' && isdigit([tag characterAtIndex:1])) {
    static const CGFloat size[] = {2, 1.5, 1.17, 1, 0.83, 0.67}, gap[] = {0.67, 0.83, 1, 1.33, 1.67, 2.33};
    int n = MAX(1, MIN(6, [tag characterAtIndex:1] - '0')) - 1;
    s->_size = up->_size * size[n]; s->_weight = 700; above = e->_below = s->_size * gap[n];
  } else if ([tag isEqual:@"b"] || [tag isEqual:@"strong"] || [tag isEqual:@"th"] || [tag isEqual:@"dt"]) { if (![tag isEqual:@"dt"]) s->_weight = 700; }
  else if ([Set(@"i em cite var dfn address") containsObject:tag]) s->_italic = YES;
  else if ([tag isEqual:@"u"] || [tag isEqual:@"ins"]) s->_under = YES;
  else if ([Set(@"s strike del") containsObject:tag]) s->_strike = YES;
  else if ([Set(@"code kbd samp tt pre") containsObject:tag]) { s->_families = @[ @"Courier" ]; s->_size = up->_size * 0.8125; if ([tag isEqual:@"pre"]) { s->_pre = YES; above = e->_below = s->_size; } }
  else if ([tag isEqual:@"small"]) s->_size = up->_size / 1.2;
  else if ([tag isEqual:@"big"]) s->_size = up->_size * 1.2;
  else if ([tag isEqual:@"mark"]) { s->_back = Color(@"yellow"); s->_color = Color(@"black"); }
  else if ([tag isEqual:@"sup"] || [tag isEqual:@"sub"]) { s->_shift = [tag isEqual:@"sup"] ? up->_size / 3 : -up->_size / 5; s->_size = up->_size / 1.2; }
  else if ([tag isEqual:@"center"]) s->_align = NSTextAlignmentCenter;
  else if ([tag isEqual:@"blockquote"] || [tag isEqual:@"figure"]) { s->_indent += 40; above = e->_below = s->_size; }
  else if ([tag isEqual:@"dd"]) s->_indent += 40;
  else if ([tag isEqual:@"ul"] || [tag isEqual:@"ol"]) {
    BOOL nested = NO;
    for (SIMHTMLElement *o in _open) nested |= [o->_tag isEqual:@"ul"] || [o->_tag isEqual:@"ol"];
    s->_indent += 36; e->_number = [a[@"start"] integerValue] ?: 1;
    if (!nested) above = e->_below = s->_size;
  }
  else if ([tag isEqual:@"a"] && a[@"href"]) {
    NSString *to = Trim(a[@"href"]);
    NSURL *u = [NSURL URLWithString:to relativeToURL:_base] ?: [NSURL URLWithString:[to stringByAddingPercentEncodingWithAllowedCharacters:NSCharacterSet.URLFragmentAllowedCharacterSet]];
    s->_link = u.absoluteURL ?: (id)to; s->_color = [UIColor colorWithRed:0 green:0 blue:238 / 255.0 alpha:1]; s->_under = YES;
  }
  else if ([tag isEqual:@"font"]) {
    if (a[@"color"]) s->_color = Color(a[@"color"]) ?: s->_color;
    if (a[@"face"]) s->_families = Families(a[@"face"]);
    static const CGFloat sizes[] = {7.5, 9.75, 12, 13.5, 18, 24, 36};
    if (a[@"size"]) { NSInteger n = a[@"size"].integerValue; if ([a[@"size"] hasPrefix:@"+"] || n < 0) n += 3; s->_size = sizes[MAX(1, MIN(7, n)) - 1]; }
  }
  if (a[@"align"]) [self apply:@[ @[ @"text-align", a[@"align"] ] ] to:e above:&above parent:up];
  if (a[@"dir"]) s->_rtl = [a[@"dir"].lowercaseString isEqual:@"rtl"];
  if (a[@"hidden"]) s->_hidden = YES;
  for (SIMCSSRule *r in _rules) if ([self rule:r fits:e]) [self apply:r->_values to:e above:&above parent:up];
  if (a[@"style"]) [self apply:Declarations(a[@"style"]) to:e above:&above parent:up];
  if (e->_block && !s->_hidden) {
    [self endLine];
    _above = MAX(_above, above);
    if ([tag isEqual:@"li"]) {
      SIMHTMLElement *list = nil;
      int depth = 0;
      for (SIMHTMLElement *o in _open) if ([o->_tag isEqual:@"ul"] || [o->_tag isEqual:@"ol"]) { list = o; depth++; }
      if (list && a[@"value"]) list->_number = a[@"value"].integerValue;
      _marker = list && [list->_tag isEqual:@"ol"] ? [NSString stringWithFormat:@"%ld.", (long)list->_number++] : depth <= 1 ? @"•" : depth == 2 ? @"◦" : @"▪";
    }
  }
  if ([tag isEqual:@"hr"]) return;
  [_open addObject:e];
}
- (void)end:(NSString *)tag {
  NSInteger at = -1;
  for (NSInteger i = (NSInteger)_open.count - 1; i > 0; i--) if ([_open[i]->_tag isEqual:tag]) { at = i; break; }
  if (at < 0) return;
  while ((NSInteger)_open.count > at) {
    SIMHTMLElement *e = _open.lastObject;
    if (e->_block && !e->_style->_hidden) { [self endLine]; [self addBelow:e->_below]; }
    [_open removeLastObject];
  }
}
- (void)image:(NSDictionary<NSString *, NSString *> *)a {
  if ([self style]->_hidden) return;
  NSString *src = a[@"src"];
  NSData *d = nil;
  if ([src hasPrefix:@"data:"]) { NSRange c = [src rangeOfString:@";base64,"]; if (c.length) d = [[NSData alloc] initWithBase64EncodedString:[src substringFromIndex:NSMaxRange(c)] options:NSDataBase64DecodingIgnoreUnknownCharacters]; }
  else { NSURL *u = [NSURL URLWithString:src ?: @"" relativeToURL:_base]; if (u.isFileURL) d = [NSData dataWithContentsOfURL:u]; }  // pictures on the web aren't fetched
  UIImage *i = d ? [UIImage imageWithData:d] : nil;
  if (!i) { if (a[@"alt"].length) [self text:a[@"alt"]]; return; }
  if (_space && ![self empty]) [self put:@" "];
  _space = NO;
  NSTextAttachment *t = [NSTextAttachment new];
  t.image = i;
  CGFloat w = a[@"width"].doubleValue, h = a[@"height"].doubleValue;
  if (w > 0 || h > 0) { if (w <= 0) w = h * i.size.width / i.size.height; if (h <= 0) h = w * i.size.height / i.size.width; t.bounds = CGRectMake(0, 0, w, h); }
  [self put:@"\uFFFC"];
  [_out addAttribute:NSAttachmentAttributeName value:t range:NSMakeRange(_out.length - 1, 1)];
}
static NSDictionary *Attributes(NSString *s) {
  NSMutableDictionary *d = [NSMutableDictionary new];
  NSUInteger i = 0, n = s.length;
  while (i < n) {
    while (i < n && (isspace([s characterAtIndex:i]) || [s characterAtIndex:i] == '/')) i++;
    NSUInteger b = i;
    while (i < n && !isspace([s characterAtIndex:i]) && [s characterAtIndex:i] != '=' && [s characterAtIndex:i] != '/') i++;
    if (i == b) { i++; continue; }
    NSString *k = [s substringWithRange:NSMakeRange(b, i - b)].lowercaseString, *v = @"";
    while (i < n && isspace([s characterAtIndex:i])) i++;
    if (i < n && [s characterAtIndex:i] == '=') {
      i++;
      while (i < n && isspace([s characterAtIndex:i])) i++;
      unichar q = i < n ? [s characterAtIndex:i] : 0;
      b = q == '"' || q == '\'' ? ++i : i;
      if (q == '"' || q == '\'') { while (i < n && [s characterAtIndex:i] != q) i++; } else while (i < n && !isspace([s characterAtIndex:i])) i++;
      v = Unescape([s substringWithRange:NSMakeRange(b, i - b)]);
      if (q == '"' || q == '\'') i++;
    }
    if (!d[k]) d[k] = v;
  }
  return d;
}
- (void)read:(NSString *)s {
  NSSet *raw = Set(@"style script title textarea noscript template"), *none = Set(@"meta link input base source wbr area col embed param track html head");
  NSUInteger i = 0, n = s.length;
  while (i < n) {
    NSRange lt = [s rangeOfString:@"<" options:0 range:NSMakeRange(i, n - i)];
    NSUInteger to = lt.length ? lt.location : n;
    if (to > i) [self text:Unescape([s substringWithRange:NSMakeRange(i, to - i)])];
    if (!lt.length) break;
    unichar c = to + 1 < n ? [s characterAtIndex:to + 1] : 0;
    if (c == '!' && to + 3 < n && [[s substringWithRange:NSMakeRange(to, 4)] isEqual:@"<!--"]) {
      NSRange e = [s rangeOfString:@"-->" options:0 range:NSMakeRange(to + 4, n - to - 4)];
      i = e.length ? NSMaxRange(e) : n;
      continue;
    }
    if (!isalpha(c) && c != '/' && c != '!' && c != '?') { [self text:@"<"]; i = to + 1; continue; }
    NSUInteger e = to + 1;
    unichar q = 0;
    for (; e < n; e++) { unichar x = [s characterAtIndex:e]; if (q) { if (x == q) q = 0; } else if ((x == '"' || x == '\'') && [s characterAtIndex:e - 1] == '=') q = x; else if (x == '>') break; }
    NSString *in = [s substringWithRange:NSMakeRange(to + 1, e - to - 1)];
    i = MIN(e + 1, n);
    if (c == '!' || c == '?') continue;
    BOOL close = c == '/';
    if (close) in = [in substringFromIndex:1];
    NSUInteger k = 0;
    while (k < in.length && !isspace([in characterAtIndex:k]) && [in characterAtIndex:k] != '/') k++;
    NSString *tag = [in substringToIndex:k].lowercaseString;
    if (!tag.length || [none containsObject:tag]) continue;
    if (close) { if ([tag isEqual:@"br"]) [self start:@"br" with:@{}]; else if ([tag isEqual:@"p"] || ![tag isEqual:@"body"]) [self end:tag]; continue; }
    if ([raw containsObject:tag]) {
      NSRange f = [s rangeOfString:[@"</" stringByAppendingString:tag] options:NSCaseInsensitiveSearch range:NSMakeRange(i, n - i)];
      NSUInteger end = f.length ? f.location : n;
      if ([tag isEqual:@"style"]) [self addRules:[s substringWithRange:NSMakeRange(i, end - i)]];
      NSRange g = [s rangeOfString:@">" options:0 range:NSMakeRange(end, n - end)];
      i = g.length ? NSMaxRange(g) : n;
      continue;
    }
    [self start:tag with:Attributes([in substringFromIndex:k])];
  }
  // What was left open is closed. Text that isn't in a block has no line end.
  while (_open.count > 1) [self end:_open.lastObject->_tag];
  if (_line < _out.length) { id p = [_out attribute:NSParagraphStyleAttributeName atIndex:_line effectiveRange:NULL]; if (p) [_out addAttribute:NSParagraphStyleAttributeName value:p range:NSMakeRange(_line, _out.length - _line)]; }
  [_out removeAttribute:@"SIMListItem" range:NSMakeRange(0, _out.length)];
}
@end
NSAttributedString *SIMReadHTML(NSString *text, NSURL *base) {
  if (!text) return nil;
  SIMHTMLReader *r = [SIMHTMLReader new];
  r->_base = base; r->_out = [NSMutableAttributedString new]; r->_rules = [NSMutableArray new];
  SIMHTMLElement *root = [SIMHTMLElement new];
  root->_tag = @"html"; root->_style = [SIMHTMLStyle new];
  r->_open = [NSMutableArray arrayWithObject:root];
  // Rules may stand after the text they are for.
  [r read:text];
  if (r->_rules.count) {
    SIMHTMLReader *again = [SIMHTMLReader new];
    again->_base = base; again->_out = [NSMutableAttributedString new]; again->_rules = [NSMutableArray new];
    NSArray *rules = r->_rules;
    [again->_rules addObjectsFromArray:rules];
    root = [SIMHTMLElement new]; root->_tag = @"html"; root->_style = [SIMHTMLStyle new];
    for (SIMCSSRule *c in rules) { CGFloat above = 0; if (c->_parts.count == 1 && [@[ @"html", @"body", @"" ] containsObject:c->_parts[0][0]] && ![c->_parts[0][1] length] && ![c->_parts[0][2] count] && c->_weight <= 1) [again apply:c->_values to:root above:&above parent:[SIMHTMLStyle new]]; }
    root->_style->_indent = 0;
    again->_open = [NSMutableArray arrayWithObject:root];
    NSString *bare = [text stringByReplacingOccurrencesOfString:@"(?is)<style.*?</style>" withString:@"" options:NSRegularExpressionSearch range:NSMakeRange(0, text.length)];
    [again read:bare];
    r = again;
  }
  return r->_out;
}
