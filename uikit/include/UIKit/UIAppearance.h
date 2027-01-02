#pragma once
#import <UIKit/UIView.h>
#import <UIKit/UIBarItem.h>
#import <UIKit/UIViewController.h>
NS_ASSUME_NONNULL_BEGIN
@protocol UIAppearanceContainer <NSObject>
@end
/// Setters sent to the proxy are sent to every view of the class when it joins a window.
@protocol UIAppearance <NSObject>
+ (instancetype)appearance;
+ (instancetype)appearanceWhenContainedInInstancesOfClasses:(NSArray<Class<UIAppearanceContainer>> *)containerTypes NS_SWIFT_NAME(appearance(whenContainedInInstancesOf:));
@end
@interface UIView (UIAppearance) <UIAppearance, UIAppearanceContainer>
/// How often apps have set something on a proxy. SwiftUI reads it, because its bars and controls take the same colours.
@property(class, nonatomic, readonly) NSInteger simAppearanceChanges;
@end
@interface UIViewController (UIAppearance) <UIAppearanceContainer>
@end
@interface UIBarItem (UIAppearance) <UIAppearance>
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
NS_ASSUME_NONNULL_END
