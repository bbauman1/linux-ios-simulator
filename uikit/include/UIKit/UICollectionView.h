#pragma once
#import <UIKit/UIScrollView.h>
#import <UIKit/UITableView.h>
#import <UIKit/UIContentConfiguration.h>
#import <UIKit/UIViewController.h>
#import <UIKit/UIContextMenuInteraction.h>
NS_ASSUME_NONNULL_BEGIN
@class UIVisualEffect, UICollectionView, UICollectionViewLayout, UICollectionViewCell, UICollectionReusableView, UINib;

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
- (void)registerNib:(nullable UINib *)nib forDecorationViewOfKind:(NSString *)kind;
- (nullable UICollectionViewLayoutAttributes *)initialLayoutAttributesForAppearingDecorationElementOfKind:(NSString *)kind atIndexPath:(NSIndexPath *)indexPath;
- (nullable UICollectionViewLayoutAttributes *)finalLayoutAttributesForDisappearingDecorationElementOfKind:(NSString *)kind atIndexPath:(NSIndexPath *)indexPath;
/// Around a change of the view's size, with the old bounds; the second runs inside the animation if there is one.
- (void)prepareForAnimatedBoundsChange:(CGRect)oldBounds;
- (void)finalizeAnimatedBoundsChange;
/// Around a change from one layout to another.
- (void)prepareForTransitionToLayout:(UICollectionViewLayout *)newLayout NS_SWIFT_NAME(prepareForTransition(to:));
- (void)prepareForTransitionFromLayout:(UICollectionViewLayout *)oldLayout NS_SWIFT_NAME(prepareForTransition(from:));
- (void)finalizeLayoutTransition;
/// While an item is dragged, and when it is put down.
- (UICollectionViewLayoutInvalidationContext *)invalidationContextForInteractivelyMovingItems:(NSArray<NSIndexPath *> *)targetIndexPaths withTargetPosition:(CGPoint)targetPosition previousIndexPaths:(NSArray<NSIndexPath *> *)previousIndexPaths previousPosition:(CGPoint)previousPosition;
- (UICollectionViewLayoutInvalidationContext *)invalidationContextForEndingInteractiveMovementOfItemsToFinalIndexPaths:(NSArray<NSIndexPath *> *)indexPaths previousIndexPaths:(NSArray<NSIndexPath *> *)previousIndexPaths movementCancelled:(BOOL)movementCancelled;
/// For layouts to override. Nothing asks them: the views follow what `layoutAttributesForElementsInRect:` gives.
- (NSArray<NSIndexPath *> *)indexPathsToDeleteForSupplementaryViewOfKind:(NSString *)kind;
- (NSArray<NSIndexPath *> *)indexPathsToDeleteForDecorationViewOfKind:(NSString *)kind;
- (NSArray<NSIndexPath *> *)indexPathsToInsertForSupplementaryViewOfKind:(NSString *)kind;
- (NSArray<NSIndexPath *> *)indexPathsToInsertForDecorationViewOfKind:(NSString *)kind;
/// The direction the layout was written in: the device's.
@property(nonatomic, readonly) UIUserInterfaceLayoutDirection developmentLayoutDirection;
@end
typedef NS_ENUM(NSInteger, UICollectionViewFlowLayoutSectionInsetReference) { UICollectionViewFlowLayoutSectionInsetFromContentInset, UICollectionViewFlowLayoutSectionInsetFromSafeArea, UICollectionViewFlowLayoutSectionInsetFromLayoutMargins };

@interface UICollectionViewFlowLayout : UICollectionViewLayout
@property(nonatomic) CGFloat minimumLineSpacing, minimumInteritemSpacing;
@property(nonatomic) CGSize itemSize, estimatedItemSize, headerReferenceSize, footerReferenceSize;
@property(nonatomic) UIEdgeInsets sectionInset;
/// What the sides of `sectionInset` are measured from.
@property(nonatomic) UICollectionViewFlowLayoutSectionInsetReference sectionInsetReference;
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
/// Around a change of the collection view's layout.
- (void)willTransitionFromLayout:(UICollectionViewLayout *)oldLayout toLayout:(UICollectionViewLayout *)newLayout NS_SWIFT_NAME(willTransition(from:to:));
- (void)didTransitionFromLayout:(UICollectionViewLayout *)oldLayout toLayout:(UICollectionViewLayout *)newLayout NS_SWIFT_NAME(didTransition(from:to:));
- (UICollectionViewLayoutAttributes *)preferredLayoutAttributesFittingAttributes:(UICollectionViewLayoutAttributes *)attributes;
@end

typedef NS_ENUM(NSInteger, UICellConfigurationDragState) { UICellConfigurationDragStateNone, UICellConfigurationDragStateLifting, UICellConfigurationDragStateDragging };
typedef NS_ENUM(NSInteger, UICellConfigurationDropState) { UICellConfigurationDropStateNone, UICellConfigurationDropStateNotTargeted, UICellConfigurationDropStateTargeted };
/// Of headers and footers.
@interface UIViewConfigurationState : NSObject <NSCopying>
- (instancetype)initWithTraitCollection:(UITraitCollection *)traitCollection;
@property(nonatomic, readonly) UITraitCollection *traitCollection;
@property(nonatomic, getter=isDisabled) BOOL disabled;
@property(nonatomic, getter=isHighlighted) BOOL highlighted;
@property(nonatomic, getter=isSelected) BOOL selected;
@property(nonatomic, getter=isFocused) BOOL focused;
@property(nonatomic, getter=isPinned) BOOL pinned;
- (nullable id)customStateForKey:(UIConfigurationStateCustomKey)key;
- (void)setCustomState:(nullable id)customState forKey:(UIConfigurationStateCustomKey)key;
@end
@interface UICellConfigurationState : NSObject <NSCopying>
- (instancetype)initWithTraitCollection:(UITraitCollection *)traitCollection;
@property(nonatomic, readonly) UITraitCollection *traitCollection;
@property(nonatomic, getter=isDisabled) BOOL disabled;
@property(nonatomic, getter=isHighlighted) BOOL highlighted;
@property(nonatomic, getter=isSelected) BOOL selected;
@property(nonatomic, getter=isFocused) BOOL focused;
@property(nonatomic, getter=isEditing) BOOL editing;
@property(nonatomic, getter=isSwiped) BOOL swiped;
/// Cells don't set these.
@property(nonatomic, getter=isPinned) BOOL pinned;
@property(nonatomic, getter=isExpanded) BOOL expanded;
@property(nonatomic, getter=isReordering) BOOL reordering;
@property(nonatomic) UICellConfigurationDragState cellDragState;
@property(nonatomic) UICellConfigurationDropState cellDropState;
- (nullable id)customStateForKey:(UIConfigurationStateCustomKey)key;
- (void)setCustomState:(nullable id)customState forKey:(UIConfigurationStateCustomKey)key;
@end

@interface UIViewConfigurationState (UIConfigurationState) <UIConfigurationState>
@end
@interface UICellConfigurationState (UIConfigurationState) <UIConfigurationState>
@end
/// A shadow around a background. None is seen until it has an opacity.
@interface UIShadowProperties : NSObject <NSCopying>
@property(nonatomic, strong) UIColor *color;
@property(nonatomic) CGFloat opacity, radius;
@property(nonatomic) CGSize offset;
@property(nullable, nonatomic, copy) UIBezierPath *path;
@end
@interface UIBackgroundConfiguration : NSObject <NSCopying>
@property(nonatomic, readonly) UIShadowProperties *shadowProperties;
+ (instancetype)clearConfiguration;
+ (instancetype)listPlainCellConfiguration;
+ (instancetype)listGroupedCellConfiguration;
+ (instancetype)listSidebarCellConfiguration;
+ (instancetype)listAccompaniedSidebarCellConfiguration;
+ (instancetype)listSidebarHeaderConfiguration;
/// The look of the list that the cell or header is in.
+ (instancetype)listCellConfiguration;
+ (instancetype)listHeaderConfiguration;
+ (instancetype)listFooterConfiguration;
+ (instancetype)listPlainHeaderFooterConfiguration;
+ (instancetype)listGroupedHeaderFooterConfiguration;
/// A colour that the app hasn't chosen becomes gray for a selected or highlighted cell.
- (instancetype)updatedConfigurationForState:(id<UIConfigurationState>)state NS_SWIFT_UNAVAILABLE("updated(for:) is written in Swift");
- (UIBackgroundConfiguration *)simUpdatedWhenOn:(BOOL)on;
@property(nullable, nonatomic, strong) UIView *customView;
/// Shown where there is no customView.
@property(nullable, nonatomic, strong) UIImage *image;
@property(nonatomic) UIViewContentMode imageContentMode;
@property(nonatomic) CGFloat cornerRadius;
@property(nonatomic) NSDirectionalEdgeInsets backgroundInsets;
/// Where the insets start from the view's margins rather than from its edges.
@property(nonatomic) NSDirectionalRectEdge edgesAddingLayoutMarginsToBackgroundInsets;
@property(nullable, nonatomic, strong) UIColor *backgroundColor;
@property(nullable, nonatomic, strong) UIColor *strokeColor;
@property(nonatomic) CGFloat strokeWidth;
/// How far the line is outside the background.
@property(nonatomic) CGFloat strokeOutset;
@property(nullable, nonatomic, copy) UIVisualEffect *visualEffect;
@property(nullable, nonatomic, copy) UIConfigurationColorTransformer backgroundColorTransformer, strokeColorTransformer;
/// The colour after the transformer, and the view's tint where there is no colour.
- (UIColor *)resolvedBackgroundColorForTintColor:(UIColor *)tintColor;
- (UIColor *)resolvedStrokeColorForTintColor:(UIColor *)tintColor;
@end

typedef NS_ENUM(NSInteger, UICollectionViewCellDragState) { UICollectionViewCellDragStateNone, UICollectionViewCellDragStateLifting, UICollectionViewCellDragStateDragging } NS_SWIFT_NAME(UICollectionViewCell.DragState);
@interface UICollectionViewCell : UICollectionReusableView
/// Nothing calls it yet.
- (void)dragStateDidChange:(UICollectionViewCellDragState)dragState;
@property(nonatomic, readonly) UIView *contentView;
@property(nullable, nonatomic, strong) UIView *backgroundView, *selectedBackgroundView;
@property(nonatomic, getter=isSelected) BOOL selected;
@property(nonatomic, getter=isHighlighted) BOOL highlighted;
@property(nullable, nonatomic, copy) id<UIContentConfiguration> contentConfiguration;
@property(nullable, nonatomic, copy) UIBackgroundConfiguration *backgroundConfiguration;
@property(nonatomic, readonly) UICellConfigurationState *configurationState;
@property(nullable, nonatomic, copy) void (^configurationUpdateHandler)(__kindof UICollectionViewCell *cell, UICellConfigurationState *state);
/// The update comes before the next layout.
- (void)setNeedsUpdateConfiguration;
- (void)updateConfigurationUsingState:(UICellConfigurationState *)state;
/// On at first: a configuration is updated for the cell's state by itself.
@property(nonatomic) BOOL automaticallyUpdatesContentConfiguration, automaticallyUpdatesBackgroundConfiguration;
- (UIBackgroundConfiguration *)defaultBackgroundConfiguration;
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
@class UIFocusAnimationCoordinator, UICollectionViewFocusUpdateContext;
@protocol UICollectionViewDelegate <UIScrollViewDelegate>
@optional
/// Focus is moved with a keyboard or a remote control. Nothing here moves it, so these aren't called.
- (BOOL)collectionView:(UICollectionView *)collectionView canFocusItemAtIndexPath:(NSIndexPath *)indexPath NS_SWIFT_NAME(collectionView(_:canFocusItemAt:));
- (BOOL)collectionView:(UICollectionView *)collectionView selectionFollowsFocusForItemAtIndexPath:(NSIndexPath *)indexPath NS_SWIFT_NAME(collectionView(_:selectionFollowsFocusForItemAt:));
- (BOOL)collectionView:(UICollectionView *)collectionView shouldUpdateFocusInContext:(UICollectionViewFocusUpdateContext *)context NS_SWIFT_NAME(collectionView(_:shouldUpdateFocusIn:));
- (void)collectionView:(UICollectionView *)collectionView didUpdateFocusInContext:(UICollectionViewFocusUpdateContext *)context withAnimationCoordinator:(UIFocusAnimationCoordinator *)coordinator NS_SWIFT_NAME(collectionView(_:didUpdateFocusIn:with:));
- (nullable NSIndexPath *)indexPathForPreferredFocusedViewInCollectionView:(UICollectionView *)collectionView NS_SWIFT_NAME(indexPathForPreferredFocusedView(in:));
- (UICollectionViewTransitionLayout *)collectionView:(UICollectionView *)collectionView transitionLayoutForOldLayout:(UICollectionViewLayout *)fromLayout newLayout:(UICollectionViewLayout *)toLayout;
/// The menu before context menus. Nothing opens it, as on newer versions of iOS.
- (BOOL)collectionView:(UICollectionView *)collectionView shouldShowMenuForItemAtIndexPath:(NSIndexPath *)indexPath;
- (BOOL)collectionView:(UICollectionView *)collectionView canPerformAction:(SEL)action forItemAtIndexPath:(NSIndexPath *)indexPath withSender:(nullable id)sender;
- (void)collectionView:(UICollectionView *)collectionView performAction:(SEL)action forItemAtIndexPath:(NSIndexPath *)indexPath withSender:(nullable id)sender;
- (BOOL)collectionView:(UICollectionView *)collectionView shouldHighlightItemAtIndexPath:(NSIndexPath *)indexPath;
- (void)collectionView:(UICollectionView *)collectionView didHighlightItemAtIndexPath:(NSIndexPath *)indexPath;
- (void)collectionView:(UICollectionView *)collectionView didUnhighlightItemAtIndexPath:(NSIndexPath *)indexPath;
- (BOOL)collectionView:(UICollectionView *)collectionView shouldSelectItemAtIndexPath:(NSIndexPath *)indexPath;
- (BOOL)collectionView:(UICollectionView *)collectionView shouldDeselectItemAtIndexPath:(NSIndexPath *)indexPath;
- (void)collectionView:(UICollectionView *)collectionView didSelectItemAtIndexPath:(NSIndexPath *)indexPath;
/// The menu that opens when an item is held. The second is the older way, for one item.
- (nullable UIContextMenuConfiguration *)collectionView:(UICollectionView *)collectionView contextMenuConfigurationForItemsAtIndexPaths:(NSArray<NSIndexPath *> *)indexPaths point:(CGPoint)point;
- (nullable UIContextMenuConfiguration *)collectionView:(UICollectionView *)collectionView contextMenuConfigurationForItemAtIndexPath:(NSIndexPath *)indexPath point:(CGPoint)point;
- (nullable UITargetedPreview *)collectionView:(UICollectionView *)collectionView contextMenuConfiguration:(UIContextMenuConfiguration *)configuration highlightPreviewForItemAtIndexPath:(NSIndexPath *)indexPath NS_SWIFT_NAME(collectionView(_:contextMenuConfiguration:highlightPreviewForItemAt:));
/// Never asked for: a menu here closes toward the view that it came from.
- (nullable UITargetedPreview *)collectionView:(UICollectionView *)collectionView contextMenuConfiguration:(UIContextMenuConfiguration *)configuration dismissalPreviewForItemAtIndexPath:(NSIndexPath *)indexPath NS_SWIFT_NAME(collectionView(_:contextMenuConfiguration:dismissalPreviewForItemAt:));
- (void)collectionView:(UICollectionView *)collectionView willDisplayContextMenuWithConfiguration:(UIContextMenuConfiguration *)configuration animator:(nullable id<UIContextMenuInteractionAnimating>)animator NS_SWIFT_NAME(collectionView(_:willDisplayContextMenu:animator:));
- (void)collectionView:(UICollectionView *)collectionView willEndContextMenuInteractionWithConfiguration:(UIContextMenuConfiguration *)configuration animator:(nullable id<UIContextMenuInteractionAnimating>)animator NS_SWIFT_NAME(collectionView(_:willEndContextMenuInteraction:animator:));
- (void)collectionView:(UICollectionView *)collectionView willPerformPreviewActionForMenuWithConfiguration:(UIContextMenuConfiguration *)configuration animator:(id<UIContextMenuInteractionCommitAnimating>)animator;
- (void)collectionView:(UICollectionView *)collectionView didDeselectItemAtIndexPath:(NSIndexPath *)indexPath;
/// Whether two fingers that move over the list, or one over the circles while it is edited, select items. Usually the app starts
/// editing in the second method. The list doesn't scroll by itself meanwhile.
- (BOOL)collectionView:(UICollectionView *)collectionView shouldBeginMultipleSelectionInteractionAtIndexPath:(NSIndexPath *)indexPath NS_SWIFT_NAME(collectionView(_:shouldBeginMultipleSelectionInteractionAt:));
- (void)collectionView:(UICollectionView *)collectionView didBeginMultipleSelectionInteractionAtIndexPath:(NSIndexPath *)indexPath NS_SWIFT_NAME(collectionView(_:didBeginMultipleSelectionInteractionAt:));
- (void)collectionViewDidEndMultipleSelectionInteraction:(UICollectionView *)collectionView NS_SWIFT_NAME(collectionViewDidEndMultipleSelectionInteraction(_:));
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
#ifdef __swift__
- (instancetype)initWithFrame:(CGRect)frame;  // a convenience here, so that a subclass writes its own without `override`
#endif
@property(nonatomic, strong) UICollectionViewLayout *collectionViewLayout;
@property(nullable, nonatomic, weak) id<UICollectionViewDataSource> dataSource;
@property(nullable, nonatomic, weak) id<UICollectionViewDelegate> delegate;
@property(nullable, nonatomic, strong) UIView *backgroundView;
- (nullable NSIndexPath *)indexPathForSupplementaryView:(UICollectionReusableView *)supplementaryView;
/// Nil while the delegate has no menus.
@property(nullable, nonatomic, readonly, strong) UIContextMenuInteraction *contextMenuInteraction;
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
