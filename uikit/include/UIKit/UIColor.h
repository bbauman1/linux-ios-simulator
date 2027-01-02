#pragma once
#import <UIKit/UITraitCollection.h>
NS_ASSUME_NONNULL_BEGIN
@class UIImage;
@interface UIColor : NSObject <NSCopying>
/// Turned into the nearest sRGB colour, because that is what the renderer draws.
+ (UIColor *)colorWithDisplayP3Red:(CGFloat)red green:(CGFloat)green blue:(CGFloat)blue alpha:(CGFloat)alpha;
- (UIColor *)initWithDisplayP3Red:(CGFloat)red green:(CGFloat)green blue:(CGFloat)blue alpha:(CGFloat)alpha;
+ (UIColor *)colorWithRed:(CGFloat)r green:(CGFloat)g blue:(CGFloat)b alpha:(CGFloat)a;
+ (UIColor *)colorWithWhite:(CGFloat)w alpha:(CGFloat)a;
+ (UIColor *)colorWithHue:(CGFloat)h saturation:(CGFloat)s brightness:(CGFloat)b alpha:(CGFloat)a;
+ (UIColor *)colorWithCGColor:(CGColorRef)c;
- (instancetype)initWithCGColor:(CGColorRef)c;
/// Tiles the image as a view's background. Elsewhere it is the image's average colour.
+ (UIColor *)colorWithPatternImage:(UIImage *)image;
- (instancetype)initWithPatternImage:(UIImage *)image;
- (instancetype)initWithRed:(CGFloat)r green:(CGFloat)g blue:(CGFloat)b alpha:(CGFloat)a;
- (instancetype)initWithWhite:(CGFloat)w alpha:(CGFloat)a;
/// A colour that depends on where it is used, for example on dark mode.
+ (UIColor *)colorWithDynamicProvider:(UIColor * (^)(UITraitCollection *traits))provider;
- (instancetype)initWithDynamicProvider:(UIColor * (^)(UITraitCollection *traits))provider;
- (UIColor *)resolvedColorWithTraitCollection:(UITraitCollection *)traits;
/// From the app's asset catalog.
+ (nullable UIColor *)colorNamed:(NSString *)name;
+ (nullable UIColor *)colorNamed:(NSString *)name inBundle:(nullable NSBundle *)bundle compatibleWithTraitCollection:(nullable UITraitCollection *)traits;
- (UIColor *)colorWithAlphaComponent:(CGFloat)a;
/// NO unless red, green and blue are the same.
- (BOOL)getWhite:(nullable CGFloat *)white alpha:(nullable CGFloat *)alpha;
/// A few plain words for a color, for VoiceOver. The words are ours, not Apple's.
@property(nonatomic, readonly, copy) NSString *accessibilityName;
- (BOOL)getHue:(nullable CGFloat *)h saturation:(nullable CGFloat *)s brightness:(nullable CGFloat *)b alpha:(nullable CGFloat *)a;
- (BOOL)getRed:(nullable CGFloat *)r green:(nullable CGFloat *)g blue:(nullable CGFloat *)b alpha:(nullable CGFloat *)a;
@property(nonatomic, readonly) CGColorRef CGColor;
/// Set the fill and/or stroke colour of the current drawing context.
- (void)set;
- (void)setFill;
- (void)setStroke;
@property(class, nonatomic, readonly) UIColor *blackColor, *whiteColor, *clearColor, *grayColor, *darkGrayColor, *lightGrayColor, *darkTextColor, *lightTextColor;
@property(class, nonatomic, readonly) UIColor *redColor, *greenColor, *blueColor, *cyanColor, *yellowColor, *magentaColor, *orangeColor, *purpleColor, *brownColor;
@property(class, nonatomic, readonly) UIColor *systemRedColor, *systemGreenColor, *systemBlueColor, *systemOrangeColor, *systemYellowColor, *systemPinkColor, *systemPurpleColor, *systemTealColor, *systemIndigoColor, *systemMintColor, *systemCyanColor, *systemBrownColor;
@property(class, nonatomic, readonly) UIColor *systemGrayColor, *systemGray2Color, *systemGray3Color, *systemGray4Color, *systemGray5Color, *systemGray6Color;
@property(class, nonatomic, readonly) UIColor *labelColor, *secondaryLabelColor, *tertiaryLabelColor, *quaternaryLabelColor, *placeholderTextColor, *separatorColor, *opaqueSeparatorColor, *linkColor, *tintColor;
@property(class, nonatomic, readonly) UIColor *systemFillColor, *secondarySystemFillColor, *tertiarySystemFillColor, *quaternarySystemFillColor;
/// The old name of systemGroupedBackgroundColor.
@property(class, nonatomic, readonly) UIColor *groupTableViewBackgroundColor;
#ifndef __swift__  // from before iOS 7, when these were textures. Plain grays close to them.
@property(class, nonatomic, readonly) UIColor *viewFlipsideBackgroundColor, *scrollViewTexturedBackgroundColor, *underPageBackgroundColor;
#endif
@property(class, nonatomic, readonly) UIColor *systemBackgroundColor, *secondarySystemBackgroundColor, *tertiarySystemBackgroundColor, *systemGroupedBackgroundColor, *secondarySystemGroupedBackgroundColor, *tertiarySystemGroupedBackgroundColor;
@end
@interface UIColor (UIColorForObjectiveC) <NSSecureCoding>
@end
NS_ASSUME_NONNULL_END
