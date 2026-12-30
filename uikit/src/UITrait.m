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
TRAIT(UITraitAccessibilityContrast, accessibilityContrast)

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
static SIMTraitRegistration *Register(id who, NSArray *traits) {
  NSMutableArray *all = objc_getAssociatedObject(who, &kRegistrations);
  if (!all) objc_setAssociatedObject(who, &kRegistrations, all = [NSMutableArray new], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
  SIMTraitRegistration *r = [SIMTraitRegistration new];
  NSMutableArray *keys = [NSMutableArray new];  // the app's own traits never change
  for (id t in traits) if ([t isKindOfClass:[NSString class]]) [keys addObject:t]; else if ([t respondsToSelector:@selector(simTraitKey)]) [keys addObject:[t simTraitKey]];
  r->_keys = keys;
  [all addObject:r];
  return r;
}
void SIMTraitsChanged(id<UITraitEnvironment> who, UITraitCollection *old, UITraitCollection *now) {
  for (SIMTraitRegistration *r in [objc_getAssociatedObject(who, &kRegistrations) copy])
    for (NSString *key in r->_keys) {
      if ([[old valueForKey:key] isEqual:[now valueForKey:key]]) continue;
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
OBSERVABLE(UIViewController)
