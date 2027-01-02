#import "UIKitPrivate.h"

// Dynamic Type: the text size setting, and fonts that follow it.
#define CAT(n, v) UIContentSizeCategory const UIContentSizeCategory##n = @v;
CAT(Unspecified, "_UICTContentSizeCategoryUnspecified") CAT(ExtraSmall, "UICTContentSizeCategoryXS") CAT(Small, "UICTContentSizeCategoryS")
CAT(Medium, "UICTContentSizeCategoryM") CAT(Large, "UICTContentSizeCategoryL") CAT(ExtraLarge, "UICTContentSizeCategoryXL")
CAT(ExtraExtraLarge, "UICTContentSizeCategoryXXL") CAT(ExtraExtraExtraLarge, "UICTContentSizeCategoryXXXL")
CAT(AccessibilityMedium, "UICTContentSizeCategoryAccessibilityM") CAT(AccessibilityLarge, "UICTContentSizeCategoryAccessibilityL")
CAT(AccessibilityExtraLarge, "UICTContentSizeCategoryAccessibilityXL") CAT(AccessibilityExtraExtraLarge, "UICTContentSizeCategoryAccessibilityXXL")
CAT(AccessibilityExtraExtraExtraLarge, "UICTContentSizeCategoryAccessibilityXXXL")
#undef CAT
NSNotificationName const UIContentSizeCategoryDidChangeNotification = @"UIContentSizeCategoryDidChangeNotification";
NSString *const UIContentSizeCategoryNewValueKey = @"UIContentSizeCategoryNewValueKey";

static NSArray<NSString *> *Categories(void) {
  static NSArray *all; static dispatch_once_t once;
  dispatch_once(&once, ^{
    all = @[ UIContentSizeCategoryExtraSmall, UIContentSizeCategorySmall, UIContentSizeCategoryMedium, UIContentSizeCategoryLarge,
             UIContentSizeCategoryExtraLarge, UIContentSizeCategoryExtraExtraLarge, UIContentSizeCategoryExtraExtraExtraLarge,
             UIContentSizeCategoryAccessibilityMedium, UIContentSizeCategoryAccessibilityLarge, UIContentSizeCategoryAccessibilityExtraLarge,
             UIContentSizeCategoryAccessibilityExtraExtraLarge, UIContentSizeCategoryAccessibilityExtraExtraExtraLarge ];
  });
  return all;
}
enum { kLarge = 3, kFirstAccessibility = 7 };
static NSInteger Index(NSString *c) { NSUInteger i = c ? [Categories() indexOfObject:c] : NSNotFound; return i == NSNotFound ? -1 : (NSInteger)i; }
BOOL UIContentSizeCategoryIsAccessibilityCategory(UIContentSizeCategory c) { return Index(c) >= kFirstAccessibility; }
NSComparisonResult UIContentSizeCategoryCompareToCategory(UIContentSizeCategory a, UIContentSizeCategory b) {
  NSInteger i = Index(a), j = Index(b);
  return i < j ? NSOrderedAscending : i > j ? NSOrderedDescending : NSOrderedSame;
}

static NSInteger gCategory = -1;
// The launch argument that Apple's simulator takes: -UIPreferredContentSizeCategoryName UICTContentSizeCategoryXL
NSInteger SIMSystemSizeIndex(void) {
  if (gCategory < 0) {
    gCategory = Index([NSUserDefaults.standardUserDefaults stringForKey:@"UIPreferredContentSizeCategoryName"]);
    if (gCategory < 0) gCategory = kLarge;
  }
  return gCategory;
}
UIContentSizeCategory SIMSizeCategoryAt(NSInteger i) { return i < 0 ? UIContentSizeCategoryUnspecified : Categories()[i]; }
NSInteger SIMSizeIndex(UIContentSizeCategory c) { return Index(c); }
BOOL SIMAccessibilitySizes(void) { return SIMSystemSizeIndex() >= kFirstAccessibility; }
void SIMHostSetContentSizeCategory(UIContentSizeCategory c) {
  NSInteger i = Index(c);
  NSCAssert(i >= 0, @"Unknown text size %@", c);
  if (i < 0 || i == SIMSystemSizeIndex()) return;
  gCategory = i;
  SIMSceneTraitsChanged();
  for (UIWindow *w in UIApplication.sharedApplication.simWindows) [w simUpdateTraits];
  [NSNotificationCenter.defaultCenter postNotificationName:UIContentSizeCategoryDidChangeNotification object:UIApplication.sharedApplication
                                                  userInfo:@{UIContentSizeCategoryNewValueKey : c}];
}

// Point size and leading, from the Human Interface Guidelines. Measured otherwise: 36 for title 1 at XL, 51 for the headline at AX4, 29 for caption 2 at AX2.
typedef struct { uint8_t size, line; } Size;
static const Size kSizes[12][11] = {
    // Large title, titles 1 to 3, headline, body, callout, subheadline, footnote, captions 1 and 2
    {{31, 38}, {25, 31}, {19, 24}, {17, 22}, {14, 19}, {14, 19}, {13, 18}, {12, 16}, {12, 16}, {11, 13}, {11, 13}},  // XS
    {{32, 39}, {26, 32}, {20, 25}, {18, 23}, {15, 20}, {15, 20}, {14, 19}, {13, 18}, {12, 16}, {11, 13}, {11, 13}},  // S
    {{33, 40}, {27, 33}, {21, 26}, {19, 24}, {16, 21}, {16, 21}, {15, 20}, {14, 19}, {12, 16}, {11, 13}, {11, 13}},  // M
    {{34, 41}, {28, 34}, {22, 28}, {20, 25}, {17, 22}, {17, 22}, {16, 21}, {15, 20}, {13, 18}, {12, 16}, {11, 13}},  // L
    {{36, 43}, {30, 36}, {24, 30}, {22, 28}, {19, 24}, {19, 24}, {18, 23}, {17, 22}, {15, 20}, {14, 19}, {13, 18}},  // XL
    {{38, 46}, {32, 39}, {26, 32}, {24, 30}, {21, 26}, {21, 26}, {20, 25}, {19, 24}, {17, 22}, {16, 21}, {15, 20}},  // XXL
    {{40, 48}, {34, 41}, {28, 34}, {26, 32}, {23, 29}, {23, 29}, {22, 28}, {21, 28}, {19, 24}, {18, 23}, {17, 22}},  // XXXL
    {{44, 52}, {38, 46}, {34, 41}, {31, 38}, {28, 34}, {28, 34}, {26, 32}, {25, 31}, {23, 29}, {22, 29}, {20, 25}},  // AX1
    {{48, 57}, {43, 51}, {39, 47}, {37, 44}, {33, 40}, {33, 40}, {32, 39}, {30, 37}, {27, 33}, {26, 32}, {24, 29}},  // AX2
    {{52, 61}, {48, 57}, {44, 52}, {43, 51}, {40, 48}, {40, 48}, {38, 46}, {36, 43}, {33, 40}, {32, 39}, {29, 35}},  // AX3
    {{56, 66}, {53, 62}, {50, 59}, {49, 58}, {47, 51}, {47, 56}, {44, 52}, {42, 50}, {38, 46}, {37, 44}, {34, 41}},  // AX4
    {{60, 70}, {58, 68}, {56, 66}, {55, 65}, {53, 62}, {53, 62}, {51, 60}, {49, 58}, {44, 52}, {43, 51}, {40, 48}},  // AX5
};
static Size SizeFor(NSString *style, NSInteger category) {
  static NSArray *styles; static dispatch_once_t once;
  dispatch_once(&once, ^{
    styles = @[ UIFontTextStyleLargeTitle, UIFontTextStyleTitle1, UIFontTextStyleTitle2, UIFontTextStyleTitle3, UIFontTextStyleHeadline, UIFontTextStyleBody,
                UIFontTextStyleCallout, UIFontTextStyleSubheadline, UIFontTextStyleFootnote, UIFontTextStyleCaption1, UIFontTextStyleCaption2 ];
  });
  // Apple describes these two as larger, bold titles. Their sizes are guesses: 36 and 28 points at the usual text size.
  BOOL largest = [style isEqualToString:UIFontTextStyleExtraLargeTitle];
  if (largest || [style isEqualToString:UIFontTextStyleExtraLargeTitle2]) {
    Size z = kSizes[category < 0 ? kLarge : category][0]; double k = (largest ? 36 : 28) / 34.0;
    return (Size){round(z.size * k), round(z.line * k)};
  }
  NSUInteger i = style ? [styles indexOfObject:style] : NSNotFound;
  return kSizes[category < 0 ? kLarge : category][i == NSNotFound ? 5 : i];
}
static NSInteger IndexIn(UITraitCollection *t) { NSInteger i = t ? Index(t.preferredContentSizeCategory) : -1; return i < 0 ? SIMSystemSizeIndex() : i; }

UIFont *SIMPreferredFont(UIFontTextStyle style, UITraitCollection *t) {
  NSInteger now = IndexIn(t);
  Size z = SizeFor(style, now);
  UIFont *f = [UIFont systemFontOfSize:z.size weight:[style isEqualToString:UIFontTextStyleHeadline] ? UIFontWeightSemibold : [style hasPrefix:UIFontTextStyleExtraLargeTitle] ? UIFontWeightBold : UIFontWeightRegular];
  f.simLineGap = MAX(0, z.line - f.lineHeight);
  [f simSetTextStyle:style];
  f.simForSize = ^(NSInteger i) { return i == now ? (UIFont *)nil : SIMPreferredFont(style, [UITraitCollection simStyle:0 elevated:NO size:i]); };
  return f;
}
UIFont *SIMFontIn(UIFont *f, UITraitCollection *t) { return f.simForSize ? f.simForSize(IndexIn(t)) ?: f : f; }

@implementation UIFontMetrics { NSString *_style; }
+ (UIFontMetrics *)defaultMetrics { return [self metricsForTextStyle:UIFontTextStyleBody]; }
+ (instancetype)metricsForTextStyle:(UIFontTextStyle)s { return [[self alloc] initForTextStyle:s]; }
- (instancetype)initForTextStyle:(UIFontTextStyle)s { if ((self = [super init])) _style = [s copy]; return self; }
// Measured: numbers grow as the space between lines does, not as the letters do, and a font gets a whole size.
- (CGFloat)simScale:(NSInteger)i { return (CGFloat)SizeFor(_style, i).line / SizeFor(_style, kLarge).line; }
- (UIFont *)scaledFontForFont:(UIFont *)f { return [self scaledFontForFont:f maximumPointSize:0 compatibleWithTraitCollection:nil]; }
- (UIFont *)scaledFontForFont:(UIFont *)f maximumPointSize:(CGFloat)m { return [self scaledFontForFont:f maximumPointSize:m compatibleWithTraitCollection:nil]; }
- (UIFont *)scaledFontForFont:(UIFont *)f compatibleWithTraitCollection:(UITraitCollection *)t { return [self scaledFontForFont:f maximumPointSize:0 compatibleWithTraitCollection:t]; }
- (UIFont *)scaledFontForFont:(UIFont *)font maximumPointSize:(CGFloat)most compatibleWithTraitCollection:(UITraitCollection *)t {
  // Only fonts that came from here are refused. One for a text style is scaled again.
  static char scaled;
  if (objc_getAssociatedObject(font, &scaled)) [NSException raise:NSInvalidArgumentException format:@"The font is already scaled"];
  NSInteger now = IndexIn(t);
  CGFloat s = now == kLarge ? font.pointSize : round(font.pointSize * [self simScale:now]);
  UIFont *f = [font fontWithSize:most > 0 ? MIN(s, most) : s];
  f.simForSize = ^(NSInteger i) { return i == now ? (UIFont *)nil : [self scaledFontForFont:font maximumPointSize:most compatibleWithTraitCollection:[UITraitCollection simStyle:0 elevated:NO size:i]]; };
  objc_setAssociatedObject(f, &scaled, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
  return f;
}
- (CGFloat)scaledValueForValue:(CGFloat)v { return [self scaledValueForValue:v compatibleWithTraitCollection:nil]; }
- (CGFloat)scaledValueForValue:(CGFloat)v compatibleWithTraitCollection:(UITraitCollection *)t {
  CGFloat k = UIScreen.mainScreen.scale;
  return round(v * [self simScale:IndexIn(t)] * k) / k;
}
@end

@implementation UIApplication (UIContentSizeCategory)
- (UIContentSizeCategory)preferredContentSizeCategory { return SIMSizeCategoryAt(SIMSystemSizeIndex()); }
@end
