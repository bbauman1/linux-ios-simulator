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
/// Content keeps its own colours: it does not blend with the blur yet.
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
+ (instancetype)fixedRadius:(CGFloat)radius;
/// The radius of the shape around the view is not looked up yet: this is the minimum.
+ (instancetype)containerConcentricRadius;
+ (instancetype)containerConcentricRadiusWithMinimum:(CGFloat)minimum;
@property(nonatomic, readonly) CGFloat simRadius;
@end
/// How a glass view rounds its corners. Follows the size of the view.
@interface UICornerConfiguration : NSObject <NSCopying>
+ (instancetype)capsuleConfiguration;
+ (instancetype)capsuleConfigurationWithMaximumRadius:(CGFloat)radius;
+ (instancetype)configurationWithUniformRadius:(UICornerRadius *)radius;
/// A layer has one radius here: corners get the largest of the four or none.
+ (instancetype)configurationWithTopLeftRadius:(nullable UICornerRadius *)topLeft topRightRadius:(nullable UICornerRadius *)topRight bottomLeftRadius:(nullable UICornerRadius *)bottomLeft bottomRightRadius:(nullable UICornerRadius *)bottomRight NS_SWIFT_NAME(corners(topLeftRadius:topRightRadius:bottomLeftRadius:bottomRightRadius:));
@property(nonatomic, readonly) CACornerMask simCorners;
- (CGFloat)simRadiusFor:(CGSize)size;
@end
@interface UIView (UICornerConfiguration)
/// Changes the look of UIVisualEffectView only, so far.
@property(nonatomic, copy, null_resettable) UICornerConfiguration *cornerConfiguration;
@end

@interface UIVisualEffectView : UIView
- (instancetype)initWithEffect:(nullable UIVisualEffect *)effect;
@property(nonatomic, readonly) UIView *contentView;
@property(nonatomic, copy, nullable) UIVisualEffect *effect;
@end
NS_ASSUME_NONNULL_END
