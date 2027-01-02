#pragma once
#import <UIKit/UIKitDefines.h>
#import <UIKit/UITextInput.h>
NS_ASSUME_NONNULL_BEGIN
@class UICommand;
typedef NS_ENUM(NSInteger, UIEventSubtype) {
  UIEventSubtypeNone = 0, UIEventSubtypeMotionShake = 1,
  UIEventSubtypeRemoteControlPlay = 100, UIEventSubtypeRemoteControlPause, UIEventSubtypeRemoteControlStop, UIEventSubtypeRemoteControlTogglePlayPause,
  UIEventSubtypeRemoteControlNextTrack, UIEventSubtypeRemoteControlPreviousTrack, UIEventSubtypeRemoteControlBeginSeekingBackward,
  UIEventSubtypeRemoteControlEndSeekingBackward, UIEventSubtypeRemoteControlBeginSeekingForward, UIEventSubtypeRemoteControlEndSeekingForward,
};
typedef NS_ENUM(NSInteger, UIEditingInteractionConfiguration) { UIEditingInteractionConfigurationNone, UIEditingInteractionConfigurationDefault };
@class UIView, UIEvent, UITouch, UIKeyCommand, UITextInputMode;
@protocol UIMenuBuilder;
@interface UIResponder : NSObject <UIResponderStandardEditActions>
@property(nonatomic, readonly, nullable) UIResponder *nextResponder;
@property(nonatomic, readonly) BOOL canBecomeFirstResponder, canResignFirstResponder, isFirstResponder;
/// The language to type in. A field can name another one, such as emoji, but there is only the app's own.
@property(nullable, nonatomic, readonly, strong) UITextInputMode *textInputMode;
@property(nullable, nonatomic, readonly, strong) NSString *textInputContextIdentifier;
- (BOOL)becomeFirstResponder;
- (BOOL)resignFirstResponder;
- (void)touchesBegan:(NSSet<UITouch *> *)touches withEvent:(nullable UIEvent *)event;
- (void)touchesMoved:(NSSet<UITouch *> *)touches withEvent:(nullable UIEvent *)event;
- (void)touchesEnded:(NSSet<UITouch *> *)touches withEvent:(nullable UIEvent *)event;
- (void)touchesCancelled:(NSSet<UITouch *> *)touches withEvent:(nullable UIEvent *)event;
/// Never called: touches here have their final values from the start.
- (void)touchesEstimatedPropertiesUpdated:(NSSet<UITouch *> *)touches;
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
/// A command is about to be shown in a menu and this responder would run it: change its title, state or attributes here.
- (void)validateCommand:(UICommand *)command NS_SWIFT_NAME(validate(_:));
- (void)buildMenuWithBuilder:(id<UIMenuBuilder>)builder;
/// The nearest one up the responder chain. Every window has its own, and what is typed into text fields and text views is undone there.
@property(nullable, nonatomic, readonly) NSUndoManager *undoManager;
@property(nonatomic, readonly) UIEditingInteractionConfiguration editingInteractionConfiguration;
@end
#ifndef __swift__  // Stock Swift has NSUserActivity from elsewhere, and its UIResponder has these itself.
@class NSUserActivity;
@protocol UIUserActivityRestoring <NSObject>
- (void)restoreUserActivityState:(NSUserActivity *)userActivity;
@end
/// A place to keep what the user is doing. Nothing asks for it yet.
@interface UIResponder (ActivityContinuation) <UIUserActivityRestoring>
@property(nullable, nonatomic, strong) NSUserActivity *userActivity;
- (void)updateUserActivityState:(NSUserActivity *)activity;
@end
#endif
NS_ASSUME_NONNULL_END
