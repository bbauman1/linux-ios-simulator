#pragma once
#include <stddef.h>

#ifdef __cplusplus
extern "C" {
#endif
/// How many more bytes the app may use. iOS ends an app that uses more than its share. Here it is what the machine has left.
size_t os_proc_available_memory(void);
#ifdef __cplusplus
}
#endif
