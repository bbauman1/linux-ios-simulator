#pragma once
// Attributes of files with the arguments they have on Apple's systems. Linux keeps those of apps under names that start with "user.".
#include <errno.h>
#include <stdio.h>
#include <string.h>
#include <sys/types.h>
#include <sys/xattr.h>
#ifndef __swift__  // Swift's Darwin module has them.
#define XATTR_NOFOLLOW 0x0001
#ifndef ENOATTR
#define ENOATTR ENODATA
#endif
static inline const char *SIMXattrName(const char *name, char *room) { snprintf(room, 256, "user.%s", name); return room; }
static inline ssize_t SIMGetXattr(const char *path, const char *name, void *value, size_t size, uint32_t position, int options) {
  char room[256];
  return options & XATTR_NOFOLLOW ? lgetxattr(path, SIMXattrName(name, room), value, size) : getxattr(path, SIMXattrName(name, room), value, size);
}
static inline int SIMSetXattr(const char *path, const char *name, const void *value, size_t size, uint32_t position, int options) {
  char room[256];
  int how = (options & 2 ? 1 : 0) | (options & 4 ? 2 : 0);  // create, replace
  return options & XATTR_NOFOLLOW ? lsetxattr(path, SIMXattrName(name, room), value, size, how) : setxattr(path, SIMXattrName(name, room), value, size, how);
}
static inline int SIMRemoveXattr(const char *path, const char *name, int options) {
  char room[256];
  return options & XATTR_NOFOLLOW ? lremovexattr(path, SIMXattrName(name, room)) : removexattr(path, SIMXattrName(name, room));
}
static inline ssize_t SIMListXattr(const char *path, char *names, size_t size, int options) {
  char all[65536];
  ssize_t n = options & XATTR_NOFOLLOW ? llistxattr(path, all, sizeof all) : listxattr(path, all, sizeof all), used = 0;
  if (n < 0) return n;
  for (char *p = all; p < all + n; p += strlen(p) + 1) {
    if (strncmp(p, "user.", 5)) continue;
    size_t length = strlen(p + 5) + 1;
    if (names) { if (used + length > size) { errno = ERANGE; return -1; } memcpy(names + used, p + 5, length); }
    used += length;
  }
  return used;
}
#define getxattr SIMGetXattr
#define setxattr SIMSetXattr
#define removexattr SIMRemoveXattr
#define listxattr SIMListXattr
#undef XATTR_CREATE
#undef XATTR_REPLACE
#define XATTR_CREATE 0x0002
#define XATTR_REPLACE 0x0004
#endif
