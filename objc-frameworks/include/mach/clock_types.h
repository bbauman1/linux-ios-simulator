#pragma once
// Units of time in the kernel. Dispatch asks for this file when the target is one of Apple's.
typedef int alarm_type_t, sleep_type_t, clock_id_t, clock_flavor_t, clock_res_t;
#ifndef NSEC_PER_SEC
#define NSEC_PER_USEC 1000ull
#define USEC_PER_SEC 1000000ull
#define NSEC_PER_SEC 1000000000ull
#define NSEC_PER_MSEC 1000000ull
#endif
