// Core Media's constants that are structures. The types are the ones of the header that the build makes, which doesn't exist yet here.
#include <stdint.h>
typedef struct { int64_t value; int32_t timescale; uint32_t flags; int64_t epoch; } Time;
typedef struct { Time start, duration; } Range;
#define ZERO {0, 1, 1, 0}
#define INVALID {0, 0, 0, 0}
const Time kCMTimeZero = ZERO, kCMTimeInvalid = INVALID, kCMTimeIndefinite = {0, 0, 17, 0}, kCMTimePositiveInfinity = {0, 0, 5, 0}, kCMTimeNegativeInfinity = {0, 0, 9, 0};
const Range kCMTimeRangeZero = {ZERO, ZERO}, kCMTimeRangeInvalid = {INVALID, INVALID};
const struct { Time duration, presentation, decode; } kCMTimingInfoInvalid = {INVALID, INVALID, INVALID};
