// Google Cast's library exists only as a binary for Apple's systems. Apps that use it get this stand-in instead: the names from Google's public
// documentation, on a network without any Cast device. So no session ever starts, and the Cast button says that nothing was found.
#pragma once
#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@class GCKCastSession, GCKRemoteMediaClient, GCKRequest, GCKSession, GCKSessionManager;

extern NSString *const kGCKDefaultMediaReceiverApplicationID;
extern NSString *const kGCKCastStateDidChangeNotification;
extern NSString *const kGCKNotificationKeyCastState;
extern NSString *const kGCKMetadataKeyTitle, *const kGCKMetadataKeySubtitle, *const kGCKMetadataKeyArtist, *const kGCKMetadataKeyAlbumArtist, *const kGCKMetadataKeyAlbumTitle,
    *const kGCKMetadataKeyComposer, *const kGCKMetadataKeySeriesTitle, *const kGCKMetadataKeyStudio, *const kGCKMetadataKeyReleaseDate, *const kGCKMetadataKeyTrackNumber,
    *const kGCKMetadataKeyDiscNumber, *const kGCKMetadataKeySeasonNumber, *const kGCKMetadataKeyEpisodeNumber;

typedef NS_ENUM(NSInteger, GCKCastState) { GCKCastStateNoDevicesAvailable = 0, GCKCastStateNotConnected = 1, GCKCastStateConnecting = 2, GCKCastStateConnected = 3 };
typedef NS_ENUM(NSInteger, GCKConnectionState) { GCKConnectionStateDisconnected = 0, GCKConnectionStateConnecting = 1, GCKConnectionStateConnected = 2, GCKConnectionStateDisconnecting = 3 };
typedef NS_ENUM(NSInteger, GCKMediaPlayerState) {
  GCKMediaPlayerStateUnknown = 0, GCKMediaPlayerStateIdle = 1, GCKMediaPlayerStatePlaying = 2, GCKMediaPlayerStatePaused = 3, GCKMediaPlayerStateBuffering = 4, GCKMediaPlayerStateLoading = 5
};
typedef NS_ENUM(NSInteger, GCKMediaPlayerIdleReason) {
  GCKMediaPlayerIdleReasonNone = 0, GCKMediaPlayerIdleReasonFinished = 1, GCKMediaPlayerIdleReasonCancelled = 2, GCKMediaPlayerIdleReasonInterrupted = 3, GCKMediaPlayerIdleReasonError = 4
};
typedef NS_ENUM(NSInteger, GCKMediaStreamType) { GCKMediaStreamTypeNone = 0, GCKMediaStreamTypeBuffered = 1, GCKMediaStreamTypeLive = 2, GCKMediaStreamTypeUnknown = 99 };
typedef NS_ENUM(NSInteger, GCKMediaMetadataType) {
  GCKMediaMetadataTypeGeneric = 0, GCKMediaMetadataTypeMovie = 1, GCKMediaMetadataTypeTVShow = 2, GCKMediaMetadataTypeMusicTrack = 3, GCKMediaMetadataTypePhoto = 4,
  GCKMediaMetadataTypeAudioBookChapter = 5, GCKMediaMetadataTypeUser = 100
};
typedef NS_ENUM(NSInteger, GCKMediaRepeatMode) {
  GCKMediaRepeatModeUnchanged = 0, GCKMediaRepeatModeOff = 1, GCKMediaRepeatModeSingle = 2, GCKMediaRepeatModeAll = 3, GCKMediaRepeatModeAllAndShuffle = 4
};
typedef NS_ENUM(NSInteger, GCKMediaResumeState) { GCKMediaResumeStateUnchanged = 0, GCKMediaResumeStatePlay = 1, GCKMediaResumeStatePause = 2 };
typedef NS_ENUM(NSInteger, GCKRequestAbortReason) { GCKRequestAbortReasonReplaced = 1, GCKRequestAbortReasonCancelled = 2 };

@interface GCKError : NSError
@end

@protocol GCKRequestDelegate <NSObject>
@optional
- (void)requestDidComplete:(GCKRequest *)request;
- (void)request:(GCKRequest *)request didFailWithError:(GCKError *)error;
- (void)request:(GCKRequest *)request didAbortWithReason:(GCKRequestAbortReason)abortReason NS_SWIFT_NAME(request(_:didAbortWith:));
@end
@interface GCKRequest : NSObject
@property(nonatomic, weak, nullable) id<GCKRequestDelegate> delegate;
@property(nonatomic, readonly) NSInteger requestID;
@property(nonatomic, readonly, nullable) GCKError *error;
@property(nonatomic, readonly) BOOL inProgress;
- (void)cancel;
@end

// MARK: What is played

@interface GCKImage : NSObject <NSCopying>
@property(nonatomic, readonly) NSURL *URL;
@property(nonatomic, readonly) NSInteger width, height;
- (instancetype)init NS_UNAVAILABLE;
- (instancetype)initWithURL:(NSURL *)URL width:(NSInteger)width height:(NSInteger)height NS_DESIGNATED_INITIALIZER;
@end

@interface GCKMediaMetadata : NSObject <NSCopying>
@property(nonatomic, readonly) GCKMediaMetadataType metadataType;
- (instancetype)initWithMetadataType:(GCKMediaMetadataType)metadataType NS_DESIGNATED_INITIALIZER;
- (instancetype)init;
- (NSArray<GCKImage *> *)images;
- (void)addImage:(GCKImage *)image;
- (void)removeAllMediaImages;
- (BOOL)containsKey:(NSString *)key;
- (NSArray<NSString *> *)allKeys;
- (void)setString:(NSString *)value forKey:(NSString *)key;
- (nullable NSString *)stringForKey:(NSString *)key;
- (void)setInteger:(NSInteger)value forKey:(NSString *)key;
- (NSInteger)integerForKey:(NSString *)key;
- (void)setDouble:(double)value forKey:(NSString *)key;
- (double)doubleForKey:(NSString *)key;
- (void)setDate:(NSDate *)date forKey:(NSString *)key;
- (nullable NSDate *)dateForKey:(NSString *)key;
@end

@interface GCKMediaInformation : NSObject <NSCopying>
@property(nonatomic, copy, readonly, nullable) NSString *contentID;
@property(nonatomic, readonly, nullable) NSURL *contentURL;
@property(nonatomic, copy, readonly, nullable) NSString *contentType;
@property(nonatomic, readonly) GCKMediaStreamType streamType;
@property(nonatomic, readonly, nullable) GCKMediaMetadata *metadata;
@property(nonatomic, readonly) NSTimeInterval streamDuration;
@property(nonatomic, readonly, nullable) id customData;
@end
@interface GCKMediaInformationBuilder : NSObject
@property(nonatomic, copy, nullable) NSString *contentID;
@property(nonatomic, nullable) NSURL *contentURL;
@property(nonatomic, copy, nullable) NSString *contentType;
@property(nonatomic) GCKMediaStreamType streamType;
@property(nonatomic, nullable) GCKMediaMetadata *metadata;
@property(nonatomic) NSTimeInterval streamDuration;
@property(nonatomic, nullable) id customData;
- (instancetype)init;
- (instancetype)initWithContentURL:(NSURL *)contentURL;
- (instancetype)initWithMediaInformation:(GCKMediaInformation *)mediaInfo;
- (GCKMediaInformation *)build;
@end

@interface GCKMediaQueueItem : NSObject <NSCopying>
@property(nonatomic, readonly) GCKMediaInformation *mediaInformation;
@property(nonatomic, readonly) NSUInteger itemID;
@property(nonatomic, readonly) BOOL autoplay;
@property(nonatomic, readonly) NSTimeInterval startTime, playbackDuration, preloadTime;
@property(nonatomic, readonly, nullable) id customData;
@end
@interface GCKMediaQueueItemBuilder : NSObject
@property(nonatomic, copy, nullable) GCKMediaInformation *mediaInformation;
@property(nonatomic) BOOL autoplay;
@property(nonatomic) NSTimeInterval startTime, playbackDuration, preloadTime;
@property(nonatomic, nullable) id customData;
- (instancetype)init;
- (instancetype)initWithMediaQueueItem:(nullable GCKMediaQueueItem *)item;
- (GCKMediaQueueItem *)build;
@end

@interface GCKMediaQueueLoadOptions : NSObject
@property(nonatomic) NSUInteger startIndex;
@property(nonatomic) NSTimeInterval playPosition;
@property(nonatomic) GCKMediaRepeatMode repeatMode;
@property(nonatomic, nullable) id customData;
@end
@interface GCKMediaLoadOptions : NSObject
@property(nonatomic) BOOL autoplay;
@property(nonatomic) NSTimeInterval playPosition;
@property(nonatomic) float playbackRate;
@property(nonatomic, nullable) id customData;
@end
@interface GCKMediaSeekOptions : NSObject
@property(nonatomic) NSTimeInterval interval;
@property(nonatomic) BOOL relative;
@property(nonatomic) GCKMediaResumeState resumeState;
@property(nonatomic) BOOL seekToInfinite;
@property(nonatomic, nullable) id customData;
@end

@interface GCKMediaStatus : NSObject
@property(nonatomic, readonly) GCKMediaPlayerState playerState;
@property(nonatomic, readonly) GCKMediaPlayerIdleReason idleReason;
@property(nonatomic, readonly) float playbackRate;
@property(nonatomic, readonly, nullable) GCKMediaInformation *mediaInformation;
@property(nonatomic, readonly) NSTimeInterval streamPosition;
@property(nonatomic, readonly) float volume;
@property(nonatomic, readonly) BOOL isMuted, queueHasNextItem, queueHasPreviousItem;
@property(nonatomic, readonly) NSUInteger queueItemCount;
@end

// MARK: Sessions, of which there are none

@protocol GCKRemoteMediaClientListener <NSObject>
@optional
- (void)remoteMediaClient:(GCKRemoteMediaClient *)client didStartMediaSessionWithID:(NSInteger)sessionID;
- (void)remoteMediaClient:(GCKRemoteMediaClient *)client didUpdateMediaStatus:(nullable GCKMediaStatus *)mediaStatus;
- (void)remoteMediaClient:(GCKRemoteMediaClient *)client didUpdateMediaMetadata:(nullable GCKMediaMetadata *)mediaMetadata;
- (void)remoteMediaClientDidUpdateQueue:(GCKRemoteMediaClient *)client;
- (void)remoteMediaClientDidUpdatePreloadStatus:(GCKRemoteMediaClient *)client;
@end
@interface GCKRemoteMediaClient : NSObject
@property(nonatomic, readonly) BOOL connected;
@property(nonatomic, readonly, nullable) GCKMediaStatus *mediaStatus;
- (void)addListener:(id<GCKRemoteMediaClientListener>)listener;
- (void)removeListener:(id<GCKRemoteMediaClientListener>)listener;
- (GCKRequest *)loadMedia:(GCKMediaInformation *)mediaInfo;
- (GCKRequest *)loadMedia:(GCKMediaInformation *)mediaInfo withOptions:(GCKMediaLoadOptions *)options;
- (GCKRequest *)queueLoadItems:(NSArray<GCKMediaQueueItem *> *)queueItems withOptions:(GCKMediaQueueLoadOptions *)options;
- (GCKRequest *)queueNextItem;
- (GCKRequest *)queuePreviousItem;
- (GCKRequest *)play;
- (GCKRequest *)pause;
- (GCKRequest *)stop;
- (GCKRequest *)requestStatus;
- (GCKRequest *)seekWithOptions:(GCKMediaSeekOptions *)options;
- (GCKRequest *)setPlaybackRate:(float)playbackRate;
- (GCKRequest *)setStreamVolume:(float)volume;
- (GCKRequest *)setStreamMuted:(BOOL)muted;
- (NSTimeInterval)approximateStreamPosition;
@end

@interface GCKDevice : NSObject <NSCopying>
@property(nonatomic, copy, readonly) NSString *deviceID, *uniqueID;
@property(nonatomic, copy, readonly, nullable) NSString *friendlyName, *modelName;
@end
@interface GCKSession : NSObject
@property(nonatomic, readonly) GCKDevice *device;
@property(nonatomic, copy, readonly, nullable) NSString *sessionID;
@property(nonatomic, readonly) GCKConnectionState connectionState;
@property(nonatomic, readonly, nullable) GCKRemoteMediaClient *remoteMediaClient;
@end
@interface GCKCastSession : GCKSession
@end

@protocol GCKSessionManagerListener <NSObject>
@optional
- (void)sessionManager:(GCKSessionManager *)sessionManager willStartSession:(GCKSession *)session;
- (void)sessionManager:(GCKSessionManager *)sessionManager didStartSession:(GCKSession *)session;
- (void)sessionManager:(GCKSessionManager *)sessionManager willStartCastSession:(GCKCastSession *)session;
- (void)sessionManager:(GCKSessionManager *)sessionManager didStartCastSession:(GCKCastSession *)session;
- (void)sessionManager:(GCKSessionManager *)sessionManager willEndSession:(GCKSession *)session;
- (void)sessionManager:(GCKSessionManager *)sessionManager didEndSession:(GCKSession *)session withError:(nullable NSError *)error;
- (void)sessionManager:(GCKSessionManager *)sessionManager willEndCastSession:(GCKCastSession *)session;
- (void)sessionManager:(GCKSessionManager *)sessionManager didEndCastSession:(GCKCastSession *)session withError:(nullable NSError *)error;
- (void)sessionManager:(GCKSessionManager *)sessionManager didFailToStartSession:(GCKSession *)session withError:(NSError *)error;
- (void)sessionManager:(GCKSessionManager *)sessionManager didFailToStartCastSession:(GCKCastSession *)session withError:(NSError *)error;
- (void)sessionManager:(GCKSessionManager *)sessionManager willResumeSession:(GCKSession *)session;
- (void)sessionManager:(GCKSessionManager *)sessionManager didResumeSession:(GCKSession *)session;
- (void)sessionManager:(GCKSessionManager *)sessionManager willResumeCastSession:(GCKCastSession *)session;
- (void)sessionManager:(GCKSessionManager *)sessionManager didResumeCastSession:(GCKCastSession *)session;
@end
@interface GCKSessionManager : NSObject
@property(nonatomic, readonly, nullable) GCKSession *currentSession;
@property(nonatomic, readonly, nullable) GCKCastSession *currentCastSession;
@property(nonatomic, readonly) GCKConnectionState connectionState;
- (instancetype)init NS_UNAVAILABLE;
- (BOOL)startSessionWithDevice:(GCKDevice *)device;
- (BOOL)endSession;
- (BOOL)endSessionAndStopCasting:(BOOL)stopCasting;
- (BOOL)hasConnectedSession;
- (BOOL)hasConnectedCastSession;
- (void)addListener:(id<GCKSessionManagerListener>)listener;
- (void)removeListener:(id<GCKSessionManagerListener>)listener;
@end

// MARK: Setting up

@interface GCKDiscoveryCriteria : NSObject <NSCopying>
@property(nonatomic, readonly, nullable) NSString *applicationID;
- (instancetype)init NS_UNAVAILABLE;
- (instancetype)initWithApplicationID:(NSString *)applicationID;
- (instancetype)initWithNamespaces:(NSSet<NSString *> *)namespaces;
@end
@interface GCKLaunchOptions : NSObject <NSCopying>
@property(nonatomic, copy, nullable) NSString *languageCode;
@property(nonatomic) BOOL relaunchIfRunning, androidReceiverCompatible;
@end
@interface GCKCastOptions : NSObject <NSCopying>
@property(nonatomic) BOOL physicalVolumeButtonsWillControlDeviceVolume, disableDiscoveryAutostart, disableAnalyticsLogging, suspendSessionsWhenBackgrounded, stopReceiverApplicationWhenEndingSession,
    startDiscoveryAfterFirstTapOnCastButton;
@property(nonatomic, copy, nullable) GCKLaunchOptions *launchOptions;
@property(nonatomic, copy, nullable) NSString *sharedContainerIdentifier;
- (instancetype)init NS_UNAVAILABLE;
- (instancetype)initWithDiscoveryCriteria:(GCKDiscoveryCriteria *)discoveryCriteria;
@end

@interface GCKDiscoveryManager : NSObject
@property(nonatomic) BOOL passiveScan;
@property(nonatomic, readonly) BOOL discoveryActive;
@property(nonatomic, readonly) NSUInteger deviceCount;
- (void)startDiscovery;
- (void)stopDiscovery;
@end

@interface GCKCastContext : NSObject
@property(nonatomic, readonly) GCKCastState castState;
@property(nonatomic, readonly) GCKSessionManager *sessionManager;
@property(nonatomic, readonly) GCKDiscoveryManager *discoveryManager;
@property(nonatomic) BOOL useDefaultExpandedMediaControls;
- (instancetype)init NS_UNAVAILABLE;
+ (void)setSharedInstanceWithOptions:(GCKCastOptions *)options;
+ (GCKCastContext *)sharedInstance;
+ (BOOL)isSharedInstanceInitialized;
- (void)presentCastDialog;
@end

/// Three waves beside a screen. A tap says that there is no device.
@interface GCKUICastButton : UIButton
@property(nonatomic) BOOL triggersDefaultCastDialog;
@end

NS_ASSUME_NONNULL_END
