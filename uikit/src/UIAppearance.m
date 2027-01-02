#define _GNU_SOURCE 1
// Appearance proxies, and names that apps use but that do nothing on a simulated device.
#import "UIKitPrivate.h"
#import "UIBarAppearancePrivate.h"
#import <dlfcn.h>
#import <objc/runtime.h>

@interface SIMAppearanceProxy : NSProxy { @public Class _class; NSArray<Class> *_containers; UITraitCollection *_traits; NSMutableArray<NSInvocation *> *_calls; }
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
  if ([v isKindOfClass:[UINavigationBar class]] || [v isKindOfClass:[UITabBar class]] || [v isKindOfClass:[UIToolbar class]]) {
    if (sel_isEqual(i.selector, @selector(setTintColor:))) return v.simSetTint != nil;
    return sel_isEqual(i.selector, @selector(setStandardAppearance:)) ? SIMBarWasGiven(v, @selector(standardAppearance)) : sel_isEqual(i.selector, @selector(setScrollEdgeAppearance:)) ? SIMBarWasGiven(v, @selector(scrollEdgeAppearance))
      : sel_isEqual(i.selector, @selector(setCompactAppearance:)) ? SIMBarWasGiven(v, @selector(compactAppearance)) : sel_isEqual(i.selector, @selector(setCompactScrollEdgeAppearance:)) && SIMBarWasGiven(v, @selector(compactScrollEdgeAppearance));
  }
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
static BOOL gForTraits;  // whether any proxy is only for some traits
// `only`: the setters to call, or nil for all. `given`: what appearances have set on the object so far.
static void Apply(id v, UIResponder *container, NSSet<NSString *> *only, NSMutableSet<NSString *> *given) {
  UITraitCollection *traits = gForTraits ? ([v respondsToSelector:@selector(traitCollection)] ? [v traitCollection] : [(id)container traitCollection]) : nil;
  // From the general to the particular: superclasses first, then more containers, then those for some traits.
  NSArray *sorted = [gProxies sortedArrayWithOptions:NSSortStable usingComparator:^NSComparisonResult(SIMAppearanceProxy *a, SIMAppearanceProxy *b) {
    if (a->_class != b->_class) return [(id)a->_class isSubclassOfClass:b->_class] ? NSOrderedDescending : [(id)b->_class isSubclassOfClass:a->_class] ? NSOrderedAscending : NSOrderedSame;
    return a->_containers.count < b->_containers.count ? NSOrderedAscending : a->_containers.count > b->_containers.count ? NSOrderedDescending : [@(a->_traits.simSpecified.count) compare:@(b->_traits.simSpecified.count)];
  }];
  for (SIMAppearanceProxy *p in sorted) if ((!p->_traits || [traits containsTraitsInCollection:p->_traits]) && [p simApplies:v in:container]) for (NSInvocation *i in p->_calls) {
    NSString *name = NSStringFromSelector(i.selector);
    if (only && ![only containsObject:name]) continue;
    if (![given containsObject:name] && SetByApp(v, i, p->_class)) continue;
    [given addObject:name];  // a more particular proxy may change it again
    [i invokeWithTarget:v];
  }
}
void SIMApplyAppearance(id v, UIResponder *container) {
  if (!gProxies.count || objc_getAssociatedObject(v, @selector(appearance))) return;
  NSMutableSet *given = [NSMutableSet new];
  objc_setAssociatedObject(v, @selector(appearance), given, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
  Apply(v, container, nil, given);
}
// Other traits, such as dark mode: sets again what some proxy has only for some traits.
void SIMAppearanceTraitsChanged(UIView *v) {
  NSMutableSet *given = gForTraits ? objc_getAssociatedObject(v, @selector(appearance)) : nil, *only = nil;
  if (!given) return;
  for (SIMAppearanceProxy *p in gProxies) if (p->_traits && [v isKindOfClass:p->_class]) for (NSInvocation *i in p->_calls) {
    if (!only) only = [NSMutableSet new];
    [only addObject:NSStringFromSelector(i.selector)];
  }
  if (only) Apply(v, v.nextResponder, only, given);
}
static id Proxy(Class cls, UITraitCollection *traits, NSArray *containers) {
  if (!gProxies) gProxies = [NSMutableArray new];
  for (SIMAppearanceProxy *p in gProxies) if (p->_class == cls && [p->_containers isEqual:containers] && (p->_traits == traits || [p->_traits isEqual:traits])) return p;
  SIMAppearanceProxy *p = [SIMAppearanceProxy alloc];
  p->_class = cls; p->_containers = [containers copy]; p->_traits = traits; gForTraits = gForTraits || traits; p->_calls = [NSMutableArray new];
  [gProxies addObject:p];
  return p;
}
static NSArray *Classes(Class first, va_list rest) {
  NSMutableArray *all = [NSMutableArray new];
  for (Class c = first; c; c = va_arg(rest, Class)) [all addObject:c];
  return all;
}
@implementation UIView (UIAppearance)
+ (instancetype)appearance { return Proxy(self, nil, @[]); }
+ (instancetype)appearanceForTraitCollection:(UITraitCollection *)t { return Proxy(self, t, @[]); }
+ (instancetype)appearanceForTraitCollection:(UITraitCollection *)t whenContainedInInstancesOfClasses:(NSArray *)containers { return Proxy(self, t, containers); }
+ (instancetype)appearanceWhenContainedInInstancesOfClasses:(NSArray *)containers { return Proxy(self, nil, containers); }
+ (instancetype)appearanceWhenContainedIn:(Class)first, ... { va_list rest; va_start(rest, first); id p = Proxy(self, nil, Classes(first, rest)); va_end(rest); return p; }
@end
@implementation UIBarItem (UIAppearance)
+ (instancetype)appearance { return Proxy(self, nil, @[]); }
+ (instancetype)appearanceForTraitCollection:(UITraitCollection *)t { return Proxy(self, t, @[]); }
+ (instancetype)appearanceForTraitCollection:(UITraitCollection *)t whenContainedInInstancesOfClasses:(NSArray *)containers { return Proxy(self, t, containers); }
+ (instancetype)appearanceWhenContainedInInstancesOfClasses:(NSArray *)containers { return Proxy(self, nil, containers); }
+ (instancetype)appearanceWhenContainedIn:(Class)first, ... { va_list rest; va_start(rest, first); id p = Proxy(self, nil, Classes(first, rest)); va_end(rest); return p; }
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

