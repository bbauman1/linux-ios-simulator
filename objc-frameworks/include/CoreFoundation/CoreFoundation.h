// The part of Core Foundation that Objective-C apps use beside Foundation. Clean room, from public documentation.
// Every CF object is the Foundation object of the same kind, so bridging casts cost nothing. Allocators are ignored.
#ifndef __deprecated_msg
#define __deprecated_msg(msg) __attribute__((__deprecated__(msg)))
#endif
#ifdef __OBJC__
#import <Foundation/Foundation.h>  // as a module, it has this header in it
#endif
#ifndef SIM_CORE_FOUNDATION_H  // a name instead of #pragma once, because Clang's modules pass on macros
#define SIM_CORE_FOUNDATION_H
#ifndef __OBJC__
#include <CoreFoundation/CFWithoutObjC.h>
#endif
#include <CoreFoundation/CFCGTypes.h>
#include <stdbool.h>

#ifdef __cplusplus
#define CF_EXPORT extern "C"
#else
#define CF_EXPORT extern
#endif
#define CF_INLINE static inline
#ifndef FOUNDATION_EXTERN
#define FOUNDATION_EXTERN CF_EXPORT
#endif
#ifndef CF_RETURNS_RETAINED
#define CF_RETURNS_RETAINED __attribute__((cf_returns_retained))
#endif
#ifndef CF_RETURNS_NOT_RETAINED
#define CF_RETURNS_NOT_RETAINED __attribute__((cf_returns_not_retained))
#endif
#ifndef CF_RELEASES_ARGUMENT
#define CF_RELEASES_ARGUMENT __attribute__((cf_consumed))
#endif
#ifndef CF_CONSUMED
#define CF_CONSUMED __attribute__((cf_consumed))
#endif
#ifndef CF_ENUM
#define CF_ENUM(...) NS_ENUM(__VA_ARGS__)
#define CF_OPTIONS(...) NS_OPTIONS(__VA_ARGS__)
#endif
typedef uint32_t FourCharCode;
typedef float Float32;
typedef double Float64;
/// The name Swift uses, where Apple's headers or API notes set one
#ifndef CF_SWIFT_NAME
#define CF_SWIFT_NAME(name) __attribute__((swift_name(#name)))
#endif
#define SIM_CF(kind) __attribute__((objc_bridge(kind)))
#define SIM_CF_MUTABLE(kind) __attribute__((objc_bridge_mutable(kind)))

typedef signed long CFIndex;
typedef unsigned long CFTypeID, CFHashCode, CFOptionFlags;
#if __has_include(<MacTypes.h>)
#include <MacTypes.h>  // the custom Swift compiler's
#elif defined(__swift__)
typedef bool Boolean;  // Swift sees Apple's Boolean as Bool
#else
typedef unsigned char Boolean;
#endif
typedef uint8_t UInt8;
typedef uint16_t UInt16, UniChar;
typedef uint32_t UInt32;
typedef uint64_t UInt64;
typedef int8_t SInt8;
typedef int16_t SInt16;
typedef int32_t SInt32, OSStatus;
typedef int64_t SInt64;
typedef double CFTimeInterval, CFAbsoluteTime;
enum { kCFNotFound = -1 };
#ifdef SIM_SWIFT_CORE_FOUNDATION
typedef struct { CFIndex location, length; } CFRange __attribute__((swift_private));  // Swift has its own
CF_INLINE CFRange CFRangeMake(CFIndex l, CFIndex n) __attribute__((swift_private));
#else
typedef struct { CFIndex location, length; } CFRange;
#endif
CF_INLINE CFRange CFRangeMake(CFIndex l, CFIndex n) { CFRange r = {l, n}; return r; }
typedef CF_ENUM(CFIndex, CFComparisonResult) { kCFCompareLessThan = -1L, kCFCompareEqualTo = 0, kCFCompareGreaterThan = 1 };

#ifdef SIM_SWIFT_CORE_FOUNDATION
// Swift reads an app's header. The compiler's Foundation has declared the common types as the Foundation classes that they are
// (compiler/overlay/Foundation/AppleNames.h), and its functions and constants come from Swift. Only the other types are missing.
typedef const struct __CFAllocator *CFAllocatorRef;
typedef NSMutableData *CFMutableDataRef;
typedef NSMutableArray *CFMutableArrayRef;
typedef NSMutableDictionary *CFMutableDictionaryRef;
typedef NSSet *CFSetRef;
typedef NSMutableSet *CFMutableSetRef;
typedef NSNull *CFNullRef;
typedef NSAttributedString *CFAttributedStringRef;
typedef NSMutableAttributedString *CFMutableAttributedStringRef;
typedef NSUUID *CFUUIDRef;
typedef NSLocale *CFLocaleRef;
typedef NSRunLoop *CFRunLoopRef;
typedef NSTimer *CFRunLoopTimerRef;
// For functions that a header has in full. Swift code can't call these, as on Apple's systems.
CF_EXPORT CFTypeRef CFRetain(CFTypeRef o);
CF_EXPORT void CFRelease(CFTypeRef o);
#else
// Functions here follow the naming rules, so ARC converts what goes in and out without bridging casts.
#pragma clang arc_cf_code_audited begin
typedef const void SIM_CF(id) *CFTypeRef;
typedef const struct SIM_CF(id) __CFAllocator *CFAllocatorRef;
typedef CFTypeRef CFPropertyListRef;
typedef const struct SIM_CF(NSString) __CFString *CFStringRef;
typedef struct SIM_CF_MUTABLE(NSMutableString) __CFString *CFMutableStringRef;
typedef const struct SIM_CF(NSData) __CFData *CFDataRef;
typedef struct SIM_CF_MUTABLE(NSMutableData) __CFData *CFMutableDataRef;
typedef const struct SIM_CF(NSArray) __CFArray *CFArrayRef;
typedef struct SIM_CF_MUTABLE(NSMutableArray) __CFArray *CFMutableArrayRef;
typedef const struct SIM_CF(NSDictionary) __CFDictionary *CFDictionaryRef;
typedef struct SIM_CF_MUTABLE(NSMutableDictionary) __CFDictionary *CFMutableDictionaryRef;
typedef const struct SIM_CF(NSSet) __CFSet *CFSetRef;
typedef struct SIM_CF_MUTABLE(NSMutableSet) __CFSet *CFMutableSetRef;
typedef const struct SIM_CF(NSNumber) __CFNumber *CFNumberRef;
typedef const struct SIM_CF(NSNumber) __CFBoolean *CFBooleanRef;
typedef const struct SIM_CF(NSNull) __CFNull *CFNullRef;
typedef const struct SIM_CF(NSURL) __CFURL *CFURLRef;
typedef const struct SIM_CF(NSDate) __CFDate *CFDateRef;
typedef struct SIM_CF(NSError) __CFError *CFErrorRef;
typedef const struct SIM_CF(NSAttributedString) __CFAttributedString *CFAttributedStringRef;
typedef struct SIM_CF_MUTABLE(NSMutableAttributedString) __CFAttributedString *CFMutableAttributedStringRef;
typedef const struct SIM_CF(id) __CFUUID *CFUUIDRef;

CF_EXPORT const CFAllocatorRef kCFAllocatorDefault, kCFAllocatorSystemDefault, kCFAllocatorMalloc, kCFAllocatorNull;
CF_EXPORT const CFNullRef kCFNull;
CF_EXPORT const CFBooleanRef kCFBooleanTrue, kCFBooleanFalse;

CF_EXPORT CFTypeRef CFRetain(CFTypeRef o);
CF_EXPORT void CFRelease(CFTypeRef o);
CF_EXPORT CFTypeRef CFAutorelease(CFTypeRef CF_CONSUMED o);
CF_EXPORT CFIndex CFGetRetainCount(CFTypeRef o);
CF_EXPORT Boolean CFEqual(CFTypeRef a, CFTypeRef b);
CF_EXPORT CFHashCode CFHash(CFTypeRef o);
CF_EXPORT CFTypeID CFGetTypeID(CFTypeRef o);
CF_EXPORT CFTypeID CFUUIDGetTypeID(void);
CF_EXPORT CFStringRef CFCopyDescription(CFTypeRef o) CF_RETURNS_RETAINED;
/// From the days of garbage collection: does nothing.
CF_EXPORT CFTypeRef CFMakeCollectable(CFTypeRef o);
#if __has_feature(objc_arc)
#define CFBridgingRetain(o) ((__bridge_retained CFTypeRef)(o))
#define CFBridgingRelease(o) ((__bridge_transfer id)(CFTypeRef)(o))
#else
#ifdef __OBJC__
CF_INLINE CFTypeRef CFBridgingRetain(id o) { return (CFTypeRef)[o retain]; }
CF_INLINE id CFBridgingRelease(CFTypeRef o) { return [(id)o autorelease]; }
#endif
#endif

CF_EXPORT const CFTimeInterval kCFAbsoluteTimeIntervalSince1970, kCFAbsoluteTimeIntervalSince1904;
CF_EXPORT CFAbsoluteTime CFAbsoluteTimeGetCurrent(void);

typedef uint32_t CFStringEncoding;
enum { kCFStringEncodingMacRoman = 0, kCFStringEncodingWindowsLatin1 = 0x0500, kCFStringEncodingISOLatin1 = 0x0201,
       kCFStringEncodingASCII = 0x0600, kCFStringEncodingUTF8 = 0x08000100, kCFStringEncodingUTF16 = 0x0100,
       kCFStringEncodingUTF16BE = 0x10000100, kCFStringEncodingUTF16LE = 0x14000100, kCFStringEncodingInvalidId = 0xffffffffU,
       kCFStringEncodingUnicode = 0x0100, kCFStringEncodingNextStepLatin = 0x0B01, kCFStringEncodingNonLossyASCII = 0x0BFF, kCFStringEncodingUTF32 = 0x0c000100, kCFStringEncodingUTF32BE = 0x18000100, kCFStringEncodingUTF32LE = 0x1c000100 };
#ifndef __swift__  // Swift has these as CFStringEncodings.
typedef CF_ENUM(CFIndex, CFStringEncodings) {
  kCFStringEncodingISOLatin2 = 0x0202, kCFStringEncodingISOLatin3 = 0x0203, kCFStringEncodingISOLatin4 = 0x0204, kCFStringEncodingISOLatinCyrillic = 0x0205, kCFStringEncodingISOLatinArabic = 0x0206,
  kCFStringEncodingISOLatinGreek = 0x0207, kCFStringEncodingISOLatinHebrew = 0x0208, kCFStringEncodingISOLatin5 = 0x0209, kCFStringEncodingISOLatin6 = 0x020A, kCFStringEncodingISOLatinThai = 0x020B,
  kCFStringEncodingISOLatin7 = 0x020D, kCFStringEncodingISOLatin8 = 0x020E, kCFStringEncodingISOLatin9 = 0x020F, kCFStringEncodingISOLatin10 = 0x0210,
  kCFStringEncodingDOSLatinUS = 0x0400, kCFStringEncodingDOSGreek = 0x0405, kCFStringEncodingDOSBalticRim = 0x0406, kCFStringEncodingDOSLatin1 = 0x0410, kCFStringEncodingDOSLatin2 = 0x0412,
  kCFStringEncodingDOSCyrillic = 0x0413, kCFStringEncodingDOSTurkish = 0x0414, kCFStringEncodingDOSRussian = 0x041B, kCFStringEncodingDOSThai = 0x041D, kCFStringEncodingDOSJapanese = 0x0420,
  kCFStringEncodingDOSChineseSimplif = 0x0421, kCFStringEncodingDOSKorean = 0x0422, kCFStringEncodingDOSChineseTrad = 0x0423,
  kCFStringEncodingWindowsLatin2 = 0x0501, kCFStringEncodingWindowsCyrillic = 0x0502, kCFStringEncodingWindowsGreek = 0x0503, kCFStringEncodingWindowsLatin5 = 0x0504, kCFStringEncodingWindowsHebrew = 0x0505,
  kCFStringEncodingWindowsArabic = 0x0506, kCFStringEncodingWindowsBalticRim = 0x0507, kCFStringEncodingWindowsVietnamese = 0x0508,
  kCFStringEncodingGB_2312_80 = 0x0630, kCFStringEncodingGBK_95 = 0x0631, kCFStringEncodingGB_18030_2000 = 0x0632, kCFStringEncodingISO_2022_JP = 0x0820, kCFStringEncodingISO_2022_KR = 0x0840,
  kCFStringEncodingEUC_JP = 0x0920, kCFStringEncodingEUC_CN = 0x0930, kCFStringEncodingEUC_TW = 0x0931, kCFStringEncodingEUC_KR = 0x0940,
  kCFStringEncodingShiftJIS = 0x0A01, kCFStringEncodingKOI8_R = 0x0A02, kCFStringEncodingBig5 = 0x0A03, kCFStringEncodingHZ_GB_2312 = 0x0A05, kCFStringEncodingBig5_HKSCS_1999 = 0x0A06, kCFStringEncodingKOI8_U = 0x0A08,
};
#endif
typedef CF_OPTIONS(CFOptionFlags, CFStringCompareFlags) {
  kCFCompareCaseInsensitive = 1, kCFCompareBackwards = 4, kCFCompareAnchored = 8, kCFCompareNonliteral = 16, kCFCompareLocalized = 32, kCFCompareNumerically = 64,
  kCFCompareDiacriticInsensitive = 128, kCFCompareWidthInsensitive = 256, kCFCompareForcedOrdering = 512,
};
#ifndef __OBJC__
/// The same object for the same text, which stays.
CF_EXPORT CFStringRef __CFStringMakeConstantString(const char *s);
#define CFSTR(s) __CFStringMakeConstantString("" s "")
#elif __has_feature(objc_arc)
#define CFSTR(s) ((__bridge CFStringRef)@"" s)
#else
#define CFSTR(s) ((CFStringRef)@"" s)
#endif
CF_EXPORT CFTypeID CFStringGetTypeID(void);
CF_EXPORT CFStringRef CFStringCreateWithCString(CFAllocatorRef a, const char *s, CFStringEncoding e) CF_RETURNS_RETAINED;
CF_EXPORT CFStringRef CFStringCreateWithBytes(CFAllocatorRef a, const UInt8 *bytes, CFIndex n, CFStringEncoding e, Boolean hasBOM) CF_RETURNS_RETAINED;
/// Copies the bytes, and then frees them when `free` is an allocator that frees.
CF_EXPORT CFStringRef CFStringCreateWithBytesNoCopy(CFAllocatorRef a, const UInt8 *bytes, CFIndex n, CFStringEncoding e, Boolean hasBOM, CFAllocatorRef free) CF_RETURNS_RETAINED;
CF_EXPORT CFStringRef CFStringCreateWithCStringNoCopy(CFAllocatorRef a, const char *s, CFStringEncoding e, CFAllocatorRef free) CF_RETURNS_RETAINED;
CF_EXPORT CFStringRef CFStringCreateWithFormat(CFAllocatorRef a, CFDictionaryRef options, CFStringRef format, ...) CF_RETURNS_RETAINED;
CF_EXPORT CFIndex CFStringGetMaximumSizeForEncoding(CFIndex length, CFStringEncoding e);
CF_EXPORT CFRange CFStringFind(CFStringRef s, CFStringRef what, CFStringCompareFlags flags);
CF_EXPORT CFStringRef CFStringCreateCopy(CFAllocatorRef a, CFStringRef s) CF_RETURNS_RETAINED;
CF_EXPORT CFStringRef CFStringCreateWithCharacters(CFAllocatorRef a, const UniChar *characters, CFIndex n) CF_RETURNS_RETAINED;
/// Takes over the characters, which the allocator frees, or free() without one.
CF_EXPORT CFStringRef CFStringCreateWithCharactersNoCopy(CFAllocatorRef a, const UniChar *characters, CFIndex n, CFAllocatorRef release) CF_RETURNS_RETAINED;
CF_EXPORT CFStringRef CFStringCreateWithSubstring(CFAllocatorRef a, CFStringRef s, CFRange range) CF_RETURNS_RETAINED;
/// Always NULL: callers copy the characters then.
CF_EXPORT const UniChar *CFStringGetCharactersPtr(CFStringRef s);
CF_EXPORT void CFStringGetCharacters(CFStringRef s, CFRange range, UniChar *buffer);
CF_EXPORT Boolean CFStringHasPrefix(CFStringRef s, CFStringRef prefix);
CF_EXPORT Boolean CFStringHasSuffix(CFStringRef s, CFStringRef suffix);
CF_EXPORT CFIndex CFStringGetLength(CFStringRef s);
CF_EXPORT UniChar CFStringGetCharacterAtIndex(CFStringRef s, CFIndex i);
/// The number of characters that fit. `used` gets the number of bytes, also without a buffer. What the encoding lacks becomes `loss`, or ends it when that is 0.
CF_EXPORT CFIndex CFStringGetBytes(CFStringRef s, CFRange range, CFStringEncoding e, UInt8 loss, Boolean external, UInt8 *buffer, CFIndex size, CFIndex *used);
CF_EXPORT Boolean CFStringGetCString(CFStringRef s, char *buffer, CFIndex size, CFStringEncoding e);
CF_EXPORT CFComparisonResult CFStringCompare(CFStringRef a, CFStringRef b, CFStringCompareFlags flags);
CF_EXPORT CFStringEncoding CFStringConvertNSStringEncodingToEncoding(unsigned long e);
CF_EXPORT unsigned long CFStringConvertEncodingToNSStringEncoding(CFStringEncoding e);
/// From the name that web pages and mail use, such as "utf-8". kCFStringEncodingInvalidId for one that isn't known.
CF_EXPORT CFStringEncoding CFStringConvertIANACharSetNameToEncoding(CFStringRef name);
CF_EXPORT CFStringRef CFStringConvertEncodingToIANACharSetName(CFStringEncoding e);

CF_EXPORT CFTypeID CFDataGetTypeID(void);
CF_EXPORT CFDataRef CFDataCreate(CFAllocatorRef a, const UInt8 *bytes, CFIndex n) CF_RETURNS_RETAINED;
CF_EXPORT CFDataRef CFDataCreateWithBytesNoCopy(CFAllocatorRef a, const UInt8 *bytes, CFIndex n, CFAllocatorRef release) CF_RETURNS_RETAINED;
CF_EXPORT CFMutableDataRef CFDataCreateMutable(CFAllocatorRef a, CFIndex capacity) CF_RETURNS_RETAINED;
CF_EXPORT CFIndex CFDataGetLength(CFDataRef d);
CF_EXPORT const UInt8 *CFDataGetBytePtr(CFDataRef d);
CF_EXPORT void CFDataGetBytes(CFDataRef d, CFRange range, UInt8 *buffer);
CF_EXPORT UInt8 *CFDataGetMutableBytePtr(CFMutableDataRef d);
CF_EXPORT void CFDataSetLength(CFMutableDataRef d, CFIndex length);
CF_EXPORT void CFDataAppendBytes(CFMutableDataRef d, const UInt8 *bytes, CFIndex n);

typedef const void *(*CFAllocatorRetainCallBack)(const void *);
typedef struct {
  CFIndex version; void *info; const void *(*retain)(const void *); void (*release)(const void *); CFStringRef (*copyDescription)(const void *);
  void *(*allocate)(CFIndex, CFOptionFlags, void *); void *(*reallocate)(void *, CFIndex, CFOptionFlags, void *);
  void (*deallocate)(void *, void *); CFIndex (*preferredSize)(CFIndex, CFOptionFlags, void *);
} CFAllocatorContext;
/// Allocators can be told apart, but memory always comes from malloc.
CF_EXPORT CFAllocatorRef CFAllocatorCreate(CFAllocatorRef a, CFAllocatorContext *c) CF_RETURNS_RETAINED;
CF_EXPORT CFAllocatorRef CFAllocatorGetDefault(void);
CF_EXPORT CFIndex CFErrorGetCode(CFErrorRef e);
CF_EXPORT CFStringRef CFErrorCopyDescription(CFErrorRef e) CF_RETURNS_RETAINED;
CF_EXPORT void CFAllocatorGetContext(CFAllocatorRef a, CFAllocatorContext *c);

/// Members must be objects. A CFArray's own `retain` callback is used when it is created. The other callbacks are ignored: collections
/// release, compare and hash their members as objects. Dictionaries without a `retain` callback don't own their keys or values,
/// and with an `equal` callback other than CFEqual they compare keys by pointer.
typedef struct {
  CFIndex version; const void *(*retain)(CFAllocatorRef, const void *); void (*release)(CFAllocatorRef, const void *);
  CFStringRef (*copyDescription)(const void *); Boolean (*equal)(const void *, const void *);
} CFArrayCallBacks;
typedef struct {
  CFIndex version; const void *(*retain)(CFAllocatorRef, const void *); void (*release)(CFAllocatorRef, const void *);
  CFStringRef (*copyDescription)(const void *); Boolean (*equal)(const void *, const void *); CFHashCode (*hash)(const void *);
} CFDictionaryKeyCallBacks, CFSetCallBacks;
typedef CFArrayCallBacks CFDictionaryValueCallBacks;
CF_EXPORT const CFArrayCallBacks kCFTypeArrayCallBacks;
CF_EXPORT const CFDictionaryKeyCallBacks kCFTypeDictionaryKeyCallBacks, kCFCopyStringDictionaryKeyCallBacks;
CF_EXPORT const CFDictionaryValueCallBacks kCFTypeDictionaryValueCallBacks;
CF_EXPORT const CFSetCallBacks kCFTypeSetCallBacks;
CF_EXPORT CFTypeID CFArrayGetTypeID(void);
CF_EXPORT CFArrayRef CFArrayCreate(CFAllocatorRef a, const void **values, CFIndex n, const CFArrayCallBacks *c) CF_RETURNS_RETAINED;
CF_EXPORT CFMutableArrayRef CFArrayCreateMutable(CFAllocatorRef a, CFIndex capacity, const CFArrayCallBacks *c) CF_RETURNS_RETAINED;
CF_EXPORT CFIndex CFArrayGetCount(CFArrayRef x);
CF_EXPORT const void *CFArrayGetValueAtIndex(CFArrayRef x, CFIndex i);
CF_EXPORT void CFArrayAppendValue(CFMutableArrayRef x, const void *v);
typedef const struct SIM_CF(NSSet) __CFSet *CFSetRef;
typedef struct SIM_CF_MUTABLE(NSMutableSet) __CFSet *CFMutableSetRef;
/// Without callbacks it holds bare pointers, and is then not an NSSet.
CF_EXPORT CFMutableSetRef CFSetCreateMutable(CFAllocatorRef a, CFIndex capacity, const CFSetCallBacks *c) CF_RETURNS_RETAINED;
CF_EXPORT CFIndex CFSetGetCount(CFSetRef s);
CF_EXPORT Boolean CFSetContainsValue(CFSetRef s, const void *v);
CF_EXPORT void CFSetAddValue(CFMutableSetRef s, const void *v);
CF_EXPORT void CFSetRemoveValue(CFMutableSetRef s, const void *v);
CF_EXPORT void CFSetRemoveAllValues(CFMutableSetRef s);
CF_EXPORT CFTypeID CFDictionaryGetTypeID(void);
CF_EXPORT CFDictionaryRef CFDictionaryCreate(CFAllocatorRef a, const void **keys, const void **values, CFIndex n, const CFDictionaryKeyCallBacks *k, const CFDictionaryValueCallBacks *v) CF_RETURNS_RETAINED;
CF_EXPORT CFMutableDictionaryRef CFDictionaryCreateMutable(CFAllocatorRef a, CFIndex capacity, const CFDictionaryKeyCallBacks *k, const CFDictionaryValueCallBacks *v) CF_RETURNS_RETAINED;
CF_EXPORT CFIndex CFDictionaryGetCount(CFDictionaryRef d);
CF_EXPORT const void *CFDictionaryGetValue(CFDictionaryRef d, const void *key);
CF_EXPORT Boolean CFDictionaryContainsKey(CFDictionaryRef d, const void *key);
CF_EXPORT void CFDictionarySetValue(CFMutableDictionaryRef d, const void *key, const void *value);
/// Leaves a value that is there already.
CF_EXPORT void CFDictionaryAddValue(CFMutableDictionaryRef d, const void *key, const void *value);
CF_EXPORT void CFDictionaryRemoveValue(CFMutableDictionaryRef d, const void *key);

typedef CF_ENUM(CFIndex, CFNumberType) {
  kCFNumberSInt8Type = 1, kCFNumberSInt16Type, kCFNumberSInt32Type, kCFNumberSInt64Type, kCFNumberFloat32Type, kCFNumberFloat64Type,
  kCFNumberCharType, kCFNumberShortType, kCFNumberIntType, kCFNumberLongType, kCFNumberLongLongType, kCFNumberFloatType, kCFNumberDoubleType,
  kCFNumberCFIndexType, kCFNumberNSIntegerType, kCFNumberCGFloatType,
};
CF_EXPORT CFTypeID CFNumberGetTypeID(void);
CF_EXPORT CFTypeID CFBooleanGetTypeID(void);
CF_EXPORT CFNumberRef CFNumberCreate(CFAllocatorRef a, CFNumberType t, const void *value) CF_RETURNS_RETAINED;
CF_EXPORT Boolean CFNumberGetValue(CFNumberRef n, CFNumberType t, void *value);
CF_EXPORT Boolean CFBooleanGetValue(CFBooleanRef b);

CF_EXPORT CFAttributedStringRef CFAttributedStringCreate(CFAllocatorRef a, CFStringRef s, CFDictionaryRef attributes) CF_RETURNS_RETAINED;
CF_EXPORT CFIndex CFAttributedStringGetLength(CFAttributedStringRef s);

CF_EXPORT CFTypeID CFUUIDGetTypeID(void);
CF_EXPORT CFUUIDRef CFUUIDCreate(CFAllocatorRef a) CF_RETURNS_RETAINED;
CF_EXPORT CFStringRef CFUUIDCreateString(CFAllocatorRef a, CFUUIDRef u) CF_RETURNS_RETAINED;

CF_INLINE uint32_t CFSwapInt32(uint32_t v) { return __builtin_bswap32(v); }
CF_INLINE uint32_t CFSwapInt32HostToBig(uint32_t v) { return __builtin_bswap32(v); }
CF_INLINE uint32_t CFSwapInt32BigToHost(uint32_t v) { return __builtin_bswap32(v); }
CF_INLINE uint16_t CFSwapInt16HostToBig(uint16_t v) { return __builtin_bswap16(v); }
CF_INLINE uint16_t CFSwapInt16BigToHost(uint16_t v) { return __builtin_bswap16(v); }

// Run loops. Observers are called around each turn of the NSRunLoop.
typedef struct SIM_CF(NSRunLoop) __CFRunLoop *CFRunLoopRef;
typedef struct SIM_CF(NSTimer) __CFRunLoopTimer *CFRunLoopTimerRef;
typedef struct SIM_CF(id) __CFRunLoopObserver *CFRunLoopObserverRef;
typedef CFStringRef CFRunLoopMode __attribute__((swift_wrapper(struct)));
typedef CF_OPTIONS(CFOptionFlags, CFRunLoopActivity) {
  kCFRunLoopEntry = 1, kCFRunLoopBeforeTimers = 2, kCFRunLoopBeforeSources = 4, kCFRunLoopBeforeWaiting = 32, kCFRunLoopAfterWaiting = 64,
  kCFRunLoopExit = 128, kCFRunLoopAllActivities = 0x0FFFFFFFU,
};
CF_EXPORT const CFRunLoopMode kCFRunLoopDefaultMode __attribute__((swift_name("CFRunLoopMode.defaultMode"))), kCFRunLoopCommonModes __attribute__((swift_name("CFRunLoopMode.commonModes")));
typedef CF_ENUM(SInt32, CFRunLoopRunResult) { kCFRunLoopRunFinished = 1, kCFRunLoopRunStopped = 2, kCFRunLoopRunTimedOut = 3, kCFRunLoopRunHandledSource = 4 };
CF_EXPORT void CFRunLoopRun(void);
CF_EXPORT CFRunLoopRunResult CFRunLoopRunInMode(CFRunLoopMode mode, double seconds, Boolean returnAfterSourceHandled);
CF_EXPORT void CFRunLoopStop(CFRunLoopRef loop);
CF_EXPORT CFRunLoopRef CFRunLoopGetMain(void);
CF_EXPORT CFRunLoopRef CFRunLoopGetCurrent(void);
/// The mode that it runs in, or NULL.
CF_EXPORT CFRunLoopMode CFRunLoopCopyCurrentMode(CFRunLoopRef r) CF_RETURNS_RETAINED;
CF_EXPORT void CFRunLoopWakeUp(CFRunLoopRef r);
/// Adds a timer from any thread.
typedef void (*CFRunLoopTimerCallBack)(CFRunLoopTimerRef timer, void *info);
typedef struct { CFIndex version; void *info; const void *(*retain)(const void *info); void (*release)(const void *info); CFStringRef (*copyDescription)(const void *info); } CFRunLoopTimerContext;
CF_EXPORT CFRunLoopTimerRef CFRunLoopTimerCreate(CFAllocatorRef a, CFAbsoluteTime fireDate, CFTimeInterval interval, CFOptionFlags flags, CFIndex order, CFRunLoopTimerCallBack callout, CFRunLoopTimerContext *context) CF_RETURNS_RETAINED;
CF_EXPORT CFRunLoopTimerRef CFRunLoopTimerCreateWithHandler(CFAllocatorRef a, CFAbsoluteTime fireDate, CFTimeInterval interval, CFOptionFlags flags, CFIndex order, void (^block)(CFRunLoopTimerRef timer)) CF_RETURNS_RETAINED;
CF_EXPORT void CFRunLoopTimerInvalidate(CFRunLoopTimerRef timer);
CF_EXPORT Boolean CFRunLoopTimerIsValid(CFRunLoopTimerRef timer);
CF_EXPORT Boolean CFRunLoopTimerDoesRepeat(CFRunLoopTimerRef timer);
CF_EXPORT CFTimeInterval CFRunLoopTimerGetInterval(CFRunLoopTimerRef timer);
CF_EXPORT CFAbsoluteTime CFRunLoopTimerGetNextFireDate(CFRunLoopTimerRef timer);
CF_EXPORT void CFRunLoopTimerSetNextFireDate(CFRunLoopTimerRef timer, CFAbsoluteTime fireDate);
CF_EXPORT void CFRunLoopAddTimer(CFRunLoopRef r, CFRunLoopTimerRef timer, CFRunLoopMode mode);
#ifdef __BLOCKS__
CF_EXPORT void CFRunLoopPerformBlock(CFRunLoopRef r, CFTypeRef mode, void (^block)(void));
#endif
typedef struct { CFIndex version; void *info; const void *(*retain)(const void *); void (*release)(const void *); CFStringRef (*copyDescription)(const void *); } CFRunLoopObserverContext;
typedef void (*CFRunLoopObserverCallBack)(CFRunLoopObserverRef o, CFRunLoopActivity activity, void *info);
CF_EXPORT CFRunLoopObserverRef CFRunLoopObserverCreate(CFAllocatorRef a, CFOptionFlags activities, Boolean repeats, CFIndex order, CFRunLoopObserverCallBack call, CFRunLoopObserverContext *context) CF_RETURNS_RETAINED;
#ifdef __BLOCKS__
CF_EXPORT CFRunLoopObserverRef CFRunLoopObserverCreateWithHandler(CFAllocatorRef a, CFOptionFlags activities, Boolean repeats, CFIndex order, void (^block)(CFRunLoopObserverRef o, CFRunLoopActivity activity)) CF_RETURNS_RETAINED;
#endif
/// The mode is ignored: observers run in every mode.
CF_EXPORT void CFRunLoopAddObserver(CFRunLoopRef r, CFRunLoopObserverRef o, CFRunLoopMode mode);
CF_EXPORT void CFRunLoopRemoveObserver(CFRunLoopRef r, CFRunLoopObserverRef o, CFRunLoopMode mode);
CF_EXPORT void CFRunLoopObserverInvalidate(CFRunLoopObserverRef o);
CF_EXPORT Boolean CFRunLoopObserverIsValid(CFRunLoopObserverRef o);
// Sources that code signals itself (version 0). There are no Mach port sources.
typedef struct SIM_CF(id) __CFRunLoopSource *CFRunLoopSourceRef;
typedef struct {
  CFIndex version; void *info; const void *(*retain)(const void *); void (*release)(const void *); CFStringRef (*copyDescription)(const void *);
  Boolean (*equal)(const void *, const void *); CFHashCode (*hash)(const void *);
  void (*schedule)(void *info, CFRunLoopRef r, CFRunLoopMode mode); void (*cancel)(void *info, CFRunLoopRef r, CFRunLoopMode mode); void (*perform)(void *info);
} CFRunLoopSourceContext;
CF_EXPORT CFRunLoopSourceRef CFRunLoopSourceCreate(CFAllocatorRef a, CFIndex order, CFRunLoopSourceContext *context) CF_RETURNS_RETAINED;
CF_EXPORT void CFRunLoopAddSource(CFRunLoopRef r, CFRunLoopSourceRef s, CFRunLoopMode mode);
CF_EXPORT void CFRunLoopRemoveSource(CFRunLoopRef r, CFRunLoopSourceRef s, CFRunLoopMode mode);
CF_EXPORT Boolean CFRunLoopContainsSource(CFRunLoopRef r, CFRunLoopSourceRef s, CFRunLoopMode mode);
CF_EXPORT void CFRunLoopSourceSignal(CFRunLoopSourceRef s);
CF_EXPORT void CFRunLoopSourceInvalidate(CFRunLoopSourceRef s);
CF_EXPORT Boolean CFRunLoopSourceIsValid(CFRunLoopSourceRef s);
/// iOS 18.0's.
CF_EXPORT const double kCFCoreFoundationVersionNumber;
#define kCFCoreFoundationVersionNumber_iOS_10_0 1348
#define kCFCoreFoundationVersionNumber_iOS_11_0 1443.00

typedef const struct SIM_CF(NSLocale) __CFLocale *CFLocaleRef;
CF_EXPORT CFLocaleRef CFLocaleCopyCurrent(void) CF_RETURNS_RETAINED;
// The keys are those of NSLocale.
#define kCFLocaleIdentifier ((__bridge CFStringRef)NSLocaleIdentifier)
#define kCFLocaleLanguageCode ((__bridge CFStringRef)NSLocaleLanguageCode)
#define kCFLocaleCountryCode ((__bridge CFStringRef)NSLocaleCountryCode)
#define kCFLocaleScriptCode ((__bridge CFStringRef)NSLocaleScriptCode)
#define kCFLocaleVariantCode ((__bridge CFStringRef)NSLocaleVariantCode)
#define kCFLocaleCalendar ((__bridge CFStringRef)NSLocaleCalendar)
#define kCFLocaleUsesMetricSystem ((__bridge CFStringRef)NSLocaleUsesMetricSystem)
#define kCFLocaleMeasurementSystem ((__bridge CFStringRef)NSLocaleMeasurementSystem)
#define kCFLocaleDecimalSeparator ((__bridge CFStringRef)NSLocaleDecimalSeparator)
#define kCFLocaleGroupingSeparator ((__bridge CFStringRef)NSLocaleGroupingSeparator)
#define kCFLocaleCurrencySymbol ((__bridge CFStringRef)NSLocaleCurrencySymbol)
#define kCFLocaleCurrencyCode ((__bridge CFStringRef)NSLocaleCurrencyCode)
CF_EXPORT CFLocaleRef CFLocaleCreate(CFAllocatorRef a, CFStringRef identifier) CF_RETURNS_RETAINED;
CF_EXPORT CFStringRef CFLocaleGetIdentifier(CFLocaleRef locale);

typedef struct SIM_CF(NSBundle) __CFBundle *CFBundleRef;
CF_EXPORT CFBundleRef CFBundleGetMainBundle(void);
CF_EXPORT CFBundleRef CFBundleGetBundleWithIdentifier(CFStringRef identifier);
CF_EXPORT CFStringRef CFBundleGetIdentifier(CFBundleRef bundle);
CF_EXPORT CFTypeRef CFBundleGetValueForInfoDictionaryKey(CFBundleRef bundle, CFStringRef key);
CF_EXPORT CFDictionaryRef CFBundleGetInfoDictionary(CFBundleRef bundle);
CF_EXPORT CFURLRef CFBundleCopyResourceURL(CFBundleRef bundle, CFStringRef name, CFStringRef type, CFStringRef folder) CF_RETURNS_RETAINED;
CF_EXPORT const CFStringRef kCFBundleVersionKey, kCFBundleNameKey, kCFBundleIdentifierKey, kCFBundleExecutableKey;
/// NULL unless the encoding is UTF-8 or ASCII. The text lasts until the autorelease pool ends.
CF_EXPORT const char *CFStringGetCStringPtr(CFStringRef s, CFStringEncoding encoding);

// Splitting text into words, sentences, paragraphs and lines
typedef struct SIM_CF(id) __CFStringTokenizer *CFStringTokenizerRef;
enum {
  kCFStringTokenizerUnitWord = 0, kCFStringTokenizerUnitSentence = 1, kCFStringTokenizerUnitParagraph = 2,
  kCFStringTokenizerUnitLineBreak = 3, kCFStringTokenizerUnitWordBoundary = 4,
  kCFStringTokenizerAttributeLatinTranscription = 1UL << 16, kCFStringTokenizerAttributeLanguage = 1UL << 17,
};
typedef CF_OPTIONS(CFOptionFlags, CFStringTokenizerTokenType) {
  kCFStringTokenizerTokenNone = 0, kCFStringTokenizerTokenNormal = 1, kCFStringTokenizerTokenHasSubTokensMask = 1UL << 1,
  kCFStringTokenizerTokenHasDerivedSubTokensMask = 1UL << 2, kCFStringTokenizerTokenHasHasNumbersMask = 1UL << 3,
  kCFStringTokenizerTokenHasNonLettersMask = 1UL << 4, kCFStringTokenizerTokenIsCJWordMask = 1UL << 5,
};
CF_EXPORT CFStringTokenizerRef CFStringTokenizerCreate(CFAllocatorRef a, CFStringRef string, CFRange range, CFOptionFlags options, CFLocaleRef locale) CF_RETURNS_RETAINED;
CF_EXPORT void CFStringTokenizerSetString(CFStringTokenizerRef t, CFStringRef string, CFRange range);
CF_EXPORT CFStringTokenizerTokenType CFStringTokenizerGoToTokenAtIndex(CFStringTokenizerRef t, CFIndex index);
CF_EXPORT CFStringTokenizerTokenType CFStringTokenizerAdvanceToNextToken(CFStringTokenizerRef t);
CF_EXPORT CFRange CFStringTokenizerGetCurrentTokenRange(CFStringTokenizerRef t);
/// The Latin transcription, or NULL. The language isn't worked out, so asking for it gives NULL.
CF_EXPORT CFTypeRef CFStringTokenizerCopyCurrentTokenAttribute(CFStringTokenizerRef t, CFOptionFlags attribute) CF_RETURNS_RETAINED;

#pragma clang arc_cf_code_audited end

#pragma clang arc_cf_code_audited begin
/// Takes the names below, or any ICU transform.
CF_EXPORT Boolean CFStringTransform(CFMutableStringRef s, CFRange *range, CFStringRef transform, Boolean reverse);
CF_EXPORT const CFStringRef kCFStringTransformStripCombiningMarks, kCFStringTransformStripDiacritics, kCFStringTransformToLatin, kCFStringTransformFullwidthHalfwidth, kCFStringTransformLatinKatakana, kCFStringTransformLatinHiragana,
    kCFStringTransformHiraganaKatakana, kCFStringTransformMandarinLatin, kCFStringTransformLatinHangul, kCFStringTransformLatinArabic, kCFStringTransformLatinHebrew, kCFStringTransformLatinThai, kCFStringTransformLatinCyrillic,
    kCFStringTransformLatinGreek, kCFStringTransformToXMLHex, kCFStringTransformToUnicodeName;
#ifndef __swift__  // Swift has its own
/// As they are written, with their escapes. NULL if there is none.
CF_EXPORT CFStringRef CFURLCopyPath(CFURLRef url) CF_RETURNS_RETAINED;
CF_EXPORT CFStringRef CFURLCopyQueryString(CFURLRef url, CFStringRef leave) CF_RETURNS_RETAINED;
#endif
CF_EXPORT CFStringRef CFURLCreateStringByAddingPercentEscapes(CFAllocatorRef a, CFStringRef s, CFStringRef leave, CFStringRef escape, CFStringEncoding encoding) CF_RETURNS_RETAINED;
CF_EXPORT CFStringRef CFURLCreateStringByReplacingPercentEscapes(CFAllocatorRef a, CFStringRef s, CFStringRef leave) CF_RETURNS_RETAINED;
CF_EXPORT CFStringRef CFURLCreateStringByReplacingPercentEscapesUsingEncoding(CFAllocatorRef a, CFStringRef s, CFStringRef leave, CFStringEncoding encoding) CF_RETURNS_RETAINED;
#pragma clang arc_cf_code_audited end
#include <libkern/OSByteOrder.h>
#include <CoreFoundation/CFSocket.h>
#include <CoreFoundation/CFStream.h>
#include <CoreFoundation/CFText.h>
#endif  // SIM_SWIFT_CORE_FOUNDATION
#endif

// Core Graphics functions that take CF types. CoreGraphics.h itself only knows Foundation, so when Clang builds Foundation as a
// module, with this header in it, they can't be a part of it.
#if __has_feature(modules)
#define SIM_IN_FOUNDATION __building_module(Foundation)
#else
#define SIM_IN_FOUNDATION 0
#endif
#if defined(__OBJC__) && !defined(SIM_SWIFT_CORE_FOUNDATION) && !SIM_IN_FOUNDATION && !defined(SIM_CORE_FOUNDATION_GRAPHICS)
#define SIM_CORE_FOUNDATION_GRAPHICS
#import <CoreGraphics/CoreGraphics.h>
#define CGDataProviderCreateWithCFData(d) CGDataProviderCreateWithNSData((__bridge NSData *)(CFDataRef)(d))
#define CGDataProviderCreateWithURL(u) CGDataProviderCreateWithNSData([NSData dataWithContentsOfURL:(__bridge NSURL *)(CFURLRef)(u)])
#define CGDataProviderCreateWithFilename(name) CGDataProviderCreateWithNSData([NSData dataWithContentsOfFile:[NSFileManager.defaultManager stringWithFileSystemRepresentation:(name) length:strlen(name)]])
#define CGDataProviderCopyData(p) ((__bridge_retained CFDataRef)CGDataProviderCopyNSData(p))
// Core Graphics' own declaration takes the colors as an NSArray; apps also pass a CFArray.
static inline __attribute__((overloadable)) CF_RETURNS_RETAINED CGGradientRef CGGradientCreateWithColors(CGColorSpaceRef space, CFArrayRef colors, const CGFloat *locations) {
  return CGGradientCreateWithColors(space, (__bridge NSArray *)colors, locations);
}
#ifndef __swift__  // Swift has its own
typedef CF_ENUM(CFIndex, CFNumberFormatterStyle) {
  kCFNumberFormatterNoStyle = 0, kCFNumberFormatterDecimalStyle = 1, kCFNumberFormatterCurrencyStyle = 2, kCFNumberFormatterPercentStyle = 3, kCFNumberFormatterScientificStyle = 4,
  kCFNumberFormatterSpellOutStyle = 5, kCFNumberFormatterOrdinalStyle = 6, kCFNumberFormatterCurrencyISOCodeStyle = 8, kCFNumberFormatterCurrencyPluralStyle = 9, kCFNumberFormatterCurrencyAccountingStyle = 10
};
typedef CF_OPTIONS(CFOptionFlags, CFCalendarUnit) {
  kCFCalendarUnitEra = 1 << 1, kCFCalendarUnitYear = 1 << 2, kCFCalendarUnitMonth = 1 << 3, kCFCalendarUnitDay = 1 << 4, kCFCalendarUnitHour = 1 << 5, kCFCalendarUnitMinute = 1 << 6,
  kCFCalendarUnitSecond = 1 << 7, kCFCalendarUnitWeekday = 1 << 9, kCFCalendarUnitWeekdayOrdinal = 1 << 10, kCFCalendarUnitQuarter = 1 << 11, kCFCalendarUnitWeekOfMonth = 1 << 12,
  kCFCalendarUnitWeekOfYear = 1 << 13, kCFCalendarUnitYearForWeekOfYear = 1 << 14
};
typedef CF_ENUM(CFIndex, CFDateFormatterStyle) {
  kCFDateFormatterNoStyle = 0, kCFDateFormatterShortStyle = 1, kCFDateFormatterMediumStyle = 2, kCFDateFormatterLongStyle = 3, kCFDateFormatterFullStyle = 4
};
#endif
#endif
