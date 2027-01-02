#pragma once
// Recording the screen is written in Swift (frameworks/Sources/ReplayKit). This is for code in C that only passes its objects on.
#import <Foundation/Foundation.h>
#ifdef __swift__
// Swift has the class itself. Under its own name here, there would be two.
#define RPBroadcastSampleHandler NSObject
#else
@interface RPBroadcastHandler : NSObject
@end
@interface RPBroadcastSampleHandler : RPBroadcastHandler
- (void)finishBroadcastWithError:(NSError *)error;
@end
#endif
