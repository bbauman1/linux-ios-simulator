// Drag and drop within the app: a held view lifts, follows the finger and is let go over another view.
#pragma once
#import <UIKit/UIContextMenuInteraction.h>
#import <UIKit/UIViewPropertyAnimator.h>
#import <UIKit/UITableView.h>
#import <UIKit/UICollectionView.h>
NS_ASSUME_NONNULL_BEGIN
@class UIDragItem, UIDragInteraction, UIDropInteraction, UIDropProposal, UIDragPreview, UITargetedDragPreview;

@interface UIDragPreviewParameters : UIPreviewParameters
- (instancetype)initWithTextLineRects:(NSArray<NSValue *> *)textLineRects;
@end
@interface UIDragPreviewTarget : UIPreviewTarget
@end
@interface UIDragPreview : NSObject <NSCopying>
- (instancetype)initWithView:(UIView *)view parameters:(UIDragPreviewParameters *)parameters;
- (instancetype)initWithView:(UIView *)view;
@property(nonatomic, readonly) UIView *view;
@property(nonatomic, readonly, copy) UIDragPreviewParameters *parameters;
@end
@interface UITargetedDragPreview : UITargetedPreview
- (UITargetedDragPreview *)retargetedPreviewWithTarget:(UIDragPreviewTarget *)target;
@end

@interface UIDragItem : NSObject
/// An NSItemProvider, which is a Swift class here.
- (instancetype)initWithItemProvider:(nullable id)itemProvider NS_SWIFT_NAME(init(simProvider:));
/// Nil only for text that comes from a text view, until Swift makes one.
@property(nullable, nonatomic, readonly) id itemProvider NS_SWIFT_NAME(simProvider);
@property(nullable, nonatomic, strong) id localObject;
/// Asked once the view moves. Nil keeps the lifted look.
@property(nullable, nonatomic, copy) UIDragPreview *_Nullable (^previewProvider)(void);
@end

@protocol UIDragDropSession <NSObject>
@property(nonatomic, readonly) NSArray<UIDragItem *> *items;
- (CGPoint)locationInView:(UIView *)view;
@property(nonatomic, readonly) BOOL allowsMoveOperation;
@property(nonatomic, readonly, getter=isRestrictedToDraggingApplication) BOOL restrictedToDraggingApplication;
@end
@protocol UIDragSession <UIDragDropSession>
@property(nullable, nonatomic, strong) id localContext;
@end
typedef NS_ENUM(NSUInteger, UIDropSessionProgressIndicatorStyle) { UIDropSessionProgressIndicatorStyleNone, UIDropSessionProgressIndicatorStyleDefault };
@protocol UIDropSession <UIDragDropSession>
@property(nullable, nonatomic, readonly) id<UIDragSession> localDragSession;
/// Kept, but there is no progress display, because everything comes from this app.
@property(nonatomic) UIDropSessionProgressIndicatorStyle progressIndicatorStyle;
@end
typedef NS_ENUM(NSUInteger, UIDropOperation) { UIDropOperationCancel, UIDropOperationForbidden, UIDropOperationCopy, UIDropOperationMove };

@protocol UIDragAnimating <NSObject>
- (void)addAnimations:(void (^)(void))animations;
- (void)addCompletion:(void (^)(UIViewAnimatingPosition finalPosition))completion;
@end

@protocol UIDragInteractionDelegate <NSObject>
- (NSArray<UIDragItem *> *)dragInteraction:(UIDragInteraction *)interaction itemsForBeginningSession:(id<UIDragSession>)session;
@optional
- (nullable UITargetedDragPreview *)dragInteraction:(UIDragInteraction *)interaction previewForLiftingItem:(UIDragItem *)item session:(id<UIDragSession>)session NS_SWIFT_NAME(dragInteraction(_:previewForLifting:session:));
- (void)dragInteraction:(UIDragInteraction *)interaction willAnimateLiftWithAnimator:(id<UIDragAnimating>)animator session:(id<UIDragSession>)session NS_SWIFT_NAME(dragInteraction(_:willAnimateLiftWith:session:));
- (void)dragInteraction:(UIDragInteraction *)interaction sessionWillBegin:(id<UIDragSession>)session;
- (BOOL)dragInteraction:(UIDragInteraction *)interaction sessionAllowsMoveOperation:(id<UIDragSession>)session;
- (BOOL)dragInteraction:(UIDragInteraction *)interaction sessionIsRestrictedToDraggingApplication:(id<UIDragSession>)session;
- (BOOL)dragInteraction:(UIDragInteraction *)interaction prefersFullSizePreviewsForSession:(id<UIDragSession>)session;
/// Asked when another finger taps the view during a drag.
- (NSArray<UIDragItem *> *)dragInteraction:(UIDragInteraction *)interaction itemsForAddingToSession:(id<UIDragSession>)session withTouchAtPoint:(CGPoint)point;
- (void)dragInteraction:(UIDragInteraction *)interaction session:(id<UIDragSession>)session willAddItems:(NSArray<UIDragItem *> *)items forInteraction:(UIDragInteraction *)addingInteraction;
- (void)dragInteraction:(UIDragInteraction *)interaction sessionDidMove:(id<UIDragSession>)session;
- (void)dragInteraction:(UIDragInteraction *)interaction session:(id<UIDragSession>)session willEndWithOperation:(UIDropOperation)operation;
- (void)dragInteraction:(UIDragInteraction *)interaction session:(id<UIDragSession>)session didEndWithOperation:(UIDropOperation)operation;
- (void)dragInteraction:(UIDragInteraction *)interaction sessionDidTransferItems:(id<UIDragSession>)session;
- (nullable UITargetedDragPreview *)dragInteraction:(UIDragInteraction *)interaction previewForCancellingItem:(UIDragItem *)item withDefault:(UITargetedDragPreview *)defaultPreview;
- (void)dragInteraction:(UIDragInteraction *)interaction item:(UIDragItem *)item willAnimateCancelWithAnimator:(id<UIDragAnimating>)animator NS_SWIFT_NAME(dragInteraction(_:item:willAnimateCancelWith:));
@end
@interface UIDragInteraction : NSObject <UIInteraction>
- (instancetype)initWithDelegate:(id<UIDragInteractionDelegate>)delegate;
@property(nullable, nonatomic, readonly, weak) id<UIDragInteractionDelegate> delegate;
@property(nonatomic) BOOL allowsSimultaneousRecognitionDuringLift;
@property(nonatomic, getter=isEnabled) BOOL enabled;
@property(class, nonatomic, readonly, getter=isEnabledByDefault) BOOL enabledByDefault;
@end

@interface UIDropProposal : NSObject <NSCopying>
- (instancetype)initWithDropOperation:(UIDropOperation)operation NS_SWIFT_NAME(init(operation:));
@property(nonatomic, readonly) UIDropOperation operation;
/// Leaves room to see small targets. Kept, but not followed.
@property(nonatomic, getter=isPrecise) BOOL precise;
@property(nonatomic) BOOL prefersFullSizePreview;
@end
@protocol UIDropInteractionDelegate <NSObject>
@optional
- (BOOL)dropInteraction:(UIDropInteraction *)interaction canHandleSession:(id<UIDropSession>)session;
- (void)dropInteraction:(UIDropInteraction *)interaction sessionDidEnter:(id<UIDropSession>)session;
/// Without it, nothing can be dropped.
- (UIDropProposal *)dropInteraction:(UIDropInteraction *)interaction sessionDidUpdate:(id<UIDropSession>)session;
- (void)dropInteraction:(UIDropInteraction *)interaction sessionDidExit:(id<UIDropSession>)session;
- (void)dropInteraction:(UIDropInteraction *)interaction performDrop:(id<UIDropSession>)session;
- (void)dropInteraction:(UIDropInteraction *)interaction concludeDrop:(id<UIDropSession>)session;
- (void)dropInteraction:(UIDropInteraction *)interaction sessionDidEnd:(id<UIDropSession>)session;
- (nullable UITargetedDragPreview *)dropInteraction:(UIDropInteraction *)interaction previewForDroppingItem:(UIDragItem *)item withDefault:(UITargetedDragPreview *)defaultPreview;
- (void)dropInteraction:(UIDropInteraction *)interaction item:(UIDragItem *)item willAnimateDropWithAnimator:(id<UIDragAnimating>)animator NS_SWIFT_NAME(dropInteraction(_:item:willAnimateDropWith:));
@end
@interface UIDropInteraction : NSObject <UIInteraction>
- (instancetype)initWithDelegate:(id<UIDropInteractionDelegate>)delegate;
@property(nullable, nonatomic, readonly, weak) id<UIDropInteractionDelegate> delegate;
@property(nonatomic) BOOL allowsSimultaneousDropSessions;
@end

#pragma mark Tables
typedef NS_ENUM(NSInteger, UITableViewDropIntent) { UITableViewDropIntentUnspecified, UITableViewDropIntentInsertAtDestinationIndexPath, UITableViewDropIntentInsertIntoDestinationIndexPath, UITableViewDropIntentAutomatic } NS_SWIFT_NAME(UITableViewDropProposal.Intent);
@interface UITableViewDropProposal : UIDropProposal
- (instancetype)initWithDropOperation:(UIDropOperation)operation intent:(UITableViewDropIntent)intent NS_SWIFT_NAME(init(operation:intent:));
@property(nonatomic, readonly) UITableViewDropIntent intent;
@end
@protocol UITableViewDropItem <NSObject>
@property(nonatomic, readonly) UIDragItem *dragItem;
/// Nil when it comes from another view.
@property(nullable, nonatomic, readonly) NSIndexPath *sourceIndexPath;
@property(nonatomic, readonly) CGSize previewSize;
@end
@class UITableViewDropPlaceholder, UICollectionViewDropPlaceholder;
@protocol UITableViewDropPlaceholderContext, UICollectionViewDropPlaceholderContext;
@protocol UITableViewDropCoordinator <NSObject>
@property(nonatomic, readonly) NSArray<id<UITableViewDropItem>> *items;
@property(nullable, nonatomic, readonly) NSIndexPath *destinationIndexPath;
@property(nonatomic, readonly) UITableViewDropProposal *proposal;
@property(nonatomic, readonly) id<UIDropSession> session;
- (id<UITableViewDropPlaceholderContext>)dropItem:(UIDragItem *)dragItem toPlaceholder:(UITableViewDropPlaceholder *)placeholder;
- (id<UIDragAnimating>)dropItem:(UIDragItem *)dragItem toRowAtIndexPath:(NSIndexPath *)indexPath;
- (id<UIDragAnimating>)dropItem:(UIDragItem *)dragItem intoRowAtIndexPath:(NSIndexPath *)indexPath rect:(CGRect)rect;
- (id<UIDragAnimating>)dropItem:(UIDragItem *)dragItem toTarget:(UIDragPreviewTarget *)target;
@end
@protocol UITableViewDragDelegate <NSObject>
- (NSArray<UIDragItem *> *)tableView:(UITableView *)tableView itemsForBeginningDragSession:(id<UIDragSession>)session atIndexPath:(NSIndexPath *)indexPath;
@optional
- (NSArray<UIDragItem *> *)tableView:(UITableView *)tableView itemsForAddingToDragSession:(id<UIDragSession>)session atIndexPath:(NSIndexPath *)indexPath point:(CGPoint)point;
- (nullable UIDragPreviewParameters *)tableView:(UITableView *)tableView dragPreviewParametersForRowAtIndexPath:(NSIndexPath *)indexPath;
- (void)tableView:(UITableView *)tableView dragSessionWillBegin:(id<UIDragSession>)session;
- (void)tableView:(UITableView *)tableView dragSessionDidEnd:(id<UIDragSession>)session;
- (BOOL)tableView:(UITableView *)tableView dragSessionAllowsMoveOperation:(id<UIDragSession>)session;
- (BOOL)tableView:(UITableView *)tableView dragSessionIsRestrictedToDraggingApplication:(id<UIDragSession>)session;
@end
@protocol UITableViewDropDelegate <NSObject>
- (void)tableView:(UITableView *)tableView performDropWithCoordinator:(id<UITableViewDropCoordinator>)coordinator;
@optional
- (BOOL)tableView:(UITableView *)tableView canHandleDropSession:(id<UIDropSession>)session;
- (void)tableView:(UITableView *)tableView dropSessionDidEnter:(id<UIDropSession>)session;
- (UITableViewDropProposal *)tableView:(UITableView *)tableView dropSessionDidUpdate:(id<UIDropSession>)session withDestinationIndexPath:(nullable NSIndexPath *)destinationIndexPath;
- (void)tableView:(UITableView *)tableView dropSessionDidExit:(id<UIDropSession>)session;
- (void)tableView:(UITableView *)tableView dropSessionDidEnd:(id<UIDropSession>)session;
- (nullable UIDragPreviewParameters *)tableView:(UITableView *)tableView dropPreviewParametersForRowAtIndexPath:(NSIndexPath *)indexPath;
@end
@interface UITableView (UIDragAndDrop)
@property(nullable, nonatomic, weak) id<UITableViewDragDelegate> dragDelegate;
@property(nullable, nonatomic, weak) id<UITableViewDropDelegate> dropDelegate;
@property(nonatomic) BOOL dragInteractionEnabled;
@property(nonatomic, readonly) BOOL hasActiveDrag, hasActiveDrop;
@end

#pragma mark Collections
typedef NS_ENUM(NSInteger, UICollectionViewDropIntent) { UICollectionViewDropIntentUnspecified, UICollectionViewDropIntentInsertAtDestinationIndexPath, UICollectionViewDropIntentInsertIntoDestinationIndexPath } NS_SWIFT_NAME(UICollectionViewDropProposal.Intent);
@interface UICollectionViewDropProposal : UIDropProposal
- (instancetype)initWithDropOperation:(UIDropOperation)operation intent:(UICollectionViewDropIntent)intent NS_SWIFT_NAME(init(operation:intent:));
@property(nonatomic, readonly) UICollectionViewDropIntent intent;
@end
@protocol UICollectionViewDropItem <NSObject>
@property(nonatomic, readonly) UIDragItem *dragItem;
@property(nullable, nonatomic, readonly) NSIndexPath *sourceIndexPath;
@property(nonatomic, readonly) CGSize previewSize;
@end
@protocol UICollectionViewDropCoordinator <NSObject>
@property(nonatomic, readonly) NSArray<id<UICollectionViewDropItem>> *items;
@property(nullable, nonatomic, readonly) NSIndexPath *destinationIndexPath;
@property(nonatomic, readonly) UICollectionViewDropProposal *proposal;
@property(nonatomic, readonly) id<UIDropSession> session;
- (id<UICollectionViewDropPlaceholderContext>)dropItem:(UIDragItem *)dragItem toPlaceholder:(UICollectionViewDropPlaceholder *)placeholder;
- (id<UIDragAnimating>)dropItem:(UIDragItem *)dragItem toItemAtIndexPath:(NSIndexPath *)indexPath;
- (id<UIDragAnimating>)dropItem:(UIDragItem *)dragItem intoItemAtIndexPath:(NSIndexPath *)indexPath rect:(CGRect)rect;
- (id<UIDragAnimating>)dropItem:(UIDragItem *)dragItem toTarget:(UIDragPreviewTarget *)target;
@end
@protocol UICollectionViewDragDelegate <NSObject>
- (NSArray<UIDragItem *> *)collectionView:(UICollectionView *)collectionView itemsForBeginningDragSession:(id<UIDragSession>)session atIndexPath:(NSIndexPath *)indexPath;
@optional
- (NSArray<UIDragItem *> *)collectionView:(UICollectionView *)collectionView itemsForAddingToDragSession:(id<UIDragSession>)session atIndexPath:(NSIndexPath *)indexPath point:(CGPoint)point;
- (nullable UIDragPreviewParameters *)collectionView:(UICollectionView *)collectionView dragPreviewParametersForItemAtIndexPath:(NSIndexPath *)indexPath;
- (void)collectionView:(UICollectionView *)collectionView dragSessionWillBegin:(id<UIDragSession>)session;
- (void)collectionView:(UICollectionView *)collectionView dragSessionDidEnd:(id<UIDragSession>)session;
- (BOOL)collectionView:(UICollectionView *)collectionView dragSessionAllowsMoveOperation:(id<UIDragSession>)session;
- (BOOL)collectionView:(UICollectionView *)collectionView dragSessionIsRestrictedToDraggingApplication:(id<UIDragSession>)session;
@end
@protocol UICollectionViewDropDelegate <NSObject>
- (void)collectionView:(UICollectionView *)collectionView performDropWithCoordinator:(id<UICollectionViewDropCoordinator>)coordinator;
@optional
- (BOOL)collectionView:(UICollectionView *)collectionView canHandleDropSession:(id<UIDropSession>)session;
- (void)collectionView:(UICollectionView *)collectionView dropSessionDidEnter:(id<UIDropSession>)session;
- (UICollectionViewDropProposal *)collectionView:(UICollectionView *)collectionView dropSessionDidUpdate:(id<UIDropSession>)session withDestinationIndexPath:(nullable NSIndexPath *)destinationIndexPath;
- (void)collectionView:(UICollectionView *)collectionView dropSessionDidExit:(id<UIDropSession>)session;
- (void)collectionView:(UICollectionView *)collectionView dropSessionDidEnd:(id<UIDropSession>)session;
- (nullable UIDragPreviewParameters *)collectionView:(UICollectionView *)collectionView dropPreviewParametersForItemAtIndexPath:(NSIndexPath *)indexPath;
@end
typedef NS_ENUM(NSInteger, UICollectionViewReorderingCadence) { UICollectionViewReorderingCadenceImmediate, UICollectionViewReorderingCadenceFast, UICollectionViewReorderingCadenceSlow } NS_SWIFT_NAME(UICollectionView.ReorderingCadence);
@interface UICollectionView (UIDragAndDrop)
@property(nullable, nonatomic, weak) id<UICollectionViewDragDelegate> dragDelegate;
@property(nullable, nonatomic, weak) id<UICollectionViewDropDelegate> dropDelegate;
@property(nonatomic) BOOL dragInteractionEnabled;
@property(nonatomic, readonly) BOOL hasActiveDrag, hasActiveDrop;
/// Kept, but items always make way at once.
@property(nonatomic) UICollectionViewReorderingCadence reorderingCadence;
@end
NS_ASSUME_NONNULL_END
