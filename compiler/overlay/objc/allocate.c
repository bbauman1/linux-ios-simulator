// Swift takes a subclass of a Swift class for a Swift class and makes objects from its metadata. For a class written in Objective-C
// that is a stand-in, which holds the class in its second word. The linker sends a module's calls here (--wrap=objc_allocWithZone).
#include <stdint.h>
extern void *__real_objc_allocWithZone(const uintptr_t *cls);
__attribute__((visibility("hidden"))) void *__wrap_objc_allocWithZone(const uintptr_t *cls) {
  return __real_objc_allocWithZone(cls && cls[0] == 0x305 ? (const uintptr_t *)cls[1] : cls);
}

// [[class alloc] init...], for the initializers in WebKit.swift, MetalKit.swift, _Metal_UIKit.swift MapKit.swift and CoreImage.swift
struct rect { double x, y, width, height; };
extern void *objc_msgSend(void), *sel_registerName(const char *);
#define HERE __attribute__((visibility("hidden")))
static void *new(void *class) {
  const uintptr_t *c = class; if (c[0] == 0x305) class = (void *)c[1];
  return ((void *(*)(void *, void *))(void *)objc_msgSend)(class, sel_registerName("alloc"));
}
static void *with(void *class, const char *init, const struct rect *frame, void *more) {
  return ((void *(*)(void *, void *, struct rect, void *))(void *)objc_msgSend)(new(class), sel_registerName(init), *frame, more);
}
HERE void *SIMMakeWebView(void *class, const struct rect *frame, void *settings) { return with(class, "initWithFrame:configuration:", frame, settings); }
HERE void *SIMMakeMetalView(void *class, const struct rect *frame, void *device) { return with(class, "initWithFrame:device:", frame, device); }
HERE void *SIMMakeObject(void *class) { return ((void *(*)(void *, void *))(void *)objc_msgSend)(new(class), sel_registerName("init")); }
HERE void *SIMMakeAnnotationView(void *class, void *annotation, void *identifier) { return ((void *(*)(void *, void *, void *, void *))(void *)objc_msgSend)(new(class), sel_registerName("initWithAnnotation:reuseIdentifier:"), annotation, identifier); }
