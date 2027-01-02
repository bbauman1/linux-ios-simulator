// Audio Toolbox and Audio Unit for C and Objective-C: types, written from public documentation. c-functions.py adds the constants and functions,
// which it takes from the Swift module.
#pragma once
#include <CoreFoundation/CoreFoundation.h>
#include <CoreAudio/SIMSoundTypes.h>
#include <CoreMIDITypes/CoreMIDITypes.h>
#include <dispatch/dispatch.h>
#include <math.h>
#include <stdio.h>
#ifndef TRUE  // from Apple's MacTypes.h
#define TRUE 1
#define FALSE 0
#endif
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wnullability-completeness"
#ifdef __cplusplus
extern "C" {
#endif
typedef float AudioSampleType, AudioUnitSampleType;
typedef double AudioSampleRate;
typedef UInt32 AudioChannelLabel;
typedef struct AudioClassDescription { OSType mType, mSubType, mManufacturer; } AudioClassDescription;
typedef struct AudioValueRange { Float64 mMinimum, mMaximum; } AudioValueRange;
typedef struct AudioValueTranslation { void *mInputData; UInt32 mInputDataSize; void *mOutputData; UInt32 mOutputDataSize; } AudioValueTranslation;
#define AudioChannelLayoutTag_GetNumberOfChannels(tag) ((UInt32)((tag) & 0xffff))
#define TestAudioFormatNativeEndian(f) ((f.mFormatID == kAudioFormatLinearPCM) && ((f.mFormatFlags & kAudioFormatFlagIsBigEndian) == kAudioFormatFlagsNativeEndian))
enum { kAudioFormatFlagsAudioUnitCanonical = 1 | 8 | 32, kAudioFormatFlagsCanonical = 1 | 8 };  // floats
typedef CF_ENUM(long, MPEG4ObjectID) { kMPEG4Object_AAC_Main = 1, kMPEG4Object_AAC_LC, kMPEG4Object_AAC_SSR, kMPEG4Object_AAC_LTP, kMPEG4Object_AAC_SBR, kMPEG4Object_AAC_Scalable,
  kMPEG4Object_TwinVQ, kMPEG4Object_CELP, kMPEG4Object_HVXC };

// System sounds
typedef UInt32 SystemSoundID, AudioServicesPropertyID;
typedef void (*AudioServicesSystemSoundCompletionProc)(SystemSoundID sound, void *clientData);

// Files
typedef struct OpaqueAudioFileID *AudioFileID;
typedef struct OpaqueAudioFileStreamID *AudioFileStreamID;
typedef struct OpaqueExtAudioFile *ExtAudioFileRef;
typedef struct OpaqueAudioConverter *AudioConverterRef;
typedef UInt32 AudioFileTypeID, AudioFilePropertyID, AudioFileStreamPropertyID, ExtAudioFilePropertyID, AudioConverterPropertyID, AudioFormatPropertyID;
typedef CF_ENUM(SInt8, AudioFilePermissions) { kAudioFileReadPermission = 1, kAudioFileWritePermission, kAudioFileReadWritePermission };
enum { fsRdPerm = 1, fsWrPerm = 2, fsRdWrPerm = 3 };
typedef CF_OPTIONS(UInt32, AudioFileFlags) { kAudioFileFlags_EraseFile = 1, kAudioFileFlags_DontPageAlignAudioData = 2 };
typedef CF_OPTIONS(UInt32, AudioFileStreamPropertyFlags) { kAudioFileStreamPropertyFlag_PropertyIsCached = 1, kAudioFileStreamPropertyFlag_CacheProperty = 2 };
typedef CF_OPTIONS(UInt32, AudioFileStreamParseFlags) { kAudioFileStreamParseFlag_Discontinuity = 1 };
typedef CF_OPTIONS(UInt32, AudioFileStreamSeekFlags) { kAudioFileStreamSeekFlag_OffsetIsEstimated = 1 };
typedef CF_OPTIONS(UInt32, AudioConverterOptions) { kAudioConverterOption_Unbuffered = 1 << 16 };
typedef struct AudioFramePacketTranslation { SInt64 mFrame, mPacket; UInt32 mFrameOffsetInPacket; } AudioFramePacketTranslation;
typedef CF_OPTIONS(UInt32, AudioBytePacketTranslationFlags) { kBytePacketTranslationFlag_IsEstimate = 1 };
typedef struct AudioBytePacketTranslation { SInt64 mByte, mPacket; UInt32 mByteOffsetInPacket; AudioBytePacketTranslationFlags mFlags; } AudioBytePacketTranslation;
typedef struct AudioFilePacketTableInfo { SInt64 mNumberValidFrames; SInt32 mPrimingFrames, mRemainderFrames; } AudioFilePacketTableInfo;
typedef struct AudioFileTypeAndFormatID { AudioFileTypeID mFileType; UInt32 mFormatID; } AudioFileTypeAndFormatID;
typedef struct AudioConverterPrimeInfo { UInt32 leadingFrames, trailingFrames; } AudioConverterPrimeInfo;
typedef struct AudioFormatInfo { AudioStreamBasicDescription mASBD; const void *mMagicCookie; UInt32 mMagicCookieSize; } AudioFormatInfo;
typedef OSStatus (*AudioFile_ReadProc)(void *clientData, SInt64 position, UInt32 requestCount, void *buffer, UInt32 *actualCount);
typedef OSStatus (*AudioFile_WriteProc)(void *clientData, SInt64 position, UInt32 requestCount, const void *buffer, UInt32 *actualCount);
typedef SInt64 (*AudioFile_GetSizeProc)(void *clientData);
typedef OSStatus (*AudioFile_SetSizeProc)(void *clientData, SInt64 size);
typedef void (*AudioFileStream_PropertyListenerProc)(void *clientData, AudioFileStreamID stream, AudioFileStreamPropertyID property, AudioFileStreamPropertyFlags *flags);
typedef void (*AudioFileStream_PacketsProc)(void *clientData, UInt32 bytes, UInt32 packets, const void *data, AudioStreamPacketDescription *_Nullable descriptions);
typedef OSStatus (*AudioConverterComplexInputDataProc)(AudioConverterRef converter, UInt32 *packets, AudioBufferList *data, AudioStreamPacketDescription **descriptions, void *userData);
typedef AudioConverterComplexInputDataProc AudioConverterComplexInputDataProcRealtimeSafe;

// Queues
typedef struct OpaqueAudioQueue *AudioQueueRef;
typedef struct OpaqueAudioQueueTimeline *AudioQueueTimelineRef;
typedef UInt32 AudioQueuePropertyID, AudioQueueParameterID;
typedef Float32 AudioQueueParameterValue;
typedef struct AudioQueueBuffer {
  const UInt32 mAudioDataBytesCapacity; void *const mAudioData; UInt32 mAudioDataByteSize; void *mUserData;
  const UInt32 mPacketDescriptionCapacity; AudioStreamPacketDescription *const mPacketDescriptions; UInt32 mPacketDescriptionCount;
#ifdef __cplusplus
  AudioQueueBuffer() : mAudioDataBytesCapacity(0), mAudioData(0), mPacketDescriptionCapacity(0), mPacketDescriptions(0) {}
#endif
} AudioQueueBuffer;
typedef AudioQueueBuffer *AudioQueueBufferRef;
typedef struct AudioQueueParameterEvent { AudioQueueParameterID mID; AudioQueueParameterValue mValue; } AudioQueueParameterEvent;
typedef struct AudioQueueLevelMeterState { Float32 mAveragePower, mPeakPower; } AudioQueueLevelMeterState;
typedef void (*AudioQueueOutputCallback)(void *userData, AudioQueueRef queue, AudioQueueBufferRef buffer);
typedef void (*AudioQueueInputCallback)(void *userData, AudioQueueRef queue, AudioQueueBufferRef buffer, const AudioTimeStamp *start, UInt32 packets, const AudioStreamPacketDescription *descriptions);
typedef void (*AudioQueuePropertyListenerProc)(void *userData, AudioQueueRef queue, AudioQueuePropertyID property);
#ifdef __BLOCKS__
typedef void (^AudioQueueOutputCallbackBlock)(AudioQueueRef queue, AudioQueueBufferRef buffer);
typedef void (^AudioQueueInputCallbackBlock)(AudioQueueRef queue, AudioQueueBufferRef buffer, const AudioTimeStamp *start, UInt32 packets, const AudioStreamPacketDescription *descriptions);
#endif

// Audio units
typedef struct OpaqueAudioComponent *AudioComponent;
typedef struct OpaqueAudioComponentInstance *AudioComponentInstance;
typedef AudioComponentInstance AudioUnit;
typedef UInt32 AudioUnitPropertyID, AudioUnitScope, AudioUnitElement, AudioUnitParameterID;
typedef Float32 AudioUnitParameterValue;
typedef struct AudioComponentDescription { OSType componentType, componentSubType, componentManufacturer; UInt32 componentFlags, componentFlagsMask; } AudioComponentDescription;
typedef CF_OPTIONS(UInt32, AudioComponentFlags) { kAudioComponentFlag_Unsearchable = 1, kAudioComponentFlag_SandboxSafe = 2, kAudioComponentFlag_IsV3AudioUnit = 4,
  kAudioComponentFlag_RequiresAsyncInstantiation = 8, kAudioComponentFlag_CanLoadInProcess = 16 };
typedef CF_OPTIONS(UInt32, AudioComponentInstantiationOptions) { kAudioComponentInstantiation_LoadOutOfProcess = 1, kAudioComponentInstantiation_LoadInProcess = 2 };
typedef OSStatus (*AURenderCallback)(void *refCon, AudioUnitRenderActionFlags *flags, const AudioTimeStamp *time, UInt32 bus, UInt32 frames, AudioBufferList *_Nullable data);
typedef void (*AudioUnitPropertyListenerProc)(void *refCon, AudioUnit unit, AudioUnitPropertyID property, AudioUnitScope scope, AudioUnitElement element);
typedef struct AURenderCallbackStruct { AURenderCallback _Nullable inputProc; void *_Nullable inputProcRefCon; } AURenderCallbackStruct;
typedef struct AudioUnitConnection { AudioUnit sourceAudioUnit; UInt32 sourceOutputNumber, destInputNumber; } AudioUnitConnection;
typedef struct AUChannelInfo { SInt16 inChannels, outChannels; } AUChannelInfo;
typedef struct AUPreset { SInt32 presetNumber; CFStringRef presetName; } AUPreset;
typedef struct AudioUnitParameter { AudioUnit mAudioUnit; AudioUnitParameterID mParameterID; AudioUnitScope mScope; AudioUnitElement mElement; } AudioUnitParameter;
typedef CF_ENUM(UInt32, AUParameterEventType) { kParameterEvent_Immediate = 1, kParameterEvent_Ramped = 2 };
typedef struct AudioUnitParameterEvent {
  AudioUnitScope scope; AudioUnitElement element; AudioUnitParameterID parameter; AUParameterEventType eventType;
  union { struct { SInt32 startBufferOffset; UInt32 durationInFrames; AudioUnitParameterValue startValue, endValue; } ramp; struct { UInt32 bufferOffset; AudioUnitParameterValue value; } immediate; } eventValues;
} AudioUnitParameterEvent;
typedef CF_ENUM(UInt32, AudioUnitParameterUnit) { kAudioUnitParameterUnit_Generic, kAudioUnitParameterUnit_Indexed, kAudioUnitParameterUnit_Boolean, kAudioUnitParameterUnit_Percent,
  kAudioUnitParameterUnit_Seconds, kAudioUnitParameterUnit_SampleFrames, kAudioUnitParameterUnit_Phase, kAudioUnitParameterUnit_Rate, kAudioUnitParameterUnit_Hertz, kAudioUnitParameterUnit_Cents,
  kAudioUnitParameterUnit_RelativeSemiTones, kAudioUnitParameterUnit_MIDINoteNumber, kAudioUnitParameterUnit_MIDIController, kAudioUnitParameterUnit_Decibels, kAudioUnitParameterUnit_LinearGain,
  kAudioUnitParameterUnit_Degrees, kAudioUnitParameterUnit_EqualPowerCrossfade, kAudioUnitParameterUnit_MixerFaderCurve1, kAudioUnitParameterUnit_Pan, kAudioUnitParameterUnit_Meters,
  kAudioUnitParameterUnit_AbsoluteCents, kAudioUnitParameterUnit_Octaves, kAudioUnitParameterUnit_BPM, kAudioUnitParameterUnit_Beats, kAudioUnitParameterUnit_Milliseconds,
  kAudioUnitParameterUnit_Ratio, kAudioUnitParameterUnit_CustomUnit, kAudioUnitParameterUnit_MIDI2Controller };
typedef CF_OPTIONS(UInt32, AudioUnitParameterOptions) { kAudioUnitParameterFlag_CFNameRelease = 1u << 4, kAudioUnitParameterFlag_OmitFromPresets = 1u << 13, kAudioUnitParameterFlag_PlotHistory = 1u << 14,
  kAudioUnitParameterFlag_MeterReadOnly = 1u << 15, kAudioUnitParameterFlag_HasCFNameString = 1u << 27, kAudioUnitParameterFlag_IsHighResolution = 1u << 23, kAudioUnitParameterFlag_NonRealTime = 1u << 24,
  kAudioUnitParameterFlag_CanRamp = 1u << 25, kAudioUnitParameterFlag_ExpertMode = 1u << 26, kAudioUnitParameterFlag_IsReadable = 1u << 30, kAudioUnitParameterFlag_IsWritable = 1u << 31 };
typedef struct AudioUnitParameterInfo { char name[52]; CFStringRef unitName; UInt32 clumpID; CFStringRef cfNameString; AudioUnitParameterUnit unit;
  AudioUnitParameterValue minValue, maxValue, defaultValue; AudioUnitParameterOptions flags; } AudioUnitParameterInfo;
struct ScheduledAudioFileRegion;
typedef void (*ScheduledAudioFileRegionCompletionProc)(void *userData, struct ScheduledAudioFileRegion *region, OSStatus result);
typedef struct ScheduledAudioFileRegion { AudioTimeStamp mTimeStamp; ScheduledAudioFileRegionCompletionProc mCompletionProc; void *mCompletionProcUserData; AudioFileID mAudioFile;
  UInt32 mLoopCount; SInt64 mStartFrame; UInt32 mFramesToPlay; } ScheduledAudioFileRegion;
typedef struct AUSamplerInstrumentData { CFURLRef fileURL; UInt8 instrumentType, bankMSB, bankLSB, presetID; } AUSamplerInstrumentData;
typedef struct AUSamplerBankPresetData { CFURLRef bankURL; UInt8 bankMSB, bankLSB, presetID, reserved; } AUSamplerBankPresetData;
enum { kInstrumentType_DLSPreset = 1, kInstrumentType_SF2Preset = 1, kInstrumentType_AUPreset, kInstrumentType_Audiofile, kInstrumentType_EXS24 };
typedef CF_ENUM(UInt32, AUReverbRoomType) { kReverbRoomType_SmallRoom, kReverbRoomType_MediumRoom, kReverbRoomType_LargeRoom, kReverbRoomType_MediumHall, kReverbRoomType_LargeHall, kReverbRoomType_Plate,
  kReverbRoomType_MediumChamber, kReverbRoomType_LargeChamber, kReverbRoomType_Cathedral, kReverbRoomType_LargeRoom2, kReverbRoomType_MediumHall2, kReverbRoomType_MediumHall3, kReverbRoomType_LargeHall2 };

// Graphs, sequences
typedef struct OpaqueAUGraph *AUGraph;
typedef SInt32 AUNode;
typedef struct AudioUnitNodeConnection { AUNode sourceNode; UInt32 sourceOutputNumber; AUNode destNode; UInt32 destInputNumber; } AudioUnitNodeConnection, AUNodeConnection;
typedef struct AUNodeRenderCallback { AUNode destNode; AudioUnitElement destInputNumber; AURenderCallbackStruct cback; } AUNodeRenderCallback;
typedef struct AUNodeInteraction { UInt32 nodeInteractionType; union { AudioUnitNodeConnection connection; AUNodeRenderCallback inputCallback; } nodeInteraction; } AUNodeInteraction;
typedef struct OpaqueMusicPlayer *MusicPlayer;
typedef struct OpaqueMusicSequence *MusicSequence;
typedef struct OpaqueMusicTrack *MusicTrack;
typedef struct OpaqueMusicEventIterator *MusicEventIterator;
typedef Float64 MusicTimeStamp;
typedef UInt32 MusicEventType, MusicDeviceInstrumentID, MusicDeviceGroupID, NoteInstanceID, MIDIEndpointRef;
typedef CF_ENUM(UInt32, MusicSequenceType) { kMusicSequenceType_Beats = 'beat', kMusicSequenceType_Seconds = 'secs', kMusicSequenceType_Samples = 'samp' };
typedef CF_ENUM(UInt32, MusicSequenceFileTypeID) { kMusicSequenceFile_AnyType = 0, kMusicSequenceFile_MIDIType = 'midi', kMusicSequenceFile_iMelodyType = 'imel' };
typedef CF_OPTIONS(UInt32, MusicSequenceLoadFlags) { kMusicSequenceLoadSMF_PreserveTracks = 0, kMusicSequenceLoadSMF_ChannelsToTracks = 1 };
typedef CF_OPTIONS(UInt32, MusicSequenceFileFlags) { kMusicSequenceFileFlags_Default = 0, kMusicSequenceFileFlags_EraseFile = 1 };
typedef struct MIDINoteMessage { UInt8 channel, note, velocity, releaseVelocity; Float32 duration; } MIDINoteMessage;
typedef struct MIDIChannelMessage { UInt8 status, data1, data2, reserved; } MIDIChannelMessage;
typedef struct MIDIRawData { UInt32 length; UInt8 data[1]; } MIDIRawData;
typedef struct MIDIMetaEvent { UInt8 metaEventType, unused1, unused2, unused3; UInt32 dataLength; UInt8 data[1]; } MIDIMetaEvent;
typedef struct MusicEventUserData { UInt32 length; UInt8 data[1]; } MusicEventUserData;
typedef struct NoteParamsControlValue { AudioUnitParameterID mID; AudioUnitParameterValue mValue; } NoteParamsControlValue;
typedef struct MusicDeviceNoteParams { UInt32 argCount; Float32 mPitch, mVelocity; NoteParamsControlValue mControls[1]; } MusicDeviceNoteParams;
typedef struct ExtendedNoteOnEvent { MusicDeviceInstrumentID instrumentID; MusicDeviceGroupID groupID; Float32 duration; MusicDeviceNoteParams extendedParams; } ExtendedNoteOnEvent;
typedef struct ParameterEvent { AudioUnitParameterID parameterID; AudioUnitScope scope; AudioUnitElement element; AudioUnitParameterValue value; } ParameterEvent;
typedef struct ExtendedTempoEvent { Float64 bpm; } ExtendedTempoEvent;
typedef struct AUPresetEvent { AudioUnitScope scope; AudioUnitElement element; CFTypeRef preset; } AUPresetEvent;
typedef struct MusicTrackLoopInfo { MusicTimeStamp loopDuration; SInt32 numberOfLoops; } MusicTrackLoopInfo;
typedef struct CABarBeatTime { SInt32 bar; UInt16 beat, subbeat, subbeatDivisor, reserved; } CABarBeatTime;
typedef void (*MusicSequenceUserCallback)(void *clientData, MusicSequence sequence, MusicTrack track, MusicTimeStamp time, const MusicEventUserData *event, MusicTimeStamp from, MusicTimeStamp to);
typedef CF_ENUM(UInt32, AUVoiceIOSpeechActivityEvent) { kAUVoiceIOSpeechActivityHasStarted = 0, kAUVoiceIOSpeechActivityHasEnded = 1 };
typedef void (^AUVoiceIOMutedSpeechActivityEventListener)(AUVoiceIOSpeechActivityEvent event);
typedef CF_ENUM(UInt32, AUVoiceIOOtherAudioDuckingLevel) { kAUVoiceIOOtherAudioDuckingLevelDefault = 0, kAUVoiceIOOtherAudioDuckingLevelMin = 10, kAUVoiceIOOtherAudioDuckingLevelMid = 20, kAUVoiceIOOtherAudioDuckingLevelMax = 30 };
typedef struct AUVoiceIOOtherAudioDuckingConfiguration { Boolean mEnableAdvancedDucking; AUVoiceIOOtherAudioDuckingLevel mDuckingLevel; } AUVoiceIOOtherAudioDuckingConfiguration;
