// Compiled without ARC.
#import <objc/runtime.h>
#import <objc/objc-arc.h>
#import <Foundation/Foundation.h>
#import <SIMHost.h>
#import "UIKitPrivate.h"
#import "SIMBridge.h"
#include <Block.h>
extern void *_NSConcreteStackBlock[32];  // some versions of Block.h leave it out
#include "include/SimObjC.h"

static BOOL No(id self, SEL _cmd) { return NO; }
void so_keep_keyboard_away(void *view) { class_addMethod(object_getClass((id)view), sel_registerName("simWantsKeyboard"), (IMP)No, "C16@0:8"); }

#pragma mark Runtime

void *so_sel(const char *n) { return (void *)sel_registerName(n); }
const char *so_sel_name(void *s) { return sel_getName((SEL)s); }
so_ref so_class(const char *n) { return (void *)objc_getClass(n); }
void *so_object_class(void *o) { return (void *)object_getClass((id)o); }
so_ref so_superclass(void *c) { return (void *)class_getSuperclass((Class)c); }
const char *so_class_name(void *c) { return class_getName((Class)c); }
bool so_is_kind(void *o, void *c) { return [(id)o isKindOfClass:(Class)c]; }
bool so_responds(void *o, void *s) {
  if (class_isMetaClass(object_getClass((id)o))) [(Class)o class];  // see so_class_lookup
  return class_respondsToSelector(object_getClass((id)o), (SEL)s);
}
bool so_instances_respond(void *c, void *s) { [(Class)c class]; return class_respondsToSelector((Class)c, (SEL)s); }
void *so_lookup(void *o, so_ref c, void *s) {
  void *f = (void *)class_getMethodImplementation(c ? (Class)c : object_getClass((id)o), (SEL)s);
  return f ?: (void *)objc_msg_lookup((id)o, (SEL)s);  // a proxy, which has to be asked itself
}
bool so_takes_bool(void *o, void *s) {
  Method m = class_getInstanceMethod(object_getClass((id)o), (SEL)s);
  if (!m || method_getNumberOfArguments(m) != 3) return false;
  char t[8] = "";
  method_getArgumentType(m, 2, t, sizeof t);
  return t[0] == 'B' || t[0] == 'c' || t[0] == 'C';
}
bool so_returns_object(void *o, void *s) {
  Method m = class_getInstanceMethod(object_getClass((id)o), (SEL)s);
  char t[8] = "";
  if (m) method_getReturnType(m, t, sizeof t);
  return t[0] == '@';
}
void *so_class_lookup(void *c, void *s) {
  [(Class)c class];  // a class that was never sent a message has no method table yet
  return (void *)class_getMethodImplementation(object_getClass((id)c), (SEL)s);
}
void *so_alloc(void *c) { return [(Class)c alloc]; }
void *so_retain(void *o) { return objc_retain((id)o); }
void so_release(void *o) { objc_release((id)o); }
void *so_autorelease(void *o) { return objc_autorelease((id)o); }
void *so_date_components(const long *v, void *calendar, void *zone) {
  NSDateComponents *c = [[NSDateComponents new] autorelease];
  if (calendar) c.calendar = calendar;
  if (zone) c.timeZone = zone;
  c.era = v[0]; c.year = v[1]; c.month = v[2]; c.day = v[3]; c.hour = v[4]; c.minute = v[5]; c.second = v[6]; c.nanosecond = v[7]; c.weekday = v[8]; c.weekdayOrdinal = v[9]; c.quarter = v[10]; c.weekOfMonth = v[11]; c.weekOfYear = v[12]; c.yearForWeekOfYear = v[13];
  return c;
}
void so_date_components_get(void *o, long *v, void **calendar, void **zone) {
  NSDateComponents *c = o;
  *calendar = c.calendar; *zone = c.timeZone;
  v[0] = c.era; v[1] = c.year; v[2] = c.month; v[3] = c.day; v[4] = c.hour; v[5] = c.minute; v[6] = c.second; v[7] = c.nanosecond; v[8] = c.weekday; v[9] = c.weekdayOrdinal; v[10] = c.quarter; v[11] = c.weekOfMonth; v[12] = c.weekOfYear; v[13] = c.yearForWeekOfYear;
}
long so_undefined_component(void) { return NSDateComponentUndefined; }
void *so_date_interval(double start, double duration) {
  return [[[NSDateInterval alloc] initWithStartDate:[NSDate dateWithTimeIntervalSinceReferenceDate:start] duration:duration] autorelease];
}
double so_date_interval_start(void *i) { return [(NSDateInterval *)i startDate].timeIntervalSinceReferenceDate; }
double so_date_interval_duration(void *i) { return [(NSDateInterval *)i duration]; }
void *so_main_run_loop(void) { return [NSRunLoop mainRunLoop]; }
so_ref so_copy(void *o) { return [(id)o copy]; }
bool so_equal(void *a, void *b) { return [(id)a isEqual:(id)b]; }
unsigned long so_hash(void *o) { return [(id)o hash]; }
so_ref so_description(void *o) { return [(id)o description]; }
void *so_pool_push(void) { return objc_autoreleasePoolPush(); }
void so_pool_pop(void *p) { objc_autoreleasePoolPop(p); }

#pragma mark Swift classes

extern void *swift_retain(void *);
extern void swift_release(void *);
extern bool swift_isDeallocating(void *);

// The pointer to the Swift object sits behind the instance variables.
static void **Slot(id o) { return (void **)object_getIndexedIvars(o); }
static char kPeer;
static Class Root(void) { static Class c; if (!c) c = objc_getClass("NSObject"); return c; }
static BOOL IsPeerClass(Class c) { return class_respondsToSelector(c, @selector(simIsSwiftPeer)); }

static id PeerAlloc(Class self, SEL _cmd, NSZone *z) { return class_createInstance(self, sizeof(void *)); }
static BOOL PeerYes(id self, SEL _cmd) { return YES; }
static id PeerRetain(id self, SEL _cmd) {
  void *s = *Slot(self);
  if (s) { swift_retain(s); return self; }
  return ((id (*)(id, SEL))class_getMethodImplementation(Root(), _cmd))(self, _cmd);
}
static void PeerRelease(id self, SEL _cmd) {
  void *s = *Slot(self);
  if (s) { swift_release(s); return; }
  ((void (*)(id, SEL))class_getMethodImplementation(Root(), _cmd))(self, _cmd);
}
static NSUInteger PeerCount(id self, SEL _cmd) {
  void *s = *Slot(self);
  return s ? !swift_isDeallocating(s) : 0;  // read when a weak reference is loaded
}

void *so_peer_class(const char *name, void *superclass) {
  char unique[512];
  snprintf(unique, sizeof unique, "%s", name);
  for (int i = 2; objc_getClass(unique); i++) snprintf(unique, sizeof unique, "%s_%d", name, i);
  Class c = objc_allocateClassPair((Class)superclass, unique, 0);
  if (!IsPeerClass((Class)superclass)) {
    Class meta = object_getClass((id)c);
    class_addMethod(meta, @selector(allocWithZone:), (IMP)PeerAlloc, "@@:^v");
    class_addMethod(meta, @selector(alloc), (IMP)PeerAlloc, "@@:");
    class_addMethod(c, sel_registerName("simIsSwiftPeer"), (IMP)PeerYes, "B@:");
    class_addMethod(c, @selector(retain), (IMP)PeerRetain, "@@:");
    class_addMethod(c, @selector(release), (IMP)PeerRelease, "v@:");
    class_addMethod(c, @selector(retainCount), (IMP)PeerCount, "Q@:");
  }
  return (void *)c;
}
void so_peer_ready(void *c) { objc_registerClassPair((Class)c); }
// This runtime can tell methods apart by their types, so a method gets exactly the types that its callers were compiled with.
static const char *Types(Class super, SEL s, const char *protocol, BOOL instance, const char *fallback) {
  Method m = class_getInstanceMethod(super, s);
  if (m) return method_getTypeEncoding(m);
  Protocol *p = protocol ? objc_getProtocol(protocol) : nil;
  if (p) for (int required = 0; required < 2; required++) {
    struct objc_method_description d = protocol_getMethodDescription(p, s, required, instance);
    if (d.types) return d.types;
  }
  return fallback;
}
const char *so_protocol_method(const char *protocol, void *s, bool required, bool instance) {
  Protocol *p = objc_getProtocol(protocol);
  return p ? protocol_getMethodDescription(p, (SEL)s, required, instance).types : NULL;
}
void so_add_method(void *c, void *s, void *imp, const char *types, const char *protocol) {
  class_addMethod((Class)c, (SEL)s, (IMP)imp, Types(class_getSuperclass((Class)c), (SEL)s, protocol, YES, types));
}
void so_fits_width(void *c, bool (*set)(void *, double), void (*size)(void *, double *)) {
  class_addMethod((Class)c, @selector(simSetLayoutWidth:), imp_implementationWithBlock([^BOOL(id v, CGFloat w) { return set((void *)v, w); } copy]), "C@:d");
  class_addMethod((Class)c, @selector(simLayoutIntrinsicSize), imp_implementationWithBlock([^CGSize(id v) {
    double s[2] = {UIViewNoIntrinsicMetric, UIViewNoIntrinsicMetric};
    size((void *)v, s);
    return CGSizeMake(s[0], s[1]);
  } copy]), "{CGSize=dd}@:");
}
// The app's own version of a method, in place of the framework's. While it runs, the same method of the same object is the framework's,
// so that it can call `super`. Only the main thread calls these. Arguments go in registers, whole numbers and doubles each in their own
// on both kinds of processor, so one function takes any order of them. A CGRect doesn't on Intel, and a float is not a double.
typedef struct Running { void *object; const void *key; struct Running *outer; } Running;
static Running *running;
static char Shape(const char *t) {
  while (*t && strchr("rnNoORVA", *t)) t++;
  if (!strncmp(t, @encode(CGPoint), strlen(@encode(CGPoint))) || !strncmp(t, @encode(CGSize), strlen(@encode(CGSize)))) return 'p';
  return *t == 'd' ? 'd' : *t == 'v' ? 'v' : *t && strchr("@#:cCsSiIlLqQB*^", *t) ? 'i' : 0;
}
char *so_shape(void *c, void *s) {
  Method m = class_getInstanceMethod((Class)c, (SEL)s);
  if (!m) return NULL;
  unsigned n = method_getNumberOfArguments(m), whole = 0, doubles = 0;
  char *out = calloc(n + 1, 1), *t = method_copyReturnType(m);
  BOOL fits = (out[0] = Shape(t)) != 0;
  free(t);
  for (unsigned i = 2; i < n; i++) {
    t = method_copyArgumentType(m, i);
    char k = out[i - 1] = Shape(t);
    free(t);
    fits = fits && k && k != 'v';
    whole += k == 'i'; doubles += k == 'd' ? 1 : k == 'p' ? 2 : 0;
  }
  if (fits && whole <= 2 && doubles <= 4) return out;
  free(out);
  return NULL;
}
typedef struct { double x, y; } Two;
void so_extend(void *c, void *s, so_extension f, void *context) {
  Method m = class_getInstanceMethod((Class)c, (SEL)s);
  if (!m) return;
  IMP was = method_getImplementation(m), mine;
  typedef intptr_t (*Whole)(id, SEL, intptr_t, intptr_t, double, double, double, double);
  typedef Two (*Doubles)(id, SEL, intptr_t, intptr_t, double, double, double, double);
  char *t = method_copyReturnType(m), result = Shape(t);
  free(t);
  if (result == 'd' || result == 'p') {
    mine = imp_implementationWithBlock([^Two(id o, intptr_t a, intptr_t b, double x, double y, double z, double w) {
      for (Running *r = running; r; r = r->outer) if (r->object == (void *)o && r->key == context) return ((Doubles)was)(o, (SEL)s, a, b, x, y, z, w);
      Running me = {(void *)o, context, running};
      double d[4] = {x, y, z, w};
      running = &me;
      f(context, (void *)o, a, b, d);
      running = me.outer;
      return (Two){d[0], d[1]};
    } copy]);
  } else {
    mine = imp_implementationWithBlock([^intptr_t(id o, intptr_t a, intptr_t b, double x, double y, double z, double w) {
      for (Running *r = running; r; r = r->outer) if (r->object == (void *)o && r->key == context) return ((Whole)was)(o, (SEL)s, a, b, x, y, z, w);
      Running me = {(void *)o, context, running};
      double d[4] = {x, y, z, w};
      running = &me;
      intptr_t v = f(context, (void *)o, a, b, d);
      running = me.outer;
      return v;
    } copy]);
  }
  if (!class_addMethod((Class)c, method_getName(m), mine, method_getTypeEncoding(m))) method_setImplementation(m, mine);
}
void so_add_class_method(void *c, void *s, void *imp, const char *types) {
  // Not class_getSuperclass(meta): it links a class that isn't registered yet into the runtime's lists, and a metaclass then gets there twice.
  Class super = object_getClass((id)class_getSuperclass((Class)c));
  class_addMethod(object_getClass((id)c), (SEL)s, (IMP)imp, Types(super, (SEL)s, NULL, NO, types));
}
void so_add_protocol(void *c, const char *n) { Protocol *p = objc_getProtocol(n); if (p) class_addProtocol((Class)c, p); }
bool so_is_peer(void *o) { return IsPeerClass(object_getClass((id)o)); }
bool so_is_peer_class(void *c) { return IsPeerClass((Class)c); }
so_ref so_swift(void *o) { return *Slot((id)o); }
extern size_t object_getRetainCount_np(id);
extern BOOL objc_release_fast_no_destroy_np(id);
// One count is the Swift half's own. The others, such as that of a pool the object is still in, become counts on that half.
static void MoveCounts(id o, void *swift, size_t n) {
  for (size_t i = 1; i < n; i++) { swift_retain(swift); objc_release_fast_no_destroy_np(o); }
}
void so_move_counts(void *o, void *swift) {
  size_t n = object_getRetainCount_np((id)o);
  if (n <= 1 << 20) MoveCounts((id)o, swift, n);
}
// The runtime only clears weak references by itself for classes that count for themselves.
extern BOOL objc_delete_weak_refs(id);
void so_set_swift(void *o, so_ref s) { if (!s) objc_delete_weak_refs((id)o); *Slot((id)o) = s; }
void *so_framework_class(void *o) {
  Class c = object_getClass((id)o);
  while (IsPeerClass(c)) c = class_getSuperclass(c);
  return (void *)c;
}

#pragma mark Framework objects that Swift holds
// A label that Swift made, or got from a storyboard, has a Swift half too. With separate counts, that half would go away once
// Swift held no strong reference, and `weak var label` would become nil with the label still on the screen. So the object moves
// to a hidden subclass, whose retain and release count on the Swift half, as with the app's own classes above.

static char kShared, kOriginal;
static void **Half(id o) { return (void **)((char *)o + sizeof(Class)); }  // SIM_SWIFT_HALF, the first instance variable
static id SharedRetain(id self, SEL _cmd) {
  void *s = *Half(self);
  if (s) { swift_retain(s); return self; }
  return ((id (*)(id, SEL))class_getMethodImplementation(Root(), _cmd))(self, _cmd);
}
static void SharedRelease(id self, SEL _cmd) {
  void *s = *Half(self);
  if (s) { swift_release(s); return; }
  ((void (*)(id, SEL))class_getMethodImplementation(Root(), _cmd))(self, _cmd);
}
static NSUInteger SharedCount(id self, SEL _cmd) { void *s = *Half(self); return s ? !swift_isDeallocating(s) : 0; }
static Class SharedClass(id self, SEL _cmd) { return objc_getAssociatedObject(object_getClass(self), &kOriginal) ?: class_getSuperclass(object_getClass(self)); }
static BOOL IsShared(Class c) { return class_getMethodImplementation(c, @selector(retain)) == (IMP)SharedRetain; }
static void AddShared(Class s) {
  class_addMethod(s, @selector(retain), (IMP)SharedRetain, "@@:");
  class_addMethod(s, @selector(release), (IMP)SharedRelease, "v@:");
  class_addMethod(s, @selector(retainCount), (IMP)SharedCount, "Q@:");
}
static Class Shared(Class c) {
  Class s = objc_getAssociatedObject((id)c, &kShared);
  if (s) return s == Root() ? Nil : s;
  Ivar half = class_getInstanceVariable(c, "_simSwift");
  BOOL fits = half && ivar_getOffset(half) == sizeof(Class) && !IsShared(c) && !IsPeerClass(c) && !strstr(class_getName(c), "KVO");
  if (fits) {
    char name[512];
    snprintf(name, sizeof name, "SIMShared_%s", class_getName(c));
    s = objc_allocateClassPair(c, name, 0);
    AddShared(s);
    class_addMethod(s, @selector(class), (IMP)SharedClass, "#@:");
    objc_registerClassPair(s);
    [(id)s self];  // the first message fills the class's method table, which class_respondsToSelector reads
    objc_setAssociatedObject((id)s, &kOriginal, (id)c, OBJC_ASSOCIATION_ASSIGN);
  }
  objc_setAssociatedObject((id)c, &kShared, (id)(fits ? s : Root()), OBJC_ASSOCIATION_ASSIGN);
  return fits ? s : Nil;
}
bool so_share(void *p, void *swift) {
  id o = (id)p;
  Class c = [NSThread isMainThread] ? Shared(object_getClass(o)) : Nil;
  size_t n = object_getRetainCount_np(o);
  if (!c || n == 0 || n > 1 << 20) return false;
  MoveCounts(o, swift, n);
  *Half(o) = swift;
  // An object with associated values, such as an accessibility label, has a hidden class of its own that holds them. It must stay.
  Class own = *(Class *)o;
  if (own == object_getClass(o)) object_setClass(o, c); else AddShared(own);
  return true;
}
bool so_is_shared(void *p) { return IsShared(*(Class *)p); }
void *so_shared_swift(void *p) { return *Half((id)p); }
void so_unshare(void *p) { objc_delete_weak_refs((id)p); *Half((id)p) = NULL; }

#pragma mark Swift

typedef __attribute__((swiftcall)) void *(*Initializer)(__attribute__((swift_context)) void *);
void *so_make(void *f, void *type) { return ((Initializer)f)(type); }
extern void *swift_unownedRetain(void *);
extern void swift_unownedRelease(void *);
bool so_swift_is_dead(void *s) { return swift_isDeallocating(s); }
void so_swift_unowned_retain(void *s) { swift_unownedRetain(s); }
void so_swift_unowned_release(void *s) { swift_unownedRelease(s); }

static void (**gLoads)(void);
static long gLoadCount;
void so_register(void (*f)(void)) { gLoads = realloc(gLoads, (gLoadCount + 1) * sizeof f); gLoads[gLoadCount++] = f; }
long so_registration_count(void) { return gLoadCount; }
void (*so_registration(long i))(void) { return gLoads[i]; }

void *const *so_selectors(void) {
  static void **all;
  if (!all) {
    all = malloc(sizeof(void *) * (so_selector_count + 1));
    for (int i = 0; i < so_selector_count; i++) all[i] = (void *)sel_registerName(so_selector_names[i]);
  }
  return all;
}

#pragma mark Blocks

typedef struct { void *isa; int flags, reserved; void *invoke; struct SODescriptor *descriptor; void *context; void (*release)(void *); } SOBlock;
struct SODescriptor { unsigned long reserved, size; void (*copy)(void *, const void *); void (*dispose)(const void *); };
static void BlockCopy(void *to, const void *from) {}
static void BlockDispose(const void *b) { const SOBlock *k = b; k->release(k->context); }
static struct SODescriptor kDescriptor = {0, sizeof(SOBlock), BlockCopy, BlockDispose};
void *so_block(void *invoke, void *context, void (*release)(void *)) {
  SOBlock b = {_NSConcreteStackBlock, 1 << 25, 0, invoke, &kDescriptor, context, release};
  return _Block_copy(&b);
}
void *so_block_context(void *b) { return ((SOBlock *)b)->context; }
void *so_block_invoke(void *b) { return ((SOBlock *)b)->invoke; }
void *so_block_copy(void *b) { return _Block_copy(b); }
void so_block_release(void *b) { _Block_release(b); }

#pragma mark Foundation

@interface SOBox : NSObject { @public void *context; void (*free)(void *); NSValue *value; }
@end
@implementation SOBox
- (void)dealloc { free(context); [value release]; [super dealloc]; }
// A point, size or rectangle comes back to Swift as what it was, and is an NSValue for UIKit and Core Animation.
- (BOOL)isKindOfClass:(Class)c { return [super isKindOfClass:c] || (value && c == [NSValue class]); }
- (BOOL)respondsToSelector:(SEL)s { return [super respondsToSelector:s] || [value respondsToSelector:s]; }
- (id)forwardingTargetForSelector:(SEL)s { return value; }
- (BOOL)isEqual:(id)o { return o == self || (value && [value isEqual:[o isKindOfClass:[SOBox class]] ? ((SOBox *)o)->value : o]); }
- (NSUInteger)hash { return value ? value.hash : [super hash]; }
- (BOOL)simIsBoxedValue { return YES; }  // for UIControl
@end

SOKind so_kind(void *p) {
  id o = (id)p;
  if (class_isMetaClass(object_getClass(o))) return SO_CLASS;
#define IS(c, k) if ([o isKindOfClass:[c class]]) return k
  IS(NSString, SO_STRING); IS(NSNumber, SO_NUMBER); IS(NSArray, SO_ARRAY); IS(NSDictionary, SO_DICTIONARY); IS(NSSet, SO_SET);
  IS(NSDate, SO_DATE); IS(NSURL, SO_URL); IS(NSData, SO_DATA); IS(NSIndexPath, SO_INDEX_PATH); IS(NSIndexSet, SO_INDEX_SET);
  // Keeps its identity: notes and delegates name it
  if ([o isKindOfClass:NSTextStorage.class]) return SO_OTHER;
  IS(NSAttributedString, SO_ATTRIBUTED); IS(SOBox, SO_BOX); IS(NSNull, SO_NULL); IS(NSValue, SO_VALUE); IS(NSError, SO_NSERROR); IS(NSDateComponents, SO_DATE_COMPONENTS); IS(NSDateInterval, SO_DATE_INTERVAL);
  IS(NSTimeZone, SO_TIME_ZONE); IS(NSLocale, SO_LOCALE); IS(NSCalendar, SO_CALENDAR); IS(NSBundle, SO_BUNDLE);
  static Class color; if (!color) color = objc_getClass("SIMCGColor");
  if ([o isKindOfClass:color]) return SO_CGCOLOR;
  IS(SIMCGPath, SO_CGPATH); IS(SIMCGImage, SO_CGIMAGE); IS(SIMCGContext, SO_CGCONTEXT);
  return SO_OTHER;
}
void *so_string(const char *s, long n) { return [[[NSString alloc] initWithBytes:s length:n encoding:NSUTF8StringEncoding] autorelease]; }
char *so_string_utf8(void *s, long *n) {
  NSData *d = [(NSString *)s dataUsingEncoding:NSUTF8StringEncoding allowLossyConversion:YES];
  char *out = malloc([d length] + 1);
  memcpy(out, [d bytes], [d length]);
  *n = [d length];
  return out;
}
void *so_number_int(long long v) { return @(v); }
void *so_number_double(double v) { return @(v); }
void *so_number_bool(bool v) { return [NSNumber numberWithBool:v]; }
double so_number_double_value(void *n) { return [(NSNumber *)n doubleValue]; }
long long so_number_int_value(void *n) { return [(NSNumber *)n longLongValue]; }
char so_number_type(void *n) {
  if (n == [NSNumber numberWithBool:YES] || n == [NSNumber numberWithBool:NO]) return 'B';
  char t = *[(NSNumber *)n objCType];
  return t == 'd' || t == 'f' ? 'd' : t == 'B' ? 'B' : 'q';
}
void *so_array(void *const *o, long n) { return [NSArray arrayWithObjects:(const id *)o count:n]; }
long so_count(void *c) { return [(NSArray *)c count]; }
long so_length(void *d) { return [(NSData *)d length]; }
long so_count_indexes(void *p) { return [(NSIndexPath *)p length]; }
void *so_array_get(void *a, long i) { return [(NSArray *)a objectAtIndex:i]; }
void *so_dictionary(void *const *k, void *const *v, long n) { return [NSDictionary dictionaryWithObjects:(const id *)v forKeys:(const id *)k count:n]; }
void *so_dictionary_keys(void *d) { return [(NSDictionary *)d allKeys]; }
void *so_dictionary_get(void *d, void *k) { return [(NSDictionary *)d objectForKey:(id)k]; }
void *so_set(void *const *o, long n) { return [NSSet setWithObjects:(const id *)o count:n]; }
void *so_set_array(void *s) { return [(NSSet *)s allObjects]; }
void *so_date(double t) { return [NSDate dateWithTimeIntervalSinceReferenceDate:t]; }
double so_date_value(void *d) { return [(NSDate *)d timeIntervalSinceReferenceDate]; }
void *so_uuid(void *s) { return [[[NSUUID alloc] initWithUUIDString:(NSString *)s] autorelease]; }
void *so_uuid_string(void *u) { return [(NSUUID *)u UUIDString]; }
void *so_url(void *s) { return [NSURL URLWithString:(NSString *)s]; }
void *so_url_string(void *u) { return [(NSURL *)u absoluteString]; }
void *so_data(const void *b, long n) { return [NSData dataWithBytes:b length:n]; }
const void *so_data_bytes(void *d) { return [(NSData *)d bytes]; }
void *so_index_path(const long *i, long n) { return [NSIndexPath indexPathWithIndexes:(NSUInteger *)i length:n]; }
long so_index_path_get(void *p, long i) { return [(NSIndexPath *)p indexAtPosition:i]; }
void *so_index_set(const long *i, long n) {
  NSMutableIndexSet *s = [NSMutableIndexSet indexSet];
  for (long k = 0; k < n; k++) [s addIndex:i[k]];
  return s;
}
void so_index_set_get(void *s, long *out) { [(NSIndexSet *)s getIndexes:(NSUInteger *)out maxCount:[(NSIndexSet *)s count] inIndexRange:NULL]; }
void *so_attributed(void *s) { return [[[NSMutableAttributedString alloc] initWithString:(NSString *)s] autorelease]; }
void so_attributed_set(void *a, void *d, SORange r) { [(NSMutableAttributedString *)a setAttributes:(NSDictionary *)d range:NSMakeRange(r.a, r.b)]; }
void so_attributed_replace(void *a, SORange r, void *s) { [(NSMutableAttributedString *)a replaceCharactersInRange:NSMakeRange(r.a, r.b) withString:(NSString *)s]; }
void so_attributed_replace_attributed(void *a, SORange r, void *s) { [(NSMutableAttributedString *)a replaceCharactersInRange:NSMakeRange(r.a, r.b) withAttributedString:(NSAttributedString *)s]; }
void so_attributed_add(void *a, void *d, SORange r) { [(NSMutableAttributedString *)a addAttributes:(NSDictionary *)d range:NSMakeRange(r.a, r.b)]; }
void so_attributed_remove(void *a, void *name, SORange r) { [(NSMutableAttributedString *)a removeAttribute:(NSString *)name range:NSMakeRange(r.a, r.b)]; }
void so_attributed_editing(void *a, int begins) { if (begins) [(NSMutableAttributedString *)a beginEditing]; else [(NSMutableAttributedString *)a endEditing]; }
@interface NSObject (SOStorage)
- (NSRange)simEdits;
- (void)simTake:(id)style;
@end
void so_style_take(void *p, void *from) { [(NSObject *)p simTake:(id)from]; }
SORange so_storage_edits(void *s) { NSRange r = [(NSObject *)s simEdits]; return (SORange){r.location, r.length}; }
long so_attributed_length(void *a) { return (long)[(NSAttributedString *)a length]; }
void *so_attributed_string(void *a) { return [(NSAttributedString *)a string]; }
void *so_attributed_at(void *a, long i, SORange *out) {
  NSRange r;
  NSDictionary *d = [(NSAttributedString *)a attributesAtIndex:i effectiveRange:&r];
  *out = (SORange){r.location, r.length};
  return d ?: @{};
}
void *so_box(void *c, void (*f)(void *)) { SOBox *b = [[SOBox new] autorelease]; b->context = c; b->free = f; return b; }
void *so_value(const double *numbers, int count);
void *so_geometry_value(int kind, const double *n) {
  return kind == 5 ? (void *)[NSValue valueWithRange:NSMakeRange((NSUInteger)n[0], (NSUInteger)n[1])] : so_value(n, kind);
}
void so_box_set_geometry(void *b, int kind, const double *n) { ((SOBox *)b)->value = [(NSValue *)so_geometry_value(kind, n) retain]; }
void *so_box_context(void *b) { return ((SOBox *)b)->context; }
void *so_null(void) { return [NSNull null]; }
void *so_error(void *d, long c, so_ref m) { return [NSError errorWithDomain:(id)d code:c userInfo:m ? @{NSLocalizedDescriptionKey : (id)m} : nil]; }
void *so_error_domain(void *e) { return [(NSError *)e domain]; }
long so_error_code(void *e) { return [(NSError *)e code]; }
void *so_error_message(void *e) { return [(NSError *)e localizedDescription]; }
void *so_identified(SOKind k, void *n) {
  switch (k) {
    case SO_TIME_ZONE: return [NSTimeZone timeZoneWithName:(id)n] ?: [NSTimeZone timeZoneWithName:@"UTC"];
    case SO_LOCALE: return [[[NSLocale alloc] initWithLocaleIdentifier:(id)n] autorelease];
    case SO_CALENDAR: return [[[NSCalendar alloc] initWithCalendarIdentifier:(id)n] autorelease];
    default: return [NSBundle bundleWithPath:(id)n] ?: [NSBundle mainBundle];
  }
}
void *so_identifier(SOKind k, void *o) {
  switch (k) {
    case SO_TIME_ZONE: return [(NSTimeZone *)o name];
    case SO_LOCALE: return [(NSLocale *)o localeIdentifier];
    case SO_CALENDAR: return [(NSCalendar *)o calendarIdentifier];
    default: return [(NSBundle *)o bundlePath];
  }
}

#pragma mark CoreGraphics

void *so_cgcolor(double r, double g, double b, double a) { return [(id)CGColorCreateSRGB(r, g, b, a) autorelease]; }
void so_cgcolor_get(void *c, double *rgba) { memcpy(rgba, CGColorGetComponents((CGColorRef)c), 4 * sizeof(double)); }
void *so_cgpath(void *p) { return [[[SIMCGPath alloc] initTaking:p] autorelease]; }
so_ref so_cgpath_sr(void *p) { return SIMPath(p); }
void *so_cgimage(void *i) { return [[[SIMCGImage alloc] initTaking:i] autorelease]; }
so_ref so_cgimage_sr(void *i) { return SIMImage(i); }
int so_cgimage_kind(void *i) { SIMCGImage *g = (id)i; if (![g isKindOfClass:[SIMCGImage class]]) return 0; return (g->_opaque ? 1 : 0) | (g->_drawn ? 2 : 0); }
so_ref so_cgcontext_sr(void *c) { return SIMContext(c); }
@interface SOCGContext : SIMCGContext { @public void *swift; void (*done)(void *); }
@end
@implementation SOCGContext
- (void)dealloc { void *s = swift; void (*d)(void *) = done; [super dealloc]; d(s); }
@end
void *so_cgcontext(void *sr, double height, void *swift, void (*release)(void *)) {
  SOCGContext *c = [[SOCGContext alloc] initTaking:sr_retain(sr)];
  c->_flipped = height; c->swift = swift; c->done = release;
  return [c autorelease];
}
so_ref so_cgcontext_swift(void *c) { return [(id)c isKindOfClass:[SOCGContext class]] ? ((SOCGContext *)c)->swift : NULL; }

// Stands for the data that a PDF is written to: Swift's NSMutableData is a class of its own.
@interface SOPDFTarget : NSObject { @public void *data; void (*done)(void *, const void *, long); }
@end
@implementation SOPDFTarget
- (void)setData:(NSData *)d { done(data, d.bytes, (long)d.length); }
@end
void so_begin_pdf(void *data, void (*done)(void *data, const void *bytes, long length), SO4 r, void *info) {
  SOPDFTarget *t = [[SOPDFTarget new] autorelease];
  t->data = data; t->done = done;
  UIGraphicsBeginPDFContextToData((NSMutableData *)t, *(CGRect *)&r, (id)info);
}

#pragma mark Host

@interface SOFrameClient : NSObject <SIMFrameClient> { @public void (*frame)(void); bool (*busy)(void); }
@end
@implementation SOFrameClient
- (BOOL)simFrameAtTime:(NSTimeInterval)now { frame(); return YES; }
- (BOOL)simNeverSettles { return !busy(); }  // it runs for good, and is not a reason to wait by itself
@end
void so_each_frame(void (*f)(void), bool (*busy)(void)) { SOFrameClient *c = [SOFrameClient new]; c->frame = f; c->busy = busy; SIMAddFrameClient(c); }
void so_host_device(double w, double h, double s, double top, double bottom) { SIMHostSetDevice((SIMDevice){w, h, s, {top, 0, bottom, 0}}); }
@protocol SOSafeArea - (void)simSafeAreaChanged; - (void)simVeilBars:(NSValue *)bars; @end
void so_veil_bars(void *view, double top, double bottom, double own) { [(id<SOSafeArea>)view simVeilBars:[NSValue valueWithUIEdgeInsets:UIEdgeInsetsMake(top, own, bottom, 0)]]; }
void so_safe_area_changed(void *view) { [(id<SOSafeArea>)view simSafeAreaChanged]; }
// What UIKit asks when a view controller inside SwiftUI wants to be dismissed. `f` says whether SwiftUI had something to close.
void so_dismiss_outside(void *controller, bool (*f)(void *), void *context, void (*release)(void *)) {
  SOBox *box = [[SOBox new] autorelease];
  box->context = context; box->free = release;
  static char kBox;  // the block runtime here does not keep captured objects without ARC
  objc_setAssociatedObject((id)controller, &kBox, box, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
  objc_setAssociatedObject((id)controller, sel_registerName("simDismissOutside"), ^BOOL { return f(box->context); }, OBJC_ASSOCIATION_COPY_NONATOMIC);
}
void so_touches_above(void *view, void *above) { objc_setAssociatedObject((id)view, sel_registerName("simTouchesAbove"), (id)above, OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
void so_launch_with(void *d, void (*f)(void)) { SIMHostLaunchWith((__bridge id)d, ^{ f(); }); }
extern int SOPlayFlow(NSString *delegate);
int so_application_main(int argc, char **argv, const char *principal, const char *delegate) {
  if (getenv("SIM_FLOW")) return SOPlayFlow([NSString stringWithUTF8String:delegate]);
  return UIApplicationMain(argc, argv, principal ? [NSString stringWithUTF8String:principal] : nil, delegate ? [NSString stringWithUTF8String:delegate] : nil);
}

// What an NSValue holds, as numbers: 16 and 6 for transforms, 4 for a rectangle, 3 for a size, 2 for a point, 0 for anything else.
int so_value_geometry(void *value, double *out) {
  NSValue *v = (id)value;
  const char *t = v.objCType;
  if (strstr(t, "Range")) { NSRange r = v.rangeValue; out[0] = r.location; out[1] = r.length; return 5; }
  if (strstr(t, "Rect")) { CGRect r; [v getValue:&r]; out[0] = r.origin.x; out[1] = r.origin.y; out[2] = r.size.width; out[3] = r.size.height; return 4; }
  if (strstr(t, "Size")) { CGSize z; [v getValue:&z]; out[0] = z.width; out[1] = z.height; return 3; }
  if (strstr(t, "CATransform3D")) { [v getValue:out]; return 16; }
  if (strstr(t, "CGAffineTransform")) { [v getValue:out]; return 6; }
  if (strstr(t, "Point")) { CGPoint q; [v getValue:&q]; out[0] = q.x; out[1] = q.y; return 2; }
  return 0;
}
/// The other way round
void *so_value(const double *n, int count) {
  switch (count) {
    case 16: return (void *)[NSValue valueWithCATransform3D:*(const CATransform3D *)n];
    case 6: return (void *)[NSValue valueWithCGAffineTransform:*(const CGAffineTransform *)n];
    case 4: return (void *)[NSValue valueWithCGRect:CGRectMake(n[0], n[1], n[2], n[3])];
    case 3: return (void *)[NSValue valueWithCGSize:CGSizeMake(n[0], n[1])];
    default: return (void *)[NSValue valueWithCGPoint:CGPointMake(n[0], n[1])];
  }
}

static char gAttached;
void so_attach(void *owner, void *box) { objc_setAssociatedObject((id)owner, &gAttached, (id)box, OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
void *so_attached(void *owner) { return (void *)objc_getAssociatedObject((id)owner, &gAttached); }

#pragma mark Notifications

void so_forward_notifications(void (*receive)(void *name, void *_Nullable object, void *_Nullable userInfo)) {
  [NSNotificationCenter.defaultCenter addObserverForName:nil object:nil queue:nil usingBlock:^(NSNotification *n) {
    if ([n.name hasPrefix:@"UI"] || [n.name hasPrefix:@"NSTextStorage"]) receive((void *)n.name, (void *)n.object, (void *)n.userInfo);
  }];
}
