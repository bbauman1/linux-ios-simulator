#import <Foundation/Foundation.h>
#include <CoreAudioCTypes/CoreAudioCTypes.h>
#ifdef __swift__
@import CoreMedia;
#define SIM_C __attribute__((swift_private))
#else
#import <CoreMedia/CoreMedia.h>
#import <AudioToolbox/AudioToolbox.h>
#import <CoreGraphics/CoreGraphics.h>
#import <QuartzCore/QuartzCore.h>
#import <dispatch/dispatch.h>
#import <simd/simd.h>
#define SIM_C
#endif
typedef uint32_t AVAudioFrameCount SIM_C, AVAudioPacketCount SIM_C, AVAudioChannelCount SIM_C;
typedef int64_t AVAudioFramePosition SIM_C;
typedef NSUInteger AVAudioNodeBus SIM_C;
typedef double AVMusicTimeStamp SIM_C;
#undef SIM_C
