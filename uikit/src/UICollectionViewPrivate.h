#pragma once
#import "UIKitPrivate.h"
#import "SIMSwipe.h"
/// How a list shows one of its rows.
typedef struct { BOOL on, first, last, separator, topSeparator, header, footer, headed; UICollectionLayoutListAppearance look; } SIMListRow;
@interface UICollectionViewLayoutAttributes ()
@property(nonatomic) BOOL simSelfWidth, simSelfHeight;  // the view decides
@property(nonatomic) BOOL simPinned;                   // held at an edge, away from its own place
@property(nonatomic) NSInteger simScroller;             // the section that scrolls sideways, or -1
@property(nonatomic) SIMListRow simRow;
@property(nonatomic, strong) UIListSeparatorConfiguration *simSeparator;
@property(nonatomic, strong) UIColor *simColor;  // of a section's background
@property(nonatomic, readonly) NSArray *simKey;
@end
/// A section that scrolls sideways.
@interface SIMSideways : NSObject {
 @public
  CGRect _frame;       // in the collection view's content
  CGFloat _width;      // of its own content
  BOOL _flipped;       // begins on the right; the groups are still counted from the left
  UICollectionLayoutSectionOrthogonalScrollingBehavior _behavior;
  UICollectionLayoutSectionOrthogonalScrollingProperties *_properties;
  NSMutableArray<NSValue *> *_groups;  // x and width of each group
}
@end
@interface UICollectionViewLayoutInvalidationContext ()
@property(nonatomic) BOOL simEverything, simCounts;
@property(nonatomic, copy) NSArray<NSIndexPath *> *simFrom, *simTo;
@property(nonatomic) CGPoint simPoint;
@end
@interface UICollectionViewUpdateItem ()
+ (instancetype)simItem:(UICollectionUpdateAction)action from:(NSIndexPath *)before to:(NSIndexPath *)after;
@end
@interface UICollectionViewLayout ()
- (void)simAttach:(UICollectionView *)view;
- (void)simPrepare;
- (void)simInvalidateCounts:(BOOL)everything;  // the data source has other items, or after a reload perhaps all others
@property(nonatomic, readonly) BOOL simPreparing;
@property(nonatomic, readonly) NSDictionary<NSNumber *, SIMSideways *> *simSideways;
@property(nonatomic, readonly) NSMutableDictionary<NSString *, id> *simDecorations;  // a class or an UINib
@property(nonatomic) BOOL simAskAgain;  // started over, so cells on screen tell their sizes again
/// Remembers a size a view asked for. YES when the layout has to change.
- (BOOL)simTake:(UICollectionViewLayoutAttributes *)preferred for:(UICollectionViewLayoutAttributes *)original;
/// Content moved: `items` and `sections` give the new place, or nil and -1 for what is gone.
- (void)simMoveItems:(NSIndexPath * (^)(NSIndexPath *))items sections:(NSInteger (^)(NSInteger))sections;
@property(nonatomic, readonly) UIColor *simBackground;
- (UISwipeActionsConfiguration *)simSwipeActionsAt:(NSIndexPath *)path leading:(BOOL)leading;
@end
@interface UICollectionViewCell ()
@property(nonatomic, strong) id simSelectTrigger;  // has fire:, for a segue from the cell
@end
@interface UICollectionReusableView ()
@property(nonatomic, strong) UIListSeparatorConfiguration *simSeparator;
@property(nonatomic, copy) NSString *simReuse, *simKind;
@property(nonatomic) SIMListRow simRow;
@property(nonatomic) BOOL simNeedsMeasure, simHiddenByLayout;
@property(nonatomic) CATransform3D simTurned;  // the layout's transform that the view got last, all zeros for none
@property(nonatomic) NSInteger simOrder;  // the zIndex, which a layer keeps only roughly when it is huge
@property(nonatomic) BOOL simPinned;
@property(nonatomic) NSInteger simVeil;  // shows what is behind it while pinned: 0 no, 1 in light mode, 2 in dark
@property(nonatomic, weak) UICollectionView *simCollection;
@end
@interface UICollectionViewDiffableDataSource ()
- (void)simToggleAt:(NSIndexPath *)path;  // opens or closes a branch
@end
@interface UICollectionViewListCell ()
- (void)simEditingChanged;
@end
@interface UICollectionViewListCell ()
- (void)simShowLevel:(NSInteger)level open:(BOOL)open;
@property(nonatomic, readonly) BOOL simTapToggles;
- (void)simToggle;
@end
@interface UICollectionView ()
- (void)simFoundSidebar;
/// Placeholders for what was dropped; nil unless there are some. See UIDropPlaceholder.m.
@property(nonatomic, strong, nullable) SIMPlaceholders *simPlaceholders;
/// Makes room for a dragged item that starts at `path`; `simGapTo:` gives where it would land.
- (BOOL)simGapFrom:(NSIndexPath *)path;
- (NSIndexPath *)simGapTo:(CGPoint)point;
- (void)simGapClose;
- (void)simCell:(UICollectionViewCell *)cell touch:(UITouchPhase)phase;
- (void)simPerform:(UIContextualAction *)action from:(UIView *)source;
- (void)simOpenActionsOf:(UIView *)cell;
/// The item shown at a place, which differs while one is dragged.
- (NSIndexPath *)simItemAt:(NSIndexPath *)place;
- (CGFloat)simSidewaysOffset:(NSInteger)section;
/// Takes the data source's new content. The blocks give each old item's and section's new place.
- (void)simChangeItems:(NSIndexPath * (^)(NSIndexPath *))items sections:(NSInteger (^)(NSInteger))sections animated:(BOOL)animated completion:(void (^)(BOOL))done;
@end
/// Lets a pinned header with the system background show a little of what scrolls behind it, in the iOS 27 look.
void SIMVeil(UICollectionReusableView *v, BOOL pinned);
