#import "UIKitPrivate.h"
NSString *const UIApplicationStateRestorationBundleVersionKey = @"UIApplicationStateRestorationBundleVersion", *const UIApplicationStateRestorationUserInterfaceIdiomKey = @"UIApplicationStateRestorationUserInterfaceIdiom",
  *const UIApplicationStateRestorationTimestampKey = @"UIApplicationStateRestorationTimestamp", *const UIApplicationStateRestorationSystemVersionKey = @"UIApplicationStateRestorationSystemVersion",
  *const UIStateRestorationViewControllerStoryboardKey = @"UIStateRestorationViewControllerStoryboard";
@implementation UIView (UIStateRestoration)
- (void)encodeRestorableStateWithCoder:(NSCoder *)c {}
- (void)decodeRestorableStateWithCoder:(NSCoder *)c {}
@end
@implementation UIViewController (UIStateRestoration)
- (void)encodeRestorableStateWithCoder:(NSCoder *)c {}
- (void)decodeRestorableStateWithCoder:(NSCoder *)c {}
- (void)applicationFinishedRestoringState {}
@end
@implementation UIApplication (UIStateRestoration)
- (void)extendStateRestoration {}
- (void)completeStateRestoration {}
- (void)ignoreSnapshotOnNextApplicationLaunch {}
+ (void)registerObjectForStateRestoration:(id<UIStateRestoring>)o restorationIdentifier:(NSString *)i {}
@end
@implementation UITextInputPasswordRules
+ (instancetype)passwordRulesWithDescriptor:(NSString *)d { UITextInputPasswordRules *r = [self new]; r->_passwordRulesDescriptor = [d copy]; return r; }
- (id)copyWithZone:(NSZone *)z { return self; }
@end
