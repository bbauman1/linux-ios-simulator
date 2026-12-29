#pragma once
// Media times work. Samples and formats are types only: nothing makes any yet.
#import <CoreFoundation/CoreFoundation.h>
#import <CoreGraphics/CoreGraphics.h>
#import <CoreVideo/CoreVideo.h>
#include <math.h>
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
static inline CMTime CMTimeMake(int64_t value, int32_t scale) { return (CMTime){value, scale, kCMTimeFlags_Valid, 0}; }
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
static inline int32_t CMTimeCompare(CMTime a, CMTime b) { double x = CMTimeGetSeconds(a), y = CMTimeGetSeconds(b); return x < y ? -1 : x > y; }
static inline CMTimeRange CMTimeRangeMake(CMTime start, CMTime duration) { return (CMTimeRange){start, duration}; }
static inline CMTime CMTimeRangeGetEnd(CMTimeRange r) { return CMTimeAdd(r.start, r.duration); }
typedef struct opaqueCMSampleBuffer *CMSampleBufferRef;
typedef const struct opaqueCMFormatDescription *CMFormatDescriptionRef;
typedef CMFormatDescriptionRef CMVideoFormatDescriptionRef, CMAudioFormatDescriptionRef;
typedef struct OpaqueCMBlockBuffer *CMBlockBufferRef;
typedef struct { int32_t width, height; } CMVideoDimensions;
