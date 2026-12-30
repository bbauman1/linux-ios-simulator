// Every program and library is linked with this. For `SomeProtocol.self`, Swift passes Objective-C a record in Apple's
// format, which only Apple's runtime turns into an object. Here each reference to one is pointed at the protocol that
// libobjc2 knows under that name. It comes last on the linker's command line, so it runs after the image's own classes
// and protocols are registered. A compiler that does this by itself leaves nothing to change.
#include "../runtime/SwiftClassAdapter.h"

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
