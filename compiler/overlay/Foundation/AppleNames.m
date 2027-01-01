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

@implementation NSURLSessionTaskTransactionMetrics
- (instancetype)init { if ((self = [super init])) _request = [NSURLRequest new]; return self; }
@end
@implementation NSURLSessionTaskMetrics
- (instancetype)init { if ((self = [super init])) _transactionMetrics = @[]; return self; }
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
@implementation NSKeyedUnarchiver (AppleErrors)
- (NSError *)error { return nil; }
@end
@implementation NSKeyedArchiver (AppleNames)
- (instancetype)initRequiringSecureCoding:(BOOL)secure {
  NSMutableData *data = [NSMutableData data];
  if ((self = [self initForWritingWithMutableData:data])) {
    self.requiresSecureCoding = secure;
    objc_setAssociatedObject(self, @selector(encodedData), data, OBJC_ASSOCIATION_RETAIN);
  }
  return self;
}
- (NSData *)encodedData {
  NSMutableData *data = objc_getAssociatedObject(self, @selector(encodedData));
  if (data && data.length == 0) [self finishEncoding];
  return data ?: [NSData data];
}
- (NSError *)error { return nil; }
@end
@implementation NSLocale (AppleNames)
- (NSString *)currencyCode { return [self objectForKey:NSLocaleCurrencyCode]; }
- (NSString *)currencySymbol { return [self objectForKey:NSLocaleCurrencySymbol] ?: @""; }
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

@interface SIMConditionalExpression : NSExpression { NSPredicate *_test; NSExpression *_yes, *_no; }
@end
@implementation SIMConditionalExpression
- (instancetype)initWithPredicate:(NSPredicate *)p yes:(NSExpression *)a no:(NSExpression *)b {
  if ((self = [super initWithExpressionType:NSConditionalExpressionType])) { _test = p; _yes = a; _no = b; }
  return self;
}
- (id)copyWithZone:(NSZone *)z { return self; }
- (NSPredicate *)predicate { return _test; }
- (NSExpression *)trueExpression { return _yes; }
- (NSExpression *)falseExpression { return _no; }
- (id)expressionValueWithObject:(id)object context:(NSMutableDictionary *)context { return [[_test evaluateWithObject:object] ? _yes : _no expressionValueWithObject:object context:context]; }
- (NSString *)description { return [NSString stringWithFormat:@"TERNARY(%@, %@, %@)", _test, _yes, _no]; }
@end
@implementation NSExpression (AppleNames)
+ (NSExpression *)expressionForConditional:(NSPredicate *)p trueExpression:(NSExpression *)a falseExpression:(NSExpression *)b { return [[SIMConditionalExpression alloc] initWithPredicate:p yes:a no:b]; }
@end
