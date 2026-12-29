#pragma once
#import <UIKit/UIControl.h>
#import <UIKit/UILabel.h>
NS_ASSUME_NONNULL_BEGIN
typedef NS_ENUM(NSInteger, UIButtonType) { UIButtonTypeCustom = 0, UIButtonTypeSystem = 1 };
@interface UIButton : UIControl
+ (instancetype)buttonWithType:(UIButtonType)type;
@property(nonatomic, readonly) UIButtonType buttonType;
@property(nonatomic) UIEdgeInsets contentEdgeInsets;
- (void)setTitle:(nullable NSString *)title forState:(UIControlState)state;
- (void)setTitleColor:(nullable UIColor *)color forState:(UIControlState)state;
- (nullable NSString *)titleForState:(UIControlState)state;
- (nullable UIColor *)titleColorForState:(UIControlState)state;
@property(nullable, nonatomic, readonly) NSString *currentTitle;
@property(nonatomic, readonly) UIColor *currentTitleColor;
@property(nullable, nonatomic, readonly, strong) UILabel *titleLabel;
@end
NS_ASSUME_NONNULL_END
