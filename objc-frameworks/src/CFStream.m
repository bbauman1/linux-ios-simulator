// Core Foundation's streams over NSStream, with a client that is a C function, and streams that load an HTTP message.
#import <SIMFoundation.h>
#import <CFNetwork/CFNetwork.h>
#import <errno.h>
#import <objc/runtime.h>
#define NAME(n) const CFStringRef n = (__bridge const CFStringRef)@#n;
NAME(kCFStreamPropertyFileCurrentOffset) NAME(kCFStreamPropertyDataWritten) NAME(kCFStreamPropertySocketSecurityLevel) NAME(kCFStreamNetworkServiceTypeBackground)
NAME(kCFStreamNetworkServiceTypeVideo) NAME(kCFStreamNetworkServiceTypeVoice)
NAME(kCFStreamErrorHTTPDomain) NAME(kCFStreamPropertyHTTPResponseHeader) NAME(kCFStreamPropertyHTTPFinalURL) NAME(kCFStreamPropertyHTTPFinalRequest) NAME(kCFStreamPropertyHTTPShouldAutoredirect)
NAME(kCFStreamPropertyHTTPAttemptPersistentConnection) NAME(kCFStreamPropertyHTTPProxy) NAME(kCFStreamPropertyHTTPProxyHost) NAME(kCFStreamPropertyHTTPProxyPort) NAME(kCFStreamPropertyHTTPRequestBytesWrittenCount)
const CFStringRef kCFNetworkProxiesHTTPEnable = (__bridge const CFStringRef)@"HTTPEnable", kCFNetworkProxiesHTTPProxy = (__bridge const CFStringRef)@"HTTPProxy", kCFNetworkProxiesHTTPPort = (__bridge const CFStringRef)@"HTTPPort";

NSString *const NSStreamNetworkServiceTypeVoIP = @"kCFStreamNetworkServiceTypeVoIP", *const NSStreamNetworkServiceTypeVideo = @"kCFStreamNetworkServiceTypeVideo", *const NSStreamNetworkServiceTypeBackground = @"kCFStreamNetworkServiceTypeBackground",
    *const NSStreamNetworkServiceTypeVoice = @"kCFStreamNetworkServiceTypeVoice", *const NSStreamNetworkServiceTypeCallSignaling = @"kCFStreamNetworkServiceTypeCallSignaling";
@implementation NSRunLoop (SIMCoreFoundation)
- (CFRunLoopRef)getCFRunLoop { return self == NSRunLoop.currentRunLoop ? CFRunLoopGetCurrent() : (__bridge CFRunLoopRef)self; }
@end

CFDictionaryRef CFNetworkCopySystemProxySettings(void) { return (__bridge_retained CFDictionaryRef)@{}; }

#pragma mark A stream that loads a message, which CFHTTPMessage.m keeps
#define MESSAGE(m) ((__bridge CFHTTPMessageRef)(m))
enum { Most = 1 << 20, Least = 1 << 18 };  // A radio never ends, so loading waits while this much is unread.
@interface SIMHTTPStream : NSInputStream <NSURLSessionDataDelegate> {
 @public id _message, _answer; NSMutableDictionary *_set;
  NSMutableData *_data; NSUInteger _at; BOOL _ended, _waits, _told, _opened; NSStreamStatus _state; NSError *_failure; NSURL *_last;
  NSURLSession *_session; NSURLSessionDataTask *_task; NSRunLoop *_loop; NSString *_mode; NSTimer *_keeper; __weak id<NSStreamDelegate> _to;
}
@end
@implementation SIMHTTPStream
- (instancetype)initWithMessage:(id)m { if ((self = [super init])) { _message = m; _data = [NSMutableData data]; _set = [NSMutableDictionary dictionary]; _last = CFBridgingRelease(CFHTTPMessageCopyRequestURL(MESSAGE(m))); } return self; }
- (void)dealloc { [_session invalidateAndCancel]; }
- (id<NSStreamDelegate>)delegate { return _to; }
- (void)setDelegate:(id<NSStreamDelegate>)d { _to = d; }
/// Tells the client on its run loop what there is, one thing at a time.
- (void)tell {
  NSRunLoop *loop; NSString *mode;
  @synchronized (self) { if (!_loop || _told || _state == NSStreamStatusClosed) return; _told = YES; loop = _loop; mode = _mode; }
  CFRunLoopRef r = (__bridge CFRunLoopRef)loop;
  CFRunLoopPerformBlock(r, (__bridge CFStringRef)mode, ^{
    NSStreamEvent e = NSStreamEventNone;
    @synchronized (self) {
      self->_told = NO; if (!self->_loop || self->_state == NSStreamStatusClosed) return;
      if (!self->_opened) {
        if (self->_state == NSStreamStatusNotOpen) return;
        if (self->_answer || !self->_failure) { self->_opened = YES; e = NSStreamEventOpenCompleted; }
      }
      if (e != NSStreamEventNone) {}
      else if (self->_at < self->_data.length) e = NSStreamEventHasBytesAvailable;
      else if (self->_failure && self->_state != NSStreamStatusError) { self->_state = NSStreamStatusError; e = NSStreamEventErrorOccurred; }
      else if (!self->_failure && self->_ended && self->_state != NSStreamStatusAtEnd) { self->_state = NSStreamStatusAtEnd; e = NSStreamEventEndEncountered; }
    }
    if (e != NSStreamEventNone) [self->_to stream:self handleEvent:e];
    if (e == NSStreamEventOpenCompleted) [self tell];
  });
  CFRunLoopWakeUp(r);
}
- (void)open {
  @synchronized (self) { if (_state != NSStreamStatusNotOpen) return; _state = NSStreamStatusOpen; }
  NSMutableURLRequest *r = [NSMutableURLRequest requestWithURL:_last]; r.timeoutInterval = 60;
  r.HTTPMethod = CFBridgingRelease(CFHTTPMessageCopyRequestMethod(MESSAGE(_message))); NSData *body = CFBridgingRelease(CFHTTPMessageCopyBody(MESSAGE(_message))); if (body.length) r.HTTPBody = body;
  [(NSDictionary *)CFBridgingRelease(CFHTTPMessageCopyAllHeaderFields(MESSAGE(_message))) enumerateKeysAndObjectsUsingBlock:^(id name, id value, BOOL *stop) { [r setValue:value forHTTPHeaderField:name]; }];
  // The session keeps its delegate until it ends, which would keep an abandoned stream loading.
  NSOperationQueue *q = [NSOperationQueue new]; q.maxConcurrentOperationCount = 1;
  NSURLSessionConfiguration *c = [NSURLSessionConfiguration ephemeralSessionConfiguration];
  _session = [NSURLSession sessionWithConfiguration:c delegate:self delegateQueue:q]; _task = [_session dataTaskWithRequest:r]; [_task resume]; [_session finishTasksAndInvalidate];
  [self tell];
}
- (void)close { @synchronized (self) { _state = NSStreamStatusClosed; _ended = YES; [self leave]; } [_session invalidateAndCancel]; _session = nil; }
- (void)leave { _loop = nil; [_keeper invalidate]; _keeper = nil; }
- (void)scheduleInRunLoop:(NSRunLoop *)loop forMode:(NSString *)mode {
  @synchronized (self) {
    [self leave]; _loop = loop; _mode = [mode copy];
    // A run loop with nothing in it ends at once. This timer never fires.
    _keeper = [NSTimer timerWithTimeInterval:1e9 target:NSNull.null selector:@selector(simNothing) userInfo:nil repeats:YES];
    CFRunLoopAddTimer((__bridge CFRunLoopRef)loop, (__bridge CFRunLoopTimerRef)_keeper, (__bridge CFStringRef)mode);
  }
  [self tell];
}
- (void)removeFromRunLoop:(NSRunLoop *)loop forMode:(NSString *)mode { @synchronized (self) { if (_loop == loop) [self leave]; } }
- (BOOL)hasBytesAvailable { @synchronized (self) { return _at < _data.length; } }
- (NSInteger)read:(uint8_t *)to maxLength:(NSUInteger)n {
  while (1) {
    @synchronized (self) {
      NSUInteger there = _data.length - _at;
      if (there) {
        n = MIN(n, there); memcpy(to, (const uint8_t *)_data.bytes + _at, n); _at += n;
        if (_at == _data.length) { _data.length = 0; _at = 0; } else if (_at > Least) { [_data replaceBytesInRange:NSMakeRange(0, _at) withBytes:NULL length:0]; _at = 0; }
        if (_waits && _data.length - _at < Least) { _waits = NO; [_task resume]; }
        break;
      }
      if (_failure) return -1;
      if (_ended || _state == NSStreamStatusNotOpen || _state == NSStreamStatusClosed) return _state == NSStreamStatusNotOpen ? -1 : 0;
    }
    usleep(5000);  // Apple's waits as well.
  }
  [self tell]; return n;
}
- (BOOL)getBuffer:(uint8_t **)buffer length:(NSUInteger *)n { return NO; }
- (NSStreamStatus)streamStatus { @synchronized (self) { return _failure && _at >= _data.length ? NSStreamStatusError : _ended && _state == NSStreamStatusOpen && _at >= _data.length ? NSStreamStatusAtEnd : _state; } }
- (NSError *)streamError { @synchronized (self) { return _failure; } }
- (id)propertyForKey:(NSString *)key {
  @synchronized (self) {
    if ([key isEqual:(__bridge NSString *)kCFStreamPropertyHTTPResponseHeader]) return _answer;
    if ([key isEqual:(__bridge NSString *)kCFStreamPropertyHTTPFinalURL]) return _last;
    return [key isEqual:(__bridge NSString *)kCFStreamPropertyHTTPFinalRequest] ? _message : _set[key];
  }
}
- (BOOL)setProperty:(id)value forKey:(NSString *)key { @synchronized (self) { _set[key] = value; } return YES; }
- (void)URLSession:(NSURLSession *)s task:(NSURLSessionTask *)t willPerformHTTPRedirection:(NSHTTPURLResponse *)r newRequest:(NSURLRequest *)request completionHandler:(void (^)(NSURLRequest *))done {
  BOOL follow = [[self propertyForKey:(__bridge NSString *)kCFStreamPropertyHTTPShouldAutoredirect] boolValue]; if (follow) _last = request.URL;
  done(follow ? request : nil);
}
- (void)URLSession:(NSURLSession *)s dataTask:(NSURLSessionDataTask *)t didReceiveResponse:(NSURLResponse *)r completionHandler:(void (^)(NSURLSessionResponseDisposition))done {
  NSHTTPURLResponse *h = (NSHTTPURLResponse *)r; BOOL web = [h isKindOfClass:NSHTTPURLResponse.class];
  id m = CFBridgingRelease(CFHTTPMessageCreateResponse(NULL, web ? h.statusCode : 0, NULL, kCFHTTPVersion1_1));
  if (web) [h.allHeaderFields enumerateKeysAndObjectsUsingBlock:^(id k, id v, BOOL *stop) { CFHTTPMessageSetHeaderFieldValue(MESSAGE(m), (__bridge CFStringRef)k, (__bridge CFStringRef)[v description]); }];
  @synchronized (self) { _answer = m; }
  done(NSURLSessionResponseAllow);
}
- (void)URLSession:(NSURLSession *)s dataTask:(NSURLSessionDataTask *)t didReceiveData:(NSData *)data {
  @synchronized (self) { [_data appendData:data]; if (!_waits && _data.length - _at > Most) { _waits = YES; [t suspend]; } }
  [self tell];
}
- (void)URLSession:(NSURLSession *)s task:(NSURLSessionTask *)t didCompleteWithError:(NSError *)error { @synchronized (self) { if (_state == NSStreamStatusClosed) return; _ended = YES; _failure = error; } [self tell]; }
@end
CFReadStreamRef CFReadStreamCreateForHTTPRequest(CFAllocatorRef a, CFHTTPMessageRef request) { return (__bridge_retained CFReadStreamRef)[[SIMHTTPStream alloc] initWithMessage:(__bridge id)request]; }
CFReadStreamRef CFReadStreamCreateForStreamedHTTPRequest(CFAllocatorRef a, CFHTTPMessageRef request, CFReadStreamRef body) {
  NSInputStream *from = (__bridge NSInputStream *)body; NSMutableData *all = [NSMutableData data]; UInt8 some[16384]; NSInteger n; [from open];
  while ((n = [from read:some maxLength:sizeof some]) > 0) [all appendBytes:some length:n];
  CFHTTPMessageSetBody(request, (__bridge CFDataRef)all); return CFReadStreamCreateForHTTPRequest(a, request);
}

#pragma mark Streams
/// Hands the events of a stream to a C function. The numbers of the events are the same.
@interface SIMStreamClient : NSObject <NSStreamDelegate> { @public void (*_call)(void *, CFOptionFlags, void *); CFOptionFlags _events; CFStreamClientContext _context; } @end
@implementation SIMStreamClient
- (void)dealloc { if (_context.release) _context.release(_context.info); }
- (void)stream:(NSStream *)s handleEvent:(NSStreamEvent)e { if (_events & e) _call((__bridge void *)s, e, _context.info); }
@end
static char Client;
static Boolean SetClient(NSStream *s, CFOptionFlags events, void *call, CFStreamClientContext *x) {
  if (!s) return false;
  SIMStreamClient *c = nil;
  if (call && events) { c = [SIMStreamClient new]; c->_call = call; c->_events = events; if (x) { c->_context = *x; if (x->retain) c->_context.info = x->retain(x->info); } }
  s.delegate = c; objc_setAssociatedObject(s, &Client, c, OBJC_ASSOCIATION_RETAIN); return true;
}
static NSString *Key(CFStringRef name) { NSString *n = (__bridge NSString *)name; return [n isEqual:@"kCFStreamPropertyFileCurrentOffset"] ? NSStreamFileCurrentOffsetKey : [n isEqual:@"kCFStreamPropertyDataWritten"] ? NSStreamDataWrittenToMemoryStreamKey : n; }
static NSString *Mode(CFRunLoopMode m) { NSString *n = (__bridge NSString *)m; return [n isEqual:@"kCFRunLoopCommonModes"] ? NSRunLoopCommonModes : [n isEqual:@"kCFRunLoopDefaultMode"] ? NSDefaultRunLoopMode : n; }
static CFStreamError Short(NSError *e) { return (CFStreamError){ [e.domain isEqual:NSPOSIXErrorDomain] ? 1 : e ? -1 : 0, (SInt32)e.code }; }
#define S(s) ((__bridge NSStream *)(s))
#define STREAM(kind) \
  CFStreamStatus CF##kind##StreamGetStatus(CF##kind##StreamRef s) { return s ? (CFStreamStatus)S(s).streamStatus : kCFStreamStatusError; } \
  CFErrorRef CF##kind##StreamCopyError(CF##kind##StreamRef s) { return (__bridge_retained CFErrorRef)(s ? S(s).streamError : [NSError errorWithDomain:NSPOSIXErrorDomain code:ENOTSUP userInfo:nil]); } \
  CFStreamError CF##kind##StreamGetError(CF##kind##StreamRef s) { return Short(S(s).streamError); } \
  Boolean CF##kind##StreamOpen(CF##kind##StreamRef s) { if (!s) return false; [S(s) open]; return S(s).streamStatus != NSStreamStatusError; } \
  void CF##kind##StreamClose(CF##kind##StreamRef s) { [S(s) close]; } \
  Boolean CF##kind##StreamSetProperty(CF##kind##StreamRef s, CFStringRef name, CFTypeRef value) { return s && [S(s) setProperty:(__bridge id)value forKey:Key(name)]; } \
  CFTypeRef CF##kind##StreamCopyProperty(CF##kind##StreamRef s, CFStringRef name) { return (__bridge_retained CFTypeRef)[S(s) propertyForKey:Key(name)]; } \
  Boolean CF##kind##StreamSetClient(CF##kind##StreamRef s, CFOptionFlags e, CF##kind##StreamClientCallBack c, CFStreamClientContext *x) { return SetClient(S(s), e, (void *)c, x); } \
  void CF##kind##StreamScheduleWithRunLoop(CF##kind##StreamRef s, CFRunLoopRef l, CFRunLoopMode m) { [S(s) scheduleInRunLoop:(__bridge NSRunLoop *)l forMode:Mode(m)]; } \
  void CF##kind##StreamUnscheduleFromRunLoop(CF##kind##StreamRef s, CFRunLoopRef l, CFRunLoopMode m) { [S(s) removeFromRunLoop:(__bridge NSRunLoop *)l forMode:Mode(m)]; }
STREAM(Read)
STREAM(Write)
Boolean CFReadStreamHasBytesAvailable(CFReadStreamRef s) { return ((__bridge NSInputStream *)s).hasBytesAvailable; }
CFIndex CFReadStreamRead(CFReadStreamRef s, UInt8 *buffer, CFIndex n) { return s ? [(__bridge NSInputStream *)s read:buffer maxLength:n] : -1; }
Boolean CFWriteStreamCanAcceptBytes(CFWriteStreamRef s) { return ((__bridge NSOutputStream *)s).hasSpaceAvailable; }
CFIndex CFWriteStreamWrite(CFWriteStreamRef s, const UInt8 *buffer, CFIndex n) { return s ? [(__bridge NSOutputStream *)s write:buffer maxLength:n] : -1; }
CFReadStreamRef CFReadStreamCreateWithFile(CFAllocatorRef a, CFURLRef file) { return (__bridge_retained CFReadStreamRef)[NSInputStream inputStreamWithFileAtPath:((__bridge NSURL *)file).path]; }
CFWriteStreamRef CFWriteStreamCreateWithFile(CFAllocatorRef a, CFURLRef file) { return (__bridge_retained CFWriteStreamRef)[NSOutputStream outputStreamToFileAtPath:((__bridge NSURL *)file).path append:NO]; }
CFReadStreamRef CFReadStreamCreateWithBytesNoCopy(CFAllocatorRef a, const UInt8 *bytes, CFIndex n, CFAllocatorRef release) { return (__bridge_retained CFReadStreamRef)[NSInputStream inputStreamWithData:[NSData dataWithBytes:bytes length:n]]; }
void CFStreamCreatePairWithSocket(CFAllocatorRef a, CFSocketNativeHandle fd, CFReadStreamRef *read, CFWriteStreamRef *write) { if (read) *read = NULL; if (write) *write = NULL; }
void CFStreamCreatePairWithSocketToHost(CFAllocatorRef a, CFStringRef host, UInt32 port, CFReadStreamRef *read, CFWriteStreamRef *write) {
  NSInputStream *in = nil; NSOutputStream *out = nil; [NSStream getStreamsToHost:[NSHost hostWithName:(__bridge NSString *)host] port:port inputStream:&in outputStream:&out];
  if (read) *read = (__bridge_retained CFReadStreamRef)in;
  if (write) *write = (__bridge_retained CFWriteStreamRef)out;
}

/// GNUstep goes on watching a file that was read to its end, and logs a line each time it is called about it.
static void (*dispatch)(id, SEL);
static void Dispatch(NSStream *s, SEL _cmd) { if (s.streamStatus == NSStreamStatusOpen) dispatch(s, _cmd); else if ([s respondsToSelector:@selector(_unschedule)]) ((void (*)(id, SEL))objc_msgSend)(s, @selector(_unschedule)); }
__attribute__((constructor)) static void Quiet(void) {
  Method m = class_getInstanceMethod(NSClassFromString(@"GSFileInputStream"), NSSelectorFromString(@"_dispatch"));
  if (m) dispatch = (void *)method_setImplementation(m, (IMP)Dispatch);
}
