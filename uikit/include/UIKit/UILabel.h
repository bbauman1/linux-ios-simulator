#pragma once
#import <UIKit/UIView.h>
#import <UIKit/UIFont.h>
#import <UIKit/UIColor.h>
#import <UIKit/NSText.h>
NS_ASSUME_NONNULL_BEGIN
@interface UILabel : UIView
@property(nullable, nonatomic, copy) NSString *text;
@property(nullable, nonatomic, copy) NSAttributedString *attributedText;
@property(null_resettable, nonatomic, strong) UIFont *font;
@property(null_resettable, nonatomic, strong) UIColor *textColor;
@property(nullable, nonatomic, strong) UIColor *highlightedTextColor;
@property(nonatomic, getter=isHighlighted) BOOL highlighted;
@property(nonatomic) NSTextAlignment textAlignment;
@property(nonatomic) NSLineBreakMode lineBreakMode;
@property(nonatomic) NSInteger numberOfLines;
@property(nonatomic, getter=isEnabled) BOOL enabled;
@property(nonatomic) CGFloat preferredMaxLayoutWidth;
/// Text size settings are not simulated, so this has no effect.
@property(nonatomic) BOOL adjustsFontForContentSizeCategory;
- (CGRect)textRectForBounds:(CGRect)bounds limitedToNumberOfLines:(NSInteger)lines;
- (void)drawTextInRect:(CGRect)rect;
@end
NS_ASSUME_NONNULL_END
