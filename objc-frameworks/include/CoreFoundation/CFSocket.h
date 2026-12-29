// Sockets on run loops. Clean room, from public documentation.
#pragma once
#include <CoreFoundation/CoreFoundation.h>
typedef struct SIM_CF(id) __CFSocket *CFSocketRef;
typedef int CFSocketNativeHandle;
typedef CF_OPTIONS(CFOptionFlags, CFSocketCallBackType) { kCFSocketNoCallBack = 0, kCFSocketReadCallBack = 1, kCFSocketAcceptCallBack = 2, kCFSocketDataCallBack = 3, kCFSocketConnectCallBack = 4, kCFSocketWriteCallBack = 8 };
typedef struct { CFIndex version; void *info; const void *(*retain)(const void *); void (*release)(const void *); CFStringRef (*copyDescription)(const void *); } CFSocketContext;
typedef void (*CFSocketCallBack)(CFSocketRef s, CFSocketCallBackType type, CFDataRef address, const void *data, void *info);
enum { kCFSocketAutomaticallyReenableReadCallBack = 1, kCFSocketCloseOnInvalidate = 128 };
/// Only the read callback. The socket is closed when this is invalidated, unless that flag is taken away.
CF_EXPORT CFSocketRef CFSocketCreateWithNative(CFAllocatorRef a, CFSocketNativeHandle fd, CFOptionFlags types, CFSocketCallBack callback, const CFSocketContext *context) CF_RETURNS_RETAINED;
CF_EXPORT CFSocketNativeHandle CFSocketGetNative(CFSocketRef s);
CF_EXPORT CFOptionFlags CFSocketGetSocketFlags(CFSocketRef s);
CF_EXPORT void CFSocketSetSocketFlags(CFSocketRef s, CFOptionFlags flags);
CF_EXPORT CFRunLoopSourceRef CFSocketCreateRunLoopSource(CFAllocatorRef a, CFSocketRef s, CFIndex order) CF_RETURNS_RETAINED;
CF_EXPORT void CFSocketInvalidate(CFSocketRef s);
CF_EXPORT Boolean CFSocketIsValid(CFSocketRef s);
