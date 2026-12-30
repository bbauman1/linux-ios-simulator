#import <Photos/Photos.h>
#import <PhotosUI/PhotosUI.h>
#define K(name) NSString *const name = @ #name;
K(PHPhotosErrorDomain) K(PHImageCancelledKey) K(PHImageErrorKey) K(PHImageResultIsDegradedKey) K(PHImageResultIsInCloudKey) K(PHImageResultRequestIDKey) K(PHLivePhotoInfoCancelledKey)
K(PHLivePhotoInfoIsDegradedKey) K(PHLivePhotoInfoErrorKey)
#undef K
CGSize const PHImageManagerMaximumSize = {-1, -1};
static NSError *failure(void) { return [NSError errorWithDomain:PHPhotosErrorDomain code:PHPhotosErrorInvalidResource userInfo:@{NSLocalizedDescriptionKey: @"The photo library is empty and can't be changed"}]; }
static void later(dispatch_block_t b) { if (b) dispatch_async(dispatch_get_global_queue(0, 0), b); }
#define SAME -(id)copyWithZone : (NSZone *)z { return self; }

@implementation PHObject
- (NSString *)localIdentifier { return @""; }
SAME
@end
@implementation PHFetchResult {
  NSArray *_objects;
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
- (NSUInteger)countOfAssetsWithMediaType:(PHAssetMediaType)t { return 0; }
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
@implementation PHCollection
@end
@implementation PHAssetCollection
- (NSUInteger)estimatedAssetCount { return NSNotFound; }
- (NSArray *)localizedLocationNames { return @[]; }
+ (PHFetchResult *)fetchAssetCollectionsWithType:(PHAssetCollectionType)t subtype:(PHAssetCollectionSubtype)s options:(PHFetchOptions *)o { return [PHFetchResult new]; }
+ (PHFetchResult *)fetchAssetCollectionsWithLocalIdentifiers:(NSArray *)i options:(PHFetchOptions *)o { return [PHFetchResult new]; }
@end
@implementation PHContentEditingInput
@end
@implementation PHContentEditingInputRequestOptions
@end
@implementation PHAsset
+ (PHFetchResult *)fetchAssetsWithOptions:(PHFetchOptions *)o { return [PHFetchResult new]; }
+ (PHFetchResult *)fetchAssetsWithMediaType:(PHAssetMediaType)t options:(PHFetchOptions *)o { return [PHFetchResult new]; }
+ (PHFetchResult *)fetchAssetsInAssetCollection:(PHAssetCollection *)c options:(PHFetchOptions *)o { return [PHFetchResult new]; }
+ (PHFetchResult *)fetchKeyAssetsInAssetCollection:(PHAssetCollection *)c options:(PHFetchOptions *)o { return [PHFetchResult new]; }
+ (PHFetchResult *)fetchAssetsWithLocalIdentifiers:(NSArray *)i options:(PHFetchOptions *)o { return [PHFetchResult new]; }
+ (PHFetchResult *)fetchAssetsWithBurstIdentifier:(NSString *)i options:(PHFetchOptions *)o { return [PHFetchResult new]; }
- (PHContentEditingInputRequestID)requestContentEditingInputWithOptions:(PHContentEditingInputRequestOptions *)o completionHandler:(void (^)(PHContentEditingInput *, NSDictionary *))h {
  dispatch_async(dispatch_get_main_queue(), ^{ h(nil, @{}); });
  return 1;
}
- (void)cancelContentEditingInputRequest:(PHContentEditingInputRequestID)i {}
@end
@implementation PHObjectChangeDetails
@end
@implementation PHFetchResultChangeDetails
- (void)enumerateMovesWithBlock:(void (^)(NSUInteger, NSUInteger))h {}
@end
@implementation PHChange
- (PHObjectChangeDetails *)changeDetailsForObject:(PHObject *)o { return nil; }
- (PHFetchResultChangeDetails *)changeDetailsForFetchResult:(PHFetchResult *)o { return nil; }
@end
@implementation PHPhotoLibrary
+ (PHPhotoLibrary *)sharedPhotoLibrary {
  static PHPhotoLibrary *l;
  static dispatch_once_t once;
  dispatch_once(&once, ^{ l = [PHPhotoLibrary new]; });
  return l;
}
+ (PHAuthorizationStatus)authorizationStatus { return PHAuthorizationStatusAuthorized; }
+ (PHAuthorizationStatus)authorizationStatusForAccessLevel:(PHAccessLevel)l { return PHAuthorizationStatusAuthorized; }
+ (void)requestAuthorization:(void (^)(PHAuthorizationStatus))h { later(^{ h(PHAuthorizationStatusAuthorized); }); }
+ (void)requestAuthorizationForAccessLevel:(PHAccessLevel)l handler:(void (^)(PHAuthorizationStatus))h { [self requestAuthorization:h]; }
- (void)performChanges:(dispatch_block_t)c completionHandler:(void (^)(BOOL, NSError *))h {
  later(^{
    c();
    if (h) h(NO, failure());
  });
}
- (BOOL)performChangesAndWait:(NS_NOESCAPE dispatch_block_t)c error:(NSError **)e {
  c();
  if (e) *e = failure();
  return NO;
}
- (void)registerChangeObserver:(id<PHPhotoLibraryChangeObserver>)o {}
- (void)unregisterChangeObserver:(id<PHPhotoLibraryChangeObserver>)o {}
@end
@implementation PHPhotoLibrary (PhotosUISupport)
- (void)presentLimitedLibraryPickerFromViewController:(UIViewController *)c {}
@end
@implementation PHObjectPlaceholder
@end
@implementation PHAssetChangeRequest
+ (instancetype)creationRequestForAssetFromImage:(UIImage *)i { return [self new]; }
+ (instancetype)creationRequestForAssetFromImageAtFileURL:(NSURL *)u { return [self new]; }
+ (instancetype)creationRequestForAssetFromVideoAtFileURL:(NSURL *)u { return [self new]; }
+ (void)deleteAssets:(id<NSFastEnumeration>)a {}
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
- (void)addResourceWithType:(PHAssetResourceType)t fileURL:(NSURL *)u options:(PHAssetResourceCreationOptions *)o {}
- (void)addResourceWithType:(PHAssetResourceType)t data:(NSData *)d options:(PHAssetResourceCreationOptions *)o {}
@end
@implementation PHAssetResource
+ (NSArray *)assetResourcesForAsset:(PHAsset *)a { return @[]; }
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
  later(^{ h(failure()); });
  return 1;
}
- (void)writeDataForAssetResource:(PHAssetResource *)r toFile:(NSURL *)u options:(PHAssetResourceRequestOptions *)o completionHandler:(void (^)(NSError *))h { later(^{ h(failure()); }); }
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
// Answers on the main queue, or at once for a synchronous request.
static PHImageRequestID answer(BOOL now, void (^give)(NSDictionary *info)) {
  static PHImageRequestID last;
  PHImageRequestID i = __sync_add_and_fetch(&last, 1);
  NSDictionary *info = @{PHImageErrorKey: failure(), PHImageResultRequestIDKey: @(i)};
  if (now) give(info);
  else dispatch_async(dispatch_get_main_queue(), ^{ give(info); });
  return i;
}
@implementation PHImageManager
+ (PHImageManager *)defaultManager {
  static PHImageManager *m;
  static dispatch_once_t once;
  dispatch_once(&once, ^{ m = [PHImageManager new]; });
  return m;
}
- (PHImageRequestID)requestImageForAsset:(PHAsset *)a targetSize:(CGSize)s contentMode:(PHImageContentMode)m options:(PHImageRequestOptions *)o resultHandler:(void (^)(UIImage *, NSDictionary *))h { return answer(o.synchronous, ^(NSDictionary *i) { h(nil, i); }); }
- (PHImageRequestID)requestImageDataForAsset:(PHAsset *)a options:(PHImageRequestOptions *)o resultHandler:(void (^)(NSData *, NSString *, NSInteger, NSDictionary *))h { return answer(o.synchronous, ^(NSDictionary *i) { h(nil, nil, 0, i); }); }
- (PHImageRequestID)requestImageDataAndOrientationForAsset:(PHAsset *)a options:(PHImageRequestOptions *)o resultHandler:(void (^)(NSData *, NSString *, uint32_t, NSDictionary *))h { return answer(o.synchronous, ^(NSDictionary *i) { h(nil, nil, 1, i); }); }
- (PHImageRequestID)requestLivePhotoForAsset:(PHAsset *)a targetSize:(CGSize)s contentMode:(PHImageContentMode)m options:(PHLivePhotoRequestOptions *)o resultHandler:(void (^)(PHLivePhoto *, NSDictionary *))h { return answer(NO, ^(NSDictionary *i) { h(nil, i); }); }
- (PHImageRequestID)requestPlayerItemForVideo:(PHAsset *)a options:(PHVideoRequestOptions *)o resultHandler:(void (^)(AVPlayerItem *, NSDictionary *))h { return answer(NO, ^(NSDictionary *i) { h(nil, i); }); }
- (PHImageRequestID)requestAVAssetForVideo:(PHAsset *)a options:(PHVideoRequestOptions *)o resultHandler:(void (^)(AVAsset *, AVAudioMix *, NSDictionary *))h { return answer(NO, ^(NSDictionary *i) { h(nil, nil, i); }); }
- (PHImageRequestID)requestExportSessionForVideo:(PHAsset *)a options:(PHVideoRequestOptions *)o exportPreset:(NSString *)p resultHandler:(void (^)(AVAssetExportSession *, NSDictionary *))h { return answer(NO, ^(NSDictionary *i) { h(nil, i); }); }
- (void)cancelImageRequest:(PHImageRequestID)i {}
@end
@implementation PHCachingImageManager
- (void)startCachingImagesForAssets:(NSArray *)a targetSize:(CGSize)s contentMode:(PHImageContentMode)m options:(PHImageRequestOptions *)o {}
- (void)stopCachingImagesForAssets:(NSArray *)a targetSize:(CGSize)s contentMode:(PHImageContentMode)m options:(PHImageRequestOptions *)o {}
- (void)stopCachingImagesForAllAssets {}
@end
