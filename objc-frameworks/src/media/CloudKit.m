// CloudKit without an iCloud account.
#import <CloudKit/CloudKit.h>
#import <dispatch/dispatch.h>
NSErrorDomain const CKErrorDomain = @"CKErrorDomain";
static NSError *noAccount(void) { return [NSError errorWithDomain:CKErrorDomain code:CKErrorNotAuthenticated userInfo:@{NSLocalizedDescriptionKey: @"There is no iCloud account here."}]; }
static void later(void (^block)(void)) { dispatch_async(dispatch_get_global_queue(0, 0), block); }

@implementation CKRecordID
- (instancetype)initWithRecordName:(NSString *)name { if ((self = [super init])) _recordName = [name copy]; return self; }
- (id)copyWithZone:(NSZone *)zone { return self; }
- (BOOL)isEqual:(id)other { return [other isKindOfClass:CKRecordID.class] && [_recordName isEqual:[other recordName]]; }
- (NSUInteger)hash { return _recordName.hash; }
@end
@implementation CKRecord { NSMutableDictionary *_values; }
- (instancetype)initWithRecordType:(NSString *)type { return [self initWithRecordType:type recordID:[[CKRecordID alloc] initWithRecordName:NSUUID.UUID.UUIDString]]; }
- (instancetype)initWithRecordType:(NSString *)type recordID:(CKRecordID *)recordID {
    if ((self = [super init])) { _recordType = [type copy]; _recordID = recordID; _values = [NSMutableDictionary new]; }
    return self;
}
- (id)copyWithZone:(NSZone *)zone { CKRecord *c = [[CKRecord alloc] initWithRecordType:_recordType recordID:_recordID]; [c->_values setDictionary:_values]; return c; }
- (id)objectForKey:(NSString *)key { return _values[key]; }
- (void)setObject:(id)object forKey:(NSString *)key { if (object) _values[key] = object; else [_values removeObjectForKey:key]; }
- (id)objectForKeyedSubscript:(NSString *)key { return [self objectForKey:key]; }
- (void)setObject:(id)object forKeyedSubscript:(NSString *)key { [self setObject:object forKey:key]; }
- (NSArray<NSString *> *)allKeys { return _values.allKeys; }
@end
@implementation CKDatabase
- (instancetype)initWithScope:(CKDatabaseScope)scope { if ((self = [super init])) _databaseScope = scope; return self; }
- (void)fetchRecordWithID:(CKRecordID *)recordID completionHandler:(void (^)(CKRecord *, NSError *))handler { later(^{ handler(nil, noAccount()); }); }
- (void)saveRecord:(CKRecord *)record completionHandler:(void (^)(CKRecord *, NSError *))handler { later(^{ handler(nil, noAccount()); }); }
- (void)deleteRecordWithID:(CKRecordID *)recordID completionHandler:(void (^)(CKRecordID *, NSError *))handler { later(^{ handler(nil, noAccount()); }); }
@end
@implementation CKContainer { CKDatabase *_databases[3]; }
- (instancetype)initWithIdentifier:(NSString *)identifier {
    if ((self = [super init])) { _containerIdentifier = [identifier copy]; for (int i = 0; i < 3; i++) _databases[i] = [[CKDatabase alloc] initWithScope:i + 1]; }
    return self;
}
+ (CKContainer *)defaultContainer {
    static CKContainer *c; static dispatch_once_t o;
    dispatch_once(&o, ^{ NSString *app = NSBundle.mainBundle.bundleIdentifier; c = [[self alloc] initWithIdentifier:app ? [@"iCloud." stringByAppendingString:app] : nil]; });
    return c;
}
+ (CKContainer *)containerWithIdentifier:(NSString *)identifier { return [[self alloc] initWithIdentifier:identifier]; }
- (CKDatabase *)databaseWithDatabaseScope:(CKDatabaseScope)scope { return _databases[MIN(MAX(scope, 1), 3) - 1]; }
- (CKDatabase *)publicCloudDatabase { return _databases[0]; }
- (CKDatabase *)privateCloudDatabase { return _databases[1]; }
- (CKDatabase *)sharedCloudDatabase { return _databases[2]; }
- (void)accountStatusWithCompletionHandler:(void (^)(CKAccountStatus, NSError *))handler { later(^{ handler(CKAccountStatusNoAccount, nil); }); }
@end
