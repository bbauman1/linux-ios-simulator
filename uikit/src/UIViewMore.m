#import "UIKitPrivate.h"
#import <UIKit/UIViewMore.h>
#import <UIKit/UIInputView.h>
#import <UIKit/UILocalizedIndexedCollation.h>
#import <objc/runtime.h>
#define KEPT(type, get, set, policy) \
- (type)get { return objc_getAssociatedObject(self, @selector(get)); } \
- (void)set:(type)v { objc_setAssociatedObject(self, @selector(get), v, policy); }
#define KEPT_BOOL(get, set) \
- (BOOL)get { return [objc_getAssociatedObject(self, @selector(get)) boolValue]; } \
- (void)set:(BOOL)v { objc_setAssociatedObject(self, @selector(get), @(v), OBJC_ASSOCIATION_RETAIN_NONATOMIC); }

@implementation UIView (UIViewMore)
+ (UIUserInterfaceLayoutDirection)userInterfaceLayoutDirectionForSemanticContentAttribute:(UISemanticContentAttribute)a { return [self userInterfaceLayoutDirectionForSemanticContentAttribute:a relativeToLayoutDirection:UIApplication.sharedApplication.userInterfaceLayoutDirection]; }
+ (UIUserInterfaceLayoutDirection)userInterfaceLayoutDirectionForSemanticContentAttribute:(UISemanticContentAttribute)a relativeToLayoutDirection:(UIUserInterfaceLayoutDirection)d {
  return a == UISemanticContentAttributeUnspecified ? d : a == UISemanticContentAttributeForceRightToLeft ? UIUserInterfaceLayoutDirectionRightToLeft : UIUserInterfaceLayoutDirectionLeftToRight;
}
- (UIUserInterfaceLayoutDirection)effectiveUserInterfaceLayoutDirection { return [UIView userInterfaceLayoutDirectionForSemanticContentAttribute:self.semanticContentAttribute]; }
+ (void)performSystemAnimation:(UISystemAnimation)x onViews:(NSArray<UIView *> *)views options:(UIViewAnimationOptions)o animations:(void (^)(void))also completion:(void (^)(BOOL))done {
  [UIView animateWithDuration:0.3 delay:0 options:o animations:^{
    for (UIView *v in views) { v.alpha = 0; v.transform = CGAffineTransformScale(v.transform, 0.1, 0.1); }
    if (also) also();
  } completion:^(BOOL f) { for (UIView *v in views) [v removeFromSuperview]; if (done) done(f); }];
}
- (UITraitOverrides *)traitOverrides { return SIMOverridesOf(self, YES); }
- (void)setTraitOverrides:(UITraitOverrides *)o {}
- (UIContentSizeCategory)minimumContentSizeCategory { return objc_getAssociatedObject(self, @selector(minimumContentSizeCategory)); }
- (NSString *)appliedContentSizeCategoryLimitsDescription {
  NSMutableArray *lines = [NSMutableArray array];
  for (UIView *v = self; v; v = v.superview)
    if (v.minimumContentSizeCategory || v.maximumContentSizeCategory)
      [lines addObject:[NSString stringWithFormat:@"%@: from %@ to %@", v.class, v.minimumContentSizeCategory ?: @"any", v.maximumContentSizeCategory ?: @"any"]];
  return lines.count ? [lines componentsJoinedByString:@"\n"] : @"no limits";
}
- (UIContentSizeCategory)maximumContentSizeCategory { return objc_getAssociatedObject(self, @selector(maximumContentSizeCategory)); }
- (void)setMinimumContentSizeCategory:(UIContentSizeCategory)c { objc_setAssociatedObject(self, @selector(minimumContentSizeCategory), c, OBJC_ASSOCIATION_COPY_NONATOMIC); SIMAnyOverrides = YES; [self simUpdateTraits]; }
- (void)setMaximumContentSizeCategory:(UIContentSizeCategory)c { objc_setAssociatedObject(self, @selector(maximumContentSizeCategory), c, OBJC_ASSOCIATION_COPY_NONATOMIC); SIMAnyOverrides = YES; [self simUpdateTraits]; }
- (BOOL)canBecomeFocused { return NO; }
- (BOOL)isFocused { return NO; }
KEPT(NSString *, focusGroupIdentifier, setFocusGroupIdentifier, OBJC_ASSOCIATION_COPY_NONATOMIC)
KEPT(NSString *, restorationIdentifier, setRestorationIdentifier, OBJC_ASSOCIATION_COPY_NONATOMIC)
@end
@implementation UIWindowScene (UIWindowSceneMore)
- (void)simUpdateTraits { SIMSceneTraitsChanged(); for (UIWindow *w in self.windows) [w simUpdateTraits]; }
- (UITraitOverrides *)traitOverrides { return SIMOverridesOf(self, YES); }
- (void)setTraitOverrides:(UITraitOverrides *)o {}
@end
@implementation UIViewController (UIViewControllerMore)
- (UITraitOverrides *)traitOverrides { return SIMOverridesOf(self, YES); }
- (void)setTraitOverrides:(UITraitOverrides *)o {}
- (void)setOverrideTraitCollection:(UITraitCollection *)t forChildViewController:(UIViewController *)c {
  objc_setAssociatedObject(c, @selector(overrideTraitCollectionForChildViewController:), t, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
  for (NSString *k in SIMOverridesOf(c, YES).simValues.allKeys) if (!t.simSpecified[k]) [SIMOverridesOf(c, YES) simSetValue:nil forTrait:k];
  for (NSString *k in t.simSpecified) [SIMOverridesOf(c, YES) simSetValue:t.simSpecified[k] forTrait:k];
}
- (UITraitCollection *)overrideTraitCollectionForChildViewController:(UIViewController *)c { return objc_getAssociatedObject(c, @selector(overrideTraitCollectionForChildViewController:)); }
KEPT(NSString *, restorationIdentifier, setRestorationIdentifier, OBJC_ASSOCIATION_COPY_NONATOMIC)
@end
@implementation UILabel (UILabelMore)
KEPT_BOOL(showsExpansionTextWhenTruncated, setShowsExpansionTextWhenTruncated)
@end
@implementation UIGestureRecognizer (UIGestureRecognizerMore)
- (NSArray *)allowedPressTypes { return objc_getAssociatedObject(self, @selector(allowedPressTypes)) ?: @[]; }
- (void)setAllowedPressTypes:(NSArray *)a { objc_setAssociatedObject(self, @selector(allowedPressTypes), a, OBJC_ASSOCIATION_COPY_NONATOMIC); }
KEPT_BOOL(requiresExclusiveTouchType, setRequiresExclusiveTouchType)
- (NSArray *)allowedTouchTypes { return objc_getAssociatedObject(self, @selector(allowedTouchTypes)) ?: @[ @(UITouchTypeDirect), @(UITouchTypeIndirect), @(UITouchTypePencil), @(UITouchTypeIndirectPointer) ]; }
- (void)setAllowedTouchTypes:(NSArray *)a { objc_setAssociatedObject(self, @selector(allowedTouchTypes), a, OBJC_ASSOCIATION_COPY_NONATOMIC); }
@end

@implementation UISceneActivationRequestOptions
@end
@implementation UISceneDestructionRequestOptions
@end
@implementation UIWindowSceneDestructionRequestOptions
- (instancetype)init { if ((self = [super init])) _windowDismissalAnimation = UIWindowSceneDismissalAnimationStandard; return self; }
@end
@implementation UISceneSessionActivationRequest
+ (instancetype)request { return [self requestWithRole:UIWindowSceneSessionRoleApplication]; }
+ (instancetype)requestWithRole:(UISceneSessionRole)r { UISceneSessionActivationRequest *q = [self new]; q->_role = r; return q; }
+ (instancetype)requestWithSession:(UISceneSession *)s { UISceneSessionActivationRequest *q = [self requestWithRole:s.role]; q->_session = s; return q; }
- (id)copyWithZone:(NSZone *)z { UISceneSessionActivationRequest *q = [self.class requestWithRole:_role]; q->_session = _session; q.userActivity = _userActivity; q.options = _options; return q; }
@end
@implementation UIWindowSceneActivationRequestOptions
@end
@implementation UIWindowScenePlacement
- (id)copyWithZone:(NSZone *)z { return self; }  // nothing in it changes
@end
@implementation UIWindowSceneStandardPlacement
+ (instancetype)standardPlacement { return [self new]; }
@end
@implementation UIWindowSceneProminentPlacement
+ (instancetype)prominentPlacement { return [self new]; }
@end

#pragma mark Input views
@implementation UIInputView
- (instancetype)initWithFrame:(CGRect)f { return [self initWithFrame:f inputViewStyle:UIInputViewStyleDefault]; }
- (instancetype)initWithFrame:(CGRect)f inputViewStyle:(UIInputViewStyle)s {
  if ((self = [super initWithFrame:f])) {
    _inputViewStyle = s;
    // The keyboard's own colours, measured for the keyboard on iOS 18.0.
    if (s == UIInputViewStyleKeyboard) self.backgroundColor = SIMKeyboardColor();
  }
  return self;
}
@end
@implementation UITextInputAssistantItem
- (instancetype)init { if ((self = [super init])) { _allowsHidingShortcuts = YES; _leadingBarButtonGroups = _trailingBarButtonGroups = @[]; } return self; }
@end
@implementation UIResponder (UIResponderInputViewAdditions)
- (UITextInputAssistantItem *)inputAssistantItem {
  UITextInputAssistantItem *i = objc_getAssociatedObject(self, _cmd);
  if (!i) objc_setAssociatedObject(self, _cmd, i = [UITextInputAssistantItem new], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
  return i;
}
@end

#pragma mark Collation
@implementation UILocalizedIndexedCollation
+ (instancetype)currentCollation { static UILocalizedIndexedCollation *c; static dispatch_once_t o; dispatch_once(&o, ^{ c = [self new]; }); return c; }
- (instancetype)init {
  if ((self = [super init])) {
    NSMutableArray *a = [NSMutableArray new];
    for (char c = 'A'; c <= 'Z'; c++) [a addObject:[NSString stringWithFormat:@"%c", c]];
    [a addObject:@"#"];
    _sectionTitles = _sectionIndexTitles = a;
  }
  return self;
}
- (NSInteger)sectionForSectionIndexTitleAtIndex:(NSInteger)i { return i; }
static NSString *Words(id o, SEL s) { return ((NSString * (*)(id, SEL))[o methodForSelector:s])(o, s) ?: @""; }
// Without accents or capitals.
static NSString *Plain(NSString *w) {
  NSString *d = w.decomposedStringWithCanonicalMapping.lowercaseString;
  NSMutableString *out = [NSMutableString new];
  for (NSUInteger i = 0; i < d.length; i++) { unichar c = [d characterAtIndex:i]; if (c < 0x300 || c > 0x36F) [out appendFormat:@"%C", c]; }
  return out;
}
- (NSInteger)sectionForObject:(id)o collationStringSelector:(SEL)s {
  NSString *w = [Words(o, s) stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
  // Accents don't count: decomposed, the plain letter comes first.
  unichar c = w.length ? [w decomposedStringWithCanonicalMapping].uppercaseString.length ? [[w decomposedStringWithCanonicalMapping].uppercaseString characterAtIndex:0] : 0 : 0;
  return c >= 'A' && c <= 'Z' ? c - 'A' : 26;
}
- (NSArray *)sortedArrayFromArray:(NSArray *)a collationStringSelector:(SEL)s { return [a sortedArrayUsingComparator:^NSComparisonResult(id x, id y) { return [Plain(Words(x, s)) compare:Plain(Words(y, s))]; }]; }
@end
