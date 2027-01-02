#pragma once
#import <UIKit/UIResponder.h>
#import <UIKit/UIDevice.h>
NS_ASSUME_NONNULL_BEGIN
@class UIUserNotificationSettings;
@class UILocalNotification;
@class UISceneSessionActivationRequest, UISceneActivationRequestOptions, UISceneDestructionRequestOptions, UIWindow, UIApplication, UIScene, UISceneSession, UISceneConfiguration, UISceneConnectionOptions;
/// For `setMinimumBackgroundFetchInterval:`, which changes nothing: apps aren't woken in the background.
UIKIT_EXTERN const NSTimeInterval UIApplicationBackgroundFetchIntervalMinimum, UIApplicationBackgroundFetchIntervalNever;
typedef NS_ENUM(NSInteger, UIApplicationState) { UIApplicationStateActive, UIApplicationStateInactive, UIApplicationStateBackground };
typedef NS_ENUM(NSUInteger, UIBackgroundFetchResult) { UIBackgroundFetchResultNewData, UIBackgroundFetchResultNoData, UIBackgroundFetchResultFailed };
typedef NSString *UIApplicationLaunchOptionsKey NS_TYPED_ENUM;
UIKIT_EXTERN UIApplicationLaunchOptionsKey const UIApplicationLaunchOptionsURLKey, UIApplicationLaunchOptionsSourceApplicationKey, UIApplicationLaunchOptionsAnnotationKey,
    UIApplicationLaunchOptionsRemoteNotificationKey, UIApplicationLaunchOptionsLocalNotificationKey, UIApplicationLaunchOptionsLocationKey,
    UIApplicationLaunchOptionsUserActivityDictionaryKey, UIApplicationLaunchOptionsUserActivityTypeKey, UIApplicationLaunchOptionsBluetoothCentralsKey, UIApplicationLaunchOptionsBluetoothPeripheralsKey, UIApplicationLaunchOptionsShortcutItemKey;
typedef NSString *UIApplicationExtensionPointIdentifier NS_TYPED_ENUM NS_SWIFT_NAME(UIApplication.ExtensionPointIdentifier);
UIKIT_EXTERN UIApplicationExtensionPointIdentifier const UIApplicationKeyboardExtensionPointIdentifier NS_SWIFT_NAME(UIApplicationExtensionPointIdentifier.keyboard);
typedef NSString *UIApplicationOpenURLOptionsKey NS_TYPED_ENUM;
UIKIT_EXTERN UIApplicationOpenURLOptionsKey const UIApplicationOpenURLOptionsSourceApplicationKey, UIApplicationOpenURLOptionsAnnotationKey, UIApplicationOpenURLOptionsOpenInPlaceKey;
typedef NS_ENUM(NSInteger, UIInterfaceOrientation) {
  UIInterfaceOrientationUnknown = UIDeviceOrientationUnknown, UIInterfaceOrientationPortrait = UIDeviceOrientationPortrait,
  UIInterfaceOrientationPortraitUpsideDown = UIDeviceOrientationPortraitUpsideDown,
  UIInterfaceOrientationLandscapeLeft = UIDeviceOrientationLandscapeRight, UIInterfaceOrientationLandscapeRight = UIDeviceOrientationLandscapeLeft,
};
typedef NS_OPTIONS(NSUInteger, UIInterfaceOrientationMask) {
  UIInterfaceOrientationMaskPortrait = 1 << UIInterfaceOrientationPortrait, UIInterfaceOrientationMaskPortraitUpsideDown = 1 << UIInterfaceOrientationPortraitUpsideDown,
  UIInterfaceOrientationMaskLandscapeLeft = 1 << UIInterfaceOrientationLandscapeLeft, UIInterfaceOrientationMaskLandscapeRight = 1 << UIInterfaceOrientationLandscapeRight,
  UIInterfaceOrientationMaskLandscape = UIInterfaceOrientationMaskLandscapeLeft | UIInterfaceOrientationMaskLandscapeRight,
  UIInterfaceOrientationMaskAllButUpsideDown = UIInterfaceOrientationMaskPortrait | UIInterfaceOrientationMaskLandscape,
  UIInterfaceOrientationMaskAll = UIInterfaceOrientationMaskAllButUpsideDown | UIInterfaceOrientationMaskPortraitUpsideDown,
};
#ifndef __swift__
@class NSUserActivity;
@protocol UIUserActivityRestoring <NSObject>
- (void)restoreUserActivityState:(NSUserActivity *)activity;
@end
#endif
@protocol UIApplicationDelegate <NSObject>
@optional
- (BOOL)application:(UIApplication *)application willFinishLaunchingWithOptions:(nullable NSDictionary<UIApplicationLaunchOptionsKey, id> *)launchOptions;
- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(nullable NSDictionary<UIApplicationLaunchOptionsKey, id> *)launchOptions;
/// Called only where the one above is missing.
- (void)applicationDidFinishLaunching:(UIApplication *)application;
- (UISceneConfiguration *)application:(UIApplication *)application configurationForConnectingSceneSession:(UISceneSession *)connectingSceneSession options:(UISceneConnectionOptions *)options;
- (void)applicationDidBecomeActive:(UIApplication *)application;
- (void)applicationWillResignActive:(UIApplication *)application;
- (void)applicationDidEnterBackground:(UIApplication *)application;
- (void)applicationWillEnterForeground:(UIApplication *)application;
- (void)applicationWillTerminate:(UIApplication *)application;
/// Never asked, because there are no keyboards and the like from other apps.
- (BOOL)application:(UIApplication *)application shouldAllowExtensionPointIdentifier:(UIApplicationExtensionPointIdentifier)extensionPointIdentifier;
- (UIInterfaceOrientationMask)application:(UIApplication *)application supportedInterfaceOrientationsForWindow:(nullable UIWindow *)window;
// Not called: nothing opens URLs in the app, sends it pushes or fetches in the background. Registering for pushes fails.
- (void)applicationDidReceiveMemoryWarning:(UIApplication *)application;
- (BOOL)application:(UIApplication *)application openURL:(NSURL *)url options:(NSDictionary<UIApplicationOpenURLOptionsKey, id> *)options;
- (void)application:(UIApplication *)application didRegisterForRemoteNotificationsWithDeviceToken:(NSData *)deviceToken;
- (void)application:(UIApplication *)application didFailToRegisterForRemoteNotificationsWithError:(NSError *)error;
- (void)application:(UIApplication *)application didRegisterUserNotificationSettings:(UIUserNotificationSettings *)notificationSettings;
- (void)application:(UIApplication *)application didReceiveLocalNotification:(UILocalNotification *)notification;
- (void)application:(UIApplication *)application didReceiveRemoteNotification:(NSDictionary *)userInfo fetchCompletionHandler:(void (^)(UIBackgroundFetchResult result))completionHandler;
#ifndef __swift__  // Swift has NSUserActivity from elsewhere.
- (BOOL)application:(UIApplication *)application continueUserActivity:(NSUserActivity *)userActivity restorationHandler:(void (^)(NSArray<id<UIUserActivityRestoring>> *_Nullable restorableObjects))restorationHandler;
- (BOOL)application:(UIApplication *)application willContinueUserActivityWithType:(NSString *)userActivityType;
- (BOOL)application:(UIApplication *)application openURL:(NSURL *)url sourceApplication:(nullable NSString *)sourceApplication annotation:(id)annotation;
- (BOOL)application:(UIApplication *)application handleOpenURL:(NSURL *)url;
- (void)application:(UIApplication *)application didReceiveRemoteNotification:(NSDictionary *)userInfo;
#endif
- (void)application:(UIApplication *)application performFetchWithCompletionHandler:(void (^)(UIBackgroundFetchResult result))completionHandler;
- (void)application:(UIApplication *)application handleEventsForBackgroundURLSession:(NSString *)identifier completionHandler:(void (^)(void))completionHandler;
@property(nullable, nonatomic, strong) UIWindow *window;
@end
/// Never entered: the run loop stays in the default mode while a finger is down. Timers may still be added to it, and then don't fire.
UIKIT_EXTERN NSRunLoopMode const UITrackingRunLoopMode;
typedef NSUInteger UIBackgroundTaskIdentifier NS_TYPED_ENUM;
UIKIT_EXTERN const UIBackgroundTaskIdentifier UIBackgroundTaskInvalid;
typedef NS_ENUM(NSInteger, UIBackgroundRefreshStatus) { UIBackgroundRefreshStatusRestricted, UIBackgroundRefreshStatusDenied, UIBackgroundRefreshStatusAvailable };
@interface UIApplication : UIResponder
/// There are no buttons on headphones, so no events come.
- (void)beginReceivingRemoteControlEvents;
- (void)endReceivingRemoteControlEvents;
- (void)setMinimumBackgroundFetchInterval:(NSTimeInterval)minimumBackgroundFetchInterval;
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
@property(nonatomic, getter=isNetworkActivityIndicatorVisible) BOOL networkActivityIndicatorVisible;  // iPhones without a home button showed it
/// Between these, touches are thrown away. Calls nest.
- (void)beginIgnoringInteractionEvents;
- (void)endIgnoringInteractionEvents;
@property(nonatomic, readonly, getter=isIgnoringInteractionEvents) BOOL ignoringInteractionEvents;
@property(nonatomic) NSInteger applicationIconBadgeNumber;
@property(nonatomic, readonly, getter=isProtectedDataAvailable) BOOL protectedDataAvailable;
@property(nonatomic, readonly) UIBackgroundRefreshStatus backgroundRefreshStatus;
@property(nonatomic, readonly) BOOL supportsMultipleScenes;
/// Apps are never stopped in the background, so a task never expires.
- (UIBackgroundTaskIdentifier)beginBackgroundTaskWithExpirationHandler:(void (^_Nullable)(void))handler;
- (UIBackgroundTaskIdentifier)beginBackgroundTaskWithName:(nullable NSString *)name expirationHandler:(void (^_Nullable)(void))handler;
- (void)endBackgroundTask:(UIBackgroundTaskIdentifier)identifier;
@property(nonatomic, readonly) NSTimeInterval backgroundTimeRemaining;
/// Remembered while the app runs. There is no home screen to show it on.
@property(nonatomic, readonly) BOOL supportsAlternateIcons;
@property(nullable, nonatomic, readonly) NSString *alternateIconName;
- (void)setAlternateIconName:(nullable NSString *)name completionHandler:(void (^_Nullable)(NSError *_Nullable error))handler;
/// There is one scene, so asking for another fails.
- (void)requestSceneSessionActivation:(nullable UISceneSession *)session userActivity:(nullable id)activity options:(nullable UISceneActivationRequestOptions *)options errorHandler:(void (^_Nullable)(NSError *error))handler;
- (void)activateSceneSessionForRequest:(UISceneSessionActivationRequest *)request errorHandler:(void (^_Nullable)(NSError *error))errorHandler;
- (void)requestSceneSessionDestruction:(UISceneSession *)session options:(nullable UISceneDestructionRequestOptions *)options errorHandler:(void (^_Nullable)(NSError *error))handler;
- (void)requestSceneSessionRefresh:(UISceneSession *)session;
@property(nonatomic, readonly) NSSet<UISceneSession *> *openSessions;
- (void)sendEvent:(UIEvent *)event NS_SWIFT_NAME(sendEvent(_:));
- (BOOL)sendAction:(SEL)action to:(nullable id)target from:(nullable id)sender forEvent:(nullable UIEvent *)event;
@end
@interface UIApplication (Orientations)
/// What the app allows, by its delegate or Info.plist.
- (UIInterfaceOrientationMask)supportedInterfaceOrientationsForWindow:(nullable UIWindow *)window;
@end
@interface UIApplication (UIRemoteNotifications)
@property(nonatomic, readonly, getter=isRegisteredForRemoteNotifications) BOOL registeredForRemoteNotifications;
/// Fails: application:didFailToRegisterForRemoteNotificationsWithError: is called.
- (void)registerForRemoteNotifications;
- (void)unregisterForRemoteNotifications;
@end
/// The app goes to the background when it is stopped or sent there. It never runs out of memory.
UIKIT_EXTERN NSNotificationName const UIApplicationDidFinishLaunchingNotification, UIApplicationDidBecomeActiveNotification,
    UIApplicationWillResignActiveNotification, UIApplicationDidEnterBackgroundNotification, UIApplicationWillEnterForegroundNotification,
    UIApplicationWillTerminateNotification, UIApplicationDidReceiveMemoryWarningNotification, UIApplicationSignificantTimeChangeNotification,
    UIApplicationUserDidTakeScreenshotNotification, UIApplicationBackgroundRefreshStatusDidChangeNotification,
    UIApplicationProtectedDataWillBecomeUnavailable, UIApplicationProtectedDataDidBecomeAvailable;
UIKIT_EXTERN int UIApplicationMain(int argc, char *_Nullable *_Nonnull argv, NSString *_Nullable principalClassName, NSString *_Nullable delegateClassName);
NS_ASSUME_NONNULL_END
