#pragma once
#import <UIKit/UIView.h>
#import <UIKit/UIApplication.h>
#import <UIKit/UIViewController.h>
#import <UIKit/UILabel.h>
#import <UIKit/UIGestureRecognizer.h>
NS_ASSUME_NONNULL_BEGIN
/// Changes traits for a view or controller and everything in it. Only the style can be changed here.
@interface UITraitOverrides : NSObject
@property(nonatomic) UIUserInterfaceStyle userInterfaceStyle;
@end
typedef NS_ENUM(NSUInteger, UISystemAnimation) { UISystemAnimationDelete };
@interface UIView (UIViewMore)
/// Follows the language and semanticContentAttribute. Views are laid out from left to right all the same.
@property(nonatomic, readonly) UIUserInterfaceLayoutDirection effectiveUserInterfaceLayoutDirection;
+ (UIUserInterfaceLayoutDirection)userInterfaceLayoutDirectionForSemanticContentAttribute:(UISemanticContentAttribute)attribute;
+ (UIUserInterfaceLayoutDirection)userInterfaceLayoutDirectionForSemanticContentAttribute:(UISemanticContentAttribute)semanticContentAttribute relativeToLayoutDirection:(UIUserInterfaceLayoutDirection)layoutDirection;
/// Shrinks and fades the views, then removes them.
+ (void)performSystemAnimation:(UISystemAnimation)animation onViews:(NSArray<__kindof UIView *> *)views options:(UIViewAnimationOptions)options animations:(void (^_Nullable)(void))parallelAnimations completion:(void (^_Nullable)(BOOL finished))completion;
@property(nonatomic, readonly) UITraitOverrides *traitOverrides;
/// Nothing moves the focus on a phone without a keyboard.
@property(nonatomic, readonly) BOOL canBecomeFocused;
@property(nonatomic, readonly, getter=isFocused) BOOL focused;
@property(nullable, nonatomic, copy) NSString *focusGroupIdentifier;
/// Kept for the app to read. State is not restored, and large titles are not shown when a finger rests on a bar.
@property(nullable, nonatomic, copy) NSString *restorationIdentifier;
@property(nullable, nonatomic, copy) NSString *largeContentTitle;
@property(nullable, nonatomic, strong) UIImage *largeContentImage;
@property(nonatomic) BOOL showsLargeContentViewer, scalesLargeContentImage;
@end
@interface UIViewController (UIViewControllerMore)
@property(nonatomic, readonly) UITraitOverrides *traitOverrides;
/// The older way to change a child's traits. Only the style is looked at.
- (void)setOverrideTraitCollection:(nullable UITraitCollection *)collection forChildViewController:(UIViewController *)childViewController;
- (nullable UITraitCollection *)overrideTraitCollectionForChildViewController:(UIViewController *)childViewController;
@property(nullable, nonatomic, copy) NSString *restorationIdentifier;
@end
@interface UILabel (UILabelMore)
/// Kept: there is no pointer to rest on a label.
@property(nonatomic) BOOL showsExpansionTextWhenTruncated;
@end
@interface UIGestureRecognizer (UIGestureRecognizerMore)
/// Kept: only fingers are sent here.
@property(nonatomic, copy) NSArray<NSNumber *> *allowedPressTypes;
@property(nonatomic) BOOL requiresExclusiveTouchType;
@end
NS_ASSUME_NONNULL_END
