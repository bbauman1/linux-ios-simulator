// What CFText.h declares, with Foundation's classes, which stand for Core Foundation's types here.
#import <Foundation/Foundation.h>
#include <CoreFoundation/CoreFoundation.h>
#define RANGE(r) NSMakeRange((r).location, (r).length)
#define S(s) ((NSString *)(s))
#define M(s) ((NSMutableString *)(s))

CFTypeID CFCharacterSetGetTypeID(void) { return CFGetTypeID((CFTypeRef)[NSCharacterSet letterCharacterSet]); }
CFCharacterSetRef CFCharacterSetGetPredefined(CFCharacterSetPredefinedSet kind) {
  NSCharacterSet *set = nil;
  switch (kind) {
    case kCFCharacterSetControl: set = [NSCharacterSet controlCharacterSet]; break;
    case kCFCharacterSetWhitespace: set = [NSCharacterSet whitespaceCharacterSet]; break;
    case kCFCharacterSetWhitespaceAndNewline: set = [NSCharacterSet whitespaceAndNewlineCharacterSet]; break;
    case kCFCharacterSetDecimalDigit: set = [NSCharacterSet decimalDigitCharacterSet]; break;
    case kCFCharacterSetLetter: set = [NSCharacterSet letterCharacterSet]; break;
    case kCFCharacterSetLowercaseLetter: set = [NSCharacterSet lowercaseLetterCharacterSet]; break;
    case kCFCharacterSetUppercaseLetter: set = [NSCharacterSet uppercaseLetterCharacterSet]; break;
    case kCFCharacterSetNonBase: set = [NSCharacterSet nonBaseCharacterSet]; break;
    case kCFCharacterSetDecomposable: set = [NSCharacterSet decomposableCharacterSet]; break;
    case kCFCharacterSetAlphaNumeric: set = [NSCharacterSet alphanumericCharacterSet]; break;
    case kCFCharacterSetPunctuation: set = [NSCharacterSet punctuationCharacterSet]; break;
    case kCFCharacterSetIllegal: set = [NSCharacterSet illegalCharacterSet]; break;
    case kCFCharacterSetCapitalizedLetter: set = [NSCharacterSet capitalizedLetterCharacterSet]; break;
    case kCFCharacterSetSymbol: set = [NSCharacterSet symbolCharacterSet]; break;
    case kCFCharacterSetNewline: set = [NSCharacterSet newlineCharacterSet]; break;
  }
  return (CFCharacterSetRef)set;
}
CFCharacterSetRef CFCharacterSetCreateWithCharactersInString(CFAllocatorRef a, CFStringRef s) { return (CFCharacterSetRef)[[NSCharacterSet characterSetWithCharactersInString:S(s)] retain]; }
CFCharacterSetRef CFCharacterSetCreateWithCharactersInRange(CFAllocatorRef a, CFRange r) { return (CFCharacterSetRef)[[NSCharacterSet characterSetWithRange:RANGE(r)] retain]; }
CFCharacterSetRef CFCharacterSetCreateInvertedSet(CFAllocatorRef a, CFCharacterSetRef set) { return (CFCharacterSetRef)[[(NSCharacterSet *)set invertedSet] retain]; }
CFMutableCharacterSetRef CFCharacterSetCreateMutable(CFAllocatorRef a) { return (CFMutableCharacterSetRef)[[NSMutableCharacterSet characterSetWithCharactersInString:@""] mutableCopy]; }
CFMutableCharacterSetRef CFCharacterSetCreateMutableCopy(CFAllocatorRef a, CFCharacterSetRef set) { return (CFMutableCharacterSetRef)[(NSCharacterSet *)set mutableCopy]; }
void CFCharacterSetAddCharactersInString(CFMutableCharacterSetRef set, CFStringRef s) { [(NSMutableCharacterSet *)set addCharactersInString:S(s)]; }
void CFCharacterSetAddCharactersInRange(CFMutableCharacterSetRef set, CFRange r) { [(NSMutableCharacterSet *)set addCharactersInRange:RANGE(r)]; }
void CFCharacterSetRemoveCharactersInString(CFMutableCharacterSetRef set, CFStringRef s) { [(NSMutableCharacterSet *)set removeCharactersInString:S(s)]; }
void CFCharacterSetUnion(CFMutableCharacterSetRef set, CFCharacterSetRef other) { [(NSMutableCharacterSet *)set formUnionWithCharacterSet:(NSCharacterSet *)other]; }
void CFCharacterSetInvert(CFMutableCharacterSetRef set) { [(NSMutableCharacterSet *)set invert]; }
Boolean CFCharacterSetIsCharacterMember(CFCharacterSetRef set, UniChar c) { return [(NSCharacterSet *)set characterIsMember:c]; }
Boolean CFCharacterSetIsLongCharacterMember(CFCharacterSetRef set, UTF32Char c) { return [(NSCharacterSet *)set longCharacterIsMember:c]; }

CFMutableStringRef CFStringCreateMutable(CFAllocatorRef a, CFIndex n) { return (CFMutableStringRef)[[NSMutableString alloc] init]; }
CFMutableStringRef CFStringCreateMutableCopy(CFAllocatorRef a, CFIndex n, CFStringRef s) { return (CFMutableStringRef)[S(s) mutableCopy]; }
void CFStringAppend(CFMutableStringRef s, CFStringRef more) { if (more) [M(s) appendString:S(more)]; }
void CFStringAppendCharacters(CFMutableStringRef s, const UniChar *c, CFIndex n) {
  NSString *more = [[NSString alloc] initWithCharacters:c length:n]; [M(s) appendString:more]; [more release];
}
void CFStringAppendCString(CFMutableStringRef s, const char *c, CFStringEncoding e) { CFStringRef more = CFStringCreateWithCString(NULL, c, e); if (more) { CFStringAppend(s, more); CFRelease(more); } }
void CFStringAppendFormat(CFMutableStringRef s, CFDictionaryRef options, CFStringRef format, ...) {
  va_list v; va_start(v, format);
  NSString *more = [[NSString alloc] initWithFormat:S(format) arguments:v];
  va_end(v); [M(s) appendString:more]; [more release];
}
void CFStringInsert(CFMutableStringRef s, CFIndex i, CFStringRef more) { [M(s) insertString:S(more) atIndex:i]; }
void CFStringDelete(CFMutableStringRef s, CFRange r) { [M(s) deleteCharactersInRange:RANGE(r)]; }
void CFStringReplace(CFMutableStringRef s, CFRange r, CFStringRef with) { [M(s) replaceCharactersInRange:RANGE(r) withString:S(with)]; }
void CFStringReplaceAll(CFMutableStringRef s, CFStringRef with) { [M(s) setString:S(with)]; }
CFIndex CFStringFindAndReplace(CFMutableStringRef s, CFStringRef what, CFStringRef with, CFRange r, CFStringCompareFlags f) {
  return [M(s) replaceOccurrencesOfString:S(what) withString:S(with) options:(NSStringCompareOptions)f range:RANGE(r)];
}
void CFStringTrim(CFMutableStringRef s, CFStringRef what) {
  NSUInteger n = [S(what) length]; if (!n) return;
  while ([M(s) hasPrefix:S(what)]) [M(s) deleteCharactersInRange:NSMakeRange(0, n)];
  while ([M(s) hasSuffix:S(what)]) [M(s) deleteCharactersInRange:NSMakeRange([M(s) length] - n, n)];
}
#define CHANGE(s, how) { @autoreleasepool { [M(s) setString:how]; } }
void CFStringTrimWhitespace(CFMutableStringRef s) CHANGE(s, [S(s) stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]])
void CFStringLowercase(CFMutableStringRef s, CFLocaleRef l) CHANGE(s, [S(s) lowercaseStringWithLocale:(NSLocale *)l])
void CFStringUppercase(CFMutableStringRef s, CFLocaleRef l) CHANGE(s, [S(s) uppercaseStringWithLocale:(NSLocale *)l])
void CFStringCapitalize(CFMutableStringRef s, CFLocaleRef l) CHANGE(s, [S(s) capitalizedStringWithLocale:(NSLocale *)l])
void CFStringNormalize(CFMutableStringRef s, CFStringNormalizationForm f) CHANGE(s, f == kCFStringNormalizationFormD ? [S(s) decomposedStringWithCanonicalMapping] : f == kCFStringNormalizationFormKD
    ? [S(s) decomposedStringWithCompatibilityMapping] : f == kCFStringNormalizationFormC ? [S(s) precomposedStringWithCanonicalMapping] : [S(s) precomposedStringWithCompatibilityMapping])
static Boolean found(NSRange r, CFRange *result) { if (r.location == NSNotFound) return false; if (result) *result = CFRangeMake(r.location, r.length); return true; }
Boolean CFStringFindWithOptions(CFStringRef s, CFStringRef what, CFRange r, CFStringCompareFlags f, CFRange *result) {
  return [S(what) length] && found([S(s) rangeOfString:S(what) options:(NSStringCompareOptions)f range:RANGE(r)], result);
}
Boolean CFStringFindCharacterFromSet(CFStringRef s, CFCharacterSetRef set, CFRange r, CFStringCompareFlags f, CFRange *result) {
  return found([S(s) rangeOfCharacterFromSet:(NSCharacterSet *)set options:(NSStringCompareOptions)f range:RANGE(r)], result);
}
CFComparisonResult CFStringCompareWithOptions(CFStringRef a, CFStringRef b, CFRange r, CFStringCompareFlags f) { return (CFComparisonResult)[S(a) compare:S(b) options:(NSStringCompareOptions)f range:RANGE(r)]; }
CFArrayRef CFStringCreateArrayBySeparatingStrings(CFAllocatorRef a, CFStringRef s, CFStringRef separator) { return (CFArrayRef)[[S(s) componentsSeparatedByString:S(separator)] retain]; }
CFStringRef CFStringCreateByCombiningStrings(CFAllocatorRef a, CFArrayRef parts, CFStringRef separator) { return (CFStringRef)[[(NSArray *)parts componentsJoinedByString:S(separator)] copy]; }
SInt32 CFStringGetIntValue(CFStringRef s) { return [S(s) intValue]; }
double CFStringGetDoubleValue(CFStringRef s) { return [S(s) doubleValue]; }

#define A(x) ((NSArray *)(x))
#define MA(x) ((NSMutableArray *)(x))
CFArrayRef CFArrayCreateCopy(CFAllocatorRef a, CFArrayRef x) { return (CFArrayRef)[A(x) copy]; }
CFMutableArrayRef CFArrayCreateMutableCopy(CFAllocatorRef a, CFIndex n, CFArrayRef x) { return (CFMutableArrayRef)[A(x) mutableCopy]; }
CFIndex CFArrayGetFirstIndexOfValue(CFArrayRef x, CFRange r, const void *v) { NSUInteger i = [A(x) indexOfObject:(id)v inRange:RANGE(r)]; return i == NSNotFound ? kCFNotFound : (CFIndex)i; }
Boolean CFArrayContainsValue(CFArrayRef x, CFRange r, const void *v) { return CFArrayGetFirstIndexOfValue(x, r, v) != kCFNotFound; }
void CFArrayGetValues(CFArrayRef x, CFRange r, const void **values) { [A(x) getObjects:(id *)values range:RANGE(r)]; }
void CFArrayApplyFunction(CFArrayRef x, CFRange r, CFArrayApplierFunction each, void *context) { for (CFIndex i = 0; i < r.length; i++) each((const void *)[A(x) objectAtIndex:r.location + i], context); }
void CFArrayInsertValueAtIndex(CFMutableArrayRef x, CFIndex i, const void *v) { [MA(x) insertObject:(id)v atIndex:i]; }
void CFArraySetValueAtIndex(CFMutableArrayRef x, CFIndex i, const void *v) { if (i == (CFIndex)[A(x) count]) [MA(x) addObject:(id)v]; else [MA(x) replaceObjectAtIndex:i withObject:(id)v]; }
void CFArrayRemoveValueAtIndex(CFMutableArrayRef x, CFIndex i) { [MA(x) removeObjectAtIndex:i]; }
void CFArrayRemoveAllValues(CFMutableArrayRef x) { [MA(x) removeAllObjects]; }
void CFArrayExchangeValuesAtIndices(CFMutableArrayRef x, CFIndex i, CFIndex j) { [MA(x) exchangeObjectAtIndex:i withObjectAtIndex:j]; }
void CFArrayAppendArray(CFMutableArrayRef x, CFArrayRef more, CFRange r) { @autoreleasepool { [MA(x) addObjectsFromArray:[A(more) subarrayWithRange:RANGE(r)]]; } }
void CFArraySortValues(CFMutableArrayRef x, CFRange r, CFComparatorFunction compare, void *context) {
  @autoreleasepool {
    NSArray *sorted = [[A(x) subarrayWithRange:RANGE(r)] sortedArrayUsingComparator:^NSComparisonResult(id a, id b) { return (NSComparisonResult)compare((const void *)a, (const void *)b, context); }];
    [MA(x) replaceObjectsInRange:RANGE(r) withObjectsFromArray:sorted];
  }
}
#define D(d) ((NSDictionary *)(d))
CFDictionaryRef CFDictionaryCreateCopy(CFAllocatorRef a, CFDictionaryRef d) { return (CFDictionaryRef)[D(d) copy]; }
CFMutableDictionaryRef CFDictionaryCreateMutableCopy(CFAllocatorRef a, CFIndex n, CFDictionaryRef d) { return (CFMutableDictionaryRef)[D(d) mutableCopy]; }
Boolean CFDictionaryGetValueIfPresent(CFDictionaryRef d, const void *k, const void **v) { id found = [D(d) objectForKey:(id)k]; if (found && v) *v = (const void *)found; return found != nil; }
Boolean CFDictionaryContainsValue(CFDictionaryRef d, const void *v) { return [[D(d) allValues] containsObject:(id)v]; }
void CFDictionaryGetKeysAndValues(CFDictionaryRef d, const void **keys, const void **values) {
  NSUInteger i = 0; for (id key in D(d)) { if (keys) keys[i] = (const void *)key; if (values) values[i] = (const void *)[D(d) objectForKey:key]; i++; }
}
void CFDictionaryApplyFunction(CFDictionaryRef d, CFDictionaryApplierFunction each, void *context) { for (id key in D(d)) each((const void *)key, (const void *)[D(d) objectForKey:key], context); }
void CFDictionaryReplaceValue(CFMutableDictionaryRef d, const void *k, const void *v) { if ([D(d) objectForKey:(id)k]) [(NSMutableDictionary *)d setObject:(id)v forKey:(id)k]; }
void CFDictionaryRemoveAllValues(CFMutableDictionaryRef d) { [(NSMutableDictionary *)d removeAllObjects]; }
