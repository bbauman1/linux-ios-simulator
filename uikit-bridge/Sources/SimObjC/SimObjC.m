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

#pragma mark Runtime

void *so_sel(const char *n) { return (void *)sel_registerName(n); }
const char *so_sel_name(void *s) { return sel_getName((SEL)s); }
so_ref so_class(const char *n) { return (void *)objc_getClass(n); }
void *so_object_class(void *o) { return (void *)object_getClass((id)o); }
so_ref so_superclass(void *c) { return (void *)class_getSuperclass((Class)c); }
const char *so_class_name(void *c) { return class_getName((Class)c); }
bool so_is_kind(void *o, void *c) { return [(id)o isKindOfClass:(Class)c]; }
bool so_responds(void *o, void *s) { return class_respondsToSelector(object_getClass((id)o), (SEL)s); }
bool so_instances_respond(void *c, void *s) { return class_respondsToSelector((Class)c, (SEL)s); }
void *so_lookup(void *o, so_ref c, void *s) {
  void *f = (void *)class_getMethodImplementation(c ? (Class)c : object_getClass((id)o), (SEL)s);
  return f ?: (void *)objc_msg_lookup((id)o, (SEL)s);  // a proxy, which has to be asked itself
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
static const char *Types(Class c, SEL s, const char *protocol, BOOL instance, const char *fallback) {
  Method m = class_getInstanceMethod(class_getSuperclass(c), s);
  if (m) return method_getTypeEncoding(m);
  Protocol *p = protocol ? objc_getProtocol(protocol) : nil;
  if (p) for (int required = 0; required < 2; required++) {
    struct objc_method_description d = protocol_getMethodDescription(p, s, required, instance);
    if (d.types) return d.types;
  }
  return fallback;
}
void so_add_method(void *c, void *s, void *imp, const char *types, const char *protocol) {
  class_addMethod((Class)c, (SEL)s, (IMP)imp, Types((Class)c, (SEL)s, protocol, YES, types));
}
void so_add_class_method(void *c, void *s, void *imp, const char *types) {
  Class meta = object_getClass((id)c);
  class_addMethod(meta, (SEL)s, (IMP)imp, Types(meta, (SEL)s, NULL, NO, types));
}
void so_add_protocol(void *c, const char *n) { Protocol *p = objc_getProtocol(n); if (p) class_addProtocol((Class)c, p); }
bool so_is_peer(void *o) { return IsPeerClass(object_getClass((id)o)); }
bool so_is_peer_class(void *c) { return IsPeerClass((Class)c); }
so_ref so_swift(void *o) { return *Slot((id)o); }
void so_set_swift(void *o, so_ref s) { *Slot((id)o) = s; }
void *so_framework_class(void *o) {
  Class c = object_getClass((id)o);
  while (IsPeerClass(c)) c = class_getSuperclass(c);
  return (void *)c;
}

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

@interface SOBox : NSObject { @public void *context; void (*free)(void *); }
@end
@implementation SOBox
- (void)dealloc { free(context); [super dealloc]; }
@end

SOKind so_kind(void *p) {
  id o = (id)p;
  if (class_isMetaClass(object_getClass(o))) return SO_CLASS;
#define IS(c, k) if ([o isKindOfClass:[c class]]) return k
  IS(NSString, SO_STRING); IS(NSNumber, SO_NUMBER); IS(NSArray, SO_ARRAY); IS(NSDictionary, SO_DICTIONARY); IS(NSSet, SO_SET);
  IS(NSDate, SO_DATE); IS(NSURL, SO_URL); IS(NSData, SO_DATA); IS(NSIndexPath, SO_INDEX_PATH); IS(NSIndexSet, SO_INDEX_SET);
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
void *so_attributed_string(void *a) { return [(NSAttributedString *)a string]; }
void *so_attributed_at(void *a, long i, SORange *out) {
  NSRange r;
  NSDictionary *d = [(NSAttributedString *)a attributesAtIndex:i effectiveRange:&r];
  *out = (SORange){r.location, r.length};
  return d ?: @{};
}
void *so_box(void *c, void (*f)(void *)) { SOBox *b = [[SOBox new] autorelease]; b->context = c; b->free = f; return b; }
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
so_ref so_cgcontext_sr(void *c) { return SIMContext(c); }

#pragma mark Host

@interface SOFrameClient : NSObject <SIMFrameClient> { @public void (*frame)(void); }
@end
@implementation SOFrameClient
- (BOOL)simFrameAtTime:(NSTimeInterval)now { frame(); return YES; }
- (BOOL)simNeverSettles { return YES; }  // it runs for good, and is not a reason to wait
@end
void so_each_frame(void (*f)(void)) { SOFrameClient *c = [SOFrameClient new]; c->frame = f; SIMAddFrameClient(c); }
void so_host_device(double w, double h, double s, double top, double bottom) { SIMHostSetDevice((SIMDevice){w, h, s, {top, 0, bottom, 0}}); }
void so_launch_with(void *d, void (*f)(void)) { SIMHostLaunchWith((__bridge id)d, ^{ f(); }); }
extern int SOPlayFlow(NSString *delegate);
int so_application_main(int argc, char **argv, const char *principal, const char *delegate) {
  if (getenv("SIM_FLOW")) return SOPlayFlow([NSString stringWithUTF8String:delegate]);
  return UIApplicationMain(argc, argv, principal ? [NSString stringWithUTF8String:principal] : nil, delegate ? [NSString stringWithUTF8String:delegate] : nil);
}

#pragma mark Notifications

void so_forward_notifications(void (*receive)(void *name, void *_Nullable object, void *_Nullable userInfo)) {
  [NSNotificationCenter.defaultCenter addObserverForName:nil object:nil queue:nil usingBlock:^(NSNotification *n) {
    if ([n.name hasPrefix:@"UI"]) receive((void *)n.name, (void *)n.object, (void *)n.userInfo);
  }];
}
