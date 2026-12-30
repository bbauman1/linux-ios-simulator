#include "localized.h"
#include <stdlib.h>
#include <string.h>
#if __has_include(<_foundation_unicode/unumberformatter.h>)   // the ICU inside Swift's Foundation
#include <_foundation_unicode/ubrk.h>
#include <_foundation_unicode/ulistformatter.h>
#include <_foundation_unicode/unum.h>
#include <_foundation_unicode/unumberformatter.h>
#include <_foundation_unicode/upluralrules.h>
#include <_foundation_unicode/ureldatefmt.h>
#include <_foundation_unicode/ustring.h>
#else
#include <unicode/ubrk.h>
#include <unicode/ulistformatter.h>
#include <unicode/unum.h>
#include <unicode/unumberformatter.h>
#include <unicode/upluralrules.h>
#include <unicode/ureldatefmt.h>
#include <unicode/ustring.h>
#endif

enum { room = 1024 };
static char *utf8(const UChar *text, int32_t length, UErrorCode *error) {
  if (U_FAILURE(*error)) return NULL;
  char *result = malloc((size_t)length * 3 + 1);
  if (!result) return NULL;
  int32_t used = 0;
  u_strToUTF8(result, length * 3 + 1, &used, text, length, error);
  if (U_FAILURE(*error)) { free(result); return NULL; }
  result[used] = 0;
  return result;
}

char *sim_number(const char *skeleton, const char *locale, double value) {
  UErrorCode error = U_ZERO_ERROR;
  UChar pattern[256], text[room];
  int32_t length = 0;
  u_strFromUTF8(pattern, 256, &length, skeleton, -1, &error);
  UNumberFormatter *formatter = unumf_openForSkeletonAndLocale(pattern, length, locale, &error);
  UFormattedNumber *number = unumf_openResult(&error);
  unumf_formatDouble(formatter, value, number, &error);
  length = unumf_resultToString(number, text, room, &error);
  unumf_closeResult(number);
  unumf_close(formatter);
  return utf8(text, length, &error);
}
char *sim_spelled(const char *locale, double value) {
  UErrorCode error = U_ZERO_ERROR;
  UChar text[room];
  UNumberFormat *formatter = unum_open(UNUM_SPELLOUT, NULL, 0, locale, NULL, &error);
  if (U_FAILURE(error)) return NULL;
  int32_t length = unum_formatDouble(formatter, value, text, room, NULL, &error);
  unum_close(formatter);
  return utf8(text, length, &error);
}
char *sim_list(const char *locale, int type, int width, const char *const *items, size_t count) {
  static const UListFormatterType types[] = { ULISTFMT_TYPE_AND, ULISTFMT_TYPE_OR, ULISTFMT_TYPE_UNITS };
  static const UListFormatterWidth widths[] = { ULISTFMT_WIDTH_WIDE, ULISTFMT_WIDTH_SHORT, ULISTFMT_WIDTH_NARROW };
  UErrorCode error = U_ZERO_ERROR;
  UChar **texts = calloc(count + 1, sizeof *texts);
  int32_t *lengths = calloc(count + 1, sizeof *lengths), total = 64;
  for (size_t i = 0; i < count; i++) {
    int32_t bytes = (int32_t)strlen(items[i]);
    texts[i] = malloc(((size_t)bytes + 1) * sizeof(UChar));
    u_strFromUTF8(texts[i], bytes + 1, &lengths[i], items[i], bytes, &error);
    total += lengths[i] + 32;
  }
  UChar *text = malloc((size_t)total * sizeof(UChar));
  UListFormatter *formatter = ulistfmt_openForType(locale, types[type], widths[width], &error);
  int32_t length = U_FAILURE(error) ? 0 : ulistfmt_format(formatter, (const UChar *const *)texts, lengths, (int32_t)count, text, total, &error);
  char *result = utf8(text, length, &error);
  if (formatter) ulistfmt_close(formatter);
  for (size_t i = 0; i < count; i++) free(texts[i]);
  free(texts); free(lengths); free(text);
  return result;
}

static const UDateRelativeDateTimeFormatterStyle styles[] = { UDAT_STYLE_LONG, UDAT_STYLE_SHORT, UDAT_STYLE_NARROW };
char *sim_relative(const char *locale, int width, bool named, double offset, int unit) {
  static const URelativeDateTimeUnit units[] = { UDAT_REL_UNIT_YEAR, UDAT_REL_UNIT_QUARTER, UDAT_REL_UNIT_MONTH, UDAT_REL_UNIT_WEEK,
                                                  UDAT_REL_UNIT_DAY, UDAT_REL_UNIT_HOUR, UDAT_REL_UNIT_MINUTE, UDAT_REL_UNIT_SECOND };
  UErrorCode error = U_ZERO_ERROR;
  UChar text[room];
  URelativeDateTimeFormatter *formatter = ureldatefmt_open(locale, NULL, styles[width], UDISPCTX_CAPITALIZATION_NONE, &error);
  if (U_FAILURE(error)) return NULL;
  int32_t length = named ? ureldatefmt_format(formatter, offset, units[unit], text, room, &error)
                         : ureldatefmt_formatNumeric(formatter, offset, units[unit], text, room, &error);
  ureldatefmt_close(formatter);
  return utf8(text, length, &error);
}
char *sim_now(const char *locale, int width) { return sim_relative(locale, width, true, 0, 7); }

char *sim_plural(const char *locale, double value) {
  UErrorCode error = U_ZERO_ERROR;
  UChar text[32];
  UPluralRules *rules = uplrules_open(locale, &error);
  if (U_FAILURE(error)) return NULL;
  int32_t length = uplrules_select(rules, value, text, 32, &error);
  uplrules_close(rules);
  return utf8(text, length, &error);
}

int32_t sim_add32(int32_t amount, volatile int32_t *value) { return __atomic_add_fetch(value, amount, __ATOMIC_SEQ_CST); }
int64_t sim_add64(int64_t amount, volatile int64_t *value) { return __atomic_add_fetch(value, amount, __ATOMIC_SEQ_CST); }
bool sim_swap32(int32_t old, int32_t new_value, volatile int32_t *value) { return __atomic_compare_exchange_n(value, &old, new_value, false, __ATOMIC_SEQ_CST, __ATOMIC_SEQ_CST); }
bool sim_swap64(int64_t old, int64_t new_value, volatile int64_t *value) { return __atomic_compare_exchange_n(value, &old, new_value, false, __ATOMIC_SEQ_CST, __ATOMIC_SEQ_CST); }

int32_t sim_text_breaks(bool words, const uint16_t *text, int32_t length, int32_t *ends, int32_t *kinds, int32_t capacity) {
  UErrorCode error = U_ZERO_ERROR;
  UBreakIterator *breaks = ubrk_open(words ? UBRK_WORD : UBRK_SENTENCE, "en", (const UChar *)text, length, &error);
  if (U_FAILURE(error)) return 0;
  int32_t count = 0;
  for (int32_t end; (end = ubrk_next(breaks)) != UBRK_DONE && count < capacity; count++) { ends[count] = end; kinds[count] = ubrk_getRuleStatus(breaks); }
  ubrk_close(breaks);
  return count;
}

#ifndef SIM_GNUSTEP_FOUNDATION  // DefaultsChanges.swift patches stock Swift's UserDefaults, which the custom compiler doesn't use
extern void sim_watch_defaults(void);
void tapsim_fix_methods(void);  // MethodFixes.swift
void tapsim_fix_data(void);  // FastData.swift
__attribute__((constructor)) static void loaded(void) { sim_watch_defaults(); tapsim_fix_methods(); tapsim_fix_data(); }
int sim_quiet(int change) { static _Thread_local int depth; return depth += change; }
#endif
