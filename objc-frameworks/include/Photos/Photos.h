#pragma once
// Names only, so that code which mentions the photo library compiles. Code that uses these classes doesn't link yet.
#import <Foundation/Foundation.h>
NS_ASSUME_NONNULL_BEGIN
typedef NS_ENUM(NSInteger, PHAssetMediaType) { PHAssetMediaTypeUnknown, PHAssetMediaTypeImage, PHAssetMediaTypeVideo, PHAssetMediaTypeAudio };
typedef NS_ENUM(NSInteger, PHAssetCollectionSubtype) {
  PHAssetCollectionSubtypeAlbumRegular = 2, PHAssetCollectionSubtypeSmartAlbumGeneric = 200, PHAssetCollectionSubtypeSmartAlbumPanoramas, PHAssetCollectionSubtypeSmartAlbumVideos,
  PHAssetCollectionSubtypeSmartAlbumFavorites, PHAssetCollectionSubtypeSmartAlbumTimelapses, PHAssetCollectionSubtypeSmartAlbumAllHidden, PHAssetCollectionSubtypeSmartAlbumRecentlyAdded,
  PHAssetCollectionSubtypeSmartAlbumBursts, PHAssetCollectionSubtypeSmartAlbumSlomoVideos, PHAssetCollectionSubtypeSmartAlbumUserLibrary, PHAssetCollectionSubtypeAny = NSIntegerMax,
};
@interface PHObject : NSObject <NSCopying>
@property(nonatomic, readonly, copy) NSString *localIdentifier;
@end
@interface PHAsset : PHObject
@end
@interface PHCollection : PHObject
@end
@interface PHAssetCollection : PHCollection
@end
@interface PHFetchResult<ObjectType> : NSObject
@property(readonly) NSUInteger count;
@end
@interface PHFetchResultChangeDetails<ObjectType> : NSObject
@end
NS_ASSUME_NONNULL_END
