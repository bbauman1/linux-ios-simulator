// Fetch requests are Objective-C classes, as Apple's are: only such a class can have a type in angle brackets in both languages.
#import <Foundation/Foundation.h>
NS_ASSUME_NONNULL_BEGIN
@class NSEntityDescription, NSPersistentStore, NSManagedObjectContext, NSManagedObjectID;

@protocol NSFetchRequestResult <NSObject>
@end
@interface NSDictionary (NSFetchedResultSupport) <NSFetchRequestResult>
@end
@interface NSNumber (NSFetchedResultSupport) <NSFetchRequestResult>
@end

typedef NS_ENUM(NSUInteger, NSPersistentStoreRequestType) { NSFetchRequestType = 1, NSSaveRequestType, NSBatchInsertRequestType = 5, NSBatchUpdateRequestType, NSBatchDeleteRequestType };
@interface NSPersistentStoreRequest : NSObject
@property (nullable, nonatomic, strong) NSArray<NSPersistentStore *> *affectedStores;
@property (nonatomic, readonly) NSPersistentStoreRequestType requestType;
@end

typedef NS_OPTIONS(NSUInteger, NSFetchRequestResultType) { NSManagedObjectResultType = 0, NSManagedObjectIDResultType = 1, NSDictionaryResultType = 2, NSCountResultType = 4 };
/// What every fetch request has, whatever it returns
@interface _NSFetchRequestBase : NSPersistentStoreRequest
@property (nullable, nonatomic, readonly, copy) NSString *entityName;
@property (nullable, nonatomic, strong) NSEntityDescription *entity;
@property (nullable, nonatomic, strong) NSPredicate *predicate, *havingPredicate;
@property (nullable, nonatomic, copy) NSArray<NSSortDescriptor *> *sortDescriptors;
@property (nonatomic) NSInteger fetchLimit, fetchOffset, fetchBatchSize;
@property (nonatomic) NSFetchRequestResultType resultType;
@property (nonatomic) BOOL includesSubentities, includesPropertyValues, includesPendingChanges, returnsObjectsAsFaults, shouldRefreshRefetchedObjects, returnsDistinctResults;
@property (nullable, nonatomic, copy) NSArray<NSString *> *relationshipKeyPathsForPrefetching;
@property (nullable, nonatomic, copy) NSArray *propertiesToFetch, *propertiesToGroupBy;
- (void)_take:(_NSFetchRequestBase *)other __attribute__((swift_name("take(_:)")));
@end
@interface NSFetchRequest<__covariant ResultType : id<NSFetchRequestResult>> : _NSFetchRequestBase <NSCopying>
+ (instancetype)fetchRequestWithEntityName:(NSString *)entityName;
- (instancetype)init NS_DESIGNATED_INITIALIZER;
- (instancetype)initWithEntityName:(NSString *)entityName;
/// Runs in the context whose block is running.
- (nullable NSArray<ResultType> *)execute:(NSError **)error;
@end

typedef NS_ENUM(NSUInteger, NSFetchedResultsChangeType) { NSFetchedResultsChangeInsert = 1, NSFetchedResultsChangeDelete, NSFetchedResultsChangeMove, NSFetchedResultsChangeUpdate };
@protocol NSFetchedResultsSectionInfo
@property (nonatomic, readonly) NSString *name;
@property (nullable, nonatomic, readonly) NSString *indexTitle;
@property (nonatomic, readonly) NSUInteger numberOfObjects;
@property (nullable, nonatomic, readonly) NSArray *objects;
@end
@protocol NSFetchedResultsControllerDelegate;  // in CoreData.swift, because it mentions a Swift class
/// The work is done by Results in frameworks/Sources/CoreData/Container.swift.
@interface NSFetchedResultsController<ResultType : id<NSFetchRequestResult>> : NSObject
- (instancetype)initWithFetchRequest:(NSFetchRequest<ResultType> *)fetchRequest managedObjectContext:(NSManagedObjectContext *)context sectionNameKeyPath:(nullable NSString *)sectionNameKeyPath cacheName:(nullable NSString *)name;
@property (nonatomic, readonly) NSFetchRequest<ResultType> *fetchRequest;
@property (nonatomic, readonly) NSManagedObjectContext *managedObjectContext;
@property (nullable, nonatomic, readonly) NSString *sectionNameKeyPath, *cacheName;
@property (nullable, nonatomic, weak) id<NSFetchedResultsControllerDelegate> delegate;
@property (nullable, nonatomic, readonly) NSArray<ResultType> *fetchedObjects;
@property (nullable, nonatomic, readonly) NSArray<id<NSFetchedResultsSectionInfo>> *sections;
@property (nonatomic, readonly) NSArray<NSString *> *sectionIndexTitles;
+ (void)deleteCacheWithName:(nullable NSString *)name;
- (BOOL)performFetch:(NSError **)error;
- (ResultType)objectAtIndexPath:(NSIndexPath *)indexPath;
- (nullable NSIndexPath *)indexPathForObject:(ResultType)object;
- (nullable NSString *)sectionIndexTitleForSectionName:(NSString *)sectionName;
- (NSInteger)sectionForSectionIndexTitle:(NSString *)title atIndex:(NSInteger)sectionIndex;
@end
NS_ASSUME_NONNULL_END
