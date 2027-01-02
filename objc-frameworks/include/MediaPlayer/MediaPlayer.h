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

NS_ASSUME_NONNULL_BEGIN
/// The player from before AVPlayerViewController. It can't play here, and says so with MPMovieFinishReasonPlaybackError.
typedef NS_ENUM(NSInteger, MPMovieScalingMode) { MPMovieScalingModeNone, MPMovieScalingModeAspectFit, MPMovieScalingModeAspectFill, MPMovieScalingModeFill };
typedef NS_ENUM(NSInteger, MPMovieControlStyle) { MPMovieControlStyleNone, MPMovieControlStyleEmbedded, MPMovieControlStyleFullscreen, MPMovieControlStyleDefault = MPMovieControlStyleEmbedded };
typedef NS_ENUM(NSInteger, MPMovieFinishReason) { MPMovieFinishReasonPlaybackEnded, MPMovieFinishReasonPlaybackError, MPMovieFinishReasonUserExited };
typedef NS_ENUM(NSInteger, MPMovieRepeatMode) { MPMovieRepeatModeNone, MPMovieRepeatModeOne };
typedef NS_ENUM(NSInteger, MPMovieSourceType) { MPMovieSourceTypeUnknown, MPMovieSourceTypeFile, MPMovieSourceTypeStreaming };
typedef NS_ENUM(NSInteger, MPMoviePlaybackState) { MPMoviePlaybackStateStopped, MPMoviePlaybackStatePlaying, MPMoviePlaybackStatePaused, MPMoviePlaybackStateInterrupted, MPMoviePlaybackStateSeekingForward, MPMoviePlaybackStateSeekingBackward };
typedef NS_OPTIONS(NSUInteger, MPMovieLoadState) { MPMovieLoadStateUnknown = 0, MPMovieLoadStatePlayable = 1, MPMovieLoadStatePlaythroughOK = 2, MPMovieLoadStateStalled = 4 };
FOUNDATION_EXPORT NSString *const MPMoviePlayerPlaybackDidFinishNotification, *const MPMoviePlayerPlaybackDidFinishReasonUserInfoKey, *const MPMoviePlayerPlaybackStateDidChangeNotification,
  *const MPMoviePlayerLoadStateDidChangeNotification, *const MPMoviePlayerWillEnterFullscreenNotification, *const MPMoviePlayerDidEnterFullscreenNotification,
  *const MPMoviePlayerWillExitFullscreenNotification, *const MPMoviePlayerDidExitFullscreenNotification;
@interface MPMoviePlayerController : NSObject
- (instancetype)initWithContentURL:(nullable NSURL *)url;
@property(nonatomic, copy, nullable) NSURL *contentURL;
@property(nonatomic, readonly) UIView *view, *backgroundView;
@property(nonatomic, readonly) MPMoviePlaybackState playbackState;
@property(nonatomic, readonly) MPMovieLoadState loadState;
@property(nonatomic) MPMovieControlStyle controlStyle;
@property(nonatomic) MPMovieRepeatMode repeatMode;
@property(nonatomic) MPMovieScalingMode scalingMode;
@property(nonatomic) MPMovieSourceType movieSourceType;
@property(nonatomic) BOOL shouldAutoplay, allowsAirPlay;
@property(nonatomic, getter=isFullscreen) BOOL fullscreen;
@property(nonatomic, readonly) BOOL isPreparedToPlay, readyForDisplay;
@property(nonatomic, readonly) NSTimeInterval duration, playableDuration;
@property(nonatomic, readonly) CGSize naturalSize;
@property(nonatomic) NSTimeInterval currentPlaybackTime, initialPlaybackTime, endPlaybackTime;
@property(nonatomic) float currentPlaybackRate;
- (void)prepareToPlay;
- (void)play;
- (void)pause;
- (void)stop;
- (void)setFullscreen:(BOOL)fullscreen animated:(BOOL)animated;
@end
@interface MPMoviePlayerViewController : UIViewController
- (instancetype)initWithContentURL:(nullable NSURL *)url;
@property(nonatomic, readonly) MPMoviePlayerController *moviePlayer;
@end
@interface UIViewController (MPMoviePlayerViewController)
- (void)presentMoviePlayerViewControllerAnimated:(MPMoviePlayerViewController *)page;
- (void)dismissMoviePlayerViewControllerAnimated;
@end
NS_ASSUME_NONNULL_END
