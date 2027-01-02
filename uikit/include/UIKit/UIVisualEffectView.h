#pragma once
#import <UIKit/UIView.h>
NS_ASSUME_NONNULL_BEGIN
typedef NS_ENUM(NSInteger, UIBlurEffectStyle) {
  UIBlurEffectStyleExtraLight, UIBlurEffectStyleLight, UIBlurEffectStyleDark, UIBlurEffectStyleRegular = 4, UIBlurEffectStyleProminent = 5,
  UIBlurEffectStyleSystemUltraThinMaterial = 6, UIBlurEffectStyleSystemThinMaterial, UIBlurEffectStyleSystemMaterial, UIBlurEffectStyleSystemThickMaterial, UIBlurEffectStyleSystemChromeMaterial,
  UIBlurEffectStyleSystemUltraThinMaterialLight, UIBlurEffectStyleSystemThinMaterialLight, UIBlurEffectStyleSystemMaterialLight, UIBlurEffectStyleSystemThickMaterialLight, UIBlurEffectStyleSystemChromeMaterialLight,
  UIBlurEffectStyleSystemUltraThinMaterialDark, UIBlurEffectStyleSystemThinMaterialDark, UIBlurEffectStyleSystemMaterialDark, UIBlurEffectStyleSystemThickMaterialDark, UIBlurEffectStyleSystemChromeMaterialDark,
};
typedef NS_ENUM(NSInteger, UIVibrancyEffectStyle) {
  UIVibrancyEffectStyleLabel, UIVibrancyEffectStyleSecondaryLabel, UIVibrancyEffectStyleTertiaryLabel, UIVibrancyEffectStyleQuaternaryLabel,
  UIVibrancyEffectStyleFill, UIVibrancyEffectStyleSecondaryFill, UIVibrancyEffectStyleTertiaryFill, UIVibrancyEffectStyleSeparator,
};
typedef NS_ENUM(NSInteger, UIGlassEffectStyle) { UIGlassEffectStyleRegular, UIGlassEffectStyleClear };

@interface UIVisualEffect : NSObject <NSCopying>
@end
@interface UIBlurEffect : UIVisualEffect
+ (UIBlurEffect *)effectWithStyle:(UIBlurEffectStyle)style;
@end
/// A plain colour instead of an effect.
@interface UIColorEffect : UIVisualEffect
+ (UIColorEffect *)effectWithColor:(nullable UIColor *)color;
@end
/// Everything in the content view takes the style's colour, laid over the blur. Apple also mixes it with what is behind.
@interface UIVibrancyEffect : UIVisualEffect
+ (UIVibrancyEffect *)effectForBlurEffect:(UIBlurEffect *)blurEffect NS_SWIFT_NAME(init(blurEffect:));
+ (UIVibrancyEffect *)effectForBlurEffect:(UIBlurEffect *)blurEffect style:(UIVibrancyEffectStyle)style NS_SWIFT_NAME(init(blurEffect:style:));
@end
/// Liquid Glass. Without a corner radius on the view, a capsule.
@interface UIGlassEffect : UIVisualEffect
+ (UIGlassEffect *)effectWithStyle:(UIGlassEffectStyle)style;
@property(nonatomic, getter=isInteractive) BOOL interactive;
@property(nonatomic, copy, nullable) UIColor *tintColor;
@end
/// Glass views in the content view are drawn together, and flow into each other when they are close.
@interface UIGlassContainerEffect : UIVisualEffect
@property(nonatomic) CGFloat spacing;
@end

@interface UICornerRadius : NSObject
- (instancetype)initWithFixedRadius:(CGFloat)radius;
+ (instancetype)fixedRadius:(CGFloat)radius;
/// The radius of the nearest rounded view around this one, or of the display, less the distance to it.
+ (instancetype)containerConcentricRadius;
+ (instancetype)containerConcentricRadiusWithMinimum:(CGFloat)minimum;
@end
/// How a view rounds its corners. Follows the size of the view.
@interface UICornerConfiguration : NSObject <NSCopying>
+ (instancetype)capsuleConfiguration;
+ (instancetype)capsuleConfigurationWithMaximumRadius:(CGFloat)radius;
+ (instancetype)configurationWithUniformRadius:(UICornerRadius *)radius;
/// Apple's names in Objective-C.
+ (instancetype)configurationWithRadius:(UICornerRadius *)radius NS_SWIFT_UNAVAILABLE("Use corners(radius:)");
+ (instancetype)configurationWithUniformTopRadius:(UICornerRadius *)top uniformBottomRadius:(UICornerRadius *)bottom NS_SWIFT_UNAVAILABLE("Use uniformEdges(topRadius:bottomRadius:)");
+ (instancetype)configurationWithUniformLeftRadius:(UICornerRadius *)left uniformRightRadius:(UICornerRadius *)right NS_SWIFT_UNAVAILABLE("Use uniformEdges(leftRadius:rightRadius:)");
/// The same radius for all corners. For corners that follow their container Apple takes the largest one everywhere; here each has its own.
+ (instancetype)uniformCornersWithRadius:(UICornerRadius *)radius;
+ (instancetype)uniformEdgesWithTopRadius:(nullable UICornerRadius *)top bottomRadius:(nullable UICornerRadius *)bottom;
+ (instancetype)uniformEdgesWithLeftRadius:(nullable UICornerRadius *)left rightRadius:(nullable UICornerRadius *)right;
/// A layer has one radius here: corners get the largest of the four or none.
+ (instancetype)configurationWithTopLeftRadius:(nullable UICornerRadius *)topLeft topRightRadius:(nullable UICornerRadius *)topRight bottomLeftRadius:(nullable UICornerRadius *)bottomLeft bottomRightRadius:(nullable UICornerRadius *)bottomRight NS_SWIFT_NAME(corners(topLeftRadius:topRightRadius:bottomLeftRadius:bottomRightRadius:));
@end
@interface UIView (UICornerConfiguration)
@property(nonatomic, copy, null_resettable) UICornerConfiguration *cornerConfiguration;
/// The smallest radius of the given corners.
- (CGFloat)effectiveRadiusForCorner:(UIRectCorner)corner NS_SWIFT_NAME(effectiveRadius(corner:));
@end

@interface UIVisualEffectView : UIView
- (instancetype)initWithEffect:(nullable UIVisualEffect *)effect NS_DESIGNATED_INITIALIZER;
#ifdef __swift__
- (instancetype)initWithFrame:(CGRect)frame;  // a convenience here, so that a subclass writes its own without `override`
#endif
- (nullable instancetype)initWithCoder:(NSCoder *)coder NS_DESIGNATED_INITIALIZER;
@property(nonatomic, readonly) UIView *contentView;
@property(nonatomic, copy, nullable) UIVisualEffect *effect;
@end
NS_ASSUME_NONNULL_END
