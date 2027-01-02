// Audio Toolbox from Objective-C: callbacks, structures and constants reach the Swift module and come back. Run by swift.sh.
#import <Foundation/Foundation.h>
#import <AudioToolbox/AudioToolbox.h>
#import <AudioUnit/AudioUnit.h>
#import <CoreAudio/CoreAudioTypes.h>
#include <math.h>
static int failed, passed;
#define CHECK(what, ok) do { if (ok) passed++; else { failed++; printf("FAILED %s (line %d)\n", what, __LINE__); } } while (0)
#define OK(call) do { OSStatus s = (call); if (!s) passed++; else { failed++; printf("FAILED %s gave %d\n", #call, (int)s); } } while (0)
static int marker = 7;

static OSStatus tone(void *user, AudioUnitRenderActionFlags *flags, const AudioTimeStamp *at, UInt32 bus, UInt32 frames, AudioBufferList *data) {
  if (user != &marker || !(at->mFlags & kAudioTimeStampSampleTimeValid)) return -1;
  for (UInt32 b = 0; b < data->mNumberBuffers; b++) for (UInt32 i = 0; i < frames; i++) ((float *)data->mBuffers[b].mData)[i] = 0.25f;
  return noErr;
}
static int notified;
static OSStatus watch(void *user, AudioUnitRenderActionFlags *flags, const AudioTimeStamp *at, UInt32 bus, UInt32 frames, AudioBufferList *data) { if (user == &notified) notified++; return noErr; }

static AudioFileID source; static SInt64 nextPacket;
static OSStatus feed(AudioConverterRef c, UInt32 *packets, AudioBufferList *data, AudioStreamPacketDescription **descriptions, void *user) {
  static SInt16 samples[4096]; UInt32 bytes = sizeof samples;
  if (*packets > 4096) *packets = 4096;
  OSStatus s = AudioFileReadPacketData(source, false, &bytes, NULL, nextPacket, packets, samples); nextPacket += *packets;
  data->mBuffers[0].mData = samples; data->mBuffers[0].mDataByteSize = bytes; return s == kAudioFileEndOfFileError ? noErr : s;
}

static int played, running;
static void refill(void *user, AudioQueueRef queue, AudioQueueBufferRef buffer) { if (user == &played) played++; }
static void changed(void *user, AudioQueueRef queue, AudioQueuePropertyID property) { if (property == kAudioQueueProperty_IsRunning && user == &running) running++; }

static int properties; static UInt32 streamed; static AudioStreamBasicDescription found;
static void property(void *user, AudioFileStreamID stream, AudioFileStreamPropertyID id, AudioFileStreamPropertyFlags *flags) {
  properties++; if (id == kAudioFileStreamProperty_DataFormat) { UInt32 size = sizeof found; AudioFileStreamGetProperty(stream, id, &size, &found); }
}
static void packets(void *user, UInt32 bytes, UInt32 count, const void *data, AudioStreamPacketDescription *descriptions) { if (user == &streamed) streamed += count; }

int main(void) { @autoreleasepool {
  setvbuf(stdout, NULL, _IONBF, 0);
  NSString *path = [NSTemporaryDirectory() stringByAppendingPathComponent:@"audio-toolbox-test.wav"]; CFURLRef url = (__bridge CFURLRef)[NSURL fileURLWithPath:path];
  AudioStreamBasicDescription mono = { 44100, kAudioFormatLinearPCM, kAudioFormatFlagIsSignedInteger | kAudioFormatFlagIsPacked, 2, 1, 2, 1, 16, 0 };
  // Files
  AudioFileID file = NULL; OK(AudioFileCreateWithURL(url, kAudioFileWAVEType, &mono, kAudioFileFlags_EraseFile, &file));
  SInt16 wave[22050]; for (int i = 0; i < 22050; i++) wave[i] = (SInt16)(8000 * sin(i * 2 * M_PI * 441 / 44100));
  UInt32 count = 22050; OK(AudioFileWritePackets(file, false, sizeof wave, NULL, 0, &count, wave)); CHECK("all written", count == 22050); OK(AudioFileClose(file));
  OK(AudioFileOpenURL(url, kAudioFileReadPermission, 0, &source));
  AudioStreamBasicDescription read = { 0 }; UInt32 size = sizeof read; OK(AudioFileGetProperty(source, kAudioFilePropertyDataFormat, &size, &read));
  CHECK("the file's format", read.mSampleRate == 44100 && read.mChannelsPerFrame == 1 && read.mBitsPerChannel == 16);
  CHECK("no file", AudioFileOpenURL(NULL, kAudioFileReadPermission, 0, &file) == -50);
  // A converter that asks for its input
  AudioStreamBasicDescription stereo = { 22050, kAudioFormatLinearPCM, kAudioFormatFlagsNativeFloatPacked, 8, 1, 8, 2, 32, 0 }; AudioConverterRef converter = NULL;
  OK(AudioConverterNew(&mono, &stereo, &converter)); static float out[2 * 4000]; AudioBufferList list = { 1, { { 2, sizeof out, out } } }; UInt32 frames = 4000;
  OK(AudioConverterFillComplexBuffer(converter, feed, NULL, &frames, &list, NULL)); float most = 0; for (int i = 0; i < 8000; i++) most = fmaxf(most, out[i]);
  CHECK("converted", frames == 4000 && fabsf(most - 8000 / 32768.f) < 0.01f); OK(AudioConverterDispose(converter));
  // Extended files
  ExtAudioFileRef extended = NULL; OK(ExtAudioFileOpenURL(url, &extended)); OK(ExtAudioFileSetProperty(extended, kExtAudioFileProperty_ClientDataFormat, sizeof stereo, &stereo));
  frames = 1000; list.mBuffers[0].mDataByteSize = sizeof out; OK(ExtAudioFileRead(extended, &frames, &list)); CHECK("read", frames == 1000); OK(ExtAudioFileDispose(extended));
  // A graph with a callback, rendered here
  AudioComponentDescription mixer = { kAudioUnitType_Mixer, kAudioUnitSubType_MultiChannelMixer, kAudioUnitManufacturer_Apple, 0, 0 }; AudioUnit unit = NULL;
  AudioComponent component = AudioComponentFindNext(NULL, &mixer); CHECK("component", component != NULL); OK(AudioComponentInstanceNew(component, &unit));
  AURenderCallbackStruct call = { tone, &marker }; OK(AudioUnitSetProperty(unit, kAudioUnitProperty_SetRenderCallback, kAudioUnitScope_Input, 0, &call, sizeof call));
  OK(AudioUnitAddRenderNotify(unit, watch, &notified)); OK(AudioUnitSetParameter(unit, kMultiChannelMixerParam_Volume, kAudioUnitScope_Input, 0, 0.5, 0)); OK(AudioUnitInitialize(unit));
  float left[512], right[512]; struct { AudioBufferList list; AudioBuffer more; } two = { { 2, { { 1, sizeof left, left } } }, { 1, sizeof right, right } };
  AudioUnitRenderActionFlags flags = 0; AudioTimeStamp at = { 0 }; at.mFlags = kAudioTimeStampSampleTimeValid; OK(AudioUnitRender(unit, &flags, &at, 0, 512, &two.list));
  CHECK("rendered by the callback", fabsf(left[500] - 0.125f) < 0.001f && fabsf(right[500] - 0.125f) < 0.001f); CHECK("told before and after", notified == 2);
  OK(AudioComponentInstanceDispose(unit));
  AudioComponentDescription filter = { kAudioUnitType_Effect, kAudioUnitSubType_LowPassFilter, kAudioUnitManufacturer_Apple, 0, 0 }; OK(AudioComponentInstanceNew(AudioComponentFindNext(NULL, &filter), &unit));
  AudioUnitParameterInfo info = { { 0 } }; size = sizeof info; OK(AudioUnitGetProperty(unit, kAudioUnitProperty_ParameterInfo, kAudioUnitScope_Global, kLowPassParam_CutoffFrequency, &info, &size));
  CHECK("about a parameter", info.unit == kAudioUnitParameterUnit_Hertz && info.minValue == 10 && info.maxValue > 20000 && info.cfNameString); OK(AudioComponentInstanceDispose(unit));
  // Queues
  AudioQueueRef queue = NULL; AudioQueueBufferRef buffer = NULL; OK(AudioQueueNewOutput(&mono, refill, &played, CFRunLoopGetMain(), kCFRunLoopCommonModes, 0, &queue));
  OK(AudioQueueAddPropertyListener(queue, kAudioQueueProperty_IsRunning, changed, &running)); OK(AudioQueueAllocateBuffer(queue, 8820, &buffer));
  CHECK("a buffer's fields", buffer->mAudioDataBytesCapacity == 8820 && buffer->mAudioData && !buffer->mPacketDescriptions);
  memcpy(buffer->mAudioData, wave, 8820); buffer->mAudioDataByteSize = 8820; buffer->mUserData = &marker; OK(AudioQueueEnqueueBuffer(queue, buffer, 0, NULL)); OK(AudioQueueStart(queue, NULL));
  NSDate *end = [NSDate dateWithTimeIntervalSinceNow:3]; while (!played && end.timeIntervalSinceNow > 0) [[NSRunLoop mainRunLoop] runMode:NSDefaultRunLoopMode beforeDate:[NSDate dateWithTimeIntervalSinceNow:0.05]];
  CHECK("the buffer came back", played == 1); CHECK("running was told", running >= 1); OK(AudioQueueStop(queue, true)); OK(AudioQueueDispose(queue, true));
  __block int blocks = 0; OK(AudioQueueNewOutputWithDispatchQueue(&queue, &mono, 0, dispatch_get_global_queue(0, 0), ^(AudioQueueRef q, AudioQueueBufferRef b) { blocks++; }));
  OK(AudioQueueAllocateBuffer(queue, 882, &buffer)); memcpy(buffer->mAudioData, wave, 882); buffer->mAudioDataByteSize = 882; OK(AudioQueueEnqueueBuffer(queue, buffer, 0, NULL)); OK(AudioQueueStart(queue, NULL));
  for (int i = 0; i < 60 && !blocks; i++) usleep(50000);
  CHECK("the block was called", blocks == 1); OK(AudioQueueDispose(queue, true));
  // A stream in pieces
  AudioFileStreamID stream = NULL; OK(AudioFileStreamOpen(&streamed, property, packets, kAudioFileWAVEType, &stream)); NSData *all = [NSData dataWithContentsOfFile:path];
  for (NSUInteger i = 0; i < all.length; i += 1000) OK(AudioFileStreamParseBytes(stream, (UInt32)MIN(1000, all.length - i), (const char *)all.bytes + i, 0));
  CHECK("the stream's format and packets", properties > 2 && found.mSampleRate == 44100 && streamed == 22050); OK(AudioFileStreamClose(stream));
  // Notes
  MusicSequence sequence = NULL; MusicTrack track = NULL; OK(NewMusicSequence(&sequence)); OK(MusicSequenceNewTrack(sequence, &track)); MIDINoteMessage note = { 0, 60, 100, 0, 1 };
  OK(MusicTrackNewMIDINoteEvent(track, 2, &note)); MusicTimeStamp length = 0; size = sizeof length; OK(MusicTrackGetProperty(track, kSequenceTrackProperty_TrackLength, &length, &size));
  MusicSequenceType type = 0; OK(MusicSequenceGetSequenceType(sequence, &type)); CHECK("a track of three beats", length == 3 && type == kMusicSequenceType_Beats); OK(DisposeMusicSequence(sequence));
  // System sounds
  SystemSoundID sound = 0; __block int done = 0; OK(AudioServicesCreateSystemSoundID(url, &sound)); AudioServicesPlaySystemSoundWithCompletion(sound, ^{ done++; });
  for (int i = 0; i < 40 && !done; i++) { [[NSRunLoop mainRunLoop] runMode:NSDefaultRunLoopMode beforeDate:[NSDate dateWithTimeIntervalSinceNow:0.05]]; usleep(20000); }
  CHECK("the system sound ended", done == 1); OK(AudioServicesDisposeSystemSoundID(sound)); AudioFileClose(source);
  // Audio units as objects, whose classes are Swift's
  AUParameter *cutoff = [AUParameterTree createParameterWithIdentifier:@"cutoff" name:@"Cutoff" address:7 min:10 max:20000 unit:kAudioUnitParameterUnit_Hertz unitName:nil
    flags:kAudioUnitParameterFlag_IsReadable | kAudioUnitParameterFlag_IsWritable valueStrings:nil dependentParameters:nil];
  AUParameter *shape = [AUParameterTree createParameterWithIdentifier:@"shape" name:@"Shape" address:8 min:0 max:1 unit:kAudioUnitParameterUnit_Indexed unitName:nil flags:0 valueStrings:@[@"Sine", @"Square"] dependentParameters:@[@7]];
  AUParameterTree *tree = [AUParameterTree createTreeWithChildren:@[[AUParameterTree createGroupWithIdentifier:@"filter" name:@"Filter" children:@[cutoff]], shape]];
  CHECK("a tree", tree.allParameters.count == 2 && [tree parameterWithAddress:7] == cutoff && [cutoff.keyPath isEqual:@"filter.cutoff"] && [shape isKindOfClass:AUParameterNode.class]);
  CHECK("a parameter's fields", cutoff.unit == kAudioUnitParameterUnit_Hertz && cutoff.flags == (kAudioUnitParameterFlag_IsReadable | kAudioUnitParameterFlag_IsWritable) && cutoff.maxValue == 20000 && shape.valueStrings.count == 2);
  __block AUValue set = 0, heard = 0; tree.implementorValueObserver = ^(AUParameter *p, AUValue v) { set = v; }; tree.implementorStringFromValueCallback = ^(AUParameter *p, const AUValue *v) { return [NSString stringWithFormat:@"%.0f!", v ? *v : p.value]; };
  AUParameterObserverToken token = [tree tokenByAddingParameterObserver:^(AUParameterAddress a, AUValue v) { if (a == 7) heard = v; }];
  cutoff.value = 440; AUValue some = 12; CHECK("blocks of a tree", set == 440 && heard == 440 && cutoff.value == 440 && [[cutoff stringFromValue:&some] isEqual:@"12!"]);
  [cutoff setValue:50000 originator:token]; CHECK("inside its bounds, and the originator isn't told", set == 20000 && heard == 440); [tree removeParameterObserver:token];
  printf("audio_toolbox: %d passed, %d failed\n", passed, failed); return failed != 0;
} }
