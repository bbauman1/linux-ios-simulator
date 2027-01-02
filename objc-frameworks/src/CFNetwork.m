// CFNetwork, SystemConfiguration, Security and sysctl. What each covers is in the headers.
#ifndef _GNU_SOURCE
#define _GNU_SOURCE  // dlinfo
#endif
#import <SIMFoundation.h>
#import <CFNetwork/CFNetwork.h>
#import <Security/Security.h>
#import <SystemConfiguration/SystemConfiguration.h>
#import <dlfcn.h>
#import <errno.h>
#import <ifaddrs.h>
#import <net/if.h>
#import <netdb.h>
#import <sys/random.h>
#import <sys/sysctl.h>
#import <sys/sysinfo.h>
#define NAME(n) const CFStringRef n = (__bridge const CFStringRef)@#n;

#pragma mark Host names
@interface SIMHostName : NSObject {
 @public NSString *_name; NSArray<NSData *> *_addresses; BOOL _resolved, _cancelled; CFHostClientCallBack _callback; CFHostClientContext _context; NSRunLoop *_loop;
}
@end
@implementation SIMHostName
- (void)dealloc { if (_context.release) _context.release(_context.info); }
/// Returns getaddrinfo's error.
static int LookUp(NSString *name, NSArray **out) {
  struct addrinfo hints = {.ai_family = AF_UNSPEC, .ai_socktype = SOCK_STREAM}, *all = NULL;
  int e = getaddrinfo(name.UTF8String, NULL, &hints, &all);
  if (e) return e;
  NSMutableArray *found = [NSMutableArray array];
  for (struct addrinfo *a = all; a; a = a->ai_next) [found addObject:[NSData dataWithBytes:a->ai_addr length:a->ai_addrlen]];
  freeaddrinfo(all);
  *out = found;
  return 0;
}
@end
#define HOST(h) ((__bridge SIMHostName *)(h))
CFHostRef CFHostCreateWithName(CFAllocatorRef a, CFStringRef name) {
  SIMHostName *h = [SIMHostName new];
  h->_name = [(__bridge NSString *)name copy];
  return (__bridge_retained CFHostRef)h;
}
CFArrayRef CFHostGetAddressing(CFHostRef h, Boolean *resolved) {
  if (resolved) *resolved = HOST(h)->_resolved;
  return (__bridge CFArrayRef)HOST(h)->_addresses;
}
Boolean CFHostSetClient(CFHostRef ref, CFHostClientCallBack callback, CFHostClientContext *context) {
  SIMHostName *h = HOST(ref);
  CFHostClientContext old = h->_context;
  h->_callback = callback;
  h->_context = context ? *context : (CFHostClientContext){0};
  if (h->_context.retain) h->_context.info = (void *)h->_context.retain(h->_context.info);
  if (old.release) old.release(old.info);
  return true;
}
void CFHostScheduleWithRunLoop(CFHostRef h, CFRunLoopRef loop, CFStringRef mode) { HOST(h)->_loop = (__bridge NSRunLoop *)loop; }
void CFHostUnscheduleFromRunLoop(CFHostRef h, CFRunLoopRef loop, CFStringRef mode) { HOST(h)->_loop = nil; }
Boolean CFHostStartInfoResolution(CFHostRef ref, CFHostInfoType type, CFStreamError *error) {
  SIMHostName *h = HOST(ref);
  if (type != kCFHostAddresses) return false;
  h->_cancelled = NO;
  if (!h->_callback) {
    NSArray *found = nil;
    int e = LookUp(h->_name, &found);
    h->_addresses = found;
    h->_resolved = !e;
    if (error) *error = (CFStreamError){e ? kCFStreamErrorDomainNetDB : 0, e};
    return !e;
  }
  if (error) *error = (CFStreamError){0, 0};
  NSRunLoop *loop = h->_loop;
  NSString *name = h->_name;
  dispatch_async(dispatch_get_global_queue(0, 0), ^{
    NSArray *found = nil;
    int e = LookUp(name, &found);
    CFRunLoopPerformBlock((__bridge CFRunLoopRef)loop, kCFRunLoopCommonModes, ^{
      if (h->_cancelled || !h->_loop) return;
      h->_addresses = found;
      h->_resolved = !e;
      CFStreamError err = {e ? kCFStreamErrorDomainNetDB : 0, e};
      if (h->_callback) h->_callback((__bridge CFHostRef)h, type, &err, h->_context.info);
    });
    CFRunLoopWakeUp((__bridge CFRunLoopRef)loop);
  });
  return true;
}
void CFHostCancelInfoResolution(CFHostRef h, CFHostInfoType type) { HOST(h)->_cancelled = YES; }

#pragma mark Sockets on a run loop
@interface SIMSocket : NSObject {
 @public int _fd; CFOptionFlags _types, _flags; CFSocketCallBack _callback; CFSocketContext _context; BOOL _invalid, _paused; dispatch_source_t _readable; CFRunLoopSourceRef _source; NSRunLoop *_loop;
}
@end
@implementation SIMSocket
- (void)resumeReading { if (_paused && _readable) { _paused = NO; dispatch_resume(_readable); } }
- (void)perform {
  if (_invalid) return;
  if (_callback && (_types & kCFSocketReadCallBack)) _callback((__bridge CFSocketRef)self, kCFSocketReadCallBack, NULL, NULL, _context.info);
  if (!_invalid && (_flags & kCFSocketAutomaticallyReenableReadCallBack)) [self resumeReading];
}
- (void)invalidate {
  if (_invalid) return;
  _invalid = YES;
  if (_source) CFRunLoopSourceInvalidate(_source);
  int fd = _fd;
  BOOL closes = (_flags & kCFSocketCloseOnInvalidate) != 0;
  if (_readable) {  // the descriptor may only be closed once nobody watches it
    if (closes) dispatch_source_set_cancel_handler(_readable, ^{ close(fd); });
    dispatch_source_cancel(_readable);
    [self resumeReading];
    _readable = nil;
  } else if (closes) close(fd);
  if (_context.release) _context.release(_context.info);
  _context = (CFSocketContext){0};
}
- (void)dealloc { [self invalidate]; if (_source) CFRelease(_source); }
@end
#define SOCK(s) ((__bridge SIMSocket *)(s))
CFSocketRef CFSocketCreateWithNative(CFAllocatorRef a, CFSocketNativeHandle fd, CFOptionFlags types, CFSocketCallBack callback, const CFSocketContext *context) {
  SIMSocket *s = [SIMSocket new];
  s->_fd = fd; s->_types = types; s->_callback = callback;
  s->_flags = kCFSocketAutomaticallyReenableReadCallBack | kCFSocketCloseOnInvalidate;
  if (context) s->_context = *context;
  if (s->_context.retain) s->_context.info = (void *)s->_context.retain(s->_context.info);
  return (__bridge_retained CFSocketRef)s;
}
CFSocketNativeHandle CFSocketGetNative(CFSocketRef s) { return SOCK(s)->_fd; }
CFOptionFlags CFSocketGetSocketFlags(CFSocketRef s) { return SOCK(s)->_flags; }
void CFSocketSetSocketFlags(CFSocketRef s, CFOptionFlags flags) { SOCK(s)->_flags = flags; }
void CFSocketInvalidate(CFSocketRef s) { [SOCK(s) invalidate]; }
Boolean CFSocketIsValid(CFSocketRef s) { return !SOCK(s)->_invalid; }
static void SocketPerform(void *info) { __strong SIMSocket *s = (__bridge SIMSocket *)info; [s perform]; }
static void SocketSchedule(void *info, CFRunLoopRef loop, CFRunLoopMode mode) {
  SIMSocket *s = (__bridge SIMSocket *)info;
  if (s->_readable || s->_invalid) return;
  s->_loop = (__bridge NSRunLoop *)loop;
  dispatch_source_t d = dispatch_source_create(DISPATCH_SOURCE_TYPE_READ, s->_fd, 0, dispatch_get_global_queue(0, 0));
  s->_readable = d;
  __weak SIMSocket *weak = s;
  dispatch_source_set_event_handler(d, ^{
    SIMSocket *me = weak;
    if (!me || me->_invalid) return;
    dispatch_suspend(d);  // until the callback has read
    me->_paused = YES;
    CFRunLoopSourceSignal(me->_source);
    CFRunLoopWakeUp((__bridge CFRunLoopRef)me->_loop);
  });
  dispatch_resume(d);
}
CFRunLoopSourceRef CFSocketCreateRunLoopSource(CFAllocatorRef a, CFSocketRef ref, CFIndex order) {
  SIMSocket *s = SOCK(ref);
  if (!s->_source) {
    CFRunLoopSourceContext c = {.info = (__bridge void *)s, .schedule = SocketSchedule, .perform = SocketPerform};
    s->_source = CFRunLoopSourceCreate(a, order, &c);
  }
  return (CFRunLoopSourceRef)CFRetain(s->_source);
}

NAME(kCFErrorDomainCFNetwork) NAME(kCFGetAddrInfoFailureKey)
NAME(kCFStreamPropertyShouldCloseNativeSocket) NAME(kCFStreamPropertySSLSettings) NAME(kCFStreamNetworkServiceType) NAME(kCFStreamNetworkServiceTypeVoIP)
NAME(kCFStreamSSLLevel) NAME(kCFStreamSSLPeerName) NAME(kCFStreamSSLCertificates) NAME(kCFStreamSSLIsServer) NAME(kCFStreamSSLValidatesCertificateChain)
NAME(kCFStreamSSLAllowsAnyRoot) NAME(kCFStreamSSLAllowsExpiredRoots) NAME(kCFStreamSSLAllowsExpiredCertificates) NAME(kCFStreamSocketSecurityLevelNegotiatedSSL)
NAME(kCFStreamSocketSecurityLevelSSLv2) NAME(kCFStreamSocketSecurityLevelSSLv3) NAME(kCFStreamSocketSecurityLevelTLSv1)

#pragma mark Reachability
// SIM_NETWORK (none, wifi, cellular, ethernet) wins over the machine's interfaces, as in the Swift frameworks.
static SCNetworkReachabilityFlags Reachable(void) {
  const char *pretend = getenv("SIM_NETWORK");
  if (pretend && !strcmp(pretend, "none")) return 0;
  if (pretend && !strcmp(pretend, "cellular")) return kSCNetworkReachabilityFlagsReachable | kSCNetworkReachabilityFlagsIsWWAN;
  if (pretend && (!strcmp(pretend, "wifi") || !strcmp(pretend, "ethernet"))) return kSCNetworkReachabilityFlagsReachable;
  struct ifaddrs *all = NULL;
  BOOL found = NO;
  if (getifaddrs(&all)) return 0;
  for (struct ifaddrs *i = all; i; i = i->ifa_next)
    if (i->ifa_addr && (i->ifa_addr->sa_family == AF_INET || i->ifa_addr->sa_family == AF_INET6) && (i->ifa_flags & IFF_UP) && !(i->ifa_flags & IFF_LOOPBACK)) found = YES;
  freeifaddrs(all);
  return found ? kSCNetworkReachabilityFlagsReachable : 0;
}
@interface SIMReachability : NSObject { @public SCNetworkReachabilityCallBack _callback; SCNetworkReachabilityContext _context; dispatch_source_t _timer; SCNetworkReachabilityFlags _last; } @end
@implementation SIMReachability
- (void)dealloc { if (_timer) dispatch_source_cancel(_timer); if (_context.release) _context.release(_context.info); }
@end
#define REACH(r) ((__bridge SIMReachability *)(r))
SCNetworkReachabilityRef SCNetworkReachabilityCreateWithAddress(CFAllocatorRef a, const struct sockaddr *address) { return (__bridge_retained SCNetworkReachabilityRef)[SIMReachability new]; }
SCNetworkReachabilityRef SCNetworkReachabilityCreateWithName(CFAllocatorRef a, const char *name) { return (__bridge_retained SCNetworkReachabilityRef)[SIMReachability new]; }
Boolean SCNetworkReachabilityGetFlags(SCNetworkReachabilityRef r, SCNetworkReachabilityFlags *flags) { *flags = Reachable(); return true; }
Boolean SCNetworkReachabilitySetCallback(SCNetworkReachabilityRef ref, SCNetworkReachabilityCallBack callback, SCNetworkReachabilityContext *context) {
  SIMReachability *r = REACH(ref);
  @synchronized(r) {
    SCNetworkReachabilityContext old = r->_context;
    r->_callback = callback;
    r->_context = callback && context ? *context : (SCNetworkReachabilityContext){0};
    if (r->_context.retain) r->_context.info = (void *)r->_context.retain(r->_context.info);
    if (old.release) old.release(old.info);
  }
  return true;
}
Boolean SCNetworkReachabilitySetDispatchQueue(SCNetworkReachabilityRef ref, dispatch_queue_t queue) {
  SIMReachability *r = REACH(ref);
  @synchronized(r) {
    if (r->_timer) { dispatch_source_cancel(r->_timer); r->_timer = nil; }
    if (!queue) return true;
    r->_last = Reachable();
    r->_timer = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, queue);
    dispatch_source_set_timer(r->_timer, dispatch_time(DISPATCH_TIME_NOW, 5 * NSEC_PER_SEC), 5 * NSEC_PER_SEC, NSEC_PER_SEC);
    __weak SIMReachability *weak = r;
    dispatch_source_set_event_handler(r->_timer, ^{
      SIMReachability *me = weak;
      SCNetworkReachabilityFlags now = Reachable();
      if (!me || now == me->_last) return;
      me->_last = now;
      SCNetworkReachabilityCallBack call; SCNetworkReachabilityContext c;
      @synchronized(me) { call = me->_callback; c = me->_context; if (c.retain) c.info = (void *)c.retain(c.info); }
      if (call) call((__bridge SCNetworkReachabilityRef)me, now, c.info);
      if (c.release) c.release(c.info);
    });
    dispatch_resume(r->_timer);
  }
  return true;
}
/// Changes arrive on the main queue, whichever run loop is given.
Boolean SCNetworkReachabilityScheduleWithRunLoop(SCNetworkReachabilityRef r, CFRunLoopRef loop, CFStringRef mode) { return SCNetworkReachabilitySetDispatchQueue(r, dispatch_get_main_queue()); }
Boolean SCNetworkReachabilityUnscheduleFromRunLoop(SCNetworkReachabilityRef r, CFRunLoopRef loop, CFStringRef mode) { return SCNetworkReachabilitySetDispatchQueue(r, NULL); }

#pragma mark Security
const SecRandomRef kSecRandomDefault = NULL;
int SecRandomCopyBytes(SecRandomRef rnd, size_t count, void *bytes) {
  for (uint8_t *p = bytes; count;) {
    ssize_t n = getrandom(p, count, 0);
    if (n < 0 && errno == EINTR) continue;
    if (n < 0) return -1;
    p += n; count -= n;
  }
  return errSecSuccess;
}
// The values are those of iOS, and of frameworks/Sources/Security, which keeps the items.
#define SEC(name, value) const CFStringRef name = (__bridge CFStringRef)@value;
SEC(kSecClass, "class") SEC(kSecClassKey, "keys") SEC(kSecClassGenericPassword, "genp") SEC(kSecClassInternetPassword, "inet") SEC(kSecClassCertificate, "cert")
SEC(kSecClassIdentity, "idnt") SEC(kSecUseDataProtectionKeychain, "nleg") SEC(kSecAttrAccount, "acct") SEC(kSecAttrSynchronizable, "sync") SEC(kSecAttrService, "svce")
SEC(kSecAttrServer, "srvr") SEC(kSecAttrAccessGroup, "agrp") SEC(kSecAttrLabel, "labl") SEC(kSecAttrApplicationTag, "atag") SEC(kSecAttrAccessible, "pdmn") SEC(kSecAttrKeyType, "type")
SEC(kSecAttrKeyTypeRSA, "42") SEC(kSecAttrKeyClass, "kcls") SEC(kSecAttrKeyClassPublic, "0") SEC(kSecAttrKeyClassPrivate, "1") SEC(kSecAttrKeySizeInBits, "bsiz")
SEC(kSecAttrGeneric, "gena") SEC(kSecAttrDescription, "desc") SEC(kSecAttrComment, "icmt") SEC(kSecAttrCreator, "crtr") SEC(kSecAttrType, "type") SEC(kSecAttrIsInvisible, "invi")
SEC(kSecAttrCreationDate, "cdat") SEC(kSecAttrModificationDate, "mdat") SEC(kSecAttrProtocol, "ptcl") SEC(kSecAttrPort, "port") SEC(kSecAttrPath, "path") SEC(kSecAttrSecurityDomain, "sdmn")
SEC(kSecAttrAuthenticationType, "atyp") SEC(kSecAttrAccessibleWhenUnlocked, "ak") SEC(kSecAttrAccessibleAfterFirstUnlock, "ck") SEC(kSecAttrAccessibleWhenUnlockedThisDeviceOnly, "aku")
SEC(kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly, "cku") SEC(kSecValueData, "v_Data") SEC(kSecValueRef, "v_Ref") SEC(kSecReturnData, "r_Data") SEC(kSecReturnAttributes, "r_Attributes")
SEC(kSecReturnRef, "r_Ref") SEC(kSecReturnPersistentRef, "r_PersistentRef") SEC(kSecMatchLimit, "m_Limit") SEC(kSecMatchLimitOne, "m_LimitOne") SEC(kSecMatchLimitAll, "m_LimitAll")
SEC(kSecAttrKeyTypeEC, "73") SEC(kSecAttrKeyTypeECSECPrimeRandom, "73") SEC(kSecAttrTokenID, "tkid") SEC(kSecAttrTokenIDSecureEnclave, "com.apple.setoken")
SEC(kSecPrivateKeyAttrs, "private") SEC(kSecPublicKeyAttrs, "public") SEC(kSecAttrIsPermanent, "perm") SEC(kSecAttrAccessControl, "accc")
SEC(kSecAttrAccessibleWhenPasscodeSetThisDeviceOnly, "akpu") SEC(kSecUseOperationPrompt, "u_OpPrompt") SEC(kSecUseAuthenticationContext, "u_AuthCtx") SEC(kSecAttrAccessibleAlways, "dk")
SEC(kSecAttrAccessibleAlwaysThisDeviceOnly, "dku") SEC(kSecAttrSynchronizableAny, "syna") SEC(kSecAttrApplicationLabel, "klbl") SEC(kSecAttrIsNegative, "nega") SEC(kSecAttrIssuer, "issr")
SEC(kSecAttrSerialNumber, "slnr") SEC(kSecAttrSubject, "subj") SEC(kSecAttrPublicKeyHash, "pkhh") SEC(kSecAttrEffectiveKeySize, "esiz") SEC(kSecAttrCanEncrypt, "encr")
SEC(kSecAttrCanDecrypt, "decr") SEC(kSecAttrCanSign, "sign") SEC(kSecAttrCanVerify, "vrfy") SEC(kSecAttrProtocolHTTP, "http") SEC(kSecAttrProtocolHTTPS, "htps")
SEC(kSecAttrAuthenticationTypeDefault, "dflt") SEC(kSecAttrAuthenticationTypeHTTPBasic, "http") SEC(kSecAttrAuthenticationTypeHTMLForm, "form")
SEC(kSecValuePersistentRef, "v_PersistentRef") SEC(kSecMatchCaseInsensitive, "m_CaseInsensitive") SEC(kSecMatchItemList, "m_ItemList") SEC(kSecUseAuthenticationUI, "u_AuthUI")
SEC(kSecUseAuthenticationUIAllow, "u_AuthUIA") SEC(kSecUseAuthenticationUIFail, "u_AuthUIF") SEC(kSecUseAuthenticationUISkip, "u_AuthUIS") SEC(kSecUseNoAuthenticationUI, "u_NoAuthUI")
/// The keychain is written in Swift. Its library is loaded on first use, from where the app looks for libraries. Without it there is no keychain.
static void *Keychain(const char *function) {
  static void *library; static dispatch_once_t once;
  dispatch_once(&once, ^{
    if (dlsym(RTLD_DEFAULT, "_simSecItemAdd")) { library = RTLD_DEFAULT; return; }
    void *app = dlopen(NULL, RTLD_LAZY); Dl_serinfo size;
    if (!(library = dlopen("libswiftSecurity.so", RTLD_LAZY)) && app && !dlinfo(app, RTLD_DI_SERINFOSIZE, &size)) {
      Dl_serinfo *paths = malloc(size.dls_size); dlinfo(app, RTLD_DI_SERINFOSIZE, paths);
      if (!dlinfo(app, RTLD_DI_SERINFO, paths))
        for (unsigned i = 0; i < paths->dls_cnt && !library; i++)
          library = dlopen([NSString stringWithFormat:@"%s/libswiftSecurity.so", paths->dls_serpath[i].dls_name].UTF8String, RTLD_LAZY);
      free(paths);
    }
    if (!library) library = dlopen(NULL, RTLD_LAZY);  // where the function isn't found
  });
  return dlsym(library, function);
}
#define KEYCHAIN(name, types, ...) OSStatus name types { OSStatus (*f) types = Keychain("_sim" #name); return f ? f(__VA_ARGS__) : errSecUnimplemented; }
KEYCHAIN(SecItemAdd, (CFDictionaryRef a, CFTypeRef *r), a, r)
KEYCHAIN(SecItemCopyMatching, (CFDictionaryRef q, CFTypeRef *r), q, r)
KEYCHAIN(SecItemUpdate, (CFDictionaryRef q, CFDictionaryRef c), q, c)
KEYCHAIN(SecItemDelete, (CFDictionaryRef q), q)
size_t SecKeyGetBlockSize(SecKeyRef k) { return 0; }
OSStatus SecTrustEvaluate(SecTrustRef trust, SecTrustResultType *result) {
  if (result) *result = kSecTrustResultRecoverableTrustFailure;
  return errSecSuccess;
}
bool SecTrustEvaluateWithError(SecTrustRef trust, CFErrorRef *error) {
  if (error) *error = (__bridge_retained CFErrorRef)[NSError errorWithDomain:NSOSStatusErrorDomain code:errSecUnimplemented userInfo:nil];
  return false;
}
@interface SIMCertificate : NSObject { @public NSData *data; } @end
@implementation SIMCertificate
- (BOOL)isEqual:(id)o { return [o isKindOfClass:SIMCertificate.class] && [data isEqual:((SIMCertificate *)o)->data]; }
- (NSUInteger)hash { return data.hash; }
@end
@interface SIMTrust : NSObject { @public NSArray *chain; } @end
@implementation SIMTrust @end
SecCertificateRef SecCertificateCreateWithData(CFAllocatorRef a, CFDataRef data) {
  NSData *d = (__bridge NSData *)data;
  if (d.length < 2 || *(const uint8_t *)d.bytes != 0x30) return NULL;  // not a DER sequence
  SIMCertificate *c = [SIMCertificate new]; c->data = [d copy];
  return (__bridge_retained SecCertificateRef)c;
}
CFDataRef SecCertificateCopyData(SecCertificateRef c) { return c ? (__bridge_retained CFDataRef)((__bridge SIMCertificate *)c)->data : NULL; }
OSStatus SecTrustCreateWithCertificates(CFTypeRef certificates, CFTypeRef policies, SecTrustRef *trust) {
  id c = (__bridge id)certificates;
  if (!trust || !c) return errSecParam;
  SIMTrust *t = [SIMTrust new]; t->chain = [c isKindOfClass:NSArray.class] ? [c copy] : @[c];
  *trust = (__bridge_retained SecTrustRef)t;
  return errSecSuccess;
}
static NSArray *Chain(SecTrustRef t) { return t ? ((__bridge SIMTrust *)t)->chain : nil; }
CFIndex SecTrustGetCertificateCount(SecTrustRef t) { return Chain(t).count; }
SecCertificateRef SecTrustGetCertificateAtIndex(SecTrustRef t, CFIndex i) { NSArray *c = Chain(t); return i >= 0 && i < (CFIndex)c.count ? (__bridge SecCertificateRef)c[i] : NULL; }
CFArrayRef SecTrustCopyCertificateChain(SecTrustRef t) { return t ? (__bridge_retained CFArrayRef)Chain(t) : NULL; }
SecKeyRef SecTrustCopyPublicKey(SecTrustRef t) { return NULL; }
SecKeyRef SecTrustCopyKey(SecTrustRef t) { return NULL; }
OSStatus SecTrustSetPolicies(SecTrustRef t, CFTypeRef p) { return t ? errSecSuccess : errSecParam; }
OSStatus SecTrustSetAnchorCertificates(SecTrustRef t, CFArrayRef c) { return t ? errSecSuccess : errSecParam; }
OSStatus SecTrustSetAnchorCertificatesOnly(SecTrustRef t, Boolean only) { return t ? errSecSuccess : errSecParam; }
const CFStringRef kSecPolicyAppleX509Basic = CFSTR("kSecPolicyAppleX509Basic"), kSecPolicyAppleSSL = CFSTR("kSecPolicyAppleSSL");
SecPolicyRef SecPolicyCreateBasicX509(void) { return (__bridge_retained SecPolicyRef)[@"kSecPolicyAppleX509Basic" mutableCopy]; }
SecPolicyRef SecPolicyCreateSSL(Boolean server, CFStringRef hostname) { return (__bridge_retained SecPolicyRef)[@"kSecPolicyAppleSSL" mutableCopy]; }
OSStatus SecKeyEncrypt(SecKeyRef k, SecPadding p, const uint8_t *in, size_t n, uint8_t *out, size_t *m) { return errSecUnimplemented; }
OSStatus SecKeyDecrypt(SecKeyRef k, SecPadding p, const uint8_t *in, size_t n, uint8_t *out, size_t *m) { return errSecUnimplemented; }

SSLContextRef SSLCreateContext(CFAllocatorRef a, SSLProtocolSide side, SSLConnectionType type) { return NULL; }
const SecKeyAlgorithm kSecKeyAlgorithmECIESEncryptionCofactorX963SHA256AESGCM = (__bridge CFStringRef)@"algid:encrypt:ECIES:ECDHC:KDFX963:SHA256:AESGCM";
static void *NoKey(CFErrorRef *e) {
  if (e) *e = (__bridge_retained CFErrorRef)[NSError errorWithDomain:NSOSStatusErrorDomain code:errSecUnimplemented userInfo:nil];
  return NULL;
}
SecAccessControlRef SecAccessControlCreateWithFlags(CFAllocatorRef a, CFTypeRef p, SecAccessControlCreateFlags f, CFErrorRef *e) { return NoKey(e); }
SecKeyRef SecKeyCreateRandomKey(CFDictionaryRef p, CFErrorRef *e) { return NoKey(e); }
SecKeyRef SecKeyCopyPublicKey(SecKeyRef k) { return NULL; }
CFDataRef SecKeyCopyExternalRepresentation(SecKeyRef k, CFErrorRef *e) { return NoKey(e); }
CFDataRef SecKeyCreateEncryptedData(SecKeyRef k, SecKeyAlgorithm a, CFDataRef d, CFErrorRef *e) { return NoKey(e); }
CFDataRef SecKeyCreateDecryptedData(SecKeyRef k, SecKeyAlgorithm a, CFDataRef d, CFErrorRef *e) { return NoKey(e); }
Boolean SecKeyIsAlgorithmSupported(SecKeyRef k, CFIndex o, SecKeyAlgorithm a) { return false; }
#define SSL(name, ...) OSStatus name(SSLContextRef c, ##__VA_ARGS__) { return errSecUnimplemented; }
SSL(SSLSetIOFuncs, SSLReadFunc r, SSLWriteFunc w) SSL(SSLSetConnection, SSLConnectionRef x) SSL(SSLSetPeerDomainName, const char *n, size_t l)
SSL(SSLSetCertificate, CFArrayRef a) SSL(SSLSetProtocolVersionMin, SSLProtocol v) SSL(SSLSetProtocolVersionMax, SSLProtocol v)
SSL(SSLSetEnabledCiphers, const SSLCipherSuite *s, size_t n) SSL(SSLHandshake) SSL(SSLClose)
SSL(SSLRead, void *d, size_t n, size_t *done) SSL(SSLWrite, const void *d, size_t n, size_t *done) SSL(SSLGetBufferedReadSize, size_t *n)
SSL(SSLSetSessionOption, SSLSessionOption o, Boolean v) SSL(SSLSetClientSideAuthenticate, SSLAuthenticate a) SSL(SSLSetPeerID, const void *d, size_t n)
SSL(SSLSetALPNProtocols, CFArrayRef a)

OSStatus SSLGetSessionState(SSLContextRef c, SSLSessionState *s) { *s = kSSLAborted; return errSecSuccess; }
OSStatus SSLCopyPeerTrust(SSLContextRef c, SecTrustRef *t) { *t = NULL; return errSecUnimplemented; }
OSStatus SecTrustSetAnchorCertificates(SecTrustRef t, CFArrayRef c) { return errSecUnimplemented; }
OSStatus SecTrustSetAnchorCertificatesOnly(SecTrustRef t, Boolean only) { return errSecUnimplemented; }
CFIndex SecTrustGetCertificateCount(SecTrustRef t) { return 0; }
SecCertificateRef SecTrustGetCertificateAtIndex(SecTrustRef t, CFIndex i) { return NULL; }
@interface SIMCertificate : NSObject { @public NSData *_data; } @end
@implementation SIMCertificate @end
SecCertificateRef SecCertificateCreateWithData(CFAllocatorRef a, CFDataRef data) {
  NSData *d = (__bridge NSData *)data;
  if (!d.length || *(const uint8_t *)d.bytes != 0x30) return NULL;  // not DER
  SIMCertificate *c = [SIMCertificate new]; c->_data = [d copy];
  return (__bridge_retained SecCertificateRef)c;
}
CFDataRef SecCertificateCopyData(SecCertificateRef c) { return c ? (__bridge_retained CFDataRef)((__bridge SIMCertificate *)c)->_data : NULL; }
CFStringRef SecCopyErrorMessageString(OSStatus status, void *reserved) { return (__bridge_retained CFStringRef)[NSString stringWithFormat:@"OSStatus %d", (int)status]; }

#pragma mark sysctl
__attribute__((constructor)) static void IgnorePipes(void) { signal(SIGPIPE, SIG_IGN); }  // see SO_NOSIGPIPE
int sysctlbyname(const char *name, void *old, size_t *n, void *new_, size_t newLength) {
  if (new_) { errno = EPERM; return -1; }
  const void *value = NULL;
  size_t size = 0;
  int cpus = get_nprocs();
  struct sysinfo info;
  sysinfo(&info);
  int64_t memory = (int64_t)info.totalram * info.mem_unit;
  const char *text = !strcmp(name, "hw.machine") ? "iPhone17,3" : !strcmp(name, "hw.model") ? "D47AP" : !strcmp(name, "kern.osversion") ? "22A3354" : NULL;
  if (text) value = text, size = strlen(text) + 1;
  else if (!strcmp(name, "hw.ncpu") || !strcmp(name, "hw.logicalcpu") || !strcmp(name, "hw.physicalcpu") || !strcmp(name, "hw.activecpu")) value = &cpus, size = sizeof cpus;
  else if (!strcmp(name, "hw.memsize")) value = &memory, size = sizeof memory;
  else { errno = ENOENT; return -1; }
  if (!old) { if (n) *n = size; return 0; }
  if (*n < size) { errno = ENOMEM; return -1; }
  memcpy(old, value, size);
  *n = size;
  return 0;
}
