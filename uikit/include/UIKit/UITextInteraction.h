#pragma once
// The caret, the selection and the taps of a view that lays out its own text.
#import <UIKit/UIView.h>
#import <UIKit/UIGestureRecognizer.h>
#import <UIKit/UITextInput.h>
NS_ASSUME_NONNULL_BEGIN
@class UITextInteraction, UITextSelectionDisplayInteraction, UITextLoupeSession;
typedef NS_ENUM(NSInteger, UITextInteractionMode) { UITextInteractionModeEditable, UITextInteractionModeNonEditable };
@protocol UITextInteractionDelegate <NSObject>
@optional
- (BOOL)interactionShouldBegin:(UITextInteraction *)interaction atPoint:(CGPoint)point;
- (void)interactionWillBegin:(UITextInteraction *)interaction;
- (void)interactionDidEnd:(UITextInteraction *)interaction;
@end
/// A tap places the caret, two taps select a word, three a paragraph, and a held finger moves the caret and then opens the edit menu.
/// The ends of a selection can be dragged.
@interface UITextInteraction : NSObject <UIInteraction>
+ (instancetype)textInteractionForMode:(UITextInteractionMode)mode;
@property(nullable, nonatomic, weak) id<UITextInteractionDelegate> delegate;
@property(nullable, nonatomic, weak) UIResponder<UITextInput> *textInput;
@property(nonatomic, readonly) UITextInteractionMode textInteractionMode;
@property(nonatomic, readonly) NSArray<UIGestureRecognizer *> *gesturesForFailureRequirements;
@end

/// A caret of an app's own.
@protocol UITextCursorView <UICoordinateSpace>
@property(nonatomic, getter=isBlinking) BOOL blinking;
- (void)resetBlinkAnimation;
@end
/// The end of a selection. `customShape` is kept but not drawn.
@protocol UITextSelectionHandleView <UICoordinateSpace>
@property(nonatomic) NSDirectionalRectEdge direction;
@property(nonatomic, readonly, getter=isVertical) BOOL vertical;
@property(nullable, nonatomic, strong) UIBezierPath *customShape;
- (CGRect)preferredFrameForRect:(CGRect)rect NS_SWIFT_NAME(preferredFrame(for:));
@end
@protocol UITextSelectionDisplayInteractionDelegate <NSObject>
@optional
- (nullable UIView *)selectionContainerViewBelowTextForSelectionDisplayInteraction:(UITextSelectionDisplayInteraction *)interaction;
@end
/// Draws the caret and the selection where the text input says they are.
@interface UITextSelectionDisplayInteraction : NSObject <UIInteraction>
- (instancetype)initWithTextInput:(UIView<UITextInput> *)textInput delegate:(nullable id<UITextSelectionDisplayInteractionDelegate>)delegate;
@property(nonatomic, getter=isActivated) BOOL activated;
@property(nullable, nonatomic, readonly, weak) UIView<UITextInput> *textInput;
@property(nullable, nonatomic, readonly, weak) id<UITextSelectionDisplayInteractionDelegate> delegate;
@property(nonatomic, strong) UIView *cursorView, *highlightView;
/// The start and the end. Views of an app's own are placed in the interaction's view, by their `preferredFrameForRect:`.
@property(nonatomic, copy) NSArray<UIView<UITextSelectionHandleView> *> *handleViews;
- (void)layoutManagedSubviews;
- (void)setNeedsSelectionUpdate;
@end
/// The magnifier over a finger that moves the caret isn't drawn, so there never is a session.
@interface UITextLoupeSession : NSObject
+ (nullable instancetype)beginLoupeSessionAtPoint:(CGPoint)point fromSelectionWidgetView:(nullable UIView *)selectionWidget inView:(UIView *)interactionView NS_SWIFT_NAME(begin(at:fromSelectionWidgetView:in:));
- (void)moveToPoint:(CGPoint)point withCaretRect:(CGRect)caretRect trackingCaret:(BOOL)tracksCaret NS_SWIFT_NAME(move(to:withCaretRect:trackingCaret:));
- (void)invalidate;
@end
NS_ASSUME_NONNULL_END
