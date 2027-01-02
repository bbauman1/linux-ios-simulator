#import <Foundation/Foundation.h>
#include <objc/runtime.h>
#include <objc/objc-arc.h>

static const char *KnownTypes(Class cls, SEL name, const char *types) {
    Method m = class_getInstanceMethod(cls, name);
    // An untyped lookup, in case the selector passed in carries the caller's own encoding.
    if (!m) m = class_getInstanceMethod(cls, sel_registerName(sel_getName(name)));
    const char *known = m ? method_getTypeEncoding(m) : NULL;
    return known ?: types;
}
IMP SIMClassReplaceMethod(Class cls, SEL name, IMP imp, const char *types) {
    return class_replaceMethod(cls, name, imp, KnownTypes(cls, name, types));
}
static void NotYetMade(void) {}
BOOL SIMClassAddMethod(Class cls, SEL name, IMP imp, const char *types) {
    types = KnownTypes(cls, name, types);
    // libobjc2 doesn't note a method whose function the class inherits already. Code that swaps methods adds such a copy first, so that
    // the swap stays within the class, and would then change the superclass. So the function is filled in afterwards.
    if (!cls || class_getMethodImplementation(cls, name) != imp) return class_addMethod(cls, name, imp, types);
    if (!class_addMethod(cls, name, (IMP)NotYetMade, types)) return NO;
    class_replaceMethod(cls, name, imp, types);
    return YES;
}

// Apple's objects begin where their memory begins, so a class that counts its own references may free() them. libobjc2 keeps the
// count in front of the object. It never looks there for a class with its own retain, so those get plain memory here.
static BOOL CountsItself(Class cls) {
    static IMP usual;
    if (!usual) usual = class_getMethodImplementation([NSObject class], @selector(retain));
    return class_getMethodImplementation(cls, @selector(retain)) != usual;
}
static void Run(Class cls, id object, SEL name, BOOL superFirst) {
    if (!cls) return;
    Class up = class_getSuperclass(cls);
    if (superFirst) Run(up, object, name, superFirst);
    unsigned n = 0;
    Method *all = class_copyMethodList(cls, &n);
    IMP found = NULL;
    for (unsigned i = 0; i < n; i++) if (!strcmp(sel_getName(method_getName(all[i])), sel_getName(name))) found = method_getImplementation(all[i]);
    free(all);
    if (found) ((void (*)(id, SEL))found)(object, name);
    if (!superFirst) Run(up, object, name, superFirst);
}
id SIMClassCreateInstance(Class cls, size_t extra) {
    if (!cls || !CountsItself(cls)) return class_createInstance(cls, extra);
    id object = (id)calloc(1, class_getInstanceSize(cls) + extra);
    if (!object) return nil;
    object_setClass(object, cls);
    Run(cls, object, sel_registerName(".cxx_construct"), YES);
    return object;
}
void *SIMDestructInstance(id object) {
    if (!object) return NULL;
    Run(object_getClass(object), object, sel_registerName(".cxx_destruct"), NO);
    objc_removeAssociatedObjects(object);
    if (CountsItself(object_getClass(object))) objc_delete_weak_refs(object);
    return (void *)object;
}
id SIMObjectDispose(id object) {
    if (!object || !CountsItself(object_getClass(object))) return object_dispose(object);
    free(SIMDestructInstance(object));
    return nil;
}

// MARK: Logging, in the form that Swift's os module writes
#include <os/log.h>
#include <time.h>
@interface SIMLog : NSObject
@end
@implementation SIMLog { @public NSString *_label; BOOL _on; }
@end
static SIMLog *Log(NSString *label, BOOL on) { SIMLog *l = [SIMLog new]; l->_label = [label copy]; l->_on = on; return l; }
os_log_t os_log_create(const char *subsystem, const char *category) { return (os_log_t)Log([NSString stringWithFormat:@"[%s:%s] ", subsystem ?: "", category ?: ""], YES); }
os_log_t _sim_os_log_default(void) { static SIMLog *l; static dispatch_once_t once; dispatch_once(&once, ^{ l = Log(@"", YES); }); return (os_log_t)l; }
os_log_t _sim_os_log_disabled(void) { static SIMLog *l; static dispatch_once_t once; dispatch_once(&once, ^{ l = Log(@"", NO); }); return (os_log_t)l; }
bool os_log_type_enabled(os_log_t log, os_log_type_t type) {
  static int lowest;
  static dispatch_once_t once;
  dispatch_once(&once, ^{
    NSUInteger at = [@[@"debug", @"info", @"notice", @"error", @"fault", @"off"] indexOfObject:[NSProcessInfo processInfo].environment[@"SIMULATOR_LOG"] ?: @""];
    lowest = at == NSNotFound ? 0 : (int)at;
  });
  int level = type == OS_LOG_TYPE_DEBUG ? 0 : type == OS_LOG_TYPE_INFO ? 1 : type == OS_LOG_TYPE_ERROR ? 3 : type == OS_LOG_TYPE_FAULT ? 4 : 2;
  return log && ((SIMLog *)log)->_on && level >= lowest;
}
void _sim_os_log(os_log_t log, os_log_type_t type, const char *format, ...) {
  if (!os_log_type_enabled(log, type)) return;
  @autoreleasepool {
    NSMutableString *f = [NSMutableString string];
    for (const char *p = format; *p;) {
      const char *q = p[0] == '%' && p[1] == '{' ? strchr(p, '}') : NULL;
      NSUInteger n = q ? 1 : p[0] == '%' && p[1] == '%' ? 2 : 1 + strcspn(p + 1, "%");
      [f appendString:[[[NSString alloc] initWithBytes:p length:n encoding:NSUTF8StringEncoding] autorelease] ?: @""];
      p = q ? q + 1 : p + n;
    }
    va_list list;
    va_start(list, format);
    NSString *text = [[[NSString alloc] initWithFormat:f arguments:list] autorelease];
    va_end(list);
    struct timespec now;
    struct tm local;
    clock_gettime(CLOCK_REALTIME, &now);
    localtime_r(&now.tv_sec, &local);
    const char *name = type == OS_LOG_TYPE_DEBUG ? "debug" : type == OS_LOG_TYPE_INFO ? "info" : type == OS_LOG_TYPE_ERROR ? "error" : type == OS_LOG_TYPE_FAULT ? "fault" : "notice";
    fprintf(stderr, "%02d:%02d:%02d.%03ld %s %s%s\n", local.tm_hour, local.tm_min, local.tm_sec, now.tv_nsec / 1000000, name, ((SIMLog *)log)->_label.UTF8String, text.UTF8String);
  }
}
