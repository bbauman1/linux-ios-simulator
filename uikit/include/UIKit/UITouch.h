#pragma once
#import <UIKit/UIResponder.h>
NS_ASSUME_NONNULL_BEGIN
@class UIView, UIWindow, UIGestureRecognizer;
typedef NS_ENUM(NSInteger, UITouchPhase) {
  UITouchPhaseBegan, UITouchPhaseMoved, UITouchPhaseStationary, UITouchPhaseEnded, UITouchPhaseCancelled,
  /// A pointer over a window without a button held. Never sent here: pointers tell hover recognizers.
  UITouchPhaseRegionEntered, UITouchPhaseRegionMoved, UITouchPhaseRegionExited,
};
typedef NS_ENUM(NSInteger, UITouchType) { UITouchTypeDirect, UITouchTypeIndirect, UITouchTypePencil, UITouchTypeStylus = UITouchTypePencil, UITouchTypeIndirectPointer };
typedef NS_OPTIONS(NSInteger, UITouchProperties) { UITouchPropertyForce = 1 << 0, UITouchPropertyAzimuth = 1 << 1, UITouchPropertyAltitude = 1 << 2, UITouchPropertyLocation = 1 << 3, UITouchPropertyRoll = 1 << 4 };
@interface UITouch : NSObject
/// Always a finger, with no pressure and no size.
@property(nonatomic, readonly) UITouchType type;
@property(nonatomic, readonly) CGFloat majorRadius, majorRadiusTolerance, force, maximumPossibleForce, altitudeAngle;
- (CGFloat)azimuthAngleInView:(nullable UIView *)view;
- (CGVector)azimuthUnitVectorInView:(nullable UIView *)view;
- (CGPoint)preciseLocationInView:(nullable UIView *)view;
- (CGPoint)precisePreviousLocationInView:(nullable UIView *)view;
@property(nonatomic, readonly) NSTimeInterval timestamp;
@property(nonatomic, readonly) UITouchPhase phase;
@property(nonatomic, readonly) NSUInteger tapCount;
@property(nonatomic, readonly, strong, nullable) UIWindow *window;
@property(nonatomic, readonly, strong, nullable) UIView *view;
@property(nonatomic, readonly, copy, nullable) NSArray<UIGestureRecognizer *> *gestureRecognizers;
- (CGPoint)locationInView:(nullable UIView *)view;
- (CGPoint)previousLocationInView:(nullable UIView *)view;
/// Only a pencil's touches have values that come later, so these are always empty.
@property(nullable, nonatomic, readonly) NSNumber *estimationUpdateIndex;
@property(nonatomic, readonly) UITouchProperties estimatedProperties, estimatedPropertiesExpectingUpdates;
@property(nonatomic, readonly) CGFloat rollAngle;
@end
typedef NS_ENUM(NSInteger, UIEventType) { UIEventTypeTouches, UIEventTypeMotion, UIEventTypeRemoteControl, UIEventTypePresses, UIEventTypeScroll = 10, UIEventTypeHover = 11, UIEventTypeTransform = 14 };
typedef NS_OPTIONS(NSInteger, UIEventButtonMask) { UIEventButtonMaskPrimary = 1 << 0, UIEventButtonMaskSecondary = 1 << 1 };
@interface UIEvent : NSObject
@property(nonatomic, readonly) UIEventType type;
/// A shake is the only motion, and there is no mouse.
@property(nonatomic, readonly) UIEventSubtype subtype;
@property(nonatomic, readonly) UIEventButtonMask buttonMask;
@property(nonatomic, readonly) NSTimeInterval timestamp;
@property(nonatomic, readonly, nullable) NSSet<UITouch *> *allTouches;
- (nullable NSSet<UITouch *> *)touchesForView:(UIView *)view;
- (nullable NSSet<UITouch *> *)touchesForWindow:(UIWindow *)window;
- (nullable NSSet<UITouch *> *)touchesForGestureRecognizer:(UIGestureRecognizer *)gesture;
/// The touch itself: every move is delivered, and none is guessed ahead.
- (nullable NSArray<UITouch *> *)coalescedTouchesForTouch:(UITouch *)touch;
- (nullable NSArray<UITouch *> *)predictedTouchesForTouch:(UITouch *)touch;
@end
NS_ASSUME_NONNULL_END
