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
// GNUstep's give an empty text until an app sets a number formatter.
static NSNumberFormatter *Numbers(id formatter) {
  NSNumberFormatter *f = objc_getAssociatedObject(formatter, @selector(numberFormatter));
  if (!f) {
    f = [NSNumberFormatter new]; f.numberStyle = NSNumberFormatterDecimalStyle;
    objc_setAssociatedObject(formatter, @selector(numberFormatter), f, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
  }
  return f;
}
static NSString *UnitText(double value, NSString *const names[3], NSFormattingUnitStyle style) {  // short, one, many
  return style != NSFormattingUnitStyleLong ? names[0] : value == 1 ? names[1] : names[2];
}
static NSString *ValueText(id formatter, double value, NSString *unit, NSFormattingUnitStyle style) {
  return [NSString stringWithFormat:style == NSFormattingUnitStyleShort ? @"%@%@" : @"%@ %@", [Numbers(formatter) stringFromNumber:@(value)], unit];
}
#define UNITS(Unit, ...) \
  - (NSNumberFormatter *)numberFormatter { return Numbers(self); } \
  - (void)setNumberFormatter:(NSNumberFormatter *)f { objc_setAssociatedObject(self, @selector(numberFormatter), f, OBJC_ASSOCIATION_RETAIN_NONATOMIC); } \
  - (NSString *)unitStringFromValue:(double)value unit:(Unit)unit { \
    switch (unit) { __VA_ARGS__ } \
    return @""; \
  } \
  - (NSString *)stringFromValue:(double)value unit:(Unit)unit { return ValueText(self, value, [self unitStringFromValue:value unit:unit], self.unitStyle); }
#define U(unit, brief, one, many) case unit: return UnitText(value, (NSString *const[]){brief, one, many}, self.unitStyle);
@implementation NSMassFormatter (AppleNames)
// GNUstep's class isn't a formatter, and Apple's is.
+ (void)load {
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
  if (class_getSuperclass(self) == [NSObject class]) class_setSuperclass(self, [NSFormatter class]);
#pragma clang diagnostic pop
}
UNITS(NSMassFormatterUnit, U(NSMassFormatterUnitGram, @"g", @"gram", @"grams") U(NSMassFormatterUnitKilogram, @"kg", @"kilogram", @"kilograms")
      U(NSMassFormatterUnitOunce, @"oz", @"ounce", @"ounces") U(NSMassFormatterUnitPound, @"lb", @"pound", @"pounds")
      U(NSMassFormatterUnitStone, @"st", @"stone", @"stones"))
// Pounds where people use them
static double LocalMass(NSMassFormatter *f, double kilograms, NSMassFormatterUnit *unit) {
  BOOL metric = [[Numbers(f).locale ?: [NSLocale currentLocale] objectForKey:NSLocaleUsesMetricSystem] boolValue];
  *unit = metric ? NSMassFormatterUnitKilogram : NSMassFormatterUnitPound;
  return metric ? kilograms : kilograms / 0.45359237;
}
- (NSString *)stringFromKilograms:(double)k { NSMassFormatterUnit u; double v = LocalMass(self, k, &u); return [self stringFromValue:v unit:u]; }
- (NSString *)unitStringFromKilograms:(double)k usedUnit:(NSMassFormatterUnit *)used {
  NSMassFormatterUnit u; double v = LocalMass(self, k, &u);
  if (used) *used = u;
  return [self unitStringFromValue:v unit:u];
}
- (NSString *)stringForObjectValue:(id)value { return [value isKindOfClass:[NSNumber class]] ? [self stringFromKilograms:[value doubleValue]] : nil; }
@end
// These two stay in meters and joules.
@implementation NSLengthFormatter (AppleNames)
UNITS(NSLengthFormatterUnit, U(NSLengthFormatterUnitMillimeter, @"mm", @"millimeter", @"millimeters") U(NSLengthFormatterUnitCentimeter, @"cm", @"centimeter", @"centimeters")
      U(NSLengthFormatterUnitMeter, @"m", @"meter", @"meters") U(NSLengthFormatterUnitKilometer, @"km", @"kilometer", @"kilometers")
      U(NSLengthFormatterUnitInch, @"in", @"inch", @"inches") U(NSLengthFormatterUnitFoot, @"ft", @"foot", @"feet")
      U(NSLengthFormatterUnitYard, @"yd", @"yard", @"yards") U(NSLengthFormatterUnitMile, @"mi", @"mile", @"miles"))
- (NSString *)unitStringFromMeters:(double)m usedUnit:(NSLengthFormatterUnit *)used {
  if (used) *used = NSLengthFormatterUnitMeter;
  return [self unitStringFromValue:m unit:NSLengthFormatterUnitMeter];
}
- (NSString *)stringForObjectValue:(id)value { return [value isKindOfClass:[NSNumber class]] ? [self stringFromMeters:[value doubleValue]] : nil; }
@end
@implementation NSEnergyFormatter (AppleNames)
UNITS(NSEnergyFormatterUnit, U(NSEnergyFormatterUnitJoule, @"J", @"joule", @"joules") U(NSEnergyFormatterUnitKilojoule, @"kJ", @"kilojoule", @"kilojoules")
      U(NSEnergyFormatterUnitCalorie, @"cal", @"calorie", @"calories") U(NSEnergyFormatterUnitKilocalorie, @"kcal", @"kilocalorie", @"kilocalories"))
- (NSString *)unitStringFromJoules:(double)j usedUnit:(NSEnergyFormatterUnit *)used {
  if (used) *used = NSEnergyFormatterUnitJoule;
  return [self unitStringFromValue:j unit:NSEnergyFormatterUnitJoule];
}
- (NSString *)stringForObjectValue:(id)value { return [value isKindOfClass:[NSNumber class]] ? [self stringFromJoules:[value doubleValue]] : nil; }
@end
#undef U
#undef UNITS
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
