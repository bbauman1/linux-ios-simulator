#pragma once
// The path of an open file, which Apple's systems give by fcntl.
#include <fcntl.h>
#include <limits.h>
#include <stdarg.h>
#include <stdio.h>
#include <unistd.h>
#if !defined __swift__ && !defined F_GETPATH  // Swift's Darwin module has it.
#define F_GETPATH 50
__attribute__((__unused__)) static int SIMFcntl(int file, int command, ...) {
  va_list more; va_start(more, command); void *value = va_arg(more, void *); va_end(more);
  if (command != F_GETPATH) return fcntl(file, command, value);
  char link[32], path[PATH_MAX]; snprintf(link, sizeof link, "/proc/self/fd/%d", file);
  ssize_t length = readlink(link, path, sizeof path - 1);
  if (length < 0) return -1;
  path[length] = 0;
  snprintf((char *)value, 1024, "%s", path);  // Apple's MAXPATHLEN
  return 0;
}
#define fcntl(file, ...) SIMFcntl(file, __VA_ARGS__)
#endif
