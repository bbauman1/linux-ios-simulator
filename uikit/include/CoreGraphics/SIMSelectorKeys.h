#pragma once
#if defined(__OBJC__) && !defined(__swift__) && !defined(SIM_SELECTOR_KEYS)
#define SIM_SELECTOR_KEYS
#ifndef _GNU_SOURCE
#define _GNU_SOURCE  // this can be the first header of a file that needs dladdr
#endif
#include <objc/runtime.h>
// Apps key associated objects by the getter's name: @selector(title) in the setter, _cmd in the getter. Linux's runtime can hold several
// records for one name, so a key that is a selector is looked up by its name. All other keys go to the runtime as they are.
// Macros of the functions' own names, so that their addresses can still be taken. Some code uses those as keys.
#ifdef __cplusplus
static inline const void *SIMAssociatedKey(SEL key) { return key ? (const void *)sel_registerName(sel_getName(key)) : 0; }
static inline const void *SIMAssociatedKey(const void *key) { return key; }
static inline const void *SIMAssociatedKey(decltype(nullptr)) { return 0; }
#else
static inline __attribute__((overloadable)) const void *SIMAssociatedKey(SEL key) { return key ? (const void *)sel_registerName(sel_getName(key)) : 0; }
static inline __attribute__((overloadable)) const void *SIMAssociatedKey(const void *key) { return key; }
#endif
#define objc_getAssociatedObject(object, ...) objc_getAssociatedObject(object, SIMAssociatedKey(__VA_ARGS__))
#define objc_setAssociatedObject(object, key, ...) objc_setAssociatedObject(object, SIMAssociatedKey(key), __VA_ARGS__)
#endif
