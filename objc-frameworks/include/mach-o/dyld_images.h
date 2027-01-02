// What dyld tells debuggers about a loaded library. Nothing fills it in here.
#pragma once
#include <mach-o/dyld.h>
struct dyld_image_info { const struct mach_header *imageLoadAddress; const char *imageFilePath; uintptr_t imageFileModDate; };
