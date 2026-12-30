#pragma once
// The older way to peek at a page. There is no pressure, so holding opens the preview, as on phones without 3D Touch.
#import <UIKit/UIViewController.h>
NS_ASSUME_NONNULL_BEGIN
@class UIGestureRecognizer, UIPreviewAction;
@protocol UIViewControllerPreviewing;
@protocol UIViewControllerPreviewingDelegate <NSObject>
- (nullable UIViewController *)previewingContext:(id<UIViewControllerPreviewing>)previewingContext viewControllerForLocation:(CGPoint)location;
- (void)previewingContext:(id<UIViewControllerPreviewing>)previewingContext commitViewController:(UIViewController *)viewControllerToCommit;
@end
@protocol UIViewControllerPreviewing <NSObject>
@property(nonatomic, readonly) UIGestureRecognizer *previewingGestureRecognizerForFailureRelationship;
@property(nonatomic, readonly) id<UIViewControllerPreviewingDelegate> delegate;
@property(nonatomic, readonly) UIView *sourceView;
/// Set by the delegate, in the source view: what stays in place while the page is shown.
@property(nonatomic) CGRect sourceRect;
@end
@protocol UIPreviewActionItem <NSObject>
@property(nonatomic, readonly) NSString *title;
@end
typedef NS_ENUM(NSInteger, UIPreviewActionStyle) { UIPreviewActionStyleDefault, UIPreviewActionStyleSelected, UIPreviewActionStyleDestructive };
@interface UIPreviewAction : NSObject <NSCopying, UIPreviewActionItem>
+ (instancetype)actionWithTitle:(NSString *)title style:(UIPreviewActionStyle)style handler:(void (^)(UIPreviewAction *action, UIViewController *previewViewController))handler;
@property(nonatomic, readonly, copy) void (^handler)(id<UIPreviewActionItem> action, UIViewController *previewViewController);
@end
@interface UIPreviewActionGroup : NSObject <NSCopying, UIPreviewActionItem>
+ (instancetype)actionGroupWithTitle:(NSString *)title style:(UIPreviewActionStyle)style actions:(NSArray<UIPreviewAction *> *)actions;
@end
@interface UIViewController (UIViewControllerPreviewingRegistration)
- (id<UIViewControllerPreviewing>)registerForPreviewingWithDelegate:(id<UIViewControllerPreviewingDelegate>)delegate sourceView:(UIView *)sourceView;
- (void)unregisterForPreviewingWithContext:(id<UIViewControllerPreviewing>)previewing;
/// The menu below this page's preview.
@property(nonatomic, readonly) NSArray<id<UIPreviewActionItem>> *previewActionItems;
@end
NS_ASSUME_NONNULL_END
