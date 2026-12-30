#pragma once
// A device without motion sensors: nothing is available, and updates never come.
#import <Foundation/Foundation.h>
NS_ASSUME_NONNULL_BEGIN
typedef struct { double x, y, z; } CMAcceleration;
typedef struct { double x, y, z; } CMRotationRate;
@interface CMLogItem : NSObject
@property(readonly, nonatomic) NSTimeInterval timestamp;
@end
@interface CMAccelerometerData : CMLogItem
@property(readonly, nonatomic) CMAcceleration acceleration;
@end
@interface CMGyroData : CMLogItem
@property(readonly, nonatomic) CMRotationRate rotationRate;
@end
typedef NS_OPTIONS(NSUInteger, CMAttitudeReferenceFrame) { CMAttitudeReferenceFrameXArbitraryZVertical = 1, CMAttitudeReferenceFrameXArbitraryCorrectedZVertical = 2, CMAttitudeReferenceFrameXMagneticNorthZVertical = 4, CMAttitudeReferenceFrameXTrueNorthZVertical = 8 };
typedef struct { double x, y, z, w; } CMQuaternion;
@interface CMAttitude : NSObject
@property(readonly, nonatomic) CMQuaternion quaternion;
@property(readonly, nonatomic) double roll, pitch, yaw;
@end
@interface CMDeviceMotion : CMLogItem
@property(readonly, nonatomic) CMAttitude *attitude;
@property(readonly, nonatomic) CMAcceleration gravity, userAcceleration;
@property(readonly, nonatomic) CMRotationRate rotationRate;
@property(readonly, nonatomic) double heading;
@end
typedef void (^CMGyroHandler)(CMGyroData *_Nullable gyroData, NSError *_Nullable error);
typedef void (^CMAccelerometerHandler)(CMAccelerometerData *_Nullable data, NSError *_Nullable error);
typedef void (^CMDeviceMotionHandler)(CMDeviceMotion *_Nullable motion, NSError *_Nullable error);
@interface CMMotionManager : NSObject
@property(readonly, nonatomic, getter=isAccelerometerAvailable) BOOL accelerometerAvailable;
@property(readonly, nonatomic, getter=isDeviceMotionAvailable) BOOL deviceMotionAvailable;
@property(readonly, nonatomic, getter=isAccelerometerActive) BOOL accelerometerActive;
@property(readonly, nonatomic, getter=isDeviceMotionActive) BOOL deviceMotionActive;
@property(nonatomic) NSTimeInterval accelerometerUpdateInterval, deviceMotionUpdateInterval, gyroUpdateInterval, magnetometerUpdateInterval;
@property(nullable, readonly) CMAccelerometerData *accelerometerData;
@property(nullable, readonly) CMDeviceMotion *deviceMotion;
- (void)startAccelerometerUpdates;
- (void)startAccelerometerUpdatesToQueue:(NSOperationQueue *)queue withHandler:(CMAccelerometerHandler)handler;
- (void)stopAccelerometerUpdates;
- (void)startDeviceMotionUpdates;
- (void)startDeviceMotionUpdatesUsingReferenceFrame:(CMAttitudeReferenceFrame)frame NS_SWIFT_NAME(startDeviceMotionUpdates(using:));
- (void)startDeviceMotionUpdatesToQueue:(NSOperationQueue *)queue withHandler:(CMDeviceMotionHandler)handler;
- (void)startDeviceMotionUpdatesUsingReferenceFrame:(CMAttitudeReferenceFrame)frame toQueue:(NSOperationQueue *)queue withHandler:(CMDeviceMotionHandler)handler;
- (void)stopDeviceMotionUpdates;
+ (CMAttitudeReferenceFrame)availableAttitudeReferenceFrames;
@property(readonly, nonatomic, getter=isGyroAvailable) BOOL gyroAvailable;
@property(readonly, nonatomic, getter=isGyroActive) BOOL gyroActive;
@property(nullable, readonly) CMGyroData *gyroData;
- (void)startGyroUpdates;
- (void)startGyroUpdatesToQueue:(NSOperationQueue *)queue withHandler:(CMGyroHandler)handler;
- (void)stopGyroUpdates;
@end
@interface CMMotionActivity : CMLogItem
@property(readonly, nonatomic) BOOL stationary, walking, running, automotive, cycling, unknown;
@end
@interface CMMotionActivityManager : NSObject
+ (BOOL)isActivityAvailable;
- (void)startActivityUpdatesToQueue:(NSOperationQueue *)queue withHandler:(void (^)(CMMotionActivity *_Nullable activity))handler;
- (void)stopActivityUpdates;
@end
NS_ASSUME_NONNULL_END
