// VTDecompressionSession: compressed pictures to pixel buffers. The system's libavcodec decodes, if CMake found it. Otherwise no session is made.
#import <VideoToolbox/VideoToolbox.h>
#define V(name) const CFStringRef name = (__bridge CFStringRef)@#name;
V(kVTDecompressionPropertyKey_RealTime) V(kVTDecompressionPropertyKey_ThreadCount)
V(kVTVideoDecoderSpecification_EnableHardwareAcceleratedVideoDecoder) V(kVTVideoDecoderSpecification_RequireHardwareAcceleratedVideoDecoder)
#undef V
#if SIM_HAS_LIBAVCODEC
#include <libavcodec/avcodec.h>
#include <libavutil/opt.h>
#include <libswscale/swscale.h>

@interface SIMDecoder : NSObject {
@public
  AVCodecContext *codec; AVFrame *frame; AVPacket *packet; struct SwsContext *scaler; int made[5];
  id format, attributes;
  OSType wanted;
  VTDecompressionOutputCallbackRecord callback;
  NSMutableDictionary<NSNumber *, id> *waiting;  // what to call for each picture, by its number
  int64_t next;
}
@end
@implementation SIMDecoder
- (void)dealloc { avcodec_free_context(&codec); av_frame_free(&frame); av_packet_free(&packet); sws_freeContext(scaler); }
@end
static SIMDecoder *decoder(VTDecompressionSessionRef s) { return (__bridge SIMDecoder *)s; }
typedef void (^Told)(OSStatus, CVImageBufferRef);

// MPEG-4's settings sit inside a chain of tagged records; the one with tag 5 holds them.
static NSData *settingsInRecords(NSData *d) {
  const uint8_t *p = d.bytes, *end = p + d.length;
  if (d.length > 4 && !p[0] && !p[1]) p += 4;  // version and flags
  while (p + 2 < end) {
    const int tag = *p++; size_t n = 0;
    while (p < end) { const uint8_t b = *p++; n = n << 7 | (b & 127); if (!(b & 128)) break; }
    if (tag == 3) p += 3; else if (tag == 4) p += 13; else if (tag == 5) return p + n <= end ? [NSData dataWithBytes:p length:n] : nil; else p += n;
  }
  return d;
}

OSStatus VTDecompressionSessionCreate(CFAllocatorRef a, CMVideoFormatDescriptionRef f, CFDictionaryRef spec, CFDictionaryRef attributes, const VTDecompressionOutputCallbackRecord *callback, VTDecompressionSessionRef *out) {
  if (!f || !out) return kVTParameterErr;
  *out = NULL;
  enum AVCodecID kind; NSString *box;
  switch (CMFormatDescriptionGetMediaSubType(f)) {
    case kCMVideoCodecType_H264: kind = AV_CODEC_ID_H264; box = @"avcC"; break;
    case kCMVideoCodecType_HEVC: kind = AV_CODEC_ID_HEVC; box = @"hvcC"; break;
    case kCMVideoCodecType_MPEG4Video: kind = AV_CODEC_ID_MPEG4; box = @"esds"; break;
    case kCMVideoCodecType_AV1: kind = AV_CODEC_ID_AV1; box = @"av1C"; break;
    case kCMVideoCodecType_VP9: kind = AV_CODEC_ID_VP9; box = @"vpcC"; break;
    case kCMVideoCodecType_JPEG: kind = AV_CODEC_ID_MJPEG; box = nil; break;
    default: return kVTCouldNotFindVideoDecoderErr;
  }
  NSDictionary *want = (__bridge NSDictionary *)attributes;
  id pixels = want[(__bridge id)kCVPixelBufferPixelFormatTypeKey];
  if ([pixels isKindOfClass:NSArray.class]) pixels = [pixels firstObject];
  const OSType wanted = pixels ? [pixels unsignedIntValue] : kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange;
  if (wanted != kCVPixelFormatType_32BGRA && wanted != kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange && wanted != kCVPixelFormatType_420YpCbCr8BiPlanarFullRange) return kVTPixelTransferNotSupportedErr;
  const AVCodec *c = avcodec_find_decoder(kind);
  if (!c) return kVTCouldNotFindVideoDecoderErr;
  SIMDecoder *d = [SIMDecoder new];
  d->codec = avcodec_alloc_context3(c); d->frame = av_frame_alloc(); d->packet = av_packet_alloc();
  d->format = (__bridge id)f; d->wanted = wanted; d->attributes = want; d->waiting = [NSMutableDictionary new];
  if (callback) d->callback = *callback;
  const CMVideoDimensions size = CMVideoFormatDescriptionGetDimensions(f);
  d->codec->width = size.width; d->codec->height = size.height; d->codec->thread_count = 2; d->codec->thread_type = FF_THREAD_SLICE;
  NSDictionary *atoms = (__bridge NSDictionary *)CMFormatDescriptionGetExtension(f, kCMFormatDescriptionExtension_SampleDescriptionExtensionAtoms);
  id settings = box ? atoms[box] : nil;
  if ([settings isKindOfClass:NSArray.class]) settings = [settings firstObject];
  if (kind == AV_CODEC_ID_MPEG4 && settings) settings = settingsInRecords(settings);
  if ([settings length] && kind != AV_CODEC_ID_VP9) {
    d->codec->extradata = av_mallocz([settings length] + AV_INPUT_BUFFER_PADDING_SIZE);
    memcpy(d->codec->extradata, [settings bytes], [settings length]);
    d->codec->extradata_size = (int)[settings length];
  }
  if (avcodec_open2(d->codec, c, NULL) < 0) return kVTVideoDecoderBadDataErr;
  *out = (__bridge_retained VTDecompressionSessionRef)d;
  return noErr;
}
static CVPixelBufferRef copyPicture(SIMDecoder *d) {
  AVFrame *f = d->frame;
  const BOOL full = f->color_range == AVCOL_RANGE_JPEG, bgra = d->wanted == kCVPixelFormatType_32BGRA;
  CVPixelBufferRef b = NULL;
  if (CVPixelBufferCreate(NULL, f->width, f->height, d->wanted, (__bridge CFDictionaryRef)d->attributes, &b)) return NULL;
  // The names with a J mean full range, which is set below. The scaler warns about them.
  const int plain = f->format == AV_PIX_FMT_YUVJ420P ? AV_PIX_FMT_YUV420P : f->format == AV_PIX_FMT_YUVJ422P ? AV_PIX_FMT_YUV422P : f->format == AV_PIX_FMT_YUVJ444P ? AV_PIX_FMT_YUV444P : f->format;
  const BOOL newFull = bgra || d->wanted == kCVPixelFormatType_420YpCbCr8BiPlanarFullRange;
  const int want[5] = {f->width, f->height, plain, full, newFull};
  if (!d->scaler || memcmp(want, d->made, sizeof want)) {  // The ranges have to be known from the start, or it may choose a shortcut that leaves the numbers as they are.
    sws_freeContext(d->scaler); d->scaler = sws_alloc_context(); memcpy(d->made, want, sizeof want);
    const struct { const char *name; int value; } all[] = {{"srcw", f->width}, {"srch", f->height}, {"src_format", plain}, {"src_range", full}, {"dstw", f->width}, {"dsth", f->height},
      {"dst_format", bgra ? AV_PIX_FMT_BGRA : AV_PIX_FMT_NV12}, {"dst_range", newFull}, {"sws_flags", SWS_BILINEAR | SWS_ACCURATE_RND}};
    for (int i = 0; i < 9; i++) av_opt_set_int(d->scaler, all[i].name, all[i].value, 0);
    if (sws_init_context(d->scaler, NULL, NULL) < 0) { sws_freeContext(d->scaler); d->scaler = NULL; }
  }
  if (!d->scaler) { CVPixelBufferRelease(b); return NULL; }
  // Unmarked pictures: large ones are BT.709 and small ones BT.601
  const int space = f->colorspace == AVCOL_SPC_BT709 || (f->colorspace == AVCOL_SPC_UNSPECIFIED && f->height >= 720) ? SWS_CS_ITU709 : f->colorspace == AVCOL_SPC_BT2020_NCL ? SWS_CS_BT2020 : SWS_CS_ITU601;
  sws_setColorspaceDetails(d->scaler, sws_getCoefficients(space), full, sws_getCoefficients(space), newFull, 0, 1 << 16, 1 << 16);
  CVPixelBufferLockBaseAddress(b, 0);
  uint8_t *to[4] = {CVPixelBufferIsPlanar(b) ? CVPixelBufferGetBaseAddressOfPlane(b, 0) : CVPixelBufferGetBaseAddress(b), CVPixelBufferIsPlanar(b) ? CVPixelBufferGetBaseAddressOfPlane(b, 1) : NULL};
  int rows[4] = {(int)(CVPixelBufferIsPlanar(b) ? CVPixelBufferGetBytesPerRowOfPlane(b, 0) : CVPixelBufferGetBytesPerRow(b)), CVPixelBufferIsPlanar(b) ? (int)CVPixelBufferGetBytesPerRowOfPlane(b, 1) : 0};
  sws_scale(d->scaler, (const uint8_t *const *)f->data, f->linesize, 0, f->height, to, rows);
  CVPixelBufferUnlockBaseAddress(b, 0);
  CVBufferSetAttachment(b, kCVImageBufferYCbCrMatrixKey, space == SWS_CS_ITU709 ? kCVImageBufferYCbCrMatrix_ITU_R_709_2 : kCVImageBufferYCbCrMatrix_ITU_R_601_4, kCVAttachmentMode_ShouldPropagate);
  return b;
}
// Pictures come out in the order they are shown, some of them later than they went in.
static void takePictures(SIMDecoder *d) {
  while (!avcodec_receive_frame(d->codec, d->frame)) {
    NSNumber *n = @(d->frame->pts);
    Told told = d->waiting[n];
    [d->waiting removeObjectForKey:n];
    if (told) { CVPixelBufferRef b = copyPicture(d); told(b ? noErr : kVTVideoDecoderMalfunctionErr, b); CVPixelBufferRelease(b); }
    av_frame_unref(d->frame);
  }
}
static OSStatus decode(SIMDecoder *d, CMSampleBufferRef sample, Told told) {
  CMBlockBufferRef data = sample ? CMSampleBufferGetDataBuffer(sample) : NULL;
  if (!d || !data) return kVTParameterErr;
  @synchronized(d) {
    if (!d->codec) return kVTInvalidSessionErr;
    const size_t n = CMBlockBufferGetDataLength(data);
    av_packet_unref(d->packet);
    if (av_new_packet(d->packet, (int)n) < 0) return kVTVideoDecoderMalfunctionErr;
    CMBlockBufferCopyDataBytes(data, 0, n, d->packet->data);
    // libavcodec sorts by these numbers, so they have to follow the times.
    const CMTime at = CMSampleBufferGetPresentationTimeStamp(sample);
    int64_t number = CMTIME_IS_NUMERIC(at) ? CMTimeConvertScale(at, 1000000, kCMTimeRoundingMethod_RoundHalfAwayFromZero).value : d->next;
    while (d->waiting[@(number)]) number++;
    d->next = number + 1; d->packet->pts = number;
    d->waiting[@(number)] = [told copy];
    const int r = avcodec_send_packet(d->codec, d->packet);
    if (r < 0) { [d->waiting removeObjectForKey:@(number)]; return kVTVideoDecoderBadDataErr; }
    takePictures(d);
  }
  return noErr;
}
OSStatus VTDecompressionSessionDecodeFrameWithOutputHandler(VTDecompressionSessionRef s, CMSampleBufferRef b, VTDecodeFrameFlags flags, VTDecodeInfoFlags *info, VTDecompressionOutputHandler handler) {
  if (info) *info = 0;
  if (!s || !b) return kVTParameterErr;
  const CMTime at = CMSampleBufferGetPresentationTimeStamp(b), length = CMSampleBufferGetDuration(b);
  return decode(decoder(s), b, ^(OSStatus r, CVImageBufferRef i) { if (!(flags & kVTDecodeFrame_DoNotOutputFrame)) handler(r, 0, i, at, length); });
}
OSStatus VTDecompressionSessionDecodeFrame(VTDecompressionSessionRef s, CMSampleBufferRef b, VTDecodeFrameFlags flags, void *frame, VTDecodeInfoFlags *info) {
  if (!s) return kVTInvalidSessionErr;
  const VTDecompressionOutputCallbackRecord c = decoder(s)->callback;
  return VTDecompressionSessionDecodeFrameWithOutputHandler(s, b, flags, info, ^(OSStatus r, VTDecodeInfoFlags f, CVImageBufferRef i, CMTime at, CMTime length) {
    if (c.decompressionOutputCallback) c.decompressionOutputCallback(c.decompressionOutputRefCon, frame, r, f, i, at, length);
  });
}
OSStatus VTDecompressionSessionFinishDelayedFrames(VTDecompressionSessionRef s) {
  SIMDecoder *d = decoder(s);
  if (!d) return kVTInvalidSessionErr;
  @synchronized(d) {
    if (!d->codec) return kVTInvalidSessionErr;
    avcodec_send_packet(d->codec, NULL);
    takePictures(d);
    avcodec_flush_buffers(d->codec);
    [d->waiting removeAllObjects];
  }
  return noErr;
}
OSStatus VTDecompressionSessionWaitForAsynchronousFrames(VTDecompressionSessionRef s) { return s ? noErr : kVTInvalidSessionErr; }  // none are
Boolean VTDecompressionSessionCanAcceptFormatDescription(VTDecompressionSessionRef s, CMFormatDescriptionRef f) { return s && f && (decoder(s)->format == (__bridge id)f || CMFormatDescriptionEqual((__bridge CMFormatDescriptionRef)decoder(s)->format, f)); }
void VTDecompressionSessionInvalidate(VTDecompressionSessionRef s) { SIMDecoder *d = decoder(s); @synchronized(d) { if (d) { avcodec_free_context(&d->codec); [d->waiting removeAllObjects]; } } }
#else
OSStatus VTDecompressionSessionCreate(CFAllocatorRef a, CMVideoFormatDescriptionRef f, CFDictionaryRef spec, CFDictionaryRef attributes, const VTDecompressionOutputCallbackRecord *callback, VTDecompressionSessionRef *out) { if (out) *out = NULL; return kVTCouldNotFindVideoDecoderErr; }
OSStatus VTDecompressionSessionDecodeFrameWithOutputHandler(VTDecompressionSessionRef s, CMSampleBufferRef b, VTDecodeFrameFlags flags, VTDecodeInfoFlags *info, VTDecompressionOutputHandler handler) { return kVTInvalidSessionErr; }
OSStatus VTDecompressionSessionDecodeFrame(VTDecompressionSessionRef s, CMSampleBufferRef b, VTDecodeFrameFlags flags, void *frame, VTDecodeInfoFlags *info) { return kVTInvalidSessionErr; }
OSStatus VTDecompressionSessionFinishDelayedFrames(VTDecompressionSessionRef s) { return kVTInvalidSessionErr; }
OSStatus VTDecompressionSessionWaitForAsynchronousFrames(VTDecompressionSessionRef s) { return kVTInvalidSessionErr; }
Boolean VTDecompressionSessionCanAcceptFormatDescription(VTDecompressionSessionRef s, CMFormatDescriptionRef f) { return false; }
void VTDecompressionSessionInvalidate(VTDecompressionSessionRef s) {}
#endif
