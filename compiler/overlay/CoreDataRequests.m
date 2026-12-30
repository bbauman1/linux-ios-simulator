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
@protocol NSFetchedResultsControllerDelegate <NSObject>
@optional
- (NSString *)controller:(NSFetchedResultsController *)controller sectionIndexTitleForSectionName:(NSString *)sectionName;
@end
// Results, a Swift class. These names are given to it in CoreData.swift.
@protocol SIMResults
- (instancetype)initWithRequest:(NSFetchRequest *)request context:(NSManagedObjectContext *)context path:(NSString *)path controller:(NSFetchedResultsController *)controller;
@property (weak) id<NSFetchedResultsControllerDelegate> delegate;
@property (readonly) NSArray *shownSections;
- (BOOL)perform:(NSError **)error;
@end
@implementation NSFetchedResultsController { NSObject<SIMResults> *_results; }
- (instancetype)initWithFetchRequest:(NSFetchRequest *)request managedObjectContext:(NSManagedObjectContext *)context sectionNameKeyPath:(NSString *)path cacheName:(NSString *)name {
  if (!request.sortDescriptors) [NSException raise:NSInvalidArgumentException format:@"An instance of NSFetchedResultsController requires a fetch request with sort descriptors"];
  if ((self = [super init])) {
    _fetchRequest = request; _managedObjectContext = context; _sectionNameKeyPath = [path copy]; _cacheName = [name copy];
    _results = [[NSClassFromString(@"_SIMFetchedResults") alloc] initWithRequest:request context:context path:path controller:self];
  }
  return self;
}
- (void)setDelegate:(id<NSFetchedResultsControllerDelegate>)delegate { _results.delegate = delegate; }
- (id<NSFetchedResultsControllerDelegate>)delegate { return _results.delegate; }
- (BOOL)performFetch:(NSError **)error { return [_results perform:error]; }
- (NSArray *)sections { return _results.shownSections; }
- (NSArray *)fetchedObjects {
  NSArray *sections = self.sections;
  if (!sections) return nil;
  NSMutableArray *all = [NSMutableArray array];
  for (id<NSFetchedResultsSectionInfo> section in sections) [all addObjectsFromArray:section.objects];
  return all;
}
- (NSArray *)sectionIndexTitles {
  NSMutableArray *all = [NSMutableArray array];
  for (id<NSFetchedResultsSectionInfo> section in self.sections) if (section.indexTitle) [all addObject:section.indexTitle];
  return all;
}
+ (void)deleteCacheWithName:(NSString *)name {}
- (id)objectAtIndexPath:(NSIndexPath *)path { return [[self.sections[[path indexAtPosition:0]] objects] objectAtIndex:[path indexAtPosition:1]]; }
- (NSIndexPath *)indexPathForObject:(id)object {
  NSUInteger place[2] = { 0, 0 };
  for (id<NSFetchedResultsSectionInfo> section in self.sections) {
    if ((place[1] = [section.objects indexOfObject:object]) != NSNotFound) return [NSIndexPath indexPathWithIndexes:place length:2];
    place[0]++;
  }
  return nil;
}
- (NSString *)sectionIndexTitleForSectionName:(NSString *)name {
  id<NSFetchedResultsControllerDelegate> delegate = self.delegate;
  if ([delegate respondsToSelector:@selector(controller:sectionIndexTitleForSectionName:)]) return [delegate controller:self sectionIndexTitleForSectionName:name];
  return name.length ? [name substringToIndex:1].uppercaseString : nil;
}
- (NSInteger)sectionForSectionIndexTitle:(NSString *)title atIndex:(NSInteger)index { return index; }
@end
@interface NSManagedObject : NSObject
- (instancetype)initWithEntity:(NSEntityDescription *)entity insertIntoManagedObjectContext:(NSManagedObjectContext *)context;
@end
void *SIMMakeManagedObject(Class type, NSEntityDescription *entity, NSManagedObjectContext *context) {  // for CoreData.swift
  return (__bridge_retained void *)[(NSManagedObject *)[type alloc] initWithEntity:entity insertIntoManagedObjectContext:context];
}
// So that a cast finds the protocol at run time
@implementation NSDictionary (NSFetchedResultSupport)
@end
@implementation NSNumber (NSFetchedResultSupport)
@end
