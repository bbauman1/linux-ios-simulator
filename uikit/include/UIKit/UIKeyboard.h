#pragma once
#import <UIKit/UIView.h>
#import <UIKit/NSLayoutConstraint.h>
NS_ASSUME_NONNULL_BEGIN
/// Sent when the on-screen keyboard, or a view above it, comes, goes or changes its height. The object is nil.
UIKIT_EXTERN NSNotificationName const UIKeyboardWillShowNotification, UIKeyboardDidShowNotification, UIKeyboardWillHideNotification, UIKeyboardDidHideNotification;
UIKIT_EXTERN NSNotificationName const UIKeyboardWillChangeFrameNotification, UIKeyboardDidChangeFrameNotification;
UIKIT_EXTERN NSString *const UIKeyboardFrameBeginUserInfoKey, *const UIKeyboardFrameEndUserInfoKey;  // NSValue of CGRect, in screen coordinates
UIKIT_EXTERN NSString *const UIKeyboardAnimationDurationUserInfoKey, *const UIKeyboardAnimationCurveUserInfoKey, *const UIKeyboardIsLocalUserInfoKey;
/// The room the keyboard takes in its view. Without a keyboard it is the bottom of the safe area.
@interface UIKeyboardLayoutGuide : UILayoutGuide
@property(nonatomic) BOOL followsUndockedKeyboard;  // the keyboard never floats here
@property(nonatomic) BOOL usesBottomSafeArea;
@end
@interface UIView (UIKeyboardLayoutGuide)
@property(nonatomic, readonly, strong) UIKeyboardLayoutGuide *keyboardLayoutGuide;
@end
NS_ASSUME_NONNULL_END
