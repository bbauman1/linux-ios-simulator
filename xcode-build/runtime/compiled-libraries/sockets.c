// Part of support.c: sockets, and waiting for many of them at once with kqueue.
#include <netinet/in.h>
#include <netinet/tcp.h>
#include <sys/epoll.h>
#include <sys/eventfd.h>
#include <sys/ioctl.h>
#include <sys/socket.h>
#include <sys/un.h>

static int fail(int error) { errno = error; return -1; }

// MARK: Addresses

// Apple's addresses start with their length in one byte and the family in the next. The rest is the same.
static int linux_family(int family) { return family == 30 ? AF_INET6 : family; }
static int apple_family(int family) { return family == AF_INET6 ? 30 : family; }
union address { struct sockaddr any; struct sockaddr_in6 six; struct sockaddr_un local; struct sockaddr_storage all; unsigned char bytes[128]; };
static const struct sockaddr *linux_address(const void *from, socklen_t *size, union address *to) {
    if (!from) { *size = 0; return 0; }
    memset(to, 0, sizeof *to);
    if (*size > sizeof *to) *size = sizeof *to;
    memcpy(to, from, *size);
    if (*size >= 2) to->any.sa_family = (sa_family_t)linux_family(((const unsigned char *)from)[1]);
    return &to->any;
}
static void give_address(union address *from, socklen_t size, void *to, socklen_t *space) {
    if (!to || !space) return;
    if (size >= 2) { int family = from->any.sa_family; from->bytes[0] = (unsigned char)size; from->bytes[1] = (unsigned char)apple_family(family); }
    memcpy(to, from, size < *space ? size : *space);
    *space = size;
}

// MARK: Sockets

// For these files writing to a closed connection is an error and no signal.
static unsigned char is_quiet[65536 / 8];
static void set_quiet(int file, int on) {
    if (file < 0 || file >= 65536) return;
    if (on) __atomic_or_fetch(&is_quiet[file / 8], 1 << file % 8, __ATOMIC_RELAXED); else __atomic_and_fetch(&is_quiet[file / 8], ~(1 << file % 8), __ATOMIC_RELAXED);
}
static int linux_message(int file, int flags) {
    return (flags & 7) | (flags & 8 ? MSG_EOR : 0) | (flags & 0x10 ? MSG_TRUNC : 0) | (flags & 0x40 ? MSG_WAITALL : 0) | (flags & 0x80 ? MSG_DONTWAIT : 0)
        | (flags & 0x80000 || (file >= 0 && file < 65536 && is_quiet[file / 8] & 1 << file % 8) ? MSG_NOSIGNAL : 0);
}
int apple_socket(int family, int type, int protocol) { int file = socket(linux_family(family), type, protocol); set_quiet(file, 0); return file; }
int apple_socketpair(int family, int type, int protocol, int files[2]) {
    int result = socketpair(linux_family(family), type, protocol, files);
    if (!result) { set_quiet(files[0], 0); set_quiet(files[1], 0); }
    return result;
}
int apple_bind(int file, const void *address, socklen_t size) { union address a; const struct sockaddr *to = linux_address(address, &size, &a); return bind(file, to, size); }
int apple_connect(int file, const void *address, socklen_t size) { union address a; const struct sockaddr *to = linux_address(address, &size, &a); return connect(file, to, size); }
int apple_listen(int file, int count) { return listen(file, count); }
int apple_shutdown(int file, int how) { return shutdown(file, how); }
int apple_accept(int file, void *address, socklen_t *size) {
    union address a; socklen_t length = sizeof a;
    int result = accept(file, &a.any, &length);
    if (result >= 0) { set_quiet(result, 0); give_address(&a, length, address, size); }
    return result;
}
int apple_getsockname(int file, void *address, socklen_t *size) {
    union address a; socklen_t length = sizeof a;
    int result = getsockname(file, &a.any, &length);
    if (!result) give_address(&a, length, address, size);
    return result;
}
int apple_getpeername(int file, void *address, socklen_t *size) {
    union address a; socklen_t length = sizeof a;
    int result = getpeername(file, &a.any, &length);
    if (!result) give_address(&a, length, address, size);
    return result;
}
ssize_t apple_send(int file, const void *data, size_t size, int flags) { return send(file, data, size, linux_message(file, flags)); }
ssize_t apple_recv(int file, void *data, size_t size, int flags) { return recv(file, data, size, linux_message(file, flags)); }
ssize_t apple_sendto(int file, const void *data, size_t size, int flags, const void *address, socklen_t length) {
    union address a; const struct sockaddr *to = linux_address(address, &length, &a);
    return sendto(file, data, size, linux_message(file, flags), to, length);
}
ssize_t apple_recvfrom(int file, void *data, size_t size, int flags, void *address, socklen_t *space) {
    union address a; socklen_t length = sizeof a;
    ssize_t result = recvfrom(file, data, size, linux_message(file, flags), &a.any, &length);
    if (result >= 0) give_address(&a, length, address, space);
    return result;
}

static const int socket_options[][4] = {        // Apple's level and name, Linux's level and name
    {0xffff, 4, SOL_SOCKET, SO_REUSEADDR}, {0xffff, 8, SOL_SOCKET, SO_KEEPALIVE}, {0xffff, 0x20, SOL_SOCKET, SO_BROADCAST},
    {0xffff, 0x80, SOL_SOCKET, SO_LINGER}, {0xffff, 0x1080, SOL_SOCKET, SO_LINGER}, {0xffff, 0x100, SOL_SOCKET, SO_OOBINLINE},
    {0xffff, 0x200, SOL_SOCKET, SO_REUSEPORT}, {0xffff, 0x1001, SOL_SOCKET, SO_SNDBUF}, {0xffff, 0x1002, SOL_SOCKET, SO_RCVBUF},
    {0xffff, 0x1005, SOL_SOCKET, SO_SNDTIMEO}, {0xffff, 0x1006, SOL_SOCKET, SO_RCVTIMEO}, {0xffff, 0x1007, SOL_SOCKET, SO_ERROR},
    {0xffff, 0x1008, SOL_SOCKET, SO_TYPE}, {6, 1, IPPROTO_TCP, TCP_NODELAY}, {6, 2, IPPROTO_TCP, TCP_MAXSEG}, {6, 0x10, IPPROTO_TCP, TCP_KEEPIDLE},
    {6, 0x101, IPPROTO_TCP, TCP_KEEPINTVL}, {6, 0x102, IPPROTO_TCP, TCP_KEEPCNT}, {0, 3, IPPROTO_IP, IP_TOS}, {0, 4, IPPROTO_IP, IP_TTL},
    {0, 9, IPPROTO_IP, IP_MULTICAST_IF}, {0, 10, IPPROTO_IP, IP_MULTICAST_TTL}, {0, 11, IPPROTO_IP, IP_MULTICAST_LOOP},
    {0, 12, IPPROTO_IP, IP_ADD_MEMBERSHIP}, {0, 13, IPPROTO_IP, IP_DROP_MEMBERSHIP}, {41, 4, IPPROTO_IPV6, IPV6_UNICAST_HOPS},
    {41, 9, IPPROTO_IPV6, IPV6_MULTICAST_IF}, {41, 10, IPPROTO_IPV6, IPV6_MULTICAST_HOPS}, {41, 11, IPPROTO_IPV6, IPV6_MULTICAST_LOOP},
    {41, 12, IPPROTO_IPV6, IPV6_JOIN_GROUP}, {41, 13, IPPROTO_IPV6, IPV6_LEAVE_GROUP}, {41, 27, IPPROTO_IPV6, IPV6_V6ONLY}, {41, 36, IPPROTO_IPV6, IPV6_TCLASS},
};
static const int *socket_option(int level, int name) {
    for (size_t i = 0; i < sizeof socket_options / sizeof *socket_options; i++) if (socket_options[i][0] == level && socket_options[i][1] == name) return socket_options[i];
    return 0;
}
struct apple_time { int64_t seconds; int32_t micros, unused; };
int apple_setsockopt(int file, int level, int name, const void *value, socklen_t size) {
    if (level == 0xffff && name == 0x1022) { set_quiet(file, value && size >= 4 && *(const int *)value); return 0; }
    const int *option = socket_option(level, name);
    if (!option) return fail(ENOPROTOOPT);
    if (option[2] == SOL_SOCKET && (option[3] == SO_SNDTIMEO || option[3] == SO_RCVTIMEO) && size >= 12) {
        struct timeval time = {((const struct apple_time *)value)->seconds, ((const struct apple_time *)value)->micros};
        return setsockopt(file, option[2], option[3], &time, sizeof time);
    }
    return setsockopt(file, option[2], option[3], value, size);
}
int apple_getsockopt(int file, int level, int name, void *value, socklen_t *size) {
    const int *option = socket_option(level, name);
    if (!option) return fail(ENOPROTOOPT);
    int result = getsockopt(file, option[2], option[3], value, size);
    if (result || option[2] != SOL_SOCKET) return result;
    if (option[3] == SO_ERROR && *size >= 4) *(int *)value = to_apple(*(int *)value);
    if ((option[3] == SO_SNDTIMEO || option[3] == SO_RCVTIMEO) && *size >= 16) ((struct apple_time *)value)->unused = 0;
    return 0;
}

// MARK: kqueue

// A kqueue is an epoll file here. What it watches is kept beside it, because epoll has one entry for a file where kqueue has one for
// reading and one for writing. Several files can be the same kqueue, after `dup`.
struct apple_event { uint64_t ident; int16_t filter; uint16_t flags; uint32_t notes; int64_t data; void *user; };
enum { add = 1, delete = 2, enable = 4, disable = 8, once = 0x10, clear = 0x20, receipt = 0x40, dispatch = 0x80, is_error = 0x4000, at_end = 0x8000 };
enum { reading, writing };
struct half { char exists, on, pending; uint16_t flags, result; void *user; };
struct watched { struct watched *next; int file; char is_known; struct half halves[2]; };
struct own_event { struct own_event *next; uint64_t ident; char on, fired; uint16_t flags; uint32_t notes; void *user; };
struct queue { struct queue *next; int files, waker; struct watched *watched; struct own_event *own; char has_pending; };
static struct queue *queues[65536], *all_queues;
static pthread_mutex_t queue_lock = PTHREAD_MUTEX_INITIALIZER;

static void forget_file(int file) {             // with the lock
    struct queue *q = file >= 0 && file < 65536 ? queues[file] : 0;
    if (!q) return;
    queues[file] = 0;
    if (--q->files) return;
    for (struct queue **at = &all_queues; *at; at = &(*at)->next) if (*at == q) { *at = q->next; break; }
    close(q->waker);
    for (struct watched *w = q->watched, *next; w; w = next) { next = w->next; free(w); }
    for (struct own_event *e = q->own, *next; e; e = next) { next = e->next; free(e); }
    free(q);
}
static int same_queue(int from, int to) {
    if (to < 0 || from < 0 || from == to) return to;
    if (from < 65536 && to < 65536) {
        pthread_mutex_lock(&queue_lock);
        forget_file(to);
        if ((queues[to] = queues[from])) queues[to]->files++;
        pthread_mutex_unlock(&queue_lock);
        set_quiet(to, is_quiet[from / 8] >> from % 8 & 1);
    }
    return to;
}
int apple_dup(int file) { return same_queue(file, dup(file)); }
int apple_dup2(int file, int to) { return same_queue(file, dup2(file, to)); }
int apple_close(int file) {
    if (__atomic_load_n(&all_queues, __ATOMIC_RELAXED)) {
        pthread_mutex_lock(&queue_lock);
        forget_file(file);
        // Nothing waits for a closed file, and the next one with its number starts anew.
        for (struct queue *q = all_queues; q; q = q->next) for (struct watched *w = q->watched; w; w = w->next) if (w->file == file) {
            if (w->is_known) for (int i = 0; i < 65536; i++) if (queues[i] == q) { epoll_ctl(i, EPOLL_CTL_DEL, file, 0); break; }
            memset(w->halves, 0, sizeof w->halves); w->is_known = 0;
        }
        pthread_mutex_unlock(&queue_lock);
    }
    return close(file);
}
int apple_kqueue(void) {
    int file = epoll_create1(0);
    if (file < 0) return -1;
    struct queue *q = calloc(1, sizeof *q);
    if (file >= 65536 || !q) { free(q); close(file); return fail(EMFILE); }
    q->files = 1;
    q->waker = eventfd(0, EFD_NONBLOCK | EFD_CLOEXEC);
    struct epoll_event event = {EPOLLIN | EPOLLET, {.ptr = 0}};
    if (q->waker < 0 || epoll_ctl(file, EPOLL_CTL_ADD, q->waker, &event)) { int error = errno; if (q->waker >= 0) close(q->waker); free(q); close(file); return fail(error); }
    pthread_mutex_lock(&queue_lock);
    forget_file(file);
    queues[file] = q; q->next = all_queues; all_queues = q;
    pthread_mutex_unlock(&queue_lock);
    return file;
}
static void wake(struct queue *q) { uint64_t one = 1; if (write(q->waker, &one, 8) < 0) errno = 0; }

static int watch(int file, struct queue *q, struct watched *w) {
    struct half *r = &w->halves[reading], *s = &w->halves[writing];
    int reads = r->exists && r->on, writes = s->exists && s->on;
    if (!reads && !writes) { if (w->is_known) epoll_ctl(file, EPOLL_CTL_DEL, w->file, 0); w->is_known = 0; return 0; }
    int edges = (!reads || r->flags & clear) && (!writes || s->flags & clear);
    struct epoll_event event = {(reads ? EPOLLIN | EPOLLRDHUP : 0) | (writes ? EPOLLOUT : 0) | (edges ? EPOLLET : 0), {.ptr = w}};
    // The file may have been closed since, and another one may have its number now.
    if (epoll_ctl(file, EPOLL_CTL_MOD, w->file, &event) && (errno != ENOENT || epoll_ctl(file, EPOLL_CTL_ADD, w->file, &event))) return errno;
    w->is_known = 1;
    return 0;
}
static int change(int file, struct queue *q, const struct apple_event *c) {
    if (c->filter == -10) {                     // events of the program's own
        struct own_event **at = &q->own;
        while (*at && (*at)->ident != c->ident) at = &(*at)->next;
        if (!*at) {
            if (!(c->flags & add)) return ENOENT;
            if (!(*at = calloc(1, sizeof **at))) return ENOMEM;
            (*at)->ident = c->ident; (*at)->on = 1;
        }
        struct own_event *e = *at;
        if (c->flags & delete) { *at = e->next; free(e); return 0; }
        if (c->flags & add) { e->flags = c->flags; e->user = c->user; }
        if (c->flags & enable) e->on = 1;
        if (c->flags & disable) e->on = 0;
        uint32_t how = c->notes & 0xc0000000, bits = c->notes & 0xffffff;
        if (how == 0x40000000) e->notes &= bits; else if (how == 0x80000000) e->notes |= bits; else if (how == 0xc0000000) e->notes = bits;
        if (c->notes & 0x1000000) e->fired = 1;
        if (e->fired && e->on) wake(q);
        return 0;
    }
    if (c->filter != -1 && c->filter != -2) return ENOTSUP;
    struct watched *w = q->watched;
    while (w && w->file != (int)c->ident) w = w->next;
    if (!w) {
        if (!(c->flags & add)) return ENOENT;
        if (!(w = calloc(1, sizeof *w))) return ENOMEM;
        w->file = (int)c->ident; w->next = q->watched; q->watched = w;  // stays until the kqueue is closed, as epoll may still name it
    }
    struct half *h = &w->halves[c->filter == -1 ? reading : writing], before = *h;
    if (!(c->flags & add) && !h->exists) return ENOENT;
    if (c->flags & delete) *h = (struct half){0};
    else {
        if (c->flags & add) { if (!h->exists) h->on = 1; h->exists = 1; h->flags = c->flags; h->user = c->user; }
        if (c->flags & enable) h->on = 1;
        if (c->flags & disable) h->on = 0;
    }
    int error = watch(file, q, w);
    if (error) *h = before;
    return c->flags & delete ? 0 : error;       // a closed file has left the queue already
}
/// Moves what happened into the caller's list. What has no room waits for the next call.
static int collect(int file, struct queue *q, struct apple_event *list, int room) {
    int count = 0;
    char left = 0;
    for (struct own_event **at = &q->own, *e; (e = *at);) {
        if (!e->fired || !e->on) { at = &e->next; continue; }
        if (count == room) { left = 1; break; }
        list[count++] = (struct apple_event){e->ident, -10, e->flags & clear, e->notes, 0, e->user};
        if (e->flags & clear) { e->fired = 0; e->notes = 0; } else left = 1;
        if (e->flags & dispatch) e->on = 0;
        if (e->flags & once) { *at = e->next; free(e); } else at = &e->next;
    }
    if (q->has_pending) {
        q->has_pending = 0;
        for (struct watched *w = q->watched; w; w = w->next) for (int i = 0; i < 2; i++) {
            struct half *h = &w->halves[i];
            if (!h->pending) continue;
            if (!h->exists || !h->on) { h->pending = 0; continue; }
            if (count == room) { q->has_pending = left = 1; continue; }
            int size = 0;
            if (i == reading) ioctl(w->file, FIONREAD, &size); else size = 65536;
            h->pending = 0;
            list[count++] = (struct apple_event){(uint64_t)w->file, i == reading ? -1 : -2, h->result | (h->flags & clear), 0, size, h->user};
            if (h->flags & once) { *h = (struct half){0}; watch(file, q, w); } else if (h->flags & dispatch) { h->on = 0; watch(file, q, w); }
        }
    }
    if (left) wake(q);
    return count;
}
int apple_kevent(int file, const struct apple_event *changes, int change_count, struct apple_event *events, int room, const struct timespec *wait) {
    int saved = errno, count = 0;
    pthread_mutex_lock(&queue_lock);
    struct queue *q = file >= 0 && file < 65536 ? queues[file] : 0;
    if (!q) { pthread_mutex_unlock(&queue_lock); return fail(EBADF); }
    for (int i = 0; i < change_count; i++) {
        struct apple_event c = changes[i];
        int error = change(file, q, &c);
        if (!error && !(c.flags & receipt)) continue;
        if (count == room) { if (!error) continue; pthread_mutex_unlock(&queue_lock); return fail(error); }
        c.flags = is_error; c.data = to_apple(error);
        events[count++] = c;
    }
    if (!count && room) count = collect(file, q, events, room);
    pthread_mutex_unlock(&queue_lock);
    errno = saved;
    if (count || !room) return count;

    struct timespec now, until = {0};
    if (wait) { clock_gettime(CLOCK_MONOTONIC, &until); until.tv_sec += wait->tv_sec; until.tv_nsec += wait->tv_nsec; }
    while (1) {
        long long milliseconds = -1;
        if (wait) {
            clock_gettime(CLOCK_MONOTONIC, &now);
            long long left = (until.tv_sec - now.tv_sec) * 1000000000ll + until.tv_nsec - now.tv_nsec;
            milliseconds = left <= 0 ? 0 : left / 1000000 >= 0x7fffffff ? 0x7fffffff : (left + 999999) / 1000000;
        }
        struct epoll_event found[64];
        int result = epoll_wait(file, found, 64, (int)milliseconds);
        if (result < 0) return -1;
        pthread_mutex_lock(&queue_lock);
        if (queues[file] != q) { pthread_mutex_unlock(&queue_lock); return fail(EBADF); }
        for (int i = 0; i < result; i++) {
            struct watched *w = found[i].data.ptr;
            uint32_t what = found[i].events;
            if (!w) { uint64_t value; if (read(q->waker, &value, 8) < 0) errno = 0; continue; }
            int is_over = what & (EPOLLHUP | EPOLLERR);
            if (what & (EPOLLIN | EPOLLRDHUP) || is_over) { w->halves[reading].pending = 1; w->halves[reading].result = what & (EPOLLRDHUP | EPOLLHUP | EPOLLERR) ? at_end : 0; q->has_pending = 1; }
            if (what & EPOLLOUT || is_over) { w->halves[writing].pending = 1; w->halves[writing].result = is_over ? at_end : 0; q->has_pending = 1; }
        }
        count = collect(file, q, events, room);
        pthread_mutex_unlock(&queue_lock);
        errno = saved;
        if (count || (wait && milliseconds == 0)) return count;
    }
}
