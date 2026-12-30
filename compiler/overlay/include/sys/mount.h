#pragma once
#if defined(__OBJC__) && !defined(__swift__)
#import <Foundation/Foundation.h>
#endif
#include_next <sys/mount.h>
#include <mntent.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/statfs.h>
// Apple's statfs also tells where a file system is mounted. Linux keeps that in a list of its own.
#define MNT_WAIT 1
#define MNT_NOWAIT 2
struct sim_statfs {
  uint32_t f_bsize; int32_t f_iosize;
  uint64_t f_blocks, f_bfree, f_bavail, f_files, f_ffree;
  fsid_t f_fsid; uid_t f_owner; uint32_t f_type, f_flags, f_fssubtype;
  char f_fstypename[16], f_mntonname[1024], f_mntfromname[1024];
};
#ifdef __cplusplus
extern "C" {
#endif
static inline int sim_fill_statfs(const char *path, struct sim_statfs *to) {
  struct statfs s;
  if (statfs(path, &s) != 0) return -1;
  memset(to, 0, sizeof *to);
  to->f_bsize = (uint32_t)s.f_bsize; to->f_iosize = 1 << 20;
  to->f_blocks = s.f_blocks; to->f_bfree = s.f_bfree; to->f_bavail = s.f_bavail; to->f_files = s.f_files; to->f_ffree = s.f_ffree;
  to->f_fsid = s.f_fsid; to->f_type = (uint32_t)s.f_type; to->f_flags = (uint32_t)s.f_flags;
  return 0;
}
/// The file systems that are mounted. As on Apple's systems, the list belongs to the function and lasts until its next call.
static inline int sim_getmntinfo(struct sim_statfs **list, int flags) {
  static struct sim_statfs *kept;
  int count = 0;
  FILE *file = setmntent("/proc/self/mounts", "r");
  (void)flags;
  if (!file) return 0;
  for (struct mntent *m; (m = getmntent(file));) {
    struct sim_statfs one;
    if (sim_fill_statfs(m->mnt_dir, &one) != 0) continue;
    snprintf(one.f_fstypename, sizeof one.f_fstypename, "%s", m->mnt_type);
    snprintf(one.f_mntonname, sizeof one.f_mntonname, "%s", m->mnt_dir);
    snprintf(one.f_mntfromname, sizeof one.f_mntfromname, "%s", m->mnt_fsname);
    struct sim_statfs *more = (struct sim_statfs *)realloc(kept, (size_t)(count + 1) * sizeof one);
    if (!more) break;
    kept = more; kept[count++] = one;
  }
  endmntent(file);
  *list = kept;
  return count;
}
/// The file system that holds a file: the longest place in the list that the path starts with.
static inline int sim_statfs(const char *path, struct sim_statfs *to) {
  char *full = realpath(path, NULL);
  if (!full) return -1;
  int result = sim_fill_statfs(full, to);
  struct sim_statfs *list; size_t best = 0;
  for (int i = 0, n = result == 0 ? sim_getmntinfo(&list, 0) : 0; i < n; i++) {
    size_t length = strlen(list[i].f_mntonname);
    int isRoot = length == 1;
    if (length < best || (!isRoot && (strncmp(full, list[i].f_mntonname, length) != 0 || (full[length] && full[length] != '/')))) continue;
    best = length; int32_t size = to->f_iosize; *to = list[i]; to->f_iosize = size;
  }
  free(full);
  return result;
}
#ifdef __cplusplus
}
#endif
#ifndef __swift__  // Swift's Darwin module has its own.
#define statfs sim_statfs
#define getmntinfo sim_getmntinfo
#endif
// This header brings glibc's macro, and Apple's code uses the name for _Nonnull. See Foundation/AppleNames.h.
#if defined(__OBJC__) && !defined(__swift__)
#undef __nonnull
#define __nonnull _Nonnull
#endif
