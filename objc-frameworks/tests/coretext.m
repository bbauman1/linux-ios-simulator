// Core Text: glyph runs, line breaking, truncation, positions, frames and drawing.
#import <CoreText/CoreText.h>
#import <UIKit/UIKit.h>

static int checks, failures;
#define CHECK(c) do { checks++; if (!(c)) { failures++; printf("coretext.m:%d: %s\n", __LINE__, #c); } } while (0)
#define NEAR(a, b, tol) do { checks++; double x_ = (a), y_ = (b); if (!(fabs(x_ - y_) <= (tol))) { failures++; printf("coretext.m:%d: %s = %g, expected %g\n", __LINE__, #a, x_, y_); } } while (0)

static NSAttributedString *Str(NSString *s, NSDictionary *more) {
  NSMutableDictionary *d = [@{NSFontAttributeName : [UIFont systemFontOfSize:17]} mutableCopy];
  if (more) [d addEntriesFromDictionary:more];
  return [[NSAttributedString alloc] initWithString:s attributes:d];
}
static id Line(NSAttributedString *s) { return (__bridge_transfer id)CTLineCreateWithAttributedString((__bridge CFAttributedStringRef)s); }
static NSArray *Runs(id line) { return (__bridge NSArray *)CTLineGetGlyphRuns((__bridge CTLineRef)line); }
static double Width(id line) { return CTLineGetTypographicBounds((__bridge CTLineRef)line, NULL, NULL, NULL); }
#define LINE(l) ((__bridge CTLineRef)(l))
#define RUN(r) ((__bridge CTRunRef)(r))
#define ALL CFRangeMake(0, 0)

static void fonts(void) {
  UIFont *u = [UIFont systemFontOfSize:20 weight:UIFontWeightBold];
  CTFontRef f = (__bridge CTFontRef)u;
  NEAR(CTFontGetSize(f), 20, 0); NEAR(CTFontGetAscent(f), u.ascender, 1e-9); NEAR(CTFontGetDescent(f), -u.descender, 1e-9);
  CHECK(CTFontGetSymbolicTraits(f) & kCTFontTraitBold);
  UniChar c[] = {'H', 'i'}; CGGlyph g[2];
  CHECK(CTFontGetGlyphsForCharacters(f, c, g, 2)); CHECK(g[0] && g[1]);
  CGSize a[2];
  NEAR(CTFontGetAdvancesForGlyphs(f, kCTFontOrientationDefault, g, a, 2), a[0].width + a[1].width, 1e-9); CHECK(a[0].width > a[1].width);
  CGRect r = CTFontGetBoundingRectsForGlyphs(f, kCTFontOrientationDefault, g, NULL, 1);
  NEAR(r.origin.y, 0, 0.1); NEAR(r.size.height, CTFontGetCapHeight(f), 0.2);  // stands on the baseline, y up
  CGPathRef p = CTFontCreatePathForGlyph(f, g[0], NULL);
  NEAR(CGPathGetPathBoundingBox(p).origin.y, 0, 0.1); CGPathRelease(p);
  UIFont *copy = (__bridge_transfer UIFont *)CTFontCreateCopyWithAttributes(f, 24, NULL, NULL);
  NEAR(copy.pointSize, 24, 0); CHECK([copy.fontName isEqual:u.fontName]);
  UIFont *emoji = (__bridge_transfer UIFont *)CTFontCreateForString(f, (__bridge CFStringRef)@"\U0001F600", CFRangeMake(0, 2));
  CHECK([emoji.fontName containsString:@"ColorEmoji"]); CHECK(CTFontGetSymbolicTraits((__bridge CTFontRef)emoji) & kCTFontTraitColorGlyphs);
  UIFont *same = (__bridge_transfer UIFont *)CTFontCreateForString(f, (__bridge CFStringRef)@"abc", CFRangeMake(0, 3));
  CHECK(same == u);
  id d = (__bridge_transfer id)CTFontDescriptorCreateWithAttributes((__bridge CFDictionaryRef) @{(__bridge id)kCTFontTraitsAttribute : @{(__bridge id)kCTFontWeightTrait : @0.4}});
  UIFont *heavier = (__bridge_transfer UIFont *)CTFontCreateCopyWithAttributes((__bridge CTFontRef)[UIFont systemFontOfSize:15], 0, NULL, (__bridge CTFontDescriptorRef)d);
  NEAR(heavier.pointSize, 15, 0); CHECK(CTFontGetSymbolicTraits((__bridge CTFontRef)heavier) & kCTFontTraitBold);
}
static void files(void) {
  NSString *path = [[@__FILE__ stringByDeletingLastPathComponent] stringByAppendingPathComponent:@"../../rendering/fonts/TapsimRounded-Bold.ttf"];
  CGDataProviderRef data = CGDataProviderCreateWithFilename(path.fileSystemRepresentation);
  CGFontRef font = CGFontCreateWithDataProvider(data); CGDataProviderRelease(data);
  CHECK(font);
  NSString *name = (__bridge_transfer NSString *)CGFontCopyPostScriptName(font);
  CHECK([name isEqual:@"TapsimRounded-Bold"]);
  CFErrorRef error;
  CHECK(CTFontManagerRegisterGraphicsFont(font, &error) && !error);
  UIFont *made = (__bridge_transfer UIFont *)CTFontCreateWithGraphicsFont(font, 17, NULL, NULL); CGFontRelease(font);
  NEAR(made.pointSize, 17, 0); CHECK([made.fontName isEqual:name]); CHECK([[UIFont fontWithName:name size:17].fontName isEqual:name]);
  CGDataProviderRef wrong = CGDataProviderCreateWithNSData([@"no font" dataUsingEncoding:NSUTF8StringEncoding]);
  CHECK(!CGFontCreateWithDataProvider(wrong)); CGDataProviderRelease(wrong);
  CHECK(!CGFontCreateWithFontName((__bridge CFStringRef)@"NoSuchFont"));
}
static CGFloat Up(void *r) { return ((CGFloat *)r)[0]; }
static CGFloat Down(void *r) { return ((CGFloat *)r)[1]; }
static CGFloat Wide(void *r) { return ((CGFloat *)r)[2]; }
static int freed;
static void Gone(void *r) { freed++; }
static void runs(void) {
  NSMutableAttributedString *s = [Str(@"Hello red world  ", nil) mutableCopy];
  [s addAttribute:NSForegroundColorAttributeName value:UIColor.redColor range:NSMakeRange(6, 3)];
  id l = Line(s);
  CHECK(Runs(l).count == 3); CHECK(CTLineGetGlyphCount(LINE(l)) == 17);
  double sum = 0; CFIndex next = 0;
  for (id r in Runs(l)) {
    CFRange n = CTRunGetStringRange(RUN(r));
    CHECK(n.location == next); next += n.length;
    CGPoint at; CTRunGetPositions(RUN(r), CFRangeMake(0, 1), &at); NEAR(at.x, sum, 0.01);
    sum += CTRunGetTypographicBounds(RUN(r), ALL, NULL, NULL, NULL);
  }
  CHECK(next == 17); NEAR(sum, Width(l), 1e-9);
  CHECK([((__bridge NSDictionary *)CTRunGetAttributes(RUN(Runs(l)[1])))[NSForegroundColorAttributeName] isEqual:UIColor.redColor]);
  NEAR(Width(l) - CTLineGetTrailingWhitespaceWidth(LINE(l)), Width(Line(Str(@"Hello red world", nil))), 0.01);
  CHECK(CTLineGetTrailingWhitespaceWidth(LINE(l)) > 5);
  NEAR(Width(l) - CTLineGetTrailingWhitespaceWidth(LINE(l)), [Str(@"Hello red world", nil) size].width, 0.4);

  // Emoji come in a run of their own, whose attributes name the font that draws them.
  l = Line(Str(@"ab \U0001F468\u200D\U0001F469\u200D\U0001F467!\n", nil));
  CHECK(Runs(l).count == 3);
  if (Runs(l).count == 3) {
    CHECK(CTRunGetGlyphCount(RUN(Runs(l)[1])) == 1); CHECK(CTRunGetStringRange(RUN(Runs(l)[1])).length == 8);
    UIFont *f = ((__bridge NSDictionary *)CTRunGetAttributes(RUN(Runs(l)[1])))[NSFontAttributeName];
    CHECK([f.fontName containsString:@"ColorEmoji"]);
    CHECK(CTRunGetGlyphCount(RUN(Runs(l)[2])) == 2); CHECK(CTRunGetGlyphsPtr(RUN(Runs(l)[2]))[1] == 0xFFFF);
  }
  CHECK(CTLineGetStringRange(LINE(l)).length == 13);

  l = Line(Str(@"abc \u05D0\u05D1\u05D2 def", nil));
  CHECK(Runs(l).count == 3);
  if (Runs(l).count == 3) {
    CHECK(CTRunGetStatus(RUN(Runs(l)[1])) == kCTRunStatusRightToLeft);
    CFIndex i[3]; CTRunGetStringIndices(RUN(Runs(l)[1]), ALL, i); CHECK(i[0] == 6 && i[2] == 4);
  }

  static CGFloat size[] = {30, 4, 50};
  @autoreleasepool {
    CTRunDelegateCallbacks c = {kCTRunDelegateCurrentVersion, Gone, Up, Down, Wide};
    id d = (__bridge_transfer id)CTRunDelegateCreate(&c, size);
    CHECK(CTRunDelegateGetRefCon((__bridge CTRunDelegateRef)d) == size);
    s = [Str(@"a\uFFFCb", nil) mutableCopy];
    [s addAttribute:(__bridge id)kCTRunDelegateAttributeName value:d range:NSMakeRange(1, 1)];
    l = Line(s);
    CGFloat a, b;
    CTLineGetTypographicBounds(LINE(l), &a, &b, NULL);
    NEAR(a, 30, 0); NEAR(b, MAX(4, -[UIFont systemFontOfSize:17].descender), 1e-6);
    CHECK(Runs(l).count == 3); NEAR(CTRunGetTypographicBounds(RUN(Runs(l)[1]), ALL, NULL, NULL, NULL), 50, 0.01);
    NEAR(CTLineGetOffsetForStringIndex(LINE(l), 2, NULL) - CTLineGetOffsetForStringIndex(LINE(l), 1, NULL), 50, 0.01);
    s = nil; l = nil; d = nil;
  }
  CHECK(freed == 1);
  CHECK(Width(Line(Str(@"", nil))) == 0 && Runs(Line(Str(@"", nil))).count == 0);
}
static void positions(void) {
  for (NSString *s in @[ @"Hello world", @"\u05E9\u05DC\u05D5\u05DD", @"a\U0001F600b", @"office" ]) {
    id l = Line(Str(s, nil));
    double last = -1;
    BOOL rtl = [s characterAtIndex:0] == 0x5E9;
    for (NSUInteger i = 0; i <= s.length; i++) {
      if (i < s.length && ([s characterAtIndex:i] & 0xFC00) == 0xDC00) continue;
      double x = CTLineGetOffsetForStringIndex(LINE(l), i, NULL);
      double along = rtl ? Width(l) - x : x;
      CHECK(along > last); last = along;
      CHECK(CTLineGetStringIndexForPosition(LINE(l), CGPointMake(x + (rtl ? -0.5 : 0.5), 0)) == (CFIndex)i);
    }
    NEAR(last, Width(l), 0.01);
    CHECK(CTLineGetStringIndexForPosition(LINE(l), CGPointMake(-50, 0)) == (rtl ? (CFIndex)s.length : 0));
    CHECK(CTLineGetStringIndexForPosition(LINE(l), CGPointMake(500, 0)) == (rtl ? 0 : (CFIndex)s.length));
  }
}
static void breaking(void) {
  NSString *text = @"The quick brown fox jumps over the lazy dog.\nNext paragraph, with a verylongwordthatcannotfit in it.";
  NSAttributedString *s = Str(text, nil);
  id t = (__bridge_transfer id)CTTypesetterCreateWithAttributedString((__bridge CFAttributedStringRef)s);
  CTTypesetterRef ts = (__bridge CTTypesetterRef)t;
  for (double w = 20; w < 400; w += 37) {
    CFIndex i = 0;
    while (i < (CFIndex)text.length) {
      CFIndex n = CTTypesetterSuggestLineBreak(ts, i, w);
      CHECK(n > 0); if (n <= 0) return;
      id l = (__bridge_transfer id)CTTypesetterCreateLine(ts, CFRangeMake(i, n));
      if (n > 2) CHECK(Width(l) - CTLineGetTrailingWhitespaceWidth(LINE(l)) <= w + 0.5);
      if (w > 180) CHECK(i + n == (CFIndex)text.length || [text characterAtIndex:i + n - 1] == ' ' || [text characterAtIndex:i + n - 1] == '\n');
      i += n;
    }
    CHECK(i == (CFIndex)text.length);
  }
  CHECK(CTTypesetterSuggestLineBreak(ts, 0, 1e9) == 45);
  // The same breaks as a label's.
  CFIndex n = CTTypesetterSuggestLineBreak(ts, 0, 150);
  CHECK([[text substringToIndex:n] isEqual:@"The quick brown "]);
  CHECK(CTTypesetterSuggestClusterBreak(ts, 0, 150) > n);
}
static void truncation(void) {
  id l = Line(Str(@"The quick brown fox jumps", nil)), dots = Line(Str(@"\u2026", nil));
  id end = (__bridge_transfer id)CTLineCreateTruncatedLine(LINE(l), 100, kCTLineTruncationEnd, LINE(dots));
  CHECK(Width(end) <= 100 && Width(end) > 85); CHECK(Runs(end).count == 2);
  NEAR(CTRunGetPositionsPtr(RUN(Runs(end).lastObject))[0].x + Width(dots), Width(end), 0.01);
  id start = (__bridge_transfer id)CTLineCreateTruncatedLine(LINE(l), 100, kCTLineTruncationStart, LINE(dots));
  CHECK(Width(start) <= 100 && Width(start) > 85); CHECK(CTRunGetStringRange(RUN(Runs(start)[1])).location > 10);
  id middle = (__bridge_transfer id)CTLineCreateTruncatedLine(LINE(l), 100, kCTLineTruncationMiddle, LINE(dots));
  CHECK(Width(middle) <= 100 && Width(middle) > 80); CHECK(Runs(middle).count == 3);
  id whole = (__bridge_transfer id)CTLineCreateTruncatedLine(LINE(l), 1000, kCTLineTruncationEnd, LINE(dots));
  NEAR(Width(whole), Width(l), 0);
  CHECK(CTLineCreateTruncatedLine(LINE(l), 3, kCTLineTruncationEnd, LINE(dots)) == NULL);
  id wide = (__bridge_transfer id)CTLineCreateJustifiedLine(LINE(l), 1, 300);
  NEAR(Width(wide), 300, 0.01);
}
static void frames(void) {
  NSMutableParagraphStyle *p = [NSMutableParagraphStyle new];
  p.alignment = NSTextAlignmentCenter; p.lineSpacing = 3;
  NSAttributedString *s = Str(@"The quick brown fox jumps over the lazy dog", @{NSParagraphStyleAttributeName : p});
  id fs = (__bridge_transfer id)CTFramesetterCreateWithAttributedString((__bridge CFAttributedStringRef)s);
  CFRange fit;
  CGSize z = CTFramesetterSuggestFrameSizeWithConstraints((__bridge CTFramesetterRef)fs, ALL, NULL, CGSizeMake(150, CGFLOAT_MAX), &fit);
  CHECK(fit.length == (CFIndex)s.length); CHECK(z.width <= 150 && z.width > 100);
  const double tall = [UIFont systemFontOfSize:17].lineHeight;
  CGPathRef path = CGPathCreateWithRect(CGRectMake(10, 20, 150, 200), NULL);
  id f = (__bridge_transfer id)CTFramesetterCreateFrame((__bridge CTFramesetterRef)fs, ALL, path, NULL);
  CGPathRelease(path);
  NSArray *lines = (__bridge NSArray *)CTFrameGetLines((__bridge CTFrameRef)f);
  CHECK(lines.count == 3); NEAR(z.height, 3 * tall + 6, 0.01);
  CGPoint o[8]; CTFrameGetLineOrigins((__bridge CTFrameRef)f, ALL, o);
  NEAR(o[0].y, 200 - [UIFont systemFontOfSize:17].ascender, 0.01); NEAR(o[0].y - o[1].y, tall + 3, 0.01);
  NEAR(o[1].x, (150 - Width(lines[1]) + CTLineGetTrailingWhitespaceWidth(LINE(lines[1]))) / 2, 0.01);
  path = CGPathCreateWithRect(CGRectMake(0, 0, 150, tall + 1), NULL);
  f = (__bridge_transfer id)CTFramesetterCreateFrame((__bridge CTFramesetterRef)fs, ALL, path, NULL);
  CGPathRelease(path);
  CHECK(CTFrameGetVisibleStringRange((__bridge CTFrameRef)f).length == 16);
  CTTextAlignment right = kCTTextAlignmentRight, got = 0;
  CTParagraphStyleSetting set = {kCTParagraphStyleSpecifierAlignment, sizeof right, &right};
  NSParagraphStyle *made = (__bridge_transfer NSParagraphStyle *)CTParagraphStyleCreate(&set, 1);
  CHECK(made.alignment == NSTextAlignmentRight);
  CHECK(CTParagraphStyleGetValueForSpecifier((__bridge CTParagraphStyleRef)made, kCTParagraphStyleSpecifierAlignment, sizeof got, &got) && got == right);
}
// Drawn through Core Text and as UIKit draws strings, the picture is the same.
static NSData *Shot(void (^draw)(CGContextRef), NSString *save) {
  UIImage *i = [[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(300, 60)] imageWithActions:^(UIGraphicsImageRendererContext *x) { draw(x.CGContext); }];
  if (save) [UIImagePNGRepresentation(i) writeToFile:save atomically:YES];
  return UIImagePNGRepresentation(i);
}
static void drawing(NSString *out) {
  NSMutableAttributedString *s = [Str(@"Hello \U0001F600 \u0645\u0631\u062D\u0628\u0627 red fi", nil) mutableCopy];
  [s addAttribute:NSForegroundColorAttributeName value:UIColor.redColor range:[s.string rangeOfString:@"red"]];
  const double up = [UIFont systemFontOfSize:17].ascender;
  [NSFileManager.defaultManager createDirectoryAtPath:out withIntermediateDirectories:YES attributes:nil error:NULL];
  NSData *a = Shot(^(CGContextRef c) { [s drawAtPoint:CGPointMake(10, 10)]; }, [out stringByAppendingPathComponent:@"ct-uikit.png"]);
  id l = Line(s);
  NSData *b = Shot(^(CGContextRef c) {
    CGContextSetTextMatrix(c, CGAffineTransformMakeScale(1, -1));
    CGContextSetTextPosition(c, 10, 10 + up);
    CTLineDraw(LINE(l), c);
  }, [out stringByAppendingPathComponent:@"ct-line.png"]);
  NSData *d = Shot(^(CGContextRef c) {
    CGContextTranslateCTM(c, 0, 60); CGContextScaleCTM(c, 1, -1);
    CGContextSetTextPosition(c, 10, 50 - up);
    CTLineDraw(LINE(l), c);
  }, [out stringByAppendingPathComponent:@"ct-flipped.png"]);
  CHECK([b isEqual:d]);
  CHECK(a.length > 1000 && llabs((long long)a.length - (long long)b.length) < (long long)a.length / 20);
}
// A bitmap context has y going up already, so text needs no flipping there. Its first row in memory is the top one.
static void bitmap(void) {
  CGColorSpaceRef rgb = CGColorSpaceCreateDeviceRGB();
  CGContextRef c = CGBitmapContextCreate(NULL, 40, 60, 8, 160, rgb, (CGBitmapInfo)kCGImageAlphaPremultipliedLast);
  id l = Line(Str(@"L", nil));
  CGContextSetTextPosition(c, 10, 40);
  CTLineDraw(LINE(l), c);
  const uint8_t *p = CGBitmapContextGetData(c);
  int first = -1, last = -1, top = 0, foot = 0;
  for (int y = 0; y < 60; y++) { int ink = 0; for (int x = 0; x < 40; x++) ink += p[y * 160 + x * 4 + 3] > 100; if (!ink) continue; if (first < 0) { first = y; top = ink; } last = y; foot = ink; }
  CHECK(last == 19); CHECK(first >= 6 && first <= 8); CHECK(foot > 2 * top);  // the foot of the L is at the bottom
  // Text without a color of its own takes that of the text before it
  CGContextClearRect(c, CGRectMake(0, 0, 40, 60));
  CGContextSetFillColorWithColor(c, UIColor.clearColor.CGColor);
  NSMutableAttributedString *cut = [Str(@"I", nil) mutableCopy];
  [cut addAttribute:NSForegroundColorAttributeName value:UIColor.redColor range:NSMakeRange(0, 1)];
  CTLineDraw(LINE(Line(cut)), c);
  CGContextClearRect(c, CGRectMake(0, 0, 40, 60));
  CGContextSetTextPosition(c, 10, 40);
  cut = [Str(@"L", nil) mutableCopy];
  [cut addAttribute:(__bridge NSString *)kCTForegroundColorFromContextAttributeName value:@YES range:NSMakeRange(0, 1)];
  CTLineDraw(LINE(Line(cut)), c);
  int red = 0;
  for (int i = 0; i < 40 * 60; i++) red += p[i * 4] > 200 && p[i * 4 + 1] < 20 && p[i * 4 + 3] > 200;
  CHECK(red > 10);
  CGContextRelease(c); CGColorSpaceRelease(rgb);
}
static id Ruby(NSString *s, CTRubyPosition p, CTRubyAlignment a, CTRubyOverhang o) { return (__bridge_transfer id)CTRubyAnnotationCreateWithAttributes(a, o, p, (__bridge CFStringRef)s, (__bridge CFDictionaryRef) @{}); }
static void ruby(void) {
  NSString *key = (__bridge NSString *)kCTRubyAnnotationAttributeName;
  CFStringRef texts[kCTRubyPositionCount] = {CFSTR("over"), NULL, NULL, CFSTR("beside")};
  id two = (__bridge_transfer id)CTRubyAnnotationCreate(kCTRubyAlignmentEnd, kCTRubyOverhangStart, 0.4, texts);
  two = (__bridge_transfer id)CTRubyAnnotationCreateCopy((__bridge CTRubyAnnotationRef)two);
  CTRubyAnnotationRef r = (__bridge CTRubyAnnotationRef)two;
  CHECK(CTRubyAnnotationGetAlignment(r) == kCTRubyAlignmentEnd); CHECK(CTRubyAnnotationGetOverhang(r) == kCTRubyOverhangStart); NEAR(CTRubyAnnotationGetSizeFactor(r), 0.4, 0);
  CHECK([(__bridge NSString *)CTRubyAnnotationGetTextForPosition(r, kCTRubyPositionInline) isEqual:@"beside"]); CHECK(!CTRubyAnnotationGetTextForPosition(r, kCTRubyPositionAfter));
  CGFloat a, d, a0, d0;
  const double plain = CTLineGetTypographicBounds(LINE(Line(Str(@"WWWW", nil))), &a0, &d0, NULL);
  id over = Line(Str(@"WWWW", @{key : Ruby(@"ii", kCTRubyPositionBefore, kCTRubyAlignmentAuto, kCTRubyOverhangNone)}));
  NEAR(CTLineGetTypographicBounds(LINE(over), &a, &d, NULL), plain, 0.01); CHECK(a > a0 * 1.4); NEAR(d, d0, 0.01);
  CTLineGetTypographicBounds(LINE(Line(Str(@"WWWW", @{key : Ruby(@"ii", kCTRubyPositionAfter, kCTRubyAlignmentAuto, kCTRubyOverhangNone)}))), &a, &d, NULL);
  NEAR(a, a0, 0.01); CHECK(d > d0 + 5);
  CHECK(Width(Line(Str(@"i", @{key : Ruby(@"MMMMMM", kCTRubyPositionBefore, kCTRubyAlignmentAuto, kCTRubyOverhangNone)}))) > 30);
  double wide[3]; CTRubyOverhang how[] = {kCTRubyOverhangAuto, kCTRubyOverhangStart, kCTRubyOverhangNone};
  for (int i = 0; i < 3; i++) {
    NSMutableAttributedString *s = [Str(@"aaaiaaa", nil) mutableCopy];
    [s addAttribute:key value:Ruby(@"MMMM", kCTRubyPositionBefore, kCTRubyAlignmentCenter, how[i]) range:NSMakeRange(3, 1)];
    wide[i] = Width(Line(s));
  }
  CHECK(wide[0] < wide[1] && wide[1] < wide[2]);
  CGRect box = CTLineGetImageBounds(LINE(over), NULL), bare = CTLineGetImageBounds(LINE(Line(Str(@"WWWW", nil))), NULL);
  CHECK(CGRectGetMaxY(box) > CGRectGetMaxY(bare) + 5); NEAR(box.origin.y, bare.origin.y, 0.01);
  // Drawn above the text, and only there
  uint8_t *px = calloc(100 * 60, 4);
  CGColorSpaceRef rgb = CGColorSpaceCreateDeviceRGB();
  CGContextRef c = CGBitmapContextCreate(px, 100, 60, 8, 400, rgb, kCGImageAlphaPremultipliedLast);
  CGContextSetTextPosition(c, 5, 20); CTLineDraw(LINE(over), c);
  int ink = 0; for (int y = 0; y < 40 - (int)a0; y++) for (int x = 0; x < 100; x++) ink += px[y * 400 + x * 4 + 3] > 90;
  CHECK(ink > 3);
  CGContextRelease(c); CGColorSpaceRelease(rgb); free(px);
}

int main(int argc, char **argv) {
  @autoreleasepool {
    fonts(); files(); runs(); positions(); breaking(); truncation(); frames(); bitmap(); drawing(@(argc > 1 ? argv[1] : "/tmp")); ruby();
    printf("%d checks, %d failed\n", checks, failures);
  }
  return failures != 0;
}
