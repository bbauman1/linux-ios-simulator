// Host names. Sockets on run loops and the names of CFStream are in Core Foundation. Clean room, from public documentation.
#pragma once
#include <CoreFoundation/CoreFoundation.h>
#include <Security/SecBase.h>
#include <sys/socket.h>
CF_EXPORT const CFStringRef kCFErrorDomainCFNetwork;
enum { kCFHostErrorHostNotFound = 1, kCFHostErrorUnknown = 2 };
enum { kCFStreamErrorDomainNetDB = 12, kCFStreamErrorDomainSystemConfiguration = 13 };
CF_EXPORT const CFStringRef kCFGetAddrInfoFailureKey;

typedef struct SIM_CF(id) __CFHost *CFHostRef;
typedef CF_ENUM(int, CFHostInfoType) { kCFHostAddresses = 0, kCFHostNames = 1, kCFHostReachability = 2 };
typedef struct { CFIndex version; void *info; const void *(*retain)(const void *); void (*release)(const void *); CFStringRef (*copyDescription)(const void *); } CFHostClientContext;
typedef void (*CFHostClientCallBack)(CFHostRef host, CFHostInfoType type, const CFStreamError *error, void *info);
CF_EXPORT CFHostRef CFHostCreateWithName(CFAllocatorRef a, CFStringRef name) CF_RETURNS_RETAINED;
CF_EXPORT CFArrayRef CFHostGetAddressing(CFHostRef host, Boolean *resolved);
CF_EXPORT Boolean CFHostSetClient(CFHostRef host, CFHostClientCallBack callback, CFHostClientContext *context);
CF_EXPORT void CFHostScheduleWithRunLoop(CFHostRef host, CFRunLoopRef loop, CFStringRef mode);
CF_EXPORT void CFHostUnscheduleFromRunLoop(CFHostRef host, CFRunLoopRef loop, CFStringRef mode);
/// Addresses only. Without a client it waits for the answer, as Apple's does.
CF_EXPORT Boolean CFHostStartInfoResolution(CFHostRef host, CFHostInfoType type, CFStreamError *error);
CF_EXPORT void CFHostCancelInfoResolution(CFHostRef host, CFHostInfoType type);
