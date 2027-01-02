#pragma once
// Names for kinds of processors
#include <mach-o/fat.h>
#include <string.h>
enum NXByteOrder { NX_UnknownByteOrder, NX_LittleEndian, NX_BigEndian };
typedef struct { const char *name; cpu_type_t cputype; cpu_subtype_t cpusubtype; enum NXByteOrder byteorder; const char *description; } NXArchInfo;
static inline const NXArchInfo *NXGetAllArchInfos(void) {
  static const NXArchInfo all[] = {
    {"x86_64", CPU_TYPE_X86_64, CPU_SUBTYPE_X86_64_ALL, NX_LittleEndian, "Intel x86-64"}, {"x86_64h", CPU_TYPE_X86_64, CPU_SUBTYPE_X86_64_H, NX_LittleEndian, "Intel x86-64h Haswell"},
    {"i386", CPU_TYPE_I386, CPU_SUBTYPE_I386_ALL, NX_LittleEndian, "Intel 80x86"}, {"arm64", CPU_TYPE_ARM64, CPU_SUBTYPE_ARM64_ALL, NX_LittleEndian, "ARM64"},
    {"arm64e", CPU_TYPE_ARM64, CPU_SUBTYPE_ARM64E, NX_LittleEndian, "ARM64e"}, {"armv7", CPU_TYPE_ARM, CPU_SUBTYPE_ARM_V7, NX_LittleEndian, "arm v7"},
    {"armv7s", CPU_TYPE_ARM, CPU_SUBTYPE_ARM_V7S, NX_LittleEndian, "arm v7s"}, {0},
  };
  return all;
}
static inline const NXArchInfo *NXGetArchInfoFromName(const char *name) {
  for (const NXArchInfo *a = NXGetAllArchInfos(); a->name; a++) if (!strcmp(a->name, name)) return a;
  return 0;
}
static inline const NXArchInfo *NXGetArchInfoFromCpuType(cpu_type_t type, cpu_subtype_t subtype) {
  for (const NXArchInfo *a = NXGetAllArchInfos(); a->name; a++)
    if (a->cputype == type && (subtype == CPU_SUBTYPE_ANY || a->cpusubtype == (cpu_subtype_t)(subtype & ~CPU_SUBTYPE_MASK))) return a;
  return 0;
}
static inline const NXArchInfo *NXGetLocalArchInfo(void) {
#if defined(__aarch64__)
  return NXGetArchInfoFromName("arm64");
#else
  return NXGetArchInfoFromName("x86_64");
#endif
}
static inline struct fat_arch *NXFindBestFatArch(cpu_type_t type, cpu_subtype_t subtype, struct fat_arch *all, uint32_t count) {
  struct fat_arch *near = 0;
  for (uint32_t i = 0; i < count; i++) if (all[i].cputype == type) { if (all[i].cpusubtype == subtype) return &all[i]; if (!near) near = &all[i]; }
  return near;
}
