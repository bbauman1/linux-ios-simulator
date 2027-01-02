#pragma once
#import <UIKit/UIKit.h>
/// An empty view: there is no system volume to change.
@interface MPVolumeView : UIView
@property(nonatomic) BOOL showsVolumeSlider, showsRouteButton;
@end

/// The music library. It is empty, as in Apple's simulator.
FOUNDATION_EXPORT NSString *const MPMediaItemPropertyPersistentID, *const MPMediaItemPropertyMediaType, *const MPMediaItemPropertyTitle, *const MPMediaItemPropertyAlbumTitle, *const MPMediaItemPropertyArtist, *const MPMediaItemPropertyAlbumArtist, *const MPMediaItemPropertyGenre, *const MPMediaItemPropertyComposer, *const MPMediaItemPropertyPlaybackDuration, *const MPMediaItemPropertyAlbumTrackNumber, *const MPMediaItemPropertyArtwork, *const MPMediaItemPropertyAssetURL, *const MPMediaItemPropertyIsCloudItem, *const MPMediaItemPropertyPlayCount;
@interface MPMediaEntity : NSObject
- (nullable id)valueForProperty:(NSString *)property;
@end
@interface MPMediaItem : MPMediaEntity
@end
@interface MPMediaItemCollection : MPMediaEntity
@property(nonatomic, readonly) NSArray<MPMediaItem *> *items;
@property(nonatomic, readonly) NSUInteger count;
@end
@interface MPMediaQuery : NSObject
+ (MPMediaQuery *)songsQuery;
+ (MPMediaQuery *)albumsQuery;
+ (MPMediaQuery *)artistsQuery;
+ (MPMediaQuery *)playlistsQuery;
@property(nonatomic, readonly, nullable) NSArray<MPMediaItem *> *items;
@property(nonatomic, readonly, nullable) NSArray<MPMediaItemCollection *> *collections;
@end
