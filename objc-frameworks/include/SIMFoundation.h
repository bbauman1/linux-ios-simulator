// What Apple's <Foundation/Foundation.h> brings with it and GNUstep's doesn't. Compile Objective-C apps with
// `-include SIMFoundation.h`. Plain C and C++ files get the target macros, which Apple's system headers define there too.
#pragma once
#ifdef __OBJC__
#include <dispatch/dispatch.h>  // before the target macros, which would send it to Apple's own headers
#endif
#include <TargetConditionals.h>
#include <Availability.h>
#include <strings.h>  // Apple's <string.h> brings bzero
#include <fcntl.h>
// Linux has no command for these. F_GETOWN changes nothing and answers 0, as they do; the database Realm takes any other answer for a failed write.
// What was written survives an app that crashes without them too.
#ifndef F_FULLFSYNC
#define F_FULLFSYNC F_GETOWN
#endif
#ifndef F_BARRIERFSYNC
#define F_BARRIERFSYNC F_GETOWN
#endif
#include <spawn.h>  // has a field named __used
#include <sys/stat.h>  // has fields named __unused on some systems, so it goes first
#ifndef __unused
#define __unused __attribute__((__unused__))
#endif
#ifndef __deprecated_msg
#define __deprecated_msg(msg) __attribute__((__deprecated__(msg)))
#endif
#ifndef __deprecated_enum_msg
#define __deprecated_enum_msg(msg) __attribute__((__deprecated__(msg)))
#endif
#ifndef DEPRECATED_ATTRIBUTE
#define DEPRECATED_ATTRIBUTE __attribute__((__deprecated__))
#define DEPRECATED_MSG_ATTRIBUTE(msg) __attribute__((__deprecated__(msg)))
#endif
#ifndef __deprecated
#define __deprecated __attribute__((__deprecated__))
#endif
#ifndef __unavailable
#define __unavailable __attribute__((__unavailable__))
#endif
#ifndef __used
#define __used __attribute__((__used__))
#endif
#if __clang_major__ < 19  // `@available(iOS 18, visionOS 2, *)` stops an older Clang, which knows this one
#define visionOS driverkit
#endif
#ifdef __OBJC__
#import <Foundation/Foundation.h>
#import <CoreFoundation/CoreFoundation.h>
#include <Security/Security.h>
#import <CFNetwork/CFNetwork.h>  // Apple's Foundation brings it along on iOS.
#include <os/lock.h>
@interface NSRunLoop (SIMCoreFoundation)
- (nonnull CFRunLoopRef)getCFRunLoop;
@end
#ifdef __cplusplus
extern "C" {
#endif
extern NSString *_Nonnull const NSStreamNetworkServiceTypeVoIP, *_Nonnull const NSStreamNetworkServiceTypeVideo, *_Nonnull const NSStreamNetworkServiceTypeBackground, *_Nonnull const NSStreamNetworkServiceTypeVoice,
    *_Nonnull const NSStreamNetworkServiceTypeCallSignaling;
#ifdef __cplusplus
}
#endif
// Apple's runtime finds methods by name alone. libobjc2 also compares the type encoding, so a method
// added at run time with a loosely written encoding ("v:@") would never be called. These use the
// encoding of the method the class already has or inherits.
#include <objc/runtime.h>
#if __has_include(<CoreGraphics/SIMSelectorKeys.h>)
#include <CoreGraphics/SIMSelectorKeys.h>
#endif
#ifdef __cplusplus
extern "C" {
#endif
_Null_unspecified IMP SIMClassReplaceMethod(_Null_unspecified Class cls, _Null_unspecified SEL name, _Null_unspecified IMP imp, const char *_Null_unspecified types);
BOOL SIMClassAddMethod(_Null_unspecified Class cls, _Null_unspecified SEL name, _Null_unspecified IMP imp, const char *_Null_unspecified types);
// Objects of a class with its own retain can be freed with free(), as on Apple's systems.
_Null_unspecified id SIMClassCreateInstance(_Null_unspecified Class cls, size_t extraBytes) __attribute__((ns_returns_retained));
void *_Null_unspecified SIMDestructInstance(_Null_unspecified id object);
_Null_unspecified id SIMObjectDispose(_Null_unspecified id object);
#ifdef __cplusplus
}
#endif
#define class_createInstance SIMClassCreateInstance
#define objc_destructInstance SIMDestructInstance
#define object_dispose SIMObjectDispose
#define class_replaceMethod SIMClassReplaceMethod
#define class_addMethod SIMClassAddMethod
enum { kNilOptions = 0 };
static const int32_t noErr __attribute__((unused)) = 0;  // not an enum: Swift would make it an Int
#define NSMachErrorDomain NSMACHErrorDomain
#ifndef __swift__  // Swift has its own
#if !__has_include(<Foundation/AppleNames.h>)  // which has it, too
static const double NSFoundationVersionNumber __attribute__((unused)) = 3208.0;  // iOS 18's
#endif
#endif
#define NSFoundationVersionNumber_iOS_2_0 678.24
#define NSFoundationVersionNumber_iOS_2_1 678.26
#define NSFoundationVersionNumber_iOS_2_2 678.29
#define NSFoundationVersionNumber_iOS_3_0 678.47
#define NSFoundationVersionNumber_iOS_3_1 678.51
#define NSFoundationVersionNumber_iOS_3_2 678.60
#define NSFoundationVersionNumber_iOS_4_0 751.32
#define NSFoundationVersionNumber_iOS_4_1 751.37
#define NSFoundationVersionNumber_iOS_4_2 751.37
#define NSFoundationVersionNumber_iOS_4_3 751.49
#define NSFoundationVersionNumber_iOS_5_0 881.00
#define NSFoundationVersionNumber_iOS_5_1 890.10
#define NSFoundationVersionNumber_iOS_6_0 992.00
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
@interface NSData (SIMFoundation)
- (nullable instancetype)initWithBase64Encoding:(nonnull NSString *)string;
- (nonnull NSString *)base64Encoding;
@end
#ifndef NSLocalizedStringWithDefaultValue
#define NSLocalizedStringWithDefaultValue(key_, table_, bundle_, value_, comment_) [(bundle_) localizedStringForKey:(key_) value:(value_) table:(table_)]
#endif
typedef NSUInteger NSDataReadingOptions;
enum { NSDataReadingMappedIfSafe = 1, NSDataReadingUncached = 2, NSDataReadingMappedAlways = 8 };
@interface NSData (SIMFoundationURL)
- (nullable instancetype)initWithContentsOfFile:(nonnull NSString *)path options:(NSDataReadingOptions)options error:(NSError *_Nullable *_Nullable)error;
+ (nullable instancetype)dataWithContentsOfFile:(nonnull NSString *)path options:(NSDataReadingOptions)options error:(NSError *_Nullable *_Nullable)error;
+ (nullable instancetype)dataWithContentsOfURL:(nonnull NSURL *)url options:(NSDataReadingOptions)options error:(NSError *_Nullable *_Nullable)error;
- (nullable instancetype)initWithContentsOfURL:(nonnull NSURL *)url options:(NSDataReadingOptions)options error:(NSError *_Nullable *_Nullable)error;
@end
@interface NSTextCheckingResult (SIMFoundation)
+ (nonnull NSTextCheckingResult *)linkCheckingResultWithRange:(NSRange)range URL:(nonnull NSURL *)url;
+ (nonnull NSTextCheckingResult *)phoneNumberCheckingResultWithRange:(NSRange)range phoneNumber:(nonnull NSString *)number;
@end
#ifndef __swift__  // Swift's Foundation has a detector of its own
/// Finds web addresses and phone numbers by their form. Dates, places and flights are never found.
@interface NSDataDetector : NSRegularExpression
+ (nullable NSDataDetector *)dataDetectorWithTypes:(NSTextCheckingTypes)types error:(NSError *_Nullable *_Nullable)error;
- (nullable instancetype)initWithTypes:(NSTextCheckingTypes)types error:(NSError *_Nullable *_Nullable)error;
@property(readonly) NSTextCheckingTypes checkingTypes;
@end
#endif
enum { NSURLBookmarkCreationMinimalBookmark = 1 << 9, NSURLBookmarkCreationSuitableForBookmarkFile = 1 << 10 };
/// Apps aren't kept in a sandbox here: every file is open to them, and a bookmark is the file's address.
@interface NSURL (SIMFoundation)
- (BOOL)startAccessingSecurityScopedResource;
- (void)stopAccessingSecurityScopedResource;
- (nullable NSData *)bookmarkDataWithOptions:(NSUInteger)options includingResourceValuesForKeys:(nullable NSArray *)keys relativeToURL:(nullable NSURL *)url error:(NSError *_Nullable *_Nullable)error;
+ (nullable instancetype)URLByResolvingBookmarkData:(nonnull NSData *)data options:(NSUInteger)options relativeToURL:(nullable NSURL *)url bookmarkDataIsStale:(nullable BOOL *)stale error:(NSError *_Nullable *_Nullable)error;
@end
FOUNDATION_EXPORT NSString *_Nonnull const NSMetadataQueryAccessibleUbiquitousExternalDocumentsScope;
@interface NSFileCoordinator (SIMFoundation)
- (nonnull instancetype)initWithFilePresenter:(nullable id<NSFilePresenter>)presenter;
@end
@interface NSURL (SIMFoundationResources)
/// Leaves out the keys that aren't known.
/// Accepts the value of a file that exists, and forgets it.
- (BOOL)setResourceValue:(nullable id)value forKey:(nonnull NSString *)key error:(NSError *_Nullable *_Nullable)error;
- (nullable NSDictionary<NSString *, id> *)resourceValuesForKeys:(nonnull NSArray<NSString *> *)keys error:(NSError *_Nullable *_Nullable)error;
@end
#define sel_isMapped(selector) ((selector) != NULL)  // every selector that exists is registered
#ifndef __swift__  // Swift's Foundation has its own
@interface NSThread (SIMFoundation)
/// Kept for source compatibility: every thread runs at the same priority.
@property double threadPriority;
@end
#endif
// Dispatch takes these numbers, but only Apple's headers name them.
#ifndef QOS_CLASS_DEFAULT
#define QOS_CLASS_USER_INTERACTIVE 0x21
#define QOS_CLASS_USER_INITIATED 0x19
#define QOS_CLASS_DEFAULT 0x15
#define QOS_CLASS_UTILITY 0x11
#define QOS_CLASS_BACKGROUND 0x09
#define QOS_CLASS_UNSPECIFIED 0x00
#endif
// Which iOS versions have a name. Everything here is new enough.
#define NS_AVAILABLE_IOS(...)
#define NS_CLASS_AVAILABLE_IOS(...)
#define NS_ENUM_AVAILABLE_IOS(...)
#define NS_DEPRECATED_IOS(...)
#define NS_EXTENSION_UNAVAILABLE_IOS(...)
#ifndef NS_EXTENSION_UNAVAILABLE
#define NS_EXTENSION_UNAVAILABLE(...)
#endif
#ifndef NS_INLINE
#define NS_INLINE static inline
#endif
#ifndef NS_VALID_UNTIL_END_OF_SCOPE
#define NS_VALID_UNTIL_END_OF_SCOPE __attribute__((objc_precise_lifetime))
#endif
#ifndef OS_UNFAIR_LOCK_AVAILABILITY
#define OS_UNFAIR_LOCK_AVAILABILITY
#endif
#include <netinet/in.h>
// BSD's socket addresses begin with their own length, which Linux's lack. What is written there goes into bytes that Linux ignores.
#define sin_len sin_zero[0]
#define sin6_len sin6_flowinfo
/// `address->sa_len` becomes `address->sa_family[lengths]`, which C reads as `lengths[address->sa_family]`.
static const unsigned char sim_sa_lengths[256] __attribute__((unused)) = {[AF_UNIX] = 110, [AF_INET] = 16, [AF_INET6] = 28, [AF_PACKET] = 20};
#define sa_len sa_family[sim_sa_lengths]
#ifndef __cplusplus
/// Containers often have no IPv6, which iPhones always have. There an app's own web server still starts: its IPv6 side is a socket
/// that nobody finds, next to the IPv4 side that works.
#include <errno.h>
#include <sys/socket.h>
static inline int SIMAnySocket(int domain, int type, int protocol) {
  const int s = socket(domain, type, protocol);
  return s < 0 && errno == EAFNOSUPPORT && domain == AF_INET6 && (type & 15) == SOCK_STREAM ? socket(AF_UNIX, type, 0) : s;
}
static inline int SIMAnyBind(int s, const struct sockaddr *a, socklen_t n) {
  int domain = 0; socklen_t size = sizeof(domain);
  if (a && n >= sizeof(struct sockaddr_in6) && a->sa_family == AF_INET6 && !getsockopt(s, SOL_SOCKET, SO_DOMAIN, &domain, &size) && domain == AF_UNIX) {
    const struct sockaddr any = {.sa_family = AF_UNIX};
    return bind(s, &any, sizeof(any.sa_family));  // Linux picks a name
  }
  return bind(s, a, n);
}
#define socket(domain, type, protocol) SIMAnySocket(domain, type, protocol)
#define bind(s, address, length) SIMAnyBind(s, (const struct sockaddr *)(address), length)
#endif
#include <sys/stat.h>
#define st_atimespec st_atim
#define st_mtimespec st_mtim
#define st_ctimespec st_ctim
#define SO_NOSIGPIPE 0x1022  // setsockopt refuses it, and needn't know: SIGPIPE is ignored in every app
#include <math.h>
#ifndef HUGE
#define HUGE MAXFLOAT
#endif
#ifndef MAXFLOAT
#define MAXFLOAT 3.402823466e+38F
#endif
#define OBJC_API_VERSION 2
#ifndef SIZE_T_MAX
#define SIZE_T_MAX SIZE_MAX
#endif
#define IN_LINKLOCALNETNUM ((uint32_t)0xA9FE0000)  // 169.254.0.0
#include <CoreImage/CoreImage.h>  // Apple's UIKit brings it
#include <CoreGraphics/CGDetails.h>
#include <sys/SIMXattr.h>
#include <sys/SIMFcntl.h>
enum { kCGImageByteOrder32Little = kCGBitmapByteOrder32Little, kCGImageByteOrder32Big = kCGBitmapByteOrder32Big };  // newer names
#include <CoreText/SFNTLayoutTypes.h>
#include <dlfcn.h>
#ifndef __USE_GNU  // glibc shows it only to those who ask
typedef struct { const char *dli_fname; void *dli_fbase; const char *dli_sname; void *dli_saddr; } Dl_info;
extern int dladdr(const void *address, Dl_info *info);
#endif
#include <pthread.h>
#include <sys/syscall.h>
#include <unistd.h>
/// Whether this is the main thread. Apple's <pthread.h> has it.
#if !__has_include(<SimDarwin/Darwin.h>)  // the custom Swift compiler has its own
static inline int pthread_main_np(void) { return syscall(SYS_gettid) == getpid(); }
#else
#include <SimDarwin/Darwin.h>
#endif
/// Apple's names the current thread, and Linux's takes a thread as well.
extern int prctl(int option, ...);
#if defined(SIM_NAMES_THREADS)  // SIMAppleCxx.h has it already
#elif defined(__cplusplus)
#define SIM_NAMES_THREADS
static inline int pthread_setname_np(const char *name) { return prctl(15 /* PR_SET_NAME */, name); }
#else
static inline __attribute__((overloadable)) int pthread_setname_np(const char *name) { return prctl(15 /* PR_SET_NAME */, name); }
#endif
// Apple's compiler knows __nonnull as an older spelling of _Nonnull. In glibc it is a macro with another meaning, so all of its headers that use it come first.
#include <aio.h>
#include <dirent.h>
#include <dlfcn.h>
#include <execinfo.h>
#include <fcntl.h>
#include <ftw.h>
#include <mqueue.h>
#include <pwd.h>
#include <semaphore.h>
#include <signal.h>
#include <spawn.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <strings.h>
#include <sys/resource.h>
#include <sys/stat.h>
#include <sys/statvfs.h>
#include <sys/time.h>
#include <time.h>
#include <utime.h>
#include <wchar.h>
#undef __nonnull
#define __nonnull _Nonnull
#define SIM_APPLE_NONNULL 1  // for tgmath.h, which brings glibc's back
#endif
#ifdef __cplusplus
// Apple's C++ library brings these along with others; Linux's doesn't.
#include <atomic>
#include <condition_variable>
#include <functional>
#include <mutex>
#include <string>
#endif
// C++ that also has versions for Linux, such as Firestore, looks here for Apple's system. After the headers above, which would
// look for more of it. simbuild defines the same for the plain C++ files next to them.
#if defined(SIM_APPLE_CXX) && !defined(__APPLE__)
#define __APPLE__ 1
#define __APPLE_CC__ 6000
#endif
