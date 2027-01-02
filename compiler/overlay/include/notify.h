#pragma once
// Darwin's notifications by name, in the app and between it and its widgets. Foundation takes them to other programs.
#include <dispatch/dispatch.h>
#include <pthread.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#define NOTIFY_STATUS_OK 0
#define NOTIFY_STATUS_INVALID_NAME 1
#define NOTIFY_STATUS_INVALID_TOKEN 2
#define NOTIFY_STATUS_FAILED 1000000
#define NOTIFY_TOKEN_INVALID -1
#ifdef __cplusplus
extern "C" {
#endif
typedef void (^notify_handler_t)(int token);
typedef struct SIMNotifyEntry { struct SIMNotifyEntry *next; char *name; int token, posted; uint64_t state; void *queue, *block; } SIMNotifyEntry;
// One of each in the whole app, whichever files use them
__attribute__((weak)) SIMNotifyEntry *simNotifyEntries;
__attribute__((weak)) int simNotifyLast;
__attribute__((weak)) pthread_mutex_t simNotifyLock = PTHREAD_MUTEX_INITIALIZER;
void sim_notify_send(const char *name) __attribute__((weak));
void sim_notify_listen(void (*heard)(const char *name)) __attribute__((weak));
void *_Block_copy(const void *);
void _Block_release(const void *);

static inline SIMNotifyEntry *simNotifyFind(int token) {
  SIMNotifyEntry *e = simNotifyEntries;
  while (e && e->token != token) e = e->next;
  return e;
}
static inline void simNotifyTell(const char *name);
static inline uint32_t simNotifyAdd(const char *name, int *token, void *queue, void *block) {
  if (!name) return NOTIFY_STATUS_INVALID_NAME;
  SIMNotifyEntry *e = (SIMNotifyEntry *)calloc(1, sizeof *e);
  if (!e) return NOTIFY_STATUS_FAILED;
  e->name = strdup(name); e->queue = queue; e->block = block; e->posted = 1;  // the first check says yes
  pthread_mutex_lock(&simNotifyLock);
  *token = e->token = ++simNotifyLast; e->next = simNotifyEntries; simNotifyEntries = e;
  pthread_mutex_unlock(&simNotifyLock);
  if (sim_notify_listen) sim_notify_listen(simNotifyTell);
  return NOTIFY_STATUS_OK;
}
static inline uint32_t notify_register_check(const char *name, int *out_token) { return simNotifyAdd(name, out_token, NULL, NULL); }
#if __has_feature(objc_arc)
#define SIM_NOTIFY_KEEP(x) ((__bridge_retained void *)(x))
#define SIM_NOTIFY_DROP(x) ((void)(__bridge_transfer id)(x))
#else
static inline void *simNotifyKeep(dispatch_queue_t queue) { dispatch_retain(queue); return (void *)queue; }
#define SIM_NOTIFY_KEEP(x) simNotifyKeep(x)
#define SIM_NOTIFY_DROP(x) dispatch_release((dispatch_queue_t)(x))
#endif
#ifdef __OBJC__
#define SIM_NOTIFY_POINTER(x) ((__bridge void *)(x))
#define SIM_NOTIFY_QUEUE(x) ((__bridge dispatch_queue_t)(x))
#define SIM_NOTIFY_BLOCK(x) ((__bridge notify_handler_t)(x))
#else
#define SIM_NOTIFY_POINTER(x) ((void *)(x))
#define SIM_NOTIFY_QUEUE(x) ((dispatch_queue_t)(x))
#define SIM_NOTIFY_BLOCK(x) ((notify_handler_t)(x))
#endif
static inline uint32_t notify_register_dispatch(const char *name, int *out_token, dispatch_queue_t queue, notify_handler_t handler) {
  return simNotifyAdd(name, out_token, SIM_NOTIFY_KEEP(queue), _Block_copy(SIM_NOTIFY_POINTER(handler)));
}
static inline void simNotifyTell(const char *name) {
  pthread_mutex_lock(&simNotifyLock);
  for (SIMNotifyEntry *e = simNotifyEntries; e; e = e->next) {
    if (strcmp(e->name, name)) continue;
    e->posted = 1;
    if (!e->block) continue;
    int token = e->token; notify_handler_t call = SIM_NOTIFY_BLOCK(e->block);
    dispatch_async(SIM_NOTIFY_QUEUE(e->queue), ^{ call(token); });
  }
  pthread_mutex_unlock(&simNotifyLock);
}
static inline uint32_t notify_post(const char *name) {
  if (!name) return NOTIFY_STATUS_INVALID_NAME;
  simNotifyTell(name);
  if (sim_notify_send) sim_notify_send(name);
  return NOTIFY_STATUS_OK;
}
static inline uint32_t notify_check(int token, int *check) {
  pthread_mutex_lock(&simNotifyLock);
  SIMNotifyEntry *e = simNotifyFind(token);
  if (e) { *check = e->posted; e->posted = 0; }
  pthread_mutex_unlock(&simNotifyLock);
  return e ? NOTIFY_STATUS_OK : NOTIFY_STATUS_INVALID_TOKEN;
}
static inline uint32_t notify_cancel(int token) {
  pthread_mutex_lock(&simNotifyLock);
  SIMNotifyEntry **p = &simNotifyEntries, *e;
  while (*p && (*p)->token != token) p = &(*p)->next;
  if ((e = *p)) *p = e->next;
  pthread_mutex_unlock(&simNotifyLock);
  if (!e) return NOTIFY_STATUS_INVALID_TOKEN;
  if (e->block) { _Block_release(e->block); SIM_NOTIFY_DROP(e->queue); }
  free(e->name); free(e);
  return NOTIFY_STATUS_OK;
}
static inline int notify_is_valid_token(int token) {
  pthread_mutex_lock(&simNotifyLock); int found = simNotifyFind(token) != NULL; pthread_mutex_unlock(&simNotifyLock);
  return found;
}
/// The state belongs to the name, so all who registered it see the same.
static inline uint32_t notify_set_state(int token, uint64_t state) {
  pthread_mutex_lock(&simNotifyLock);
  SIMNotifyEntry *own = simNotifyFind(token);
  if (own) for (SIMNotifyEntry *e = simNotifyEntries; e; e = e->next) if (!strcmp(e->name, own->name)) e->state = state;
  pthread_mutex_unlock(&simNotifyLock);
  return own ? NOTIFY_STATUS_OK : NOTIFY_STATUS_INVALID_TOKEN;
}
static inline uint32_t notify_get_state(int token, uint64_t *state) {
  pthread_mutex_lock(&simNotifyLock);
  SIMNotifyEntry *e = simNotifyFind(token);
  if (e) *state = e->state;
  pthread_mutex_unlock(&simNotifyLock);
  return e ? NOTIFY_STATUS_OK : NOTIFY_STATUS_INVALID_TOKEN;
}
#ifdef __cplusplus
}
#endif
