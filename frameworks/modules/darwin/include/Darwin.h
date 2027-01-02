// Functions of Apple's libSystem that glibc lacks. Everything is written from public documentation.
#pragma once
#include <errno.h>
#include <execinfo.h>
#include <pthread.h>
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <sys/time.h>
#include <sys/types.h>
#include <time.h>

#ifdef __cplusplus
extern "C" {
#endif

// MARK: Mach types and errors
typedef int kern_return_t;
typedef int errno_t;
typedef int integer_t;
typedef unsigned int natural_t;
typedef natural_t mach_port_t;
typedef mach_port_t task_t;
typedef mach_port_t task_name_t;
typedef mach_port_t thread_t;
typedef mach_port_t thread_act_t;
typedef mach_port_t host_t;
typedef natural_t mach_msg_type_number_t;
typedef natural_t task_flavor_t;
typedef integer_t *task_info_t;
typedef int host_flavor_t;
typedef integer_t *host_info64_t;
typedef uintptr_t vm_size_t;
typedef uintptr_t vm_offset_t;
typedef uintptr_t vm_address_t;
typedef uint64_t mach_vm_size_t;
typedef uint64_t mach_vm_address_t;
typedef int policy_t;
typedef struct time_value { integer_t seconds; integer_t microseconds; } time_value_t;

#define KERN_SUCCESS 0
#define KERN_INVALID_ADDRESS 1
#define KERN_NO_SPACE 3
#define KERN_INVALID_ARGUMENT 4
#define KERN_FAILURE 5
#define KERN_NOT_SUPPORTED 46
#define MACH_PORT_NULL 0
char *mach_error_string(kern_return_t error);

#if __has_attribute(swift_attr)
__attribute__((swift_attr("nonisolated(unsafe)")))
#endif
extern mach_port_t mach_task_self_;
mach_port_t mach_task_self(void);
mach_port_t mach_host_self(void);
mach_port_t mach_thread_self(void);
kern_return_t mach_port_deallocate(task_t task, mach_port_t name);

// MARK: Time. One tick is one nanosecond, as in Apple's simulator on an Intel Mac.
struct mach_timebase_info { uint32_t numer; uint32_t denom; };
typedef struct mach_timebase_info mach_timebase_info_data_t;
typedef struct mach_timebase_info *mach_timebase_info_t;
kern_return_t mach_timebase_info(mach_timebase_info_t info);
uint64_t mach_absolute_time(void);
uint64_t mach_approximate_time(void);
uint64_t mach_continuous_time(void);
uint64_t mach_continuous_approximate_time(void);
kern_return_t mach_wait_until(uint64_t deadline);
#define CLOCK_UPTIME_RAW 1          // CLOCK_MONOTONIC of Linux, which also stops while the machine sleeps
#define CLOCK_UPTIME_RAW_APPROX 6   // CLOCK_MONOTONIC_COARSE
#define CLOCK_MONOTONIC_RAW_APPROX 4
uint64_t clock_gettime_nsec_np(clockid_t clock);

// MARK: Memory
extern vm_size_t vm_page_size;
extern vm_size_t vm_kernel_page_size;
kern_return_t host_page_size(host_t host, vm_size_t *size);
#define VM_REGION_BASIC_INFO_64 9
typedef int vm_prot_t;
typedef int vm_region_flavor_t;
typedef integer_t *vm_region_info_t;
#pragma pack(push, 4)
struct vm_region_basic_info_64 {
  vm_prot_t protection, max_protection;
  natural_t inheritance;
  unsigned int shared, reserved;
  uint64_t offset;
  int behavior;
  unsigned short user_wired_count;
};
#pragma pack(pop)
typedef struct vm_region_basic_info_64 vm_region_basic_info_data_64_t;
#define VM_REGION_BASIC_INFO_COUNT_64 ((mach_msg_type_number_t)(sizeof(vm_region_basic_info_data_64_t) / sizeof(int)))
// The memory at the address or the next one after it. Only this kind, and only for this process.
kern_return_t vm_region_64(task_t task, vm_address_t *address, vm_size_t *size, vm_region_flavor_t flavor, vm_region_info_t info, mach_msg_type_number_t *count, mach_port_t *object);
// Whole pages, as from Apple's kernel. Only for this process.
#define VM_FLAGS_FIXED 0
#define VM_FLAGS_ANYWHERE 1
kern_return_t vm_allocate(task_t task, vm_address_t *address, vm_size_t size, int flags);
kern_return_t vm_deallocate(task_t task, vm_address_t address, vm_size_t size);
size_t malloc_size(const void *pointer);
int memset_s(void *target, size_t target_size, int value, size_t count);
/// 0 if both are the same. Takes as long whatever they hold.
int timingsafe_bcmp(const void *one, const void *other, size_t count);
/// There is one zone, which is all of malloc's memory.
typedef struct _malloc_zone_t malloc_zone_t;
typedef struct malloc_statistics_t { unsigned blocks_in_use; size_t size_in_use, max_size_in_use, size_allocated; } malloc_statistics_t;
malloc_zone_t *malloc_default_zone(void);
/// The number of blocks isn't known and stays 0.
void malloc_zone_statistics(malloc_zone_t *zone, malloc_statistics_t *statistics);

#define TASK_THREAD_TIMES_INFO 3   // here with the time of threads that have ended
#define TASK_BASIC_INFO_64 5
#define MACH_TASK_BASIC_INFO 20
#define TASK_VM_INFO 22
#pragma pack(push, 4)
struct task_basic_info_64 {
  integer_t suspend_count;
  mach_vm_size_t virtual_size, resident_size;
  time_value_t user_time, system_time;
  policy_t policy;
};
struct task_thread_times_info {
  time_value_t user_time, system_time;
};
struct mach_task_basic_info {
  mach_vm_size_t virtual_size, resident_size, resident_size_max;
  time_value_t user_time, system_time;
  policy_t policy;
  integer_t suspend_count;
};
struct task_vm_info {
  mach_vm_size_t virtual_size;
  integer_t region_count, page_size;
  mach_vm_size_t resident_size, resident_size_peak;
  mach_vm_size_t device, device_peak;
  mach_vm_size_t internal, internal_peak;
  mach_vm_size_t external, external_peak;
  mach_vm_size_t reusable, reusable_peak;
  mach_vm_size_t purgeable_volatile_pmap, purgeable_volatile_resident, purgeable_volatile_virtual;
  mach_vm_size_t compressed, compressed_peak, compressed_lifetime;
  mach_vm_size_t phys_footprint;
  mach_vm_address_t min_address, max_address;
  int64_t ledger_phys_footprint_peak;
  uint64_t limit_bytes_remaining;
};
#pragma pack(pop)
typedef struct task_basic_info_64 task_basic_info_64_data_t;
typedef struct mach_task_basic_info mach_task_basic_info_data_t;
typedef struct task_thread_times_info task_thread_times_info_data_t;
typedef struct task_vm_info task_vm_info_data_t;
#define TASK_BASIC_INFO_64_COUNT ((mach_msg_type_number_t)(sizeof(task_basic_info_64_data_t) / sizeof(natural_t)))
#define MACH_TASK_BASIC_INFO_COUNT ((mach_msg_type_number_t)(sizeof(mach_task_basic_info_data_t) / sizeof(natural_t)))
#define TASK_THREAD_TIMES_INFO_COUNT ((mach_msg_type_number_t)(sizeof(task_thread_times_info_data_t) / sizeof(natural_t)))
#define TASK_VM_INFO_COUNT ((mach_msg_type_number_t)(sizeof(task_vm_info_data_t) / sizeof(natural_t)))
// Only the four kinds above, and only for this process.
kern_return_t task_info(task_name_t task, task_flavor_t flavor, task_info_t info, mach_msg_type_number_t *count);

#define HOST_VM_INFO64 4
struct vm_statistics64 {
  natural_t free_count, active_count, inactive_count, wire_count;
  uint64_t zero_fill_count, reactivations, pageins, pageouts, faults, cow_faults, lookups, hits, purges;
  natural_t purgeable_count, speculative_count;
  uint64_t decompressions, compressions, swapins, swapouts;
  natural_t compressor_page_count, throttled_count, external_page_count, internal_page_count;
  uint64_t total_uncompressed_pages_in_compressor;
} __attribute__((aligned(8)));
typedef struct vm_statistics64 vm_statistics64_data_t;
#define HOST_VM_INFO64_COUNT ((mach_msg_type_number_t)(sizeof(vm_statistics64_data_t) / sizeof(integer_t)))
// What the threads of this process are doing. The list is the caller's, who gives it back with vm_deallocate.
typedef thread_act_t *thread_act_array_t;
typedef thread_act_array_t thread_array_t;
typedef natural_t thread_flavor_t;
typedef integer_t *thread_info_t;
typedef int policy_t;
kern_return_t task_threads(task_t task, thread_act_array_t *threads, mach_msg_type_number_t *count);
#define THREAD_BASIC_INFO 3
struct thread_basic_info {
  time_value_t user_time, system_time;
  integer_t cpu_usage;  // of TH_USAGE_SCALE, since the last time that someone asked
  policy_t policy;
  integer_t run_state, flags, suspend_count, sleep_time;
};
typedef struct thread_basic_info thread_basic_info_data_t;
typedef struct thread_basic_info *thread_basic_info_t;
#define THREAD_BASIC_INFO_COUNT ((mach_msg_type_number_t)(sizeof(thread_basic_info_data_t) / sizeof(natural_t)))
#define THREAD_INFO_MAX 32
#define TH_USAGE_SCALE 1000
#define TH_STATE_RUNNING 1
#define TH_STATE_STOPPED 2
#define TH_STATE_WAITING 3
#define TH_STATE_UNINTERRUPTIBLE 4
#define TH_STATE_HALTED 5
#define TH_FLAGS_SWAPPED 1
#define TH_FLAGS_IDLE 2
kern_return_t thread_info(thread_act_t thread, thread_flavor_t flavor, thread_info_t info, mach_msg_type_number_t *count);

// Only HOST_VM_INFO64, and of its fields only the page counts.
kern_return_t host_statistics64(host_t host, host_flavor_t flavor, host_info64_t info, mach_msg_type_number_t *count);
// The older form, with 32 bits for everything.
#define HOST_VM_INFO 2
typedef integer_t *host_info_t;
struct vm_statistics {
  natural_t free_count, active_count, inactive_count, wire_count, zero_fill_count, reactivations, pageins, pageouts, faults, cow_faults, lookups, hits,
    purgeable_count, purges, speculative_count;
};
typedef struct vm_statistics vm_statistics_data_t;
#define HOST_VM_INFO_COUNT ((mach_msg_type_number_t)(sizeof(vm_statistics_data_t) / sizeof(integer_t)))
#define HOST_CPU_LOAD_INFO 3
#define CPU_STATE_USER 0
#define CPU_STATE_SYSTEM 1
#define CPU_STATE_IDLE 2
#define CPU_STATE_NICE 3
#define CPU_STATE_MAX 4
/// Hundredths of a second since the start, as /proc/stat counts them
struct host_cpu_load_info { natural_t cpu_ticks[CPU_STATE_MAX]; };
typedef struct host_cpu_load_info host_cpu_load_info_data_t;
typedef struct host_cpu_load_info *host_cpu_load_info_t;
#define HOST_CPU_LOAD_INFO_COUNT ((mach_msg_type_number_t)(sizeof(host_cpu_load_info_data_t) / sizeof(integer_t)))
// HOST_VM_INFO and HOST_CPU_LOAD_INFO
kern_return_t host_statistics(host_t host, host_flavor_t flavor, host_info_t info, mach_msg_type_number_t *count);

typedef int processor_flavor_t;
typedef integer_t *processor_info_array_t;
#define PROCESSOR_CPU_LOAD_INFO 2
struct processor_cpu_load_info { unsigned int cpu_ticks[CPU_STATE_MAX]; };
typedef struct processor_cpu_load_info processor_cpu_load_info_data_t;
typedef struct processor_cpu_load_info *processor_cpu_load_info_t;
/// Only PROCESSOR_CPU_LOAD_INFO. The caller gives the list back with vm_deallocate.
kern_return_t host_processor_info(host_t host, processor_flavor_t flavor, natural_t *processors, processor_info_array_t *info, mach_msg_type_number_t *count);

// Memory in whole pages
typedef task_t vm_map_t;
#define VM_FLAGS_FIXED 0
#define VM_FLAGS_ANYWHERE 1
kern_return_t vm_allocate(vm_map_t task, vm_address_t *address, vm_size_t size, int flags);
kern_return_t vm_deallocate(vm_map_t task, vm_address_t address, vm_size_t size);

// Threads. Their ports are Linux's numbers.
typedef task_t task_inspect_t;
typedef thread_act_t *thread_act_array_t;
typedef thread_act_t *thread_array_t;
typedef thread_act_t thread_inspect_t;
typedef natural_t thread_flavor_t;
typedef integer_t *thread_info_t;
typedef integer_t policy_t;
#define THREAD_INFO_MAX 32
#define THREAD_BASIC_INFO 3
#define TH_USAGE_SCALE 1000
#define TH_STATE_RUNNING 1
#define TH_STATE_STOPPED 2
#define TH_STATE_WAITING 3
#define TH_STATE_UNINTERRUPTIBLE 4
#define TH_STATE_HALTED 5
#define TH_FLAGS_SWAPPED 1
#define TH_FLAGS_IDLE 2
struct thread_basic_info {
  time_value_t user_time, system_time;
  integer_t cpu_usage;   // of TH_USAGE_SCALE, since the thread was last asked about
  policy_t policy;
  integer_t run_state, flags, suspend_count, sleep_time;
};
typedef struct thread_basic_info thread_basic_info_data_t;
typedef struct thread_basic_info *thread_basic_info_t;
#define THREAD_BASIC_INFO_COUNT ((mach_msg_type_number_t)(sizeof(thread_basic_info_data_t) / sizeof(natural_t)))
kern_return_t task_threads(task_inspect_t task, thread_act_array_t *threads, mach_msg_type_number_t *count);
kern_return_t thread_info(thread_inspect_t thread, thread_flavor_t flavor, thread_info_t info, mach_msg_type_number_t *count);

// MARK: sysctl
#define CTL_KERN 1
#define CTL_HW 6
#define KERN_OSTYPE 1
#define KERN_OSRELEASE 2
#define KERN_VERSION 4
#define KERN_ARGMAX 8
#define KERN_HOSTNAME 10
#define KERN_PROC 14
#define KERN_PROC_PID 1
#define KERN_BOOTTIME 21
#define KERN_OSVERSION 65
#define HW_MACHINE 1
#define HW_MODEL 2
#define HW_NCPU 3
#define HW_BYTEORDER 4
#define HW_PHYSMEM 5
#define HW_PAGESIZE 7
#define HW_MEMSIZE 24
#define HW_AVAILCPU 25
#define P_TRACED 0x00000800
#define p_starttime p_un.__p_starttime
// The fields that apps read: whether a debugger is attached, and when the process started.
struct extern_proc {
  union { struct timeval __p_starttime; } p_un;
  int p_flag;
  char p_stat;
  pid_t p_pid;
  char p_comm[17];
};
struct eproc { pid_t e_ppid; };
struct kinfo_proc { struct extern_proc kp_proc; struct eproc kp_eproc; };
int sysctl(int *name, unsigned int name_length, void *old, size_t *old_length, void *new_value, size_t new_length);
int sysctlbyname(const char *name, void *old, size_t *old_length, void *new_value, size_t new_length);

// MARK: Processes and threads
int _NSGetExecutablePath(char *buffer, uint32_t *size);
const char *getprogname(void);
int pthread_main_np(void);
pthread_t pthread_from_mach_thread_np(mach_port_t port);   // the calling thread, or none
mach_port_t pthread_mach_thread_np(pthread_t thread);   // 0 for any thread but the calling one
#ifndef SIM_THREADID  // the compiler for Objective-C has it with pthread_t, for C
#define SIM_THREADID
int pthread_threadid_np(const void *thread, uint64_t *identifier);
#endif

// MARK: Strings
char *strnstr(const char *text, const char *part, size_t length);

// MARK: Extended attributes. The Swift half gives these their Apple names, which glibc uses for other parameters.
// It also has XATTR_CREATE and XATTR_REPLACE: as macros here they would break glibc's <sys/xattr.h>, if that is read later.
#define XATTR_NOFOLLOW 1
#define XATTR_MAXNAMELEN 127
#define ENOATTR ENODATA
/// A stream over functions of the program's own. Reading and writing in one stream works, as on Apple's systems.
FILE *funopen(const void *cookie, int (*read)(void *, char *, int), int (*write)(void *, const char *, int), int64_t (*seek)(void *, int64_t, int), int (*close)(void *));
ssize_t sim_getxattr(const char *path, int file, const char *name, void *value, size_t size, uint32_t position, int options);
int sim_setxattr(const char *path, int file, const char *name, const void *value, size_t size, uint32_t position, int options);
int sim_removexattr(const char *path, int file, const char *name, int options);
ssize_t sim_listxattr(const char *path, int file, char *names, size_t size, int options);
int sim_setthreadname(const char *name);

// MARK: Atomics and byte order
typedef volatile int32_t *sim_atomic32;
typedef volatile int64_t *sim_atomic64;
static inline int32_t OSAtomicAdd32Barrier(int32_t amount, sim_atomic32 value) { return __atomic_add_fetch(value, amount, __ATOMIC_SEQ_CST); }
static inline int64_t OSAtomicAdd64Barrier(int64_t amount, sim_atomic64 value) { return __atomic_add_fetch(value, amount, __ATOMIC_SEQ_CST); }
static inline int32_t OSAtomicAdd32(int32_t amount, sim_atomic32 value) { return OSAtomicAdd32Barrier(amount, value); }
static inline int64_t OSAtomicAdd64(int64_t amount, sim_atomic64 value) { return OSAtomicAdd64Barrier(amount, value); }
static inline int32_t OSAtomicIncrement32(sim_atomic32 value) { return OSAtomicAdd32Barrier(1, value); }
static inline int32_t OSAtomicIncrement32Barrier(sim_atomic32 value) { return OSAtomicAdd32Barrier(1, value); }
static inline int32_t OSAtomicDecrement32(sim_atomic32 value) { return OSAtomicAdd32Barrier(-1, value); }
static inline int32_t OSAtomicDecrement32Barrier(sim_atomic32 value) { return OSAtomicAdd32Barrier(-1, value); }
static inline int64_t OSAtomicIncrement64(sim_atomic64 value) { return OSAtomicAdd64Barrier(1, value); }
static inline int64_t OSAtomicDecrement64(sim_atomic64 value) { return OSAtomicAdd64Barrier(-1, value); }
static inline bool OSAtomicCompareAndSwap32Barrier(int32_t old, int32_t new_value, sim_atomic32 value) {
  return __atomic_compare_exchange_n(value, &old, new_value, false, __ATOMIC_SEQ_CST, __ATOMIC_SEQ_CST);
}
static inline bool OSAtomicCompareAndSwap32(int32_t old, int32_t new_value, sim_atomic32 value) { return OSAtomicCompareAndSwap32Barrier(old, new_value, value); }
static inline bool OSAtomicCompareAndSwap64Barrier(int64_t old, int64_t new_value, sim_atomic64 value) {
  return __atomic_compare_exchange_n(value, &old, new_value, false, __ATOMIC_SEQ_CST, __ATOMIC_SEQ_CST);
}
static inline bool OSAtomicCompareAndSwap64(int64_t old, int64_t new_value, sim_atomic64 value) { return OSAtomicCompareAndSwap64Barrier(old, new_value, value); }
static inline void OSMemoryBarrier(void) { __atomic_thread_fence(__ATOMIC_SEQ_CST); }

// ---- <mach-o/dyld.h>. The images are the ones that were loaded when it was first asked.
uint32_t _dyld_image_count(void);
const char *_dyld_get_image_name(uint32_t index);
intptr_t _dyld_get_image_vmaddr_slide(uint32_t index);

// ---- <net/if_dl.h>, <net/if_types.h>, <net/if_var.h>. getifaddrs() has no entries of this family here, so code that looks for them finds none.
#define AF_LINK 18
#define IFT_OTHER 0x1
#define IFT_ETHER 0x6
#define IFT_LOOP 0x18
#define IFT_CELLULAR 0xff
struct sockaddr_dl { uint8_t sdl_len, sdl_family; uint16_t sdl_index; uint8_t sdl_type, sdl_nlen, sdl_alen, sdl_slen; char sdl_data[12]; };
struct if_data {
  uint8_t ifi_type, ifi_typelen, ifi_physical, ifi_addrlen, ifi_hdrlen, ifi_recvquota, ifi_xmitquota, ifi_unused1;
  uint32_t ifi_mtu, ifi_metric, ifi_baudrate, ifi_ipackets, ifi_ierrors, ifi_opackets, ifi_oerrors, ifi_collisions, ifi_ibytes, ifi_obytes;
  uint32_t ifi_imcasts, ifi_omcasts, ifi_iqdrops, ifi_noproto, ifi_recvtiming, ifi_xmittiming;
};

enum { OSUnknownByteOrder, OSLittleEndian, OSBigEndian };
static inline int32_t OSHostByteOrder(void) { return OSLittleEndian; }
#ifdef __cplusplus
}
#endif
