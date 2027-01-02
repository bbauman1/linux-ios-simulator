#pragma once
#import <UIKit/UICollectionView.h>
#import <UIKit/UIDynamicAnimator.h>
NS_ASSUME_NONNULL_BEGIN
typedef NS_ENUM(NSInteger, UICollectionLayoutSectionOrthogonalScrollingBehavior) {
  UICollectionLayoutSectionOrthogonalScrollingBehaviorNone, UICollectionLayoutSectionOrthogonalScrollingBehaviorContinuous,
  UICollectionLayoutSectionOrthogonalScrollingBehaviorContinuousGroupLeadingBoundary, UICollectionLayoutSectionOrthogonalScrollingBehaviorPaging,
  UICollectionLayoutSectionOrthogonalScrollingBehaviorGroupPaging, UICollectionLayoutSectionOrthogonalScrollingBehaviorGroupPagingCentered,
};
typedef NS_ENUM(NSInteger, NSRectAlignment) {
  NSRectAlignmentNone, NSRectAlignmentTop, NSRectAlignmentTopLeading, NSRectAlignmentLeading, NSRectAlignmentBottomLeading,
  NSRectAlignmentBottom, NSRectAlignmentBottomTrailing, NSRectAlignmentTrailing, NSRectAlignmentTopTrailing,
};
@protocol NSCollectionLayoutContainer <NSObject>
@property(nonatomic, readonly) CGSize contentSize, effectiveContentSize;
@property(nonatomic, readonly) NSDirectionalEdgeInsets contentInsets, effectiveContentInsets;
@end
@protocol NSCollectionLayoutEnvironment <NSObject>
@property(nonatomic, readonly) id<NSCollectionLayoutContainer> container;
@property(nonatomic, readonly) UITraitCollection *traitCollection;
@end

@interface NSCollectionLayoutDimension : NSObject <NSCopying>
+ (instancetype)fractionalWidthDimension:(CGFloat)fraction;
+ (instancetype)fractionalHeightDimension:(CGFloat)fraction;
+ (instancetype)absoluteDimension:(CGFloat)points;
+ (instancetype)estimatedDimension:(CGFloat)points;
+ (instancetype)uniformAcrossSiblingsWithEstimate:(CGFloat)points;  // each asks for its own size, and all in a group get the largest
@property(nonatomic, readonly) BOOL isFractionalWidth, isFractionalHeight, isAbsolute, isEstimated, isUniformAcrossSiblings;
@property(nonatomic, readonly) CGFloat dimension;
@end
@interface NSCollectionLayoutSize : NSObject <NSCopying>
+ (instancetype)sizeWithWidthDimension:(NSCollectionLayoutDimension *)width heightDimension:(NSCollectionLayoutDimension *)height;
@property(nonatomic, readonly) NSCollectionLayoutDimension *widthDimension, *heightDimension;
@end
@interface NSCollectionLayoutSpacing : NSObject <NSCopying>
+ (instancetype)fixedSpacing:(CGFloat)points;
/// At least this much; the rest of the group's free space is shared out.
+ (instancetype)flexibleSpacing:(CGFloat)points;
@property(nonatomic, readonly) CGFloat spacing;
@property(nonatomic, readonly) BOOL isFixedSpacing, isFlexibleSpacing;
@end
/// Space around an item or a group. Flexible sides share what is left over.
@interface NSCollectionLayoutEdgeSpacing : NSObject <NSCopying>
+ (instancetype)spacingForLeading:(nullable NSCollectionLayoutSpacing *)leading top:(nullable NSCollectionLayoutSpacing *)top trailing:(nullable NSCollectionLayoutSpacing *)trailing bottom:(nullable NSCollectionLayoutSpacing *)bottom;
@property(nullable, nonatomic, readonly) NSCollectionLayoutSpacing *leading, *top, *trailing, *bottom;
@end
@interface NSCollectionLayoutAnchor : NSObject <NSCopying>
+ (instancetype)layoutAnchorWithEdges:(NSDirectionalRectEdge)edges;
+ (instancetype)layoutAnchorWithEdges:(NSDirectionalRectEdge)edges absoluteOffset:(CGPoint)offset;
+ (instancetype)layoutAnchorWithEdges:(NSDirectionalRectEdge)edges fractionalOffset:(CGPoint)offset;
@property(nonatomic, readonly) NSDirectionalRectEdge edges;
@property(nonatomic, readonly) CGPoint offset;
@property(nonatomic, readonly) BOOL isFractionalOffset;
@end

@class NSCollectionLayoutSupplementaryItem;
@interface NSCollectionLayoutItem : NSObject <NSCopying>
+ (instancetype)itemWithLayoutSize:(NSCollectionLayoutSize *)size;
+ (instancetype)itemWithLayoutSize:(NSCollectionLayoutSize *)size supplementaryItems:(NSArray<NSCollectionLayoutSupplementaryItem *> *)items;
@property(nonatomic) NSDirectionalEdgeInsets contentInsets;
@property(nullable, nonatomic, copy) NSCollectionLayoutEdgeSpacing *edgeSpacing;
@property(nonatomic, readonly) NSCollectionLayoutSize *layoutSize;
@property(nonatomic, readonly) NSArray<NSCollectionLayoutSupplementaryItem *> *supplementaryItems;
@end
@interface NSCollectionLayoutGroupCustomItem : NSObject
+ (instancetype)customItemWithFrame:(CGRect)frame;
+ (instancetype)customItemWithFrame:(CGRect)frame zIndex:(NSInteger)zIndex;
@property(nonatomic, readonly) CGRect frame;
@property(nonatomic, readonly) NSInteger zIndex;
@end
typedef NSArray<NSCollectionLayoutGroupCustomItem *> *_Nonnull (^NSCollectionLayoutGroupCustomItemProvider)(id<NSCollectionLayoutEnvironment> layoutEnvironment);
@interface NSCollectionLayoutGroup : NSCollectionLayoutItem
+ (instancetype)horizontalGroupWithLayoutSize:(NSCollectionLayoutSize *)size repeatingSubitem:(NSCollectionLayoutItem *)subitem count:(NSInteger)count;
+ (instancetype)horizontalGroupWithLayoutSize:(NSCollectionLayoutSize *)size subitem:(NSCollectionLayoutItem *)subitem count:(NSInteger)count;
+ (instancetype)horizontalGroupWithLayoutSize:(NSCollectionLayoutSize *)size subitems:(NSArray<NSCollectionLayoutItem *> *)subitems;
+ (instancetype)verticalGroupWithLayoutSize:(NSCollectionLayoutSize *)size repeatingSubitem:(NSCollectionLayoutItem *)subitem count:(NSInteger)count;
+ (instancetype)verticalGroupWithLayoutSize:(NSCollectionLayoutSize *)size subitem:(NSCollectionLayoutItem *)subitem count:(NSInteger)count;
+ (instancetype)verticalGroupWithLayoutSize:(NSCollectionLayoutSize *)size subitems:(NSArray<NSCollectionLayoutItem *> *)subitems;
+ (instancetype)customGroupWithLayoutSize:(NSCollectionLayoutSize *)size itemProvider:(NSArray<NSCollectionLayoutGroupCustomItem *> * (^)(id<NSCollectionLayoutEnvironment> environment))provider;
@property(nonatomic, copy) NSArray<NSCollectionLayoutSupplementaryItem *> *supplementaryItems;
@property(nullable, nonatomic, copy) NSCollectionLayoutSpacing *interItemSpacing;
@property(nonatomic, readonly) NSArray<NSCollectionLayoutItem *> *subitems;
@end
@interface NSCollectionLayoutSupplementaryItem : NSCollectionLayoutItem
+ (instancetype)supplementaryItemWithLayoutSize:(NSCollectionLayoutSize *)size elementKind:(NSString *)kind containerAnchor:(NSCollectionLayoutAnchor *)anchor;
/// The two anchors lie on each other.
+ (instancetype)supplementaryItemWithLayoutSize:(NSCollectionLayoutSize *)size elementKind:(NSString *)kind containerAnchor:(NSCollectionLayoutAnchor *)anchor itemAnchor:(NSCollectionLayoutAnchor *)itemAnchor;
@property(nonatomic) NSInteger zIndex;
@property(nonatomic, readonly) NSString *elementKind;
@property(nonatomic, readonly) NSCollectionLayoutAnchor *containerAnchor;
@property(nullable, nonatomic, readonly) NSCollectionLayoutAnchor *itemAnchor;
@end
@interface NSCollectionLayoutBoundarySupplementaryItem : NSCollectionLayoutSupplementaryItem
+ (instancetype)boundarySupplementaryItemWithLayoutSize:(NSCollectionLayoutSize *)size elementKind:(NSString *)kind alignment:(NSRectAlignment)alignment;
+ (instancetype)boundarySupplementaryItemWithLayoutSize:(NSCollectionLayoutSize *)size elementKind:(NSString *)kind alignment:(NSRectAlignment)alignment absoluteOffset:(CGPoint)offset;
@property(nonatomic) BOOL extendsBoundary, pinToVisibleBounds;
@property(nonatomic, readonly) NSRectAlignment alignment;
@property(nonatomic, readonly) CGPoint offset;
@end
@interface NSCollectionLayoutDecorationItem : NSCollectionLayoutItem
+ (instancetype)backgroundDecorationItemWithElementKind:(NSString *)kind;
@property(nonatomic) NSInteger zIndex;
@property(nonatomic, readonly) NSString *elementKind;
@end

typedef NS_ENUM(NSInteger, UICollectionLayoutListAppearance) {
  UICollectionLayoutListAppearancePlain, UICollectionLayoutListAppearanceGrouped, UICollectionLayoutListAppearanceInsetGrouped,
  UICollectionLayoutListAppearanceSidebar, UICollectionLayoutListAppearanceSidebarPlain,
};
typedef NS_ENUM(NSInteger, UICollectionLayoutListHeaderMode) { UICollectionLayoutListHeaderModeNone, UICollectionLayoutListHeaderModeSupplementary, UICollectionLayoutListHeaderModeFirstItemInSection };
typedef NS_ENUM(NSInteger, UICollectionLayoutListFooterMode) { UICollectionLayoutListFooterModeNone, UICollectionLayoutListFooterModeSupplementary };
typedef NS_ENUM(NSInteger, UIListSeparatorVisibility) { UIListSeparatorVisibilityAutomatic, UIListSeparatorVisibilityVisible, UIListSeparatorVisibilityHidden } NS_SWIFT_NAME(UIListSeparatorConfiguration.Visibility);
/// Insets that follow the cell's content, or its `separatorLayoutGuide`.
UIKIT_EXTERN const NSDirectionalEdgeInsets UIListSeparatorAutomaticInsets NS_SWIFT_NAME(UIListSeparatorConfiguration.automaticInsets);
@interface UIListSeparatorConfiguration : NSObject <NSCopying>
- (instancetype)initWithListAppearance:(UICollectionLayoutListAppearance)listAppearance;
@property(nonatomic) UIListSeparatorVisibility topSeparatorVisibility, bottomSeparatorVisibility;
@property(nonatomic) NSDirectionalEdgeInsets topSeparatorInsets, bottomSeparatorInsets;
@property(null_resettable, nonatomic, strong) UIColor *color;
/// Kept, but not used.
@property(null_resettable, nonatomic, strong) UIColor *multipleSelectionColor;
@end
typedef UIListSeparatorConfiguration *_Nonnull (^UICollectionLayoutListItemSeparatorHandler)(NSIndexPath *indexPath, UIListSeparatorConfiguration *sectionSeparatorConfiguration);
typedef UISwipeActionsConfiguration *_Nullable (^UICollectionLayoutListSwipeActionsConfigurationProvider)(NSIndexPath *indexPath);
@interface UICollectionLayoutListConfiguration : NSObject <NSCopying>
- (instancetype)initWithAppearance:(UICollectionLayoutListAppearance)appearance;
@property(nonatomic) UICollectionLayoutListAppearance appearance;
@property(nonatomic) BOOL showsSeparators;
@property(nonatomic, copy) UIListSeparatorConfiguration *separatorConfiguration;
@property(nullable, nonatomic, copy) UICollectionLayoutListItemSeparatorHandler itemSeparatorHandler;
@property(nullable, nonatomic, strong) UIColor *backgroundColor;
@property(nonatomic) UICollectionLayoutListHeaderMode headerMode;
@property(nonatomic) UICollectionLayoutListFooterMode footerMode;
@property(nonatomic) CGFloat headerTopPadding;
@property(nullable, nonatomic, copy) UICollectionLayoutListSwipeActionsConfigurationProvider leadingSwipeActionsConfigurationProvider, trailingSwipeActionsConfigurationProvider;
@end

/// What insets are measured from.
typedef NS_ENUM(NSInteger, UIContentInsetsReference) { UIContentInsetsReferenceAutomatic, UIContentInsetsReferenceNone, UIContentInsetsReferenceSafeArea, UIContentInsetsReferenceLayoutMargins, UIContentInsetsReferenceReadableContent };
/// A cell or another view of a section that is in sight. Changes last until the next time the section is asked.
@protocol NSCollectionLayoutVisibleItem <NSObject, UIDynamicItem>
@property(nonatomic) CGFloat alpha;
@property(nonatomic) NSInteger zIndex;
@property(nonatomic, getter=isHidden) BOOL hidden;
@property(nonatomic) CGPoint center;
@property(nonatomic) CATransform3D transform3D;
/// The kind of a view that isn't a cell.
@property(nonatomic, readonly) NSString *name;
@property(nonatomic, readonly) NSIndexPath *indexPath;
@property(nonatomic, readonly) CGRect frame, bounds;
@property(nonatomic, readonly) UICollectionElementCategory representedElementCategory;
@property(nullable, nonatomic, readonly) NSString *representedElementKind;
@end
typedef void (^NSCollectionLayoutSectionVisibleItemsInvalidationHandler)(NSArray<id<NSCollectionLayoutVisibleItem>> *visibleItems, CGPoint contentOffset, id<NSCollectionLayoutEnvironment> layoutEnvironment);
typedef NS_ENUM(NSInteger, UICollectionLayoutSectionOrthogonalScrollingBounce) { UICollectionLayoutSectionOrthogonalScrollingBounceAutomatic, UICollectionLayoutSectionOrthogonalScrollingBounceAlways, UICollectionLayoutSectionOrthogonalScrollingBounceNever };
@interface UICollectionLayoutSectionOrthogonalScrollingProperties : NSObject <NSCopying>
/// Zero, the default, follows the scrolling behavior.
@property(nonatomic) CGFloat decelerationRate;
@property(nonatomic) UICollectionLayoutSectionOrthogonalScrollingBounce bounce;
@end
@interface NSCollectionLayoutSection : NSObject <NSCopying>
+ (instancetype)sectionWithGroup:(NSCollectionLayoutGroup *)group;
+ (instancetype)sectionWithListConfiguration:(UICollectionLayoutListConfiguration *)configuration layoutEnvironment:(id<NSCollectionLayoutEnvironment>)environment;
@property(nonatomic) NSDirectionalEdgeInsets contentInsets;
@property(nonatomic) CGFloat interGroupSpacing;
@property(nonatomic) UICollectionLayoutSectionOrthogonalScrollingBehavior orthogonalScrollingBehavior;
@property(nonatomic, copy) UICollectionLayoutSectionOrthogonalScrollingProperties *orthogonalScrollingProperties;
/// Asked in every layout, so also for every step of scrolling. Frames are in the section's own content if it scrolls sideways.
@property(nullable, nonatomic, copy) NSCollectionLayoutSectionVisibleItemsInvalidationHandler visibleItemsInvalidationHandler;
@property(nonatomic, copy) NSArray<NSCollectionLayoutBoundarySupplementaryItem *> *boundarySupplementaryItems;
@property(nonatomic, copy) NSArray<NSCollectionLayoutDecorationItem *> *decorationItems;
@property(nonatomic) BOOL supplementariesFollowContentInsets;
@property(nonatomic) UIContentInsetsReference contentInsetsReference, supplementaryContentInsetsReference;
@end
@interface UICollectionViewCompositionalLayoutConfiguration : NSObject <NSCopying>
@property(nonatomic) UICollectionViewScrollDirection scrollDirection;
@property(nonatomic) CGFloat interSectionSpacing;
/// Around the whole layout. Used when it scrolls vertically.
@property(nonatomic, copy) NSArray<NSCollectionLayoutBoundarySupplementaryItem *> *boundarySupplementaryItems;
@property(nonatomic) UIContentInsetsReference contentInsetsReference;
@end
typedef NSCollectionLayoutSection *_Nullable (^UICollectionViewCompositionalLayoutSectionProvider)(NSInteger section, id<NSCollectionLayoutEnvironment> environment);
/// Sections of a layout that scrolls vertically may scroll sideways on their own.
@interface UICollectionViewCompositionalLayout : UICollectionViewLayout
- (instancetype)init NS_UNAVAILABLE;
- (instancetype)initWithSection:(NSCollectionLayoutSection *)section;
- (instancetype)initWithSection:(NSCollectionLayoutSection *)section configuration:(UICollectionViewCompositionalLayoutConfiguration *)configuration;
- (instancetype)initWithSectionProvider:(UICollectionViewCompositionalLayoutSectionProvider)provider;
- (instancetype)initWithSectionProvider:(UICollectionViewCompositionalLayoutSectionProvider)provider configuration:(UICollectionViewCompositionalLayoutConfiguration *)configuration;
+ (instancetype)layoutWithListConfiguration:(UICollectionLayoutListConfiguration *)configuration;
@property(nonatomic, copy) UICollectionViewCompositionalLayoutConfiguration *configuration;
@end

#pragma mark List cells
/// Swift apps see these as the cases of one UICellAccessory struct.
typedef NS_ENUM(NSInteger, UICellAccessoryDisplayedState) { UICellAccessoryDisplayedStateAlways, UICellAccessoryDisplayedStateWhenEditing, UICellAccessoryDisplayedStateWhenNotEditing };
typedef NS_ENUM(NSInteger, UICellAccessoryPlacement) { UICellAccessoryPlacementLeading, UICellAccessoryPlacementTrailing };
@interface UICellAccessory : NSObject
@property(nullable, nonatomic, strong) UIColor *tintColor;
@property(nonatomic) UICellAccessoryDisplayedState displayedState;
@property(nonatomic, getter=isHidden) BOOL hidden;  // keeps its room
@end
/// The next four show while editing unless told otherwise.
@interface UICellAccessoryDelete : UICellAccessory
/// Without one, a tap opens the row's trailing swipe actions.
@property(nullable, nonatomic, copy) void (^actionHandler)(void);
@end
@interface UICellAccessoryInsert : UICellAccessory
@property(nullable, nonatomic, copy) void (^actionHandler)(void);
@end
/// A handle that drags the row to another place.
@interface UICellAccessoryReorder : UICellAccessory
@property(nonatomic) BOOL showsVerticalSeparator;
@end
/// A circle, ticked when the cell is selected.
@interface UICellAccessoryMultiselect : UICellAccessory
@end
@interface UICellAccessoryDetail : UICellAccessory
@property(nullable, nonatomic, copy) void (^actionHandler)(void);
@end
@interface UICellAccessoryDisclosureIndicator : UICellAccessory
@end
@interface UICellAccessoryCheckmark : UICellAccessory
@end
@interface UICellAccessoryLabel : UICellAccessory
- (instancetype)initWithText:(NSString *)text;
@property(nonatomic, readonly, copy) NSString *text;
@property(nonatomic, strong) UIFont *font;
@end
@interface UICellAccessoryCustomView : UICellAccessory
- (instancetype)initWithCustomView:(UIView *)view;
@property(nonatomic) UICellAccessoryPlacement placement;  // trailing at first
@property(nonatomic, readonly, strong) UIView *customView;
@end
/// Opens and closes a branch of a section snapshot.
typedef NS_ENUM(NSInteger, UICellAccessoryOutlineDisclosureStyle) {
  UICellAccessoryOutlineDisclosureStyleAutomatic,
  UICellAccessoryOutlineDisclosureStyleHeader,  // a tap anywhere on the cell
  UICellAccessoryOutlineDisclosureStyleCell,    // a tap on the accessory; the cell can be selected
};
@interface UICellAccessoryOutlineDisclosure : UICellAccessory
@property(nonatomic) UICellAccessoryOutlineDisclosureStyle style;
/// Replaces opening and closing.
@property(nullable, nonatomic, copy) void (^actionHandler)(void);
@end
@interface UICollectionViewListCell : UICollectionViewCell
- (UIListContentConfiguration *)defaultContentConfiguration;
@property(nonatomic) NSInteger indentationLevel;
@property(nonatomic) CGFloat indentationWidth;
@property(nonatomic, copy) NSArray<UICellAccessory *> *accessories;
- (void)setAccessories:(NSArray<UICellAccessory *> *)accessories animated:(BOOL)animated;
/// Constrain its leading edge to move the start of the separator.
@property(nonatomic, readonly) UILayoutGuide *separatorLayoutGuide;
@end
NS_ASSUME_NONNULL_END
