#import <Foundation/Foundation.h>
#include <dlfcn.h>
#include <objc/runtime.h>

#define KEPT(type, get, Set, start) \
  - (type)get { NSNumber *v = objc_getAssociatedObject(self, @selector(get)); return v ? (type)v.doubleValue : (start); } \
  - (void)Set:(type)v { objc_setAssociatedObject(self, @selector(get), @(v), OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
@implementation NSProcessInfo (AppleNames)
- (NSOperatingSystemVersion)operatingSystemVersion {
  // As in Names.swift
  const char *set = getenv("SIMULATOR_RUNTIME_VERSION");
  if (set) { NSOperatingSystemVersion v = {0}; sscanf(set, "%ld.%ld.%ld", &v.majorVersion, &v.minorVersion, &v.patchVersion); return v; }
  int (*chosen)(void) = dlsym(RTLD_DEFAULT, "SIMSystemVersion");
  int major = chosen ? chosen() : 18;
  return (NSOperatingSystemVersion){major, major >= 27 ? 2 : 0, 0};
}
- (BOOL)isOperatingSystemAtLeastVersion:(NSOperatingSystemVersion)v {
  NSOperatingSystemVersion now = self.operatingSystemVersion;
  if (now.majorVersion != v.majorVersion) return now.majorVersion > v.majorVersion;
  if (now.minorVersion != v.minorVersion) return now.minorVersion > v.minorVersion;
  return now.patchVersion >= v.patchVersion;
}
- (BOOL)isiOSAppOnMac { return NO; }
- (BOOL)isMacCatalystApp { return NO; }
- (BOOL)isLowPowerModeEnabled { return NO; }
@end
@implementation NSBundle (AppleNames)
- (NSURL *)appStoreReceiptURL { return [[self.bundleURL URLByAppendingPathComponent:@"_MASReceipt"] URLByAppendingPathComponent:@"receipt"]; }
@end
@implementation NSOperation (AppleNames)
- (NSString *)name { return objc_getAssociatedObject(self, @selector(name)); }
- (void)setName:(NSString *)name { objc_setAssociatedObject(self, @selector(name), name, OBJC_ASSOCIATION_COPY); }
@end
@implementation NSError (AppleNames)
- (NSString *)helpAnchor { return self.userInfo[@"NSHelpAnchor"]; }
@end
@implementation NSTimer (AppleNames)
KEPT(NSTimeInterval, tolerance, setTolerance, 0)
@end
@implementation NSURLRequest (AppleNames)
- (BOOL)allowsCellularAccess { return YES; }
- (BOOL)allowsExpensiveNetworkAccess { return YES; }
- (BOOL)allowsConstrainedNetworkAccess { return YES; }
@end
NSString *const NSURLSessionDownloadTaskResumeData = @"NSURLSessionDownloadTaskResumeData";
@implementation NSURLSessionConfiguration (AppleNames)
KEPT(tls_protocol_version_t, TLSMinimumSupportedProtocolVersion, setTLSMinimumSupportedProtocolVersion, tls_protocol_version_TLSv12)
KEPT(tls_protocol_version_t, TLSMaximumSupportedProtocolVersion, setTLSMaximumSupportedProtocolVersion, tls_protocol_version_TLSv13)
@end

@interface NSURLSessionTaskTransactionMetrics ()
@property(copy, readwrite) NSURLRequest *request;
@property(copy, readwrite) NSURLResponse *response;
@property(copy, readwrite) NSDate *fetchStartDate, *responseEndDate;
@end
@implementation NSURLSessionTaskTransactionMetrics
- (instancetype)init { if ((self = [super init])) _request = [NSURLRequest new]; return self; }
@end
// GNUstep's sessions never tell their delegate about metrics, and Alamofire takes no request for finished without them.
@interface NSURLSessionTask (SIMMetrics)
- (NSURLSession *)_session;
@end
@implementation NSURLSessionTaskMetrics
- (instancetype)init { if ((self = [super init])) { _transactionMetrics = @[]; _taskInterval = [NSDateInterval new]; } return self; }
- (instancetype)initWithTask:(NSURLSessionTask *)task start:(NSDate *)start {
  if ((self = [super init])) {
    NSURLSessionTaskTransactionMetrics *one = [NSURLSessionTaskTransactionMetrics new];
    if (task.currentRequest) one.request = task.currentRequest;
    one.response = task.response; one.fetchStartDate = start; one.responseEndDate = [NSDate date];
    _transactionMetrics = @[one]; _taskInterval = [[NSDateInterval alloc] initWithStartDate:start endDate:one.responseEndDate];
  }
  return self;
}
+ (void)load {
  static char startKey;
  Method resume = class_getInstanceMethod(NSURLSessionTask.class, @selector(resume)), end = class_getInstanceMethod(NSURLSessionTask.class, NSSelectorFromString(@"_transferFinishedWithCode:"));
  if (!resume || !end) return;
  void (*resumeNow)(id, SEL) = (void *)method_getImplementation(resume), (*endNow)(id, SEL, int) = (void *)method_getImplementation(end);
  SEL resumeName = method_getName(resume), endName = method_getName(end);
  method_setImplementation(resume, imp_implementationWithBlock(^(NSURLSessionTask *task) {
    if (!objc_getAssociatedObject(task, &startKey)) objc_setAssociatedObject(task, &startKey, [NSDate date], OBJC_ASSOCIATION_RETAIN);
    resumeNow(task, resumeName);
  }));
  method_setImplementation(end, imp_implementationWithBlock(^(NSURLSessionTask *task, int code) {
    NSURLSession *session = [task _session];
    id<NSURLSessionTaskDelegate> to = task.delegate ?: (id)session.delegate;
    if ([to respondsToSelector:@selector(URLSession:task:didFinishCollectingMetrics:)]) {
      NSURLSessionTaskMetrics *metrics = [[NSURLSessionTaskMetrics alloc] initWithTask:task start:objc_getAssociatedObject(task, &startKey) ?: [NSDate date]];
      [session.delegateQueue addOperationWithBlock:^{ [to URLSession:session task:task didFinishCollectingMetrics:metrics]; }];
    }
    endNow(task, endName, code);
  }));
}
@end

static NSError *Unreadable(NSString *why) {
  return [NSError errorWithDomain:NSCocoaErrorDomain code:4864 userInfo:@{NSLocalizedDescriptionKey: why ?: @"The data couldn’t be read because it isn’t in the correct format."}];
}
NSString *const NSKeyedArchiveRootObjectKey = @"root";
@implementation NSKeyedUnarchiver (AppleNames)
- (instancetype)initForReadingFromData:(NSData *)data error:(NSError **)error {
  @try { self = [self initForReadingWithData:data]; }
  @catch (NSException *e) { self = nil; if (error) *error = Unreadable(e.reason); return nil; }
  if (!self && error) *error = Unreadable(nil);
  self.requiresSecureCoding = YES;
  return self;
}
@end
@implementation NSCoder (AppleNames)
- (id)decodeTopLevelObjectForKey:(NSString *)key error:(NSError **)error {
  @try { return [self decodeObjectForKey:key]; }
  @catch (NSException *e) { if (error) *error = Unreadable(e.reason); return nil; }
}
@end
@implementation NSMutableURLRequest (AppleNames)
- (BOOL)HTTPShouldUsePipelining { return NO; }
- (void)setHTTPShouldUsePipelining:(BOOL)on {}
KEPT(BOOL, allowsCellularAccess, setAllowsCellularAccess, YES)
KEPT(BOOL, allowsExpensiveNetworkAccess, setAllowsExpensiveNetworkAccess, YES)
KEPT(BOOL, allowsConstrainedNetworkAccess, setAllowsConstrainedNetworkAccess, YES)
@end
@implementation NSURLProtectionSpace (AppleNames)
- (SecTrustRef)serverTrust { return NULL; }
@end
@implementation NSURLCredential (AppleNames)
+ (NSURLCredential *)credentialForTrust:(SecTrustRef)trust { return [NSURLCredential credentialWithUser:@"" password:@"" persistence:NSURLCredentialPersistenceNone]; }
@end
static BOOL Write(id list, NSURL *url, NSError **error) {
  NSData *data = [NSPropertyListSerialization dataWithPropertyList:list format:NSPropertyListXMLFormat_v1_0 options:0 error:error];
  return data && [data writeToURL:url options:NSDataWritingAtomic error:error];
}
@implementation NSArray (AppleNames)
- (BOOL)writeToURL:(NSURL *)url error:(NSError **)error { return Write(self, url, error); }
@end
@implementation NSDictionary (AppleNames)
- (BOOL)writeToURL:(NSURL *)url error:(NSError **)error { return Write(self, url, error); }
@end
@implementation NSOutputStream (AppleNames)
- (instancetype)initWithURL:(NSURL *)url append:(BOOL)append { return url.isFileURL ? [self initToFileAtPath:url.path append:append] : nil; }
@end
@implementation NSCalendar (AppleNames)
- (NSDateComponents *)components:(NSCalendarUnit)units fromDateComponents:(NSDateComponents *)start toDateComponents:(NSDateComponents *)end options:(NSCalendarOptions)options {
  return [self components:units fromDate:[self dateFromComponents:start] toDate:[self dateFromComponents:end] options:options];
}
@end
@implementation NSURLCache (AppleNames)
- (void)getCachedResponseForDataTask:(NSURLSessionDataTask *)task completionHandler:(void (^)(NSCachedURLResponse *))done { done([self cachedResponseForDataTask:task]); }
@end
@implementation NSURLSessionDownloadTask (AppleNames)
- (void)cancelByProducingResumeData:(void (^)(NSData *))done { [self cancel]; done(nil); }
@end

@implementation NSObject (AppleDebugDescription)
- (NSString *)debugDescription { return [self description]; }
@end
@implementation NSObject (NSErrorRecoveryAttempting)
- (BOOL)attemptRecoveryFromError:(NSError *)error optionIndex:(NSUInteger)recoveryOptionIndex { return NO; }
- (void)attemptRecoveryFromError:(NSError *)error optionIndex:(NSUInteger)recoveryOptionIndex delegate:(id)delegate didRecoverSelector:(SEL)didRecoverSelector contextInfo:(void *)contextInfo {}
@end
