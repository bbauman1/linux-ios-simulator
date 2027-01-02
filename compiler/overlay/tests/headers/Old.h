#import <UIKit/UIKit.h>
#include <mach/mach.h>
#include <mach/mach_time.h>
#include <mach-o/dyld.h>
#include <sys/sysctl.h>
#import <CoreMedia/CoreMedia.h>
@interface Old : NSObject
- (CMTime)after:(CMTime)t;
@end
