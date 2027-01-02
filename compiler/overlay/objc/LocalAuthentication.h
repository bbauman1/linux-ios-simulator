// The numbers of LocalAuthentication's errors, and older names.
#import <Foundation/Foundation.h>

#ifndef __swift__  // Swift has these from its own module.
typedef NS_ENUM(NSInteger, LAError) {
  LAErrorAuthenticationFailed = -1, LAErrorUserCancel = -2, LAErrorUserFallback = -3, LAErrorSystemCancel = -4, LAErrorPasscodeNotSet = -5, LAErrorBiometryNotAvailable = -6,
  LAErrorBiometryNotEnrolled = -7, LAErrorBiometryLockout = -8, LAErrorAppCancel = -9, LAErrorInvalidContext = -10, LAErrorCompanionNotAvailable = -11, LAErrorNotInteractive = -1004,
  LAErrorTouchIDNotAvailable = -6, LAErrorTouchIDNotEnrolled = -7, LAErrorTouchIDLockout = -8,
};
#define LABiometryNone LABiometryTypeNone
#endif
