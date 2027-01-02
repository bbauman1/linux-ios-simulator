#ifndef __swift__
extern const CMTime kCMTimeZero, kCMTimeInvalid, kCMTimeIndefinite, kCMTimePositiveInfinity, kCMTimeNegativeInfinity;
extern const CMTimeRange kCMTimeRangeZero, kCMTimeRangeInvalid;
extern const CMSampleTimingInfo kCMTimingInfoInvalid;
#define kCMTimeRoundingMethod_Default kCMTimeRoundingMethod_RoundHalfAwayFromZero
#define kCMTimeMaxTimescale 0x7fffffffL
#define CMTIME_IS_VALID(t) ((Boolean)(((t).flags & kCMTimeFlags_Valid) != 0))
#define CMTIME_IS_INVALID(t) (!CMTIME_IS_VALID(t))
#define CMTIME_IS_POSITIVE_INFINITY(t) ((Boolean)(CMTIME_IS_VALID(t) && ((t).flags & kCMTimeFlags_PositiveInfinity) != 0))
#define CMTIME_IS_NEGATIVE_INFINITY(t) ((Boolean)(CMTIME_IS_VALID(t) && ((t).flags & kCMTimeFlags_NegativeInfinity) != 0))
#define CMTIME_IS_INDEFINITE(t) ((Boolean)(CMTIME_IS_VALID(t) && ((t).flags & kCMTimeFlags_Indefinite) != 0))
#define CMTIME_IS_NUMERIC(t) ((Boolean)(((t).flags & (kCMTimeFlags_Valid | kCMTimeFlags_ImpliedValueFlagsMask)) == kCMTimeFlags_Valid))
#define CMTIME_HAS_BEEN_ROUNDED(t) ((Boolean)(CMTIME_IS_NUMERIC(t) && ((t).flags & kCMTimeFlags_HasBeenRounded) != 0))
#define CMTIME_COMPARE_INLINE(a, op, b) ((CMTimeCompare(a, b)) op 0)
#define CMTIMERANGE_IS_VALID(r) ((Boolean)(CMTIME_IS_VALID((r).start) && CMTIME_IS_VALID((r).duration) && (r).duration.epoch == 0 && (r).duration.value >= 0))
#define CMTIMERANGE_IS_INVALID(r) (!CMTIMERANGE_IS_VALID(r))
#define CMTIMERANGE_IS_INDEFINITE(r) ((Boolean)(CMTIMERANGE_IS_VALID(r) && (CMTIME_IS_INDEFINITE((r).start) || CMTIME_IS_INDEFINITE((r).duration))))
#define CMTIMERANGE_IS_EMPTY(r) ((Boolean)(CMTIMERANGE_IS_VALID(r) && CMTIME_COMPARE_INLINE((r).duration, ==, kCMTimeZero)))
// Structures of functions. ForObjC.swift reads them field by field.
typedef struct { uint32_t version; void *_Nullable (*_Nullable AllocateBlock)(void *_Nullable refCon, size_t size); void (*_Nullable FreeBlock)(void *_Nullable refCon, void *_Nonnull memory, size_t size); void *_Nullable refCon; } CMBlockBufferCustomBlockSource;
typedef struct { int version; void *_Nullable clientInfo; MTAudioProcessingTapInitCallback _Nullable init; MTAudioProcessingTapFinalizeCallback _Nullable finalize; MTAudioProcessingTapPrepareCallback _Nullable prepare;
  MTAudioProcessingTapUnprepareCallback _Nullable unprepare; MTAudioProcessingTapProcessCallback _Nonnull process; } MTAudioProcessingTapCallbacks;
typedef struct { uint32_t version; void *_Nullable refcon; CMBufferGetTimeCallback _Nullable getDecodeTimeStamp, getPresentationTimeStamp; CMBufferGetTimeCallback _Nonnull getDuration; CMBufferGetBooleanCallback _Nullable isDataReady;
  CMBufferCompareCallback _Nullable compare; CFStringRef _Nullable dataBecameReadyNotification; CMBufferGetSizeCallback _Nullable getSize; } CMBufferCallbacks;
#pragma clang arc_cf_code_audited begin
CF_EXPORT OSStatus CMBlockBufferCreateWithMemoryBlock(CFAllocatorRef _Nullable allocator, void *_Nullable memory, size_t length, CFAllocatorRef _Nullable blockAllocator, const CMBlockBufferCustomBlockSource *_Nullable source,
  size_t offset, size_t dataLength, CMBlockBufferFlags flags, CF_RETURNS_RETAINED CMBlockBufferRef _Nullable *_Nonnull out);
CF_EXPORT OSStatus CMBlockBufferAppendMemoryBlock(CMBlockBufferRef _Nonnull buffer, void *_Nullable memory, size_t length, CFAllocatorRef _Nullable blockAllocator, const CMBlockBufferCustomBlockSource *_Nullable source,
  size_t offset, size_t dataLength, CMBlockBufferFlags flags);
CF_EXPORT OSStatus CMBlockBufferCreateContiguous(CFAllocatorRef _Nullable allocator, CMBlockBufferRef _Nonnull from, CFAllocatorRef _Nullable blockAllocator, const CMBlockBufferCustomBlockSource *_Nullable source,
  size_t offset, size_t dataLength, CMBlockBufferFlags flags, CF_RETURNS_RETAINED CMBlockBufferRef _Nullable *_Nonnull out);
CF_EXPORT OSStatus MTAudioProcessingTapCreate(CFAllocatorRef _Nullable allocator, const MTAudioProcessingTapCallbacks *_Nonnull callbacks, MTAudioProcessingTapCreationFlags flags, CF_RETURNS_RETAINED MTAudioProcessingTapRef _Nullable *_Nonnull out);
CF_EXPORT OSStatus CMBufferQueueCreate(CFAllocatorRef _Nullable allocator, CMItemCount capacity, const CMBufferCallbacks *_Nonnull callbacks, CF_RETURNS_RETAINED CMBufferQueueRef _Nullable *_Nonnull out);
CF_EXPORT const CMBufferCallbacks *_Nonnull CMBufferQueueGetCallbacksForUnsortedSampleBuffers(void);
CF_EXPORT const CMBufferCallbacks *_Nonnull CMBufferQueueGetCallbacksForSampleBuffersSortedByOutputPTS(void);
#pragma clang arc_cf_code_audited end
#endif
