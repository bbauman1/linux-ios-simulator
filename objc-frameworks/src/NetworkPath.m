// Watching the network through Network's C interface.
#import <Network/Network.h>
#import <SystemConfiguration/SystemConfiguration.h>
#include <stdlib.h>
#include <string.h>

SCNetworkReachabilityFlags SIMReachable(void);  // CFNetwork.m

@interface SIMPath : NSObject <OS_nw_path, OS_nw_interface> { @public nw_path_status_t _status; nw_interface_type_t _type; } @end
@implementation SIMPath @end
@interface SIMPathMonitor : NSObject <OS_nw_path_monitor> {
  @public dispatch_queue_t _queue; nw_path_monitor_update_handler_t _update; nw_path_monitor_cancel_handler_t _cancelled; dispatch_source_t _timer; SIMPath *_last; int _only; BOOL _isOver;
}
@end
@implementation SIMPathMonitor
- (void)dealloc { if (_timer) dispatch_source_cancel(_timer); }
@end
#define MONITOR(m) ((SIMPathMonitor *)(m))
#define PATH(p) ((SIMPath *)(p))

static SIMPath *now(int only) {
  SIMPath *p = [SIMPath new];
  SCNetworkReachabilityFlags flags = SIMReachable();
  const char *pretend = getenv("SIM_NETWORK");
  p->_type = flags & kSCNetworkReachabilityFlagsIsWWAN ? nw_interface_type_cellular : pretend && !strcmp(pretend, "ethernet") ? nw_interface_type_wired : nw_interface_type_wifi;
  p->_status = flags & kSCNetworkReachabilityFlagsReachable && (only < 0 || only == (int)p->_type) ? nw_path_status_satisfied : nw_path_status_unsatisfied;
  return p;
}
nw_path_monitor_t nw_path_monitor_create(void) { SIMPathMonitor *m = [SIMPathMonitor new]; m->_only = -1; return m; }
nw_path_monitor_t nw_path_monitor_create_with_type(nw_interface_type_t type) { SIMPathMonitor *m = [SIMPathMonitor new]; m->_only = type; return m; }
void nw_path_monitor_set_queue(nw_path_monitor_t m, dispatch_queue_t queue) { MONITOR(m)->_queue = queue; }
void nw_path_monitor_set_update_handler(nw_path_monitor_t m, nw_path_monitor_update_handler_t handler) { @synchronized(m) { MONITOR(m)->_update = [handler copy]; } }
void nw_path_monitor_set_cancel_handler(nw_path_monitor_t m, nw_path_monitor_cancel_handler_t handler) { @synchronized(m) { MONITOR(m)->_cancelled = [handler copy]; } }
void nw_path_monitor_start(nw_path_monitor_t monitor) {
  SIMPathMonitor *m = MONITOR(monitor);
  @synchronized(m) {
    if (m->_timer || m->_isOver) return;
    m->_timer = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, m->_queue ?: dispatch_get_main_queue());
    dispatch_source_set_timer(m->_timer, DISPATCH_TIME_NOW, 5 * NSEC_PER_SEC, NSEC_PER_SEC);
    __weak SIMPathMonitor *weak = m;
    dispatch_source_set_event_handler(m->_timer, ^{
      SIMPathMonitor *me = weak;
      if (!me) return;
      SIMPath *path = now(me->_only);
      nw_path_monitor_update_handler_t update;
      @synchronized(me) {
        if (me->_isOver || (me->_last && nw_path_is_equal(me->_last, path))) return;
        me->_last = path; update = me->_update;
      }
      if (update) update(path);
    });
    dispatch_resume(m->_timer);
  }
}
void nw_path_monitor_cancel(nw_path_monitor_t monitor) {
  SIMPathMonitor *m = MONITOR(monitor);
  if (!m) return;
  @synchronized(m) {
    if (m->_isOver) return;
    m->_isOver = YES; m->_update = nil;
    if (m->_timer) dispatch_source_cancel(m->_timer);
    m->_timer = nil;
    nw_path_monitor_cancel_handler_t cancelled = m->_cancelled; m->_cancelled = nil;
    if (cancelled) dispatch_async(m->_queue ?: dispatch_get_main_queue(), cancelled);
  }
}
nw_path_status_t nw_path_get_status(nw_path_t p) { return p ? PATH(p)->_status : nw_path_status_invalid; }
nw_path_unsatisfied_reason_t nw_path_get_unsatisfied_reason(nw_path_t p) { return nw_path_unsatisfied_reason_not_available; }
static BOOL works(nw_path_t p) { return nw_path_get_status(p) == nw_path_status_satisfied; }
bool nw_path_uses_interface_type(nw_path_t p, nw_interface_type_t type) { return works(p) && PATH(p)->_type == type; }
bool nw_path_is_expensive(nw_path_t p) { return nw_path_uses_interface_type(p, nw_interface_type_cellular); }
bool nw_path_is_constrained(nw_path_t p) { return false; }
bool nw_path_has_ipv4(nw_path_t p) { return works(p); }
bool nw_path_has_ipv6(nw_path_t p) { return works(p); }
bool nw_path_has_dns(nw_path_t p) { return works(p); }
bool nw_path_is_equal(nw_path_t a, nw_path_t b) { return a == b || (a && b && PATH(a)->_status == PATH(b)->_status && PATH(a)->_type == PATH(b)->_type); }
void nw_path_enumerate_interfaces(nw_path_t p, nw_path_enumerate_interfaces_block_t each) { if (works(p)) each((nw_interface_t)PATH(p)); }
nw_interface_type_t nw_interface_get_type(nw_interface_t i) { return ((SIMPath *)i)->_type; }
const char *nw_interface_get_name(nw_interface_t i) { return nw_interface_get_type(i) == nw_interface_type_cellular ? "pdp_ip0" : "en0"; }
