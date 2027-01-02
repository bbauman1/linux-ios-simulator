#include <unistd.h>
#include <fcntl.h>
#include <sys/stat.h>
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
/// NSDictionary and NSSet copy their keys. iOS never copies those of a Swift dictionary that is passed on, so there any Swift object can be a key, such as a key path. Here it is its own copy.
static id SIMSameObject(id self, SEL _cmd, NSZone *z) __attribute__((ns_returns_retained)) { return self; }
__attribute__((constructor)) static void SIMLetSwiftObjectsBeKeys(void) { class_addMethod(objc_getClass("_TtCs12_SwiftObject"), @selector(copyWithZone:), (IMP)SIMSameObject, "@@:^v"); }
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
NSString *const NSURLErrorBackgroundTaskCancelledReasonKey = @"NSURLErrorBackgroundTaskCancelledReasonKey";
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
// GNUstep only reads what an app expects to send and to receive.
static void SIMExpect(id task, const char *name, int64_t count) { Ivar v = class_getInstanceVariable(NSURLSessionTask.class, name); if (v) __atomic_store_n((int64_t *)((char *)(__bridge void *)task + ivar_getOffset(v)), count, __ATOMIC_SEQ_CST); }
@implementation NSURLSessionTask (SIMExpected)
- (void)setCountOfBytesClientExpectsToSend:(int64_t)count { SIMExpect(self, "_countOfBytesClientExpectsToSend", count); }
- (void)setCountOfBytesClientExpectsToReceive:(int64_t)count { SIMExpect(self, "_countOfBytesClientExpectsToReceive", count); }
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
@end

static NSError *Unreadable(NSString *why) {
  return [NSError errorWithDomain:NSCocoaErrorDomain code:4864 userInfo:@{NSLocalizedDescriptionKey: why ?: @"The data couldn’t be read because it isn’t in the correct format."}];
}
NSString *const NSKeyedArchiveRootObjectKey = @"root";
NSString *const NSLocalizedFailureErrorKey = @"NSLocalizedFailure";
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
// Sent to the calendar of autoupdatingCurrentCalendar after every change of user defaults. GNUstep's version closes its ICU calendar twice,
// and takes the time zone and calendar from defaults that iOS doesn't have. The region and time zone don't change while an app runs here.
- (void)sim_defaultsDidChange:(NSNotification *)note {}
@end
/// A category doesn't replace methods of a class that is in use, and UIKit can have used this one before.
__attribute__((constructor)) static void KeepCalendars(void) {
  Method ours = class_getInstanceMethod(NSCalendar.class, @selector(sim_defaultsDidChange:));
  class_replaceMethod(NSCalendar.class, sel_registerName("_defaultsDidChange:"), method_getImplementation(ours), method_getTypeEncoding(ours));
}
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
@interface NSURLSessionTask (AppleNames)
@end
@implementation NSURLSessionTask (AppleNames)
- (void)setCountOfBytesClientExpectsToSend:(int64_t)count { _countOfBytesClientExpectsToSend = count; }
- (void)setCountOfBytesClientExpectsToReceive:(int64_t)count { _countOfBytesClientExpectsToReceive = count; }
@end

@implementation NSObject (AppleDebugDescription)
- (NSString *)debugDescription { return [self description]; }
@end
@implementation NSObject (NSErrorRecoveryAttempting)
- (BOOL)attemptRecoveryFromError:(NSError *)error optionIndex:(NSUInteger)recoveryOptionIndex { return NO; }
- (void)attemptRecoveryFromError:(NSError *)error optionIndex:(NSUInteger)recoveryOptionIndex delegate:(id)delegate didRecoverSelector:(SEL)didRecoverSelector contextInfo:(void *)contextInfo {}
@end

// GNUstep writes large and small numbers as 9.2E18, and takes whole numbers out of a double, which has too few digits.
static NSString *WrittenOut(NSString *text) {
  NSRange e = [text rangeOfString:@"E"];
  if (e.location == NSNotFound) return text;
  NSInteger power = [[text substringFromIndex:e.location + 1] integerValue];
  NSString *number = [text substringToIndex:e.location], *sign = @"", *point = @".";
  if ([number hasPrefix:@"-"]) { sign = @"-"; number = [number substringFromIndex:1]; }
  NSRange mark = [number rangeOfCharacterFromSet:[[NSCharacterSet decimalDigitCharacterSet] invertedSet]];
  NSInteger whole = number.length;
  if (mark.location != NSNotFound) { whole = mark.location; point = [number substringWithRange:mark]; number = [number stringByReplacingCharactersInRange:mark withString:@""]; }
  whole += power;
  if (whole <= 0) return [NSString stringWithFormat:@"%@0%@%@%@", sign, point, [@"" stringByPaddingToLength:-whole withString:@"0" startingAtIndex:0], number];
  if (whole >= (NSInteger)number.length) return [sign stringByAppendingString:[number stringByPaddingToLength:whole withString:@"0" startingAtIndex:0]];
  return [NSString stringWithFormat:@"%@%@%@%@", sign, [number substringToIndex:whole], point, [number substringFromIndex:whole]];
}
@implementation NSDecimalNumber (AppleNames)
- (NSString *)descriptionWithLocale:(id)locale { NSDecimal d = [self decimalValue]; return WrittenOut(NSDecimalString(&d, locale)); }
- (NSString *)description { return [self descriptionWithLocale:nil]; }
- (NSString *)stringValue { return [self descriptionWithLocale:nil]; }
- (long long)longLongValue { return strtoll([self stringValue].UTF8String, NULL, 10); }
- (unsigned long long)unsignedLongLongValue { return strtoull([self stringValue].UTF8String, NULL, 10); }
- (NSInteger)integerValue { return [self longLongValue]; }
- (NSUInteger)unsignedIntegerValue { return [self unsignedLongLongValue]; }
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
- (NSExpression *)trueExpression { [NSException raise:NSInvalidArgumentException format:@"%@ isn't a conditional expression", self]; return nil; }
- (NSExpression *)falseExpression { return self.trueExpression; }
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
// GNUstep's own refuses to compare the objects themselves, which is what no key means, and forgets its block when it is turned around.
#define PART(type, name) (*(type *)(void *)((char *)(__bridge void *)self + ivar_getOffset(class_getInstanceVariable([NSSortDescriptor class], name))))
@implementation NSSortDescriptor (SIMWhole)
- (instancetype)initWithKey:(NSString *)key ascending:(BOOL)ascending selector:(SEL)selector {
  if ((self = [super init])) { PART(NSString *__strong, "_key") = [(key ?: @"self") copy]; PART(BOOL, "_ascending") = ascending; PART(SEL, "_selector") = selector ?: @selector(compare:); }
  return self;
}
- (instancetype)initWithKey:(NSString *)key ascending:(BOOL)ascending comparator:(NSComparator)comparator {
  if ((self = [super init])) { PART(NSString *__strong, "_key") = [(key ?: @"self") copy]; PART(BOOL, "_ascending") = ascending; PART(__strong NSComparator, "_comparator") = [comparator copy]; }
  return self;
}
- (id)reversedSortDescriptor {
  NSComparator block = PART(__strong NSComparator, "_comparator");
  if (!block) return [[NSSortDescriptor alloc] initWithKey:self.key ascending:!self.ascending selector:self.selector];
  return [[NSSortDescriptor alloc] initWithKey:self.key ascending:!self.ascending comparator:block];
}
@end
#undef PART
@implementation NSString (SIMBytes)
- (BOOL)getBytes:(void *)buffer maxLength:(NSUInteger)size usedLength:(NSUInteger *)used encoding:(NSStringEncoding)encoding options:(NSStringEncodingConversionOptions)options range:(NSRange)range remainingRange:(NSRangePointer)left {
  NSUInteger i = range.location, end = NSMaxRange(range), n = 0;
  if (end > self.length) [NSException raise:NSRangeException format:@"%s: the range is past the end", __func__];
  while (i < end) @autoreleasepool {
    // Many at once, and single characters where that is too much or something can't be said in the encoding
    NSUInteger step = MIN(end - i, (NSUInteger)256); NSData *data = nil;
    for (;;) {
      NSUInteger count = step; unichar last = [self characterAtIndex:i + count - 1];
      if (last >= 0xD800 && last < 0xDC00 && i + count < end) count++;
      data = [[self substringWithRange:NSMakeRange(i, count)] dataUsingEncoding:encoding allowLossyConversion:(options & NSStringEncodingConversionAllowLossy) != 0];
      if (data && (!buffer || n + data.length <= size)) { step = count; break; }
      data = nil;
      if (step == 1) break;
      step /= 2;
    }
    if (!data) break;
    if (buffer) [data getBytes:(char *)buffer + n length:data.length];
    n += data.length; i += step;
  }
  if (used) *used = n;
  if (left) *left = NSMakeRange(i, end - i);
  return i > range.location || !range.length;
}
@end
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
  // Nothing fits as a whole. The first choice with a stand-in for what it can't read, if the caller takes that.
  NSNumber *allowed = options[NSStringEncodingDetectionAllowLossyKey]; NSUInteger first = [tries.firstObject unsignedIntegerValue];
  if (n && first == NSUTF8StringEncoding && ![not containsObject:tries.firstObject] && (!allowed || allowed.boolValue)) {
    NSString *instead = options[NSStringEncodingDetectionLossySubstitutionKey] ?: @"\uFFFD"; NSMutableString *made = [NSMutableString string];
    for (NSUInteger i = 0; i < n;) {
      NSUInteger size = b[i] < 0x80 ? 1 : b[i] >= 0xf0 ? 4 : b[i] >= 0xe0 ? 3 : 2;
      NSString *one = i + size <= n ? [[NSString alloc] initWithBytes:b + i length:size encoding:NSUTF8StringEncoding] : nil;
      [made appendString:one ?: instead]; i += one ? size : 1;
    }
    if (string) *string = made;
    if (lossy) *lossy = YES;
    return first;
  }
  if (lossy) *lossy = NO;
  return 0;
}
@end

@implementation NSOrderedCollectionDifference
- (instancetype)initWithSimChanges:(id)changes any:(BOOL)any { if ((self = [super init])) { _simChanges = changes; _hasChanges = any; } return self; }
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
// An app and its widgets share the settings of a group. GNUstep gives each program a file of its own in the suite's folder, so the newest
// file is copied to this program's. It keeps its date: that way it is never newer than what the other program writes meanwhile.
static void SIMReadGroup(NSUserDefaults *suite, NSString *name) {
  NSString *app = NSBundle.mainBundle.bundleIdentifier; if (!app || ![name hasPrefix:@"group."]) return;
  NSString *folder = [NSHomeDirectory() stringByAppendingFormat:@"/GNUstep/Defaults/Suites/%@", [name stringByReplacingOccurrencesOfString:@"/" withString:@"_"]];
  NSString *own = [folder stringByAppendingFormat:@"/%@.plist", app], *newest = own;
  struct stat at; struct timespec last = stat(own.fileSystemRepresentation, &at) ? (struct timespec){0} : at.st_mtim;
  for (NSString *file in [NSFileManager.defaultManager contentsOfDirectoryAtPath:folder error:NULL]) {
    NSString *path = [folder stringByAppendingPathComponent:file];
    if (![file hasSuffix:@".plist"] || stat(path.fileSystemRepresentation, &at)) continue;
    if (at.st_mtim.tv_sec > last.tv_sec || (at.st_mtim.tv_sec == last.tv_sec && at.st_mtim.tv_nsec > last.tv_nsec)) { last = at.st_mtim; newest = path; }
  }
  NSData *values = newest == own ? nil : [NSData dataWithContentsOfFile:newest];
  if (!values || ![values writeToFile:own atomically:YES]) return;
  utimensat(AT_FDCWD, own.fileSystemRepresentation, (struct timespec[]){last, last}, 0);
  Ivar read = class_getInstanceVariable(NSUserDefaults.class, "_lastSync"); if (read) object_setIvar(suite, read, nil);  // or GNUstep may find the file too old to read
}
@implementation NSUserDefaults (SIMSuites)
- (instancetype)initSIMSuite:(NSString *)name {
  self = [self initSIMSuite:name];  // GNUstep's, once they have changed places
  NSString *app = NSBundle.mainBundle.bundleIdentifier;
  if (!self || !name) return self;
  if (app && ![self.searchList containsObject:app]) { SIMCollecting++; self.searchList = @[NSArgumentDomain, app, NSGlobalDomain, NSRegistrationDomain]; SIMCollecting--; }
  SIMReadGroup(self, name); SIMCollecting++; [self synchronize]; SIMCollecting--;  // GNUstep's suites only read their file at the first of these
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

// Apps no longer call synchronize, and GNUstep only writes every 30 seconds. So what changed is saved here a moment later, and before the app ends.
static NSMutableSet<NSUserDefaults *> *SIMChangedDefaults;
static _Thread_local BOOL SIMSavesDefaults;
/// Saves everything, and reads what other programs saved for the suites that are in use. FoundationAdditions has both names for stock Swift.
void _saveDefaults(void) {
  NSMutableSet *all; NSDictionary<NSString *, NSUserDefaults *> *suites;
  @synchronized (SIMChangedDefaults) { all = [SIMChangedDefaults mutableCopy]; [SIMChangedDefaults removeAllObjects]; }
  @synchronized (NSUserDefaults.class) { suites = [SIMSuites copy]; }
  BOOL was = SIMSavesDefaults; SIMSavesDefaults = YES;
  [NSUserDefaults.standardUserDefaults synchronize]; [all removeObject:NSUserDefaults.standardUserDefaults];
  for (NSString *name in suites) { SIMReadGroup(suites[name], name); [suites[name] synchronize]; [all removeObject:suites[name]]; }
  for (NSUserDefaults *each in all) [each synchronize];
  SIMSavesDefaults = was;
}
void sim_save_defaults(void) { _saveDefaults(); }
__attribute__((constructor)) static void SIMSaveChangedDefaults(void) {
  SIMChangedDefaults = [NSMutableSet new];
  dispatch_queue_t queue = dispatch_queue_create("sim.defaults", DISPATCH_QUEUE_SERIAL);
  [NSNotificationCenter.defaultCenter addObserverForName:NSUserDefaultsDidChangeNotification object:nil queue:nil usingBlock:^(NSNotification *n) {
    if (SIMSavesDefaults || ![n.object isKindOfClass:NSUserDefaults.class]) return;
    BOOL first;
    @synchronized (SIMChangedDefaults) { first = !SIMChangedDefaults.count; [SIMChangedDefaults addObject:n.object]; }
    if (first) dispatch_after(dispatch_time(DISPATCH_TIME_NOW, NSEC_PER_SEC / 10), queue, ^{ sim_save_defaults(); });
  }];
  atexit(sim_save_defaults);
}
// Run loops ask a port for files to watch. This one has a pipe that nobody writes to.
@implementation NSMachPort { int _ends[2]; BOOL _gone; }
+ (NSPort *)port { return [self new]; }
- (instancetype)init { if ((self = [super init]) && pipe(_ends)) { _ends[0] = _ends[1] = -1; } return self; }
- (void)getFds:(NSInteger *)fds count:(NSInteger *)count { if (_gone || _ends[0] < 0 || *count < 1) { *count = 0; return; } fds[0] = _ends[0]; *count = 1; }
- (void)receivedEvent:(void *)data type:(RunLoopEventType)type extra:(void *)extra forMode:(NSString *)mode {}
- (BOOL)isValid { return !_gone; }
- (void)invalidate { if (_gone) return; _gone = YES; [NSNotificationCenter.defaultCenter postNotificationName:NSPortDidBecomeInvalidNotification object:self]; }
- (void)dealloc { if (_ends[0] >= 0) { close(_ends[0]); close(_ends[1]); } }
@end

// A run loop keeps its ports alive, as on Apple's systems. GNUstep's only points at them.
@implementation NSRunLoop (SIMPorts)
static const char PortsKey;
- (void)addPort:(NSPort *)port forMode:(NSString *)mode {
  if (!port || !mode) return;
  @synchronized(self) {
    NSMutableArray *kept = objc_getAssociatedObject(self, &PortsKey);
    if (!kept) objc_setAssociatedObject(self, &PortsKey, kept = [NSMutableArray new], OBJC_ASSOCIATION_RETAIN);
    [kept addObject:@[port, mode]];
  }
  [self addEvent:(__bridge void *)port type:ET_RPORT watcher:(id<RunLoopEvents>)port forMode:mode];
}
- (void)removePort:(NSPort *)port forMode:(NSString *)mode {
  if (!port || !mode) return;
  [self removeEvent:(__bridge void *)port type:ET_RPORT forMode:mode all:NO];
  @synchronized(self) {
    NSMutableArray *kept = objc_getAssociatedObject(self, &PortsKey);
    NSUInteger i = [kept indexOfObjectPassingTest:^BOOL(NSArray *k, NSUInteger i, BOOL *stop) { return k[0] == port && [k[1] isEqual:mode]; }];
    if (kept && i != NSNotFound) [kept removeObjectAtIndex:i];
  }
}
@end
