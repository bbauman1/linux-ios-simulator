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
// Atomic counters, for the old OSAtomic functions.
#include <stdint.h>
int32_t sim_add32(int32_t amount, volatile int32_t *value);
int64_t sim_add64(int64_t amount, volatile int64_t *value);
bool sim_swap32(int32_t old, int32_t new_value, volatile int32_t *value);
bool sim_swap64(int64_t old, int64_t new_value, volatile int64_t *value);
// Where the words (with what is between them) or sentences of a text end, and ICU's kind for each: from 100 a number, from 200 a word.
int32_t sim_text_breaks(bool words, const uint16_t *text, int32_t length, int32_t *ends, int32_t *kinds, int32_t capacity);
// Counts per thread how many changes of UserDefaults are under way that tell about themselves at their end.
int sim_quiet(int change);
