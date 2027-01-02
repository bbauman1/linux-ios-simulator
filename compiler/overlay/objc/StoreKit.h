// The error codes of StoreKit for Objective-C. Swift has SKError.Code.
#import <Foundation/Foundation.h>

#ifndef __swift__
typedef NS_ENUM(NSInteger, SKErrorCode) {
  SKErrorUnknown, SKErrorClientInvalid, SKErrorPaymentCancelled, SKErrorPaymentInvalid, SKErrorPaymentNotAllowed, SKErrorStoreProductNotAvailable, SKErrorCloudServicePermissionDenied,
  SKErrorCloudServiceNetworkConnectionFailed, SKErrorCloudServiceRevoked, SKErrorPrivacyAcknowledgementRequired, SKErrorUnauthorizedRequestData, SKErrorInvalidOfferIdentifier,
  SKErrorInvalidSignature, SKErrorMissingOfferParams, SKErrorInvalidOfferPrice, SKErrorOverlayCancelled, SKErrorOverlayInvalidConfiguration, SKErrorOverlayTimeout, SKErrorIneligibleForOffer,
  SKErrorUnsupportedPlatform, SKErrorOverlayPresentedInBackgroundScene,
};
#endif
