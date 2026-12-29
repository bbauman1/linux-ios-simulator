#pragma once
#import <UIKit/UIKitDefines.h>
NS_ASSUME_NONNULL_BEGIN
@interface UIColor : NSObject <NSCopying>
+ (UIColor *)colorWithRed:(CGFloat)r green:(CGFloat)g blue:(CGFloat)b alpha:(CGFloat)a;
+ (UIColor *)colorWithWhite:(CGFloat)w alpha:(CGFloat)a;
+ (UIColor *)colorWithHue:(CGFloat)h saturation:(CGFloat)s brightness:(CGFloat)b alpha:(CGFloat)a;
+ (UIColor *)colorWithCGColor:(CGColorRef)c;
- (instancetype)initWithRed:(CGFloat)r green:(CGFloat)g blue:(CGFloat)b alpha:(CGFloat)a;
- (instancetype)initWithWhite:(CGFloat)w alpha:(CGFloat)a;
- (UIColor *)colorWithAlphaComponent:(CGFloat)a;
- (BOOL)getRed:(nullable CGFloat *)r green:(nullable CGFloat *)g blue:(nullable CGFloat *)b alpha:(nullable CGFloat *)a;
@property(nonatomic, readonly) CGColorRef CGColor;
/// Set the fill and/or stroke colour of the current drawing context.
- (void)set;
- (void)setFill;
- (void)setStroke;
@property(class, nonatomic, readonly) UIColor *blackColor, *whiteColor, *clearColor, *grayColor, *darkGrayColor, *lightGrayColor;
@property(class, nonatomic, readonly) UIColor *redColor, *greenColor, *blueColor, *cyanColor, *yellowColor, *magentaColor, *orangeColor, *purpleColor, *brownColor;
@property(class, nonatomic, readonly) UIColor *systemRedColor, *systemGreenColor, *systemBlueColor, *systemOrangeColor, *systemYellowColor, *systemPinkColor, *systemPurpleColor, *systemTealColor, *systemIndigoColor;
@property(class, nonatomic, readonly) UIColor *systemGrayColor, *systemGray2Color, *systemGray3Color, *systemGray4Color, *systemGray5Color, *systemGray6Color;
@property(class, nonatomic, readonly) UIColor *labelColor, *secondaryLabelColor, *tertiaryLabelColor, *separatorColor;
@property(class, nonatomic, readonly) UIColor *systemBackgroundColor, *secondarySystemBackgroundColor, *tertiarySystemBackgroundColor, *systemGroupedBackgroundColor;
@end
NS_ASSUME_NONNULL_END
