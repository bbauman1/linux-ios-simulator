#pragma once
// The app's own header in Apple's format, which an ELF file doesn't have.
#include <mach-o/loader.h>
static const struct mach_header_64 _mh_execute_header = {0};
