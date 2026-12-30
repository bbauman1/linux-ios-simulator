// Samples shown and played on time: AVSampleBufferDisplayLayer, the renderers and their synchronizer.
#import <AVFoundation/AVFoundation.h>
#import <VideoToolbox/VideoToolbox.h>
NSNotificationName const AVSampleBufferDisplayLayerReadyForDisplayDidChangeNotification = @"AVSampleBufferDisplayLayerReadyForDisplayDidChangeNotification",
  AVSampleBufferDisplayLayerFailedToDecodeNotification = @"AVSampleBufferDisplayLayerFailedToDecodeNotification", AVSampleBufferDisplayLayerRequiresFlushToResumeDecodingDidChangeNotification = @"AVSampleBufferDisplayLayerRequiresFlushToResumeDecodingDidChangeNotification",
  AVSampleBufferAudioRendererWasFlushedAutomaticallyNotification = @"AVSampleBufferAudioRendererWasFlushedAutomaticallyNotification";
static CMTimebaseRef NewTimebase(void) { CMTimebaseRef t = NULL; CMTimebaseCreateWithSourceClock(NULL, CMClockGetHostTimeClock(), &t); return t; }

/// The samples of one renderer. A timer lets them out as their time comes, and asks the app for more while there is room.
@interface SIMSampleQueue : NSObject
@property(nonatomic) CMTimebaseRef timebase;  // not kept: `clock` is
@property(nonatomic, copy) void (^show)(CMSampleBufferRef);
@property(nonatomic) double ahead;  // seconds of samples that make it full
@end
@implementation SIMSampleQueue { NSMutableArray *_samples; dispatch_source_t _timer; dispatch_queue_t _queue; void (^_more)(void); id _clock; NSUInteger _turn; _Atomic BOOL _asking; }
- (instancetype)init { if (self = [super init]) _samples = [NSMutableArray new], _ahead = 0.5; return self; }
- (void)setTimebase:(CMTimebaseRef)t { @synchronized(self) { _clock = (__bridge id)t; } }
- (CMTimebaseRef)timebase { return (__bridge CMTimebaseRef)_clock; }
- (void)dealloc { if (_timer) dispatch_source_cancel(_timer); }
- (BOOL)ready {
  @synchronized(self) {
    if (!_samples.count) return YES;
    double first = CMTimeGetSeconds(CMSampleBufferGetPresentationTimeStamp((__bridge CMSampleBufferRef)_samples[0])), last = CMTimeGetSeconds(CMSampleBufferGetPresentationTimeStamp((__bridge CMSampleBufferRef)_samples.lastObject));
    return _samples.count < 120 && !(last - first > _ahead);
  }
}
- (void)add:(CMSampleBufferRef)b {
  NSArray *each = (__bridge NSArray *)CMSampleBufferGetSampleAttachmentsArray(b, false);
  BOOL now = [[each.firstObject objectForKey:(__bridge id)kCMSampleAttachmentKey_DisplayImmediately] boolValue];
  @synchronized(self) {
    if (_clock && !now && CMTIME_IS_NUMERIC(CMSampleBufferGetPresentationTimeStamp(b))) { [_samples addObject:(__bridge id)b]; [self run]; return; }
  }
  _show(b);
}
- (void)run {
  if (_timer) return;
  _timer = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, dispatch_get_global_queue(0, 0));
  dispatch_source_set_timer(_timer, DISPATCH_TIME_NOW, NSEC_PER_SEC / 60, NSEC_PER_MSEC);
  __weak SIMSampleQueue *weak = self;
  dispatch_source_set_event_handler(_timer, ^{ [weak tick]; });
  dispatch_resume(_timer);
}
- (void)tick {
  id due = nil;
  @synchronized(self) {
    double now = _clock ? CMTimeGetSeconds(CMTimebaseGetTime((__bridge CMTimebaseRef)_clock)) : INFINITY;
    while (_samples.count && CMTimeGetSeconds(CMSampleBufferGetPresentationTimeStamp((__bridge CMSampleBufferRef)_samples[0])) <= now) { due = _samples[0]; [_samples removeObjectAtIndex:0]; }
    if (!_samples.count && !_more) { dispatch_source_cancel(_timer); _timer = nil; }
  }
  if (due) _show((__bridge CMSampleBufferRef)due);
  [self ask];
}
- (void)ask {
  void (^more)(void); dispatch_queue_t queue; NSUInteger turn;
  @synchronized(self) { more = _more; queue = _queue; turn = _turn; }
  if (!more || !self.ready || _asking) return;
  _asking = YES;
  dispatch_async(queue, ^{
    BOOL still; @synchronized(self) { still = turn == self->_turn; }
    if (still) more();
    self->_asking = NO;
  });
}
- (void)want:(void (^)(void))block on:(dispatch_queue_t)q { @synchronized(self) { _more = [block copy]; _queue = q; _turn++; [self run]; } }
- (void)stop { @synchronized(self) { _more = nil; _queue = nil; _turn++; } }
- (void)clear { @synchronized(self) { [_samples removeAllObjects]; } }
@end

@interface AVSampleBufferDisplayLayer ()
- (void)simShow:(id)picture;
@end
@interface AVSampleBufferVideoRenderer ()
@property(nonatomic, readonly) SIMSampleQueue *samples;
@property(nonatomic, weak) AVSampleBufferDisplayLayer *layer;
@property(nonatomic, strong) id own;  // the timebase it has when nobody else gives it one
@end
@implementation AVSampleBufferVideoRenderer { id _session; }
- (instancetype)init {
  if (!(self = [super init])) return nil;
  _samples = [SIMSampleQueue new];
  _own = (__bridge_transfer id)NewTimebase();
  __weak AVSampleBufferVideoRenderer *weak = self;
  _samples.show = ^(CMSampleBufferRef b) { [weak show:b]; };
  return self;
}
- (void)show:(CMSampleBufferRef)b {
  CVImageBufferRef picture = CMSampleBufferGetImageBuffer(b);
  if (!picture) return;
  CGImageRef image = NULL;
  VTCreateCGImageFromCVPixelBuffer(picture, NULL, &image);
  id contents = (__bridge_transfer id)image;
  dispatch_async(dispatch_get_main_queue(), ^{ [self.layer simShow:contents]; });
}
- (CMTimebaseRef)timebase { return _samples.timebase ?: (__bridge CMTimebaseRef)_own; }
- (AVQueuedSampleBufferRenderingStatus)status { return AVQueuedSampleBufferRenderingStatusRendering; }
- (NSError *)error { return nil; }
- (BOOL)requiresFlushToResumeDecoding { return NO; }
- (BOOL)isReadyForMoreMediaData { return _samples.ready; }
- (void)enqueueSampleBuffer:(CMSampleBufferRef)b { if (CMSampleBufferGetImageBuffer(b)) [_samples add:b]; else [self decode:b]; }
// Compressed samples become pictures at once, and wait as those.
- (void)decode:(CMSampleBufferRef)b {
  CMFormatDescriptionRef format = CMSampleBufferGetFormatDescription(b);
  if (!format || !CMSampleBufferGetDataBuffer(b)) return;
  @synchronized(self) {
    VTDecompressionSessionRef s = (__bridge VTDecompressionSessionRef)_session;
    if (!s || !VTDecompressionSessionCanAcceptFormatDescription(s, format)) {
      if (s) VTDecompressionSessionFinishDelayedFrames(s);
      _session = nil;
      VTDecompressionSessionCreate(NULL, format, NULL, (__bridge CFDictionaryRef)@{(__bridge id)kCVPixelBufferPixelFormatTypeKey : @(kCVPixelFormatType_32BGRA)}, NULL, &s);
      if (!s) return;
      _session = (__bridge_transfer id)s;
    }
    NSDictionary *first = [(__bridge NSArray *)CMSampleBufferGetSampleAttachmentsArray(b, false) firstObject];
    const BOOL now = [first[(__bridge id)kCMSampleAttachmentKey_DisplayImmediately] boolValue], hidden = [first[(__bridge id)kCMSampleAttachmentKey_DoNotDisplay] boolValue];
    SIMSampleQueue *queue = _samples;
    VTDecompressionSessionDecodeFrameWithOutputHandler(s, b, 0, NULL, ^(OSStatus r, VTDecodeInfoFlags f, CVImageBufferRef image, CMTime at, CMTime length) {
      if (!image || hidden) return;
      CMVideoFormatDescriptionRef shape = NULL; CMSampleBufferRef ready = NULL;
      const CMSampleTimingInfo t = {length, at, kCMTimeInvalid};
      CMVideoFormatDescriptionCreateForImageBuffer(NULL, image, &shape);
      CMSampleBufferCreateReadyWithImageBuffer(NULL, image, shape, &t, &ready);
      if (now) [(__bridge NSMutableDictionary *)CFArrayGetValueAtIndex(CMSampleBufferGetSampleAttachmentsArray(ready, true), 0) setObject:@YES forKey:(__bridge id)kCMSampleAttachmentKey_DisplayImmediately];
      [queue add:ready];
      CFRelease(ready); CFRelease(shape);
    });
  }
}
- (void)flush { @synchronized(self) { _session = nil; } [_samples clear]; }
- (void)flushWithRemovalOfDisplayedImage:(BOOL)remove completionHandler:(void (^)(void))done {
  [self flush];
  dispatch_async(dispatch_get_main_queue(), ^{ if (remove) [self.layer simShow:nil]; if (done) done(); });
}
- (void)requestMediaDataWhenReadyOnQueue:(dispatch_queue_t)q usingBlock:(void (^)(void))b { [_samples want:b on:q]; }
- (void)stopRequestingMediaData { [_samples stop]; }
@end
@implementation AVSampleBufferDisplayLayer { AVSampleBufferVideoRenderer *_renderer; }
@synthesize videoGravity = _gravity, readyForDisplay = _shows;
// Apps keep a still picture on top until the layer says that it has one of its own.
- (void)simShow:(id)picture {
  self.contents = picture;
  if (_shows == (picture != nil)) return;
  _shows = picture != nil;
  [NSNotificationCenter.defaultCenter postNotificationName:AVSampleBufferDisplayLayerReadyForDisplayDidChangeNotification object:self];
}
- (AVSampleBufferVideoRenderer *)sampleBufferRenderer { @synchronized(self) { if (!_renderer) _renderer = [AVSampleBufferVideoRenderer new], _renderer.layer = self; return _renderer; } }
- (AVLayerVideoGravity)videoGravity { return _gravity ?: AVLayerVideoGravityResizeAspect; }
- (void)setVideoGravity:(AVLayerVideoGravity)g {
  _gravity = [g copy];
  self.contentsGravity = [g isEqual:AVLayerVideoGravityResize] ? kCAGravityResize : [g isEqual:AVLayerVideoGravityResizeAspectFill] ? kCAGravityResizeAspectFill : kCAGravityResizeAspect;
}
- (CMTimebaseRef)controlTimebase { return self.sampleBufferRenderer.samples.timebase; }
- (void)setControlTimebase:(CMTimebaseRef)t { self.sampleBufferRenderer.samples.timebase = t; }
- (CMTimebaseRef)timebase { return self.sampleBufferRenderer.timebase; }
- (AVQueuedSampleBufferRenderingStatus)status { return self.sampleBufferRenderer.status; }
- (NSError *)error { return nil; }
- (BOOL)requiresFlushToResumeDecoding { return NO; }
- (BOOL)isReadyForMoreMediaData { return self.sampleBufferRenderer.readyForMoreMediaData; }
- (void)enqueueSampleBuffer:(CMSampleBufferRef)b { [self.sampleBufferRenderer enqueueSampleBuffer:b]; }
- (void)flush { [self.sampleBufferRenderer flush]; }
- (void)flushAndRemoveImage { [self.sampleBufferRenderer flush]; [self simShow:nil]; }
- (void)requestMediaDataWhenReadyOnQueue:(dispatch_queue_t)q usingBlock:(void (^)(void))b { [self.sampleBufferRenderer requestMediaDataWhenReadyOnQueue:q usingBlock:b]; }
- (void)stopRequestingMediaData { [self.sampleBufferRenderer stopRequestingMediaData]; }
@end
@interface AVSampleBufferAudioRenderer ()
@property(nonatomic, readonly) SIMSampleQueue *samples;
@property(nonatomic, strong) id own;
@end
@implementation AVSampleBufferAudioRenderer
- (instancetype)init {
  if (!(self = [super init])) return nil;
  _volume = 1; _samples = [SIMSampleQueue new]; _samples.ahead = 1; _samples.show = ^(CMSampleBufferRef b) {};
  _own = (__bridge_transfer id)NewTimebase(); _samples.timebase = (__bridge CMTimebaseRef)_own;
  return self;
}
- (CMTimebaseRef)timebase { return _samples.timebase; }
- (AVQueuedSampleBufferRenderingStatus)status { return AVQueuedSampleBufferRenderingStatusRendering; }
- (NSError *)error { return nil; }
- (BOOL)isReadyForMoreMediaData { return _samples.ready; }
- (void)enqueueSampleBuffer:(CMSampleBufferRef)b { [_samples add:b]; }
- (void)flush { [_samples clear]; }
- (void)requestMediaDataWhenReadyOnQueue:(dispatch_queue_t)q usingBlock:(void (^)(void))b { [_samples want:b on:q]; }
- (void)stopRequestingMediaData { [_samples stop]; }
@end
@implementation AVSampleBufferRenderSynchronizer { id _clock; NSMutableArray *_all; }
- (instancetype)init { if (self = [super init]) _clock = (__bridge_transfer id)NewTimebase(), _all = [NSMutableArray new]; return self; }
- (CMTimebaseRef)timebase { return (__bridge CMTimebaseRef)_clock; }
- (float)rate { return CMTimebaseGetRate(self.timebase); }
- (void)setRate:(float)r { CMTimebaseSetRate(self.timebase, r); }
- (CMTime)currentTime { return CMTimebaseGetTime(self.timebase); }
- (void)setRate:(float)r time:(CMTime)t { if (CMTIME_IS_NUMERIC(t)) CMTimebaseSetRateAndAnchorTime(self.timebase, r, t, kCMTimeInvalid); else self.rate = r; }
- (NSArray *)renderers { @synchronized(self) { return [_all copy]; } }
static SIMSampleQueue *Queue(id r) { return [r isKindOfClass:AVSampleBufferDisplayLayer.class] ? [r sampleBufferRenderer].samples : [r samples]; }
- (void)addRenderer:(id<AVQueuedSampleBufferRendering>)r { @synchronized(self) { [_all addObject:r]; } Queue(r).timebase = self.timebase; }
- (void)removeRenderer:(id<AVQueuedSampleBufferRendering>)r atTime:(CMTime)t completionHandler:(void (^)(BOOL))done {
  BOOL had; @synchronized(self) { had = [_all containsObject:r]; [_all removeObject:r]; }
  if (had) { Queue(r).timebase = [r isKindOfClass:AVSampleBufferAudioRenderer.class] ? (__bridge CMTimebaseRef)[(AVSampleBufferAudioRenderer *)r own] : NULL; [Queue(r) clear]; }
  if (done) dispatch_async(dispatch_get_main_queue(), ^{ done(had); });
}
- (id)addPeriodicTimeObserverForInterval:(CMTime)i queue:(dispatch_queue_t)q usingBlock:(void (^)(CMTime))b {
  dispatch_source_t t = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, q ?: dispatch_get_main_queue());
  uint64_t every = MAX(0.001, CMTimeGetSeconds(i)) * NSEC_PER_SEC;
  dispatch_source_set_timer(t, dispatch_time(DISPATCH_TIME_NOW, every), every, NSEC_PER_MSEC);
  __weak AVSampleBufferRenderSynchronizer *weak = self;
  dispatch_source_set_event_handler(t, ^{ AVSampleBufferRenderSynchronizer *me = weak; if (me.rate != 0) b(me.currentTime); });
  dispatch_resume(t);
#if OS_OBJECT_USE_OBJC  // the custom Swift compiler's libdispatch
  return t;
#else
  return (__bridge_transfer id)(void *)t;
#endif
}
#if OS_OBJECT_USE_OBJC
- (void)removeTimeObserver:(id)o { dispatch_source_cancel(o); }
#else
- (void)removeTimeObserver:(id)o { dispatch_source_cancel((__bridge dispatch_source_t)o); }
#endif
@end

Boolean VTIsHardwareDecodeSupported(CMVideoCodecType c) { return false; }
extern CGImageRef SIMPixelBufferImage(CVPixelBufferRef b) CF_RETURNS_RETAINED;  // in CoreImage.m
OSStatus VTCreateCGImageFromCVPixelBuffer(CVPixelBufferRef b, CFDictionaryRef o, CGImageRef *out) {
  *out = b ? SIMPixelBufferImage(b) : NULL;
  return *out ? noErr : -12902;
}
