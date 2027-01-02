#pragma once
#import <UIKit/UIView.h>
#import <UIKit/UIViewController.h>
NS_ASSUME_NONNULL_BEGIN
/// Names one trait, for registering for its changes.
@protocol UITraitDefinition <NSObject>
@end
typedef Class<UITraitDefinition> UITrait;
/// Traits of the app's own.
@protocol UICGFloatTraitDefinition <UITraitDefinition>
@property(class, nonatomic, readonly) CGFloat defaultValue;
@end
@protocol UINSIntegerTraitDefinition <UITraitDefinition>
@property(class, nonatomic, readonly) NSInteger defaultValue;
@end
@protocol UIObjectTraitDefinition <UITraitDefinition>
@property(class, nonatomic, readonly, nullable) id defaultValue;
@end
@protocol UIMutableTraits <NSObject>
@property(nonatomic) UIUserInterfaceStyle userInterfaceStyle;
@property(nonatomic) UIUserInterfaceLevel userInterfaceLevel;
@property(nonatomic) UIUserInterfaceIdiom userInterfaceIdiom;
@property(nonatomic) UIUserInterfaceSizeClass horizontalSizeClass, verticalSizeClass;
@property(nonatomic) CGFloat displayScale;
@property(nonatomic) UITraitEnvironmentLayoutDirection layoutDirection;
@property(nonatomic) UIAccessibilityContrast accessibilityContrast;
@property(nonatomic) UILegibilityWeight legibilityWeight;
@property(nonatomic, copy) UIContentSizeCategory preferredContentSizeCategory;
- (nullable id)objectForTrait:(Class<UIObjectTraitDefinition>)trait;
- (void)setObject:(nullable id)object forTrait:(Class<UIObjectTraitDefinition>)trait;
- (CGFloat)valueForCGFloatTrait:(Class<UICGFloatTraitDefinition>)trait;
- (void)setCGFloatValue:(CGFloat)value forTrait:(Class<UICGFloatTraitDefinition>)trait;
- (NSInteger)valueForNSIntegerTrait:(Class<UINSIntegerTraitDefinition>)trait;
- (void)setNSIntegerValue:(NSInteger)value forTrait:(Class<UINSIntegerTraitDefinition>)trait;
@end
@interface UITraitCollection (UITrait)
#ifndef __swift__  // Swift has its own, with its own trait types.
/// What an app registers for to hear that its colors, its pictures or the place of the vertical bar may have changed.
@property(class, nonatomic, readonly) NSArray<UITrait> *systemTraitsAffectingColorAppearance, *systemTraitsAffectingImageLookup, *systemTraitsAffectingVerticalBarEdge;
#endif
- (nullable id)objectForTrait:(Class<UIObjectTraitDefinition>)trait;
- (CGFloat)valueForCGFloatTrait:(Class<UICGFloatTraitDefinition>)trait;
- (NSInteger)valueForNSIntegerTrait:(Class<UINSIntegerTraitDefinition>)trait;
@end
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
@interface UIWindowScene (UITraitChangeObservable) <UITraitChangeObservable>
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
@interface UIWindowScene (SIMTraitKeys)
- (id<UITraitChangeRegistration>)simRegisterForTraitKeys:(NSArray<NSString *> *)keys handler:(void (^)(UIWindowScene *environment, UITraitCollection *previous))handler;
- (id<UITraitChangeRegistration>)simRegisterForTraitKeys:(NSArray<NSString *> *)keys target:(nullable id)target action:(SEL)action;
- (void)simUnregisterTraits:(id<UITraitChangeRegistration>)registration;
@end
NS_ASSUME_NONNULL_END
