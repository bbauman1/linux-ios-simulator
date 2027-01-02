#pragma once
#if defined(__OBJC__) && !defined(__swift__) && !defined(SIM_SELECTOR_KEYS)
#define SIM_SELECTOR_KEYS
#ifndef _GNU_SOURCE
#define _GNU_SOURCE  // this can be the first header of a file that needs dladdr
#endif
#include <objc/runtime.h>
// Apps key associated objects by the getter's name: @selector(title) in the setter, _cmd in the getter. Linux's runtime can hold several
// records for one name, so a key that is a selector is looked up by its name. All other keys go to the runtime as they are.
static inline const void *SIMSelectorKey(SEL key) { return key ? (const void *)sel_registerName(sel_getName(key)) : 0; }
#ifdef __cplusplus
static inline id objc_getAssociatedObject(id object, SEL key) { return objc_getAssociatedObject(object, SIMSelectorKey(key)); }
static inline void objc_setAssociatedObject(id object, SEL key, id value, objc_AssociationPolicy policy) { objc_setAssociatedObject(object, SIMSelectorKey(key), value, policy); }
#else
// Macros with arguments, because apps also take the address of the functions.
static inline const void *SIMPlainKey(const void *key) { return key; }
#define SIMAssociationKey(key) _Generic((key), SEL: SIMSelectorKey, default: SIMPlainKey)(key)
#define objc_getAssociatedObject(object, key) objc_getAssociatedObject(object, SIMAssociationKey(key))
#define objc_setAssociatedObject(object, key, ...) objc_setAssociatedObject(object, SIMAssociationKey(key), __VA_ARGS__)
#endif
#endif
