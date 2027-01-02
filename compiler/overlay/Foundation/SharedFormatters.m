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
