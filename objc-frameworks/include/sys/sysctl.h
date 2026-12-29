// sysctlbyname for the few names that apps ask about: hw.machine, hw.model, hw.ncpu, hw.memsize, kern.osversion.
#pragma once
#include <stddef.h>
#ifdef __cplusplus
extern "C" {
#endif
/// Fails with ENOENT for every other name. Values can't be set.
int sysctlbyname(const char *name, void *old, size_t *oldLength, void *new_, size_t newLength);
#ifdef __cplusplus
}
#endif
