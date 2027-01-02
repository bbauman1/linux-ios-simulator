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
#ifdef __swift__
typedef uint8_t os_log_type_t;  // os/log.h has it for Objective-C, which Apple's Foundation brings along
#else
FOUNDATION_EXPORT NSString *const NSFileProtectionKey;
FOUNDATION_EXPORT NSFileProtectionType const NSFileProtectionNone, NSFileProtectionComplete, NSFileProtectionCompleteUnlessOpen,
    NSFileProtectionCompleteUntilFirstUserAuthentication;
typedef NS_ENUM(NSInteger, NSCollectionChangeType) { NSCollectionChangeInsert, NSCollectionChangeRemove };
@interface NSOrderedCollectionChange : NSObject
- (instancetype)initWithObject:(nullable id)object type:(NSCollectionChangeType)type index:(NSUInteger)index associatedIndex:(NSUInteger)associatedIndex;
@property(nullable, readonly, strong) id object;
@property(readonly) NSCollectionChangeType changeType;
@property(readonly) NSUInteger index, associatedIndex;
@end
@interface NSOrderedCollectionDifference : NSObject
- (instancetype)initWithChanges:(NSArray<NSOrderedCollectionChange *> *)changes;
@property(readonly, copy) NSArray<NSOrderedCollectionChange *> *insertions, *removals;
@property(readonly) BOOL hasChanges;
@end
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
#define dispatch_source_create(type, handle, mask, queue) SIMSourceCreate(type, handle, mask, queue)
#endif
#pragma clang assume_nonnull end
