// Swift takes a subclass of a Swift class for a Swift class and makes objects from its metadata. For a class written in Objective-C
// that is a stand-in, which holds the class in its second word. The linker sends a module's calls here (--wrap=objc_allocWithZone).
#include <stdint.h>
extern void *__real_objc_allocWithZone(const uintptr_t *cls);
__attribute__((visibility("hidden"))) void *__wrap_objc_allocWithZone(const uintptr_t *cls) {
  return __real_objc_allocWithZone(cls && cls[0] == 0x305 ? (const uintptr_t *)cls[1] : cls);
}

// [[class alloc] initWithFrame:frame configuration:settings], for the initializer in WebKit.swift
struct rect { double x, y, width, height; };
extern void *objc_msgSend(void), *sel_registerName(const char *);
void *SIMMakeWebView(void *class, const struct rect *frame, void *settings) {
  const uintptr_t *c = class; if (c[0] == 0x305) class = (void *)c[1];
  void *new = ((void *(*)(void *, void *))(void *)objc_msgSend)(class, sel_registerName("alloc"));
  return ((void *(*)(void *, void *, struct rect, void *))(void *)objc_msgSend)(new, sel_registerName("initWithFrame:configuration:"), *frame, settings);
}
