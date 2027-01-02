// What Objective-C code calls where Swift has an init or an argument that can be left out. build-frameworks.py writes the header's categories from this.
// In Objective-C, so that a subclass gets one of its own kind.
#import <Foundation/Foundation.h>
NS_ASSUME_NONNULL_BEGIN
// As in Core Media's header, which the build may still have to make
typedef struct { int64_t value; int32_t timescale; uint32_t flags; int64_t epoch; } CMTime;
typedef struct { CMTime start, duration; } CMTimeRange;
typedef const void *CMFormatDescriptionRef;
extern const CMTimeRange kCMTimeRangeInvalid;
typedef NSString *AVMediaType, *AVFileType, *AVCaptureDeviceType;
typedef NSInteger AVCaptureDevicePosition;
typedef NSUInteger AVAudioPlayerNodeBufferOptions;
@class AVAudioTime;
typedef void (^AVAudioNodeCompletionHandler)(void);
#define CLASSES(...) @class __VA_ARGS__;
CLASSES(AVAssetTrack, AVCaptureDevice, AVCaptureSession)
#define CLASS(name) @interface name : NSObject @end
CLASS(AVAsset) CLASS(AVURLAsset) CLASS(AVPlayer) CLASS(AVQueuePlayer) CLASS(AVPlayerItem) CLASS(AVPlayerLooper) CLASS(AVAssetImageGenerator) CLASS(AVAssetReader) CLASS(AVAssetReaderTrackOutput)
CLASS(AVAssetReaderAudioMixOutput) CLASS(AVAssetReaderVideoCompositionOutput) CLASS(AVAssetWriterInput) CLASS(AVAssetWriterInputPixelBufferAdaptor) CLASS(AVAssetExportSession)
CLASS(AVMutableComposition) CLASS(AVMutableVideoComposition) CLASS(AVMutableVideoCompositionInstruction) CLASS(AVMutableVideoCompositionLayerInstruction) CLASS(AVMutableAudioMix)
CLASS(AVMutableAudioMixInputParameters) CLASS(AVMutableMetadataItem) CLASS(AVSpeechUtterance) CLASS(AVSpeechSynthesisVoice) CLASS(AVCaptureDeviceInput) CLASS(AVCaptureDeviceDiscoverySession)
CLASS(AVCaptureVideoPreviewLayer) CLASS(AVCapturePhotoSettings) CLASS(AVAudioPCMBuffer) CLASS(AVAudioPlayerNode) CLASS(AVAudioSession)
@interface NSObject (Swift)
- (id)initWithURL:(NSURL *)u;
- (BOOL)setActive:(BOOL)a withOptions:(NSUInteger)o error:(NSError **)e;
- (id)initWithURL:(NSURL *)u options:(nullable NSDictionary *)o;
- (id)initWithPlayerItem:(nullable AVPlayerItem *)i;
- (id)initWithItems:(NSArray *)i;
- (id)initWithAsset:(AVAsset *)a;
- (id)initWithAsset:(AVAsset *)a automaticallyLoadedAssetKeys:(nullable NSArray *)k;
- (id)initWithAsset:(AVAsset *)a error:(NSError **)e;
- (id)initWithAsset:(AVAsset *)a presetName:(NSString *)n;
- (id)initWithPlayer:(AVQueuePlayer *)p templateItem:(AVPlayerItem *)i timeRange:(CMTimeRange)r;
- (id)initWithTrack:(AVAssetTrack *)t outputSettings:(nullable NSDictionary *)s;
- (id)initWithAudioTracks:(NSArray *)t audioSettings:(nullable NSDictionary *)s;
- (id)initWithVideoTracks:(NSArray *)t videoSettings:(nullable NSDictionary *)s;
- (id)initWithMediaType:(AVMediaType)t outputSettings:(nullable NSDictionary *)s sourceFormatHint:(nullable CMFormatDescriptionRef)h;
- (id)initWithAssetWriterInput:(AVAssetWriterInput *)i sourcePixelBufferAttributes:(nullable NSDictionary *)a;
- (id)initWithString:(NSString *)s;
- (id)initWithAttributedString:(NSAttributedString *)s;
- (id)initWithLanguage:(nullable NSString *)l;
- (id)initWithIdentifier:(NSString *)i;
- (id)initWithDevice:(AVCaptureDevice *)d error:(NSError **)e;
- (id)initWithDeviceTypes:(NSArray *)d mediaType:(nullable AVMediaType)t position:(AVCaptureDevicePosition)p;
- (id)initWithSession:(AVCaptureSession *)s;
- (id)initWithSessionWithNoConnection:(AVCaptureSession *)s;
- (void)scheduleBuffer:(AVAudioPCMBuffer *)b atTime:(nullable AVAudioTime *)t options:(AVAudioPlayerNodeBufferOptions)o completionHandler:(nullable AVAudioNodeCompletionHandler)h;
@end
// header

@implementation AVAsset (ObjC)
+ (instancetype)assetWithURL:(NSURL *)URL { return [[self == AVAsset.self ? (id)AVURLAsset.self : self alloc] initWithURL:URL options:nil]; }
@end
@implementation AVURLAsset (ObjC)
+ (instancetype)URLAssetWithURL:(NSURL *)URL options:(nullable NSDictionary<NSString *, id> *)options { return [[self alloc] initWithURL:URL options:options]; }
@end
@implementation AVPlayer (ObjC)
+ (instancetype)playerWithURL:(NSURL *)URL { return [[self alloc] initWithURL:URL]; }
+ (instancetype)playerWithPlayerItem:(nullable AVPlayerItem *)item { return [[self alloc] initWithPlayerItem:item]; }
@end
@implementation AVQueuePlayer (ObjC)
+ (instancetype)queuePlayerWithItems:(NSArray<AVPlayerItem *> *)items { return [[self alloc] initWithItems:items]; }
@end
@implementation AVPlayerItem (ObjC)
+ (instancetype)playerItemWithURL:(NSURL *)URL { return [[self alloc] initWithURL:URL]; }
+ (instancetype)playerItemWithAsset:(AVAsset *)asset { return [[self alloc] initWithAsset:asset automaticallyLoadedAssetKeys:nil]; }
+ (instancetype)playerItemWithAsset:(AVAsset *)asset automaticallyLoadedAssetKeys:(nullable NSArray<NSString *> *)keys { return [[self alloc] initWithAsset:asset automaticallyLoadedAssetKeys:keys]; }
- (instancetype)initWithAsset:(AVAsset *)asset { return [self initWithAsset:asset automaticallyLoadedAssetKeys:nil]; }
@end
@implementation AVPlayerLooper (ObjC)
+ (instancetype)playerLooperWithPlayer:(AVQueuePlayer *)player templateItem:(AVPlayerItem *)item timeRange:(CMTimeRange)range { return [[self alloc] initWithPlayer:player templateItem:item timeRange:range]; }
+ (instancetype)playerLooperWithPlayer:(AVQueuePlayer *)player templateItem:(AVPlayerItem *)item { return [[self alloc] initWithPlayer:player templateItem:item timeRange:kCMTimeRangeInvalid]; }
@end
@implementation AVAssetImageGenerator (ObjC)
+ (instancetype)assetImageGeneratorWithAsset:(AVAsset *)asset { return [[self alloc] initWithAsset:asset]; }
@end
@implementation AVAssetReader (ObjC)
+ (nullable instancetype)assetReaderWithAsset:(AVAsset *)asset error:(NSError *_Nullable *_Nullable)outError { return [[self alloc] initWithAsset:asset error:outError]; }
@end
@implementation AVAssetReaderTrackOutput (ObjC)
+ (instancetype)assetReaderTrackOutputWithTrack:(AVAssetTrack *)track outputSettings:(nullable NSDictionary<NSString *, id> *)settings { return [[self alloc] initWithTrack:track outputSettings:settings]; }
@end
@implementation AVAssetReaderAudioMixOutput (ObjC)
+ (instancetype)assetReaderAudioMixOutputWithAudioTracks:(NSArray<AVAssetTrack *> *)tracks audioSettings:(nullable NSDictionary<NSString *, id> *)settings { return [[self alloc] initWithAudioTracks:tracks audioSettings:settings]; }
@end
@implementation AVAssetReaderVideoCompositionOutput (ObjC)
+ (instancetype)assetReaderVideoCompositionOutputWithVideoTracks:(NSArray<AVAssetTrack *> *)tracks videoSettings:(nullable NSDictionary<NSString *, id> *)settings { return [[self alloc] initWithVideoTracks:tracks videoSettings:settings]; }
@end
@implementation AVAssetWriterInput (ObjC)
+ (instancetype)assetWriterInputWithMediaType:(AVMediaType)type outputSettings:(nullable NSDictionary<NSString *, id> *)settings { return [[self alloc] initWithMediaType:type outputSettings:settings sourceFormatHint:NULL]; }
+ (instancetype)assetWriterInputWithMediaType:(AVMediaType)type outputSettings:(nullable NSDictionary<NSString *, id> *)settings sourceFormatHint:(nullable CMFormatDescriptionRef)hint { return [[self alloc] initWithMediaType:type outputSettings:settings sourceFormatHint:hint]; }
- (instancetype)initWithMediaType:(AVMediaType)type outputSettings:(nullable NSDictionary<NSString *, id> *)settings { return [self initWithMediaType:type outputSettings:settings sourceFormatHint:NULL]; }
@end
@implementation AVAssetWriterInputPixelBufferAdaptor (ObjC)
+ (instancetype)assetWriterInputPixelBufferAdaptorWithAssetWriterInput:(AVAssetWriterInput *)input sourcePixelBufferAttributes:(nullable NSDictionary<NSString *, id> *)attributes { return [[self alloc] initWithAssetWriterInput:input sourcePixelBufferAttributes:attributes]; }
@end
@implementation AVAssetExportSession (ObjC)
+ (nullable instancetype)exportSessionWithAsset:(AVAsset *)asset presetName:(NSString *)name { return [[self alloc] initWithAsset:asset presetName:name]; }
@end
@implementation AVMutableComposition (ObjC)
+ (instancetype)composition { return [self new]; }
@end
@implementation AVMutableVideoComposition (ObjC)
+ (instancetype)videoComposition { return [self new]; }
@end
@implementation AVMutableVideoCompositionInstruction (ObjC)
+ (instancetype)videoCompositionInstruction { return [self new]; }
@end
@implementation AVMutableVideoCompositionLayerInstruction (ObjC)
+ (instancetype)videoCompositionLayerInstruction { return [self new]; }
@end
@implementation AVMutableAudioMix (ObjC)
+ (instancetype)audioMix { return [self new]; }
@end
@implementation AVMutableAudioMixInputParameters (ObjC)
+ (instancetype)audioMixInputParameters { return [self new]; }
@end
@implementation AVMutableMetadataItem (ObjC)
+ (instancetype)metadataItem { return [self new]; }
@end
@implementation AVSpeechUtterance (ObjC)
+ (instancetype)speechUtteranceWithString:(NSString *)string { return [[self alloc] initWithString:string]; }
+ (instancetype)speechUtteranceWithAttributedString:(NSAttributedString *)string { return [[self alloc] initWithAttributedString:string]; }
@end
@implementation AVSpeechSynthesisVoice (ObjC)
+ (nullable instancetype)voiceWithLanguage:(nullable NSString *)language { return [[self alloc] initWithLanguage:language]; }
+ (nullable instancetype)voiceWithIdentifier:(NSString *)identifier { return [[self alloc] initWithIdentifier:identifier]; }
@end
@implementation AVCaptureDeviceInput (ObjC)
+ (nullable instancetype)deviceInputWithDevice:(AVCaptureDevice *)device error:(NSError *_Nullable *_Nullable)outError { return [[self alloc] initWithDevice:device error:outError]; }
@end
@implementation AVCaptureDeviceDiscoverySession (ObjC)
+ (instancetype)discoverySessionWithDeviceTypes:(NSArray<AVCaptureDeviceType> *)types mediaType:(nullable AVMediaType)type position:(AVCaptureDevicePosition)position { return [[self alloc] initWithDeviceTypes:types mediaType:type position:position]; }
@end
@implementation AVCaptureVideoPreviewLayer (ObjC)
+ (instancetype)layerWithSession:(AVCaptureSession *)session { return [[self alloc] initWithSession:session]; }
+ (instancetype)layerWithSessionWithNoConnection:(AVCaptureSession *)session { return [[self alloc] initWithSessionWithNoConnection:session]; }
@end
@implementation AVCapturePhotoSettings (ObjC)
+ (instancetype)photoSettings { return [self new]; }
@end
@implementation AVAudioPlayerNode (ObjC)
- (void)scheduleBuffer:(AVAudioPCMBuffer *)buffer completionHandler:(nullable AVAudioNodeCompletionHandler)handler { [self scheduleBuffer:buffer atTime:nil options:0 completionHandler:handler]; }
@end
@implementation AVAudioSession (ObjC)
- (BOOL)setActive:(BOOL)active error:(NSError *_Nullable *_Nullable)outError { return [self setActive:active withOptions:0 error:outError]; }
@end
NS_ASSUME_NONNULL_END
