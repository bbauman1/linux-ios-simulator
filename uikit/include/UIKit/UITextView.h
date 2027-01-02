#pragma once
#import <UIKit/UIScrollView.h>
#import <UIKit/UIFont.h>
#import <UIKit/UITextInput.h>
#import <UIKit/NSTextStorage.h>
NS_ASSUME_NONNULL_BEGIN
@class UITextView, NSTextLayoutManager;
typedef NS_ENUM(NSInteger, UITextItemInteraction) { UITextItemInteractionInvokeDefaultAction, UITextItemInteractionPresentActions, UITextItemInteractionPreview };
/// Links in the text itself work; nothing is detected in plain text.
typedef NS_OPTIONS(NSUInteger, UIDataDetectorTypes) {
  UIDataDetectorTypeNone = 0, UIDataDetectorTypePhoneNumber = 1 << 0, UIDataDetectorTypeLink = 1 << 1, UIDataDetectorTypeAddress = 1 << 2,
  UIDataDetectorTypeCalendarEvent = 1 << 3,
  /// Kept, but not looked for.
  UIDataDetectorTypeShipmentTrackingNumber = 1 << 4, UIDataDetectorTypeFlightNumber = 1 << 5, UIDataDetectorTypeLookupSuggestion = 1 << 6, UIDataDetectorTypeMoney = 1 << 7, UIDataDetectorTypePhysicalValue = 1 << 8, UIDataDetectorTypeAll = NSUIntegerMax,
};
@class UIMenu, UIMenuElement;
@class UITextItem, UITextItemMenuConfiguration, UIAction;
@protocol UIContextMenuInteractionAnimating, UIEditMenuInteractionAnimating;
@protocol UITextViewDelegate <NSObject, UIScrollViewDelegate>
@optional
- (BOOL)textViewShouldBeginEditing:(UITextView *)textView;
- (BOOL)textViewShouldEndEditing:(UITextView *)textView;
- (void)textViewDidBeginEditing:(UITextView *)textView;
- (void)textViewDidEndEditing:(UITextView *)textView;
- (BOOL)textView:(UITextView *)textView shouldChangeTextInRange:(NSRange)range replacementText:(NSString *)text;
/// On iOS 26 and later these two are asked in place of the ones for a single range. The values are ranges.
- (BOOL)textView:(UITextView *)textView shouldChangeTextInRanges:(NSArray<NSValue *> *)ranges replacementText:(NSString *)text;
- (nullable UIMenu *)textView:(UITextView *)textView editMenuForTextInRanges:(NSArray<NSValue *> *)ranges suggestedActions:(NSArray<UIMenuElement *> *)suggestedActions;
- (void)textView:(UITextView *)textView willPresentEditMenuWithAnimator:(id<UIEditMenuInteractionAnimating>)animator NS_SWIFT_NAME(textView(_:willPresentEditMenuWith:));
- (void)textView:(UITextView *)textView willDismissEditMenuWithAnimator:(id<UIEditMenuInteractionAnimating>)animator NS_SWIFT_NAME(textView(_:willDismissEditMenuWith:));
- (void)textViewDidChange:(UITextView *)textView;
- (void)textViewDidChangeSelection:(UITextView *)textView;
- (nullable UIMenu *)textView:(UITextView *)textView editMenuForTextInRange:(NSRange)range suggestedActions:(NSArray<UIMenuElement *> *)suggestedActions;
/// What a tap does; nil for nothing. These replace the two methods below.
- (nullable UIAction *)textView:(UITextView *)textView primaryActionForTextItem:(UITextItem *)textItem defaultAction:(UIAction *)defaultAction;
/// The menu of an item that is held; nil for none.
- (nullable UITextItemMenuConfiguration *)textView:(UITextView *)textView menuConfigurationForTextItem:(UITextItem *)textItem defaultMenu:(UIMenu *)defaultMenu;
- (void)textView:(UITextView *)textView textItemMenuWillDisplayForTextItem:(UITextItem *)textItem animator:(id<UIContextMenuInteractionAnimating>)animator;
- (void)textView:(UITextView *)textView textItemMenuWillEndForTextItem:(UITextItem *)textItem animator:(id<UIContextMenuInteractionAnimating>)animator;
- (BOOL)textView:(UITextView *)textView shouldInteractWithURL:(NSURL *)URL inRange:(NSRange)characterRange interaction:(UITextItemInteraction)interaction;
- (BOOL)textView:(UITextView *)textView shouldInteractWithTextAttachment:(NSTextAttachment *)textAttachment inRange:(NSRange)characterRange interaction:(UITextItemInteraction)interaction;
/// The same from before iOS 10, asked where the two above are missing.
- (BOOL)textView:(UITextView *)textView shouldInteractWithURL:(NSURL *)URL inRange:(NSRange)characterRange;
- (BOOL)textView:(UITextView *)textView shouldInteractWithTextAttachment:(NSTextAttachment *)textAttachment inRange:(NSRange)characterRange;
@end
@interface UITextView : UIScrollView <UITextInput, UIContentSizeCategoryAdjusting>
- (instancetype)initWithFrame:(CGRect)frame textContainer:(nullable NSTextContainer *)textContainer NS_DESIGNATED_INITIALIZER;
#ifdef __swift__
- (instancetype)initWithFrame:(CGRect)frame;  // a convenience here, so that a subclass writes its own without `override`
#endif
- (nullable instancetype)initWithCoder:(NSCoder *)coder NS_DESIGNATED_INITIALIZER;
+ (instancetype)textViewUsingTextLayoutManager:(BOOL)usingTextLayoutManager;
@property(nullable, nonatomic, weak) id<UITextViewDelegate> delegate;
/// The selection and whether the text is being edited, to be set again later. The text itself is not part of it.
@property(nonatomic, copy) id interactionState;
/// Always one range here; of several, the first is selected.
@property(nonatomic, copy) NSArray<NSValue *> *selectedRanges NS_SWIFT_NAME(_selectedRanges);
@property(null_resettable, nonatomic, copy) NSString *text;
@property(null_resettable, nonatomic, copy) NSAttributedString *attributedText;
@property(nullable, nonatomic, strong) UIFont *font;
@property(nullable, nonatomic, strong) UIColor *textColor;
@property(nonatomic) NSTextAlignment textAlignment;
@property(nonatomic) NSRange selectedRange;
@property(nonatomic, getter=isEditable) BOOL editable;
@property(nonatomic, getter=isSelectable) BOOL selectable;
@property(nonatomic) UIDataDetectorTypes dataDetectorTypes;
@property(nonatomic) BOOL allowsEditingTextAttributes, clearsOnInsertion, adjustsFontForContentSizeCategory;
@property(nonatomic, copy) NSDictionary<NSAttributedStringKey, id> *typingAttributes;
@property(null_resettable, nonatomic, copy) NSDictionary<NSAttributedStringKey, id> *linkTextAttributes;
@property(nonatomic, readonly) NSTextContainer *textContainer;
@property(nonatomic) UIEdgeInsets textContainerInset;
@property(nonatomic, readonly) NSLayoutManager *layoutManager;
/// Always nil: text views use layoutManager here, as they do on iOS once an app has asked for that.
@property(nullable, nonatomic, readonly) NSTextLayoutManager *textLayoutManager;
@property(nonatomic, readonly, strong) NSTextStorage *textStorage;
@property(nullable, nonatomic, strong) UIView *inputView, *inputAccessoryView;
@property(nonatomic) UITextAutocapitalizationType autocapitalizationType;
@property(nonatomic) UITextAutocorrectionType autocorrectionType;
@property(nonatomic) UITextSpellCheckingType spellCheckingType;
@property(nonatomic) UITextInlinePredictionType inlinePredictionType;
/// Kept: no keyboard here makes such pictures.
@property(nonatomic) BOOL supportsAdaptiveImageGlyph;
@property(nonatomic) UITextMathExpressionCompletionType mathExpressionCompletionType;
@property(nonatomic) UIWritingToolsBehavior writingToolsBehavior;
/// Always NO: there are no writing tools here.
@property(nonatomic, readonly, getter=isWritingToolsActive) BOOL writingToolsActive;
@property(nonatomic) UIWritingToolsResultOptions allowedWritingToolsResultOptions;
/// Dictation: what stands in the text until the words are known. There is no dictation here, so only the app itself asks for one.
@property(nonatomic, readonly) id insertDictationResultPlaceholder;
- (void)removeDictationResultPlaceholder:(id)placeholder willInsertResult:(BOOL)willInsertResult;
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
- (void)scrollRangeToVisible:(NSRange)range;
@end
UIKIT_EXTERN NSNotificationName const UITextViewTextDidBeginEditingNotification;
UIKIT_EXTERN NSNotificationName const UITextViewTextDidChangeNotification;
UIKIT_EXTERN NSNotificationName const UITextViewTextDidEndEditingNotification;
NS_ASSUME_NONNULL_END
