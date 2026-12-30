#import "UIKitPrivate.h"

#pragma mark Traits

@implementation UITraitCollection
static UITraitCollection *gCurrent;
+ (UITraitCollection *)traitCollectionWithUserInterfaceStyle:(UIUserInterfaceStyle)s { return [self simStyle:s elevated:NO]; }
+ (UITraitCollection *)traitCollectionWithPreferredContentSizeCategory:(UIContentSizeCategory)c { return [self simStyle:0 elevated:NO size:SIMSizeIndex(c)]; }
+ (UITraitCollection *)simStyle:(UIUserInterfaceStyle)s elevated:(BOOL)up { return [self simStyle:s elevated:up size:SIMSystemSizeIndex()]; }
+ (UITraitCollection *)simStyle:(UIUserInterfaceStyle)s elevated:(BOOL)up size:(NSInteger)size {
  static UITraitCollection *all[6 * 13];
  if (s < 0 || s > 2) s = 0;
  NSInteger i = s + (up ? 3 : 0) + 6 * (size + 1);
  if (!all[i]) { all[i] = [UITraitCollection new]; all[i]->_userInterfaceStyle = s; all[i]->_userInterfaceLevel = up ? UIUserInterfaceLevelElevated : UIUserInterfaceLevelBase; all[i]->_preferredContentSizeCategory = SIMSizeCategoryAt(size); }
  return all[i];
}
+ (UITraitCollection *)currentTraitCollection { return gCurrent ?: [self traitCollectionWithUserInterfaceStyle:SIMSystemStyle()]; }
+ (void)setCurrentTraitCollection:(UITraitCollection *)t { gCurrent = t; }
- (void)performAsCurrentTraitCollection:(void (NS_NOESCAPE ^)(void))actions {
  UITraitCollection *old = gCurrent;
  gCurrent = self;
  @try { actions(); } @finally { gCurrent = old; }
}
- (id)copyWithZone:(NSZone *)z { return self; }
- (UIUserInterfaceIdiom)userInterfaceIdiom { return UIUserInterfaceIdiomPhone; }
- (UIUserInterfaceSizeClass)horizontalSizeClass { return UIUserInterfaceSizeClassCompact; }
- (UIUserInterfaceSizeClass)verticalSizeClass { return UIUserInterfaceSizeClassRegular; }
- (CGFloat)displayScale { return UIScreen.mainScreen.scale; }
- (UITraitEnvironmentLayoutDirection)layoutDirection { return (UITraitEnvironmentLayoutDirection)UIApplication.sharedApplication.userInterfaceLayoutDirection; }
- (UIDisplayGamut)displayGamut { return UIDisplayGamutSRGB; }
- (UIForceTouchCapability)forceTouchCapability { return UIForceTouchCapabilityUnavailable; }
- (UIAccessibilityContrast)accessibilityContrast { return UIAccessibilityContrastNormal; }
- (UILegibilityWeight)legibilityWeight { return UILegibilityWeightRegular; }
- (BOOL)hasDifferentColorAppearanceComparedToTraitCollection:(UITraitCollection *)o { return o.userInterfaceStyle != _userInterfaceStyle || o.userInterfaceLevel != _userInterfaceLevel; }
@end

#pragma mark UIColor

static double Encode(double v) { return v <= 0.0031308 ? 12.92 * v : 1.055 * pow(v, 1 / 2.4) - 0.055; }
static double Decode(double v) { return v <= 0.04045 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4); }
static void P3ToSRGB(double *p) {
  double r = Decode(p[0]), g = Decode(p[1]), b = Decode(p[2]);
  p[0] = Encode(MAX(0, MIN(1, 1.2249401 * r - 0.2249404 * g)));
  p[1] = Encode(MAX(0, MIN(1, -0.0420569 * r + 1.0420571 * g)));
  p[2] = Encode(MAX(0, MIN(1, -0.0196376 * r - 0.0786361 * g + 1.0982735 * b)));
}

@implementation UIColor {
  CGColorRef _c;
  UIColor * (^_provider)(UITraitCollection *);
  UIImage *_pattern;
  UIColor *_resolved[6];  // last result for each style and level, which also keeps its CGColor alive
}
- (instancetype)initWithRed:(CGFloat)r green:(CGFloat)g blue:(CGFloat)b alpha:(CGFloat)a {
  if ((self = [super init])) _c = CGColorCreateSRGB(r, g, b, a);
  return self;
}
- (instancetype)initWithWhite:(CGFloat)w alpha:(CGFloat)a { return [self initWithRed:w green:w blue:w alpha:a]; }
- (instancetype)initWithDynamicProvider:(UIColor * (^)(UITraitCollection *))p { if ((self = [super init])) _provider = [p copy]; return self; }
- (instancetype)initWithCGColor:(CGColorRef)c {
  const CGFloat *k = CGColorGetComponents(c);
  return k ? [self initWithRed:k[0] green:k[1] blue:k[2] alpha:k[3]] : [self initWithWhite:0 alpha:0];
}
+ (UIColor *)colorWithPatternImage:(UIImage *)i { return [[self alloc] initWithPatternImage:i]; }
- (instancetype)initWithPatternImage:(UIImage *)i {
  // Drawn into one pixel, the image gives its average.
  unsigned char p[4] = {0, 0, 0, 0};
  CGColorSpaceRef s = CGColorSpaceCreateDeviceRGB();
  CGContextRef c = CGBitmapContextCreate(p, 1, 1, 8, 4, s, kCGImageAlphaPremultipliedLast);
  if (c && i.CGImage) CGContextDrawImage(c, CGRectMake(0, 0, 1, 1), i.CGImage);
  CGContextRelease(c);
  CGColorSpaceRelease(s);
  CGFloat a = p[3] / 255.0;
  if ((self = [self initWithRed:a > 0 ? p[0] / 255.0 / a : 0 green:a > 0 ? p[1] / 255.0 / a : 0 blue:a > 0 ? p[2] / 255.0 / a : 0 alpha:a])) _pattern = i;
  return self;
}
- (UIImage *)simPattern { return _pattern; }
- (void)dealloc { CGColorRelease(_c); }
- (id)copyWithZone:(NSZone *)zone { return self; }
- (UIColor *)resolvedColorWithTraitCollection:(UITraitCollection *)t {
  if (!_provider) return self;
  UIColor *c = [_provider(t) resolvedColorWithTraitCollection:t] ?: UIColor.clearColor;
  UIColor *__strong *slot = &_resolved[t.userInterfaceStyle + (t.userInterfaceLevel == UIUserInterfaceLevelElevated ? 3 : 0)];
  if (![*slot isEqual:c]) *slot = c;
  return *slot;
}
- (CGColorRef)CGColor { return _provider ? [self resolvedColorWithTraitCollection:UITraitCollection.currentTraitCollection]->_c : _c; }
- (BOOL)isEqual:(id)o {
  if (o == self) return YES;
  if (![o isKindOfClass:[UIColor class]]) return NO;
  UIColor *c = o;
  return !_provider && !c->_provider && _pattern == c->_pattern && CGColorEqualToColor(_c, c->_c);
}
- (NSUInteger)hash {
  if (_provider) return (NSUInteger)(__bridge void *)self >> 4;
  const CGFloat *k = CGColorGetComponents(_c);
  return (NSUInteger)(k[0] * 255) << 24 ^ (NSUInteger)(k[1] * 255) << 16 ^ (NSUInteger)(k[2] * 255) << 8 ^ (NSUInteger)(k[3] * 255);
}
- (NSString *)description {
  if (_provider) return [NSString stringWithFormat:@"<UIColor dynamic %p>", self];
  const CGFloat *k = CGColorGetComponents(_c);
  return [NSString stringWithFormat:@"<UIColor sRGB %g %g %g %g>", k[0], k[1], k[2], k[3]];
}
+ (UIColor *)colorWithDynamicProvider:(UIColor * (^)(UITraitCollection *))p { return [[self alloc] initWithDynamicProvider:p]; }
+ (UIColor *)colorWithDisplayP3Red:(CGFloat)r green:(CGFloat)g blue:(CGFloat)b alpha:(CGFloat)a { return [[self alloc] initWithDisplayP3Red:r green:g blue:b alpha:a]; }
- (UIColor *)initWithDisplayP3Red:(CGFloat)r green:(CGFloat)g blue:(CGFloat)b alpha:(CGFloat)a {
  CGFloat (^lin)(CGFloat) = ^(CGFloat v) { return v <= 0.04045 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4); };
  CGFloat (^enc)(CGFloat) = ^(CGFloat v) { v = MAX(0, MIN(1, v)); return v <= 0.0031308 ? v * 12.92 : 1.055 * pow(v, 1 / 2.4) - 0.055; };
  r = lin(r); g = lin(g); b = lin(b);
  return [self initWithRed:enc(1.2249401 * r - 0.2249404 * g) green:enc(-0.0420569 * r + 1.0420571 * g) blue:enc(-0.0196376 * r - 0.0786361 * g + 1.0982735 * b) alpha:a];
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
  if (_provider) return [UIColor colorWithDynamicProvider:^(UITraitCollection *t) { return [[self resolvedColorWithTraitCollection:t] colorWithAlphaComponent:a]; }];
  const CGFloat *k = CGColorGetComponents(_c);
  return [UIColor colorWithRed:k[0] green:k[1] blue:k[2] alpha:a];
}
- (BOOL)getWhite:(CGFloat *)w alpha:(CGFloat *)a {
  const CGFloat *k = CGColorGetComponents(self.CGColor);
  if (k[0] != k[1] || k[1] != k[2]) return NO;
  if (w) *w = k[0]; if (a) *a = k[3];
  return YES;
}
- (BOOL)getHue:(CGFloat *)h saturation:(CGFloat *)s brightness:(CGFloat *)v alpha:(CGFloat *)a {
  const CGFloat *k = CGColorGetComponents(self.CGColor);
  CGFloat hi = MAX(k[0], MAX(k[1], k[2])), lo = MIN(k[0], MIN(k[1], k[2])), d = hi - lo, t = 0;
  if (d > 0) t = hi == k[0] ? (k[1] - k[2]) / d : hi == k[1] ? 2 + (k[2] - k[0]) / d : 4 + (k[0] - k[1]) / d;
  if (h) *h = (t < 0 ? t + 6 : t) / 6;
  if (s) *s = hi > 0 ? d / hi : 0;
  if (v) *v = hi;
  if (a) *a = k[3];
  return YES;
}
- (BOOL)getRed:(CGFloat *)r green:(CGFloat *)g blue:(CGFloat *)b alpha:(CGFloat *)a {
  const CGFloat *k = CGColorGetComponents(self.CGColor);
  if (r) *r = k[0]; if (g) *g = k[1]; if (b) *b = k[2]; if (a) *a = k[3];
  return YES;
}
- (void)setFill { CGContextRef c = UIGraphicsGetCurrentContext(); if (c) CGContextSetFillColorWithColor(c, self.CGColor); }
- (void)setStroke { CGContextRef c = UIGraphicsGetCurrentContext(); if (c) CGContextSetStrokeColorWithColor(c, self.CGColor); }
- (void)set { [self setFill]; [self setStroke]; }

#pragma mark Named colours
+ (UIColor *)colorNamed:(NSString *)n { return [self colorNamed:n inBundle:nil compatibleWithTraitCollection:nil]; }
+ (UIColor *)colorNamed:(NSString *)n inBundle:(NSBundle *)b compatibleWithTraitCollection:(UITraitCollection *)t {
  NSArray *variants = SIMAssets(b)[@"colors"][n];
  if (!variants.count) return nil;
  UIColor *c = [UIColor colorWithDynamicProvider:^(UITraitCollection *now) {
    NSDictionary *v = SIMPickAsset(variants, now, 1);
    NSString *system = v[@"system"];
    if (system) {
      SEL s = NSSelectorFromString(system);
      return [UIColor respondsToSelector:s] ? ((UIColor * (*)(id, SEL))[UIColor methodForSelector:s])([UIColor class], s) : UIColor.clearColor;
    }
    NSArray<NSNumber *> *k = v[@"components"];
    double p[4] = {0, 0, 0, 1};
    for (NSUInteger i = 0; i < MIN(k.count, 4); i++) p[i] = k[i].doubleValue;
    NSString *space = v[@"space"];
    if ([space isEqual:@"display-p3"]) P3ToSRGB(p);
    else if ([space hasSuffix:@"linear-srgb"]) for (int i = 0; i < 3; i++) p[i] = Encode(p[i]);
    return [UIColor colorWithRed:p[0] green:p[1] blue:p[2] alpha:p[3]];
  }];
  return t ? [c resolvedColorWithTraitCollection:t] : c;
}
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
#undef COLOR
+ (UIColor *)tintColor { return self.systemBlueColor; }

// iOS 18 light and dark, then iOS 26 and later light and dark, from Apple's published colour tables.
typedef struct { double v[4][4]; } Variants;
static UIColor *System(Variants v) {
  return [UIColor colorWithDynamicProvider:^(UITraitCollection *t) {
    const double *k = v.v[(SIMSystemVersion() >= 26 ? 2 : 0) + (t.userInterfaceStyle == UIUserInterfaceStyleDark)];
    return [UIColor colorWithRed:k[0] / 255 green:k[1] / 255 blue:k[2] / 255 alpha:k[3]];
  }];
}
#define SYSTEM(name, ...) + (UIColor *)name##Color { \
  static UIColor *c; static dispatch_once_t once; dispatch_once(&once, ^{ c = System((Variants){{__VA_ARGS__}}); }); return c; }
SYSTEM(systemRed, {255, 59, 48, 1}, {255, 69, 58, 1}, {255, 56, 60, 1}, {255, 66, 69, 1})
SYSTEM(systemOrange, {255, 149, 0, 1}, {255, 159, 10, 1}, {255, 141, 40, 1}, {255, 146, 48, 1})
SYSTEM(systemYellow, {255, 204, 0, 1}, {255, 214, 10, 1}, {255, 204, 0, 1}, {255, 214, 0, 1})
SYSTEM(systemGreen, {52, 199, 89, 1}, {48, 209, 88, 1}, {52, 199, 89, 1}, {48, 209, 88, 1})
SYSTEM(systemMint, {0, 199, 190, 1}, {99, 230, 226, 1}, {0, 200, 179, 1}, {0, 218, 195, 1})
SYSTEM(systemTeal, {48, 176, 199, 1}, {64, 200, 224, 1}, {0, 195, 208, 1}, {0, 210, 224, 1})
SYSTEM(systemCyan, {50, 173, 230, 1}, {100, 210, 255, 1}, {0, 192, 232, 1}, {60, 211, 254, 1})
SYSTEM(systemBlue, {0, 122, 255, 1}, {10, 132, 255, 1}, {0, 136, 255, 1}, {0, 145, 255, 1})
SYSTEM(systemIndigo, {88, 86, 214, 1}, {94, 92, 230, 1}, {97, 85, 245, 1}, {109, 124, 255, 1})
SYSTEM(systemPurple, {175, 82, 222, 1}, {191, 90, 242, 1}, {203, 48, 224, 1}, {219, 52, 242, 1})
SYSTEM(systemPink, {255, 45, 85, 1}, {255, 55, 95, 1}, {255, 45, 85, 1}, {255, 55, 95, 1})
SYSTEM(systemBrown, {162, 132, 94, 1}, {172, 142, 104, 1}, {172, 127, 94, 1}, {183, 138, 102, 1})
SYSTEM(systemGray, {142, 142, 147, 1}, {142, 142, 147, 1}, {142, 142, 147, 1}, {142, 142, 147, 1})
SYSTEM(systemGray2, {174, 174, 178, 1}, {99, 99, 102, 1}, {174, 174, 178, 1}, {99, 99, 102, 1})
SYSTEM(systemGray3, {199, 199, 204, 1}, {72, 72, 74, 1}, {199, 199, 204, 1}, {72, 72, 74, 1})
SYSTEM(systemGray4, {209, 209, 214, 1}, {58, 58, 60, 1}, {209, 209, 214, 1}, {58, 58, 60, 1})
SYSTEM(systemGray5, {229, 229, 234, 1}, {44, 44, 46, 1}, {229, 229, 234, 1}, {44, 44, 46, 1})
SYSTEM(systemGray6, {242, 242, 247, 1}, {28, 28, 30, 1}, {242, 242, 247, 1}, {28, 28, 30, 1})
SYSTEM(label, {0, 0, 0, 1}, {255, 255, 255, 1}, {0, 0, 0, 1}, {255, 255, 255, 1})
SYSTEM(secondaryLabel, {60, 60, 67, .6}, {235, 235, 245, .6}, {60, 60, 67, .6}, {235, 235, 245, .6})
SYSTEM(tertiaryLabel, {60, 60, 67, .3}, {235, 235, 245, .3}, {60, 60, 67, .3}, {235, 235, 245, .3})
SYSTEM(quaternaryLabel, {60, 60, 67, .18}, {235, 235, 245, .16}, {60, 60, 67, .18}, {235, 235, 245, .16})
SYSTEM(placeholderText, {60, 60, 67, .3}, {235, 235, 245, .3}, {60, 60, 67, .3}, {235, 235, 245, .3})
SYSTEM(separator, {60, 60, 67, .29}, {84, 84, 88, .6}, {60, 60, 67, .29}, {84, 84, 88, .6})
SYSTEM(opaqueSeparator, {198, 198, 200, 1}, {56, 56, 58, 1}, {198, 198, 200, 1}, {56, 56, 58, 1})
SYSTEM(link, {0, 122, 255, 1}, {9, 132, 255, 1}, {0, 122, 255, 1}, {9, 132, 255, 1})
SYSTEM(systemFill, {120, 120, 128, .2}, {120, 120, 128, .36}, {120, 120, 128, .2}, {120, 120, 128, .36})
SYSTEM(secondarySystemFill, {120, 120, 128, .16}, {120, 120, 128, .32}, {120, 120, 128, .16}, {120, 120, 128, .32})
SYSTEM(tertiarySystemFill, {118, 118, 128, .12}, {118, 118, 128, .24}, {118, 118, 128, .12}, {118, 118, 128, .24})
SYSTEM(quaternarySystemFill, {116, 116, 128, .08}, {118, 118, 128, .18}, {116, 116, 128, .08}, {118, 118, 128, .18})
#undef SYSTEM
// Backgrounds, which go a step lighter in a dark sheet.
#define BACKGROUND(name, light, dark, raised) + (UIColor *)name##Color { \
  static UIColor *c; static dispatch_once_t once; \
  dispatch_once(&once, ^{ c = [UIColor colorWithDynamicProvider:^(UITraitCollection *t) { \
    int g = t.userInterfaceStyle != UIUserInterfaceStyleDark ? light : t.userInterfaceLevel == UIUserInterfaceLevelElevated ? raised : dark; \
    return [UIColor colorWithRed:g / 255.0 green:g / 255.0 blue:(g == 242 ? 247 : g == 0 || g == 255 ? g : g + 2) / 255.0 alpha:1]; }]; }); return c; }
BACKGROUND(systemBackground, 255, 0, 28)
BACKGROUND(secondarySystemBackground, 242, 28, 44)
BACKGROUND(tertiarySystemBackground, 255, 44, 58)
BACKGROUND(systemGroupedBackground, 242, 0, 28)
BACKGROUND(secondarySystemGroupedBackground, 255, 28, 44)
BACKGROUND(tertiarySystemGroupedBackground, 242, 44, 58)
#undef BACKGROUND
@end
