// Frameworks that come down to a few names: Vision, Core Telephony, AVKit, QuickLook, MediaPlayer, VideoToolbox.
#import <AVKit/AVKit.h>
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
OSStatus VTCompressionSessionEncodeFrame(VTCompressionSessionRef s, CVImageBufferRef b, CMTime t, CMTime d, CFDictionaryRef p, void *r, VTEncodeInfoFlags *f) { return kVTInvalidSessionErr; }
OSStatus VTSessionCopyProperty(CFTypeRef s, CFStringRef k, CFAllocatorRef a, void *out) { if (out) *(CFTypeRef *)out = NULL; return kVTInvalidSessionErr; }
OSStatus VTCompressionSessionCompleteFrames(VTCompressionSessionRef s, CMTime t) { return kVTInvalidSessionErr; }
#define V(name) const CFStringRef kVTCompressionPropertyKey_##name = (__bridge CFStringRef)@#name;
V(RealTime) V(ExpectedFrameRate) V(MaxKeyFrameInterval) V(AverageBitRate) V(ProfileLevel) V(H264EntropyMode)
#undef V
OSStatus VTCopySupportedPropertyDictionaryForEncoder(int32_t w, int32_t h, CMVideoCodecType c, CFDictionaryRef s, CFStringRef *i, CFDictionaryRef *o) { return kVTCouldNotFindVideoEncoderErr; }
#define V(name, text) const CFStringRef kVT##name = (__bridge CFStringRef)@text;
V(CompressionPropertyKey_AllowFrameReordering, "AllowFrameReordering") V(CompressionPropertyKey_DataRateLimits, "DataRateLimits") V(CompressionPropertyKey_MaxFrameDelayCount, "MaxFrameDelayCount") V(CompressionPropertyKey_MaxH264SliceBytes, "MaxH264SliceBytes") V(CompressionPropertyKey_MaxKeyFrameIntervalDuration, "MaxKeyFrameIntervalDuration") V(CompressionPropertyKey_MinAllowedFrameQP, "MinAllowedFrameQP") V(CompressionPropertyKey_MaxAllowedFrameQP, "MaxAllowedFrameQP") V(CompressionPropertyKey_UsingHardwareAcceleratedVideoEncoder, "UsingHardwareAcceleratedVideoEncoder") 
V(EncodeFrameOptionKey_ForceKeyFrame, "ForceKeyFrame") V(VideoEncoderSpecification_EnableHardwareAcceleratedVideoEncoder, "EnableHardwareAcceleratedVideoEncoder") V(VideoEncoderSpecification_RequireHardwareAcceleratedVideoEncoder, "RequireHardwareAcceleratedVideoEncoder")
V(ProfileLevel_H264_Baseline_1_3, "H264_Baseline_1_3") V(ProfileLevel_H264_Baseline_AutoLevel, "H264_Baseline_AutoLevel") V(ProfileLevel_H264_ConstrainedBaseline_AutoLevel, "H264_ConstrainedBaseline_AutoLevel") V(ProfileLevel_H264_ConstrainedHigh_AutoLevel, "H264_ConstrainedHigh_AutoLevel")
#define L(p) V(ProfileLevel_H264_##p##_3_0, "H264_" #p "_3_0") V(ProfileLevel_H264_##p##_3_1, "H264_" #p "_3_1") V(ProfileLevel_H264_##p##_3_2, "H264_" #p "_3_2") V(ProfileLevel_H264_##p##_4_0, "H264_" #p "_4_0") V(ProfileLevel_H264_##p##_4_1, "H264_" #p "_4_1") V(ProfileLevel_H264_##p##_4_2, "H264_" #p "_4_2") V(ProfileLevel_H264_##p##_5_0, "H264_" #p "_5_0") V(ProfileLevel_H264_##p##_5_1, "H264_" #p "_5_1") V(ProfileLevel_H264_##p##_5_2, "H264_" #p "_5_2")
L(Baseline) L(Main) L(High)
#undef L
#undef V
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
