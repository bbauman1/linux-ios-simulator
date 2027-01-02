#import <CoreData/CoreData.h>
#import <sqlite3.h>
NS_ASSUME_NONNULL_BEGIN
@interface Note : NSManagedObject
@property (nonatomic, readonly) NSInteger awakened;
@end
@interface Note (Properties)
+ (NSFetchRequest<Note *> *)fetchRequest;
@property (nullable, nonatomic, copy) NSString *title;
@property (nonatomic) int64_t views;
@property (nonatomic) BOOL pinned;
@property (nullable, nonatomic, copy) NSDate *day;
@end
@interface NSManagedObjectContext (Notes)
- (nullable Note *)noteTitled:(NSString *)title error:(NSError **)error;
- (Note *)addNoteTitled:(NSString *)title views:(int64_t)views;
@end
NSString *TryNotes(NSManagedObjectContext *context);
NS_ASSUME_NONNULL_END
