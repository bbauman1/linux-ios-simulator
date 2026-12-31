// RTF to attributed strings: fonts, colours, paragraph styles, links and characters. Pictures, tables and lists' own data are left out.
#import "SIMDocuments.h"

typedef struct { int font, color, back, size, skip; BOOL bold, italic, under, strike, hidden; double shift, kern; int align; double left, first, right, before, after, line; BOOL exact; BOOL rtl; } RTFState;
enum { DestText, DestFonts, DestColors, DestNone, DestLink };
NSAttributedString *SIMReadRTF(NSData *data, NSMutableDictionary *found) {
  const char *b = data.bytes;
  size_t n = data.length, i = 0;
  NSMutableAttributedString *out = [NSMutableAttributedString new];
  NSMutableDictionary<NSNumber *, NSString *> *fonts = [NSMutableDictionary new];
  NSMutableArray *colors = [NSMutableArray new];
  NSMutableArray<NSTextTab *> *tabs = [NSMutableArray new];
  NSMutableString *run = [NSMutableString new], *name = [NSMutableString new], *field = [NSMutableString new];
  NSMutableData *bytes = [NSMutableData new];  // characters of the code page, which can take two
  __block NSString *link = nil;
  int linkDepth = 0, red = 0, green = 0, blue = 0, fontNow = 0, pending = 0;
  BOOL colorSet = NO;
  unichar half = 0;
  __block NSStringEncoding page = NSWindowsCP1252StringEncoding;
  enum { kDeep = 256 };
  RTFState stack[kDeep]; int dests[kDeep];
  int depth = 0;
  memset(&stack[0], 0, sizeof stack[0]);
  stack[0].size = 24; stack[0].skip = 1; dests[0] = DestText;
  __block RTFState last = stack[0];
  NSMutableDictionary *fontCache = [NSMutableDictionary new];
  #define NOW stack[depth]
  #define DEST dests[depth]
  void (^flushBytes)(NSMutableString *) = ^(NSMutableString *to) {
    if (!bytes.length) return;
    [to appendString:[[NSString alloc] initWithData:bytes encoding:page] ?: [[NSString alloc] initWithData:bytes encoding:NSISOLatin1StringEncoding] ?: @""];
    bytes.length = 0;
  };
  void (^flush)(void) = ^{
    flushBytes(run);
    if (!run.length) return;
    RTFState s = last;
    if (!s.hidden) {
      NSString *family = fonts[@(s.font)] ?: @"Times New Roman";
      NSArray *key = @[ family, @(s.size), @(s.bold), @(s.italic) ];
      UIFont *f = fontCache[key];
      if (!f) {
        // A name like Helvetica-Bold says the style itself.
        NSRange dash = [family rangeOfString:@"-"];
        NSString *l = family.lowercaseString;
        BOOL bold = s.bold || [l containsString:@"bold"], italic = s.italic || [l containsString:@"italic"] || [l containsString:@"oblique"];
        f = [UIFont fontWithName:family size:s.size / 2.0];
        f = f && !s.bold && !s.italic ? f : SIMDocumentFont(dash.length ? @[ family, [family substringToIndex:dash.location] ] : @[ family ], s.size / 2.0, bold ? 700 : 400, italic);
        fontCache[key] = f;
      }
      NSMutableParagraphStyle *p = [NSMutableParagraphStyle new];
      p.alignment = (NSTextAlignment)s.align;
      p.headIndent = s.left; p.firstLineHeadIndent = s.left + s.first; p.tailIndent = -s.right; p.paragraphSpacingBefore = s.before; p.paragraphSpacing = s.after;
      if (s.line > 0) { p.minimumLineHeight = s.line; if (s.exact) p.maximumLineHeight = s.line; } else if (s.line < 0) p.lineHeightMultiple = -s.line;
      if (s.rtl) p.baseWritingDirection = NSWritingDirectionRightToLeft;
      if (tabs.count) p.tabStops = [tabs copy];
      NSMutableDictionary *a = [NSMutableDictionary dictionaryWithObjectsAndKeys:f, NSFontAttributeName, p, NSParagraphStyleAttributeName, nil];
      if (s.color > 0 && s.color < (int)colors.count && colors[s.color] != NSNull.null) a[NSForegroundColorAttributeName] = colors[s.color];
      if (s.back > 0 && s.back < (int)colors.count && colors[s.back] != NSNull.null) a[NSBackgroundColorAttributeName] = colors[s.back];
      if (s.under) a[NSUnderlineStyleAttributeName] = @(NSUnderlineStyleSingle);
      if (s.strike) a[NSStrikethroughStyleAttributeName] = @(NSUnderlineStyleSingle);
      if (s.shift) a[NSBaselineOffsetAttributeName] = @(s.shift);
      if (s.kern) a[NSKernAttributeName] = @(s.kern);
      if (link) a[NSLinkAttributeName] = [NSURL URLWithString:link] ?: (id)link;
      [out appendAttributedString:[[NSAttributedString alloc] initWithString:run attributes:a]];
    }
    [run setString:@""];
  };
  // Text goes on with the style it began with until a style changes.
  #define TEXT(str) do { if (DEST == DestText) { if (memcmp(&last, &NOW, sizeof last)) { flush(); last = NOW; } flushBytes(run); [run appendString:(str)]; } else if (DEST == DestFonts) { flushBytes(name); [name appendString:(str)]; } else if (DEST == DestLink) { flushBytes(field); [field appendString:(str)]; } } while (0)
  while (i < n) {
    char c = b[i++];
    if (c == '{' || c == '}') { if (DEST == DestLink) flushBytes(field); else if (DEST == DestFonts) flushBytes(name); else if (DEST != DestText) bytes.length = 0; }
    if (c == '{') {
      if (depth + 1 >= kDeep) return nil;
      if (DEST == DestText) flush();
      stack[depth + 1] = NOW; dests[depth + 1] = DEST;
      depth++;
    } else if (c == '}') {
      if (DEST == DestText) flush();
      if (DEST == DestLink && field.length && (depth == 0 || dests[depth - 1] != DestLink)) {
        NSRange h = [field rangeOfString:@"HYPERLINK"];
        if (h.length) { link = [[field substringFromIndex:NSMaxRange(h)] stringByTrimmingCharactersInSet:[NSCharacterSet characterSetWithCharactersInString:@" \"\n"]]; linkDepth = depth - 1; }
        [field setString:@""];
      }
      if (--depth < 0) break;
      if (link && depth < linkDepth) link = nil;
      last = NOW;
      if (depth == 0) break;
    } else if (c == '\\') {
      if (i >= n) break;
      char k = b[i];
      if (k == '\'' ) {
        int v = 0;
        if (i + 2 < n) { char h[3] = {b[i + 1], b[i + 2], 0}; v = (int)strtol(h, NULL, 16); }
        i += 3;
        if (pending > 0) { pending--; continue; }
        unsigned char u = (unsigned char)v;
        if (DEST == DestText && memcmp(&last, &NOW, sizeof last)) { flush(); last = NOW; }
        if (DEST != DestNone && DEST != DestColors) [bytes appendBytes:&u length:1];
        continue;
      }
      if (!isalpha((unsigned char)k)) {
        i++;
        if (k == '\n' || k == '\r') TEXT(@"\n");
        else if (k == '~') TEXT(@"\u00A0");
        else if (k == '_') TEXT(@"\u2011");
        else if (k == '-') TEXT(@"\u00AD");
        else if (k == '*') DEST = DEST == DestText || DEST == DestNone ? DestNone : DEST;
        else TEXT(([NSString stringWithFormat:@"%c", k]));
        continue;
      }
      char w[40]; size_t m = 0;
      while (i < n && isalpha((unsigned char)b[i])) { if (m < sizeof w - 1) w[m++] = b[i]; i++; }
      w[m] = 0;
      BOOL has = NO, minus = NO;
      long v = 0;
      if (i < n && b[i] == '-' && i + 1 < n && isdigit((unsigned char)b[i + 1])) { minus = YES; i++; }
      while (i < n && isdigit((unsigned char)b[i])) { has = YES; if (v < 100000000) v = v * 10 + (b[i] - '0'); i++; }
      if (minus) v = -v;
      if (i < n && b[i] == ' ') i++;
      BOOL on = !has || v != 0;
      #define IS(x) (!strcmp(w, x))
      RTFState *s = &NOW;
      if (IS("fonttbl")) DEST = DestFonts;
      else if (IS("colortbl")) DEST = DestColors;
      else if (IS("fldinst")) DEST = DestLink;
      else if (IS("fldrslt")) DEST = DestText;
      else if (IS("stylesheet") || IS("info") || IS("pict") || IS("object") || IS("header") || IS("footer") || IS("headerl") || IS("headerr") || IS("footerl") || IS("footerr") || IS("footnote") || IS("listtable") || IS("listoverridetable") || IS("generator") || IS("expandedcolortbl")) DEST = DestNone;
      else if (IS("bin")) i += (size_t)MAX(0, v);
      else if (IS("ansicpg")) page = v == 1250 ? NSWindowsCP1250StringEncoding : v == 1251 ? NSWindowsCP1251StringEncoding : v == 1253 ? NSWindowsCP1253StringEncoding : v == 1254 ? NSWindowsCP1254StringEncoding : v == 932 ? NSShiftJISStringEncoding : v == 65001 ? NSUTF8StringEncoding : v == 10000 ? NSMacOSRomanStringEncoding : NSWindowsCP1252StringEncoding;
      else if (IS("mac")) page = NSMacOSRomanStringEncoding;
      else if (IS("uc")) s->skip = (int)v;
      else if (IS("u")) {
        // Characters beyond the first 65,536, such as emoji, come in two halves. Only both together make a string.
        unichar u = (unichar)(v < 0 ? v + 65536 : v), both[2] = {half, u};
        pending = s->skip;
        if (u >= 0xD800 && u < 0xDC00) { half = u; continue; }
        if (u >= 0xDC00 && u < 0xE000) { if (half) TEXT(([NSString stringWithCharacters:both length:2])); } else TEXT(([NSString stringWithCharacters:&u length:1]));
        half = 0; continue;
      }
      else if (DEST == DestColors) { if (IS("red")) { red = (int)v; colorSet = YES; } else if (IS("green")) { green = (int)v; colorSet = YES; } else if (IS("blue")) { blue = (int)v; colorSet = YES; } }
      else if (IS("f")) { if (DEST == DestFonts) { fontNow = (int)v; [name setString:@""]; } else s->font = (int)v; }
      else if (DEST == DestFonts) {}
      else if (IS("deftab")) found[NSDefaultTabIntervalDocumentAttribute] = @(v / 20.0);
      else if (IS("paperw") || IS("paperh")) { CGSize z = [found[NSPaperSizeDocumentAttribute] CGSizeValue]; if (IS("paperw")) z.width = v / 20.0; else z.height = v / 20.0; found[NSPaperSizeDocumentAttribute] = [NSValue valueWithCGSize:z]; }
      else if (DEST == DestNone) {}
      else if (IS("par") || IS("sect")) TEXT(@"\n");
      else if (IS("line")) TEXT(@"\u2028");
      else if (IS("page")) TEXT(@"\f");
      else if (IS("tab")) TEXT(@"\t");
      else if (IS("cell")) TEXT(@"\t");
      else if (IS("row")) TEXT(@"\n");
      else if (IS("emdash")) TEXT(@"—"); else if (IS("endash")) TEXT(@"–"); else if (IS("bullet")) TEXT(@"•");
      else if (IS("lquote")) TEXT(@"‘"); else if (IS("rquote")) TEXT(@"’"); else if (IS("ldblquote")) TEXT(@"“"); else if (IS("rdblquote")) TEXT(@"”");
      else if (IS("b")) s->bold = on; else if (IS("i")) s->italic = on;
      else if (IS("ul") || IS("uld") || IS("uldb") || IS("ulw")) s->under = on; else if (IS("ulnone")) s->under = NO;
      else if (IS("strike") || IS("strikec")) s->strike = on && !(IS("strikec"));
      else if (IS("v")) s->hidden = on;
      else if (IS("fs")) s->size = (int)MAX(2, v);
      else if (IS("cf")) s->color = (int)v;
      else if (IS("cb") || IS("highlight") || IS("chcbpat")) s->back = (int)v;
      else if (IS("up")) s->shift = (has ? v : 6) / 2.0; else if (IS("dn")) s->shift = -(has ? v : 6) / 2.0;
      else if (IS("super")) s->shift = s->size / 6.0; else if (IS("sub")) s->shift = -s->size / 10.0; else if (IS("nosupersub")) s->shift = 0;
      else if (IS("expndtw")) s->kern = v / 20.0;
      else if (IS("plain")) { s->bold = s->italic = s->under = s->strike = s->hidden = NO; s->color = s->back = s->font = 0; s->size = 24; s->shift = s->kern = 0; }
      else if (IS("pard")) { flush(); s->align = NSTextAlignmentNatural; s->left = s->first = s->right = s->before = s->after = s->line = 0; s->exact = s->rtl = NO; [tabs removeAllObjects]; }
      else if (IS("ql")) s->align = NSTextAlignmentLeft; else if (IS("qr")) s->align = NSTextAlignmentRight; else if (IS("qc")) s->align = NSTextAlignmentCenter; else if (IS("qj")) s->align = NSTextAlignmentJustified; else if (IS("qnatural")) s->align = NSTextAlignmentNatural;
      else if (IS("li")) s->left = v / 20.0; else if (IS("fi")) s->first = v / 20.0; else if (IS("ri")) s->right = v / 20.0;
      else if (IS("sb")) s->before = v / 20.0; else if (IS("sa")) s->after = v / 20.0;
      else if (IS("sl")) { s->line = labs(v) / 20.0; s->exact = v < 0; }
      else if (IS("slmult")) { if (v == 1 && s->line > 0) s->line = -s->line / 12; }  // counted in lines of 240
      else if (IS("rtlpar")) s->rtl = YES; else if (IS("ltrpar")) s->rtl = NO;
      else if (IS("tx")) { flush(); [tabs addObject:[[NSTextTab alloc] initWithTextAlignment:NSTextAlignmentNatural location:v / 20.0 options:@{}]]; }
    } else if (c == '\n' || c == '\r' || c == 0) {
    } else if (pending > 0) { pending--;
    } else if (DEST == DestColors) {
      if (c == ';') { [colors addObject:colorSet ? [UIColor colorWithRed:red / 255.0 green:green / 255.0 blue:blue / 255.0 alpha:1] : (id)NSNull.null]; red = green = blue = 0; colorSet = NO; }
    } else if (DEST == DestFonts && c == ';') {
      flushBytes(name);
      fonts[@(fontNow)] = [name stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceCharacterSet];
      [name setString:@""];
    } else if (DEST != DestNone) {
      if (DEST == DestText && memcmp(&last, &NOW, sizeof last)) { flush(); last = NOW; }
      [bytes appendBytes:&c length:1];
    }
  }
  flush();
  return out;
}
