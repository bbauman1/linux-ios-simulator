#pragma once
#import <UIKit/UIResponder.h>
NS_ASSUME_NONNULL_BEGIN
/// The keyboard's language. There is one, in the app's own language.
@interface UITextInputMode : NSObject
@property(nullable, nonatomic, readonly, strong) NSString *primaryLanguage;
@property(class, nonatomic, readonly) NSArray<UITextInputMode *> *activeInputModes;
+ (nullable UITextInputMode *)currentInputMode;
@end
UIKIT_EXTERN NSNotificationName const UITextInputCurrentInputModeDidChangeNotification;
@interface UIResponder (UITextInputMode)
@property(nullable, nonatomic, readonly, strong) UITextInputMode *textInputMode;
/// Under this name the system remembers the keyboard language of a chat, say. Here it stays as it is.
@property(nullable, nonatomic, readonly, strong) NSString *textInputContextIdentifier;
+ (void)clearTextInputContextIdentifier:(NSString *)identifier;
@end
NS_ASSUME_NONNULL_END
