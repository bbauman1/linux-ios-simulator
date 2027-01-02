// Small names that apps use now and then.
#import "UIKitPrivate.h"
#import <UIKit/UIMoreNames.h>
#import <objc/runtime.h>
extern NSString *SIMPhotosFolder(void);
void SIMBeforeAddingPhotos(void (^then)(NSError *refused));

NSString *NSStringFromCGVector(CGVector v) { return [NSString stringWithFormat:@"{%.17g, %.17g}", v.dx, v.dy]; }
NSString *NSStringFromCGAffineTransform(CGAffineTransform t) { return [NSString stringWithFormat:@"[%.17g, %.17g, %.17g, %.17g, %.17g, %.17g]", t.a, t.b, t.c, t.d, t.tx, t.ty]; }
NSString *NSStringFromDirectionalEdgeInsets(NSDirectionalEdgeInsets i) { return [NSString stringWithFormat:@"{%.17g, %.17g, %.17g, %.17g}", i.top, i.leading, i.bottom, i.trailing]; }
NSString *NSStringFromUIOffset(UIOffset o) { return [NSString stringWithFormat:@"{%.17g, %.17g}", o.horizontal, o.vertical]; }

// The numbers in the text, whatever is around them. All zeros if there are too few.
static void Numbers(NSString *s, int n, double *out) {
  // strtod, because GNUstep's scanner loses the last digits.
  const char *c = s.UTF8String ?: "";
  int i = 0;
  for (; i < n; i++) {
    char *end;
    c += strspn(c, "{}[], \t\n");
    out[i] = strtod(c, &end);
    if (end == c) break;
    c = end;
  }
  if (i < n) memset(out, 0, sizeof(double) * n);
}
CGPoint CGPointFromString(NSString *s) { double v[2]; Numbers(s, 2, v); return CGPointMake(v[0], v[1]); }
CGVector CGVectorFromString(NSString *s) { double v[2]; Numbers(s, 2, v); return CGVectorMake(v[0], v[1]); }
CGSize CGSizeFromString(NSString *s) { double v[2]; Numbers(s, 2, v); return CGSizeMake(v[0], v[1]); }
CGRect CGRectFromString(NSString *s) { double v[4]; Numbers(s, 4, v); return CGRectMake(v[0], v[1], v[2], v[3]); }
CGAffineTransform CGAffineTransformFromString(NSString *s) { double v[6]; Numbers(s, 6, v); return CGAffineTransformMake(v[0], v[1], v[2], v[3], v[4], v[5]); }
UIEdgeInsets UIEdgeInsetsFromString(NSString *s) { double v[4]; Numbers(s, 4, v); return UIEdgeInsetsMake(v[0], v[1], v[2], v[3]); }
NSDirectionalEdgeInsets NSDirectionalEdgeInsetsFromString(NSString *s) { double v[4]; Numbers(s, 4, v); return NSDirectionalEdgeInsetsMake(v[0], v[1], v[2], v[3]); }
UIOffset UIOffsetFromString(NSString *s) { double v[2]; Numbers(s, 2, v); return UIOffsetMake(v[0], v[1]); }

static void Blended(CGBlendMode m, void (^draw)(CGContextRef)) {
  CGContextRef c = UIGraphicsGetCurrentContext();
  if (!c) return;
  CGContextSaveGState(c);
  CGContextSetBlendMode(c, m);
  draw(c);
  CGContextRestoreGState(c);
}
void UIRectFillUsingBlendMode(CGRect r, CGBlendMode m) { Blended(m, ^(CGContextRef c) { CGContextFillRect(c, r); }); }
// One point wide, inside the rectangle, in the fill color.
void UIRectFrameUsingBlendMode(CGRect r, CGBlendMode m) {
  Blended(m, ^(CGContextRef c) {
    CGFloat w = r.size.width, h = r.size.height, x = r.origin.x, y = r.origin.y;
    if (w <= 2 || h <= 2) { CGContextFillRect(c, r); return; }
    CGContextFillRect(c, CGRectMake(x, y, w, 1));
    CGContextFillRect(c, CGRectMake(x, y + h - 1, w, 1));
    CGContextFillRect(c, CGRectMake(x, y + 1, 1, h - 2));
    CGContextFillRect(c, CGRectMake(x + w - 1, y + 1, 1, h - 2));
  });
}
void UIRectFrame(CGRect r) { UIRectFrameUsingBlendMode(r, kCGBlendModeCopy); }
void UIRectClip(CGRect r) { CGContextRef c = UIGraphicsGetCurrentContext(); if (c) CGContextClipToRect(c, r); }

@implementation UIActivityItemProvider { id _made; }
- (instancetype)initWithPlaceholderItem:(id)p { if ((self = [super init])) _placeholderItem = p; return self; }
- (id)item { return _placeholderItem; }
- (void)main { _made = self.item; }
- (id)activityViewControllerPlaceholderItem:(UIActivityViewController *)c { return _placeholderItem; }
- (id)activityViewController:(UIActivityViewController *)c itemForActivityType:(UIActivityType)t {
  _activityType = [t copy];
  [self main];  // here, not on a queue, so that the activity gets it at once
  return _made;
}
@end

@implementation UISearchContainerViewController
- (instancetype)initWithSearchController:(UISearchController *)s { if ((self = [super initWithNibName:nil bundle:nil])) _searchController = s; return self; }
- (void)viewDidLoad {
  [super viewDidLoad];
  [self.view addSubview:_searchController.searchBar];
  UIViewController *r = _searchController.searchResultsController;
  if (r) { [self.view insertSubview:r.view atIndex:0]; }
}
- (void)viewDidLayoutSubviews {
  [super viewDidLayoutSubviews];
  UISearchBar *b = _searchController.searchBar;
  CGFloat top = self.view.safeAreaInsets.top, w = self.view.bounds.size.width, h = [b sizeThatFits:CGSizeMake(w, 0)].height;
  b.frame = CGRectMake(0, top, w, h);
  _searchController.searchResultsController.viewIfLoaded.frame = CGRectMake(0, top + h, w, MAX(0, self.view.bounds.size.height - top - h));
}
@end

NSString *const UIApplicationOpenNotificationSettingsURLString = @"app-settings:notifications";
NSAttributedStringKey const UIAccessibilitySpeechAttributePunctuation = @"UIAccessibilitySpeechAttributePunctuation",
  UIAccessibilitySpeechAttributeLanguage = @"UIAccessibilitySpeechAttributeLanguage", UIAccessibilitySpeechAttributePitch = @"UIAccessibilitySpeechAttributePitch",
  UIAccessibilitySpeechAttributeQueueAnnouncement = @"UIAccessibilitySpeechAttributeQueueAnnouncement",
  UIAccessibilitySpeechAttributeIPANotation = @"UIAccessibilitySpeechAttributeIPANotation", UIAccessibilitySpeechAttributeSpellOut = @"UIAccessibilitySpeechAttributeSpellOut",
  UIAccessibilitySpeechAttributeAnnouncementPriority = @"UIAccessibilitySpeechAttributeAnnouncementPriority",
  UIAccessibilityTextAttributeHeadingLevel = @"UIAccessibilityTextAttributeHeadingLevel", UIAccessibilityTextAttributeCustom = @"UIAccessibilityTextAttributeCustom",
  UIAccessibilityTextAttributeContext = @"UIAccessibilityTextAttributeContext";
UIAccessibilityPriority const UIAccessibilityPriorityHigh = @"UIAccessibilityPriorityHigh", UIAccessibilityPriorityDefault = @"UIAccessibilityPriorityDefault",
  UIAccessibilityPriorityLow = @"UIAccessibilityPriorityLow";
UIAccessibilityTextualContext const UIAccessibilityTextualContextWordProcessing = @"UIAccessibilityTextualContextWordProcessing",
  UIAccessibilityTextualContextNarrative = @"UIAccessibilityTextualContextNarrative", UIAccessibilityTextualContextMessaging = @"UIAccessibilityTextualContextMessaging",
  UIAccessibilityTextualContextSpreadsheet = @"UIAccessibilityTextualContextSpreadsheet", UIAccessibilityTextualContextFileSystem = @"UIAccessibilityTextualContextFileSystem",
  UIAccessibilityTextualContextSourceCode = @"UIAccessibilityTextualContextSourceCode", UIAccessibilityTextualContextConsole = @"UIAccessibilityTextualContextConsole";
NSTextEffectStyle const NSTextEffectLetterpressStyle = @"_UIKitNewLetterpressStyle";

UIConfigurationColorTransformer const UIConfigurationColorTransformerGrayscale = ^UIColor *(UIColor *c) {
  return [UIColor colorWithDynamicProvider:^UIColor *(UITraitCollection *t) {
    CGFloat r = 0, g = 0, b = 0, a = 0;
    [[c resolvedColorWithTraitCollection:t] getRed:&r green:&g blue:&b alpha:&a];
    return [UIColor colorWithWhite:0.2126 * r + 0.7152 * g + 0.0722 * b alpha:a];
  }];
};
UIConfigurationColorTransformer const UIConfigurationColorTransformerPreferredTint = ^UIColor *(UIColor *c) { return UIColor.tintColor; };
UIConfigurationColorTransformer const UIConfigurationColorTransformerMonochromeTint = ^UIColor *(UIColor *c) { return UIColor.tintColor; };

BOOL UIVideoAtPathIsCompatibleWithSavedPhotosAlbum(NSString *p) {
  return [@[ @"mov", @"mp4", @"m4v" ] containsObject:p.pathExtension.lowercaseString ?: @""] && [NSFileManager.defaultManager isReadableFileAtPath:p];
}
static void SaveVideo(NSString *from, id target, SEL done, void *context);
void UISaveVideoAtPathToSavedPhotosAlbum(NSString *from, id target, SEL done, void *context) {
  SIMBeforeAddingPhotos(^(NSError *refused) {
    if (!refused) SaveVideo(from, target, done, context);
    else if (target && done) ((void (*)(id, SEL, NSString *, NSError *, void *))[target methodForSelector:done])(target, done, from, refused, context);
  });
}
static void SaveVideo(NSString *from, id target, SEL done, void *context) {
  NSString *dir = SIMPhotosFolder(), *path = nil;
  NSFileManager *fm = NSFileManager.defaultManager;
  NSError *error = nil;
  for (int n = 1; !path || [fm fileExistsAtPath:path]; n++) path = [dir stringByAppendingPathComponent:[NSString stringWithFormat:@"IMG_%04d.%@", n, from.pathExtension.uppercaseString ?: @"MOV"]];
  if ([fm createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:&error]) [fm copyItemAtPath:from toPath:path error:&error];
  if (!target || !done) return;
  dispatch_async(dispatch_get_main_queue(), ^{ ((void (*)(id, SEL, NSString *, NSError *, void *))[target methodForSelector:done])(target, done, from, error, context); });
}

#pragma mark Highlighted text
NSTextHighlightStyle const NSTextHighlightStyleDefault = @"NSTextHighlightStyleDefault";
NSTextHighlightColorScheme const NSTextHighlightColorSchemeDefault = @"NSTextHighlightColorSchemeDefault", NSTextHighlightColorSchemePurple = @"NSTextHighlightColorSchemePurple",
    NSTextHighlightColorSchemePink = @"NSTextHighlightColorSchemePink", NSTextHighlightColorSchemeOrange = @"NSTextHighlightColorSchemeOrange",
    NSTextHighlightColorSchemeMint = @"NSTextHighlightColorSchemeMint", NSTextHighlightColorSchemeBlue = @"NSTextHighlightColorSchemeBlue";
NSAttributedStringKey const NSTextHighlightStyleAttributeName = @"NSTextHighlightStyle", NSTextHighlightColorSchemeAttributeName = @"NSTextHighlightColorScheme";
UIColor *SIMHighlightColor(NSDictionary *a) {
  if (!a[NSTextHighlightStyleAttributeName]) return nil;
  NSString *s = a[NSTextHighlightColorSchemeAttributeName];
  UIColor *c = [s isEqual:NSTextHighlightColorSchemePurple] ? UIColor.systemPurpleColor : [s isEqual:NSTextHighlightColorSchemePink] ? UIColor.systemPinkColor
      : [s isEqual:NSTextHighlightColorSchemeOrange] ? UIColor.systemOrangeColor : [s isEqual:NSTextHighlightColorSchemeMint] ? UIColor.systemMintColor
      : [s isEqual:NSTextHighlightColorSchemeBlue] ? UIColor.systemBlueColor : UIApplication.sharedApplication.keyWindow.tintColor ?: UIColor.systemBlueColor;
  return [[c resolvedColorWithTraitCollection:UITraitCollection.currentTraitCollection] colorWithAlphaComponent:0.25];
}

#pragma mark Traits, focus, large text
@implementation UITraitCollection (UIMoreTraits)
- (UIUserInterfaceActiveAppearance)activeAppearance { return UIUserInterfaceActiveAppearanceActive; }
- (UISceneCaptureState)sceneCaptureState { return UISceneCaptureStateInactive; }
@end
@implementation UITableViewFocusUpdateContext
@end
@implementation UICollectionViewFocusUpdateContext
@end
@implementation UIImageView (UIAccessibilityContentSizeCategoryImageAdjusting)
static char kGrows;
- (BOOL)adjustsImageSizeForAccessibilityContentSizeCategory { return [objc_getAssociatedObject(self, &kGrows) boolValue]; }
- (void)setAdjustsImageSizeForAccessibilityContentSizeCategory:(BOOL)a { objc_setAssociatedObject(self, &kGrows, @(a), OBJC_ASSOCIATION_RETAIN_NONATOMIC); [self invalidateIntrinsicContentSize]; }
@end
static char kPointer;
@implementation UIButton (UIPointerStyle)
- (UIButtonPointerStyleProvider)pointerStyleProvider { return objc_getAssociatedObject(self, &kPointer); }
- (void)setPointerStyleProvider:(UIButtonPointerStyleProvider)p { objc_setAssociatedObject(self, &kPointer, p, OBJC_ASSOCIATION_COPY_NONATOMIC); }
@end
@implementation UIButton (UIAccessibilityContentSizeCategoryImageAdjusting)
- (BOOL)adjustsImageSizeForAccessibilityContentSizeCategory { return self.imageView.adjustsImageSizeForAccessibilityContentSizeCategory; }
- (void)setAdjustsImageSizeForAccessibilityContentSizeCategory:(BOOL)a { self.imageView.adjustsImageSizeForAccessibilityContentSizeCategory = a; }
@end
@implementation UIPreviewInteraction
- (instancetype)initWithView:(UIView *)v { if ((self = [super init])) _view = v; return self; }
- (CGPoint)locationInCoordinateSpace:(id<UICoordinateSpace>)s { return CGPointZero; }
- (void)cancelInteraction {}
@end

#pragma mark Vertical bars
@implementation UITraitCollection (UITraitLists)
+ (NSArray<UITrait> *)systemTraitsAffectingColorAppearance {
  return @[ UITraitUserInterfaceIdiom.class, UITraitUserInterfaceStyle.class, UITraitUserInterfaceLevel.class, UITraitDisplayGamut.class, UITraitAccessibilityContrast.class ];
}
+ (NSArray<UITrait> *)systemTraitsAffectingImageLookup {
  return [self.systemTraitsAffectingColorAppearance arrayByAddingObjectsFromArray:@[ UITraitHorizontalSizeClass.class, UITraitVerticalSizeClass.class, UITraitDisplayScale.class, UITraitLayoutDirection.class,
                                                                                     UITraitPreferredContentSizeCategory.class ]];
}
+ (NSArray<UITrait> *)systemTraitsAffectingVerticalBarEdge { return @[ UITraitVerticalBarEdge.class ]; }
@end
@implementation UITraitCollection (UIVerticalBar)
- (UIVerticalBarEdge)verticalBarEdge { return UIVerticalBarEdgeUnspecified; }
@end
@implementation UIViewController (UIVerticalBar)
- (UIVerticalBarBehavior)preferredVerticalBarBehavior { return UIVerticalBarBehaviorAutomatic; }
- (void)setNeedsUpdateOfVerticalBarBehavior {}
- (void)setNeedsUpdateOfVerticalBarConfiguration {}
- (UIViewController *)childViewControllerForPreferredVerticalBarBehavior { return nil; }
@end
@implementation UIBarButtonItem (UIVerticalBar)
- (UIBarButtonItemVisibilityPriority)visibilityPriority { return [objc_getAssociatedObject(self, @selector(visibilityPriority)) integerValue]; }
- (void)setVisibilityPriority:(UIBarButtonItemVisibilityPriority)p { objc_setAssociatedObject(self, @selector(visibilityPriority), @(p), OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (UIBarButtonItemAxisBehavior)axisBehavior { return [objc_getAssociatedObject(self, @selector(axisBehavior)) integerValue]; }
- (void)setAxisBehavior:(UIBarButtonItemAxisBehavior)b { objc_setAssociatedObject(self, @selector(axisBehavior), @(b), OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
@end
@implementation UIBarButtonItem (UISpringLoadedInteractionSupport)
- (BOOL)isSpringLoaded { return [objc_getAssociatedObject(self, @selector(isSpringLoaded)) boolValue]; }
- (void)setSpringLoaded:(BOOL)s { objc_setAssociatedObject(self, @selector(isSpringLoaded), @(s), OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
@end
@implementation UINavigationController (UIBarContainerBehavior)
- (UIBarContainerBehavior)barContainerBehavior { return [objc_getAssociatedObject(self, @selector(barContainerBehavior)) integerValue]; }
- (void)setBarContainerBehavior:(UIBarContainerBehavior)b { objc_setAssociatedObject(self, @selector(barContainerBehavior), @(b), OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
@end

#pragma mark Identifiers
// The methods are NSObject's. These make the classes say at run time that they have them, for `as? UIAccessibilityIdentification`.
@implementation UIView (UIAccessibilityIdentification)
@end
@implementation UIBarItem (UIAccessibilityIdentification)
@end
@implementation UIAlertAction (UIAccessibilityIdentification)
@end
@implementation UIMenuElement (UIAccessibilityIdentification)
@end
@implementation UIAccessibilityElement (UIAccessibilityIdentification)
@end
@implementation UIImage (UIAccessibilityIdentification)
@end

@implementation UITextInputContext
+ (instancetype)currentInputContext { return [UIApplication.sharedApplication.simFirstResponder conformsToProtocol:@protocol(UIKeyInput)] ? [self new] : nil; }
@end
