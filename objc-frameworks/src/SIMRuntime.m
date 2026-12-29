#import <Foundation/Foundation.h>
#include <objc/runtime.h>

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
