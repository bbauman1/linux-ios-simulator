#pragma once
#import <UIKit/UIView.h>
#import <UIKit/UINavigationController.h>
NS_ASSUME_NONNULL_BEGIN
typedef NS_ENUM(NSInteger, UIInputViewStyle) { UIInputViewStyleDefault, UIInputViewStyleKeyboard };
/// Sits in place of the keyboard, or on it, in the keyboard's colour.
@interface UIInputView : UIView
- (instancetype)initWithFrame:(CGRect)frame inputViewStyle:(UIInputViewStyle)style;
@property(nonatomic, readonly) UIInputViewStyle inputViewStyle;
@property(nonatomic) BOOL allowsSelfSizing;
@end
/// The shortcuts beside an iPad keyboard's suggestions. Kept, but never shown on a phone.
@interface UITextInputAssistantItem : NSObject
@property(nonatomic) BOOL allowsHidingShortcuts;
@property(nonatomic, copy) NSArray<UIBarButtonItemGroup *> *leadingBarButtonGroups, *trailingBarButtonGroups;
@end
@interface UIResponder (UIResponderInputViewAdditions)
@property(nonatomic, readonly) UITextInputAssistantItem *inputAssistantItem;
@end
NS_ASSUME_NONNULL_END
