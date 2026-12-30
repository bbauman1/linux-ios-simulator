// Attributed strings to HTML and RTF, with what the readers beside this file understand.
#import "SIMDocuments.h"

static void Parts(UIColor *c, int out[3], CGFloat *alpha) {
  CGFloat r = 0, g = 0, b = 0, a = 1;
  [c getRed:&r green:&g blue:&b alpha:&a];
  out[0] = (int)round(MAX(0, MIN(1, r)) * 255); out[1] = (int)round(MAX(0, MIN(1, g)) * 255); out[2] = (int)round(MAX(0, MIN(1, b)) * 255);
  if (alpha) *alpha = a;
}
static BOOL Italic(UIFont *f) { return (f.fontDescriptor.symbolicTraits & UIFontDescriptorTraitItalic) != 0; }
static BOOL On(id v) { return [v respondsToSelector:@selector(integerValue)] && [v integerValue] != 0; }
static NSString *Address(id link) { return [link isKindOfClass:NSURL.class] ? [link absoluteString] : [link description]; }
static NSString *Family(UIFont *f) { NSString *n = f.familyName; return [n isEqual:[UIFont systemFontOfSize:12].familyName] ? @".AppleSystemUIFont" : n; }
static UIFont *Plain(void) { return SIMDocumentFont(@[ @"Helvetica" ], 12, 400, NO); }

static NSString *Escape(NSString *s) {
  for (NSArray *p in @[ @[ @"&", @"&amp;" ], @[ @"<", @"&lt;" ], @[ @">", @"&gt;" ], @[ @"\"", @"&quot;" ], @[ @"\u2028", @"<br>" ], @[ @"\u00A0", @"&nbsp;" ], @[ @"\uFFFC", @"" ] ]) s = [s stringByReplacingOccurrencesOfString:p[0] withString:p[1]];
  return s;
}
static NSString *CSSColor(UIColor *c) {
  int p[3]; CGFloat a;
  Parts(c, p, &a);
  return a < 1 ? [NSString stringWithFormat:@"rgba(%d, %d, %d, %g)", p[0], p[1], p[2], round(a * 1000) / 1000] : [NSString stringWithFormat:@"#%02x%02x%02x", p[0], p[1], p[2]];
}
NSString *SIMWriteHTML(NSAttributedString *s) {
  NSMutableString *body = [NSMutableString new], *head = [NSMutableString new];
  NSMutableDictionary<NSString *, NSString *> *known = [NSMutableDictionary new];
  __block int paragraphs = 0, spans = 0;
  NSString * (^class)(NSString *, NSString *) = ^(NSString *tag, NSString *css) {
    NSString *key = [tag stringByAppendingString:css], *had = known[key];
    if (had) return had;
    NSString *name = [tag isEqual:@"p"] ? [NSString stringWithFormat:@"p%d", ++paragraphs] : [NSString stringWithFormat:@"s%d", ++spans];
    [head appendFormat:@"%@.%@ {%@}\n", tag, name, css];
    known[key] = name;
    return name;
  };
  NSString *all = s.string;
  for (NSUInteger i = 0; i < all.length;) {
    NSRange r = [all paragraphRangeForRange:NSMakeRange(i, 0)];
    NSParagraphStyle *p = [s attribute:NSParagraphStyleAttributeName atIndex:i effectiveRange:NULL];
    NSMutableString *css = [NSMutableString stringWithFormat:@"margin: %gpx 0px %gpx %gpx", p.paragraphSpacingBefore, p.paragraphSpacing, p.headIndent];
    if (p.firstLineHeadIndent != p.headIndent) [css appendFormat:@"; text-indent: %gpx", p.firstLineHeadIndent - p.headIndent];
    if (p.alignment != NSTextAlignmentNatural && p) [css appendFormat:@"; text-align: %@", p.alignment == NSTextAlignmentCenter ? @"center" : p.alignment == NSTextAlignmentRight ? @"right" : p.alignment == NSTextAlignmentJustified ? @"justify" : @"left"];
    if (p.maximumLineHeight > 0) [css appendFormat:@"; line-height: %gpx", p.maximumLineHeight]; else if (p.lineHeightMultiple > 0) [css appendFormat:@"; line-height: %g", p.lineHeightMultiple];
    if (p.baseWritingDirection == NSWritingDirectionRightToLeft) [css appendString:@"; direction: rtl"];
    NSRange text = r;
    while (text.length && ([all characterAtIndex:NSMaxRange(text) - 1] == '\n' || [all characterAtIndex:NSMaxRange(text) - 1] == '\r')) text.length--;
    // Without this, a reader makes one space of several, and drops those at the ends.
    NSString *line = [all substringWithRange:text];
    if ([line rangeOfString:@"\t|  |^ | $" options:NSRegularExpressionSearch].length) [css appendString:@"; white-space: pre-wrap"];
    [body appendFormat:@"<p class=\"%@\">", class(@"p", css)];
    if (!text.length) [body appendString:@"<br>"];
    [s enumerateAttributesInRange:text options:0 usingBlock:^(NSDictionary *a, NSRange q, BOOL *stop) {
      UIFont *f = a[NSFontAttributeName] ?: Plain();
      NSMutableString *c = [NSMutableString stringWithFormat:@"font-family: '%@'; font-weight: %@; font-style: %@; font-size: %.2fpx", Family(f), SIMWeightOf(f) >= 700 ? @"bold" : SIMWeightOf(f) == 400 ? @"normal" : @(SIMWeightOf(f)), Italic(f) ? @"italic" : @"normal", f.pointSize];
      if (a[NSForegroundColorAttributeName]) [c appendFormat:@"; color: %@", CSSColor(a[NSForegroundColorAttributeName])];
      if (a[NSBackgroundColorAttributeName]) [c appendFormat:@"; background-color: %@", CSSColor(a[NSBackgroundColorAttributeName])];
      if (On(a[NSUnderlineStyleAttributeName]) || On(a[NSStrikethroughStyleAttributeName])) [c appendFormat:@"; text-decoration:%@%@", On(a[NSUnderlineStyleAttributeName]) ? @" underline" : @"", On(a[NSStrikethroughStyleAttributeName]) ? @" line-through" : @""];
      else if (a[NSLinkAttributeName]) [c appendString:@"; text-decoration: none"];
      if ([a[NSKernAttributeName] doubleValue]) [c appendFormat:@"; letter-spacing: %gpx", [a[NSKernAttributeName] doubleValue]];
      double up = [a[NSBaselineOffsetAttributeName] doubleValue];
      if (up) [c appendFormat:@"; vertical-align: %@", up > 0 ? @"super" : @"sub"];
      // Inside the link, so that its own colour doesn't win.
      NSString *span = [NSString stringWithFormat:@"<span class=\"%@\">%@</span>", class(@"span", c), [Escape([all substringWithRange:q]) stringByReplacingOccurrencesOfString:@"\t" withString:@"&#9;"]];
      id link = a[NSLinkAttributeName];
      [body appendString:link ? [NSString stringWithFormat:@"<a href=\"%@\">%@</a>", Escape(Address(link)), span] : span];
    }];
    [body appendString:@"</p>\n"];
    i = NSMaxRange(r);
  }
  return [NSString stringWithFormat:@"<!DOCTYPE html PUBLIC \"-//W3C//DTD HTML 4.01//EN\" \"http://www.w3.org/TR/html4/strict.dtd\">\n<html>\n<head>\n<meta http-equiv=\"Content-Type\" content=\"text/html; charset=UTF-8\">\n<meta http-equiv=\"Content-Style-Type\" content=\"text/css\">\n<title></title>\n<style type=\"text/css\">\n%@</style>\n</head>\n<body>\n%@</body>\n</html>\n", head, body];
}

static NSString *RTFText(NSString *s) {
  NSMutableString *o = [NSMutableString new];
  for (NSUInteger i = 0; i < s.length; i++) {
    unichar c = [s characterAtIndex:i];
    if (c == '\\' || c == '{' || c == '}') [o appendFormat:@"\\%C", c];
    else if (c == '\n') [o appendString:@"\\\n"];
    else if (c == '\t') [o appendString:@"\\tab "];
    else if (c == 0x2028) [o appendString:@"\\line "];
    else if (c == 0xFFFC) continue;
    else if (c < 128) [o appendFormat:@"%C", c];
    else [o appendFormat:@"\\u%d ?", (int)(int16_t)c];
  }
  return o;
}
NSString *SIMWriteRTF(NSAttributedString *s) {
  NSMutableArray<NSString *> *fonts = [NSMutableArray new], *colors = [NSMutableArray new];
  NSMutableString *body = [NSMutableString new];
  int (^color)(UIColor *) = ^(UIColor *c) {
    int p[3]; Parts(c, p, NULL);
    NSString *k = [NSString stringWithFormat:@"\\red%d\\green%d\\blue%d;", p[0], p[1], p[2]];
    if (![colors containsObject:k]) [colors addObject:k];
    return (int)[colors indexOfObject:k] + 1;
  };
  NSString *all = s.string;
  __block NSParagraphStyle *was = nil;
  __block BOOL any = NO;
  if (all.length) [s enumerateAttributesInRange:NSMakeRange(0, all.length) options:0 usingBlock:^(NSDictionary *a, NSRange r, BOOL *stop) {
    NSParagraphStyle *p = a[NSParagraphStyleAttributeName];
    if (!any || (p != was && ![p isEqual:was])) {
      [body appendString:@"\\pard"];
      if (p.headIndent) [body appendFormat:@"\\li%d", (int)round(p.headIndent * 20)];
      if (p.firstLineHeadIndent != p.headIndent) [body appendFormat:@"\\fi%d", (int)round((p.firstLineHeadIndent - p.headIndent) * 20)];
      if (p.tailIndent < 0) [body appendFormat:@"\\ri%d", (int)round(-p.tailIndent * 20)];
      if (p.paragraphSpacingBefore) [body appendFormat:@"\\sb%d", (int)round(p.paragraphSpacingBefore * 20)];
      if (p.paragraphSpacing) [body appendFormat:@"\\sa%d", (int)round(p.paragraphSpacing * 20)];
      if (p.lineHeightMultiple > 0) [body appendFormat:@"\\sl%d\\slmult1", (int)round(p.lineHeightMultiple * 240)]; else if (p.maximumLineHeight > 0) [body appendFormat:@"\\sl-%d", (int)round(p.maximumLineHeight * 20)]; else if (p.minimumLineHeight > 0) [body appendFormat:@"\\sl%d", (int)round(p.minimumLineHeight * 20)];
      if (p.baseWritingDirection == NSWritingDirectionRightToLeft) [body appendString:@"\\rtlpar"];
      NSTextAlignment al = p ? p.alignment : NSTextAlignmentNatural;
      [body appendString:al == NSTextAlignmentCenter ? @"\\qc" : al == NSTextAlignmentRight ? @"\\qr" : al == NSTextAlignmentJustified ? @"\\qj" : al == NSTextAlignmentLeft ? @"\\ql" : @"\\qnatural"];
      [body appendString:@"\n"];
      was = p; any = YES;
    }
    UIFont *f = a[NSFontAttributeName] ?: Plain();
    NSString *n = Family(f);
    if (![fonts containsObject:n]) [fonts addObject:n];
    NSMutableString *c = [NSMutableString stringWithFormat:@"\\f%d\\fs%d", (int)[fonts indexOfObject:n], (int)round(f.pointSize * 2)];
    if (SIMWeightOf(f) >= 600) [c appendString:@"\\b"];
    if (Italic(f)) [c appendString:@"\\i"];
    if (On(a[NSUnderlineStyleAttributeName])) [c appendString:@"\\ul"];
    if (On(a[NSStrikethroughStyleAttributeName])) [c appendString:@"\\strike"];
    if (a[NSForegroundColorAttributeName]) [c appendFormat:@"\\cf%d", color(a[NSForegroundColorAttributeName])];
    if (a[NSBackgroundColorAttributeName]) [c appendFormat:@"\\cb%d", color(a[NSBackgroundColorAttributeName])];
    double up = [a[NSBaselineOffsetAttributeName] doubleValue], kern = [a[NSKernAttributeName] doubleValue];
    if (up) [c appendFormat:@"%@%d", up > 0 ? @"\\up" : @"\\dn", (int)round(fabs(up) * 2)];
    if (kern) [c appendFormat:@"\\expndtw%d", (int)round(kern * 20)];
    NSString *text = [NSString stringWithFormat:@"{%@ %@}", c, RTFText([all substringWithRange:r])];
    id link = a[NSLinkAttributeName];
    [body appendString:link ? [NSString stringWithFormat:@"{\\field{\\*\\fldinst{HYPERLINK \"%@\"}}{\\fldrslt %@}}", RTFText(Address(link)), text] : text];
  }];
  NSMutableString *table = [NSMutableString new];
  for (NSUInteger i = 0; i < fonts.count; i++) [table appendFormat:@"\\f%lu\\fnil %@;", (unsigned long)i, RTFText(fonts[i])];
  return [NSString stringWithFormat:@"{\\rtf1\\ansi\\ansicpg1252\\uc1\n{\\fonttbl%@}\n{\\colortbl;%@}\n%@}", table, [colors componentsJoinedByString:@""], body];
}
