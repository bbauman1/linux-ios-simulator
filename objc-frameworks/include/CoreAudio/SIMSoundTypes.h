#ifndef SIM_SOUND_TYPES_H  // a name instead of #pragma once, because Clang's modules pass on macros
#define SIM_SOUND_TYPES_H
// The plain structures of sound, for Core Media and Audio Toolbox. Code in C and C++ reads them too.
#include <CoreFoundation/CoreFoundation.h>
#if __has_include(<CoreAudioCTypes/CoreAudioCTypes.h>)  // The same structures as in Swift's CoreAudioTypes, or the two modules would contradict each other.
#include <CoreAudioCTypes/CoreAudioCTypes.h>
#else
typedef struct AudioBuffer { UInt32 mNumberChannels, mDataByteSize; void *mData; } AudioBuffer;
typedef struct AudioBufferList { UInt32 mNumberBuffers; AudioBuffer mBuffers[1]; } AudioBufferList;
typedef struct SMPTETime { SInt16 mSubframes, mSubframeDivisor; UInt32 mCounter, mType, mFlags; SInt16 mHours, mMinutes, mSeconds, mFrames; } SMPTETime;
typedef CF_OPTIONS(UInt32, AudioTimeStampFlags) { kAudioTimeStampNothingValid = 0, kAudioTimeStampSampleTimeValid = 1, kAudioTimeStampHostTimeValid = 2, kAudioTimeStampRateScalarValid = 4, kAudioTimeStampWordClockTimeValid = 8, kAudioTimeStampSMPTETimeValid = 16, kAudioTimeStampSampleHostTimeValid = 3 };
typedef struct AudioTimeStamp { double mSampleTime; UInt64 mHostTime; double mRateScalar; UInt64 mWordClockTime; SMPTETime mSMPTETime; AudioTimeStampFlags mFlags; UInt32 mReserved; } AudioTimeStamp;
typedef struct AudioStreamBasicDescription { double mSampleRate; UInt32 mFormatID, mFormatFlags, mBytesPerPacket, mFramesPerPacket, mBytesPerFrame, mChannelsPerFrame, mBitsPerChannel, mReserved; } AudioStreamBasicDescription;
typedef struct AudioStreamPacketDescription { int64_t mStartOffset; UInt32 mVariableFramesInPacket, mDataByteSize; } AudioStreamPacketDescription;
#endif
typedef struct AudioChannelDescription { UInt32 mChannelLabel, mChannelFlags; float mCoordinates[3]; } AudioChannelDescription;
typedef UInt32 AudioChannelLayoutTag;
typedef struct AudioChannelLayout { AudioChannelLayoutTag mChannelLayoutTag; UInt32 mChannelBitmap, mNumberChannelDescriptions; AudioChannelDescription mChannelDescriptions[1]; } AudioChannelLayout;
static const AudioChannelLayoutTag kAudioChannelLayoutTag_Mono = (100 << 16) | 1, kAudioChannelLayoutTag_Stereo = (101 << 16) | 2;
typedef UInt32 AudioFormatID, AudioFormatFlags;
static const AudioFormatID kAudioFormatLinearPCM = 'lpcm', kAudioFormatMPEG4AAC = 'aac ', kAudioFormatOpus = 'opus', kAudioFormatMPEGLayer3 = '.mp3', kAudioFormatAppleLossless = 'alac';
static const AudioFormatFlags kAudioFormatFlagIsFloat = 1, kAudioFormatFlagIsBigEndian = 2, kAudioFormatFlagIsSignedInteger = 4, kAudioFormatFlagIsPacked = 8, kAudioFormatFlagIsAlignedHigh = 16,
    kAudioFormatFlagIsNonInterleaved = 32, kAudioFormatFlagsNativeEndian = 0, kAudioFormatFlagsNativeFloatPacked = 9;
#endif
