// Placeholders: rows and items of a list that stand for something dropped until its data has arrived.
#pragma once
#import <UIKit/UIDragInteraction.h>
NS_ASSUME_NONNULL_BEGIN

@interface UITableViewPlaceholder : NSObject
- (instancetype)initWithInsertionIndexPath:(NSIndexPath *)insertionIndexPath reuseIdentifier:(NSString *)reuseIdentifier rowHeight:(CGFloat)rowHeight;
@property(nullable, nonatomic, copy) void (^cellUpdateHandler)(__kindof UITableViewCell *cell);
@end
@interface UITableViewDropPlaceholder : UITableViewPlaceholder
@property(nullable, nonatomic, copy) UIDragPreviewParameters *_Nullable (^previewParametersProvider)(__kindof UITableViewCell *cell);
@end
@protocol UITableViewDropPlaceholderContext <UIDragAnimating>
@property(nonatomic, readonly) UIDragItem *dragItem;
/// The block adds the data at the index path it is given. False if the placeholder is gone, as after `reloadData`.
- (BOOL)commitInsertionWithDataSourceUpdates:(void (NS_NOESCAPE ^)(NSIndexPath *insertionIndexPath))dataSourceUpdates;
- (BOOL)deletePlaceholder;
@end

@interface UICollectionViewPlaceholder : NSObject
- (instancetype)initWithInsertionIndexPath:(NSIndexPath *)insertionIndexPath reuseIdentifier:(NSString *)reuseIdentifier;
@property(nullable, nonatomic, copy) void (^cellUpdateHandler)(__kindof UICollectionViewCell *cell);
@end
@interface UICollectionViewDropPlaceholder : UICollectionViewPlaceholder
@property(nullable, nonatomic, copy) UIDragPreviewParameters *_Nullable (^previewParametersProvider)(__kindof UICollectionViewCell *cell);
@end
@protocol UICollectionViewDropPlaceholderContext <UIDragAnimating>
@property(nonatomic, readonly) UIDragItem *dragItem;
- (BOOL)commitInsertionWithDataSourceUpdates:(void (NS_NOESCAPE ^)(NSIndexPath *insertionIndexPath))dataSourceUpdates;
- (BOOL)deletePlaceholder;
- (void)setNeedsCellUpdate;
@end

/// The list's own index paths count its placeholders; those that the data source and the delegate get don't.
@interface UITableView (UIDropPlaceholders)
- (nullable NSIndexPath *)dataSourceIndexPathForPresentationIndexPath:(nullable NSIndexPath *)presentationIndexPath;
- (nullable NSIndexPath *)presentationIndexPathForDataSourceIndexPath:(nullable NSIndexPath *)dataSourceIndexPath;
@end
@interface UICollectionView (UIDropPlaceholders)
- (nullable NSIndexPath *)dataSourceIndexPathForPresentationIndexPath:(nullable NSIndexPath *)presentationIndexPath;
- (nullable NSIndexPath *)presentationIndexPathForDataSourceIndexPath:(nullable NSIndexPath *)dataSourceIndexPath;
@end
NS_ASSUME_NONNULL_END
