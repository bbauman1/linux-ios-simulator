#pragma once
#import <UIKit/UIView.h>
#import <UIKit/UIImage.h>
#import <UIKit/NSText.h>
NS_ASSUME_NONNULL_BEGIN
@protocol UIContentView;
@protocol UIContentConfiguration <NSObject, NSCopying>
- (__kindof UIView<UIContentView> *)makeContentView;
@end
@protocol UIContentView <NSObject>
@property(nonatomic, copy) id<UIContentConfiguration> configuration;
@end
@interface UIListContentTextProperties : NSObject <NSCopying>
@property(nonatomic, strong) UIFont *font;
@property(nonatomic, strong) UIColor *color;
@property(nonatomic) NSInteger numberOfLines;
@property(nonatomic) NSTextAlignment alignment;
@property(nonatomic) NSLineBreakMode lineBreakMode;
@end
@interface UIListContentImageProperties : NSObject <NSCopying>
@property(nullable, nonatomic, strong) UIImageSymbolConfiguration *preferredSymbolConfiguration;
@property(nullable, nonatomic, strong) UIColor *tintColor;
@property(nonatomic) CGFloat cornerRadius;
@property(nonatomic) CGSize maximumSize;
@end
@interface UIListContentConfiguration : NSObject <UIContentConfiguration>
+ (instancetype)cellConfiguration;
+ (instancetype)subtitleCellConfiguration;
+ (instancetype)valueCellConfiguration;
+ (instancetype)plainHeaderConfiguration;
+ (instancetype)groupedHeaderConfiguration;
+ (instancetype)groupedFooterConfiguration;
@property(nullable, nonatomic, strong) UIImage *image;
@property(nonatomic, readonly) UIListContentImageProperties *imageProperties;
@property(nullable, nonatomic, copy) NSString *text, *secondaryText;
@property(nullable, nonatomic, copy) NSAttributedString *attributedText, *secondaryAttributedText;
@property(nonatomic, readonly) UIListContentTextProperties *textProperties, *secondaryTextProperties;
@property(nonatomic) BOOL prefersSideBySideTextAndSecondaryText;
@property(nonatomic) NSDirectionalEdgeInsets directionalLayoutMargins;
@property(nonatomic) CGFloat imageToTextPadding, textToSecondaryTextHorizontalPadding, textToSecondaryTextVerticalPadding;
@end
@interface UIListContentView : UIView <UIContentView>
- (instancetype)initWithConfiguration:(UIListContentConfiguration *)configuration;
@end
NS_ASSUME_NONNULL_END
