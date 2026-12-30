// Swipe actions, shared by table and collection view cells.
#pragma once
#import "UIKitPrivate.h"
/// The coloured buttons behind a cell that has been pulled aside.
@interface UISwipeActionPullView : UIView
- (instancetype)initWithActions:(NSArray<UIContextualAction *> *)actions perform:(void (^)(UIContextualAction *action, UIView *source))perform;
- (void)simPlaceIn:(CGRect)cell swipe:(CGFloat)distance;
@end
@protocol SIMSwipeCell
@property(nonatomic) CGFloat simSwipe;  // to the left; negative when pulled the other way
@property(nonatomic, copy) NSArray<UIContextualAction *> *simActions;
@end
@protocol SIMSwipeOwner
- (UIView<SIMSwipeCell> *)simSwipeCellAt:(CGPoint)point;
- (UISwipeActionsConfiguration *)simSwipeActionsFor:(UIView *)cell leading:(BOOL)leading;
- (BOOL)simShowsCell:(UIView *)cell;
@optional
- (void)simSwiped:(UIView *)cell open:(BOOL)open;
@end
/// Follows the finger and keeps track of the one open cell.
@interface SIMSwipeController : NSObject
- (instancetype)initWithOwner:(UIScrollView<SIMSwipeOwner> *)owner;
@property(nonatomic, readonly) UIPanGestureRecognizer *pan;
@property(nonatomic, readonly) UIView<SIMSwipeCell> *open;
- (BOOL)shouldBegin;
/// Opens as if swiped, for the delete button of editing mode.
- (void)openCell:(UIView<SIMSwipeCell> *)cell with:(UISwipeActionsConfiguration *)actions;
- (void)close;
- (void)forget:(UIView *)cell;
- (void)perform:(UIContextualAction *)action from:(UIView *)source;
@end
