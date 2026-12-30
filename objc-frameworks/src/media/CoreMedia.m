#import <CoreMedia/CoreMedia.h>
@interface SIMFormatDescription : NSObject {
@public
  CMVideoDimensions size;
  FourCharCode kind;
}
@end
@implementation SIMFormatDescription
@end
@interface SIMSampleBuffer : NSObject {
@public
  id image;
  SIMFormatDescription *format;
  CMSampleTimingInfo timing;
  NSArray<NSMutableDictionary *> *attachments;
}
@end
@implementation SIMSampleBuffer
@end
static SIMFormatDescription *format(CMFormatDescriptionRef d) { return (__bridge SIMFormatDescription *)d; }
static SIMSampleBuffer *sample(CMSampleBufferRef b) { return (__bridge SIMSampleBuffer *)b; }

CMMediaType CMFormatDescriptionGetMediaType(CMFormatDescriptionRef d) { return d ? kCMMediaType_Video : 0; }
FourCharCode CMFormatDescriptionGetMediaSubType(CMFormatDescriptionRef d) { return d ? format(d)->kind : 0; }
CMVideoDimensions CMVideoFormatDescriptionGetDimensions(CMVideoFormatDescriptionRef d) { return d ? format(d)->size : (CMVideoDimensions){0, 0}; }
const AudioStreamBasicDescription *CMAudioFormatDescriptionGetStreamBasicDescription(CMAudioFormatDescriptionRef d) { return NULL; }
OSStatus CMVideoFormatDescriptionCreateForImageBuffer(CFAllocatorRef a, CVImageBufferRef b, CMVideoFormatDescriptionRef *out) {
  if (!b || !out) return kCMSampleBufferError_AllocationFailed;
  SIMFormatDescription *d = [SIMFormatDescription new];
  d->size = (CMVideoDimensions){(int32_t)CVPixelBufferGetWidth(b), (int32_t)CVPixelBufferGetHeight(b)};
  d->kind = CVPixelBufferGetPixelFormatType(b);
  *out = (__bridge_retained CMVideoFormatDescriptionRef)d;
  return noErr;
}
OSStatus CMSampleBufferCreateForImageBuffer(CFAllocatorRef a, CVImageBufferRef b, bool ready, OSStatus (*makeReady)(CMSampleBufferRef, void *), void *info, CMVideoFormatDescriptionRef d, const CMSampleTimingInfo *timing, CMSampleBufferRef *out) {
  if (!b || !d || !timing || !out) return kCMSampleBufferError_AllocationFailed;
  SIMSampleBuffer *s = [SIMSampleBuffer new];
  s->image = (__bridge id)b, s->format = format(d), s->timing = *timing;
  *out = (__bridge_retained CMSampleBufferRef)s;
  return noErr;
}
OSStatus CMSampleBufferCreateCopyWithNewTiming(CFAllocatorRef a, CMSampleBufferRef b, CMItemCount n, const CMSampleTimingInfo *timing, CMSampleBufferRef *out) {
  if (!b || !out) return kCMSampleBufferError_AllocationFailed;
  return CMSampleBufferCreateForImageBuffer(a, (__bridge CVImageBufferRef)sample(b)->image, true, NULL, NULL, (__bridge CMFormatDescriptionRef)sample(b)->format, n && timing ? timing : &sample(b)->timing, out);
}
CVImageBufferRef CMSampleBufferGetImageBuffer(CMSampleBufferRef b) { return b ? (__bridge CVImageBufferRef)sample(b)->image : NULL; }
CMBlockBufferRef CMSampleBufferGetDataBuffer(CMSampleBufferRef b) { return NULL; }
CMFormatDescriptionRef CMSampleBufferGetFormatDescription(CMSampleBufferRef b) { return b ? (__bridge CMFormatDescriptionRef)sample(b)->format : NULL; }
CMTime CMSampleBufferGetPresentationTimeStamp(CMSampleBufferRef b) { return b ? sample(b)->timing.presentationTimeStamp : kCMTimeInvalid; }
CMTime CMSampleBufferGetOutputPresentationTimeStamp(CMSampleBufferRef b) { return CMSampleBufferGetPresentationTimeStamp(b); }
CMTime CMSampleBufferGetDuration(CMSampleBufferRef b) { return b ? sample(b)->timing.duration : kCMTimeInvalid; }
CMItemCount CMSampleBufferGetNumSamples(CMSampleBufferRef b) { return b ? 1 : 0; }
Boolean CMSampleBufferDataIsReady(CMSampleBufferRef b) { return b != NULL; }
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
CFTypeRef CMGetAttachment(CFTypeRef target, CFStringRef key, uint32_t *mode) { return NULL; }
const CFStringRef kCMSampleAttachmentKey_DisplayImmediately = CFSTR("DisplayImmediately"), kCMSampleAttachmentKey_NotSync = CFSTR("NotSync"),
    kCMSampleAttachmentKey_DependsOnOthers = CFSTR("DependsOnOthers"), kCMSampleAttachmentKey_DoNotDisplay = CFSTR("DoNotDisplay");
CFArrayRef CMSampleBufferGetSampleAttachmentsArray(CMSampleBufferRef b, bool create) {
  if (!b) return NULL;
  if (!sample(b)->attachments && create) sample(b)->attachments = @[ [NSMutableDictionary new] ];
  return (__bridge CFArrayRef)sample(b)->attachments;
}
