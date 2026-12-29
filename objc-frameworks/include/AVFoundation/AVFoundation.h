#pragma once
// Names only, so that code which mentions sound and video compiles. Code that uses these classes doesn't link yet.
#import <Foundation/Foundation.h>
#import <QuartzCore/QuartzCore.h>
#import <CoreMedia/CoreMedia.h>
NS_ASSUME_NONNULL_BEGIN
typedef NS_ENUM(NSInteger, AVCaptureVideoOrientation) { AVCaptureVideoOrientationPortrait = 1, AVCaptureVideoOrientationPortraitUpsideDown, AVCaptureVideoOrientationLandscapeRight, AVCaptureVideoOrientationLandscapeLeft };
typedef NS_ENUM(NSInteger, AVCaptureDevicePosition) { AVCaptureDevicePositionUnspecified, AVCaptureDevicePositionBack, AVCaptureDevicePositionFront };
typedef NS_ENUM(NSInteger, AVCaptureFocusMode) { AVCaptureFocusModeLocked, AVCaptureFocusModeAutoFocus, AVCaptureFocusModeContinuousAutoFocus };
typedef NS_ENUM(NSInteger, AVCaptureExposureMode) { AVCaptureExposureModeLocked, AVCaptureExposureModeAutoExpose, AVCaptureExposureModeContinuousAutoExposure, AVCaptureExposureModeCustom };
typedef NS_ENUM(NSInteger, AVCaptureFlashMode) { AVCaptureFlashModeOff, AVCaptureFlashModeOn, AVCaptureFlashModeAuto };
typedef NS_ENUM(NSInteger, AVCaptureSessionInterruptionReason) { AVCaptureSessionInterruptionReasonVideoDeviceNotAvailableInBackground = 1, AVCaptureSessionInterruptionReasonAudioDeviceInUseByAnotherClient, AVCaptureSessionInterruptionReasonVideoDeviceInUseByAnotherClient };
@interface AVAsset : NSObject
@property(nonatomic, readonly) CMTime duration;
@end
@interface AVURLAsset : AVAsset
- (instancetype)initWithURL:(NSURL *)URL options:(nullable NSDictionary<NSString *, id> *)options;
@property(nonatomic, readonly, copy) NSURL *URL;
@end
@interface AVPlayerItem : NSObject
@end
@interface AVPlayer : NSObject
@end
@interface AVPlayerLayer : CALayer
@property(nullable, nonatomic, strong) AVPlayer *player;
@end
@interface AVCaptureDevice : NSObject
@end
@interface AVCaptureConnection : NSObject
@end
@interface AVCaptureSession : NSObject
@end
@interface AVCaptureOutput : NSObject
@end
@interface AVCaptureVideoDataOutput : AVCaptureOutput
@end
@interface AVCaptureAudioDataOutput : AVCaptureOutput
@end
@interface AVCaptureMetadataOutput : AVCaptureOutput
@end
@interface AVCapturePhotoOutput : AVCaptureOutput
@end
@protocol AVCapturePhotoCaptureDelegate <NSObject>
@end
@interface AVMetadataObject : NSObject
@end
@interface AVMetadataMachineReadableCodeObject : AVMetadataObject
@end
NS_ASSUME_NONNULL_END
