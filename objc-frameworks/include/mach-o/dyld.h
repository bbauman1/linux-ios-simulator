#pragma once
// Apps look through the loaded images here, for example to see whether they are encrypted. On Linux none has Apple's format, so their headers are empty.
#include <mach-o/loader.h>
static inline const struct mach_header *_dyld_get_image_header(uint32_t index) {
  static const struct mach_header_64 empty = {0};
  return (const struct mach_header *)&empty;
}
#if __has_include(<SimDarwin/Darwin.h>)
#include <SimDarwin/Darwin.h>
#else
static inline uint32_t _dyld_image_count(void) { return 0; }
static inline intptr_t _dyld_get_image_vmaddr_slide(uint32_t index) { return 0; }
static inline const char *_dyld_get_image_name(uint32_t index) { return 0; }
#endif
