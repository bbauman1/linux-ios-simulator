#pragma once
// Parts of a program in Apple's format. None is loaded here, so none is found.
#include <mach-o/loader.h>
static inline char *getsectdatafromheader(const struct mach_header *header, const char *segment, const char *section, uint32_t *size) { if (size) *size = 0; return 0; }
static inline char *getsectdatafromheader_64(const struct mach_header_64 *header, const char *segment, const char *section, uint64_t *size) { if (size) *size = 0; return 0; }
static inline uint8_t *getsectiondata(const struct mach_header_64 *header, const char *segment, const char *section, unsigned long *size) { if (size) *size = 0; return 0; }
static inline uint8_t *getsegmentdata(const struct mach_header_64 *header, const char *segment, unsigned long *size) { if (size) *size = 0; return 0; }
static inline const struct section *getsectbyname(const char *segment, const char *section) { return 0; }
