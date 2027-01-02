#pragma once
#import <UIKit/UIControl.h>
#import <UIKit/UIContextMenuInteraction.h>
#import <UIKit/UIKey.h>
NS_ASSUME_NONNULL_BEGIN
// What a view does under a trackpad's pointer. An iPhone has none, so apps can set all of this up but nothing calls it.
@class UIPointerInteraction, UIPointerRegion, UIPointerStyle, UIPointerShape, UIPointerEffect, UIPointerAccessory, UIBezierPath;
typedef NS_OPTIONS(NSUInteger, UIAxis) { UIAxisNeither = 0, UIAxisHorizontal = 1 << 0, UIAxisVertical = 1 << 1, UIAxisBoth = 3 };
typedef NS_ENUM(NSInteger, UIPointerEffectTintMode) { UIPointerEffectTintModeNone, UIPointerEffectTintModeOverlay, UIPointerEffectTintModeUnderlay };

@interface UIPointerRegionRequest : NSObject
@property(nonatomic, readonly) CGPoint location;
@property(nonatomic, readonly) UIKeyModifierFlags modifiers;
@end
@protocol UIPointerInteractionAnimating <NSObject>
- (void)addAnimations:(void (^)(void))animations;
- (void)addCompletion:(void (^)(BOOL finished))completion;
@end
@protocol UIPointerInteractionDelegate <NSObject>
@optional
- (nullable UIPointerRegion *)pointerInteraction:(UIPointerInteraction *)interaction regionForRequest:(UIPointerRegionRequest *)request defaultRegion:(UIPointerRegion *)defaultRegion;
- (nullable UIPointerStyle *)pointerInteraction:(UIPointerInteraction *)interaction styleForRegion:(UIPointerRegion *)region;
- (void)pointerInteraction:(UIPointerInteraction *)interaction willEnterRegion:(UIPointerRegion *)region animator:(id<UIPointerInteractionAnimating>)animator;
- (void)pointerInteraction:(UIPointerInteraction *)interaction willExitRegion:(UIPointerRegion *)region animator:(id<UIPointerInteractionAnimating>)animator NS_SWIFT_NAME(pointerInteraction(_:willExit:animator:));
@end
@interface UIPointerInteraction : NSObject <UIInteraction>
- (instancetype)initWithDelegate:(nullable id<UIPointerInteractionDelegate>)delegate NS_DESIGNATED_INITIALIZER;
- (instancetype)init;
@property(nullable, nonatomic, weak, readonly) id<UIPointerInteractionDelegate> delegate;
@property(nonatomic, getter=isEnabled) BOOL enabled;
- (void)invalidate;
@end
@interface UIPointerRegion : NSObject <NSCopying>
/// In Swift anything that can be a key is an identifier: see MoreNames.swift.
+ (instancetype)regionWithRect:(CGRect)rect identifier:(nullable id)identifier NS_SWIFT_NAME(init(simRect:identifier:));
@property(nonatomic, readonly) CGRect rect;
@property(nullable, nonatomic, readonly) id identifier NS_SWIFT_NAME(simIdentifier);
@property(nonatomic) UIAxis latchingAxes;
@end
@interface UIPointerEffect : NSObject <NSCopying>
+ (instancetype)effectWithPreview:(UITargetedPreview *)preview;
@property(nonatomic, readonly, copy) UITargetedPreview *preview;
@end
@interface UIPointerHighlightEffect : UIPointerEffect
@end
@interface UIPointerLiftEffect : UIPointerEffect
@end
@interface UIPointerHoverEffect : UIPointerEffect
@property(nonatomic) UIPointerEffectTintMode preferredTintMode;
@property(nonatomic) BOOL prefersShadow, prefersScaledContent;
@end
@interface UIPointerShape : NSObject <NSCopying>
+ (instancetype)shapeWithPath:(UIBezierPath *)path;
+ (instancetype)shapeWithRoundedRect:(CGRect)rect;
+ (instancetype)shapeWithRoundedRect:(CGRect)rect cornerRadius:(CGFloat)cornerRadius;
+ (instancetype)beamWithPreferredLength:(CGFloat)length axis:(UIAxis)axis;
@end
@interface UIPointerStyle : NSObject <NSCopying>
+ (instancetype)styleWithEffect:(UIPointerEffect *)effect shape:(nullable UIPointerShape *)shape;
+ (instancetype)styleWithShape:(UIPointerShape *)shape constrainedAxes:(UIAxis)axes;
+ (instancetype)hiddenPointerStyle;
+ (instancetype)systemPointerStyle;
@property(nonatomic, copy) NSArray<UIPointerAccessory *> *accessories;
@end
/// Where an accessory sits around the pointer: how far out, and at which angle, clockwise from the top.
typedef struct UIPointerAccessoryPosition { CGFloat offset, angle; } UIPointerAccessoryPosition;
static inline UIPointerAccessoryPosition UIPointerAccessoryPositionMake(CGFloat offset, CGFloat angle) { return (UIPointerAccessoryPosition){offset, angle}; }
UIKIT_EXTERN const UIPointerAccessoryPosition UIPointerAccessoryPositionTop, UIPointerAccessoryPositionTopRight, UIPointerAccessoryPositionRight, UIPointerAccessoryPositionBottomRight,
    UIPointerAccessoryPositionBottom, UIPointerAccessoryPositionBottomLeft, UIPointerAccessoryPositionLeft, UIPointerAccessoryPositionTopLeft;
@interface UIPointerAccessory : NSObject <NSCopying>
+ (instancetype)accessoryWithShape:(UIPointerShape *)shape position:(UIPointerAccessoryPosition)position NS_SWIFT_NAME(init(_:position:));
+ (instancetype)arrowAccessoryWithPosition:(UIPointerAccessoryPosition)position NS_SWIFT_NAME(arrow(_:));
@property(nonatomic, readonly, copy) UIPointerShape *shape;
@property(nonatomic, readonly) UIPointerAccessoryPosition position;
@property(nonatomic) BOOL orientationMatchesAngle;
@end

#pragma mark Tool tips
/// Short help that appears while the pointer rests on a view. Kept, but never shown.
@interface UIToolTipConfiguration : NSObject
+ (instancetype)configurationWithToolTip:(NSString *)toolTip;
+ (instancetype)configurationWithToolTip:(NSString *)toolTip inRect:(CGRect)sourceRect;
@property(nonatomic, readonly, copy) NSString *toolTip;
@property(nonatomic, readonly) CGRect sourceRect;
@end
@class UIToolTipInteraction;
@protocol UIToolTipInteractionDelegate <NSObject>
@optional
- (nullable UIToolTipConfiguration *)toolTipInteraction:(UIToolTipInteraction *)interaction configurationAtPoint:(CGPoint)point;
@end
@interface UIToolTipInteraction : NSObject <UIInteraction>
- (instancetype)init;
- (instancetype)initWithDefaultToolTip:(NSString *)defaultToolTip;
@property(nullable, nonatomic, weak) id<UIToolTipInteractionDelegate> delegate;
@property(nonatomic, getter=isEnabled) BOOL enabled;
@property(nullable, nonatomic, copy) NSString *defaultToolTip;
@end
@interface UIControl (UIToolTip)
@property(nullable, nonatomic, copy) NSString *toolTip;
@property(nullable, nonatomic, readonly, strong) UIToolTipInteraction *toolTipInteraction;
@end
NS_ASSUME_NONNULL_END
