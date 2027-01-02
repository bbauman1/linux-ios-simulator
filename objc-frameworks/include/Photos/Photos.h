#pragma once
// An empty photo library. Apps may read it and are told it holds nothing; saving to it fails with PHPhotosErrorDomain. Clean room, from public documentation.
#import <Foundation/Foundation.h>
#import <CoreFoundation/CoreFoundation.h>
#import <CoreGraphics/CoreGraphics.h>
#import <CoreMedia/CoreMedia.h>
#import <dispatch/dispatch.h>
#import <AVFoundation/AVFoundation.h>
NS_ASSUME_NONNULL_BEGIN
@class UIImage, CLLocation, PHFetchOptions, PHObjectPlaceholder, PHChange, PHAsset, PHLivePhoto;
typedef NS_ENUM(NSInteger, PHAssetMediaType) { PHAssetMediaTypeUnknown, PHAssetMediaTypeImage, PHAssetMediaTypeVideo, PHAssetMediaTypeAudio };
typedef NS_OPTIONS(NSUInteger, PHAssetMediaSubtype) {
  PHAssetMediaSubtypeNone = 0, PHAssetMediaSubtypePhotoPanorama = 1, PHAssetMediaSubtypePhotoHDR = 2, PHAssetMediaSubtypePhotoScreenshot = 4, PHAssetMediaSubtypePhotoLive = 8, PHAssetMediaSubtypePhotoDepthEffect = 16,
  PHAssetMediaSubtypeVideoStreamed = 1 << 16, PHAssetMediaSubtypeVideoHighFrameRate = 1 << 17, PHAssetMediaSubtypeVideoTimelapse = 1 << 18, PHAssetMediaSubtypeVideoCinematic = 1 << 21,
};
typedef NS_ENUM(NSInteger, PHAssetCollectionType) { PHAssetCollectionTypeAlbum = 1, PHAssetCollectionTypeSmartAlbum = 2 };
typedef NS_ENUM(NSInteger, PHAssetCollectionSubtype) {
  PHAssetCollectionSubtypeAlbumRegular = 2, PHAssetCollectionSubtypeAlbumSyncedEvent, PHAssetCollectionSubtypeAlbumSyncedFaces, PHAssetCollectionSubtypeAlbumSyncedAlbum, PHAssetCollectionSubtypeAlbumImported,
  PHAssetCollectionSubtypeAlbumMyPhotoStream = 100, PHAssetCollectionSubtypeAlbumCloudShared, PHAssetCollectionSubtypeSmartAlbumGeneric = 200, PHAssetCollectionSubtypeSmartAlbumPanoramas,
  PHAssetCollectionSubtypeSmartAlbumVideos, PHAssetCollectionSubtypeSmartAlbumFavorites, PHAssetCollectionSubtypeSmartAlbumTimelapses, PHAssetCollectionSubtypeSmartAlbumAllHidden,
  PHAssetCollectionSubtypeSmartAlbumRecentlyAdded, PHAssetCollectionSubtypeSmartAlbumBursts, PHAssetCollectionSubtypeSmartAlbumSlomoVideos, PHAssetCollectionSubtypeSmartAlbumUserLibrary,
  PHAssetCollectionSubtypeSmartAlbumSelfPortraits, PHAssetCollectionSubtypeSmartAlbumScreenshots, PHAssetCollectionSubtypeSmartAlbumDepthEffect, PHAssetCollectionSubtypeSmartAlbumLivePhotos,
  PHAssetCollectionSubtypeSmartAlbumAnimated, PHAssetCollectionSubtypeSmartAlbumLongExposures, PHAssetCollectionSubtypeSmartAlbumUnableToUpload,
  PHAssetCollectionSubtypeSmartAlbumRAW, PHAssetCollectionSubtypeSmartAlbumCinematic, PHAssetCollectionSubtypeSmartAlbumSpatial, PHAssetCollectionSubtypeSmartAlbumScreenRecordings,
  PHAssetCollectionSubtypeAny = NSIntegerMax,
};
typedef NS_ENUM(NSInteger, PHAuthorizationStatus) { PHAuthorizationStatusNotDetermined, PHAuthorizationStatusRestricted, PHAuthorizationStatusDenied, PHAuthorizationStatusAuthorized, PHAuthorizationStatusLimited };
typedef NS_ENUM(NSInteger, PHAccessLevel) { PHAccessLevelAddOnly = 1, PHAccessLevelReadWrite };
typedef NS_ENUM(NSInteger, PHImageContentMode) { PHImageContentModeAspectFit, PHImageContentModeAspectFill, PHImageContentModeDefault = PHImageContentModeAspectFit };
typedef NS_ENUM(NSInteger, PHImageRequestOptionsVersion) { PHImageRequestOptionsVersionCurrent, PHImageRequestOptionsVersionUnadjusted, PHImageRequestOptionsVersionOriginal };
typedef NS_ENUM(NSInteger, PHImageRequestOptionsDeliveryMode) { PHImageRequestOptionsDeliveryModeOpportunistic, PHImageRequestOptionsDeliveryModeHighQualityFormat, PHImageRequestOptionsDeliveryModeFastFormat };
typedef NS_ENUM(NSInteger, PHImageRequestOptionsResizeMode) { PHImageRequestOptionsResizeModeNone, PHImageRequestOptionsResizeModeFast, PHImageRequestOptionsResizeModeExact };
typedef NS_ENUM(NSInteger, PHVideoRequestOptionsVersion) { PHVideoRequestOptionsVersionCurrent, PHVideoRequestOptionsVersionOriginal };
typedef NS_ENUM(NSInteger, PHVideoRequestOptionsDeliveryMode) { PHVideoRequestOptionsDeliveryModeAutomatic, PHVideoRequestOptionsDeliveryModeHighQualityFormat, PHVideoRequestOptionsDeliveryModeMediumQualityFormat, PHVideoRequestOptionsDeliveryModeFastFormat };
typedef NS_ENUM(NSInteger, PHAssetResourceType) { PHAssetResourceTypePhoto = 1, PHAssetResourceTypeVideo, PHAssetResourceTypeAudio, PHAssetResourceTypeAlternatePhoto, PHAssetResourceTypeFullSizePhoto, PHAssetResourceTypeFullSizeVideo,
  PHAssetResourceTypeAdjustmentData, PHAssetResourceTypeAdjustmentBasePhoto, PHAssetResourceTypePairedVideo, PHAssetResourceTypeFullSizePairedVideo };
FOUNDATION_EXPORT NSString *const PHPhotosErrorDomain, *const PHImageCancelledKey, *const PHImageErrorKey, *const PHImageResultIsDegradedKey, *const PHImageResultIsInCloudKey, *const PHImageResultRequestIDKey,
    *const PHLivePhotoInfoCancelledKey, *const PHLivePhotoInfoIsDegradedKey, *const PHLivePhotoInfoErrorKey;
typedef NS_ENUM(NSInteger, PHPhotosError) { PHPhotosErrorInternalError = -1, PHPhotosErrorInvalidResource = 3302, PHPhotosErrorAccessUserDenied = 3311 };

@interface PHObject : NSObject <NSCopying>
@property(nonatomic, readonly, copy) NSString *localIdentifier;
@end
@interface PHFetchResult<ObjectType> : NSObject <NSCopying, NSFastEnumeration>
@property(readonly) NSUInteger count;
- (ObjectType)objectAtIndex:(NSUInteger)index;
- (ObjectType)objectAtIndexedSubscript:(NSUInteger)index;
- (BOOL)containsObject:(ObjectType)object;
- (NSUInteger)indexOfObject:(ObjectType)object;
@property(nonatomic, readonly, nullable) ObjectType firstObject, lastObject;
- (NSArray<ObjectType> *)objectsAtIndexes:(NSIndexSet *)indexes;
- (void)enumerateObjectsUsingBlock:(void (NS_NOESCAPE ^)(ObjectType obj, NSUInteger idx, BOOL *stop))block;
- (void)enumerateObjectsWithOptions:(NSEnumerationOptions)options usingBlock:(void (NS_NOESCAPE ^)(ObjectType obj, NSUInteger idx, BOOL *stop))block;
- (void)enumerateObjectsAtIndexes:(NSIndexSet *)indexes options:(NSEnumerationOptions)options usingBlock:(void (NS_NOESCAPE ^)(ObjectType obj, NSUInteger idx, BOOL *stop))block;
- (NSUInteger)countOfAssetsWithMediaType:(PHAssetMediaType)mediaType;
@end
@interface PHFetchOptions : NSObject <NSCopying>
@property(nonatomic, strong, nullable) NSPredicate *predicate;
@property(nonatomic, strong, nullable) NSArray<NSSortDescriptor *> *sortDescriptors;
@property(nonatomic) BOOL includeHiddenAssets, includeAllBurstAssets, wantsIncrementalChangeDetails;
@property(nonatomic) NSUInteger fetchLimit;
@end
@interface PHCollection : PHObject
@property(nonatomic, readonly, nullable) NSString *localizedTitle;
@end
@interface PHAssetCollection : PHCollection
@property(nonatomic, readonly) PHAssetCollectionType assetCollectionType;
@property(nonatomic, readonly) PHAssetCollectionSubtype assetCollectionSubtype;
@property(nonatomic, readonly) NSUInteger estimatedAssetCount;
@property(nonatomic, readonly, nullable) NSDate *startDate, *endDate;
@property(nonatomic, readonly, nullable) CLLocation *approximateLocation;
@property(nonatomic, readonly) NSArray<NSString *> *localizedLocationNames;
+ (PHFetchResult<PHAssetCollection *> *)fetchAssetCollectionsWithType:(PHAssetCollectionType)type subtype:(PHAssetCollectionSubtype)subtype options:(nullable PHFetchOptions *)options;
+ (PHFetchResult<PHAssetCollection *> *)fetchAssetCollectionsWithLocalIdentifiers:(NSArray<NSString *> *)identifiers options:(nullable PHFetchOptions *)options;
@end
@interface PHContentEditingInput : NSObject
@property(readonly, nullable) NSURL *fullSizeImageURL;
@property(readonly, nullable) AVAsset *audiovisualAsset;
@property(readonly, copy, nullable) NSString *uniformTypeIdentifier;
@end
@interface PHContentEditingInputRequestOptions : NSObject
@property(nonatomic, getter=isNetworkAccessAllowed) BOOL networkAccessAllowed;
@property(nonatomic, copy, nullable) void (^progressHandler)(double progress, BOOL *stop);
@end
typedef NSUInteger PHContentEditingInputRequestID;
@interface PHAsset : PHObject
@property(nonatomic, readonly) PHAssetMediaType mediaType;
@property(nonatomic, readonly) PHAssetMediaSubtype mediaSubtypes;
@property(nonatomic, readonly) NSUInteger pixelWidth, pixelHeight;
@property(nonatomic, readonly, nullable) NSDate *creationDate, *modificationDate;
@property(nonatomic, readonly, nullable) CLLocation *location;
@property(nonatomic, readonly) NSTimeInterval duration;
@property(nonatomic, readonly, getter=isHidden) BOOL hidden;
@property(nonatomic, readonly, getter=isFavorite) BOOL favorite;
@property(nonatomic, readonly, nullable) NSString *burstIdentifier;
@property(nonatomic, readonly) BOOL representsBurst;
+ (PHFetchResult<PHAsset *> *)fetchAssetsWithOptions:(nullable PHFetchOptions *)options;
+ (PHFetchResult<PHAsset *> *)fetchAssetsWithMediaType:(PHAssetMediaType)mediaType options:(nullable PHFetchOptions *)options;
+ (PHFetchResult<PHAsset *> *)fetchAssetsInAssetCollection:(PHAssetCollection *)collection options:(nullable PHFetchOptions *)options;
+ (PHFetchResult<PHAsset *> *)fetchKeyAssetsInAssetCollection:(PHAssetCollection *)collection options:(nullable PHFetchOptions *)options;
+ (PHFetchResult<PHAsset *> *)fetchAssetsWithLocalIdentifiers:(NSArray<NSString *> *)identifiers options:(nullable PHFetchOptions *)options;
+ (PHFetchResult<PHAsset *> *)fetchAssetsWithBurstIdentifier:(NSString *)burstIdentifier options:(nullable PHFetchOptions *)options;
- (PHContentEditingInputRequestID)requestContentEditingInputWithOptions:(nullable PHContentEditingInputRequestOptions *)options completionHandler:(void (^)(PHContentEditingInput *_Nullable input, NSDictionary *info))completionHandler;
- (void)cancelContentEditingInputRequest:(PHContentEditingInputRequestID)requestID;
@end
@interface PHObjectChangeDetails<ObjectType> : NSObject
@property(readonly) ObjectType objectBeforeChanges;
@property(readonly, nullable) ObjectType objectAfterChanges;
@property(readonly) BOOL assetContentChanged, objectWasDeleted;
@end
@interface PHFetchResultChangeDetails<ObjectType> : NSObject
@property(readonly) PHFetchResult<ObjectType> *fetchResultBeforeChanges, *fetchResultAfterChanges;
@property(readonly) BOOL hasIncrementalChanges, hasMoves;
@property(readonly, nullable) NSIndexSet *removedIndexes, *insertedIndexes, *changedIndexes;
@property(readonly) NSArray<ObjectType> *removedObjects, *insertedObjects, *changedObjects;
- (void)enumerateMovesWithBlock:(void (^)(NSUInteger fromIndex, NSUInteger toIndex))handler;
@end
@interface PHChange : NSObject
- (nullable PHObjectChangeDetails *)changeDetailsForObject:(PHObject *)object;
- (nullable PHFetchResultChangeDetails *)changeDetailsForFetchResult:(PHFetchResult *)object NS_REFINED_FOR_SWIFT;
@end
@protocol PHPhotoLibraryChangeObserver <NSObject>
- (void)photoLibraryDidChange:(PHChange *)changeInstance;
@end
@interface PHPhotoLibrary : NSObject
+ (PHPhotoLibrary *)sharedPhotoLibrary;
+ (PHAuthorizationStatus)authorizationStatus;
+ (PHAuthorizationStatus)authorizationStatusForAccessLevel:(PHAccessLevel)level;
+ (void)requestAuthorization:(void (^)(PHAuthorizationStatus status))handler;
+ (void)requestAuthorizationForAccessLevel:(PHAccessLevel)level handler:(void (^)(PHAuthorizationStatus status))handler;
/// The change block runs; the change itself fails.
- (void)performChanges:(dispatch_block_t)changeBlock completionHandler:(nullable void (^)(BOOL success, NSError *_Nullable error))completionHandler;
- (BOOL)performChangesAndWait:(NS_NOESCAPE dispatch_block_t)changeBlock error:(NSError *_Nullable *_Nullable)error;
- (void)registerChangeObserver:(id<PHPhotoLibraryChangeObserver>)observer;
- (void)unregisterChangeObserver:(id<PHPhotoLibraryChangeObserver>)observer;
@end
@interface PHObjectPlaceholder : PHObject
@end
@interface PHAssetChangeRequest : NSObject
+ (instancetype)creationRequestForAssetFromImage:(UIImage *)image;
+ (nullable instancetype)creationRequestForAssetFromImageAtFileURL:(NSURL *)fileURL;
+ (nullable instancetype)creationRequestForAssetFromVideoAtFileURL:(NSURL *)fileURL;
+ (void)deleteAssets:(id<NSFastEnumeration>)assets;
@property(nonatomic, readonly, nullable) PHObjectPlaceholder *placeholderForCreatedAsset;
@property(nonatomic, strong, nullable) NSDate *creationDate;
@end
@interface PHAssetResourceCreationOptions : NSObject <NSCopying>
@property(nonatomic, copy, nullable) NSString *originalFilename, *uniformTypeIdentifier;
@property(nonatomic) BOOL shouldMoveFile;
@end
/// Albums can't be made or changed: the library here is read-only for them, so the requests do nothing.
@interface PHAssetCollectionChangeRequest : NSObject
+ (instancetype)creationRequestForAssetCollectionWithTitle:(NSString *)title NS_SWIFT_NAME(creationRequestForAssetCollection(withTitle:));
+ (nullable instancetype)changeRequestForAssetCollection:(PHAssetCollection *)assetCollection NS_SWIFT_NAME(init(for:));
+ (void)deleteAssetCollections:(id<NSFastEnumeration>)assetCollections;
@property(nonatomic, copy) NSString *title;
@property(nonatomic, readonly, strong) PHObjectPlaceholder *placeholderForCreatedAssetCollection;
- (void)addAssets:(id<NSFastEnumeration>)assets;
- (void)removeAssets:(id<NSFastEnumeration>)assets;
@end
@interface PHAssetCreationRequest : PHAssetChangeRequest
+ (instancetype)creationRequestForAsset NS_SWIFT_UNAVAILABLE("Swift has its own class of this name");
- (void)addResourceWithType:(PHAssetResourceType)type fileURL:(NSURL *)fileURL options:(nullable PHAssetResourceCreationOptions *)options;
- (void)addResourceWithType:(PHAssetResourceType)type data:(NSData *)data options:(nullable PHAssetResourceCreationOptions *)options;
@end
@interface PHAssetResource : NSObject
@property(nonatomic, readonly) PHAssetResourceType type;
@property(nonatomic, readonly, copy) NSString *assetLocalIdentifier, *uniformTypeIdentifier, *originalFilename;
+ (NSArray<PHAssetResource *> *)assetResourcesForAsset:(PHAsset *)asset;
+ (NSArray<PHAssetResource *> *)assetResourcesForLivePhoto:(PHLivePhoto *)livePhoto;
@end
typedef void (^PHAssetResourceProgressHandler)(double progress);
@interface PHAssetResourceRequestOptions : NSObject <NSCopying>
@property(nonatomic, getter=isNetworkAccessAllowed) BOOL networkAccessAllowed;
@property(nonatomic, copy, nullable) PHAssetResourceProgressHandler progressHandler;
@end
typedef int32_t PHAssetResourceDataRequestID;
@interface PHAssetResourceManager : NSObject
+ (PHAssetResourceManager *)defaultManager;
- (PHAssetResourceDataRequestID)requestDataForAssetResource:(PHAssetResource *)resource options:(nullable PHAssetResourceRequestOptions *)options dataReceivedHandler:(void (^)(NSData *data))handler completionHandler:(void (^)(NSError *_Nullable error))completionHandler;
- (void)writeDataForAssetResource:(PHAssetResource *)resource toFile:(NSURL *)fileURL options:(nullable PHAssetResourceRequestOptions *)options completionHandler:(void (^)(NSError *_Nullable error))completionHandler;
- (void)cancelDataRequest:(PHAssetResourceDataRequestID)requestID;
@end

typedef void (^PHAssetImageProgressHandler)(double progress, NSError *_Nullable error, BOOL *stop, NSDictionary *_Nullable info);
@interface PHImageRequestOptions : NSObject <NSCopying>
@property(nonatomic) PHImageRequestOptionsVersion version;
@property(nonatomic) PHImageRequestOptionsDeliveryMode deliveryMode;
@property(nonatomic) PHImageRequestOptionsResizeMode resizeMode;
@property(nonatomic) CGRect normalizedCropRect;
@property(nonatomic, getter=isNetworkAccessAllowed) BOOL networkAccessAllowed;
@property(nonatomic, getter=isSynchronous) BOOL synchronous;
@property(nonatomic, copy, nullable) PHAssetImageProgressHandler progressHandler;
@end
@interface PHLivePhotoRequestOptions : NSObject <NSCopying>
@property(nonatomic) PHImageRequestOptionsVersion version;
@property(nonatomic) PHImageRequestOptionsDeliveryMode deliveryMode;
@property(nonatomic, getter=isNetworkAccessAllowed) BOOL networkAccessAllowed;
@property(nonatomic, copy, nullable) PHAssetImageProgressHandler progressHandler;
@end
@interface PHVideoRequestOptions : NSObject <NSCopying>
@property(nonatomic) PHVideoRequestOptionsVersion version;
@property(nonatomic) PHVideoRequestOptionsDeliveryMode deliveryMode;
@property(nonatomic, getter=isNetworkAccessAllowed) BOOL networkAccessAllowed;
@property(nonatomic, copy, nullable) PHAssetImageProgressHandler progressHandler;
@end
typedef int32_t PHImageRequestID;
typedef int32_t PHLivePhotoRequestID;
static const PHImageRequestID PHInvalidImageRequestID = 0;
FOUNDATION_EXPORT CGSize const PHImageManagerMaximumSize;
@interface PHLivePhoto : NSObject <NSCopying>
@property(nonatomic, readonly) CGSize size;
+ (PHLivePhotoRequestID)requestLivePhotoWithResourceFileURLs:(NSArray<NSURL *> *)fileURLs placeholderImage:(nullable UIImage *)image targetSize:(CGSize)targetSize contentMode:(PHImageContentMode)contentMode resultHandler:(void (^)(PHLivePhoto *_Nullable livePhoto, NSDictionary *info))resultHandler;
@end
/// Pictures come from the folder in SIM_PHOTOS. Requests for films and Live Photos answer with an error in the info dictionary.
@interface PHImageManager : NSObject
+ (PHImageManager *)defaultManager;
- (PHImageRequestID)requestImageForAsset:(PHAsset *)asset targetSize:(CGSize)targetSize contentMode:(PHImageContentMode)contentMode options:(nullable PHImageRequestOptions *)options resultHandler:(void (^)(UIImage *_Nullable result, NSDictionary *_Nullable info))resultHandler;
- (PHImageRequestID)requestImageDataForAsset:(PHAsset *)asset options:(nullable PHImageRequestOptions *)options resultHandler:(void (^)(NSData *_Nullable imageData, NSString *_Nullable dataUTI, NSInteger orientation, NSDictionary *_Nullable info))resultHandler;
- (PHImageRequestID)requestImageDataAndOrientationForAsset:(PHAsset *)asset options:(nullable PHImageRequestOptions *)options resultHandler:(void (^)(NSData *_Nullable imageData, NSString *_Nullable dataUTI, uint32_t orientation, NSDictionary *_Nullable info))resultHandler;
- (PHImageRequestID)requestLivePhotoForAsset:(PHAsset *)asset targetSize:(CGSize)targetSize contentMode:(PHImageContentMode)contentMode options:(nullable PHLivePhotoRequestOptions *)options resultHandler:(void (^)(PHLivePhoto *_Nullable livePhoto, NSDictionary *_Nullable info))resultHandler;
- (PHImageRequestID)requestPlayerItemForVideo:(PHAsset *)asset options:(nullable PHVideoRequestOptions *)options resultHandler:(void (^)(AVPlayerItem *_Nullable playerItem, NSDictionary *_Nullable info))resultHandler;
- (PHImageRequestID)requestAVAssetForVideo:(PHAsset *)asset options:(nullable PHVideoRequestOptions *)options resultHandler:(void (^)(AVAsset *_Nullable asset, AVAudioMix *_Nullable audioMix, NSDictionary *_Nullable info))resultHandler;
- (PHImageRequestID)requestExportSessionForVideo:(PHAsset *)asset options:(nullable PHVideoRequestOptions *)options exportPreset:(NSString *)exportPreset resultHandler:(void (^)(AVAssetExportSession *_Nullable session, NSDictionary *_Nullable info))resultHandler;
- (void)cancelImageRequest:(PHImageRequestID)requestID;
@end
@interface PHCachingImageManager : PHImageManager
@property(nonatomic) BOOL allowsCachingHighQualityImages;
- (void)startCachingImagesForAssets:(NSArray<PHAsset *> *)assets targetSize:(CGSize)targetSize contentMode:(PHImageContentMode)contentMode options:(nullable PHImageRequestOptions *)options;
- (void)stopCachingImagesForAssets:(NSArray<PHAsset *> *)assets targetSize:(CGSize)targetSize contentMode:(PHImageContentMode)contentMode options:(nullable PHImageRequestOptions *)options;
- (void)stopCachingImagesForAllAssets;
@end
NS_ASSUME_NONNULL_END
