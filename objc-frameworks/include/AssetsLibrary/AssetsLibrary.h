#pragma once
// What apps used before Photos, from before iOS 9. It shows the same pictures as Photos.h. Albums can't be made or changed.
// Clean room, from public documentation.
#import <Foundation/Foundation.h>
#import <CoreGraphics/CoreGraphics.h>
NS_ASSUME_NONNULL_BEGIN
@class ALAsset, ALAssetsGroup, ALAssetRepresentation, CLLocation;
typedef NS_ENUM(NSInteger, ALAssetOrientation) { ALAssetOrientationUp, ALAssetOrientationDown, ALAssetOrientationLeft, ALAssetOrientationRight, ALAssetOrientationUpMirrored, ALAssetOrientationDownMirrored,
  ALAssetOrientationLeftMirrored, ALAssetOrientationRightMirrored };
typedef NS_OPTIONS(NSUInteger, ALAssetsGroupType) { ALAssetsGroupLibrary = 1, ALAssetsGroupAlbum = 2, ALAssetsGroupEvent = 4, ALAssetsGroupFaces = 8, ALAssetsGroupSavedPhotos = 16, ALAssetsGroupPhotoStream = 32,
  ALAssetsGroupAll = 0xFFFFFFFF };
typedef NS_ENUM(NSInteger, ALAuthorizationStatus) { ALAuthorizationStatusNotDetermined, ALAuthorizationStatusRestricted, ALAuthorizationStatusDenied, ALAuthorizationStatusAuthorized };
enum { ALAssetsLibraryUnknownError = -1, ALAssetsLibraryWriteFailedError = -3300, ALAssetsLibraryAccessUserDeniedError = -3311, ALAssetsLibraryAccessGloballyDeniedError = -3310, ALAssetsLibraryDataUnavailableError = -3302 };
FOUNDATION_EXPORT NSString *const ALErrorInvalidProperty, *const ALAssetPropertyType, *const ALAssetPropertyLocation, *const ALAssetPropertyDuration, *const ALAssetPropertyOrientation, *const ALAssetPropertyDate,
    *const ALAssetPropertyRepresentations, *const ALAssetPropertyURLs, *const ALAssetPropertyAssetURL, *const ALAssetTypePhoto, *const ALAssetTypeVideo, *const ALAssetTypeUnknown,
    *const ALAssetsGroupPropertyName, *const ALAssetsGroupPropertyType, *const ALAssetsGroupPropertyPersistentID, *const ALAssetsGroupPropertyURL, *const ALAssetsLibraryErrorDomain,
    *const ALAssetsLibraryChangedNotification, *const ALAssetLibraryUpdatedAssetsKey, *const ALAssetLibraryInsertedAssetGroupsKey, *const ALAssetLibraryUpdatedAssetGroupsKey, *const ALAssetLibraryDeletedAssetGroupsKey;
typedef void (^ALAssetsGroupEnumerationResultsBlock)(ALAsset *_Nullable result, NSUInteger index, BOOL *stop);
typedef void (^ALAssetsLibraryGroupsEnumerationResultsBlock)(ALAssetsGroup *_Nullable group, BOOL *stop);
typedef void (^ALAssetsLibraryAssetForURLResultBlock)(ALAsset *_Nullable asset);
typedef void (^ALAssetsLibraryGroupResultBlock)(ALAssetsGroup *_Nullable group);
typedef void (^ALAssetsLibraryAccessFailureBlock)(NSError *_Nullable error);
typedef void (^ALAssetsLibraryWriteImageCompletionBlock)(NSURL *_Nullable assetURL, NSError *_Nullable error);
typedef void (^ALAssetsLibraryWriteVideoCompletionBlock)(NSURL *_Nullable assetURL, NSError *_Nullable error);

@interface ALAssetRepresentation : NSObject
- (NSString *)UTI;
- (CGSize)dimensions;
- (long long)size;
- (NSUInteger)getBytes:(uint8_t *)buffer fromOffset:(long long)offset length:(NSUInteger)length error:(NSError *_Nullable *_Nullable)error;
- (nullable CGImageRef)fullResolutionImage;
- (nullable CGImageRef)CGImageWithOptions:(nullable NSDictionary *)options;
- (nullable CGImageRef)fullScreenImage;
- (nullable NSURL *)url;
- (NSDictionary *)metadata;
- (ALAssetOrientation)orientation;
- (float)scale;
- (NSString *)filename;
@end
@interface ALAsset : NSObject
- (nullable id)valueForProperty:(NSString *)property;
- (nullable ALAssetRepresentation *)defaultRepresentation;
- (nullable ALAssetRepresentation *)representationForUTI:(NSString *)representationUTI;
- (nullable CGImageRef)thumbnail;
- (nullable CGImageRef)aspectRatioThumbnail;
@property(nonatomic, readonly, nullable) ALAsset *originalAsset;
@property(nonatomic, readonly, getter=isEditable) BOOL editable;
@end
@interface ALAssetsFilter : NSObject
+ (ALAssetsFilter *)allPhotos;
+ (ALAssetsFilter *)allVideos;
+ (ALAssetsFilter *)allAssets;
@end
@interface ALAssetsGroup : NSObject
- (nullable id)valueForProperty:(NSString *)property;
- (nullable CGImageRef)posterImage;
- (void)setAssetsFilter:(ALAssetsFilter *)filter;
- (NSInteger)numberOfAssets;
- (void)enumerateAssetsUsingBlock:(ALAssetsGroupEnumerationResultsBlock)enumerationBlock;
- (void)enumerateAssetsWithOptions:(NSEnumerationOptions)options usingBlock:(ALAssetsGroupEnumerationResultsBlock)enumerationBlock;
- (void)enumerateAssetsAtIndexes:(NSIndexSet *)indexSet options:(NSEnumerationOptions)options usingBlock:(ALAssetsGroupEnumerationResultsBlock)enumerationBlock;
- (BOOL)addAsset:(ALAsset *)asset;
@property(nonatomic, readonly, getter=isEditable) BOOL editable;
@end
@interface ALAssetsLibrary : NSObject
+ (ALAuthorizationStatus)authorizationStatus;
+ (void)disableSharedPhotoStreamsSupport;
- (void)enumerateGroupsWithTypes:(ALAssetsGroupType)types usingBlock:(ALAssetsLibraryGroupsEnumerationResultsBlock)enumerationBlock failureBlock:(nullable ALAssetsLibraryAccessFailureBlock)failureBlock;
- (void)assetForURL:(NSURL *)assetURL resultBlock:(ALAssetsLibraryAssetForURLResultBlock)resultBlock failureBlock:(nullable ALAssetsLibraryAccessFailureBlock)failureBlock;
- (void)groupForURL:(NSURL *)groupURL resultBlock:(ALAssetsLibraryGroupResultBlock)resultBlock failureBlock:(nullable ALAssetsLibraryAccessFailureBlock)failureBlock;
- (void)addAssetsGroupAlbumWithName:(NSString *)name resultBlock:(ALAssetsLibraryGroupResultBlock)resultBlock failureBlock:(nullable ALAssetsLibraryAccessFailureBlock)failureBlock;
- (void)writeImageToSavedPhotosAlbum:(CGImageRef)imageRef orientation:(ALAssetOrientation)orientation completionBlock:(nullable ALAssetsLibraryWriteImageCompletionBlock)completionBlock;
- (void)writeImageToSavedPhotosAlbum:(CGImageRef)imageRef metadata:(nullable NSDictionary *)metadata completionBlock:(nullable ALAssetsLibraryWriteImageCompletionBlock)completionBlock;
- (void)writeImageDataToSavedPhotosAlbum:(NSData *)imageData metadata:(nullable NSDictionary *)metadata completionBlock:(nullable ALAssetsLibraryWriteImageCompletionBlock)completionBlock;
- (void)writeVideoAtPathToSavedPhotosAlbum:(NSURL *)videoPathURL completionBlock:(nullable ALAssetsLibraryWriteVideoCompletionBlock)completionBlock;
- (BOOL)videoAtPathIsCompatibleWithSavedPhotosAlbum:(NSURL *)videoPathURL;
@end
NS_ASSUME_NONNULL_END
