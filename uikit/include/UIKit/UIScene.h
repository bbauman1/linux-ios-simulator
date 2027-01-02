#pragma once
#import <UIKit/UIResponder.h>
#import <UIKit/UIOrientation.h>
@protocol UICoordinateSpace;
NS_ASSUME_NONNULL_BEGIN
@class NSUserActivity, UIApplicationShortcutItem, UITraitCollection, UIWindowScene, UIWindowSceneGeometry, UIWindowSceneWindowingControlStyle, UIStoryboard, UIWindow, UIScreen, UIScene, UISceneConfiguration;
typedef NSString *UISceneSessionRole NS_TYPED_ENUM;
/// There is never a second screen, so no scene has the other roles.
UIKIT_EXTERN UISceneSessionRole const UIWindowSceneSessionRoleApplication, UIWindowSceneSessionRoleExternalDisplayNonInteractive, UIWindowSceneSessionRoleExternalDisplay;
typedef NS_ENUM(NSInteger, UISceneActivationState) {
  UISceneActivationStateUnattached = -1, UISceneActivationStateForegroundActive,
  UISceneActivationStateForegroundInactive, UISceneActivationStateBackground,
};
@interface UISceneSession : NSObject
@property(nonatomic, readonly) UISceneSessionRole role;
@property(nonatomic, readonly, copy) UISceneConfiguration *configuration;
@property(nullable, nonatomic, readonly) UIScene *scene;
/// The same on every launch, as long as the app has one window.
@property(nonatomic, readonly) NSString *persistentIdentifier;
@property(nullable, nonatomic, strong) NSUserActivity *stateRestorationActivity;
@property(nullable, nonatomic, copy) NSDictionary<NSString *, id> *userInfo;
@end
@interface UISceneConfiguration : NSObject <NSCopying>
+ (instancetype)configurationWithName:(nullable NSString *)name sessionRole:(UISceneSessionRole)role;
- (instancetype)initWithName:(nullable NSString *)name sessionRole:(UISceneSessionRole)role NS_DESIGNATED_INITIALIZER;
- (instancetype)init NS_UNAVAILABLE;
@property(nullable, nonatomic, readonly) NSString *name;
@property(nonatomic, readonly) UISceneSessionRole role;
@property(nullable, nonatomic) Class sceneClass;
@property(nullable, nonatomic) Class delegateClass;
@property(nullable, nonatomic, strong) UIStoryboard *storyboard;
@end
/// Links reach a running app only, so the options at its start never hold one.
@interface UISceneOpenURLOptions : NSObject
@property(nullable, nonatomic, readonly) NSString *sourceApplication;
@property(nullable, nonatomic, readonly) id annotation;
@property(nonatomic, readonly) BOOL openInPlace;
@end
@interface UIOpenURLContext : NSObject
@property(nonatomic, readonly, copy) NSURL *URL;
@property(nonatomic, readonly, strong) UISceneOpenURLOptions *options;
@end
@interface UISceneConnectionOptions : NSObject
@property(nonatomic, readonly, copy) NSSet<UIOpenURLContext *> *URLContexts;
/// What the app was opened to go on with; nothing hands work over here, so the set is empty.
@property(nonatomic, readonly, copy) NSSet<NSUserActivity *> *userActivities;
@property(nonatomic, readonly, nullable) UIApplicationShortcutItem *shortcutItem;
// Always nil: nothing else starts the app here.
@property(nullable, nonatomic, readonly) NSString *sourceApplication, *handoffUserActivityType;
@end
@protocol UISceneDelegate <NSObject>
@optional
- (void)scene:(UIScene *)scene willConnectToSession:(UISceneSession *)session options:(UISceneConnectionOptions *)connectionOptions;
- (void)sceneDidDisconnect:(UIScene *)scene;
- (void)sceneDidBecomeActive:(UIScene *)scene;
- (void)sceneWillResignActive:(UIScene *)scene;
- (void)sceneWillEnterForeground:(UIScene *)scene;
- (void)sceneDidEnterBackground:(UIScene *)scene;
- (void)scene:(UIScene *)scene openURLContexts:(NSSet<UIOpenURLContext *> *)URLContexts;
/// Never called so far: nothing hands work over here, and the app starts afresh each time.
- (nullable NSUserActivity *)stateRestorationActivityForScene:(UIScene *)scene NS_SWIFT_NAME(stateRestorationActivity(for:));
- (void)scene:(UIScene *)scene restoreInteractionStateWithUserActivity:(NSUserActivity *)stateRestorationActivity NS_SWIFT_NAME(scene(_:restoreInteractionStateWith:));
- (void)scene:(UIScene *)scene willContinueUserActivityWithType:(NSString *)userActivityType;
- (void)scene:(UIScene *)scene continueUserActivity:(NSUserActivity *)userActivity NS_SWIFT_NAME(scene(_:continue:));
- (void)scene:(UIScene *)scene didFailToContinueUserActivityWithType:(NSString *)userActivityType error:(NSError *)error;
- (void)scene:(UIScene *)scene didUpdateUserActivity:(NSUserActivity *)userActivity NS_SWIFT_NAME(scene(_:didUpdate:));
@end
/// Posted at launch, in the order connect, enter foreground, activate. The others never happen here.
UIKIT_EXTERN NSNotificationName const UISceneWillConnectNotification, UISceneDidDisconnectNotification, UISceneDidActivateNotification,
    UISceneWillDeactivateNotification, UISceneWillEnterForegroundNotification, UISceneDidEnterBackgroundNotification;
UIKIT_EXTERN NSErrorDomain const UISceneErrorDomain;
typedef NS_ENUM(NSInteger, UISceneErrorCode) { UISceneErrorCodeMultipleScenesNotSupported, UISceneErrorCodeRequestDenied, UISceneErrorCodeGeometryRequestUnsupported = 100, UISceneErrorCodeGeometryRequestDenied };
@interface UISceneOpenExternalURLOptions : NSObject
/// Opens nothing but apps that own the link, which are never there.
@property(nonatomic) BOOL universalLinksOnly;
@end
@interface UIScene : UIResponder
/// As `UIApplication` does it.
- (void)openURL:(NSURL *)url options:(nullable UISceneOpenExternalURLOptions *)options completionHandler:(void (^_Nullable)(BOOL success))completion NS_SWIFT_NAME(open(_:options:completionHandler:));
@property(null_resettable, nonatomic, copy) NSString *title;
@property(nonatomic, copy) NSString *subtitle;
@property(nonatomic, readonly) UISceneSession *session;
@property(nullable, nonatomic, strong) id<UISceneDelegate> delegate;
@property(nonatomic, readonly) UISceneActivationState activationState;
@end
@protocol UIWindowSceneDelegate <UISceneDelegate>
@optional
@property(nullable, nonatomic, strong) UIWindow *window;
- (void)windowScene:(UIWindowScene *)windowScene didUpdateCoordinateSpace:(id<UICoordinateSpace>)previousCoordinateSpace interfaceOrientation:(UIInterfaceOrientation)previousInterfaceOrientation traitCollection:(UITraitCollection *)previousTraitCollection;
/// Called when the screen turns, as the older method above.
- (void)windowScene:(UIWindowScene *)windowScene didUpdateEffectiveGeometry:(UIWindowSceneGeometry *)previousEffectiveGeometry;
/// Never called: the app's icon has no menu here.
- (void)windowScene:(UIWindowScene *)windowScene performActionForShortcutItem:(UIApplicationShortcutItem *)shortcutItem completionHandler:(void (^)(BOOL succeeded))completionHandler NS_SWIFT_NAME(windowScene(_:performActionFor:completionHandler:));
- (UIWindowSceneWindowingControlStyle *)preferredWindowingControlStyleForScene:(UIWindowScene *)windowScene NS_SWIFT_NAME(preferredWindowingControlStyle(for:));
@end
/// What an app asks its window's shape to be.
@interface UIWindowSceneGeometryPreferences : NSObject
@end
@interface UIWindowSceneGeometryPreferencesIOS : UIWindowSceneGeometryPreferences
- (instancetype)init;
- (instancetype)initWithInterfaceOrientations:(UIInterfaceOrientationMask)interfaceOrientations;
@property(nonatomic) UIInterfaceOrientationMask interfaceOrientations;
@end
@interface UIWindowSceneGeometry : NSObject <NSCopying>
@property(nonatomic, readonly) UIInterfaceOrientation interfaceOrientation;
/// Always NO: nobody drags a window's corner here.
@property(nonatomic, readonly, getter=isInteractivelyResizing) BOOL interactivelyResizing;
/// Whether the page in front asked that turning the phone changes nothing.
@property(nonatomic, readonly, getter=isInterfaceOrientationLocked) BOOL interfaceOrientationLocked;
@property(nonatomic, readonly) id<UICoordinateSpace> coordinateSpace;
@end
/// Whether someone may close a window or put it away. Kept: windows here have no such buttons of an app's own.
@interface UISceneWindowingBehaviors : NSObject
@property(nonatomic, getter=isClosable) BOOL closable;
@property(nonatomic, getter=isMiniaturizable) BOOL miniaturizable;
@end
/// How the buttons that close and move a window look. There are none here, so it is only kept.
@interface UIWindowSceneWindowingControlStyle : NSObject
@property(class, nonatomic, readonly) UIWindowSceneWindowingControlStyle *automaticStyle NS_SWIFT_NAME(automatic), *unifiedStyle NS_SWIFT_NAME(unified), *minimalStyle NS_SWIFT_NAME(minimal);
@end
/// How large a window may become on an iPad or a Mac.
@interface UISceneSizeRestrictions : NSObject
@property(nonatomic) CGSize minimumSize, maximumSize;
@property(nonatomic) BOOL allowsFullScreen;
@end
@interface UIWindowScene : UIScene <UITraitEnvironment>
/// Always YES on a phone.
@property(nonatomic, readonly, getter=isFullScreen) BOOL fullScreen;
/// nil, as on a phone.
@property(nonatomic, readonly, nullable) UISceneSizeRestrictions *sizeRestrictions;
/// The screen stays upright.
@property(nonatomic, readonly) UIInterfaceOrientation interfaceOrientation;
@property(nonatomic, readonly) UIWindowSceneGeometry *effectiveGeometry;
@property(nonatomic, readonly, nullable) UISceneWindowingBehaviors *windowingBehaviors;
/// Reports an error unless upright is among the orientations asked for.
- (void)requestGeometryUpdateWithPreferences:(UIWindowSceneGeometryPreferences *)geometryPreferences errorHandler:(void (^_Nullable)(NSError *error))errorHandler;
@property(nonatomic, readonly) UITraitCollection *traitCollection;
@property(nonatomic, readonly) UIScreen *screen;
@property(nonatomic, readonly) id<UICoordinateSpace> coordinateSpace;
@property(nonatomic, readonly) NSArray<UIWindow *> *windows;
@property(nullable, nonatomic, readonly) UIWindow *keyWindow;
@end
@interface UISceneActivationRequestOptions : NSObject
@property(nullable, nonatomic, strong) UIScene *requestingScene;
@end
@interface UISceneDestructionRequestOptions : NSObject
@end
@interface UIWindowSceneActivationRequestOptions : UISceneActivationRequestOptions
@end
typedef NS_ENUM(NSInteger, UIWindowSceneDismissalAnimation) { UIWindowSceneDismissalAnimationStandard = 1, UIWindowSceneDismissalAnimationCommit, UIWindowSceneDismissalAnimationDecline };
@interface UIWindowSceneDestructionRequestOptions : UISceneDestructionRequestOptions
@property(nonatomic) UIWindowSceneDismissalAnimation windowDismissalAnimation;
@end
/// Asks for another window, which a phone never gives: see UIApplication.
@interface UISceneSessionActivationRequest : NSObject <NSCopying>
+ (instancetype)request;
+ (instancetype)requestWithRole:(UISceneSessionRole)role;
+ (instancetype)requestWithSession:(UISceneSession *)session;
@property(nonatomic, readonly) UISceneSessionRole role;
@property(nullable, nonatomic, readonly) UISceneSession *session;
@property(nullable, nonatomic, strong) id userActivity;
@property(nullable, nonatomic, strong) UISceneActivationRequestOptions *options;
@end
NS_ASSUME_NONNULL_END
