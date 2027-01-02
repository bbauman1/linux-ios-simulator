// Registering for trait changes. A registration lives as long as the view or controller it was made on.
#import "UIKitPrivate.h"
#import <UIKit/UITrait.h>
#import <objc/runtime.h>
@interface NSObject (SIMTraitDefinition)
/// The property of UITraitCollection that holds this trait.
+ (NSString *)simTraitKey;
@end
#define TRAIT(name, key) @implementation name + (NSString *)simTraitKey { return @#key; } @end
TRAIT(UITraitUserInterfaceStyle, userInterfaceStyle)
TRAIT(UITraitUserInterfaceLevel, userInterfaceLevel)
TRAIT(UITraitPreferredContentSizeCategory, preferredContentSizeCategory)
TRAIT(UITraitHorizontalSizeClass, horizontalSizeClass)
TRAIT(UITraitVerticalSizeClass, verticalSizeClass)
TRAIT(UITraitLayoutDirection, layoutDirection)
TRAIT(UITraitDisplayScale, displayScale)
TRAIT(UITraitLegibilityWeight, legibilityWeight)
TRAIT(UITraitUserInterfaceIdiom, userInterfaceIdiom)
TRAIT(UITraitDisplayGamut, displayGamut)
TRAIT(UITraitAccessibilityContrast, accessibilityContrast)
TRAIT(UITraitForceTouchCapability, forceTouchCapability)
TRAIT(UITraitActiveAppearance, activeAppearance)
TRAIT(UITraitSceneCaptureState, sceneCaptureState)
TRAIT(UITraitVerticalBarEdge, verticalBarEdge)
TRAIT(UITraitTabAccessoryEnvironment, tabAccessoryEnvironment)

NSString *SIMTraitKey(Class t) { return [t respondsToSelector:@selector(simTraitKey)] ? [(id)t simTraitKey] : NSStringFromClass(t); }

@interface SIMTraitRegistration : NSObject <UITraitChangeRegistration> {
 @public
  NSArray<NSString *> *_keys;
  UITraitChangeHandler _handler;
  __weak id _target;
  BOOL _toOwner;
  SEL _action;
}
@end
@implementation SIMTraitRegistration
- (id)copyWithZone:(NSZone *)z { return self; }
- (void)tell:(id)who from:(UITraitCollection *)old {
  if (_handler) { _handler(who, old); return; }
  id to = _toOwner ? who : _target;
  if (!to) return;
  // The action may take the environment, and the traits as they were.
  NSUInteger n = [NSStringFromSelector(_action) componentsSeparatedByString:@":"].count - 1;
  IMP f = [to methodForSelector:_action];
  if (n == 0) ((void (*)(id, SEL))f)(to, _action);
  else if (n == 1) ((void (*)(id, SEL, id))f)(to, _action, who);
  else ((void (*)(id, SEL, id, id))f)(to, _action, who, old);
}
@end
static char kRegistrations;
static char kSceneTraits;
// A scene has the screen's traits, and nothing of its own changes them.
void SIMSceneTraitsChanged(void) {
  for (UIWindowScene *s in UIApplication.sharedApplication.connectedScenes) {
    UITraitCollection *old = objc_getAssociatedObject(s, &kSceneTraits), *now = s.traitCollection;
    if (!old) continue;
    objc_setAssociatedObject(s, &kSceneTraits, now, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [s traitCollectionDidChange:old];
    SIMTraitsChanged(s, old, now);
  }
}
static SIMTraitRegistration *Register(id who, NSArray *traits) {
  if ([who isKindOfClass:[UIWindowScene class]] && !objc_getAssociatedObject(who, &kSceneTraits)) objc_setAssociatedObject(who, &kSceneTraits, [(UIWindowScene *)who traitCollection], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
  NSMutableArray *all = objc_getAssociatedObject(who, &kRegistrations);
  if (!all) objc_setAssociatedObject(who, &kRegistrations, all = [NSMutableArray new], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
  SIMTraitRegistration *r = [SIMTraitRegistration new];
  NSMutableArray *keys = [NSMutableArray new];
  for (id t in traits) [keys addObject:[t isKindOfClass:[NSString class]] ? t : SIMTraitKey(t)];
  r->_keys = keys;
  [all addObject:r];
  return r;
}
void SIMTraitsChanged(id<UITraitEnvironment> who, UITraitCollection *old, UITraitCollection *now) {
  for (SIMTraitRegistration *r in [objc_getAssociatedObject(who, &kRegistrations) copy])
    for (NSString *key in r->_keys) {
      id a = [old simValue:key], b = [now simValue:key];
      if (a == b || [a isEqual:b]) continue;
      [r tell:who from:old];
      break;
    }
}
#define OBSERVABLE(cls) \
  @implementation cls (UITraitChangeObservable) \
  -(id<UITraitChangeRegistration>)registerForTraitChanges : (NSArray *)t withHandler : (UITraitChangeHandler)h { SIMTraitRegistration *r = Register(self, t); r->_handler = [h copy]; return r; } \
  -(id<UITraitChangeRegistration>)registerForTraitChanges : (NSArray *)t withTarget : (id)to action : (SEL)a { SIMTraitRegistration *r = Register(self, t); r->_target = to; r->_action = a; return r; } \
  -(id<UITraitChangeRegistration>)registerForTraitChanges : (NSArray *)t withAction : (SEL)a { SIMTraitRegistration *r = Register(self, t); r->_toOwner = YES; r->_action = a; return r; } \
  -(void)unregisterForTraitChanges : (id<UITraitChangeRegistration>)r { [objc_getAssociatedObject(self, &kRegistrations) removeObjectIdenticalTo:r]; } \
  @end \
  @implementation cls (SIMTraitKeys) \
  -(id<UITraitChangeRegistration>)simRegisterForTraitKeys : (NSArray *)k handler : (void (^)(cls *, UITraitCollection *))h { return [self registerForTraitChanges:k withHandler:h]; } \
  -(id<UITraitChangeRegistration>)simRegisterForTraitKeys : (NSArray *)k target : (id)to action : (SEL)a { return to ? [self registerForTraitChanges:k withTarget:to action:a] : [self registerForTraitChanges:k withAction:a]; } \
  -(void)simUnregisterTraits : (id<UITraitChangeRegistration>)r { [self unregisterForTraitChanges:r]; } \
  @end
OBSERVABLE(UIView)
OBSERVABLE(UIWindowScene)
OBSERVABLE(UIViewController)
