// The error codes of DeviceCheck for Objective-C. Swift has DCError.Code.
#import <Foundation/Foundation.h>

#ifndef __swift__
typedef NS_ENUM(NSInteger, DCError) { DCErrorUnknownSystemFailure, DCErrorFeatureUnsupported, DCErrorInvalidInput, DCErrorInvalidKey, DCErrorServerUnavailable };
#endif
