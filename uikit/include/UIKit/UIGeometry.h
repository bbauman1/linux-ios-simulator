#pragma once
#import <UIKit/UIKitDefines.h>
NS_ASSUME_NONNULL_BEGIN
typedef struct UIEdgeInsets { CGFloat top, left, bottom, right; } UIEdgeInsets;
typedef struct NSDirectionalEdgeInsets { CGFloat top, leading, bottom, trailing; } NSDirectionalEdgeInsets;
typedef struct UIOffset { CGFloat horizontal, vertical; } UIOffset;
static const UIOffset UIOffsetZero = {0, 0};
static inline UIOffset UIOffsetMake(CGFloat h, CGFloat v) { return (UIOffset){h, v}; }
static inline BOOL UIOffsetEqualToOffset(UIOffset a, UIOffset b) { return a.horizontal == b.horizontal && a.vertical == b.vertical; }
typedef NS_OPTIONS(NSUInteger, UIRectEdge) {
  UIRectEdgeNone = 0, UIRectEdgeTop = 1 << 0, UIRectEdgeLeft = 1 << 1, UIRectEdgeBottom = 1 << 2,
  UIRectEdgeRight = 1 << 3, UIRectEdgeAll = 15,
};
typedef struct UIFloatRange { CGFloat minimum, maximum; } UIFloatRange;
UIKIT_EXTERN const UIFloatRange UIFloatRangeZero, UIFloatRangeInfinite;
static inline UIFloatRange UIFloatRangeMake(CGFloat minimum, CGFloat maximum) { return (UIFloatRange){minimum, maximum}; }
static inline BOOL UIFloatRangeIsEqualToRange(UIFloatRange a, UIFloatRange b) { return a.minimum == b.minimum && a.maximum == b.maximum; }
UIKIT_EXTERN BOOL UIFloatRangeIsInfinite(UIFloatRange range);
UIKIT_EXTERN const UIEdgeInsets UIEdgeInsetsZero;
static inline UIEdgeInsets UIEdgeInsetsMake(CGFloat t, CGFloat l, CGFloat b, CGFloat r) { UIEdgeInsets i = {t, l, b, r}; return i; }
UIKIT_EXTERN const NSDirectionalEdgeInsets NSDirectionalEdgeInsetsZero;
static inline NSDirectionalEdgeInsets NSDirectionalEdgeInsetsMake(CGFloat t, CGFloat l, CGFloat b, CGFloat r) { NSDirectionalEdgeInsets i = {t, l, b, r}; return i; }
static inline bool UIEdgeInsetsEqualToEdgeInsets(UIEdgeInsets a, UIEdgeInsets b) {
  return a.top == b.top && a.left == b.left && a.bottom == b.bottom && a.right == b.right;
}
static inline CGRect UIEdgeInsetsInsetRect(CGRect r, UIEdgeInsets i) {
  return CGRectMake(r.origin.x + i.left, r.origin.y + i.top, r.size.width - i.left - i.right, r.size.height - i.top - i.bottom);
}
UIKIT_EXTERN NSString *NSStringFromCGPoint(CGPoint p);
UIKIT_EXTERN NSString *NSStringFromCGSize(CGSize s);
UIKIT_EXTERN NSString *NSStringFromCGRect(CGRect r);
UIKIT_EXTERN NSString *NSStringFromUIEdgeInsets(UIEdgeInsets i);
NS_ASSUME_NONNULL_END

NS_ASSUME_NONNULL_BEGIN
@interface NSValue (UIGeometryExtensions)
#ifndef __swift__
- (void)getValue:(void *)value size:(NSUInteger)size;
#endif
+ (NSValue *)valueWithCGPoint:(CGPoint)v;
- (CGPoint)CGPointValue;
+ (NSValue *)valueWithCGSize:(CGSize)v;
- (CGSize)CGSizeValue;
+ (NSValue *)valueWithCGRect:(CGRect)v;
- (CGRect)CGRectValue;
+ (NSValue *)valueWithCGVector:(CGVector)v;
- (CGVector)CGVectorValue;
+ (NSValue *)valueWithCGAffineTransform:(CGAffineTransform)v;
- (CGAffineTransform)CGAffineTransformValue;
+ (NSValue *)valueWithUIEdgeInsets:(UIEdgeInsets)v;
- (UIEdgeInsets)UIEdgeInsetsValue;
+ (NSValue *)valueWithUIOffset:(UIOffset)v;
- (UIOffset)UIOffsetValue;
+ (NSValue *)valueWithDirectionalEdgeInsets:(NSDirectionalEdgeInsets)v;
- (NSDirectionalEdgeInsets)directionalEdgeInsetsValue;
@end
typedef NS_ENUM(NSInteger, UIUserInterfaceLayoutDirection) { UIUserInterfaceLayoutDirectionLeftToRight, UIUserInterfaceLayoutDirectionRightToLeft };
typedef NS_OPTIONS(NSUInteger, NSDirectionalRectEdge) {
  NSDirectionalRectEdgeNone = 0, NSDirectionalRectEdgeTop = 1, NSDirectionalRectEdgeLeading = 2, NSDirectionalRectEdgeBottom = 4, NSDirectionalRectEdgeTrailing = 8, NSDirectionalRectEdgeAll = 15,
};
NS_ASSUME_NONNULL_END
