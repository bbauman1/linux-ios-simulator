// Whether the network can be reached. Clean room, from public documentation.
#pragma once
#include <CoreFoundation/CoreFoundation.h>
#include <dispatch/dispatch.h>
#include <sys/socket.h>
typedef struct SIM_CF(id) __SCNetworkReachability *SCNetworkReachabilityRef;
typedef CF_OPTIONS(uint32_t, SCNetworkReachabilityFlags) {
  kSCNetworkReachabilityFlagsTransientConnection = 1 << 0, kSCNetworkReachabilityFlagsReachable = 1 << 1, kSCNetworkReachabilityFlagsConnectionRequired = 1 << 2,
  kSCNetworkReachabilityFlagsConnectionOnTraffic = 1 << 3, kSCNetworkReachabilityFlagsInterventionRequired = 1 << 4, kSCNetworkReachabilityFlagsConnectionOnDemand = 1 << 5,
  kSCNetworkReachabilityFlagsIsLocalAddress = 1 << 16, kSCNetworkReachabilityFlagsIsDirect = 1 << 17, kSCNetworkReachabilityFlagsIsWWAN = 1 << 18,
};
typedef struct { CFIndex version; void *info; const void *(*retain)(const void *); void (*release)(const void *); CFStringRef (*copyDescription)(const void *); } SCNetworkReachabilityContext;
typedef void (*SCNetworkReachabilityCallBack)(SCNetworkReachabilityRef target, SCNetworkReachabilityFlags flags, void *info);
CF_EXPORT SCNetworkReachabilityRef SCNetworkReachabilityCreateWithAddress(CFAllocatorRef a, const struct sockaddr *address) CF_RETURNS_RETAINED;
CF_EXPORT SCNetworkReachabilityRef SCNetworkReachabilityCreateWithName(CFAllocatorRef a, const char *name) CF_RETURNS_RETAINED;
/// Reachable whenever an interface other than loopback has an address.
CF_EXPORT Boolean SCNetworkReachabilityGetFlags(SCNetworkReachabilityRef target, SCNetworkReachabilityFlags *flags);
/// The flags are looked at every five seconds, and the callback hears about changes only.
CF_EXPORT Boolean SCNetworkReachabilitySetCallback(SCNetworkReachabilityRef target, SCNetworkReachabilityCallBack callback, SCNetworkReachabilityContext *context);
CF_EXPORT Boolean SCNetworkReachabilityScheduleWithRunLoop(SCNetworkReachabilityRef target, CFRunLoopRef loop, CFStringRef mode);
CF_EXPORT Boolean SCNetworkReachabilityUnscheduleFromRunLoop(SCNetworkReachabilityRef target, CFRunLoopRef loop, CFStringRef mode);
CF_EXPORT Boolean SCNetworkReachabilitySetDispatchQueue(SCNetworkReachabilityRef target, dispatch_queue_t queue);
