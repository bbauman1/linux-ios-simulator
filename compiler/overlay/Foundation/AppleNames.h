// What Apple's Foundation declares and GNUstep's headers don't, for Objective-C code and for Swift that imports such code.
// Written from Apple's public documentation. AppleNames.m has the implementations.
#pragma once
#import <Foundation/NSArray.h>
#import <Foundation/NSData.h>
#import <Foundation/NSDate.h>
#import <Foundation/NSError.h>
#import <Foundation/NSKeyedArchiver.h>
#import <Foundation/NSOperation.h>
#import <Foundation/NSStream.h>
#import <Foundation/NSURL.h>
#import <Foundation/NSURLCredential.h>
#import <Foundation/NSURLProtectionSpace.h>
#import <Foundation/NSURLRequest.h>
#import <Foundation/NSURLResponse.h>
#import <Foundation/NSURLSession.h>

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
typedef id CFTypeRef;
typedef long CFIndex;
typedef double CFTimeInterval, CFAbsoluteTime;
typedef unsigned long CFTypeID, CFOptionFlags;
typedef unsigned int CFStringEncoding;
#ifndef CF_RETURNS_RETAINED
#define CF_RETURNS_RETAINED __attribute__((cf_returns_retained))
#define CF_RETURNS_NOT_RETAINED __attribute__((cf_returns_not_retained))
#endif
@class CIImage, CIFilter, CIColor, CIContext;
#endif
#ifndef NS_ERROR_ENUM
#define SIM_ERROR_ENUM_1(domain) enum __attribute__((ns_error_domain(domain)))
#define SIM_ERROR_ENUM_2(domain, name) enum name : NSInteger name; enum __attribute__((ns_error_domain(domain))) name : NSInteger
#define SIM_ERROR_ENUM_PICK(a, b, pick, ...) pick
#define NS_ERROR_ENUM(...) SIM_ERROR_ENUM_PICK(__VA_ARGS__, SIM_ERROR_ENUM_2, SIM_ERROR_ENUM_1)(__VA_ARGS__)
#endif
@interface NSOperationQueue (AppleUnderlyingQueue)
/// The dispatch queue that runs the operations. Swift calls it underlyingQueue.
@property(strong, nullable) id simUnderlyingQueue;
/// Kept, but not followed.
@property NSInteger simQualityOfService;
@end
@interface NSURLSessionConfiguration (AppleNames)
/// All of these are kept, but not followed. A connection that isn't there fails at once.
@property BOOL allowsCellularAccess, allowsExpensiveNetworkAccess, allowsConstrainedNetworkAccess, waitsForConnectivity, sessionSendsLaunchEvents,
    shouldUseExtendedBackgroundIdleMode;
@property(getter=isDiscretionary) BOOL discretionary;
@property(copy, nullable) NSString *sharedContainerIdentifier;
#ifndef __swift__
@property NSURLRequestNetworkServiceType networkServiceType;
#else
@property NSInteger simNetworkServiceType __attribute__((swift_private));
#endif
@end
@interface NSOutputStream (AppleNames)
- (nullable instancetype)initWithURL:(NSURL *)url append:(BOOL)shouldAppend;
@end
@interface NSURLSessionDownloadTask (AppleNames)
/// There is never anything to resume from.
- (void)cancelByProducingResumeData:(void (^)(NSData *_Nullable resumeData))completionHandler __attribute__((swift_name("cancel(byProducingResumeData:)")));
@end

/// The times of one request. Nothing measures them yet: a task's metrics are empty.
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
@end
__attribute__((swift_name("URLSessionTaskMetrics"))) GS_EXPORT_CLASS
@interface NSURLSessionTaskMetrics : NSObject
@property(copy, readonly) NSArray<NSURLSessionTaskTransactionMetrics *> *transactionMetrics;
@property(readonly) NSUInteger redirectCount;
@end

#ifndef __swift__  // Swift's Foundation has its own form of these.
typedef NSUInteger NSDataWritingOptions;  // NSData.h has NSDataWritingAtomic
enum { NSDataWritingWithoutOverwriting = 2, NSDataWritingFileProtectionNone = 0x10000000, NSDataWritingFileProtectionComplete = 0x20000000,
  NSDataWritingFileProtectionCompleteUnlessOpen = 0x30000000, NSDataWritingFileProtectionCompleteUntilFirstUserAuthentication = 0x40000000,
  NSDataWritingFileProtectionMask = 0xf0000000 };
@interface NSKeyedUnarchiver (AppleNames)
- (nullable instancetype)initForReadingFromData:(NSData *)data error:(NSError *_Nullable *_Nullable)error;
@end
@interface NSCoder (AppleNames)
/// An archive that can't be read gives nil and an error, not an exception.
- (nullable id)decodeTopLevelObjectForKey:(NSString *)key error:(NSError *_Nullable *_Nullable)error;
@end
FOUNDATION_EXPORT NSString *const NSKeyedArchiveRootObjectKey;
@interface NSOperationQueue (AppleNames)
/// Runs when everything added before has finished. What is added after it waits for it.
- (void)addBarrierBlock:(void (^)(void))barrier;
@end
@interface NSMutableURLRequest (AppleNames)
/// Kept for source compatibility: every request has a connection of its own turn.
@property BOOL HTTPShouldUsePipelining;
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
// Swift's Data.ReadingOptions and WritingOptions are types of the Swift module, which a header can't name.
typedef NSUInteger NSDataReadingOptions, NSDataWritingOptions;
#endif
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
#include <time.h>
#include <unistd.h>
#include <utime.h>
#include <wchar.h>
#ifndef __swift__
#undef __nonnull
#define __nonnull _Nonnull
#endif
#define __nullable _Nullable
#define __null_unspecified _Null_unspecified
