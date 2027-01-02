// What Swift sees of Audio Toolbox through a header of an app. The rest are C's forms of what the Swift module has.
#import <Foundation/Foundation.h>
#include <CoreAudioCTypes/CoreAudioCTypes.h>
#include <CoreMIDITypes/CoreMIDITypes.h>
#define SIM_ONLY_C(name) __attribute__((swift_name("_C" #name)))
typedef struct OpaqueAudioComponentInstance *AudioComponentInstance SIM_ONLY_C(AudioComponentInstance);
typedef struct OpaqueAudioComponentInstance *AudioUnit SIM_ONLY_C(AudioUnit);
typedef struct OpaqueAudioComponent *AudioComponent SIM_ONLY_C(AudioComponent);
typedef struct OpaqueAUGraph *AUGraph SIM_ONLY_C(AUGraph);
typedef struct OpaqueAudioConverter *AudioConverterRef SIM_ONLY_C(AudioConverterRef);
typedef struct OpaqueAudioFileID *AudioFileID SIM_ONLY_C(AudioFileID);
typedef struct OpaqueAudioFileStreamID *AudioFileStreamID SIM_ONLY_C(AudioFileStreamID);
typedef struct OpaqueAudioQueue *AudioQueueRef SIM_ONLY_C(AudioQueueRef);
typedef struct OpaqueExtAudioFile *ExtAudioFileRef SIM_ONLY_C(ExtAudioFileRef);
typedef struct OpaqueMusicPlayer *MusicPlayer SIM_ONLY_C(MusicPlayer);
typedef struct OpaqueMusicSequence *MusicSequence SIM_ONLY_C(MusicSequence);
typedef struct OpaqueMusicTrack *MusicTrack SIM_ONLY_C(MusicTrack);
typedef int32_t AUNode SIM_ONLY_C(AUNode);
typedef uint32_t SystemSoundID SIM_ONLY_C(SystemSoundID), AudioFileTypeID SIM_ONLY_C(AudioFileTypeID), AudioFormatID SIM_ONLY_C(AudioFormatID), AudioFormatFlags SIM_ONLY_C(AudioFormatFlags),
  AudioUnitPropertyID SIM_ONLY_C(AudioUnitPropertyID), AudioUnitScope SIM_ONLY_C(AudioUnitScope), AudioUnitElement SIM_ONLY_C(AudioUnitElement),
  AudioUnitParameterID SIM_ONLY_C(AudioUnitParameterID);
typedef float AudioUnitParameterValue SIM_ONLY_C(AudioUnitParameterValue);
