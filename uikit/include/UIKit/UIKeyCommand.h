#pragma once
// UICommand and UIKeyCommand: menu elements that send an action up the responder chain, the second also from a keyboard.
#import <UIKit/UIMenu.h>
#import <UIKit/UIResponder.h>
NS_ASSUME_NONNULL_BEGIN
typedef NS_OPTIONS(NSInteger, UIKeyModifierFlags) {
  UIKeyModifierAlphaShift = 1 << 16, UIKeyModifierShift = 1 << 17, UIKeyModifierControl = 1 << 18,
  UIKeyModifierAlternate = 1 << 19, UIKeyModifierCommand = 1 << 20, UIKeyModifierNumericPad = 1 << 21,
};
/// What a command does instead while more keys are held. Kept: only the command itself runs.
@interface UICommandAlternate : NSObject <NSCopying>
+ (instancetype)alternateWithTitle:(NSString *)title action:(SEL)action modifierFlags:(UIKeyModifierFlags)modifierFlags;
@property(nonatomic, readonly) NSString *title;
@property(nonatomic, readonly) SEL action;
@property(nonatomic, readonly) UIKeyModifierFlags modifierFlags;
@end
@interface UICommand : UIMenuElement <UIMenuLeaf>
+ (instancetype)commandWithTitle:(NSString *)title image:(nullable UIImage *)image action:(SEL)action propertyList:(nullable id)propertyList;
@property(nonatomic, copy) NSString *title;
@property(nullable, nonatomic, copy) UIImage *image;
@property(nullable, nonatomic, copy) NSString *discoverabilityTitle;
@property(nonatomic, readonly) SEL action;
@property(nullable, nonatomic, readonly) id propertyList;
@property(nonatomic) UIMenuElementAttributes attributes;
@property(nonatomic) UIMenuElementState state;
@property(nonatomic, readonly, copy) NSArray<UICommandAlternate *> *alternates;
- (void)simSetAlternates:(NSArray<UICommandAlternate *> *)alternates;
/// Sends the action to `target`, or up the responder chain without one.
- (void)performWithSender:(nullable id)sender target:(nullable id)target NS_SWIFT_NAME(performWithSender(_:target:));
@end
/// Runs when its key is pressed. While text is edited, only keys with a modifier run commands.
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
UIKIT_EXTERN NSString *const UIKeyInputF1, *const UIKeyInputF2, *const UIKeyInputF3, *const UIKeyInputF4, *const UIKeyInputF5, *const UIKeyInputF6, *const UIKeyInputF7, *const UIKeyInputF8, *const UIKeyInputF9, *const UIKeyInputF10, *const UIKeyInputF11, *const UIKeyInputF12;
NS_ASSUME_NONNULL_END
