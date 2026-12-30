#include "statfs.h"
#include <sys/stat.h>
int64_t sim_st_size(const void *s) { return ((const struct stat *)s)->st_size; }
int64_t sim_st_blocks(const void *s) { return ((const struct stat *)s)->st_blocks; }
uint64_t sim_st_dev(const void *s) { return ((const struct stat *)s)->st_dev; }
uint64_t sim_st_ino(const void *s) { return ((const struct stat *)s)->st_ino; }
uint32_t sim_st_mode(const void *s) { return ((const struct stat *)s)->st_mode; }
void sim_set_st_size(void *s, int64_t value) { ((struct stat *)s)->st_size = value; }
void sim_set_st_mode(void *s, uint32_t value) { ((struct stat *)s)->st_mode = value; }
