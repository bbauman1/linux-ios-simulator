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
/// GNUstep keeps only the first property that a request gets, and can't take it away again. So they are kept beside the request, and go along with its copies.
static const char kProperties;
static NSDictionary *SIMProperties(id request) { return objc_getAssociatedObject(request, &kProperties); }
static void SIMSetProperties(id request, NSDictionary *all) { objc_setAssociatedObject(request, &kProperties, all, OBJC_ASSOCIATION_COPY); }
static void SIMSwap(Class c, SEL a, SEL b) { method_exchangeImplementations(class_getInstanceMethod(c, a), class_getInstanceMethod(c, b)); }
@implementation NSURLProtocol (AppleNames)
+ (void)load {
  Class meta = object_getClass([NSURLProtocol class]);
  SIMSwap(meta, @selector(propertyForKey:inRequest:), @selector(sim_propertyForKey:inRequest:));
  SIMSwap(meta, @selector(setProperty:forKey:inRequest:), @selector(sim_setProperty:forKey:inRequest:));
  SIMSwap([NSURLRequest class], @selector(copyWithZone:), @selector(sim_copyWithZone:));
  SIMSwap([NSURLRequest class], @selector(mutableCopyWithZone:), @selector(sim_mutableCopyWithZone:));
}
+ (id)sim_propertyForKey:(NSString *)key inRequest:(NSURLRequest *)request { return SIMProperties(request)[key]; }
+ (void)sim_setProperty:(id)value forKey:(NSString *)key inRequest:(NSMutableURLRequest *)request {
  NSMutableDictionary *all = [NSMutableDictionary dictionaryWithDictionary:SIMProperties(request)];
  all[key] = value;
  SIMSetProperties(request, all);
}
+ (void)removePropertyForKey:(NSString *)key inRequest:(NSMutableURLRequest *)request {
  NSMutableDictionary *all = [SIMProperties(request) mutableCopy];
  [all removeObjectForKey:key];
  SIMSetProperties(request, all);
}
@end
@implementation NSURLRequest (SIMProperties)
- (id)sim_copyWithZone:(NSZone *)z __attribute__((ns_returns_retained)) { id c = [self sim_copyWithZone:z]; if (c != self) SIMSetProperties(c, SIMProperties(self)); return c; }
- (id)sim_mutableCopyWithZone:(NSZone *)z __attribute__((ns_returns_retained)) { id c = [self sim_mutableCopyWithZone:z]; SIMSetProperties(c, SIMProperties(self)); return c; }
@end
NSNotificationName const NSUndoManagerDidCloseUndoGroupNotification = @"NSUndoManagerDidCloseUndoGroupNotification";
@implementation NSUndoManager (AppleNames)
+ (void)load { SIMSwap([NSUndoManager class], @selector(endUndoGrouping), @selector(sim_endUndoGrouping)); }
- (void)sim_endUndoGrouping {
  [self sim_endUndoGrouping];
  if (!self.isUndoing && !self.isRedoing) [[NSNotificationCenter defaultCenter] postNotificationName:NSUndoManagerDidCloseUndoGroupNotification object:self];
}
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
@property(readwrite) NSURLSessionTaskMetricsResourceFetchType resourceFetchType;
@property(readwrite) int64_t countOfRequestBodyBytesSent, countOfRequestBodyBytesBeforeEncoding, countOfResponseBodyBytesReceived, countOfResponseBodyBytesAfterDecoding;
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
    one.resourceFetchType = NSURLSessionTaskMetricsResourceFetchTypeNetworkLoad;
    one.countOfRequestBodyBytesSent = one.countOfRequestBodyBytesBeforeEncoding = task.countOfBytesSent;
    one.countOfResponseBodyBytesReceived = one.countOfResponseBodyBytesAfterDecoding = task.countOfBytesReceived;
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

@interface NSURLSession (SIMTasks)
- (NSUInteger)_nextTaskIdentifier;
- (void)_didCreateTask:(NSURLSessionTask *)task;
@end
@interface NSURLSessionTask (SIMTasks)
- (instancetype)initWithSession:(NSURLSession *)session request:(NSURLRequest *)request taskIdentifier:(NSUInteger)identifier;
- (void)_setProperties:(NSUInteger)properties;
@end
@implementation NSURLSession (AppleNames)
- (NSURLSessionStreamTask *)streamTaskWithHostName:(NSString *)hostname port:(NSInteger)port {
  NSURLComponents *at = [NSURLComponents new]; at.scheme = @"stream"; at.host = hostname; at.port = @(port);
  NSURLSessionStreamTask *task = [[NSURLSessionStreamTask alloc] initWithSession:self request:[NSURLRequest requestWithURL:at.URL ?: [NSURL URLWithString:@"stream://nothing"]]
                                                                  taskIdentifier:[self _nextTaskIdentifier]];
  task.delegate = (id)self.delegate; [task _setProperties:1 << 2];  // GSURLSessionUpdatesDelegate
  [self _didCreateTask:task];
  return task;
}
// GNUstep throws for these two. There is never anything to resume from, and Apple's tasks then end with "unsupported URL".
+ (void)load {
  NSURLRequest *(^nowhere)(void) = ^{ return [NSURLRequest requestWithURL:[NSURL URLWithString:@"resume://nothing"]]; };
  method_setImplementation(class_getInstanceMethod(self, @selector(downloadTaskWithResumeData:)),
      imp_implementationWithBlock(^(NSURLSession *me, NSData *data) { return [me downloadTaskWithRequest:nowhere()]; }));
  method_setImplementation(class_getInstanceMethod(self, @selector(downloadTaskWithResumeData:completionHandler:)),
      imp_implementationWithBlock(^(NSURLSession *me, NSData *data, GSNSURLSessionDownloadCompletionHandler done) { return [me downloadTaskWithRequest:nowhere() completionHandler:done]; }));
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
@implementation NSCalendar (AppleSymbols)
static id Symbols(NSCalendar *c, SEL name) {
  NSDateFormatter *f = [NSDateFormatter new];
  f.locale = c.locale ?: [NSLocale currentLocale];
  f.calendar = c;
  return [f valueForKey:NSStringFromSelector(name)];
}
#define S(name) - (NSArray *)name { return Symbols(self, _cmd); }
S(weekdaySymbols) S(shortWeekdaySymbols) S(veryShortWeekdaySymbols) S(standaloneWeekdaySymbols) S(shortStandaloneWeekdaySymbols)
S(veryShortStandaloneWeekdaySymbols) S(monthSymbols) S(shortMonthSymbols) S(veryShortMonthSymbols) S(standaloneMonthSymbols)
S(shortStandaloneMonthSymbols) S(veryShortStandaloneMonthSymbols) S(eraSymbols) S(longEraSymbols) S(quarterSymbols) S(shortQuarterSymbols)
S(standaloneQuarterSymbols) S(shortStandaloneQuarterSymbols)
#undef S
- (NSString *)AMSymbol { return Symbols(self, _cmd); }
- (NSString *)PMSymbol { return Symbols(self, _cmd); }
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

// Apple's formatters for units take a plain number too: metres, joules and kilograms. GNUstep's NSMassFormatter isn't an NSFormatter
// at first, and none of its three has a number formatter unless the app sets one, so they answered nil. The texts are those of Swift's
// Foundation on Linux, in English.
typedef struct { NSInteger unit; const char *brief, *medium, *one, *many; } SIMUnit;
static NSString *unitName(const SIMUnit *units, NSInteger unit, NSFormattingUnitStyle style, BOOL one) {
  for (; units->medium; units++) if (units->unit == unit)
    return @(style == NSFormattingUnitStyleShort ? units->brief : style == NSFormattingUnitStyleLong ? one ? units->one : units->many : units->medium);
  return @"";
}
static NSString *withUnit(NSNumberFormatter *numbers, const SIMUnit *units, double value, NSInteger unit, NSFormattingUnitStyle style) {
  NSString *number = [numbers stringFromNumber:@(value)] ?: @"";
  return [NSString stringWithFormat:style == NSFormattingUnitStyleShort ? @"%@%@" : @"%@ %@", number, unitName(units, unit, style, value == 1)];
}
static NSNumberFormatter *unitNumbers(void) {
  NSNumberFormatter *numbers = [[NSNumberFormatter alloc] init];
  numbers.numberStyle = NSNumberFormatterDecimalStyle;
  return numbers;
}
static const SIMUnit lengths[] = {
  {NSLengthFormatterUnitMillimeter, "mm", "mm", "millimeter", "millimeters"}, {NSLengthFormatterUnitCentimeter, "cm", "cm", "centimeter", "centimeters"},
  {NSLengthFormatterUnitMeter, "m", "m", "meter", "meters"}, {NSLengthFormatterUnitKilometer, "km", "km", "kilometer", "kilometers"},
  {NSLengthFormatterUnitInch, "\u2033", "in", "inch", "inches"}, {NSLengthFormatterUnitFoot, "\u2032", "ft", "foot", "feet"},
  {NSLengthFormatterUnitYard, "yd", "yd", "yard", "yards"}, {NSLengthFormatterUnitMile, "mi", "mi", "mile", "miles"}, {0}};
static const SIMUnit energies[] = {
  {NSEnergyFormatterUnitJoule, "J", "J", "joule", "joules"}, {NSEnergyFormatterUnitKilojoule, "kJ", "kJ", "kilojoule", "kilojoules"},
  {NSEnergyFormatterUnitCalorie, "cal", "cal", "calorie", "calories"}, {NSEnergyFormatterUnitKilocalorie, "kcal", "kcal", "kilocalorie", "kilocalories"}, {0}};
static const SIMUnit masses[] = {
  {NSMassFormatterUnitGram, "g", "g", "gram", "grams"}, {NSMassFormatterUnitKilogram, "kg", "kg", "kilogram", "kilograms"},
  {NSMassFormatterUnitOunce, "oz", "oz", "ounce", "ounces"}, {NSMassFormatterUnitPound, "#", "lb", "pound", "pounds"},
  {NSMassFormatterUnitStone, "st", "st", "stone", "stones"}, {0}};

#define UNITS(Kind, units, fromBase, unitFromBase, choose) \
- (NSNumberFormatter *)numberFormatter { \
  if (!_numberFormatter) self.numberFormatter = unitNumbers(); \
  return _numberFormatter; \
} \
- (NSString *)unitStringFromValue:(double)value unit:(Kind##Unit)unit { return unitName(units, unit, self.unitStyle, value == 1); } \
- (NSString *)fromBase:(double)value { \
  Kind##Unit unit; \
  choose \
  return [self stringFromValue:value unit:unit]; \
} \
- (NSString *)unitFromBase:(double)value usedUnit:(Kind##Unit *)used { \
  Kind##Unit unit; \
  choose \
  if (used) *used = unit; \
  return [self unitStringFromValue:value unit:unit]; \
} \
- (NSString *)stringForObjectValue:(id)value { return [value isKindOfClass:[NSNumber class]] ? [self fromBase:[value doubleValue]] : nil; }

@implementation NSLengthFormatter (AppleNames)
UNITS(NSLengthFormatter, lengths, stringFromMeters, unitStringFromMeters,
  if (self.isForPersonHeightUse) { unit = NSLengthFormatterUnitCentimeter; value *= 100; }
  else if (value > 1000 || value < 0) { unit = NSLengthFormatterUnitKilometer; value /= 1000; }
  else if (value > 1) unit = NSLengthFormatterUnitMeter;
  else if (value > 0.01) { unit = NSLengthFormatterUnitCentimeter; value *= 100; }
  else { unit = NSLengthFormatterUnitMillimeter; value *= 1000; })
- (NSString *)stringFromValue:(double)value unit:(NSLengthFormatterUnit)unit { return withUnit(self.numberFormatter, lengths, value, unit, self.unitStyle); }
@end
@implementation NSEnergyFormatter (AppleNames)
UNITS(NSEnergyFormatter, energies, stringFromJoules, unitStringFromJoules,
  if (value > 1000 || value <= 0) { unit = NSEnergyFormatterUnitKilojoule; value /= 1000; }
  else unit = NSEnergyFormatterUnitJoule;)
- (NSString *)stringFromValue:(double)value unit:(NSEnergyFormatterUnit)unit { return withUnit(self.numberFormatter, energies, value, unit, self.unitStyle); }
@end
@implementation NSMassFormatter (AppleNames)
+ (void)load { class_setSuperclass(self, [NSFormatter class]); }
UNITS(NSMassFormatter, masses, stringFromKilograms, unitStringFromKilograms,
  if (value > 1 || value <= 0) unit = NSMassFormatterUnitKilogram;
  else { unit = NSMassFormatterUnitGram; value *= 1000; })
// Stones come with the pounds that are left.
- (NSString *)stringFromValue:(double)value unit:(NSMassFormatterUnit)unit {
  double whole = trunc(value), pounds = fabs(value - whole) * 14;
  if (unit != NSMassFormatterUnitStone || pounds == 0) return withUnit(self.numberFormatter, masses, value, unit, self.unitStyle);
  return [NSString stringWithFormat:self.unitStyle == NSFormattingUnitStyleShort ? @"%@ %@" : @"%@, %@", withUnit(self.numberFormatter, masses, whole, unit, self.unitStyle),
                                    withUnit(self.numberFormatter, masses, pounds, NSMassFormatterUnitPound, self.unitStyle)];
}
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

#pragma mark Texts of errors

// What errors say on iOS, from frameworks/Sources/FoundationAdditions/ErrorTexts.swift. GNUstep says "NSCocoaErrorDomain 260".
extern NSString *SIMErrorText(NSError *error, int kind);
@implementation NSError (SIMTexts)
- (NSString *)sim_localizedDescription { return SIMErrorText(self, 0); }
- (NSString *)sim_localizedFailureReason { return SIMErrorText(self, 1); }
- (NSString *)sim_localizedRecoverySuggestion { return SIMErrorText(self, 2); }
- (NSString *)sim_description { return SIMErrorText(self, 3); }
@end

#pragma mark Languages of a bundle

// GNUstep compares whole names, so "en-US" doesn't find en.lproj. The rule is in FoundationAdditions/Localization.swift.
extern NSArray *SIMBundleLanguages(NSBundle *bundle);
extern NSArray *SIMMatchingLanguages(NSArray *available, NSArray *wanted);
@implementation NSBundle (SIMLanguages)
- (NSArray *)sim_preferredLocalizations { return SIMBundleLanguages(self); }
+ (NSArray *)sim_preferredLocalizationsFromArray:(NSArray *)all { return all ? SIMMatchingLanguages(all, nil) : @[]; }
+ (NSArray *)sim_preferredLocalizationsFromArray:(NSArray *)all forPreferences:(NSArray *)wanted { return all ? SIMMatchingLanguages(all, wanted) : @[]; }
@end

/// UIKit uses these classes before this library is loaded. A category doesn't replace methods of a class that is in use.
__attribute__((constructor)) static void TakeOver(void) {
  SEL texts[] = {@selector(localizedDescription), @selector(localizedFailureReason), @selector(localizedRecoverySuggestion), @selector(description)};
  SEL bundles[] = {@selector(preferredLocalizations)}, lists[] = {@selector(preferredLocalizationsFromArray:), @selector(preferredLocalizationsFromArray:forPreferences:)};
  struct { Class in; SEL *names; int count; } all[] = {{NSError.class, texts, 4}, {NSBundle.class, bundles, 1}, {object_getClass(NSBundle.class), lists, 2}};
  for (int i = 0; i < 3; i++) for (int k = 0; k < all[i].count; k++) {
    Method ours = class_getInstanceMethod(all[i].in, sel_registerName([@"sim_" stringByAppendingString:NSStringFromSelector(all[i].names[k])].UTF8String));
    class_replaceMethod(all[i].in, all[i].names[k], method_getImplementation(ours), method_getTypeEncoding(ours));
  }
}

#pragma mark Property lists that say why they can't be read

extern NSData *SIMReadData(NSURL *url, NSUInteger options, NSError **error);  // in Errors.swift
static id ListAt(NSURL *url, Class kind, NSError **error) {
  NSData *data = SIMReadData(url, 0, error);
  id list = data ? [NSPropertyListSerialization propertyListWithData:data options:NSPropertyListImmutable format:NULL error:error] : nil;
  if (!list || [list isKindOfClass:kind]) return list;
  if (error) *error = [NSError errorWithDomain:NSCocoaErrorDomain code:3840 userInfo:@{NSURLErrorKey: url}];
  return nil;
}
static BOOL WriteList(id list, NSURL *url, NSError **error) {
  NSData *data = [NSPropertyListSerialization dataWithPropertyList:list format:NSPropertyListXMLFormat_v1_0 options:0 error:error];
  return data && [data writeToURL:url options:NSDataWritingAtomic error:error];
}
@implementation NSDictionary (SIMListErrors)
+ (instancetype)dictionaryWithContentsOfURL:(NSURL *)url error:(NSError **)error { return [[self alloc] initWithContentsOfURL:url error:error]; }
- (instancetype)initWithContentsOfURL:(NSURL *)url error:(NSError **)error { NSDictionary *list = ListAt(url, NSDictionary.class, error); return list ? [self initWithDictionary:list] : nil; }
- (BOOL)writeToURL:(NSURL *)url error:(NSError **)error { return WriteList(self, url, error); }
@end
@implementation NSArray (SIMListErrors)
+ (instancetype)arrayWithContentsOfURL:(NSURL *)url error:(NSError **)error { return [[self alloc] initWithContentsOfURL:url error:error]; }
- (instancetype)initWithContentsOfURL:(NSURL *)url error:(NSError **)error { NSArray *list = ListAt(url, NSArray.class, error); return list ? [self initWithArray:list] : nil; }
- (BOOL)writeToURL:(NSURL *)url error:(NSError **)error { return WriteList(self, url, error); }
@end

// For CFGetTypeID, as CFReadStreamGetTypeID and CFWriteStreamGetTypeID in CFSockets.swift say
@implementation NSInputStream (SIMType)
- (unsigned long)sim_cfTypeID { return 55; }
@end
@implementation NSOutputStream (SIMType)
- (unsigned long)sim_cfTypeID { return 56; }
@end

// A missing behavior means the default one, which keeps every digit. GNUstep would ask nil, and round to whole numbers.
__attribute__((constructor)) static void SIMDefaultBehavior(void) {
  Class c = NSDecimalNumber.class;
  for (NSString *name in @[@"decimalNumberByAdding:withBehavior:", @"decimalNumberBySubtracting:withBehavior:", @"decimalNumberByMultiplyingBy:withBehavior:", @"decimalNumberByDividingBy:withBehavior:"]) {
    SEL s = NSSelectorFromString(name); Method m = class_getInstanceMethod(c, s);
    NSDecimalNumber *(*was)(id, SEL, id, id) = (void *)method_getImplementation(m);
    method_setImplementation(m, imp_implementationWithBlock(^NSDecimalNumber *(NSDecimalNumber *me, id other, id behavior) { return was(me, s, other, behavior ?: NSDecimalNumber.defaultBehavior); }));
  }
  SEL power = @selector(decimalNumberByRaisingToPower:withBehavior:), ten = @selector(decimalNumberByMultiplyingByPowerOf10:withBehavior:), rounded = @selector(decimalNumberByRoundingAccordingToBehavior:);
  Method m = class_getInstanceMethod(c, power); NSDecimalNumber *(*wasPower)(id, SEL, NSUInteger, id) = (void *)method_getImplementation(m);
  method_setImplementation(m, imp_implementationWithBlock(^NSDecimalNumber *(NSDecimalNumber *me, NSUInteger n, id behavior) { return wasPower(me, power, n, behavior ?: NSDecimalNumber.defaultBehavior); }));
  m = class_getInstanceMethod(c, ten); NSDecimalNumber *(*wasTen)(id, SEL, short, id) = (void *)method_getImplementation(m);
  method_setImplementation(m, imp_implementationWithBlock(^NSDecimalNumber *(NSDecimalNumber *me, short n, id behavior) { return wasTen(me, ten, n, behavior ?: NSDecimalNumber.defaultBehavior); }));
  m = class_getInstanceMethod(c, rounded); NSDecimalNumber *(*wasRounded)(id, SEL, id) = (void *)method_getImplementation(m);
  method_setImplementation(m, imp_implementationWithBlock(^NSDecimalNumber *(NSDecimalNumber *me, id behavior) { return wasRounded(me, rounded, behavior ?: NSDecimalNumber.defaultBehavior); }));
}

// Settings with a suite name. GNUstep keeps an app's values under its bundle identifier, but packages up to compiler-3 look for those of
// a suite, and for domains by name, under the name of the program. So values that were saved could not be read, and resetting did nothing.
static NSMutableDictionary<NSString *, NSUserDefaults *> *SIMSuites;
static _Thread_local int SIMCollecting;  // GNUstep asks for domains itself while it sets a search list or collects values
static NSUserDefaults *SIMOwnerOfDomain(NSUserDefaults *me, NSString *name) {
  if (SIMCollecting) return nil;
  NSString *app = NSBundle.mainBundle.bundleIdentifier;
  if (!app || !name || [app isEqual:NSProcessInfo.processInfo.processName] || ![me.searchList containsObject:NSRegistrationDomain]) return nil;  // the last one while GNUstep sets them up
  @synchronized (NSUserDefaults.class) { if (SIMSuites[name]) return SIMSuites[name]; }
  return [name isEqual:app] ? NSUserDefaults.standardUserDefaults : nil;
}
static NSDictionary *SIMOwnValues(NSUserDefaults *of) {
  @synchronized (of) {
    SIMCollecting++;
    NSArray *places = of.searchList; of.searchList = @[NSBundle.mainBundle.bundleIdentifier];
    NSDictionary *values = [of.dictionaryRepresentation copy]; of.searchList = places;
    SIMCollecting--; return values;
  }
}
@implementation NSUserDefaults (SIMSuites)
- (instancetype)initSIMSuite:(NSString *)name {
  self = [self initSIMSuite:name];  // GNUstep's, once they have changed places
  NSString *app = NSBundle.mainBundle.bundleIdentifier;
  if (!self || !name) return self;
  if (app && ![self.searchList containsObject:app]) { SIMCollecting++; self.searchList = @[NSArgumentDomain, app, NSGlobalDomain, NSRegistrationDomain]; SIMCollecting--; }
  SIMCollecting++; [self synchronize]; SIMCollecting--;  // GNUstep's suites only read their file at the first of these
  @synchronized (NSUserDefaults.class) { if (!SIMSuites) SIMSuites = [NSMutableDictionary new]; SIMSuites[name] = self; }
  return self;
}
@end
__attribute__((constructor)) static void SIMSuiteDefaults(void) {
  Class c = NSUserDefaults.class; SEL get = @selector(persistentDomainForName:), set = @selector(setPersistentDomain:forName:), clear = @selector(removePersistentDomainForName:);
  method_exchangeImplementations(class_getInstanceMethod(c, @selector(initWithSuiteName:)), class_getInstanceMethod(c, @selector(initSIMSuite:)));
  Method m = class_getInstanceMethod(c, get); NSDictionary *(*wasGet)(id, SEL, id) = (void *)method_getImplementation(m);
  method_setImplementation(m, imp_implementationWithBlock(^NSDictionary *(NSUserDefaults *me, NSString *name) {
    NSUserDefaults *owner = SIMOwnerOfDomain(me, name); if (!owner) return wasGet(me, get, name);
    NSDictionary *values = SIMOwnValues(owner); return values.count ? values : nil;
  }));
  m = class_getInstanceMethod(c, clear); void (*wasClear)(id, SEL, id) = (void *)method_getImplementation(m);
  method_setImplementation(m, imp_implementationWithBlock(^(NSUserDefaults *me, NSString *name) {
    NSUserDefaults *owner = SIMOwnerOfDomain(me, name); if (!owner) { wasClear(me, clear, name); return; }
    for (NSString *key in SIMOwnValues(owner)) [owner removeObjectForKey:key];
  }));
  m = class_getInstanceMethod(c, set); void (*wasSet)(id, SEL, id, id) = (void *)method_getImplementation(m);
  method_setImplementation(m, imp_implementationWithBlock(^(NSUserDefaults *me, NSDictionary *values, NSString *name) {
    NSUserDefaults *owner = SIMOwnerOfDomain(me, name); if (!owner) { wasSet(me, set, values, name); return; }
    for (NSString *key in SIMOwnValues(owner)) if (!values[key]) [owner removeObjectForKey:key];
    for (NSString *key in values) [owner setObject:values[key] forKey:key];
  }));
}
