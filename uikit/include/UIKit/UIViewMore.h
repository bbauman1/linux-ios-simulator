#pragma once
#import <UIKit/UIView.h>
#import <UIKit/UIApplication.h>
#import <UIKit/UIViewController.h>
#import <UIKit/UILabel.h>
#import <UIKit/UIGestureRecognizer.h>
#import <UIKit/UITrait.h>
NS_ASSUME_NONNULL_BEGIN
/// Changes traits for a view or controller and everything in it. Unspecified takes an override away.
/// Overriding the layout direction or size class tells the app's code, and doesn't change UIKit's own layout.
#ifndef __swift__  // In Objective-C, apps know it as a protocol: id<UITraitOverrides>.
@protocol UITraitOverrides <UIMutableTraits>
- (BOOL)containsTrait:(UITrait)trait;
- (void)removeTrait:(UITrait)trait;
@end
#endif
@interface UITraitOverrides : NSObject
@property(nonatomic) UIUserInterfaceStyle userInterfaceStyle;
@property(nonatomic) UIUserInterfaceLevel userInterfaceLevel;
@property(nonatomic) UIUserInterfaceIdiom userInterfaceIdiom;
@property(nonatomic) UIUserInterfaceSizeClass horizontalSizeClass, verticalSizeClass;
@property(nonatomic) CGFloat displayScale;
@property(nonatomic) UITraitEnvironmentLayoutDirection layoutDirection;
@property(nonatomic) UIAccessibilityContrast accessibilityContrast;
@property(nonatomic) UILegibilityWeight legibilityWeight;
@property(nonatomic, copy) UIContentSizeCategory preferredContentSizeCategory;
/// For Swift, by the name of the property or of the app's own trait.
- (nullable id)simValueForTrait:(NSString *)trait;
- (void)simSetValue:(nullable id)value forTrait:(NSString *)trait;
@end
@interface UITraitOverrides (UITrait) <UIMutableTraits>
- (BOOL)containsTrait:(UITrait)trait;
- (void)removeTrait:(UITrait)trait;
@end
#ifndef __swift__
@interface UITraitOverrides (UITraitOverridesProtocol) <UITraitOverrides>
@end
#endif
typedef NS_ENUM(NSUInteger, UISystemAnimation) { UISystemAnimationDelete };
@interface UIView (UIViewMore)
/// Follows the language and semanticContentAttribute.
@property(nonatomic, readonly) UIUserInterfaceLayoutDirection effectiveUserInterfaceLayoutDirection;
+ (UIUserInterfaceLayoutDirection)userInterfaceLayoutDirectionForSemanticContentAttribute:(UISemanticContentAttribute)attribute;
+ (UIUserInterfaceLayoutDirection)userInterfaceLayoutDirectionForSemanticContentAttribute:(UISemanticContentAttribute)semanticContentAttribute relativeToLayoutDirection:(UIUserInterfaceLayoutDirection)layoutDirection;
/// Shrinks and fades the views, then removes them.
+ (void)performSystemAnimation:(UISystemAnimation)animation onViews:(NSArray<__kindof UIView *> *)views options:(UIViewAnimationOptions)options animations:(void (^_Nullable)(void))parallelAnimations completion:(void (^_Nullable)(BOOL finished))completion;
@property(nonatomic, strong) UITraitOverrides *traitOverrides;  // setting it does nothing; Swift needs a setter for mutating extensions
/// Keeps the text in this view between two sizes.
@property(nullable, nonatomic, copy) UIContentSizeCategory minimumContentSizeCategory, maximumContentSizeCategory;
/// The limits of the view and of what it is in, for debugging.
@property(nonatomic, readonly, copy) NSString *appliedContentSizeCategoryLimitsDescription;
/// Nothing moves the focus on a phone without a keyboard.
@property(nonatomic, readonly) BOOL canBecomeFocused;
@property(nonatomic, readonly, getter=isFocused) BOOL focused;
@property(nullable, nonatomic, copy) NSString *focusGroupIdentifier;
/// Kept for the app to read. State is not restored.
@property(nullable, nonatomic, copy) NSString *restorationIdentifier;
@end
@interface UIWindowScene (UIWindowSceneMore)
@property(nonatomic, strong) UITraitOverrides *traitOverrides;  // setting it does nothing; Swift needs a setter for mutating extensions
@end
@interface UIViewController (UIViewControllerMore)
@property(nonatomic, strong) UITraitOverrides *traitOverrides;  // setting it does nothing; Swift needs a setter for mutating extensions
/// The older way to change a child's traits.
- (void)setOverrideTraitCollection:(nullable UITraitCollection *)collection forChildViewController:(UIViewController *)childViewController NS_SWIFT_NAME(setOverrideTraitCollection(_:forChild:));
- (nullable UITraitCollection *)overrideTraitCollectionForChildViewController:(UIViewController *)childViewController NS_SWIFT_NAME(overrideTraitCollection(forChild:));
@property(nullable, nonatomic, copy) NSString *restorationIdentifier;
@end
typedef NS_ENUM(NSInteger, UILabelVibrancy) { UILabelVibrancyNone, UILabelVibrancyAutomatic };
@interface UILabel (UILabelMore)
/// Kept: there is no pointer to rest on a label.
@property(nonatomic) BOOL showsExpansionTextWhenTruncated;
/// Kept: a label in a vibrant view always takes part.
@property(nonatomic) UILabelVibrancy preferredVibrancy;
#ifndef __swift__  // from before iOS 7
@property(nonatomic) CGFloat minimumFontSize;
@property(nonatomic) BOOL adjustsLetterSpacingToFitWidth;
#endif
@end
@interface UIGestureRecognizer (UIGestureRecognizerMore)
/// Kept: only fingers are sent here.
@property(nonatomic, copy) NSArray<NSNumber *> *allowedPressTypes;
@property(nonatomic) BOOL requiresExclusiveTouchType;
/// Which UITouchTypes it hears of; at first all.
@property(nonatomic, copy) NSArray<NSNumber *> *allowedTouchTypes;
@end
NS_ASSUME_NONNULL_END
