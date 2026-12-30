#pragma once
// UICommand and UIKeyCommand: menu elements that send an action up the responder chain, the second also from a keyboard.
#import <UIKit/UIMenu.h>
#import <UIKit/UIResponder.h>
NS_ASSUME_NONNULL_BEGIN
typedef NS_OPTIONS(NSInteger, UIKeyModifierFlags) {
  UIKeyModifierAlphaShift = 1 << 16, UIKeyModifierShift = 1 << 17, UIKeyModifierControl = 1 << 18,
  UIKeyModifierAlternate = 1 << 19, UIKeyModifierCommand = 1 << 20, UIKeyModifierNumericPad = 1 << 21,
};
@interface UICommand : UIMenuElement
+ (instancetype)commandWithTitle:(NSString *)title image:(nullable UIImage *)image action:(SEL)action propertyList:(nullable id)propertyList;
@property(nonatomic, copy) NSString *title;
@property(nullable, nonatomic, copy) UIImage *image;
@property(nullable, nonatomic, copy) NSString *discoverabilityTitle;
@property(nonatomic, readonly) SEL action;
@property(nullable, nonatomic, readonly) id propertyList;
@property(nonatomic) UIMenuElementAttributes attributes;
@property(nonatomic) UIMenuElementState state;
@end
/// Runs when its key is pressed and no text input takes the key. Modifier keys don't reach the simulator yet, so
/// only commands without modifiers run that way.
@interface UIKeyCommand : UICommand
+ (instancetype)keyCommandWithInput:(NSString *)input modifierFlags:(UIKeyModifierFlags)modifierFlags action:(SEL)action;
+ (instancetype)keyCommandWithInput:(NSString *)input modifierFlags:(UIKeyModifierFlags)modifierFlags action:(SEL)action discoverabilityTitle:(NSString *)discoverabilityTitle;
+ (instancetype)commandWithTitle:(NSString *)title image:(nullable UIImage *)image action:(SEL)action input:(NSString *)input modifierFlags:(UIKeyModifierFlags)modifierFlags propertyList:(nullable id)propertyList;
@property(nullable, nonatomic, readonly) NSString *input;
@property(nonatomic, readonly) UIKeyModifierFlags modifierFlags;
@property(nonatomic) BOOL wantsPriorityOverSystemBehavior, allowsAutomaticLocalization, allowsAutomaticMirroring;
@end
UIKIT_EXTERN NSString *const UIKeyInputUpArrow, *const UIKeyInputDownArrow, *const UIKeyInputLeftArrow, *const UIKeyInputRightArrow;
UIKIT_EXTERN NSString *const UIKeyInputEscape, *const UIKeyInputPageUp, *const UIKeyInputPageDown, *const UIKeyInputHome, *const UIKeyInputEnd, *const UIKeyInputDelete;
NS_ASSUME_NONNULL_END
