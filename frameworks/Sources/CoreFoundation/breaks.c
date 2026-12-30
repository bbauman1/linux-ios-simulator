// Finds words, sentences and lines for CFStringTokenizer, with the ICU that comes with Swift.
#include <stdint.h>
#include <_foundation_unicode/ubrk.h>

int32_t tapsim_cf_breaks(int32_t kind, const char *locale, const uint16_t *text, int32_t length, int32_t *ends, int32_t *kinds, int32_t capacity) {
  UErrorCode error = U_ZERO_ERROR;
  UBreakIterator *breaks = ubrk_open((UBreakIteratorType)kind, locale, (const UChar *)text, length, &error);
  if (U_FAILURE(error)) return 0;
  int32_t count = 0;
  for (int32_t end; count < capacity && (end = ubrk_next(breaks)) != UBRK_DONE; count++) { ends[count] = end; kinds[count] = ubrk_getRuleStatus(breaks); }
  ubrk_close(breaks);
  return count;
}
