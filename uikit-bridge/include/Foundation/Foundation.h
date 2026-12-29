// GNUstep's Foundation as a clang module, read only for its declarations.
#pragma once


#include_next <Foundation/Foundation.h>
// GNUstep's NS_ENUM doesn't tell Swift that the enum is one. Apple's does.
#undef NS_ENUM
#undef NS_OPTIONS
#define NS_ENUM(type, name) enum __attribute__((enum_extensibility(open))) name : type name; enum name : type
#define NS_OPTIONS(type, name) enum __attribute__((flag_enum, enum_extensibility(open))) name : type name; enum name : type
#define NS_TYPED_ENUM __attribute__((swift_wrapper(enum)))
#define NS_TYPED_EXTENSIBLE_ENUM __attribute__((swift_wrapper(struct)))
// Lets the generator tell CGFloat from double, which GNUstep makes the same type.
typedef double SIMFloat;
#define CGFloat SIMFloat
