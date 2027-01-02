#pragma once
// The few Mach calls that apps use for memory and clocks.
#include <stdbool.h>
#include <stdint.h>
#include <sys/mman.h>
#include <sys/syscall.h>
#include <time.h>
#include <unistd.h>
#if __has_include(<SimDarwin/Darwin.h>)
#include <SimDarwin/Darwin.h>
#endif
typedef int kern_return_t;
typedef unsigned int mach_port_t, vm_map_t, task_t;
typedef int vm_prot_t;
typedef uintptr_t vm_address_t, vm_size_t;
typedef uint64_t mach_vm_address_t, mach_vm_size_t;  // the same words as in frameworks/modules/darwin: Swift stops when two headers differ
enum { VM_PROT_NONE = 0, VM_PROT_READ = 1, VM_PROT_WRITE = 2, VM_PROT_EXECUTE = 4 };
// Without Swift.
#if !__has_include(<SimDarwin/Darwin.h>)
typedef struct { uint32_t numer, denom; } mach_timebase_info_data_t, *mach_timebase_info_t;
enum { VM_FLAGS_FIXED = 0, VM_FLAGS_ANYWHERE = 1 };
enum { KERN_SUCCESS = 0, KERN_NO_SPACE = 3, KERN_FAILURE = 5 };
static inline mach_port_t mach_task_self(void) { return 1; }
// Shared memory, because only that can be mapped twice. SimDarwin has the same.
static inline kern_return_t vm_allocate(vm_map_t t, vm_address_t *at, vm_size_t size, int flags) {
  void *p = mmap(NULL, size, PROT_READ | PROT_WRITE, MAP_SHARED | MAP_ANONYMOUS, -1, 0);
  if (p == MAP_FAILED) return KERN_NO_SPACE;
  *at = (vm_address_t)p;  // shared memory, because only that can be mapped twice
  return KERN_SUCCESS;
}
static inline kern_return_t vm_deallocate(vm_map_t t, vm_address_t at, vm_size_t size) { return munmap((void *)at, size) ? KERN_FAILURE : KERN_SUCCESS; }
#endif
enum { ERR_SUCCESS = 0 };
typedef unsigned int vm_inherit_t;
typedef int boolean_t;
#ifndef TRUE
#define TRUE 1
#define FALSE 0
#endif
#define VM_INHERIT_SHARE 0u
#define VM_INHERIT_COPY 1u
#define VM_INHERIT_NONE 2u
#define VM_INHERIT_DEFAULT VM_INHERIT_COPY
#define vm_page_size ((vm_size_t)getpagesize())
#define round_page(x) (((vm_size_t)(x) + vm_page_size - 1) & ~(vm_page_size - 1))
#define trunc_page(x) ((vm_size_t)(x) & ~(vm_page_size - 1))
/// Shows memory from vm_allocate at a second address too. Copies aren't supported.
static inline kern_return_t vm_remap(vm_map_t t, vm_address_t *at, vm_size_t size, vm_address_t mask, int flags, vm_map_t from, vm_address_t source, boolean_t copy, vm_prot_t *now, vm_prot_t *most, vm_inherit_t inherit) {
  if (copy) return KERN_FAILURE;
  // 1: may move. 2: exactly there. 0 as the old size leaves the first mapping in place.
  long p = flags & VM_FLAGS_ANYWHERE ? syscall(SYS_mremap, source, 0, size, 1) : syscall(SYS_mremap, source, 0, size, 3, *at);
  if (p == -1) return KERN_NO_SPACE;
  *at = (vm_address_t)p;
  if (now) *now = VM_PROT_READ | VM_PROT_WRITE;
  if (most) *most = VM_PROT_READ | VM_PROT_WRITE | VM_PROT_EXECUTE;
  return KERN_SUCCESS;
}
/// `maximum` limits later changes on Apple's systems and changes nothing by itself, as here.
static inline kern_return_t vm_protect(vm_map_t t, vm_address_t at, vm_size_t size, int maximum, vm_prot_t prot) {
  if (maximum) return KERN_SUCCESS;
  int p = (prot & VM_PROT_READ ? PROT_READ : 0) | (prot & VM_PROT_WRITE ? PROT_WRITE : 0) | (prot & VM_PROT_EXECUTE ? PROT_EXEC : 0);
  return mprotect((void *)at, size, p) ? KERN_FAILURE : KERN_SUCCESS;
}
// Tags name memory in Apple's tools. They stand where mmap takes a file, so here they mean none.
#define VM_MEMORY_COREGRAPHICS_DATA 54
#define VM_MAKE_TAG(tag) (-1)
#if __has_include(<SimDarwin/Darwin.h>)
// The custom Swift compiler has its own copy of the rest, as with <libkern/OSAtomic.h>.
#include <SimDarwin/Darwin.h>
#else
/// Nanoseconds.
static inline uint64_t mach_absolute_time(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return t.tv_sec * 1000000000ull + t.tv_nsec; }
static inline kern_return_t mach_timebase_info(mach_timebase_info_t i) { i->numer = i->denom = 1; return KERN_SUCCESS; }
// How much memory this program uses.
#include <stdio.h>
typedef int *task_info_t;
typedef unsigned int mach_msg_type_number_t, natural_t;
typedef struct { int seconds, microseconds; } time_value_t;
struct task_basic_info { int suspend_count; vm_size_t virtual_size, resident_size; time_value_t user_time, system_time; int policy; };
typedef struct task_basic_info task_basic_info_data_t;
#define TASK_BASIC_INFO 20
#define TASK_BASIC_INFO_COUNT (sizeof(struct task_basic_info) / sizeof(int))
static inline kern_return_t task_info(task_t t, unsigned flavor, task_info_t out, mach_msg_type_number_t *count) {
  if (flavor != TASK_BASIC_INFO || *count < TASK_BASIC_INFO_COUNT) return KERN_FAILURE;
  struct task_basic_info info = {0};
  unsigned long pages = 0, resident = 0;
  FILE *f = fopen("/proc/self/statm", "r");
  if (!f) return KERN_FAILURE;
  int n = fscanf(f, "%lu %lu", &pages, &resident);
  fclose(f);
  if (n != 2) return KERN_FAILURE;
  info.virtual_size = pages * getpagesize();
  info.resident_size = resident * getpagesize();
  *(struct task_basic_info *)out = info;
  return KERN_SUCCESS;
}
static inline const char *mach_error_string(kern_return_t e) { return e == KERN_SUCCESS ? "(os/kern) successful" : "(os/kern) failure"; }
#endif
