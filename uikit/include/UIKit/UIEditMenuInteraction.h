#pragma once
#import <UIKit/UIMenu.h>
#import <UIKit/UIView.h>
NS_ASSUME_NONNULL_BEGIN
@class UIEditMenuInteraction;
typedef NS_ENUM(NSInteger, UIEditMenuArrowDirection) { UIEditMenuArrowDirectionAutomatic, UIEditMenuArrowDirectionUp, UIEditMenuArrowDirectionDown, UIEditMenuArrowDirectionLeft, UIEditMenuArrowDirectionRight };
@interface UIEditMenuConfiguration : NSObject
+ (instancetype)configurationWithIdentifier:(nullable id<NSCopying>)identifier sourcePoint:(CGPoint)sourcePoint;
@property(nonatomic, readonly) id<NSCopying> identifier;
@property(nonatomic, readonly) CGPoint sourcePoint;
/// The menu is always above or below what it is about; left and right count as automatic.
@property(nonatomic) UIEditMenuArrowDirection preferredArrowDirection;
@end
/// What else happens as the bubble comes or goes.
@protocol UIEditMenuInteractionAnimating <NSObject>
- (void)addAnimations:(void (^)(void))animations;
- (void)addCompletion:(void (^)(void))completion;
@end
@protocol UIEditMenuInteractionDelegate <NSObject>
@optional
- (void)editMenuInteraction:(UIEditMenuInteraction *)interaction willPresentMenuForConfiguration:(UIEditMenuConfiguration *)configuration animator:(id<UIEditMenuInteractionAnimating>)animator;
- (void)editMenuInteraction:(UIEditMenuInteraction *)interaction willDismissMenuForConfiguration:(UIEditMenuConfiguration *)configuration animator:(id<UIEditMenuInteractionAnimating>)animator;
- (nullable UIMenu *)editMenuInteraction:(UIEditMenuInteraction *)interaction menuForConfiguration:(UIEditMenuConfiguration *)configuration suggestedActions:(NSArray<UIMenuElement *> *)suggestedActions;
- (CGRect)editMenuInteraction:(UIEditMenuInteraction *)interaction targetRectForConfiguration:(UIEditMenuConfiguration *)configuration;
@end
/// The bubble with Cut, Copy and Paste, for any view.
@interface UIEditMenuInteraction : NSObject <UIInteraction>
- (instancetype)initWithDelegate:(nullable id<UIEditMenuInteractionDelegate>)delegate;
@property(nullable, nonatomic, readonly, weak) id<UIEditMenuInteractionDelegate> delegate;
- (void)presentEditMenuWithConfiguration:(UIEditMenuConfiguration *)configuration;
- (void)dismissMenu;
- (void)reloadVisibleMenu;
- (void)updateVisibleMenuPositionAnimated:(BOOL)animated;
- (CGPoint)locationInView:(nullable UIView *)view;
@end
NS_ASSUME_NONNULL_END
