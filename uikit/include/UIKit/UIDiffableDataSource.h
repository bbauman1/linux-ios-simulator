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

@interface UICollectionViewDiffableDataSource<SectionIdentifierType, ItemIdentifierType> : NSObject <UICollectionViewDataSource>
- (instancetype)initWithCollectionView:(UICollectionView *)collectionView cellProvider:(UICollectionViewCell *_Nullable (^)(UICollectionView *collectionView, NSIndexPath *indexPath, ItemIdentifierType item))provider;
@property(nullable, nonatomic, copy) UICollectionReusableView *_Nullable (^supplementaryViewProvider)(UICollectionView *collectionView, NSString *kind, NSIndexPath *indexPath);
- (NSDiffableDataSourceSnapshot<SectionIdentifierType, ItemIdentifierType> *)snapshot;
- (void)applySnapshot:(NSDiffableDataSourceSnapshot<SectionIdentifierType, ItemIdentifierType> *)snapshot animatingDifferences:(BOOL)animate;
- (void)applySnapshot:(NSDiffableDataSourceSnapshot<SectionIdentifierType, ItemIdentifierType> *)snapshot animatingDifferences:(BOOL)animate completion:(void (^_Nullable)(void))completion;
- (void)applySnapshotUsingReloadData:(NSDiffableDataSourceSnapshot<SectionIdentifierType, ItemIdentifierType> *)snapshot;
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
