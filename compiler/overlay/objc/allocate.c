// Swift takes a subclass of a Swift class for a Swift class and makes objects from its metadata. For a class written in Objective-C
// that is a stand-in, which holds the class in its second word. The linker sends a module's calls here (--wrap=objc_allocWithZone).
#include <stdint.h>
extern void *__real_objc_allocWithZone(const uintptr_t *cls);
__attribute__((visibility("hidden"))) void *__wrap_objc_allocWithZone(const uintptr_t *cls) {
  return __real_objc_allocWithZone(cls && cls[0] == 0x305 ? (const uintptr_t *)cls[1] : cls);
}
