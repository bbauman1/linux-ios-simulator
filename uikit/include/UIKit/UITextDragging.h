// Dragging selected text out of a text view or field, and dropping text into one.
#pragma once
#import <UIKit/UIDragInteraction.h>
#import <UIKit/UITextView.h>
#import <UIKit/UITextField.h>
NS_ASSUME_NONNULL_BEGIN
@protocol UITextDragDelegate, UITextDropDelegate, UITextDraggable, UITextDroppable;

typedef NS_OPTIONS(NSInteger, UITextDragOptions) { UITextDragOptionsNone = 0, UITextDragOptionStripTextColorFromPreviews NS_SWIFT_NAME(stripTextColorFromPreviews) = 1 << 0 };
typedef NS_ENUM(NSUInteger, UITextDropAction) { UITextDropActionInsert, UITextDropActionReplaceSelection, UITextDropActionReplaceAll } NS_SWIFT_NAME(UITextDropProposal.Action);
typedef NS_ENUM(NSUInteger, UITextDropProgressMode) { UITextDropProgressModeSystem, UITextDropProgressModeCustom } NS_SWIFT_NAME(UITextDropProposal.ProgressMode);
typedef NS_ENUM(NSUInteger, UITextDropPerformer) { UITextDropPerformerView, UITextDropPerformerDelegate } NS_SWIFT_NAME(UITextDropProposal.Performer);
typedef NS_ENUM(NSUInteger, UITextDropEditability) { UITextDropEditabilityNo, UITextDropEditabilityTemporary, UITextDropEditabilityYes };

@interface UITextDropProposal : UIDropProposal
- (instancetype)initWithDropOperation:(UIDropOperation)operation NS_SWIFT_NAME(init(operation:));
@property(nonatomic) UITextDropAction dropAction;
/// Kept, but there is no progress display.
@property(nonatomic) UITextDropProgressMode dropProgressMode;
/// Text that is dropped in the view it came from moves there. Kept, because it always does.
@property(nonatomic) BOOL useFastSameViewOperations;
@property(nonatomic) UITextDropPerformer dropPerformer;
@end

@protocol UITextDragRequest <NSObject>
@property(nonatomic, readonly) UITextRange *dragRange;
@property(nonatomic, readonly) NSArray<UIDragItem *> *suggestedItems, *existingItems;
@property(nonatomic, readonly, getter=isSelected) BOOL selected;
@property(nonatomic, readonly) id<UIDragSession> dragSession;
@end
@protocol UITextDropRequest <NSObject>
@property(nonatomic, readonly) UITextPosition *dropPosition;
@property(nonatomic, readonly) UITextDropProposal *suggestedProposal;
@property(nonatomic, readonly, getter=isSameView) BOOL sameView;
@property(nonatomic, readonly) id<UIDropSession> dropSession;
@end

@protocol UITextDragDelegate <NSObject>
@optional
- (NSArray<UIDragItem *> *)textDraggableView:(UIView<UITextDraggable> *)textDraggableView itemsForDrag:(id<UITextDragRequest>)dragRequest;
- (nullable UITargetedDragPreview *)textDraggableView:(UIView<UITextDraggable> *)textDraggableView dragPreviewForLiftingItem:(UIDragItem *)item session:(id<UIDragSession>)session;
- (void)textDraggableView:(UIView<UITextDraggable> *)textDraggableView willAnimateLiftWithAnimator:(id<UIDragAnimating>)animator session:(id<UIDragSession>)session NS_SWIFT_NAME(textDraggableView(_:willAnimateLiftWith:session:));
- (void)textDraggableView:(UIView<UITextDraggable> *)textDraggableView dragSessionWillBegin:(id<UIDragSession>)session;
- (void)textDraggableView:(UIView<UITextDraggable> *)textDraggableView dragSessionDidEnd:(id<UIDragSession>)session withOperation:(UIDropOperation)operation;
@end
@protocol UITextDropDelegate <NSObject>
@optional
- (UITextDropEditability)textDroppableView:(UIView<UITextDroppable> *)textDroppableView willBecomeEditableForDrop:(id<UITextDropRequest>)drop;
- (UITextDropProposal *)textDroppableView:(UIView<UITextDroppable> *)textDroppableView proposalForDrop:(id<UITextDropRequest>)drop;
- (void)textDroppableView:(UIView<UITextDroppable> *)textDroppableView willPerformDrop:(id<UITextDropRequest>)drop;
- (nullable UITargetedDragPreview *)textDroppableView:(UIView<UITextDroppable> *)textDroppableView previewForDroppingAllItemsWithDefault:(UITargetedDragPreview *)defaultPreview;
- (void)textDroppableView:(UIView<UITextDroppable> *)textDroppableView dropSessionDidEnter:(id<UIDropSession>)session;
- (void)textDroppableView:(UIView<UITextDroppable> *)textDroppableView dropSessionDidUpdate:(id<UIDropSession>)session;
- (void)textDroppableView:(UIView<UITextDroppable> *)textDroppableView dropSessionDidExit:(id<UIDropSession>)session;
- (void)textDroppableView:(UIView<UITextDroppable> *)textDroppableView dropSessionDidEnd:(id<UIDropSession>)session;
@end

@protocol UITextDraggable <UITextInput>
@property(nullable, nonatomic, weak) id<UITextDragDelegate> textDragDelegate;
@property(nullable, nonatomic, readonly) UIDragInteraction *textDragInteraction;
@property(nonatomic, readonly, getter=isTextDragActive) BOOL textDragActive;
@property(nonatomic) UITextDragOptions textDragOptions;
@end
@protocol UITextDroppable <UITextInput>
@property(nullable, nonatomic, weak) id<UITextDropDelegate> textDropDelegate;
@property(nullable, nonatomic, readonly) UIDropInteraction *textDropInteraction;
@property(nonatomic, readonly, getter=isTextDropActive) BOOL textDropActive;
@end
@interface UITextView (UITextDragging) <UITextDraggable, UITextDroppable>
@end
@interface UITextField (UITextDragging) <UITextDraggable, UITextDroppable>
@end

/// What the Swift side uses to carry text to and from item providers.
@interface UIDragItem (SIMText)
@property(nullable, nonatomic, copy) NSString *simText;
/// Asked on the drop. It sets simText and then calls simTextArrived.
@property(nullable, nonatomic, copy) void (^simTextAsker)(UIDragItem *item);
- (void)simTextArrived;
@end
NS_ASSUME_NONNULL_END
