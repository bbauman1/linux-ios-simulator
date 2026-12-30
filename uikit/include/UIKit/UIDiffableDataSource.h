#pragma once
#import <UIKit/UICollectionView.h>
NS_ASSUME_NONNULL_BEGIN
@interface NSDiffableDataSourceSnapshot<SectionIdentifierType, ItemIdentifierType> : NSObject <NSCopying>
@property(nonatomic, readonly) NSInteger numberOfItems, numberOfSections;
@property(nonatomic, readonly) NSArray<SectionIdentifierType> *sectionIdentifiers;
@property(nonatomic, readonly) NSArray<ItemIdentifierType> *itemIdentifiers;
@property(nonatomic, readonly) NSArray<ItemIdentifierType> *reloadedItemIdentifiers, *reconfiguredItemIdentifiers;
@property(nonatomic, readonly) NSArray<SectionIdentifierType> *reloadedSectionIdentifiers;
- (NSInteger)numberOfItemsInSection:(SectionIdentifierType)section;
- (NSArray<ItemIdentifierType> *)itemIdentifiersInSectionWithIdentifier:(SectionIdentifierType)section;
- (nullable SectionIdentifierType)sectionIdentifierForSectionContainingItemIdentifier:(ItemIdentifierType)item;
- (NSInteger)indexOfItemIdentifier:(ItemIdentifierType)item;
- (NSInteger)indexOfSectionIdentifier:(SectionIdentifierType)section;
- (void)appendSectionsWithIdentifiers:(NSArray<SectionIdentifierType> *)sections;
- (void)insertSectionsWithIdentifiers:(NSArray<SectionIdentifierType> *)sections beforeSectionWithIdentifier:(SectionIdentifierType)section;
- (void)insertSectionsWithIdentifiers:(NSArray<SectionIdentifierType> *)sections afterSectionWithIdentifier:(SectionIdentifierType)section;
- (void)deleteSectionsWithIdentifiers:(NSArray<SectionIdentifierType> *)sections;
- (void)moveSectionWithIdentifier:(SectionIdentifierType)section beforeSectionWithIdentifier:(SectionIdentifierType)other;
- (void)moveSectionWithIdentifier:(SectionIdentifierType)section afterSectionWithIdentifier:(SectionIdentifierType)other;
- (void)reloadSectionsWithIdentifiers:(NSArray<SectionIdentifierType> *)sections;
- (void)appendItemsWithIdentifiers:(NSArray<ItemIdentifierType> *)items;
- (void)appendItemsWithIdentifiers:(NSArray<ItemIdentifierType> *)items intoSectionWithIdentifier:(SectionIdentifierType)section;
- (void)insertItemsWithIdentifiers:(NSArray<ItemIdentifierType> *)items beforeItemWithIdentifier:(ItemIdentifierType)item;
- (void)insertItemsWithIdentifiers:(NSArray<ItemIdentifierType> *)items afterItemWithIdentifier:(ItemIdentifierType)item;
- (void)deleteItemsWithIdentifiers:(NSArray<ItemIdentifierType> *)items;
- (void)deleteAllItems;
- (void)moveItemWithIdentifier:(ItemIdentifierType)item beforeItemWithIdentifier:(ItemIdentifierType)other;
- (void)moveItemWithIdentifier:(ItemIdentifierType)item afterItemWithIdentifier:(ItemIdentifierType)other;
- (void)reloadItemsWithIdentifiers:(NSArray<ItemIdentifierType> *)items;
- (void)reconfigureItemsWithIdentifiers:(NSArray<ItemIdentifierType> *)items;
@end

/// The items of one section as a tree, whose branches open and close.
@interface NSDiffableDataSourceSectionSnapshot<ItemIdentifierType> : NSObject <NSCopying>
@property(nonatomic, readonly) NSArray<ItemIdentifierType> *items, *rootItems, *visibleItems, *expandedItems;
- (void)appendItems:(NSArray<ItemIdentifierType> *)items;
- (void)appendItems:(NSArray<ItemIdentifierType> *)items intoParentItem:(nullable ItemIdentifierType)parent;
- (void)insertItems:(NSArray<ItemIdentifierType> *)items beforeItem:(ItemIdentifierType)item;
- (void)insertItems:(NSArray<ItemIdentifierType> *)items afterItem:(ItemIdentifierType)item;
- (void)deleteItems:(NSArray<ItemIdentifierType> *)items;
- (void)deleteAllItems;
- (void)expandItems:(NSArray<ItemIdentifierType> *)items;
- (void)collapseItems:(NSArray<ItemIdentifierType> *)items;
- (void)replaceChildrenOfParentItem:(ItemIdentifierType)parent withSnapshot:(NSDiffableDataSourceSectionSnapshot<ItemIdentifierType> *)snapshot;
- (void)insertSnapshot:(NSDiffableDataSourceSectionSnapshot<ItemIdentifierType> *)snapshot beforeItem:(ItemIdentifierType)item;
- (ItemIdentifierType)insertSnapshot:(NSDiffableDataSourceSectionSnapshot<ItemIdentifierType> *)snapshot afterItem:(ItemIdentifierType)item;
- (BOOL)isExpanded:(ItemIdentifierType)item;
- (BOOL)isVisible:(ItemIdentifierType)item;
- (BOOL)containsItem:(ItemIdentifierType)item;
- (NSInteger)levelOfItem:(ItemIdentifierType)item;
- (NSInteger)indexOfItem:(ItemIdentifierType)item;
- (nullable ItemIdentifierType)parentOfChildItem:(ItemIdentifierType)child;
- (NSDiffableDataSourceSectionSnapshot<ItemIdentifierType> *)snapshotOfParentItem:(ItemIdentifierType)parent;
- (NSDiffableDataSourceSectionSnapshot<ItemIdentifierType> *)snapshotOfParentItem:(ItemIdentifierType)parent includingParentItem:(BOOL)include;
- (NSString *)visualDescription;
@end
@interface UICollectionViewDiffableDataSourceSectionSnapshotHandlers<ItemType> : NSObject <NSCopying>
@property(nullable, nonatomic, copy) BOOL (^shouldExpandItemHandler)(ItemType item);
@property(nullable, nonatomic, copy) void (^willExpandItemHandler)(ItemType item);
@property(nullable, nonatomic, copy) BOOL (^shouldCollapseItemHandler)(ItemType item);
@property(nullable, nonatomic, copy) void (^willCollapseItemHandler)(ItemType item);
@property(nullable, nonatomic, copy) NSDiffableDataSourceSectionSnapshot<ItemType> *_Nonnull (^snapshotForExpandingParentItemHandler)(ItemType parent, NSDiffableDataSourceSectionSnapshot<ItemType> *currentChildSnapshot);
@end

@interface NSDiffableDataSourceSectionTransaction<SectionType, ItemType> : NSObject
@property(nonatomic, readonly) SectionType sectionIdentifier;
@property(nonatomic, readonly) NSDiffableDataSourceSectionSnapshot<ItemType> *initialSnapshot, *finalSnapshot;
@end
/// What the user changed by dragging an item.
@interface NSDiffableDataSourceTransaction<SectionType, ItemType> : NSObject
@property(nonatomic, readonly) NSDiffableDataSourceSnapshot<SectionType, ItemType> *initialSnapshot, *finalSnapshot;
@property(nonatomic, readonly) NSArray<NSDiffableDataSourceSectionTransaction<SectionType, ItemType> *> *sectionTransactions;
@end
@interface UICollectionViewDiffableDataSourceReorderingHandlers<SectionType, ItemType> : NSObject <NSCopying>
/// Items can't be moved without it.
@property(nullable, nonatomic, copy) BOOL (^canReorderItemHandler)(ItemType item);
@property(nullable, nonatomic, copy) void (^willReorderHandler)(NSDiffableDataSourceTransaction<SectionType, ItemType> *transaction);
@property(nullable, nonatomic, copy) void (^didReorderHandler)(NSDiffableDataSourceTransaction<SectionType, ItemType> *transaction);
@end

@interface UICollectionViewDiffableDataSource<SectionIdentifierType, ItemIdentifierType> : NSObject <UICollectionViewDataSource>
@property(nonatomic, copy) UICollectionViewDiffableDataSourceReorderingHandlers<SectionIdentifierType, ItemIdentifierType> *reorderingHandlers NS_REFINED_FOR_SWIFT;
/// For Swift, which keeps the section snapshots on its side: opens or closes a branch, and gives level * 2 + 1 if open, or -1 without a tree.
@property(nullable, nonatomic, copy) void (^simToggle)(NSIndexPath *path);
@property(nullable, nonatomic, copy) NSInteger (^simBranch)(NSIndexPath *path);
- (instancetype)initWithCollectionView:(UICollectionView *)collectionView cellProvider:(UICollectionViewCell *_Nullable (^)(UICollectionView *collectionView, NSIndexPath *indexPath, ItemIdentifierType item))provider;
@property(nullable, nonatomic, copy) UICollectionReusableView *_Nullable (^supplementaryViewProvider)(UICollectionView *collectionView, NSString *kind, NSIndexPath *indexPath);
- (NSDiffableDataSourceSnapshot<SectionIdentifierType, ItemIdentifierType> *)snapshot;
- (void)applySnapshot:(NSDiffableDataSourceSnapshot<SectionIdentifierType, ItemIdentifierType> *)snapshot animatingDifferences:(BOOL)animate;
- (void)applySnapshot:(NSDiffableDataSourceSnapshot<SectionIdentifierType, ItemIdentifierType> *)snapshot animatingDifferences:(BOOL)animate completion:(void (^_Nullable)(void))completion;
- (void)applySnapshotUsingReloadData:(NSDiffableDataSourceSnapshot<SectionIdentifierType, ItemIdentifierType> *)snapshot;
@property(nonatomic, copy) UICollectionViewDiffableDataSourceSectionSnapshotHandlers *sectionSnapshotHandlers NS_REFINED_FOR_SWIFT;
- (void)applySnapshot:(NSDiffableDataSourceSectionSnapshot<ItemIdentifierType> *)snapshot toSection:(SectionIdentifierType)section animatingDifferences:(BOOL)animate;
- (void)applySnapshot:(NSDiffableDataSourceSectionSnapshot<ItemIdentifierType> *)snapshot toSection:(SectionIdentifierType)section animatingDifferences:(BOOL)animate completion:(void (^_Nullable)(void))completion;
- (NSDiffableDataSourceSectionSnapshot<ItemIdentifierType> *)snapshotForSection:(SectionIdentifierType)section;
- (nullable ItemIdentifierType)itemIdentifierForIndexPath:(NSIndexPath *)indexPath;
- (nullable NSIndexPath *)indexPathForItemIdentifier:(ItemIdentifierType)item;
- (nullable SectionIdentifierType)sectionIdentifierForIndex:(NSInteger)index;
- (NSInteger)indexForSectionIdentifier:(SectionIdentifierType)section;
@end

@interface UITableViewDiffableDataSource<SectionIdentifierType, ItemIdentifierType> : NSObject <UITableViewDataSource>
- (instancetype)initWithTableView:(UITableView *)tableView cellProvider:(UITableViewCell *_Nullable (^)(UITableView *tableView, NSIndexPath *indexPath, ItemIdentifierType item))provider;
@property(nonatomic) UITableViewRowAnimation defaultRowAnimation;
- (NSDiffableDataSourceSnapshot<SectionIdentifierType, ItemIdentifierType> *)snapshot;
- (void)applySnapshot:(NSDiffableDataSourceSnapshot<SectionIdentifierType, ItemIdentifierType> *)snapshot animatingDifferences:(BOOL)animate;
- (void)applySnapshot:(NSDiffableDataSourceSnapshot<SectionIdentifierType, ItemIdentifierType> *)snapshot animatingDifferences:(BOOL)animate completion:(void (^_Nullable)(void))completion;
- (void)applySnapshotUsingReloadData:(NSDiffableDataSourceSnapshot<SectionIdentifierType, ItemIdentifierType> *)snapshot;
- (nullable ItemIdentifierType)itemIdentifierForIndexPath:(NSIndexPath *)indexPath;
- (nullable NSIndexPath *)indexPathForItemIdentifier:(ItemIdentifierType)item;
- (nullable SectionIdentifierType)sectionIdentifierForIndex:(NSInteger)index;
- (NSInteger)indexForSectionIdentifier:(SectionIdentifierType)section;
@end
NS_ASSUME_NONNULL_END
