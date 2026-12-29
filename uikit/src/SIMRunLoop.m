// GNUstep knows the name NSRunLoopCommonModes but not what it stands for: a timer added to it never fires. UIKit runs
// the main run loop in the default mode only, also while a finger is down, so the default mode is the only common one.
#import <Foundation/Foundation.h>
#import <objc/runtime.h>

static NSArray *Modes(NSArray *modes) {
  NSMutableArray *m = [modes mutableCopy];
  NSUInteger i = [m indexOfObject:NSRunLoopCommonModes];
  if (i == NSNotFound) return modes;
  if ([m containsObject:NSDefaultRunLoopMode]) [m removeObjectAtIndex:i]; else m[i] = NSDefaultRunLoopMode;
  return m;
}
// Replaces a method with one made from the original.
static void Wrap(Class c, SEL s, id (^make)(IMP original)) {
  Method m = class_getInstanceMethod(c, s);
  if (m) method_setImplementation(m, imp_implementationWithBlock(make(method_getImplementation(m))));
}

@interface SIMRunLoop : NSObject
@end
@implementation SIMRunLoop
+ (void)load {
  Wrap(NSRunLoop.class, @selector(addTimer:forMode:), ^id(IMP old) {
    return ^(NSRunLoop *r, NSTimer *t, NSString *mode) {
      ((void (*)(id, SEL, id, id))old)(r, @selector(addTimer:forMode:), t, [mode isEqual:NSRunLoopCommonModes] ? NSDefaultRunLoopMode : mode);
    };
  });
  Wrap(NSObject.class, @selector(performSelector:withObject:afterDelay:inModes:), ^id(IMP old) {
    return ^(id o, SEL s, id arg, NSTimeInterval delay, NSArray *modes) {
      ((void (*)(id, SEL, SEL, id, NSTimeInterval, NSArray *))old)(o, @selector(performSelector:withObject:afterDelay:inModes:), s, arg, delay, Modes(modes));
    };
  });
  Wrap(NSObject.class, @selector(performSelectorOnMainThread:withObject:waitUntilDone:modes:), ^id(IMP old) {
    return ^(id o, SEL s, id arg, BOOL wait, NSArray *modes) {
      ((void (*)(id, SEL, SEL, id, BOOL, NSArray *))old)(o, @selector(performSelectorOnMainThread:withObject:waitUntilDone:modes:), s, arg, wait, Modes(modes));
    };
  });
}
@end
