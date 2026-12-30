#pragma once
// Databases and records of CloudKit. There is no iCloud account here, so every request ends with CKErrorNotAuthenticated.
#import <Foundation/Foundation.h>
#import <CoreGraphics/SIMAppleMacros.h>
NS_ASSUME_NONNULL_BEGIN
extern NSErrorDomain const CKErrorDomain;
typedef NS_ERROR_ENUM(CKErrorDomain, CKErrorCode) {
    CKErrorInternalError = 1, CKErrorPartialFailure = 2, CKErrorNetworkUnavailable = 3, CKErrorNetworkFailure = 4, CKErrorBadContainer = 5,
    CKErrorServiceUnavailable = 6, CKErrorRequestRateLimited = 7, CKErrorMissingEntitlement = 8, CKErrorNotAuthenticated = 9,
    CKErrorPermissionFailure = 10, CKErrorUnknownItem = 11, CKErrorInvalidArguments = 12, CKErrorServerRecordChanged = 14,
    CKErrorServerRejectedRequest = 15, CKErrorQuotaExceeded = 25, CKErrorZoneNotFound = 26, CKErrorLimitExceeded = 27,
};
typedef NS_ENUM(NSInteger, CKDatabaseScope) { CKDatabaseScopePublic = 1, CKDatabaseScopePrivate, CKDatabaseScopeShared };
typedef NS_ENUM(NSInteger, CKAccountStatus) { CKAccountStatusCouldNotDetermine, CKAccountStatusAvailable, CKAccountStatusRestricted, CKAccountStatusNoAccount, CKAccountStatusTemporarilyUnavailable };

@class CKRecord;
NS_SWIFT_NAME(CKRecord.ID)
@interface CKRecordID : NSObject <NSCopying>
- (instancetype)init NS_UNAVAILABLE;
- (instancetype)initWithRecordName:(NSString *)recordName;
@property(nonatomic, readonly, copy) NSString *recordName;
@end
@interface CKRecord : NSObject <NSCopying>
- (instancetype)init NS_UNAVAILABLE;
- (instancetype)initWithRecordType:(NSString *)recordType;
- (instancetype)initWithRecordType:(NSString *)recordType recordID:(CKRecordID *)recordID;
@property(nonatomic, readonly, copy) NSString *recordType;
@property(nonatomic, readonly, copy) CKRecordID *recordID;
- (nullable id)objectForKey:(NSString *)key;
- (void)setObject:(nullable id)object forKey:(NSString *)key;
- (nullable id)objectForKeyedSubscript:(NSString *)key;
- (void)setObject:(nullable id)object forKeyedSubscript:(NSString *)key;
- (NSArray<NSString *> *)allKeys;
@end
@interface CKDatabase : NSObject
- (instancetype)init NS_UNAVAILABLE;
@property(nonatomic, readonly) CKDatabaseScope databaseScope;
- (void)fetchRecordWithID:(CKRecordID *)recordID completionHandler:(void (^)(CKRecord *_Nullable record, NSError *_Nullable error))completionHandler NS_SWIFT_NAME(fetch(withRecordID:completionHandler:));
- (void)saveRecord:(CKRecord *)record completionHandler:(void (^)(CKRecord *_Nullable record, NSError *_Nullable error))completionHandler;
- (void)deleteRecordWithID:(CKRecordID *)recordID completionHandler:(void (^)(CKRecordID *_Nullable recordID, NSError *_Nullable error))completionHandler NS_SWIFT_NAME(delete(withRecordID:completionHandler:));
@end
@interface CKContainer : NSObject
- (instancetype)init NS_UNAVAILABLE;
+ (CKContainer *)defaultContainer;
+ (CKContainer *)containerWithIdentifier:(NSString *)containerIdentifier;
@property(nullable, nonatomic, readonly) NSString *containerIdentifier;
@property(nonatomic, readonly) CKDatabase *publicCloudDatabase;
@property(nonatomic, readonly) CKDatabase *privateCloudDatabase;
@property(nonatomic, readonly) CKDatabase *sharedCloudDatabase;
- (CKDatabase *)databaseWithDatabaseScope:(CKDatabaseScope)databaseScope;
- (void)accountStatusWithCompletionHandler:(void (^)(CKAccountStatus accountStatus, NSError *_Nullable error))completionHandler;
@end
NS_ASSUME_NONNULL_END
