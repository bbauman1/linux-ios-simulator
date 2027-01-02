// See include/GoogleCast/GoogleCast.h.
#import "GoogleCast/GoogleCast.h"

NSString *const kGCKDefaultMediaReceiverApplicationID = @"CC1AD845";
NSString *const kGCKCastStateDidChangeNotification = @"kGCKCastStateDidChangeNotification", *const kGCKNotificationKeyCastState = @"castState";
#define KEY(name) NSString *const kGCKMetadataKey##name = @"com.google.cast.metadata." #name;
KEY(Title) KEY(Subtitle) KEY(Artist) KEY(AlbumArtist) KEY(AlbumTitle) KEY(Composer) KEY(SeriesTitle) KEY(Studio) KEY(ReleaseDate) KEY(TrackNumber) KEY(DiscNumber) KEY(SeasonNumber) KEY(EpisodeNumber)

@implementation GCKError
@end
@implementation GCKRequest
- (void)cancel {}
@end
@implementation GCKImage
- (instancetype)initWithURL:(NSURL *)URL width:(NSInteger)width height:(NSInteger)height { if ((self = [super init])) { _URL = URL; _width = width; _height = height; } return self; }
- (id)copyWithZone:(NSZone *)zone { return self; }
@end

@implementation GCKMediaMetadata { NSMutableDictionary<NSString *, id> *_values; NSMutableArray<GCKImage *> *_images; }
- (instancetype)init { return [self initWithMetadataType:GCKMediaMetadataTypeGeneric]; }
- (instancetype)initWithMetadataType:(GCKMediaMetadataType)type { if ((self = [super init])) { _metadataType = type; _values = [NSMutableDictionary new]; _images = [NSMutableArray new]; } return self; }
- (id)copyWithZone:(NSZone *)zone { GCKMediaMetadata *m = [[GCKMediaMetadata alloc] initWithMetadataType:_metadataType]; [m->_values setDictionary:_values]; [m->_images setArray:_images]; return m; }
- (NSArray<GCKImage *> *)images { return [_images copy]; }
- (void)addImage:(GCKImage *)image { [_images addObject:image]; }
- (void)removeAllMediaImages { [_images removeAllObjects]; }
- (BOOL)containsKey:(NSString *)key { return _values[key] != nil; }
- (NSArray<NSString *> *)allKeys { return _values.allKeys; }
- (id)value:(NSString *)key of:(Class)kind { id v = _values[key]; return [v isKindOfClass:kind] ? v : nil; }
- (void)setString:(NSString *)value forKey:(NSString *)key { _values[key] = [value copy]; }
- (NSString *)stringForKey:(NSString *)key { return [self value:key of:NSString.class]; }
- (void)setInteger:(NSInteger)value forKey:(NSString *)key { _values[key] = @(value); }
- (NSInteger)integerForKey:(NSString *)key { return [[self value:key of:NSNumber.class] integerValue]; }
- (void)setDouble:(double)value forKey:(NSString *)key { _values[key] = @(value); }
- (double)doubleForKey:(NSString *)key { return [[self value:key of:NSNumber.class] doubleValue]; }
- (void)setDate:(NSDate *)date forKey:(NSString *)key { _values[key] = date; }
- (NSDate *)dateForKey:(NSString *)key { return [self value:key of:NSDate.class]; }
@end

@interface GCKMediaInformation ()
@property(nonatomic) GCKMediaInformationBuilder *from;
@end
@implementation GCKMediaInformation
- (NSString *)contentID { return _from.contentID; }
- (NSURL *)contentURL { return _from.contentURL; }
- (NSString *)contentType { return _from.contentType; }
- (GCKMediaStreamType)streamType { return _from.streamType; }
- (GCKMediaMetadata *)metadata { return _from.metadata; }
- (NSTimeInterval)streamDuration { return _from.streamDuration; }
- (id)customData { return _from.customData; }
- (id)copyWithZone:(NSZone *)zone { return self; }
@end
@implementation GCKMediaInformationBuilder
- (instancetype)init { return [super init]; }
- (instancetype)initWithContentURL:(NSURL *)contentURL { if ((self = [super init])) _contentURL = contentURL; return self; }
- (instancetype)initWithMediaInformation:(GCKMediaInformation *)m {
  if ((self = [super init])) {
    _contentID = m.contentID; _contentURL = m.contentURL; _contentType = m.contentType; _streamType = m.streamType; _metadata = m.metadata; _streamDuration = m.streamDuration; _customData = m.customData;
  }
  return self;
}
- (GCKMediaInformation *)build {
  GCKMediaInformation *made = [GCKMediaInformation new], *now = [GCKMediaInformation new];
  now.from = self; made.from = [[GCKMediaInformationBuilder alloc] initWithMediaInformation:now];
  return made;
}
@end

@interface GCKMediaQueueItem ()
@property(nonatomic) GCKMediaQueueItemBuilder *from;
@end
@implementation GCKMediaQueueItem
- (GCKMediaInformation *)mediaInformation { return _from.mediaInformation ?: [[GCKMediaInformationBuilder new] build]; }
- (BOOL)autoplay { return _from.autoplay; }
- (NSTimeInterval)startTime { return _from.startTime; }
- (NSTimeInterval)playbackDuration { return _from.playbackDuration; }
- (NSTimeInterval)preloadTime { return _from.preloadTime; }
- (id)customData { return _from.customData; }
- (id)copyWithZone:(NSZone *)zone { return self; }
@end
@implementation GCKMediaQueueItemBuilder
- (instancetype)init { if ((self = [super init])) { _autoplay = YES; _playbackDuration = INFINITY; } return self; }
- (instancetype)initWithMediaQueueItem:(GCKMediaQueueItem *)i {
  if ((self = [self init]) && i) {
    _mediaInformation = i.mediaInformation; _autoplay = i.autoplay; _startTime = i.startTime; _playbackDuration = i.playbackDuration; _preloadTime = i.preloadTime; _customData = i.customData;
  }
  return self;
}
- (GCKMediaQueueItem *)build {
  GCKMediaQueueItem *made = [GCKMediaQueueItem new], *now = [GCKMediaQueueItem new];
  now.from = self; made.from = [[GCKMediaQueueItemBuilder alloc] initWithMediaQueueItem:now];
  return made;
}
@end
@implementation GCKMediaQueueLoadOptions
@end
@implementation GCKMediaLoadOptions
- (instancetype)init { if ((self = [super init])) { _autoplay = YES; _playbackRate = 1; } return self; }
@end
@implementation GCKMediaSeekOptions
@end
@implementation GCKMediaStatus
@end

// Nobody gets one of these, because no session starts.
@implementation GCKRemoteMediaClient
- (void)addListener:(id<GCKRemoteMediaClientListener>)listener {}
- (void)removeListener:(id<GCKRemoteMediaClientListener>)listener {}
#define NOTHING { return [GCKRequest new]; }
- (GCKRequest *)loadMedia:(GCKMediaInformation *)mediaInfo NOTHING
- (GCKRequest *)loadMedia:(GCKMediaInformation *)mediaInfo withOptions:(GCKMediaLoadOptions *)options NOTHING
- (GCKRequest *)queueLoadItems:(NSArray<GCKMediaQueueItem *> *)queueItems withOptions:(GCKMediaQueueLoadOptions *)options NOTHING
- (GCKRequest *)queueNextItem NOTHING
- (GCKRequest *)queuePreviousItem NOTHING
- (GCKRequest *)play NOTHING
- (GCKRequest *)pause NOTHING
- (GCKRequest *)stop NOTHING
- (GCKRequest *)requestStatus NOTHING
- (GCKRequest *)seekWithOptions:(GCKMediaSeekOptions *)options NOTHING
- (GCKRequest *)setPlaybackRate:(float)playbackRate NOTHING
- (GCKRequest *)setStreamVolume:(float)volume NOTHING
- (GCKRequest *)setStreamMuted:(BOOL)muted NOTHING
- (NSTimeInterval)approximateStreamPosition { return 0; }
@end
@implementation GCKDevice
- (id)copyWithZone:(NSZone *)zone { return self; }
@end
@implementation GCKSession
@end
@implementation GCKCastSession
@end

@implementation GCKSessionManager
- (BOOL)startSessionWithDevice:(GCKDevice *)device { return NO; }
- (BOOL)endSession { return NO; }
- (BOOL)endSessionAndStopCasting:(BOOL)stopCasting { return NO; }
- (BOOL)hasConnectedSession { return NO; }
- (BOOL)hasConnectedCastSession { return NO; }
- (void)addListener:(id<GCKSessionManagerListener>)listener {}
- (void)removeListener:(id<GCKSessionManagerListener>)listener {}
@end

@implementation GCKDiscoveryCriteria
- (instancetype)initWithApplicationID:(NSString *)applicationID { if ((self = [super init])) _applicationID = [applicationID copy]; return self; }
- (instancetype)initWithNamespaces:(NSSet<NSString *> *)namespaces { return [super init]; }
- (id)copyWithZone:(NSZone *)zone { return self; }
@end
@implementation GCKLaunchOptions
- (id)copyWithZone:(NSZone *)zone {
  GCKLaunchOptions *o = [GCKLaunchOptions new]; o.languageCode = _languageCode; o.relaunchIfRunning = _relaunchIfRunning; o.androidReceiverCompatible = _androidReceiverCompatible; return o;
}
@end
@implementation GCKCastOptions
- (instancetype)initWithDiscoveryCriteria:(GCKDiscoveryCriteria *)discoveryCriteria { if ((self = [super init])) _suspendSessionsWhenBackgrounded = YES; return self; }
- (id)copyWithZone:(NSZone *)zone { return self; }
@end
@implementation GCKDiscoveryManager
- (void)startDiscovery { _discoveryActive = YES; }
- (void)stopDiscovery { _discoveryActive = NO; }
@end

static GCKCastContext *shared;
@implementation GCKCastContext
+ (void)setSharedInstanceWithOptions:(GCKCastOptions *)options {
  if (shared) return;
  NSLog(@"Google Cast is a stand-in in tapsim. It finds no devices.");
  shared = [[(id)self alloc] init];
  shared->_sessionManager = [[(id)GCKSessionManager.class alloc] init];
  shared->_discoveryManager = [GCKDiscoveryManager new];
}
+ (GCKCastContext *)sharedInstance {
  NSAssert(shared, @"Call setSharedInstanceWithOptions: first.");
  return shared;
}
+ (BOOL)isSharedInstanceInitialized { return shared != nil; }
- (void)presentCastDialog {
  UIWindow *window;
  for (UIScene *scene in UIApplication.sharedApplication.connectedScenes)
    if ([scene isKindOfClass:UIWindowScene.class]) for (UIWindow *w in ((UIWindowScene *)scene).windows) if (w.isKeyWindow) window = w;
  UIViewController *top = window.rootViewController;
  while (top.presentedViewController) top = top.presentedViewController;
  UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Cast" message:@"No devices available" preferredStyle:UIAlertControllerStyleAlert];
  [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
  [top presentViewController:alert animated:YES completion:nil];
}
@end

@implementation GCKUICastButton
- (instancetype)initWithFrame:(CGRect)frame {
  if ((self = [super initWithFrame:frame])) {
    _triggersDefaultCastDialog = YES; self.accessibilityLabel = @"Cast";
    UIGraphicsImageRenderer *drawing = [[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(24, 24)];
    UIImage *icon = [drawing imageWithActions:^(UIGraphicsImageRendererContext *context) {
      UIBezierPath *lines = [UIBezierPath bezierPath];
      [lines moveToPoint:CGPointMake(2, 8)]; [lines addLineToPoint:CGPointMake(2, 4)]; [lines addLineToPoint:CGPointMake(22, 4)];
      [lines addLineToPoint:CGPointMake(22, 20)]; [lines addLineToPoint:CGPointMake(14, 20)];
      for (int r = 5; r <= 9; r += 4) {
        [lines moveToPoint:CGPointMake(2, 20 - r)];
        [lines addArcWithCenter:CGPointMake(2, 20) radius:r startAngle:-M_PI_2 endAngle:0 clockwise:YES];
      }
      lines.lineWidth = 2; [UIColor.blackColor set]; [lines stroke];
      [[UIBezierPath bezierPathWithOvalInRect:CGRectMake(1, 18, 3, 3)] fill];
    }];
    [self setImage:[icon imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate] forState:UIControlStateNormal];
    [self addTarget:self action:@selector(tapped) forControlEvents:UIControlEventTouchUpInside];
  }
  return self;
}
- (CGSize)intrinsicContentSize { return CGSizeMake(24, 24); }
- (void)tapped { if (_triggersDefaultCastDialog && shared) [shared presentCastDialog]; }
@end
