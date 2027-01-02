#pragma once
#import <UIKit/UIKitDefines.h>
#import <UIKit/UITraitCollection.h>
NS_ASSUME_NONNULL_BEGIN
typedef CGFloat UIFontWeight NS_TYPED_EXTENSIBLE_ENUM;
UIKIT_EXTERN const UIFontWeight UIFontWeightUltraLight, UIFontWeightThin, UIFontWeightLight, UIFontWeightRegular,
    UIFontWeightMedium, UIFontWeightSemibold, UIFontWeightBold, UIFontWeightHeavy, UIFontWeightBlack;
typedef CGFloat UIFontWidth NS_TYPED_EXTENSIBLE_ENUM;
UIKIT_EXTERN const UIFontWidth UIFontWidthCondensed, UIFontWidthStandard, UIFontWidthExpanded, UIFontWidthCompressed;
typedef NSString *UIFontTextStyle NS_TYPED_ENUM;
UIKIT_EXTERN UIFontTextStyle const UIFontTextStyleLargeTitle, UIFontTextStyleTitle1, UIFontTextStyleTitle2,
    UIFontTextStyleTitle3, UIFontTextStyleHeadline, UIFontTextStyleSubheadline, UIFontTextStyleBody,
    UIFontTextStyleCallout, UIFontTextStyleFootnote, UIFontTextStyleCaption1, UIFontTextStyleCaption2,
    UIFontTextStyleExtraLargeTitle, UIFontTextStyleExtraLargeTitle2;
typedef NSString *UIFontDescriptorSystemDesign NS_TYPED_ENUM;
UIKIT_EXTERN UIFontDescriptorSystemDesign const UIFontDescriptorSystemDesignDefault, UIFontDescriptorSystemDesignSerif,
    UIFontDescriptorSystemDesignRounded, UIFontDescriptorSystemDesignMonospaced;
typedef NS_OPTIONS(uint32_t, UIFontDescriptorSymbolicTraits) {
  UIFontDescriptorTraitItalic = 1 << 0, UIFontDescriptorTraitBold = 1 << 1, UIFontDescriptorTraitExpanded = 1 << 5, UIFontDescriptorTraitCondensed = 1 << 6,
  UIFontDescriptorTraitMonoSpace = 1 << 10, UIFontDescriptorTraitVertical = 1 << 11, UIFontDescriptorTraitUIOptimized = 1 << 12, UIFontDescriptorTraitTightLeading = 1 << 15,
  UIFontDescriptorTraitLooseLeading = 1 << 16, UIFontDescriptorClassMask = 0xF0000000u,
  /// The serif classes give the system's serif design. The others are kept out of the way.
  UIFontDescriptorClassUnknown = 0, UIFontDescriptorClassOldStyleSerifs = 1u << 28, UIFontDescriptorClassTransitionalSerifs = 2u << 28, UIFontDescriptorClassModernSerifs = 3u << 28,
  UIFontDescriptorClassClarendonSerifs = 4u << 28, UIFontDescriptorClassSlabSerifs = 5u << 28, UIFontDescriptorClassFreeformSerifs = 7u << 28, UIFontDescriptorClassSansSerif = 8u << 28,
  UIFontDescriptorClassOrnamentals = 9u << 28, UIFontDescriptorClassScripts = 10u << 28, UIFontDescriptorClassSymbolic = 12u << 28,
};
typedef NSString *UIFontDescriptorAttributeName NS_TYPED_ENUM;
UIKIT_EXTERN UIFontDescriptorAttributeName const UIFontDescriptorFamilyAttribute, UIFontDescriptorNameAttribute, UIFontDescriptorFaceAttribute,
    UIFontDescriptorSizeAttribute, UIFontDescriptorTraitsAttribute, UIFontDescriptorFeatureSettingsAttribute, UIFontDescriptorTextStyleAttribute,
    UIFontDescriptorMatrixAttribute, UIFontDescriptorCharacterSetAttribute, UIFontDescriptorCascadeListAttribute, UIFontDescriptorFixedAdvanceAttribute, UIFontDescriptorVisibleNameAttribute;  // kept and not drawn
typedef NSString *UIFontDescriptorFeatureKey NS_TYPED_ENUM;
UIKIT_EXTERN UIFontDescriptorFeatureKey const UIFontFeatureTypeIdentifierKey, UIFontFeatureSelectorIdentifierKey;
typedef NSString *UIFontDescriptorTraitKey NS_TYPED_ENUM;
UIKIT_EXTERN UIFontDescriptorTraitKey const UIFontSymbolicTrait, UIFontWeightTrait, UIFontWidthTrait, UIFontSlantTrait;
@interface UIFontDescriptor : NSObject <NSCopying>
+ (UIFontDescriptor *)fontDescriptorWithFontAttributes:(NSDictionary<UIFontDescriptorAttributeName, id> *)attributes;
+ (UIFontDescriptor *)fontDescriptorWithName:(NSString *)name size:(CGFloat)size;
/// The matrix is kept and not drawn.
+ (UIFontDescriptor *)fontDescriptorWithName:(NSString *)name matrix:(CGAffineTransform)matrix;
- (UIFontDescriptor *)fontDescriptorWithMatrix:(CGAffineTransform)matrix;
@property(nonatomic, readonly) CGAffineTransform matrix;
@property(nonatomic, readonly) NSDictionary<UIFontDescriptorAttributeName, id> *fontAttributes;
/// Family, name, size, weight, slant and equally wide digits change the font. Other font features are kept and not drawn.
- (UIFontDescriptor *)fontDescriptorByAddingAttributes:(NSDictionary<UIFontDescriptorAttributeName, id> *)attributes;
- (UIFontDescriptor *)fontDescriptorWithFamily:(NSString *)family;
- (nullable id)objectForKey:(UIFontDescriptorAttributeName)attribute;
+ (UIFontDescriptor *)preferredFontDescriptorWithTextStyle:(UIFontTextStyle)style;
+ (UIFontDescriptor *)preferredFontDescriptorWithTextStyle:(UIFontTextStyle)style compatibleWithTraitCollection:(nullable UITraitCollection *)traits;
@property(nonatomic, readonly) NSString *postscriptName;
@property(nonatomic, readonly) CGFloat pointSize;
@property(nonatomic, readonly) UIFontDescriptorSymbolicTraits symbolicTraits;
- (nullable UIFontDescriptor *)fontDescriptorWithSymbolicTraits:(UIFontDescriptorSymbolicTraits)traits;
/// nil unless this describes the system font.
- (nullable UIFontDescriptor *)fontDescriptorWithDesign:(UIFontDescriptorSystemDesign)design;
- (UIFontDescriptor *)fontDescriptorWithSize:(CGFloat)size;
@end
@interface UIFont : NSObject <NSCopying>
+ (UIFont *)systemFontOfSize:(CGFloat)size;
+ (UIFont *)systemFontOfSize:(CGFloat)size weight:(UIFontWeight)weight;
+ (UIFont *)boldSystemFontOfSize:(CGFloat)size;
+ (UIFont *)italicSystemFontOfSize:(CGFloat)size;
+ (UIFont *)monospacedSystemFontOfSize:(CGFloat)size weight:(UIFontWeight)weight;
+ (UIFont *)preferredFontForTextStyle:(UIFontTextStyle)style;
+ (UIFont *)preferredFontForTextStyle:(UIFontTextStyle)style compatibleWithTraitCollection:(nullable UITraitCollection *)traits;
/// The widths other than standard draw as standard.
+ (UIFont *)systemFontOfSize:(CGFloat)size weight:(UIFontWeight)weight width:(UIFontWidth)width;
@property(class, nonatomic, readonly) NSArray<NSString *> *familyNames;
+ (NSArray<NSString *> *)fontNamesForFamilyName:(NSString *)familyName;
+ (nullable UIFont *)fontWithName:(NSString *)name size:(CGFloat)size;
+ (UIFont *)monospacedDigitSystemFontOfSize:(CGFloat)size weight:(UIFontWeight)weight;
/// `size` 0 keeps the descriptor's size.
+ (UIFont *)fontWithDescriptor:(UIFontDescriptor *)descriptor size:(CGFloat)size;
@property(nonatomic, readonly) UIFontDescriptor *fontDescriptor;
- (UIFont *)fontWithSize:(CGFloat)size;
@property(class, nonatomic, readonly) CGFloat labelFontSize, buttonFontSize, systemFontSize, smallSystemFontSize;
@property(nonatomic, readonly) NSString *familyName, *fontName;
@property(nonatomic, readonly) CGFloat pointSize, ascender, descender, capHeight, xHeight, lineHeight, leading;
@end
/// Scales an app's own fonts and sizes with the text size setting.
@interface UIFontMetrics : NSObject
@property(class, nonatomic, readonly) UIFontMetrics *defaultMetrics;
+ (instancetype)metricsForTextStyle:(UIFontTextStyle)style;
- (instancetype)initForTextStyle:(UIFontTextStyle)style;
- (UIFont *)scaledFontForFont:(UIFont *)font;
- (UIFont *)scaledFontForFont:(UIFont *)font maximumPointSize:(CGFloat)most;
- (UIFont *)scaledFontForFont:(UIFont *)font compatibleWithTraitCollection:(nullable UITraitCollection *)traits;
- (UIFont *)scaledFontForFont:(UIFont *)font maximumPointSize:(CGFloat)most compatibleWithTraitCollection:(nullable UITraitCollection *)traits;
- (CGFloat)scaledValueForValue:(CGFloat)value;
- (CGFloat)scaledValueForValue:(CGFloat)value compatibleWithTraitCollection:(nullable UITraitCollection *)traits;
@end
@interface UIFontDescriptor (UIFontForObjectiveC) <NSSecureCoding>
@end
@interface UIFont (UIFontForObjectiveC) <NSSecureCoding>
@end
NS_ASSUME_NONNULL_END
