// The part of Network's C interface that watches for changes of the network. Connections are for Swift only.
#pragma once
#include <stdbool.h>
#include <dispatch/dispatch.h>
#ifdef __OBJC__
#import <Foundation/Foundation.h>
#define SIM_NW(name) @protocol OS_##name <NSObject> @end typedef NSObject<OS_##name> *name##_t
#else
#define SIM_NW(name) typedef struct name *name##_t
#endif
SIM_NW(nw_path);
SIM_NW(nw_path_monitor);
SIM_NW(nw_interface);
#ifdef __cplusplus
extern "C" {
#endif
typedef enum { nw_path_status_invalid = 0, nw_path_status_satisfied = 1, nw_path_status_unsatisfied = 2, nw_path_status_satisfiable = 3 } nw_path_status_t;
typedef enum { nw_interface_type_other = 0, nw_interface_type_wifi = 1, nw_interface_type_cellular = 2, nw_interface_type_wired = 3, nw_interface_type_loopback = 4 } nw_interface_type_t;
typedef enum {
  nw_path_unsatisfied_reason_not_available = 0, nw_path_unsatisfied_reason_cellular_denied = 1, nw_path_unsatisfied_reason_wifi_denied = 2, nw_path_unsatisfied_reason_local_network_denied = 3,
} nw_path_unsatisfied_reason_t;
typedef void (^nw_path_monitor_update_handler_t)(nw_path_t path);
typedef void (^nw_path_monitor_cancel_handler_t)(void);
typedef bool (^nw_path_enumerate_interfaces_block_t)(nw_interface_t interface);

#ifdef __OBJC__
#define SIM_NW_NEW __attribute__((ns_returns_retained))
#else
#define SIM_NW_NEW
#endif
SIM_NW_NEW nw_path_monitor_t nw_path_monitor_create(void);
SIM_NW_NEW nw_path_monitor_t nw_path_monitor_create_with_type(nw_interface_type_t type);
void nw_path_monitor_set_queue(nw_path_monitor_t monitor, dispatch_queue_t queue);
void nw_path_monitor_set_update_handler(nw_path_monitor_t monitor, nw_path_monitor_update_handler_t handler);
void nw_path_monitor_set_cancel_handler(nw_path_monitor_t monitor, nw_path_monitor_cancel_handler_t handler);
/// Tells the present state first, and then each change.
void nw_path_monitor_start(nw_path_monitor_t monitor);
void nw_path_monitor_cancel(nw_path_monitor_t monitor);
nw_path_status_t nw_path_get_status(nw_path_t path);
nw_path_unsatisfied_reason_t nw_path_get_unsatisfied_reason(nw_path_t path);
bool nw_path_uses_interface_type(nw_path_t path, nw_interface_type_t type);
bool nw_path_is_expensive(nw_path_t path);
bool nw_path_is_constrained(nw_path_t path);
bool nw_path_has_ipv4(nw_path_t path);
bool nw_path_has_ipv6(nw_path_t path);
bool nw_path_has_dns(nw_path_t path);
bool nw_path_is_equal(nw_path_t a, nw_path_t b);
void nw_path_enumerate_interfaces(nw_path_t path, nw_path_enumerate_interfaces_block_t each);
nw_interface_type_t nw_interface_get_type(nw_interface_t interface);
const char *nw_interface_get_name(nw_interface_t interface);
#ifdef __cplusplus
}
#endif
