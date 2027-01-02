// TLS isn't here yet: no context can be made, and every call answers errSecUnimplemented.
#pragma once
#include <Security/SecBase.h>
#include <Security/SecTrust.h>
typedef CF_ENUM(int, SSLProtocol) {
  kSSLProtocolUnknown = 0, kTLSProtocol1 = 4, kTLSProtocol11 = 7, kTLSProtocol12 = 8, kDTLSProtocol1 = 9, kTLSProtocol13 = 10,
  kSSLProtocol2 = 1, kSSLProtocol3 = 2, kSSLProtocol3Only = 3, kTLSProtocol1Only = 5, kSSLProtocolAll = 6,
};
typedef uint32_t SSLCipherSuite;
typedef struct SIM_CF(id) SSLContext *SSLContextRef;
typedef const void *SSLConnectionRef;
typedef CF_ENUM(int, SSLProtocolSide) { kSSLServerSide, kSSLClientSide };
typedef CF_ENUM(int, SSLConnectionType) { kSSLStreamType, kSSLDatagramType };
enum { errSSLProtocol = -9800, errSSLWouldBlock = -9803, errSSLClosedGraceful = -9805, errSSLClosedAbort = -9806,
  errSSLXCertChainInvalid = -9807, errSSLBadCert = -9808, errSSLClosedNoNotify = -9816 };
enum { errSSLPeerBadCert = -9825, errSSLPeerAuthCompleted = -9841, errSSLServerAuthCompleted = errSSLPeerAuthCompleted, errSSLClientCertRequested = -9842 };
typedef CF_ENUM(int, SSLSessionOption) {
  kSSLSessionOptionBreakOnServerAuth, kSSLSessionOptionBreakOnCertRequested, kSSLSessionOptionBreakOnClientAuth, kSSLSessionOptionFalseStart,
  kSSLSessionOptionSendOneByteRecord, kSSLSessionOptionAllowServerIdentityChange,
};
typedef CF_ENUM(int, SSLAuthenticate) { kNeverAuthenticate, kAlwaysAuthenticate, kTryAuthenticate };
typedef CF_ENUM(int, SSLSessionState) { kSSLIdle, kSSLHandshake, kSSLConnected, kSSLClosed, kSSLAborted };
typedef OSStatus (*SSLReadFunc)(SSLConnectionRef connection, void *data, size_t *length);
typedef OSStatus (*SSLWriteFunc)(SSLConnectionRef connection, const void *data, size_t *length);
CF_EXPORT SSLContextRef SSLCreateContext(CFAllocatorRef a, SSLProtocolSide side, SSLConnectionType type);
CF_EXPORT OSStatus SSLSetIOFuncs(SSLContextRef c, SSLReadFunc read, SSLWriteFunc write);
CF_EXPORT OSStatus SSLSetConnection(SSLContextRef c, SSLConnectionRef connection);
CF_EXPORT OSStatus SSLSetPeerDomainName(SSLContextRef c, const char *name, size_t length);
CF_EXPORT OSStatus SSLSetCertificate(SSLContextRef c, CFArrayRef certificates);
CF_EXPORT OSStatus SSLSetProtocolVersionMin(SSLContextRef c, SSLProtocol v);
CF_EXPORT OSStatus SSLSetProtocolVersionMax(SSLContextRef c, SSLProtocol v);
CF_EXPORT OSStatus SSLSetEnabledCiphers(SSLContextRef c, const SSLCipherSuite *ciphers, size_t count);
CF_EXPORT OSStatus SSLHandshake(SSLContextRef c);
CF_EXPORT OSStatus SSLRead(SSLContextRef c, void *data, size_t length, size_t *done);
CF_EXPORT OSStatus SSLWrite(SSLContextRef c, const void *data, size_t length, size_t *done);
CF_EXPORT OSStatus SSLGetBufferedReadSize(SSLContextRef c, size_t *size);
CF_EXPORT OSStatus SSLSetSessionOption(SSLContextRef c, SSLSessionOption option, Boolean value);
CF_EXPORT OSStatus SSLSetClientSideAuthenticate(SSLContextRef c, SSLAuthenticate a);
CF_EXPORT OSStatus SSLSetPeerID(SSLContextRef c, const void *id, size_t length);
CF_EXPORT OSStatus SSLCopyPeerTrust(SSLContextRef c, SecTrustRef *trust);
CF_EXPORT OSStatus SSLSetALPNProtocols(SSLContextRef c, CFArrayRef protocols);
CF_EXPORT OSStatus SSLClose(SSLContextRef c);
/// Aborted, because there is never a session.
CF_EXPORT OSStatus SSLGetSessionState(SSLContextRef c, SSLSessionState *state);
