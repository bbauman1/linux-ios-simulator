// For toolchains without Objective-C: what sound code in C and C++ takes from AVFoundation.
#pragma once
#include <AudioToolbox/AudioToolbox.h>
typedef uint32_t AVAudioFrameCount _SIM_FOR_C(AVAudioFrameCount);
typedef uint32_t AVAudioChannelCount _SIM_FOR_C(AVAudioChannelCount);
typedef int64_t AVAudioFramePosition _SIM_FOR_C(AVAudioFramePosition);

// Helpers around these classes stand in headers of packages. They compile, and can't be used: the classes themselves are in Swift.
#ifdef __OBJC__
__attribute__((objc_root_class)) @interface _SIMSoundObject
+ (instancetype)alloc;
@end
@interface AVAudioFormat : _SIMSoundObject
@end
@interface AVAudioPCMBuffer : _SIMSoundObject
- (instancetype)initWithPCMFormat:(AVAudioFormat *)format frameCapacity:(AVAudioFrameCount)frameCapacity;
@property(nonatomic, readonly) const AudioBufferList *audioBufferList;
@property(nonatomic, readonly) AudioBufferList *mutableAudioBufferList;
@end
@interface AUAudioUnitBus : _SIMSoundObject
- (instancetype)initWithFormat:(AVAudioFormat *)format error:(id *)outError;
@property(nonatomic, readonly) AVAudioFormat *format;
@property(nonatomic) AUAudioChannelCount maximumChannelCount;
@end
#endif
