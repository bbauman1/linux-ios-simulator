// Registers classes that Swift emits (Apple objc4 read-only data) with libobjc2.
// See ../DESIGN.md. Prototype: 64-bit, gnustep-2.0 ABI only.
#pragma once
#include <objc/runtime.h>
#include <stddef.h>
#include <stdint.h>
#ifdef __cplusplus
extern "C" {
#endif

// Apple-format data, exactly as Swift's IRGen emits it (GenClass.cpp).
typedef struct { const char *name; const char *types; IMP imp; } apple_method;
typedef struct { uint32_t entsize, count; apple_method list[]; } apple_method_list;
typedef struct { size_t *offset; const char *name, *type; uint32_t log2align, size; } apple_ivar;
typedef struct { uint32_t entsize, count; apple_ivar list[]; } apple_ivar_list;
typedef struct apple_protocol {
  void *isa;
  const char *name;
  const struct apple_protocol_list *protocols;
  const apple_method_list *methods, *classMethods, *optionalMethods, *optionalClassMethods;
  const void *properties;
} apple_protocol;
typedef struct apple_protocol_list { uintptr_t count; const apple_protocol *list[]; } apple_protocol_list;
typedef struct {
  const char *name;
  Class cls;
  const apple_method_list *methods, *classMethods;
  const apple_protocol_list *protocols;
} apple_category;
typedef struct {
  uint32_t flags, instanceStart, instanceSize, reserved;
  const uint8_t *ivarLayout;
  const char *name;
  const apple_method_list *methods;
  const apple_protocol_list *protocols;
  const apple_ivar_list *ivars;
  const uint8_t *weakIvarLayout;
  const void *properties;
} apple_class_ro;

// The proposed class header: libobjc2's whole objc_class, then Swift's Data
// word (ro-data pointer | 2). Swift's own class fields follow it.
typedef struct swift_gs_class {
  struct swift_gs_class *isa, *superclass;
  void *objc2[15];
  uintptr_t data;
} swift_gs_class;

// Fills in the libobjc2 part of a class and its metaclass, then loads it.
// Bit 30 of libobjc2's `info` word (objc2[2]) must be set on Swift classes.
void swift_gnustep_registerClass(swift_gs_class *cls);
void swift_gnustep_registerClasses(swift_gs_class **classes, size_t count);
// Called for each image at load. objcInit is its `.objc_init` record, or null.
void swift_gnustep_registerImage(void *objcInit, swift_gs_class **begin, swift_gs_class **end,
                                   const apple_category **categories, const apple_category **categoriesEnd);
#ifdef __cplusplus
}
#endif
