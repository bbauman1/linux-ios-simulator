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
- (instancetype)initWithEventHandler:(void (^)(AVCaptureEvent *event))handler;
- (instancetype)initWithPrimaryEventHandler:(void (^)(AVCaptureEvent *event))primary secondaryEventHandler:(void (^)(AVCaptureEvent *event))secondary;
@property(nonatomic, getter=isEnabled) BOOL enabled;
@end
NS_ASSUME_NONNULL_END
