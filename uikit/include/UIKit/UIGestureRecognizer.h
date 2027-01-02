#pragma once
#import <UIKit/UITouch.h>
NS_ASSUME_NONNULL_BEGIN
@class UIView, UIGestureRecognizer, UIPress;
typedef NS_ENUM(NSInteger, UIGestureRecognizerState) {
  UIGestureRecognizerStatePossible, UIGestureRecognizerStateBegan, UIGestureRecognizerStateChanged,
  UIGestureRecognizerStateEnded, UIGestureRecognizerStateCancelled, UIGestureRecognizerStateFailed,
  UIGestureRecognizerStateRecognized = UIGestureRecognizerStateEnded,
};
@protocol UIGestureRecognizerDelegate <NSObject>
@optional
- (BOOL)gestureRecognizerShouldBegin:(UIGestureRecognizer *)g;
- (BOOL)gestureRecognizer:(UIGestureRecognizer *)g shouldReceiveTouch:(UITouch *)touch;
- (BOOL)gestureRecognizer:(UIGestureRecognizer *)g shouldReceivePress:(UIPress *)press;
- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gestureRecognizer shouldReceiveEvent:(UIEvent *)event NS_SWIFT_NAME(gestureRecognizer(_:shouldReceive:));
- (BOOL)gestureRecognizer:(UIGestureRecognizer *)g shouldRecognizeSimultaneouslyWithGestureRecognizer:(UIGestureRecognizer *)other;
/// Asked each time a gesture would begin: whether it waits until the other one has failed.
- (BOOL)gestureRecognizer:(UIGestureRecognizer *)g shouldRequireFailureOfGestureRecognizer:(UIGestureRecognizer *)other;
- (BOOL)gestureRecognizer:(UIGestureRecognizer *)g shouldBeRequiredToFailByGestureRecognizer:(UIGestureRecognizer *)other;
@end
@interface UIGestureRecognizer : NSObject
- (instancetype)initWithTarget:(nullable id)target action:(nullable SEL)action NS_DESIGNATED_INITIALIZER;
- (instancetype)init;
- (void)addTarget:(id)target action:(SEL)action;
- (void)removeTarget:(nullable id)target action:(nullable SEL)action;
/// Subclasses set this; everyone else reads it.
@property(nonatomic) UIGestureRecognizerState state;
@property(nullable, nonatomic, weak) id<UIGestureRecognizerDelegate> delegate;
@property(nonatomic, getter=isEnabled) BOOL enabled;
@property(nullable, nonatomic, readonly) UIView *view;
@property(nonatomic) BOOL cancelsTouchesInView;
/// Kept, but not followed yet: views hear of touches at once.
@property(nonatomic) BOOL delaysTouchesBegan, delaysTouchesEnded;
@property(nullable, nonatomic, copy) NSString *name;
@property(nonatomic, readonly) NSUInteger numberOfTouches;
- (void)requireGestureRecognizerToFail:(UIGestureRecognizer *)other;
/// For subclasses to override.
- (BOOL)shouldRequireFailureOfGestureRecognizer:(UIGestureRecognizer *)other;
- (BOOL)shouldBeRequiredToFailByGestureRecognizer:(UIGestureRecognizer *)other;
- (BOOL)canBePreventedByGestureRecognizer:(UIGestureRecognizer *)other;
/// Asked before a touch of the event is given to the recognizer.
- (BOOL)shouldReceiveEvent:(UIEvent *)event NS_SWIFT_NAME(shouldReceive(_:));
/// The recognizer hears no more of this touch, and the touch stays with its view.
- (void)ignoreTouch:(UITouch *)touch forEvent:(UIEvent *)event NS_SWIFT_NAME(ignore(_:for:));
- (CGPoint)locationInView:(nullable UIView *)view;
- (CGPoint)locationOfTouch:(NSUInteger)index inView:(nullable UIView *)view;
// For subclasses.
- (void)reset;
- (BOOL)canPreventGestureRecognizer:(UIGestureRecognizer *)other;
- (void)touchesBegan:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event;
- (void)touchesMoved:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event;
- (void)touchesEnded:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event;
- (void)touchesCancelled:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event;
- (void)touchesEstimatedPropertiesUpdated:(NSSet<UITouch *> *)touches;
@end
@interface UITapGestureRecognizer : UIGestureRecognizer
@property(nonatomic) NSUInteger numberOfTapsRequired, numberOfTouchesRequired;
@property(nonatomic) UIEventButtonMask buttonMaskRequired;
@end
typedef NS_OPTIONS(NSInteger, UIScrollTypeMask) { UIScrollTypeMaskDiscrete = 1 << 0, UIScrollTypeMaskContinuous = 1 << 1, UIScrollTypeMaskAll = 3 };
@interface UIPanGestureRecognizer : UIGestureRecognizer
/// Kept for the app; there is no mouse or trackpad.
@property(nonatomic) UIScrollTypeMask allowedScrollTypesMask;
@property(nonatomic) NSUInteger minimumNumberOfTouches, maximumNumberOfTouches;
- (CGPoint)translationInView:(nullable UIView *)view;
- (void)setTranslation:(CGPoint)translation inView:(nullable UIView *)view;
- (CGPoint)velocityInView:(nullable UIView *)view;
@end
/// Never begins, because there is no pointer.
@interface UIHoverGestureRecognizer : UIGestureRecognizer
@property(nonatomic, readonly) CGFloat zOffset, altitudeAngle, rollAngle;
- (CGFloat)azimuthAngleInView:(nullable UIView *)view;
- (CGVector)azimuthUnitVectorInView:(nullable UIView *)view;
@end
typedef NS_OPTIONS(NSUInteger, UISwipeGestureRecognizerDirection) {
  UISwipeGestureRecognizerDirectionRight = 1 << 0, UISwipeGestureRecognizerDirectionLeft = 1 << 1,
  UISwipeGestureRecognizerDirectionUp = 1 << 2, UISwipeGestureRecognizerDirectionDown = 1 << 3,
};
@interface UISwipeGestureRecognizer : UIGestureRecognizer
@property(nonatomic) NSUInteger numberOfTouchesRequired;
/// Right unless it is set.
@property(nonatomic) UISwipeGestureRecognizerDirection direction;
@end
@interface UILongPressGestureRecognizer : UIGestureRecognizer
@property(nonatomic) NSTimeInterval minimumPressDuration;
@property(nonatomic) CGFloat allowableMovement;
/// Taps before the finger that stays, 0 unless set, and fingers, 1 unless set.
@property(nonatomic) NSUInteger numberOfTapsRequired, numberOfTouchesRequired;
@end
/// Two fingers moving apart or together.
@interface UIPinchGestureRecognizer : UIGestureRecognizer
@property(nonatomic) CGFloat scale;
/// Scale per second.
@property(nonatomic, readonly) CGFloat velocity;
@end
/// Two fingers turning. In radians, clockwise.
@interface UIRotationGestureRecognizer : UIGestureRecognizer
@property(nonatomic) CGFloat rotation;
@property(nonatomic, readonly) CGFloat velocity;
@end
/// A pan that starts at the edge of the screen.
@interface UIScreenEdgePanGestureRecognizer : UIPanGestureRecognizer
@property(nonatomic) UIRectEdge edges;
@end
NS_ASSUME_NONNULL_END
