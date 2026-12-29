#pragma once
#import <UIKit/UIView.h>
#import <UIKit/UIBarItem.h>
NS_ASSUME_NONNULL_BEGIN
@protocol UIAppearanceContainer <NSObject>
@end
/// Setters sent to the proxy are sent to every view of the class when it joins a window.
@protocol UIAppearance <NSObject>
+ (instancetype)appearance;
+ (instancetype)appearanceWhenContainedInInstancesOfClasses:(NSArray<Class<UIAppearanceContainer>> *)containerTypes;
@end
@interface UIView (UIAppearance) <UIAppearance, UIAppearanceContainer>
@end

/// Accepted and ignored: the simulated device doesn't tilt.
@interface UIMotionEffect : NSObject <NSCopying>
@end
typedef NS_ENUM(NSInteger, UIInterpolatingMotionEffectType) { UIInterpolatingMotionEffectTypeTiltAlongHorizontalAxis, UIInterpolatingMotionEffectTypeTiltAlongVerticalAxis };
@interface UIInterpolatingMotionEffect : UIMotionEffect
- (instancetype)initWithKeyPath:(NSString *)keyPath type:(UIInterpolatingMotionEffectType)type;
@property(readonly, nonatomic) NSString *keyPath;
@property(readonly, nonatomic) UIInterpolatingMotionEffectType type;
@property(nullable, strong, nonatomic) id minimumRelativeValue, maximumRelativeValue;
@end
@interface UIMotionEffectGroup : UIMotionEffect
@property(nullable, copy, nonatomic) NSArray<__kindof UIMotionEffect *> *motionEffects;
@end
@interface UIView (UIMotionEffects)
- (void)addMotionEffect:(UIMotionEffect *)effect;
- (void)removeMotionEffect:(UIMotionEffect *)effect;
@property(copy, nonatomic) NSArray<__kindof UIMotionEffect *> *motionEffects;
@end

typedef uint32_t UIAccessibilityNotifications NS_TYPED_ENUM;
UIKIT_EXTERN const UIAccessibilityNotifications UIAccessibilityScreenChangedNotification, UIAccessibilityLayoutChangedNotification,
    UIAccessibilityAnnouncementNotification, UIAccessibilityPageScrolledNotification;
typedef NSString *UIAccessibilityAssistiveTechnologyIdentifier NS_TYPED_ENUM;
UIKIT_EXTERN UIAccessibilityAssistiveTechnologyIdentifier const UIAccessibilityNotificationVoiceOverIdentifier, UIAccessibilityNotificationSwitchControlIdentifier;
/// No assistive technology runs here, so nobody is told and nothing has its focus.
UIKIT_EXTERN void UIAccessibilityPostNotification(UIAccessibilityNotifications notification, id _Nullable argument);
UIKIT_EXTERN id _Nullable UIAccessibilityFocusedElement(UIAccessibilityAssistiveTechnologyIdentifier _Nullable assistiveTechnologyIdentifier);
UIKIT_EXTERN BOOL UIAccessibilityIsVoiceOverRunning(void);
UIKIT_EXTERN BOOL UIAccessibilityIsReduceMotionEnabled(void);
UIKIT_EXTERN BOOL UIAccessibilityIsReduceTransparencyEnabled(void);
NS_ASSUME_NONNULL_END
