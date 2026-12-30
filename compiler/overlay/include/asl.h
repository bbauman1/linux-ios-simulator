#pragma once
// The old Apple System Log. Messages go to the app's error output, and there is no log to search: a search finds nothing.
#include <stdarg.h>
#include <stdio.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#define ASL_TYPE_MSG 0
#define ASL_TYPE_QUERY 1
#define ASL_TYPE_LIST 2
#define ASL_LEVEL_EMERG 0
#define ASL_LEVEL_ALERT 1
#define ASL_LEVEL_CRIT 2
#define ASL_LEVEL_ERR 3
#define ASL_LEVEL_WARNING 4
#define ASL_LEVEL_NOTICE 5
#define ASL_LEVEL_INFO 6
#define ASL_LEVEL_DEBUG 7
#define ASL_KEY_TIME "Time"
#define ASL_KEY_TIME_NSEC "TimeNanoSec"
#define ASL_KEY_HOST "Host"
#define ASL_KEY_SENDER "Sender"
#define ASL_KEY_FACILITY "Facility"
#define ASL_KEY_PID "PID"
#define ASL_KEY_UID "UID"
#define ASL_KEY_GID "GID"
#define ASL_KEY_LEVEL "Level"
#define ASL_KEY_MSG "Message"
#define ASL_KEY_READ_UID "ReadUID"
#define ASL_KEY_READ_GID "ReadGID"
#define ASL_KEY_MSG_ID "ASLMessageID"
#define ASL_QUERY_OP_EQUAL 0x0001
#define ASL_QUERY_OP_GREATER 0x0002
#define ASL_QUERY_OP_GREATER_EQUAL 0x0003
#define ASL_QUERY_OP_LESS 0x0004
#define ASL_QUERY_OP_LESS_EQUAL 0x0005
#define ASL_QUERY_OP_NOT_EQUAL 0x0006
#define ASL_QUERY_OP_TRUE 0x0007
#define ASL_QUERY_OP_CASEFOLD 0x0010
#define ASL_QUERY_OP_PREFIX 0x0020
#define ASL_QUERY_OP_SUFFIX 0x0040
#define ASL_QUERY_OP_SUBSTRING 0x0060
#define ASL_QUERY_OP_NUMERIC 0x0080
#define ASL_QUERY_OP_REGEX 0x0100
#define ASL_OPT_STDERR 0x00000001
#define ASL_OPT_NO_DELAY 0x00000002
#define ASL_OPT_NO_REMOTE 0x00000004
#define ASL_FILTER_MASK(level) (1 << (level))
#define ASL_FILTER_MASK_UPTO(level) ((1 << ((level) + 1)) - 1)

typedef struct SIMLogValue { struct SIMLogValue *next; char *key, *value; } SIMLogValue;
typedef struct __asl_object_s { SIMLogValue *values; } *asl_object_t;
typedef asl_object_t aslclient, aslmsg, aslresponse;

static inline asl_object_t asl_new(uint32_t type) { (void)type; return (asl_object_t)calloc(1, sizeof(struct __asl_object_s)); }
static inline asl_object_t asl_open(const char *name, const char *facility, uint32_t options) { (void)name; (void)facility; (void)options; return asl_new(0); }
static inline const char *asl_get(asl_object_t o, const char *key) {
  for (SIMLogValue *v = o ? o->values : NULL; v; v = v->next) if (!strcmp(v->key, key)) return v->value;
  return NULL;
}
static inline int asl_set(asl_object_t o, const char *key, const char *value) {
  if (!o || !key) return -1;
  char *copy = value ? strdup(value) : NULL;
  for (SIMLogValue *v = o->values; v; v = v->next) if (!strcmp(v->key, key)) { free(v->value); v->value = copy; return 0; }
  SIMLogValue *v = (SIMLogValue *)malloc(sizeof *v);
  v->next = o->values; v->key = strdup(key); v->value = copy; o->values = v;
  return 0;
}
static inline int asl_set_query(asl_object_t o, const char *key, const char *value, uint32_t op) { (void)op; return asl_set(o, key, value); }
static inline void asl_release(asl_object_t o) {
  if (!o) return;
  for (SIMLogValue *v = o->values, *next; v; v = next) { next = v->next; free(v->key); free(v->value); free(v); }
  free(o);
}
static inline void asl_free(asl_object_t o) { asl_release(o); }
static inline void asl_close(asl_object_t o) { asl_release(o); }
static inline int asl_set_filter(asl_object_t client, int filter) { (void)client; (void)filter; return 0xFF; }
static inline int asl_add_log_file(asl_object_t client, int file) { (void)client; (void)file; return 0; }
static inline int asl_send(asl_object_t client, asl_object_t message) {
  (void)client;
  const char *text = asl_get(message, ASL_KEY_MSG);
  if (text) fprintf(stderr, "%s\n", text);
  return 0;
}
static inline int asl_vlog(asl_object_t client, asl_object_t message, int level, const char *format, va_list values) {
  (void)client; (void)message; (void)level;
  vfprintf(stderr, format, values); fputc('\n', stderr);
  return 0;
}
__attribute__((format(printf, 4, 5))) static inline int asl_log(asl_object_t client, asl_object_t message, int level, const char *format, ...) {
  va_list values; va_start(values, format); int r = asl_vlog(client, message, level, format, values); va_end(values); return r;
}
static inline asl_object_t asl_search(asl_object_t client, asl_object_t query) { (void)client; (void)query; return NULL; }
static inline asl_object_t asl_next(asl_object_t found) { (void)found; return NULL; }
static inline asl_object_t aslresponse_next(asl_object_t found) { (void)found; return NULL; }
static inline void aslresponse_free(asl_object_t found) { asl_release(found); }
