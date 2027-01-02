// Key-value observing of properties that hold a struct, such as frame, center and contentInset.
// GNUstep's setter for observed structs takes its value as if it were whole numbers in registers. Structs of decimal numbers aren't there, so the property got
// whatever was. (It refuses structs of more than 48 bytes, such as CATransform3D.) Once something is observed, its setters for such structs are exchanged here for ones that take a struct of the same shape.
#import <Foundation/Foundation.h>
#import <objc/runtime.h>
#include <objc/message.h>
#include <string.h>

// Calls pass a struct by its size and by whether it has only decimal numbers, whatever the names in it.
#define SHAPE(name, type, count) typedef struct { type v[count]; } name;
SHAPE(D1, double, 1) SHAPE(D2, double, 2) SHAPE(D3, double, 3) SHAPE(D4, double, 4) SHAPE(D5, double, 5) SHAPE(D6, double, 6)
SHAPE(L3, long, 3) SHAPE(L4, long, 4) SHAPE(L5, long, 5) SHAPE(L6, long, 6)

// The object's class as it is stored, which can be the hidden one that holds the setters of this object alone. ARC must not retain or release that one.
#define ISA(o) (*(Class __unsafe_unretained *)(__bridge void *)(o))
#define SETTER(shape) imp_implementationWithBlock([^(id self, shape value) { \
  [self willChangeValueForKey:key]; \
  ((void (*)(id, SEL, shape))class_getMethodImplementation(class_getSuperclass(ISA(self)), name))(self, name, value); \
  [self didChangeValueForKey:key]; } copy])

static IMP Setter(SEL name, NSString *key, const char *type) {
  NSUInteger size = 0; NSGetSizeAndAlignment(type, &size, NULL);
  BOOL decimal = YES;
  for (const char *c = strchr(type, '='); decimal && c && *c; c++) {
    if (*c == '{') { c = strchr(c, '='); if (!c) break; }
    else if (*c == '=' || *c == '}' || *c == 'd') continue;
    else decimal = NO;
  }
  if (decimal) switch (size / 8) {
    case 1: return SETTER(D1); case 2: return SETTER(D2); case 3: return SETTER(D3); case 4: return SETTER(D4); case 5: return SETTER(D5); case 6: return SETTER(D6); }
  else if (size > 16) switch ((size + 7) / 8) {
    case 3: return SETTER(L3); case 4: return SETTER(L4); case 5: return SETTER(L5); case 6: return SETTER(L6); }
  return NULL;  // Two whole numbers, such as an NSRange, arrive.
}

static void Repair(id object, NSString *key) {
  if (!object || ((uintptr_t)(__bridge void *)object & 7) || !key.length) return;
  static NSMutableDictionary *made; static dispatch_once_t once; dispatch_once(&once, ^{ made = [NSMutableDictionary new]; });
  NSString *setter = [NSString stringWithFormat:@"set%@%@:", [key substringToIndex:1].uppercaseString, [key substringFromIndex:1]];
  SEL name = NSSelectorFromString(setter);
  __unsafe_unretained Class own = ISA(object); unsigned count = 0; Method *all = class_copyMethodList(own, &count);
  if (own == [object class]) { free(all); return; }
  for (unsigned i = 0; i < count; i++) {
    if (!sel_isEqual(method_getName(all[i]), name)) continue;
    char *type = method_copyArgumentType(all[i], 2);
    if (type && *type == '{') @synchronized(made) {
      NSString *what = [NSString stringWithFormat:@"%@ %@ %s", setter, key, type];
      NSValue *ready = made[what];
      IMP imp = ready ? (IMP)ready.pointerValue : Setter(name, key, type);
      if (!ready) made[what] = [NSValue valueWithPointer:(void *)imp];
      if (imp && method_getImplementation(all[i]) != imp) method_setImplementation(all[i], imp);
    }
    free(type);
  }
  free(all);
}
static void RepairPath(id object, NSString *path, int depth) {
  NSRange dot = [path rangeOfString:@"."];
  NSString *key = dot.length ? [path substringToIndex:dot.location] : path;
  Repair(object, key);
  if (depth < 4) for (NSString *other in [[object class] keyPathsForValuesAffectingValueForKey:key]) RepairPath(object, other, depth + 1);
  if (dot.length && ![key hasPrefix:@"@"]) {
    id next = nil; @try { next = [object valueForKey:key]; } @catch (NSException *e) {}
    if (next) RepairPath(next, [path substringFromIndex:NSMaxRange(dot)], depth);
  }
}

__attribute__((constructor)) static void start(void) {
  SEL name = @selector(addObserver:forKeyPath:options:context:);
  Method method = class_getInstanceMethod([NSObject class], name);
  void (*add)(id, SEL, id, NSString *, NSKeyValueObservingOptions, void *) = (void *)method_getImplementation(method);
  method_setImplementation(method, imp_implementationWithBlock([^(id self, id observer, NSString *path, NSKeyValueObservingOptions options, void *context) {
    add(self, name, observer, path, options, context);
    RepairPath(self, path, 0);
  } copy]));

  // An object may go while something still observes it, since iOS 11. GNUstep raises an error there, and
  // crashes while writing its text, which names the object that has gone. So what it kept goes first, unasked.
  Class kept = NSClassFromString(@"_NSKVOObservationInfo");
  Ivar map = class_getInstanceVariable(kept, "_keyObserverMap");
  SEL leave = sel_registerName("dealloc");
  Method leaving = map ? class_getInstanceMethod(kept, leave) : NULL;
  if (!leaving) return;
  void (*dealloc)(void *, SEL) = (void *)method_getImplementation(leaving);
  ptrdiff_t place = ivar_getOffset(map);
  method_setImplementation(leaving, imp_implementationWithBlock([^(void *self) {
    void *observers = *(void **)((char *)self + place);
    if (observers) [(__bridge NSMutableDictionary *)observers removeAllObjects];
    dealloc(self, leave);
  } copy]));
}
