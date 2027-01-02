#define _GNU_SOURCE
#include <sys/xattr.h>
#include "darwin/include/Darwin.h"
#include <dirent.h>
#include <limits.h>
#include <malloc.h>
#include <math.h>
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <dirent.h>
#include <sys/mman.h>
#include <sys/resource.h>
#include <sys/utsname.h>
#include <unistd.h>

mach_port_t mach_task_self_ = 0x103;
enum { host_port = 0x203 };
vm_size_t vm_page_size = 4096, vm_kernel_page_size = 4096;
__attribute__((constructor)) static void set_up(void) { vm_page_size = vm_kernel_page_size = (vm_size_t)sysconf(_SC_PAGESIZE); }

mach_port_t mach_task_self(void) { return mach_task_self_; }
mach_port_t mach_host_self(void) { return host_port; }
mach_port_t mach_thread_self(void) { return (mach_port_t)gettid(); }
kern_return_t mach_port_deallocate(task_t task, mach_port_t name) { (void)task; (void)name; return KERN_SUCCESS; }

char *mach_error_string(kern_return_t error) {
  switch (error) {
    case KERN_SUCCESS: return "(os/kern) successful";
    case KERN_INVALID_ADDRESS: return "(os/kern) invalid address";
    case KERN_NO_SPACE: return "(os/kern) no space available";
    case KERN_INVALID_ARGUMENT: return "(os/kern) invalid argument";
    case KERN_FAILURE: return "(os/kern) failure";
    case KERN_NOT_SUPPORTED: return "(os/kern) not supported";
    default: return "unknown error code";
  }
}

// MARK: Time
uint64_t clock_gettime_nsec_np(clockid_t clock) {
  struct timespec now;
  if (clock_gettime(clock, &now)) return 0;
  return (uint64_t)now.tv_sec * 1000000000 + (uint64_t)now.tv_nsec;
}
kern_return_t mach_timebase_info(mach_timebase_info_t info) { info->numer = info->denom = 1; return KERN_SUCCESS; }
uint64_t mach_absolute_time(void) { return clock_gettime_nsec_np(CLOCK_MONOTONIC); }
uint64_t mach_approximate_time(void) { return clock_gettime_nsec_np(CLOCK_MONOTONIC_COARSE); }
uint64_t mach_continuous_time(void) { return clock_gettime_nsec_np(CLOCK_BOOTTIME); }
uint64_t mach_continuous_approximate_time(void) { return mach_continuous_time(); }
kern_return_t mach_wait_until(uint64_t deadline) {
  struct timespec until = { (time_t)(deadline / 1000000000), (long)(deadline % 1000000000) };
  return clock_nanosleep(CLOCK_MONOTONIC, TIMER_ABSTIME, &until, NULL) ? KERN_FAILURE : KERN_SUCCESS;
}

// MARK: Memory
kern_return_t host_page_size(host_t host, vm_size_t *size) { (void)host; *size = vm_page_size; return KERN_SUCCESS; }
size_t malloc_size(const void *pointer) { return malloc_usable_size((void *)pointer); }
int timingsafe_bcmp(const void *one, const void *other, size_t count) {
  const volatile unsigned char *a = one, *b = other; unsigned char differs = 0;
  for (size_t i = 0; i < count; i++) differs |= a[i] ^ b[i];
  return differs != 0;
}
struct _malloc_zone_t { char unused; };
malloc_zone_t *malloc_default_zone(void) { static malloc_zone_t zone; return &zone; }
void malloc_zone_statistics(malloc_zone_t *zone, malloc_statistics_t *statistics) {
  (void)zone; struct mallinfo2 now = mallinfo2();
  size_t used = now.uordblks + now.hblkhd, all = now.arena + now.hblkhd;
  *statistics = (malloc_statistics_t){.size_in_use = used, .max_size_in_use = used, .size_allocated = all};
}
int memset_s(void *target, size_t target_size, int value, size_t count) {
  if (!target) return EINVAL;
  size_t length = count < target_size ? count : target_size;
  memset(target, value, length);
  __asm__ volatile("" : : "r"(target) : "memory");   // keeps the compiler from dropping the write
  return count > target_size ? EOVERFLOW : 0;
}

// Reads "Name:   123 kB" lines, giving bytes.
static uint64_t kilobytes(const char *text, const char *name) {
  size_t length = strlen(name);
  for (const char *line = text; line; line = strchr(line, '\n'), line = line ? line + 1 : NULL)
    if (!strncmp(line, name, length) && line[length] == ':') return strtoull(line + length + 1, NULL, 10) * 1024;
  return 0;
}
static bool read_file(const char *path, char *buffer, size_t size) {
  FILE *file = fopen(path, "re");
  if (!file) return false;
  buffer[fread(buffer, 1, size - 1, file)] = 0;
  fclose(file);
  return true;
}

kern_return_t task_info(task_name_t task, task_flavor_t flavor, task_info_t info, mach_msg_type_number_t *count) {
  if (task != mach_task_self_ || !info || !count) return KERN_INVALID_ARGUMENT;
  char status[8192];
  struct rusage usage;
  if (!read_file("/proc/self/status", status, sizeof status) || getrusage(RUSAGE_SELF, &usage)) return KERN_FAILURE;
  uint64_t virtual_size = kilobytes(status, "VmSize"), resident = kilobytes(status, "VmRSS"), peak = kilobytes(status, "VmHWM");
  time_value_t user = { (integer_t)usage.ru_utime.tv_sec, (integer_t)usage.ru_utime.tv_usec };
  time_value_t system = { (integer_t)usage.ru_stime.tv_sec, (integer_t)usage.ru_stime.tv_usec };
  union { struct task_basic_info_64 basic; struct mach_task_basic_info mach; struct task_vm_info vm; struct task_thread_times_info times; } result;
  memset(&result, 0, sizeof result);
  mach_msg_type_number_t full, least;
  switch (flavor) {
    case TASK_BASIC_INFO_64:
      full = least = TASK_BASIC_INFO_64_COUNT;
      result.basic = (struct task_basic_info_64){ .virtual_size = virtual_size, .resident_size = resident, .user_time = user, .system_time = system };
      break;
    case MACH_TASK_BASIC_INFO:
      full = least = MACH_TASK_BASIC_INFO_COUNT;
      result.mach = (struct mach_task_basic_info){ .virtual_size = virtual_size, .resident_size = resident, .resident_size_max = peak,
                                                   .user_time = user, .system_time = system };
      break;
    case TASK_THREAD_TIMES_INFO:
      full = least = TASK_THREAD_TIMES_INFO_COUNT;
      result.times = (struct task_thread_times_info){ .user_time = user, .system_time = system };
      break;
    case TASK_VM_INFO: {
      full = TASK_VM_INFO_COUNT;
      least = offsetof(struct task_vm_info, phys_footprint) / sizeof(natural_t);   // the first version of the structure
      uint64_t own = kilobytes(status, "RssAnon") + kilobytes(status, "RssShmem"), swapped = kilobytes(status, "VmSwap");
      result.vm = (struct task_vm_info){ .virtual_size = virtual_size, .page_size = (integer_t)vm_page_size, .resident_size = resident,
        .resident_size_peak = peak, .internal = own, .internal_peak = own, .external = kilobytes(status, "RssFile"),
        .compressed = swapped, .compressed_peak = swapped, .phys_footprint = own + swapped, .max_address = 0x7fffffffffff,
        .ledger_phys_footprint_peak = (int64_t)(peak > own + swapped ? peak : own + swapped) };
      break;
    }
    default: return KERN_INVALID_ARGUMENT;
  }
  if (*count < least) return KERN_INVALID_ARGUMENT;
  if (*count > full) *count = full;
  memcpy(info, &result, *count * sizeof(natural_t));
  return KERN_SUCCESS;
}

// MARK: Threads
// The lists given out, so that vm_deallocate never frees anything else. Apps hold one at a time.
static void *lists[64];
static pthread_mutex_t lists_lock = PTHREAD_MUTEX_INITIALIZER;
kern_return_t task_threads(task_t task, thread_act_array_t *list, mach_msg_type_number_t *count) {
  if (task != mach_task_self_ || !list || !count) return KERN_INVALID_ARGUMENT;
  DIR *folder = opendir("/proc/self/task");
  if (!folder) return KERN_FAILURE;
  size_t room = 64, used = 0;
  thread_act_t *all = malloc(room * sizeof *all);
  for (struct dirent *one; all && (one = readdir(folder));) {
    if (one->d_name[0] == '.') continue;
    if (used == room) { thread_act_t *more = realloc(all, (room *= 2) * sizeof *all); if (!more) break; all = more; }
    all[used++] = (thread_act_t)strtoul(one->d_name, NULL, 10);
  }
  closedir(folder);
  if (!all) return KERN_NO_SPACE;
  pthread_mutex_lock(&lists_lock);
  for (size_t i = 0; i < sizeof lists / sizeof *lists; i++) if (!lists[i]) { lists[i] = all; break; }
  pthread_mutex_unlock(&lists_lock);
  *list = all; *count = (mach_msg_type_number_t)used;
  return KERN_SUCCESS;
}
kern_return_t vm_deallocate(task_t task, vm_address_t address, vm_size_t size) {
  (void)size;
  if (task != mach_task_self_) return KERN_INVALID_ARGUMENT;
  pthread_mutex_lock(&lists_lock);
  for (size_t i = 0; i < sizeof lists / sizeof *lists; i++) if (lists[i] && lists[i] == (void *)address) { free(lists[i]); lists[i] = NULL; break; }
  pthread_mutex_unlock(&lists_lock);
  return KERN_SUCCESS;
}
kern_return_t thread_info(thread_act_t thread, thread_flavor_t flavor, thread_info_t info, mach_msg_type_number_t *count) {
  if (flavor != THREAD_BASIC_INFO || !info || !count || *count < THREAD_BASIC_INFO_COUNT) return KERN_INVALID_ARGUMENT;
  char path[64], text[1024], state; unsigned long user, kernel; unsigned long long begun;
  snprintf(path, sizeof path, "/proc/self/task/%u/stat", thread);
  const char *rest = read_file(path, text, sizeof text) ? strrchr(text, ')') : NULL;   // names can hold spaces and brackets
  if (!rest || sscanf(rest + 1, " %c %*d %*d %*d %*d %*d %*u %*u %*u %*u %*u %lu %lu %*d %*d %*d %*d %*d %*d %llu", &state, &user, &kernel, &begun) != 4) return KERN_INVALID_ARGUMENT;
  double tick = 1.0 / (double)sysconf(_SC_CLK_TCK), now = (double)clock_gettime_nsec_np(CLOCK_BOOTTIME) / 1e9, work = (double)(user + kernel) * tick;
  // What each thread had done when it was last asked about
  static struct { thread_act_t thread; double when, work; int usage; } last[256];
  static pthread_mutex_t lock = PTHREAD_MUTEX_INITIALIZER;
  pthread_mutex_lock(&lock);
  size_t slot = thread % (sizeof last / sizeof *last);
  if (last[slot].thread != thread || last[slot].work > work) { last[slot].thread = thread; last[slot].when = (double)begun * tick; last[slot].work = 0; last[slot].usage = 0; }
  double passed = now - last[slot].when;
  if (passed >= 0.1) {   // ticks are a hundredth of a second
    double share = (work - last[slot].work) / passed;
    last[slot].usage = (int)((share > 1 ? 1 : share) * TH_USAGE_SCALE); last[slot].when = now; last[slot].work = work;
  }
  int usage = last[slot].usage;
  pthread_mutex_unlock(&lock);
  double in_user = (double)user * tick, in_kernel = (double)kernel * tick;
  struct thread_basic_info result = {
    .user_time = { (integer_t)in_user, (integer_t)((in_user - (integer_t)in_user) * 1e6) }, .system_time = { (integer_t)in_kernel, (integer_t)((in_kernel - (integer_t)in_kernel) * 1e6) },
    .cpu_usage = usage, .policy = 1, .run_state = state == 'R' ? TH_STATE_RUNNING : state == 'D' ? TH_STATE_UNINTERRUPTIBLE : state == 'T' ? TH_STATE_STOPPED : TH_STATE_WAITING };
  memcpy(info, &result, sizeof result); *count = THREAD_BASIC_INFO_COUNT;
  return KERN_SUCCESS;
}

// Exact at halves, as Apple's are
double __sinpi(double x) { double r = fmod(x, 2); if (r == 0 || fabs(r) == 1) return copysign(0, x); if (fabs(r) == 0.5) return r > 0 ? 1 : -1; if (fabs(r) == 1.5) return r > 0 ? -1 : 1; return sin(r * M_PI); }
double __cospi(double x) { double r = fabs(fmod(x, 2)); if (r == 0.5 || r == 1.5) return 0; return cos(r * M_PI); }
double __tanpi(double x) { return __sinpi(x) / __cospi(x); }
float __sinpif(float x) { return (float)__sinpi(x); }
float __cospif(float x) { return (float)__cospi(x); }
float __tanpif(float x) { return (float)__tanpi(x); }

kern_return_t host_statistics64(host_t host, host_flavor_t flavor, host_info64_t info, mach_msg_type_number_t *count) {
  if (host != host_port || flavor != HOST_VM_INFO64 || !info || !count) return KERN_INVALID_ARGUMENT;
  char memory[8192];
  if (!read_file("/proc/meminfo", memory, sizeof memory)) return KERN_FAILURE;
  struct vm_statistics64 result;
  memset(&result, 0, sizeof result);
#define PAGES(name) (natural_t)(kilobytes(memory, name) / vm_page_size)
  result.free_count = PAGES("MemFree");
  result.active_count = PAGES("Active");
  result.inactive_count = PAGES("Inactive");
  result.wire_count = PAGES("Unevictable") + PAGES("SUnreclaim") + PAGES("KernelStack") + PAGES("PageTables");
  result.external_page_count = PAGES("Cached");
  result.internal_page_count = PAGES("AnonPages");
#undef PAGES
  if (*count > HOST_VM_INFO64_COUNT) *count = HOST_VM_INFO64_COUNT;
  memcpy(info, &result, *count * sizeof(integer_t));
  return KERN_SUCCESS;
}
/// The ticks of up to `most` lines of /proc/stat, which has one for all processors together and then one for each
static long processor_ticks(unsigned int *to, long first, long most) {
  FILE *file = fopen("/proc/stat", "re");
  if (!file) return 0;
  char line[512];
  long found = 0;
  for (long at = 0; found < most && fgets(line, sizeof line, file) && !strncmp(line, "cpu", 3); at++) {
    unsigned long long v[8] = { 0 };   // user, nice, system, idle, waiting, interrupts, soft interrupts, stolen
    if (at < first || sscanf(line, "%*s %llu %llu %llu %llu %llu %llu %llu %llu", v, v + 1, v + 2, v + 3, v + 4, v + 5, v + 6, v + 7) < 4) continue;
    unsigned int *out = to + CPU_STATE_MAX * found++;
    out[CPU_STATE_USER] = (unsigned int)v[0]; out[CPU_STATE_NICE] = (unsigned int)v[1];
    out[CPU_STATE_SYSTEM] = (unsigned int)(v[2] + v[5] + v[6]); out[CPU_STATE_IDLE] = (unsigned int)(v[3] + v[4] + v[7]);
  }
  fclose(file);
  return found;
}
static size_t whole_pages(vm_size_t size) { return (size + vm_page_size - 1) & ~(vm_page_size - 1); }
kern_return_t vm_allocate(vm_map_t task, vm_address_t *address, vm_size_t size, int flags) {
  if (task != mach_task_self_ || !address) return KERN_INVALID_ARGUMENT;
  if (!size) { *address = 0; return KERN_SUCCESS; }
  bool anywhere = flags & VM_FLAGS_ANYWHERE;
  void *at = mmap(anywhere ? NULL : (void *)*address, whole_pages(size), PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANONYMOUS | (anywhere ? 0 : MAP_FIXED_NOREPLACE), -1, 0);
  if (at == MAP_FAILED) return 3;   // KERN_NO_SPACE
  *address = (vm_address_t)at;
  return KERN_SUCCESS;
}
kern_return_t vm_deallocate(vm_map_t task, vm_address_t address, vm_size_t size) {
  if (task != mach_task_self_) return KERN_INVALID_ARGUMENT;
  return !size || !munmap((void *)address, whole_pages(size)) ? KERN_SUCCESS : 1;   // KERN_INVALID_ADDRESS
}
kern_return_t host_processor_info(host_t host, processor_flavor_t flavor, natural_t *processors, processor_info_array_t *info, mach_msg_type_number_t *count) {
  if (host != host_port || flavor != PROCESSOR_CPU_LOAD_INFO || !processors || !info || !count) return KERN_INVALID_ARGUMENT;
  long most = sysconf(_SC_NPROCESSORS_CONF);
  vm_address_t room = 0;
  if (most < 1 || vm_allocate(mach_task_self_, &room, (vm_size_t)most * sizeof(struct processor_cpu_load_info), VM_FLAGS_ANYWHERE)) return KERN_FAILURE;
  *processors = (natural_t)processor_ticks((unsigned int *)room, 1, most);
  *info = (processor_info_array_t)room;
  *count = (mach_msg_type_number_t)most * CPU_STATE_MAX;   // all of it, so that the caller gives all of it back
  return KERN_SUCCESS;
}

kern_return_t task_threads(task_inspect_t task, thread_act_array_t *threads, mach_msg_type_number_t *count) {
  if (task != mach_task_self_ || !threads || !count) return KERN_INVALID_ARGUMENT;
  DIR *folder = opendir("/proc/self/task");
  if (!folder) return KERN_FAILURE;
  long most = 0;
  while (readdir(folder)) most++;
  rewinddir(folder);
  vm_address_t room = 0;
  if (vm_allocate(mach_task_self_, &room, (vm_size_t)most * sizeof(thread_act_t), VM_FLAGS_ANYWHERE)) { closedir(folder); return KERN_FAILURE; }
  mach_msg_type_number_t found = 0;
  for (struct dirent *one; found < most && (one = readdir(folder));) if (one->d_name[0] != '.') ((thread_act_t *)room)[found++] = (thread_act_t)atoi(one->d_name);
  closedir(folder);
  *threads = (thread_act_array_t)room;
  *count = found;
  return KERN_SUCCESS;
}
kern_return_t thread_info(thread_inspect_t thread, thread_flavor_t flavor, thread_info_t info, mach_msg_type_number_t *count) {
  if (flavor != THREAD_BASIC_INFO || !info || !count || *count < THREAD_BASIC_INFO_COUNT) return KERN_INVALID_ARGUMENT;
  char path[64], line[1024];
  snprintf(path, sizeof path, "/proc/self/task/%u/stat", thread);
  if (!read_file(path, line, sizeof line)) return KERN_INVALID_ARGUMENT;
  char *rest = strrchr(line, ')'), state;   // a name can have spaces
  unsigned long long user, system, start;
  if (!rest || sscanf(rest + 1, " %c %*d %*d %*d %*d %*d %*u %*u %*u %*u %*u %llu %llu %*d %*d %*d %*d %*d %*d %llu", &state, &user, &system, &start) != 4) return KERN_FAILURE;
  // How busy it was since the last question, or since its start
  static struct { mach_port_t thread; integer_t usage; double ticks, at; unsigned long long start; } known[256];
  static pthread_mutex_t lock = PTHREAD_MUTEX_INITIALIZER;
  double second = (double)sysconf(_SC_CLK_TCK), ticks = (double)(user + system);
  struct timespec time;
  clock_gettime(CLOCK_BOOTTIME, &time);
  double now = (double)time.tv_sec + (double)time.tv_nsec / 1e9;
  pthread_mutex_lock(&lock);
  __typeof__(&known[0]) last = &known[thread % 256];
  if (last->thread != thread || last->start != start) { last->thread = thread; last->start = start; last->ticks = 0; last->at = (double)start / second; last->usage = 0; now = now > last->at + 0.01 ? now : last->at + 0.01; }
  if (now - last->at >= 0.01) {   // the kernel counts in such steps
    double usage = (ticks - last->ticks) / second / (now - last->at) * TH_USAGE_SCALE;
    last->usage = (integer_t)(usage > TH_USAGE_SCALE ? TH_USAGE_SCALE : usage); last->ticks = ticks; last->at = now;
  }
  integer_t usage = last->usage;
  pthread_mutex_unlock(&lock);
#define TIME(t) { (integer_t)((double)(t) / second), (integer_t)((double)((t) % (unsigned long long)second) / second * 1e6) }
  struct thread_basic_info result = { .user_time = TIME(user), .system_time = TIME(system), .cpu_usage = usage, .policy = 1,
    .run_state = state == 'R' ? TH_STATE_RUNNING : state == 'D' ? TH_STATE_UNINTERRUPTIBLE : state == 'T' || state == 't' ? TH_STATE_STOPPED : TH_STATE_WAITING };
#undef TIME
  memcpy(info, &result, sizeof result);
  *count = THREAD_BASIC_INFO_COUNT;
  return KERN_SUCCESS;
}
kern_return_t host_statistics(host_t host, host_flavor_t flavor, host_info_t info, mach_msg_type_number_t *count) {
  if (flavor == HOST_CPU_LOAD_INFO && host == host_port && info && count && *count >= HOST_CPU_LOAD_INFO_COUNT) {
    *count = HOST_CPU_LOAD_INFO_COUNT;
    return processor_ticks((unsigned int *)info, 0, 1) == 1 ? KERN_SUCCESS : KERN_FAILURE;
  }
  if (flavor != HOST_VM_INFO || !info || !count) return KERN_INVALID_ARGUMENT;
  struct vm_statistics64 now;
  mach_msg_type_number_t all = HOST_VM_INFO64_COUNT;
  kern_return_t error = host_statistics64(host, HOST_VM_INFO64, (host_info64_t)&now, &all);
  if (error) return error;
  struct vm_statistics result = { .free_count = now.free_count, .active_count = now.active_count, .inactive_count = now.inactive_count, .wire_count = now.wire_count };
  if (*count > HOST_VM_INFO_COUNT) *count = HOST_VM_INFO_COUNT;
  memcpy(info, &result, *count * sizeof(integer_t));
  return KERN_SUCCESS;
}

// MARK: sysctl
static int give(const void *value, size_t size, void *old, size_t *old_length) {
  if (!old) { if (old_length) *old_length = size; return 0; }
  if (!old_length) { errno = EFAULT; return -1; }
  size_t room = *old_length;
  *old_length = room < size ? room : size;
  memcpy(old, value, *old_length);
  if (room < size) { errno = ENOMEM; return -1; }
  return 0;
}
static int64_t boot_seconds(void) {
  // The btime line comes after one line for each processor, so the file is read line by line.
  FILE *file = fopen("/proc/stat", "re");
  char line[4096]; long long seconds = 0;
  while (file && fgets(line, sizeof line, file)) if (sscanf(line, "btime %lld", &seconds) == 1) break;
  if (file) fclose(file);
  return seconds;
}
static const char *setting(const char *name, const char *otherwise) { const char *value = getenv(name); return value && *value ? value : otherwise; }

static const struct { const char *name; int group, item; } names[] = {
  {"kern.ostype", CTL_KERN, KERN_OSTYPE}, {"kern.osrelease", CTL_KERN, KERN_OSRELEASE}, {"kern.version", CTL_KERN, KERN_VERSION},
  {"kern.argmax", CTL_KERN, KERN_ARGMAX}, {"kern.hostname", CTL_KERN, KERN_HOSTNAME}, {"kern.boottime", CTL_KERN, KERN_BOOTTIME},
  {"kern.osversion", CTL_KERN, KERN_OSVERSION}, {"hw.machine", CTL_HW, HW_MACHINE}, {"hw.model", CTL_HW, HW_MODEL},
  {"hw.ncpu", CTL_HW, HW_NCPU}, {"hw.byteorder", CTL_HW, HW_BYTEORDER}, {"hw.physmem", CTL_HW, HW_PHYSMEM},
  {"hw.memsize", CTL_HW, HW_MEMSIZE}, {"hw.availcpu", CTL_HW, HW_AVAILCPU},
};
static int by_name(const char *name, void *old, size_t *old_length) {
  struct utsname system;
  uname(&system);
#define TEXT(value) do { const char *text = value; return give(text, strlen(text) + 1, old, old_length); } while (0)
#define NUMBER(type, value) do { type number = (type)(value); return give(&number, sizeof number, old, old_length); } while (0)
  if (!strcmp(name, "kern.ostype")) TEXT("Darwin");
  if (!strcmp(name, "kern.osrelease")) TEXT(system.release);
  if (!strcmp(name, "kern.version")) TEXT(system.version);
  if (!strcmp(name, "kern.hostname")) TEXT(system.nodename);
  if (!strcmp(name, "kern.osproductversion")) TEXT(setting("SIMULATOR_RUNTIME_VERSION", "18.0"));
  if (!strcmp(name, "kern.osversion")) TEXT(setting("SIMULATOR_RUNTIME_BUILD_VERSION", "22A3351"));
  if (!strcmp(name, "kern.argmax")) NUMBER(int, sysconf(_SC_ARG_MAX));
  if (!strcmp(name, "kern.boottime")) { struct timeval boot = { .tv_sec = boot_seconds() }; return give(&boot, sizeof boot, old, old_length); }
  // As in Apple's simulator, the machine is the computer's own. The model is in SIMULATOR_MODEL_IDENTIFIER.
  if (!strcmp(name, "hw.machine")) TEXT(!strcmp(system.machine, "aarch64") ? "arm64" : system.machine);
  if (!strcmp(name, "hw.model")) TEXT("Linux");
  if (!strcmp(name, "hw.ncpu") || !strcmp(name, "hw.availcpu") || !strcmp(name, "hw.activecpu") || !strcmp(name, "hw.physicalcpu") ||
      !strcmp(name, "hw.logicalcpu") || !strcmp(name, "hw.physicalcpu_max") || !strcmp(name, "hw.logicalcpu_max")) NUMBER(int, sysconf(_SC_NPROCESSORS_ONLN));
  if (!strcmp(name, "hw.byteorder")) NUMBER(int, 1234);
  uint64_t memory = (uint64_t)sysconf(_SC_PHYS_PAGES) * vm_page_size;
  if (!strcmp(name, "hw.memsize")) NUMBER(uint64_t, memory);
  if (!strcmp(name, "hw.physmem")) NUMBER(uint32_t, memory > UINT32_MAX ? UINT32_MAX : memory);
  if (!strcmp(name, "hw.pagesize")) NUMBER(uint64_t, vm_page_size);
  if (!strcmp(name, "hw.cputype")) NUMBER(int, !strcmp(system.machine, "aarch64") ? 0x0100000c : 0x01000007);
  if (!strcmp(name, "sysctl.proc_translated")) NUMBER(int, 0);
  errno = ENOENT;
  return -1;
}

static int process(pid_t pid, void *old, size_t *old_length) {
  char path[64], text[8192];
  struct kinfo_proc result;
  memset(&result, 0, sizeof result);
  snprintf(path, sizeof path, "/proc/%d/status", pid);
  if (!read_file(path, text, sizeof text)) return give(&result, 0, old, old_length);   // no such process: success with nothing in it
  const char *tracer = strstr(text, "\nTracerPid:");
  result.kp_proc.p_flag = tracer && atoi(tracer + 11) ? P_TRACED : 0;
  result.kp_proc.p_pid = pid;
  snprintf(path, sizeof path, "/proc/%d/stat", pid);
  if (read_file(path, text, sizeof text)) {
    // pid (name) state parent ... the 22nd field is the start, in clock ticks after boot. The name can contain anything.
    char *open = strchr(text, '('), *close = strrchr(text, ')');
    if (open && close && close > open) {
      snprintf(result.kp_proc.p_comm, sizeof result.kp_proc.p_comm, "%.*s", (int)(close - open - 1), open + 1);
      char state = 0; int parent = 0; unsigned long long start = 0;
      sscanf(close + 1, " %c %d %*d %*d %*d %*d %*u %*u %*u %*u %*u %*u %*u %*d %*d %*d %*d %*d %*d %llu", &state, &parent, &start);
      long ticks = sysconf(_SC_CLK_TCK);
      result.kp_eproc.e_ppid = parent;
      result.kp_proc.p_stat = state == 'T' || state == 't' ? 4 : state == 'Z' ? 5 : state == 'S' || state == 'D' ? 3 : 2;
      result.kp_proc.p_un.__p_starttime.tv_sec = boot_seconds() + (time_t)(start / (unsigned long long)ticks);
      result.kp_proc.p_un.__p_starttime.tv_usec = (suseconds_t)(start % (unsigned long long)ticks * 1000000 / (unsigned long long)ticks);
    }
  }
  return give(&result, sizeof result, old, old_length);
}

int sysctlbyname(const char *name, void *old, size_t *old_length, void *new_value, size_t new_length) {
  if (new_value || new_length) { errno = EPERM; return -1; }
  return by_name(name, old, old_length);
}
int sysctl(int *name, unsigned int length, void *old, size_t *old_length, void *new_value, size_t new_length) {
  if (new_value || new_length) { errno = EPERM; return -1; }
  if (length == 4 && name[0] == CTL_KERN && name[1] == KERN_PROC && name[2] == KERN_PROC_PID) return process(name[3], old, old_length);
  if (length == 2) {
    // By number the page size is an int; by name it is 64 bits.
    if (name[0] == CTL_HW && name[1] == HW_PAGESIZE) { int size = (int)vm_page_size; return give(&size, sizeof size, old, old_length); }
    for (size_t i = 0; i < sizeof names / sizeof *names; i++)
      if (names[i].group == name[0] && names[i].item == name[1]) return by_name(names[i].name, old, old_length);
  }
  errno = ENOENT;
  return -1;
}

// MARK: Processes and threads
int _NSGetExecutablePath(char *buffer, uint32_t *size) {
  char path[PATH_MAX];
  ssize_t length = readlink("/proc/self/exe", path, sizeof path);
  if (length < 0) return -1;
  uint32_t needed = (uint32_t)length + 1;
  if (*size < needed) { *size = needed; return -1; }
  memcpy(buffer, path, (size_t)length);
  buffer[length] = 0;
  return 0;
}
const char *getprogname(void) { return program_invocation_short_name; }
int pthread_main_np(void) { return gettid() == getpid(); }
pthread_t pthread_from_mach_thread_np(mach_port_t port) { return port == (mach_port_t)gettid() ? pthread_self() : 0; }
mach_port_t pthread_mach_thread_np(pthread_t thread) { return pthread_equal(thread, pthread_self()) ? (mach_port_t)gettid() : 0; }
int pthread_threadid_np(const void *thread, uint64_t *identifier) {
  if (!identifier) return EINVAL;
  if (thread && !pthread_equal((pthread_t)thread, pthread_self())) return ESRCH;
  *identifier = (uint64_t)gettid();
  return 0;
}
int sim_setthreadname(const char *name) {
  char cut[16];   // the longest name Linux takes
  snprintf(cut, sizeof cut, "%s", name);
  return pthread_setname_np(pthread_self(), cut);
}

char *strnstr(const char *text, const char *part, size_t length) {
  size_t wanted = strlen(part), have = strnlen(text, length);
  return wanted ? memmem(text, have, part, wanted) : (char *)text;
}

// MARK: Extended attributes. Linux lets apps use names that start with "user." only, so that is added and removed here.
static const char prefix[] = "user.";
static bool full_name(const char *name, char *full) {
  if (!name) { errno = EFAULT; return false; }
  if (strlen(name) > XATTR_MAXNAMELEN) { errno = ENAMETOOLONG; return false; }
  strcpy(stpcpy(full, prefix), name);
  return true;
}
#define FULL_NAME(failure) char full[sizeof prefix + XATTR_MAXNAMELEN]; if (!full_name(name, full)) return failure
#define NO_POSITION if (position) { errno = EINVAL; return -1; }
ssize_t sim_getxattr(const char *path, int file, const char *name, void *value, size_t size, uint32_t position, int options) {
  NO_POSITION; FULL_NAME(-1);
  if (!value) size = 0;
  if (!path) return fgetxattr(file, full, value, size);
  return options & XATTR_NOFOLLOW ? lgetxattr(path, full, value, size) : getxattr(path, full, value, size);
}
int sim_setxattr(const char *path, int file, const char *name, const void *value, size_t size, uint32_t position, int options) {
  NO_POSITION; FULL_NAME(-1);
  int flags = (options & 2 ? 1 : 0) | (options & 4 ? 2 : 0);   // Linux numbers "create" and "replace" 1 and 2
  if (!path) return fsetxattr(file, full, value, size, flags);
  return options & XATTR_NOFOLLOW ? lsetxattr(path, full, value, size, flags) : setxattr(path, full, value, size, flags);
}
int sim_removexattr(const char *path, int file, const char *name, int options) {
  FULL_NAME(-1);
  if (!path) return fremovexattr(file, full);
  return options & XATTR_NOFOLLOW ? lremovexattr(path, full) : removexattr(path, full);
}
ssize_t sim_listxattr(const char *path, int file, char *names, size_t size, int options) {
  char all[XATTR_LIST_MAX];
  ssize_t length = !path ? flistxattr(file, all, sizeof all) : options & XATTR_NOFOLLOW ? llistxattr(path, all, sizeof all) : listxattr(path, all, sizeof all);
  if (length < 0) return -1;
  size_t used = 0;
  for (char *name = all; name < all + length; name += strlen(name) + 1) {
    if (strncmp(name, prefix, sizeof prefix - 1)) continue;
    const char *shown = name + sizeof prefix - 1;
    size_t bytes = strlen(shown) + 1;
    if (names) {
      if (used + bytes > size) { errno = ERANGE; return -1; }
      memcpy(names + used, shown, bytes);
    }
    used += bytes;
  }
  return (ssize_t)used;
}

// Loaded images
#include <link.h>
#include <stdlib.h>
static struct { char *name; intptr_t slide; } *images;
static uint32_t image_count;
static int add_image(struct dl_phdr_info *info, size_t size, void *context) {
  (void)size; (void)context;
  void *more = realloc(images, (image_count + 1) * sizeof *images);
  if (!more) return 1;
  images = more;
  char path[4096]; const char *name = info->dlpi_name;
  if (!image_count && (!name || !*name)) {   // the program itself has no name in this list
    ssize_t length = readlink("/proc/self/exe", path, sizeof path - 1); path[length > 0 ? length : 0] = 0; name = path;
  }
  images[image_count].name = strdup(name ? name : ""); images[image_count++].slide = (intptr_t)info->dlpi_addr;
  return 0;
}
static void find_images(void) { dl_iterate_phdr(add_image, NULL); }
static pthread_once_t images_once = PTHREAD_ONCE_INIT;
uint32_t _dyld_image_count(void) { pthread_once(&images_once, find_images); return image_count; }
const char *_dyld_get_image_name(uint32_t index) { return index < _dyld_image_count() ? images[index].name : NULL; }
intptr_t _dyld_get_image_vmaddr_slide(uint32_t index) { return index < _dyld_image_count() ? images[index].slide : 0; }

// MARK: funopen
typedef struct {
  void *cookie;
  int (*read)(void *, char *, int);
  int (*write)(void *, const char *, int);
  int64_t (*seek)(void *, int64_t, int);
  int (*close)(void *);
} Functions;
static ssize_t stream_read(void *c, char *bytes, size_t size) {
  Functions *f = c;
  return f->read(f->cookie, bytes, size > INT_MAX ? INT_MAX : (int)size);
}
static ssize_t stream_write(void *c, const char *bytes, size_t size) {
  Functions *f = c;
  int done = f->write(f->cookie, bytes, size > INT_MAX ? INT_MAX : (int)size);
  return done < 0 ? 0 : done;  // Linux's streams take 0 for a failure
}
static int stream_seek(void *c, off64_t *offset, int from) {
  Functions *f = c;
  int64_t at = f->seek(f->cookie, *offset, from);
  if (at < 0) return -1;
  *offset = at;
  return 0;
}
static int stream_close(void *c) {
  Functions *f = c;
  int result = f->close ? f->close(f->cookie) : 0;
  free(f);
  return result;
}
FILE *funopen(const void *cookie, int (*read)(void *, char *, int), int (*write)(void *, const char *, int), int64_t (*seek)(void *, int64_t, int), int (*close)(void *)) {
  if (!read && !write) { errno = EINVAL; return NULL; }
  Functions *f = malloc(sizeof *f);
  if (!f) return NULL;
  *f = (Functions){(void *)cookie, read, write, seek, close};
  cookie_io_functions_t functions = {read ? stream_read : NULL, write ? stream_write : NULL, seek ? stream_seek : NULL, stream_close};
  FILE *file = fopencookie(f, read && write ? "r+" : write ? "w" : "r", functions);
  if (!file) free(f);
  return file;
}

kern_return_t vm_region_64(task_t task, vm_address_t *address, vm_size_t *size, vm_region_flavor_t flavor, vm_region_info_t info, mach_msg_type_number_t *count, mach_port_t *object) {
  if (task != mach_task_self_ || flavor != VM_REGION_BASIC_INFO_64 || *count < VM_REGION_BASIC_INFO_COUNT_64) return KERN_INVALID_ARGUMENT;
  FILE *maps = fopen("/proc/self/maps", "re");
  if (!maps) return KERN_FAILURE;
  char line[4400], rights[5];
  unsigned long start, end, offset;
  kern_return_t result = KERN_INVALID_ADDRESS;
  while (fgets(line, sizeof line, maps)) {
    if (sscanf(line, "%lx-%lx %4s %lx", &start, &end, rights, &offset) != 4 || end <= *address) continue;
    struct vm_region_basic_info_64 found = {0};
    found.protection = (rights[0] == 'r' ? 1 : 0) | (rights[1] == 'w' ? 2 : 0) | (rights[2] == 'x' ? 4 : 0);
    found.max_protection = 7;
    found.shared = rights[3] == 's';
    found.offset = offset;
    memcpy(info, &found, sizeof found);
    *address = start; *size = end - start; *count = VM_REGION_BASIC_INFO_COUNT_64;
    if (object) *object = MACH_PORT_NULL;
    result = KERN_SUCCESS;
    break;
  }
  fclose(maps);
  return result;
}

// Linux has no SO_NREAD, and no SO_NOSIGPIPE for a socket. Turning it on makes the app ignore SIGPIPE, unless it handles that itself. These two stand before
// the C library's, because Swift would find two functions of the same name unclear in generic code.
#include <errno.h>
#include <signal.h>
#include <sys/ioctl.h>
#include <sys/socket.h>
#include <sys/syscall.h>
#define SIM_SO_NOSIGPIPE 0x1022
#define SIM_SO_NREAD 0x1020  // how many bytes wait to be read
int setsockopt(int file, int level, int option, const void *value, socklen_t size) {
  if (level != SOL_SOCKET || option != SIM_SO_NOSIGPIPE) return (int)syscall(SYS_setsockopt, file, level, option, value, size);
  if (!value || size < sizeof(int)) { errno = EINVAL; return -1; }
  struct sigaction now;
  if (*(const int *)value && !sigaction(SIGPIPE, NULL, &now) && !(now.sa_flags & SA_SIGINFO) && now.sa_handler == SIG_DFL) signal(SIGPIPE, SIG_IGN);
  return 0;
}
int getsockopt(int file, int level, int option, void *value, socklen_t *size) {
  if (level != SOL_SOCKET || (option != SIM_SO_NOSIGPIPE && option != SIM_SO_NREAD)) return (int)syscall(SYS_getsockopt, file, level, option, value, size);
  if (!value || !size || *size < sizeof(int)) { errno = EINVAL; return -1; }
  if (option == SIM_SO_NREAD) {
    int waiting = 0;
    if (ioctl(file, FIONREAD, &waiting)) return -1;
    *(int *)value = waiting; *size = sizeof(int);
    return 0;
  }
  struct sigaction now;
  *(int *)value = !sigaction(SIGPIPE, NULL, &now) && !(now.sa_flags & SA_SIGINFO) && now.sa_handler == SIG_IGN;
  *size = sizeof(int);
  return 0;
}
