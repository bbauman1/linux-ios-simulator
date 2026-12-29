#pragma once
// The few Mach calls that apps use for memory and clocks.
#include <stdbool.h>
#include <stdint.h>
#include <sys/mman.h>
#include <time.h>
#include <unistd.h>
typedef int kern_return_t;
typedef unsigned int mach_port_t, vm_map_t, task_t;
typedef int vm_prot_t;
typedef uintptr_t vm_address_t, vm_size_t, mach_vm_address_t, mach_vm_size_t;
typedef struct { uint32_t numer, denom; } mach_timebase_info_data_t, *mach_timebase_info_t;
enum { KERN_SUCCESS = 0, KERN_NO_SPACE = 3, KERN_FAILURE = 5 };
enum { VM_PROT_NONE = 0, VM_PROT_READ = 1, VM_PROT_WRITE = 2, VM_PROT_EXECUTE = 4, VM_FLAGS_ANYWHERE = 1 };
static inline mach_port_t mach_task_self(void) { return 1; }
static inline kern_return_t vm_allocate(vm_map_t t, vm_address_t *at, vm_size_t size, int flags) {
  void *p = mmap(NULL, size, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANONYMOUS, -1, 0);
  if (p == MAP_FAILED) return KERN_NO_SPACE;
  *at = (vm_address_t)p;
  return KERN_SUCCESS;
}
static inline kern_return_t vm_deallocate(vm_map_t t, vm_address_t at, vm_size_t size) { return munmap((void *)at, size) ? KERN_FAILURE : KERN_SUCCESS; }
/// `maximum` limits later changes on Apple's systems and changes nothing by itself, as here.
static inline kern_return_t vm_protect(vm_map_t t, vm_address_t at, vm_size_t size, int maximum, vm_prot_t prot) {
  if (maximum) return KERN_SUCCESS;
  int p = (prot & VM_PROT_READ ? PROT_READ : 0) | (prot & VM_PROT_WRITE ? PROT_WRITE : 0) | (prot & VM_PROT_EXECUTE ? PROT_EXEC : 0);
  return mprotect((void *)at, size, p) ? KERN_FAILURE : KERN_SUCCESS;
}
// Tags name memory in Apple's tools. They stand where mmap takes a file, so here they mean none.
#define VM_MEMORY_COREGRAPHICS_DATA 54
#define VM_MAKE_TAG(tag) (-1)
/// Nanoseconds.
static inline uint64_t mach_absolute_time(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return t.tv_sec * 1000000000ull + t.tv_nsec; }
static inline kern_return_t mach_timebase_info(mach_timebase_info_t i) { i->numer = i->denom = 1; return KERN_SUCCESS; }
