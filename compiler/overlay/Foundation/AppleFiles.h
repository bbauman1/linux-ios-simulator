// Names for files and data that Apple's Foundation has for Objective-C and GNUstep's lacks. Swift has its own forms of most.
#pragma once
#import <Foundation/NSData.h>
#import <Foundation/NSFileHandle.h>
#import <Foundation/NSString.h>
#ifndef __swift__
#include <dispatch/dispatch.h>
#include <os/log.h>
#endif
#pragma clang assume_nonnull begin
typedef NSString *NSFileAttributeKey, *NSFileAttributeType;
/// Files aren't encrypted here, so these only go along with a file's other attributes.
typedef NSString *NSFileProtectionType;
@interface NSFileHandle (AppleHandlers)
/// Called on a queue of their own whenever there is something to read, or room to write. Nothing more comes once they are nil.
@property (nullable, copy) void (^NS_SWIFT_SENDABLE readabilityHandler)(NSFileHandle *);
@property (nullable, copy) void (^NS_SWIFT_SENDABLE writeabilityHandler)(NSFileHandle *);
@end
#ifdef __swift__
typedef uint8_t os_log_type_t;  // os/log.h has it for Objective-C, which Apple's Foundation brings along
#else
FOUNDATION_EXPORT NSString *const NSFileProtectionKey;
FOUNDATION_EXPORT NSFileProtectionType const NSFileProtectionNone, NSFileProtectionComplete, NSFileProtectionCompleteUnlessOpen,
    NSFileProtectionCompleteUntilFirstUserAuthentication;
@interface NSData (AppleFiles)
/// Data is always in one piece here.
- (void)enumerateByteRangesUsingBlock:(void (NS_NOESCAPE ^)(const void *bytes, NSRange byteRange, BOOL *stop))block;
@end
/// Those that report an error where the older ones raise an exception
@interface NSFileHandle (AppleFiles)
- (nullable NSData *)readDataToEndOfFileAndReturnError:(NSError *_Nullable *_Nullable)error;
- (nullable NSData *)readDataUpToLength:(NSUInteger)length error:(NSError *_Nullable *_Nullable)error;
- (BOOL)writeData:(NSData *)data error:(NSError *_Nullable *_Nullable)error;
- (BOOL)synchronizeAndReturnError:(NSError *_Nullable *_Nullable)error;
- (BOOL)closeAndReturnError:(NSError *_Nullable *_Nullable)error;
@end

// libdispatch can't watch files on Linux, so a source for them is made from inotify. FileWatching.swift does the same for Swift.
FOUNDATION_EXPORT const char SIMFileSource;
FOUNDATION_EXPORT dispatch_source_t _Nullable SIMSourceCreate(dispatch_source_type_t type, uintptr_t handle, uintptr_t mask, dispatch_queue_t _Nullable queue)
    __attribute__((ns_returns_retained));
#undef DISPATCH_SOURCE_TYPE_VNODE
#define DISPATCH_SOURCE_TYPE_VNODE ((dispatch_source_type_t)&SIMFileSource)
// Nor does it tell when memory runs low, which never happens here: a source that nothing wakes.
FOUNDATION_EXPORT const char SIMMemorySource;
#undef DISPATCH_SOURCE_TYPE_MEMORYPRESSURE
#define DISPATCH_SOURCE_TYPE_MEMORYPRESSURE ((dispatch_source_type_t)&SIMMemorySource)
#define dispatch_source_create(type, handle, mask, queue) SIMSourceCreate(type, handle, mask, queue)
#endif
#pragma clang assume_nonnull end
