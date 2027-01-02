// The photo library for code from before Photos. It reads and saves through Photos.m, so both show the same pictures. See AssetsLibrary.h.
#import <AssetsLibrary/AssetsLibrary.h>
#import <Photos/Photos.h>
#import <UIKit/UIKit.h>
#define NAME(n) NSString *const n = @#n
NAME(ALErrorInvalidProperty); NAME(ALAssetPropertyType); NAME(ALAssetPropertyLocation); NAME(ALAssetPropertyDuration); NAME(ALAssetPropertyOrientation); NAME(ALAssetPropertyDate);
NAME(ALAssetPropertyRepresentations); NAME(ALAssetPropertyURLs); NAME(ALAssetPropertyAssetURL); NAME(ALAssetTypePhoto); NAME(ALAssetTypeVideo); NAME(ALAssetTypeUnknown);
NAME(ALAssetsGroupPropertyName); NAME(ALAssetsGroupPropertyType); NAME(ALAssetsGroupPropertyPersistentID); NAME(ALAssetsGroupPropertyURL); NAME(ALAssetsLibraryErrorDomain);
NAME(ALAssetsLibraryChangedNotification); NAME(ALAssetLibraryUpdatedAssetsKey); NAME(ALAssetLibraryInsertedAssetGroupsKey); NAME(ALAssetLibraryUpdatedAssetGroupsKey); NAME(ALAssetLibraryDeletedAssetGroupsKey);

static NSURL *address(NSString *kind, NSString *identifier) {
  NSURLComponents *c = [NSURLComponents new];
  c.scheme = @"assets-library", c.host = kind, c.path = @"/", c.queryItems = @[[NSURLQueryItem queryItemWithName:@"id" value:identifier]];
  return c.URL;
}
static NSString *identifierIn(NSURL *url) {
  for (NSURLQueryItem *i in [NSURLComponents componentsWithURL:url resolvingAgainstBaseURL:NO].queryItems) if ([i.name isEqual:@"id"]) return i.value;
  return nil;
}
static UIImage *picture(PHAsset *asset, CGFloat side, PHImageContentMode mode) {
  PHImageRequestOptions *now = [PHImageRequestOptions new];
  now.synchronous = YES;
  __block UIImage *made = nil;
  [PHImageManager.defaultManager requestImageForAsset:asset targetSize:side ? CGSizeMake(side, side) : PHImageManagerMaximumSize contentMode:mode options:now resultHandler:^(UIImage *i, NSDictionary *info) { made = i; }];
  return made;
}

@interface ALAssetRepresentation ()
- (instancetype)initWithAsset:(PHAsset *)asset;
@end
@interface ALAsset ()
- (instancetype)initWithAsset:(PHAsset *)asset;
@end
@interface ALAssetsGroup ()
- (instancetype)initWithAlbum:(PHAssetCollection *)album;
@end

// The pictures handed out stay with the object that made them, as the caller doesn't own them.
@implementation ALAssetRepresentation {
  PHAsset *_asset;
  NSData *_data;
  NSString *_type;
  UIImage *_full, *_screen;
}
- (instancetype)initWithAsset:(PHAsset *)asset {
  if ((self = [super init])) {
    _asset = asset;
    PHImageRequestOptions *now = [PHImageRequestOptions new];
    now.synchronous = YES;
    __block NSData *data = nil;
    __block NSString *type = nil;
    [PHImageManager.defaultManager requestImageDataAndOrientationForAsset:asset options:now resultHandler:^(NSData *d, NSString *t, uint32_t o, NSDictionary *info) { data = d, type = t; }];
    _data = data, _type = type;
  }
  return self;
}
- (NSString *)UTI { return _type ?: @"public.data"; }
- (CGSize)dimensions { return CGSizeMake(_asset.pixelWidth, _asset.pixelHeight); }
- (long long)size { return _data.length; }
- (NSUInteger)getBytes:(uint8_t *)buffer fromOffset:(long long)offset length:(NSUInteger)length error:(NSError **)error {
  if (offset < 0 || offset >= (long long)_data.length) return 0;
  NSUInteger n = MIN(length, _data.length - (NSUInteger)offset);
  [_data getBytes:buffer range:NSMakeRange(offset, n)];
  return n;
}
- (CGImageRef)fullResolutionImage { return (_full = _full ?: picture(_asset, 0, PHImageContentModeAspectFit)).CGImage; }
- (CGImageRef)CGImageWithOptions:(NSDictionary *)options { return self.fullResolutionImage; }
- (CGImageRef)fullScreenImage {
  CGSize s = UIScreen.mainScreen.nativeBounds.size;
  return (_screen = _screen ?: picture(_asset, MAX(s.width, s.height), PHImageContentModeAspectFit)).CGImage;
}
- (NSURL *)url { return address(@"asset", _asset.localIdentifier); }
- (NSDictionary *)metadata { return @{}; }
// Photos turns the pictures upright already.
- (ALAssetOrientation)orientation { return ALAssetOrientationUp; }
- (float)scale { return 1; }
- (NSString *)filename { return _asset.localIdentifier.lastPathComponent ?: @""; }
@end

@implementation ALAsset {
  PHAsset *_asset;
  ALAssetRepresentation *_representation;
  UIImage *_square, *_small;
}
- (instancetype)initWithAsset:(PHAsset *)asset {
  if ((self = [super init])) _asset = asset;
  return self;
}
- (id)valueForProperty:(NSString *)p {
  NSURL *url = address(@"asset", _asset.localIdentifier);
  if ([p isEqual:ALAssetPropertyType]) return _asset.mediaType == PHAssetMediaTypeImage ? ALAssetTypePhoto : _asset.mediaType == PHAssetMediaTypeVideo ? ALAssetTypeVideo : ALAssetTypeUnknown;
  if ([p isEqual:ALAssetPropertyDate]) return _asset.creationDate;
  if ([p isEqual:ALAssetPropertyLocation]) return _asset.location;
  if ([p isEqual:ALAssetPropertyOrientation]) return @(ALAssetOrientationUp);
  if ([p isEqual:ALAssetPropertyDuration]) return _asset.mediaType == PHAssetMediaTypeVideo ? @(_asset.duration) : ALErrorInvalidProperty;
  if ([p isEqual:ALAssetPropertyAssetURL]) return url;
  if ([p isEqual:ALAssetPropertyRepresentations]) return @[self.defaultRepresentation.UTI];
  if ([p isEqual:ALAssetPropertyURLs]) return @{self.defaultRepresentation.UTI: url};
  return ALErrorInvalidProperty;
}
- (ALAssetRepresentation *)defaultRepresentation { return _representation = _representation ?: [[ALAssetRepresentation alloc] initWithAsset:_asset]; }
- (ALAssetRepresentation *)representationForUTI:(NSString *)type { return [self.defaultRepresentation.UTI isEqual:type] ? self.defaultRepresentation : nil; }
- (CGImageRef)thumbnail { return (_square = _square ?: picture(_asset, 150, PHImageContentModeAspectFill)).CGImage; }
- (CGImageRef)aspectRatioThumbnail { return (_small = _small ?: picture(_asset, 240, PHImageContentModeAspectFit)).CGImage; }
- (ALAsset *)originalAsset { return nil; }
- (BOOL)isEditable { return NO; }
@end

@interface ALAssetsFilter ()
@property(nonatomic) PHAssetMediaType type;  // unknown stands for all
@end
@implementation ALAssetsFilter
+ (ALAssetsFilter *)filter:(PHAssetMediaType)type {
  ALAssetsFilter *f = [self new];
  f.type = type;
  return f;
}
+ (ALAssetsFilter *)allPhotos { return [self filter:PHAssetMediaTypeImage]; }
+ (ALAssetsFilter *)allVideos { return [self filter:PHAssetMediaTypeVideo]; }
+ (ALAssetsFilter *)allAssets { return [self filter:PHAssetMediaTypeUnknown]; }
@end

@implementation ALAssetsGroup {
  PHAssetCollection *_album;  // nil for all pictures
  PHAssetMediaType _type;
  UIImage *_poster;
}
- (instancetype)initWithAlbum:(PHAssetCollection *)album {
  if ((self = [super init])) _album = album;
  return self;
}
- (NSArray<PHAsset *> *)assets {
  PHFetchResult<PHAsset *> *all = _album ? [PHAsset fetchAssetsInAssetCollection:_album options:nil] : [PHAsset fetchAssetsWithOptions:nil];
  NSMutableArray *found = [NSMutableArray array];
  for (PHAsset *a in all) if (!_type || a.mediaType == _type) [found addObject:a];
  return found;
}
- (id)valueForProperty:(NSString *)p {
  NSString *identifier = _album ? _album.localIdentifier : @"saved";
  if ([p isEqual:ALAssetsGroupPropertyName]) return _album ? _album.localizedTitle : @"Camera Roll";
  if ([p isEqual:ALAssetsGroupPropertyType]) return @(_album ? ALAssetsGroupAlbum : ALAssetsGroupSavedPhotos);
  if ([p isEqual:ALAssetsGroupPropertyPersistentID]) return identifier;
  if ([p isEqual:ALAssetsGroupPropertyURL]) return address(@"group", identifier);
  return ALErrorInvalidProperty;
}
- (CGImageRef)posterImage {
  PHAsset *last = self.assets.lastObject;
  if (!_poster && last) _poster = picture(last, 150, PHImageContentModeAspectFill);
  return _poster.CGImage;
}
- (void)setAssetsFilter:(ALAssetsFilter *)f { _type = f.type; }
- (NSInteger)numberOfAssets { return self.assets.count; }
- (void)enumerateAssetsUsingBlock:(ALAssetsGroupEnumerationResultsBlock)block { [self enumerateAssetsWithOptions:0 usingBlock:block]; }
- (void)enumerateAssetsWithOptions:(NSEnumerationOptions)o usingBlock:(ALAssetsGroupEnumerationResultsBlock)block {
  [self enumerateAssetsAtIndexes:[NSIndexSet indexSetWithIndexesInRange:NSMakeRange(0, self.assets.count)] options:o usingBlock:block];
}
- (void)enumerateAssetsAtIndexes:(NSIndexSet *)indexes options:(NSEnumerationOptions)o usingBlock:(ALAssetsGroupEnumerationResultsBlock)block {
  NSArray<PHAsset *> *assets = self.assets;
  __block BOOL stopped = NO;
  [indexes enumerateIndexesWithOptions:o & NSEnumerationReverse usingBlock:^(NSUInteger i, BOOL *stop) {
    block([[ALAsset alloc] initWithAsset:assets[i]], i, stop);
    stopped = *stop;
  }];
  // A last call without an asset says that no more come.
  if (!stopped) block(nil, NSNotFound, &stopped);
}
- (BOOL)addAsset:(ALAsset *)a { return NO; }
- (BOOL)isEditable { return NO; }
@end

static void later(dispatch_block_t block) { dispatch_async(dispatch_get_main_queue(), block); }
// Says no, and answers whether it did.
static BOOL refused(ALAssetsLibraryAccessFailureBlock failure) {
  if (ALAssetsLibrary.authorizationStatus == ALAuthorizationStatusAuthorized) return NO;
  if (failure) later(^{ failure([NSError errorWithDomain:ALAssetsLibraryErrorDomain code:ALAssetsLibraryAccessUserDeniedError userInfo:nil]); });
  return YES;
}
static void save(PHAssetChangeRequest *(^make)(void), void (^done)(NSURL *, NSError *)) {
  __block NSString *identifier = nil;
  [PHPhotoLibrary.sharedPhotoLibrary performChanges:^{ identifier = make().placeholderForCreatedAsset.localIdentifier; } completionHandler:^(BOOL ok, NSError *error) {
    BOOL saved = ok && identifier;
    NSError *why = saved ? nil : [NSError errorWithDomain:ALAssetsLibraryErrorDomain code:ALAssetsLibraryWriteFailedError userInfo:error ? @{NSUnderlyingErrorKey: error} : nil];
    later(^{
      if (done) done(saved ? address(@"asset", identifier) : nil, why);
      if (saved) [NSNotificationCenter.defaultCenter postNotificationName:ALAssetsLibraryChangedNotification object:nil];
    });
  }];
}
@implementation ALAssetsLibrary
+ (ALAuthorizationStatus)authorizationStatus { return PHPhotoLibrary.authorizationStatus == PHAuthorizationStatusDenied ? ALAuthorizationStatusDenied : ALAuthorizationStatusAuthorized; }
+ (void)disableSharedPhotoStreamsSupport {}
- (void)enumerateGroupsWithTypes:(ALAssetsGroupType)types usingBlock:(ALAssetsLibraryGroupsEnumerationResultsBlock)block failureBlock:(ALAssetsLibraryAccessFailureBlock)failure {
  if (refused(failure)) return;
  later(^{
    NSMutableArray *groups = [NSMutableArray array];
    if (types & ALAssetsGroupSavedPhotos) [groups addObject:[[ALAssetsGroup alloc] initWithAlbum:nil]];
    if (types & ALAssetsGroupAlbum)
      for (PHAssetCollection *a in [PHAssetCollection fetchAssetCollectionsWithType:PHAssetCollectionTypeAlbum subtype:PHAssetCollectionSubtypeAny options:nil]) [groups addObject:[[ALAssetsGroup alloc] initWithAlbum:a]];
    BOOL stop = NO;
    for (ALAssetsGroup *g in groups) {
      block(g, &stop);
      if (stop) return;
    }
    block(nil, &stop);
  });
}
- (void)assetForURL:(NSURL *)url resultBlock:(ALAssetsLibraryAssetForURLResultBlock)block failureBlock:(ALAssetsLibraryAccessFailureBlock)failure {
  if (refused(failure)) return;
  NSString *i = identifierIn(url);
  PHAsset *asset = i ? [PHAsset fetchAssetsWithLocalIdentifiers:@[i] options:nil].firstObject : nil;
  later(^{ block(asset ? [[ALAsset alloc] initWithAsset:asset] : nil); });
}
- (void)groupForURL:(NSURL *)url resultBlock:(ALAssetsLibraryGroupResultBlock)block failureBlock:(ALAssetsLibraryAccessFailureBlock)failure {
  if (refused(failure)) return;
  NSString *i = identifierIn(url);
  PHAssetCollection *album = i ? [PHAssetCollection fetchAssetCollectionsWithLocalIdentifiers:@[i] options:nil].firstObject : nil;
  later(^{ block(album || [i isEqual:@"saved"] ? [[ALAssetsGroup alloc] initWithAlbum:album] : nil); });
}
// Nil also says that an album of this name is there already.
- (void)addAssetsGroupAlbumWithName:(NSString *)n resultBlock:(ALAssetsLibraryGroupResultBlock)block failureBlock:(ALAssetsLibraryAccessFailureBlock)failure {
  if (!refused(failure)) later(^{ block(nil); });
}
- (void)writeImageToSavedPhotosAlbum:(CGImageRef)image orientation:(ALAssetOrientation)orientation completionBlock:(ALAssetsLibraryWriteImageCompletionBlock)done {
  UIImage *turned = [UIImage imageWithCGImage:image scale:1 orientation:(UIImageOrientation)orientation];  // both count alike
  save(^{ return [PHAssetChangeRequest creationRequestForAssetFromImage:turned]; }, done);
}
- (void)writeImageToSavedPhotosAlbum:(CGImageRef)image metadata:(NSDictionary *)m completionBlock:(ALAssetsLibraryWriteImageCompletionBlock)done { [self writeImageToSavedPhotosAlbum:image orientation:ALAssetOrientationUp completionBlock:done]; }
- (void)writeImageDataToSavedPhotosAlbum:(NSData *)data metadata:(NSDictionary *)m completionBlock:(ALAssetsLibraryWriteImageCompletionBlock)done {
  save(^{
    PHAssetCreationRequest *r = [PHAssetCreationRequest creationRequestForAsset];
    [r addResourceWithType:PHAssetResourceTypePhoto data:data options:nil];
    return (PHAssetChangeRequest *)r;
  }, done);
}
- (void)writeVideoAtPathToSavedPhotosAlbum:(NSURL *)url completionBlock:(ALAssetsLibraryWriteVideoCompletionBlock)done { save(^{ return [PHAssetChangeRequest creationRequestForAssetFromVideoAtFileURL:url]; }, done); }
- (BOOL)videoAtPathIsCompatibleWithSavedPhotosAlbum:(NSURL *)url { return NO; }
@end
