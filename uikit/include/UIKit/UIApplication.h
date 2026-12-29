#pragma once
#import <UIKit/UIResponder.h>
NS_ASSUME_NONNULL_BEGIN
@class UIWindow, UIApplication, UIScene, UISceneSession, UISceneConfiguration, UISceneConnectionOptions;
typedef NS_ENUM(NSInteger, UIApplicationState) { UIApplicationStateActive, UIApplicationStateInactive, UIApplicationStateBackground };
@protocol UIApplicationDelegate <NSObject>
@optional
- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(nullable NSDictionary *)launchOptions;
- (UISceneConfiguration *)application:(UIApplication *)application configurationForConnectingSceneSession:(UISceneSession *)connectingSceneSession options:(UISceneConnectionOptions *)options;
- (void)applicationDidBecomeActive:(UIApplication *)application;
- (void)applicationWillResignActive:(UIApplication *)application;
- (void)applicationDidEnterBackground:(UIApplication *)application;
- (void)applicationWillEnterForeground:(UIApplication *)application;
- (void)applicationWillTerminate:(UIApplication *)application;
@property(nullable, nonatomic, strong) UIWindow *window;
@end
/// Never entered: the run loop stays in the default mode while a finger is down. Timers may still be added to it, and then don't fire.
UIKIT_EXTERN NSRunLoopMode const UITrackingRunLoopMode;
typedef NSUInteger UIBackgroundTaskIdentifier NS_TYPED_ENUM;
UIKIT_EXTERN const UIBackgroundTaskIdentifier UIBackgroundTaskInvalid;
typedef NS_ENUM(NSInteger, UIUserInterfaceLayoutDirection) { UIUserInterfaceLayoutDirectionLeftToRight, UIUserInterfaceLayoutDirectionRightToLeft };
typedef NS_ENUM(NSInteger, UIBackgroundRefreshStatus) { UIBackgroundRefreshStatusRestricted, UIBackgroundRefreshStatusDenied, UIBackgroundRefreshStatusAvailable };
@interface UIApplication : UIResponder
@property(class, nonatomic, readonly) UIApplication *sharedApplication;
@property(nullable, nonatomic, weak) id<UIApplicationDelegate> delegate;
@property(nonatomic, readonly) NSArray<__kindof UIWindow *> *windows;
@property(nullable, nonatomic, readonly) UIWindow *keyWindow;
@property(nonatomic, readonly) UIApplicationState applicationState;
@property(nonatomic, readonly) UIContentSizeCategory preferredContentSizeCategory;
@property(nonatomic, readonly) NSSet<UIScene *> *connectedScenes;
/// Follows the language. Views are laid out from left to right all the same.
@property(nonatomic, readonly) UIUserInterfaceLayoutDirection userInterfaceLayoutDirection;
@property(nonatomic, getter=isIdleTimerDisabled) BOOL idleTimerDisabled;
@property(nonatomic) NSInteger applicationIconBadgeNumber;
@property(nonatomic, readonly, getter=isProtectedDataAvailable) BOOL protectedDataAvailable;
@property(nonatomic, readonly) UIBackgroundRefreshStatus backgroundRefreshStatus;
@property(nonatomic, readonly) BOOL supportsMultipleScenes;
/// Apps are never stopped in the background, so a task never expires.
- (UIBackgroundTaskIdentifier)beginBackgroundTaskWithExpirationHandler:(void (^_Nullable)(void))handler;
- (UIBackgroundTaskIdentifier)beginBackgroundTaskWithName:(nullable NSString *)name expirationHandler:(void (^_Nullable)(void))handler;
- (void)endBackgroundTask:(UIBackgroundTaskIdentifier)identifier;
@property(nonatomic, readonly) NSTimeInterval backgroundTimeRemaining;
- (void)sendEvent:(UIEvent *)event;
- (BOOL)sendAction:(SEL)action to:(nullable id)target from:(nullable id)sender forEvent:(nullable UIEvent *)event;
@end
/// The app starts and becomes active. It doesn't go to the background or run out of memory, so only those two are posted.
UIKIT_EXTERN NSNotificationName const UIApplicationDidFinishLaunchingNotification, UIApplicationDidBecomeActiveNotification,
    UIApplicationWillResignActiveNotification, UIApplicationDidEnterBackgroundNotification, UIApplicationWillEnterForegroundNotification,
    UIApplicationWillTerminateNotification, UIApplicationDidReceiveMemoryWarningNotification, UIApplicationSignificantTimeChangeNotification,
    UIApplicationUserDidTakeScreenshotNotification, UIApplicationBackgroundRefreshStatusDidChangeNotification,
    UIApplicationProtectedDataWillBecomeUnavailable, UIApplicationProtectedDataDidBecomeAvailable;
UIKIT_EXTERN int UIApplicationMain(int argc, char *_Nullable *_Nonnull argv, NSString *_Nullable principalClassName, NSString *_Nullable delegateClassName);
NS_ASSUME_NONNULL_END
