// What Apple's Foundation declares and GNUstep's headers don't, for Objective-C code and for Swift that imports such code.
// Written from Apple's public documentation. AppleNames.m has the implementations.
#pragma once
#include <strings.h>  // bzero
/// BOOL is a small number here, as on Apple's Intel machines, and no C bool.
#ifndef OBJC_BOOL_IS_BOOL
#define OBJC_BOOL_IS_BOOL 0
#define OBJC_BOOL_IS_CHAR 1
#endif
#if __has_include(<os/base.h>)
#include <os/base.h>  // OS_USED and the like
#endif
#import <Foundation/NSArray.h>
#import <Foundation/NSCalendar.h>
#import <Foundation/NSData.h>
#import <Foundation/NSDate.h>
#import <Foundation/NSDateFormatter.h>
#import <Foundation/NSError.h>
#import <Foundation/NSFileManager.h>
#import <Foundation/NSKeyedArchiver.h>
#import <Foundation/NSLocale.h>
#import <Foundation/NSOperation.h>
#import <Foundation/NSStream.h>
#import <Foundation/NSURL.h>
#import <Foundation/NSURLCredential.h>
#import <Foundation/NSURLProtectionSpace.h>
#import <Foundation/NSURLRequest.h>
#import <Foundation/NSURLResponse.h>
#import <Foundation/NSURLSession.h>
#import <Foundation/NSValueTransformer.h>
#import <Foundation/NSBundle.h>
#import <Foundation/NSProcessInfo.h>
#import <Foundation/NSTimer.h>
#import <Foundation/NSUndoManager.h>

// On Linux clang takes every `@available(iOS 27, *)` as true. Here it becomes `@"iOS 27, *".simRunsHere`, which asks which iOS the app
// runs as, so that an app with the look of iOS 18 takes the way that it takes there. A call without arguments stays as it is.
#if defined(__OBJC__) && !defined(available)
@interface NSString (SIMVersionCheck)
@property(nonatomic, readonly) BOOL simRunsHere;
@end
#define SIM_VERSION_TEXT(...) #__VA_ARGS__
#define available(...) SIM_VERSION_TEXT(__VA_ARGS__).simRunsHere
#endif

// Which iOS versions have a name. Everything here is new enough.
#ifndef NS_EXTENSION_UNAVAILABLE_IOS
#define NS_AVAILABLE_IOS(...)
#define NS_CLASS_AVAILABLE_IOS(...)
#define NS_ENUM_AVAILABLE_IOS(...)
#define NS_DEPRECATED_IOS(...)
#define NS_EXTENSION_UNAVAILABLE_IOS(...)
#endif
enum {  // newer than GNUstep's
  NSURLErrorBackgroundSessionRequiresSharedContainer = -995, NSURLErrorBackgroundSessionInUseByAnotherProcess = -996, NSURLErrorBackgroundSessionWasDisconnected = -997,
  NSURLErrorAppTransportSecurityRequiresSecureConnection = -1022, NSURLErrorFileOutsideSafeArea = -1104,
};

#ifndef FOUNDATION_EXTERN
#define FOUNDATION_EXTERN FOUNDATION_EXPORT
#endif
#ifndef __PRAGMA_PUSH_NO_EXTRA_ARG_WARNINGS
#define __PRAGMA_PUSH_NO_EXTRA_ARG_WARNINGS _Pragma("clang diagnostic push") _Pragma("clang diagnostic ignored \"-Wformat-extra-args\"")
#define __PRAGMA_POP_NO_EXTRA_ARG_WARNINGS _Pragma("clang diagnostic pop")
#endif

#pragma clang assume_nonnull begin
typedef NSString *NSErrorUserInfoKey;
typedef NSString *NSURLResourceKey;

#if defined(__swift__) && !defined(SIM_C_CORE_FOUNDATION)
#define SIM_SWIFT_CORE_FOUNDATION 1
// Headers of an app's Objective-C packages mention Core Foundation's types. Swift sees the Foundation classes that they are.
typedef NSString *CFStringRef;
typedef NSMutableString *CFMutableStringRef;
typedef NSData *CFDataRef;
typedef NSArray *CFArrayRef;
typedef NSDictionary *CFDictionaryRef;
typedef NSURL *CFURLRef;
typedef NSError *CFErrorRef;
typedef NSNumber *CFNumberRef, *CFBooleanRef;
typedef NSDate *CFDateRef;
typedef NSInputStream *CFReadStreamRef;
typedef NSOutputStream *CFWriteStreamRef;
typedef const void __attribute__((objc_bridge(id))) *CFTypeRef;  // Swift makes it AnyObject, and functions in headers can cast to it
typedef NSUUID *CFUUIDRef;
typedef long CFIndex;
typedef double CFTimeInterval, CFAbsoluteTime;
typedef unsigned long CFTypeID, CFOptionFlags;
typedef unsigned int CFStringEncoding;
#ifndef CF_RETURNS_RETAINED
#ifdef __swift__  // Pixel buffers are objects for Swift.
#define CF_RETURNS_RETAINED __attribute__((cf_returns_retained)) __attribute__((ns_returns_retained))
#else
#define CF_RETURNS_RETAINED __attribute__((cf_returns_retained))
#endif
#define CF_RETURNS_NOT_RETAINED __attribute__((cf_returns_not_retained))
#endif
@class CIImage, CIFilter, CIColor, CIContext;
#endif
@interface NSValue (AppleNames)
/// Raises if the value isn't of that size.
- (void)getValue:(void *)value size:(NSUInteger)size;
@end
@interface NSArray (AppleNames)
- (BOOL)writeToURL:(NSURL *)url error:(NSError **)error;
@end
@interface NSDictionary (AppleNames)
- (BOOL)writeToURL:(NSURL *)url error:(NSError **)error;
@end
@interface NSOutputStream (AppleNames)
- (nullable instancetype)initWithURL:(NSURL *)url append:(BOOL)shouldAppend;
@end
@interface NSCalendar (AppleNames)
- (NSDateComponents *)components:(NSCalendarUnit)units fromDateComponents:(NSDateComponents *)start toDateComponents:(NSDateComponents *)end options:(NSCalendarOptions)options __attribute__((swift_name("components(_:from:to:options:)")));
@end
// A Swift class. Swift finds the original through this attribute when it reads an app's header that mentions it.
// Its parent is Swift's ValueTransformer, not GNUstep's.
__attribute__((external_source_symbol(language="Swift", defined_in="Foundation", generated_declaration)))
@interface NSSecureUnarchiveFromDataTransformer : NSValueTransformer
@property (class, readonly, copy) NSArray<Class> *allowedTopLevelClasses;
@end
#define SIM_FOUNDATION_ENUMERATES_ATTRIBUTES 1  // UIKit has the code.
#ifndef __swift__  // Swift code of this module has these
typedef NS_OPTIONS(NSUInteger, NSAttributedStringEnumerationOptions) {
  NSAttributedStringEnumerationReverse = 1 << 1, NSAttributedStringEnumerationLongestEffectiveRangeNotRequired = 1 << 20,
};
@interface NSAttributedString (SIMEnumeration)
/// The block may change the string's attributes, or its characters after the current range.
- (void)enumerateAttributesInRange:(NSRange)range options:(NSAttributedStringEnumerationOptions)options usingBlock:(void(NS_NOESCAPE ^)(NSDictionary<NSString *, id> *attributes, NSRange range, BOOL *stop))block;
- (void)enumerateAttribute:(NSString *)name inRange:(NSRange)range options:(NSAttributedStringEnumerationOptions)options usingBlock:(void(NS_NOESCAPE ^)(id _Nullable value, NSRange range, BOOL *stop))block;
@end
#ifndef __swift__  // StringTransform there
typedef NSString *NSStringTransform;
FOUNDATION_EXPORT NSStringTransform const NSStringTransformLatinToKatakana, NSStringTransformLatinToHiragana, NSStringTransformLatinToHangul, NSStringTransformLatinToArabic, NSStringTransformLatinToHebrew, NSStringTransformLatinToThai, NSStringTransformLatinToCyrillic, NSStringTransformLatinToGreek, NSStringTransformToLatin, NSStringTransformMandarinToLatin, NSStringTransformHiraganaToKatakana, NSStringTransformFullwidthToHalfwidth, NSStringTransformToXMLHex, NSStringTransformToUnicodeName, NSStringTransformStripCombiningMarks, NSStringTransformStripDiacritics;
@interface NSString (NSStringTransform)
- (nullable NSString *)stringByApplyingTransform:(NSStringTransform)transform reverse:(BOOL)reverse;
@end
@interface NSMutableString (NSStringTransform)
- (BOOL)applyTransform:(NSStringTransform)transform reverse:(BOOL)reverse range:(NSRange)range updatedRange:(nullable NSRangePointer)resultingRange;
@end
#endif
@interface NSString (AppleNames)
- (NSComparisonResult)localizedStandardCompare:(NSString *)string;
- (NSString *)uppercaseStringWithLocale:(nullable NSLocale *)locale;
- (NSString *)lowercaseStringWithLocale:(nullable NSLocale *)locale;
- (NSString *)capitalizedStringWithLocale:(nullable NSLocale *)locale;
@end
@interface NSDateFormatter (AppleNames)
- (void)setLocalizedDateFormatFromTemplate:(NSString *)dateFormatTemplate;
@end
@interface NSFileManager (AppleNames)
- (nullable NSURL *)containerURLForSecurityApplicationGroupIdentifier:(NSString *)groupIdentifier;
@property (readonly, copy) NSURL *temporaryDirectory;
@end
#endif
/// In the calendar's own language, without changing its first weekday: Sunday always comes first.
@interface NSCalendar (AppleSymbols)
@property(readonly, copy) NSArray<NSString *> *weekdaySymbols, *shortWeekdaySymbols, *veryShortWeekdaySymbols, *standaloneWeekdaySymbols,
    *shortStandaloneWeekdaySymbols, *veryShortStandaloneWeekdaySymbols, *monthSymbols, *shortMonthSymbols, *veryShortMonthSymbols,
    *standaloneMonthSymbols, *shortStandaloneMonthSymbols, *veryShortStandaloneMonthSymbols, *eraSymbols, *longEraSymbols,
    *quarterSymbols, *shortQuarterSymbols, *standaloneQuarterSymbols, *shortStandaloneQuarterSymbols;
@property(readonly, copy) NSString *AMSymbol, *PMSymbol;
@end
@interface NSLocale (AppleNames)
@property(readonly, copy, nullable) NSString *currencyCode;
@property(readonly, copy) NSString *currencySymbol;
@end
@interface NSBundle (AppleNames)
/// Where the App Store would put a receipt. There is never one.
@property(readonly, copy, nullable) NSURL *appStoreReceiptURL;
@end
@interface NSURLCache (AppleNames)
- (void)getCachedResponseForDataTask:(NSURLSessionDataTask *)dataTask completionHandler:(void (^)(NSCachedURLResponse *_Nullable cachedResponse))completionHandler __attribute__((swift_name("getCachedResponse(for:completionHandler:)")));
@end
@interface NSURLSessionDownloadTask (AppleNames)
/// There is never anything to resume from.
- (void)cancelByProducingResumeData:(void (^)(NSData *_Nullable resumeData))completionHandler __attribute__((swift_name("cancel(byProducingResumeData:)"), swift_async_name("cancelByProducingResumeData()")));
@end

@interface NSURLSession (AppleNames)
/// Made for code that passes the call on. Nothing here talks over a bare connection, so the task ends with "unsupported URL".
- (NSURLSessionStreamTask *)streamTaskWithHostName:(NSString *)hostname port:(NSInteger)port __attribute__((swift_name("streamTask(withHostName:port:)")));
@end

/// Where an answer came from
typedef NS_ENUM(NSInteger, NSURLSessionTaskMetricsResourceFetchType) {
  NSURLSessionTaskMetricsResourceFetchTypeUnknown, NSURLSessionTaskMetricsResourceFetchTypeNetworkLoad,
  NSURLSessionTaskMetricsResourceFetchTypeServerPush, NSURLSessionTaskMetricsResourceFetchTypeLocalCache
} __attribute__((swift_name("NSURLSessionTaskMetrics.ResourceFetchType")));

@interface NSExpression (AppleNames)
+ (NSExpression *)expressionForConditional:(NSPredicate *)predicate trueExpression:(NSExpression *)trueExpression falseExpression:(NSExpression *)falseExpression;
@property(readonly, copy) NSExpression *trueExpression, *falseExpression;
@end

/// The times of one request. Only its start and end are measured.
__attribute__((swift_name("URLSessionTaskTransactionMetrics"))) GS_EXPORT_CLASS
@interface NSURLSessionTaskTransactionMetrics : NSObject
@property(copy, readonly) NSURLRequest *request;
@property(copy, readonly, nullable) NSURLResponse *response;
@property(copy, readonly, nullable) NSDate *fetchStartDate, *domainLookupStartDate, *domainLookupEndDate, *connectStartDate, *secureConnectionStartDate,
    *secureConnectionEndDate, *connectEndDate, *requestStartDate, *requestEndDate, *responseStartDate, *responseEndDate;
@property(copy, readonly, nullable) NSString *networkProtocolName;
@property(readonly, getter=isProxyConnection) BOOL proxyConnection;
@property(readonly, getter=isReusedConnection) BOOL reusedConnection;
@property(readonly, getter=isCellular) BOOL cellular;
@property(readonly, getter=isExpensive) BOOL expensive;
@property(readonly, getter=isConstrained) BOOL constrained;
@property(readonly, getter=isMultipath) BOOL multipath;
@property(readonly) NSURLSessionTaskMetricsResourceFetchType resourceFetchType;
/// Only the bodies are counted.
@property(readonly) int64_t countOfRequestHeaderBytesSent, countOfRequestBodyBytesSent, countOfRequestBodyBytesBeforeEncoding,
    countOfResponseHeaderBytesReceived, countOfResponseBodyBytesReceived, countOfResponseBodyBytesAfterDecoding;
@property(copy, readonly, nullable) NSString *localAddress, *remoteAddress;
@end
__attribute__((swift_name("URLSessionTaskMetrics"))) GS_EXPORT_CLASS
@interface NSURLSessionTaskMetrics : NSObject
@property(copy, readonly) NSArray<NSURLSessionTaskTransactionMetrics *> *transactionMetrics;
@property(copy, readonly) NSDateInterval *taskInterval;
@property(readonly) NSUInteger redirectCount;
@end

// A macro, which Swift reads as a constant too
#define NSMultipleUnderlyingErrorsKey @"NSMultipleUnderlyingErrorsKey"
@interface NSBundle (AppleNames)
/// Where the App Store would put a receipt. There is never one.
@property(readonly, copy, nullable) NSURL *appStoreReceiptURL;
@end
@interface NSURLProtocol (AppleNames)
+ (void)removePropertyForKey:(NSString *)key inRequest:(NSMutableURLRequest *)request;
@end
#ifndef __swift__  // Swift's Foundation has its own form of these.
typedef NSUInteger NSDataWritingOptions;  // NSData.h has NSDataWritingAtomic
enum { NSDataWritingWithoutOverwriting = 2, NSDataWritingFileProtectionNone = 0x10000000, NSDataWritingFileProtectionComplete = 0x20000000,
  NSDataWritingFileProtectionCompleteUnlessOpen = 0x30000000, NSDataWritingFileProtectionCompleteUntilFirstUserAuthentication = 0x40000000,
  NSDataWritingFileProtectionMask = 0xf0000000 };
@interface NSKeyedUnarchiver (AppleNames)
- (nullable instancetype)initForReadingFromData:(NSData *)data error:(NSError *_Nullable *_Nullable)error;
/// Always nil: what can't be read raises an exception.
@property(readonly, copy, nullable) NSError *error;
@end
@interface NSKeyedArchiver (AppleNames)
- (instancetype)initRequiringSecureCoding:(BOOL)requiresSecureCoding;
/// What was archived. Asking for it ends the archive.
@property(readonly, strong) NSData *encodedData;
@property(readonly, copy, nullable) NSError *error;
@end
// Older code asks these for the system's version. As in FoundationAdditions, Foundation is the one of iOS 18.
static const double NSFoundationVersionNumber __attribute__((unused)) = 3208.0;
#define NSFoundationVersionNumber_iOS_6_0 993.00
#define NSFoundationVersionNumber_iOS_6_1 993.00
#define NSFoundationVersionNumber_iOS_7_0 1047.20
#define NSFoundationVersionNumber_iOS_7_1 1047.25
#define NSFoundationVersionNumber_iOS_8_0 1140.11
#define NSFoundationVersionNumber_iOS_8_1 1141.1
#define NSFoundationVersionNumber_iOS_8_2 1142.14
#define NSFoundationVersionNumber_iOS_8_3 1144.17
#define NSFoundationVersionNumber_iOS_8_4 1144.17
#define NSFoundationVersionNumber_iOS_8_x_Max 1199
#define NSFoundationVersionNumber_iOS_9_0 1240.1
#define NSFoundationVersionNumber_iOS_9_x_Max 1299
typedef NSQualityOfService NSOperationQualityOfService;
enum { NSOperationQualityOfServiceUserInteractive = NSQualityOfServiceUserInteractive, NSOperationQualityOfServiceUserInitiated = NSQualityOfServiceUserInitiated,
  NSOperationQualityOfServiceUtility = NSQualityOfServiceUtility, NSOperationQualityOfServiceBackground = NSQualityOfServiceBackground };
@interface NSCoder (AppleNames)
/// An archive that can't be read gives nil and an error, not an exception.
- (nullable id)decodeTopLevelObjectForKey:(NSString *)key error:(NSError *_Nullable *_Nullable)error;
@end
FOUNDATION_EXPORT NSString *const NSKeyedArchiveRootObjectKey;
/// What failed, as one sentence
FOUNDATION_EXPORT NSString *const NSLocalizedFailureErrorKey;
typedef struct { NSInteger majorVersion, minorVersion, patchVersion; } NSOperatingSystemVersion;
@interface NSProcessInfo (AppleNames)
/// The iOS version that UIKit shows apps, or 18.0 without UIKit.
@property(readonly) NSOperatingSystemVersion operatingSystemVersion;
- (BOOL)isOperatingSystemAtLeastVersion:(NSOperatingSystemVersion)version;
@property(readonly, getter=isiOSAppOnMac) BOOL iOSAppOnMac;
@property(readonly, getter=isMacCatalystApp) BOOL macCatalystApp;
@property(readonly, getter=isLowPowerModeEnabled) BOOL lowPowerModeEnabled;
@end
@interface NSTimer (AppleNames)
/// Kept, and otherwise ignored: timers fire on time.
@property NSTimeInterval tolerance;
@end
@interface NSURLRequest (AppleNames)
@property(readonly) BOOL allowsCellularAccess, allowsExpensiveNetworkAccess, allowsConstrainedNetworkAccess;
@end
FOUNDATION_EXPORT NSString *const NSURLSessionDownloadTaskResumeData;
FOUNDATION_EXPORT NSString *const NSURLErrorBackgroundTaskCancelledReasonKey;
typedef enum __attribute__((enum_extensibility(open))) tls_protocol_version_t : uint16_t {
  tls_protocol_version_TLSv10 = 0x0301, tls_protocol_version_TLSv11 = 0x0302, tls_protocol_version_TLSv12 = 0x0303, tls_protocol_version_TLSv13 = 0x0304
} tls_protocol_version_t;
@interface NSURLSessionConfiguration (AppleNames)
/// Kept, and otherwise ignored: the system's library asks for TLS 1.2 or later.
@property tls_protocol_version_t TLSMinimumSupportedProtocolVersion, TLSMaximumSupportedProtocolVersion;
@end
@interface NSMutableURLRequest (AppleNames)
/// Kept for source compatibility: every request has a connection of its own turn.
@property BOOL HTTPShouldUsePipelining;
/// Kept, and otherwise ignored: the simulated device is on Wi-Fi.
@property BOOL allowsCellularAccess, allowsExpensiveNetworkAccess, allowsConstrainedNetworkAccess;
@end
/// Certificates are checked by the system's library before an app is asked, so there is never one to look at.
typedef struct __attribute__((objc_bridge(id))) __SecTrust *SecTrustRef;
@interface NSURLProtectionSpace (AppleNames)
@property(readonly, nullable) SecTrustRef serverTrust;
@end
@interface NSURLCredential (AppleNames)
+ (NSURLCredential *)credentialForTrust:(nullable SecTrustRef)trust;
@end
#else
@interface NSCoder (AppleNames)  // implemented in AppleNames.m, because Swift can't catch the exceptions
- (nullable id)decodeTopLevelObjectForKey:(nonnull NSString *)key error:(NSError *_Nullable *_Nullable)error;
@end
// Swift's Data.ReadingOptions and WritingOptions are types of the Swift module, which a header can't name.
typedef NSUInteger NSDataReadingOptions, NSDataWritingOptions;
#endif
/// After a group of changes was closed, but not while undoing or redoing. Documents take it for a change.
extern NSNotificationName const NSUndoManagerDidCloseUndoGroupNotification;
/// Changes that may be lost when a document closes, such as scrolling. For the open group, or the last one.
@interface NSUndoManager (SIMDiscardable)
- (void)setActionIsDiscardable:(BOOL)discardable;
@property(readonly) BOOL undoActionIsDiscardable, redoActionIsDiscardable;
@end
#pragma clang assume_nonnull end

// Older code spells _Nonnull this way. glibc has a macro of the same name with an argument, so its headers that use it go first.
#include <dirent.h>
#include <fcntl.h>
#include <glob.h>
#include <grp.h>
#include <ifaddrs.h>
#include <locale.h>
#include <math.h>
#include <netdb.h>
#include <poll.h>
#include <pthread.h>
#include <pwd.h>
#include <sched.h>
#include <semaphore.h>
#include <signal.h>
#include <spawn.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <sys/socket.h>
#include <sys/stat.h>
#include <sys/statvfs.h>
#include <sys/time.h>
#include <sys/uio.h>
#include <sys/wait.h>
#include <sys/xattr.h>
#include <syslog.h>
#include <termios.h>
// Objective-C code doesn't get <termios.h> from Apple's Foundation, and names things B0 (a filter's first number).
#undef B0
#include <time.h>
#include <unistd.h>
#include <utime.h>
#include <wchar.h>
#include <dlfcn.h>
#include <ftw.h>
#include <getopt.h>
#include <nl_types.h>
#include <aio.h>
#include <mqueue.h>
#include <execinfo.h>
#include <sys/timex.h>
#include <sys/statfs.h>
#include <sys/signalfd.h>
#include <sys/epoll.h>
#include <sys/resource.h>
#import <Foundation/SIMAppleMacros.h>  // after glibc, which has fields named __used
// For Swift, get-objc-compiler.sh gives glibc's macro on the command line, so that no module but this one exports it.
#undef __nonnull
#define __nonnull _Nonnull
#define __nullable _Nullable
#define __null_unspecified _Null_unspecified

// Property lists that say why they can't be read or written
@interface NSDictionary (SIMListErrors)
+ (nullable instancetype)dictionaryWithContentsOfURL:(nonnull NSURL *)url error:(NSError *_Nullable *_Nullable)error;
- (nullable instancetype)initWithContentsOfURL:(nonnull NSURL *)url error:(NSError *_Nullable *_Nullable)error;
- (BOOL)writeToURL:(nonnull NSURL *)url error:(NSError *_Nullable *_Nullable)error;
@end
@interface NSArray (SIMListErrors)
+ (nullable instancetype)arrayWithContentsOfURL:(nonnull NSURL *)url error:(NSError *_Nullable *_Nullable)error;
- (nullable instancetype)initWithContentsOfURL:(nonnull NSURL *)url error:(NSError *_Nullable *_Nullable)error;
- (BOOL)writeToURL:(nonnull NSURL *)url error:(NSError *_Nullable *_Nullable)error;
@end

/// A port that only keeps a run loop going, which is what apps make them for
@interface NSMachPort : NSPort
@end
@interface NSOperation (AppleNames)
@property(copy, nullable) NSString *name;
@end
@interface NSError (AppleNames)
@property(readonly, copy, nullable) NSString *helpAnchor;
@end
#if !defined(__swift__) && defined(__x86_64__)
#include <objc/runtime.h>
// forwarding.S. A method with this implementation always goes to -forwardInvocation:.
FOUNDATION_EXPORT id _objc_msgForward(id receiver, SEL selector, ...);
FOUNDATION_EXPORT void _objc_msgForward_stret(id receiver, SEL selector, ...);
FOUNDATION_EXPORT id objc_msgSendSuper(struct objc_super *super, SEL selector, ...);
FOUNDATION_EXPORT void objc_msgSendSuper_stret(struct objc_super *super, SEL selector, ...);
#endif
NS_ASSUME_NONNULL_BEGIN
@interface NSObject (NSErrorRecoveryAttempting)
- (BOOL)attemptRecoveryFromError:(NSError *)error optionIndex:(NSUInteger)recoveryOptionIndex;
- (void)attemptRecoveryFromError:(NSError *)error optionIndex:(NSUInteger)recoveryOptionIndex delegate:(nullable id)delegate didRecoverSelector:(nullable SEL)didRecoverSelector contextInfo:(nullable void *)contextInfo NS_SWIFT_NAME(attemptRecovery(fromError:optionIndex:delegate:didRecoverSelector:contextInfo:));
@end
NS_ASSUME_NONNULL_END
NS_ASSUME_NONNULL_BEGIN
@interface NSObject (AppleDebugDescription)
@property(readonly, copy) NSString *debugDescription;
@end
NS_ASSUME_NONNULL_END
// Guesses the encoding of text that says nothing about it.
typedef NSString *NSStringEncodingDetectionOptionsKey __attribute__((swift_wrapper(struct))) __attribute__((swift_name("StringEncodingDetectionOptionsKey")));
FOUNDATION_EXPORT NSStringEncodingDetectionOptionsKey const NSStringEncodingDetectionSuggestedEncodingsKey, NSStringEncodingDetectionDisallowedEncodingsKey, NSStringEncodingDetectionUseOnlySuggestedEncodingsKey,
  NSStringEncodingDetectionAllowLossyKey, NSStringEncodingDetectionFromWindowsKey, NSStringEncodingDetectionLossySubstitutionKey, NSStringEncodingDetectionLikelyLanguageKey;
@interface NSString (EncodingDetection)
+ (NSStringEncoding)stringEncodingForData:(NSData *)data encodingOptions:(nullable NSDictionary<NSStringEncodingDetectionOptionsKey, id> *)options convertedString:(NSString *_Nullable *_Nullable)string usedLossyConversion:(nullable BOOL *)lossy;
@end

NS_ASSUME_NONNULL_BEGIN
@interface NSString (AppleBytes)
/// Whole characters only. What didn't fit is in `leftover`.
- (BOOL)getBytes:(nullable void *)buffer maxLength:(NSUInteger)most usedLength:(nullable NSUInteger *)used encoding:(NSStringEncoding)encoding options:(NSStringEncodingConversionOptions)options
           range:(NSRange)range remainingRange:(nullable NSRangePointer)leftover;
@end
NS_ASSUME_NONNULL_END
#ifdef SIM_REGULAR_EXPRESSION_IVARS
// Apple's class has two instance variables that subclasses and categories may use. These make the expression again when they are set.
@interface NSRegularExpression (AppleIvars)
@property(copy, nullable) NSString *sim_pattern;
@property NSRegularExpressionOptions sim_options;
@end
#define _pattern self.sim_pattern
#define _options self.sim_options
#endif
/// What a Swift CollectionDifference is for Objective-C.
@interface NSOrderedCollectionDifference : NSObject
@property (nonatomic, readonly) BOOL hasChanges;
@end
@interface NSOrderedCollectionDifference ()
- (nonnull instancetype)initWithSimChanges:(nonnull id)changes any:(BOOL)any;
@property (nonatomic, readonly, strong, nonnull) id simChanges; // Swift's list, which only Swift reads
@end
// Writes the settings of the app and of its groups to disk, for its widgets and extensions, which are programs of their own.
FOUNDATION_EXPORT void _saveDefaults(void);
@interface NSURL (FileSystemRepresentation)
/// The file's path as C functions take it. It lives as long as the address.
@property (readonly, nonnull) const char *fileSystemRepresentation __attribute__((objc_returns_inner_pointer));
- (BOOL)getFileSystemRepresentation:(nonnull char *)buffer maxLength:(NSUInteger)maxBufferLength;
@end
