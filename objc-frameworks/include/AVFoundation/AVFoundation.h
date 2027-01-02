#pragma once
// Sound and video on a device without a camera, microphone or codecs: files load no tracks, players don't play,
// and reading, writing and exporting fail with AVErrorUnknown. Clean room, from public documentation.
#import <Foundation/Foundation.h>
#import <CoreFoundation/CoreFoundation.h>
#import <CoreGraphics/CoreGraphics.h>
#import <QuartzCore/QuartzCore.h>
#import <CoreMedia/CoreMedia.h>
#import <CoreVideo/CoreVideo.h>
#import <AVFoundation/AVFAudio.h>
#import <dispatch/dispatch.h>
NS_ASSUME_NONNULL_BEGIN
@class CIImage, AVAssetTrack, AVMetadataItem, AVVideoComposition, AVAudioMix, AVCaptureConnection, AVCaptureOutput, AVCaptureInputPort;

// MARK: Names
typedef NSString *AVMediaType NS_TYPED_EXTENSIBLE_ENUM;
typedef NSString *AVFileType NS_TYPED_EXTENSIBLE_ENUM;
typedef NSString *AVLayerVideoGravity NS_TYPED_ENUM;
typedef NSString *AVVideoCodecType NS_TYPED_ENUM;
typedef NSString *AVCaptureSessionPreset NS_TYPED_ENUM NS_SWIFT_NAME(AVCaptureSession.Preset);
typedef NSString *AVCaptureDeviceType NS_TYPED_ENUM NS_SWIFT_NAME(AVCaptureDevice.DeviceType);
typedef NSString *AVMetadataFormat NS_TYPED_EXTENSIBLE_ENUM;
FOUNDATION_EXPORT AVMetadataFormat const AVMetadataFormatID3Metadata NS_SWIFT_NAME(id3Metadata), AVMetadataFormatiTunesMetadata NS_SWIFT_NAME(iTunesMetadata), AVMetadataFormatQuickTimeUserData NS_SWIFT_NAME(quickTimeUserData);
typedef NSString *AVMetadataObjectType NS_TYPED_ENUM NS_SWIFT_NAME(AVMetadataObject.ObjectType);
typedef NSString *AVAudioTimePitchAlgorithm NS_TYPED_ENUM;
FOUNDATION_EXPORT AVMediaType const AVMediaTypeVideo, AVMediaTypeAudio, AVMediaTypeText, AVMediaTypeMetadata;
FOUNDATION_EXPORT AVFileType const AVFileTypeMPEG4 NS_SWIFT_NAME(mp4), AVFileTypeQuickTimeMovie NS_SWIFT_NAME(mov), AVFileTypeAppleM4A NS_SWIFT_NAME(m4a), AVFileTypeAppleM4V NS_SWIFT_NAME(m4v), AVFileTypeWAVE NS_SWIFT_NAME(wav), AVFileTypeMPEGLayer3 NS_SWIFT_NAME(mp3),
    AVFileTypeCoreAudioFormat NS_SWIFT_NAME(caf), AVFileTypeAIFF NS_SWIFT_NAME(aiff), AVFileTypeAIFC NS_SWIFT_NAME(aifc);
FOUNDATION_EXPORT AVFileType const AVFileTypeJPEG NS_SWIFT_NAME(jpg), AVFileTypeHEIC NS_SWIFT_NAME(heic);
FOUNDATION_EXPORT AVLayerVideoGravity const AVLayerVideoGravityResize, AVLayerVideoGravityResizeAspect, AVLayerVideoGravityResizeAspectFill;
FOUNDATION_EXPORT AVVideoCodecType const AVVideoCodecTypeH264 NS_SWIFT_NAME(h264), AVVideoCodecTypeHEVC NS_SWIFT_NAME(hevc), AVVideoCodecTypeJPEG NS_SWIFT_NAME(jpeg), AVVideoCodecTypeHEVCWithAlpha NS_SWIFT_NAME(hevcWithAlpha);
FOUNDATION_EXPORT NSString *const AVVideoCodecKey, *const AVVideoWidthKey, *const AVVideoHeightKey, *const AVVideoCompressionPropertiesKey, *const AVVideoAverageBitRateKey, *const AVVideoProfileLevelKey, *const AVVideoScalingModeKey,
    *const AVVideoMaxKeyFrameIntervalKey, *const AVVideoExpectedSourceFrameRateKey, *const AVVideoAllowFrameReorderingKey, *const AVVideoProfileLevelH264HighAutoLevel, *const AVVideoProfileLevelH264MainAutoLevel,
    *const AVVideoProfileLevelH264BaselineAutoLevel, *const AVVideoH264EntropyModeKey, *const AVVideoH264EntropyModeCABAC, *const AVVideoH264EntropyModeCAVLC, *const AVVideoPixelAspectRatioKey,
    *const AVVideoPixelAspectRatioHorizontalSpacingKey, *const AVVideoPixelAspectRatioVerticalSpacingKey, *const AVVideoCleanApertureKey, *const AVVideoCleanApertureWidthKey, *const AVVideoCleanApertureHeightKey,
    *const AVVideoCleanApertureHorizontalOffsetKey, *const AVVideoCleanApertureVerticalOffsetKey, *const AVVideoColorPropertiesKey, *const AVVideoColorPrimariesKey, *const AVVideoColorPrimaries_ITU_R_709_2,
    *const AVVideoTransferFunctionKey, *const AVVideoTransferFunction_ITU_R_709_2, *const AVVideoYCbCrMatrixKey, *const AVVideoYCbCrMatrix_ITU_R_709_2, *const AVVideoYCbCrMatrix_ITU_R_601_4;
FOUNDATION_EXPORT NSString *const AVFormatIDKey, *const AVSampleRateKey, *const AVNumberOfChannelsKey, *const AVEncoderBitRateKey, *const AVEncoderBitRatePerChannelKey, *const AVEncoderAudioQualityKey, *const AVChannelLayoutKey, *const AVLinearPCMBitDepthKey,
    *const AVLinearPCMIsBigEndianKey, *const AVLinearPCMIsFloatKey, *const AVLinearPCMIsNonInterleaved;
FOUNDATION_EXPORT AVAudioTimePitchAlgorithm const AVAudioTimePitchAlgorithmSpectral, AVAudioTimePitchAlgorithmTimeDomain, AVAudioTimePitchAlgorithmVarispeed;
FOUNDATION_EXPORT NSString *const AVFoundationErrorDomain, *const AVURLAssetPreferPreciseDurationAndTimingKey, *const AVURLAssetReferenceRestrictionsKey;
typedef NS_ENUM(NSInteger, AVError) { AVErrorUnknown = -11800, AVErrorOutOfMemory = -11801, AVErrorSessionNotRunning = -11803, AVErrorDeviceNotConnected = -11814, AVErrorMediaServicesWereReset = -11819,
  AVErrorDecodeFailed = -11821, AVErrorFileFormatNotRecognized = -11828, AVErrorNoImageAtTime = -11832, AVErrorOperationNotAllowed = -11837, AVErrorOperationCancelled = -11878 };
FOUNDATION_EXPORT CGRect AVMakeRectWithAspectRatioInsideRect(CGSize aspectRatio, CGRect bounds);

@interface NSValue (NSValueAVFoundationExtensions)
+ (NSValue *)valueWithCMTime:(CMTime)time NS_SWIFT_NAME(init(time:));
+ (NSValue *)valueWithCMTimeRange:(CMTimeRange)range;
@property(readonly) CMTime CMTimeValue;
@property(readonly) CMTimeRange CMTimeRangeValue;
@end

// MARK: Assets
typedef NS_ENUM(NSInteger, AVKeyValueStatus) { AVKeyValueStatusUnknown, AVKeyValueStatusLoading, AVKeyValueStatusLoaded, AVKeyValueStatusFailed, AVKeyValueStatusCancelled };
@protocol AVAsynchronousKeyValueLoading
- (AVKeyValueStatus)statusOfValueForKey:(NSString *)key error:(NSError *_Nullable *_Nullable)outError;
- (void)loadValuesAsynchronouslyForKeys:(NSArray<NSString *> *)keys completionHandler:(nullable void (^)(void))handler;
@end
@interface AVAsset : NSObject <NSCopying, AVAsynchronousKeyValueLoading>
+ (instancetype)assetWithURL:(NSURL *)URL;
@property(nonatomic, readonly) CMTime duration;
@property(nonatomic, readonly) float preferredRate, preferredVolume;
@property(nonatomic, readonly) CGAffineTransform preferredTransform;
@property(nonatomic, readonly) NSArray<AVAssetTrack *> *tracks;
@property(nonatomic, readonly) NSArray<AVMetadataItem *> *commonMetadata, *metadata;
@property(nonatomic, readonly) NSArray<AVMetadataFormat> *availableMetadataFormats;
- (NSArray<AVMetadataItem *> *)metadataForFormat:(AVMetadataFormat)format NS_SWIFT_NAME(metadata(forFormat:));
@property(nonatomic, readonly, getter=isPlayable) BOOL playable;
@property(nonatomic, readonly, getter=isExportable) BOOL exportable;
@property(nonatomic, readonly, getter=isReadable) BOOL readable;
@property(nonatomic, readonly, getter=isComposable) BOOL composable;
- (NSArray<AVAssetTrack *> *)tracksWithMediaType:(AVMediaType)mediaType;
- (nullable AVAssetTrack *)trackWithTrackID:(CMPersistentTrackID)trackID;
- (void)cancelLoading;
@end
@interface AVURLAsset : AVAsset
+ (instancetype)URLAssetWithURL:(NSURL *)URL options:(nullable NSDictionary<NSString *, id> *)options;
- (instancetype)initWithURL:(NSURL *)URL options:(nullable NSDictionary<NSString *, id> *)options;
@property(nonatomic, readonly, copy) NSURL *URL;
@end
@interface AVAssetTrackSegment : NSObject
@property(nonatomic, readonly) CMTimeMapping timeMapping;
@property(nonatomic, readonly, getter=isEmpty) BOOL empty;
@end
@interface AVAssetTrack : NSObject <NSCopying, AVAsynchronousKeyValueLoading>
@property(nonatomic, readonly, weak, nullable) AVAsset *asset;
@property(nonatomic, readonly) CMPersistentTrackID trackID;
@property(nonatomic, readonly) AVMediaType mediaType;
@property(nonatomic, readonly) NSArray *formatDescriptions;
@property(nonatomic, readonly, getter=isEnabled) BOOL enabled;
@property(nonatomic, readonly) long long totalSampleDataLength;
@property(nonatomic, readonly) CMTimeRange timeRange;
@property(nonatomic, readonly) CMTimeScale naturalTimeScale;
@property(nonatomic, readonly) float estimatedDataRate, nominalFrameRate, preferredVolume;
@property(nonatomic, readonly) CMTime minFrameDuration;
@property(nonatomic, readonly) CGSize naturalSize;
@property(nonatomic, readonly) CGAffineTransform preferredTransform;
@property(nonatomic, readonly, copy) NSArray<__kindof AVAssetTrackSegment *> *segments;
- (BOOL)hasMediaCharacteristic:(NSString *)characteristic;
@end
typedef NSString *AVMetadataKeySpace NS_TYPED_EXTENSIBLE_ENUM;
typedef NSString *AVMetadataKey NS_TYPED_EXTENSIBLE_ENUM;
typedef NSString *AVMetadataIdentifier NS_TYPED_EXTENSIBLE_ENUM;
FOUNDATION_EXPORT AVMetadataKeySpace const AVMetadataKeySpaceCommon, AVMetadataKeySpaceQuickTimeMetadata, AVMetadataKeySpaceQuickTimeUserData, AVMetadataKeySpaceiTunes, AVMetadataKeySpaceID3;
FOUNDATION_EXPORT AVMetadataKey const AVMetadataCommonKeyTitle, AVMetadataCommonKeyArtist, AVMetadataCommonKeyArtwork, AVMetadataCommonKeyAlbumName, AVMetadataQuickTimeMetadataKeyContentIdentifier;
@interface AVMetadataItem : NSObject <NSCopying, NSMutableCopying> {
@protected
  NSString *_stringValue, *_dataType, *_extendedLanguageTag; AVMetadataIdentifier _identifier; AVMetadataKey _commonKey; AVMetadataKeySpace _keySpace; id<NSObject, NSCopying> _key, _value;
}
+ (NSArray<AVMetadataItem *> *)metadataItemsFromArray:(NSArray<AVMetadataItem *> *)metadataItems withKey:(nullable id)key keySpace:(nullable AVMetadataKeySpace)keySpace NS_SWIFT_NAME(metadataItems(from:withKey:keySpace:));
+ (NSArray<AVMetadataItem *> *)metadataItemsFromArray:(NSArray<AVMetadataItem *> *)metadataItems filteredByIdentifier:(AVMetadataIdentifier)metadataIdentifier NS_SWIFT_NAME(metadataItems(from:filteredByIdentifier:));
@property(nonatomic, readonly, copy, nullable) AVMetadataIdentifier identifier;
@property(nonatomic, readonly, copy, nullable) AVMetadataKey commonKey;
@property(nonatomic, readonly, copy, nullable) NSString *stringValue, *dataType, *extendedLanguageTag;
@property(nonatomic, readonly, copy, nullable) id<NSObject, NSCopying> key, value;
@property(nonatomic, readonly, copy, nullable) AVMetadataKeySpace keySpace;
@end
@interface AVMutableMetadataItem : AVMetadataItem
+ (instancetype)metadataItem;
@property(nonatomic, readwrite, copy, nullable) AVMetadataIdentifier identifier;
@property(nonatomic, readwrite, copy, nullable) NSString *dataType, *extendedLanguageTag;
@property(nonatomic, readwrite, copy, nullable) id<NSObject, NSCopying> key, value;
@property(nonatomic, readwrite, copy, nullable) AVMetadataKeySpace keySpace;
@end

typedef NS_ENUM(NSInteger, AVAssetImageGeneratorResult) { AVAssetImageGeneratorSucceeded, AVAssetImageGeneratorFailed, AVAssetImageGeneratorCancelled };
typedef void (^AVAssetImageGeneratorCompletionHandler)(CMTime requestedTime, CGImageRef _Nullable image, CMTime actualTime, AVAssetImageGeneratorResult result, NSError *_Nullable error);
@interface AVAssetImageGenerator : NSObject
+ (instancetype)assetImageGeneratorWithAsset:(AVAsset *)asset;
- (instancetype)initWithAsset:(AVAsset *)asset;
@property(nonatomic, readonly) AVAsset *asset;
@property(nonatomic) BOOL appliesPreferredTrackTransform;
@property(nonatomic) CGSize maximumSize;
@property(nonatomic, copy, nullable) AVVideoComposition *videoComposition;
@property(nonatomic) CMTime requestedTimeToleranceBefore, requestedTimeToleranceAfter;
- (nullable CGImageRef)copyCGImageAtTime:(CMTime)requestedTime actualTime:(nullable CMTime *)actualTime error:(NSError *_Nullable *_Nullable)outError CF_RETURNS_RETAINED;
/// Answers AVAssetImageGeneratorFailed for each time, on another queue.
- (void)generateCGImagesAsynchronouslyForTimes:(NSArray<NSValue *> *)requestedTimes completionHandler:(AVAssetImageGeneratorCompletionHandler)handler;
- (void)cancelAllCGImageGeneration;
@end

// MARK: Compositions. They hold their tracks and settings, but nothing renders them.
@interface AVCompositionTrackSegment : AVAssetTrackSegment
@property(nonatomic, readonly, nullable) NSURL *sourceURL;
@property(nonatomic, readonly) CMPersistentTrackID sourceTrackID;
@end
@interface AVCompositionTrack : AVAssetTrack
@property(nonatomic, readonly, copy) NSArray<AVCompositionTrackSegment *> *segments;
@end
@interface AVMutableCompositionTrack : AVCompositionTrack
@property(nonatomic) CGAffineTransform preferredTransform;
@property(nonatomic) float preferredVolume;
- (BOOL)insertTimeRange:(CMTimeRange)timeRange ofTrack:(AVAssetTrack *)track atTime:(CMTime)startTime error:(NSError *_Nullable *_Nullable)outError NS_SWIFT_NAME(insertTimeRange(_:of:at:));
- (void)scaleTimeRange:(CMTimeRange)timeRange toDuration:(CMTime)duration;
- (void)removeTimeRange:(CMTimeRange)timeRange;
@end
@interface AVComposition : AVAsset <NSMutableCopying>
@property(nonatomic, readonly) CGSize naturalSize;
@end
@interface AVMutableComposition : AVComposition
+ (instancetype)composition;
@property(nonatomic) CGSize naturalSize;
- (nullable AVMutableCompositionTrack *)addMutableTrackWithMediaType:(AVMediaType)mediaType preferredTrackID:(CMPersistentTrackID)preferredTrackID;
- (void)removeTrack:(AVCompositionTrack *)track;
- (BOOL)insertTimeRange:(CMTimeRange)timeRange ofAsset:(AVAsset *)asset atTime:(CMTime)startTime error:(NSError *_Nullable *_Nullable)outError NS_SWIFT_NAME(insertTimeRange(_:of:at:));
@end
@protocol AVVideoCompositionInstruction <NSObject>
@property(nonatomic, readonly) CMTimeRange timeRange;
@end
@interface AVVideoCompositionLayerInstruction : NSObject <NSCopying>
@property(nonatomic, readonly) CMPersistentTrackID trackID;
@end
@interface AVMutableVideoCompositionLayerInstruction : AVVideoCompositionLayerInstruction
+ (instancetype)videoCompositionLayerInstruction;
+ (instancetype)videoCompositionLayerInstructionWithAssetTrack:(AVAssetTrack *)track;
@property(nonatomic) CMPersistentTrackID trackID;
- (void)setTransform:(CGAffineTransform)transform atTime:(CMTime)time;
- (void)setOpacity:(float)opacity atTime:(CMTime)time;
- (void)setCropRectangle:(CGRect)cropRectangle atTime:(CMTime)time;
@end
@interface AVVideoCompositionInstruction : NSObject <NSCopying, AVVideoCompositionInstruction>
@property(nonatomic, readonly) CMTimeRange timeRange;
@property(nonatomic, readonly, copy) NSArray<AVVideoCompositionLayerInstruction *> *layerInstructions;
@end
@interface AVMutableVideoCompositionInstruction : AVVideoCompositionInstruction
+ (instancetype)videoCompositionInstruction;
@property(nonatomic) CMTimeRange timeRange;
@property(nonatomic, copy) NSArray<AVVideoCompositionLayerInstruction *> *layerInstructions;
@end
@interface AVVideoCompositionCoreAnimationTool : NSObject
+ (instancetype)videoCompositionCoreAnimationToolWithPostProcessingAsVideoLayer:(CALayer *)videoLayer inLayer:(CALayer *)animationLayer;
@end
@interface AVAsynchronousCIImageFilteringRequest : NSObject
@property(nonatomic, readonly) CGSize renderSize;
@property(nonatomic, readonly) CMTime compositionTime;
@property(nonatomic, readonly) CIImage *sourceImage;
- (void)finishWithImage:(CIImage *)filteredImage context:(nullable id)context;
- (void)finishWithError:(NSError *)error;
@end
@interface AVVideoComposition : NSObject <NSCopying, NSMutableCopying>
@property(nonatomic, readonly) CMTime frameDuration;
@property(nonatomic, readonly) CGSize renderSize;
@property(nonatomic, readonly) float renderScale;
@property(nonatomic, readonly, copy) NSArray<id<AVVideoCompositionInstruction>> *instructions;
@property(nonatomic, readonly, nullable) AVVideoCompositionCoreAnimationTool *animationTool;
@property(nonatomic, readonly, nullable) NSString *colorPrimaries, *colorTransferFunction, *colorYCbCrMatrix;
+ (instancetype)videoCompositionWithAsset:(AVAsset *)asset applyingCIFiltersWithHandler:(void (^)(AVAsynchronousCIImageFilteringRequest *request))applier;
@end
@interface AVMutableVideoComposition : AVVideoComposition
+ (instancetype)videoComposition;
@property(nonatomic) CMTime frameDuration;
@property(nonatomic) CGSize renderSize;
@property(nonatomic) float renderScale;
@property(nonatomic, copy) NSArray<id<AVVideoCompositionInstruction>> *instructions;
@property(nonatomic, nullable) AVVideoCompositionCoreAnimationTool *animationTool;
@property(nonatomic, nullable) NSString *colorPrimaries, *colorTransferFunction, *colorYCbCrMatrix;
@end
/// How loud each track is, and when that changes. Nothing plays, so it is only kept.
@interface AVAudioMixInputParameters : NSObject <NSCopying, NSMutableCopying>
@property(nonatomic, readonly) CMPersistentTrackID trackID;
@property(nonatomic, readonly, copy, nullable) AVAudioTimePitchAlgorithm audioTimePitchAlgorithm;
- (BOOL)getVolumeRampForTime:(CMTime)time startVolume:(nullable float *)startVolume endVolume:(nullable float *)endVolume timeRange:(nullable CMTimeRange *)timeRange;
@end
@interface AVMutableAudioMixInputParameters : AVAudioMixInputParameters
+ (instancetype)audioMixInputParametersWithTrack:(nullable AVAssetTrack *)track;
+ (instancetype)audioMixInputParameters;
@property(nonatomic) CMPersistentTrackID trackID;
@property(nonatomic, copy, nullable) AVAudioTimePitchAlgorithm audioTimePitchAlgorithm;
- (void)setVolume:(float)volume atTime:(CMTime)time;
- (void)setVolumeRampFromStartVolume:(float)startVolume toEndVolume:(float)endVolume timeRange:(CMTimeRange)timeRange;
@end
@interface AVAudioMix : NSObject <NSCopying, NSMutableCopying>
@property(nonatomic, readonly, copy) NSArray<AVAudioMixInputParameters *> *inputParameters;
@end
@interface AVMutableAudioMix : AVAudioMix
+ (instancetype)audioMix;
@property(nonatomic, copy, null_resettable) NSArray<AVAudioMixInputParameters *> *inputParameters;
@end

// MARK: Reading, writing, exporting. They fail as soon as they start.
typedef NS_ENUM(NSInteger, AVAssetReaderStatus) { AVAssetReaderStatusUnknown, AVAssetReaderStatusReading, AVAssetReaderStatusCompleted, AVAssetReaderStatusFailed, AVAssetReaderStatusCancelled };
@interface AVAssetReaderOutput : NSObject
@property(nonatomic, readonly) AVMediaType mediaType;
@property(nonatomic) BOOL alwaysCopiesSampleData, supportsRandomAccess;
- (nullable CMSampleBufferRef)copyNextSampleBuffer CF_RETURNS_RETAINED;
- (void)resetForReadingTimeRanges:(NSArray<NSValue *> *)timeRanges;
@end
@interface AVAssetReaderTrackOutput : AVAssetReaderOutput
+ (instancetype)assetReaderTrackOutputWithTrack:(AVAssetTrack *)track outputSettings:(nullable NSDictionary<NSString *, id> *)outputSettings;
- (instancetype)initWithTrack:(AVAssetTrack *)track outputSettings:(nullable NSDictionary<NSString *, id> *)outputSettings;
@property(nonatomic, readonly) AVAssetTrack *track;
@end
@interface AVAssetReaderAudioMixOutput : AVAssetReaderOutput
+ (instancetype)assetReaderAudioMixOutputWithAudioTracks:(NSArray<AVAssetTrack *> *)audioTracks audioSettings:(nullable NSDictionary<NSString *, id> *)audioSettings;
- (instancetype)initWithAudioTracks:(NSArray<AVAssetTrack *> *)audioTracks audioSettings:(nullable NSDictionary<NSString *, id> *)audioSettings;
@property(nonatomic, readonly) NSArray<AVAssetTrack *> *audioTracks;
@property(nonatomic, copy, nullable) AVAudioMix *audioMix;
@end
@interface AVAssetReaderVideoCompositionOutput : AVAssetReaderOutput
+ (instancetype)assetReaderVideoCompositionOutputWithVideoTracks:(NSArray<AVAssetTrack *> *)videoTracks videoSettings:(nullable NSDictionary<NSString *, id> *)videoSettings;
- (instancetype)initWithVideoTracks:(NSArray<AVAssetTrack *> *)videoTracks videoSettings:(nullable NSDictionary<NSString *, id> *)videoSettings;
@property(nonatomic, readonly) NSArray<AVAssetTrack *> *videoTracks;
@property(nonatomic, copy, nullable) AVVideoComposition *videoComposition;
@end
@interface AVAssetReader : NSObject
+ (nullable instancetype)assetReaderWithAsset:(AVAsset *)asset error:(NSError *_Nullable *_Nullable)outError;
- (nullable instancetype)initWithAsset:(AVAsset *)asset error:(NSError *_Nullable *_Nullable)outError;
@property(nonatomic, readonly) AVAsset *asset;
@property(readonly) AVAssetReaderStatus status;
@property(readonly, nullable) NSError *error;
@property(nonatomic) CMTimeRange timeRange;
@property(nonatomic, readonly) NSArray<AVAssetReaderOutput *> *outputs;
- (BOOL)canAddOutput:(AVAssetReaderOutput *)output NS_SWIFT_NAME(canAdd(_:));
- (void)addOutput:(AVAssetReaderOutput *)output NS_SWIFT_NAME(add(_:));
- (BOOL)startReading;
- (void)cancelReading;
@end
typedef NS_ENUM(NSInteger, AVAssetWriterStatus) { AVAssetWriterStatusUnknown, AVAssetWriterStatusWriting, AVAssetWriterStatusCompleted, AVAssetWriterStatusFailed, AVAssetWriterStatusCancelled };
@interface AVAssetWriterInput : NSObject
+ (instancetype)assetWriterInputWithMediaType:(AVMediaType)mediaType outputSettings:(nullable NSDictionary<NSString *, id> *)outputSettings;
- (instancetype)initWithMediaType:(AVMediaType)mediaType outputSettings:(nullable NSDictionary<NSString *, id> *)outputSettings;
- (instancetype)initWithMediaType:(AVMediaType)mediaType outputSettings:(nullable NSDictionary<NSString *, id> *)outputSettings sourceFormatHint:(nullable CMFormatDescriptionRef)hint;
@property(nonatomic, readonly) AVMediaType mediaType;
@property(nonatomic, readonly, nullable) NSDictionary<NSString *, id> *outputSettings;
@property(nonatomic) CGAffineTransform transform;
@property(nonatomic) BOOL expectsMediaDataInRealTime;
@property(nonatomic) CMTimeScale mediaTimeScale;
@property(nonatomic, readonly, getter=isReadyForMoreMediaData) BOOL readyForMoreMediaData;
- (void)requestMediaDataWhenReadyOnQueue:(dispatch_queue_t)queue usingBlock:(void (^)(void))block;
- (BOOL)appendSampleBuffer:(CMSampleBufferRef)sampleBuffer;
- (void)markAsFinished;
@end
@interface AVAssetWriterInputPixelBufferAdaptor : NSObject
+ (instancetype)assetWriterInputPixelBufferAdaptorWithAssetWriterInput:(AVAssetWriterInput *)input sourcePixelBufferAttributes:(nullable NSDictionary<NSString *, id> *)attributes;
- (instancetype)initWithAssetWriterInput:(AVAssetWriterInput *)input sourcePixelBufferAttributes:(nullable NSDictionary<NSString *, id> *)attributes;
@property(nonatomic, readonly) AVAssetWriterInput *assetWriterInput;
@property(nonatomic, readonly, nullable) CVPixelBufferPoolRef pixelBufferPool;
@property(nonatomic, readonly, nullable) NSDictionary<NSString *, id> *sourcePixelBufferAttributes;
- (BOOL)appendPixelBuffer:(CVPixelBufferRef)pixelBuffer withPresentationTime:(CMTime)presentationTime;
@end
@interface AVAssetWriter : NSObject
+ (nullable instancetype)assetWriterWithURL:(NSURL *)outputURL fileType:(AVFileType)fileType error:(NSError *_Nullable *_Nullable)outError;
- (nullable instancetype)initWithURL:(NSURL *)outputURL fileType:(AVFileType)fileType error:(NSError *_Nullable *_Nullable)outError NS_SWIFT_NAME(init(outputURL:fileType:));
@property(nonatomic, readonly, copy) NSURL *outputURL;
@property(nonatomic, readonly, copy) AVFileType outputFileType;
@property(readonly) AVAssetWriterStatus status;
@property(readonly, nullable) NSError *error;
@property(nonatomic) BOOL shouldOptimizeForNetworkUse;
@property(nonatomic) CMTime movieFragmentInterval;
@property(nonatomic, copy) NSArray<AVMetadataItem *> *metadata;
@property(nonatomic, readonly) NSArray<AVAssetWriterInput *> *inputs;
- (BOOL)canApplyOutputSettings:(nullable NSDictionary<NSString *, id> *)outputSettings forMediaType:(AVMediaType)mediaType NS_SWIFT_NAME(canApply(outputSettings:forMediaType:));
- (BOOL)canAddInput:(AVAssetWriterInput *)input NS_SWIFT_NAME(canAdd(_:));
- (void)addInput:(AVAssetWriterInput *)input NS_SWIFT_NAME(add(_:));
- (BOOL)startWriting;
- (void)startSessionAtSourceTime:(CMTime)startTime;
- (void)endSessionAtSourceTime:(CMTime)endTime;
- (void)cancelWriting;
- (void)finishWritingWithCompletionHandler:(void (^)(void))handler;
@end
FOUNDATION_EXPORT NSString *const AVAssetExportPresetPassthrough, *const AVAssetExportPresetHighestQuality, *const AVAssetExportPresetMediumQuality, *const AVAssetExportPresetLowQuality, *const AVAssetExportPresetAppleM4A;
typedef NS_ENUM(NSInteger, AVAssetExportSessionStatus) { AVAssetExportSessionStatusUnknown, AVAssetExportSessionStatusWaiting, AVAssetExportSessionStatusExporting, AVAssetExportSessionStatusCompleted, AVAssetExportSessionStatusFailed, AVAssetExportSessionStatusCancelled };
@interface AVAssetExportSession : NSObject
+ (nullable instancetype)exportSessionWithAsset:(AVAsset *)asset presetName:(NSString *)presetName;
- (nullable instancetype)initWithAsset:(AVAsset *)asset presetName:(NSString *)presetName;
@property(nonatomic, readonly) NSString *presetName;
@property(nonatomic, readonly) AVAsset *asset;
@property(nonatomic, copy, nullable) AVFileType outputFileType;
@property(nonatomic, copy, nullable) NSURL *outputURL;
@property(nonatomic, copy, nullable) NSArray<AVMetadataItem *> *metadata;
@property(nonatomic) BOOL shouldOptimizeForNetworkUse;
@property(nonatomic) CMTimeRange timeRange;
@property(nonatomic, copy, nullable) AVVideoComposition *videoComposition;
@property(nonatomic, copy, nullable) AVAudioMix *audioMix;
@property(nonatomic, readonly) AVAssetExportSessionStatus status;
@property(nonatomic, readonly, nullable) NSError *error;
@property(nonatomic, readonly) float progress;
- (void)exportAsynchronouslyWithCompletionHandler:(void (^)(void))handler;
- (void)cancelExport;
@end

// MARK: Playing. A player keeps its rate and item; items never become ready.
typedef NSString *AVPlayerItemNotificationName;
FOUNDATION_EXPORT NSString *const AVPlayerItemDidPlayToEndTimeNotification, *const AVPlayerItemFailedToPlayToEndTimeNotification, *const AVPlayerItemPlaybackStalledNotification, *const AVPlayerItemNewErrorLogEntryNotification;
typedef NS_ENUM(NSInteger, AVPlayerItemStatus) { AVPlayerItemStatusUnknown, AVPlayerItemStatusReadyToPlay, AVPlayerItemStatusFailed };
typedef NS_ENUM(NSInteger, AVPlayerStatus) { AVPlayerStatusUnknown, AVPlayerStatusReadyToPlay, AVPlayerStatusFailed };
typedef NS_ENUM(NSInteger, AVPlayerActionAtItemEnd) { AVPlayerActionAtItemEndAdvance, AVPlayerActionAtItemEndPause, AVPlayerActionAtItemEndNone };
typedef NS_ENUM(NSInteger, AVPlayerTimeControlStatus) { AVPlayerTimeControlStatusPaused, AVPlayerTimeControlStatusWaitingToPlayAtSpecifiedRate, AVPlayerTimeControlStatusPlaying };
@class AVPlayerItemOutput, AVPlayerItemVideoOutput;
@protocol AVPlayerItemOutputPullDelegate <NSObject>
@optional
- (void)outputMediaDataWillChange:(AVPlayerItemOutput *)sender;
- (void)outputSequenceWasFlushed:(AVPlayerItemOutput *)output;
@end
@interface AVPlayerItemOutput : NSObject
@property(nonatomic) BOOL suppressesPlayerRendering;
- (CMTime)itemTimeForHostTime:(CFTimeInterval)hostTime;
@end
@interface AVPlayerItemVideoOutput : AVPlayerItemOutput
- (instancetype)initWithPixelBufferAttributes:(nullable NSDictionary<NSString *, id> *)attributes;
@property(nonatomic, readonly, weak, nullable) id<AVPlayerItemOutputPullDelegate> delegate;
- (instancetype)initWithOutputSettings:(nullable NSDictionary<NSString *, id> *)settings;
- (BOOL)hasNewPixelBufferForItemTime:(CMTime)itemTime;
- (nullable CVPixelBufferRef)copyPixelBufferForItemTime:(CMTime)itemTime itemTimeForDisplay:(nullable CMTime *)outTime CF_RETURNS_RETAINED;
- (void)setDelegate:(nullable id<AVPlayerItemOutputPullDelegate>)delegate queue:(nullable dispatch_queue_t)queue;
- (void)requestNotificationOfMediaDataChangeWithAdvanceInterval:(NSTimeInterval)interval;
@end
@interface AVPlayerItem : NSObject
+ (instancetype)playerItemWithURL:(NSURL *)URL;
+ (instancetype)playerItemWithAsset:(AVAsset *)asset;
- (instancetype)initWithURL:(NSURL *)URL;
- (instancetype)initWithAsset:(AVAsset *)asset;
@property(nonatomic, readonly) AVAsset *asset;
@property(nonatomic, readonly) AVPlayerItemStatus status;
@property(nonatomic, readonly, nullable) NSError *error;
@property(nonatomic, readonly) CMTime duration;
@property(nonatomic, readonly) CGSize presentationSize;
@property(nonatomic, readonly) BOOL canPlayReverse, canPlayFastForward, canPlaySlowForward;
@property(nonatomic, readonly) NSArray<NSValue *> *loadedTimeRanges, *seekableTimeRanges;
@property(nonatomic, readonly, getter=isPlaybackLikelyToKeepUp) BOOL playbackLikelyToKeepUp;
@property(nonatomic, readonly, getter=isPlaybackBufferEmpty) BOOL playbackBufferEmpty;
@property(nonatomic, readonly, getter=isPlaybackBufferFull) BOOL playbackBufferFull;
@property(nonatomic) CMTime forwardPlaybackEndTime, reversePlaybackEndTime;
@property(nonatomic, copy, nullable) AVVideoComposition *videoComposition;
@property(nonatomic, copy, nullable) AVAudioMix *audioMix;
@property(nonatomic, copy) AVAudioTimePitchAlgorithm audioTimePitchAlgorithm;
@property(nonatomic, readonly) NSArray<AVPlayerItemOutput *> *outputs;
- (CMTime)currentTime;
- (void)addOutput:(AVPlayerItemOutput *)output NS_SWIFT_NAME(add(_:));
- (void)removeOutput:(AVPlayerItemOutput *)output NS_SWIFT_NAME(remove(_:));
- (void)seekToTime:(CMTime)time completionHandler:(nullable void (^)(BOOL finished))completionHandler;
- (void)seekToTime:(CMTime)time toleranceBefore:(CMTime)before toleranceAfter:(CMTime)after completionHandler:(nullable void (^)(BOOL finished))completionHandler;
- (void)seekToTime:(CMTime)time toleranceBefore:(CMTime)before toleranceAfter:(CMTime)after;
- (void)cancelPendingSeeks;
@end
@interface AVPlayer : NSObject
- (void)setRate:(float)rate time:(CMTime)itemTime atHostTime:(CMTime)hostClockTime;
/// Kept, and otherwise ignored.
@property(nonatomic, nullable) CMClockRef sourceClock, masterClock;
+ (instancetype)playerWithURL:(NSURL *)URL;
+ (instancetype)playerWithPlayerItem:(nullable AVPlayerItem *)item;
- (instancetype)initWithURL:(NSURL *)URL;
- (instancetype)initWithPlayerItem:(nullable AVPlayerItem *)item;
@property(nonatomic, readonly) AVPlayerStatus status;
@property(nonatomic, readonly, nullable) NSError *error;
@property(nonatomic, readonly, nullable) AVPlayerItem *currentItem;
@property(nonatomic) float rate, volume;
@property(nonatomic, getter=isMuted) BOOL muted;
@property(nonatomic) AVPlayerActionAtItemEnd actionAtItemEnd;
@property(nonatomic, readonly) AVPlayerTimeControlStatus timeControlStatus;
@property(nonatomic) BOOL automaticallyWaitsToMinimizeStalling, allowsExternalPlayback, preventsDisplaySleepDuringVideoPlayback;
- (void)play;
- (void)pause;
- (void)playImmediatelyAtRate:(float)rate;
- (void)replaceCurrentItemWithPlayerItem:(nullable AVPlayerItem *)item;
- (CMTime)currentTime;
- (void)seekToTime:(CMTime)time;
- (void)seekToTime:(CMTime)time completionHandler:(void (^)(BOOL finished))completionHandler;
- (void)seekToTime:(CMTime)time toleranceBefore:(CMTime)before toleranceAfter:(CMTime)after;
- (void)seekToTime:(CMTime)time toleranceBefore:(CMTime)before toleranceAfter:(CMTime)after completionHandler:(void (^)(BOOL finished))completionHandler;
/// The observers are kept but never called.
- (id)addPeriodicTimeObserverForInterval:(CMTime)interval queue:(nullable dispatch_queue_t)queue usingBlock:(void (^)(CMTime time))block;
- (id)addBoundaryTimeObserverForTimes:(NSArray<NSValue *> *)times queue:(nullable dispatch_queue_t)queue usingBlock:(void (^)(void))block;
- (void)removeTimeObserver:(id)observer;
@end
/// Plays its items one after the other. Nothing plays, so the first stays.
@interface AVQueuePlayer : AVPlayer
+ (instancetype)queuePlayerWithItems:(NSArray<AVPlayerItem *> *)items;
- (instancetype)initWithItems:(NSArray<AVPlayerItem *> *)items;
- (NSArray<AVPlayerItem *> *)items;
- (void)advanceToNextItem;
- (BOOL)canInsertItem:(AVPlayerItem *)item afterItem:(nullable AVPlayerItem *)afterItem NS_SWIFT_NAME(canInsert(_:after:));
- (void)insertItem:(AVPlayerItem *)item afterItem:(nullable AVPlayerItem *)afterItem NS_SWIFT_NAME(insert(_:after:));
- (void)removeItem:(AVPlayerItem *)item NS_SWIFT_NAME(remove(_:));
- (void)removeAllItems;
@end
/// Keeps an item in a queue again and again.
@interface AVPlayerLooper : NSObject
+ (instancetype)playerLooperWithPlayer:(AVQueuePlayer *)player templateItem:(AVPlayerItem *)itemToLoop;
- (instancetype)initWithPlayer:(AVQueuePlayer *)player templateItem:(AVPlayerItem *)itemToLoop timeRange:(CMTimeRange)loopRange;
@property(nonatomic, readonly, nullable) NSError *error;
@property(nonatomic, readonly) NSInteger loopCount;
@property(nonatomic, readonly) NSArray<AVPlayerItem *> *loopingPlayerItems;
- (void)disableLooping;
@end
@interface AVPlayerLayer : CALayer
+ (instancetype)playerLayerWithPlayer:(nullable AVPlayer *)player;
@property(nullable, nonatomic, strong) AVPlayer *player;
@property(copy) AVLayerVideoGravity videoGravity;
@property(nonatomic, readonly, getter=isReadyForDisplay) BOOL readyForDisplay;
@property(nonatomic, readonly) CGRect videoRect;
@end
typedef NS_ENUM(NSInteger, AVQueuedSampleBufferRenderingStatus) { AVQueuedSampleBufferRenderingStatusUnknown, AVQueuedSampleBufferRenderingStatusRendering, AVQueuedSampleBufferRenderingStatusFailed };
/// Something that takes samples and shows or plays each at its time.
@protocol AVQueuedSampleBufferRendering <NSObject>
@property(nonatomic, readonly) CMTimebaseRef timebase;
@property(nonatomic, readonly, getter=isReadyForMoreMediaData) BOOL readyForMoreMediaData;
- (void)enqueueSampleBuffer:(CMSampleBufferRef)sampleBuffer NS_SWIFT_NAME(enqueue(_:));
- (void)flush;
- (void)requestMediaDataWhenReadyOnQueue:(dispatch_queue_t)queue usingBlock:(void (^)(void))block;
- (void)stopRequestingMediaData;
@end
/// Shows pixel buffers. Without a control timebase or a synchronizer, or marked to display immediately, a picture shows at once.
@interface AVSampleBufferVideoRenderer : NSObject <AVQueuedSampleBufferRendering>
@property(nonatomic, readonly) AVQueuedSampleBufferRenderingStatus status;
@property(nonatomic, readonly, nullable) NSError *error;
@property(nonatomic, readonly) BOOL requiresFlushToResumeDecoding;
- (void)flushWithRemovalOfDisplayedImage:(BOOL)removeDisplayedImage completionHandler:(nullable void (^)(void))handler;
@end
@interface AVSampleBufferDisplayLayer : CALayer <AVQueuedSampleBufferRendering>
@property(copy) AVLayerVideoGravity videoGravity;
@property(nonatomic, retain, nullable) __attribute__((NSObject)) CMTimebaseRef controlTimebase;
@property(nonatomic, readonly) AVSampleBufferVideoRenderer *sampleBufferRenderer;
@property(nonatomic, readonly) AVQueuedSampleBufferRenderingStatus status;
@property(nonatomic, readonly, nullable) NSError *error;
@property(nonatomic, readonly) BOOL requiresFlushToResumeDecoding;
@property(nonatomic) BOOL preventsDisplaySleepDuringVideoPlayback, preventsCapture;
- (void)flushAndRemoveImage;
/// Whether it has a picture to show. AVSampleBufferDisplayLayerReadyForDisplayDidChangeNotification tells when that changes.
@property(nonatomic, readonly, getter=isReadyForDisplay) BOOL readyForDisplay;
@end
FOUNDATION_EXPORT NSNotificationName const AVSampleBufferDisplayLayerReadyForDisplayDidChangeNotification, AVSampleBufferDisplayLayerFailedToDecodeNotification,
    AVSampleBufferDisplayLayerRequiresFlushToResumeDecodingDidChangeNotification, AVSampleBufferAudioRendererWasFlushedAutomaticallyNotification;
/// Plays decoded sound (PCM) in time with its synchronizer. Compressed sound is taken at the same pace, but isn't heard.
@interface AVSampleBufferAudioRenderer : NSObject <AVQueuedSampleBufferRendering>
@property(nonatomic, readonly) AVQueuedSampleBufferRenderingStatus status;
@property(nonatomic, readonly, nullable) NSError *error;
@property(nonatomic) float volume;
@property(nonatomic, getter=isMuted) BOOL muted;
@property(nonatomic, copy) AVAudioTimePitchAlgorithm audioTimePitchAlgorithm;
@end
/// Keeps several renderers on one clock.
@interface AVSampleBufferRenderSynchronizer : NSObject
@property(nonatomic, readonly) CMTimebaseRef timebase;
@property(nonatomic) float rate;
@property(nonatomic) BOOL delaysRateChangeUntilHasSufficientMediaData;
@property(nonatomic, readonly) NSArray<id<AVQueuedSampleBufferRendering>> *renderers;
- (CMTime)currentTime;
- (void)setRate:(float)rate time:(CMTime)time;
- (void)addRenderer:(id<AVQueuedSampleBufferRendering>)renderer;
- (void)removeRenderer:(id<AVQueuedSampleBufferRendering>)renderer atTime:(CMTime)time completionHandler:(nullable void (^)(BOOL didRemoveRenderer))handler;
- (id)addPeriodicTimeObserverForInterval:(CMTime)interval queue:(nullable dispatch_queue_t)queue usingBlock:(void (^)(CMTime time))block;
- (void)removeTimeObserver:(id)observer;
@end

// MARK: Sound
@class AVAudioSession;
typedef NSString *AVAudioSessionCategory NS_TYPED_ENUM NS_SWIFT_NAME(AVAudioSession.Category);
typedef NSString *AVAudioSessionMode NS_TYPED_ENUM NS_SWIFT_NAME(AVAudioSession.Mode);
typedef NSString *AVAudioSessionPort NS_TYPED_ENUM NS_SWIFT_NAME(AVAudioSession.Port);
FOUNDATION_EXPORT AVAudioSessionCategory const AVAudioSessionCategoryAmbient, AVAudioSessionCategorySoloAmbient, AVAudioSessionCategoryPlayback, AVAudioSessionCategoryRecord, AVAudioSessionCategoryPlayAndRecord, AVAudioSessionCategoryMultiRoute;
FOUNDATION_EXPORT AVAudioSessionMode const AVAudioSessionModeDefault, AVAudioSessionModeVoiceChat, AVAudioSessionModeVideoChat, AVAudioSessionModeVideoRecording, AVAudioSessionModeMoviePlayback, AVAudioSessionModeGameChat, AVAudioSessionModeMeasurement, AVAudioSessionModeSpokenAudio, AVAudioSessionModeVoicePrompt;
FOUNDATION_EXPORT AVAudioSessionPort const AVAudioSessionPortBuiltInMic, AVAudioSessionPortBuiltInSpeaker, AVAudioSessionPortBuiltInReceiver, AVAudioSessionPortHeadphones, AVAudioSessionPortHeadsetMic, AVAudioSessionPortLineIn, AVAudioSessionPortLineOut,
    AVAudioSessionPortBluetoothA2DP, AVAudioSessionPortBluetoothHFP, AVAudioSessionPortBluetoothLE, AVAudioSessionPortUSBAudio, AVAudioSessionPortCarAudio, AVAudioSessionPortAirPlay, AVAudioSessionPortHDMI;
FOUNDATION_EXPORT NSNotificationName const AVAudioSessionInterruptionNotification NS_SWIFT_NAME(AVAudioSession.interruptionNotification);
FOUNDATION_EXPORT NSNotificationName const AVAudioSessionRouteChangeNotification NS_SWIFT_NAME(AVAudioSession.routeChangeNotification);
FOUNDATION_EXPORT NSNotificationName const AVAudioSessionMediaServicesWereLostNotification NS_SWIFT_NAME(AVAudioSession.mediaServicesWereLostNotification);
FOUNDATION_EXPORT NSNotificationName const AVAudioSessionMediaServicesWereResetNotification NS_SWIFT_NAME(AVAudioSession.mediaServicesWereResetNotification);
FOUNDATION_EXPORT NSNotificationName const AVAudioSessionSilenceSecondaryAudioHintNotification NS_SWIFT_NAME(AVAudioSession.silenceSecondaryAudioHintNotification);
FOUNDATION_EXPORT NSString *const AVAudioSessionInterruptionTypeKey, *const AVAudioSessionInterruptionOptionKey, *const AVAudioSessionRouteChangeReasonKey, *const AVAudioSessionRouteChangePreviousRouteKey;
typedef NS_OPTIONS(NSUInteger, AVAudioSessionCategoryOptions) { AVAudioSessionCategoryOptionMixWithOthers = 1, AVAudioSessionCategoryOptionDuckOthers = 2, AVAudioSessionCategoryOptionAllowBluetooth = 4,
  AVAudioSessionCategoryOptionDefaultToSpeaker = 8, AVAudioSessionCategoryOptionInterruptSpokenAudioAndMixWithOthers = 17, AVAudioSessionCategoryOptionAllowBluetoothA2DP = 32, AVAudioSessionCategoryOptionAllowAirPlay = 64,
  AVAudioSessionCategoryOptionAllowBluetoothHFP = 4 } NS_SWIFT_NAME(AVAudioSession.CategoryOptions);
typedef NS_OPTIONS(NSUInteger, AVAudioSessionSetActiveOptions) { AVAudioSessionSetActiveOptionNotifyOthersOnDeactivation = 1 } NS_SWIFT_NAME(AVAudioSession.SetActiveOptions);
typedef NS_ENUM(NSUInteger, AVAudioSessionRecordPermission) { AVAudioSessionRecordPermissionUndetermined = 'undt', AVAudioSessionRecordPermissionDenied = 'deny', AVAudioSessionRecordPermissionGranted = 'grnt' } NS_SWIFT_NAME(AVAudioSession.RecordPermission);
typedef NS_ENUM(NSUInteger, AVAudioSessionPortOverride) { AVAudioSessionPortOverrideNone = 0, AVAudioSessionPortOverrideSpeaker = 'spkr' } NS_SWIFT_NAME(AVAudioSession.PortOverride);
typedef NS_ENUM(NSUInteger, AVAudioSessionInterruptionType) { AVAudioSessionInterruptionTypeEnded = 0, AVAudioSessionInterruptionTypeBegan = 1 } NS_SWIFT_NAME(AVAudioSession.InterruptionType);
typedef NS_OPTIONS(NSUInteger, AVAudioSessionInterruptionOptions) { AVAudioSessionInterruptionOptionShouldResume = 1 } NS_SWIFT_NAME(AVAudioSession.InterruptionOptions);
typedef NS_ENUM(NSUInteger, AVAudioSessionRouteChangeReason) { AVAudioSessionRouteChangeReasonUnknown, AVAudioSessionRouteChangeReasonNewDeviceAvailable, AVAudioSessionRouteChangeReasonOldDeviceUnavailable, AVAudioSessionRouteChangeReasonCategoryChange,
  AVAudioSessionRouteChangeReasonOverride, AVAudioSessionRouteChangeReasonWakeFromSleep = 6, AVAudioSessionRouteChangeReasonNoSuitableRouteForCategory, AVAudioSessionRouteChangeReasonRouteConfigurationChange } NS_SWIFT_NAME(AVAudioSession.RouteChangeReason);
@interface AVAudioSessionDataSourceDescription : NSObject
@property(readonly) NSNumber *dataSourceID;
@property(readonly) NSString *dataSourceName;
@end
@interface AVAudioSessionPortDescription : NSObject
@property(readonly) AVAudioSessionPort portType;
@property(readonly) NSString *portName, *UID;
@property(readonly, nullable) NSArray<AVAudioSessionDataSourceDescription *> *dataSources;
@property(readonly, nullable) AVAudioSessionDataSourceDescription *selectedDataSource;
@property(readonly, nullable) AVAudioSessionDataSourceDescription *preferredDataSource;
- (BOOL)setPreferredDataSource:(nullable AVAudioSessionDataSourceDescription *)dataSource error:(NSError *_Nullable *_Nullable)outError;
@end
@interface AVAudioSessionRouteDescription : NSObject
@property(readonly) NSArray<AVAudioSessionPortDescription *> *inputs, *outputs;
@end
@interface AVAudioSession : NSObject
@property(readonly) BOOL allowHapticsAndSystemSoundsDuringRecording;
- (BOOL)setAllowHapticsAndSystemSoundsDuringRecording:(BOOL)allow error:(NSError *_Nullable *_Nullable)outError;
+ (AVAudioSession *)sharedInstance;
@property(readonly) AVAudioSessionCategory category;
@property(readonly) AVAudioSessionMode mode;
@property(readonly) AVAudioSessionCategoryOptions categoryOptions;
@property(readonly) float outputVolume;
@property(readonly) double sampleRate;
@property(readonly, getter=isOtherAudioPlaying) BOOL otherAudioPlaying;
@property(readonly, getter=isInputAvailable) BOOL inputAvailable;
- (BOOL)setCategory:(AVAudioSessionCategory)category error:(NSError *_Nullable *_Nullable)outError;
- (BOOL)setCategory:(AVAudioSessionCategory)category withOptions:(AVAudioSessionCategoryOptions)options error:(NSError *_Nullable *_Nullable)outError NS_SWIFT_NAME(setCategory(_:options:));
- (BOOL)setCategory:(AVAudioSessionCategory)category mode:(AVAudioSessionMode)mode options:(AVAudioSessionCategoryOptions)options error:(NSError *_Nullable *_Nullable)outError;
- (BOOL)setMode:(AVAudioSessionMode)mode error:(NSError *_Nullable *_Nullable)outError;
- (BOOL)setActive:(BOOL)active error:(NSError *_Nullable *_Nullable)outError;
- (BOOL)setActive:(BOOL)active withOptions:(AVAudioSessionSetActiveOptions)options error:(NSError *_Nullable *_Nullable)outError NS_SWIFT_NAME(setActive(_:options:));
@property(readonly) AVAudioSessionRecordPermission recordPermission;
/// There is no microphone: the answer is NO.
- (void)requestRecordPermission:(void (^)(BOOL granted))response;
/// Sound goes to the speaker, or to the receiver at the ear while the category is play and record. No input is connected.
@property(readonly) AVAudioSessionRouteDescription *currentRoute;
@property(readonly, nullable) NSArray<AVAudioSessionPortDescription *> *availableInputs;
@property(readonly, nullable) AVAudioSessionPortDescription *preferredInput;
@property(readonly) BOOL secondaryAudioShouldBeSilencedHint;
@property(readonly) NSTimeInterval IOBufferDuration, preferredIOBufferDuration, outputLatency, inputLatency;
@property(readonly) double preferredSampleRate;
@property(readonly) NSInteger inputNumberOfChannels, outputNumberOfChannels;
- (BOOL)overrideOutputAudioPort:(AVAudioSessionPortOverride)portOverride error:(NSError *_Nullable *_Nullable)outError;
- (BOOL)setPreferredInput:(nullable AVAudioSessionPortDescription *)inPort error:(NSError *_Nullable *_Nullable)outError;
- (BOOL)setInputDataSource:(nullable AVAudioSessionDataSourceDescription *)dataSource error:(NSError *_Nullable *_Nullable)outError;
@property(readonly, nullable) NSArray<AVAudioSessionDataSourceDescription *> *inputDataSources, *outputDataSources;
@property(readonly, nullable) AVAudioSessionDataSourceDescription *inputDataSource, *outputDataSource;
- (BOOL)setOutputDataSource:(nullable AVAudioSessionDataSourceDescription *)dataSource error:(NSError *_Nullable *_Nullable)outError;
@property(readonly) float inputGain;
@property(readonly, getter=isInputGainSettable) BOOL inputGainSettable;
- (BOOL)setInputGain:(float)gain error:(NSError *_Nullable *_Nullable)outError;
- (BOOL)setPreferredSampleRate:(double)sampleRate error:(NSError *_Nullable *_Nullable)outError;
- (BOOL)setPreferredIOBufferDuration:(NSTimeInterval)duration error:(NSError *_Nullable *_Nullable)outError;
@end

// MARK: Speech. Nothing is heard: an utterance takes about as long as reading it aloud, then the delegate is told.
typedef NS_ENUM(NSInteger, AVSpeechBoundary) { AVSpeechBoundaryImmediate, AVSpeechBoundaryWord };
FOUNDATION_EXPORT const float AVSpeechUtteranceMinimumSpeechRate, AVSpeechUtteranceMaximumSpeechRate, AVSpeechUtteranceDefaultSpeechRate;
@interface AVSpeechSynthesisVoice : NSObject
+ (NSArray<AVSpeechSynthesisVoice *> *)speechVoices;
+ (NSString *)currentLanguageCode;
+ (nullable AVSpeechSynthesisVoice *)voiceWithLanguage:(nullable NSString *)languageCode;
@property(nonatomic, readonly) NSString *language, *identifier, *name;
@end
@interface AVSpeechUtterance : NSObject
+ (instancetype)speechUtteranceWithString:(NSString *)string;
- (instancetype)initWithString:(NSString *)string;
@property(nonatomic, readonly) NSString *speechString;
@property(nonatomic, retain, nullable) AVSpeechSynthesisVoice *voice;
@property(nonatomic) float rate, pitchMultiplier, volume;
@property(nonatomic) NSTimeInterval preUtteranceDelay, postUtteranceDelay;
@end
@class AVSpeechSynthesizer;
@protocol AVSpeechSynthesizerDelegate <NSObject>
@optional
- (void)speechSynthesizer:(AVSpeechSynthesizer *)synthesizer didStartSpeechUtterance:(AVSpeechUtterance *)utterance NS_SWIFT_NAME(speechSynthesizer(_:didStart:));
- (void)speechSynthesizer:(AVSpeechSynthesizer *)synthesizer didFinishSpeechUtterance:(AVSpeechUtterance *)utterance NS_SWIFT_NAME(speechSynthesizer(_:didFinish:));
- (void)speechSynthesizer:(AVSpeechSynthesizer *)synthesizer didCancelSpeechUtterance:(AVSpeechUtterance *)utterance NS_SWIFT_NAME(speechSynthesizer(_:didCancel:));
@end
@interface AVSpeechSynthesizer : NSObject
@property(nonatomic, weak, nullable) id<AVSpeechSynthesizerDelegate> delegate;
@property(nonatomic, readonly, getter=isSpeaking) BOOL speaking;
@property(nonatomic, readonly, getter=isPaused) BOOL paused;
- (void)speakUtterance:(AVSpeechUtterance *)utterance NS_SWIFT_NAME(speak(_:));
- (BOOL)stopSpeakingAtBoundary:(AVSpeechBoundary)boundary NS_SWIFT_NAME(stopSpeaking(at:));
@end

// MARK: Camera. There is none: no devices are found, and access is denied.
typedef NS_ENUM(NSInteger, AVAuthorizationStatus) { AVAuthorizationStatusNotDetermined, AVAuthorizationStatusRestricted, AVAuthorizationStatusDenied, AVAuthorizationStatusAuthorized };
typedef NS_ENUM(NSInteger, AVCaptureVideoOrientation) { AVCaptureVideoOrientationPortrait = 1, AVCaptureVideoOrientationPortraitUpsideDown, AVCaptureVideoOrientationLandscapeRight, AVCaptureVideoOrientationLandscapeLeft };
typedef NS_ENUM(NSInteger, AVCaptureDevicePosition) { AVCaptureDevicePositionUnspecified, AVCaptureDevicePositionBack, AVCaptureDevicePositionFront } NS_SWIFT_NAME(AVCaptureDevice.Position);
typedef NS_ENUM(NSInteger, AVCaptureFocusMode) { AVCaptureFocusModeLocked, AVCaptureFocusModeAutoFocus, AVCaptureFocusModeContinuousAutoFocus } NS_SWIFT_NAME(AVCaptureDevice.FocusMode);
typedef NS_ENUM(NSInteger, AVCaptureExposureMode) { AVCaptureExposureModeLocked, AVCaptureExposureModeAutoExpose, AVCaptureExposureModeContinuousAutoExposure, AVCaptureExposureModeCustom } NS_SWIFT_NAME(AVCaptureDevice.ExposureMode);
typedef NS_ENUM(NSInteger, AVCaptureWhiteBalanceMode) { AVCaptureWhiteBalanceModeLocked, AVCaptureWhiteBalanceModeAutoWhiteBalance, AVCaptureWhiteBalanceModeContinuousAutoWhiteBalance } NS_SWIFT_NAME(AVCaptureDevice.WhiteBalanceMode);
typedef NS_ENUM(NSInteger, AVCaptureFlashMode) { AVCaptureFlashModeOff, AVCaptureFlashModeOn, AVCaptureFlashModeAuto } NS_SWIFT_NAME(AVCaptureDevice.FlashMode);
typedef NS_ENUM(NSInteger, AVCaptureTorchMode) { AVCaptureTorchModeOff, AVCaptureTorchModeOn, AVCaptureTorchModeAuto } NS_SWIFT_NAME(AVCaptureDevice.TorchMode);
typedef NS_ENUM(NSInteger, AVCaptureVideoStabilizationMode) { AVCaptureVideoStabilizationModeOff, AVCaptureVideoStabilizationModeStandard, AVCaptureVideoStabilizationModeCinematic, AVCaptureVideoStabilizationModeCinematicExtended, AVCaptureVideoStabilizationModeAuto = -1 };
typedef NS_ENUM(NSInteger, AVCapturePhotoQualityPrioritization) { AVCapturePhotoQualityPrioritizationSpeed = 1, AVCapturePhotoQualityPrioritizationBalanced, AVCapturePhotoQualityPrioritizationQuality };
typedef NS_ENUM(NSInteger, AVCaptureSessionInterruptionReason) { AVCaptureSessionInterruptionReasonVideoDeviceNotAvailableInBackground = 1, AVCaptureSessionInterruptionReasonAudioDeviceInUseByAnotherClient,
  AVCaptureSessionInterruptionReasonVideoDeviceInUseByAnotherClient, AVCaptureSessionInterruptionReasonVideoDeviceNotAvailableWithMultipleForegroundApps, AVCaptureSessionInterruptionReasonVideoDeviceNotAvailableDueToSystemPressure };
FOUNDATION_EXPORT AVCaptureSessionPreset const AVCaptureSessionPresetPhoto, AVCaptureSessionPresetHigh, AVCaptureSessionPresetMedium, AVCaptureSessionPresetLow, AVCaptureSessionPreset640x480 NS_SWIFT_NAME(vga640x480),
    AVCaptureSessionPreset1280x720 NS_SWIFT_NAME(hd1280x720), AVCaptureSessionPreset1920x1080 NS_SWIFT_NAME(hd1920x1080), AVCaptureSessionPreset3840x2160 NS_SWIFT_NAME(hd4K3840x2160), AVCaptureSessionPresetInputPriority;
FOUNDATION_EXPORT AVCaptureDeviceType const AVCaptureDeviceTypeBuiltInWideAngleCamera, AVCaptureDeviceTypeBuiltInUltraWideCamera, AVCaptureDeviceTypeBuiltInTelephotoCamera, AVCaptureDeviceTypeBuiltInDualCamera,
    AVCaptureDeviceTypeBuiltInDualWideCamera, AVCaptureDeviceTypeBuiltInTripleCamera, AVCaptureDeviceTypeBuiltInTrueDepthCamera;
FOUNDATION_EXPORT AVMetadataObjectType const AVMetadataObjectTypeQRCode NS_SWIFT_NAME(qr), AVMetadataObjectTypeEAN13Code NS_SWIFT_NAME(ean13), AVMetadataObjectTypeFace NS_SWIFT_NAME(face);
FOUNDATION_EXPORT NSString *const AVCaptureSessionRuntimeErrorNotification, *const AVCaptureSessionDidStartRunningNotification, *const AVCaptureSessionDidStopRunningNotification, *const AVCaptureSessionWasInterruptedNotification,
    *const AVCaptureSessionInterruptionEndedNotification, *const AVCaptureSessionInterruptionReasonKey, *const AVCaptureSessionErrorKey, *const AVCaptureDeviceSubjectAreaDidChangeNotification;
@interface AVFrameRateRange : NSObject
@property(nonatomic, readonly) Float64 minFrameRate, maxFrameRate;
@property(nonatomic, readonly) CMTime minFrameDuration, maxFrameDuration;
@end
NS_SWIFT_NAME(AVCaptureDevice.Format)
@interface AVCaptureDeviceFormat : NSObject
@property(nonatomic, readonly) CGFloat videoZoomFactorUpscaleThreshold;
@property(nonatomic, readonly, getter=isAutoVideoFrameRateSupported) BOOL autoVideoFrameRateSupported;
@property(nonatomic, readonly) AVMediaType mediaType;
@property(nonatomic, readonly) CMFormatDescriptionRef formatDescription;
@property(nonatomic, readonly) NSArray<AVFrameRateRange *> *videoSupportedFrameRateRanges;
@property(nonatomic, readonly) CGFloat videoMaxZoomFactor;
@property(nonatomic, readonly) NSArray<NSNumber *> *secondaryNativeResolutionZoomFactors;
@property(nonatomic, readonly) float videoFieldOfView;
@property(nonatomic, readonly) NSArray<NSValue *> *supportedMaxPhotoDimensionsValues NS_REFINED_FOR_SWIFT;
@property(nonatomic, readonly, getter=isMultiCamSupported) BOOL multiCamSupported;
@property(nonatomic, readonly, getter=isCenterStageSupported) BOOL centerStageSupported;
@property(nonatomic, readonly, getter=isVideoHDRSupported) BOOL videoHDRSupported;
@property(nonatomic, readonly) CMVideoDimensions highResolutionStillImageDimensions;
@property(nonatomic, readonly, getter=isHighPhotoQualitySupported) BOOL highPhotoQualitySupported;
- (BOOL)isVideoStabilizationModeSupported:(AVCaptureVideoStabilizationMode)mode;
@end
typedef NS_ENUM(NSInteger, AVCaptureCenterStageControlMode) { AVCaptureCenterStageControlModeUser, AVCaptureCenterStageControlModeApp, AVCaptureCenterStageControlModeCooperative } NS_SWIFT_NAME(AVCaptureDevice.CenterStageControlMode);
@class AVCaptureDevice;
typedef NS_ENUM(NSInteger, AVCaptureSystemUserInterface) { AVCaptureSystemUserInterfaceVideoEffects = 1, AVCaptureSystemUserInterfaceMicrophoneModes = 2 } NS_SWIFT_NAME(AVCaptureDevice.SystemUserInterface);
@interface AVCaptureDevice : NSObject
@property(nonatomic, getter=isAutoVideoFrameRateEnabled) BOOL autoVideoFrameRateEnabled;
/// The system has no such panels, so nothing shows.
+ (void)showSystemUserInterface:(AVCaptureSystemUserInterface)systemUserInterface NS_SWIFT_NAME(showSystemUserInterface(_:));
@property(class, nonatomic) AVCaptureCenterStageControlMode centerStageControlMode;
@property(class, nonatomic, getter=isCenterStageEnabled) BOOL centerStageEnabled;
+ (NSArray<AVCaptureDevice *> *)devices;
+ (NSArray<AVCaptureDevice *> *)devicesWithMediaType:(AVMediaType)mediaType;
+ (nullable AVCaptureDevice *)defaultDeviceWithMediaType:(AVMediaType)mediaType NS_SWIFT_NAME(default(for:));
+ (nullable AVCaptureDevice *)defaultDeviceWithDeviceType:(AVCaptureDeviceType)deviceType mediaType:(nullable AVMediaType)mediaType position:(AVCaptureDevicePosition)position NS_SWIFT_NAME(default(_:for:position:));
+ (AVAuthorizationStatus)authorizationStatusForMediaType:(AVMediaType)mediaType NS_SWIFT_NAME(authorizationStatus(for:));
+ (void)requestAccessForMediaType:(AVMediaType)mediaType completionHandler:(void (^)(BOOL granted))handler NS_SWIFT_NAME(requestAccess(for:completionHandler:));
@property(nonatomic, readonly) NSString *uniqueID, *localizedName;
@property(nonatomic, readonly) AVCaptureDevicePosition position;
@property(nonatomic, readonly) AVCaptureDeviceType deviceType;
@property(nonatomic, readonly, getter=isVirtualDevice) BOOL virtualDevice;
@property(nonatomic, readonly) NSArray<AVCaptureDevice *> *constituentDevices;
@property(nonatomic, readonly) NSArray<NSNumber *> *virtualDeviceSwitchOverVideoZoomFactors;
@property(nonatomic, readonly) NSArray<AVCaptureDeviceFormat *> *formats;
@property(nonatomic) AVCaptureDeviceFormat *activeFormat;
@property(nonatomic) CMTime activeVideoMinFrameDuration, activeVideoMaxFrameDuration;
@property(nonatomic, readonly) BOOL hasFlash, hasTorch;
@property(nonatomic, readonly, getter=isFlashAvailable) BOOL flashAvailable;
@property(nonatomic, readonly, getter=isTorchAvailable) BOOL torchAvailable;
@property(nonatomic, readonly, getter=isTorchActive) BOOL torchActive;
@property(nonatomic) AVCaptureFlashMode flashMode;
@property(nonatomic) AVCaptureTorchMode torchMode;
@property(nonatomic) AVCaptureFocusMode focusMode;
@property(nonatomic) AVCaptureExposureMode exposureMode;
@property(nonatomic) AVCaptureWhiteBalanceMode whiteBalanceMode;
@property(nonatomic) CGPoint focusPointOfInterest, exposurePointOfInterest;
@property(nonatomic, readonly, getter=isFocusPointOfInterestSupported) BOOL focusPointOfInterestSupported;
@property(nonatomic, readonly, getter=isExposurePointOfInterestSupported) BOOL exposurePointOfInterestSupported;
@property(nonatomic, readonly, getter=isAdjustingFocus) BOOL adjustingFocus;
@property(nonatomic, readonly, getter=isAdjustingExposure) BOOL adjustingExposure;
@property(nonatomic, readonly) float exposureTargetBias, minExposureTargetBias, maxExposureTargetBias;
@property(nonatomic) CGFloat videoZoomFactor;
@property(nonatomic, readonly) CGFloat minAvailableVideoZoomFactor, maxAvailableVideoZoomFactor, dualCameraSwitchOverVideoZoomFactor;
@property(nonatomic, getter=isSubjectAreaChangeMonitoringEnabled) BOOL subjectAreaChangeMonitoringEnabled;
@property(nonatomic) BOOL automaticallyAdjustsVideoHDREnabled;
@property(nonatomic, getter=isVideoHDREnabled) BOOL videoHDREnabled;
@property(nonatomic, readonly, getter=isLowLightBoostSupported) BOOL lowLightBoostSupported;
@property(nonatomic) BOOL automaticallyEnablesLowLightBoostWhenAvailable;
@property(nonatomic, readonly, getter=isSmoothAutoFocusSupported) BOOL smoothAutoFocusSupported;
@property(nonatomic, getter=isSmoothAutoFocusEnabled) BOOL smoothAutoFocusEnabled;
- (BOOL)supportsAVCaptureSessionPreset:(AVCaptureSessionPreset)preset;
- (BOOL)lockForConfiguration:(NSError *_Nullable *_Nullable)outError;
- (void)unlockForConfiguration;
- (BOOL)isFlashModeSupported:(AVCaptureFlashMode)mode;
- (BOOL)isTorchModeSupported:(AVCaptureTorchMode)mode;
- (BOOL)setTorchModeOnWithLevel:(float)level error:(NSError *_Nullable *_Nullable)outError;
- (BOOL)isFocusModeSupported:(AVCaptureFocusMode)mode;
- (BOOL)isExposureModeSupported:(AVCaptureExposureMode)mode;
- (BOOL)isWhiteBalanceModeSupported:(AVCaptureWhiteBalanceMode)mode;
- (void)setExposureTargetBias:(float)bias completionHandler:(nullable void (^)(CMTime syncTime))handler;
- (void)rampToVideoZoomFactor:(CGFloat)factor withRate:(float)rate;
- (void)cancelVideoZoomRamp;
@end
NS_SWIFT_NAME(AVCaptureDevice.DiscoverySession)
@interface AVCaptureDeviceDiscoverySession : NSObject
+ (instancetype)discoverySessionWithDeviceTypes:(NSArray<AVCaptureDeviceType> *)deviceTypes mediaType:(nullable AVMediaType)mediaType position:(AVCaptureDevicePosition)position;
@property(nonatomic, readonly) NSArray<AVCaptureDevice *> *devices;
@end
@class AVCaptureInput;
NS_SWIFT_NAME(AVCaptureInput.Port)
@interface AVCaptureInputPort : NSObject
@property(nonatomic, readonly) AVMediaType mediaType;
@property(nonatomic, readonly, nullable) AVCaptureInput *input;
@property(nonatomic, readonly, nullable) AVCaptureDeviceType sourceDeviceType;
@property(nonatomic, readonly) AVCaptureDevicePosition sourceDevicePosition;
@end
@interface AVCaptureInput : NSObject
@property(nonatomic, readonly) NSArray<AVCaptureInputPort *> *ports;
@end
@interface AVCaptureDeviceInput : AVCaptureInput
+ (nullable instancetype)deviceInputWithDevice:(AVCaptureDevice *)device error:(NSError *_Nullable *_Nullable)outError;
- (nullable instancetype)initWithDevice:(AVCaptureDevice *)device error:(NSError *_Nullable *_Nullable)outError;
@property(nonatomic) CMTime videoMinFrameDurationOverride;
@property(nonatomic, readonly) AVCaptureDevice *device;
- (NSArray<AVCaptureInputPort *> *)portsWithMediaType:(nullable AVMediaType)mediaType sourceDeviceType:(nullable AVCaptureDeviceType)sourceDeviceType sourceDevicePosition:(AVCaptureDevicePosition)sourceDevicePosition NS_SWIFT_NAME(ports(for:sourceDeviceType:sourceDevicePosition:));
@end
@class AVCaptureOutput, AVCaptureVideoPreviewLayer;
@interface AVCaptureConnection : NSObject
- (instancetype)initWithInputPorts:(NSArray<AVCaptureInputPort *> *)ports output:(AVCaptureOutput *)output;
- (instancetype)initWithInputPort:(AVCaptureInputPort *)port videoPreviewLayer:(AVCaptureVideoPreviewLayer *)layer;
@property(nonatomic, readonly) NSArray<AVCaptureInputPort *> *inputPorts;
@property(nonatomic, readonly, nullable) AVCaptureOutput *output;
@property(nonatomic, readonly, nullable) AVCaptureVideoPreviewLayer *videoPreviewLayer;
@property(nonatomic) CGFloat videoRotationAngle;
- (BOOL)isVideoRotationAngleSupported:(CGFloat)angle;
@property(nonatomic, getter=isEnabled) BOOL enabled;
@property(nonatomic, readonly, getter=isActive) BOOL active;
@property(nonatomic, readonly, getter=isVideoOrientationSupported) BOOL supportsVideoOrientation;
@property(nonatomic) AVCaptureVideoOrientation videoOrientation;
@property(nonatomic, readonly, getter=isVideoMirroringSupported) BOOL supportsVideoMirroring;
@property(nonatomic, getter=isVideoMirrored) BOOL videoMirrored;
@property(nonatomic) BOOL automaticallyAdjustsVideoMirroring;
@property(nonatomic, readonly, getter=isVideoStabilizationSupported) BOOL supportsVideoStabilization;
@property(nonatomic) AVCaptureVideoStabilizationMode preferredVideoStabilizationMode;
@property(nonatomic, readonly) AVCaptureVideoStabilizationMode activeVideoStabilizationMode;
@end
@interface AVCaptureOutput : NSObject
@property(nonatomic, readonly) NSArray<AVCaptureConnection *> *connections;
- (nullable AVCaptureConnection *)connectionWithMediaType:(AVMediaType)mediaType NS_SWIFT_NAME(connection(with:));
@end
@class AVCaptureVideoPreviewLayer;
@interface AVCaptureSession : NSObject
- (BOOL)canSetSessionPreset:(AVCaptureSessionPreset)preset;
@property(nonatomic, copy) AVCaptureSessionPreset sessionPreset;
@property(nonatomic, readonly) NSArray<__kindof AVCaptureInput *> *inputs;
@property(nonatomic, readonly) NSArray<__kindof AVCaptureOutput *> *outputs;
@property(nonatomic, readonly, getter=isRunning) BOOL running;
@property(nonatomic, readonly, getter=isInterrupted) BOOL interrupted;
@property(nonatomic) BOOL usesApplicationAudioSession, automaticallyConfiguresApplicationAudioSession, automaticallyConfiguresCaptureDeviceForWideColor;
- (BOOL)canAddInput:(AVCaptureInput *)input;
- (void)addInput:(AVCaptureInput *)input;
- (void)removeInput:(AVCaptureInput *)input;
- (BOOL)canAddOutput:(AVCaptureOutput *)output;
- (void)addOutput:(AVCaptureOutput *)output;
- (void)removeOutput:(AVCaptureOutput *)output;
- (void)addInputWithNoConnections:(AVCaptureInput *)input;
- (void)addOutputWithNoConnections:(AVCaptureOutput *)output;
@property(nonatomic, readonly) NSArray<AVCaptureConnection *> *connections;
- (BOOL)canAddConnection:(AVCaptureConnection *)connection;
- (void)addConnection:(AVCaptureConnection *)connection;
- (void)removeConnection:(AVCaptureConnection *)connection;
@property(nonatomic, readonly) float hardwareCost;
@property(nonatomic, readonly, getter=isMultitaskingCameraAccessSupported) BOOL multitaskingCameraAccessSupported;
@property(nonatomic, getter=isMultitaskingCameraAccessEnabled) BOOL multitaskingCameraAccessEnabled;
- (void)beginConfiguration;
- (void)commitConfiguration;
- (void)startRunning;
- (void)stopRunning;
@end
/// Several cameras at once. No device here can, as on older phones.
@interface AVCaptureMultiCamSession : AVCaptureSession
@property(class, nonatomic, readonly, getter=isMultiCamSupported) BOOL multiCamSupported;
@property(nonatomic, readonly) float systemPressureCost;
@end
@protocol AVCaptureVideoDataOutputSampleBufferDelegate <NSObject>
@optional
- (void)captureOutput:(AVCaptureOutput *)output didOutputSampleBuffer:(CMSampleBufferRef)sampleBuffer fromConnection:(AVCaptureConnection *)connection NS_SWIFT_NAME(captureOutput(_:didOutput:from:));
- (void)captureOutput:(AVCaptureOutput *)output didDropSampleBuffer:(CMSampleBufferRef)sampleBuffer fromConnection:(AVCaptureConnection *)connection NS_SWIFT_NAME(captureOutput(_:didDrop:from:));
@end
@protocol AVCaptureAudioDataOutputSampleBufferDelegate <NSObject>
@optional
- (void)captureOutput:(AVCaptureOutput *)output didOutputSampleBuffer:(CMSampleBufferRef)sampleBuffer fromConnection:(AVCaptureConnection *)connection NS_SWIFT_NAME(captureOutput(_:didOutput:from:));
@end
@interface AVCaptureVideoDataOutput : AVCaptureOutput
@property(nonatomic, copy, null_resettable) NSDictionary<NSString *, id> *videoSettings;
@property(nonatomic) BOOL alwaysDiscardsLateVideoFrames;
@property(nonatomic, readonly) NSArray<NSNumber *> *availableVideoCVPixelFormatTypes NS_REFINED_FOR_SWIFT;
@property(nonatomic, readonly, nullable) id<AVCaptureVideoDataOutputSampleBufferDelegate> sampleBufferDelegate;
- (void)setSampleBufferDelegate:(nullable id<AVCaptureVideoDataOutputSampleBufferDelegate>)delegate queue:(nullable dispatch_queue_t)queue;
- (nullable NSDictionary<NSString *, id> *)recommendedVideoSettingsForAssetWriterWithOutputFileType:(AVFileType)outputFileType NS_SWIFT_NAME(recommendedVideoSettingsForAssetWriter(writingTo:));
- (nullable NSDictionary<NSString *, id> *)recommendedVideoSettingsForVideoCodecType:(AVVideoCodecType)videoCodecType assetWriterOutputFileType:(AVFileType)outputFileType NS_SWIFT_NAME(recommendedVideoSettings(forVideoCodecType:assetWriterOutputFileType:));
@end
@interface AVCaptureAudioDataOutput : AVCaptureOutput
@property(nonatomic, readonly, nullable) id<AVCaptureAudioDataOutputSampleBufferDelegate> sampleBufferDelegate;
- (void)setSampleBufferDelegate:(nullable id<AVCaptureAudioDataOutputSampleBufferDelegate>)delegate queue:(nullable dispatch_queue_t)queue;
- (nullable NSDictionary<NSString *, id> *)recommendedAudioSettingsForAssetWriterWithOutputFileType:(AVFileType)outputFileType NS_SWIFT_NAME(recommendedAudioSettingsForAssetWriter(writingTo:));
@end
@interface AVMetadataObject : NSObject
@property(readonly) CMTime time;
@property(readonly) CGRect bounds;
@property(readonly) AVMetadataObjectType type;
@end
@interface AVMetadataMachineReadableCodeObject : AVMetadataObject
@property(readonly) NSArray<NSDictionary *> *corners;
@property(readonly, nullable) NSString *stringValue;
@end
@protocol AVCaptureMetadataOutputObjectsDelegate <NSObject>
@optional
- (void)captureOutput:(AVCaptureOutput *)output didOutputMetadataObjects:(NSArray<__kindof AVMetadataObject *> *)metadataObjects fromConnection:(AVCaptureConnection *)connection NS_SWIFT_NAME(metadataOutput(_:didOutput:from:));
@end
@interface AVCaptureMetadataOutput : AVCaptureOutput
@property(nonatomic, readonly, nullable) id<AVCaptureMetadataOutputObjectsDelegate> metadataObjectsDelegate;
@property(nonatomic, readonly) NSArray<AVMetadataObjectType> *availableMetadataObjectTypes;
@property(nonatomic, copy, null_resettable) NSArray<AVMetadataObjectType> *metadataObjectTypes;
@property(nonatomic) CGRect rectOfInterest;
- (void)setMetadataObjectsDelegate:(nullable id<AVCaptureMetadataOutputObjectsDelegate>)delegate queue:(nullable dispatch_queue_t)queue;
@end
@interface AVCapturePhotoSettings : NSObject <NSCopying>
+ (instancetype)photoSettings;
+ (instancetype)photoSettingsWithFormat:(nullable NSDictionary<NSString *, id> *)format;
@property(readonly) int64_t uniqueID;
@property(readonly, copy, nullable) NSDictionary<NSString *, id> *format;
@property(nonatomic) AVCaptureFlashMode flashMode;
@property(nonatomic) AVCapturePhotoQualityPrioritization photoQualityPrioritization;
@property(nonatomic, getter=isHighResolutionPhotoEnabled) BOOL highResolutionPhotoEnabled;
@property(nonatomic, copy, nullable) NSDictionary<NSString *, id> *previewPhotoFormat;
@property(nonatomic) CMVideoDimensions maxPhotoDimensions;
@property(nonatomic, readonly) NSArray<NSNumber *> *availablePreviewPhotoPixelFormatTypes;
@end
@interface AVCaptureResolvedPhotoSettings : NSObject
@property(readonly) int64_t uniqueID;
@end
@interface AVCapturePhoto : NSObject
@property(readonly) CMTime timestamp;
@property(readonly) NSDictionary<NSString *, id> *metadata;
@property(readonly, nullable) CVPixelBufferRef pixelBuffer, previewPixelBuffer;
- (nullable NSData *)fileDataRepresentation;
- (nullable CGImageRef)CGImageRepresentation NS_SWIFT_NAME(cgImageRepresentation());
@end
@class AVCapturePhotoOutput;
@protocol AVCapturePhotoCaptureDelegate <NSObject>
@optional
- (void)captureOutput:(AVCapturePhotoOutput *)output willBeginCaptureForResolvedSettings:(AVCaptureResolvedPhotoSettings *)resolvedSettings NS_SWIFT_NAME(photoOutput(_:willBeginCaptureFor:));
- (void)captureOutput:(AVCapturePhotoOutput *)output willCapturePhotoForResolvedSettings:(AVCaptureResolvedPhotoSettings *)resolvedSettings NS_SWIFT_NAME(photoOutput(_:willCapturePhotoFor:));
- (void)captureOutput:(AVCapturePhotoOutput *)output didFinishProcessingPhoto:(AVCapturePhoto *)photo error:(nullable NSError *)error NS_SWIFT_NAME(photoOutput(_:didFinishProcessingPhoto:error:));
- (void)captureOutput:(AVCapturePhotoOutput *)output didFinishCaptureForResolvedSettings:(AVCaptureResolvedPhotoSettings *)resolvedSettings error:(nullable NSError *)error NS_SWIFT_NAME(photoOutput(_:didFinishCaptureFor:error:));
@end
@interface AVCapturePhotoOutput : AVCaptureOutput
@property(nonatomic, readonly) NSArray<AVVideoCodecType> *availablePhotoCodecTypes;
@property(nonatomic, readonly) NSArray<NSNumber *> *supportedFlashModes;
@property(nonatomic, readonly) BOOL isFlashScene;
@property(nonatomic) AVCapturePhotoQualityPrioritization maxPhotoQualityPrioritization;
@property(nonatomic, getter=isHighResolutionCaptureEnabled) BOOL highResolutionCaptureEnabled;
@property(nonatomic) CMVideoDimensions maxPhotoDimensions;
- (void)capturePhotoWithSettings:(AVCapturePhotoSettings *)settings delegate:(id<AVCapturePhotoCaptureDelegate>)delegate NS_SWIFT_NAME(capturePhoto(with:delegate:));
@end
@interface AVCaptureVideoPreviewLayer : CALayer
+ (instancetype)layerWithSession:(AVCaptureSession *)session;
- (instancetype)initWithSession:(AVCaptureSession *)session;
@property(nonatomic, strong, nullable) AVCaptureSession *session;
@property(nonatomic, readonly, nullable) AVCaptureConnection *connection;
@property(copy) AVLayerVideoGravity videoGravity;
- (void)setSessionWithNoConnection:(AVCaptureSession *)session;
- (CGPoint)captureDevicePointOfInterestForPoint:(CGPoint)pointInLayer NS_SWIFT_NAME(captureDevicePointConverted(fromLayerPoint:));
- (CGPoint)pointForCaptureDevicePointOfInterest:(CGPoint)point NS_SWIFT_NAME(layerPointConverted(fromCaptureDevicePoint:));
@property(nonatomic, readonly, getter=isPreviewing) BOOL previewing;
@end
NS_ASSUME_NONNULL_END
