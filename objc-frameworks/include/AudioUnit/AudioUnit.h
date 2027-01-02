#pragma once
// The types that code in C names when it draws or records sound itself. Clean room, from public documentation.
#import <CoreMedia/CoreMedia.h>
typedef struct OpaqueAudioComponentInstance *AudioComponentInstance;
typedef AudioComponentInstance AudioUnit;
typedef UInt32 AudioUnitPropertyID, AudioUnitScope, AudioUnitElement, AudioUnitParameterID;
typedef float AudioUnitParameterValue;
typedef CF_OPTIONS(UInt32, AudioUnitRenderActionFlags) {
  kAudioUnitRenderAction_PreRender = 1 << 2, kAudioUnitRenderAction_PostRender = 1 << 3, kAudioUnitRenderAction_OutputIsSilence = 1 << 4,
  kAudioOfflineUnitRenderAction_Preflight = 1 << 5, kAudioOfflineUnitRenderAction_Render = 1 << 6, kAudioOfflineUnitRenderAction_Complete = 1 << 7,
  kAudioUnitRenderAction_PostRenderError = 1 << 8, kAudioUnitRenderAction_DoNotCheckRenderArgs = 1 << 9
};
typedef OSStatus (*AURenderCallback)(void *refCon, AudioUnitRenderActionFlags *flags, const AudioTimeStamp *time, UInt32 bus, UInt32 frames, AudioBufferList *data);
typedef struct AURenderCallbackStruct { AURenderCallback inputProc; void *inputProcRefCon; } AURenderCallbackStruct;
