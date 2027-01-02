#pragma once
#include <mach-o/loader.h>
#include <stddef.h>
#define CPU_ARCH_ABI64 0x01000000
#define CPU_TYPE_X86 7
#define CPU_TYPE_X86_64 (CPU_TYPE_X86 | CPU_ARCH_ABI64)
#define CPU_TYPE_ARM 12
#define CPU_TYPE_ARM64 (CPU_TYPE_ARM | CPU_ARCH_ABI64)
typedef struct { const char *name; cpu_type_t cputype; cpu_subtype_t cpusubtype; int byteorder; const char *description; } NXArchInfo;
static inline const NXArchInfo *NXGetArchInfoFromCpuType(cpu_type_t type, cpu_subtype_t subtype) {
  static const NXArchInfo all[] = {{"x86_64", CPU_TYPE_X86_64, 3, 1, "Intel x86-64"}, {"arm64", CPU_TYPE_ARM64, 0, 1, "ARM64"}, {"arm64e", CPU_TYPE_ARM64, 2, 1, "ARM64E"}, {"armv7", CPU_TYPE_ARM, 9, 1, "arm v7"}};
  for (size_t i = 0; i < sizeof all / sizeof *all; i++)
    if (all[i].cputype == type && (all[i].cpusubtype == (subtype & 0xffffff) || subtype == -1)) return &all[i];
  return NULL;
}
