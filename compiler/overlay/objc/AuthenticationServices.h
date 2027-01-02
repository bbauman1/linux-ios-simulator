// Signing in on web pages and with Apple. Passkeys are for Swift only so far.
#import <UIKit/UIKit.h>

#ifndef __swift__  // Swift has these from its own module.
typedef UIWindow *ASPresentationAnchor;
typedef NS_ENUM(NSInteger, ASWebAuthenticationSessionErrorCode) {
  ASWebAuthenticationSessionErrorCodeCanceledLogin = 1, ASWebAuthenticationSessionErrorCodePresentationContextNotProvided, ASWebAuthenticationSessionErrorCodePresentationContextInvalid,
};
typedef NSString *ASAuthorizationScope;
typedef NSString *ASAuthorizationOpenIDOperation;
typedef NS_ENUM(NSInteger, ASAuthorizationError) { ASAuthorizationErrorUnknown = 1000, ASAuthorizationErrorCanceled, ASAuthorizationErrorInvalidResponse, ASAuthorizationErrorNotHandled, ASAuthorizationErrorFailed, ASAuthorizationErrorNotInteractive };
typedef NS_ENUM(NSInteger, ASAuthorizationAppleIDProviderCredentialState) { ASAuthorizationAppleIDProviderCredentialRevoked, ASAuthorizationAppleIDProviderCredentialAuthorized, ASAuthorizationAppleIDProviderCredentialNotFound, ASAuthorizationAppleIDProviderCredentialTransferred };
typedef NS_ENUM(NSInteger, ASUserDetectionStatus) { ASUserDetectionStatusUnsupported, ASUserDetectionStatusUnknown, ASUserDetectionStatusLikelyReal };
#define ASAuthorizationScopeFullName @"full_name"
#define ASAuthorizationScopeEmail @"email"
typedef void (^ASWebAuthenticationSessionCompletionHandler)(NSURL *_Nullable callbackURL, NSError *_Nullable error);
#endif
