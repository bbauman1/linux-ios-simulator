#pragma once
#include <stddef.h>
/// How much more memory the app may use before iOS ends it. 0, as in the simulator, where nothing limits it.
static inline size_t os_proc_available_memory(void) { return 0; }
