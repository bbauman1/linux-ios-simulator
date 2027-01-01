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
NSString *const NSStringEncodingDetectionSuggestedEncodingsKey = @"NSStringEncodingDetectionSuggestedEncodingsKey";
NSString *const NSStringEncodingDetectionDisallowedEncodingsKey = @"NSStringEncodingDetectionDisallowedEncodingsKey";
NSString *const NSStringEncodingDetectionUseOnlySuggestedEncodingsKey = @"NSStringEncodingDetectionUseOnlySuggestedEncodingsKey";
NSString *const NSStringEncodingDetectionAllowLossyKey = @"NSStringEncodingDetectionAllowLossyKey";
NSString *const NSStringEncodingDetectionFromWindowsKey = @"NSStringEncodingDetectionFromWindowsKey";
NSString *const NSStringEncodingDetectionLossySubstitutionKey = @"NSStringEncodingDetectionLossySubstitutionKey";
NSString *const NSStringEncodingDetectionLikelyLanguageKey = @"NSStringEncodingDetectionLikelyLanguageKey";
@implementation NSString (EncodingDetection)
+ (NSStringEncoding)stringEncodingForData:(NSData *)data encodingOptions:(NSDictionary *)options convertedString:(NSString **)string usedLossyConversion:(BOOL *)lossy {
  const uint8_t *b = data.bytes; NSUInteger n = data.length;
  NSMutableArray<NSNumber *> *tries = [NSMutableArray array];
  // A byte-order mark says it. Then what the caller expects, then UTF-8, which other text hardly ever is by chance.
  if (n >= 4 && ((b[0] == 0xff && b[1] == 0xfe && !b[2] && !b[3]) || (!b[0] && !b[1] && b[2] == 0xfe && b[3] == 0xff))) [tries addObject:@(NSUTF32StringEncoding)];
  else if (n >= 2 && ((b[0] == 0xff && b[1] == 0xfe) || (b[0] == 0xfe && b[1] == 0xff))) [tries addObject:@(NSUnicodeStringEncoding)];
  else if (n >= 3 && b[0] == 0xef && b[1] == 0xbb && b[2] == 0xbf) [tries addObject:@(NSUTF8StringEncoding)];
  [tries addObjectsFromArray:options[NSStringEncodingDetectionSuggestedEncodingsKey] ?: @[]];
  if (![options[NSStringEncodingDetectionUseOnlySuggestedEncodingsKey] boolValue]) {
    NSUInteger even = 0, odd = 0;  // zeros of UTF-16 without a mark
    for (NSUInteger i = 0; i < n && i < 4096; i++) if (!b[i]) { if (i % 2) odd++; else even++; }
    NSUInteger seen = MIN(n, 4096) / 2;
    if (n % 2 == 0 && odd * 3 > seen && even * 10 < seen) [tries addObject:@(NSUTF16LittleEndianStringEncoding)];
    if (n % 2 == 0 && even * 3 > seen && odd * 10 < seen) [tries addObject:@(NSUTF16BigEndianStringEncoding)];
    [tries addObjectsFromArray:@[@(NSUTF8StringEncoding), @(NSWindowsCP1252StringEncoding), @(NSISOLatin1StringEncoding)]];
  }
  NSArray *not = options[NSStringEncodingDetectionDisallowedEncodingsKey];
  for (NSNumber *e in tries) {
    if ([not containsObject:e]) continue;
    NSString *made = [[NSString alloc] initWithData:data encoding:e.unsignedIntegerValue];
    if (!made) continue;
    if (string) *string = made;
    if (lossy) *lossy = NO;
    return e.unsignedIntegerValue;
  }
  if (lossy) *lossy = NO;
  return 0;
}
@end
