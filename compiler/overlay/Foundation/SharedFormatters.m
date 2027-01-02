// Apps keep one date formatter, number formatter or calendar for the whole program and use it from several threads at once, as Apple allows since iOS 7.
// GNUstep's classes hold an ICU object that changes while it works, so two threads in it at once crash. Here each call that reaches it waits for its turn.
#import <Foundation/Foundation.h>
#import <objc/runtime.h>
#include <pthread.h>

// A lock for each object would have to live in it. Shared ones do as well: inside these calls nothing waits for another thread, and formatters use calendars only
// through the same lock order, because there is one lock per kind: date formatters, then number formatters, then calendars.
static pthread_mutex_t locks[3];
static void letGo(pthread_mutex_t **held) { pthread_mutex_unlock(*held); }
#define TURN pthread_mutex_t *held __attribute__((cleanup(letGo), unused)) = lock; pthread_mutex_lock(held)

typedef void *Any;  // Objects pass through as they are, so that it stays with the method who owns them
static void guard(Class type, NSString *names, IMP (^made)(SEL, IMP)) {
  for (NSString *name in [names componentsSeparatedByString:@" "]) {
    SEL s = NSSelectorFromString(name);
    Method m = class_getInstanceMethod(type, s);
    if (m && m != class_getInstanceMethod(class_getSuperclass(type), s)) method_setImplementation(m, made(s, method_getImplementation(m)));
  }
}
#define GUARD(TYPE, LOCK, RET, TAKES, GIVES, TYPES, NAMES) { pthread_mutex_t *lock = &locks[LOCK]; \
  guard(NSClassFromString(TYPE), NAMES, ^IMP(SEL s, IMP before) { RET (*call) TYPES = (void *)before; \
    return imp_implementationWithBlock([^RET TAKES { TURN; return call GIVES; } copy]); }); }
#define GETS(TYPE, LOCK, RET, NAMES) GUARD(TYPE, LOCK, RET, (Any o), (o, s), (Any, SEL), NAMES)
#define ASKS(TYPE, LOCK, RET, A, NAMES) GUARD(TYPE, LOCK, RET, (Any o, A a), (o, s, a), (Any, SEL, A), NAMES)

__attribute__((constructor)) static void takeTurns(void) {
  pthread_mutexattr_t again; pthread_mutexattr_init(&again); pthread_mutexattr_settype(&again, PTHREAD_MUTEX_RECURSIVE);
  for (int i = 0; i < 3; i++) pthread_mutex_init(&locks[i], &again);

  NSString *dates = @"NSDateFormatter", *numbers = @"NSNumberFormatter", *calendars = @"NSCalendar";
  ASKS(dates, 0, Any, Any, @"dateFromString: stringFromDate: stringForObjectValue: copyWithZone:")
  GUARD(dates, 0, BOOL, (Any o, Any *value, Any text, Any problem), (o, s, value, text, problem), (Any, SEL, Any *, Any, Any), @"getObjectValue:forString:errorDescription:")
  GUARD(dates, 0, BOOL, (Any o, Any *value, Any text, Any range, Any problem), (o, s, value, text, range, problem), (Any, SEL, Any *, Any, Any, Any), @"getObjectValue:forString:range:error:")
  ASKS(dates, 0, void, Any, @"setDateFormat: setCalendar: setLocale: setTimeZone: setTwoDigitStartDate: setAMSymbol: setPMSymbol: setWeekdaySymbols: setShortWeekdaySymbols: setMonthSymbols: setShortMonthSymbols: setEraSymbols: setLongEraSymbols: setQuarterSymbols: setShortQuarterSymbols: setStandaloneQuarterSymbols: setShortStandaloneQuarterSymbols: setShortStandaloneMonthSymbols: setStandaloneMonthSymbols: setVeryShortMonthSymbols: setVeryShortStandaloneMonthSymbols: setShortStandaloneWeekdaySymbols: setStandaloneWeekdaySymbols: setVeryShortWeekdaySymbols: setVeryShortStandaloneWeekdaySymbols:")
  GETS(dates, 0, Any, @"dateFormat twoDigitStartDate AMSymbol PMSymbol weekdaySymbols shortWeekdaySymbols monthSymbols shortMonthSymbols eraSymbols longEraSymbols quarterSymbols shortQuarterSymbols standaloneQuarterSymbols shortStandaloneQuarterSymbols shortStandaloneMonthSymbols standaloneMonthSymbols veryShortMonthSymbols veryShortStandaloneMonthSymbols shortStandaloneWeekdaySymbols standaloneWeekdaySymbols veryShortWeekdaySymbols veryShortStandaloneWeekdaySymbols")
  GETS(dates, 0, BOOL, @"isLenient")
  ASKS(dates, 0, void, BOOL, @"setLenient:")
  ASKS(dates, 0, void, NSDateFormatterStyle, @"setDateStyle: setTimeStyle:")

  ASKS(numbers, 1, Any, Any, @"stringFromNumber: numberFromString: stringForObjectValue: copyWithZone:")
  GUARD(numbers, 1, BOOL, (Any o, Any *value, Any text, Any problem), (o, s, value, text, problem), (Any, SEL, Any *, Any, Any), @"getObjectValue:forString:errorDescription:")
  GUARD(numbers, 1, BOOL, (Any o, Any *value, Any text, Any range, Any problem), (o, s, value, text, range, problem), (Any, SEL, Any *, Any, Any, Any), @"getObjectValue:forString:range:error:")

  GUARD(calendars, 2, Any, (Any o, NSUInteger units, Any date), (o, s, units, date), (Any, SEL, NSUInteger, Any), @"components:fromDate:")
  GUARD(calendars, 2, Any, (Any o, NSUInteger units, Any from, Any to, NSUInteger how), (o, s, units, from, to, how), (Any, SEL, NSUInteger, Any, Any, NSUInteger), @"components:fromDate:toDate:options:")
  GUARD(calendars, 2, Any, (Any o, Any parts, Any date, NSUInteger how), (o, s, parts, date, how), (Any, SEL, Any, Any, NSUInteger), @"dateByAddingComponents:toDate:options:")
  ASKS(calendars, 2, Any, Any, @"dateFromComponents: copyWithZone:")
  ASKS(calendars, 2, void, Any, @"setLocale: setTimeZone:")
  ASKS(calendars, 2, void, NSUInteger, @"setFirstWeekday: setMinimumDaysInFirstWeek:")
  ASKS(calendars, 2, NSRange, NSUInteger, @"maximumRangeOfUnit: minimumRangeOfUnit: minimumRangeofUnit:")
  GUARD(calendars, 2, NSRange, (Any o, NSUInteger small, NSUInteger large, Any date), (o, s, small, large, date), (Any, SEL, NSUInteger, NSUInteger, Any), @"rangeOfUnit:inUnit:forDate:")
}

// GNUstep's NSISO8601DateFormatter gives its inner formatter a new format at each call, doesn't keep its time zone alive, starts with the local one instead of
// GMT, writes six decimals where Apple writes three, and a T after a date without a time. These methods take its place. They keep nothing between calls.
@implementation NSISO8601DateFormatter (Steady)
static long long dayNumber(long long y, int m, int d) {  // days since 1970, in the Gregorian calendar
  y -= m <= 2; long long era = (y >= 0 ? y : y - 399) / 400; int ofEra = (int)(y - era * 400), ofYear = (153 * (m + (m > 2 ? -3 : 9)) + 2) / 5 + d - 1;
  return era * 146097 + ofEra * 365 + ofEra / 4 - ofEra / 100 + ofYear - 719468;
}
static void dateOf(long long days, long long *y, int *m, int *d) {
  days += 719468; long long era = (days >= 0 ? days : days - 146096) / 146097; int e = (int)(days - era * 146097), ofEra = (e - e / 1460 + e / 36524 - e / 146096) / 365;
  int ofYear = e - (365 * ofEra + ofEra / 4 - ofEra / 100), p = (5 * ofYear + 2) / 153;
  *d = ofYear - (153 * p + 2) / 5 + 1; *m = p < 10 ? p + 3 : p - 9; *y = ofEra + era * 400 + (*m <= 2);
}
static int weekday(long long days) { return (int)(((days + 3) % 7 + 7) % 7); }  // 0 is Monday
static long long firstWeek(long long year) { long long d = dayNumber(year, 1, 4); return d - weekday(d); }  // The week with January 4 is the first.
static BOOL number(const char **at, int least, int most, long long *value) {
  int n = 0; *value = 0;
  while (n < most && **at >= '0' && **at <= '9') { *value = *value * 10 + *(*at)++ - '0'; n++; }
  return n >= least;
}
static BOOL mark(const char **at, char c) { if (**at != c) return NO; (*at)++; return YES; }

- (instancetype)init { if ((self = [super init])) { self.timeZone = nil; self.formatOptions = NSISO8601DateFormatWithInternetDateTime; } return self; }
- (void)setTimeZone:(NSTimeZone *)zone {
  Ivar place = class_getInstanceVariable([NSISO8601DateFormatter class], "_timeZone");
  void **held = (void **)((char *)(__bridge void *)self + ivar_getOffset(place)), *now = (__bridge_retained void *)(zone ?: [NSTimeZone timeZoneForSecondsFromGMT:0]);
  void *before = __atomic_exchange_n(held, now, __ATOMIC_ACQ_REL);
  if (before) (void)(__bridge_transfer id)before;
}
- (id)copyWithZone:(NSZone *)zone { NSISO8601DateFormatter *other = [[self class] new]; other.timeZone = self.timeZone; other.formatOptions = self.formatOptions; return other; }
- (NSString *)stringForObjectValue:(id)value { return [value isKindOfClass:[NSDate class]] ? [self stringFromDate:value] : nil; }

- (NSString *)stringFromDate:(NSDate *)date {
  if (!date) return nil;
  NSISO8601DateFormatOptions o = self.formatOptions; NSTimeZone *zone = self.timeZone;
  long offset = [zone secondsFromGMTForDate:date]; double whole = floor(date.timeIntervalSince1970); int thousandths = (int)floor((date.timeIntervalSince1970 - whole) * 1000 + 1e-4);
  if (thousandths > 999) { thousandths = 0; whole += 1; }
  long long local = (long long)whole + offset, days = (local >= 0 ? local : local - 86399) / 86400, y; int m, d, second = (int)(local - days * 86400);
  dateOf(days, &y, &m, &d);
  char text[96]; int n = 0; BOOL dash = !!(o & NSISO8601DateFormatWithDashSeparatorInDate), any = NO;
#define PUT(...) n += snprintf(text + n, sizeof text - n, __VA_ARGS__)
#define BETWEEN if (any && dash) PUT("-"); any = YES
  BOOL weeks = !!(o & NSISO8601DateFormatWithWeekOfYear); long long weekYear = y;
  if (weeks) { if (days < firstWeek(y)) weekYear--; else if (days >= firstWeek(y + 1)) weekYear++; }
  if (o & NSISO8601DateFormatWithYear) { BETWEEN; PUT("%04lld", weekYear); }
  if (o & NSISO8601DateFormatWithMonth) { BETWEEN; PUT("%02d", m); }
  if (weeks) { BETWEEN; PUT("W%02d", (int)((days - firstWeek(weekYear)) / 7) + 1); }
  if (o & NSISO8601DateFormatWithDay) { BETWEEN; if (weeks) PUT("%02d", weekday(days) + 1); else if (o & NSISO8601DateFormatWithMonth) PUT("%02d", d); else PUT("%03d", (int)(days - dayNumber(y, 1, 1)) + 1); }
  if (o & NSISO8601DateFormatWithTime) {
    if (any) PUT("%s", o & NSISO8601DateFormatWithSpaceBetweenDateAndTime ? " " : "T");
    PUT(o & NSISO8601DateFormatWithColonSeparatorInTime ? "%02d:%02d:%02d" : "%02d%02d%02d", second / 3600, second / 60 % 60, second % 60);
    if (o & NSISO8601DateFormatWithFractionalSeconds) PUT(".%03d", thousandths);
  }
  if (o & NSISO8601DateFormatWithTimeZone) {
    long a = labs(offset);
    if (!offset) PUT("Z");
    else { PUT(o & NSISO8601DateFormatWithColonSeparatorInTimeZone ? "%c%02ld:%02ld" : "%c%02ld%02ld", offset < 0 ? '-' : '+', a / 3600, a / 60 % 60); if (a % 60) PUT(o & NSISO8601DateFormatWithColonSeparatorInTimeZone ? ":%02ld" : "%02ld", a % 60); }
  }
  return [NSString stringWithUTF8String:text];
}

- (NSDate *)dateFromString:(NSString *)string {
  const char *at = string.UTF8String; if (!at) return nil;
  NSISO8601DateFormatOptions o = self.formatOptions; BOOL dash = !!(o & NSISO8601DateFormatWithDashSeparatorInDate), colon = !!(o & NSISO8601DateFormatWithColonSeparatorInTime), any = NO;
  long long y = 2000, m = 1, d = 1, week = 0, hour = 0, minute = 0, second = 0, days; double part = 0;
#define NEXT if (any && dash && !mark(&at, '-')) return nil; any = YES
  if (o & NSISO8601DateFormatWithYear) { NEXT; if (!number(&at, 4, 4, &y)) return nil; }
  if (o & NSISO8601DateFormatWithMonth) { NEXT; if (!number(&at, 1, 2, &m) || m < 1 || m > 12) return nil; }
  if (o & NSISO8601DateFormatWithWeekOfYear) { NEXT; if (!mark(&at, 'W') || !number(&at, 1, 2, &week) || week < 1 || week > 53) return nil; }
  BOOL plain = !!(o & NSISO8601DateFormatWithMonth), day = !!(o & NSISO8601DateFormatWithDay);
  if (day) { NEXT; if (!number(&at, 1, plain || week ? 2 : 3, &d) || d < 1) return nil; }
  if (week) { if (d > 7) return nil; days = firstWeek(y) + (week - 1) * 7 + d - 1; }
  else if (day && !plain) { if (d > 366) return nil; days = dayNumber(y, 1, 1) + d - 1; }
  else { long long length = (m == 12 ? dayNumber(y + 1, 1, 1) : dayNumber(y, (int)m + 1, 1)) - dayNumber(y, (int)m, 1); if (d > length) return nil; days = dayNumber(y, (int)m, (int)d); }
  if (o & NSISO8601DateFormatWithTime) {
    if (any && !mark(&at, o & NSISO8601DateFormatWithSpaceBetweenDateAndTime ? ' ' : 'T')) return nil;
    if (!number(&at, 1, 2, &hour) || (colon && !mark(&at, ':')) || !number(&at, 1, 2, &minute) || (colon && !mark(&at, ':')) || !number(&at, 1, 2, &second)) return nil;
    if (hour > 24 || minute > 59 || second > 60) return nil;
    if (o & NSISO8601DateFormatWithFractionalSeconds) {
      if (!mark(&at, '.') && !mark(&at, ',')) return nil;
      const char *first = at; double unit = 0.1; for (; *at >= '0' && *at <= '9'; at++, unit /= 10) part += (*at - '0') * unit;
      if (at == first) return nil;
    }
  }
  long long local = days * 86400 + hour * 3600 + minute * 60 + second, offset = 0;
  if (o & NSISO8601DateFormatWithTimeZone) {
    if (!mark(&at, 'Z') && !mark(&at, 'z')) {
      int sign = mark(&at, '-') ? -1 : mark(&at, '+') ? 1 : 0; long long h, minutes = 0;
      if (!sign || !number(&at, 2, 2, &h)) return nil;
      if (*at && (mark(&at, ':'), !number(&at, 2, 2, &minutes))) return nil;
      if (h > 23 || minutes > 59) return nil;
      offset = sign * (h * 3600 + minutes * 60);
    }
  } else {
    NSTimeZone *zone = self.timeZone;  // Twice, as the offset can change just there
    offset = [zone secondsFromGMTForDate:[NSDate dateWithTimeIntervalSince1970:local]]; offset = [zone secondsFromGMTForDate:[NSDate dateWithTimeIntervalSince1970:local - offset]];
  }
  return *at ? nil : [NSDate dateWithTimeIntervalSince1970:local - offset + part];
}
@end
