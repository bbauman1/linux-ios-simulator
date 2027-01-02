#pragma once
#include <pthread.h>
// Which waiting thread gets a lock next. Linux has one way only, close to "first fit": whoever comes first.
#define _PTHREAD_MUTEX_POLICY_NONE 0
#define _PTHREAD_MUTEX_POLICY_FAIRSHARE 1
#define _PTHREAD_MUTEX_POLICY_FIRSTFIT 2
#define PTHREAD_MUTEX_POLICY_FAIRSHARE_NP 1
#define PTHREAD_MUTEX_POLICY_FIRSTFIT_NP 3
static inline int pthread_mutexattr_setpolicy_np(pthread_mutexattr_t *attributes, int policy) { (void)attributes; (void)policy; return 0; }
