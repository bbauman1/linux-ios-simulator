#pragma once
#import <UIKit/UIKit.h>
#import <AVFoundation/AVFoundation.h>
NS_ASSUME_NONNULL_BEGIN
typedef NS_ENUM(NSUInteger, AVCaptureEventPhase) { AVCaptureEventPhaseBegan, AVCaptureEventPhaseEnded, AVCaptureEventPhaseCancelled };
@interface AVCaptureEvent : NSObject
@property(nonatomic, readonly) AVCaptureEventPhase phase;
@end
/// Hardware camera buttons: there are none, so the handlers are never called.
@interface AVCaptureEventInteraction : NSObject <UIInteraction>
- (instancetype)initWithEventHandler:(void (^)(AVCaptureEvent *event))handler NS_SWIFT_NAME(init(handler:));
- (instancetype)initWithPrimaryEventHandler:(void (^)(AVCaptureEvent *event))primary secondaryEventHandler:(void (^)(AVCaptureEvent *event))secondary NS_SWIFT_NAME(init(primary:secondary:));
@property(nonatomic, getter=isEnabled) BOOL enabled;
@end

// MARK: Picture in picture. Not supported on this device, so it never starts and calls no delegate.
@class AVPictureInPictureController;
@protocol AVPictureInPictureControllerDelegate <NSObject>
@optional
- (void)pictureInPictureControllerWillStartPictureInPicture:(AVPictureInPictureController *)controller NS_SWIFT_NAME(pictureInPictureControllerWillStartPictureInPicture(_:));
- (void)pictureInPictureControllerDidStartPictureInPicture:(AVPictureInPictureController *)controller NS_SWIFT_NAME(pictureInPictureControllerDidStartPictureInPicture(_:));
- (void)pictureInPictureControllerWillStopPictureInPicture:(AVPictureInPictureController *)controller NS_SWIFT_NAME(pictureInPictureControllerWillStopPictureInPicture(_:));
- (void)pictureInPictureControllerDidStopPictureInPicture:(AVPictureInPictureController *)controller NS_SWIFT_NAME(pictureInPictureControllerDidStopPictureInPicture(_:));
- (void)pictureInPictureController:(AVPictureInPictureController *)controller failedToStartPictureInPictureWithError:(NSError *)error NS_SWIFT_NAME(pictureInPictureController(_:failedToStartPictureInPictureWithError:));
- (void)pictureInPictureController:(AVPictureInPictureController *)controller restoreUserInterfaceForPictureInPictureStopWithCompletionHandler:(void (^)(BOOL restored))completionHandler
    NS_SWIFT_NAME(pictureInPictureController(_:restoreUserInterfaceForPictureInPictureStopWithCompletionHandler:));
@end
@protocol AVPictureInPictureSampleBufferPlaybackDelegate <NSObject>
- (void)pictureInPictureController:(AVPictureInPictureController *)controller setPlaying:(BOOL)playing NS_SWIFT_NAME(pictureInPictureController(_:setPlaying:));
- (CMTimeRange)pictureInPictureControllerTimeRangeForPlayback:(AVPictureInPictureController *)controller NS_SWIFT_NAME(pictureInPictureControllerTimeRangeForPlayback(_:));
- (BOOL)pictureInPictureControllerIsPlaybackPaused:(AVPictureInPictureController *)controller NS_SWIFT_NAME(pictureInPictureControllerIsPlaybackPaused(_:));
- (void)pictureInPictureController:(AVPictureInPictureController *)controller didTransitionToRenderSize:(CMVideoDimensions)newRenderSize NS_SWIFT_NAME(pictureInPictureController(_:didTransitionToRenderSize:));
- (void)pictureInPictureController:(AVPictureInPictureController *)controller skipByInterval:(CMTime)skipInterval completionHandler:(void (^)(void))completionHandler NS_SWIFT_NAME(pictureInPictureController(_:skipByInterval:completion:));
@end
@interface AVPictureInPictureVideoCallViewController : UIViewController
@end
@class AVRoutePickerView;
@protocol AVRoutePickerViewDelegate <NSObject>
@optional
- (void)routePickerViewWillBeginPresentingRoutes:(AVRoutePickerView *)routePickerView;
- (void)routePickerViewDidEndPresentingRoutes:(AVRoutePickerView *)routePickerView;
@end
/// The AirPlay button. No other screens or speakers are ever around, so a tap does nothing.
@interface AVRoutePickerView : UIView
@property(nonatomic, weak, nullable) id<AVRoutePickerViewDelegate> delegate;
@property(nonatomic, strong, null_resettable) UIColor *activeTintColor;
@property(nonatomic) BOOL prioritizesVideoDevices;
@end
NS_SWIFT_NAME(AVPictureInPictureController.ContentSource)
@interface AVPictureInPictureControllerContentSource : NSObject
- (instancetype)initWithPlayerLayer:(AVPlayerLayer *)playerLayer;
- (instancetype)initWithSampleBufferDisplayLayer:(AVSampleBufferDisplayLayer *)layer playbackDelegate:(id<AVPictureInPictureSampleBufferPlaybackDelegate>)playbackDelegate;
- (instancetype)initWithActiveVideoCallSourceView:(UIView *)sourceView contentViewController:(AVPictureInPictureVideoCallViewController *)contentViewController;
@property(nonatomic, readonly, nullable) AVPlayerLayer *playerLayer;
@property(nonatomic, readonly, nullable) AVSampleBufferDisplayLayer *sampleBufferDisplayLayer;
@property(nonatomic, readonly, weak, nullable) UIView *activeVideoCallSourceView;
@end
@interface AVPictureInPictureController : NSObject
+ (BOOL)isPictureInPictureSupported;
- (nullable instancetype)initWithPlayerLayer:(AVPlayerLayer *)playerLayer;
- (instancetype)initWithContentSource:(AVPictureInPictureControllerContentSource *)contentSource;
@property(nonatomic, strong, nullable) AVPictureInPictureControllerContentSource *contentSource;
@property(nonatomic, readonly) AVPlayerLayer *playerLayer;
@property(nonatomic, weak, nullable) id<AVPictureInPictureControllerDelegate> delegate;
@property(nonatomic, readonly, getter=isPictureInPicturePossible) BOOL pictureInPicturePossible;
@property(nonatomic, readonly, getter=isPictureInPictureActive) BOOL pictureInPictureActive;
@property(nonatomic, readonly, getter=isPictureInPictureSuspended) BOOL pictureInPictureSuspended;
@property(nonatomic) BOOL requiresLinearPlayback, canStartPictureInPictureAutomaticallyFromInline;
- (void)startPictureInPicture;
- (void)stopPictureInPicture;
- (void)invalidatePlaybackState;
@end
NS_ASSUME_NONNULL_END
