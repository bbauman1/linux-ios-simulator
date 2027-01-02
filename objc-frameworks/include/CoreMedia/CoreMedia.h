#pragma once
// Times, clocks and samples. Samples hold a picture, or bytes of sound or encoded video that nothing here decodes.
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
    kCMTimeIndefinite = {0, 0, kCMTimeFlags_Valid | kCMTimeFlags_Indefinite, 0}, kCMTimePositiveInfinity = {0, 0, kCMTimeFlags_Valid | kCMTimeFlags_PositiveInfinity, 0},
    kCMTimeNegativeInfinity = {0, 0, kCMTimeFlags_Valid | kCMTimeFlags_NegativeInfinity, 0};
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
static inline CMTime CMTimeMaximum(CMTime a, CMTime b) { return CMTimeCompare(a, b) >= 0 ? a : b; }
static inline CMTime CMTimeMinimum(CMTime a, CMTime b) { return CMTimeCompare(a, b) <= 0 ? a : b; }
static inline CMTime CMTimeAbsoluteValue(CMTime t) { if (t.value < 0) t.value = -t.value; return t; }
typedef CF_ENUM(uint32_t, CMTimeRoundingMethod) { kCMTimeRoundingMethod_RoundHalfAwayFromZero = 1, kCMTimeRoundingMethod_RoundTowardZero = 2, kCMTimeRoundingMethod_RoundAwayFromZero = 3, kCMTimeRoundingMethod_QuickTime = 4,
  kCMTimeRoundingMethod_RoundTowardPositiveInfinity = 5, kCMTimeRoundingMethod_RoundTowardNegativeInfinity = 6, kCMTimeRoundingMethod_Default = 1 };
CF_SWIFT_NAME(CMTimeConvertScale(_:timescale:method:))
static inline CMTime CMTimeConvertScale(CMTime t, int32_t scale, CMTimeRoundingMethod how) {
  if (!CMTIME_IS_NUMERIC(t) || !t.timescale || t.timescale == scale) return t;
  __int128 n = (__int128)t.value * scale, d = t.timescale, q = n / d, r = n % d;
  int sign = n < 0 ? -1 : 1;
  if (how == kCMTimeRoundingMethod_QuickTime) how = scale < t.timescale ? kCMTimeRoundingMethod_RoundTowardZero : kCMTimeRoundingMethod_RoundAwayFromZero;
  if (r) switch (how) {
    case kCMTimeRoundingMethod_RoundTowardZero: break;
    case kCMTimeRoundingMethod_RoundAwayFromZero: q += sign; break;
    case kCMTimeRoundingMethod_RoundTowardPositiveInfinity: if (sign > 0) q++; break;
    case kCMTimeRoundingMethod_RoundTowardNegativeInfinity: if (sign < 0) q--; break;
    default: if ((r < 0 ? -r : r) * 2 >= d) q += sign;
  }
  return (CMTime){(int64_t)q, scale, r ? t.flags | kCMTimeFlags_HasBeenRounded : t.flags, t.epoch};
}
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
typedef CFIndex CMItemIndex;
typedef int32_t CMPersistentTrackID;
static const int32_t kCMPersistentTrackID_Invalid = 0;
typedef FourCharCode CMMediaType, CMVideoCodecType;
static const CMMediaType kCMMediaType_Video = 'vide', kCMMediaType_Audio = 'soun', kCMMediaType_Text = 'text', kCMMediaType_Metadata = 'meta';
static const CMVideoCodecType kCMVideoCodecType_H264 = 'avc1', kCMVideoCodecType_HEVC = 'hvc1', kCMVideoCodecType_HEVCWithAlpha = 'muxa', kCMVideoCodecType_MPEG4Video = 'mp4v', kCMVideoCodecType_AV1 = 'av01', kCMVideoCodecType_VP9 = 'vp09', kCMVideoCodecType_JPEG = 'jpeg';
enum { kCMSampleBufferError_AllocationFailed = -12730, kCMSampleBufferError_SampleIndexOutOfRange = -12734 };
static const uint32_t kCMSampleBufferFlag_AudioBufferList_Assure16ByteAlignment = 1;
typedef struct SIM_CF(id) opaqueCMSampleBuffer *CMSampleBufferRef;
typedef const struct SIM_CF(id) opaqueCMFormatDescription *CMFormatDescriptionRef;
typedef CMFormatDescriptionRef CMVideoFormatDescriptionRef, CMAudioFormatDescriptionRef;
typedef struct SIM_CF(id) OpaqueCMBlockBuffer *CMBlockBufferRef;
typedef struct { int32_t width, height; } CMVideoDimensions;
typedef struct { CMTime duration, presentationTimeStamp, decodeTimeStamp; } CMSampleTimingInfo;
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
CF_EXPORT OSStatus CMSampleBufferGetSampleTimingInfo(CMSampleBufferRef b, CMItemIndex at, CMSampleTimingInfo *out) CF_SWIFT_NAME(CMSampleBufferGetSampleTimingInfo(_:at:timingInfoOut:));
CF_EXPORT OSStatus CMSampleBufferGetSampleTimingInfoArray(CMSampleBufferRef b, CMItemCount n, CMSampleTimingInfo *_Nullable out, CMItemCount *_Nullable needed)
    CF_SWIFT_NAME(CMSampleBufferGetSampleTimingInfoArray(_:entryCount:arrayToFill:entriesNeededOut:));
CF_EXPORT OSStatus CMSampleBufferGetAudioBufferListWithRetainedBlockBuffer(CMSampleBufferRef b, size_t *needed, AudioBufferList *out, size_t size, CFAllocatorRef x, CFAllocatorRef y, uint32_t flags, CF_RETURNS_RETAINED CMBlockBufferRef _Nullable *_Nullable block)
    CF_SWIFT_NAME(CMSampleBufferGetAudioBufferListWithRetainedBlockBuffer(_:bufferListSizeNeededOut:bufferListOut:bufferListSize:blockBufferAllocator:blockBufferMemoryAllocator:flags:blockBufferOut:));
/// Copies samples out, for a list whose buffers have room for them.
CF_EXPORT OSStatus CMSampleBufferCopyPCMDataIntoAudioBufferList(CMSampleBufferRef b, int32_t frameOffset, int32_t frames, AudioBufferList *list) CF_SWIFT_NAME(CMSampleBufferCopyPCMDataIntoAudioBufferList(_:at:frameCount:into:));
typedef uint32_t CMAttachmentMode;
static const CMAttachmentMode kCMAttachmentMode_ShouldNotPropagate = 0, kCMAttachmentMode_ShouldPropagate = 1;
CF_EXPORT CF_RETURNS_NOT_RETAINED CFTypeRef _Nullable CMGetAttachment(CFTypeRef target, CFStringRef key, CMAttachmentMode *_Nullable mode) CF_SWIFT_NAME(CMGetAttachment(_:key:attachmentModeOut:));
/// The attachments with that mode, or NULL when there are none.
CF_EXPORT CF_RETURNS_RETAINED CFDictionaryRef _Nullable CMCopyDictionaryOfAttachments(CFAllocatorRef _Nullable allocator, CFTypeRef target, CMAttachmentMode attachmentMode) CF_SWIFT_NAME(CMCopyDictionaryOfAttachments(allocator:target:attachmentMode:));
CF_EXPORT const CFStringRef kCMSampleBufferAttachmentKey_DroppedFrameReason;
CF_EXPORT void CMSetAttachment(CFTypeRef target, CFStringRef key, CFTypeRef _Nullable value, CMAttachmentMode mode) CF_SWIFT_NAME(CMSetAttachment(_:key:value:attachmentMode:));
CF_EXPORT void CMRemoveAttachment(CFTypeRef target, CFStringRef key) CF_SWIFT_NAME(CMRemoveAttachment(_:key:));
CF_EXPORT const CFStringRef kCMSampleBufferAttachmentKey_ResetDecoderBeforeDecoding, kCMSampleBufferAttachmentKey_EndsPreviousSampleDuration, kCMSampleBufferAttachmentKey_DrainAfterDecoding;
/// One dictionary for each sample, which the caller may change.
CF_EXPORT CF_RETURNS_NOT_RETAINED CFArrayRef _Nullable CMSampleBufferGetSampleAttachmentsArray(CMSampleBufferRef b, bool create) CF_SWIFT_NAME(CMSampleBufferGetSampleAttachmentsArray(_:createIfNecessary:));
CF_EXPORT const CFStringRef kCMSampleAttachmentKey_DisplayImmediately, kCMSampleAttachmentKey_NotSync, kCMSampleAttachmentKey_DependsOnOthers, kCMSampleAttachmentKey_DoNotDisplay;

// MARK: Formats and bytes
CF_SWIFT_NAME(CMVideoFormatDescriptionCreate(allocator:codecType:width:height:extensions:formatDescriptionOut:))
CF_EXPORT OSStatus CMVideoFormatDescriptionCreate(CFAllocatorRef _Nullable a, CMVideoCodecType codec, int32_t width, int32_t height, CFDictionaryRef _Nullable extensions, CF_RETURNS_RETAINED CMVideoFormatDescriptionRef _Nullable *_Nonnull out);
CF_SWIFT_NAME(CMAudioFormatDescriptionCreate(allocator:asbd:layoutSize:layout:magicCookieSize:magicCookie:extensions:formatDescriptionOut:))
CF_EXPORT OSStatus CMAudioFormatDescriptionCreate(CFAllocatorRef _Nullable a, const AudioStreamBasicDescription *_Nonnull d, size_t layoutSize, const AudioChannelLayout *_Nullable layout, size_t cookieSize, const void *_Nullable cookie,
    CFDictionaryRef _Nullable extensions, CF_RETURNS_RETAINED CMAudioFormatDescriptionRef _Nullable *_Nonnull out);
/// The layout is NULL when the format was made without one.
CF_EXPORT const AudioChannelLayout *_Nullable CMAudioFormatDescriptionGetChannelLayout(CMAudioFormatDescriptionRef _Nonnull d, size_t *_Nullable size) CF_SWIFT_NAME(CMAudioFormatDescriptionGetChannelLayout(_:sizeOut:));
CF_EXPORT Boolean CMFormatDescriptionEqual(CMFormatDescriptionRef _Nullable a, CMFormatDescriptionRef _Nullable b) CF_SWIFT_NAME(CMFormatDescriptionEqual(_:otherFormatDescription:));
CF_EXPORT const CFStringRef _Nonnull kCMFormatDescriptionExtension_SampleDescriptionExtensionAtoms;
CF_EXPORT CF_RETURNS_NOT_RETAINED CFTypeRef _Nullable CMFormatDescriptionGetExtension(CMFormatDescriptionRef _Nonnull d, CFStringRef _Nonnull key) CF_SWIFT_NAME(CMFormatDescriptionGetExtension(_:extensionKey:));
CF_EXPORT CF_RETURNS_NOT_RETAINED CFDictionaryRef _Nullable CMFormatDescriptionGetExtensions(CMFormatDescriptionRef _Nonnull d);
typedef uint32_t CMBlockBufferFlags;
enum { kCMBlockBufferNoErr = 0, kCMBlockBufferBadLengthParameterErr = -12704, kCMBlockBufferBadOffsetParameterErr = -12703, kCMBlockBufferAssureMemoryNowFlag = 1 };
typedef struct { uint32_t version; void *_Nullable (*_Nullable AllocateBlock)(void *_Nullable refCon, size_t size); void (*_Nullable FreeBlock)(void *_Nullable refCon, void *_Nonnull memory, size_t size); void *_Nullable refCon; } CMBlockBufferCustomBlockSource;
/// Takes over the memory, and frees it with free() unless blockAllocator is kCFAllocatorNull or a source is given.
CF_SWIFT_NAME(CMBlockBufferCreateWithMemoryBlock(allocator:memoryBlock:blockLength:blockAllocator:customBlockSource:offsetToData:dataLength:flags:blockBufferOut:))
CF_EXPORT OSStatus CMBlockBufferCreateWithMemoryBlock(CFAllocatorRef _Nullable a, void *_Nullable memory, size_t length, CFAllocatorRef _Nullable blockAllocator, const CMBlockBufferCustomBlockSource *_Nullable source,
    size_t offset, size_t dataLength, CMBlockBufferFlags flags, CF_RETURNS_RETAINED CMBlockBufferRef _Nullable *_Nonnull out);
CF_EXPORT size_t CMBlockBufferGetDataLength(CMBlockBufferRef _Nonnull b);
CF_SWIFT_NAME(CMBlockBufferCopyDataBytes(_:atOffset:dataLength:destination:))
CF_EXPORT OSStatus CMBlockBufferCopyDataBytes(CMBlockBufferRef _Nonnull b, size_t offset, size_t length, void *_Nonnull destination);
CF_SWIFT_NAME(CMBlockBufferReplaceDataBytes(with:blockBuffer:offsetIntoDestination:dataLength:))
CF_EXPORT OSStatus CMBlockBufferReplaceDataBytes(const void *_Nonnull source, CMBlockBufferRef _Nonnull b, size_t offset, size_t length);
CF_SWIFT_NAME(CMBlockBufferGetDataPointer(_:atOffset:lengthAtOffsetOut:totalLengthOut:dataPointerOut:))
CF_EXPORT OSStatus CMBlockBufferGetDataPointer(CMBlockBufferRef _Nonnull b, size_t offset, size_t *_Nullable lengthAtOffset, size_t *_Nullable total, char *_Nullable *_Nullable pointer);

// MARK: Samples of bytes
typedef OSStatus (*CMSampleBufferMakeDataReadyCallback)(CMSampleBufferRef _Nonnull, void *_Nullable);
CF_SWIFT_NAME(CMSampleBufferCreate(allocator:dataBuffer:dataReady:makeDataReadyCallback:refcon:formatDescription:sampleCount:sampleTimingEntryCount:sampleTimingArray:sampleSizeEntryCount:sampleSizeArray:sampleBufferOut:))
CF_EXPORT OSStatus CMSampleBufferCreate(CFAllocatorRef _Nullable a, CMBlockBufferRef _Nullable data, Boolean ready, CMSampleBufferMakeDataReadyCallback _Nullable makeReady, void *_Nullable info, CMFormatDescriptionRef _Nullable format, CMItemCount samples,
    CMItemCount timings, const CMSampleTimingInfo *_Nullable timing, CMItemCount sizes, const size_t *_Nullable size, CF_RETURNS_RETAINED CMSampleBufferRef _Nullable *_Nonnull out);
CF_SWIFT_NAME(CMSampleBufferCreateReady(allocator:dataBuffer:formatDescription:sampleCount:sampleTimingEntryCount:sampleTimingArray:sampleSizeEntryCount:sampleSizeArray:sampleBufferOut:))
CF_EXPORT OSStatus CMSampleBufferCreateReady(CFAllocatorRef _Nullable a, CMBlockBufferRef _Nullable data, CMFormatDescriptionRef _Nullable format, CMItemCount samples, CMItemCount timings, const CMSampleTimingInfo *_Nullable timing, CMItemCount sizes,
    const size_t *_Nullable size, CF_RETURNS_RETAINED CMSampleBufferRef _Nullable *_Nonnull out);
CF_SWIFT_NAME(CMAudioSampleBufferCreateReadyWithPacketDescriptions(allocator:dataBuffer:formatDescription:sampleCount:presentationTimeStamp:packetDescriptions:sampleBufferOut:))
CF_EXPORT OSStatus CMAudioSampleBufferCreateReadyWithPacketDescriptions(CFAllocatorRef _Nullable a, CMBlockBufferRef _Nonnull data, CMFormatDescriptionRef _Nonnull format, CMItemCount samples, CMTime at,
    const AudioStreamPacketDescription *_Nullable packets, CF_RETURNS_RETAINED CMSampleBufferRef _Nullable *_Nonnull out);
CF_SWIFT_NAME(CMSampleBufferCreateReadyWithImageBuffer(allocator:imageBuffer:formatDescription:sampleTiming:sampleBufferOut:))
CF_EXPORT OSStatus CMSampleBufferCreateReadyWithImageBuffer(CFAllocatorRef _Nullable a, CVImageBufferRef _Nonnull image, CMVideoFormatDescriptionRef _Nonnull format, const CMSampleTimingInfo *_Nonnull timing, CF_RETURNS_RETAINED CMSampleBufferRef _Nullable *_Nonnull out);
CF_SWIFT_NAME(CMSampleBufferCreateCopy(allocator:sampleBuffer:sampleBufferOut:))
CF_EXPORT OSStatus CMSampleBufferCreateCopy(CFAllocatorRef _Nullable a, CMSampleBufferRef _Nonnull b, CF_RETURNS_RETAINED CMSampleBufferRef _Nullable *_Nonnull out);
CF_EXPORT CMTime CMSampleBufferGetDecodeTimeStamp(CMSampleBufferRef _Nonnull b);
CF_EXPORT size_t CMSampleBufferGetTotalSampleSize(CMSampleBufferRef _Nonnull b);
CF_EXPORT size_t CMSampleBufferGetSampleSize(CMSampleBufferRef _Nonnull b, CMItemCount index) CF_SWIFT_NAME(CMSampleBufferGetSampleSize(_:at:));
CF_EXPORT Boolean CMSampleBufferIsValid(CMSampleBufferRef _Nonnull b);

// MARK: Clocks. A timebase runs at a rate of its own on top of a clock.
typedef struct SIM_CF(id) OpaqueCMClock *CMClockRef;
typedef struct SIM_CF(id) OpaqueCMTimebase *CMTimebaseRef;
CF_EXPORT CF_RETURNS_NOT_RETAINED CMClockRef _Nonnull CMClockGetHostTimeClock(void);
/// The units of mach_absolute_time, which are nanoseconds here.
CF_EXPORT CMTime CMClockMakeHostTimeFromSystemUnits(uint64_t hostTime);
CF_EXPORT uint64_t CMClockConvertHostTimeToSystemUnits(CMTime hostTime);
CF_EXPORT CMTime CMClockGetTime(CMClockRef _Nonnull c);
CF_SWIFT_NAME(CMTimebaseCreateWithSourceClock(allocator:sourceClock:timebaseOut:))
CF_EXPORT OSStatus CMTimebaseCreateWithSourceClock(CFAllocatorRef _Nullable a, CMClockRef _Nonnull clock, CF_RETURNS_RETAINED CMTimebaseRef _Nullable *_Nonnull out);
CF_SWIFT_NAME(CMTimebaseCreateWithSourceTimebase(allocator:sourceTimebase:timebaseOut:))
CF_EXPORT OSStatus CMTimebaseCreateWithSourceTimebase(CFAllocatorRef _Nullable a, CMTimebaseRef _Nonnull source, CF_RETURNS_RETAINED CMTimebaseRef _Nullable *_Nonnull out);
CF_SWIFT_NAME(CMAudioClockCreate(allocator:clockOut:))
CF_EXPORT OSStatus CMAudioClockCreate(CFAllocatorRef _Nullable a, CF_RETURNS_RETAINED CMClockRef _Nullable *_Nonnull out);
CF_EXPORT CF_RETURNS_RETAINED CFTypeRef _Nonnull CMTimebaseCopySource(CMTimebaseRef _Nonnull t);
CF_EXPORT CF_RETURNS_RETAINED CMClockRef _Nullable CMTimebaseCopySourceClock(CMTimebaseRef _Nonnull t);
CF_EXPORT CF_RETURNS_RETAINED CMTimebaseRef _Nullable CMTimebaseCopySourceTimebase(CMTimebaseRef _Nonnull t);
CF_EXPORT CF_RETURNS_RETAINED CMClockRef _Nonnull CMTimebaseCopyUltimateSourceClock(CMTimebaseRef _Nonnull t);
CF_EXPORT CMTime CMTimebaseGetTime(CMTimebaseRef _Nonnull t);
CF_EXPORT double CMTimebaseGetRate(CMTimebaseRef _Nonnull t);
CF_EXPORT double CMTimebaseGetEffectiveRate(CMTimebaseRef _Nonnull t);
CF_EXPORT OSStatus CMTimebaseSetTime(CMTimebaseRef _Nonnull t, CMTime time) CF_SWIFT_NAME(CMTimebaseSetTime(_:time:));
CF_EXPORT OSStatus CMTimebaseSetRate(CMTimebaseRef _Nonnull t, double rate) CF_SWIFT_NAME(CMTimebaseSetRate(_:rate:));
CF_EXPORT OSStatus CMTimebaseSetRateAndAnchorTime(CMTimebaseRef _Nonnull t, double rate, CMTime time, CMTime atSourceTime) CF_SWIFT_NAME(CMTimebaseSetRateAndAnchorTime(_:rate:anchorTime:immediateSourceTime:));
CF_EXPORT CMTime CMSyncGetTime(CFTypeRef _Nonnull clockOrTimebase);
#pragma clang diagnostic pop
