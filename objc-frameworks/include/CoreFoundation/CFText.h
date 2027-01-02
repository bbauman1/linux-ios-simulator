// Mutable strings, sets of characters, and the less common calls of arrays and dictionaries. CoreFoundation.h includes this.
#pragma once
#include <CoreFoundation/CoreFoundation.h>
#ifndef __swift__  // Swift has its own
#if __has_feature(objc_arc)
#pragma clang arc_cf_code_audited begin
#endif
typedef UInt32 UTF32Char;
typedef const struct SIM_CF(NSCharacterSet) __CFCharacterSet *CFCharacterSetRef;
typedef struct SIM_CF_MUTABLE(NSMutableCharacterSet) __CFCharacterSet *CFMutableCharacterSetRef;
typedef CF_ENUM(CFIndex, CFCharacterSetPredefinedSet) {
  kCFCharacterSetControl = 1, kCFCharacterSetWhitespace, kCFCharacterSetWhitespaceAndNewline, kCFCharacterSetDecimalDigit, kCFCharacterSetLetter, kCFCharacterSetLowercaseLetter,
  kCFCharacterSetUppercaseLetter, kCFCharacterSetNonBase, kCFCharacterSetDecomposable, kCFCharacterSetAlphaNumeric, kCFCharacterSetPunctuation, kCFCharacterSetIllegal,
  kCFCharacterSetCapitalizedLetter, kCFCharacterSetSymbol, kCFCharacterSetNewline,
};
CF_EXPORT CFTypeID CFCharacterSetGetTypeID(void);
CF_EXPORT CFCharacterSetRef CFCharacterSetGetPredefined(CFCharacterSetPredefinedSet kind);
CF_EXPORT CFCharacterSetRef CFCharacterSetCreateWithCharactersInString(CFAllocatorRef a, CFStringRef s) CF_RETURNS_RETAINED;
CF_EXPORT CFCharacterSetRef CFCharacterSetCreateWithCharactersInRange(CFAllocatorRef a, CFRange range) CF_RETURNS_RETAINED;
CF_EXPORT CFCharacterSetRef CFCharacterSetCreateInvertedSet(CFAllocatorRef a, CFCharacterSetRef set) CF_RETURNS_RETAINED;
CF_EXPORT CFMutableCharacterSetRef CFCharacterSetCreateMutable(CFAllocatorRef a) CF_RETURNS_RETAINED;
CF_EXPORT CFMutableCharacterSetRef CFCharacterSetCreateMutableCopy(CFAllocatorRef a, CFCharacterSetRef set) CF_RETURNS_RETAINED;
CF_EXPORT void CFCharacterSetAddCharactersInString(CFMutableCharacterSetRef set, CFStringRef s);
CF_EXPORT void CFCharacterSetAddCharactersInRange(CFMutableCharacterSetRef set, CFRange range);
CF_EXPORT void CFCharacterSetRemoveCharactersInString(CFMutableCharacterSetRef set, CFStringRef s);
CF_EXPORT void CFCharacterSetUnion(CFMutableCharacterSetRef set, CFCharacterSetRef other);
CF_EXPORT void CFCharacterSetInvert(CFMutableCharacterSetRef set);
CF_EXPORT Boolean CFCharacterSetIsCharacterMember(CFCharacterSetRef set, UniChar c);
CF_EXPORT Boolean CFCharacterSetIsLongCharacterMember(CFCharacterSetRef set, UTF32Char c);

CF_EXPORT CFMutableStringRef CFStringCreateMutable(CFAllocatorRef a, CFIndex capacity) CF_RETURNS_RETAINED;
CF_EXPORT CFMutableStringRef CFStringCreateMutableCopy(CFAllocatorRef a, CFIndex capacity, CFStringRef s) CF_RETURNS_RETAINED;
CF_EXPORT void CFStringAppend(CFMutableStringRef s, CFStringRef more);
CF_EXPORT void CFStringAppendCharacters(CFMutableStringRef s, const UniChar *characters, CFIndex n);
CF_EXPORT void CFStringAppendCString(CFMutableStringRef s, const char *more, CFStringEncoding e);
CF_EXPORT void CFStringAppendFormat(CFMutableStringRef s, CFDictionaryRef options, CFStringRef format, ...);
CF_EXPORT void CFStringInsert(CFMutableStringRef s, CFIndex i, CFStringRef more);
CF_EXPORT void CFStringDelete(CFMutableStringRef s, CFRange range);
CF_EXPORT void CFStringReplace(CFMutableStringRef s, CFRange range, CFStringRef with);
CF_EXPORT void CFStringReplaceAll(CFMutableStringRef s, CFStringRef with);
CF_EXPORT CFIndex CFStringFindAndReplace(CFMutableStringRef s, CFStringRef what, CFStringRef with, CFRange range, CFStringCompareFlags flags);
CF_EXPORT void CFStringTrim(CFMutableStringRef s, CFStringRef what);
CF_EXPORT void CFStringTrimWhitespace(CFMutableStringRef s);
CF_EXPORT void CFStringLowercase(CFMutableStringRef s, CFLocaleRef locale);
CF_EXPORT void CFStringUppercase(CFMutableStringRef s, CFLocaleRef locale);
CF_EXPORT void CFStringCapitalize(CFMutableStringRef s, CFLocaleRef locale);
typedef CF_ENUM(CFIndex, CFStringNormalizationForm) { kCFStringNormalizationFormD = 0, kCFStringNormalizationFormKD, kCFStringNormalizationFormC, kCFStringNormalizationFormKC };
CF_EXPORT void CFStringNormalize(CFMutableStringRef s, CFStringNormalizationForm form);
/// `result` may be NULL.
CF_EXPORT Boolean CFStringFindWithOptions(CFStringRef s, CFStringRef what, CFRange range, CFStringCompareFlags flags, CFRange *result);
CF_EXPORT Boolean CFStringFindCharacterFromSet(CFStringRef s, CFCharacterSetRef set, CFRange range, CFStringCompareFlags flags, CFRange *result);
CF_EXPORT CFComparisonResult CFStringCompareWithOptions(CFStringRef a, CFStringRef b, CFRange range, CFStringCompareFlags flags);
CF_EXPORT CFArrayRef CFStringCreateArrayBySeparatingStrings(CFAllocatorRef a, CFStringRef s, CFStringRef separator) CF_RETURNS_RETAINED;
CF_EXPORT CFStringRef CFStringCreateByCombiningStrings(CFAllocatorRef a, CFArrayRef parts, CFStringRef separator) CF_RETURNS_RETAINED;
CF_EXPORT SInt32 CFStringGetIntValue(CFStringRef s);
CF_EXPORT double CFStringGetDoubleValue(CFStringRef s);

/// Reads a string's characters one after the other, 64 at a time.
typedef struct { UniChar buffer[64]; CFStringRef theString; CFRange rangeToBuffer; CFIndex bufferedRangeStart, bufferedRangeEnd; } CFStringInlineBuffer;
static inline void CFStringInitInlineBuffer(CFStringRef s, CFStringInlineBuffer *b, CFRange range) {
  b->theString = s; b->rangeToBuffer = range; b->bufferedRangeStart = b->bufferedRangeEnd = 0;
}
static inline UniChar CFStringGetCharacterFromInlineBuffer(CFStringInlineBuffer *b, CFIndex i) {
  if (i < 0 || i >= b->rangeToBuffer.length) return 0;
  if (i < b->bufferedRangeStart || i >= b->bufferedRangeEnd) {
    b->bufferedRangeStart = i < 4 ? 0 : i - 4;  // some look back a little
    b->bufferedRangeEnd = b->bufferedRangeStart + 64 < b->rangeToBuffer.length ? b->bufferedRangeStart + 64 : b->rangeToBuffer.length;
    CFStringGetCharacters(b->theString, CFRangeMake(b->rangeToBuffer.location + b->bufferedRangeStart, b->bufferedRangeEnd - b->bufferedRangeStart), b->buffer);
  }
  return b->buffer[i - b->bufferedRangeStart];
}
static inline Boolean CFStringIsSurrogateHighCharacter(UniChar c) { return c >= 0xD800 && c < 0xDC00; }
static inline Boolean CFStringIsSurrogateLowCharacter(UniChar c) { return c >= 0xDC00 && c < 0xE000; }
static inline UTF32Char CFStringGetLongCharacterForSurrogatePair(UniChar high, UniChar low) { return ((high - 0xD800U) << 10) + (low - 0xDC00U) + 0x10000; }

typedef void (*CFArrayApplierFunction)(const void *value, void *context);
typedef void (*CFDictionaryApplierFunction)(const void *key, const void *value, void *context);
typedef CFComparisonResult (*CFComparatorFunction)(const void *a, const void *b, void *context);
CF_EXPORT CFArrayRef CFArrayCreateCopy(CFAllocatorRef a, CFArrayRef x) CF_RETURNS_RETAINED;
CF_EXPORT CFMutableArrayRef CFArrayCreateMutableCopy(CFAllocatorRef a, CFIndex capacity, CFArrayRef x) CF_RETURNS_RETAINED;
CF_EXPORT Boolean CFArrayContainsValue(CFArrayRef x, CFRange range, const void *v);
CF_EXPORT CFIndex CFArrayGetFirstIndexOfValue(CFArrayRef x, CFRange range, const void *v);
CF_EXPORT void CFArrayGetValues(CFArrayRef x, CFRange range, const void **values);
CF_EXPORT void CFArrayApplyFunction(CFArrayRef x, CFRange range, CFArrayApplierFunction each, void *context);
CF_EXPORT void CFArrayInsertValueAtIndex(CFMutableArrayRef x, CFIndex i, const void *v);
CF_EXPORT void CFArraySetValueAtIndex(CFMutableArrayRef x, CFIndex i, const void *v);
CF_EXPORT void CFArrayRemoveValueAtIndex(CFMutableArrayRef x, CFIndex i);
CF_EXPORT void CFArrayRemoveAllValues(CFMutableArrayRef x);
CF_EXPORT void CFArrayExchangeValuesAtIndices(CFMutableArrayRef x, CFIndex i, CFIndex j);
CF_EXPORT void CFArrayAppendArray(CFMutableArrayRef x, CFArrayRef more, CFRange range);
CF_EXPORT void CFArraySortValues(CFMutableArrayRef x, CFRange range, CFComparatorFunction compare, void *context);
CF_EXPORT CFDictionaryRef CFDictionaryCreateCopy(CFAllocatorRef a, CFDictionaryRef d) CF_RETURNS_RETAINED;
CF_EXPORT CFMutableDictionaryRef CFDictionaryCreateMutableCopy(CFAllocatorRef a, CFIndex capacity, CFDictionaryRef d) CF_RETURNS_RETAINED;
CF_EXPORT Boolean CFDictionaryGetValueIfPresent(CFDictionaryRef d, const void *key, const void **value);
CF_EXPORT Boolean CFDictionaryContainsValue(CFDictionaryRef d, const void *value);
CF_EXPORT void CFDictionaryGetKeysAndValues(CFDictionaryRef d, const void **keys, const void **values);
CF_EXPORT void CFDictionaryApplyFunction(CFDictionaryRef d, CFDictionaryApplierFunction each, void *context);
CF_EXPORT void CFDictionaryReplaceValue(CFMutableDictionaryRef d, const void *key, const void *value);
CF_EXPORT void CFDictionaryRemoveAllValues(CFMutableDictionaryRef d);
#if __has_feature(objc_arc)
#pragma clang arc_cf_code_audited end
#endif
#endif
