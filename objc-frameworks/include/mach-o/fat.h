#pragma once
// Files that hold a program for several processors. Their numbers have the highest byte first.
#include <mach/machine.h>
#include <libkern/OSByteOrder.h>
#define FAT_MAGIC 0xcafebabeu
#define FAT_CIGAM 0xbebafecau
#define FAT_MAGIC_64 0xcafebabfu
#define FAT_CIGAM_64 0xbfbafecau
struct fat_header { uint32_t magic, nfat_arch; };
struct fat_arch { cpu_type_t cputype; cpu_subtype_t cpusubtype; uint32_t offset, size, align; };
struct fat_arch_64 { cpu_type_t cputype; cpu_subtype_t cpusubtype; uint64_t offset, size; uint32_t align, reserved; };
