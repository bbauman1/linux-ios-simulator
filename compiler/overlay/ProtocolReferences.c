// Every program and library is linked with this. For `SomeProtocol.self`, Swift passes Objective-C a record in Apple's
// format, which only Apple's runtime turns into an object. Here each reference to one is pointed at the protocol that
// libobjc2 knows under that name. It comes last on the linker's command line, so it runs after the image's own classes
// and protocols are registered. A compiler that does this by itself leaves nothing to change.
#include "../runtime/SwiftClassAdapter.h"
#include <stdlib.h>

extern apple_protocol *__start_objc_protorefs[] __attribute__((weak, visibility("hidden")));
extern apple_protocol *__stop_objc_protorefs[] __attribute__((weak, visibility("hidden")));

static void add(Protocol *p, const apple_method_list *in, BOOL required, BOOL instance) {
  for (uint32_t i = 0; in && i < in->count; i++) {
    const char *types = in->list[i].types ? in->list[i].types : ""; // Swift leaves out some that it can't describe
    protocol_addMethodDescription(p, sel_registerTypedName_np(in->list[i].name, types), types, required, instance);
  }
}
static Protocol *protocol(const apple_protocol *in) {
  Protocol *p = objc_getProtocol(in->name);
  if (p || !(p = objc_allocateProtocol(in->name))) return p;
  for (uintptr_t i = 0; in->protocols && i < in->protocols->count; i++) protocol_addProtocol(p, protocol(in->protocols->list[i]));
  add(p, in->methods, YES, YES);
  add(p, in->classMethods, YES, NO);
  add(p, in->optionalMethods, NO, YES);
  add(p, in->optionalClassMethods, NO, NO);
  objc_registerProtocol(p);
  return p;
}
__attribute__((constructor)) static void sim_find_protocols(void) {
  for (apple_protocol **p = __start_objc_protorefs; p < __stop_objc_protorefs; p++)
    if (*p) *p = (apple_protocol *)protocol(*p);
}

// An extension can belong to a class that Swift lays out only at first use, because a class that it comes from is generic.
// The runtime of compiler-1 adds the extension's methods at once, to a class that isn't there yet. So such extensions are
// taken off its list before it runs. At the end the classes are asked for, and get their methods.
extern apple_category *__start_objc_catlist[] __attribute__((weak, visibility("hidden")));
extern apple_category *__stop_objc_catlist[] __attribute__((weak, visibility("hidden")));
extern Class __start_objc_classlist[] __attribute__((weak, visibility("hidden")));
extern Class __stop_objc_classlist[] __attribute__((weak, visibility("hidden")));
typedef struct { uintptr_t one; Class (*update)(Class, void *); } class_stub;
extern class_stub *__start_objc_stublist[] __attribute__((weak, visibility("hidden")));
extern class_stub *__stop_objc_stublist[] __attribute__((weak, visibility("hidden")));

enum { written_in_swift = 1 << 30, resolved = 1 << 9 };
static unsigned long info(Class c) { return (unsigned long)((swift_gs_class *)c)->objc2[2]; }
static apple_category **late;
static size_t lateCount;

__attribute__((constructor(101))) static void sim_keep_extensions(void) {
  for (apple_category **c = __start_objc_catlist; c < __stop_objc_catlist; c++) {
    if (!*c || !(*c)->cls || (info((*c)->cls) & (written_in_swift | resolved)) != written_in_swift) continue;
    Class *own = __start_objc_classlist;
    while (own < __stop_objc_classlist && *own != (*c)->cls) own++;
    if (own < __stop_objc_classlist) continue;
    if (!late) late = calloc(__stop_objc_catlist - __start_objc_catlist, sizeof *late);
    late[lateCount++] = *c;
    *c = NULL;
  }
}
static void add_methods(Class cls, const apple_method_list *in) {
  for (uint32_t i = 0; in && i < in->count; i++)
    class_replaceMethod(cls, sel_registerTypedName_np(in->list[i].name, in->list[i].types), in->list[i].imp, in->list[i].types);
}
__attribute__((constructor)) static void sim_add_extensions(void) {
  if (lateCount)
    for (class_stub **s = __start_objc_stublist; s < __stop_objc_stublist; s++) if (*s) (*s)->update(NULL, NULL);
  for (size_t i = 0; i < lateCount; i++) {
    Class cls = late[i]->cls;
    if (!(info(cls) & resolved)) continue;
    add_methods(cls, late[i]->methods);
    add_methods(object_getClass((id)cls), late[i]->classMethods);
    for (uintptr_t k = 0; late[i]->protocols && k < late[i]->protocols->count; k++) class_addProtocol(cls, protocol(late[i]->protocols->list[k]));
  }
  free(late);
}
