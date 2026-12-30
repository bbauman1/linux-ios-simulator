// What the user is doing. GNUstep has the class without anything in it, so all of it is a category here, for Swift too.
// Nothing receives an activity: it is a place to keep the values. Written from Apple's public documentation.
#pragma once
#import <Foundation/NSDate.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSSet.h>
#import <Foundation/NSURL.h>
#import <Foundation/NSUserActivity.h>
#pragma clang assume_nonnull begin
@class NSUserActivity;
@protocol NSUserActivityDelegate <NSObject>
@optional
- (void)userActivityWillSave:(NSUserActivity *)userActivity;
- (void)userActivityWasContinued:(NSUserActivity *)userActivity;
@end
#ifndef __swift__
typedef NSString *NSUserActivityPersistentIdentifier;
FOUNDATION_EXPORT NSString *const NSUserActivityTypeBrowsingWeb;
#endif
@interface NSUserActivity (Values)
- (instancetype)initWithActivityType:(NSString *)activityType;
@property(readonly, copy) NSString *activityType;
@property(nullable, copy) NSString *title, *targetContentIdentifier, *persistentIdentifier;
@property(nullable, copy) NSDictionary *userInfo;
@property(nullable, copy) NSSet<NSString *> *requiredUserInfoKeys;
@property(copy) NSSet<NSString *> *keywords;
/// Raises an exception for an address that isn't http or https.
@property(nullable, copy) NSURL *webpageURL;
@property(nullable, copy) NSURL *referrerURL;
@property(nullable, copy) NSDate *expirationDate;
@property BOOL needsSave, supportsContinuationStreams;
@property(getter=isEligibleForHandoff) BOOL eligibleForHandoff;
@property(getter=isEligibleForSearch) BOOL eligibleForSearch;
@property(getter=isEligibleForPublicIndexing) BOOL eligibleForPublicIndexing;
@property(getter=isEligibleForPrediction) BOOL eligibleForPrediction;
@property(nullable, weak) id<NSUserActivityDelegate> delegate;
- (void)addUserInfoEntriesFromDictionary:(NSDictionary *)otherDictionary __attribute__((swift_name("addUserInfoEntries(from:)")));
- (void)becomeCurrent;
- (void)resignCurrent;
- (void)invalidate;
+ (void)deleteAllSavedUserActivitiesWithCompletionHandler:(void (^)(void))handler __attribute__((swift_name("deleteAllSavedUserActivities(completionHandler:)")));
+ (void)deleteSavedUserActivitiesWithPersistentIdentifiers:(NSArray<NSString *> *)persistentIdentifiers completionHandler:(void (^)(void))handler
    __attribute__((swift_name("deleteSavedUserActivities(withPersistentIdentifiers:completionHandler:)")));
@end
#pragma clang assume_nonnull end
