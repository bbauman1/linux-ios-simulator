// Host names and HTTP. Sockets on run loops and the names of CFStream are in Core Foundation. Clean room, from public documentation.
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

// HTTP messages, and a stream that loads one
typedef struct SIM_CF(id) __CFHTTPMessage *CFHTTPMessageRef;
CF_EXPORT const CFStringRef kCFHTTPVersion1_0, kCFHTTPVersion1_1, kCFHTTPVersion2_0, kCFStreamErrorHTTPDomain, kCFStreamPropertyHTTPResponseHeader, kCFStreamPropertyHTTPFinalURL, kCFStreamPropertyHTTPFinalRequest,
    kCFStreamPropertyHTTPShouldAutoredirect, kCFStreamPropertyHTTPAttemptPersistentConnection, kCFStreamPropertyHTTPProxy, kCFStreamPropertyHTTPProxyHost, kCFStreamPropertyHTTPProxyPort,
    kCFStreamPropertyHTTPRequestBytesWrittenCount, kCFNetworkProxiesHTTPEnable, kCFNetworkProxiesHTTPProxy, kCFNetworkProxiesHTTPPort;
CF_EXPORT CFHTTPMessageRef CFHTTPMessageCreateRequest(CFAllocatorRef a, CFStringRef method, CFURLRef url, CFStringRef version) CF_RETURNS_RETAINED;
CF_EXPORT CFHTTPMessageRef CFHTTPMessageCreateResponse(CFAllocatorRef a, CFIndex status, CFStringRef description, CFStringRef version) CF_RETURNS_RETAINED;
CF_EXPORT CFHTTPMessageRef CFHTTPMessageCreateEmpty(CFAllocatorRef a, Boolean isRequest) CF_RETURNS_RETAINED;
CF_EXPORT Boolean CFHTTPMessageAppendBytes(CFHTTPMessageRef m, const UInt8 *bytes, CFIndex n);
CF_EXPORT Boolean CFHTTPMessageIsRequest(CFHTTPMessageRef m);
CF_EXPORT Boolean CFHTTPMessageIsHeaderComplete(CFHTTPMessageRef m);
CF_EXPORT void CFHTTPMessageSetHeaderFieldValue(CFHTTPMessageRef m, CFStringRef name, CFStringRef value);
CF_EXPORT CFStringRef CFHTTPMessageCopyHeaderFieldValue(CFHTTPMessageRef m, CFStringRef name) CF_RETURNS_RETAINED;
CF_EXPORT CFDictionaryRef CFHTTPMessageCopyAllHeaderFields(CFHTTPMessageRef m) CF_RETURNS_RETAINED;
CF_EXPORT void CFHTTPMessageSetBody(CFHTTPMessageRef m, CFDataRef body);
CF_EXPORT CFDataRef CFHTTPMessageCopyBody(CFHTTPMessageRef m) CF_RETURNS_RETAINED;
CF_EXPORT CFDataRef CFHTTPMessageCopySerializedMessage(CFHTTPMessageRef m) CF_RETURNS_RETAINED;
CF_EXPORT CFURLRef CFHTTPMessageCopyRequestURL(CFHTTPMessageRef m) CF_RETURNS_RETAINED;
CF_EXPORT CFStringRef CFHTTPMessageCopyRequestMethod(CFHTTPMessageRef m) CF_RETURNS_RETAINED;
CF_EXPORT CFStringRef CFHTTPMessageCopyVersion(CFHTTPMessageRef m) CF_RETURNS_RETAINED;
CF_EXPORT CFIndex CFHTTPMessageGetResponseStatusCode(CFHTTPMessageRef m);
CF_EXPORT CFStringRef CFHTTPMessageCopyResponseStatusLine(CFHTTPMessageRef m) CF_RETURNS_RETAINED;
CF_EXPORT CFReadStreamRef CFReadStreamCreateForHTTPRequest(CFAllocatorRef a, CFHTTPMessageRef request) CF_RETURNS_RETAINED;
CF_EXPORT CFReadStreamRef CFReadStreamCreateForStreamedHTTPRequest(CFAllocatorRef a, CFHTTPMessageRef request, CFReadStreamRef body) CF_RETURNS_RETAINED;
/// No proxies.
CF_EXPORT CFDictionaryRef CFNetworkCopySystemProxySettings(void) CF_RETURNS_RETAINED;
