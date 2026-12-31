// Appearance proxies, and names that apps use but that do nothing on a simulated device.
#import "UIKitPrivate.h"
#import <objc/runtime.h>

@interface SIMAppearanceProxy : NSProxy { @public Class _class; NSArray<Class> *_containers; NSMutableArray<NSInvocation *> *_calls; }
@end
static NSMutableArray<SIMAppearanceProxy *> *gProxies;
@implementation SIMAppearanceProxy
- (NSMethodSignature *)methodSignatureForSelector:(SEL)s { return [_class instanceMethodSignatureForSelector:s]; }
- (BOOL)respondsToSelector:(SEL)s { return [_class instancesRespondToSelector:s]; }
// Apps write UIButton.appearance().layer.cornerRadius = 10, which does nothing. Swift stops at a layer that isn't there.
- (CALayer *)layer { return [CALayer layer]; }
- (void)forwardInvocation:(NSInvocation *)i {
  NSMethodSignature *m = i.methodSignature;
  if (m.methodReturnType[0] != 'v') {  // a getter: the value set last, or nothing
    char value[256] = {0};
    if (!m.methodReturnLength || m.methodReturnLength > sizeof value) return;
    NSString *name = NSStringFromSelector(i.selector);
    if ([name hasPrefix:@"is"] && name.length > 2) name = [name substringFromIndex:2];
    NSString *setter = [NSString stringWithFormat:@"set%@%@:", [name substringToIndex:1].uppercaseString, [name substringFromIndex:1]];
    for (NSInvocation *call in _calls)
      if (m.numberOfArguments == 2 && call.methodSignature.numberOfArguments == 3 && [NSStringFromSelector(call.selector) isEqualToString:setter]) [call getArgument:value atIndex:2];
    [i setReturnValue:value];
    return;
  }
  [i setTarget:nil];
  [i retainArguments];
  for (NSInvocation *old in [_calls copy]) if (old.selector == i.selector && m.numberOfArguments == 3) [_calls removeObject:old];
  [_calls addObject:i];
}
- (BOOL)simApplies:(id)v in:(UIResponder *)r {
  if (![v isKindOfClass:_class]) return NO;
  // Each container must hold the one before it.
  for (Class c in _containers) {
    while (r && ![r isKindOfClass:c]) r = r.nextResponder;
    if (!r) return NO;
    r = r.nextResponder;
  }
  return YES;
}
@end
void SIMApplyAppearance(id v, UIResponder *container) {
  if (!gProxies.count || objc_getAssociatedObject(v, @selector(appearance))) return;
  objc_setAssociatedObject(v, @selector(appearance), @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
  // From the general to the particular: superclasses first, then more containers.
  NSArray *sorted = [gProxies sortedArrayWithOptions:NSSortStable usingComparator:^NSComparisonResult(SIMAppearanceProxy *a, SIMAppearanceProxy *b) {
    if (a->_class != b->_class) return [(id)a->_class isSubclassOfClass:b->_class] ? NSOrderedDescending : [(id)b->_class isSubclassOfClass:a->_class] ? NSOrderedAscending : NSOrderedSame;
    return a->_containers.count < b->_containers.count ? NSOrderedAscending : a->_containers.count > b->_containers.count ? NSOrderedDescending : NSOrderedSame;
  }];
  for (SIMAppearanceProxy *p in sorted) if ([p simApplies:v in:container]) for (NSInvocation *i in p->_calls) [i invokeWithTarget:v];
}
static id Proxy(Class cls, NSArray *containers) {
  if (!gProxies) gProxies = [NSMutableArray new];
  for (SIMAppearanceProxy *p in gProxies) if (p->_class == cls && [p->_containers isEqual:containers]) return p;
  SIMAppearanceProxy *p = [SIMAppearanceProxy alloc];
  p->_class = cls; p->_containers = [containers copy]; p->_calls = [NSMutableArray new];
  [gProxies addObject:p];
  return p;
}
@implementation UIView (UIAppearance)
+ (instancetype)appearance { return Proxy(self, @[]); }
+ (instancetype)appearanceWhenContainedInInstancesOfClasses:(NSArray *)containers { return Proxy(self, containers); }
@end
@implementation UIBarItem (UIAppearance)
+ (instancetype)appearance { return Proxy(self, @[]); }
+ (instancetype)appearanceWhenContainedInInstancesOfClasses:(NSArray *)containers { return Proxy(self, containers); }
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

