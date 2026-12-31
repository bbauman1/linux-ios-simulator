/* The date of the device, for apps that are started with SIM_DATE. simbuild loads this into the app with LD_PRELOAD.
 *   SIM_DATE="2027-01-01 09:00"   starts then, in the device's time zone. "2027-01-01" keeps the time of day
 *   SIM_DATE=+3d                  or -2h, +45m, +1w: that much later or earlier than now
 * The clock runs on from there. Only this process sees it: files still get the computer's date, and so do servers. */
#define _GNU_SOURCE
#include <dlfcn.h>
#include <errno.h>
#include <pthread.h>
#include <semaphore.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/syscall.h>
#include <sys/time.h>
#include <sys/timerfd.h>
#include <time.h>
#include <unistd.h>

static int64_t shift; /* seconds */
static int (*real_gettime)(clockid_t, struct timespec *);

static int is_date(clockid_t c) { return c == CLOCK_REALTIME || c == CLOCK_REALTIME_COARSE || c == CLOCK_TAI; }

int clock_gettime(clockid_t c, struct timespec *t) {
    int r = real_gettime ? real_gettime(c, t) : (int)syscall(SYS_clock_gettime, c, t);
    if (!r && is_date(c)) t->tv_sec += shift;
    return r;
}
int gettimeofday(struct timeval *restrict t, void *restrict zone) {
    struct timespec now;
    (void)zone;
    if (clock_gettime(CLOCK_REALTIME, &now)) return -1;
    *t = (struct timeval){now.tv_sec, now.tv_nsec / 1000};
    return 0;
}
time_t time(time_t *t) {
    struct timespec now;
    clock_gettime(CLOCK_REALTIME, &now);
    if (t) *t = now.tv_sec;
    return now.tv_sec;
}
int timespec_get(struct timespec *t, int base) { return base == TIME_UTC && !clock_gettime(CLOCK_REALTIME, t) ? base : 0; }

/* Waiting until a date: the kernel has the computer's. Some of these also take times since the computer started,
 * without saying so. Those are small numbers. */
static const struct timespec *until(const struct timespec *t, struct timespec *own) {
    if (!t || !shift || t->tv_sec < 100000000) return t;
    *own = *t;
    own->tv_sec = t->tv_sec > shift ? t->tv_sec - shift : 0;
    return own;
}
#define REAL(name, version) \
    static __typeof__(&name) real; \
    if (!real && !(real = (__typeof__(&name))dlvsym(RTLD_NEXT, #name, version))) real = (__typeof__(&name))dlsym(RTLD_NEXT, #name)

int pthread_cond_timedwait(pthread_cond_t *restrict c, pthread_mutex_t *restrict m, const struct timespec *restrict t) {
    REAL(pthread_cond_timedwait, "GLIBC_2.3.2");
    struct timespec own;
    return real(c, m, until(t, &own));
}
int pthread_cond_clockwait(pthread_cond_t *restrict c, pthread_mutex_t *restrict m, clockid_t clock, const struct timespec *restrict t) {
    REAL(pthread_cond_clockwait, "GLIBC_2.34");
    struct timespec own;
    return real(c, m, clock, clock == CLOCK_REALTIME ? until(t, &own) : t);
}
int pthread_mutex_timedlock(pthread_mutex_t *restrict m, const struct timespec *restrict t) {
    REAL(pthread_mutex_timedlock, "GLIBC_2.34");
    struct timespec own;
    return real(m, until(t, &own));
}
int sem_timedwait(sem_t *restrict s, const struct timespec *restrict t) {
    REAL(sem_timedwait, "GLIBC_2.34");
    struct timespec own;
    return real(s, until(t, &own));
}
int clock_nanosleep(clockid_t clock, int flags, const struct timespec *t, struct timespec *left) {
    REAL(clock_nanosleep, "GLIBC_2.17");
    struct timespec own;
    return real(clock, flags, flags & TIMER_ABSTIME && is_date(clock) ? until(t, &own) : t, left);
}
int timerfd_settime(int fd, int flags, const struct itimerspec *new, struct itimerspec *old) {
    REAL(timerfd_settime, "GLIBC_2.8");
    if (!(flags & TFD_TIMER_ABSTIME) || !new) return real(fd, flags, new, old);
    struct itimerspec own = *new;
    struct timespec at;
    own.it_value = *until(&new->it_value, &at);
    return real(fd, flags, &own, old);
}

__attribute__((constructor)) static void start(void) {
    real_gettime = (int (*)(clockid_t, struct timespec *))dlsym(RTLD_NEXT, "clock_gettime");
    const char *wish = getenv("SIM_DATE");
    if (!wish || !*wish) return;
    struct timespec now;
    clock_gettime(CLOCK_REALTIME, &now);
    char unit = 0, rest = 0, sign[2] = "";
    long long n = 0;
    if (sscanf(wish, "%1[+-]%lld%c%c", sign, &n, &unit, &rest) == 3 && n < 100000) {
        static const char units[] = "mhdw";
        static const int seconds[] = {60, 3600, 86400, 604800};
        const char *u = strchr(units, unit);
        if (u) { shift = (*sign == '-' ? -n : n) * seconds[u - units]; return; }
    }
    struct tm day;
    localtime_r(&now.tv_sec, &day);
    int fields = 0, y, mo, d, h = day.tm_hour, mi = day.tm_min, s = 0;
    char between = 0;
    fields = sscanf(wish, "%4d-%2d-%2d%c%2d:%2d:%2d", &y, &mo, &d, &between, &h, &mi, &s);
    if ((fields != 3 && fields < 6) || (fields > 3 && between != ' ' && between != 'T') || mo < 1 || mo > 12 || d < 1 || d > 31 || y < 1971 || h > 23 || mi > 59 || s > 60) {
        fprintf(stderr, "SIM_DATE=%s is not understood. Write it as 2027-01-01, \"2027-01-01 09:00\" or +3d\n", wish);
        return;
    }
    if (fields == 3) s = day.tm_sec;
    struct tm then = {.tm_year = y - 1900, .tm_mon = mo - 1, .tm_mday = d, .tm_hour = h, .tm_min = mi, .tm_sec = s, .tm_isdst = -1};
    shift = (int64_t)mktime(&then) - now.tv_sec;
}
