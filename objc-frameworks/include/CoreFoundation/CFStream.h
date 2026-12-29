#pragma once
#include <CoreFoundation/CoreFoundation.h>
typedef struct { CFIndex domain; SInt32 error; } CFStreamError;
// Streams aren't here yet: a pair can't be made, so apps that want TLS from CFStream close the connection with an error.
typedef struct SIM_CF(NSInputStream) __CFReadStream *CFReadStreamRef;
typedef struct SIM_CF(NSOutputStream) __CFWriteStream *CFWriteStreamRef;
typedef CF_ENUM(CFIndex, CFStreamStatus) { kCFStreamStatusNotOpen, kCFStreamStatusOpening, kCFStreamStatusOpen, kCFStreamStatusReading, kCFStreamStatusWriting, kCFStreamStatusAtEnd, kCFStreamStatusClosed, kCFStreamStatusError };
typedef CF_OPTIONS(CFOptionFlags, CFStreamEventType) { kCFStreamEventNone = 0, kCFStreamEventOpenCompleted = 1, kCFStreamEventHasBytesAvailable = 2, kCFStreamEventCanAcceptBytes = 4, kCFStreamEventErrorOccurred = 8, kCFStreamEventEndEncountered = 16 };
typedef struct { CFIndex version; void *info; void *(*retain)(void *); void (*release)(void *); CFStringRef (*copyDescription)(void *); } CFStreamClientContext;
typedef void (*CFReadStreamClientCallBack)(CFReadStreamRef s, CFStreamEventType type, void *info);
typedef void (*CFWriteStreamClientCallBack)(CFWriteStreamRef s, CFStreamEventType type, void *info);
CF_EXPORT const CFStringRef kCFStreamPropertyShouldCloseNativeSocket, kCFStreamPropertySSLSettings, kCFStreamNetworkServiceType, kCFStreamNetworkServiceTypeVoIP,
    kCFStreamSSLLevel, kCFStreamSSLPeerName, kCFStreamSSLCertificates, kCFStreamSSLIsServer, kCFStreamSSLValidatesCertificateChain, kCFStreamSSLAllowsAnyRoot,
    kCFStreamSSLAllowsExpiredRoots, kCFStreamSSLAllowsExpiredCertificates, kCFStreamSocketSecurityLevelNegotiatedSSL, kCFStreamSocketSecurityLevelSSLv2,
    kCFStreamSocketSecurityLevelSSLv3, kCFStreamSocketSecurityLevelTLSv1;
CF_EXPORT void CFStreamCreatePairWithSocket(CFAllocatorRef a, CFSocketNativeHandle fd, CFReadStreamRef *read, CFWriteStreamRef *write);
#define SIM_STREAM(kind) \
  CF_EXPORT CFStreamStatus CF##kind##StreamGetStatus(CF##kind##StreamRef s); \
  CF_EXPORT CFErrorRef CF##kind##StreamCopyError(CF##kind##StreamRef s) CF_RETURNS_RETAINED; \
  CF_EXPORT Boolean CF##kind##StreamOpen(CF##kind##StreamRef s); \
  CF_EXPORT void CF##kind##StreamClose(CF##kind##StreamRef s); \
  CF_EXPORT Boolean CF##kind##StreamSetProperty(CF##kind##StreamRef s, CFStringRef name, CFTypeRef value); \
  CF_EXPORT Boolean CF##kind##StreamSetClient(CF##kind##StreamRef s, CFOptionFlags events, CF##kind##StreamClientCallBack callback, CFStreamClientContext *context); \
  CF_EXPORT void CF##kind##StreamScheduleWithRunLoop(CF##kind##StreamRef s, CFRunLoopRef loop, CFRunLoopMode mode); \
  CF_EXPORT void CF##kind##StreamUnscheduleFromRunLoop(CF##kind##StreamRef s, CFRunLoopRef loop, CFRunLoopMode mode);
SIM_STREAM(Read)
SIM_STREAM(Write)
#undef SIM_STREAM
CF_EXPORT Boolean CFReadStreamHasBytesAvailable(CFReadStreamRef s);
CF_EXPORT CFIndex CFReadStreamRead(CFReadStreamRef s, UInt8 *buffer, CFIndex n);
CF_EXPORT Boolean CFWriteStreamCanAcceptBytes(CFWriteStreamRef s);
CF_EXPORT CFIndex CFWriteStreamWrite(CFWriteStreamRef s, const UInt8 *buffer, CFIndex n);
