// uuid(), uuid_str(X) and uuid_blob(X), which Apple's SQLite has as functions of SQL. scripts/sqlite.sh builds them into the library.
#include <ctype.h>
#include <string.h>
#include "sqlite3.h"

static void text(sqlite3_context *context, const unsigned char *bytes) {
  char out[37];
  sqlite3_snprintf(sizeof out, out, "%02x%02x%02x%02x-%02x%02x-%02x%02x-%02x%02x-%02x%02x%02x%02x%02x%02x", bytes[0], bytes[1], bytes[2], bytes[3], bytes[4],
                   bytes[5], bytes[6], bytes[7], bytes[8], bytes[9], bytes[10], bytes[11], bytes[12], bytes[13], bytes[14], bytes[15]);
  sqlite3_result_text(context, out, 36, SQLITE_TRANSIENT);
}

// 16 bytes as they are, or 32 hexadecimal digits with dashes between pairs and braces around them, or nothing.
static int parse(sqlite3_value *value, unsigned char *bytes) {
  if (sqlite3_value_type(value) == SQLITE_BLOB) {
    const void *blob = sqlite3_value_blob(value);
    if (sqlite3_value_bytes(value) != 16) return 0;
    memcpy(bytes, blob, 16);
    return 1;
  }
  const unsigned char *s = sqlite3_value_type(value) == SQLITE_TEXT ? sqlite3_value_text(value) : NULL;
  if (!s) return 0;
  int brace = *s == '{';
  s += brace;
  for (int i = 0; i < 16; i++) {
    if (i && *s == '-') s++;
    if (!isxdigit(s[0]) || !isxdigit(s[1])) return 0;
    for (int k = 0; k < 2; k++, s++) bytes[i] = (unsigned char)(bytes[i] << 4 | (isdigit(*s) ? *s - '0' : tolower(*s) - 'a' + 10));
  }
  if (brace && *s++ != '}') return 0;
  return *s == 0;
}

static void new_uuid(sqlite3_context *context, int count, sqlite3_value **values) {
  unsigned char bytes[16];
  sqlite3_randomness(16, bytes);
  bytes[6] = (bytes[6] & 0x0f) | 0x40; bytes[8] = (bytes[8] & 0x3f) | 0x80;
  text(context, bytes);
}
static void uuid_str(sqlite3_context *context, int count, sqlite3_value **values) {
  unsigned char bytes[16];
  if (parse(values[0], bytes)) text(context, bytes);
}
static void uuid_blob(sqlite3_context *context, int count, sqlite3_value **values) {
  unsigned char bytes[16];
  if (parse(values[0], bytes)) sqlite3_result_blob(context, bytes, 16, SQLITE_TRANSIENT);
}

static int add(sqlite3 *db, char **error, const void *api) {
  int always = SQLITE_UTF8 | SQLITE_INNOCUOUS;
  int result = sqlite3_create_function(db, "uuid", 0, always, 0, new_uuid, 0, 0);
  if (!result) result = sqlite3_create_function(db, "uuid_str", 1, always | SQLITE_DETERMINISTIC, 0, uuid_str, 0, 0);
  return result ? result : sqlite3_create_function(db, "uuid_blob", 1, always | SQLITE_DETERMINISTIC, 0, uuid_blob, 0, 0);
}
// SQLite calls this at the end of sqlite3_initialize().
int tapsim_sqlite_init(const char *unused) { return sqlite3_auto_extension((void (*)(void))add); }
