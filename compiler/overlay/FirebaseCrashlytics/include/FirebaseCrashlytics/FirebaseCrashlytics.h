// Firebase Crashlytics reads crashes from Apple's kernel and from Apple's kind of executables, which Linux has neither of. Apps that use it
// get this stand-in instead: the names from Google's public documentation, and reports that go nowhere. FirebaseCrashlytics.m says so
// once in the app's log. tapsim shows an app's crashes itself.
#pragma once
#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

NS_SWIFT_NAME(StackFrame)
@interface FIRStackFrame : NSObject
- (instancetype)init NS_UNAVAILABLE;
- (instancetype)initWithSymbol:(NSString *)symbol file:(NSString *)file line:(NSInteger)line;
+ (instancetype)stackFrameWithAddress:(NSUInteger)address;
+ (instancetype)stackFrameWithSymbol:(NSString *)symbol file:(NSString *)file line:(NSInteger)line NS_SWIFT_UNAVAILABLE("");
@end

NS_SWIFT_NAME(ExceptionModel)
@interface FIRExceptionModel : NSObject
- (instancetype)init NS_UNAVAILABLE;
- (instancetype)initWithName:(NSString *)name reason:(NSString *)reason;
+ (instancetype)exceptionModelWithName:(NSString *)name reason:(NSString *)reason NS_SWIFT_UNAVAILABLE("");
@property(nonatomic, copy) NSArray<FIRStackFrame *> *stackTrace;
@end

NS_SWIFT_NAME(CrashlyticsReport)
@interface FIRCrashlyticsReport : NSObject
- (instancetype)init NS_UNAVAILABLE;
@property(nonatomic, readonly) NSString *reportID;
@property(nonatomic, readonly) NSDate *dateCreated;
@property(nonatomic, readonly) BOOL hasCrash;
- (void)log:(NSString *)message;
- (void)logWithFormat:(NSString *)format, ... NS_FORMAT_FUNCTION(1, 2);
- (void)logWithFormat:(NSString *)format arguments:(va_list)arguments NS_SWIFT_NAME(log(format:arguments:));
- (void)setCustomValue:(nullable id)value forKey:(NSString *)key;
- (void)setCustomKeysAndValues:(NSDictionary *)keysAndValues;
- (void)setUserID:(nullable NSString *)userID;
@end

NS_SWIFT_NAME(Crashlytics)
@interface FIRCrashlytics : NSObject
- (instancetype)init NS_UNAVAILABLE;
+ (instancetype)crashlytics NS_SWIFT_NAME(crashlytics());
- (void)log:(NSString *)message;
- (void)logWithFormat:(NSString *)format, ... NS_FORMAT_FUNCTION(1, 2);
- (void)logWithFormat:(NSString *)format arguments:(va_list)arguments NS_SWIFT_NAME(log(format:arguments:));
- (void)setCustomValue:(nullable id)value forKey:(NSString *)key;
- (void)setCustomKeysAndValues:(NSDictionary *)keysAndValues;
- (void)setUserID:(nullable NSString *)userID;
- (void)recordError:(NSError *)error NS_SWIFT_NAME(record(error:));
- (void)recordError:(NSError *)error userInfo:(nullable NSDictionary<NSString *, id> *)userInfo NS_SWIFT_NAME(record(error:userInfo:));
- (void)recordExceptionModel:(FIRExceptionModel *)exceptionModel NS_SWIFT_NAME(record(exceptionModel:));
- (BOOL)didCrashDuringPreviousExecution;
- (void)setCrashlyticsCollectionEnabled:(BOOL)enabled;
- (BOOL)isCrashlyticsCollectionEnabled;
- (void)checkForUnsentReportsWithCompletion:(void (^)(BOOL hasUnsent))completion NS_SWIFT_NAME(checkForUnsentReports(completion:));
- (void)checkAndUpdateUnsentReportsWithCompletion:(void (^)(FIRCrashlyticsReport *_Nullable report))completion NS_SWIFT_NAME(checkAndUpdateUnsentReports(completion:));
- (void)sendUnsentReports;
- (void)deleteUnsentReports;
@end

NS_ASSUME_NONNULL_END
