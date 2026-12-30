#pragma once
// How a view looks under a pointer. An iPhone has none, so these are kept and never shown.
#import <UIKit/UIView.h>
#import <UIKit/UIBezierPath.h>
NS_ASSUME_NONNULL_BEGIN
@interface UIShape : NSObject <NSCopying>
@property(class, nonatomic, readonly) UIShape *rectShape NS_SWIFT_NAME(rect);
@property(class, nonatomic, readonly) UIShape *capsuleShape NS_SWIFT_NAME(capsule);
@property(class, nonatomic, readonly) UIShape *circleShape NS_SWIFT_NAME(circle);
+ (instancetype)rectShapeWithCornerRadius:(CGFloat)cornerRadius NS_SWIFT_NAME(rect(cornerRadius:));
+ (instancetype)rectShapeWithCornerRadius:(CGFloat)cornerRadius cornerCurve:(NSString *)cornerCurve maskedCorners:(UIRectCorner)maskedCorners NS_SWIFT_NAME(rect(cornerRadius:cornerCurve:maskedCorners:));
+ (instancetype)shapeWithBezierPath:(UIBezierPath *)path NS_SWIFT_NAME(path(_:));
- (UIShape *)shapeByApplyingInsets:(UIEdgeInsets)insets NS_SWIFT_NAME(inset(by:));
- (UIShape *)shapeByApplyingInset:(CGFloat)inset NS_SWIFT_NAME(inset(by:));
@end
@protocol UIHoverEffect <NSObject>
@end
@interface UIHoverAutomaticEffect : NSObject <UIHoverEffect>
@end
@interface UIHoverHighlightEffect : NSObject <UIHoverEffect>
@end
@interface UIHoverLiftEffect : NSObject <UIHoverEffect>
@end
@interface UIHoverStyle : NSObject <NSCopying>
@property(nonatomic, strong) id<UIHoverEffect> effect;
@property(nullable, nonatomic, strong) UIShape *shape;
@property(nonatomic, getter=isEnabled) BOOL enabled;
+ (instancetype)styleWithEffect:(id<UIHoverEffect>)effect shape:(nullable UIShape *)shape NS_SWIFT_NAME(init(effect:shape:));
+ (instancetype)styleWithShape:(nullable UIShape *)shape NS_SWIFT_NAME(init(shape:));
+ (instancetype)automaticStyle NS_SWIFT_NAME(automatic());
@end
@interface UIView (UIHoverStyle)
@property(nullable, nonatomic, copy) UIHoverStyle *hoverStyle;
@end
NS_ASSUME_NONNULL_END
