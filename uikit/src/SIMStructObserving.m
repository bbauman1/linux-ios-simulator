// Observing properties that are structs, such as a view's bounds or a scroll view's contentOffset.
// GNUstep's observed setter takes its value from the registers of integers, so points and rectangles arrive as
// garbage. Here such a setter is put in first, with the right type, and GNUstep then leaves it in place.
#import "UIKitPrivate.h"
#import <objc/runtime.h>
#import <objc/message.h>
#include <ctype.h>

// The class that libobjc2 hides behind one object once a method is added to it, and the class above that one.
static IMP Above(id self, SEL _cmd) { return class_getMethodImplementation(class_getSuperclass(*(Class *)(__bridge void *)self), _cmd); }
static NSMutableDictionary<NSString *, NSString *> *gKeys;  // of setters
static NSString *KeyOf(SEL setter) {
  @synchronized(UIView.class) { return gKeys[@(sel_getName(setter))]; }
}

#define SETTER(Name, Type) \
  static void Name(id self, SEL _cmd, Type value) { \
    NSString *key = KeyOf(_cmd); \
    [self willChangeValueForKey:key]; \
    ((void (*)(id, SEL, Type))Above(self, _cmd))(self, _cmd, value); \
    [self didChangeValueForKey:key]; \
  }
typedef struct { double v[2]; } D2;
typedef struct { double v[3]; } D3;
typedef struct { double v[4]; } D4;
typedef struct { uintptr_t v[2]; } W2;
typedef struct { uintptr_t v[3]; } W3;
typedef struct { uintptr_t v[4]; } W4;
typedef struct { uintptr_t v[5]; } W5;
typedef struct { uintptr_t v[6]; } W6;
SETTER(SetD2, D2) SETTER(SetD3, D3) SETTER(SetD4, D4) SETTER(SetW2, W2) SETTER(SetW3, W3) SETTER(SetW4, W4) SETTER(SetW5, W5) SETTER(SetW6, W6)

// What a struct is made of: 'd' for doubles only, 'w' for whole words without any fraction, 0 for anything else.
static char Parts(const char *type) {
  BOOL doubles = NO, words = NO;
  for (const char *c = type; *c; c++) {
    if (*c == '{') { const char *name = c; while (*name && *name != '=' && *name != '}') name++; if (*name != '=') return 0; c = name; continue; }
    if (*c == '}') continue;
    if (*c == 'd') doubles = YES;
    else if (strchr("qQlL", *c)) words = YES;
    else return 0;
  }
  return doubles && words ? 0 : doubles ? 'd' : words ? 'w' : 0;
}
static IMP SetterFor(const char *type) {
  if (*type != '{') return NULL;
  NSUInteger size = 0;
  NSGetSizeAndAlignment(type, &size, NULL);
  char parts = Parts(type);
  if (parts == 'd') switch (size) { case 16: return (IMP)SetD2; case 24: return (IMP)SetD3; case 32: return (IMP)SetD4; }
  if (size == 16) return parts == 'w' ? (IMP)SetW2 : NULL;
  // Larger ones go through memory, whatever they are made of.
  switch ((size + 7) / 8) { case 3: return (IMP)SetW3; case 4: return (IMP)SetW4; case 5: return (IMP)SetW5; case 6: return (IMP)SetW6; }
  return NULL;
}
static void Prepare(id object, NSString *key) {
  const char *name = key.UTF8String;
  if (!object || !name || !*name || ((uintptr_t)(__bridge void *)object & 7)  /* kept in the pointer itself */) return;
  Class cls = [object class];
  if (cls != object_getClass(object) || ![cls automaticallyNotifiesObserversForKey:key]) return;
  SEL setter = NSSelectorFromString([NSString stringWithFormat:@"set%c%s:", toupper(*name), name + 1]);
  Method m = class_getInstanceMethod(cls, setter);
  if (!m) return;
  char type[512] = "";
  method_getArgumentType(m, 2, type, sizeof type);
  IMP typed = SetterFor(type);
  if (!typed) return;
  @synchronized(UIView.class) {
    if (!gKeys) gKeys = [NSMutableDictionary new];
    NSString *selector = @(sel_getName(setter));
    if (!gKeys[selector]) gKeys[selector] = [key copy];
  }
  object_addMethod_np(object, setter, typed, method_getTypeEncoding(m));  // does nothing if it is there already
}

static void (*gAdd)(id, SEL, id, NSString *, NSKeyValueObservingOptions, void *);
static void Add(id self, SEL _cmd, id observer, NSString *path, NSKeyValueObservingOptions options, void *context) {
  id object = self;
  NSArray<NSString *> *keys = [path componentsSeparatedByString:@"."];
  for (NSString *key in keys) {
    if ([key hasPrefix:@"@"]) break;
    Prepare(object, key);
    if (key == keys.lastObject) break;
    @try { object = [object valueForKey:key]; } @catch (NSException *e) { break; }
  }
  gAdd(self, _cmd, observer, path, options, context);
}
__attribute__((constructor)) static void ObserveStructs(void) {
  Method m = class_getInstanceMethod(NSObject.class, @selector(addObserver:forKeyPath:options:context:));
  gAdd = (void *)method_setImplementation(m, (IMP)Add);
}
