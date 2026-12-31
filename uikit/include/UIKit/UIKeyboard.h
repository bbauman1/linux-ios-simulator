#pragma once
#import <UIKit/UIView.h>
#import <UIKit/NSLayoutConstraint.h>
NS_ASSUME_NONNULL_BEGIN
/// Sent when the on-screen keyboard, or a view above it, comes, goes or changes its height. The object is nil.
UIKIT_EXTERN NSNotificationName const UIKeyboardWillShowNotification, UIKeyboardDidShowNotification, UIKeyboardWillHideNotification, UIKeyboardDidHideNotification;
UIKIT_EXTERN NSNotificationName const UIKeyboardWillChangeFrameNotification, UIKeyboardDidChangeFrameNotification;
// NSValue of CGPoint and of CGRect, from before the frames.
UIKIT_EXTERN NSString *const UIKeyboardCenterBeginUserInfoKey, *const UIKeyboardCenterEndUserInfoKey, *const UIKeyboardBoundsUserInfoKey;
UIKIT_EXTERN NSString *const UIKeyboardFrameBeginUserInfoKey, *const UIKeyboardFrameEndUserInfoKey;  // NSValue of CGRect, in screen coordinates
UIKIT_EXTERN NSString *const UIKeyboardAnimationDurationUserInfoKey, *const UIKeyboardAnimationCurveUserInfoKey, *const UIKeyboardIsLocalUserInfoKey;
/// Constraints that hold only while the guide is near an edge of its view, or away from it.
@interface UITrackingLayoutGuide : UILayoutGuide
- (void)setConstraints:(NSArray<NSLayoutConstraint *> *)trackedConstraints activeWhenNearEdge:(NSDirectionalRectEdge)edge;
- (void)setConstraints:(NSArray<NSLayoutConstraint *> *)trackedConstraints activeWhenAwayFromEdge:(NSDirectionalRectEdge)edge;
- (NSArray<NSLayoutConstraint *> *)constraintsActiveWhenNearEdge:(NSDirectionalRectEdge)edge NS_SWIFT_NAME(constraints(activeWhenNearEdge:));
- (NSArray<NSLayoutConstraint *> *)constraintsActiveWhenAwayFromEdge:(NSDirectionalRectEdge)edge NS_SWIFT_NAME(constraints(activeWhenAwayFrom:));
- (void)removeAllTrackedConstraints;
@end
/// The room the keyboard takes in its view. Without a keyboard it is the bottom of the safe area.
@interface UIKeyboardLayoutGuide : UITrackingLayoutGuide
@property(nonatomic) BOOL followsUndockedKeyboard;  // the keyboard never floats here
@property(nonatomic) BOOL usesBottomSafeArea;
/// How far above the keyboard a finger already moves it. Kept only: scrolling closes the keyboard here from anywhere.
@property(nonatomic) CGFloat keyboardDismissPadding;
@end
@interface UIView (UIKeyboardLayoutGuide)
@property(nonatomic, readonly, strong) UIKeyboardLayoutGuide *keyboardLayoutGuide;
@end
NS_ASSUME_NONNULL_END
