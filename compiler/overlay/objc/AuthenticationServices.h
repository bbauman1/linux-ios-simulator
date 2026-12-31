// Signing in on web pages. Sign in with Apple and passkeys are for Swift only so far.
#import <UIKit/UIKit.h>

#ifndef __swift__  // Swift has these from its own module.
typedef UIWindow *ASPresentationAnchor;
typedef NS_ENUM(NSInteger, ASWebAuthenticationSessionErrorCode) {
  ASWebAuthenticationSessionErrorCodeCanceledLogin = 1, ASWebAuthenticationSessionErrorCodePresentationContextNotProvided, ASWebAuthenticationSessionErrorCodePresentationContextInvalid,
};
typedef void (^ASWebAuthenticationSessionCompletionHandler)(NSURL *_Nullable callbackURL, NSError *_Nullable error);
#endif
