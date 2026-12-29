// Appearance proxies, and names that apps use but that do nothing on a simulated device.
#import "UIKitPrivate.h"
#import <objc/runtime.h>

@interface SIMAppearanceProxy : NSProxy { @public Class _class; NSArray<Class> *_containers; NSMutableArray<NSInvocation *> *_calls; }
@end
static NSMutableArray<SIMAppearanceProxy *> *gProxies;
@implementation SIMAppearanceProxy
- (NSMethodSignature *)methodSignatureForSelector:(SEL)s { return [_class instanceMethodSignatureForSelector:s]; }
- (BOOL)respondsToSelector:(SEL)s { return [_class instancesRespondToSelector:s]; }
- (void)forwardInvocation:(NSInvocation *)i {
  NSMethodSignature *m = i.methodSignature;
  if (m.methodReturnType[0] != 'v') {  // a getter: the last value set isn't kept in a readable form, so answer nothing
    char nothing[256] = {0};
    if (m.methodReturnLength && m.methodReturnLength <= sizeof nothing) [i setReturnValue:nothing];
    return;
  }
  [i setTarget:nil];
  [i retainArguments];
  for (NSInvocation *old in [_calls copy]) if (old.selector == i.selector && m.numberOfArguments == 3) [_calls removeObject:old];
  [_calls addObject:i];
}
- (BOOL)simApplies:(UIView *)v {
  if (![v isKindOfClass:_class]) return NO;
  // Each container must hold the one before it.
  UIResponder *r = v;
  for (Class c in _containers) {
    do r = r.nextResponder; while (r && ![r isKindOfClass:c]);
    if (!r) return NO;
  }
  return YES;
}
@end
void SIMApplyAppearance(UIView *v) {
  if (!gProxies.count || objc_getAssociatedObject(v, @selector(appearance))) return;
  objc_setAssociatedObject(v, @selector(appearance), @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
  // From the general to the particular: superclasses first, then more containers.
  NSArray *sorted = [gProxies sortedArrayWithOptions:NSSortStable usingComparator:^NSComparisonResult(SIMAppearanceProxy *a, SIMAppearanceProxy *b) {
    if (a->_class != b->_class) return [(id)a->_class isSubclassOfClass:b->_class] ? NSOrderedDescending : [(id)b->_class isSubclassOfClass:a->_class] ? NSOrderedAscending : NSOrderedSame;
    return a->_containers.count < b->_containers.count ? NSOrderedAscending : a->_containers.count > b->_containers.count ? NSOrderedDescending : NSOrderedSame;
  }];
  for (SIMAppearanceProxy *p in sorted) if ([p simApplies:v]) for (NSInvocation *i in p->_calls) [i invokeWithTarget:v];
}
@implementation UIView (UIAppearance)
+ (instancetype)appearance { return [self appearanceWhenContainedInInstancesOfClasses:@[]]; }
+ (instancetype)appearanceWhenContainedInInstancesOfClasses:(NSArray *)containers {
  if (!gProxies) gProxies = [NSMutableArray new];
  for (SIMAppearanceProxy *p in gProxies) if (p->_class == self && [p->_containers isEqual:containers]) return (id)p;
  SIMAppearanceProxy *p = [SIMAppearanceProxy alloc];
  p->_class = self; p->_containers = [containers copy]; p->_calls = [NSMutableArray new];
  [gProxies addObject:p];
  return (id)p;
}
@end

@implementation UIMotionEffect
- (id)copyWithZone:(NSZone *)z { return self; }
@end
@implementation UIInterpolatingMotionEffect
- (instancetype)initWithKeyPath:(NSString *)k type:(UIInterpolatingMotionEffectType)t { if ((self = [super init])) { _keyPath = [k copy]; _type = t; } return self; }
@end
@implementation UIMotionEffectGroup
@end
@implementation UIView (UIMotionEffects)
- (NSArray *)motionEffects { return objc_getAssociatedObject(self, @selector(motionEffects)) ?: @[]; }
- (void)setMotionEffects:(NSArray *)e { objc_setAssociatedObject(self, @selector(motionEffects), e, OBJC_ASSOCIATION_COPY_NONATOMIC); }
- (void)addMotionEffect:(UIMotionEffect *)e { self.motionEffects = [self.motionEffects arrayByAddingObject:e]; }
- (void)removeMotionEffect:(UIMotionEffect *)e { NSMutableArray *a = [self.motionEffects mutableCopy]; [a removeObject:e]; self.motionEffects = a; }
@end

const UIAccessibilityNotifications UIAccessibilityScreenChangedNotification = 1000, UIAccessibilityLayoutChangedNotification = 1001,
    UIAccessibilityAnnouncementNotification = 1008, UIAccessibilityPageScrolledNotification = 1009;
UIAccessibilityAssistiveTechnologyIdentifier const UIAccessibilityNotificationVoiceOverIdentifier = @"UIAccessibilityNotificationVoiceOverIdentifier",
    UIAccessibilityNotificationSwitchControlIdentifier = @"UIAccessibilityNotificationSwitchControlIdentifier";
void UIAccessibilityPostNotification(UIAccessibilityNotifications n, id a) {}
id UIAccessibilityFocusedElement(UIAccessibilityAssistiveTechnologyIdentifier i) { return nil; }
BOOL UIAccessibilityIsVoiceOverRunning(void) { return NO; }
BOOL UIAccessibilityIsReduceMotionEnabled(void) { return NO; }
BOOL UIAccessibilityIsReduceTransparencyEnabled(void) { return NO; }
