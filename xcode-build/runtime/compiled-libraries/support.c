// System functions for libraries that were compiled for the iOS Simulator and converted by simbuild. Most C functions are the
// same on Linux and are called directly. Those here take other numbers, fill in other structures or don't exist on Linux.
// A function called `apple_name` stands in for Apple's `name`. simbuild finds them by that prefix.
#define _GNU_SOURCE
#include <dirent.h>
#include <dlfcn.h>
#include <errno.h>
#include <fcntl.h>
#include <linux/futex.h>
#include <malloc.h>
#include <math.h>
#include <pthread.h>
#include <signal.h>
#include <stdarg.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <sys/random.h>
#include <sys/stat.h>
#include <sys/syscall.h>
#include <sys/time.h>
#include <time.h>
#include <unistd.h>

extern char **environ;
extern int __xpg_strerror_r(int, char *, size_t);

// MARK: Errors

// Apple's numbers from 35 on, in Linux's order. Up to 34 only 11 differs.
static const unsigned char errors[][2] = {
    {EAGAIN, 35}, {EINPROGRESS, 36}, {EALREADY, 37}, {ENOTSOCK, 38}, {EDESTADDRREQ, 39}, {EMSGSIZE, 40}, {EPROTOTYPE, 41},
    {ENOPROTOOPT, 42}, {EPROTONOSUPPORT, 43}, {ESOCKTNOSUPPORT, 44}, {ENOTSUP, 45}, {EPFNOSUPPORT, 46}, {EAFNOSUPPORT, 47},
    {EADDRINUSE, 48}, {EADDRNOTAVAIL, 49}, {ENETDOWN, 50}, {ENETUNREACH, 51}, {ENETRESET, 52}, {ECONNABORTED, 53}, {ECONNRESET, 54},
    {ENOBUFS, 55}, {EISCONN, 56}, {ENOTCONN, 57}, {ESHUTDOWN, 58}, {ETOOMANYREFS, 59}, {ETIMEDOUT, 60}, {ECONNREFUSED, 61}, {ELOOP, 62},
    {ENAMETOOLONG, 63}, {EHOSTDOWN, 64}, {EHOSTUNREACH, 65}, {ENOTEMPTY, 66}, {EUSERS, 68}, {EDQUOT, 69}, {ESTALE, 70}, {ENOLCK, 77},
    {ENOSYS, 78}, {EOVERFLOW, 84}, {ECANCELED, 89}, {EIDRM, 90}, {ENOMSG, 91}, {EILSEQ, 92}, {EBADMSG, 94}, {EPROTO, 100}, {EDEADLK, 11},
};
static int to_apple(int error) {
    for (size_t i = 0; i < sizeof errors / sizeof *errors; i++) if (errors[i][0] == error) return errors[i][1];
    return error;
}
static int to_linux(int error) {
    for (size_t i = 0; i < sizeof errors / sizeof *errors; i++) if (errors[i][1] == error) return errors[i][0];
    return error;
}

int *apple___error(void) {
    // The caller may write here too, so this is the only copy: Linux's number moves over, and the next failure sets it again.
    static __thread int shown;
    if (errno) { shown = to_apple(errno); errno = 0; }
    return &shown;
}
int apple_strerror_r(int error, char *buffer, size_t size) { return to_apple(__xpg_strerror_r(to_linux(error), buffer, size)); }
char *apple_strerror(int error) { return strerror(to_linux(error)); }
void apple_perror(const char *text) {
    int error = *apple___error();
    errno = to_linux(error);
    perror(text);
    errno = 0;
}

void apple___assert_rtn(const char *function, const char *file, int line, const char *text) {
    fprintf(stderr, "%s:%d: %s: assertion failed: %s\n", file ?: "?", line, function ?: "?", text ?: "?");
    abort();
}

// MARK: Threads

// Apple's objects are larger than Linux's. One that was set up in place starts with a mark of its kind, where Linux wants zeros.
static void settle(void *object, uint64_t mark) {
    __atomic_compare_exchange_n((uint64_t *)object, &mark, 0, 0, __ATOMIC_ACQ_REL, __ATOMIC_ACQUIRE);
}
static pthread_mutex_t *mutex(void *object) {
    uint64_t mark = __atomic_load_n((uint64_t *)object, __ATOMIC_ACQUIRE);
    if (mark >= 0x32AAABA1 && mark <= 0x32AAABA7) {
        if (mark == 0x32AAABA1) ((pthread_mutex_t *)object)->__data.__kind = PTHREAD_MUTEX_ERRORCHECK;
        if (mark == 0x32AAABA2) ((pthread_mutex_t *)object)->__data.__kind = PTHREAD_MUTEX_RECURSIVE;
        settle(object, mark);
    }
    return object;
}
static pthread_cond_t *condition(void *object) { settle(object, 0x3CB0B1BB); return object; }
static pthread_rwlock_t *rwlock(void *object) { settle(object, 0x2DA8B3B4); return object; }

int apple_pthread_mutex_lock(void *m) { return to_apple(pthread_mutex_lock(mutex(m))); }
int apple_pthread_mutex_trylock(void *m) { return to_apple(pthread_mutex_trylock(mutex(m))); }
int apple_pthread_mutex_unlock(void *m) { return to_apple(pthread_mutex_unlock(mutex(m))); }
int apple_pthread_mutex_destroy(void *m) { return to_apple(pthread_mutex_destroy(mutex(m))); }
int apple_pthread_mutexattr_settype(pthread_mutexattr_t *attributes, int type) {
    return to_apple(pthread_mutexattr_settype(attributes, type == 1 ? PTHREAD_MUTEX_ERRORCHECK : type == 2 ? PTHREAD_MUTEX_RECURSIVE : PTHREAD_MUTEX_NORMAL));
}
int apple_pthread_cond_signal(void *c) { return to_apple(pthread_cond_signal(condition(c))); }
int apple_pthread_cond_broadcast(void *c) { return to_apple(pthread_cond_broadcast(condition(c))); }
int apple_pthread_cond_destroy(void *c) { return to_apple(pthread_cond_destroy(condition(c))); }
int apple_pthread_cond_wait(void *c, void *m) { return to_apple(pthread_cond_wait(condition(c), mutex(m))); }
int apple_pthread_cond_timedwait(void *c, void *m, const struct timespec *until) {
    return to_apple(pthread_cond_timedwait(condition(c), mutex(m), until));
}
int apple_pthread_cond_timedwait_relative_np(void *c, void *m, const struct timespec *wait) {
    struct timespec until;
    clock_gettime(CLOCK_MONOTONIC, &until);
    if (__builtin_add_overflow(until.tv_sec, wait->tv_sec, &until.tv_sec)) until.tv_sec = INT64_MAX - 1;
    until.tv_nsec += wait->tv_nsec;
    if (until.tv_nsec >= 1000000000) { until.tv_nsec -= 1000000000; until.tv_sec++; }
    return to_apple(pthread_cond_clockwait(condition(c), mutex(m), CLOCK_MONOTONIC, &until));
}
int apple_pthread_rwlock_rdlock(void *l) { return to_apple(pthread_rwlock_rdlock(rwlock(l))); }
int apple_pthread_rwlock_tryrdlock(void *l) { return to_apple(pthread_rwlock_tryrdlock(rwlock(l))); }
int apple_pthread_rwlock_wrlock(void *l) { return to_apple(pthread_rwlock_wrlock(rwlock(l))); }
int apple_pthread_rwlock_trywrlock(void *l) { return to_apple(pthread_rwlock_trywrlock(rwlock(l))); }
int apple_pthread_rwlock_unlock(void *l) { return to_apple(pthread_rwlock_unlock(rwlock(l))); }
int apple_pthread_rwlock_destroy(void *l) { return to_apple(pthread_rwlock_destroy(rwlock(l))); }

int apple_pthread_once(uint64_t *control, void (*body)(void)) {
    static pthread_mutex_t running = PTHREAD_RECURSIVE_MUTEX_INITIALIZER_NP;
    if (__atomic_load_n(control, __ATOMIC_ACQUIRE) != 0x30B1BCBA) return 0;
    pthread_mutex_lock(&running);
    if (*control == 0x30B1BCBA) { body(); __atomic_store_n(control, 0x4F4E4345, __ATOMIC_RELEASE); }
    pthread_mutex_unlock(&running);
    return 0;
}
int apple_pthread_key_create(uint64_t *key, void (*destroy)(void *)) {
    pthread_key_t made = 0;
    int error = pthread_key_create(&made, destroy);
    *key = made;
    return to_apple(error);
}
int apple_pthread_setname_np(const char *name) {
    char start[16] = "";
    strncpy(start, name, 15);
    return to_apple(pthread_setname_np(pthread_self(), start));
}
int apple_pthread_threadid_np(pthread_t thread, uint64_t *number) {
    *number = !thread || pthread_equal(thread, pthread_self()) ? (uint64_t)gettid() : (uint64_t)thread;
    return 0;
}
int apple_pthread_main_np(void) { return getpid() == gettid(); }
void *apple_pthread_get_stackaddr_np(pthread_t thread) {
    pthread_attr_t attributes; void *start = 0; size_t size = 0;
    if (!pthread_getattr_np(thread, &attributes)) { pthread_attr_getstack(&attributes, &start, &size); pthread_attr_destroy(&attributes); }
    return (char *)start + size;
}
size_t apple_pthread_get_stacksize_np(pthread_t thread) {
    pthread_attr_t attributes; void *start; size_t size = 0;
    if (!pthread_getattr_np(thread, &attributes)) { pthread_attr_getstack(&attributes, &start, &size); pthread_attr_destroy(&attributes); }
    return size;
}

// 0 free, 1 taken, 2 taken and somebody waits
void apple_os_unfair_lock_lock(uint32_t *lock) {
    uint32_t seen = 0;
    if (__atomic_compare_exchange_n(lock, &seen, 1, 0, __ATOMIC_ACQUIRE, __ATOMIC_RELAXED)) return;
    while (__atomic_exchange_n(lock, 2, __ATOMIC_ACQUIRE)) syscall(SYS_futex, lock, FUTEX_WAIT_PRIVATE, 2, 0, 0, 0);
}
_Bool apple_os_unfair_lock_trylock(uint32_t *lock) {
    uint32_t seen = 0;
    return __atomic_compare_exchange_n(lock, &seen, 1, 0, __ATOMIC_ACQUIRE, __ATOMIC_RELAXED);
}
void apple_os_unfair_lock_unlock(uint32_t *lock) {
    if (__atomic_exchange_n(lock, 0, __ATOMIC_RELEASE) == 2) syscall(SYS_futex, lock, FUTEX_WAKE_PRIVATE, 1, 0, 0, 0);
}

// MARK: Thread variables

// What simbuild makes of Apple's record: the size, the alignment (its power of two) and a number that is given out here.
struct variable { void *function; uint32_t size; uint8_t alignment; uint8_t unused; uint16_t number; const void *first; };
static __thread void **values;
static __thread uint32_t value_count;
static pthread_key_t values_key;
static pthread_once_t values_once = PTHREAD_ONCE_INIT;

static void free_values(void *list) {
    for (uint32_t i = 0; i < value_count; i++) free(((void **)list)[i]);
    free(list);
    values = 0;
    value_count = 0;
}
static void make_values_key(void) { pthread_key_create(&values_key, free_values); }

__attribute__((used, visibility("hidden"))) void *apple_support_variable(struct variable *variable) {
    static uint16_t last;
    static pthread_mutex_t numbering = PTHREAD_MUTEX_INITIALIZER;
    uint32_t number = __atomic_load_n(&variable->number, __ATOMIC_ACQUIRE);
    if (number && number <= value_count && values[number - 1]) return values[number - 1];
    int error = errno;
    if (!number) {
        pthread_mutex_lock(&numbering);
        if (!variable->number) {
            if (last == UINT16_MAX) abort();
            __atomic_store_n(&variable->number, ++last, __ATOMIC_RELEASE);
        }
        number = variable->number;
        pthread_mutex_unlock(&numbering);
    }
    if (number > value_count) {
        uint32_t count = number + 15;
        void **longer = realloc(values, count * sizeof *values);
        if (!longer) abort();
        memset(longer + value_count, 0, (count - value_count) * sizeof *values);
        values = longer;
        value_count = count;
        pthread_once(&values_once, make_values_key);
        pthread_setspecific(values_key, values);
    }
    size_t alignment = (size_t)1 << variable->alignment;
    void *value = 0;
    if (posix_memalign(&value, alignment < 16 ? 16 : alignment, variable->size ?: 1)) abort();
    memcpy(value, variable->first, variable->size);
    values[number - 1] = value;
    errno = error;
    return value;
}

// Called with the record in rdi, and must leave everything but rax as it was.
__asm__(".text\n.globl apple__tlv_bootstrap\n.type apple__tlv_bootstrap,@function\napple__tlv_bootstrap:\n.cfi_startproc\n"
        "push %rbp\n.cfi_def_cfa_offset 16\n.cfi_offset %rbp,-16\nmov %rsp,%rbp\n.cfi_def_cfa_register %rbp\n"
        "push %rdi\npush %rsi\npush %rdx\npush %rcx\npush %r8\npush %r9\npush %r10\npush %r11\nsub $256,%rsp\nand $-16,%rsp\n"
        "movups %xmm0,(%rsp)\nmovups %xmm1,16(%rsp)\nmovups %xmm2,32(%rsp)\nmovups %xmm3,48(%rsp)\n"
        "movups %xmm4,64(%rsp)\nmovups %xmm5,80(%rsp)\nmovups %xmm6,96(%rsp)\nmovups %xmm7,112(%rsp)\n"
        "movups %xmm8,128(%rsp)\nmovups %xmm9,144(%rsp)\nmovups %xmm10,160(%rsp)\nmovups %xmm11,176(%rsp)\n"
        "movups %xmm12,192(%rsp)\nmovups %xmm13,208(%rsp)\nmovups %xmm14,224(%rsp)\nmovups %xmm15,240(%rsp)\n"
        "call apple_support_variable\n"
        "movups (%rsp),%xmm0\nmovups 16(%rsp),%xmm1\nmovups 32(%rsp),%xmm2\nmovups 48(%rsp),%xmm3\n"
        "movups 64(%rsp),%xmm4\nmovups 80(%rsp),%xmm5\nmovups 96(%rsp),%xmm6\nmovups 112(%rsp),%xmm7\n"
        "movups 128(%rsp),%xmm8\nmovups 144(%rsp),%xmm9\nmovups 160(%rsp),%xmm10\nmovups 176(%rsp),%xmm11\n"
        "movups 192(%rsp),%xmm12\nmovups 208(%rsp),%xmm13\nmovups 224(%rsp),%xmm14\nmovups 240(%rsp),%xmm15\n"
        "lea -64(%rbp),%rsp\npop %r11\npop %r10\npop %r9\npop %r8\npop %rcx\npop %rdx\npop %rsi\npop %rdi\npop %rbp\n"
        ".cfi_def_cfa %rsp,8\nret\n.cfi_endproc\n.size apple__tlv_bootstrap,.-apple__tlv_bootstrap\n");

extern int __cxa_thread_atexit_impl(void (*)(void *), void *, void *);
extern void *__dso_handle __attribute__((visibility("hidden")));
void apple__tlv_atexit(void (*destroy)(void *), void *object) { __cxa_thread_atexit_impl(destroy, object, &__dso_handle); }

// MARK: Time

uint64_t apple_mach_absolute_time(void) {
    struct timespec now;
    clock_gettime(CLOCK_MONOTONIC, &now);
    return (uint64_t)now.tv_sec * 1000000000 + (uint64_t)now.tv_nsec;
}
uint64_t apple_mach_continuous_time(void) { return apple_mach_absolute_time(); }
uint64_t apple_mach_approximate_time(void) { return apple_mach_absolute_time(); }
int apple_mach_timebase_info(uint32_t *info) { info[0] = info[1] = 1; return 0; }
int apple_mach_wait_until(uint64_t until) {
    struct timespec time = {(time_t)(until / 1000000000), (long)(until % 1000000000)};
    while (clock_nanosleep(CLOCK_MONOTONIC, TIMER_ABSTIME, &time, 0) == EINTR) {}
    return 0;
}
static clockid_t linux_clock(int clock) {
    switch (clock) {
        case 0: return CLOCK_REALTIME;
        case 4: case 5: case 6: case 8: case 9: return CLOCK_MONOTONIC;
        case 12: return CLOCK_PROCESS_CPUTIME_ID;
        case 16: return CLOCK_THREAD_CPUTIME_ID;
        default: return -1;
    }
}
int apple_clock_gettime(int clock, struct timespec *time) { return clock_gettime(linux_clock(clock), time); }
int apple_clock_getres(int clock, struct timespec *time) { return clock_getres(linux_clock(clock), time); }
uint64_t apple_clock_gettime_nsec_np(int clock) {
    struct timespec time = {0, 0};
    clock_gettime(linux_clock(clock), &time);
    return (uint64_t)time.tv_sec * 1000000000 + (uint64_t)time.tv_nsec;
}

// MARK: Files

static const int open_flags[][2] = {
    {0x4, O_NONBLOCK}, {0x8, O_APPEND}, {0x80, O_SYNC}, {0x100, O_NOFOLLOW}, {0x200, O_CREAT}, {0x400, O_TRUNC}, {0x800, O_EXCL},
    {0x20000, O_NOCTTY}, {0x100000, O_DIRECTORY}, {0x1000000, O_CLOEXEC},
};
static int linux_flags(int flags) {
    int result = flags & 3;
    for (size_t i = 0; i < sizeof open_flags / sizeof *open_flags; i++) if (flags & open_flags[i][0]) result |= open_flags[i][1];
    return result;
}
static int linux_folder(int folder) { return folder == -2 ? AT_FDCWD : folder; }
static int linux_at(int flags) { return (flags & 0x20 ? AT_SYMLINK_NOFOLLOW : 0) | (flags & 0x40 ? AT_SYMLINK_FOLLOW : 0); }

int apple_open(const char *path, int flags, ...) {
    va_list list; va_start(list, flags);
    int mode = flags & 0x200 ? va_arg(list, int) : 0;
    va_end(list);
    return open(path, linux_flags(flags), mode);
}
int apple_openat(int folder, const char *path, int flags, ...) {
    va_list list; va_start(list, flags);
    int mode = flags & 0x200 ? va_arg(list, int) : 0;
    va_end(list);
    return openat(linux_folder(folder), path, linux_flags(flags), mode);
}
int apple_unlinkat(int folder, const char *path, int flags) { return unlinkat(linux_folder(folder), path, flags & 0x80 ? AT_REMOVEDIR : 0); }
int apple_linkat(int from, const char *path, int to, const char *other, int flags) {
    return linkat(linux_folder(from), path, linux_folder(to), other, linux_at(flags));
}
#include "sockets.c"

int apple_fcntl(int file, int command, ...) {
    va_list list; va_start(list, command);
    long argument = va_arg(list, long);
    va_end(list);
    int flags;
    switch (command) {
        case 1: case 2: return fcntl(file, command, (int)argument);
        case 3:
            if ((flags = fcntl(file, F_GETFL)) < 0) return flags;
            command = flags & 3;
            for (size_t i = 0; i < sizeof open_flags / sizeof *open_flags; i++)
                if ((flags & open_flags[i][1]) == open_flags[i][1]) command |= open_flags[i][0];
            return command;
        case 4: return fcntl(file, F_SETFL, linux_flags((int)argument));
        case 51: case 85: return fsync(file);
        case 0: return same_queue(file, fcntl(file, F_DUPFD, (int)argument));
        case 67: return same_queue(file, fcntl(file, F_DUPFD_CLOEXEC, (int)argument));
        case 50: {
            char name[32];
            snprintf(name, sizeof name, "/proc/self/fd/%d", file);
            ssize_t size = readlink(name, (char *)argument, 1023);
            if (size < 0) return -1;
            ((char *)argument)[size] = 0;
            return 0;
        }
        case 48: case 76: return 0;                 // advice about caches
        default: errno = EINVAL; return -1;
    }
}

struct apple_stat {
    int32_t device; uint16_t mode, links; uint64_t number; uint32_t user, group; int32_t kind, unused;
    struct timespec used, changed, status, made;
    int64_t size, blocks; int32_t block; uint32_t flags, generation; int32_t spare; int64_t spares[2];
};
_Static_assert(sizeof(struct apple_stat) == 144, "the size of Apple's struct stat");
static int fill(int result, const struct stat *from, struct apple_stat *to) {
    if (result) return result;
    memset(to, 0, sizeof *to);
    to->device = (int32_t)from->st_dev; to->mode = (uint16_t)from->st_mode; to->links = (uint16_t)from->st_nlink; to->number = from->st_ino;
    to->user = from->st_uid; to->group = from->st_gid; to->kind = (int32_t)from->st_rdev;
    to->used = from->st_atim; to->changed = from->st_mtim; to->status = from->st_ctim; to->made = from->st_ctim;
    to->size = from->st_size; to->blocks = from->st_blocks; to->block = (int32_t)from->st_blksize;
    return 0;
}
int apple_stat(const char *path, struct apple_stat *to) { struct stat s; return fill(stat(path, &s), &s, to); }
int apple_lstat(const char *path, struct apple_stat *to) { struct stat s; return fill(lstat(path, &s), &s, to); }
int apple_fstat(int file, struct apple_stat *to) { struct stat s; return fill(fstat(file, &s), &s, to); }
int apple_fstatat(int folder, const char *path, struct apple_stat *to, int flags) {
    struct stat s;
    return fill(fstatat(linux_folder(folder), path, &s, linux_at(flags)), &s, to);
}

struct apple_dirent { uint64_t number, offset; uint16_t length, name_length; uint8_t type; char name[1024]; };
static struct apple_dirent *entry(const struct dirent *from, struct apple_dirent *to) {
    size_t length = strlen(from->d_name);
    to->number = from->d_ino; to->offset = (uint64_t)from->d_off; to->type = from->d_type;
    to->name_length = (uint16_t)length;
    to->length = (uint16_t)((21 + length + 1 + 7) & ~7ul);
    memcpy(to->name, from->d_name, length + 1);
    return to;
}
struct apple_dirent *apple_readdir(DIR *folder) {
    static __thread struct apple_dirent result;
    struct dirent *next = readdir(folder);
    return next ? entry(next, &result) : 0;
}
int apple_readdir_r(DIR *folder, struct apple_dirent *to, struct apple_dirent **result) {
    errno = 0;
    struct dirent *next = readdir(folder);
    *result = next ? entry(next, to) : 0;
    return next ? 0 : to_apple(errno);
}

FILE *apple___stdinp, *apple___stdoutp, *apple___stderrp;
__attribute__((constructor(101))) static void open_streams(void) { apple___stdinp = stdin; apple___stdoutp = stdout; apple___stderrp = stderr; }

// MARK: Memory

uintptr_t apple___stack_chk_guard = 0x5bd1e995a7f3c600;

void *apple_mmap(void *address, size_t size, int protection, int flags, int file, off_t offset) {
    int anonymous = flags & 0x1000;
    int result = (flags & 0x13) | (anonymous ? MAP_ANONYMOUS : 0) | (flags & 0x40 ? MAP_NORESERVE : 0);
    return mmap(address, size, protection, result, anonymous ? -1 : file, offset);
}
size_t apple_malloc_size(void *memory) { return malloc_usable_size(memory); }
size_t apple_malloc_good_size(size_t size) { return (size + 15) & ~(size_t)15; }
void *apple_malloc_default_zone(void) { static char zone; return &zone; }
void *apple_malloc_zone_malloc(void *zone, size_t size) { return malloc(size); }
void *apple_malloc_zone_calloc(void *zone, size_t count, size_t size) { return calloc(count, size); }
void *apple_malloc_zone_realloc(void *zone, void *memory, size_t size) { return realloc(memory, size); }
void *apple_malloc_zone_memalign(void *zone, size_t alignment, size_t size) { void *m = 0; return posix_memalign(&m, alignment, size) ? 0 : m; }
void apple_malloc_zone_free(void *zone, void *memory) { free(memory); }
static void pattern(char *to, const void *from, size_t size, size_t step) {
    for (size_t i = 0; i < size; i += step) memcpy(to + i, from, size - i < step ? size - i : step);
}
void apple_memset_pattern4(void *to, const void *from, size_t size) { pattern(to, from, size, 4); }
void apple_memset_pattern8(void *to, const void *from, size_t size) { pattern(to, from, size, 8); }
void apple_memset_pattern16(void *to, const void *from, size_t size) { pattern(to, from, size, 16); }
int apple_memset_s(void *to, size_t limit, int value, size_t size) {
    memset(to, value, size < limit ? size : limit);
    __asm__("" ::"r"(to) : "memory");               // so that the compiler keeps it
    return size > limit ? EOVERFLOW : 0;
}

// MARK: The machine and the process

int apple_CCRandomGenerateBytes(void *to, size_t size) {
    for (size_t done = 0; done < size;) {
        ssize_t got = getrandom((char *)to + done, size - done, 0);
        if (got > 0) done += (size_t)got;
        else if (errno != EINTR) return -4305;
    }
    return 0;
}
int apple_SecRandomCopyBytes(const void *source, size_t size, void *to) { return apple_CCRandomGenerateBytes(to, size) ? -1 : 0; }
void apple_arc4random_buf(void *to, size_t size) { if (apple_CCRandomGenerateBytes(to, size)) abort(); }
uint32_t apple_arc4random(void) { uint32_t value; apple_arc4random_buf(&value, 4); return value; }
uint32_t apple_arc4random_uniform(uint32_t bound) {
    if (bound < 2) return 0;
    uint32_t value, least = -bound % bound;
    do value = apple_arc4random(); while (value < least);
    return value % bound;
}

long apple_sysconf(int name) {
    switch (name) {
        case 1: return sysconf(_SC_ARG_MAX);
        case 3: return sysconf(_SC_CLK_TCK);
        case 5: return sysconf(_SC_OPEN_MAX);
        case 29: return sysconf(_SC_PAGESIZE);
        case 57: return sysconf(_SC_NPROCESSORS_CONF);
        case 58: return sysconf(_SC_NPROCESSORS_ONLN);
        case 70: return sysconf(_SC_GETGR_R_SIZE_MAX);
        case 71: return sysconf(_SC_GETPW_R_SIZE_MAX);
        case 72: return sysconf(_SC_HOST_NAME_MAX);
        case 200: return sysconf(_SC_PHYS_PAGES);
        default: errno = EINVAL; return -1;
    }
}
int apple_sysctlbyname(const char *name, void *to, size_t *size, const void *from, size_t from_size) {
    uint64_t value;
    if (!strcmp(name, "hw.memsize")) value = (uint64_t)sysconf(_SC_PHYS_PAGES) * (uint64_t)sysconf(_SC_PAGESIZE);
    else if (!strcmp(name, "hw.pagesize")) value = (uint64_t)sysconf(_SC_PAGESIZE);
    else if (!strcmp(name, "hw.ncpu") || !strcmp(name, "hw.activecpu") || !strcmp(name, "hw.logicalcpu") || !strcmp(name, "hw.physicalcpu"))
        value = (uint64_t)sysconf(_SC_NPROCESSORS_ONLN);
    else { errno = ENOENT; return -1; }
    size_t length = !strcmp(name, "hw.memsize") || !strcmp(name, "hw.pagesize") ? 8 : 4;
    if (to && size) { if (*size < length) { errno = ENOMEM; return -1; } memcpy(to, &value, length); }
    if (size) *size = length;
    return 0;
}
// By number, for the same few values. 6 stands for the hardware.
int apple_sysctl(const int *name, unsigned count, void *to, size_t *size, const void *from, size_t from_size) {
    const char *known = count != 2 || name[0] != 6 ? 0 : name[1] == 24 ? "hw.memsize" : name[1] == 3 || name[1] == 25 ? "hw.ncpu" : 0;
    if (!known) { errno = ENOENT; return -1; }
    return apple_sysctlbyname(known, to, size, from, from_size);
}
// How the whole machine uses its memory: no answer, as in an app that may not ask.
unsigned apple_mach_host_self(void) { return 1; }
int apple_host_statistics64(unsigned host, int kind, int *to, unsigned *count) { return 5; }
int apple_host_statistics(unsigned host, int kind, int *to, unsigned *count) { return 5; }

size_t apple_confstr(int name, char *to, size_t size) {
    if (name < 65536 || name > 65538) { errno = EINVAL; return 0; }     // the folders for temporary files
    const char *folder = getenv("TMPDIR");
    if (!folder || !*folder) folder = "/tmp/";
    if (to && size) snprintf(to, size, "%s", folder);
    return strlen(folder) + 1;
}

static int argument_count;
static char **arguments;
__attribute__((constructor(101))) static void keep_arguments(int count, char **values) { argument_count = count; arguments = values; }
int *apple__NSGetArgc(void) { return &argument_count; }
char ***apple__NSGetArgv(void) { return &arguments; }
char ***apple__NSGetEnviron(void) { return &environ; }
int apple__NSGetExecutablePath(char *to, uint32_t *size) {
    char path[4096];
    ssize_t length = readlink("/proc/self/exe", path, sizeof path - 1);
    if (length < 0) return -1;
    path[length] = 0;
    if ((size_t)length + 1 > *size) { *size = (uint32_t)length + 1; return -1; }
    memcpy(to, path, (size_t)length + 1);
    return 0;
}

// Which libraries are loaded is only asked for to print stack traces.
uint32_t apple__dyld_image_count(void) { return 0; }
const void *apple__dyld_get_image_header(uint32_t index) { return 0; }
const char *apple__dyld_get_image_name(uint32_t index) { return 0; }
intptr_t apple__dyld_get_image_vmaddr_slide(uint32_t index) { return 0; }

void *apple_dlopen(const char *path, int mode) { return dlopen(path, (mode & 3) | (mode & 8 ? RTLD_GLOBAL : 0) | (mode & 0x10 ? RTLD_NOLOAD : 0)); }
// Libraries look here for functions that only newer systems have. Linux's of the same name could work differently, so there are none.
void *apple_dlsym(void *library, const char *name) { return (intptr_t)library < 0 && (intptr_t)library >= -5 ? 0 : dlsym(library, name); }

static int linux_signal(int number) {
    switch (number) {
        case 10: return SIGBUS; case 12: return SIGSYS; case 16: return SIGURG; case 17: return SIGSTOP; case 18: return SIGTSTP;
        case 19: return SIGCONT; case 20: return SIGCHLD; case 23: return SIGIO; case 30: return SIGUSR1; case 31: return SIGUSR2;
        case 7: case 29: return 0;
        default: return number;
    }
}
void (*apple_signal(int number, void (*handler)(int)))(int) { return signal(linux_signal(number), handler); }

struct apple_action { void (*handler)(int, void *, void *); uint32_t mask; int flags; };
struct apple_signal_info { int number, error, code, process; uint32_t user; int status; void *address; uint64_t rest[9]; };
static struct apple_action actions[65];
static int apple_number(int number) { for (int i = 1; i < 32; i++) if (linux_signal(i) == number) return i; return number; }
static void on_signal(int number, siginfo_t *info, void *context) {
    struct apple_signal_info i = {apple_number(number), to_apple(info->si_errno), info->si_code};
    if (number == SIGSEGV || number == SIGBUS || number == SIGILL || number == SIGFPE) i.address = info->si_addr;
    else { i.process = info->si_pid; i.user = info->si_uid; if (number == SIGCHLD) i.status = info->si_status; }
    void (*handler)(int, void *, void *) = actions[number].handler;
    if ((intptr_t)handler > 1) handler(i.number, &i, 0);        // without the registers, which Linux keeps in another form
}
int apple_sigaction(int number, const struct apple_action *to, struct apple_action *old) {
    struct sigaction action = {0}, before;
    number = linux_signal(number);
    if (number <= 0 || number > 64) { errno = EINVAL; return -1; }
    struct apple_action last = actions[number];
    if (to) {
        actions[number] = *to;
        if ((intptr_t)to->handler <= 1) action.sa_handler = (intptr_t)to->handler ? SIG_IGN : SIG_DFL; else action.sa_sigaction = on_signal;
        sigemptyset(&action.sa_mask);
        for (int i = 1; i < 32; i++) if (to->mask & 1u << (i - 1) && linux_signal(i)) sigaddset(&action.sa_mask, linux_signal(i));
        int f = to->flags;
        action.sa_flags = SA_SIGINFO | (f & 1 ? SA_ONSTACK : 0) | (f & 2 ? SA_RESTART : 0) | (f & 4 ? SA_RESETHAND : 0) | (f & 8 ? SA_NOCLDSTOP : 0)
            | (f & 0x10 ? SA_NODEFER : 0) | (f & 0x20 ? SA_NOCLDWAIT : 0);
    }
    if (sigaction(number, to ? &action : 0, &before)) { actions[number] = last; return -1; }
    if (old) {
        if (before.sa_sigaction == on_signal) *old = last;
        else *old = (struct apple_action){before.sa_handler == SIG_IGN ? (void (*)(int, void *, void *))1 : 0};   // one of Linux's own can't be called from there
    }
    return 0;
}
int apple_kill(pid_t process, int number) { return kill(process, linux_signal(number)); }
int apple_raise(int number) { return raise(linux_signal(number)); }

// MARK: Numbers

double apple___exp10(double x) { return exp10(x); }
float apple___exp10f(float x) { return exp10f(x); }
struct two_doubles { double sine, cosine; };
struct two_floats { float sine, cosine; };
struct two_doubles apple___sincos_stret(double x) { struct two_doubles r; sincos(x, &r.sine, &r.cosine); return r; }
struct two_floats apple___sincosf_stret(float x) { struct two_floats r; sincosf(x, &r.sine, &r.cosine); return r; }
struct two_doubles apple___sincospi_stret(double x) { struct two_doubles r; sincos(M_PI * remainder(x, 2), &r.sine, &r.cosine); return r; }
int apple___tolower(int c) { return c >= 'A' && c <= 'Z' ? c + 32 : c; }
int apple___toupper(int c) { return c >= 'a' && c <= 'z' ? c - 32 : c; }
