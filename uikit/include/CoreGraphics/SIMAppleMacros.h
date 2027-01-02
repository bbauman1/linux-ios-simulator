// Macros that Apple's Foundation, UIKit and system headers define and that Objective-C code for iOS uses in its own headers.
// Each is left alone if something else already defined it.
#pragma once
#include <sys/stat.h>  // uses __unused as a name on some systems, so it goes first

#define SIM_HAS_ATTRIBUTE(x) __has_attribute(x)
#ifndef NS_SWIFT_NAME
#define NS_SWIFT_NAME(...) __attribute__((swift_name(#__VA_ARGS__)))
#endif
#ifndef CF_SWIFT_NAME
#define CF_SWIFT_NAME(...) NS_SWIFT_NAME(__VA_ARGS__)
#endif
#ifndef NS_SWIFT_UNAVAILABLE
#define NS_SWIFT_UNAVAILABLE(msg) __attribute__((availability(swift, unavailable, message = msg)))
#endif
#ifndef NS_SWIFT_UI_ACTOR
#define NS_SWIFT_UI_ACTOR
#endif
#ifndef NS_SWIFT_NONISOLATED
#define NS_SWIFT_NONISOLATED
#endif
#ifndef NS_NOESCAPE
#define NS_NOESCAPE __attribute__((noescape))
#endif
#ifndef NS_SWIFT_SENDABLE
#define NS_SWIFT_SENDABLE
#endif
#ifndef NS_SWIFT_NOTHROW
#define NS_SWIFT_NOTHROW
#endif
#ifndef NS_REFINED_FOR_SWIFT
#if __has_attribute(swift_private)
#define NS_REFINED_FOR_SWIFT __attribute__((swift_private))
#else
#define NS_REFINED_FOR_SWIFT
#endif
#endif
#ifndef NS_TYPED_ENUM
#define NS_TYPED_ENUM __attribute__((swift_newtype(enum)))
#endif
#ifndef NS_TYPED_EXTENSIBLE_ENUM
#define NS_TYPED_EXTENSIBLE_ENUM __attribute__((swift_newtype(struct)))
#endif
#ifndef NS_STRING_ENUM
#define NS_STRING_ENUM NS_TYPED_ENUM
#endif
#ifndef NS_EXTENSIBLE_STRING_ENUM
#define NS_EXTENSIBLE_STRING_ENUM NS_TYPED_EXTENSIBLE_ENUM
#endif
#ifndef NS_CLOSED_ENUM
#define NS_CLOSED_ENUM(type, name) enum name : type name; enum __attribute__((enum_extensibility(closed))) name : type
#endif
#ifndef NS_ERROR_ENUM
#define SIM_ERROR_ENUM_1(domain) enum __attribute__((ns_error_domain(domain)))
#define SIM_ERROR_ENUM_2(domain, name) enum name : NSInteger name; enum __attribute__((ns_error_domain(domain))) name : NSInteger
#define SIM_ERROR_ENUM_PICK(a, b, pick, ...) pick
#define NS_ERROR_ENUM(...) SIM_ERROR_ENUM_PICK(__VA_ARGS__, SIM_ERROR_ENUM_2, SIM_ERROR_ENUM_1)(__VA_ARGS__)
#endif
#ifndef NS_REQUIRES_SUPER
#define NS_REQUIRES_SUPER __attribute__((objc_requires_super))
#endif
#ifndef NS_RETURNS_INNER_POINTER
#define NS_RETURNS_INNER_POINTER __attribute__((objc_returns_inner_pointer))
#endif
#ifndef NS_FORMAT_ARGUMENT
#define NS_FORMAT_ARGUMENT(n) __attribute__((format_arg(n)))
#endif
#ifndef FOUNDATION_STATIC_INLINE
#define FOUNDATION_STATIC_INLINE static __inline__
#endif
#ifndef UIKIT_STATIC_INLINE
#define UIKIT_STATIC_INLINE static inline
#endif
#ifndef CF_ASSUME_NONNULL_BEGIN
#define CF_ASSUME_NONNULL_BEGIN _Pragma("clang assume_nonnull begin")
#define CF_ASSUME_NONNULL_END _Pragma("clang assume_nonnull end")
#endif
#ifndef CF_BRIDGED_TYPE
#define CF_BRIDGED_TYPE(t) __attribute__((objc_bridge(t)))
#endif
#ifndef UI_APPEARANCE_SELECTOR
#define UI_APPEARANCE_SELECTOR __attribute__((annotate("ui_appearance_selector")))
#endif
#ifndef __unused
#define __unused __attribute__((__unused__))
#endif
#ifndef __used
#define __used __attribute__((__used__))
#endif
#ifndef __deprecated
#define __deprecated __attribute__((__deprecated__))
#endif
#ifndef __deprecated_msg
#define __deprecated_msg(msg) __attribute__((__deprecated__(msg)))
#endif
#ifndef __deprecated_enum_msg
#define __deprecated_enum_msg(msg) __attribute__((__deprecated__(msg)))
#endif
#ifndef __unavailable
#define __unavailable __attribute__((__unavailable__))
#endif
#ifndef DEPRECATED_ATTRIBUTE
#define DEPRECATED_ATTRIBUTE __attribute__((__deprecated__))
#endif
#ifndef DEPRECATED_MSG_ATTRIBUTE
#define DEPRECATED_MSG_ATTRIBUTE(msg) __attribute__((__deprecated__(msg)))
#endif
// Older ways to say since which version something exists. Everything exists here.
#ifndef NS_AVAILABLE_IOS
#define NS_AVAILABLE_IOS(...)
#endif
#ifndef NS_DEPRECATED_IOS
#define NS_DEPRECATED_IOS(...)
#endif
#ifndef NS_CLASS_AVAILABLE_IOS
#define NS_CLASS_AVAILABLE_IOS(...)
#endif
#ifndef NS_CLASS_DEPRECATED_IOS
#define NS_CLASS_DEPRECATED_IOS(...)
#endif
#ifndef NS_ENUM_AVAILABLE_IOS
#define NS_ENUM_AVAILABLE_IOS(...)
#endif
#ifndef NS_ENUM_DEPRECATED_IOS
#define NS_ENUM_DEPRECATED_IOS(...)
#endif
#ifndef NS_AVAILABLE_IPHONE
#define NS_AVAILABLE_IPHONE(...)
#endif
#ifndef NS_EXTENSION_UNAVAILABLE
#define NS_EXTENSION_UNAVAILABLE(...)
#endif
#ifndef NS_EXTENSION_UNAVAILABLE_IOS
#define NS_EXTENSION_UNAVAILABLE_IOS(...)
#endif
#ifndef NS_EXTENSION_UNAVAILABLE_MAC
#define NS_EXTENSION_UNAVAILABLE_MAC(...)
#endif
#ifndef __IOS_AVAILABLE
#define __IOS_AVAILABLE(...)
#endif
#ifndef __IOS_DEPRECATED
#define __IOS_DEPRECATED(...)
#endif
#ifndef __OSX_AVAILABLE
#define __OSX_AVAILABLE(...)
#endif
#ifndef __OSX_AVAILABLE_STARTING
#define __OSX_AVAILABLE_STARTING(...)
#endif
#ifndef __OSX_AVAILABLE_BUT_DEPRECATED
#define __OSX_AVAILABLE_BUT_DEPRECATED(...)
#endif
#ifndef __OSX_AVAILABLE_BUT_DEPRECATED_MSG
#define __OSX_AVAILABLE_BUT_DEPRECATED_MSG(...)
#endif
#ifndef __OSX_DEPRECATED
#define __OSX_DEPRECATED(...)
#endif
#ifndef __TVOS_AVAILABLE
#define __TVOS_AVAILABLE(...)
#endif
#ifndef __TVOS_DEPRECATED
#define __TVOS_DEPRECATED(...)
#endif
#ifndef __WATCHOS_AVAILABLE
#define __WATCHOS_AVAILABLE(...)
#endif
#ifndef __WATCHOS_DEPRECATED
#define __WATCHOS_DEPRECATED(...)
#endif
#ifndef __OS_EXTENSION_UNAVAILABLE
#define __OS_EXTENSION_UNAVAILABLE(...)
#endif
#ifndef API_DEPRECATED
#define API_DEPRECATED(...)
#endif
#ifndef API_DEPRECATED_WITH_REPLACEMENT
#define API_DEPRECATED_WITH_REPLACEMENT(...)
#endif
#ifndef API_OBSOLETED
#define API_OBSOLETED(...)
#endif
#ifndef CF_AVAILABLE_IOS
#define CF_AVAILABLE_IOS(...)
#endif
#ifndef CF_DEPRECATED_IOS
#define CF_DEPRECATED_IOS(...)
#endif
#ifndef CF_ENUM_AVAILABLE_IOS
#define CF_ENUM_AVAILABLE_IOS(...)
#endif
#ifndef CF_AVAILABLE
#define CF_AVAILABLE(...)
#endif
#ifndef CF_DEPRECATED
#define CF_DEPRECATED(...)
#endif
#ifndef CF_EXTENSION_UNAVAILABLE_IOS
#define CF_EXTENSION_UNAVAILABLE_IOS(...)
#endif
#ifndef CG_AVAILABLE_STARTING
#define CG_AVAILABLE_STARTING(...)
#endif
#ifndef __IOS_PROHIBITED
#define __IOS_PROHIBITED
#endif
#ifndef __OSX_PROHIBITED
#define __OSX_PROHIBITED
#endif
#ifndef __TVOS_PROHIBITED
#define __TVOS_PROHIBITED
#endif
#ifndef __WATCHOS_PROHIBITED
#define __WATCHOS_PROHIBITED
#endif
#ifndef __OSX_UNAVAILABLE
#define __OSX_UNAVAILABLE
#endif
#ifndef __IOS_UNAVAILABLE
#define __IOS_UNAVAILABLE
#endif
#ifndef __TVOS_UNAVAILABLE
#define __TVOS_UNAVAILABLE
#endif
#ifndef __WATCHOS_UNAVAILABLE
#define __WATCHOS_UNAVAILABLE
#endif
#ifndef NS_SWIFT_DISABLE_ASYNC
#define NS_SWIFT_DISABLE_ASYNC __attribute__((swift_async(none)))
#endif
#ifndef NS_SWIFT_ASYNC
#define NS_SWIFT_ASYNC(completion) __attribute__((swift_async(not_swift_private, completion)))
#endif
#ifndef NS_REFINED_FOR_SWIFT_ASYNC
#define NS_REFINED_FOR_SWIFT_ASYNC(completion) __attribute__((swift_async(swift_private, completion)))
#endif
#ifndef NS_SWIFT_ASYNC_NAME
#define NS_SWIFT_ASYNC_NAME(...) __attribute__((swift_async_name(#__VA_ARGS__)))
#endif
#ifndef NS_SWIFT_ASYNC_NOTHROW
#define NS_SWIFT_ASYNC_NOTHROW __attribute__((swift_async_error(none)))
#endif
#ifndef NS_SWIFT_ASYNC_THROWS_ON_FALSE
#define NS_SWIFT_ASYNC_THROWS_ON_FALSE(argument) __attribute__((swift_async_error(zero_argument, argument)))
#endif
#ifndef NS_SWIFT_UNAVAILABLE_FROM_ASYNC
#define NS_SWIFT_UNAVAILABLE_FROM_ASYNC(msg)
#endif
#ifndef NS_SWIFT_NONSENDABLE
#define NS_SWIFT_NONSENDABLE
#endif
#ifndef NS_SWIFT_BRIDGED_TYPEDEF
#define NS_SWIFT_BRIDGED_TYPEDEF __attribute__((swift_bridged_typedef))
#endif
#ifndef NS_HEADER_AUDIT_BEGIN
#define SIM_AUDIT_nullability NS_ASSUME_NONNULL_BEGIN
#define SIM_AUDIT_END_nullability NS_ASSUME_NONNULL_END
#define SIM_AUDIT_sendability
#define SIM_AUDIT_END_sendability
#define SIM_AUDIT_PICK(a, b, pick, ...) pick
#define SIM_AUDIT_1(a) SIM_AUDIT_##a
#define SIM_AUDIT_2(a, b) SIM_AUDIT_##a SIM_AUDIT_##b
#define SIM_AUDIT_END_1(a) SIM_AUDIT_END_##a
#define SIM_AUDIT_END_2(a, b) SIM_AUDIT_END_##b SIM_AUDIT_END_##a
#define NS_HEADER_AUDIT_BEGIN(...) SIM_AUDIT_PICK(__VA_ARGS__, SIM_AUDIT_2, SIM_AUDIT_1, )(__VA_ARGS__)
#define NS_HEADER_AUDIT_END(...) SIM_AUDIT_PICK(__VA_ARGS__, SIM_AUDIT_END_2, SIM_AUDIT_END_1, )(__VA_ARGS__)
#endif
// CFBase.h and <mach/boolean.h> have these on Apple's systems.
#ifndef CF_EXTERN_C_BEGIN
#ifdef __cplusplus
#define CF_EXTERN_C_BEGIN extern "C" {
#define CF_EXTERN_C_END }
#else
#define CF_EXTERN_C_BEGIN
#define CF_EXTERN_C_END
#endif
#endif
#ifndef TRUE
#define TRUE 1
#endif
#ifndef FALSE
#define FALSE 0
#endif
// Direct methods are only a faster way to call: this runtime sends all of them as messages.
#ifndef NS_DIRECT
#define NS_DIRECT
#define NS_DIRECT_MEMBERS
#endif
#ifndef NS_PROTOCOL_REQUIRES_EXPLICIT_IMPLEMENTATION
#define NS_PROTOCOL_REQUIRES_EXPLICIT_IMPLEMENTATION __attribute__((objc_protocol_requires_explicit_implementation))
#endif
#ifndef NS_WARN_UNUSED_RESULT
#define NS_WARN_UNUSED_RESULT __attribute__((warn_unused_result))
#endif
#ifdef __cplusplus
#define SIM_EXTERN_C extern "C"
#else
#define SIM_EXTERN_C extern
#endif
#ifndef OBJC_EXTERN
#define OBJC_EXTERN SIM_EXTERN_C
#endif
#ifndef CF_IMPLICIT_BRIDGING_ENABLED
#define CF_IMPLICIT_BRIDGING_ENABLED _Pragma("clang arc_cf_code_audited begin")
#define CF_IMPLICIT_BRIDGING_DISABLED _Pragma("clang arc_cf_code_audited end")
#endif
#ifndef CF_EXTERN_C_BEGIN
#ifdef __cplusplus
#define CF_EXTERN_C_BEGIN extern "C" {
#define CF_EXTERN_C_END }
#else
#define CF_EXTERN_C_BEGIN
#define CF_EXTERN_C_END
#endif
#endif
// Names that GNUstep takes for texts to translate. Apple leaves them to apps, and one library calls a method `_`.
#undef _
#undef __
