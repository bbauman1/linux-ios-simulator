#import "CoreDataRequests.h"

@interface NSObject (SIMEntity)
- (NSString *)name;
+ (nullable NSArray *)_executeInCurrent:(_NSFetchRequestBase *)request error:(NSError **)error;
@end

@implementation NSPersistentStoreRequest
- (NSPersistentStoreRequestType)requestType { return NSFetchRequestType; }
@end
@implementation _NSFetchRequestBase
- (instancetype)init {
  if ((self = [super init])) _includesSubentities = _includesPropertyValues = _includesPendingChanges = _returnsObjectsAsFaults = YES;
  return self;
}
- (void)setEntity:(NSEntityDescription *)entity { _entity = entity; if (entity) _entityName = [[(id)entity name] copy]; }
- (void)_name:(NSString *)name { _entityName = [name copy]; }
- (void)_take:(_NSFetchRequestBase *)o {
  self.entity = o.entity; _entityName = o.entityName; self.predicate = o.predicate; self.havingPredicate = o.havingPredicate; self.sortDescriptors = o.sortDescriptors;
  _fetchLimit = o.fetchLimit; _fetchOffset = o.fetchOffset; _fetchBatchSize = o.fetchBatchSize; _resultType = o.resultType;
  _includesSubentities = o.includesSubentities; _includesPropertyValues = o.includesPropertyValues; _includesPendingChanges = o.includesPendingChanges;
  _returnsObjectsAsFaults = o.returnsObjectsAsFaults; _shouldRefreshRefetchedObjects = o.shouldRefreshRefetchedObjects; _returnsDistinctResults = o.returnsDistinctResults;
  self.relationshipKeyPathsForPrefetching = o.relationshipKeyPathsForPrefetching; self.propertiesToFetch = o.propertiesToFetch; self.propertiesToGroupBy = o.propertiesToGroupBy;
  self.affectedStores = o.affectedStores;
}
@end
@implementation NSFetchRequest
+ (instancetype)fetchRequestWithEntityName:(NSString *)name { return [[self alloc] initWithEntityName:name]; }
- (instancetype)init { return [super init]; }
- (instancetype)initWithEntityName:(NSString *)name { if ((self = [self init])) [self _name:name]; return self; }
- (id)copyWithZone:(NSZone *)zone { NSFetchRequest *new = [[self.class alloc] init]; [new _take:self]; return new; }
- (NSArray *)execute:(NSError **)error { return [NSClassFromString(@"NSManagedObjectContext") _executeInCurrent:self error:error]; }
@end
// So that a cast finds the protocol at run time
@implementation NSDictionary (NSFetchedResultSupport)
@end
@implementation NSNumber (NSFetchedResultSupport)
@end
