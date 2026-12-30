#import <FirebaseCrashlytics/FirebaseCrashlytics.h>

@implementation FIRStackFrame
- (instancetype)initWithSymbol:(NSString *)symbol file:(NSString *)file line:(NSInteger)line { return [super init]; }
+ (instancetype)stackFrameWithAddress:(NSUInteger)address { return [[self alloc] initWithSymbol:@"" file:@"" line:0]; }
+ (instancetype)stackFrameWithSymbol:(NSString *)symbol file:(NSString *)file line:(NSInteger)line { return [[self alloc] initWithSymbol:symbol file:file line:line]; }
@end

@implementation FIRExceptionModel
- (instancetype)initWithName:(NSString *)name reason:(NSString *)reason { if ((self = [super init])) _stackTrace = @[]; return self; }
+ (instancetype)exceptionModelWithName:(NSString *)name reason:(NSString *)reason { return [[self alloc] initWithName:name reason:reason]; }
@end

// No app ever gets one, because there are no reports.
@implementation FIRCrashlyticsReport
- (void)log:(NSString *)message {}
- (void)logWithFormat:(NSString *)format, ... {}
- (void)logWithFormat:(NSString *)format arguments:(va_list)arguments {}
- (void)setCustomValue:(id)value forKey:(NSString *)key {}
- (void)setCustomKeysAndValues:(NSDictionary *)keysAndValues {}
- (void)setUserID:(NSString *)userID {}
@end

@implementation FIRCrashlytics { BOOL _collects; }
+ (instancetype)crashlytics {
  static FIRCrashlytics *shared; static dispatch_once_t once;
  dispatch_once(&once, ^{
    shared = [[FIRCrashlytics alloc] initForApp];
    fprintf(stderr, "tapsim: Firebase Crashlytics works only on Apple's systems, so this app's crash reports go nowhere.\n");
  });
  return shared;
}
- (instancetype)initForApp { if ((self = [super init])) _collects = YES; return self; }
- (void)log:(NSString *)message {}
- (void)logWithFormat:(NSString *)format, ... {}
- (void)logWithFormat:(NSString *)format arguments:(va_list)arguments {}
- (void)setCustomValue:(id)value forKey:(NSString *)key {}
- (void)setCustomKeysAndValues:(NSDictionary *)keysAndValues {}
- (void)setUserID:(NSString *)userID {}
- (void)recordError:(NSError *)error {}
- (void)recordError:(NSError *)error userInfo:(NSDictionary *)userInfo {}
- (void)recordExceptionModel:(FIRExceptionModel *)exceptionModel {}
- (BOOL)didCrashDuringPreviousExecution { return NO; }
- (void)setCrashlyticsCollectionEnabled:(BOOL)enabled { _collects = enabled; }
- (BOOL)isCrashlyticsCollectionEnabled { return _collects; }
- (void)checkForUnsentReportsWithCompletion:(void (^)(BOOL))completion { dispatch_async(dispatch_get_main_queue(), ^{ completion(NO); }); }
- (void)checkAndUpdateUnsentReportsWithCompletion:(void (^)(FIRCrashlyticsReport *))completion { dispatch_async(dispatch_get_main_queue(), ^{ completion(nil); }); }
- (void)sendUnsentReports {}
- (void)deleteUnsentReports {}
@end
