#pragma once
#import <UIKit/UIKitDefines.h>
NS_ASSUME_NONNULL_BEGIN
typedef NS_ENUM(NSInteger, UIUserInterfaceStyle) { UIUserInterfaceStyleUnspecified, UIUserInterfaceStyleLight, UIUserInterfaceStyleDark };
typedef NS_ENUM(NSInteger, UIUserInterfaceSizeClass) { UIUserInterfaceSizeClassUnspecified, UIUserInterfaceSizeClassCompact, UIUserInterfaceSizeClassRegular };
typedef NS_ENUM(NSInteger, UIUserInterfaceLevel) { UIUserInterfaceLevelUnspecified = -1, UIUserInterfaceLevelBase = 0, UIUserInterfaceLevelElevated = 1 };
typedef NS_ENUM(NSInteger, UIUserInterfaceIdiom) { UIUserInterfaceIdiomUnspecified = -1, UIUserInterfaceIdiomPhone = 0, UIUserInterfaceIdiomPad = 1, UIUserInterfaceIdiomTV NS_SWIFT_NAME(tv) = 2, UIUserInterfaceIdiomCarPlay = 3, UIUserInterfaceIdiomMac = 5, UIUserInterfaceIdiomVision = 6 };
typedef NS_ENUM(NSInteger, UITraitEnvironmentLayoutDirection) { UITraitEnvironmentLayoutDirectionUnspecified = -1, UITraitEnvironmentLayoutDirectionLeftToRight = 0, UITraitEnvironmentLayoutDirectionRightToLeft = 1 };
typedef NS_ENUM(NSInteger, UIDisplayGamut) { UIDisplayGamutUnspecified = -1, UIDisplayGamutSRGB, UIDisplayGamutP3 };
typedef NS_ENUM(NSInteger, UIForceTouchCapability) { UIForceTouchCapabilityUnknown, UIForceTouchCapabilityUnavailable, UIForceTouchCapabilityAvailable };
typedef NS_ENUM(NSInteger, UIAccessibilityContrast) { UIAccessibilityContrastUnspecified = -1, UIAccessibilityContrastNormal, UIAccessibilityContrastHigh };
typedef NS_ENUM(NSInteger, UILegibilityWeight) { UILegibilityWeightUnspecified = -1, UILegibilityWeightRegular, UILegibilityWeightBold };
typedef NSString *UIContentSizeCategory NS_TYPED_ENUM;
UIKIT_EXTERN UIContentSizeCategory const UIContentSizeCategoryUnspecified, UIContentSizeCategoryExtraSmall, UIContentSizeCategorySmall,
    UIContentSizeCategoryMedium, UIContentSizeCategoryLarge, UIContentSizeCategoryExtraLarge, UIContentSizeCategoryExtraExtraLarge,
    UIContentSizeCategoryExtraExtraExtraLarge, UIContentSizeCategoryAccessibilityMedium, UIContentSizeCategoryAccessibilityLarge,
    UIContentSizeCategoryAccessibilityExtraLarge, UIContentSizeCategoryAccessibilityExtraExtraLarge,
    UIContentSizeCategoryAccessibilityExtraExtraExtraLarge;
UIKIT_EXTERN BOOL UIContentSizeCategoryIsAccessibilityCategory(UIContentSizeCategory category);
UIKIT_EXTERN NSComparisonResult UIContentSizeCategoryCompareToCategory(UIContentSizeCategory lhs, UIContentSizeCategory rhs);
UIKIT_EXTERN NSNotificationName const UIContentSizeCategoryDidChangeNotification;
UIKIT_EXTERN NSString *const UIContentSizeCategoryNewValueKey;
@protocol UIMutableTraits;
typedef NS_ENUM(NSInteger, UIImageDynamicRange) { UIImageDynamicRangeUnspecified = -1, UIImageDynamicRangeStandard, UIImageDynamicRangeConstrainedHigh, UIImageDynamicRangeHigh };
@class UITraitOverrides;
/// What a view needs to know about its surroundings. Immutable.
@interface UITraitCollection : NSObject <NSCopying>
+ (UITraitCollection *)traitCollectionWithUserInterfaceStyle:(UIUserInterfaceStyle)style;
+ (UITraitCollection *)traitCollectionWithPreferredContentSizeCategory:(UIContentSizeCategory)category;
+ (UITraitCollection *)traitCollectionWithUserInterfaceLevel:(UIUserInterfaceLevel)level;
+ (UITraitCollection *)traitCollectionWithUserInterfaceIdiom:(UIUserInterfaceIdiom)idiom;
+ (UITraitCollection *)traitCollectionWithHorizontalSizeClass:(UIUserInterfaceSizeClass)sizeClass;
+ (UITraitCollection *)traitCollectionWithVerticalSizeClass:(UIUserInterfaceSizeClass)sizeClass;
+ (UITraitCollection *)traitCollectionWithDisplayScale:(CGFloat)scale;
+ (UITraitCollection *)traitCollectionWithLayoutDirection:(UITraitEnvironmentLayoutDirection)direction;
+ (UITraitCollection *)traitCollectionWithDisplayGamut:(UIDisplayGamut)gamut;
+ (UITraitCollection *)traitCollectionWithForceTouchCapability:(UIForceTouchCapability)capability;
+ (UITraitCollection *)traitCollectionWithAccessibilityContrast:(UIAccessibilityContrast)contrast;
+ (UITraitCollection *)traitCollectionWithLegibilityWeight:(UILegibilityWeight)weight;
+ (UITraitCollection *)traitCollectionWithImageDynamicRange:(UIImageDynamicRange)range;
/// Later collections win.
+ (UITraitCollection *)traitCollectionWithTraitsFromCollections:(NSArray<UITraitCollection *> *)collections;
- (BOOL)containsTraitsInCollection:(nullable UITraitCollection *)other;
+ (UITraitCollection *)traitCollectionWithTraits:(void (NS_NOESCAPE ^)(id<UIMutableTraits> traits))mutations NS_SWIFT_UNAVAILABLE("Swift has init(mutations:)");
- (UITraitCollection *)traitCollectionByModifyingTraits:(void (NS_NOESCAPE ^)(id<UIMutableTraits> traits))mutations NS_REFINED_FOR_SWIFT;
/// For Swift, by the name of the property or of the app's own trait.
- (nullable id)simValue:(NSString *)trait;
+ (UITraitCollection *)traitCollectionWithSimTraits:(UITraitOverrides *)traits;
- (UITraitCollection *)simApplying:(UITraitOverrides *)traits;
/// Set while UIKit draws, lays out or updates a view; dynamic colours resolve against it.
@property(class, nonatomic, strong) UITraitCollection *currentTraitCollection;
- (void)performAsCurrentTraitCollection:(void (NS_NOESCAPE ^)(void))actions;
@property(nonatomic, readonly) UIUserInterfaceStyle userInterfaceStyle;
/// Elevated inside sheets, where dark backgrounds are a step lighter.
@property(nonatomic, readonly) UIUserInterfaceLevel userInterfaceLevel;
@property(nonatomic, readonly) UIUserInterfaceIdiom userInterfaceIdiom;
@property(nonatomic, readonly) UIUserInterfaceSizeClass horizontalSizeClass, verticalSizeClass;
@property(nonatomic, readonly) CGFloat displayScale;
@property(nonatomic, readonly) UITraitEnvironmentLayoutDirection layoutDirection;
/// sRGB, because that is what the renderer draws.
@property(nonatomic, readonly) UIDisplayGamut displayGamut;
@property(nonatomic, readonly) UIForceTouchCapability forceTouchCapability;
@property(nonatomic, readonly) UIAccessibilityContrast accessibilityContrast;
@property(nonatomic, readonly) UILegibilityWeight legibilityWeight;
/// The screen shows the standard range.
@property(nonatomic, readonly) UIImageDynamicRange imageDynamicRange;
@property(nonatomic, readonly) UIContentSizeCategory preferredContentSizeCategory;
- (BOOL)hasDifferentColorAppearanceComparedToTraitCollection:(nullable UITraitCollection *)other NS_SWIFT_NAME(hasDifferentColorAppearance(comparedTo:));
@end
/// Anything that can follow the text size setting while the app runs.
@protocol UIContentSizeCategoryAdjusting <NSObject>
@property(nonatomic) BOOL adjustsFontForContentSizeCategory;
@end
@protocol UITraitEnvironment <NSObject>
@property(nonatomic, readonly) UITraitCollection *traitCollection;
- (void)traitCollectionDidChange:(nullable UITraitCollection *)previous;
@end
NS_ASSUME_NONNULL_END
