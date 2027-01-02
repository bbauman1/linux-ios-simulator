#import "UIKitPrivate.h"
#import <objc/runtime.h>

const UIAccessibilityNotifications UIAccessibilityScreenChangedNotification = 1000, UIAccessibilityLayoutChangedNotification = 1001,
    UIAccessibilityAnnouncementNotification = 1008, UIAccessibilityPageScrolledNotification = 1009;
UIAccessibilityAssistiveTechnologyIdentifier const UIAccessibilityNotificationVoiceOverIdentifier = @"UIAccessibilityNotificationVoiceOverIdentifier",
    UIAccessibilityNotificationSwitchControlIdentifier = @"UIAccessibilityNotificationSwitchControlIdentifier";
void UIAccessibilityPostNotification(UIAccessibilityNotifications n, id a) {}
id UIAccessibilityFocusedElement(UIAccessibilityAssistiveTechnologyIdentifier i) { return nil; }

// Settings > Accessibility: those that apps ask about. The names are also those of SIM_ACCESSIBILITY, with commas between them.
static NSString *const kSettings[] = {@"voice_over", @"reduce_motion", @"reduce_transparency", @"increase_contrast", @"differentiate_without_color", @"button_shapes", @"bold_text"};
enum { kSettingCount = sizeof(kSettings) / sizeof(*kSettings) };
static NSUInteger Settings(NSString *names) {
  NSUInteger on = 0;
  NSArray *all = [names componentsSeparatedByString:@","];
  for (int i = 0; i < kSettingCount; i++) if ([all containsObject:kSettings[i]]) on |= 1u << i;
  return on;
}
static NSUInteger gSettings;
static BOOL IsOn(int i) {
  static dispatch_once_t once;
  dispatch_once(&once, ^{ const char *e = getenv("SIM_ACCESSIBILITY"); if (e) gSettings = Settings(@(e)); });
  return gSettings >> i & 1;
}

BOOL UIAccessibilityIsVoiceOverRunning(void) { return IsOn(0); }
BOOL UIAccessibilityIsSwitchControlRunning(void) { return NO; }
BOOL UIAccessibilityIsAssistiveTouchRunning(void) { return NO; }
BOOL UIAccessibilityIsSpeakScreenEnabled(void) { return NO; }
BOOL UIAccessibilityIsSpeakSelectionEnabled(void) { return NO; }
BOOL UIAccessibilityIsReduceMotionEnabled(void) { return IsOn(1); }
BOOL UIAccessibilityIsReduceTransparencyEnabled(void) { return IsOn(2); }
BOOL UIAccessibilityIsBoldTextEnabled(void) { return IsOn(6); }
BOOL UIAccessibilityIsGrayscaleEnabled(void) { return NO; }
BOOL UIAccessibilityIsInvertColorsEnabled(void) { return NO; }
BOOL UIAccessibilityIsMonoAudioEnabled(void) { return NO; }
BOOL UIAccessibilityIsClosedCaptioningEnabled(void) { return NO; }
BOOL UIAccessibilityIsGuidedAccessEnabled(void) { return NO; }
BOOL UIAccessibilityIsShakeToUndoEnabled(void) { return YES; }
BOOL UIAccessibilityIsOnOffSwitchLabelsEnabled(void) { return NO; }
BOOL UIAccessibilityIsVideoAutoplayEnabled(void) { return YES; }
BOOL UIAccessibilityDarkerSystemColorsEnabled(void) { return IsOn(3); }
BOOL UIAccessibilityShouldDifferentiateWithoutColor(void) { return IsOn(4); }
BOOL UIAccessibilityPrefersCrossFadeTransitions(void) { return NO; }
BOOL UIAccessibilityButtonShapesEnabled(void) { return IsOn(5); }

#define NOTE(n) NSNotificationName const UIAccessibility##n##Notification = @"UIAccessibility" #n "Notification";
NOTE(VoiceOverStatusDidChange)
NOTE(SwitchControlStatusDidChange)
NOTE(AssistiveTouchStatusDidChange)
NOTE(SpeakScreenStatusDidChange)
NOTE(SpeakSelectionStatusDidChange)
NOTE(ReduceMotionStatusDidChange)
NOTE(ReduceTransparencyStatusDidChange)
NOTE(BoldTextStatusDidChange)
NOTE(GrayscaleStatusDidChange)
NOTE(InvertColorsStatusDidChange)
NOTE(MonoAudioStatusDidChange)
NOTE(ClosedCaptioningStatusDidChange)
NOTE(GuidedAccessStatusDidChange)
NOTE(ShakeToUndoDidChange)
NOTE(OnOffSwitchLabelsDidChange)
NOTE(VideoAutoplayStatusDidChange)
NOTE(DarkerSystemColorsStatusDidChange)
NOTE(ShouldDifferentiateWithoutColorDidChange)
NOTE(PrefersCrossFadeTransitionsStatusDidChange)
NOTE(ButtonShapesEnabledStatusDidChange)
NOTE(AnnouncementDidFinish)
NOTE(ElementFocused)
NSString *const UIAccessibilityFocusedElementKey = @"UIAccessibilityFocusedElementKey", *const UIAccessibilityUnfocusedElementKey = @"UIAccessibilityUnfocusedElementKey",
    *const UIAccessibilityAssistiveTechnologyKey = @"UIAccessibilityAssistiveTechnologyKey",
    *const UIAccessibilityAnnouncementKeyStringValue = @"UIAccessibilityAnnouncementKeyStringValue", *const UIAccessibilityAnnouncementKeyWasSuccessful = @"UIAccessibilityAnnouncementKeyWasSuccessful";

void SIMHostSetAccessibility(NSString *names) {
  (void)IsOn(0);  // reads the environment first, so that it can't come later and win
  NSUInteger before = gSettings, now = Settings(names);
  if (now == before) return;
  gSettings = now;
  if ((before ^ now) & (1u << 3 | 1u << 6)) {  // the contrast and bold text are traits too
    SIMSceneTraitsChanged();
    for (UIWindow *w in UIApplication.sharedApplication.simWindows) [w simUpdateTraits];
  }
  NSString *const notes[] = {UIAccessibilityVoiceOverStatusDidChangeNotification, UIAccessibilityReduceMotionStatusDidChangeNotification, UIAccessibilityReduceTransparencyStatusDidChangeNotification,
    UIAccessibilityDarkerSystemColorsStatusDidChangeNotification, UIAccessibilityShouldDifferentiateWithoutColorDidChangeNotification, UIAccessibilityButtonShapesEnabledStatusDidChangeNotification, UIAccessibilityBoldTextStatusDidChangeNotification};
  for (int i = 0; i < kSettingCount; i++) if ((before ^ now) >> i & 1) [NSNotificationCenter.defaultCenter postNotificationName:notes[i] object:nil];
}

#pragma mark What VoiceOver would read

NSString *const UIAccessibilityCustomActionCategoryEdit = @"UIAccessibilityCustomActionCategoryEdit";
@implementation UIAccessibilityCustomAction
// Each initializer stands on its own, so a subclass that overrides only the one it uses still works.
static UIAccessibilityCustomAction *FillAction(UIAccessibilityCustomAction *a, NSString *name, UIImage *image, id target, SEL selector, UIAccessibilityCustomActionHandler handler) {
  if (a) { a.name = name; a->_image = image; a->_target = target; a->_selector = selector; a->_actionHandler = [handler copy]; }
  return a;
}
- (instancetype)initWithName:(NSString *)n image:(UIImage *)i target:(id)t selector:(SEL)s { return FillAction([super init], n, i, t, s, nil); }
- (instancetype)initWithName:(NSString *)n image:(UIImage *)i actionHandler:(UIAccessibilityCustomActionHandler)h { return FillAction([super init], n, i, nil, NULL, h); }
- (instancetype)initWithName:(NSString *)n target:(id)t selector:(SEL)s { return FillAction([super init], n, nil, t, s, nil); }
- (instancetype)initWithName:(NSString *)n actionHandler:(UIAccessibilityCustomActionHandler)h { return FillAction([super init], n, nil, nil, NULL, h); }
- (instancetype)initWithAttributedName:(NSAttributedString *)n target:(id)t selector:(SEL)s {
  if ((self = FillAction([super init], n.string, nil, t, s, nil))) _attributedName = [n copy];
  return self;
}
- (instancetype)initWithAttributedName:(NSAttributedString *)n actionHandler:(UIAccessibilityCustomActionHandler)h { if ((self = FillAction([super init], n.string, nil, nil, NULL, h))) _attributedName = [n copy]; return self; }
- (instancetype)initWithAttributedName:(NSAttributedString *)n image:(UIImage *)i target:(id)t selector:(SEL)s { if ((self = FillAction([super init], n.string, i, t, s, nil))) _attributedName = [n copy]; return self; }
- (instancetype)initWithAttributedName:(NSAttributedString *)n image:(UIImage *)i actionHandler:(UIAccessibilityCustomActionHandler)h { if ((self = FillAction([super init], n.string, i, nil, NULL, h))) _attributedName = [n copy]; return self; }
- (void)setName:(NSString *)n { _name = [n copy]; _attributedName = [[NSAttributedString alloc] initWithString:n ?: @""]; }
- (void)setAttributedName:(NSAttributedString *)n { _attributedName = [n copy]; _name = [n.string copy]; }
@end

#define KEPT(type, get, set) \
  - (type)get { return objc_getAssociatedObject(self, @selector(get)); } \
  - (void)set:(type)v { objc_setAssociatedObject(self, @selector(get), v, OBJC_ASSOCIATION_COPY_NONATOMIC); }
#define KEPT_NUMBER(type, get, set, start) \
  - (type)get { NSNumber *n = objc_getAssociatedObject(self, @selector(get)); return n ? (type)n.integerValue : start; } \
  - (void)set:(type)v { objc_setAssociatedObject(self, @selector(get), @((NSInteger)v), OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
// The styled text and the plain one are the same text, whichever was set last.
#define KEPT_TEXT(get, set, plain, setPlain) \
  - (NSAttributedString *)get { \
    NSAttributedString *a = objc_getAssociatedObject(self, @selector(get)); NSString *s = self.plain; \
    return !s ? nil : [a.string isEqualToString:s] ? a : [[NSAttributedString alloc] initWithString:s]; } \
  - (void)set:(NSAttributedString *)v { objc_setAssociatedObject(self, @selector(get), v, OBJC_ASSOCIATION_COPY_NONATOMIC); self.setPlain = v.string; }
@implementation NSObject (UIAccessibilityDetails)
KEPT_TEXT(accessibilityAttributedLabel, setAccessibilityAttributedLabel, accessibilityLabel, accessibilityLabel)
KEPT_TEXT(accessibilityAttributedValue, setAccessibilityAttributedValue, accessibilityValue, accessibilityValue)
KEPT_TEXT(accessibilityAttributedHint, setAccessibilityAttributedHint, accessibilityHint, accessibilityHint)
KEPT(UIBezierPath *, accessibilityPath, setAccessibilityPath)
KEPT(NSString *, accessibilityLanguage, setAccessibilityLanguage)
KEPT(NSString *, accessibilityTextualContext, setAccessibilityTextualContext)
KEPT(NSArray *, accessibilityCustomActions, setAccessibilityCustomActions)
KEPT(NSArray *, accessibilityUserInputLabels, setAccessibilityUserInputLabels)
KEPT(NSArray *, accessibilityHeaderElements, setAccessibilityHeaderElements)
KEPT(NSArray *, accessibilityElements, setAccessibilityElements)
KEPT_NUMBER(BOOL, accessibilityElementsHidden, setAccessibilityElementsHidden, NO)
KEPT_NUMBER(BOOL, shouldGroupAccessibilityChildren, setShouldGroupAccessibilityChildren, NO)
KEPT_NUMBER(BOOL, accessibilityIgnoresInvertColors, setAccessibilityIgnoresInvertColors, NO)
KEPT_NUMBER(BOOL, accessibilityRespondsToUserInteraction, setAccessibilityRespondsToUserInteraction, YES)
KEPT_NUMBER(UIAccessibilityNavigationStyle, accessibilityNavigationStyle, setAccessibilityNavigationStyle, UIAccessibilityNavigationStyleAutomatic)
KEPT_NUMBER(UIAccessibilityContainerType, accessibilityContainerType, setAccessibilityContainerType, UIAccessibilityContainerTypeNone)
- (CGRect)accessibilityFrame {
  NSValue *v = objc_getAssociatedObject(self, @selector(accessibilityFrame));
  CGRect r = CGRectZero;
  if (v) [v getValue:&r];
  else if ([self isKindOfClass:UIView.class]) r = UIAccessibilityConvertFrameToScreenCoordinates([(UIView *)self bounds], (UIView *)self);
  return r;
}
- (void)setAccessibilityFrame:(CGRect)r { objc_setAssociatedObject(self, @selector(accessibilityFrame), [NSValue valueWithBytes:&r objCType:@encode(CGRect)], OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (CGPoint)accessibilityActivationPoint {
  NSValue *v = objc_getAssociatedObject(self, @selector(accessibilityActivationPoint));
  CGRect r = self.accessibilityFrame;
  CGPoint p = CGPointMake(CGRectGetMidX(r), CGRectGetMidY(r));
  if (v) [v getValue:&p];
  return p;
}
- (void)setAccessibilityActivationPoint:(CGPoint)p { objc_setAssociatedObject(self, @selector(accessibilityActivationPoint), [NSValue valueWithBytes:&p objCType:@encode(CGPoint)], OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (NSInteger)accessibilityElementCount { return self.accessibilityElements.count; }
- (id)accessibilityElementAtIndex:(NSInteger)i { NSArray *a = self.accessibilityElements; return i >= 0 && i < (NSInteger)a.count ? a[i] : nil; }
- (NSInteger)indexOfAccessibilityElement:(id)e { NSArray *a = self.accessibilityElements; return a ? (NSInteger)[a indexOfObject:e] : NSNotFound; }
- (BOOL)accessibilityActivate { return NO; }
- (void)accessibilityIncrement {}
- (void)accessibilityDecrement {}
- (BOOL)accessibilityScroll:(UIAccessibilityScrollDirection)d { return NO; }
- (BOOL)accessibilityZoomInAtPoint:(CGPoint)p { return NO; }
- (BOOL)accessibilityZoomOutAtPoint:(CGPoint)p { return NO; }
- (BOOL)accessibilityPerformEscape { return NO; }
- (BOOL)accessibilityPerformMagicTap { return NO; }
- (void)accessibilityElementDidBecomeFocused {}
- (void)accessibilityElementDidLoseFocus {}
- (BOOL)accessibilityElementIsFocused { return NO; }
@end

@implementation UIAccessibilityCustomRotorItemResult
- (instancetype)initWithTargetElement:(id<NSObject>)e targetRange:(UITextRange *)r { if ((self = [super init])) { _targetElement = e; _targetRange = r; } return self; }
@end
@implementation UIAccessibilityCustomRotorSearchPredicate
@end
@implementation UIAccessibilityCustomRotor
@synthesize name = _name, attributedName = _attributedName;
- (instancetype)initWithName:(NSString *)n itemSearchBlock:(UIAccessibilityCustomRotorSearch)b { if ((self = [super init])) { _name = [n copy]; _itemSearchBlock = [b copy]; } return self; }
- (instancetype)initWithAttributedName:(NSAttributedString *)n itemSearchBlock:(UIAccessibilityCustomRotorSearch)b { if ((self = [self initWithName:n.string itemSearchBlock:b])) _attributedName = [n copy]; return self; }
- (NSAttributedString *)attributedName { return _attributedName ?: [[NSAttributedString alloc] initWithString:_name ?: @""]; }
- (void)setAttributedName:(NSAttributedString *)n { _attributedName = [n copy]; _name = [n.string copy]; }
- (void)setName:(NSString *)n { _name = [n copy]; _attributedName = nil; }
- (instancetype)initWithSystemType:(UIAccessibilityCustomSystemRotorType)t itemSearchBlock:(UIAccessibilityCustomRotorSearch)b { if ((self = [self initWithName:@"" itemSearchBlock:b])) _systemRotorType = t; return self; }
@end
@implementation NSObject (UIAccessibilityCustomRotor)
- (NSArray *)accessibilityCustomRotors { return objc_getAssociatedObject(self, @selector(accessibilityCustomRotors)); }
- (void)setAccessibilityCustomRotors:(NSArray *)a { objc_setAssociatedObject(self, @selector(accessibilityCustomRotors), a, OBJC_ASSOCIATION_COPY_NONATOMIC); }
@end
@implementation UIAccessibilityElement { BOOL _inContainer; }
- (instancetype)initWithAccessibilityContainer:(id)c { if ((self = [super init])) { _accessibilityContainer = c; self.isAccessibilityElement = YES; } return self; }
- (void)setAccessibilityFrameInContainerSpace:(CGRect)r { _accessibilityFrameInContainerSpace = r; _inContainer = YES; }
- (CGRect)accessibilityFrame {
  id c = _accessibilityContainer;
  return _inContainer && [c isKindOfClass:UIView.class] ? UIAccessibilityConvertFrameToScreenCoordinates(_accessibilityFrameInContainerSpace, c) : super.accessibilityFrame;
}
@end
CGRect UIAccessibilityConvertFrameToScreenCoordinates(CGRect r, UIView *v) {
  UIWindow *w = [v isKindOfClass:UIWindow.class] ? (UIWindow *)v : v.window;
  return w ? [w convertRect:[v convertRect:r toView:w] toView:nil] : r;
}
UIBezierPath *UIAccessibilityConvertPathToScreenCoordinates(UIBezierPath *path, UIView *v) {
  CGRect r = UIAccessibilityConvertFrameToScreenCoordinates(CGRectZero, v);
  UIBezierPath *p = [path copy];
  [p applyTransform:CGAffineTransformMakeTranslation(r.origin.x, r.origin.y)];
  return p;
}
