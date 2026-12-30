// How this library runs ffmpeg and ffprobe.
#pragma once
#include <sys/types.h>

/// Runs a program and returns the end of a pipe with its output, or -1.
__attribute__((visibility("hidden"))) int simsound_start_tool(const char *name, const char *const *arguments, pid_t *child);
/// What ffmpeg and ffprobe need to know to open a sound. Only files and the web, whatever a playlist in a downloaded file names.
/// `room` keeps the text that the arguments point to: 8 bytes more than the location. Returns the new number of arguments.
__attribute__((visibility("hidden"))) int simsound_add_input(const char **arguments, int n, const char *location, char *room);
