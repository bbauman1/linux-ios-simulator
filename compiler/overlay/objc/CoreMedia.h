// Times and ranges as C structures, so that Swift's @objc methods can take them. objc-frameworks/ has the same ones, and the rest of CoreMedia.h.
#ifndef SIM_CMTIME
#define SIM_CMTIME
#import <Foundation/Foundation.h>
typedef int64_t CMTimeValue; typedef int32_t CMTimeScale; typedef int64_t CMTimeEpoch;
typedef NS_OPTIONS(uint32_t, CMTimeFlags) { kCMTimeFlags_Valid = 1, kCMTimeFlags_HasBeenRounded = 2, kCMTimeFlags_PositiveInfinity = 4, kCMTimeFlags_NegativeInfinity = 8, kCMTimeFlags_Indefinite = 16, kCMTimeFlags_ImpliedValueFlagsMask = 28 };
typedef struct { CMTimeValue value; CMTimeScale timescale; CMTimeFlags flags; CMTimeEpoch epoch; } CMTime;
typedef struct { CMTime start, duration; } CMTimeRange;
typedef struct { CMTimeRange source, target; } CMTimeMapping;
typedef struct { CMTime duration, presentationTimeStamp, decodeTimeStamp; } CMSampleTimingInfo;
#endif
