#import <FirebaseAnalytics/FirebaseAnalytics.h>

FIRConsentType const FIRConsentTypeAdStorage = @"ad_storage", FIRConsentTypeAnalyticsStorage = @"analytics_storage";
FIRConsentType const FIRConsentTypeAdUserData = @"ad_user_data", FIRConsentTypeAdPersonalization = @"ad_personalization";
FIRConsentStatus const FIRConsentStatusGranted = @"granted", FIRConsentStatusDenied = @"denied";

@implementation FIRAnalytics
+ (void)logEventWithName:(NSString *)name parameters:(NSDictionary *)parameters {
  static dispatch_once_t once;
  dispatch_once(&once, ^{ fprintf(stderr, "tapsim: Firebase Analytics is a binary for Apple's systems only, so this app's events go nowhere.\n"); });
}
+ (void)setUserPropertyString:(NSString *)value forName:(NSString *)name {}
+ (void)setUserID:(NSString *)userID {}
+ (void)setAnalyticsCollectionEnabled:(BOOL)enabled {}
+ (void)setSessionTimeoutInterval:(NSTimeInterval)interval {}
+ (void)sessionIDWithCompletion:(void (^)(int64_t, NSError *))completion {
  dispatch_async(dispatch_get_main_queue(), ^{ completion(0, [NSError errorWithDomain:@"com.google.firebase.analytics" code:1 userInfo:nil]); });
}
+ (NSString *)appInstanceID { return nil; }
+ (void)resetAnalyticsData {}
+ (void)setDefaultEventParameters:(NSDictionary *)parameters {}
+ (void)setConsent:(NSDictionary *)consent {}
+ (void)handleEventsForBackgroundURLSession:(NSString *)identifier completionHandler:(void (^)(void))completionHandler { if (completionHandler) completionHandler(); }
+ (void)handleOpenURL:(NSURL *)url {}
+ (void)handleUserActivity:(id)userActivity {}
+ (void)initiateOnDeviceConversionMeasurementWithEmailAddress:(NSString *)emailAddress {}
+ (void)initiateOnDeviceConversionMeasurementWithPhoneNumber:(NSString *)phoneNumber {}
@end
