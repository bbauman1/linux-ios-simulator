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
BOOL SIMClassAddMethod(Class cls, SEL name, IMP imp, const char *types) {
    return class_addMethod(cls, name, imp, KnownTypes(cls, name, types));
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
