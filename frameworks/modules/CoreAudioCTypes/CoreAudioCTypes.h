// The structures of Core Audio that sound code in C and C++ shares with Swift: buffers, time stamps, and the events of an audio unit.
// Swift's CoreAudioTypes and AudioToolbox bring them along, so that a package's C++ and the app's Swift mean the same types.
// The names of plain types and blocks are for C alone (_C...), because Swift has its own aliases for them.
#pragma once
#pragma clang system_header  // C itself doesn't have the form of enum that Swift reads best
#include <CoreMIDITypes/CoreMIDITypes.h>
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>

#define _CA_NAME(_name) __attribute__((swift_name(#_name)))
#if __has_feature(nullability)
#define _CA_NULLABLE _Nullable
#define _CA_NONNULL _Nonnull
#else
#define _CA_NULLABLE
#define _CA_NONNULL
#endif

// A set of flags. In C++ it is a plain number, as with Apple's headers, so that 0 and a sum of flags fit.
#ifdef __cplusplus
#define _CA_FLAGS(_name) typedef uint32_t _name; enum : uint32_t
#else
#define _CA_FLAGS(_name) enum __attribute__((flag_enum, enum_extensibility(open))) _name : uint32_t; typedef enum _name _name; enum __attribute__((flag_enum, enum_extensibility(open))) _name : uint32_t
#endif

typedef struct AudioStreamBasicDescription {
  double mSampleRate;
  uint32_t mFormatID, mFormatFlags, mBytesPerPacket, mFramesPerPacket, mBytesPerFrame, mChannelsPerFrame, mBitsPerChannel, mReserved;
} AudioStreamBasicDescription;
typedef struct AudioStreamPacketDescription { int64_t mStartOffset; uint32_t mVariableFramesInPacket, mDataByteSize; } AudioStreamPacketDescription;

typedef struct AudioBuffer { uint32_t mNumberChannels, mDataByteSize; void *_CA_NULLABLE mData; } AudioBuffer;
/// A count, and the first of that many buffers.
typedef struct AudioBufferList { uint32_t mNumberBuffers; AudioBuffer mBuffers[1]; } AudioBufferList;

_CA_FLAGS(AudioChannelFlags) {
  kAudioChannelFlags_AllOff _CA_NAME(_allOff) = 0, kAudioChannelFlags_RectangularCoordinates _CA_NAME(rectangularCoordinates) = 1,
  kAudioChannelFlags_SphericalCoordinates _CA_NAME(sphericalCoordinates) = 2, kAudioChannelFlags_Meters _CA_NAME(meters) = 4,
};
_CA_FLAGS(AudioChannelBitmap) {
  kAudioChannelBit_Left _CA_NAME(bit_Left) = 1 << 0, kAudioChannelBit_Right _CA_NAME(bit_Right) = 1 << 1, kAudioChannelBit_Center _CA_NAME(bit_Center) = 1 << 2,
  kAudioChannelBit_LFEScreen _CA_NAME(bit_LFEScreen) = 1 << 3, kAudioChannelBit_LeftSurround _CA_NAME(bit_LeftSurround) = 1 << 4, kAudioChannelBit_RightSurround _CA_NAME(bit_RightSurround) = 1 << 5,
  kAudioChannelBit_LeftCenter _CA_NAME(bit_LeftCenter) = 1 << 6, kAudioChannelBit_RightCenter _CA_NAME(bit_RightCenter) = 1 << 7, kAudioChannelBit_CenterSurround _CA_NAME(bit_CenterSurround) = 1 << 8,
  kAudioChannelBit_LeftSurroundDirect _CA_NAME(bit_LeftSurroundDirect) = 1 << 9, kAudioChannelBit_RightSurroundDirect _CA_NAME(bit_RightSurroundDirect) = 1 << 10, kAudioChannelBit_TopCenterSurround _CA_NAME(bit_TopCenterSurround) = 1 << 11,
  kAudioChannelBit_VerticalHeightLeft _CA_NAME(bit_VerticalHeightLeft) = 1 << 12, kAudioChannelBit_VerticalHeightCenter _CA_NAME(bit_VerticalHeightCenter) = 1 << 13, kAudioChannelBit_VerticalHeightRight _CA_NAME(bit_VerticalHeightRight) = 1 << 14,
  kAudioChannelBit_TopBackLeft _CA_NAME(bit_TopBackLeft) = 1 << 15, kAudioChannelBit_TopBackCenter _CA_NAME(bit_TopBackCenter) = 1 << 16, kAudioChannelBit_TopBackRight _CA_NAME(bit_TopBackRight) = 1 << 17,
  kAudioChannelBit_LeftTopFront _CA_NAME(bit_LeftTopFront) = 1 << 12, kAudioChannelBit_CenterTopFront _CA_NAME(bit_CenterTopFront) = 1 << 13, kAudioChannelBit_RightTopFront _CA_NAME(bit_RightTopFront) = 1 << 14,
  kAudioChannelBit_CenterTopMiddle _CA_NAME(bit_CenterTopMiddle) = 1 << 11, kAudioChannelBit_LeftTopMiddle _CA_NAME(bit_LeftTopMiddle) = 1 << 21, kAudioChannelBit_RightTopMiddle _CA_NAME(bit_RightTopMiddle) = 1 << 23,
  kAudioChannelBit_LeftTopRear _CA_NAME(bit_LeftTopRear) = 1 << 24, kAudioChannelBit_CenterTopRear _CA_NAME(bit_CenterTopRear) = 1 << 25, kAudioChannelBit_RightTopRear _CA_NAME(bit_RightTopRear) = 1 << 26,
};
typedef struct AudioChannelDescription { uint32_t mChannelLabel; AudioChannelFlags mChannelFlags; float mCoordinates[3]; } AudioChannelDescription;
/// A count, and the first of that many descriptions.
typedef struct AudioChannelLayout {
  uint32_t mChannelLayoutTag;
  AudioChannelBitmap mChannelBitmap;
  uint32_t mNumberChannelDescriptions;
  AudioChannelDescription mChannelDescriptions[1];
} AudioChannelLayout;
typedef struct AudioFormatListItem { AudioStreamBasicDescription mASBD; uint32_t mChannelLayoutTag; } AudioFormatListItem;

typedef enum __attribute__((enum_extensibility(open))) SMPTETimeType : uint32_t {
  kSMPTETimeType24 _CA_NAME(type24) = 0, kSMPTETimeType25 _CA_NAME(type25) = 1, kSMPTETimeType30Drop _CA_NAME(type30Drop) = 2,
  kSMPTETimeType30 _CA_NAME(type30) = 3, kSMPTETimeType2997 _CA_NAME(type2997) = 4, kSMPTETimeType2997Drop _CA_NAME(type2997Drop) = 5,
  kSMPTETimeType60 _CA_NAME(type60) = 6, kSMPTETimeType5994 _CA_NAME(type5994) = 7, kSMPTETimeType60Drop _CA_NAME(type60Drop) = 8,
  kSMPTETimeType5994Drop _CA_NAME(type5994Drop) = 9, kSMPTETimeType50 _CA_NAME(type50) = 10, kSMPTETimeType2398 _CA_NAME(type2398) = 11,
} SMPTETimeType;
_CA_FLAGS(SMPTETimeFlags) {
  kSMPTETimeUnknown _CA_NAME(_unknown) = 0, kSMPTETimeValid _CA_NAME(valid) = 1, kSMPTETimeRunning _CA_NAME(running) = 2,
};
typedef struct SMPTETime {
  int16_t mSubframes, mSubframeDivisor;
  uint32_t mCounter;
  SMPTETimeType mType;
  SMPTETimeFlags mFlags;
  int16_t mHours, mMinutes, mSeconds, mFrames;
} SMPTETime;
_CA_FLAGS(AudioTimeStampFlags) {
  kAudioTimeStampNothingValid _CA_NAME(_nothingValid) = 0, kAudioTimeStampSampleTimeValid _CA_NAME(sampleTimeValid) = 1,
  kAudioTimeStampHostTimeValid _CA_NAME(hostTimeValid) = 2, kAudioTimeStampRateScalarValid _CA_NAME(rateScalarValid) = 4,
  kAudioTimeStampWordClockTimeValid _CA_NAME(wordClockTimeValid) = 8, kAudioTimeStampSMPTETimeValid _CA_NAME(smpteTimeValid) = 16,
  kAudioTimeStampSampleHostTimeValid _CA_NAME(sampleHostTimeValid) = 3,
};
typedef struct AudioTimeStamp {
  double mSampleTime;
  uint64_t mHostTime;
  double mRateScalar;
  uint64_t mWordClockTime;
  SMPTETime mSMPTETime;
  AudioTimeStampFlags mFlags;
  uint32_t mReserved;
} AudioTimeStamp;

_CA_FLAGS(AudioUnitRenderActionFlags) {
  kAudioUnitRenderAction_PreRender _CA_NAME(unitRenderAction_PreRender) = 1 << 2, kAudioUnitRenderAction_PostRender _CA_NAME(unitRenderAction_PostRender) = 1 << 3,
  kAudioUnitRenderAction_OutputIsSilence _CA_NAME(unitRenderAction_OutputIsSilence) = 1 << 4,
  kAudioOfflineUnitRenderAction_Preflight _CA_NAME(offlineUnitRenderAction_Preflight) = 1 << 5,
  kAudioOfflineUnitRenderAction_Render _CA_NAME(offlineUnitRenderAction_Render) = 1 << 6,
  kAudioOfflineUnitRenderAction_Complete _CA_NAME(offlineUnitRenderAction_Complete) = 1 << 7,
  kAudioUnitRenderAction_PostRenderError _CA_NAME(unitRenderAction_PostRenderError) = 1 << 8,
  kAudioUnitRenderAction_DoNotCheckRenderArgs _CA_NAME(unitRenderAction_DoNotCheckRenderArgs) = 1 << 9,
};

#ifdef __cplusplus
typedef unsigned long AUHostTransportStateFlags; enum : unsigned long
#else
enum __attribute__((flag_enum, enum_extensibility(open))) AUHostTransportStateFlags : unsigned long; typedef enum AUHostTransportStateFlags AUHostTransportStateFlags; enum __attribute__((flag_enum, enum_extensibility(open))) AUHostTransportStateFlags : unsigned long
#endif
{
  AUHostTransportStateChanged _CA_NAME(changed) = 1, AUHostTransportStateMoving _CA_NAME(moving) = 2, AUHostTransportStateRecording _CA_NAME(recording) = 4,
  AUHostTransportStateCycling _CA_NAME(cycling) = 8,
};
typedef enum __attribute__((enum_extensibility(open))) AURenderEventType : uint8_t {
  AURenderEventParameter _CA_NAME(parameter) = 1, AURenderEventParameterRamp _CA_NAME(parameterRamp) = 2, AURenderEventMIDI _CA_NAME(MIDI) = 8,
  AURenderEventMIDISysEx _CA_NAME(midiSysEx) = 9, AURenderEventMIDIEventList _CA_NAME(midiEventList) = 10,
} AURenderEventType;
typedef union AURenderEvent AURenderEvent;
typedef struct AURenderEventHeader { AURenderEvent *_CA_NULLABLE next; int64_t eventSampleTime; AURenderEventType eventType; uint8_t reserved; } AURenderEventHeader;
typedef struct AUParameterEvent {
  AURenderEvent *_CA_NULLABLE next;
  int64_t eventSampleTime;
  AURenderEventType eventType;
  uint8_t reserved[3];
  uint32_t rampDurationSampleFrames;
  uint64_t parameterAddress;
  float value;
} AUParameterEvent;
typedef struct AUMIDIEvent {
  AURenderEvent *_CA_NULLABLE next;
  int64_t eventSampleTime;
  AURenderEventType eventType;
  uint8_t reserved;
  uint16_t length;
  uint8_t cable, data[3];
} AUMIDIEvent;
typedef struct AUMIDIEventList {
  AURenderEvent *_CA_NULLABLE next;
  int64_t eventSampleTime;
  AURenderEventType eventType;
  uint8_t reserved, cable;
  MIDIEventList eventList;
} AUMIDIEventList;
union AURenderEvent { AURenderEventHeader head; AUParameterEvent parameter; AUMIDIEvent MIDI; AUMIDIEventList MIDIEventsList; };
