// Apps check for a cancelled sign-in with it.
#import <Foundation/Foundation.h>

#ifndef __swift__  // Swift has these from its own module.
typedef NS_ENUM(NSInteger, SFAuthenticationError) { SFAuthenticationErrorCanceledLogin = 1 };
#endif
