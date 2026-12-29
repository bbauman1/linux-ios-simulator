#pragma once
#import <UIKit/UIKitDefines.h>
NS_ASSUME_NONNULL_BEGIN
typedef NS_ENUM(NSInteger, NSTextAlignment) {
  NSTextAlignmentLeft = 0, NSTextAlignmentCenter = 1, NSTextAlignmentRight = 2,
  NSTextAlignmentJustified = 3, NSTextAlignmentNatural = 4,
};
typedef NS_ENUM(NSInteger, NSLineBreakMode) {
  NSLineBreakByWordWrapping, NSLineBreakByCharWrapping, NSLineBreakByClipping,
  NSLineBreakByTruncatingHead, NSLineBreakByTruncatingTail, NSLineBreakByTruncatingMiddle,
};
typedef NS_OPTIONS(NSInteger, NSUnderlineStyle) {
  NSUnderlineStyleNone = 0, NSUnderlineStyleSingle = 1, NSUnderlineStyleThick = 2, NSUnderlineStyleDouble = 9,
  NSUnderlineStylePatternDot = 0x100, NSUnderlineStylePatternDash = 0x200,
};
UIKIT_EXTERN NSAttributedStringKey const NSFontAttributeName;             // UIFont
UIKIT_EXTERN NSAttributedStringKey const NSParagraphStyleAttributeName;   // NSParagraphStyle
UIKIT_EXTERN NSAttributedStringKey const NSForegroundColorAttributeName;  // UIColor
UIKIT_EXTERN NSAttributedStringKey const NSBackgroundColorAttributeName;  // UIColor
UIKIT_EXTERN NSAttributedStringKey const NSKernAttributeName;             // NSNumber
UIKIT_EXTERN NSAttributedStringKey const NSUnderlineStyleAttributeName;   // NSNumber
UIKIT_EXTERN NSAttributedStringKey const NSStrikethroughStyleAttributeName;
UIKIT_EXTERN NSAttributedStringKey const NSUnderlineColorAttributeName;   // UIColor
UIKIT_EXTERN NSAttributedStringKey const NSStrikethroughColorAttributeName;
UIKIT_EXTERN NSAttributedStringKey const NSBaselineOffsetAttributeName;
/// The first style in a text applies to all of it.
@interface NSParagraphStyle : NSObject <NSCopying, NSMutableCopying> {
 @protected
  NSTextAlignment _alignment; NSLineBreakMode _lineBreakMode;
  CGFloat _lineSpacing, _paragraphSpacing, _lineHeightMultiple, _minimumLineHeight, _maximumLineHeight;
}
@property(class, nonatomic, readonly) NSParagraphStyle *defaultParagraphStyle;
@property(nonatomic, readonly) NSTextAlignment alignment;
@property(nonatomic, readonly) NSLineBreakMode lineBreakMode;
@property(nonatomic, readonly) CGFloat lineSpacing, paragraphSpacing, lineHeightMultiple, minimumLineHeight, maximumLineHeight;
@end
@interface NSMutableParagraphStyle : NSParagraphStyle
@property(nonatomic) NSTextAlignment alignment;
@property(nonatomic) NSLineBreakMode lineBreakMode;
@property(nonatomic) CGFloat lineSpacing, paragraphSpacing, lineHeightMultiple, minimumLineHeight, maximumLineHeight;
@end
NS_ASSUME_NONNULL_END
