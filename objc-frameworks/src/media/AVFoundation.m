#import <AVFoundation/AVFoundation.h>
#import <CoreImage/CoreImage.h>
// The value of each name is the name itself. Those that end up in files or travel between frameworks have Apple's documented value.
#define K(name) NSString *const name = @ #name;
K(AVLayerVideoGravityResize) K(AVLayerVideoGravityResizeAspect) K(AVLayerVideoGravityResizeAspectFill) 
K(AVVideoCodecKey) K(AVVideoWidthKey) K(AVVideoHeightKey) K(AVVideoCompressionPropertiesKey)
K(AVVideoAverageBitRateKey) K(AVVideoProfileLevelKey) K(AVVideoScalingModeKey) K(AVVideoMaxKeyFrameIntervalKey) K(AVVideoExpectedSourceFrameRateKey) K(AVVideoAllowFrameReorderingKey)
K(AVVideoProfileLevelH264HighAutoLevel) K(AVVideoProfileLevelH264MainAutoLevel) K(AVVideoProfileLevelH264BaselineAutoLevel) K(AVVideoH264EntropyModeKey) K(AVVideoH264EntropyModeCABAC)
K(AVVideoH264EntropyModeCAVLC) K(AVVideoPixelAspectRatioKey) K(AVVideoPixelAspectRatioHorizontalSpacingKey) K(AVVideoPixelAspectRatioVerticalSpacingKey) K(AVVideoCleanApertureKey)
K(AVVideoCleanApertureWidthKey) K(AVVideoCleanApertureHeightKey) K(AVVideoCleanApertureHorizontalOffsetKey) K(AVVideoCleanApertureVerticalOffsetKey) K(AVVideoColorPropertiesKey)
K(AVVideoColorPrimariesKey) K(AVVideoColorPrimaries_ITU_R_709_2) K(AVVideoTransferFunctionKey) K(AVVideoTransferFunction_ITU_R_709_2) K(AVVideoYCbCrMatrixKey) K(AVVideoYCbCrMatrix_ITU_R_709_2)
K(AVVideoYCbCrMatrix_ITU_R_601_4) K(AVFormatIDKey) K(AVSampleRateKey) K(AVNumberOfChannelsKey) K(AVEncoderBitRateKey) K(AVEncoderBitRatePerChannelKey) K(AVEncoderAudioQualityKey) K(AVChannelLayoutKey) K(AVLinearPCMBitDepthKey)
K(AVLinearPCMIsBigEndianKey) K(AVLinearPCMIsFloatKey) K(AVLinearPCMIsNonInterleaved) K(AVAudioTimePitchAlgorithmSpectral) K(AVAudioTimePitchAlgorithmTimeDomain)
K(AVAudioTimePitchAlgorithmVarispeed) K(AVFoundationErrorDomain) K(AVURLAssetPreferPreciseDurationAndTimingKey) K(AVURLAssetReferenceRestrictionsKey) K(AVAssetExportPresetPassthrough)
K(AVAssetExportPresetHighestQuality) K(AVAssetExportPresetMediumQuality) K(AVAssetExportPresetLowQuality) K(AVAssetExportPresetAppleM4A) K(AVPlayerItemDidPlayToEndTimeNotification)
K(AVPlayerItemFailedToPlayToEndTimeNotification) K(AVPlayerItemPlaybackStalledNotification) K(AVPlayerItemNewErrorLogEntryNotification) K(AVAudioSessionCategoryAmbient)
K(AVAudioSessionCategorySoloAmbient) K(AVAudioSessionCategoryPlayback) K(AVAudioSessionCategoryRecord) K(AVAudioSessionCategoryPlayAndRecord) K(AVAudioSessionModeDefault)
K(AVAudioSessionModeVoiceChat) K(AVAudioSessionModeVideoRecording) K(AVAudioSessionModeMoviePlayback) K(AVAudioSessionInterruptionNotification) K(AVAudioSessionRouteChangeNotification)
K(AVAudioSessionInterruptionTypeKey) K(AVAudioSessionRouteChangeReasonKey) K(AVCaptureSessionPresetPhoto) K(AVCaptureSessionPresetHigh) K(AVCaptureSessionPresetMedium)
K(AVCaptureSessionPresetLow) K(AVCaptureSessionPreset640x480) K(AVCaptureSessionPreset1280x720) K(AVCaptureSessionPreset1920x1080) K(AVCaptureSessionPreset3840x2160) K(AVCaptureSessionPresetInputPriority)
K(AVCaptureDeviceTypeBuiltInWideAngleCamera) K(AVCaptureDeviceTypeBuiltInUltraWideCamera) K(AVCaptureDeviceTypeBuiltInTelephotoCamera) K(AVCaptureDeviceTypeBuiltInDualCamera)
K(AVCaptureDeviceTypeBuiltInDualWideCamera) K(AVCaptureDeviceTypeBuiltInTripleCamera) K(AVCaptureDeviceTypeBuiltInTrueDepthCamera) K(AVMetadataObjectTypeQRCode) K(AVMetadataObjectTypeEAN13Code)
K(AVMetadataObjectTypeFace) K(AVCaptureSessionRuntimeErrorNotification) K(AVCaptureSessionDidStartRunningNotification) K(AVCaptureSessionDidStopRunningNotification)
K(AVCaptureSessionWasInterruptedNotification) K(AVCaptureSessionInterruptionEndedNotification) K(AVCaptureSessionInterruptionReasonKey) K(AVCaptureSessionErrorKey)
K(AVCaptureDeviceSubjectAreaDidChangeNotification)
K(AVAudioSessionCategoryMultiRoute) K(AVAudioSessionModeVideoChat) K(AVAudioSessionModeGameChat) K(AVAudioSessionModeMeasurement) K(AVAudioSessionModeSpokenAudio) K(AVAudioSessionModeVoicePrompt)
K(AVAudioSessionMediaServicesWereLostNotification) K(AVAudioSessionMediaServicesWereResetNotification) K(AVAudioSessionSilenceSecondaryAudioHintNotification) K(AVAudioSessionInterruptionOptionKey) K(AVAudioSessionRouteChangePreviousRouteKey)
#undef K
#define P(name, value) AVAudioSessionPort const AVAudioSessionPort##name = value;
P(BuiltInMic, @"MicrophoneBuiltIn") P(BuiltInSpeaker, @"Speaker") P(BuiltInReceiver, @"Receiver") P(Headphones, @"Headphones") P(HeadsetMic, @"MicrophoneWired") P(LineIn, @"LineIn") P(LineOut, @"LineOut")
P(BluetoothA2DP, @"BluetoothA2DPOutput") P(BluetoothHFP, @"BluetoothHFP") P(BluetoothLE, @"BluetoothLE") P(USBAudio, @"USBAudio") P(CarAudio, @"CarAudio") P(AirPlay, @"AirPlay") P(HDMI, @"HDMIOutput")
#undef P
AVMediaType const AVMediaTypeVideo = @"vide", AVMediaTypeAudio = @"soun", AVMediaTypeText = @"text", AVMediaTypeMetadata = @"meta";
AVFileType const AVFileTypeCoreAudioFormat = @"com.apple.coreaudio-format", AVFileTypeAIFF = @"public.aiff-audio", AVFileTypeAIFC = @"public.aifc-audio", AVFileTypeMPEG4 = @"public.mpeg-4", AVFileTypeQuickTimeMovie = @"com.apple.quicktime-movie", AVFileTypeAppleM4A = @"com.apple.m4a-audio", AVFileTypeAppleM4V = @"com.apple.m4v-video",
    AVFileTypeWAVE = @"com.microsoft.waveform-audio", AVFileTypeMPEGLayer3 = @"public.mp3", AVFileTypeJPEG = @"public.jpeg", AVFileTypeHEIC = @"public.heic";
AVVideoCodecType const AVVideoCodecTypeH264 = @"avc1", AVVideoCodecTypeHEVC = @"hvc1", AVVideoCodecTypeJPEG = @"jpeg", AVVideoCodecTypeHEVCWithAlpha = @"muxa";

static NSError *failure(NSString *what) { return [NSError errorWithDomain:AVFoundationErrorDomain code:AVErrorUnknown userInfo:@{NSLocalizedDescriptionKey: what}]; }
static BOOL fail(NSError **out, NSString *what) {
  if (out) *out = failure(what);
  return NO;
}
static void later(dispatch_block_t block) { if (block) dispatch_async(dispatch_get_global_queue(0, 0), block); }

CGRect AVMakeRectWithAspectRatioInsideRect(CGSize a, CGRect r) {
  if (a.width <= 0 || a.height <= 0) return r;
  CGFloat s = MIN(r.size.width / a.width, r.size.height / a.height), w = a.width * s, h = a.height * s;
  return CGRectMake(r.origin.x + (r.size.width - w) / 2, r.origin.y + (r.size.height - h) / 2, w, h);
}
@implementation NSValue (NSValueAVFoundationExtensions)
+ (NSValue *)valueWithCMTime:(CMTime)t { return [self valueWithBytes:&t objCType:@encode(CMTime)]; }
+ (NSValue *)valueWithCMTimeRange:(CMTimeRange)r { return [self valueWithBytes:&r objCType:@encode(CMTimeRange)]; }
- (CMTime)CMTimeValue {
  CMTime t = kCMTimeInvalid;
  if (!strcmp(self.objCType, @encode(CMTime))) [self getValue:&t];
  return t;
}
- (CMTimeRange)CMTimeRangeValue {
  CMTimeRange r = kCMTimeRangeInvalid;
  if (!strcmp(self.objCType, @encode(CMTimeRange))) [self getValue:&r];
  return r;
}
@end

// MARK: Assets
#define LOADING \
  -(AVKeyValueStatus)statusOfValueForKey : (NSString *)key error : (NSError **)e { return AVKeyValueStatusLoaded; } \
  -(void)loadValuesAsynchronouslyForKeys : (NSArray *)keys completionHandler : (void (^)(void))handler { later(handler); }
#define SAME -(id)copyWithZone : (NSZone *)z { return self; }
@implementation AVAsset
+ (instancetype)assetWithURL:(NSURL *)u { return (id)[[AVURLAsset alloc] initWithURL:u options:nil]; }
LOADING SAME
- (CMTime)duration { return kCMTimeZero; }
- (float)preferredRate { return 1; }
- (float)preferredVolume { return 1; }
- (CGAffineTransform)preferredTransform { return CGAffineTransformIdentity; }
- (NSArray *)tracks { return @[]; }
- (NSArray *)commonMetadata { return @[]; }
- (NSArray *)availableMetadataFormats { return @[]; }
- (NSArray *)metadataForFormat:(AVMetadataFormat)f { return @[]; }
- (NSArray *)metadata { return @[]; }
- (NSArray *)tracksWithMediaType:(AVMediaType)type {
  NSMutableArray *found = [NSMutableArray new];
  for (AVAssetTrack *t in self.tracks) if ([t.mediaType isEqual:type]) [found addObject:t];
  return found;
}
- (AVAssetTrack *)trackWithTrackID:(CMPersistentTrackID)i {
  for (AVAssetTrack *t in self.tracks) if (t.trackID == i) return t;
  return nil;
}
- (void)cancelLoading {}
@end
@implementation AVURLAsset
+ (instancetype)URLAssetWithURL:(NSURL *)u options:(NSDictionary *)o { return [[self alloc] initWithURL:u options:o]; }
- (instancetype)initWithURL:(NSURL *)u options:(NSDictionary *)o {
  if ((self = [super init])) _URL = [u copy];
  return self;
}
@end
@implementation AVAssetTrackSegment {
@package
  CMTimeMapping _timeMapping;
}
@synthesize timeMapping = _timeMapping;
@end
@implementation AVAssetTrack {
@package
  CMPersistentTrackID _trackID;
  AVMediaType _mediaType;
}
@synthesize trackID = _trackID, mediaType = _mediaType;
LOADING SAME
- (NSArray *)formatDescriptions { return @[]; }
- (BOOL)isEnabled { return YES; }
- (CMTimeRange)timeRange { return kCMTimeRangeZero; }
- (CMTimeScale)naturalTimeScale { return 600; }
- (float)preferredVolume { return 1; }
- (CMTime)minFrameDuration { return kCMTimeInvalid; }
- (CGAffineTransform)preferredTransform { return CGAffineTransformIdentity; }
- (NSArray *)segments { return @[]; }
- (BOOL)hasMediaCharacteristic:(NSString *)c { return NO; }
@end
AVMetadataKeySpace const AVMetadataKeySpaceCommon = @"comn", AVMetadataKeySpaceQuickTimeMetadata = @"mdta", AVMetadataKeySpaceQuickTimeUserData = @"udta", AVMetadataKeySpaceiTunes = @"itsk", AVMetadataKeySpaceID3 = @"org.id3";
AVMetadataKey const AVMetadataCommonKeyTitle = @"title", AVMetadataCommonKeyArtist = @"artist", AVMetadataCommonKeyArtwork = @"artwork", AVMetadataCommonKeyAlbumName = @"albumName",
  AVMetadataQuickTimeMetadataKeyContentIdentifier = @"com.apple.quicktime.content.identifier";
AVMetadataFormat const AVMetadataFormatID3Metadata = @"org.id3", AVMetadataFormatiTunesMetadata = @"com.apple.itunes", AVMetadataFormatQuickTimeUserData = @"com.apple.quicktime.udta";
@implementation AVMetadataItem
+ (NSArray *)metadataItemsFromArray:(NSArray<AVMetadataItem *> *)items withKey:(id)key keySpace:(AVMetadataKeySpace)space {
  NSMutableArray *found = [NSMutableArray new];
  for (AVMetadataItem *i in items) {
    id k = [space isEqual:AVMetadataKeySpaceCommon] ? i.commonKey : (id)i.key;
    if ((!key || [k isEqual:key]) && (!space || [space isEqual:AVMetadataKeySpaceCommon] || [i.keySpace isEqual:space])) [found addObject:i];
  }
  return found;
}
+ (NSArray *)metadataItemsFromArray:(NSArray<AVMetadataItem *> *)items filteredByIdentifier:(AVMetadataIdentifier)identifier {
  NSMutableArray *found = [NSMutableArray new];
  for (AVMetadataItem *i in items) if ([i.identifier isEqual:identifier]) [found addObject:i];
  return found;
}
- (NSString *)stringValue { return [(id)_value isKindOfClass:[NSString class]] ? (id)_value : [(id)_value isKindOfClass:[NSNumber class]] ? [(id)_value stringValue] : _stringValue; }
- (id)fill:(AVMetadataItem *)i {
  i->_identifier = [_identifier copy]; i->_commonKey = [_commonKey copy]; i->_keySpace = [_keySpace copy]; i->_stringValue = [_stringValue copy]; i->_dataType = [_dataType copy];
  i->_extendedLanguageTag = [_extendedLanguageTag copy]; i->_key = [(id)_key copy]; i->_value = [(id)_value copy];
  return i;
}
- (id)copyWithZone:(NSZone *)z { return [self fill:[AVMetadataItem new]]; }
- (id)mutableCopyWithZone:(NSZone *)z { return [self fill:[AVMutableMetadataItem new]]; }
@end
@implementation AVMutableMetadataItem
@dynamic identifier, dataType, extendedLanguageTag, key, value, keySpace;
+ (instancetype)metadataItem { return [self new]; }
- (void)setIdentifier:(AVMetadataIdentifier)v { _identifier = [v copy]; }
- (void)setDataType:(NSString *)v { _dataType = [v copy]; }
- (void)setExtendedLanguageTag:(NSString *)v { _extendedLanguageTag = [v copy]; }
- (void)setKey:(id<NSObject, NSCopying>)v { _key = [(id)v copy]; }
- (void)setValue:(id<NSObject, NSCopying>)v { _value = [(id)v copy]; }
- (void)setKeySpace:(AVMetadataKeySpace)v { _keySpace = [v copy]; }
@end
@implementation AVAssetImageGenerator
+ (instancetype)assetImageGeneratorWithAsset:(AVAsset *)a { return [[self alloc] initWithAsset:a]; }
- (instancetype)initWithAsset:(AVAsset *)a {
  if ((self = [super init])) _asset = a, _requestedTimeToleranceBefore = _requestedTimeToleranceAfter = kCMTimePositiveInfinity;
  return self;
}
- (CGImageRef)copyCGImageAtTime:(CMTime)t actualTime:(CMTime *)actual error:(NSError **)e { return fail(e, @"Video can't be decoded"), NULL; }
- (void)generateCGImagesAsynchronouslyForTimes:(NSArray *)times completionHandler:(AVAssetImageGeneratorCompletionHandler)handler {
  later(^{ for (NSValue *t in times) handler(t.CMTimeValue, NULL, kCMTimeInvalid, AVAssetImageGeneratorFailed, failure(@"Video can't be decoded")); });
}
- (void)cancelAllCGImageGeneration {}
@end

// MARK: Compositions
@implementation AVCompositionTrackSegment {
@package
  NSURL *_sourceURL;
  CMPersistentTrackID _sourceTrackID;
}
@synthesize sourceURL = _sourceURL, sourceTrackID = _sourceTrackID;
@end
@implementation AVCompositionTrack {
@package
  NSMutableArray *_parts;
}
@dynamic segments;
- (NSArray *)segments { return [_parts copy] ?: @[]; }
- (CMTimeRange)timeRange {
  AVCompositionTrackSegment *last = _parts.lastObject;
  return last ? CMTimeRangeMake(kCMTimeZero, CMTimeRangeGetEnd(last->_timeMapping.target)) : kCMTimeRangeZero;
}
@end
@implementation AVMutableCompositionTrack
@synthesize preferredTransform = _transform, preferredVolume = _volume;
/// Segments are kept in the order they come; a later one that overlaps doesn't push the others aside.
- (BOOL)insertTimeRange:(CMTimeRange)r ofTrack:(AVAssetTrack *)track atTime:(CMTime)at error:(NSError **)e {
  if (!track) return fail(e, @"There is no track to insert");
  AVCompositionTrackSegment *s = [AVCompositionTrackSegment new];
  if (CMTIME_IS_INVALID(at)) at = CMTimeRangeGetEnd(self.timeRange);
  s->_timeMapping = (CMTimeMapping){r, CMTimeRangeMake(at, r.duration)};
  s->_sourceTrackID = track.trackID;
  AVAsset *asset = track.asset;
  s->_sourceURL = [asset isKindOfClass:AVURLAsset.class] ? ((AVURLAsset *)asset).URL : nil;
  if (!_parts) _parts = [NSMutableArray new];
  [_parts addObject:s];
  return YES;
}
- (void)scaleTimeRange:(CMTimeRange)r toDuration:(CMTime)d {
  for (AVCompositionTrackSegment *s in _parts) if (CMTimeRangeEqual(s->_timeMapping.target, r)) s->_timeMapping.target.duration = d;
}
- (void)removeTimeRange:(CMTimeRange)r {
  NSMutableArray *kept = [NSMutableArray new];
  for (AVCompositionTrackSegment *s in _parts) if (!CMTimeRangeContainsTime(r, s->_timeMapping.target.start)) [kept addObject:s];
  _parts = kept;
}
@end
@implementation AVComposition {
@package
  NSMutableArray *_list;
}
- (NSArray *)tracks { return [_list copy] ?: @[]; }
- (CMTime)duration {
  CMTime end = kCMTimeZero;
  for (AVAssetTrack *t in _list) if (CMTimeCompare(CMTimeRangeGetEnd(t.timeRange), end) > 0) end = CMTimeRangeGetEnd(t.timeRange);
  return end;
}
- (id)mutableCopyWithZone:(NSZone *)z {
  AVMutableComposition *c = [AVMutableComposition new];
  c->_list = [_list mutableCopy];
  c.naturalSize = self.naturalSize;
  return c;
}
@end
@implementation AVMutableComposition
@synthesize naturalSize = _size;
+ (instancetype)composition { return [self new]; }
- (id)copyWithZone:(NSZone *)z { return [self mutableCopyWithZone:z]; }
- (AVMutableCompositionTrack *)addMutableTrackWithMediaType:(AVMediaType)type preferredTrackID:(CMPersistentTrackID)wanted {
  AVMutableCompositionTrack *t = [AVMutableCompositionTrack new];
  CMPersistentTrackID next = 1;
  for (AVAssetTrack *o in _list) next = MAX(next, o.trackID + 1);
  t->_mediaType = type, t->_trackID = wanted && ![self trackWithTrackID:wanted] ? wanted : next;
  t.preferredTransform = CGAffineTransformIdentity, t.preferredVolume = 1;
  if (!_list) _list = [NSMutableArray new];
  [_list addObject:t];
  return t;
}
- (void)removeTrack:(AVCompositionTrack *)t { [_list removeObject:t]; }
- (BOOL)insertTimeRange:(CMTimeRange)r ofAsset:(AVAsset *)a atTime:(CMTime)at error:(NSError **)e {
  if (!a.tracks.count) return fail(e, @"The file has no tracks that can be read");
  for (AVAssetTrack *t in a.tracks) {
    AVMutableCompositionTrack *mine = (id)[self tracksWithMediaType:t.mediaType].firstObject ?: [self addMutableTrackWithMediaType:t.mediaType preferredTrackID:kCMPersistentTrackID_Invalid];
    if (![mine insertTimeRange:r ofTrack:t atTime:at error:e]) return NO;
  }
  return YES;
}
@end
@implementation AVVideoCompositionLayerInstruction
SAME
@end
@implementation AVMutableVideoCompositionLayerInstruction
@synthesize trackID = _track;
+ (instancetype)videoCompositionLayerInstruction { return [self new]; }
+ (instancetype)videoCompositionLayerInstructionWithAssetTrack:(AVAssetTrack *)t {
  AVMutableVideoCompositionLayerInstruction *i = [self new];
  i.trackID = t.trackID;
  return i;
}
- (void)setTransform:(CGAffineTransform)t atTime:(CMTime)time {}
- (void)setOpacity:(float)o atTime:(CMTime)time {}
- (void)setCropRectangle:(CGRect)r atTime:(CMTime)time {}
@end
@implementation AVVideoCompositionInstruction
SAME
@end
@implementation AVMutableVideoCompositionInstruction
@synthesize timeRange = _range, layerInstructions = _layers;
+ (instancetype)videoCompositionInstruction { return [self new]; }
@end
@implementation AVVideoCompositionCoreAnimationTool
+ (instancetype)videoCompositionCoreAnimationToolWithPostProcessingAsVideoLayer:(CALayer *)v inLayer:(CALayer *)a { return [self new]; }
@end
@implementation AVAsynchronousCIImageFilteringRequest
- (void)finishWithImage:(CIImage *)i context:(id)c {}
- (void)finishWithError:(NSError *)e {}
@end
@implementation AVVideoComposition
+ (instancetype)videoCompositionWithAsset:(AVAsset *)a applyingCIFiltersWithHandler:(void (^)(AVAsynchronousCIImageFilteringRequest *))h { return [self new]; }
- (id)mutableCopyWithZone:(NSZone *)z {
  AVMutableVideoComposition *c = [AVMutableVideoComposition new];
  c.frameDuration = self.frameDuration, c.renderSize = self.renderSize, c.renderScale = self.renderScale, c.instructions = self.instructions, c.animationTool = self.animationTool;
  c.colorPrimaries = self.colorPrimaries, c.colorTransferFunction = self.colorTransferFunction, c.colorYCbCrMatrix = self.colorYCbCrMatrix;
  return c;
}
- (id)copyWithZone:(NSZone *)z { return self; }
@end
@implementation AVMutableVideoComposition
@synthesize frameDuration = _frame, renderSize = _size, renderScale = _scale, instructions = _list, animationTool = _tool, colorPrimaries = _primaries, colorTransferFunction = _transfer, colorYCbCrMatrix = _matrix;
- (instancetype)init {
  if ((self = [super init])) _scale = 1;
  return self;
}
+ (instancetype)videoComposition { return [self new]; }
- (id)copyWithZone:(NSZone *)z { return [self mutableCopyWithZone:z]; }
@end
@interface AVAudioMixInputParameters () { @protected CMPersistentTrackID _trackID; AVAudioTimePitchAlgorithm _audioTimePitchAlgorithm; NSArray<NSArray *> *_ramps; }
@end
@implementation AVAudioMixInputParameters
@synthesize trackID = _trackID, audioTimePitchAlgorithm = _audioTimePitchAlgorithm;
- (id)fill:(AVAudioMixInputParameters *)p { p->_trackID = _trackID, p->_audioTimePitchAlgorithm = [_audioTimePitchAlgorithm copy], p->_ramps = _ramps; return p; }
- (id)copyWithZone:(NSZone *)z { return [self fill:[AVAudioMixInputParameters new]]; }
- (id)mutableCopyWithZone:(NSZone *)z { return [self fill:[AVMutableAudioMixInputParameters new]]; }
/// The last ramp that begins at or before the time. Before all of them the volume is 1.
- (BOOL)getVolumeRampForTime:(CMTime)t startVolume:(float *)a endVolume:(float *)b timeRange:(CMTimeRange *)range {
  NSArray *found = nil;
  for (NSArray *r in _ramps) if (CMTimeCompare([r[2] CMTimeRangeValue].start, t) <= 0 && (!found || CMTimeCompare([r[2] CMTimeRangeValue].start, [found[2] CMTimeRangeValue].start) >= 0)) found = r;
  if (!found) return NO;
  if (a) *a = [found[0] floatValue];
  if (b) *b = [found[1] floatValue];
  if (range) *range = [found[2] CMTimeRangeValue];
  return YES;
}
@end
@implementation AVMutableAudioMixInputParameters
@dynamic trackID, audioTimePitchAlgorithm;
+ (instancetype)audioMixInputParameters { return [self new]; }
+ (instancetype)audioMixInputParametersWithTrack:(AVAssetTrack *)t { AVMutableAudioMixInputParameters *p = [self new]; p.trackID = t.trackID; return p; }
- (void)setTrackID:(CMPersistentTrackID)i { _trackID = i; }
- (void)setAudioTimePitchAlgorithm:(AVAudioTimePitchAlgorithm)a { _audioTimePitchAlgorithm = [a copy]; }
- (void)setVolume:(float)v atTime:(CMTime)t { [self setVolumeRampFromStartVolume:v toEndVolume:v timeRange:CMTimeRangeMake(t, kCMTimeZero)]; }
- (void)setVolumeRampFromStartVolume:(float)a toEndVolume:(float)b timeRange:(CMTimeRange)r { _ramps = [_ramps ?: @[] arrayByAddingObject:@[@(a), @(b), [NSValue valueWithCMTimeRange:r]]]; }
@end
@interface AVAudioMix () { @protected NSArray *_inputParameters; }
@end
@implementation AVAudioMix
- (NSArray *)inputParameters { return _inputParameters ?: @[]; }
- (id)copyWithZone:(NSZone *)z { AVAudioMix *m = [AVAudioMix new]; m->_inputParameters = _inputParameters; return m; }
- (id)mutableCopyWithZone:(NSZone *)z { AVMutableAudioMix *m = [AVMutableAudioMix new]; m.inputParameters = _inputParameters; return m; }
@end
@implementation AVMutableAudioMix
@dynamic inputParameters;
+ (instancetype)audioMix { return [self new]; }
- (void)setInputParameters:(NSArray *)p { _inputParameters = [[NSArray alloc] initWithArray:p ?: @[] copyItems:YES]; }
@end

// MARK: Reading, writing, exporting
@implementation AVAssetReaderOutput {
@package
  AVMediaType _mediaType;
}
@synthesize mediaType = _mediaType;
- (CMSampleBufferRef)copyNextSampleBuffer { return NULL; }
- (void)resetForReadingTimeRanges:(NSArray *)r {}
@end
@implementation AVAssetReaderTrackOutput
+ (instancetype)assetReaderTrackOutputWithTrack:(AVAssetTrack *)t outputSettings:(NSDictionary *)s { return [[self alloc] initWithTrack:t outputSettings:s]; }
- (instancetype)initWithTrack:(AVAssetTrack *)t outputSettings:(NSDictionary *)s {
  if ((self = [super init])) _track = t, _mediaType = t.mediaType;
  return self;
}
@end
@implementation AVAssetReaderAudioMixOutput
+ (instancetype)assetReaderAudioMixOutputWithAudioTracks:(NSArray *)t audioSettings:(NSDictionary *)s { return [[self alloc] initWithAudioTracks:t audioSettings:s]; }
- (instancetype)initWithAudioTracks:(NSArray *)t audioSettings:(NSDictionary *)s {
  if ((self = [super init])) _audioTracks = [t copy], _mediaType = AVMediaTypeAudio;
  return self;
}
@end
@implementation AVAssetReaderVideoCompositionOutput
+ (instancetype)assetReaderVideoCompositionOutputWithVideoTracks:(NSArray *)t videoSettings:(NSDictionary *)s { return [[self alloc] initWithVideoTracks:t videoSettings:s]; }
- (instancetype)initWithVideoTracks:(NSArray *)t videoSettings:(NSDictionary *)s {
  if ((self = [super init])) _videoTracks = [t copy], _mediaType = AVMediaTypeVideo;
  return self;
}
@end
@implementation AVAssetReader {
  NSMutableArray *_list;
}
+ (instancetype)assetReaderWithAsset:(AVAsset *)a error:(NSError **)e { return [[self alloc] initWithAsset:a error:e]; }
- (instancetype)initWithAsset:(AVAsset *)a error:(NSError **)e {
  if ((self = [super init])) _asset = a, _list = [NSMutableArray new], _timeRange = CMTimeRangeMake(kCMTimeZero, kCMTimePositiveInfinity);
  return self;
}
- (NSArray *)outputs { return [_list copy]; }
- (BOOL)canAddOutput:(AVAssetReaderOutput *)o { return o != nil; }
- (void)addOutput:(AVAssetReaderOutput *)o { [_list addObject:o]; }
- (BOOL)startReading {
  _error = failure(@"Media can't be decoded"), _status = AVAssetReaderStatusFailed;
  return NO;
}
- (void)cancelReading { if (_status == AVAssetReaderStatusUnknown) _status = AVAssetReaderStatusCancelled; }
@end
@implementation AVAssetWriterInput
+ (instancetype)assetWriterInputWithMediaType:(AVMediaType)t outputSettings:(NSDictionary *)s { return [[self alloc] initWithMediaType:t outputSettings:s]; }
- (instancetype)initWithMediaType:(AVMediaType)t outputSettings:(NSDictionary *)s sourceFormatHint:(CMFormatDescriptionRef)h {
  if ((self = [super init])) _mediaType = t, _outputSettings = [s copy], _transform = CGAffineTransformIdentity;
  return self;
}
- (instancetype)initWithMediaType:(AVMediaType)t outputSettings:(NSDictionary *)s { return [self initWithMediaType:t outputSettings:s sourceFormatHint:NULL]; }
- (void)requestMediaDataWhenReadyOnQueue:(dispatch_queue_t)q usingBlock:(void (^)(void))b {}
- (BOOL)appendSampleBuffer:(CMSampleBufferRef)b { return NO; }
- (void)markAsFinished {}
@end
@implementation AVAssetWriterInputPixelBufferAdaptor
+ (instancetype)assetWriterInputPixelBufferAdaptorWithAssetWriterInput:(AVAssetWriterInput *)i sourcePixelBufferAttributes:(NSDictionary *)a { return [[self alloc] initWithAssetWriterInput:i sourcePixelBufferAttributes:a]; }
- (instancetype)initWithAssetWriterInput:(AVAssetWriterInput *)i sourcePixelBufferAttributes:(NSDictionary *)a {
  if ((self = [super init])) _assetWriterInput = i, _sourcePixelBufferAttributes = [a copy];
  return self;
}
- (BOOL)appendPixelBuffer:(CVPixelBufferRef)b withPresentationTime:(CMTime)t { return NO; }
@end
@implementation AVAssetWriter {
  NSMutableArray *_list;
}
+ (instancetype)assetWriterWithURL:(NSURL *)u fileType:(AVFileType)t error:(NSError **)e { return [[self alloc] initWithURL:u fileType:t error:e]; }
- (instancetype)initWithURL:(NSURL *)u fileType:(AVFileType)t error:(NSError **)e {
  if ((self = [super init])) _outputURL = [u copy], _outputFileType = [t copy], _list = [NSMutableArray new], _metadata = @[];
  return self;
}
- (NSArray *)inputs { return [_list copy]; }
- (BOOL)canApplyOutputSettings:(NSDictionary *)s forMediaType:(AVMediaType)t { return YES; }
- (BOOL)canAddInput:(AVAssetWriterInput *)i { return i != nil; }
- (void)addInput:(AVAssetWriterInput *)i { [_list addObject:i]; }
- (BOOL)startWriting {
  _error = failure(@"Media can't be encoded"), _status = AVAssetWriterStatusFailed;
  return NO;
}
- (void)startSessionAtSourceTime:(CMTime)t {}
- (void)endSessionAtSourceTime:(CMTime)t {}
- (void)cancelWriting { if (_status == AVAssetWriterStatusUnknown) _status = AVAssetWriterStatusCancelled; }
- (void)finishWritingWithCompletionHandler:(void (^)(void))h { later(h); }
@end
@implementation AVAssetExportSession
+ (instancetype)exportSessionWithAsset:(AVAsset *)a presetName:(NSString *)n { return [[self alloc] initWithAsset:a presetName:n]; }
- (instancetype)initWithAsset:(AVAsset *)a presetName:(NSString *)n {
  if ((self = [super init])) _asset = a, _presetName = [n copy], _timeRange = CMTimeRangeMake(kCMTimeZero, kCMTimePositiveInfinity);
  return self;
}
- (void)exportAsynchronouslyWithCompletionHandler:(void (^)(void))h {
  _error = failure(@"Media can't be encoded"), _status = AVAssetExportSessionStatusFailed;
  later(h);
}
- (void)cancelExport {}
@end

// MARK: Playing
@implementation AVPlayerItemOutput
- (CMTime)itemTimeForHostTime:(CFTimeInterval)t { return kCMTimeInvalid; }
@end
@implementation AVPlayerItemVideoOutput
- (instancetype)initWithPixelBufferAttributes:(NSDictionary *)a { return [super init]; }
- (instancetype)initWithOutputSettings:(NSDictionary *)s { return [super init]; }
- (BOOL)hasNewPixelBufferForItemTime:(CMTime)t { return NO; }
- (CVPixelBufferRef)copyPixelBufferForItemTime:(CMTime)t itemTimeForDisplay:(CMTime *)out { return NULL; }
- (void)setDelegate:(id<AVPlayerItemOutputPullDelegate>)d queue:(dispatch_queue_t)q { _delegate = d; }
- (void)requestNotificationOfMediaDataChangeWithAdvanceInterval:(NSTimeInterval)i {}
@end
@implementation AVPlayerItem {
  NSMutableArray *_list;
}
+ (instancetype)playerItemWithURL:(NSURL *)u { return [[self alloc] initWithURL:u]; }
+ (instancetype)playerItemWithAsset:(AVAsset *)a { return [[self alloc] initWithAsset:a]; }
- (instancetype)initWithURL:(NSURL *)u { return [self initWithAsset:[AVURLAsset URLAssetWithURL:u options:nil]]; }
- (instancetype)initWithAsset:(AVAsset *)a {
  if ((self = [super init])) _asset = a, _list = [NSMutableArray new], _forwardPlaybackEndTime = _reversePlaybackEndTime = kCMTimeInvalid, _audioTimePitchAlgorithm = AVAudioTimePitchAlgorithmTimeDomain;
  return self;
}
- (CMTime)duration { return kCMTimeIndefinite; }
- (NSArray *)loadedTimeRanges { return @[]; }
- (NSArray *)seekableTimeRanges { return @[]; }
- (BOOL)isPlaybackBufferEmpty { return YES; }
- (NSArray *)outputs { return [_list copy]; }
- (CMTime)currentTime { return kCMTimeZero; }
- (void)addOutput:(AVPlayerItemOutput *)o { if (o) [_list addObject:o]; }
- (void)removeOutput:(AVPlayerItemOutput *)o { [_list removeObject:o]; }
- (void)seekToTime:(CMTime)t completionHandler:(void (^)(BOOL))h { if (h) dispatch_async(dispatch_get_main_queue(), ^{ h(NO); }); }
- (void)seekToTime:(CMTime)t toleranceBefore:(CMTime)b toleranceAfter:(CMTime)a completionHandler:(void (^)(BOOL))h { [self seekToTime:t completionHandler:h]; }
- (void)seekToTime:(CMTime)t toleranceBefore:(CMTime)b toleranceAfter:(CMTime)a {}
- (void)cancelPendingSeeks {}
@end
@implementation AVPlayer
static void Keep(CMClockRef *at, CMClockRef c) { if (c) CFRetain(c); if (*at) CFRelease(*at); *at = c; }
- (void)setSourceClock:(CMClockRef)c { Keep(&_sourceClock, c); }
- (void)setMasterClock:(CMClockRef)c { Keep(&_masterClock, c); }
- (void)dealloc { Keep(&_sourceClock, NULL); Keep(&_masterClock, NULL); }
- (void)setRate:(float)r time:(CMTime)t atHostTime:(CMTime)h { self.rate = r; }
+ (instancetype)playerWithURL:(NSURL *)u { return [[self alloc] initWithURL:u]; }
+ (instancetype)playerWithPlayerItem:(AVPlayerItem *)i { return [[self alloc] initWithPlayerItem:i]; }
- (instancetype)init { return [self initWithPlayerItem:nil]; }
- (instancetype)initWithURL:(NSURL *)u { return [self initWithPlayerItem:[AVPlayerItem playerItemWithURL:u]]; }
- (instancetype)initWithPlayerItem:(AVPlayerItem *)i {
  if ((self = [super init])) _currentItem = i, _volume = 1, _actionAtItemEnd = AVPlayerActionAtItemEndPause, _automaticallyWaitsToMinimizeStalling = _allowsExternalPlayback = _preventsDisplaySleepDuringVideoPlayback = YES;
  return self;
}
+ (NSSet *)keyPathsForValuesAffectingTimeControlStatus { return [NSSet setWithObject:@"rate"]; }
- (AVPlayerTimeControlStatus)timeControlStatus { return _rate ? AVPlayerTimeControlStatusWaitingToPlayAtSpecifiedRate : AVPlayerTimeControlStatusPaused; }
- (void)play { self.rate = 1; }
- (void)pause { self.rate = 0; }
- (void)playImmediatelyAtRate:(float)r { self.rate = r; }
- (void)replaceCurrentItemWithPlayerItem:(AVPlayerItem *)i {
  [self willChangeValueForKey:@"currentItem"];
  _currentItem = i;
  [self didChangeValueForKey:@"currentItem"];
}
- (CMTime)currentTime { return kCMTimeZero; }
- (void)seekToTime:(CMTime)t {}
- (void)seekToTime:(CMTime)t completionHandler:(void (^)(BOOL))h { if (h) dispatch_async(dispatch_get_main_queue(), ^{ h(NO); }); }
- (void)seekToTime:(CMTime)t toleranceBefore:(CMTime)b toleranceAfter:(CMTime)a {}
- (void)seekToTime:(CMTime)t toleranceBefore:(CMTime)b toleranceAfter:(CMTime)a completionHandler:(void (^)(BOOL))h { [self seekToTime:t completionHandler:h]; }
- (id)addPeriodicTimeObserverForInterval:(CMTime)i queue:(dispatch_queue_t)q usingBlock:(void (^)(CMTime))b { return [b copy]; }
- (id)addBoundaryTimeObserverForTimes:(NSArray *)t queue:(dispatch_queue_t)q usingBlock:(void (^)(void))b { return [b copy]; }
- (void)removeTimeObserver:(id)o {}
@end
@implementation AVQueuePlayer { NSMutableArray<AVPlayerItem *> *_queue; }
+ (instancetype)queuePlayerWithItems:(NSArray *)i { return [[self alloc] initWithItems:i]; }
- (instancetype)initWithPlayerItem:(AVPlayerItem *)i {
  if ((self = [super initWithPlayerItem:i])) _queue = [NSMutableArray arrayWithObjects:i, nil];
  return self;
}
- (instancetype)initWithItems:(NSArray *)i {
  if ((self = [self initWithPlayerItem:i.firstObject])) _queue = [i mutableCopy];
  return self;
}
- (NSArray *)items { return [_queue copy]; }
- (void)replaceCurrentItemWithPlayerItem:(AVPlayerItem *)i {
  if (_queue.count) [_queue removeObjectAtIndex:0];
  if (i) [_queue insertObject:i atIndex:0];
  [super replaceCurrentItemWithPlayerItem:i];
}
- (void)first { if (self.currentItem != _queue.firstObject) [super replaceCurrentItemWithPlayerItem:_queue.firstObject]; }
- (void)advanceToNextItem { if (_queue.count) [_queue removeObjectAtIndex:0]; [self first]; }
- (BOOL)canInsertItem:(AVPlayerItem *)i afterItem:(AVPlayerItem *)a { return ![_queue containsObject:i] && (!a || [_queue containsObject:a]); }
- (void)insertItem:(AVPlayerItem *)i afterItem:(AVPlayerItem *)a {
  if (![self canInsertItem:i afterItem:a]) return;
  [_queue insertObject:i atIndex:a ? [_queue indexOfObject:a] + 1 : _queue.count];
  [self first];
}
- (void)removeItem:(AVPlayerItem *)i { [_queue removeObject:i]; [self first]; }
- (void)removeAllItems { [_queue removeAllObjects]; [self first]; }
@end
@implementation AVPlayerLooper
+ (instancetype)playerLooperWithPlayer:(AVQueuePlayer *)p templateItem:(AVPlayerItem *)i { return [[self alloc] initWithPlayer:p templateItem:i timeRange:kCMTimeRangeInvalid]; }
- (instancetype)initWithPlayer:(AVQueuePlayer *)p templateItem:(AVPlayerItem *)i timeRange:(CMTimeRange)r {
  if ((self = [super init])) {
    _loopingPlayerItems = @[i];
    if (!p.currentItem) [p insertItem:i afterItem:nil];
  }
  return self;
}
- (void)disableLooping {}
@end
@implementation AVPlayerLayer
@synthesize videoGravity = _gravity;
+ (instancetype)playerLayerWithPlayer:(AVPlayer *)p {
  AVPlayerLayer *l = [self layer];
  l.player = p;
  return l;
}
- (AVLayerVideoGravity)videoGravity { return _gravity ?: AVLayerVideoGravityResizeAspect; }
- (void)setVideoGravity:(AVLayerVideoGravity)g { _gravity = [g copy]; }
- (CGRect)videoRect { return CGRectZero; }
@end

// MARK: Sound
@implementation AVAudioSessionDataSourceDescription
@end
@implementation AVAudioSessionPortDescription
- (instancetype)initWithType:(AVAudioSessionPort)t name:(NSString *)n { if (self = [super init]) _portType = t, _portName = n, _UID = n; return self; }
- (BOOL)setPreferredDataSource:(AVAudioSessionDataSourceDescription *)d error:(NSError **)e { return YES; }
@end
@implementation AVAudioSessionRouteDescription
- (instancetype)initWithOutput:(AVAudioSessionPortDescription *)o { if (self = [super init]) _outputs = @[o], _inputs = @[]; return self; }
@end
// SIM_MICROPHONE names what the microphone hears, or says "allow" for silence, as for Swift apps. Without it apps may not listen.
static BOOL hears(void) { const char *m = getenv("SIM_MICROPHONE"); return m && *m && strcmp(m, "deny"); }
@implementation AVAudioSession { BOOL _toSpeaker; }
- (BOOL)setAllowHapticsAndSystemSoundsDuringRecording:(BOOL)a error:(NSError **)e { _allowHapticsAndSystemSoundsDuringRecording = a; return YES; }
+ (AVAudioSession *)sharedInstance {
  static AVAudioSession *s;
  static dispatch_once_t once;
  dispatch_once(&once, ^{ s = [AVAudioSession new]; s->_category = AVAudioSessionCategorySoloAmbient, s->_mode = AVAudioSessionModeDefault, s->_outputVolume = 1, s->_sampleRate = 48000; });
  return s;
}
- (BOOL)setCategory:(AVAudioSessionCategory)c mode:(AVAudioSessionMode)m options:(AVAudioSessionCategoryOptions)o error:(NSError **)e { return _category = [c copy], _mode = [m copy], _categoryOptions = o, YES; }
- (BOOL)setCategory:(AVAudioSessionCategory)c withOptions:(AVAudioSessionCategoryOptions)o error:(NSError **)e { return [self setCategory:c mode:_mode options:o error:e]; }
- (BOOL)setCategory:(AVAudioSessionCategory)c error:(NSError **)e { return [self setCategory:c mode:_mode options:0 error:e]; }
- (BOOL)setMode:(AVAudioSessionMode)m error:(NSError **)e { return _mode = [m copy], YES; }
- (BOOL)setActive:(BOOL)a error:(NSError **)e { return YES; }
- (BOOL)setActive:(BOOL)a withOptions:(AVAudioSessionSetActiveOptions)o error:(NSError **)e { return YES; }
- (AVAudioSessionRecordPermission)recordPermission { return hears() ? AVAudioSessionRecordPermissionGranted : AVAudioSessionRecordPermissionDenied; }
- (void)requestRecordPermission:(void (^)(BOOL))r { later(^{ r(hears()); }); }
- (AVAudioSessionRouteDescription *)currentRoute {
  BOOL ear = !_toSpeaker && [_category isEqual:AVAudioSessionCategoryPlayAndRecord] && !(_categoryOptions & AVAudioSessionCategoryOptionDefaultToSpeaker);
  return [[AVAudioSessionRouteDescription alloc] initWithOutput:[[AVAudioSessionPortDescription alloc] initWithType:ear ? AVAudioSessionPortBuiltInReceiver : AVAudioSessionPortBuiltInSpeaker name:ear ? @"Receiver" : @"Speaker"]];
}
- (NSArray *)availableInputs { return @[]; }
- (AVAudioSessionPortDescription *)preferredInput { return nil; }
- (NSTimeInterval)IOBufferDuration { return _preferredIOBufferDuration ?: 0.01; }
- (NSInteger)outputNumberOfChannels { return 2; }
- (BOOL)overrideOutputAudioPort:(AVAudioSessionPortOverride)o error:(NSError **)e { return _toSpeaker = o == AVAudioSessionPortOverrideSpeaker, YES; }
- (BOOL)setPreferredInput:(AVAudioSessionPortDescription *)i error:(NSError **)e { return YES; }
// One microphone and one speaker without a choice of sources, and a gain that can't be set
- (NSArray *)inputDataSources { return nil; }
- (NSArray *)outputDataSources { return nil; }
- (AVAudioSessionDataSourceDescription *)inputDataSource { return nil; }
- (AVAudioSessionDataSourceDescription *)outputDataSource { return nil; }
- (BOOL)setOutputDataSource:(AVAudioSessionDataSourceDescription *)d error:(NSError **)e { return YES; }
- (float)inputGain { return 1; }
- (BOOL)isInputGainSettable { return NO; }
- (BOOL)setInputGain:(float)gain error:(NSError **)e {
  if (e) *e = [NSError errorWithDomain:NSOSStatusErrorDomain code:-50 userInfo:nil];
  return NO;
}
- (BOOL)setInputDataSource:(AVAudioSessionDataSourceDescription *)d error:(NSError **)e { return YES; }
- (BOOL)setPreferredSampleRate:(double)r error:(NSError **)e { return _preferredSampleRate = r, YES; }
- (BOOL)setPreferredIOBufferDuration:(NSTimeInterval)d error:(NSError **)e { return _preferredIOBufferDuration = d, YES; }
@end

// MARK: Speech
const float AVSpeechUtteranceMinimumSpeechRate = 0, AVSpeechUtteranceMaximumSpeechRate = 1, AVSpeechUtteranceDefaultSpeechRate = 0.5;
@implementation AVSpeechSynthesisVoice
- (instancetype)initWithLanguage:(NSString *)l { if (self = [super init]) _language = l, _identifier = [@"tapsim.voice." stringByAppendingString:l], _name = l; return self; }
+ (NSArray *)speechVoices {
  static NSArray *all; static dispatch_once_t once;
  dispatch_once(&once, ^{ NSMutableArray *a = [NSMutableArray new]; for (NSString *l in @[@"en-US", @"en-GB", @"de-DE", @"es-ES", @"fr-FR", @"it-IT", @"ja-JP", @"ko-KR", @"pt-BR", @"ru-RU", @"zh-CN"]) [a addObject:[[self alloc] initWithLanguage:l]]; all = a; });
  return all;
}
+ (NSString *)currentLanguageCode { return @"en-US"; }
+ (AVSpeechSynthesisVoice *)voiceWithLanguage:(NSString *)l {
  l = l ?: self.currentLanguageCode;
  for (AVSpeechSynthesisVoice *v in self.speechVoices) if ([v.language isEqual:l] || [v.language hasPrefix:[l stringByAppendingString:@"-"]]) return v;
  return nil;
}
@end
@implementation AVSpeechUtterance
+ (instancetype)speechUtteranceWithString:(NSString *)s { return [[self alloc] initWithString:s]; }
- (instancetype)initWithString:(NSString *)s { if (self = [super init]) _speechString = [s copy], _rate = AVSpeechUtteranceDefaultSpeechRate, _pitchMultiplier = _volume = 1; return self; }
@end
@implementation AVSpeechSynthesizer { NSMutableArray<AVSpeechUtterance *> *_queue; NSUInteger _turn; }
- (instancetype)init { if (self = [super init]) _queue = [NSMutableArray new]; return self; }
- (BOOL)isSpeaking { return _queue.count > 0; }
- (void)speakUtterance:(AVSpeechUtterance *)u { [_queue addObject:u]; if (_queue.count == 1) [self next]; }
- (void)next {
  AVSpeechUtterance *u = _queue.firstObject;
  if (!u) return;
  NSUInteger turn = ++_turn;
  // 15 characters a second at the default rate
  double seconds = u.preUtteranceDelay + u.speechString.length / (15 * MAX(u.rate, 0.1) / AVSpeechUtteranceDefaultSpeechRate) + u.postUtteranceDelay;
  dispatch_async(dispatch_get_main_queue(), ^{ if (turn == self->_turn && [self.delegate respondsToSelector:@selector(speechSynthesizer:didStartSpeechUtterance:)]) [self.delegate speechSynthesizer:self didStartSpeechUtterance:u]; });
  dispatch_after(dispatch_time(DISPATCH_TIME_NOW, seconds * NSEC_PER_SEC), dispatch_get_main_queue(), ^{
    if (turn != self->_turn) return;
    [self->_queue removeObjectAtIndex:0];
    if ([self.delegate respondsToSelector:@selector(speechSynthesizer:didFinishSpeechUtterance:)]) [self.delegate speechSynthesizer:self didFinishSpeechUtterance:u];
    [self next];
  });
}
- (BOOL)stopSpeakingAtBoundary:(AVSpeechBoundary)b {
  if (!_queue.count) return NO;
  NSArray *all = [_queue copy];
  [_queue removeAllObjects]; _turn++;
  dispatch_async(dispatch_get_main_queue(), ^{ if ([self.delegate respondsToSelector:@selector(speechSynthesizer:didCancelSpeechUtterance:)]) for (AVSpeechUtterance *u in all) [self.delegate speechSynthesizer:self didCancelSpeechUtterance:u]; });
  return YES;
}
@end

// MARK: Camera
@implementation AVFrameRateRange
@end
@implementation AVCaptureDeviceFormat
- (NSArray *)videoSupportedFrameRateRanges { return @[]; }
- (NSArray *)supportedMaxPhotoDimensionsValues { return @[]; }
- (NSArray *)secondaryNativeResolutionZoomFactors { return @[]; }
- (BOOL)isVideoStabilizationModeSupported:(AVCaptureVideoStabilizationMode)m { return NO; }
@end
@implementation AVCaptureDevice
+ (void)showSystemUserInterface:(AVCaptureSystemUserInterface)i {}
static AVCaptureCenterStageControlMode stageMode;
static BOOL stageOn;
+ (AVCaptureCenterStageControlMode)centerStageControlMode { return stageMode; }
+ (void)setCenterStageControlMode:(AVCaptureCenterStageControlMode)m { stageMode = m; }
+ (BOOL)isCenterStageEnabled { return stageOn; }
+ (void)setCenterStageEnabled:(BOOL)e { stageOn = e; }
+ (NSArray *)devices { return @[]; }
+ (NSArray *)devicesWithMediaType:(AVMediaType)t { return @[]; }
+ (AVCaptureDevice *)defaultDeviceWithMediaType:(AVMediaType)t { return nil; }
+ (AVCaptureDevice *)defaultDeviceWithDeviceType:(AVCaptureDeviceType)d mediaType:(AVMediaType)t position:(AVCaptureDevicePosition)p { return nil; }
+ (AVAuthorizationStatus)authorizationStatusForMediaType:(AVMediaType)t { return [t isEqual:AVMediaTypeAudio] && hears() ? AVAuthorizationStatusAuthorized : AVAuthorizationStatusDenied; }
+ (void)requestAccessForMediaType:(AVMediaType)t completionHandler:(void (^)(BOOL))h { later(^{ h([self authorizationStatusForMediaType:t] == AVAuthorizationStatusAuthorized); }); }
- (NSArray *)constituentDevices { return @[]; }
- (NSArray *)virtualDeviceSwitchOverVideoZoomFactors { return @[]; }
- (NSArray *)formats { return @[]; }
- (BOOL)supportsAVCaptureSessionPreset:(AVCaptureSessionPreset)p { return NO; }
- (BOOL)lockForConfiguration:(NSError **)e { return fail(e, @"There is no camera"); }
- (void)unlockForConfiguration {}
- (BOOL)isFlashModeSupported:(AVCaptureFlashMode)m { return NO; }
- (BOOL)isTorchModeSupported:(AVCaptureTorchMode)m { return NO; }
- (BOOL)setTorchModeOnWithLevel:(float)l error:(NSError **)e { return fail(e, @"There is no camera"); }
- (BOOL)isFocusModeSupported:(AVCaptureFocusMode)m { return NO; }
- (BOOL)isExposureModeSupported:(AVCaptureExposureMode)m { return NO; }
- (BOOL)isWhiteBalanceModeSupported:(AVCaptureWhiteBalanceMode)m { return NO; }
- (void)setExposureTargetBias:(float)b completionHandler:(void (^)(CMTime))h { if (h) later(^{ h(kCMTimeZero); }); }
- (void)rampToVideoZoomFactor:(CGFloat)f withRate:(float)r {}
- (void)cancelVideoZoomRamp {}
@end
@implementation AVCaptureDeviceDiscoverySession
+ (instancetype)discoverySessionWithDeviceTypes:(NSArray *)d mediaType:(AVMediaType)t position:(AVCaptureDevicePosition)p { return [self new]; }
- (NSArray *)devices { return @[]; }
@end
@implementation AVCaptureInputPort
@end
@implementation AVCaptureInput
- (NSArray *)ports { return @[]; }
@end
@implementation AVCaptureDeviceInput
+ (instancetype)deviceInputWithDevice:(AVCaptureDevice *)d error:(NSError **)e { return [[self alloc] initWithDevice:d error:e]; }
- (instancetype)initWithDevice:(AVCaptureDevice *)d error:(NSError **)e { return fail(e, @"There is no camera"), nil; }
- (NSArray *)portsWithMediaType:(AVMediaType)t sourceDeviceType:(AVCaptureDeviceType)d sourceDevicePosition:(AVCaptureDevicePosition)p { return @[]; }
@end
@implementation AVCaptureConnection
@synthesize inputPorts = _inputPorts;
- (instancetype)initWithInputPorts:(NSArray *)p output:(AVCaptureOutput *)o {
  if ((self = [super init])) _inputPorts = [p copy], _output = o, _enabled = YES;
  return self;
}
- (instancetype)initWithInputPort:(AVCaptureInputPort *)p videoPreviewLayer:(AVCaptureVideoPreviewLayer *)l {
  if ((self = [super init])) _inputPorts = @[p], _videoPreviewLayer = l, _enabled = YES;
  return self;
}
- (NSArray *)inputPorts { return _inputPorts ?: @[]; }
- (BOOL)isVideoRotationAngleSupported:(CGFloat)a { return NO; }
@end
@implementation AVCaptureOutput
- (NSArray *)connections { return @[]; }
- (AVCaptureConnection *)connectionWithMediaType:(AVMediaType)t { return nil; }
@end
@implementation AVCaptureSession {
  NSMutableArray *_in, *_out, *_links;
}
- (instancetype)init {
  if ((self = [super init])) _in = [NSMutableArray new], _out = [NSMutableArray new], _links = [NSMutableArray new], _sessionPreset = AVCaptureSessionPresetHigh;
  return self;
}
- (BOOL)canSetSessionPreset:(AVCaptureSessionPreset)p { return YES; }
- (BOOL)isMultitaskingCameraAccessSupported { return NO; }
- (BOOL)isMultitaskingCameraAccessEnabled { return NO; }
- (void)setMultitaskingCameraAccessEnabled:(BOOL)on {}
- (NSArray *)inputs { return [_in copy]; }
- (NSArray *)outputs { return [_out copy]; }
- (BOOL)canAddInput:(AVCaptureInput *)i { return i != nil; }
- (void)addInput:(AVCaptureInput *)i { [_in addObject:i]; }
- (void)removeInput:(AVCaptureInput *)i { if (i) [_in removeObject:i]; }
- (BOOL)canAddOutput:(AVCaptureOutput *)o { return o != nil; }
- (void)addOutput:(AVCaptureOutput *)o { [_out addObject:o]; }
- (void)removeOutput:(AVCaptureOutput *)o { if (o) [_out removeObject:o]; }
- (void)addInputWithNoConnections:(AVCaptureInput *)i { [self addInput:i]; }
- (void)addOutputWithNoConnections:(AVCaptureOutput *)o { [self addOutput:o]; }
- (NSArray *)connections { return [_links copy]; }
- (BOOL)canAddConnection:(AVCaptureConnection *)c { return c != nil; }
- (void)addConnection:(AVCaptureConnection *)c { [_links addObject:c]; }
- (void)removeConnection:(AVCaptureConnection *)c { if (c) [_links removeObject:c]; }
- (void)beginConfiguration {}
- (void)commitConfiguration {}
- (void)setRunning:(BOOL)r {
  if (r == _running) return;
  [self willChangeValueForKey:@"running"];
  _running = r;
  [self didChangeValueForKey:@"running"];
  [NSNotificationCenter.defaultCenter postNotificationName:r ? AVCaptureSessionDidStartRunningNotification : AVCaptureSessionDidStopRunningNotification object:self];
}
- (void)startRunning { [self setRunning:YES]; }
- (void)stopRunning { [self setRunning:NO]; }
@end
@implementation AVCaptureMultiCamSession
+ (BOOL)isMultiCamSupported { return NO; }
@end
@implementation AVCaptureVideoDataOutput
@synthesize videoSettings = _settings;
- (NSDictionary *)videoSettings { return _settings ?: @{}; }
- (void)setVideoSettings:(NSDictionary *)s { _settings = [s copy]; }
- (NSArray *)availableVideoCVPixelFormatTypes { return @[@(kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange), @(kCVPixelFormatType_420YpCbCr8BiPlanarFullRange), @(kCVPixelFormatType_32BGRA)]; }
- (void)setSampleBufferDelegate:(id<AVCaptureVideoDataOutputSampleBufferDelegate>)d queue:(dispatch_queue_t)q { _sampleBufferDelegate = d; }
- (NSDictionary *)recommendedVideoSettingsForVideoCodecType:(AVVideoCodecType)c assetWriterOutputFileType:(AVFileType)t { return nil; }
- (NSDictionary *)recommendedVideoSettingsForAssetWriterWithOutputFileType:(AVFileType)t { return nil; }
@end
@implementation AVCaptureAudioDataOutput
- (void)setSampleBufferDelegate:(id<AVCaptureAudioDataOutputSampleBufferDelegate>)d queue:(dispatch_queue_t)q { _sampleBufferDelegate = d; }
- (NSDictionary *)recommendedAudioSettingsForAssetWriterWithOutputFileType:(AVFileType)t { return nil; }
@end
@implementation AVMetadataObject
@end
@implementation AVMetadataMachineReadableCodeObject
- (NSArray *)corners { return @[]; }
@end
@implementation AVCaptureMetadataOutput
@synthesize metadataObjectTypes = _types;
- (NSArray *)metadataObjectTypes { return _types ?: @[]; }
- (void)setMetadataObjectTypes:(NSArray *)t { _types = [t copy]; }
- (NSArray *)availableMetadataObjectTypes { return @[AVMetadataObjectTypeQRCode, AVMetadataObjectTypeEAN13Code, AVMetadataObjectTypeFace]; }
- (void)setMetadataObjectsDelegate:(id<AVCaptureMetadataOutputObjectsDelegate>)d queue:(dispatch_queue_t)q { _metadataObjectsDelegate = d; }
@end
@implementation AVCapturePhotoSettings
+ (instancetype)photoSettingsWithFormat:(NSDictionary *)f {
  static int64_t next;
  AVCapturePhotoSettings *s = [self new];
  s->_format = [f copy], s->_uniqueID = __sync_add_and_fetch(&next, 1), s->_photoQualityPrioritization = AVCapturePhotoQualityPrioritizationBalanced;
  return s;
}
+ (instancetype)photoSettings { return [self photoSettingsWithFormat:@{AVVideoCodecKey: AVVideoCodecTypeJPEG}]; }
- (NSArray *)availablePreviewPhotoPixelFormatTypes { return @[@(kCVPixelFormatType_32BGRA)]; }
SAME
@end
@implementation AVCaptureResolvedPhotoSettings {
@package
  int64_t _uniqueID;
}
@synthesize uniqueID = _uniqueID;
@end
@implementation AVCapturePhoto
- (NSDictionary *)metadata { return @{}; }
- (NSData *)fileDataRepresentation { return nil; }
- (CGImageRef)CGImageRepresentation { return NULL; }
@end
@implementation AVCapturePhotoOutput
- (NSArray *)availablePhotoCodecTypes { return @[AVVideoCodecTypeJPEG]; }
- (NSArray *)supportedFlashModes { return @[@(AVCaptureFlashModeOff)]; }
- (void)capturePhotoWithSettings:(AVCapturePhotoSettings *)s delegate:(id<AVCapturePhotoCaptureDelegate>)d {
  AVCaptureResolvedPhotoSettings *r = [AVCaptureResolvedPhotoSettings new];
  r->_uniqueID = s.uniqueID;
  later(^{
    if ([d respondsToSelector:@selector(captureOutput:didFinishCaptureForResolvedSettings:error:)]) [d captureOutput:self didFinishCaptureForResolvedSettings:r error:failure(@"There is no camera")];
  });
}
@end
@implementation AVCaptureVideoPreviewLayer
@synthesize videoGravity = _gravity;
+ (instancetype)layerWithSession:(AVCaptureSession *)s { return [[self alloc] initWithSession:s]; }
- (instancetype)initWithSession:(AVCaptureSession *)s {
  if ((self = [super init])) _session = s;
  return self;
}
- (AVLayerVideoGravity)videoGravity { return _gravity ?: AVLayerVideoGravityResizeAspect; }
- (void)setVideoGravity:(AVLayerVideoGravity)g { _gravity = [g copy]; }
- (void)setSessionWithNoConnection:(AVCaptureSession *)s { self.session = s; }
/// The camera lies on its side in an upright phone, so its x runs down the screen.
- (CGPoint)captureDevicePointOfInterestForPoint:(CGPoint)p {
  CGSize s = self.bounds.size;
  return s.width && s.height ? CGPointMake(p.y / s.height, 1 - p.x / s.width) : CGPointMake(0.5, 0.5);
}
- (CGPoint)pointForCaptureDevicePointOfInterest:(CGPoint)p {
  CGSize s = self.bounds.size;
  return CGPointMake((1 - p.y) * s.width, p.x * s.height);
}
@end
