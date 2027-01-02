// kqueue on epoll: see include/sys/event.h.
#include <sys/event.h>
#include <errno.h>
#include <limits.h>
#include <pthread.h>
#include <stdlib.h>
#include <sys/epoll.h>
#include <sys/ioctl.h>

// epoll watches a file once, kqueue once for reading and once for writing. This remembers both, with what belongs to them.
typedef struct Watch { int queue, file; uint16_t on[2], flags[2]; void *data[2]; struct Watch *next; } Watch;
static Watch *watches;
static pthread_mutex_t lock = PTHREAD_MUTEX_INITIALIZER;

static Watch **find(int queue, int file) {
  Watch **w = &watches;
  while (*w && ((*w)->queue != queue || (*w)->file != file)) w = &(*w)->next;
  return w;
}
static void forget(Watch **w) { Watch *old = *w; *w = old->next; free(old); }

int kqueue(void) {
  int queue = epoll_create1(EPOLL_CLOEXEC);
  if (queue < 0) return -1;
  // The number may have belonged to a queue that was closed.
  pthread_mutex_lock(&lock);
  for (Watch **w = &watches; *w;) if ((*w)->queue == queue) forget(w); else w = &(*w)->next;
  pthread_mutex_unlock(&lock);
  return queue;
}
/// Gives epoll what is watched now. EV_CLEAR of one direction counts for both.
static int tell(Watch *w, int isNew) {
  struct epoll_event e = {.data.fd = w->file};
  if (w->on[0]) e.events |= EPOLLIN | EPOLLRDHUP;
  if (w->on[1]) e.events |= EPOLLOUT;
  if ((w->on[0] && w->flags[0] & EV_CLEAR) || (w->on[1] && w->flags[1] & EV_CLEAR)) e.events |= EPOLLET;
  int r = epoll_ctl(w->queue, isNew ? EPOLL_CTL_ADD : EPOLL_CTL_MOD, w->file, &e);
  // A file that was closed left epoll by itself, and its number can be in use again.
  if (r && !isNew && errno == ENOENT) r = epoll_ctl(w->queue, EPOLL_CTL_ADD, w->file, &e);
  if (r && isNew && errno == EEXIST) r = epoll_ctl(w->queue, EPOLL_CTL_MOD, w->file, &e);
  return r ? errno : 0;
}
static int change(int queue, const struct kevent *k) {
  if (k->filter != EVFILT_READ && k->filter != EVFILT_WRITE) return EINVAL;
  int way = k->filter == EVFILT_WRITE, isNew = 0;
  Watch **place = find(queue, (int)k->ident), *w = *place;
  if (k->flags & EV_ADD) {
    if (!w) {
      if (!(w = calloc(1, sizeof *w))) return ENOMEM;
      w->queue = queue; w->file = (int)k->ident; w->next = watches; watches = w; place = &watches; isNew = 1;
    }
    w->on[way] = !(k->flags & EV_DISABLE); w->flags[way] = (k->flags & (EV_CLEAR | EV_ONESHOT)) | EV_ADD; w->data[way] = k->udata;
  } else {
    if (!w || !w->flags[way]) return ENOENT;
    if (k->flags & EV_DELETE) w->on[way] = w->flags[way] = 0;
    if (k->flags & EV_ENABLE) w->on[way] = 1;
    if (k->flags & EV_DISABLE) w->on[way] = 0;
  }
  if (!w->flags[0] && !w->flags[1]) {
    int r = epoll_ctl(queue, EPOLL_CTL_DEL, w->file, NULL) ? errno : 0;
    forget(place);
    return r == ENOENT || r == EBADF ? 0 : r;
  }
  int r = tell(w, isNew);
  if (r && isNew) forget(place);
  return r;
}
int kevent(int queue, const struct kevent *changes, int changeCount, struct kevent *events, int eventCount, const struct timespec *timeout) {
  int filled = 0;
  pthread_mutex_lock(&lock);
  for (int i = 0; i < changeCount; i++) {
    int r = change(queue, changes + i), tells = r || changes[i].flags & EV_RECEIPT;
    if (tells && filled < eventCount) {
      events[filled] = changes[i]; events[filled].flags = EV_ERROR; events[filled++].data = r;
    } else if (r) { pthread_mutex_unlock(&lock); errno = r; return -1; }
  }
  pthread_mutex_unlock(&lock);
  if (filled || eventCount <= 0) return filled;
  int wait = -1;
  if (timeout) {
    // Rounded up, so that nobody wakes before the time and asks again
    long long ms = timeout->tv_sec > INT_MAX / 1000 ? INT_MAX : timeout->tv_sec * 1000LL + (timeout->tv_nsec + 999999) / 1000000;
    wait = ms > INT_MAX ? INT_MAX : (int)ms;
  }
  // One file can become two events.
  struct epoll_event some[64];
  int most = eventCount / 2; if (most < 1) most = 1; if (most > 64) most = 64;
  int n = epoll_wait(queue, some, most, wait);
  if (n < 0) return -1;
  pthread_mutex_lock(&lock);
  for (int i = 0; i < n; i++) {
    Watch **place = find(queue, some[i].data.fd), *w = *place;
    if (!w) continue;
    uint32_t e = some[i].events;
    int changed = 0;
    for (int way = 0; way < 2; way++) {
      if (!w->on[way] || filled == eventCount || !(e & ((way ? EPOLLOUT : EPOLLIN | EPOLLRDHUP) | EPOLLHUP | EPOLLERR))) continue;
      int waiting = 0;
      if (!way) ioctl(w->file, FIONREAD, &waiting);
      events[filled++] = (struct kevent){.ident = w->file, .filter = way ? EVFILT_WRITE : EVFILT_READ, .data = waiting, .udata = w->data[way],
        .flags = w->flags[way] | (e & (way ? EPOLLHUP | EPOLLERR : EPOLLHUP | EPOLLERR | EPOLLRDHUP) ? EV_EOF : 0)};
      if (w->flags[way] & EV_ONESHOT) { w->on[way] = w->flags[way] = 0; changed = 1; }
    }
    if (changed) { if (w->flags[0] || w->flags[1]) tell(w, 0); else { epoll_ctl(queue, EPOLL_CTL_DEL, w->file, NULL); forget(place); } }
  }
  pthread_mutex_unlock(&lock);
  return filled;
}
