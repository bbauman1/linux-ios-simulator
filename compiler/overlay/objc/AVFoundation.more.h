#ifndef __swift__
NS_ASSUME_NONNULL_BEGIN
@protocol AVAsynchronousKeyValueLoading
- (AVKeyValueStatus)statusOfValueForKey:(NSString *)key error:(NSError *_Nullable *_Nullable)outError;
- (void)loadValuesAsynchronouslyForKeys:(NSArray<NSString *> *)keys completionHandler:(nullable void (^)(void))handler;
@end
typedef void (^AVAudioNodeTapBlock)(AVAudioPCMBuffer *buffer, AVAudioTime *when);
typedef void (^AVAudioNodeCompletionHandler)(void);
typedef void (^AVAudioPlayerNodeCompletionHandler)(AVAudioPlayerNodeCompletionCallbackType callbackType);
typedef AVAudioBuffer *_Nullable (^AVAudioConverterInputBlock)(AVAudioPacketCount inNumberOfPackets, AVAudioConverterInputStatus *outStatus);
typedef OSStatus (^AVAudioSourceNodeRenderBlock)(BOOL *isSilence, const AudioTimeStamp *timestamp, AVAudioFrameCount frameCount, AudioBufferList *outputData);
typedef OSStatus (^AVAudioSinkNodeReceiverBlock)(const AudioTimeStamp *timestamp, AVAudioFrameCount frameCount, const AudioBufferList *inputData);
typedef const AudioBufferList *_Nullable (^AVAudioIONodeInputBlock)(AVAudioFrameCount inNumberOfFrames);
typedef AVAudioEngineManualRenderingStatus (^AVAudioEngineManualRenderingBlock)(AVAudioFrameCount numberOfFrames, AudioBufferList *outBuffer, OSStatus *_Nullable outError);
typedef void (^AVAssetImageGeneratorCompletionHandler)(CMTime requestedTime, CGImageRef _Nullable image, CMTime actualTime, AVAssetImageGeneratorResult result, NSError *_Nullable error);
typedef AVAudio3DPoint AVAudio3DVector;
static inline AVAudio3DPoint AVAudioMake3DPoint(float x, float y, float z) { return (AVAudio3DPoint){x, y, z}; }
static inline AVAudio3DVector AVAudioMake3DVector(float x, float y, float z) { return (AVAudio3DVector){x, y, z}; }
static inline AVAudio3DAngularOrientation AVAudioMake3DAngularOrientation(float yaw, float pitch, float roll) { return (AVAudio3DAngularOrientation){yaw, pitch, roll}; }
/// The largest rectangle of that shape inside another one, in its middle
static inline CGRect AVMakeRectWithAspectRatioInsideRect(CGSize shape, CGRect r) {
  if (shape.width <= 0 || shape.height <= 0) return r;
  CGFloat scale = MIN(r.size.width / shape.width, r.size.height / shape.height), w = shape.width * scale, h = shape.height * scale;
  return CGRectMake(r.origin.x + (r.size.width - w) / 2, r.origin.y + (r.size.height - h) / 2, w, h);
}
NS_ASSUME_NONNULL_END
#endif
