#pragma once
#include_next <sys/xattr.h>
#include <stdint.h>
// Apple's functions take a position and options, Linux's don't. The number of arguments tells which one the code means, because
// packages may hold code for both systems. XATTR_CREATE and XATTR_REPLACE have Apple's values here.
#undef XATTR_CREATE
#undef XATTR_REPLACE
#undef XATTR_NOFOLLOW
#undef ENOATTR
#define XATTR_NOFOLLOW 1
#define XATTR_CREATE 2
#define XATTR_REPLACE 4
#define XATTR_MAXNAMELEN 127
#define ENOATTR ENODATA
#ifdef __cplusplus
extern "C" {
#endif
ssize_t sim_getxattr(const char *path, int file, const char *name, void *value, size_t size, uint32_t position, int options);
int sim_setxattr(const char *path, int file, const char *name, const void *value, size_t size, uint32_t position, int options);
int sim_removexattr(const char *path, int file, const char *name, int options);
ssize_t sim_listxattr(const char *path, int file, char *names, size_t size, int options);
#ifdef __cplusplus
}
#endif
#define SIM_XATTR_PICK(a, b, c, d, e, f, name, ...) name
#define SIM_GET4(p, n, v, s) (getxattr)(p, n, v, s)
#define SIM_GET6(p, n, v, s, at, o) sim_getxattr(p, -1, n, v, s, at, o)
#define SIM_FGET4(p, n, v, s) (fgetxattr)(p, n, v, s)
#define SIM_FGET6(p, n, v, s, at, o) sim_getxattr(0, p, n, v, s, at, o)
#define SIM_SET5(p, n, v, s, o) (setxattr)(p, n, v, s, (o) >> 1)
#define SIM_SET6(p, n, v, s, at, o) sim_setxattr(p, -1, n, v, s, at, o)
#define SIM_FSET5(p, n, v, s, o) (fsetxattr)(p, n, v, s, (o) >> 1)
#define SIM_FSET6(p, n, v, s, at, o) sim_setxattr(0, p, n, v, s, at, o)
#define SIM_REMOVE2(p, n) (removexattr)(p, n)
#define SIM_REMOVE3(p, n, o) sim_removexattr(p, -1, n, o)
#define SIM_FREMOVE2(p, n) (fremovexattr)(p, n)
#define SIM_FREMOVE3(p, n, o) sim_removexattr(0, p, n, o)
#define SIM_LIST3(p, v, s) (listxattr)(p, v, s)
#define SIM_LIST4(p, v, s, o) sim_listxattr(p, -1, v, s, o)
#define SIM_FLIST3(p, v, s) (flistxattr)(p, v, s)
#define SIM_FLIST4(p, v, s, o) sim_listxattr(0, p, v, s, o)
#define getxattr(...) SIM_XATTR_PICK(__VA_ARGS__, SIM_GET6, 0, SIM_GET4, 0, 0, 0)(__VA_ARGS__)
#define fgetxattr(...) SIM_XATTR_PICK(__VA_ARGS__, SIM_FGET6, 0, SIM_FGET4, 0, 0, 0)(__VA_ARGS__)
#define setxattr(...) SIM_XATTR_PICK(__VA_ARGS__, SIM_SET6, SIM_SET5, 0, 0, 0, 0)(__VA_ARGS__)
#define fsetxattr(...) SIM_XATTR_PICK(__VA_ARGS__, SIM_FSET6, SIM_FSET5, 0, 0, 0, 0)(__VA_ARGS__)
#define removexattr(...) SIM_XATTR_PICK(__VA_ARGS__, 0, 0, 0, SIM_REMOVE3, SIM_REMOVE2, 0)(__VA_ARGS__)
#define fremovexattr(...) SIM_XATTR_PICK(__VA_ARGS__, 0, 0, 0, SIM_FREMOVE3, SIM_FREMOVE2, 0)(__VA_ARGS__)
#define listxattr(...) SIM_XATTR_PICK(__VA_ARGS__, 0, 0, SIM_LIST4, SIM_LIST3, 0, 0)(__VA_ARGS__)
#define flistxattr(...) SIM_XATTR_PICK(__VA_ARGS__, 0, 0, SIM_FLIST4, SIM_FLIST3, 0, 0)(__VA_ARGS__)
