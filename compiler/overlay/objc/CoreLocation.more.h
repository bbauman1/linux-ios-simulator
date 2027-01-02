#ifndef __swift__
// The names that Objective-C has for these. Swift's header has them without the k.
#define kCLAuthorizationStatusNotDetermined CLAuthorizationStatusNotDetermined
#define kCLAuthorizationStatusRestricted CLAuthorizationStatusRestricted
#define kCLAuthorizationStatusDenied CLAuthorizationStatusDenied
#define kCLAuthorizationStatusAuthorizedAlways CLAuthorizationStatusAuthorizedAlways
#define kCLAuthorizationStatusAuthorizedWhenInUse CLAuthorizationStatusAuthorizedWhenInUse
#define kCLAuthorizationStatusAuthorized CLAuthorizationStatusAuthorizedAlways
typedef NS_ENUM(NSInteger, CLError) {
  kCLErrorLocationUnknown, kCLErrorDenied, kCLErrorNetwork, kCLErrorHeadingFailure, kCLErrorRegionMonitoringDenied, kCLErrorRegionMonitoringFailure, kCLErrorRegionMonitoringSetupDelayed,
  kCLErrorRegionMonitoringResponseDelayed, kCLErrorGeocodeFoundNoResult, kCLErrorGeocodeFoundPartialResult, kCLErrorGeocodeCanceled, kCLErrorDeferredFailed, kCLErrorDeferredNotUpdatingLocation,
  kCLErrorDeferredAccuracyTooLow, kCLErrorDeferredDistanceFiltered, kCLErrorDeferredCanceled, kCLErrorRangingUnavailable, kCLErrorRangingFailure, kCLErrorPromptDeclined, kCLErrorHistoricalLocationError,
};
typedef uint16_t CLBeaconMajorValue, CLBeaconMinorValue;
typedef void (^CLGeocodeCompletionHandler)(NSArray<CLPlacemark *> *_Nullable placemarks, NSError *_Nullable error);
#endif
@interface CLGeocoder (Names)
@property (nonatomic, getter=isGeocoding, readonly) BOOL geocoding;
@end
