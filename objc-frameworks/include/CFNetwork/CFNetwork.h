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

// HTTP requests and responses as text. Small servers and clients read and write with them.
#pragma clang arc_cf_code_audited begin
typedef struct SIM_CF_MUTABLE(id) __CFHTTPMessage *CFHTTPMessageRef;
CF_EXPORT const CFStringRef kCFHTTPVersion1_0, kCFHTTPVersion1_1, kCFHTTPVersion2_0;
CF_EXPORT CFHTTPMessageRef CFHTTPMessageCreateRequest(CFAllocatorRef a, CFStringRef method, CFURLRef url, CFStringRef version) CF_RETURNS_RETAINED;
CF_EXPORT CFHTTPMessageRef CFHTTPMessageCreateResponse(CFAllocatorRef a, CFIndex status, CFStringRef description, CFStringRef version) CF_RETURNS_RETAINED;
CF_EXPORT CFHTTPMessageRef CFHTTPMessageCreateEmpty(CFAllocatorRef a, Boolean isRequest) CF_RETURNS_RETAINED;
CF_EXPORT CFHTTPMessageRef CFHTTPMessageCreateCopy(CFAllocatorRef a, CFHTTPMessageRef message) CF_RETURNS_RETAINED;
/// False for bytes that can't be a message
CF_EXPORT Boolean CFHTTPMessageAppendBytes(CFHTTPMessageRef message, const UInt8 *bytes, CFIndex count);
CF_EXPORT Boolean CFHTTPMessageIsHeaderComplete(CFHTTPMessageRef message);
CF_EXPORT Boolean CFHTTPMessageIsRequest(CFHTTPMessageRef message);
CF_EXPORT CFStringRef CFHTTPMessageCopyVersion(CFHTTPMessageRef message) CF_RETURNS_RETAINED;
CF_EXPORT CFStringRef CFHTTPMessageCopyRequestMethod(CFHTTPMessageRef request) CF_RETURNS_RETAINED;
CF_EXPORT CFURLRef CFHTTPMessageCopyRequestURL(CFHTTPMessageRef request) CF_RETURNS_RETAINED;
CF_EXPORT CFIndex CFHTTPMessageGetResponseStatusCode(CFHTTPMessageRef response);
CF_EXPORT CFStringRef CFHTTPMessageCopyResponseStatusLine(CFHTTPMessageRef response) CF_RETURNS_RETAINED;
CF_EXPORT CFDataRef CFHTTPMessageCopyBody(CFHTTPMessageRef message) CF_RETURNS_RETAINED;
CF_EXPORT void CFHTTPMessageSetBody(CFHTTPMessageRef message, CFDataRef body);
CF_EXPORT CFStringRef CFHTTPMessageCopyHeaderFieldValue(CFHTTPMessageRef message, CFStringRef name) CF_RETURNS_RETAINED;
CF_EXPORT CFDictionaryRef CFHTTPMessageCopyAllHeaderFields(CFHTTPMessageRef message) CF_RETURNS_RETAINED;
/// NULL takes the field away.
CF_EXPORT void CFHTTPMessageSetHeaderFieldValue(CFHTTPMessageRef message, CFStringRef name, CFStringRef value);
CF_EXPORT CFDataRef CFHTTPMessageCopySerializedMessage(CFHTTPMessageRef message) CF_RETURNS_RETAINED;

// Bonjour. Nothing is announced or found: every request fails with kCFNetServicesErrorUnknown.
typedef struct SIM_CF_MUTABLE(id) __CFNetService *CFNetServiceRef;
typedef struct { CFIndex version; void *info; const void *(*retain)(const void *); void (*release)(const void *); CFStringRef (*copyDescription)(const void *); } CFNetServiceClientContext;
typedef void (*CFNetServiceClientCallBack)(CFNetServiceRef service, CFStreamError *error, void *info);
enum { kCFStreamErrorDomainMach = 11, kCFStreamErrorDomainNetServices = 10 };
typedef CF_ENUM(int, CFNetServicesError) { kCFNetServicesErrorUnknown = -72000, kCFNetServicesErrorCollision = -72001, kCFNetServicesErrorNotFound = -72002,
  kCFNetServicesErrorInProgress = -72003, kCFNetServicesErrorBadArgument = -72004, kCFNetServicesErrorCancel = -72005, kCFNetServicesErrorInvalid = -72006, kCFNetServicesErrorTimeout = -72007 };
CF_EXPORT CFNetServiceRef CFNetServiceCreate(CFAllocatorRef a, CFStringRef domain, CFStringRef type, CFStringRef name, SInt32 port) CF_RETURNS_RETAINED;
CF_EXPORT CFNetServiceRef CFNetServiceCreateCopy(CFAllocatorRef a, CFNetServiceRef service) CF_RETURNS_RETAINED;
CF_EXPORT CFStringRef CFNetServiceGetDomain(CFNetServiceRef service), CFNetServiceGetType(CFNetServiceRef service), CFNetServiceGetName(CFNetServiceRef service), CFNetServiceGetTargetHost(CFNetServiceRef service);
CF_EXPORT SInt32 CFNetServiceGetPortNumber(CFNetServiceRef service);
CF_EXPORT CFArrayRef CFNetServiceGetAddressing(CFNetServiceRef service);
CF_EXPORT CFDataRef CFNetServiceCreateTXTDataWithDictionary(CFAllocatorRef a, CFDictionaryRef values) CF_RETURNS_RETAINED;
CF_EXPORT CFDictionaryRef CFNetServiceCreateDictionaryWithTXTData(CFAllocatorRef a, CFDataRef data) CF_RETURNS_RETAINED;
CF_EXPORT Boolean CFNetServiceSetTXTData(CFNetServiceRef service, CFDataRef data);
CF_EXPORT CFDataRef CFNetServiceGetTXTData(CFNetServiceRef service);
CF_EXPORT Boolean CFNetServiceSetClient(CFNetServiceRef service, CFNetServiceClientCallBack callback, CFNetServiceClientContext *context);
CF_EXPORT Boolean CFNetServiceRegisterWithOptions(CFNetServiceRef service, CFOptionFlags options, CFStreamError *error);
CF_EXPORT Boolean CFNetServiceResolveWithTimeout(CFNetServiceRef service, CFTimeInterval timeout, CFStreamError *error);
CF_EXPORT void CFNetServiceCancel(CFNetServiceRef service);
CF_EXPORT void CFNetServiceScheduleWithRunLoop(CFNetServiceRef service, CFRunLoopRef loop, CFStringRef mode);
CF_EXPORT void CFNetServiceUnscheduleFromRunLoop(CFNetServiceRef service, CFRunLoopRef loop, CFStringRef mode);
#pragma clang arc_cf_code_audited end

// A stream that loads an HTTP message
CF_EXPORT const CFStringRef kCFStreamErrorHTTPDomain, kCFStreamPropertyHTTPResponseHeader, kCFStreamPropertyHTTPFinalURL, kCFStreamPropertyHTTPFinalRequest,
    kCFStreamPropertyHTTPShouldAutoredirect, kCFStreamPropertyHTTPAttemptPersistentConnection, kCFStreamPropertyHTTPProxy, kCFStreamPropertyHTTPProxyHost, kCFStreamPropertyHTTPProxyPort,
    kCFStreamPropertyHTTPRequestBytesWrittenCount, kCFNetworkProxiesHTTPEnable, kCFNetworkProxiesHTTPProxy, kCFNetworkProxiesHTTPPort;
CF_EXPORT CFReadStreamRef CFReadStreamCreateForHTTPRequest(CFAllocatorRef a, CFHTTPMessageRef request) CF_RETURNS_RETAINED;
CF_EXPORT CFReadStreamRef CFReadStreamCreateForStreamedHTTPRequest(CFAllocatorRef a, CFHTTPMessageRef request, CFReadStreamRef body) CF_RETURNS_RETAINED;
/// No proxies.
CF_EXPORT CFDictionaryRef CFNetworkCopySystemProxySettings(void) CF_RETURNS_RETAINED;
