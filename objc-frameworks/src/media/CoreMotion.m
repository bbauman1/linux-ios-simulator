// Left out where Swift's CoreMotion serves Objective-C too
#import <CoreMotion/CoreMotion.h>

@implementation CMLogItem
@end
@implementation CMAccelerometerData
@end
@implementation CMAttitude
@end
@implementation CMDeviceMotion
@end
@implementation CMMotionActivity
@end
@implementation CMGyroData
@end
@implementation CMMotionManager
- (void)startAccelerometerUpdates {}
- (void)startAccelerometerUpdatesToQueue:(NSOperationQueue *)q withHandler:(CMAccelerometerHandler)h {}
- (void)stopAccelerometerUpdates {}
- (void)startDeviceMotionUpdates {}
- (void)startDeviceMotionUpdatesUsingReferenceFrame:(CMAttitudeReferenceFrame)f {}
- (void)startDeviceMotionUpdatesToQueue:(NSOperationQueue *)q withHandler:(CMDeviceMotionHandler)h {}
- (void)startDeviceMotionUpdatesUsingReferenceFrame:(CMAttitudeReferenceFrame)f toQueue:(NSOperationQueue *)q withHandler:(CMDeviceMotionHandler)h {}
- (void)stopDeviceMotionUpdates {}
+ (CMAttitudeReferenceFrame)availableAttitudeReferenceFrames { return 0; }
- (void)startGyroUpdates {}
- (void)startGyroUpdatesToQueue:(NSOperationQueue *)q withHandler:(CMGyroHandler)h {}
- (void)stopGyroUpdates {}
@end
@implementation CMMotionActivityManager
+ (BOOL)isActivityAvailable { return NO; }
- (void)startActivityUpdatesToQueue:(NSOperationQueue *)q withHandler:(void (^)(CMMotionActivity *))h {}
- (void)stopActivityUpdates {}
@end
