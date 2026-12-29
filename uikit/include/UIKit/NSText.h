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
UIKIT_EXTERN NSString *const NSFontAttributeName;             // UIFont
UIKIT_EXTERN NSString *const NSForegroundColorAttributeName;  // UIColor
UIKIT_EXTERN NSString *const NSBackgroundColorAttributeName;  // UIColor
UIKIT_EXTERN NSString *const NSKernAttributeName;             // NSNumber
UIKIT_EXTERN NSString *const NSUnderlineStyleAttributeName;   // NSNumber
UIKIT_EXTERN NSString *const NSStrikethroughStyleAttributeName;
UIKIT_EXTERN NSString *const NSBaselineOffsetAttributeName;
NS_ASSUME_NONNULL_END
