#pragma once
#import <UIKit/UIScrollView.h>
#import <UIKit/UITableView.h>
#import <UIKit/UIContentConfiguration.h>
#import <UIKit/UIViewController.h>
#import <UIKit/UIContextMenuInteraction.h>
NS_ASSUME_NONNULL_BEGIN
@class UICollectionView, UICollectionViewLayout, UICollectionViewCell, UICollectionReusableView, UINib;

typedef NS_ENUM(NSUInteger, UICollectionElementCategory) { UICollectionElementCategoryCell, UICollectionElementCategorySupplementaryView, UICollectionElementCategoryDecorationView };
typedef NS_ENUM(NSInteger, UICollectionViewScrollDirection) { UICollectionViewScrollDirectionVertical, UICollectionViewScrollDirectionHorizontal };
typedef NS_OPTIONS(NSUInteger, UICollectionViewScrollPosition) {
  UICollectionViewScrollPositionNone = 0, UICollectionViewScrollPositionTop = 1, UICollectionViewScrollPositionCenteredVertically = 2, UICollectionViewScrollPositionBottom = 4,
  UICollectionViewScrollPositionLeft = 8, UICollectionViewScrollPositionCenteredHorizontally = 16, UICollectionViewScrollPositionRight = 32,
};
UIKIT_EXTERN NSString *const UICollectionElementKindSectionHeader, *const UICollectionElementKindSectionFooter;
UIKIT_EXTERN const CGSize UICollectionViewFlowLayoutAutomaticSize;

#pragma mark Layout
@interface UICollectionViewLayoutAttributes : NSObject <NSCopying>
@property(nonatomic) CGRect frame, bounds;
@property(nonatomic) CGPoint center;
@property(nonatomic) CGSize size;
@property(nonatomic) CGAffineTransform transform;
@property(nonatomic) CATransform3D transform3D;
@property(nonatomic) CGFloat alpha;
@property(nonatomic) NSInteger zIndex;
@property(nonatomic, getter=isHidden) BOOL hidden;
@property(nonatomic, strong) NSIndexPath *indexPath;
@property(nonatomic, readonly) UICollectionElementCategory representedElementCategory;
@property(nullable, nonatomic, readonly) NSString *representedElementKind;
+ (instancetype)layoutAttributesForCellWithIndexPath:(NSIndexPath *)indexPath;
+ (instancetype)layoutAttributesForSupplementaryViewOfKind:(NSString *)kind withIndexPath:(NSIndexPath *)indexPath;
+ (instancetype)layoutAttributesForDecorationViewOfKind:(NSString *)kind withIndexPath:(NSIndexPath *)indexPath;
@end

/// What a layout has to work out again.
@interface UICollectionViewLayoutInvalidationContext : NSObject
@property(nonatomic, readonly) BOOL invalidateEverything, invalidateDataSourceCounts;
- (void)invalidateItemsAtIndexPaths:(NSArray<NSIndexPath *> *)indexPaths;
- (void)invalidateSupplementaryElementsOfKind:(NSString *)kind atIndexPaths:(NSArray<NSIndexPath *> *)indexPaths;
- (void)invalidateDecorationElementsOfKind:(NSString *)kind atIndexPaths:(NSArray<NSIndexPath *> *)indexPaths;
@property(nullable, nonatomic, readonly) NSArray<NSIndexPath *> *invalidatedItemIndexPaths;
@property(nullable, nonatomic, readonly) NSDictionary<NSString *, NSArray<NSIndexPath *> *> *invalidatedSupplementaryIndexPaths, *invalidatedDecorationIndexPaths;
@property(nonatomic) CGPoint contentOffsetAdjustment;
@property(nonatomic) CGSize contentSizeAdjustment;
/// While an item is dragged: where it was and where it would go.
@property(nullable, nonatomic, readonly) NSArray<NSIndexPath *> *previousIndexPathsForInteractivelyMovingItems, *targetIndexPathsForInteractivelyMovingItems;
@property(nonatomic, readonly) CGPoint interactiveMovementTarget;
@end
@interface UICollectionViewFlowLayoutInvalidationContext : UICollectionViewLayoutInvalidationContext
@property(nonatomic) BOOL invalidateFlowLayoutDelegateMetrics, invalidateFlowLayoutAttributes;
@end

typedef NS_ENUM(NSInteger, UICollectionUpdateAction) { UICollectionUpdateActionInsert, UICollectionUpdateActionDelete, UICollectionUpdateActionReload, UICollectionUpdateActionMove, UICollectionUpdateActionNone };
/// One change in a batch. For a whole section the item is NSNotFound.
@interface UICollectionViewUpdateItem : NSObject
@property(nullable, nonatomic, readonly) NSIndexPath *indexPathBeforeUpdate, *indexPathAfterUpdate;
@property(nonatomic, readonly) UICollectionUpdateAction updateAction;
@end

/// Subclass this for a custom layout.
@interface UICollectionViewLayout : NSObject <NSCoding>
- (instancetype)init NS_DESIGNATED_INITIALIZER;
/// For layouts in storyboards.
- (nullable instancetype)initWithCoder:(NSCoder *)coder NS_DESIGNATED_INITIALIZER;
@property(nullable, nonatomic, readonly, weak) UICollectionView *collectionView;
@property(class, nonatomic, readonly) Class layoutAttributesClass;
@property(nonatomic, readonly) CGSize collectionViewContentSize;
- (void)invalidateLayout;
@property(class, nonatomic, readonly) Class invalidationContextClass;
- (void)invalidateLayoutWithContext:(UICollectionViewLayoutInvalidationContext *)context;
- (UICollectionViewLayoutInvalidationContext *)invalidationContextForBoundsChange:(CGRect)newBounds;
- (UICollectionViewLayoutInvalidationContext *)invalidationContextForPreferredLayoutAttributes:(UICollectionViewLayoutAttributes *)preferred withOriginalAttributes:(UICollectionViewLayoutAttributes *)original;
/// Around the changes of a batch.
- (void)prepareForCollectionViewUpdates:(NSArray<UICollectionViewUpdateItem *> *)updateItems;
- (void)finalizeCollectionViewUpdates;
- (nullable UICollectionViewLayoutAttributes *)initialLayoutAttributesForAppearingSupplementaryElementOfKind:(NSString *)kind atIndexPath:(NSIndexPath *)indexPath;
- (nullable UICollectionViewLayoutAttributes *)finalLayoutAttributesForDisappearingSupplementaryElementOfKind:(NSString *)kind atIndexPath:(NSIndexPath *)indexPath;
/// For an item being dragged.
- (NSIndexPath *)targetIndexPathForInteractivelyMovingItem:(NSIndexPath *)previousIndexPath withPosition:(CGPoint)position;
- (UICollectionViewLayoutAttributes *)layoutAttributesForInteractivelyMovingItemAtIndexPath:(NSIndexPath *)indexPath withTargetPosition:(CGPoint)position;
@property(nonatomic, readonly) BOOL flipsHorizontallyInOppositeLayoutDirection;
- (CGPoint)targetContentOffsetForProposedContentOffset:(CGPoint)proposed;
- (void)prepareLayout;
- (nullable NSArray<UICollectionViewLayoutAttributes *> *)layoutAttributesForElementsInRect:(CGRect)rect;
- (nullable UICollectionViewLayoutAttributes *)layoutAttributesForItemAtIndexPath:(NSIndexPath *)indexPath;
- (nullable UICollectionViewLayoutAttributes *)layoutAttributesForSupplementaryViewOfKind:(NSString *)kind atIndexPath:(NSIndexPath *)indexPath;
- (nullable UICollectionViewLayoutAttributes *)layoutAttributesForDecorationViewOfKind:(NSString *)kind atIndexPath:(NSIndexPath *)indexPath;
- (nullable UICollectionViewLayoutAttributes *)initialLayoutAttributesForAppearingItemAtIndexPath:(NSIndexPath *)indexPath;
- (nullable UICollectionViewLayoutAttributes *)finalLayoutAttributesForDisappearingItemAtIndexPath:(NSIndexPath *)indexPath;
- (BOOL)shouldInvalidateLayoutForBoundsChange:(CGRect)newBounds;
- (BOOL)shouldInvalidateLayoutForPreferredLayoutAttributes:(UICollectionViewLayoutAttributes *)preferred withOriginalAttributes:(UICollectionViewLayoutAttributes *)original;
- (CGPoint)targetContentOffsetForProposedContentOffset:(CGPoint)proposed withScrollingVelocity:(CGPoint)velocity;
- (void)registerClass:(nullable Class)viewClass forDecorationViewOfKind:(NSString *)kind;
@end

@interface UICollectionViewFlowLayout : UICollectionViewLayout
@property(nonatomic) CGFloat minimumLineSpacing, minimumInteritemSpacing;
@property(nonatomic) CGSize itemSize, estimatedItemSize, headerReferenceSize, footerReferenceSize;
@property(nonatomic) UIEdgeInsets sectionInset;
@property(nonatomic) UICollectionViewScrollDirection scrollDirection;
@property(nonatomic) BOOL sectionHeadersPinToVisibleBounds, sectionFootersPinToVisibleBounds;
@end

typedef void (^UICollectionViewLayoutInteractiveTransitionCompletion)(BOOL completed, BOOL finished);
/// Between two layouts, by its progress.
@interface UICollectionViewTransitionLayout : UICollectionViewLayout
- (instancetype)initWithCurrentLayout:(UICollectionViewLayout *)currentLayout nextLayout:(UICollectionViewLayout *)newLayout;
@property(nonatomic) CGFloat transitionProgress;
@property(nonatomic, readonly) UICollectionViewLayout *currentLayout, *nextLayout;
- (void)updateValue:(CGFloat)value forAnimatedKey:(NSString *)key;
- (CGFloat)valueForAnimatedKey:(NSString *)key;
@end

#pragma mark Cells
@interface UICollectionReusableView : UIView
@property(nullable, nonatomic, readonly, copy) NSString *reuseIdentifier;
- (void)prepareForReuse;
- (void)applyLayoutAttributes:(UICollectionViewLayoutAttributes *)attributes;
- (UICollectionViewLayoutAttributes *)preferredLayoutAttributesFittingAttributes:(UICollectionViewLayoutAttributes *)attributes;
@end

@interface UICellConfigurationState : NSObject <NSCopying>
@property(nonatomic, readonly) UITraitCollection *traitCollection;
@property(nonatomic, getter=isDisabled) BOOL disabled;
@property(nonatomic, getter=isHighlighted) BOOL highlighted;
@property(nonatomic, getter=isSelected) BOOL selected;
@property(nonatomic, getter=isFocused) BOOL focused;
@property(nonatomic, getter=isEditing) BOOL editing;
@property(nonatomic, getter=isSwiped) BOOL swiped;
@end

@interface UIBackgroundConfiguration : NSObject <NSCopying>
+ (instancetype)clearConfiguration;
+ (instancetype)listPlainCellConfiguration;
+ (instancetype)listGroupedCellConfiguration;
@property(nullable, nonatomic, strong) UIView *customView;
/// Shown where there is no customView.
@property(nullable, nonatomic, strong) UIImage *image;
@property(nonatomic) UIViewContentMode imageContentMode;
@property(nonatomic) CGFloat cornerRadius;
@property(nonatomic) NSDirectionalEdgeInsets backgroundInsets;
@property(nullable, nonatomic, strong) UIColor *backgroundColor;
@property(nullable, nonatomic, strong) UIColor *strokeColor;
@property(nonatomic) CGFloat strokeWidth;
@end

@interface UICollectionViewCell : UICollectionReusableView
@property(nonatomic, readonly) UIView *contentView;
@property(nullable, nonatomic, strong) UIView *backgroundView, *selectedBackgroundView;
@property(nonatomic, getter=isSelected) BOOL selected;
@property(nonatomic, getter=isHighlighted) BOOL highlighted;
@property(nullable, nonatomic, copy) id<UIContentConfiguration> contentConfiguration;
@property(nullable, nonatomic, copy) UIBackgroundConfiguration *backgroundConfiguration;
@property(nonatomic, readonly) UICellConfigurationState *configurationState;
@property(nullable, nonatomic, copy) void (^configurationUpdateHandler)(__kindof UICollectionViewCell *cell, UICellConfigurationState *state);
- (void)setNeedsUpdateConfiguration;
- (void)updateConfigurationUsingState:(UICellConfigurationState *)state;
@end

@interface UICollectionViewCellRegistration : NSObject
+ (instancetype)registrationWithCellClass:(Class)cellClass configurationHandler:(void (^)(__kindof UICollectionViewCell *cell, NSIndexPath *indexPath, id item))handler;
@end
@interface UICollectionViewSupplementaryRegistration : NSObject
+ (instancetype)registrationWithSupplementaryClass:(Class)viewClass elementKind:(NSString *)kind configurationHandler:(void (^)(__kindof UICollectionReusableView *view, NSString *kind, NSIndexPath *indexPath))handler;
@end

#pragma mark Collection view
@protocol UICollectionViewDataSource <NSObject>
- (NSInteger)collectionView:(UICollectionView *)collectionView numberOfItemsInSection:(NSInteger)section;
- (__kindof UICollectionViewCell *)collectionView:(UICollectionView *)collectionView cellForItemAtIndexPath:(NSIndexPath *)indexPath;
@optional
- (NSInteger)numberOfSectionsInCollectionView:(UICollectionView *)collectionView;
- (UICollectionReusableView *)collectionView:(UICollectionView *)collectionView viewForSupplementaryElementOfKind:(NSString *)kind atIndexPath:(NSIndexPath *)indexPath;
- (BOOL)collectionView:(UICollectionView *)collectionView canMoveItemAtIndexPath:(NSIndexPath *)indexPath;
- (void)collectionView:(UICollectionView *)collectionView moveItemAtIndexPath:(NSIndexPath *)from toIndexPath:(NSIndexPath *)to;
/// Letters down the right side, and the item each one goes to.
- (nullable NSArray<NSString *> *)indexTitlesForCollectionView:(UICollectionView *)collectionView NS_SWIFT_NAME(indexTitles(for:));
- (NSIndexPath *)collectionView:(UICollectionView *)collectionView indexPathForIndexTitle:(NSString *)title atIndex:(NSInteger)index;
@end
/// Hears about items a screen before they are shown.
@protocol UICollectionViewDataSourcePrefetching <NSObject>
- (void)collectionView:(UICollectionView *)collectionView prefetchItemsAtIndexPaths:(NSArray<NSIndexPath *> *)indexPaths;
@optional
- (void)collectionView:(UICollectionView *)collectionView cancelPrefetchingForItemsAtIndexPaths:(NSArray<NSIndexPath *> *)indexPaths;
@end
@protocol UICollectionViewDelegate <UIScrollViewDelegate>
@optional
- (UICollectionViewTransitionLayout *)collectionView:(UICollectionView *)collectionView transitionLayoutForOldLayout:(UICollectionViewLayout *)fromLayout newLayout:(UICollectionViewLayout *)toLayout;
- (BOOL)collectionView:(UICollectionView *)collectionView shouldHighlightItemAtIndexPath:(NSIndexPath *)indexPath;
- (void)collectionView:(UICollectionView *)collectionView didHighlightItemAtIndexPath:(NSIndexPath *)indexPath;
- (void)collectionView:(UICollectionView *)collectionView didUnhighlightItemAtIndexPath:(NSIndexPath *)indexPath;
- (BOOL)collectionView:(UICollectionView *)collectionView shouldSelectItemAtIndexPath:(NSIndexPath *)indexPath;
- (BOOL)collectionView:(UICollectionView *)collectionView shouldDeselectItemAtIndexPath:(NSIndexPath *)indexPath;
- (void)collectionView:(UICollectionView *)collectionView didSelectItemAtIndexPath:(NSIndexPath *)indexPath;
/// The menu that opens when an item is held. The second is the older way, for one item.
- (nullable UIContextMenuConfiguration *)collectionView:(UICollectionView *)collectionView contextMenuConfigurationForItemsAtIndexPaths:(NSArray<NSIndexPath *> *)indexPaths point:(CGPoint)point;
- (nullable UIContextMenuConfiguration *)collectionView:(UICollectionView *)collectionView contextMenuConfigurationForItemAtIndexPath:(NSIndexPath *)indexPath point:(CGPoint)point;
- (void)collectionView:(UICollectionView *)collectionView willPerformPreviewActionForMenuWithConfiguration:(UIContextMenuConfiguration *)configuration animator:(id<UIContextMenuInteractionCommitAnimating>)animator;
- (void)collectionView:(UICollectionView *)collectionView didDeselectItemAtIndexPath:(NSIndexPath *)indexPath;
- (void)collectionView:(UICollectionView *)collectionView willDisplayCell:(UICollectionViewCell *)cell forItemAtIndexPath:(NSIndexPath *)indexPath;
- (void)collectionView:(UICollectionView *)collectionView willDisplaySupplementaryView:(UICollectionReusableView *)view forElementKind:(NSString *)kind atIndexPath:(NSIndexPath *)indexPath;
- (void)collectionView:(UICollectionView *)collectionView didEndDisplayingSupplementaryView:(UICollectionReusableView *)view forElementOfKind:(NSString *)kind atIndexPath:(NSIndexPath *)indexPath;
/// A tap, unlike a selection made while editing.
- (BOOL)collectionView:(UICollectionView *)collectionView canPerformPrimaryActionForItemAtIndexPath:(NSIndexPath *)indexPath;
- (void)collectionView:(UICollectionView *)collectionView performPrimaryActionForItemAtIndexPath:(NSIndexPath *)indexPath;
- (BOOL)collectionView:(UICollectionView *)collectionView canEditItemAtIndexPath:(NSIndexPath *)indexPath;
- (CGPoint)collectionView:(UICollectionView *)collectionView targetContentOffsetForProposedContentOffset:(CGPoint)proposed;
/// Where a dragged item may go. The second is the older one.
- (NSIndexPath *)collectionView:(UICollectionView *)collectionView targetIndexPathForMoveOfItemFromOriginalIndexPath:(NSIndexPath *)original atCurrentIndexPath:(NSIndexPath *)current toProposedIndexPath:(NSIndexPath *)proposed;
- (NSIndexPath *)collectionView:(UICollectionView *)collectionView targetIndexPathForMoveFromItemAtIndexPath:(NSIndexPath *)current toProposedIndexPath:(NSIndexPath *)proposed;
- (void)collectionView:(UICollectionView *)collectionView didEndDisplayingCell:(UICollectionViewCell *)cell forItemAtIndexPath:(NSIndexPath *)indexPath;
@end
@protocol UICollectionViewDelegateFlowLayout <UICollectionViewDelegate>
@optional
- (CGSize)collectionView:(UICollectionView *)collectionView layout:(UICollectionViewLayout *)layout sizeForItemAtIndexPath:(NSIndexPath *)indexPath;
- (UIEdgeInsets)collectionView:(UICollectionView *)collectionView layout:(UICollectionViewLayout *)layout insetForSectionAtIndex:(NSInteger)section;
- (CGFloat)collectionView:(UICollectionView *)collectionView layout:(UICollectionViewLayout *)layout minimumLineSpacingForSectionAtIndex:(NSInteger)section;
- (CGFloat)collectionView:(UICollectionView *)collectionView layout:(UICollectionViewLayout *)layout minimumInteritemSpacingForSectionAtIndex:(NSInteger)section;
- (CGSize)collectionView:(UICollectionView *)collectionView layout:(UICollectionViewLayout *)layout referenceSizeForHeaderInSection:(NSInteger)section;
- (CGSize)collectionView:(UICollectionView *)collectionView layout:(UICollectionViewLayout *)layout referenceSizeForFooterInSection:(NSInteger)section;
@end

typedef NS_ENUM(NSInteger, UICollectionViewSelfSizingInvalidation) { UICollectionViewSelfSizingInvalidationDisabled, UICollectionViewSelfSizingInvalidationEnabled, UICollectionViewSelfSizingInvalidationEnabledIncludingConstraints };
@interface UICollectionView : UIScrollView
- (instancetype)initWithFrame:(CGRect)frame collectionViewLayout:(UICollectionViewLayout *)layout NS_DESIGNATED_INITIALIZER;
@property(nonatomic, strong) UICollectionViewLayout *collectionViewLayout;
@property(nullable, nonatomic, weak) id<UICollectionViewDataSource> dataSource;
@property(nullable, nonatomic, weak) id<UICollectionViewDelegate> delegate;
@property(nullable, nonatomic, strong) UIView *backgroundView;
@property(nonatomic) BOOL allowsSelection, allowsMultipleSelection, allowsSelectionDuringEditing, allowsMultipleSelectionDuringEditing;
@property(nonatomic, getter=isEditing) BOOL editing;
@property(nullable, nonatomic, weak) id<UICollectionViewDataSourcePrefetching> prefetchDataSource;
@property(nonatomic, getter=isPrefetchingEnabled) BOOL prefetchingEnabled;
/// Kept, but without effect here.
@property(nonatomic) UICollectionViewSelfSizingInvalidation selfSizingInvalidation;
@property(nonatomic) BOOL selectionFollowsFocus, allowsFocus, allowsFocusDuringEditing, remembersLastFocusedIndexPath;
@property(nonatomic, readonly) BOOL hasUncommittedUpdates;
/// Drags an item to another place, usually from a long press. The data source hears once, at the end.
- (BOOL)beginInteractiveMovementForItemAtIndexPath:(NSIndexPath *)indexPath;
- (void)updateInteractiveMovementTargetPosition:(CGPoint)position;
- (void)endInteractiveMovement;
- (void)cancelInteractiveMovement;
@property(nonatomic, readonly) NSInteger numberOfSections;
@property(nullable, nonatomic, readonly) NSArray<NSIndexPath *> *indexPathsForSelectedItems;
@property(nonatomic, readonly) NSArray<__kindof UICollectionViewCell *> *visibleCells;
@property(nonatomic, readonly) NSArray<NSIndexPath *> *indexPathsForVisibleItems;
- (NSInteger)numberOfItemsInSection:(NSInteger)section;
- (void)registerClass:(nullable Class)cellClass forCellWithReuseIdentifier:(NSString *)identifier;
- (void)registerNib:(nullable UINib *)nib forCellWithReuseIdentifier:(NSString *)identifier;
- (void)registerClass:(nullable Class)viewClass forSupplementaryViewOfKind:(NSString *)kind withReuseIdentifier:(NSString *)identifier;
- (void)registerNib:(nullable UINib *)nib forSupplementaryViewOfKind:(NSString *)kind withReuseIdentifier:(NSString *)identifier;
- (__kindof UICollectionViewCell *)dequeueReusableCellWithReuseIdentifier:(NSString *)identifier forIndexPath:(NSIndexPath *)indexPath;
- (__kindof UICollectionReusableView *)dequeueReusableSupplementaryViewOfKind:(NSString *)kind withReuseIdentifier:(NSString *)identifier forIndexPath:(NSIndexPath *)indexPath;
- (__kindof UICollectionViewCell *)dequeueConfiguredReusableCellWithRegistration:(UICollectionViewCellRegistration *)registration forIndexPath:(NSIndexPath *)indexPath item:(id)item;
- (__kindof UICollectionReusableView *)dequeueConfiguredReusableSupplementaryViewWithRegistration:(UICollectionViewSupplementaryRegistration *)registration forIndexPath:(NSIndexPath *)indexPath;
- (nullable UICollectionViewCell *)cellForItemAtIndexPath:(NSIndexPath *)indexPath;
- (nullable UICollectionReusableView *)supplementaryViewForElementKind:(NSString *)kind atIndexPath:(NSIndexPath *)indexPath;
- (NSArray<UICollectionReusableView *> *)visibleSupplementaryViewsOfKind:(NSString *)kind;
- (NSArray<NSIndexPath *> *)indexPathsForVisibleSupplementaryElementsOfKind:(NSString *)kind;
- (nullable UICollectionViewLayoutAttributes *)layoutAttributesForSupplementaryElementOfKind:(NSString *)kind atIndexPath:(NSIndexPath *)indexPath;
- (nullable NSIndexPath *)indexPathForCell:(UICollectionViewCell *)cell;
- (nullable NSIndexPath *)indexPathForItemAtPoint:(CGPoint)point;
- (nullable UICollectionViewLayoutAttributes *)layoutAttributesForItemAtIndexPath:(NSIndexPath *)indexPath;
- (void)selectItemAtIndexPath:(nullable NSIndexPath *)indexPath animated:(BOOL)animated scrollPosition:(UICollectionViewScrollPosition)position;
- (void)deselectItemAtIndexPath:(NSIndexPath *)indexPath animated:(BOOL)animated;
- (void)scrollToItemAtIndexPath:(NSIndexPath *)indexPath atScrollPosition:(UICollectionViewScrollPosition)position animated:(BOOL)animated;
- (void)setCollectionViewLayout:(UICollectionViewLayout *)layout animated:(BOOL)animated;
- (void)setCollectionViewLayout:(UICollectionViewLayout *)layout animated:(BOOL)animated completion:(void (^_Nullable)(BOOL finished))completion;
/// Set the returned layout's transitionProgress by hand, then finish or cancel.
- (UICollectionViewTransitionLayout *)startInteractiveTransitionToCollectionViewLayout:(UICollectionViewLayout *)layout completion:(nullable UICollectionViewLayoutInteractiveTransitionCompletion)completion;
- (void)finishInteractiveTransition;
- (void)cancelInteractiveTransition;
- (void)reloadData;
- (void)insertSections:(NSIndexSet *)sections;
- (void)deleteSections:(NSIndexSet *)sections;
- (void)reloadSections:(NSIndexSet *)sections;
- (void)moveSection:(NSInteger)section toSection:(NSInteger)newSection;
- (void)insertItemsAtIndexPaths:(NSArray<NSIndexPath *> *)indexPaths;
- (void)deleteItemsAtIndexPaths:(NSArray<NSIndexPath *> *)indexPaths;
- (void)reloadItemsAtIndexPaths:(NSArray<NSIndexPath *> *)indexPaths;
- (void)reconfigureItemsAtIndexPaths:(NSArray<NSIndexPath *> *)indexPaths;
- (void)moveItemAtIndexPath:(NSIndexPath *)indexPath toIndexPath:(NSIndexPath *)newIndexPath;
- (void)performBatchUpdates:(void (NS_NOESCAPE ^ _Nullable)(void))updates completion:(void (^_Nullable)(BOOL finished))completion;
@end

@interface UICollectionViewController : UIViewController <UICollectionViewDataSource, UICollectionViewDelegate>
- (instancetype)initWithCollectionViewLayout:(UICollectionViewLayout *)layout;
@property(null_resettable, nonatomic, strong) UICollectionView *collectionView;
@property(nonatomic, readonly) UICollectionViewLayout *collectionViewLayout;
@property(nonatomic) BOOL clearsSelectionOnViewWillAppear;
/// Holding an item drags it, when the data source can move items.
@property(nonatomic) BOOL installsStandardGestureForInteractiveMovement;
@end
NS_ASSUME_NONNULL_END
