// Logging for Swift is written in Swift, and this header only makes `import os.log` work there. For C and Objective-C it has the C interface.
// objc-frameworks/src/SIMRuntime.m has the functions.
#pragma once
#if !defined(__swift__) && defined(__clang__)
#include <stdbool.h>
#include <stdint.h>
#ifdef __OBJC__
@class NSObject;
@protocol OS_os_log;
typedef NSObject<OS_os_log> *os_log_t;
#else
typedef struct os_log_s *os_log_t;
#endif
typedef uint8_t os_log_type_t;
enum { OS_LOG_TYPE_DEFAULT = 0x00, OS_LOG_TYPE_INFO = 0x01, OS_LOG_TYPE_DEBUG = 0x02, OS_LOG_TYPE_ERROR = 0x10, OS_LOG_TYPE_FAULT = 0x11 };
#ifdef __cplusplus
extern "C" {
#endif
os_log_t _Nonnull os_log_create(const char *_Nonnull subsystem, const char *_Nonnull category) 
#ifdef __OBJC__
  __attribute__((ns_returns_retained))
#endif
  ;
bool os_log_type_enabled(os_log_t _Nonnull log, os_log_type_t type);
os_log_t _Nonnull _sim_os_log_default(void);
os_log_t _Nonnull _sim_os_log_disabled(void);
/// `%{public}@` and the like become plain conversions.
void _sim_os_log(os_log_t _Nonnull log, os_log_type_t type, const char *_Nonnull format, ...);
#ifdef __cplusplus
}
#endif
#define OS_LOG_DEFAULT _sim_os_log_default()
#define OS_LOG_DISABLED _sim_os_log_disabled()
#define os_log_with_type(log, type, format, ...) _sim_os_log(log, type, format, ##__VA_ARGS__)
#define os_log(log, format, ...) _sim_os_log(log, OS_LOG_TYPE_DEFAULT, format, ##__VA_ARGS__)
#define os_log_info(log, format, ...) _sim_os_log(log, OS_LOG_TYPE_INFO, format, ##__VA_ARGS__)
#define os_log_debug(log, format, ...) _sim_os_log(log, OS_LOG_TYPE_DEBUG, format, ##__VA_ARGS__)
#define os_log_error(log, format, ...) _sim_os_log(log, OS_LOG_TYPE_ERROR, format, ##__VA_ARGS__)
#define os_log_fault(log, format, ...) _sim_os_log(log, OS_LOG_TYPE_FAULT, format, ##__VA_ARGS__)
#endif
