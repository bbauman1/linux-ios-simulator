#pragma once
#import <UIKit/UIViewController.h>
NS_ASSUME_NONNULL_BEGIN
typedef __kindof UIViewController *_Nullable (^UIStoryboardViewControllerCreator)(NSCoder *coder);

@interface UIStoryboard : NSObject
+ (UIStoryboard *)storyboardWithName:(NSString *)name bundle:(nullable NSBundle *)bundle;
- (nullable __kindof UIViewController *)instantiateInitialViewController;
- (nullable __kindof UIViewController *)instantiateInitialViewControllerWithCreator:(nullable NS_NOESCAPE UIStoryboardViewControllerCreator)creator NS_SWIFT_NAME(_instantiateInitialViewController(creator:));
- (__kindof UIViewController *)instantiateViewControllerWithIdentifier:(NSString *)identifier;
- (__kindof UIViewController *)instantiateViewControllerWithIdentifier:(NSString *)identifier creator:(nullable NS_NOESCAPE UIStoryboardViewControllerCreator)creator NS_SWIFT_NAME(_instantiateViewController(identifier:creator:));
@end

@interface UIStoryboardSegue : NSObject
+ (instancetype)segueWithIdentifier:(nullable NSString *)identifier source:(UIViewController *)source destination:(UIViewController *)destination performHandler:(void (^)(void))performHandler;
- (instancetype)initWithIdentifier:(nullable NSString *)identifier source:(UIViewController *)source destination:(UIViewController *)destination NS_DESIGNATED_INITIALIZER;
- (instancetype)init NS_UNAVAILABLE;
@property(nullable, nonatomic, copy, readonly) NSString *identifier;
@property(nonatomic, readonly) __kindof UIViewController *sourceViewController NS_SWIFT_NAME(source);
@property(nonatomic, readonly) __kindof UIViewController *destinationViewController NS_SWIFT_NAME(destination);
- (void)perform;
@end
/// From before iOS 9. The popover is nil here: the segue presents the controller itself.
@class UIPopoverController;
@interface UIStoryboardPopoverSegue : UIStoryboardSegue
@property(nullable, nonatomic, strong, readonly) UIPopoverController *popoverController;
@end

@interface UIViewController (UIStoryboard)
@property(nullable, nonatomic, readonly, strong) UIStoryboard *storyboard;
- (void)performSegueWithIdentifier:(NSString *)identifier sender:(nullable id)sender;
- (BOOL)shouldPerformSegueWithIdentifier:(NSString *)identifier sender:(nullable id)sender;
- (void)prepareForSegue:(UIStoryboardSegue *)segue sender:(nullable id)sender;
/// Whether an unwind segue may stop here: YES if the action exists.
- (BOOL)canPerformUnwindSegueAction:(SEL)action fromViewController:(UIViewController *)fromViewController sender:(nullable id)sender;
/// Called on each controller that holds the one an unwind segue goes back to.
- (void)unwindForSegue:(UIStoryboardSegue *)unwindSegue towardsViewController:(UIViewController *)subsequentVC NS_SWIFT_NAME(unwind(for:towards:));
@end
NS_ASSUME_NONNULL_END
