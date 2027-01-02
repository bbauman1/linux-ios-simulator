#pragma once
// How Apple's programs are laid out. Apps read their own file with these. On Linux it has another format, so they find nothing in it.
#include <stdint.h>
typedef int32_t cpu_type_t, cpu_subtype_t;
struct mach_header { uint32_t magic; int32_t cputype, cpusubtype; uint32_t filetype, ncmds, sizeofcmds, flags; };
struct mach_header_64 { uint32_t magic; int32_t cputype, cpusubtype; uint32_t filetype, ncmds, sizeofcmds, flags, reserved; };
struct load_command { uint32_t cmd, cmdsize; };
struct segment_command { uint32_t cmd, cmdsize; char segname[16]; uint32_t vmaddr, vmsize, fileoff, filesize; int32_t maxprot, initprot; uint32_t nsects, flags; };
struct segment_command_64 { uint32_t cmd, cmdsize; char segname[16]; uint64_t vmaddr, vmsize, fileoff, filesize; int32_t maxprot, initprot; uint32_t nsects, flags; };
struct encryption_info_command { uint32_t cmd, cmdsize, cryptoff, cryptsize, cryptid; };
struct encryption_info_command_64 { uint32_t cmd, cmdsize, cryptoff, cryptsize, cryptid, pad; };
#define LC_SEGMENT 0x1
#define LC_SEGMENT_64 0x19
#define LC_ENCRYPTION_INFO 0x21
#define LC_ENCRYPTION_INFO_64 0x2C
enum { MH_EXECUTE = 2, MH_DYLIB = 6 };
#define MH_MAGIC 0xfeedfaceu
#define MH_MAGIC_64 0xfeedfacfu
#define MH_CIGAM 0xcefaedfeu
#define MH_CIGAM_64 0xcffaedfeu
#define LC_SYMTAB 0x2
#define LC_UUID 0x1b
#define LC_CODE_SIGNATURE 0x1d
struct uuid_command { uint32_t cmd, cmdsize; uint8_t uuid[16]; };
struct linkedit_data_command { uint32_t cmd, cmdsize, dataoff, datasize; };
struct symtab_command { uint32_t cmd, cmdsize, symoff, nsyms, stroff, strsize; };
