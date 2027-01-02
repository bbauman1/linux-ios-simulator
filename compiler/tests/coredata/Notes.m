// A stored class written in Objective-C, and Core Data used from there.
#import "Notes.h"
@implementation Note { NSInteger _awakened; }
- (NSInteger)awakened { return _awakened; }
- (void)awakeFromInsert { [super awakeFromInsert]; _awakened = 1; self.day = [NSDate dateWithTimeIntervalSince1970:86400]; }
- (void)awakeFromFetch { [super awakeFromFetch]; _awakened = 2; }
@end
@implementation Note (Properties)
+ (NSFetchRequest *)fetchRequest { return [[NSFetchRequest alloc] initWithEntityName:@"Note"]; }
@dynamic title, views, pinned, day;
@end
@implementation NSManagedObjectContext (Notes)
- (Note *)noteTitled:(NSString *)title error:(NSError **)error {
  NSFetchRequest *request = [Note fetchRequest];
  request.predicate = [NSPredicate predicateWithFormat:@"title == %@", title];
  request.sortDescriptors = @[[NSSortDescriptor sortDescriptorWithKey:@"views" ascending:NO]];
  request.fetchLimit = 1;
  return [self executeFetchRequest:request error:error].firstObject;
}
- (Note *)addNoteTitled:(NSString *)title views:(int64_t)views {
  Note *note = views % 2 ? [[Note alloc] initWithContext:self] : [NSEntityDescription insertNewObjectForEntityForName:@"Note" inManagedObjectContext:self];
  note.title = title; note.views = views; note.pinned = views > 5;
  return note;
}
@end
@interface Listener : NSObject <NSFetchedResultsControllerDelegate> { @public NSInteger saves; NSUInteger inserted; NSMutableArray *changes; }
@end
@implementation Listener
- (void)saved:(NSNotification *)n { saves++; inserted += [n.userInfo[NSInsertedObjectsKey] count]; }
- (void)controllerWillChangeContent:(NSFetchedResultsController *)controller { changes = [NSMutableArray new]; }
- (void)controller:(NSFetchedResultsController *)controller didChangeObject:(id)object atIndexPath:(NSIndexPath *)from forChangeType:(NSFetchedResultsChangeType)type newIndexPath:(NSIndexPath *)to {
  [changes addObject:[NSString stringWithFormat:@"%d %@ %d %d", (int)type, [object title], from ? (int)[from indexAtPosition:1] : -1, to ? (int)[to indexAtPosition:1] : -1]];
}
@end
#define CHECK(...) if (!(__VA_ARGS__)) return @"FAILED: " #__VA_ARGS__
NSString *TryNotes(NSManagedObjectContext *context) {
  Listener *listener = [Listener new]; NSError *error = nil;
  [[NSNotificationCenter defaultCenter] addObserver:listener selector:@selector(saved:) name:NSManagedObjectContextDidSaveNotification object:context];
  context.mergePolicy = NSMergeByPropertyStoreTrumpMergePolicy;
  Note *a = [context addNoteTitled:@"a" views:3], *b = [context addNoteTitled:@"b" views:8];
  CHECK(a.awakened == 1 && b.awakened == 1 && [b.title isEqual:@"b"] && b.views == 8 && b.pinned && !a.pinned && a.day.timeIntervalSince1970 == 86400);
  CHECK(context.hasChanges && a.isInserted && [a isKindOfClass:[NSManagedObject class]] && a.managedObjectContext == context);
  CHECK([context save:&error] && !error && !context.hasChanges && listener->saves == 1 && listener->inserted == 2);
  [context reset]; a = b = nil;
  b = [context noteTitled:@"b" error:&error];
  CHECK(b.views == 8 && b.awakened == 2 && [[b objectID] URIRepresentation].absoluteString.length);
  CHECK([context countForFetchRequest:[Note fetchRequest] error:nil] == 2 && ![context noteTitled:@"c" error:nil]);
  NSFetchRequest *sorted = [Note fetchRequest]; sorted.sortDescriptors = @[[NSSortDescriptor sortDescriptorWithKey:@"title" ascending:YES]];
  NSFetchedResultsController<Note *> *results = [[NSFetchedResultsController alloc] initWithFetchRequest:sorted managedObjectContext:context sectionNameKeyPath:nil cacheName:nil];
  results.delegate = listener;
  CHECK(!results.sections && [results performFetch:&error] && results.sections.count == 1 && results.sections[0].numberOfObjects == 2 && results.fetchedObjects.count == 2);
  CHECK([[results indexPathForObject:b] indexAtPosition:1] == 1 && [results objectAtIndexPath:[results indexPathForObject:b]] == b);
  CHECK(![[NSPredicate predicateWithFormat:@"title == %@", nil] evaluateWithObject:b] && [[NSPredicate predicateWithFormat:@"title != %@", nil] evaluateWithObject:b]);
  __block NSInteger ran = 0;
  [context performBlockAndWait:^{ ran++; }];
  [context deleteObject:b];
  CHECK([context save:nil] && ran == 1 && [context countForFetchRequest:[Note fetchRequest] error:nil] == 1);
  CHECK([listener->changes isEqual:@[@"2 b 1 -1"]] && results.fetchedObjects.count == 1);
  // A model made by hand, and a store of it, as libraries that sync do
  NSEntityDescription *page = [NSEntityDescription new], *book = [NSEntityDescription new]; page.name = @"Page"; book.name = @"Book";
  NSAttributeDescription *text = [NSAttributeDescription new]; text.name = @"text"; text.attributeType = NSStringAttributeType; text.optional = NO; text.defaultValue = @"-";
  NSRelationshipDescription *pages = [NSRelationshipDescription new], *of = [NSRelationshipDescription new];
  pages.name = @"pages"; pages.destinationEntity = page; pages.inverseRelationship = of; pages.deleteRule = NSCascadeDeleteRule; pages.minCount = 0; pages.maxCount = 0; pages.optional = YES;
  of.name = @"book"; of.destinationEntity = book; of.inverseRelationship = pages; of.maxCount = 1; of.optional = YES;
  page.properties = @[text, of]; book.properties = @[pages];
  CHECK(!text.isOptional && !text.isTransient && pages.isToMany && !of.isToMany && !page.isAbstract && page.attributesByName.count == 1 && page.relationshipsByName[@"book"] == of);
  NSManagedObjectModel *model = [NSManagedObjectModel new]; model.entities = @[page, book];
  NSPersistentStoreCoordinator *coordinator = [[NSPersistentStoreCoordinator alloc] initWithManagedObjectModel:model];
  NSPersistentStore *store = [coordinator addPersistentStoreWithType:NSInMemoryStoreType configuration:nil URL:nil options:nil error:&error];
  CHECK(store && !store.isReadOnly && [store.type isEqual:NSInMemoryStoreType] && coordinator.persistentStores.count == 1);
  NSManagedObjectContext *own = [[NSManagedObjectContext alloc] initWithConcurrencyType:NSMainQueueConcurrencyType]; own.persistentStoreCoordinator = coordinator;
  NSManagedObject *first = [NSEntityDescription insertNewObjectForEntityForName:@"Page" inManagedObjectContext:own], *cover = [NSEntityDescription insertNewObjectForEntityForName:@"Book" inManagedObjectContext:own];
  [first setValue:cover forKey:@"book"];
  CHECK([own save:&error] && [[first valueForKey:@"text"] isEqual:@"-"] && [[cover valueForKey:@"pages"] count] == 1);
  results.delegate = nil;
  [[NSNotificationCenter defaultCenter] removeObserver:listener];
  return @"ok Core Data from Objective-C";
}
