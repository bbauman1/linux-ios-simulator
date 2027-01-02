#pragma once
// Restoring what was on the screen when the app ran last. The simulator never does, as when an app is quit by hand:
// apps can override and implement all of this, and nothing calls it.
#import <UIKit/UIViewController.h>
#import <UIKit/UIApplication.h>
NS_ASSUME_NONNULL_BEGIN
@protocol UIViewControllerRestoration
+ (nullable UIViewController *)viewControllerWithRestorationIdentifierPath:(NSArray<NSString *> *)identifierComponents coder:(NSCoder *)coder NS_SWIFT_NAME(viewController(withRestorationIdentifierPath:coder:));
@end
@protocol UIStateRestoring;
@protocol UIObjectRestoration
+ (nullable id<UIStateRestoring>)objectWithRestorationIdentifierPath:(NSArray<NSString *> *)identifierComponents coder:(NSCoder *)coder NS_SWIFT_NAME(object(withRestorationIdentifierPath:coder:));
@end
@protocol UIStateRestoring <NSObject>
@optional
@property(nonatomic, readonly, nullable) id<UIStateRestoring> restorationParent;
@property(nonatomic, readonly, nullable) Class<UIObjectRestoration> objectRestorationClass;
- (void)encodeRestorableStateWithCoder:(NSCoder *)coder;
- (void)decodeRestorableStateWithCoder:(NSCoder *)coder;
- (void)applicationFinishedRestoringState;
@end
@protocol UIDataSourceModelAssociation
- (nullable NSString *)modelIdentifierForElementAtIndexPath:(NSIndexPath *)indexPath inView:(UIView *)view;
- (nullable NSIndexPath *)indexPathForElementWithModelIdentifier:(NSString *)identifier inView:(UIView *)view;
@end
@interface UIView (UIStateRestoration)
- (void)encodeRestorableStateWithCoder:(NSCoder *)coder;
- (void)decodeRestorableStateWithCoder:(NSCoder *)coder;
@end
@interface UIViewController (UIStateRestoration)
@property(nullable, nonatomic, assign) Class<UIViewControllerRestoration> restorationClass;  // kept for the app to read
- (void)encodeRestorableStateWithCoder:(NSCoder *)coder;
- (void)decodeRestorableStateWithCoder:(NSCoder *)coder;
- (void)applicationFinishedRestoringState;
@end
@interface UIApplication (UIStateRestoration)
- (void)extendStateRestoration;
- (void)completeStateRestoration;
- (void)ignoreSnapshotOnNextApplicationLaunch;
+ (void)registerObjectForStateRestoration:(id<UIStateRestoring>)object restorationIdentifier:(NSString *)restorationIdentifier;
@end
UIKIT_EXTERN NSString *const UIApplicationStateRestorationBundleVersionKey, *const UIApplicationStateRestorationUserInterfaceIdiomKey, *const UIApplicationStateRestorationTimestampKey, *const UIApplicationStateRestorationSystemVersionKey, *const UIStateRestorationViewControllerStoryboardKey;
/// An input view that clicks like a key. There is no sound.
@protocol UIInputViewAudioFeedback <NSObject>
@optional
@property(nonatomic, readonly) BOOL enableInputClicksWhenVisible;
@end
NS_ASSUME_NONNULL_END
