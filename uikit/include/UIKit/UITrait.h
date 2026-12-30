#pragma once
#import <UIKit/UIView.h>
#import <UIKit/UIViewController.h>
NS_ASSUME_NONNULL_BEGIN
/// Names one trait, for registering for its changes.
@protocol UITraitDefinition <NSObject>
@end
typedef Class<UITraitDefinition> UITrait;
@interface UITraitUserInterfaceStyle : NSObject <UITraitDefinition>
@end
@interface UITraitUserInterfaceLevel : NSObject <UITraitDefinition>
@end
@interface UITraitPreferredContentSizeCategory : NSObject <UITraitDefinition>
@end
@interface UITraitHorizontalSizeClass : NSObject <UITraitDefinition>
@end
@interface UITraitVerticalSizeClass : NSObject <UITraitDefinition>
@end
@interface UITraitLayoutDirection : NSObject <UITraitDefinition>
@end
@interface UITraitDisplayScale : NSObject <UITraitDefinition>
@end
@interface UITraitLegibilityWeight : NSObject <UITraitDefinition>
@end
@interface UITraitAccessibilityContrast : NSObject <UITraitDefinition>
@end
@protocol UITraitChangeRegistration <NSObject, NSCopying>
@end
typedef void (^UITraitChangeHandler)(__kindof id<UITraitEnvironment> traitEnvironment, UITraitCollection *previousCollection);
@protocol UITraitChangeObservable <NSObject>
/// The handler must not keep the view or controller alive; it is passed in.
- (id<UITraitChangeRegistration>)registerForTraitChanges:(NSArray<UITrait> *)traits withHandler:(UITraitChangeHandler)handler;
- (id<UITraitChangeRegistration>)registerForTraitChanges:(NSArray<UITrait> *)traits withTarget:(id)target action:(SEL)action;
- (id<UITraitChangeRegistration>)registerForTraitChanges:(NSArray<UITrait> *)traits withAction:(SEL)action;
- (void)unregisterForTraitChanges:(id<UITraitChangeRegistration>)registration;
@end
@interface UIView (UITraitChangeObservable) <UITraitChangeObservable>
@end
@interface UIViewController (UITraitChangeObservable) <UITraitChangeObservable>
@end
/// The same with the names of UITraitCollection's properties, for the Swift side. No target means the receiver.
@interface UIView (SIMTraitKeys)
- (id<UITraitChangeRegistration>)simRegisterForTraitKeys:(NSArray<NSString *> *)keys handler:(void (^)(UIView *environment, UITraitCollection *previous))handler;
- (id<UITraitChangeRegistration>)simRegisterForTraitKeys:(NSArray<NSString *> *)keys target:(nullable id)target action:(SEL)action;
- (void)simUnregisterTraits:(id<UITraitChangeRegistration>)registration;
@end
@interface UIViewController (SIMTraitKeys)
- (id<UITraitChangeRegistration>)simRegisterForTraitKeys:(NSArray<NSString *> *)keys handler:(void (^)(UIViewController *environment, UITraitCollection *previous))handler;
- (id<UITraitChangeRegistration>)simRegisterForTraitKeys:(NSArray<NSString *> *)keys target:(nullable id)target action:(SEL)action;
- (void)simUnregisterTraits:(id<UITraitChangeRegistration>)registration;
@end
NS_ASSUME_NONNULL_END
