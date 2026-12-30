#pragma once
#import <UIKit/UIView.h>
NS_ASSUME_NONNULL_BEGIN
@interface UIScreen : NSObject
@property(class, nonatomic, readonly) UIScreen *mainScreen;
@property(nonatomic, readonly) CGRect bounds;
@property(nonatomic, readonly) CGFloat scale;
@end
typedef CGFloat UIWindowLevel NS_TYPED_EXTENSIBLE_ENUM;
UIKIT_EXTERN const UIWindowLevel UIWindowLevelNormal, UIWindowLevelAlert, UIWindowLevelStatusBar;
@class UIWindowScene;
@interface UIWindow : UIView
- (instancetype)initWithWindowScene:(UIWindowScene *)windowScene;
@property(nullable, nonatomic, weak) UIWindowScene *windowScene;
@property(nonatomic) UIWindowLevel windowLevel;
@property(nonatomic, strong) UIScreen *screen;
@property(nonatomic, readonly, getter=isKeyWindow) BOOL keyWindow;
@property(nullable, nonatomic, strong) UIViewController *rootViewController;
- (void)makeKeyWindow NS_SWIFT_NAME(makeKey());
- (void)makeKeyAndVisible;
/// Asked before the window becomes the key window.
@property(nonatomic, readonly) BOOL canBecomeKeyWindow NS_SWIFT_NAME(canBecomeKey);
- (void)becomeKeyWindow;
- (void)resignKeyWindow;
- (void)sendEvent:(UIEvent *)event NS_SWIFT_NAME(sendEvent(_:));
@end
/// The object is the window.
UIKIT_EXTERN NSNotificationName const UIWindowDidBecomeVisibleNotification, UIWindowDidBecomeHiddenNotification, UIWindowDidBecomeKeyNotification, UIWindowDidResignKeyNotification;
NS_ASSUME_NONNULL_END
