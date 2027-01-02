#pragma once
#import <UIKit/UIView.h>
#import <UIKit/UIFont.h>
#import <UIKit/UIColor.h>
#import <UIKit/NSText.h>
NS_ASSUME_NONNULL_BEGIN
typedef NS_ENUM(NSInteger, UILabelVibrancy) { UILabelVibrancyNone, UILabelVibrancyAutomatic } NS_SWIFT_NAME(UILabel.Vibrancy);
typedef NS_ENUM(NSInteger, UIBaselineAdjustment) { UIBaselineAdjustmentAlignBaselines, UIBaselineAdjustmentAlignCenters, UIBaselineAdjustmentNone };
@interface UILabel : UIView <UIContentSizeCategoryAdjusting>
@property(nullable, nonatomic, strong) UIColor *shadowColor;
/// (0, -1), a point up, unless set.
@property(nonatomic) CGSize shadowOffset;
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
/// Shrinks one line of text to fit, down to `minimumScaleFactor`.
@property(nonatomic) BOOL adjustsFontSizeToFitWidth;
@property(nonatomic) CGFloat minimumScaleFactor;
@property(nonatomic) UIBaselineAdjustment baselineAdjustment;
/// Kept: text is never tightened, and breaks between any two words.
@property(nonatomic) BOOL allowsDefaultTighteningForTruncation;
@property(nonatomic) NSLineBreakStrategy lineBreakStrategy;
/// Kept: text on glass gets its color from the glass.
@property(nonatomic) UILabelVibrancy preferredVibrancy;
/// From before iOS 7. The letter spacing is kept and has no effect.
@property(nonatomic) CGFloat minimumFontSize NS_SWIFT_UNAVAILABLE("Use minimumScaleFactor");
@property(nonatomic) BOOL adjustsLetterSpacingToFitWidth NS_SWIFT_UNAVAILABLE("Use allowsDefaultTighteningForTruncation");
- (CGRect)textRectForBounds:(CGRect)bounds limitedToNumberOfLines:(NSInteger)lines;
- (void)drawTextInRect:(CGRect)rect;
@end
NS_ASSUME_NONNULL_END
