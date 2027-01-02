#import <CoreMedia/CoreMedia.h>
#import <objc/runtime.h>
#include <time.h>
static char kAttachments;  // a dictionary of values, and one of modes under NSNull
@interface SIMFormatDescription : NSObject {
@public
  CMMediaType media;
  CMVideoDimensions size;
  FourCharCode kind;
  AudioStreamBasicDescription sound;
  NSDictionary *extensions;
  NSData *layout;
}
@end
@implementation SIMFormatDescription
@end
@interface SIMSampleBuffer : NSObject {
@public
  id image, data;
  SIMFormatDescription *format;
  CMSampleTimingInfo timing;  // of the first sample; the others follow it
  CMItemCount count;
  size_t *sizes; CMItemCount sizeCount;
  NSArray<NSMutableDictionary *> *attachments;
  BOOL invalid;
}
@end
@implementation SIMSampleBuffer
- (void)dealloc { free(sizes); }
@end
static SIMFormatDescription *format(CMFormatDescriptionRef d) { return (__bridge SIMFormatDescription *)d; }
static SIMSampleBuffer *sample(CMSampleBufferRef b) { return (__bridge SIMSampleBuffer *)b; }

CMMediaType CMFormatDescriptionGetMediaType(CMFormatDescriptionRef d) { return d ? format(d)->media : 0; }
FourCharCode CMFormatDescriptionGetMediaSubType(CMFormatDescriptionRef d) { return d ? format(d)->kind : 0; }
CMVideoDimensions CMVideoFormatDescriptionGetDimensions(CMVideoFormatDescriptionRef d) { return d ? format(d)->size : (CMVideoDimensions){0, 0}; }
const AudioStreamBasicDescription *CMAudioFormatDescriptionGetStreamBasicDescription(CMAudioFormatDescriptionRef d) { return d && format(d)->media == kCMMediaType_Audio ? &format(d)->sound : NULL; }
OSStatus CMVideoFormatDescriptionCreateForImageBuffer(CFAllocatorRef a, CVImageBufferRef b, CMVideoFormatDescriptionRef *out) {
  if (!b || !out) return kCMSampleBufferError_AllocationFailed;
  SIMFormatDescription *d = [SIMFormatDescription new];
  d->size = (CMVideoDimensions){(int32_t)CVPixelBufferGetWidth(b), (int32_t)CVPixelBufferGetHeight(b)};
  d->media = kCMMediaType_Video;
  d->kind = CVPixelBufferGetPixelFormatType(b);
  *out = (__bridge_retained CMVideoFormatDescriptionRef)d;
  return noErr;
}
OSStatus CMSampleBufferCreateForImageBuffer(CFAllocatorRef a, CVImageBufferRef b, bool ready, OSStatus (*makeReady)(CMSampleBufferRef, void *), void *info, CMVideoFormatDescriptionRef d, const CMSampleTimingInfo *timing, CMSampleBufferRef *out) {
  if (!b || !d || !timing || !out) return kCMSampleBufferError_AllocationFailed;
  SIMSampleBuffer *s = [SIMSampleBuffer new];
  s->image = (__bridge id)b, s->format = format(d), s->timing = *timing, s->count = 1;
  *out = (__bridge_retained CMSampleBufferRef)s;
  return noErr;
}
OSStatus CMSampleBufferCreateCopyWithNewTiming(CFAllocatorRef a, CMSampleBufferRef b, CMItemCount n, const CMSampleTimingInfo *timing, CMSampleBufferRef *out) {
  if (!b || !out) return kCMSampleBufferError_AllocationFailed;
  SIMSampleBuffer *old = sample(b), *s = [SIMSampleBuffer new];
  s->image = old->image, s->data = old->data, s->format = old->format, s->count = old->count, s->timing = n > 0 && timing ? *timing : old->timing;
  if (old->sizeCount) s->sizes = memcpy(malloc(old->sizeCount * sizeof(size_t)), old->sizes, old->sizeCount * sizeof(size_t)), s->sizeCount = old->sizeCount;
  if (old->attachments) { NSMutableArray *all = [NSMutableArray new]; for (NSDictionary *d in old->attachments) [all addObject:[d mutableCopy]]; s->attachments = all; }
  NSDictionary *whole = objc_getAssociatedObject(old, &kAttachments);
  if (whole) objc_setAssociatedObject(s, &kAttachments, [whole mutableCopy], OBJC_ASSOCIATION_RETAIN);
  *out = (__bridge_retained CMSampleBufferRef)s;
  return noErr;
}
CVImageBufferRef CMSampleBufferGetImageBuffer(CMSampleBufferRef b) { return b ? (__bridge CVImageBufferRef)sample(b)->image : NULL; }
CMBlockBufferRef CMSampleBufferGetDataBuffer(CMSampleBufferRef b) { return b ? (__bridge CMBlockBufferRef)sample(b)->data : NULL; }
CMFormatDescriptionRef CMSampleBufferGetFormatDescription(CMSampleBufferRef b) { return b ? (__bridge CMFormatDescriptionRef)sample(b)->format : NULL; }
CMTime CMSampleBufferGetPresentationTimeStamp(CMSampleBufferRef b) { return b ? sample(b)->timing.presentationTimeStamp : kCMTimeInvalid; }
CMTime CMSampleBufferGetOutputPresentationTimeStamp(CMSampleBufferRef b) { return CMSampleBufferGetPresentationTimeStamp(b); }
CMTime CMSampleBufferGetDuration(CMSampleBufferRef b) { return !b ? kCMTimeInvalid : sample(b)->count == 1 ? sample(b)->timing.duration : CMTimeMake(sample(b)->timing.duration.value * sample(b)->count, sample(b)->timing.duration.timescale); }
CMItemCount CMSampleBufferGetNumSamples(CMSampleBufferRef b) { return b ? sample(b)->count : 0; }
Boolean CMSampleBufferDataIsReady(CMSampleBufferRef b) { return b != NULL; }
OSStatus CMSampleBufferGetSampleTimingInfo(CMSampleBufferRef b, CMItemIndex at, CMSampleTimingInfo *out) {
  if (!b || !out || at < 0) return kCMSampleBufferError_AllocationFailed;
  if (at >= sample(b)->count) return kCMSampleBufferError_SampleIndexOutOfRange;
  *out = sample(b)->timing;  // of the first; the others follow it
  if (at && CMTIME_IS_NUMERIC(out->duration)) {
    const CMTime later = CMTimeMake(out->duration.value * at, out->duration.timescale);
    if (CMTIME_IS_NUMERIC(out->presentationTimeStamp)) out->presentationTimeStamp = CMTimeAdd(out->presentationTimeStamp, later);
    if (CMTIME_IS_NUMERIC(out->decodeTimeStamp)) out->decodeTimeStamp = CMTimeAdd(out->decodeTimeStamp, later);
  }
  return noErr;
}
OSStatus CMSampleBufferGetSampleTimingInfoArray(CMSampleBufferRef b, CMItemCount n, CMSampleTimingInfo *out, CMItemCount *needed) {
  if (!b) return kCMSampleBufferError_AllocationFailed;
  if (needed) *needed = 1;
  if (out && n > 0) *out = sample(b)->timing;
  return noErr;
}
OSStatus CMSampleBufferGetAudioBufferListWithRetainedBlockBuffer(CMSampleBufferRef b, size_t *needed, AudioBufferList *out, size_t size, CFAllocatorRef x, CFAllocatorRef y, uint32_t flags, CMBlockBufferRef *block) {
  if (block) *block = NULL;
  return kCMSampleBufferError_AllocationFailed;
}
CFTypeRef CMGetAttachment(CFTypeRef target, CFStringRef key, CMAttachmentMode *mode) {
  NSArray *one = [objc_getAssociatedObject((__bridge id)target, &kAttachments) objectForKey:(__bridge id)key];
  if (one && mode) *mode = [one[1] unsignedIntValue];
  return (__bridge CFTypeRef)one[0];
}
void CMSetAttachment(CFTypeRef target, CFStringRef key, CFTypeRef value, CMAttachmentMode mode) {
  if (!target || !key) return;
  if (!value) { CMRemoveAttachment(target, key); return; }
  @synchronized((__bridge id)target) {
    NSMutableDictionary *all = [NSMutableDictionary dictionaryWithDictionary:objc_getAssociatedObject((__bridge id)target, &kAttachments) ?: @{}];
    all[(__bridge id)key] = @[ (__bridge id)value, @(mode) ];
    objc_setAssociatedObject((__bridge id)target, &kAttachments, all, OBJC_ASSOCIATION_RETAIN);
  }
}
CFDictionaryRef CMCopyDictionaryOfAttachments(CFAllocatorRef a, CFTypeRef target, CMAttachmentMode mode) {
  if (!target) return NULL;
  NSMutableDictionary *d = [NSMutableDictionary dictionary];
  // Image buffers keep their own; both kinds count.
  if (CFGetTypeID(target) == CVPixelBufferGetTypeID()) [d addEntriesFromDictionary:(__bridge_transfer NSDictionary *)CVBufferCopyAttachments((CVBufferRef)target, mode) ?: @{}];
  @synchronized((__bridge id)target) {
    [(NSDictionary *)objc_getAssociatedObject((__bridge id)target, &kAttachments) enumerateKeysAndObjectsUsingBlock:^(id k, NSArray *one, BOOL *stop) {
      if ([one[1] unsignedIntValue] == mode) d[k] = one[0];
    }];
  }
  return d.count ? (__bridge_retained CFDictionaryRef)[d copy] : NULL;
}
void CMRemoveAttachment(CFTypeRef target, CFStringRef key) {
  if (!target || !key) return;
  @synchronized((__bridge id)target) {
    NSMutableDictionary *all = [objc_getAssociatedObject((__bridge id)target, &kAttachments) mutableCopy];
    [all removeObjectForKey:(__bridge id)key];
    objc_setAssociatedObject((__bridge id)target, &kAttachments, all, OBJC_ASSOCIATION_RETAIN);
  }
}
const CFStringRef kCMSampleBufferAttachmentKey_DroppedFrameReason = CFSTR("DroppedFrameReason");
const CFStringRef kCMSampleBufferAttachmentKey_ResetDecoderBeforeDecoding = CFSTR("ResetDecoderBeforeDecoding"), kCMSampleBufferAttachmentKey_EndsPreviousSampleDuration = CFSTR("EndsPreviousSampleDuration"),
    kCMSampleBufferAttachmentKey_DrainAfterDecoding = CFSTR("DrainAfterDecoding");
const CFStringRef kCMSampleAttachmentKey_DisplayImmediately = CFSTR("DisplayImmediately"), kCMSampleAttachmentKey_NotSync = CFSTR("NotSync"),
    kCMSampleAttachmentKey_DependsOnOthers = CFSTR("DependsOnOthers"), kCMSampleAttachmentKey_DoNotDisplay = CFSTR("DoNotDisplay");
CFArrayRef CMSampleBufferGetSampleAttachmentsArray(CMSampleBufferRef b, bool create) {
  if (!b) return NULL;
  if (!sample(b)->attachments && create) { NSMutableArray *all = [NSMutableArray new]; for (CMItemCount i = 0; i < sample(b)->count; i++) [all addObject:[NSMutableDictionary new]]; sample(b)->attachments = all; }
  return (__bridge CFArrayRef)sample(b)->attachments;
}

// MARK: Formats and bytes
OSStatus CMVideoFormatDescriptionCreate(CFAllocatorRef a, CMVideoCodecType codec, int32_t w, int32_t h, CFDictionaryRef extensions, CMVideoFormatDescriptionRef *out) {
  SIMFormatDescription *d = [SIMFormatDescription new];
  d->media = kCMMediaType_Video; d->kind = codec; d->size = (CMVideoDimensions){w, h}; d->extensions = [(__bridge NSDictionary *)extensions copy];
  *out = (__bridge_retained CMVideoFormatDescriptionRef)d;
  return noErr;
}
OSStatus CMAudioFormatDescriptionCreate(CFAllocatorRef a, const AudioStreamBasicDescription *sound, size_t ls, const AudioChannelLayout *layout, size_t cs, const void *cookie, CFDictionaryRef extensions, CMAudioFormatDescriptionRef *out) {
  SIMFormatDescription *d = [SIMFormatDescription new];
  d->media = kCMMediaType_Audio; d->kind = sound->mFormatID; d->sound = *sound; d->extensions = [(__bridge NSDictionary *)extensions copy];
  if (layout && ls) d->layout = [NSData dataWithBytes:layout length:ls];
  *out = (__bridge_retained CMAudioFormatDescriptionRef)d;
  return noErr;
}
const AudioChannelLayout *CMAudioFormatDescriptionGetChannelLayout(CMAudioFormatDescriptionRef d, size_t *size) {
  NSData *l = d ? format(d)->layout : nil;
  if (size) *size = l.length;
  return l.bytes;
}
Boolean CMFormatDescriptionEqual(CMFormatDescriptionRef a, CMFormatDescriptionRef b) {
  if (a == b) return true;
  if (!a || !b) return false;
  SIMFormatDescription *x = format(a), *y = format(b);
  AudioStreamBasicDescription p = x->sound, q = y->sound;
  return x->media == y->media && x->kind == y->kind && x->size.width == y->size.width && x->size.height == y->size.height && p.mSampleRate == q.mSampleRate && p.mFormatID == q.mFormatID &&
         p.mFormatFlags == q.mFormatFlags && p.mBytesPerPacket == q.mBytesPerPacket && p.mFramesPerPacket == q.mFramesPerPacket && p.mBytesPerFrame == q.mBytesPerFrame &&
         p.mChannelsPerFrame == q.mChannelsPerFrame && p.mBitsPerChannel == q.mBitsPerChannel && (x->layout == y->layout || [x->layout isEqual:y->layout]) &&
         (x->extensions == y->extensions || [x->extensions isEqual:y->extensions]);
}
CFDictionaryRef CMFormatDescriptionGetExtensions(CMFormatDescriptionRef d) { return (__bridge CFDictionaryRef)format(d)->extensions; }
@interface SIMBlockBuffer : NSObject {
@public
  char *memory; size_t whole, offset, length;
  BOOL owned; CMBlockBufferCustomBlockSource source;
  id whose;  // the buffer that this is a part of
}
@end
@implementation SIMBlockBuffer
- (void)dealloc { if (source.FreeBlock) source.FreeBlock(source.refCon, memory, whole); else if (owned) free(memory); }
@end
static SIMBlockBuffer *block(CMBlockBufferRef b) { return (__bridge SIMBlockBuffer *)b; }
OSStatus CMBlockBufferCreateWithMemoryBlock(CFAllocatorRef a, void *memory, size_t whole, CFAllocatorRef with, const CMBlockBufferCustomBlockSource *source, size_t offset, size_t length, CMBlockBufferFlags flags, CMBlockBufferRef *out) {
  if (offset + length > whole) return kCMBlockBufferBadLengthParameterErr;
  SIMBlockBuffer *b = [SIMBlockBuffer new];
  b->whole = whole, b->offset = offset, b->length = length, b->owned = !memory || with != kCFAllocatorNull;
  if (source) b->source = *source;
  b->memory = memory ?: source && source->AllocateBlock ? source->AllocateBlock(source->refCon, whole) : calloc(1, whole ?: 1);
  *out = (__bridge_retained CMBlockBufferRef)b;
  return noErr;
}
OSStatus CMBlockBufferCreateWithBufferReference(CFAllocatorRef a, CMBlockBufferRef from, size_t offset, size_t length, CMBlockBufferFlags flags, CMBlockBufferRef *out) {
  SIMBlockBuffer *f = block(from), *b;
  if (offset > f->length) return kCMBlockBufferBadOffsetParameterErr;
  if (length > f->length - offset) return kCMBlockBufferBadLengthParameterErr;
  b = [SIMBlockBuffer new];
  b->whose = f, b->memory = f->memory, b->whole = f->whole, b->offset = f->offset + offset, b->length = length ?: f->length - offset;
  *out = (__bridge_retained CMBlockBufferRef)b;
  return noErr;
}
size_t CMBlockBufferGetDataLength(CMBlockBufferRef b) { return b ? block(b)->length : 0; }
static OSStatus InBlock(CMBlockBufferRef b, size_t offset, size_t n) { return offset > block(b)->length ? kCMBlockBufferBadOffsetParameterErr : n > block(b)->length - offset ? kCMBlockBufferBadLengthParameterErr : noErr; }
OSStatus CMBlockBufferCopyDataBytes(CMBlockBufferRef b, size_t offset, size_t n, void *to) { OSStatus e = InBlock(b, offset, n); if (!e) memcpy(to, block(b)->memory + block(b)->offset + offset, n); return e; }
OSStatus CMBlockBufferReplaceDataBytes(const void *from, CMBlockBufferRef b, size_t offset, size_t n) { OSStatus e = InBlock(b, offset, n); if (!e) memcpy(block(b)->memory + block(b)->offset + offset, from, n); return e; }
OSStatus CMBlockBufferGetDataPointer(CMBlockBufferRef b, size_t offset, size_t *here, size_t *total, char **p) {
  OSStatus e = InBlock(b, offset, 0);
  if (e) return e;
  if (here) *here = block(b)->length - offset;
  if (total) *total = block(b)->length;
  if (p) *p = block(b)->memory + block(b)->offset + offset;
  return noErr;
}

// MARK: Samples of bytes
OSStatus CMSampleBufferCreate(CFAllocatorRef a, CMBlockBufferRef data, Boolean ready, CMSampleBufferMakeDataReadyCallback make, void *info, CMFormatDescriptionRef f, CMItemCount n, CMItemCount timings, const CMSampleTimingInfo *timing, CMItemCount sizes, const size_t *size, CMSampleBufferRef *out) {
  SIMSampleBuffer *s = [SIMSampleBuffer new];
  s->data = (__bridge id)data, s->format = format(f), s->count = n;
  s->timing = timings > 0 && timing ? *timing : (CMSampleTimingInfo){kCMTimeInvalid, kCMTimeInvalid, kCMTimeInvalid};
  if (sizes > 0 && size) s->sizes = memcpy(malloc(sizes * sizeof(size_t)), size, sizes * sizeof(size_t)), s->sizeCount = sizes;
  *out = (__bridge_retained CMSampleBufferRef)s;
  return noErr;
}
OSStatus CMSampleBufferCreateReady(CFAllocatorRef a, CMBlockBufferRef data, CMFormatDescriptionRef f, CMItemCount n, CMItemCount timings, const CMSampleTimingInfo *timing, CMItemCount sizes, const size_t *size, CMSampleBufferRef *out) {
  return CMSampleBufferCreate(a, data, true, NULL, NULL, f, n, timings, timing, sizes, size, out);
}
OSStatus CMAudioSampleBufferCreateReadyWithPacketDescriptions(CFAllocatorRef a, CMBlockBufferRef data, CMFormatDescriptionRef f, CMItemCount n, CMTime at, const AudioStreamPacketDescription *packets, CMSampleBufferRef *out) {
  const AudioStreamBasicDescription *d = CMAudioFormatDescriptionGetStreamBasicDescription(f);
  if (!d || d->mSampleRate < 1) return kCMSampleBufferError_AllocationFailed;
  size_t size = d->mBytesPerPacket;
  CMSampleTimingInfo t = {CMTimeMake(d->mFramesPerPacket ?: 1, d->mSampleRate), at, kCMTimeInvalid};
  return CMSampleBufferCreate(a, data, true, NULL, NULL, f, n, 1, &t, size ? 1 : 0, &size, out);
}
OSStatus CMSampleBufferCreateReadyWithImageBuffer(CFAllocatorRef a, CVImageBufferRef i, CMVideoFormatDescriptionRef f, const CMSampleTimingInfo *t, CMSampleBufferRef *out) { return CMSampleBufferCreateForImageBuffer(a, i, true, NULL, NULL, f, t, out); }
OSStatus CMSampleBufferCreateCopy(CFAllocatorRef a, CMSampleBufferRef b, CMSampleBufferRef *out) { return CMSampleBufferCreateCopyWithNewTiming(a, b, 0, NULL, out); }
CMTime CMSampleBufferGetDecodeTimeStamp(CMSampleBufferRef b) { return b ? sample(b)->timing.decodeTimeStamp : kCMTimeInvalid; }
size_t CMSampleBufferGetSampleSize(CMSampleBufferRef b, CMItemCount i) { return !b || !sample(b)->sizeCount || i < 0 || i >= sample(b)->count ? 0 : sample(b)->sizes[MIN(i, sample(b)->sizeCount - 1)]; }
size_t CMSampleBufferGetTotalSampleSize(CMSampleBufferRef b) { return b ? CMBlockBufferGetDataLength(CMSampleBufferGetDataBuffer(b)) : 0; }
Boolean CMSampleBufferIsValid(CMSampleBufferRef b) { return b && !sample(b)->invalid; }
OSStatus CMSampleBufferInvalidate(CMSampleBufferRef b) { if (b) sample(b)->invalid = YES; return noErr; }

// MARK: Clocks
@interface SIMClock : NSObject
@end
@implementation SIMClock
- (double)seconds { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return t.tv_sec + t.tv_nsec / 1e9; }
@end
@interface SIMTimebase : NSObject {
@public
  id source; double rate, from, since;
}
@end
@implementation SIMTimebase
- (double)seconds { @synchronized(self) { return from + ([source seconds] - since) * rate; } }
- (void)setRate:(double)r time:(double)t at:(double)s { @synchronized(self) { rate = r, from = t, since = s; } }
@end
CMClockRef CMClockGetHostTimeClock(void) { static SIMClock *c; static dispatch_once_t once; dispatch_once(&once, ^{ c = [SIMClock new]; }); return (__bridge CMClockRef)c; }
static CMTime Nano(double s) { return CMTimeMake((int64_t)llrint(s * 1e9), 1000000000); }
CMTime CMSyncGetTime(CFTypeRef c) { return Nano([(__bridge SIMClock *)c seconds]); }
CMTime CMClockGetTime(CMClockRef c) { return CMSyncGetTime(c); }
static OSStatus Timebase(id source, CMTimebaseRef *out) { SIMTimebase *t = [SIMTimebase new]; t->source = source; *out = (__bridge_retained CMTimebaseRef)t; return noErr; }
OSStatus CMTimebaseCreateWithSourceClock(CFAllocatorRef a, CMClockRef c, CMTimebaseRef *out) { return Timebase((__bridge id)c, out); }
OSStatus CMTimebaseCreateWithSourceTimebase(CFAllocatorRef a, CMTimebaseRef c, CMTimebaseRef *out) { return Timebase((__bridge id)c, out); }
CMTime CMTimebaseGetTime(CMTimebaseRef t) { return CMSyncGetTime(t); }
// The mixer hands out sound by the host's clock, so that is the clock of the sound output too
OSStatus CMAudioClockCreate(CFAllocatorRef a, CMClockRef *out) { *out = (CMClockRef)CFRetain(CMClockGetHostTimeClock()); return noErr; }
CFTypeRef CMTimebaseCopySource(CMTimebaseRef t) { return (__bridge_retained CFTypeRef)((__bridge SIMTimebase *)t)->source; }
CMClockRef CMTimebaseCopySourceClock(CMTimebaseRef t) { id s = ((__bridge SIMTimebase *)t)->source; return [s isKindOfClass:SIMClock.class] ? (__bridge_retained CMClockRef)s : NULL; }
CMTimebaseRef CMTimebaseCopySourceTimebase(CMTimebaseRef t) { id s = ((__bridge SIMTimebase *)t)->source; return [s isKindOfClass:SIMTimebase.class] ? (__bridge_retained CMTimebaseRef)s : NULL; }
CMClockRef CMTimebaseCopyUltimateSourceClock(CMTimebaseRef t) { id s = (__bridge id)t; while ([s isKindOfClass:SIMTimebase.class]) s = ((SIMTimebase *)s)->source; return (__bridge_retained CMClockRef)s; }
double CMTimebaseGetRate(CMTimebaseRef t) { return ((__bridge SIMTimebase *)t)->rate; }
double CMTimebaseGetEffectiveRate(CMTimebaseRef t) { id s = ((__bridge SIMTimebase *)t)->source; return CMTimebaseGetRate(t) * ([s isKindOfClass:SIMTimebase.class] ? CMTimebaseGetEffectiveRate((__bridge CMTimebaseRef)s) : 1); }
OSStatus CMTimebaseSetRateAndAnchorTime(CMTimebaseRef b, double rate, CMTime time, CMTime at) {
  SIMTimebase *t = (__bridge SIMTimebase *)b;
  if (!CMTIME_IS_NUMERIC(time)) return kCMSampleBufferError_AllocationFailed;
  [t setRate:rate time:CMTimeGetSeconds(time) at:CMTIME_IS_NUMERIC(at) ? CMTimeGetSeconds(at) : [t->source seconds]];
  return noErr;
}
OSStatus CMTimebaseSetTime(CMTimebaseRef t, CMTime time) { return CMTimebaseSetRateAndAnchorTime(t, CMTimebaseGetRate(t), time, kCMTimeInvalid); }
OSStatus CMTimebaseSetRate(CMTimebaseRef b, double rate) { SIMTimebase *t = (__bridge SIMTimebase *)b; @synchronized(t) { [t setRate:rate time:[t seconds] at:[t->source seconds]]; } return noErr; }

CMTime CMClockMakeHostTimeFromSystemUnits(uint64_t t) { return CMTimeMake((int64_t)t, 1000000000); }
uint64_t CMClockConvertHostTimeToSystemUnits(CMTime t) { return (uint64_t)CMTimeConvertScale(t, 1000000000, kCMTimeRoundingMethod_RoundHalfAwayFromZero).value; }
const CFStringRef kCMFormatDescriptionExtension_SampleDescriptionExtensionAtoms = (__bridge CFStringRef)@"SampleDescriptionExtensionAtoms";
CFTypeRef CMFormatDescriptionGetExtension(CMFormatDescriptionRef d, CFStringRef k) { return (__bridge CFTypeRef)format(d)->extensions[(__bridge NSString *)k]; }
OSStatus CMSampleBufferCopyPCMDataIntoAudioBufferList(CMSampleBufferRef b, int32_t at, int32_t n, AudioBufferList *list) {
  const AudioStreamBasicDescription *d = CMAudioFormatDescriptionGetStreamBasicDescription(CMSampleBufferGetFormatDescription(b));
  CMBlockBufferRef data = CMSampleBufferGetDataBuffer(b);
  if (!d || !data || !list || at < 0 || n < 0 || at + n > CMSampleBufferGetNumSamples(b)) return kCMSampleBufferError_AllocationFailed;
  size_t frame = d->mBytesPerFrame, plane = frame * CMSampleBufferGetNumSamples(b);  // with one plane for each channel, one after the other
  for (UInt32 i = 0; i < list->mNumberBuffers; i++) {
    if (list->mBuffers[i].mDataByteSize < n * frame) return kCMSampleBufferError_AllocationFailed;
    OSStatus s = CMBlockBufferCopyDataBytes(data, i * plane + at * frame, n * frame, list->mBuffers[i].mData);
    if (s) return s;
  }
  return noErr;
}
