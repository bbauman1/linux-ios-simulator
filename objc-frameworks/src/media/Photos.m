#import <Photos/Photos.h>
#import <PhotosUI/PhotosUI.h>
#import <ImageIO/ImageIO.h>
#import <UIKit/UIKit.h>
// The library is the folder that frameworks/Sources/_PhotosCore uses for Swift: SIM_PHOTOS, or Photos in the app's home folder, where eight
// pictures are drawn the first time. Folders in it are albums; favorites are read from .tapsim-photos.json. SIM_PHOTOS_ACCESS=deny refuses.
// Films are left out, because AVURLAsset can't read them yet.
#define K(name) NSString *const name = @ #name;
K(PHPhotosErrorDomain) K(PHImageCancelledKey) K(PHImageErrorKey) K(PHImageResultIsDegradedKey) K(PHImageResultIsInCloudKey) K(PHImageResultRequestIDKey) K(PHLivePhotoInfoCancelledKey)
K(PHLivePhotoInfoIsDegradedKey) K(PHLivePhotoInfoErrorKey)
#undef K
CGSize const PHImageManagerMaximumSize = {-1, -1};
static NSError *failure(void) { return [NSError errorWithDomain:PHPhotosErrorDomain code:PHPhotosErrorInvalidResource userInfo:@{NSLocalizedDescriptionKey: @"The photo library doesn't have this, or can't be changed this way"}]; }
static void drawSamples(NSString *to);
static void later(dispatch_block_t b) { if (b) dispatch_async(dispatch_get_global_queue(0, 0), b); }
#define SAME -(id)copyWithZone : (NSZone *)z { return self; }


static NSString *folder(void) {
  static NSString *f;
  static dispatch_once_t once;
  dispatch_once(&once, ^{
    const char *given = getenv("SIM_PHOTOS");
    f = given && *given ? @(given) : [NSHomeDirectory() stringByAppendingPathComponent:@"Photos"];
    if ((!given || !*given) && ![NSFileManager.defaultManager fileExistsAtPath:f]) drawSamples(f);
    f = f.stringByResolvingSymlinksInPath;
  });
  return f;
}
static NSDictionary *notes(void) {
  NSData *d = [NSData dataWithContentsOfFile:[folder() stringByAppendingPathComponent:@".tapsim-photos.json"]];
  NSDictionary *n = d ? [NSJSONSerialization JSONObjectWithData:d options:0 error:NULL] : nil;
  return [n isKindOfClass:NSDictionary.class] ? n : @{};
}
static BOOL readable(void) { return PHPhotoLibrary.authorizationStatus == PHAuthorizationStatusAuthorized; }
static NSDictionary *const kinds(void) {
  static NSDictionary *k;
  static dispatch_once_t once;
  dispatch_once(&once, ^{ k = @{@"jpg": @"public.jpeg", @"jpeg": @"public.jpeg", @"png": @"public.png", @"gif": @"com.compuserve.gif", @"webp": @"org.webmproject.webp", @"heic": @"public.heic", @"avif": @"public.avif"}; });
  return k;
}

@implementation PHObject {
@package
  NSString *_id;
}
- (NSString *)localIdentifier { return _id ?: @""; }
- (BOOL)isEqual:(id)o { return o == self || ([o isMemberOfClass:self.class] && [((PHObject *)o).localIdentifier isEqual:self.localIdentifier]); }
- (NSUInteger)hash { return self.localIdentifier.hash; }
SAME
@end
@implementation PHFetchResult {
@package
  NSArray *_objects;
  PHFetchResult *(^_again)(void);
}
- (NSUInteger)count { return _objects.count; }
- (id)objectAtIndex:(NSUInteger)i {
  if (i >= _objects.count) [NSException raise:NSRangeException format:@"index %lu beyond the %lu objects of the fetch result", (unsigned long)i, (unsigned long)_objects.count];
  return _objects[i];
}
- (id)objectAtIndexedSubscript:(NSUInteger)i { return [self objectAtIndex:i]; }
- (BOOL)containsObject:(id)o { return [_objects containsObject:o]; }
- (NSUInteger)indexOfObject:(id)o { return _objects ? [_objects indexOfObject:o] : NSNotFound; }
- (id)firstObject { return _objects.firstObject; }
- (id)lastObject { return _objects.lastObject; }
- (NSArray *)objectsAtIndexes:(NSIndexSet *)i { return i.count ? [_objects objectsAtIndexes:i] ?: @[] : @[]; }
- (void)enumerateObjectsUsingBlock:(void (NS_NOESCAPE ^)(id, NSUInteger, BOOL *))b { [_objects enumerateObjectsUsingBlock:b]; }
- (void)enumerateObjectsWithOptions:(NSEnumerationOptions)o usingBlock:(void (NS_NOESCAPE ^)(id, NSUInteger, BOOL *))b { [_objects enumerateObjectsWithOptions:o usingBlock:b]; }
- (void)enumerateObjectsAtIndexes:(NSIndexSet *)i options:(NSEnumerationOptions)o usingBlock:(void (NS_NOESCAPE ^)(id, NSUInteger, BOOL *))b { [_objects enumerateObjectsAtIndexes:i options:o usingBlock:b]; }
- (NSUInteger)countOfAssetsWithMediaType:(PHAssetMediaType)t {
  NSUInteger n = 0;
  for (id o in _objects) n += [o isKindOfClass:PHAsset.class] && ((PHAsset *)o).mediaType == t;
  return n;
}
- (NSUInteger)countByEnumeratingWithState:(NSFastEnumerationState *)s objects:(id __unsafe_unretained *)o count:(NSUInteger)n { return [_objects countByEnumeratingWithState:s objects:o count:n]; }
SAME
@end
@implementation PHFetchOptions
- (id)copyWithZone:(NSZone *)z {
  PHFetchOptions *o = [PHFetchOptions new];
  o.predicate = _predicate, o.sortDescriptors = _sortDescriptors, o.includeHiddenAssets = _includeHiddenAssets, o.includeAllBurstAssets = _includeAllBurstAssets, o.wantsIncrementalChangeDetails = _wantsIncrementalChangeDetails, o.fetchLimit = _fetchLimit;
  return o;
}
@end
static PHFetchResult *fetched(PHFetchOptions *o, NSArray *(^list)(void)) {
  NSArray *a = list();
  if (o.predicate) a = [a filteredArrayUsingPredicate:o.predicate];
  if (o.sortDescriptors.count) a = [a sortedArrayUsingDescriptors:o.sortDescriptors];
  if (o.fetchLimit && a.count > o.fetchLimit) a = [a subarrayWithRange:NSMakeRange(0, o.fetchLimit)];
  PHFetchResult *r = [PHFetchResult new];
  r->_objects = a;
  o = [o copy];
  r->_again = ^{ return fetched(o, list); };
  return r;
}
@implementation PHCollection {
@package
  NSString *_title;
}
- (NSString *)localizedTitle { return _title; }
@end
@implementation PHAssetCollection {
@package
  PHAssetCollectionType _type;
  PHAssetCollectionSubtype _subtype;
  NSSet *_ids;  // of an album that the app made; otherwise nil
}
static PHAssetCollection *album(NSString *i, NSString *title, PHAssetCollectionType t, PHAssetCollectionSubtype s, NSArray *ids) {
  PHAssetCollection *c = [PHAssetCollection new];
  c->_id = i, c->_title = title, c->_type = t, c->_subtype = s, c->_ids = ids ? [NSSet setWithArray:ids] : nil;
  return c;
}
- (PHAssetCollectionType)assetCollectionType { return _type; }
- (PHAssetCollectionSubtype)assetCollectionSubtype { return _subtype; }
- (BOOL)simHas:(PHAsset *)a {
  if (_ids) return [_ids containsObject:a.localIdentifier];
  if (_type == PHAssetCollectionTypeAlbum) return [[@"folder:" stringByAppendingString:a.localIdentifier.stringByDeletingLastPathComponent] isEqual:_id];
  switch (_subtype) {
    case PHAssetCollectionSubtypeSmartAlbumUserLibrary: return YES;
    case PHAssetCollectionSubtypeSmartAlbumFavorites: return a.favorite;
    case PHAssetCollectionSubtypeSmartAlbumRecentlyAdded: return a.creationDate.timeIntervalSinceNow > -30 * 86400;
    case PHAssetCollectionSubtypeSmartAlbumAnimated: return [a.localIdentifier.pathExtension.lowercaseString isEqual:@"gif"];
    default: return NO;
  }
}
- (NSUInteger)estimatedAssetCount { return [PHAsset fetchAssetsInAssetCollection:self options:nil].count; }
- (NSDate *)startDate { return ((PHAsset *)[PHAsset fetchAssetsInAssetCollection:self options:nil].firstObject).creationDate; }
- (NSDate *)endDate { return ((PHAsset *)[PHAsset fetchAssetsInAssetCollection:self options:nil].lastObject).creationDate; }
- (NSArray *)localizedLocationNames { return @[]; }
static NSArray *albums(PHAssetCollectionType type) {
  if (!readable()) return @[];
  NSMutableArray *all = [NSMutableArray new];
  if (type == PHAssetCollectionTypeSmartAlbum) {
#define SMART(i, title, s) [all addObject:album(i, title, type, PHAssetCollectionSubtypeSmartAlbum##s, nil)];
    SMART(@"recents", @"Recents", UserLibrary) SMART(@"favorites", @"Favorites", Favorites) SMART(@"videos", @"Videos", Videos) SMART(@"added", @"Recently Added", RecentlyAdded)
    SMART(@"animated", @"Animated", Animated) SMART(@"screenshots", @"Screenshots", Screenshots) SMART(@"selfies", @"Selfies", SelfPortraits) SMART(@"panoramas", @"Panoramas", Panoramas) SMART(@"live", @"Live Photos", LivePhotos)
#undef SMART
  } else if (type == PHAssetCollectionTypeAlbum) {
    NSMutableSet *folders = [NSMutableSet new];
    for (PHAsset *a in [PHAsset fetchAssetsWithOptions:nil]) if ([a.localIdentifier containsString:@"/"]) [folders addObject:a.localIdentifier.stringByDeletingLastPathComponent];
    for (NSString *f in [folders.allObjects sortedArrayUsingSelector:@selector(compare:)]) [all addObject:album([@"folder:" stringByAppendingString:f], f.lastPathComponent, type, PHAssetCollectionSubtypeAlbumRegular, nil)];
    NSDictionary *made = notes()[@"albums"];
    for (NSString *i in [made.allKeys sortedArrayUsingSelector:@selector(compare:)]) [all addObject:album(i, made[i][@"title"], type, PHAssetCollectionSubtypeAlbumRegular, made[i][@"assets"] ?: @[])];
  }
  return all;
}
+ (PHFetchResult *)fetchAssetCollectionsWithType:(PHAssetCollectionType)t subtype:(PHAssetCollectionSubtype)s options:(PHFetchOptions *)o {
  return fetched(o, ^NSArray * {
    NSMutableArray *found = [NSMutableArray new];
    for (PHAssetCollection *c in albums(t)) if (s == PHAssetCollectionSubtypeAny || c->_subtype == s) [found addObject:c];
    return found;
  });
}
+ (PHFetchResult *)fetchAssetCollectionsWithLocalIdentifiers:(NSArray *)i options:(PHFetchOptions *)o {
  return fetched(o, ^NSArray * {
    NSMutableArray *found = [NSMutableArray new];
    for (PHAssetCollection *c in [albums(PHAssetCollectionTypeSmartAlbum) arrayByAddingObjectsFromArray:albums(PHAssetCollectionTypeAlbum)]) if ([i containsObject:c.localIdentifier]) [found addObject:c];
    return found;
  });
}
@end
@implementation PHContentEditingInput {
@package
  NSURL *_url;
  NSString *_kind;
}
- (NSURL *)fullSizeImageURL { return _url; }
- (NSString *)uniformTypeIdentifier { return _kind; }
@end
@implementation PHContentEditingInputRequestOptions
@end
@implementation PHAsset {
@package
  NSString *_path;
  NSDate *_date;
  BOOL _favorite;
  NSUInteger _width, _height;
}
- (PHAssetMediaType)mediaType { return PHAssetMediaTypeImage; }
- (NSDate *)creationDate { return _date; }
- (NSDate *)modificationDate { return _date; }
- (BOOL)isFavorite { return _favorite; }
// These two aren't in the headers, but apps ask for them by key.
- (NSString *)filename { return _path.lastPathComponent; }
- (NSString *)uniformTypeIdentifier { return kinds()[_path.pathExtension.lowercaseString]; }
/// Read once it is asked for, and as the picture is seen, not as its rows are stored.
- (void)simMeasure {
  @synchronized(self) {
    if (_width) return;
    CGImageSourceRef s = CGImageSourceCreateWithURL((__bridge CFURLRef)[NSURL fileURLWithPath:_path], NULL);
    NSDictionary *p = s ? CFBridgingRelease(CGImageSourceCopyPropertiesAtIndex(s, 0, NULL)) : nil;
    if (s) CFRelease(s);
    BOOL turned = [p[(__bridge id)kCGImagePropertyOrientation] intValue] > 4;
    _width = MAX(1, [p[(__bridge id)(turned ? kCGImagePropertyPixelHeight : kCGImagePropertyPixelWidth)] intValue]);
    _height = MAX(1, [p[(__bridge id)(turned ? kCGImagePropertyPixelWidth : kCGImagePropertyPixelHeight)] intValue]);
  }
}
- (NSUInteger)pixelWidth { [self simMeasure]; return _width; }
- (NSUInteger)pixelHeight { [self simMeasure]; return _height; }
/// The oldest first, as on a device.
static NSArray *assets(BOOL (^include)(PHAsset *)) {
  if (!readable()) return @[];
  NSMutableArray *all = [NSMutableArray new];
  NSSet *favorites = [NSSet setWithArray:notes()[@"favorites"] ?: @[]];
  for (NSString *p in [NSFileManager.defaultManager enumeratorAtPath:folder()]) {
    if ([p hasPrefix:@"."] || [p containsString:@"/."] || !kinds()[p.pathExtension.lowercaseString]) continue;
    PHAsset *a = [PHAsset new];
    a->_id = p, a->_path = [folder() stringByAppendingPathComponent:p], a->_favorite = [favorites containsObject:p];
    a->_date = [NSFileManager.defaultManager attributesOfItemAtPath:a->_path.stringByResolvingSymlinksInPath error:NULL].fileModificationDate;
    if (a->_date && (!include || include(a))) [all addObject:a];
  }
  return [all sortedArrayUsingComparator:^NSComparisonResult(PHAsset *a, PHAsset *b) { return [a->_date compare:b->_date] ?: [b->_id compare:a->_id]; }];
}
+ (PHFetchResult *)fetchAssetsWithOptions:(PHFetchOptions *)o { return fetched(o, ^{ return assets(nil); }); }
+ (PHFetchResult *)fetchAssetsWithMediaType:(PHAssetMediaType)t options:(PHFetchOptions *)o { return fetched(o, ^{ return assets(^(PHAsset *a) { return (BOOL)(a.mediaType == t); }); }); }
+ (PHFetchResult *)fetchAssetsInAssetCollection:(PHAssetCollection *)c options:(PHFetchOptions *)o { return fetched(o, ^{ return assets(^(PHAsset *a) { return [c simHas:a]; }); }); }
+ (PHFetchResult *)fetchKeyAssetsInAssetCollection:(PHAssetCollection *)c options:(PHFetchOptions *)o {
  PHFetchOptions *one = [PHFetchOptions new];
  one.fetchLimit = 1, one.sortDescriptors = @[[NSSortDescriptor sortDescriptorWithKey:@"creationDate" ascending:NO]];
  return [self fetchAssetsInAssetCollection:c options:one];
}
+ (PHFetchResult *)fetchAssetsWithLocalIdentifiers:(NSArray *)i options:(PHFetchOptions *)o { return fetched(o, ^{ return assets(^(PHAsset *a) { return [i containsObject:a.localIdentifier]; }); }); }
+ (PHFetchResult *)fetchAssetsWithBurstIdentifier:(NSString *)i options:(PHFetchOptions *)o { return [PHFetchResult new]; }
- (PHContentEditingInputRequestID)requestContentEditingInputWithOptions:(PHContentEditingInputRequestOptions *)o completionHandler:(void (^)(PHContentEditingInput *, NSDictionary *))h {
  PHContentEditingInput *input = [PHContentEditingInput new];
  input->_url = [NSURL fileURLWithPath:_path], input->_kind = self.uniformTypeIdentifier;
  dispatch_async(dispatch_get_main_queue(), ^{ h(input, @{}); });
  return 1;
}
- (void)cancelContentEditingInputRequest:(PHContentEditingInputRequestID)i {}
@end
@implementation PHObjectChangeDetails
@end
@implementation PHFetchResultChangeDetails {
@package
  PHFetchResult *_old, *_new;
  NSIndexSet *_gone, *_added;
}
- (PHFetchResult *)fetchResultBeforeChanges { return _old; }
- (PHFetchResult *)fetchResultAfterChanges { return _new; }
- (BOOL)hasIncrementalChanges { return YES; }
- (NSIndexSet *)removedIndexes { return _gone; }
- (NSIndexSet *)insertedIndexes { return _added; }
- (NSArray *)removedObjects { return [_old objectsAtIndexes:_gone]; }
- (NSArray *)insertedObjects { return [_new objectsAtIndexes:_added]; }
- (NSArray *)changedObjects { return @[]; }
- (void)enumerateMovesWithBlock:(void (^)(NSUInteger, NSUInteger))h {}
@end
@implementation PHChange
- (PHObjectChangeDetails *)changeDetailsForObject:(PHObject *)o { return nil; }
/// Fetches again and says what is different.
- (PHFetchResultChangeDetails *)changeDetailsForFetchResult:(PHFetchResult *)old {
  PHFetchResult *new = old->_again ? old->_again() : nil;
  if (!new) return nil;
  NSSet *before = [NSSet setWithArray:old->_objects ?: @[]], *after = [NSSet setWithArray:new->_objects ?: @[]];
  PHFetchResultChangeDetails *d = [PHFetchResultChangeDetails new];
  d->_old = old, d->_new = new;
  d->_gone = [old->_objects indexesOfObjectsPassingTest:^BOOL(id o, NSUInteger i, BOOL *stop) { return ![after containsObject:o]; }] ?: [NSIndexSet indexSet];
  d->_added = [new->_objects indexesOfObjectsPassingTest:^BOOL(id o, NSUInteger i, BOOL *stop) { return ![before containsObject:o]; }] ?: [NSIndexSet indexSet];
  return d->_gone.count || d->_added.count ? d : nil;
}
@end
static NSHashTable *observers;
static NSMutableArray *steps;  // the work of the change block that runs now
@implementation PHPhotoLibrary
+ (PHPhotoLibrary *)sharedPhotoLibrary {
  static PHPhotoLibrary *l;
  static dispatch_once_t once;
  dispatch_once(&once, ^{ l = [PHPhotoLibrary new]; });
  return l;
}
+ (PHAuthorizationStatus)authorizationStatus { const char *a = getenv("SIM_PHOTOS_ACCESS"); return a && !strcmp(a, "deny") ? PHAuthorizationStatusDenied : PHAuthorizationStatusAuthorized; }
+ (PHAuthorizationStatus)authorizationStatusForAccessLevel:(PHAccessLevel)l { return self.authorizationStatus; }
+ (void)requestAuthorization:(void (^)(PHAuthorizationStatus))h { later(^{ h(self.authorizationStatus); }); }
+ (void)requestAuthorizationForAccessLevel:(PHAccessLevel)l handler:(void (^)(PHAuthorizationStatus))h { [self requestAuthorization:h]; }
- (void)performChanges:(dispatch_block_t)c completionHandler:(void (^)(BOOL, NSError *))h {
  later(^{
    NSError *e;
    BOOL ok = [self performChangesAndWait:c error:&e];
    if (h) h(ok, e);
  });
}
- (BOOL)performChangesAndWait:(NS_NOESCAPE dispatch_block_t)c error:(NSError **)e {
  BOOL ok = readable();
  NSArray *all;
  @synchronized(PHPhotoLibrary.class) {
    steps = [NSMutableArray new];
    if (ok) c();
    for (BOOL (^step)(void) in steps) ok = step() && ok;
    steps = nil, all = observers.allObjects;
  }
  if (!ok && e) *e = failure();
  PHChange *change = [PHChange new];
  if (ok) later(^{ for (id<PHPhotoLibraryChangeObserver> o in all) [o photoLibraryDidChange:change]; });
  return ok;
}
- (void)registerChangeObserver:(id<PHPhotoLibraryChangeObserver>)o { @synchronized(PHPhotoLibrary.class) { observers = observers ?: [NSHashTable weakObjectsHashTable]; [observers addObject:o]; } }
- (void)unregisterChangeObserver:(id<PHPhotoLibraryChangeObserver>)o { @synchronized(PHPhotoLibrary.class) { [observers removeObject:o]; } }
@end
@implementation PHPhotoLibrary (PhotosUISupport)
- (void)presentLimitedLibraryPickerFromViewController:(UIViewController *)c {}
@end
@implementation PHObjectPlaceholder
@end
@implementation PHAssetChangeRequest {
@package
  NSString *_new;
}
- (PHObjectPlaceholder *)placeholderForCreatedAsset {
  if (!_new) return nil;
  PHObjectPlaceholder *p = [PHObjectPlaceholder new];
  p->_id = _new;
  return p;
}
- (void)simSave:(NSData *(^)(void))data as:(NSString *)extension {
  NSString *name = _new = [NSString stringWithFormat:@"IMG_%@.%@", [NSUUID.UUID.UUIDString substringToIndex:8], extension];
  [steps addObject:^{
    [NSFileManager.defaultManager createDirectoryAtPath:folder() withIntermediateDirectories:YES attributes:nil error:NULL];
    return [data() writeToFile:[folder() stringByAppendingPathComponent:name] atomically:YES];
  }];
}
+ (instancetype)creationRequestForAssetFromImage:(UIImage *)i { PHAssetChangeRequest *r = [self new]; [r simSave:^{ return UIImagePNGRepresentation(i); } as:@"png"]; return r; }
+ (instancetype)simFile:(NSURL *)u {
  if (![NSFileManager.defaultManager isReadableFileAtPath:u.path]) return nil;
  PHAssetChangeRequest *r = [self new];
  [r simSave:^{ return [NSData dataWithContentsOfURL:u]; } as:u.pathExtension.length ? u.pathExtension : @"jpg"];
  return r;
}
+ (instancetype)creationRequestForAssetFromImageAtFileURL:(NSURL *)u { return [self simFile:u]; }
+ (instancetype)creationRequestForAssetFromVideoAtFileURL:(NSURL *)u { return [self simFile:u]; }
+ (void)deleteAssets:(id<NSFastEnumeration>)list {
  for (PHAsset *a in list) {
    NSString *path = a->_path;
    [steps addObject:^{ return [NSFileManager.defaultManager removeItemAtPath:path error:NULL]; }];
  }
}
@end
@implementation PHAssetResourceCreationOptions
SAME
@end
@implementation PHAssetCollectionChangeRequest
+ (instancetype)creationRequestForAssetCollectionWithTitle:(NSString *)title { PHAssetCollectionChangeRequest *r = [self new]; r.title = title; return r; }
+ (instancetype)changeRequestForAssetCollection:(PHAssetCollection *)c { return nil; }
+ (void)deleteAssetCollections:(id<NSFastEnumeration>)c {}
- (PHObjectPlaceholder *)placeholderForCreatedAssetCollection { return [PHObjectPlaceholder new]; }
- (void)addAssets:(id<NSFastEnumeration>)a {}
- (void)removeAssets:(id<NSFastEnumeration>)a {}
@end
@implementation PHAssetCreationRequest
+ (instancetype)creationRequestForAsset { return [self new]; }
- (void)addResourceWithType:(PHAssetResourceType)t fileURL:(NSURL *)u options:(PHAssetResourceCreationOptions *)o {
  BOOL moves = o.shouldMoveFile;
  if (!_new && (t == PHAssetResourceTypePhoto || t == PHAssetResourceTypeVideo)) [self simSave:^{
    NSData *d = [NSData dataWithContentsOfURL:u];
    if (d && moves) [NSFileManager.defaultManager removeItemAtURL:u error:NULL];
    return d;
  } as:u.pathExtension.length ? u.pathExtension : t == PHAssetResourceTypeVideo ? @"mp4" : @"jpg"];
}
- (void)addResourceWithType:(PHAssetResourceType)t data:(NSData *)d options:(PHAssetResourceCreationOptions *)o {
  const char *b = d.length > 4 ? d.bytes : "    ";
  if (!_new && (t == PHAssetResourceTypePhoto || t == PHAssetResourceTypeVideo)) [self simSave:^{ return d; } as:t == PHAssetResourceTypeVideo ? @"mp4" : !memcmp(b, "\x89PNG", 4) ? @"png" : !memcmp(b, "GIF8", 4) ? @"gif" : @"jpg"];
}
@end
@implementation PHAssetResource {
@package
  PHAsset *_asset;
}
- (PHAssetResourceType)type { return PHAssetResourceTypePhoto; }
- (NSString *)assetLocalIdentifier { return _asset.localIdentifier; }
- (NSString *)uniformTypeIdentifier { return _asset.uniformTypeIdentifier; }
- (NSString *)originalFilename { return _asset.localIdentifier.lastPathComponent; }
+ (NSArray *)assetResourcesForAsset:(PHAsset *)a {
  if (!a) return @[];
  PHAssetResource *r = [PHAssetResource new];
  r->_asset = a;
  return @[r];
}
+ (NSArray *)assetResourcesForLivePhoto:(PHLivePhoto *)p { return @[]; }
@end
@implementation PHAssetResourceRequestOptions
SAME
@end
@implementation PHAssetResourceManager
+ (PHAssetResourceManager *)defaultManager {
  static PHAssetResourceManager *m;
  static dispatch_once_t once;
  dispatch_once(&once, ^{ m = [PHAssetResourceManager new]; });
  return m;
}
- (PHAssetResourceDataRequestID)requestDataForAssetResource:(PHAssetResource *)r options:(PHAssetResourceRequestOptions *)o dataReceivedHandler:(void (^)(NSData *))d completionHandler:(void (^)(NSError *))h {
  later(^{
    NSData *all = [NSData dataWithContentsOfFile:r->_asset->_path];
    if (all) d(all);
    h(all ? nil : failure());
  });
  return 1;
}
- (void)writeDataForAssetResource:(PHAssetResource *)r toFile:(NSURL *)u options:(PHAssetResourceRequestOptions *)o completionHandler:(void (^)(NSError *))h {
  later(^{ h([[NSData dataWithContentsOfFile:r->_asset->_path] writeToURL:u atomically:YES] ? nil : failure()); });
}
- (void)cancelDataRequest:(PHAssetResourceDataRequestID)i {}
@end
@implementation PHImageRequestOptions
SAME
@end
@implementation PHLivePhotoRequestOptions
SAME
@end
@implementation PHVideoRequestOptions
SAME
@end
@implementation PHLivePhoto
+ (PHLivePhotoRequestID)requestLivePhotoWithResourceFileURLs:(NSArray *)u placeholderImage:(UIImage *)i targetSize:(CGSize)s contentMode:(PHImageContentMode)m resultHandler:(void (^)(PHLivePhoto *, NSDictionary *))h {
  dispatch_async(dispatch_get_main_queue(), ^{ h(nil, @{PHLivePhotoInfoErrorKey: failure()}); });
  return 1;
}
SAME
@end
static PHImageRequestID next(void) {
  static PHImageRequestID last;
  return __sync_add_and_fetch(&last, 1);
}
// Answers that there is nothing, on the main queue.
static PHImageRequestID nothing(void (^give)(NSDictionary *info)) {
  PHImageRequestID i = next();
  dispatch_async(dispatch_get_main_queue(), ^{ give(@{PHImageErrorKey: failure(), PHImageResultRequestIDKey: @(i)}); });
  return i;
}
static NSMutableIndexSet *cancelled(void) {
  static NSMutableIndexSet *s;
  static dispatch_once_t once;
  dispatch_once(&once, ^{ s = [NSMutableIndexSet new]; });
  return s;
}
// Works in the background and answers on the main queue, or does both at once for a synchronous request.
static PHImageRequestID work(BOOL now, id (^make)(void), void (^give)(id result, NSDictionary *info)) {
  static dispatch_queue_t queue;
  static dispatch_once_t once;
  dispatch_once(&once, ^{ queue = dispatch_queue_create("Photos.pictures", dispatch_queue_attr_make_with_qos_class(DISPATCH_QUEUE_SERIAL, QOS_CLASS_USER_INITIATED, 0)); });
  PHImageRequestID i = next();
  dispatch_block_t (^answer)(void) = ^dispatch_block_t {
    BOOL stop;
    @synchronized(cancelled()) { stop = [cancelled() containsIndex:i]; [cancelled() removeIndex:i]; }
    id result = stop ? nil : make();
    NSMutableDictionary *info = [@{PHImageResultRequestIDKey: @(i), PHImageResultIsDegradedKey: @NO} mutableCopy];
    if (stop) info[PHImageCancelledKey] = @YES;
    else if (!result) info[PHImageErrorKey] = failure();
    return ^{ give(result, info); };
  };
  if (now) answer()();
  else dispatch_async(queue, ^{ dispatch_async(dispatch_get_main_queue(), answer()); });
  return i;
}
/// Upright, and no larger than asked for: the whole picture inside the size for fitting, or covering it for filling. Nothing is cut off.
static UIImage *picture(PHAsset *a, CGSize size, PHImageContentMode mode) {
  CGFloat w = a.pixelWidth, h = a.pixelHeight, x = size.width / w, y = size.height / h, longest = MAX(w, h);
  CGFloat scale = size.width <= 0 || size.height <= 0 ? 1 : MIN(1, mode == PHImageContentModeAspectFill ? MAX(x, y) : MIN(x, y));
  CGImageSourceRef s = CGImageSourceCreateWithURL((__bridge CFURLRef)[NSURL fileURLWithPath:a->_path], NULL);
  if (!s) return nil;
  NSDictionary *o = @{(__bridge id)kCGImageSourceCreateThumbnailFromImageAlways: @YES, (__bridge id)kCGImageSourceCreateThumbnailWithTransform: @YES, (__bridge id)kCGImageSourceThumbnailMaxPixelSize: @(MAX(1, ceil(longest * scale)))};
  CGImageRef i = CGImageSourceCreateThumbnailAtIndex(s, 0, (__bridge CFDictionaryRef)o);
  CFRelease(s);
  UIImage *made = i ? [UIImage imageWithCGImage:i] : nil;
  if (i) CGImageRelease(i);
  return made;
}
static uint32_t orientation(NSData *d) {
  CGImageSourceRef s = CGImageSourceCreateWithData((__bridge CFDataRef)d, NULL);
  NSDictionary *p = s ? CFBridgingRelease(CGImageSourceCopyPropertiesAtIndex(s, 0, NULL)) : nil;
  if (s) CFRelease(s);
  return [p[(__bridge id)kCGImagePropertyOrientation] intValue] ?: 1;
}
@implementation PHImageManager
+ (PHImageManager *)defaultManager {
  static PHImageManager *m;
  static dispatch_once_t once;
  dispatch_once(&once, ^{ m = [PHImageManager new]; });
  return m;
}
- (PHImageRequestID)requestImageForAsset:(PHAsset *)a targetSize:(CGSize)s contentMode:(PHImageContentMode)m options:(PHImageRequestOptions *)o resultHandler:(void (^)(UIImage *, NSDictionary *))h {
  return work(o.synchronous, ^{ return picture(a, s, m); }, h);
}
- (PHImageRequestID)requestImageDataForAsset:(PHAsset *)a options:(PHImageRequestOptions *)o resultHandler:(void (^)(NSData *, NSString *, NSInteger, NSDictionary *))h {
  // UIImageOrientation counts otherwise than the picture's file.
  static const NSInteger seen[] = {0, UIImageOrientationUp, UIImageOrientationUpMirrored, UIImageOrientationDown, UIImageOrientationDownMirrored, UIImageOrientationLeftMirrored, UIImageOrientationRight, UIImageOrientationRightMirrored, UIImageOrientationLeft};
  return [self requestImageDataAndOrientationForAsset:a options:o resultHandler:^(NSData *d, NSString *t, uint32_t turn, NSDictionary *i) { h(d, t, seen[turn < 9 ? turn : 1], i); }];
}
- (PHImageRequestID)requestImageDataAndOrientationForAsset:(PHAsset *)a options:(PHImageRequestOptions *)o resultHandler:(void (^)(NSData *, NSString *, uint32_t, NSDictionary *))h {
  return work(o.synchronous, ^{ return [NSData dataWithContentsOfFile:a->_path]; }, ^(NSData *d, NSDictionary *i) { h(d, d ? a.uniformTypeIdentifier : nil, d ? orientation(d) : 1, i); });
}
- (PHImageRequestID)requestLivePhotoForAsset:(PHAsset *)a targetSize:(CGSize)s contentMode:(PHImageContentMode)m options:(PHLivePhotoRequestOptions *)o resultHandler:(void (^)(PHLivePhoto *, NSDictionary *))h { return nothing(^(NSDictionary *i) { h(nil, i); }); }
- (PHImageRequestID)requestPlayerItemForVideo:(PHAsset *)a options:(PHVideoRequestOptions *)o resultHandler:(void (^)(AVPlayerItem *, NSDictionary *))h { return nothing(^(NSDictionary *i) { h(nil, i); }); }
- (PHImageRequestID)requestAVAssetForVideo:(PHAsset *)a options:(PHVideoRequestOptions *)o resultHandler:(void (^)(AVAsset *, AVAudioMix *, NSDictionary *))h { return nothing(^(NSDictionary *i) { h(nil, nil, i); }); }
- (PHImageRequestID)requestExportSessionForVideo:(PHAsset *)a options:(PHVideoRequestOptions *)o exportPreset:(NSString *)p resultHandler:(void (^)(AVAssetExportSession *, NSDictionary *))h { return nothing(^(NSDictionary *i) { h(nil, i); }); }
- (void)cancelImageRequest:(PHImageRequestID)i { if (i > 0) @synchronized(cancelled()) { [cancelled() addIndex:i]; } }
@end
@implementation PHCachingImageManager
- (void)startCachingImagesForAssets:(NSArray *)a targetSize:(CGSize)s contentMode:(PHImageContentMode)m options:(PHImageRequestOptions *)o {}
- (void)stopCachingImagesForAssets:(NSArray *)a targetSize:(CGSize)s contentMode:(PHImageContentMode)m options:(PHImageRequestOptions *)o {}
- (void)stopCachingImagesForAllAssets {}
@end

static UIColor *color(uint32_t hex, CGFloat alpha) { return [UIColor colorWithRed:(hex >> 16 & 255) / 255. green:(hex >> 8 & 255) / 255. blue:(hex & 255) / 255. alpha:alpha]; }
/// The eight landscapes that _PhotosCore draws for Swift apps.
static void drawSamples(NSString *to) {
  static const uint32_t skies[8][3] = {{0x4A90D9, 0xD8ECFA, 0x3F7D4E}, {0xF2709C, 0xFFC29B, 0x5B3A6E}, {0x141E4A, 0x5B5FA8, 0x10182E}, {0x36B5A2, 0xF5F3C7, 0x2A6E63}, {0xF7B733, 0xFFF0C2, 0xB5651D}, {0x8E9EAB, 0xEEF2F3, 0x55626B}, {0x7F53AC, 0xF3C5FF, 0x3D2C5E}, {0xD9483B, 0xFAD0A0, 0x4A1F2B}};
  [NSFileManager.defaultManager createDirectoryAtPath:to withIntermediateDirectories:YES attributes:nil error:NULL];
  for (int i = 0; i < 8; i++) {
    CGFloat w = i % 3 == 1 ? 900 : 1200, h = i % 3 == 1 ? 1200 : 900;
    UIGraphicsBeginImageContextWithOptions(CGSizeMake(w, h), YES, 1);
    CGContextRef c = UIGraphicsGetCurrentContext();
    CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
    CGGradientRef sky = CGGradientCreateWithColors(space, (__bridge CFArrayRef)@[(__bridge id)color(skies[i][0], 1).CGColor, (__bridge id)color(skies[i][1], 1).CGColor], NULL);
    CGContextDrawLinearGradient(c, sky, CGPointZero, CGPointMake(0, h * 0.7), kCGGradientDrawsBeforeStartLocation | kCGGradientDrawsAfterEndLocation);
    CGGradientRelease(sky), CGColorSpaceRelease(space);
    CGFloat sun = 110 + i * 9;
    CGContextSetFillColorWithColor(c, color(0xFFFFFF, 0.85).CGColor);
    CGContextFillEllipseInRect(c, CGRectMake(w * (0.2 + 0.08 * i), h * 0.38 - sun, sun, sun));
    for (int layer = 0; layer < 3; layer++) {
      CGContextMoveToPoint(c, 0, h);
      for (int step = 0; step <= 60; step++) {
        CGFloat t = step / 60., wave = sin(t * M_PI * (2 + layer) + i * 1.3 + layer * 2);
        CGContextAddLineToPoint(c, t * w, h - (h * (0.42 - 0.13 * layer) + wave * h * 0.06));
      }
      CGContextAddLineToPoint(c, w, h);
      CGContextClosePath(c);
      CGContextSetFillColorWithColor(c, color(skies[i][2], 0.45 + 0.27 * layer).CGColor);
      CGContextFillPath(c);
    }
    NSString *path = [to stringByAppendingPathComponent:[NSString stringWithFormat:@"IMG_%04d.png", i + 1]];
    [UIImagePNGRepresentation(UIGraphicsGetImageFromCurrentImageContext()) writeToFile:path atomically:YES];
    UIGraphicsEndImageContext();
    [NSFileManager.defaultManager setAttributes:@{NSFileModificationDate: [NSDate dateWithTimeIntervalSince1970:1735689600 + i * 86400]} ofItemAtPath:path error:NULL];
  }
}
