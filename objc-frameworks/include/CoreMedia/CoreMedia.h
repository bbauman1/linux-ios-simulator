#pragma once
// Times, and samples that hold a picture. Samples with sound or encoded data are missing.
#import <CoreFoundation/CoreFoundation.h>
#import <CoreGraphics/CoreGraphics.h>
#import <CoreVideo/CoreVideo.h>
#include <math.h>
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wnullability-completeness"  // only what Swift callers pass nil for is marked
typedef int64_t CMTimeValue; typedef int32_t CMTimeScale; typedef int64_t CMTimeEpoch;
typedef NS_OPTIONS(uint32_t, CMTimeFlags) { kCMTimeFlags_Valid = 1, kCMTimeFlags_HasBeenRounded = 2, kCMTimeFlags_PositiveInfinity = 4, kCMTimeFlags_NegativeInfinity = 8, kCMTimeFlags_Indefinite = 16 };
typedef struct { CMTimeValue value; CMTimeScale timescale; CMTimeFlags flags; CMTimeEpoch epoch; } CMTime;
typedef struct { CMTime start, duration; } CMTimeRange;
static const CMTime kCMTimeZero = {0, 1, kCMTimeFlags_Valid, 0}, kCMTimeInvalid = {0, 0, 0, 0},
    kCMTimeIndefinite = {0, 0, kCMTimeFlags_Valid | kCMTimeFlags_Indefinite, 0}, kCMTimePositiveInfinity = {0, 0, kCMTimeFlags_Valid | kCMTimeFlags_PositiveInfinity, 0};
#define CMTIME_IS_VALID(t) (((t).flags & kCMTimeFlags_Valid) != 0)
#define CMTIME_IS_INVALID(t) (!CMTIME_IS_VALID(t))
#define CMTIME_IS_INDEFINITE(t) (CMTIME_IS_VALID(t) && ((t).flags & kCMTimeFlags_Indefinite))
#define CMTIME_IS_NUMERIC(t) (((t).flags & (kCMTimeFlags_Valid | 28)) == kCMTimeFlags_Valid)
CF_SWIFT_NAME(CMTimeMake(value:timescale:))
static inline CMTime CMTimeMake(int64_t value, int32_t scale) { return (CMTime){value, scale, kCMTimeFlags_Valid, 0}; }
CF_SWIFT_NAME(CMTimeMakeWithSeconds(_:preferredTimescale:))
static inline CMTime CMTimeMakeWithSeconds(double s, int32_t scale) { return CMTimeMake((int64_t)(s * scale), scale); }
static inline double CMTimeGetSeconds(CMTime t) { return CMTIME_IS_NUMERIC(t) && t.timescale ? (double)t.value / t.timescale : t.flags & kCMTimeFlags_PositiveInfinity ? INFINITY : t.flags & kCMTimeFlags_NegativeInfinity ? -INFINITY : NAN; }
static inline CMTime SIMTimeSum(CMTime a, CMTime b, int sign) {
  if (!CMTIME_IS_NUMERIC(a)) return a;
  if (!CMTIME_IS_NUMERIC(b)) return b;
  if (a.timescale == b.timescale) return CMTimeMake(a.value + sign * b.value, a.timescale);
  int64_t x = a.timescale, y = b.timescale;
  while (y) { int64_t r = x % y; x = y; y = r; }
  int64_t scale = a.timescale / x * b.timescale;
  if (scale > INT32_MAX) return CMTimeMakeWithSeconds(CMTimeGetSeconds(a) + sign * CMTimeGetSeconds(b), a.timescale > b.timescale ? a.timescale : b.timescale);
  return CMTimeMake(a.value * (scale / a.timescale) + sign * b.value * (scale / b.timescale), (int32_t)scale);
}
static inline CMTime CMTimeAdd(CMTime a, CMTime b) { return SIMTimeSum(a, b, 1); }
static inline CMTime CMTimeSubtract(CMTime a, CMTime b) { return SIMTimeSum(a, b, -1); }
CF_SWIFT_NAME(CMTimeCompare(_:_:))
static inline int32_t CMTimeCompare(CMTime a, CMTime b) { double x = CMTimeGetSeconds(a), y = CMTimeGetSeconds(b); return x < y ? -1 : x > y; }
CF_SWIFT_NAME(CMTimeRangeMake(start:duration:))
static inline CMTimeRange CMTimeRangeMake(CMTime start, CMTime duration) { return (CMTimeRange){start, duration}; }
static inline CMTime CMTimeRangeGetEnd(CMTimeRange r) { return CMTimeAdd(r.start, r.duration); }
CF_SWIFT_NAME(CMTimeMultiplyByFloat64(_:multiplier:))
static inline CMTime CMTimeMultiplyByFloat64(CMTime t, double by) { return CMTIME_IS_NUMERIC(t) ? CMTimeMakeWithSeconds(CMTimeGetSeconds(t) * by, t.timescale) : t; }
CF_SWIFT_NAME(CMTimeRangeContainsTime(_:time:))
static inline bool CMTimeRangeContainsTime(CMTimeRange r, CMTime t) { return CMTimeCompare(t, r.start) >= 0 && CMTimeCompare(t, CMTimeRangeGetEnd(r)) < 0; }
static inline bool CMTimeRangeEqual(CMTimeRange a, CMTimeRange b) { return !CMTimeCompare(a.start, b.start) && !CMTimeCompare(a.duration, b.duration); }
#define CMTIME_COMPARE_INLINE(a, op, b) (CMTimeCompare(a, b) op 0)
static const CMTimeRange kCMTimeRangeZero = {{0, 1, kCMTimeFlags_Valid, 0}, {0, 1, kCMTimeFlags_Valid, 0}}, kCMTimeRangeInvalid = {{0, 0, 0, 0}, {0, 0, 0, 0}};
#define CMTIMERANGE_IS_VALID(r) (CMTIME_IS_VALID((r).start) && CMTIME_IS_VALID((r).duration))
#define CMTIMERANGE_IS_INVALID(r) (!CMTIMERANGE_IS_VALID(r))
typedef struct { CMTimeRange source, target; } CMTimeMapping;
typedef CFIndex CMItemCount;
typedef int32_t CMPersistentTrackID;
enum { kCMPersistentTrackID_Invalid = 0 };
typedef FourCharCode CMMediaType, CMVideoCodecType;
enum { kCMMediaType_Video = 'vide', kCMMediaType_Audio = 'soun', kCMVideoCodecType_H264 = 'avc1', kCMVideoCodecType_HEVC = 'hvc1' };
enum { kCMSampleBufferError_AllocationFailed = -12730, kCMSampleBufferFlag_AudioBufferList_Assure16ByteAlignment = 1 };
typedef struct SIM_CF(id) opaqueCMSampleBuffer *CMSampleBufferRef;
typedef const struct SIM_CF(id) opaqueCMFormatDescription *CMFormatDescriptionRef;
typedef CMFormatDescriptionRef CMVideoFormatDescriptionRef, CMAudioFormatDescriptionRef;
typedef struct SIM_CF(id) OpaqueCMBlockBuffer *CMBlockBufferRef;
typedef struct { int32_t width, height; } CMVideoDimensions;
typedef struct { CMTime duration, presentationTimeStamp, decodeTimeStamp; } CMSampleTimingInfo;
typedef struct AudioBuffer { UInt32 mNumberChannels, mDataByteSize; void *mData; } AudioBuffer;
typedef struct AudioBufferList { UInt32 mNumberBuffers; AudioBuffer mBuffers[1]; } AudioBufferList;
typedef struct AudioStreamBasicDescription { double mSampleRate; UInt32 mFormatID, mFormatFlags, mBytesPerPacket, mFramesPerPacket, mBytesPerFrame, mChannelsPerFrame, mBitsPerChannel, mReserved; } AudioStreamBasicDescription;
typedef struct AudioChannelDescription { UInt32 mChannelLabel, mChannelFlags; float mCoordinates[3]; } AudioChannelDescription;
typedef UInt32 AudioChannelLayoutTag;
typedef struct AudioChannelLayout { AudioChannelLayoutTag mChannelLayoutTag; UInt32 mChannelBitmap, mNumberChannelDescriptions; AudioChannelDescription mChannelDescriptions[1]; } AudioChannelLayout;
enum { kAudioChannelLayoutTag_Mono = (100 << 16) | 1, kAudioChannelLayoutTag_Stereo = (101 << 16) | 2 };
enum { kAudioFormatLinearPCM = 'lpcm', kAudioFormatMPEG4AAC = 'aac ' };
CF_EXPORT CMMediaType CMFormatDescriptionGetMediaType(CMFormatDescriptionRef d);
CF_EXPORT FourCharCode CMFormatDescriptionGetMediaSubType(CMFormatDescriptionRef d);
CF_EXPORT CMVideoDimensions CMVideoFormatDescriptionGetDimensions(CMVideoFormatDescriptionRef d);
CF_EXPORT const AudioStreamBasicDescription *CMAudioFormatDescriptionGetStreamBasicDescription(CMAudioFormatDescriptionRef d);
CF_SWIFT_NAME(CMVideoFormatDescriptionCreateForImageBuffer(allocator:imageBuffer:formatDescriptionOut:))
CF_EXPORT OSStatus CMVideoFormatDescriptionCreateForImageBuffer(CFAllocatorRef a, CVImageBufferRef b, CF_RETURNS_RETAINED CMVideoFormatDescriptionRef _Nullable *_Nonnull out);
CF_SWIFT_NAME(CMSampleBufferCreateCopyWithNewTiming(allocator:sampleBuffer:sampleTimingEntryCount:sampleTimingArray:sampleBufferOut:))
CF_EXPORT OSStatus CMSampleBufferCreateCopyWithNewTiming(CFAllocatorRef a, CMSampleBufferRef b, CMItemCount n, const CMSampleTimingInfo *timing, CF_RETURNS_RETAINED CMSampleBufferRef _Nullable *_Nonnull out);
CF_SWIFT_NAME(CMSampleBufferCreateForImageBuffer(allocator:imageBuffer:dataReady:makeDataReadyCallback:refcon:formatDescription:sampleTiming:sampleBufferOut:))
CF_EXPORT OSStatus CMSampleBufferCreateForImageBuffer(CFAllocatorRef a, CVImageBufferRef b, bool ready, OSStatus (*_Nullable makeReady)(CMSampleBufferRef, void *_Nullable), void *_Nullable info, CMVideoFormatDescriptionRef d, const CMSampleTimingInfo *timing, CF_RETURNS_RETAINED CMSampleBufferRef _Nullable *_Nonnull out);
CF_EXPORT CF_RETURNS_NOT_RETAINED CVImageBufferRef _Nullable CMSampleBufferGetImageBuffer(CMSampleBufferRef b);
CF_EXPORT CF_RETURNS_NOT_RETAINED CMBlockBufferRef _Nullable CMSampleBufferGetDataBuffer(CMSampleBufferRef b);
CF_EXPORT CF_RETURNS_NOT_RETAINED CMFormatDescriptionRef _Nullable CMSampleBufferGetFormatDescription(CMSampleBufferRef b);
CF_EXPORT CMTime CMSampleBufferGetPresentationTimeStamp(CMSampleBufferRef b);
CF_EXPORT CMTime CMSampleBufferGetOutputPresentationTimeStamp(CMSampleBufferRef b);
CF_EXPORT CMTime CMSampleBufferGetDuration(CMSampleBufferRef b);
CF_EXPORT CMItemCount CMSampleBufferGetNumSamples(CMSampleBufferRef b);
CF_EXPORT Boolean CMSampleBufferDataIsReady(CMSampleBufferRef b);
CF_EXPORT OSStatus CMSampleBufferGetSampleTimingInfoArray(CMSampleBufferRef b, CMItemCount n, CMSampleTimingInfo *out, CMItemCount *needed);
CF_EXPORT OSStatus CMSampleBufferGetAudioBufferListWithRetainedBlockBuffer(CMSampleBufferRef b, size_t *needed, AudioBufferList *out, size_t size, CFAllocatorRef x, CFAllocatorRef y, uint32_t flags, CMBlockBufferRef *block);
CF_EXPORT CF_RETURNS_NOT_RETAINED CFTypeRef _Nullable CMGetAttachment(CFTypeRef target, CFStringRef key, uint32_t *_Nullable mode);
/// One dictionary for each sample, which the caller may change.
CF_EXPORT CF_RETURNS_NOT_RETAINED CFArrayRef _Nullable CMSampleBufferGetSampleAttachmentsArray(CMSampleBufferRef b, bool create) CF_SWIFT_NAME(CMSampleBufferGetSampleAttachmentsArray(_:createIfNecessary:));
CF_EXPORT const CFStringRef kCMSampleAttachmentKey_DisplayImmediately, kCMSampleAttachmentKey_NotSync, kCMSampleAttachmentKey_DependsOnOthers, kCMSampleAttachmentKey_DoNotDisplay;
#pragma clang diagnostic pop
