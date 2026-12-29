// Text in the user's language, from ICU. Every function returns UTF-8 that the caller frees, or NULL.
#pragma once
#include <stdbool.h>
#include <stddef.h>
char *sim_number(const char *skeleton, const char *locale, double value);
char *sim_spelled(const char *locale, double value);
enum { sim_list_and, sim_list_or, sim_list_units };
enum { sim_wide, sim_short, sim_narrow };
char *sim_list(const char *locale, int type, int width, const char *const *items, size_t count);
// unit: 0 year, 1 quarter, 2 month, 3 week, 4 day, 5 hour, 6 minute, 7 second
char *sim_relative(const char *locale, int width, bool named, double offset, int unit);
char *sim_now(const char *locale, int width);
// The plural category of a number: "one", "few", "other" and so on.
char *sim_plural(const char *locale, double value);
