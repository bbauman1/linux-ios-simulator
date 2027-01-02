#pragma once
// Names from before iOS 9, for code that still has them.
#import <UIKit/UIPresentationController.h>
#import <UIKit/UIStoryboard.h>
NS_ASSUME_NONNULL_BEGIN
@class UIPopoverController;
@protocol UIPopoverControllerDelegate <NSObject>
@optional
- (BOOL)popoverControllerShouldDismissPopover:(UIPopoverController *)popoverController;
- (void)popoverControllerDidDismissPopover:(UIPopoverController *)popoverController;
@end
/// Shows its controller with a UIPopoverPresentationController. Keep a reference to it while it is open.
@interface UIPopoverController : NSObject
- (instancetype)initWithContentViewController:(UIViewController *)viewController;
@property(nullable, nonatomic, weak) id<UIPopoverControllerDelegate> delegate;
@property(nonatomic, strong) UIViewController *contentViewController;
- (void)setContentViewController:(UIViewController *)viewController animated:(BOOL)animated;
@property(nonatomic) CGSize popoverContentSize;
- (void)setPopoverContentSize:(CGSize)size animated:(BOOL)animated;
@property(nonatomic, readonly, getter=isPopoverVisible) BOOL popoverVisible;
@property(nonatomic, readonly) UIPopoverArrowDirection popoverArrowDirection;
@property(nullable, nonatomic, copy) NSArray<__kindof UIView *> *passthroughViews;
@property(nullable, nonatomic, copy) UIColor *backgroundColor;
@property(nonatomic) UIEdgeInsets popoverLayoutMargins;
/// A subclass of UIPopoverBackgroundView.
@property(nullable, nonatomic, strong) Class popoverBackgroundViewClass;
- (void)presentPopoverFromRect:(CGRect)rect inView:(UIView *)view permittedArrowDirections:(UIPopoverArrowDirection)arrowDirections animated:(BOOL)animated;
- (void)presentPopoverFromBarButtonItem:(UIBarButtonItem *)item permittedArrowDirections:(UIPopoverArrowDirection)arrowDirections animated:(BOOL)animated;
- (void)dismissPopoverAnimated:(BOOL)animated;
@end
/// Storyboards open popovers with a plain segue here; the class is for code that names it.
@interface UIStoryboardPopoverSegue : UIStoryboardSegue
@property(nonatomic, strong, readonly) UIPopoverController *popoverController;
@end
@interface UIViewController (UIPopoverController)
/// The same as preferredContentSize.
@property(nonatomic) CGSize contentSizeForViewInPopover;
/// Kept; every view goes under the bars anyway.
@property(nonatomic) BOOL wantsFullScreenLayout;
@end
UIKIT_EXTERN NSString *const UIApplicationStatusBarFrameUserInfoKey, *const UIApplicationStatusBarOrientationUserInfoKey;
UIKIT_EXTERN NSString *const UITextAttributeFont, *const UITextAttributeTextColor, *const UITextAttributeTextShadowColor, *const UITextAttributeTextShadowOffset;
NS_ASSUME_NONNULL_END
