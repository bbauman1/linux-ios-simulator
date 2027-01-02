// For toolchains without Objective-C: the part of Audio Toolbox that signal processing in C and C++ uses, as in AudioKit's packages.
// The structures are the ones that Swift's AudioToolbox has, from the module CoreAudioCTypes. Swift has its own names for the plain
// types and the blocks below, so here they are hidden from it.
#pragma once
#include <CoreAudioCTypes/CoreAudioCTypes.h>
#include <Foundation/Foundation.h>
// Apple's header brings these along.
#ifdef __cplusplus
#include <memory>
#endif
#if __has_include(<dispatch/dispatch.h>)
#ifndef OS_OBJECT_USE_OBJC
#define OS_OBJECT_USE_OBJC 0  // Linux's queues and sources are no objects of Objective-C.
#endif
#include <dispatch/dispatch.h>
#endif
#include <assert.h>
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/types.h>

typedef uint32_t AudioFormatID _SIM_FOR_C(AudioFormatID);
typedef uint32_t AudioFormatFlags _SIM_FOR_C(AudioFormatFlags);
typedef uint32_t AudioUnitPropertyID _SIM_FOR_C(AudioUnitPropertyID);
typedef uint32_t AudioUnitScope _SIM_FOR_C(AudioUnitScope);
typedef uint32_t AudioUnitElement _SIM_FOR_C(AudioUnitElement);
typedef uint32_t AudioUnitParameterID _SIM_FOR_C(AudioUnitParameterID);
typedef float AudioUnitParameterValue _SIM_FOR_C(AudioUnitParameterValue);
typedef float AudioUnitSampleType _SIM_FOR_C(AudioUnitSampleType);
typedef OSStatus AUAudioUnitStatus _SIM_FOR_C(AUAudioUnitStatus);
typedef int64_t AUEventSampleTime _SIM_FOR_C(AUEventSampleTime);
typedef uint32_t AUAudioFrameCount _SIM_FOR_C(AUAudioFrameCount);
typedef uint32_t AUAudioChannelCount _SIM_FOR_C(AUAudioChannelCount);
typedef float AUValue _SIM_FOR_C(AUValue);
typedef uint64_t AUParameterAddress _SIM_FOR_C(AUParameterAddress);
// The word in front keeps Swift from taking this one too.
#define AUEventSampleTimeImmediate (__extension__ ((AUEventSampleTime)0xffffffff00000000LL))

enum { noErr _SIM_FOR_C(noErr) = 0 };
enum { kAudioUnitErr_InvalidProperty _SIM_FOR_C(InvalidProperty) = -10879, kAudioUnitErr_InvalidParameter _SIM_FOR_C(InvalidParameter) = -10878,
  kAudioUnitErr_NoConnection _SIM_FOR_C(NoConnection) = -10876, kAudioUnitErr_FailedInitialization _SIM_FOR_C(FailedInitialization) = -10875,
  kAudioUnitErr_TooManyFramesToProcess _SIM_FOR_C(TooManyFrames) = -10874, kAudioUnitErr_FormatNotSupported _SIM_FOR_C(FormatNotSupported) = -10868,
  kAudioUnitErr_Uninitialized _SIM_FOR_C(Uninitialized) = -10867, kAudioUnitErr_CannotDoInCurrentContext _SIM_FOR_C(CannotDoInCurrentContext) = -10863 };

// Blocks need -fblocks, which simbuild gives to .m and .mm files and Swift to every header.
#ifdef __BLOCKS__
typedef AUAudioUnitStatus (^AURenderPullInputBlock)(AudioUnitRenderActionFlags *_CA_NONNULL actionFlags, const AudioTimeStamp *_CA_NONNULL timestamp,
  AUAudioFrameCount frameCount, NSInteger inputBusNumber, AudioBufferList *_CA_NONNULL inputData) _SIM_FOR_C(AURenderPullInputBlock);
typedef AUAudioUnitStatus (^AURenderBlock)(AudioUnitRenderActionFlags *_CA_NONNULL actionFlags, const AudioTimeStamp *_CA_NONNULL timestamp,
  AUAudioFrameCount frameCount, NSInteger outputBusNumber, AudioBufferList *_CA_NONNULL outputData, AURenderPullInputBlock _CA_NULLABLE pullInputBlock) _SIM_FOR_C(AURenderBlock);
typedef AUAudioUnitStatus (^AUInternalRenderBlock)(AudioUnitRenderActionFlags *_CA_NONNULL actionFlags, const AudioTimeStamp *_CA_NONNULL timestamp,
  AUAudioFrameCount frameCount, NSInteger outputBusNumber, AudioBufferList *_CA_NONNULL outputData, const AURenderEvent *_CA_NULLABLE realtimeEventListHead,
  AURenderPullInputBlock _CA_NULLABLE pullInputBlock) _SIM_FOR_C(AUInternalRenderBlock);
typedef void (^AURenderObserver)(AudioUnitRenderActionFlags actionFlags, const AudioTimeStamp *_CA_NONNULL timestamp, AUAudioFrameCount frameCount,
  NSInteger outputBusNumber) _SIM_FOR_C(AURenderObserver);
typedef void (^AUScheduleParameterBlock)(AUEventSampleTime eventSampleTime, AUAudioFrameCount rampDurationSampleFrames, AUParameterAddress parameterAddress,
  AUValue value) _SIM_FOR_C(AUScheduleParameterBlock);
typedef void (^AUScheduleMIDIEventBlock)(AUEventSampleTime eventSampleTime, uint8_t cable, NSInteger length, const uint8_t *_CA_NONNULL midiBytes) _SIM_FOR_C(AUScheduleMIDIEventBlock);
typedef OSStatus (^AUMIDIOutputEventBlock)(AUEventSampleTime eventSampleTime, uint8_t cable, NSInteger length, const uint8_t *_CA_NONNULL midiBytes) _SIM_FOR_C(AUMIDIOutputEventBlock);
#endif
