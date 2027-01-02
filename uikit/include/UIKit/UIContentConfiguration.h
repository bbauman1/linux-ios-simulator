#pragma once
#import <UIKit/UIView.h>
#import <UIKit/UIImage.h>
#import <UIKit/NSText.h>
NS_ASSUME_NONNULL_BEGIN
@protocol UIContentView;
typedef UIColor *_Nonnull (^UIConfigurationColorTransformer)(UIColor *color);
/// What a cell or header is like at the moment. The app can add states of its own.
typedef NSString *UIConfigurationStateCustomKey NS_TYPED_EXTENSIBLE_ENUM;
NS_SWIFT_UNAVAILABLE("written in Swift")
@protocol UIConfigurationState <NSObject, NSCopying>
@property(nonatomic, strong, readonly) UITraitCollection *traitCollection;
- (nullable id)customStateForKey:(UIConfigurationStateCustomKey)key;
- (void)setCustomState:(nullable id)customState forKey:(UIConfigurationStateCustomKey)key;
@end
@protocol UIContentConfiguration <NSObject, NSCopying>
- (__kindof UIView<UIContentView> *)makeContentView;
@optional
/// Asked when the content is set and whenever the cell's state changes.
- (instancetype)updatedConfigurationForState:(id<UIConfigurationState>)state NS_SWIFT_UNAVAILABLE("updated(for:) is written in Swift");
@end
@protocol UIContentView <NSObject>
@property(nonatomic, copy) id<UIContentConfiguration> configuration;
@end
typedef NS_ENUM(NSInteger, UIListContentTextTransform) { UIListContentTextTransformNone, UIListContentTextTransformUppercase, UIListContentTextTransformLowercase, UIListContentTextTransformCapitalized };
@interface UIListContentTextProperties : NSObject <NSCopying>
@property(nonatomic) UIListContentTextTransform transform;
@property(nonatomic, strong) UIFont *font;
@property(nonatomic, strong) UIColor *color;
- (UIColor *)resolvedColor;
@property(nonatomic) NSInteger numberOfLines;
@property(nonatomic) NSTextAlignment alignment;
@property(nonatomic) NSLineBreakMode lineBreakMode;
@property(nonatomic) BOOL adjustsFontSizeToFitWidth, adjustsFontForContentSizeCategory, allowsDefaultTighteningForTruncation;
@property(nonatomic) CGFloat minimumScaleFactor;
@end
@interface UIListContentImageProperties : NSObject <NSCopying>
@property(nullable, nonatomic, strong) UIImageSymbolConfiguration *preferredSymbolConfiguration;
@property(nullable, nonatomic, strong) UIColor *tintColor;
- (UIColor *)resolvedTintColorForTintColor:(UIColor *)tintColor NS_SWIFT_NAME(resolvedTintColor(for:));
@property(nonatomic) CGFloat cornerRadius;
@property(nonatomic) CGSize maximumSize;
/// The room kept for the image, so that texts below each other line up. Only the width counts; 0 for the image's own.
@property(nonatomic) CGSize reservedLayoutSize;
@end
@interface UIListContentConfiguration : NSObject <UIContentConfiguration>
+ (instancetype)cellConfiguration;
+ (instancetype)subtitleCellConfiguration;
+ (instancetype)valueCellConfiguration;
+ (instancetype)plainHeaderConfiguration;
+ (instancetype)groupedHeaderConfiguration;
+ (instancetype)groupedFooterConfiguration;
+ (instancetype)sidebarCellConfiguration;
+ (instancetype)sidebarSubtitleCellConfiguration;
+ (instancetype)accompaniedSidebarCellConfiguration;
+ (instancetype)accompaniedSidebarSubtitleCellConfiguration;
+ (instancetype)sidebarHeaderConfiguration;
/// These look like the nearest of the ones above. The larger headers are not measured yet.
+ (instancetype)headerConfiguration;
+ (instancetype)footerConfiguration;
+ (instancetype)plainFooterConfiguration;
+ (instancetype)prominentInsetGroupedHeaderConfiguration;
+ (instancetype)extraProminentInsetGroupedHeaderConfiguration;
@property(nullable, nonatomic, strong) UIImage *image;
@property(nonatomic, readonly) UIListContentImageProperties *imageProperties;
@property(nullable, nonatomic, copy) NSString *text, *secondaryText;
@property(nullable, nonatomic, copy) NSAttributedString *attributedText, *secondaryAttributedText;
@property(nonatomic, readonly) UIListContentTextProperties *textProperties, *secondaryTextProperties;
@property(nonatomic) BOOL prefersSideBySideTextAndSecondaryText;
@property(nonatomic) NSDirectionalEdgeInsets directionalLayoutMargins;
@property(nonatomic) CGFloat imageToTextPadding, textToSecondaryTextHorizontalPadding, textToSecondaryTextVerticalPadding;
/// Of the whole content, 1 unless set.
@property(nonatomic) CGFloat alpha;
@end
@interface UIListContentView : UIView <UIContentView>
- (instancetype)initWithConfiguration:(UIListContentConfiguration *)configuration;
@end
NS_ASSUME_NONNULL_END
