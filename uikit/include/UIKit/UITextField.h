#pragma once
#import <UIKit/UIControl.h>
#import <UIKit/UIFont.h>
#import <UIKit/UITextInput.h>
NS_ASSUME_NONNULL_BEGIN
@class UITextField;
typedef NS_ENUM(NSInteger, UITextBorderStyle) { UITextBorderStyleNone, UITextBorderStyleLine, UITextBorderStyleBezel, UITextBorderStyleRoundedRect };
typedef NS_ENUM(NSInteger, UITextFieldViewMode) { UITextFieldViewModeNever, UITextFieldViewModeWhileEditing, UITextFieldViewModeUnlessEditing, UITextFieldViewModeAlways };
typedef NS_ENUM(NSInteger, UITextFieldDidEndEditingReason) { UITextFieldDidEndEditingReasonCommitted };
@class UIMenu, UIMenuElement;
@protocol UIEditMenuInteractionAnimating;
@protocol UITextFieldDelegate <NSObject>
@optional
- (BOOL)textFieldShouldBeginEditing:(UITextField *)textField;
- (void)textFieldDidBeginEditing:(UITextField *)textField;
- (BOOL)textFieldShouldEndEditing:(UITextField *)textField;
- (void)textFieldDidEndEditing:(UITextField *)textField;
- (void)textFieldDidEndEditing:(UITextField *)textField reason:(UITextFieldDidEndEditingReason)reason;
- (BOOL)textField:(UITextField *)textField shouldChangeCharactersInRange:(NSRange)range replacementString:(NSString *)string;
/// On iOS 26 and later these two are asked in place of the ones for a single range. The values are ranges.
- (BOOL)textField:(UITextField *)textField shouldChangeCharactersInRanges:(NSArray<NSValue *> *)ranges replacementString:(NSString *)string;
- (nullable UIMenu *)textField:(UITextField *)textField editMenuForCharactersInRanges:(NSArray<NSValue *> *)ranges suggestedActions:(NSArray<UIMenuElement *> *)suggestedActions;
- (void)textField:(UITextField *)textField willPresentEditMenuWithAnimator:(id<UIEditMenuInteractionAnimating>)animator NS_SWIFT_NAME(textField(_:willPresentEditMenuWith:));
- (void)textField:(UITextField *)textField willDismissEditMenuWithAnimator:(id<UIEditMenuInteractionAnimating>)animator NS_SWIFT_NAME(textField(_:willDismissEditMenuWith:));
- (void)textFieldDidChangeSelection:(UITextField *)textField;
- (BOOL)textFieldShouldClear:(UITextField *)textField;
- (BOOL)textFieldShouldReturn:(UITextField *)textField;
- (nullable UIMenu *)textField:(UITextField *)textField editMenuForCharactersInRange:(NSRange)range suggestedActions:(NSArray<UIMenuElement *> *)suggestedActions;
@end
@interface UITextField : UIControl <UITextInput, UIContentSizeCategoryAdjusting>
@property(nullable, nonatomic, copy) NSString *text;
/// The selection and whether the text is being edited, to be set again later. The text itself is not part of it.
@property(nonatomic, copy) id interactionState;
@property(nullable, nonatomic, copy) NSAttributedString *attributedText;
@property(nullable, nonatomic, strong) UIColor *textColor;
@property(nullable, nonatomic, strong) UIFont *font;
@property(nonatomic) NSTextAlignment textAlignment;
@property(nonatomic) UITextBorderStyle borderStyle;
@property(nonatomic, copy) NSDictionary<NSAttributedStringKey, id> *defaultTextAttributes;
@property(nullable, nonatomic, copy) NSString *placeholder;
@property(nullable, nonatomic, copy) NSAttributedString *attributedPlaceholder;
@property(nonatomic) BOOL clearsOnBeginEditing, adjustsFontSizeToFitWidth, adjustsFontForContentSizeCategory;
@property(nonatomic) CGFloat minimumFontSize;
@property(nullable, nonatomic, weak) id<UITextFieldDelegate> delegate;
@property(nonatomic, readonly, getter=isEditing) BOOL editing;
/// Pictures behind the text, stretched as the image says. A field with a rounded border shows none.
@property(nullable, nonatomic, strong) UIImage *background, *disabledBackground;
/// The next text typed replaces everything, once.
@property(nonatomic) BOOL clearsOnInsertion;
/// Kept: the menu over a field offers no styles.
@property(nonatomic) BOOL allowsEditingTextAttributes;
@property(nonatomic) UITextFieldViewMode clearButtonMode, leftViewMode, rightViewMode;
@property(nullable, nonatomic, strong) UIView *leftView, *rightView;
@property(nullable, nonatomic, strong) UIView *inputView, *inputAccessoryView;
- (CGRect)borderRectForBounds:(CGRect)bounds;
- (CGRect)textRectForBounds:(CGRect)bounds;
- (CGRect)placeholderRectForBounds:(CGRect)bounds;
- (void)drawTextInRect:(CGRect)rect;
- (void)drawPlaceholderInRect:(CGRect)rect;
- (CGRect)editingRectForBounds:(CGRect)bounds;
- (CGRect)clearButtonRectForBounds:(CGRect)bounds;
- (CGRect)leftViewRectForBounds:(CGRect)bounds;
- (CGRect)rightViewRectForBounds:(CGRect)bounds;
@property(nonatomic) UITextAutocapitalizationType autocapitalizationType;
@property(nonatomic) UITextAutocorrectionType autocorrectionType;
@property(nonatomic) UITextSpellCheckingType spellCheckingType;
@property(nonatomic) UITextInlinePredictionType inlinePredictionType;
/// For the text that is typed next, while editing. Nil at other times.
@property(nullable, nonatomic, copy) NSDictionary<NSAttributedStringKey, id> *typingAttributes;
/// Kept: no keyboard here makes such pictures.
@property(nonatomic) BOOL supportsAdaptiveImageGlyph;
@property(nonatomic) UITextMathExpressionCompletionType mathExpressionCompletionType;
@property(nonatomic) UIWritingToolsBehavior writingToolsBehavior;
@property(nonatomic) UITextSmartQuotesType smartQuotesType;
@property(nonatomic) UITextSmartDashesType smartDashesType;
@property(nonatomic) UITextSmartInsertDeleteType smartInsertDeleteType;
@property(nonatomic) UIKeyboardType keyboardType;
@property(nonatomic) UIKeyboardAppearance keyboardAppearance;
@property(nonatomic) UIReturnKeyType returnKeyType;
@property(nonatomic) BOOL enablesReturnKeyAutomatically;
@property(nonatomic, getter=isSecureTextEntry) BOOL secureTextEntry;
@property(null_unspecified, nonatomic, copy) UITextContentType textContentType;
@property(nullable, nonatomic, copy) UITextInputPasswordRules *passwordRules;
@end
UIKIT_EXTERN NSNotificationName const UITextFieldTextDidBeginEditingNotification;
UIKIT_EXTERN NSNotificationName const UITextFieldTextDidEndEditingNotification;
UIKIT_EXTERN NSNotificationName const UITextFieldTextDidChangeNotification;
NS_ASSUME_NONNULL_END
