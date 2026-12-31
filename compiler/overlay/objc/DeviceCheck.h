// The numbers of DeviceCheck's errors.
#import <Foundation/Foundation.h>

#ifndef __swift__  // Swift has these from its own module.
typedef NS_ENUM(NSInteger, DCError) { DCErrorUnknownSystemFailure, DCErrorFeatureUnsupported, DCErrorInvalidInput, DCErrorInvalidKey, DCErrorServerUnavailable };
#endif
