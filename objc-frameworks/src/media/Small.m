// Frameworks that come down to a few names: Vision, Core Motion, Core Telephony, AVKit, QuickLook, MediaPlayer, VideoToolbox.
#import <AVKit/AVKit.h>
#import <CoreMotion/CoreMotion.h>
#import <CoreTelephony/CoreTelephony.h>
#import <MediaPlayer/MediaPlayer.h>
#import <QuickLook/QuickLook.h>
#import <VideoToolbox/VideoToolbox.h>
#import <Vision/Vision.h>

VNBarcodeSymbology const VNBarcodeSymbologyPDF417 = @"VNBarcodeSymbologyPDF417", VNBarcodeSymbologyQR = @"VNBarcodeSymbologyQR";
@implementation VNObservation
@end
@implementation VNDetectedObjectObservation
@end
@implementation VNRectangleObservation
@end
@implementation VNBarcodeObservation
@end
@implementation VNRequest {
@package
  NSArray *_results;
}
@synthesize results = _results;
- (instancetype)initWithCompletionHandler:(VNRequestCompletionHandler)h {
  if ((self = [super init])) _completionHandler = [h copy];
  return self;
}
@end
@implementation VNDetectRectanglesRequest
@end
@implementation VNDetectBarcodesRequest
@end
@implementation VNImageRequestHandler
- (instancetype)initWithCGImage:(CGImageRef)i options:(NSDictionary *)o { return [super init]; }
- (instancetype)initWithCVPixelBuffer:(CVPixelBufferRef)b options:(NSDictionary *)o { return [super init]; }
- (BOOL)performRequests:(NSArray *)requests error:(NSError **)e {
  for (VNRequest *r in requests) {
    r->_results = @[];
    if (r.completionHandler) r.completionHandler(r, nil);
  }
  return YES;
}
@end

@implementation CMLogItem
@end
@implementation CMAccelerometerData
@end
@implementation CMAttitude
@end
@implementation CMDeviceMotion
@end
@implementation CMMotionActivity
@end
@implementation CMGyroData
@end
@implementation CMMotionManager
- (void)startAccelerometerUpdates {}
- (void)startAccelerometerUpdatesToQueue:(NSOperationQueue *)q withHandler:(CMAccelerometerHandler)h {}
- (void)stopAccelerometerUpdates {}
- (void)startDeviceMotionUpdates {}
- (void)startDeviceMotionUpdatesUsingReferenceFrame:(CMAttitudeReferenceFrame)f {}
- (void)startDeviceMotionUpdatesToQueue:(NSOperationQueue *)q withHandler:(CMDeviceMotionHandler)h {}
- (void)startDeviceMotionUpdatesUsingReferenceFrame:(CMAttitudeReferenceFrame)f toQueue:(NSOperationQueue *)q withHandler:(CMDeviceMotionHandler)h {}
- (void)stopDeviceMotionUpdates {}
+ (CMAttitudeReferenceFrame)availableAttitudeReferenceFrames { return 0; }
- (void)startGyroUpdates {}
- (void)startGyroUpdatesToQueue:(NSOperationQueue *)q withHandler:(CMGyroHandler)h {}
- (void)stopGyroUpdates {}
@end
@implementation CMMotionActivityManager
+ (BOOL)isActivityAvailable { return NO; }
- (void)startActivityUpdatesToQueue:(NSOperationQueue *)q withHandler:(void (^)(CMMotionActivity *))h {}
- (void)stopActivityUpdates {}
@end

@implementation AVCaptureEvent
@end
@implementation AVCaptureEventInteraction {
  __weak UIView *_view;
}
- (instancetype)initWithPrimaryEventHandler:(void (^)(AVCaptureEvent *))p secondaryEventHandler:(void (^)(AVCaptureEvent *))s {
  if ((self = [super init])) _enabled = YES;
  return self;
}
- (instancetype)initWithEventHandler:(void (^)(AVCaptureEvent *))h { return [self initWithPrimaryEventHandler:h secondaryEventHandler:h]; }
- (UIView *)view { return _view; }
- (void)willMoveToView:(UIView *)v {}
- (void)didMoveToView:(UIView *)v { _view = v; }
@end
@implementation QLPreviewController
@end
NSString *const MPMediaItemPropertyPersistentID = @"persistentID", *const MPMediaItemPropertyMediaType = @"mediaType", *const MPMediaItemPropertyTitle = @"title", *const MPMediaItemPropertyAlbumTitle = @"albumTitle", *const MPMediaItemPropertyArtist = @"artist", *const MPMediaItemPropertyAlbumArtist = @"albumArtist", *const MPMediaItemPropertyGenre = @"genre", *const MPMediaItemPropertyComposer = @"composer", *const MPMediaItemPropertyPlaybackDuration = @"playbackDuration", *const MPMediaItemPropertyAlbumTrackNumber = @"albumTrackNumber", *const MPMediaItemPropertyArtwork = @"artwork", *const MPMediaItemPropertyAssetURL = @"assetURL", *const MPMediaItemPropertyIsCloudItem = @"isCloudItem", *const MPMediaItemPropertyPlayCount = @"playCount";
@implementation MPMediaEntity
- (id)valueForProperty:(NSString *)property { return nil; }
@end
@implementation MPMediaItem
@end
@implementation MPMediaItemCollection
- (NSArray *)items { return @[]; }
- (NSUInteger)count { return 0; }
@end
@implementation MPMediaQuery
+ (MPMediaQuery *)songsQuery { return [self new]; }
+ (MPMediaQuery *)albumsQuery { return [self new]; }
+ (MPMediaQuery *)artistsQuery { return [self new]; }
+ (MPMediaQuery *)playlistsQuery { return [self new]; }
- (NSArray *)items { return @[]; }
- (NSArray *)collections { return @[]; }
@end
NSString *const MPMoviePlayerPlaybackDidFinishNotification = @"MPMoviePlayerPlaybackDidFinishNotification", *const MPMoviePlayerPlaybackDidFinishReasonUserInfoKey = @"MPMoviePlayerPlaybackDidFinishReasonUserInfoKey",
  *const MPMoviePlayerPlaybackStateDidChangeNotification = @"MPMoviePlayerPlaybackStateDidChangeNotification", *const MPMoviePlayerLoadStateDidChangeNotification = @"MPMoviePlayerLoadStateDidChangeNotification",
  *const MPMoviePlayerWillEnterFullscreenNotification = @"MPMoviePlayerWillEnterFullscreenNotification", *const MPMoviePlayerDidEnterFullscreenNotification = @"MPMoviePlayerDidEnterFullscreenNotification",
  *const MPMoviePlayerWillExitFullscreenNotification = @"MPMoviePlayerWillExitFullscreenNotification", *const MPMoviePlayerDidExitFullscreenNotification = @"MPMoviePlayerDidExitFullscreenNotification";
@implementation MPMoviePlayerController
- (instancetype)init { return [self initWithContentURL:nil]; }
- (instancetype)initWithContentURL:(NSURL *)url {
  if ((self = [super init])) {
    _contentURL = [url copy], _view = [UIView new], _backgroundView = [UIView new];
    _view.backgroundColor = UIColor.blackColor;
    _controlStyle = MPMovieControlStyleDefault, _scalingMode = MPMovieScalingModeAspectFit, _shouldAutoplay = YES, _currentPlaybackRate = 0;
  }
  return self;
}
- (void)prepareToPlay {
  __weak MPMoviePlayerController *me = self;
  dispatch_async(dispatch_get_main_queue(), ^{
    if (me) [NSNotificationCenter.defaultCenter postNotificationName:MPMoviePlayerPlaybackDidFinishNotification object:me userInfo:@{MPMoviePlayerPlaybackDidFinishReasonUserInfoKey: @(MPMovieFinishReasonPlaybackError)}];
  });
}
- (void)play { [self prepareToPlay]; }
- (void)pause {}
- (void)stop {}
- (BOOL)isPreparedToPlay { return NO; }
- (void)setFullscreen:(BOOL)f animated:(BOOL)a { _fullscreen = f; }
@end
@implementation MPMoviePlayerViewController
- (instancetype)initWithContentURL:(NSURL *)url {
  if ((self = [super initWithNibName:nil bundle:nil])) _moviePlayer = [[MPMoviePlayerController alloc] initWithContentURL:url];
  return self;
}
- (void)loadView { self.view = _moviePlayer.view; }
- (void)viewDidAppear:(BOOL)a { [super viewDidAppear:a]; if (_moviePlayer.shouldAutoplay) [_moviePlayer play]; }
@end
@implementation UIViewController (MPMoviePlayerViewController)
- (void)presentMoviePlayerViewControllerAnimated:(MPMoviePlayerViewController *)page { [self presentViewController:page animated:YES completion:nil]; }
- (void)dismissMoviePlayerViewControllerAnimated { [self dismissViewControllerAnimated:YES completion:nil]; }
@end
@implementation MPVolumeView
@end

OSStatus VTCompressionSessionCreate(CFAllocatorRef a, int32_t w, int32_t h, CMVideoCodecType c, CFDictionaryRef s, CFDictionaryRef i, CFAllocatorRef d, VTCompressionOutputCallback f, void *r, VTCompressionSessionRef *out) {
  *out = NULL;
  return kVTCouldNotFindVideoEncoderErr;
}
void VTCompressionSessionInvalidate(VTCompressionSessionRef s) {}
OSStatus VTCompressionSessionPrepareToEncodeFrames(VTCompressionSessionRef s) { return kVTInvalidSessionErr; }
CVPixelBufferPoolRef VTCompressionSessionGetPixelBufferPool(VTCompressionSessionRef s) { return NULL; }
OSStatus VTSessionSetProperty(CFTypeRef s, CFStringRef k, CFTypeRef v) { return kVTInvalidSessionErr; }
OSStatus VTCompressionSessionEncodeFrameWithOutputHandler(VTCompressionSessionRef s, CVImageBufferRef b, CMTime t, CMTime d, CFDictionaryRef p, VTEncodeInfoFlags *f, VTCompressionOutputHandler h) { return kVTInvalidSessionErr; }
OSStatus VTCompressionSessionCompleteFrames(VTCompressionSessionRef s, CMTime t) { return kVTInvalidSessionErr; }
#define V(name) const CFStringRef kVTCompressionPropertyKey_##name = (__bridge CFStringRef)@#name;
V(RealTime) V(ExpectedFrameRate) V(MaxKeyFrameInterval) V(AverageBitRate) V(ProfileLevel) V(H264EntropyMode)
#undef V
OSStatus VTCopySupportedPropertyDictionaryForEncoder(int32_t w, int32_t h, CMVideoCodecType c, CFDictionaryRef s, CFStringRef *i, CFDictionaryRef *o) { return kVTCouldNotFindVideoEncoderErr; }
const CFStringRef kVTProfileLevel_HEVC_Main_AutoLevel = (__bridge CFStringRef) @"HEVC_Main_AutoLevel", kVTProfileLevel_H264_High_AutoLevel = (__bridge CFStringRef) @"H264_High_AutoLevel",
                  kVTProfileLevel_H264_Main_AutoLevel = (__bridge CFStringRef) @"H264_Main_AutoLevel";


@implementation CTCarrier
@end
@implementation CTTelephonyNetworkInfo
@end
@implementation CTCellularData
- (CTCellularDataRestrictedState)restrictedState { return kCTCellularDataNotRestricted; }
@end
#define K(name) NSString *const name = @ #name;
K(CTServiceRadioAccessTechnologyDidChangeNotification) K(CTRadioAccessTechnologyGPRS) K(CTRadioAccessTechnologyEdge) K(CTRadioAccessTechnologyWCDMA) K(CTRadioAccessTechnologyHSDPA)
K(CTRadioAccessTechnologyHSUPA) K(CTRadioAccessTechnologyLTE) K(CTRadioAccessTechnologyCDMA1x) K(CTRadioAccessTechnologyCDMAEVDORev0) K(CTRadioAccessTechnologyCDMAEVDORevA) K(CTRadioAccessTechnologyCDMAEVDORevB) K(CTRadioAccessTechnologyeHRPD) K(CTRadioAccessTechnologyNRNSA) K(CTRadioAccessTechnologyNR)

@implementation AVPictureInPictureVideoCallViewController
@end
@implementation AVPictureInPictureControllerContentSource
- (instancetype)initWithPlayerLayer:(AVPlayerLayer *)l { if (self = [super init]) _playerLayer = l; return self; }
- (instancetype)initWithSampleBufferDisplayLayer:(AVSampleBufferDisplayLayer *)l playbackDelegate:(id)d { if (self = [super init]) _sampleBufferDisplayLayer = l; return self; }
- (instancetype)initWithActiveVideoCallSourceView:(UIView *)v contentViewController:(AVPictureInPictureVideoCallViewController *)c { if (self = [super init]) _activeVideoCallSourceView = v; return self; }
@end
@implementation AVPictureInPictureController
+ (BOOL)isPictureInPictureSupported { return NO; }
- (instancetype)initWithPlayerLayer:(AVPlayerLayer *)l { return nil; }
- (instancetype)initWithContentSource:(AVPictureInPictureControllerContentSource *)s { if (self = [super init]) _contentSource = s; return self; }
- (AVPlayerLayer *)playerLayer { return _contentSource.playerLayer; }
- (BOOL)isPictureInPicturePossible { return NO; }
- (BOOL)isPictureInPictureActive { return NO; }
- (BOOL)isPictureInPictureSuspended { return NO; }
- (void)startPictureInPicture {}
- (void)stopPictureInPicture {}
- (void)invalidatePlaybackState {}
@end
