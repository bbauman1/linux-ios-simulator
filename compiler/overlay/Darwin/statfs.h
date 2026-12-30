// Headers that glibc's own Swift module leaves out, and the fields of its struct stat, which Files.swift shows with Apple's types.
// The struct comes as a plain pointer: including <sys/stat.h> here would give Swift a second S_IFDIR next to glibc's.
#pragma once
#include <stdint.h>
#include <sys/sendfile.h>
#include <sys/statfs.h>
int64_t sim_st_size(const void *s);
int64_t sim_st_blocks(const void *s);
uint64_t sim_st_dev(const void *s);
uint64_t sim_st_ino(const void *s);
uint32_t sim_st_mode(const void *s);
void sim_set_st_size(void *s, int64_t value);
void sim_set_st_mode(void *s, uint32_t value);
