#pragma once
// Apps look through the loaded images here, for example to see whether they are encrypted. On Linux none has Apple's format, so their headers are empty.
#include <stdint.h>
struct mach_header { uint32_t magic; int32_t cputype, cpusubtype; uint32_t filetype, ncmds, sizeofcmds, flags; };
struct mach_header_64 { uint32_t magic; int32_t cputype, cpusubtype; uint32_t filetype, ncmds, sizeofcmds, flags, reserved; };
struct load_command { uint32_t cmd, cmdsize; };
struct segment_command { uint32_t cmd, cmdsize; char segname[16]; uint32_t vmaddr, vmsize, fileoff, filesize; int32_t maxprot, initprot; uint32_t nsects, flags; };
struct segment_command_64 { uint32_t cmd, cmdsize; char segname[16]; uint64_t vmaddr, vmsize, fileoff, filesize; int32_t maxprot, initprot; uint32_t nsects, flags; };
struct uuid_command { uint32_t cmd, cmdsize; uint8_t uuid[16]; };
struct encryption_info_command { uint32_t cmd, cmdsize, cryptoff, cryptsize, cryptid; };
struct encryption_info_command_64 { uint32_t cmd, cmdsize, cryptoff, cryptsize, cryptid, pad; };
#define LC_SEGMENT 0x1
#define LC_SEGMENT_64 0x19
#define LC_UUID 0x1b
#define LC_ENCRYPTION_INFO 0x21
#define LC_ENCRYPTION_INFO_64 0x2C
enum { MH_EXECUTE = 2, MH_DYLIB = 6 };
#define MH_MAGIC 0xfeedfaceu
#define MH_MAGIC_64 0xfeedfacfu
#define MH_CIGAM 0xcefaedfeu
#define MH_CIGAM_64 0xcffaedfeu
static inline const struct mach_header *_dyld_get_image_header(uint32_t index) {
  static const struct mach_header_64 empty;
  return (const struct mach_header *)&empty;
}
#if __has_include(<SimDarwin/Darwin.h>)
#include <SimDarwin/Darwin.h>
#else
static inline uint32_t _dyld_image_count(void) { return 0; }
static inline intptr_t _dyld_get_image_vmaddr_slide(uint32_t index) { return 0; }
static inline const char *_dyld_get_image_name(uint32_t index) { return 0; }
#endif
