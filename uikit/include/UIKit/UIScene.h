#pragma once
#import <UIKit/UIResponder.h>
NS_ASSUME_NONNULL_BEGIN
@class UIStoryboard, UIWindow, UIScreen, UIScene, UISceneConfiguration;
typedef NSString *UISceneSessionRole NS_TYPED_ENUM;
UIKIT_EXTERN UISceneSessionRole const UIWindowSceneSessionRoleApplication;
typedef NS_ENUM(NSInteger, UISceneActivationState) {
  UISceneActivationStateUnattached = -1, UISceneActivationStateForegroundActive,
  UISceneActivationStateForegroundInactive, UISceneActivationStateBackground,
};
@interface UISceneSession : NSObject
@property(nonatomic, readonly) UISceneSessionRole role;
@property(nonatomic, readonly, copy) UISceneConfiguration *configuration;
@property(nullable, nonatomic, readonly) UIScene *scene;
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
/// Nothing opens a URL in the app yet, so apps don't get one of these.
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
@end
@interface UIScene : UIResponder
@property(nonatomic, readonly) UISceneSession *session;
@property(nullable, nonatomic, strong) id<UISceneDelegate> delegate;
@property(nonatomic, readonly) UISceneActivationState activationState;
@end
@protocol UIWindowSceneDelegate <UISceneDelegate>
@optional
@property(nullable, nonatomic, strong) UIWindow *window;
@end
@interface UIWindowScene : UIScene
@property(nonatomic, readonly) UIScreen *screen;
@property(nonatomic, readonly) NSArray<UIWindow *> *windows;
@property(nullable, nonatomic, readonly) UIWindow *keyWindow;
@end
NS_ASSUME_NONNULL_END
