// Turns text into another script or form for CFStringTransform and applyingTransform, with the ICU that comes with Swift.
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include <_foundation_unicode/utrans.h>

// Gives back text of its own, or NULL when ICU doesn't know the transform.
uint16_t *sim_transform(const uint16_t *name, int32_t nameLength, int32_t reverse, const uint16_t *text, int32_t length, int32_t *newLength) {
  UErrorCode error = U_ZERO_ERROR;
  UTransliterator *t = utrans_openU((const UChar *)name, nameLength, reverse ? UTRANS_REVERSE : UTRANS_FORWARD, NULL, 0, NULL, &error);
  if (U_FAILURE(error)) return NULL;
  uint16_t *made = NULL;
  for (int32_t room = length * 2 + 64;; room = *newLength + 1) {
    int32_t limit = length;
    made = realloc(made, room * sizeof *made);
    memcpy(made, text, length * sizeof *text);
    *newLength = length; error = U_ZERO_ERROR;
    utrans_transUChars(t, (UChar *)made, newLength, room, 0, &limit, &error);
    if (error != U_BUFFER_OVERFLOW_ERROR) break;
  }
  utrans_close(t);
  if (U_FAILURE(error)) { free(made); return NULL; }
  return made;
}
