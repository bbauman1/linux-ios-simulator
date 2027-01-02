// kqueue for what can be read and written, on top of Linux's epoll. Timers, processes, signals and files that change aren't here: adding one fails with EINVAL.
#pragma once
#include <stdint.h>
#include <time.h>
#include <sys/types.h>
#define EVFILT_READ (-1)
#define EVFILT_WRITE (-2)
#define EV_ADD 0x0001
#define EV_DELETE 0x0002
#define EV_ENABLE 0x0004
#define EV_DISABLE 0x0008
#define EV_ONESHOT 0x0010
#define EV_CLEAR 0x0020
#define EV_RECEIPT 0x0040
#define EV_EOF 0x8000
#define EV_ERROR 0x4000
struct kevent { uintptr_t ident; int16_t filter; uint16_t flags; uint32_t fflags; intptr_t data; void *udata; };
#define EV_SET(k, a, b, c, d, e, f) do { struct kevent *k_ = (k); k_->ident = (uintptr_t)(a); k_->filter = (b); k_->flags = (c); k_->fflags = (d); k_->data = (e); k_->udata = (void *)(uintptr_t)(f); } while (0)
#ifdef __cplusplus
extern "C" {
#endif
/// Close it with close().
int kqueue(void);
int kevent(int queue, const struct kevent *changes, int changeCount, struct kevent *events, int eventCount, const struct timespec *timeout);
#ifdef __cplusplus
}
#endif
