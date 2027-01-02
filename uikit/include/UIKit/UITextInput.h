#pragma once
#import <UIKit/UIKitDefines.h>
#import <UIKit/NSText.h>
NS_ASSUME_NONNULL_BEGIN
typedef NS_ENUM(NSInteger, UITextAutocapitalizationType) { UITextAutocapitalizationTypeNone, UITextAutocapitalizationTypeWords, UITextAutocapitalizationTypeSentences, UITextAutocapitalizationTypeAllCharacters };
typedef NS_ENUM(NSInteger, UITextAutocorrectionType) { UITextAutocorrectionTypeDefault, UITextAutocorrectionTypeNo, UITextAutocorrectionTypeYes };
typedef NS_ENUM(NSInteger, UITextSpellCheckingType) { UITextSpellCheckingTypeDefault, UITextSpellCheckingTypeNo, UITextSpellCheckingTypeYes };
typedef NS_ENUM(NSInteger, UITextSmartQuotesType) { UITextSmartQuotesTypeDefault, UITextSmartQuotesTypeNo, UITextSmartQuotesTypeYes };
typedef NS_ENUM(NSInteger, UITextSmartDashesType) { UITextSmartDashesTypeDefault, UITextSmartDashesTypeNo, UITextSmartDashesTypeYes };
typedef NS_ENUM(NSInteger, UITextSmartInsertDeleteType) { UITextSmartInsertDeleteTypeDefault, UITextSmartInsertDeleteTypeNo, UITextSmartInsertDeleteTypeYes };
typedef NS_ENUM(NSInteger, UITextStorageDirection) { UITextStorageDirectionForward, UITextStorageDirectionBackward };
typedef NS_ENUM(NSInteger, UITextLayoutDirection) { UITextLayoutDirectionRight = 2, UITextLayoutDirectionLeft, UITextLayoutDirectionUp, UITextLayoutDirectionDown };
/// A UITextStorageDirection or a UITextLayoutDirection.
typedef NSInteger UITextDirection NS_TYPED_EXTENSIBLE_ENUM;
typedef NS_ENUM(NSInteger, UITextGranularity) {
  UITextGranularityCharacter, UITextGranularityWord, UITextGranularitySentence, UITextGranularityParagraph, UITextGranularityLine, UITextGranularityDocument,
};
typedef NS_ENUM(NSInteger, UIKeyboardType) {
  UIKeyboardTypeDefault, UIKeyboardTypeASCIICapable, UIKeyboardTypeNumbersAndPunctuation, UIKeyboardTypeURL, UIKeyboardTypeNumberPad, UIKeyboardTypePhonePad,
  UIKeyboardTypeNamePhonePad, UIKeyboardTypeEmailAddress, UIKeyboardTypeDecimalPad, UIKeyboardTypeTwitter, UIKeyboardTypeWebSearch, UIKeyboardTypeASCIICapableNumberPad,
  UIKeyboardTypeAlphabet = UIKeyboardTypeASCIICapable,
};
typedef NS_ENUM(NSInteger, UIKeyboardAppearance) { UIKeyboardAppearanceDefault, UIKeyboardAppearanceDark, UIKeyboardAppearanceLight };
typedef NS_ENUM(NSInteger, UIReturnKeyType) {
  UIReturnKeyDefault, UIReturnKeyGo, UIReturnKeyGoogle, UIReturnKeyJoin, UIReturnKeyNext, UIReturnKeyRoute, UIReturnKeySearch, UIReturnKeySend,
  UIReturnKeyYahoo, UIReturnKeyDone, UIReturnKeyEmergencyCall, UIReturnKeyContinue,
};
typedef NS_ENUM(NSInteger, UITextInlinePredictionType) { UITextInlinePredictionTypeDefault, UITextInlinePredictionTypeNo, UITextInlinePredictionTypeYes };
typedef NS_ENUM(NSInteger, UITextMathExpressionCompletionType) { UITextMathExpressionCompletionTypeDefault, UITextMathExpressionCompletionTypeNo, UITextMathExpressionCompletionTypeYes };
typedef NS_ENUM(NSInteger, UITextAlternativeStyle) { UITextAlternativeStyleNone, UITextAlternativeStyleLowConfidence };
typedef NS_OPTIONS(NSUInteger, UIWritingToolsResultOptions) { UIWritingToolsResultDefault = 0, UIWritingToolsResultPlainText = 1 << 0, UIWritingToolsResultRichText = 1 << 1, UIWritingToolsResultList = 1 << 2, UIWritingToolsResultTable = 1 << 3 };
/// What a conversation is about, for suggested replies. Nothing suggests any here.
@interface UIConversationContext : NSObject
@property(nonatomic, copy) NSString *threadIdentifier;
@end
typedef NS_ENUM(NSInteger, UIWritingToolsBehavior) { UIWritingToolsBehaviorNone = -1, UIWritingToolsBehaviorDefault = 0, UIWritingToolsBehaviorComplete, UIWritingToolsBehaviorLimited };
typedef NSString *UITextContentType NS_TYPED_ENUM;
/// Kept for the app to read: there is nothing to fill in here.
UIKIT_EXTERN UITextContentType const
    UITextContentTypeName, UITextContentTypeNamePrefix, UITextContentTypeGivenName, UITextContentTypeMiddleName,
    UITextContentTypeFamilyName, UITextContentTypeNameSuffix, UITextContentTypeNickname, UITextContentTypeJobTitle,
    UITextContentTypeOrganizationName, UITextContentTypeLocation, UITextContentTypeFullStreetAddress, UITextContentTypeStreetAddressLine1,
    UITextContentTypeStreetAddressLine2, UITextContentTypeAddressCity, UITextContentTypeAddressState, UITextContentTypeAddressCityAndState,
    UITextContentTypeSublocality, UITextContentTypeCountryName, UITextContentTypePostalCode, UITextContentTypeTelephoneNumber,
    UITextContentTypeEmailAddress, UITextContentTypeURL, UITextContentTypeCreditCardNumber, UITextContentTypeCreditCardName,
    UITextContentTypeCreditCardGivenName, UITextContentTypeCreditCardMiddleName, UITextContentTypeCreditCardFamilyName, UITextContentTypeCreditCardSecurityCode,
    UITextContentTypeCreditCardExpiration, UITextContentTypeCreditCardExpirationMonth, UITextContentTypeCreditCardExpirationYear, UITextContentTypeCreditCardType,
    UITextContentTypeUsername, UITextContentTypePassword, UITextContentTypeNewPassword, UITextContentTypeOneTimeCode,
    UITextContentTypeDateTime, UITextContentTypeFlightNumber, UITextContentTypeShipmentTrackingNumber, UITextContentTypeBirthdate,
    UITextContentTypeBirthdateDay, UITextContentTypeBirthdateMonth, UITextContentTypeBirthdateYear, UITextContentTypeCellularEID,
    UITextContentTypeCellularIMEI;
@class UIResponder, UIView;
/// What a password has to have. Passwords are never suggested here.
@interface UITextInputPasswordRules : NSObject <NSCopying>
+ (instancetype)passwordRulesWithDescriptor:(NSString *)passwordRulesDescriptor;
@property(nonatomic, readonly) NSString *passwordRulesDescriptor;
@end
@class UIMenu, UIMenuElement;
@protocol UIEditMenuInteractionAnimating;
@protocol UITextInputTraits <NSObject>
@optional
@property(nonatomic) UITextAutocapitalizationType autocapitalizationType;
@property(nonatomic) UITextAutocorrectionType autocorrectionType;
@property(nonatomic) UITextSpellCheckingType spellCheckingType;
/// Kept: nothing predicts, solves or rewrites text here.
@property(nonatomic) UITextInlinePredictionType inlinePredictionType;
@property(nonatomic) UITextMathExpressionCompletionType mathExpressionCompletionType;
@property(nonatomic) UIWritingToolsBehavior writingToolsBehavior;
@property(nonatomic) UIWritingToolsResultOptions allowedWritingToolsResultOptions;
@property(nullable, nonatomic, strong) UIConversationContext *conversationContext;
@property(nonatomic) BOOL allowsNumberPadPopover;
/// The smart types are kept but do nothing: typed text is never changed.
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
@protocol UIKeyInput <UITextInputTraits>
@property(nonatomic, readonly) BOOL hasText;
- (void)insertText:(NSString *)text;
- (void)deleteBackward;
@end
@interface UITextPosition : NSObject
@end
@interface UITextRange : NSObject
@property(nonatomic, readonly, getter=isEmpty) BOOL empty;
@property(nonatomic, readonly) UITextPosition *start, *end;
@end
/// One rectangle of selected text. Subclasses override all of it.
@interface UITextSelectionRect : NSObject
@property(nonatomic, readonly) CGRect rect;
@property(nonatomic, readonly) NSWritingDirection writingDirection;
@property(nonatomic, readonly) BOOL containsStart, containsEnd, isVertical;
@end
@protocol UITextInput;
/// Kept, but not told of changes: no input method listens here.
@protocol UITextInputDelegate <NSObject>
- (void)selectionWillChange:(nullable id<UITextInput>)textInput;
- (void)selectionDidChange:(nullable id<UITextInput>)textInput;
- (void)textWillChange:(nullable id<UITextInput>)textInput;
- (void)textDidChange:(nullable id<UITextInput>)textInput;
@end
@protocol UITextInputTokenizer <NSObject>
- (nullable UITextRange *)rangeEnclosingPosition:(UITextPosition *)position withGranularity:(UITextGranularity)granularity inDirection:(UITextDirection)direction;
- (BOOL)isPosition:(UITextPosition *)position atBoundary:(UITextGranularity)granularity inDirection:(UITextDirection)direction;
- (nullable UITextPosition *)positionFromPosition:(UITextPosition *)position toBoundary:(UITextGranularity)granularity inDirection:(UITextDirection)direction;
- (BOOL)isPosition:(UITextPosition *)position withinTextUnit:(UITextGranularity)granularity inDirection:(UITextDirection)direction;
@end
/// Lines count as paragraphs.
@interface UITextInputStringTokenizer : NSObject <UITextInputTokenizer>
- (instancetype)initWithTextInput:(UIResponder<UITextInput> *)textInput;
@end
/// Room kept for text that is still on its way.
@interface UITextPlaceholder : NSObject
@property(nonatomic, readonly) NSArray<UITextSelectionRect *> *rects;
@end
/// The part of Apple's protocol that apps call. No input method composes text here, so only the app itself marks text, and the marks aren't drawn.
@protocol UITextInput <UIKeyInput>
@property(nullable, nonatomic, copy) UITextRange *selectedTextRange;
@property(nonatomic, readonly) UITextPosition *beginningOfDocument, *endOfDocument;
- (nullable NSString *)textInRange:(UITextRange *)range;
- (void)replaceRange:(UITextRange *)range withText:(NSString *)text;
- (nullable UITextRange *)textRangeFromPosition:(UITextPosition *)fromPosition toPosition:(UITextPosition *)toPosition;
- (nullable UITextPosition *)positionFromPosition:(UITextPosition *)position offset:(NSInteger)offset;
- (NSComparisonResult)comparePosition:(UITextPosition *)position toPosition:(UITextPosition *)other;
- (NSInteger)offsetFromPosition:(UITextPosition *)from toPosition:(UITextPosition *)toPosition;
@property(nullable, nonatomic, readonly) UITextRange *markedTextRange;
@property(nullable, nonatomic, copy) NSDictionary<NSAttributedStringKey, id> *markedTextStyle;
- (void)setMarkedText:(nullable NSString *)markedText selectedRange:(NSRange)selectedRange;
- (void)unmarkText;
- (CGRect)firstRectForRange:(UITextRange *)range;
- (CGRect)caretRectForPosition:(UITextPosition *)position;
- (nullable UITextPosition *)closestPositionToPoint:(CGPoint)point;
- (nullable UITextPosition *)closestPositionToPoint:(CGPoint)point withinRange:(UITextRange *)range;
- (nullable UITextRange *)characterRangeAtPoint:(CGPoint)point;
- (NSArray<UITextSelectionRect *> *)selectionRectsForRange:(UITextRange *)range;
- (nullable UITextPosition *)positionFromPosition:(UITextPosition *)position inDirection:(UITextLayoutDirection)direction offset:(NSInteger)offset;
- (nullable UITextPosition *)positionWithinRange:(UITextRange *)range farthestInDirection:(UITextLayoutDirection)direction;
- (nullable UITextRange *)characterRangeByExtendingPosition:(UITextPosition *)position inDirection:(UITextLayoutDirection)direction;
- (NSWritingDirection)baseWritingDirectionForPosition:(UITextPosition *)position inDirection:(UITextStorageDirection)direction;
- (void)setBaseWritingDirection:(NSWritingDirection)writingDirection forRange:(UITextRange *)range;
@property(nullable, nonatomic, weak) id<UITextInputDelegate> inputDelegate;
@property(nonatomic, readonly) id<UITextInputTokenizer> tokenizer;
@optional
/// Asked before the user changes the text. Text fields and text views ask their delegate.
- (BOOL)shouldChangeTextInRange:(UITextRange *)range replacementText:(NSString *)text;
/// The menu for selected text; nil for the suggested one. Text fields and text views ask their delegate first.
- (nullable UIMenu *)editMenuForTextRange:(UITextRange *)textRange suggestedActions:(NSArray<UIMenuElement *> *)suggestedActions NS_SWIFT_NAME(editMenu(for:suggestedActions:));
- (void)willPresentEditMenuWithAnimator:(id<UIEditMenuInteractionAnimating>)animator NS_SWIFT_NAME(willPresentEditMenu(animator:));
- (void)willDismissEditMenuWithAnimator:(id<UIEditMenuInteractionAnimating>)animator NS_SWIFT_NAME(willDismissEditMenu(animator:));
- (NSAttributedString *)attributedTextInRange:(UITextRange *)range;
- (void)replaceRange:(UITextRange *)range withAttributedText:(NSAttributedString *)attributedText;
- (void)insertAttributedText:(NSAttributedString *)string;
- (nullable UITextPosition *)positionWithinRange:(UITextRange *)range atCharacterOffset:(NSInteger)offset;
- (NSInteger)characterOffsetOfPosition:(UITextPosition *)position withinRange:(UITextRange *)range NS_SWIFT_NAME(characterOffset(of:within:));
/// The font and colors of the text there.
- (nullable NSDictionary<NSAttributedStringKey, id> *)textStylingAtPosition:(UITextPosition *)position inDirection:(UITextStorageDirection)direction;
- (void)setAttributedMarkedText:(nullable NSAttributedString *)markedText selectedRange:(NSRange)selectedRange;
/// Kept: a caret at the end of a wrapped line is always shown at the start of the next.
@property(nonatomic) UITextStorageDirection selectionAffinity;
/// The view that the positions' rectangles are in.
@property(nonatomic, readonly) UIView *textInputView;
/// The caret goes along with a finger that moves over the keyboard. Here an app calls these itself.
- (void)beginFloatingCursorAtPoint:(CGPoint)point;
- (void)updateFloatingCursorAtPoint:(CGPoint)point;
- (void)endFloatingCursor;
/// Only text views have these.
- (UITextPlaceholder *)insertTextPlaceholderWithSize:(CGSize)size;
- (void)removeTextPlaceholder:(UITextPlaceholder *)textPlaceholder;
@end
/// Editing actions. The host sends copy, cut, paste and selectAll as key names.
@protocol UIResponderStandardEditActions <NSObject>
@optional
- (void)cut:(nullable id)sender;
- (void)copy:(nullable id)sender;
- (void)paste:(nullable id)sender;
- (void)delete:(nullable id)sender;
- (void)select:(nullable id)sender;
- (void)selectAll:(nullable id)sender;
/// Looking for words.
- (void)find:(nullable id)sender;
- (void)findAndReplace:(nullable id)sender;
- (void)findNext:(nullable id)sender;
- (void)findPrevious:(nullable id)sender;
- (void)useSelectionForFind:(nullable id)sender;
/// Offered by the menu of a page's title where something has them.
- (void)duplicate:(nullable id)sender;
- (void)move:(nullable id)sender;
- (void)rename:(nullable id)sender;
- (void)export:(nullable id)sender;
/// Text from the camera: there is none here, so nothing offers it.
- (void)captureTextFromCamera:(nullable id)sender;
- (void)print:(nullable id)sender NS_SWIFT_NAME(printContent(_:));
/// For keyboard commands and menus. Text views that allow editing attributes have the first three.
- (void)toggleBoldface:(nullable id)sender;
- (void)toggleItalics:(nullable id)sender;
- (void)toggleUnderline:(nullable id)sender;
- (void)increaseSize:(nullable id)sender;
- (void)decreaseSize:(nullable id)sender;
- (void)alignLeft:(nullable id)sender;
- (void)alignCenter:(nullable id)sender;
- (void)alignJustified:(nullable id)sender;
- (void)alignRight:(nullable id)sender;
- (void)makeTextWritingDirectionLeftToRight:(nullable id)sender;
- (void)makeTextWritingDirectionRightToLeft:(nullable id)sender;
- (void)pasteAndMatchStyle:(nullable id)sender;
- (void)pasteAndGo:(nullable id)sender;
- (void)pasteAndSearch:(nullable id)sender;
- (void)find:(nullable id)sender;
- (void)findAndReplace:(nullable id)sender;
- (void)findNext:(nullable id)sender;
- (void)findPrevious:(nullable id)sender;
- (void)useSelectionForFind:(nullable id)sender;
- (void)performClose:(nullable id)sender;
- (void)newFromPasteboard:(nullable id)sender;
- (void)toggleSidebar:(nullable id)sender;
- (void)toggleInspector:(nullable id)sender;
@end
NS_ASSUME_NONNULL_END
