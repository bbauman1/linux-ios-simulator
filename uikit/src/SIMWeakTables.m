#import <Foundation/Foundation.h>
#import <objc/runtime.h>

// Two faults in GNUstep's weak NSHashTable and NSMapTable, both of which crash the app:
// - Enumerating one after an object in it is gone returns whatever was on the stack in its place.
//   Asking for the count first drops the entries of objects that are gone.
// - -[NSHashTable anyObject] returns the raw slot, which isn't an object pointer.
typedef NSUInteger (*Enumerate)(id, SEL, NSFastEnumerationState *, id __unsafe_unretained *, NSUInteger);
static void FixEnumeration(Class table) {
  SEL sel = @selector(countByEnumeratingWithState:objects:count:);
  Method m = class_getInstanceMethod(table, sel);
  if (!m) return;
  Enumerate original = (Enumerate)method_getImplementation(m);
  method_setImplementation(m, imp_implementationWithBlock(^NSUInteger(id t, NSFastEnumerationState *state, id __unsafe_unretained *buffer, NSUInteger n) {
    if (state->state == 0) (void)[t count];
    memset((void *)buffer, 0, n * sizeof *buffer);  // an object that goes away meanwhile leaves nil
    return original(t, sel, state, buffer, n);
  }));
}
@interface SIMWeakTables : NSObject
@end
@implementation SIMWeakTables
+ (void)load {
  Class hash = object_getClass([NSHashTable weakObjectsHashTable]);
  FixEnumeration(hash);
  FixEnumeration(object_getClass([NSMapTable weakToStrongObjectsMapTable]));
  Method m = class_getInstanceMethod(hash, @selector(anyObject));
  if (m) method_setImplementation(m, imp_implementationWithBlock(^id(NSHashTable *t) {
    for (id o in t) if (o) return o;
    return nil;
  }));
}
@end
