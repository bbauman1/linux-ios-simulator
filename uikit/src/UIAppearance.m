#define _GNU_SOURCE
// Appearance proxies, and names that apps use but that do nothing on a simulated device.
#import "UIKitPrivate.h"
#import <dlfcn.h>
#import <objc/runtime.h>

@interface SIMAppearanceProxy : NSProxy { @public Class _class; NSArray<Class> *_containers; NSMutableArray<NSInvocation *> *_calls; }
@end
static NSMutableArray<SIMAppearanceProxy *> *gProxies;
static NSInteger gChanges;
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
    // titleTextAttributesForState: and its like
    NSRange at = [name rangeOfString:@"For"];
    if (m.numberOfArguments == 3 && at.length) {
      NSString *two = [NSString stringWithFormat:@"set%@%@:for%@", [name substringToIndex:1].uppercaseString, [name substringWithRange:NSMakeRange(1, at.location - 1)], [name substringFromIndex:NSMaxRange(at)]];
      NSUInteger state = 0, other = 0;
      [i getArgument:&state atIndex:2];
      for (NSInvocation *call in _calls) if ([NSStringFromSelector(call.selector) isEqualToString:two]) {
        [call getArgument:&other atIndex:3];
        if (other == state) [call getArgument:value atIndex:2];
      }
    }
    // Never nil on iOS, and apps change a copy of it.
    void *none = NULL;
    if (!memcmp(value, &none, sizeof none) && [name isEqualToString:@"standardAppearance"]) {
      static NSMutableDictionary *fresh; if (!fresh) fresh = [NSMutableDictionary new];
      NSString *key = NSStringFromClass(_class);
      if (!fresh[key]) fresh[key] = [_class isSubclassOfClass:[UINavigationBar class]] ? [UINavigationBarAppearance new] : [_class isSubclassOfClass:[UITabBar class]] ? [UITabBarAppearance new] : [UIToolbarAppearance new];
      id copy = [fresh[key] copy];
      objc_setAssociatedObject(fresh[key], _cmd, copy, OBJC_ASSOCIATION_RETAIN);  // as long as the caller needs it
      none = (__bridge void *)copy;
      memcpy(value, &none, sizeof none);
    }
    [i setReturnValue:value];
    return;
  }
  [i setTarget:nil];
  [i retainArguments];
  for (NSInvocation *old in [_calls copy]) if (old.selector == i.selector && m.numberOfArguments == 3) [_calls removeObject:old];
  [_calls addObject:i];
  gChanges++;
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
static const void *Home(Class c) { Dl_info i; return dladdr((__bridge const void *)c, &i) ? i.dli_fbase : NULL; }  // the library that a class is from
static id Value(id v, SEL getter) {
  NSMethodSignature *m = [v methodSignatureForSelector:getter];
  if (m.numberOfArguments != 2 || !m.methodReturnLength || m.methodReturnLength > 256) return nil;
  NSInvocation *i = [NSInvocation invocationWithMethodSignature:m];
  i.selector = getter;
  [i invokeWithTarget:v];
  const char *t = m.methodReturnType;
  if (t[0] == '@' || t[0] == '#') { __unsafe_unretained id o = nil; [i getReturnValue:&o]; return o ?: NSNull.null; }
  char b[256] = {0};
  [i getReturnValue:b];
  return [NSData dataWithBytes:b length:m.methodReturnLength];
}
// What an app set on a view itself counts more than the appearance. It shows as a difference from a new view of the same class of UIKit.
static BOOL SetByApp(UIView *v, NSInvocation *i, Class c) {
  if (i.methodSignature.numberOfArguments != 3 || ![v isKindOfClass:[UIView class]]) return NO;
  // What lies in a control with a tint of its own keeps that one when the app gives all views a tint.
  if (c == [UIView class] && sel_isEqual(i.selector, @selector(setTintColor:)) && [v.superview isKindOfClass:[UIControl class]] && (v.simSetTint || v.superview.simSetTint)) return YES;
  // Cells, and what lies in controls, get values from UIKit too.
  if ([v isKindOfClass:[UITableViewCell class]] || [v isKindOfClass:[UICollectionReusableView class]] || [v isKindOfClass:[UITableViewHeaderFooterView class]] || [v.superview isKindOfClass:[UIControl class]]) return NO;
  if ([v isKindOfClass:[UINavigationBar class]] || [v isKindOfClass:[UITabBar class]] || [v isKindOfClass:[UIToolbar class]]) return NO;
  while (c && Home(c) != Home([UIView class])) c = class_getSuperclass(c);
  NSString *set = NSStringFromSelector(i.selector);
  if (!c || ![set hasPrefix:@"set"] || set.length < 5) return NO;
  NSString *name = [set substringWithRange:NSMakeRange(3, set.length - 4)];
  SEL get = NSSelectorFromString([[name substringToIndex:1].lowercaseString stringByAppendingString:[name substringFromIndex:1]]);
  if (![c instancesRespondToSelector:get]) get = NSSelectorFromString([@"is" stringByAppendingString:name]);
  if (![c instancesRespondToSelector:get]) return NO;
  // A tint comes from the views around, so only a view's own counts.
  if (sel_isEqual(get, @selector(tintColor))) return v.simSetTint != nil;
  // A new window would come to the screen, and take on its own appearance, which would make another window, without an end.
  if ([c isSubclassOfClass:[UIWindow class]]) return NO;
  static NSMutableDictionary<NSString *, UIView *> *fresh; if (!fresh) fresh = [NSMutableDictionary new];
  NSString *key = NSStringFromClass(c);
  UIView *new = fresh[key];
  if (!new) {
    if ([c isSubclassOfClass:[UICollectionView class]]) new = [[UICollectionView alloc] initWithFrame:CGRectZero collectionViewLayout:[UICollectionViewFlowLayout new]];
    else new = [[c alloc] initWithFrame:CGRectZero];
    if (!new) return NO;
    fresh[key] = new;
  }
  return ![Value(v, get) isEqual:Value(new, get)];
}
void SIMApplyAppearance(id v, UIResponder *container) {
  if (!gProxies.count || objc_getAssociatedObject(v, @selector(appearance))) return;
  objc_setAssociatedObject(v, @selector(appearance), @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
  // From the general to the particular: superclasses first, then more containers.
  NSArray *sorted = [gProxies sortedArrayWithOptions:NSSortStable usingComparator:^NSComparisonResult(SIMAppearanceProxy *a, SIMAppearanceProxy *b) {
    if (a->_class != b->_class) return [(id)a->_class isSubclassOfClass:b->_class] ? NSOrderedDescending : [(id)b->_class isSubclassOfClass:a->_class] ? NSOrderedAscending : NSOrderedSame;
    return a->_containers.count < b->_containers.count ? NSOrderedAscending : a->_containers.count > b->_containers.count ? NSOrderedDescending : NSOrderedSame;
  }];
  NSMutableSet *given = [NSMutableSet new];
  for (SIMAppearanceProxy *p in sorted) if ([p simApplies:v in:container]) for (NSInvocation *i in p->_calls) {
    NSString *name = NSStringFromSelector(i.selector);
    if (![given containsObject:name] && SetByApp(v, i, p->_class)) continue;
    [given addObject:name];  // a more particular proxy may change it again
    [i invokeWithTarget:v];
  }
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
+ (NSInteger)simAppearanceChanges { return gChanges; }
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

