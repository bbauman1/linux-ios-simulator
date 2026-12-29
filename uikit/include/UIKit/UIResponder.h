#pragma once
#import <UIKit/UIKitDefines.h>
#import <UIKit/UITextInput.h>
NS_ASSUME_NONNULL_BEGIN
typedef NS_ENUM(NSInteger, UIEventSubtype) {
  UIEventSubtypeNone = 0, UIEventSubtypeMotionShake = 1,
  UIEventSubtypeRemoteControlPlay = 100, UIEventSubtypeRemoteControlPause, UIEventSubtypeRemoteControlStop, UIEventSubtypeRemoteControlTogglePlayPause,
  UIEventSubtypeRemoteControlNextTrack, UIEventSubtypeRemoteControlPreviousTrack, UIEventSubtypeRemoteControlBeginSeekingBackward,
  UIEventSubtypeRemoteControlEndSeekingBackward, UIEventSubtypeRemoteControlBeginSeekingForward, UIEventSubtypeRemoteControlEndSeekingForward,
};
@class UIView, UIEvent, UITouch, UIKeyCommand;
@protocol UIMenuBuilder;
/// Not posted: text comes from a hardware keyboard, and nothing covers the screen.
UIKIT_EXTERN NSNotificationName const UIKeyboardWillShowNotification, UIKeyboardDidShowNotification, UIKeyboardWillHideNotification, UIKeyboardDidHideNotification, UIKeyboardWillChangeFrameNotification, UIKeyboardDidChangeFrameNotification;
UIKIT_EXTERN NSString *const UIKeyboardFrameBeginUserInfoKey, *const UIKeyboardFrameEndUserInfoKey, *const UIKeyboardAnimationDurationUserInfoKey, *const UIKeyboardAnimationCurveUserInfoKey, *const UIKeyboardIsLocalUserInfoKey;
@interface UIResponder : NSObject <UIResponderStandardEditActions>
@property(nonatomic, readonly, nullable) UIResponder *nextResponder;
@property(nonatomic, readonly) BOOL canBecomeFirstResponder, canResignFirstResponder, isFirstResponder;
- (BOOL)becomeFirstResponder;
- (BOOL)resignFirstResponder;
- (void)touchesBegan:(NSSet<UITouch *> *)touches withEvent:(nullable UIEvent *)event;
- (void)touchesMoved:(NSSet<UITouch *> *)touches withEvent:(nullable UIEvent *)event;
- (void)touchesEnded:(NSSet<UITouch *> *)touches withEvent:(nullable UIEvent *)event;
- (void)touchesCancelled:(NSSet<UITouch *> *)touches withEvent:(nullable UIEvent *)event;
/// Shakes and headset buttons. Nothing sends them yet.
- (void)motionBegan:(UIEventSubtype)motion withEvent:(nullable UIEvent *)event;
- (void)motionEnded:(UIEventSubtype)motion withEvent:(nullable UIEvent *)event;
- (void)motionCancelled:(UIEventSubtype)motion withEvent:(nullable UIEvent *)event;
- (void)remoteControlReceivedWithEvent:(nullable UIEvent *)event;
/// Kept for the app to read: there is no on-screen keyboard yet for these to replace or sit on.
@property(nullable, nonatomic, readonly, strong) __kindof UIView *inputView, *inputAccessoryView;
- (void)reloadInputViews;
- (BOOL)canPerformAction:(SEL)action withSender:(nullable id)sender;
- (nullable id)targetForAction:(SEL)action withSender:(nullable id)sender;
@property(nullable, nonatomic, readonly) NSArray<UIKeyCommand *> *keyCommands;
- (void)buildMenuWithBuilder:(id<UIMenuBuilder>)builder;
@end
NS_ASSUME_NONNULL_END
