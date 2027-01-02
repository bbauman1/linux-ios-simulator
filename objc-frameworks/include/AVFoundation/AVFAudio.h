#pragma once
// Audio buffers, formats, conversion, uncompressed files, players and the audio engine. Players keep time without a sound,
// and the engine's input never delivers a buffer: there is no microphone. Clean room, from public documentation.
#import <Foundation/Foundation.h>
#import <CoreMedia/CoreMedia.h>
#import <dispatch/dispatch.h>
NS_ASSUME_NONNULL_BEGIN
typedef uint32_t AVAudioFrameCount, AVAudioPacketCount, AVAudioChannelCount;
typedef int64_t AVAudioFramePosition;
typedef NSUInteger AVAudioNodeBus;
typedef NS_ENUM(NSUInteger, AVAudioCommonFormat) { AVAudioOtherFormat = 0, AVAudioPCMFormatFloat32 = 1, AVAudioPCMFormatFloat64 = 2, AVAudioPCMFormatInt16 = 3, AVAudioPCMFormatInt32 = 4 };

#ifdef __swift__
/// In a header that Swift reads, this is the class that Swift knows. It answers to the same messages, so Objective-C takes one for its own.
__attribute__((external_source_symbol(language="Swift", defined_in="AVFoundation", generated_declaration), objc_runtime_name("_TtC12AVFoundation13AVAudioFormat")))
@interface AVAudioFormat : NSObject
@end
#else
@interface AVAudioFormat : NSObject <NSCopying>
- (nullable instancetype)initWithCommonFormat:(AVAudioCommonFormat)format sampleRate:(double)sampleRate channels:(AVAudioChannelCount)channels interleaved:(BOOL)interleaved;
- (nullable instancetype)initStandardFormatWithSampleRate:(double)sampleRate channels:(AVAudioChannelCount)channels;
- (nullable instancetype)initWithStreamDescription:(const AudioStreamBasicDescription *)description;
- (instancetype)initWithCMAudioFormatDescription:(CMAudioFormatDescriptionRef)formatDescription NS_SWIFT_NAME(init(cmAudioFormatDescription:));
- (nullable instancetype)initWithSettings:(NSDictionary<NSString *, id> *)settings;
@property(nonatomic, readonly) AVAudioCommonFormat commonFormat;
@property(nonatomic, readonly) double sampleRate;
@property(nonatomic, readonly) AVAudioChannelCount channelCount;
@property(nonatomic, readonly, getter=isInterleaved) BOOL interleaved;
@property(nonatomic, readonly, getter=isStandard) BOOL standard;
@property(nonatomic, readonly) const AudioStreamBasicDescription *streamDescription NS_RETURNS_INNER_POINTER;
@property(nonatomic, readonly) NSDictionary<NSString *, id> *settings;
@end
#endif

@interface AVAudioBuffer : NSObject
@property(nonatomic, readonly) AVAudioFormat *format;
@property(nonatomic, readonly) const AudioBufferList *audioBufferList NS_RETURNS_INNER_POINTER;
@property(nonatomic, readonly) AudioBufferList *mutableAudioBufferList NS_RETURNS_INNER_POINTER;
@end
@interface AVAudioPCMBuffer : AVAudioBuffer
- (nullable instancetype)initWithPCMFormat:(AVAudioFormat *)format frameCapacity:(AVAudioFrameCount)frameCapacity;
@property(nonatomic, readonly) AVAudioFrameCount frameCapacity;
@property(nonatomic) AVAudioFrameCount frameLength;
@property(nonatomic, readonly) NSUInteger stride;
@property(nonatomic, readonly) float *_Nonnull const *_Nullable floatChannelData NS_RETURNS_INNER_POINTER;
@property(nonatomic, readonly) int16_t *_Nonnull const *_Nullable int16ChannelData NS_RETURNS_INNER_POINTER;
@property(nonatomic, readonly) int32_t *_Nonnull const *_Nullable int32ChannelData NS_RETURNS_INNER_POINTER;
@end
@interface AVAudioCompressedBuffer : AVAudioBuffer
- (instancetype)initWithFormat:(AVAudioFormat *)format packetCapacity:(AVAudioPacketCount)packetCapacity maximumPacketSize:(NSInteger)maximumPacketSize;
- (instancetype)initWithFormat:(AVAudioFormat *)format packetCapacity:(AVAudioPacketCount)packetCapacity;
/// NULL when all packets have the same size, as uncompressed ones do.
@property(nonatomic, readonly, nullable) AudioStreamPacketDescription *packetDescriptions;
@property(nonatomic, readonly) AVAudioPacketCount packetCapacity;
@property(nonatomic) AVAudioPacketCount packetCount;
@property(nonatomic, readonly) NSInteger maximumPacketSize;
@property(nonatomic, readonly) void *data NS_RETURNS_INNER_POINTER;
@property(nonatomic, readonly) uint32_t byteCapacity;
@property(nonatomic) uint32_t byteLength;
@end

typedef NS_ENUM(NSInteger, AVAudioConverterInputStatus) { AVAudioConverterInputStatus_HaveData = 0, AVAudioConverterInputStatus_NoDataNow = 1, AVAudioConverterInputStatus_EndOfStream = 2 };
typedef NS_ENUM(NSInteger, AVAudioConverterOutputStatus) { AVAudioConverterOutputStatus_HaveData = 0, AVAudioConverterOutputStatus_InputRanDry = 1, AVAudioConverterOutputStatus_EndOfStream = 2, AVAudioConverterOutputStatus_Error = 3 };
typedef AVAudioBuffer *_Nullable (^AVAudioConverterInputBlock)(AVAudioPacketCount inNumberOfPackets, AVAudioConverterInputStatus *outStatus);
/// Between uncompressed formats, with linear interpolation between sample rates. Compressed formats give nil.
typedef NS_ENUM(NSInteger, AVAudioConverterPrimeMethod) { AVAudioConverterPrimeMethod_Pre = 0, AVAudioConverterPrimeMethod_Normal = 1, AVAudioConverterPrimeMethod_None = 2 };
typedef struct { AVAudioFrameCount leadingFrames, trailingFrames; } AVAudioConverterPrimeInfo;
@interface AVAudioConverter : NSObject
@property(nonatomic) AVAudioConverterPrimeInfo primeInfo;
@property(nonatomic, readonly) NSInteger maximumOutputPacketSize;
@property(nonatomic) AVAudioConverterPrimeMethod primeMethod;
- (nullable instancetype)initFromFormat:(AVAudioFormat *)fromFormat toFormat:(AVAudioFormat *)toFormat;
@property(nonatomic, readonly) AVAudioFormat *inputFormat, *outputFormat;
@property(nonatomic) BOOL downmix;
@property(nonatomic) BOOL dither;
@property(nonatomic) NSInteger sampleRateConverterQuality;
@property(nonatomic) NSInteger bitRate;
- (void)reset;
- (BOOL)convertToBuffer:(AVAudioPCMBuffer *)outputBuffer fromBuffer:(const AVAudioPCMBuffer *)inputBuffer error:(NSError **)outError;
- (AVAudioConverterOutputStatus)convertToBuffer:(AVAudioBuffer *)outputBuffer error:(NSError *_Nullable *_Nullable)outError withInputFromBlock:(NS_NOESCAPE AVAudioConverterInputBlock)inputBlock;
@end

/// Reads and writes WAVE files with uncompressed samples. Other files can't be opened.
@interface AVAudioFile : NSObject
- (nullable instancetype)initForReading:(NSURL *)fileURL error:(NSError **)outError;
- (nullable instancetype)initForReading:(NSURL *)fileURL commonFormat:(AVAudioCommonFormat)format interleaved:(BOOL)interleaved error:(NSError **)outError;
- (nullable instancetype)initForWriting:(NSURL *)fileURL settings:(NSDictionary<NSString *, id> *)settings error:(NSError **)outError;
- (nullable instancetype)initForWriting:(NSURL *)fileURL settings:(NSDictionary<NSString *, id> *)settings commonFormat:(AVAudioCommonFormat)format interleaved:(BOOL)interleaved error:(NSError **)outError;
@property(nonatomic, readonly) NSURL *url;
@property(nonatomic, readonly) AVAudioFormat *fileFormat, *processingFormat;
@property(nonatomic, readonly) AVAudioFramePosition length;
@property(nonatomic) AVAudioFramePosition framePosition;
- (BOOL)readIntoBuffer:(AVAudioPCMBuffer *)buffer error:(NSError **)outError;
- (BOOL)readIntoBuffer:(AVAudioPCMBuffer *)buffer frameCount:(AVAudioFrameCount)frames error:(NSError **)outError;
- (BOOL)writeFromBuffer:(const AVAudioPCMBuffer *)buffer error:(NSError **)outError;
@end

@class AVAudioPlayer;
@protocol AVAudioPlayerDelegate <NSObject>
@optional
- (void)audioPlayerDidFinishPlaying:(AVAudioPlayer *)player successfully:(BOOL)flag;
- (void)audioPlayerDecodeErrorDidOccur:(AVAudioPlayer *)player error:(nullable NSError *)error;
@end
/// Plays without a sound, for as long as the file lasts. The length of a compressed file isn't known, and counts as zero.
@interface AVAudioPlayer : NSObject
- (nullable instancetype)initWithContentsOfURL:(NSURL *)url error:(NSError **)outError;
- (nullable instancetype)initWithContentsOfURL:(NSURL *)url fileTypeHint:(nullable NSString *)hint error:(NSError **)outError;
- (nullable instancetype)initWithData:(NSData *)data error:(NSError **)outError;
- (nullable instancetype)initWithData:(NSData *)data fileTypeHint:(nullable NSString *)hint error:(NSError **)outError;
@property(nonatomic, weak, nullable) id<AVAudioPlayerDelegate> delegate;
@property(nonatomic, readonly, nullable) NSURL *url;
@property(nonatomic, readonly, nullable) NSData *data;
@property(nonatomic, readonly) NSTimeInterval duration, deviceCurrentTime;
@property(nonatomic) NSTimeInterval currentTime;
@property(nonatomic, readonly, getter=isPlaying) BOOL playing;
@property(nonatomic, readonly) NSUInteger numberOfChannels;
@property(nonatomic) float volume, pan, rate;
@property(nonatomic) BOOL enableRate;
@property(nonatomic) NSInteger numberOfLoops;
@property(nonatomic, getter=isMeteringEnabled) BOOL meteringEnabled;
- (BOOL)prepareToPlay;
- (BOOL)play;
- (void)pause;
- (void)stop;
- (void)setVolume:(float)volume fadeDuration:(NSTimeInterval)duration;
- (void)updateMeters;
- (float)averagePowerForChannel:(NSUInteger)channelNumber;
- (float)peakPowerForChannel:(NSUInteger)channelNumber;
@end

@interface AVAudioTime : NSObject
- (instancetype)initWithSampleTime:(AVAudioFramePosition)sampleTime atRate:(double)sampleRate;
@property(nonatomic, readonly) AVAudioFramePosition sampleTime;
@property(nonatomic, readonly) double sampleRate;
@property(nonatomic, readonly, getter=isSampleTimeValid) BOOL sampleTimeValid;
@end
@class AVAudioEngine;
typedef void (^AVAudioNodeTapBlock)(AVAudioPCMBuffer *buffer, AVAudioTime *when);
@interface AVAudioNode : NSObject
@property(nonatomic, readonly, weak, nullable) AVAudioEngine *engine;
@property(nonatomic, readonly) NSUInteger numberOfInputs, numberOfOutputs;
- (AVAudioFormat *)inputFormatForBus:(AVAudioNodeBus)bus;
- (AVAudioFormat *)outputFormatForBus:(AVAudioNodeBus)bus;
- (void)installTapOnBus:(AVAudioNodeBus)bus bufferSize:(AVAudioFrameCount)bufferSize format:(nullable AVAudioFormat *)format block:(AVAudioNodeTapBlock)tapBlock;
- (void)removeTapOnBus:(AVAudioNodeBus)bus;
- (void)reset;
@end
@interface AVAudioMixerNode : AVAudioNode
@property(nonatomic) float outputVolume, volume, pan;
@end
@interface AVAudioIONode : AVAudioNode
@property(nonatomic, readonly) NSTimeInterval presentationLatency;
@property(nonatomic, readonly, getter=isVoiceProcessingEnabled) BOOL voiceProcessingEnabled;
- (BOOL)setVoiceProcessingEnabled:(BOOL)enabled error:(NSError **)outError;
@end
@interface AVAudioInputNode : AVAudioIONode
@end
@interface AVAudioOutputNode : AVAudioIONode
@end
typedef NS_OPTIONS(NSUInteger, AVAudioPlayerNodeBufferOptions) { AVAudioPlayerNodeBufferLoops = 1, AVAudioPlayerNodeBufferInterrupts = 2, AVAudioPlayerNodeBufferInterruptsAtLoop = 4 };
@interface AVAudioPlayerNode : AVAudioNode
@property(nonatomic) float volume, pan;
@property(nonatomic, readonly, getter=isPlaying) BOOL playing;
- (void)scheduleBuffer:(AVAudioPCMBuffer *)buffer completionHandler:(nullable dispatch_block_t)completionHandler;
- (void)scheduleBuffer:(AVAudioPCMBuffer *)buffer atTime:(nullable AVAudioTime *)when options:(AVAudioPlayerNodeBufferOptions)options completionHandler:(nullable dispatch_block_t)completionHandler;
- (void)scheduleFile:(AVAudioFile *)file atTime:(nullable AVAudioTime *)when completionHandler:(nullable dispatch_block_t)completionHandler;
- (void)play;
- (void)playAtTime:(nullable AVAudioTime *)when;
- (void)pause;
- (void)stop;
@end
@interface AVAudioEngine : NSObject
@property(nonatomic, readonly) AVAudioMixerNode *mainMixerNode;
@property(nonatomic, readonly) AVAudioInputNode *inputNode;
@property(nonatomic, readonly) AVAudioOutputNode *outputNode;
@property(nonatomic, readonly, getter=isRunning) BOOL running;
@property(nonatomic, readonly) NSSet<AVAudioNode *> *attachedNodes;
- (void)attachNode:(AVAudioNode *)node;
- (void)detachNode:(AVAudioNode *)node;
- (void)connect:(AVAudioNode *)node1 to:(AVAudioNode *)node2 format:(nullable AVAudioFormat *)format;
- (void)connect:(AVAudioNode *)node1 to:(AVAudioNode *)node2 fromBus:(AVAudioNodeBus)bus1 toBus:(AVAudioNodeBus)bus2 format:(nullable AVAudioFormat *)format;
- (void)disconnectNodeInput:(AVAudioNode *)node;
- (void)disconnectNodeOutput:(AVAudioNode *)node;
- (void)prepare;
- (BOOL)startAndReturnError:(NSError **)outError;
- (void)pause;
- (void)stop;
- (void)reset;
@end
FOUNDATION_EXPORT NSNotificationName const AVAudioEngineConfigurationChangeNotification;
NS_ASSUME_NONNULL_END
