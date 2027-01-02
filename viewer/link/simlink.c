#ifndef _GNU_SOURCE
#define _GNU_SOURCE /* RTLD_DEFAULT */
#endif
#include "simlink.h"

#include <dlfcn.h>
#include <errno.h>
#include <fcntl.h>
#include <math.h>
#include <poll.h>
#include <pthread.h>
#ifdef __SSE2__
#include <emmintrin.h>
#endif
#include <stdatomic.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <sys/socket.h>
#include <sys/un.h>
#include <unistd.h>

// What an app prints appears line by line, as in Xcode. Through a pipe, it would wait until there are four kilobytes.
__attribute__((constructor)) static void print_lines(void) { setvbuf(stdout, NULL, _IOLBF, 0); }

#define PROTOCOL_VERSION 1
#define MAX_MESSAGE (16u << 20)

enum { BLOCKS = 8, MAX_RECTS = 600, MIN_VOTES = 24, SHORT_RUN = 6, TABLE = 1 << 13 };
enum { SAME, MOVED, NEW };
typedef struct { int x, y, w, h, kind; } area;

struct simlink {
    int fd;
    atomic_int closed;
    uint8_t *in;
    size_t in_len, in_cap;
    char *text;         /* storage for simlink_event.text */
    /* Frames are compared and sent on a thread of their own, so the app can draw the next one meanwhile. */
    pthread_t thread;
    pthread_mutex_t lock;
    pthread_mutex_t writing; /* held for each whole message, as the app writes from its thread, too */
    pthread_cond_t moved;
    int has_thread, ending, waiting, sending; /* guarded by lock */
    struct { uint32_t *pixels; int width, height; size_t at; uint64_t life; } drawing, next, current; /* `at` is the place in `shared`, or 0 */
    uint64_t lives;
    /* Memory that the server reads too: a page of words, room for three pictures, and for one of half the size. */
    uint8_t *shared;
    size_t shared_size, picture_size;
    uint32_t number, half; /* of the last picture that went through it, and of the last one at half the size */
    int left;           /* whether the server may not have read the last picture */
    /* Only for the thread: what it sent last, as one hash for each row of each block of columns. */
    uint64_t *hashes, *old_hashes;
    uint32_t *packed;
    uint64_t *bits;     /* for pack_rows */
    int width, height;
    struct { uint64_t hash; int row, block; } table[TABLE];
    area areas[MAX_RECTS], column[MAX_RECTS];
    char frame_json[MAX_RECTS * 32 + 256];
};

static void finish_sending(simlink *l);

/* ---- Reading JSON: top-level members of one object, which is all we get. ---- */

static const char *skip_space(const char *p) {
    while (*p == ' ' || *p == '\t' || *p == '\n' || *p == '\r') p++;
    return p;
}

static const char *skip_string(const char *p) {
    for (p++; *p && *p != '"'; p++)
        if (*p == '\\' && p[1]) p++;
    return *p ? p + 1 : p;
}

static const char *skip_value(const char *p) {
    int depth = 0;
    do {
        p = skip_space(p);
        if (*p == '"') { p = skip_string(p); continue; }
        if (*p == '{' || *p == '[') { depth++; p++; continue; }
        if (*p == '}' || *p == ']') { depth--; p++; continue; }
        if (depth > 0 && (*p == ',' || *p == ':')) { p++; continue; }
        while (*p && !strchr(",:]} \t\r\n", *p)) p++;
    } while (depth > 0 && *p);
    return p;
}

static const char *member(const char *json, const char *key) {
    size_t n = strlen(key);
    const char *p = skip_space(json);
    if (*p != '{') return NULL;
    p = skip_space(p + 1);
    while (*p == '"') {
        const char *name = p + 1;
        p = skip_string(p);
        int match = (size_t)(p - name - 1) == n && !memcmp(name, key, n);
        p = skip_space(p);
        if (*p != ':') return NULL;
        p = skip_space(p + 1);
        if (match) return p;
        p = skip_space(skip_value(p));
        if (*p != ',') return NULL;
        p = skip_space(p + 1);
    }
    return NULL;
}

static double number(const char *json, const char *key) {
    const char *p = member(json, key);
    return p ? strtod(p, NULL) : 0;
}

static double number_or_nan(const char *json, const char *key) {
    const char *p = member(json, key);
    return p && *p != 'n' ? strtod(p, NULL) : NAN;
}

static int boolean(const char *json, const char *key) {
    const char *p = member(json, key);
    return p && *p == 't';
}

static unsigned hex4(const char *p) {
    unsigned v = 0;
    for (int i = 0; i < 4; i++) {
        char c = p[i];
        int d = c >= '0' && c <= '9' ? c - '0' : (c | 32) >= 'a' && (c | 32) <= 'f' ? (c | 32) - 'a' + 10 : -1;
        if (d < 0) return 0xFFFD;
        v = v * 16 + (unsigned)d;
    }
    return v;
}

static char *put_utf8(char *o, unsigned c) {
    if (c < 0x80) { *o++ = (char)c; return o; }
    if (c < 0x800) { *o++ = (char)(0xC0 | c >> 6); }
    else {
        if (c < 0x10000) *o++ = (char)(0xE0 | c >> 12);
        else { *o++ = (char)(0xF0 | c >> 18); *o++ = (char)(0x80 | (c >> 12 & 63)); }
        *o++ = (char)(0x80 | (c >> 6 & 63));
    }
    *o++ = (char)(0x80 | (c & 63));
    return o;
}

/* A string member decoded to UTF-8, or any other member as its raw JSON. */
static char *copy_text(const char *json, const char *key) {
    const char *p = member(json, key);
    if (!p) return calloc(1, 1);
    const char *end = skip_value(p);
    char *out = malloc((size_t)(end - p) + 1), *o = out;
    if (!out) return NULL;
    if (*p != '"') {
        memcpy(out, p, (size_t)(end - p));
        out[end - p] = 0;
        return out;
    }
    for (p++; p < end && *p != '"'; p++) {
        if (*p != '\\') { *o++ = *p; continue; }
        switch (*++p) {
        case 'n': *o++ = '\n'; break;
        case 't': *o++ = '\t'; break;
        case 'r': *o++ = '\r'; break;
        case 'b': *o++ = '\b'; break;
        case 'f': *o++ = '\f'; break;
        case 'u': {
            if (end - p < 6) break;
            unsigned c = hex4(p + 1);
            p += 4;
            if (c >= 0xD800 && c < 0xDC00) {
                unsigned low = end - p > 6 && p[1] == '\\' && p[2] == 'u' ? hex4(p + 3) : 0;
                if (low >= 0xDC00 && low < 0xE000) {
                    c = 0x10000 + ((c - 0xD800) << 10) + (low - 0xDC00);
                    p += 6;
                } else c = 0xFFFD;
            } else if (c >= 0xDC00 && c < 0xE000) c = 0xFFFD;
            o = put_utf8(o, c ? c : 0xFFFD);
            break;
        }
        default: *o++ = *p;
        }
    }
    *o = 0;
    return out;
}

static int is(const char *json, const char *key, const char *expected) {
    const char *p = member(json, key);
    size_t n = strlen(expected);
    return p && *p == '"' && !strncmp(p + 1, expected, n) && p[n + 1] == '"';
}

/* ---- Socket ---- */

static void put_u32(uint8_t *p, uint32_t v) {
    p[0] = (uint8_t)v; p[1] = (uint8_t)(v >> 8); p[2] = (uint8_t)(v >> 16); p[3] = (uint8_t)(v >> 24);
}

static uint32_t get_u32(const uint8_t *p) {
    return (uint32_t)p[0] | (uint32_t)p[1] << 8 | (uint32_t)p[2] << 16 | (uint32_t)p[3] << 24;
}

static int write_all(simlink *l, const void *data, size_t n) {
    const uint8_t *p = data;
    while (n && !l->closed) {
        ssize_t w = send(l->fd, p, n, MSG_NOSIGNAL);
        if (w > 0) { p += w; n -= (size_t)w; }
        else if (w < 0 && errno == EINTR) continue;
        else if (w < 0 && (errno == EAGAIN || errno == EWOULDBLOCK)) {
            struct pollfd pfd = { l->fd, POLLOUT, 0 };
            poll(&pfd, 1, -1);
        } else l->closed = 1;
    }
    return l->closed ? -1 : 0;
}

static int write_message(simlink *l, const char *json, const void *payload, size_t payload_len) {
    uint8_t head[8];
    size_t n = strlen(json);
    put_u32(head, (uint32_t)n);
    put_u32(head + 4, (uint32_t)payload_len);
    pthread_mutex_lock(&l->writing);
    int failed = write_all(l, head, 8) || write_all(l, json, n) || write_all(l, payload, payload_len);
    pthread_mutex_unlock(&l->writing);
    return failed ? -1 : 0;
}

/* Frames that were presented before arrive before this. */
static int send_message(simlink *l, const char *json, const void *payload, size_t payload_len) {
    finish_sending(l);
    return write_message(l, json, payload, payload_len);
}

/* `text` as a quoted JSON string. */
static char *quote(const char *text) {
    char *out = malloc(strlen(text) * 6 + 3), *o = out;
    if (!out) return NULL;
    *o++ = '"';
    for (const unsigned char *p = (const unsigned char *)text; *p; p++) {
        if (*p == '"' || *p == '\\') { *o++ = '\\'; *o++ = (char)*p; }
        else if (*p < 0x20) o += sprintf(o, "\\u%04x", *p);
        else *o++ = (char)*p;
    }
    *o++ = '"';
    *o = 0;
    return out;
}

simlink *simlink_connect(const char *path) {
    struct sockaddr_un addr = { .sun_family = AF_UNIX };
    if (!path) path = getenv("SIMLINK_SOCKET");
    if (!path || strlen(path) >= sizeof addr.sun_path) return NULL;
    strcpy(addr.sun_path, path);
    int fd = socket(AF_UNIX, SOCK_STREAM | SOCK_CLOEXEC, 0);
    if (fd < 0) return NULL;
    simlink *l = calloc(1, sizeof *l);
    if (!l || connect(fd, (struct sockaddr *)&addr, sizeof addr)) {
        close(fd);
        free(l);
        return NULL;
    }
    l->fd = fd;
    pthread_mutex_init(&l->lock, NULL);
    pthread_mutex_init(&l->writing, NULL);
    pthread_cond_init(&l->moved, NULL);
    return l;
}

void simlink_close(simlink *l) {
    if (!l) return;
    if (l->has_thread) {
        finish_sending(l);
        pthread_mutex_lock(&l->lock);
        l->ending = 1;
        pthread_cond_broadcast(&l->moved);
        pthread_mutex_unlock(&l->lock);
        pthread_join(l->thread, NULL);
    }
    pthread_cond_destroy(&l->moved);
    pthread_mutex_destroy(&l->lock);
    pthread_mutex_destroy(&l->writing);
    close(l->fd);
    free(l->in);
    free(l->text);
    if (!l->drawing.at) free(l->drawing.pixels);
    if (!l->next.at) free(l->next.pixels);
    if (!l->current.at) free(l->current.pixels);
    if (l->shared) munmap(l->shared, l->shared_size);
    free(l->hashes);
    free(l->old_hashes);
    free(l->packed);
    free(l->bits);
    free(l);
}

int simlink_fd(const simlink *l) { return l->fd; }

int simlink_hello(simlink *l, const char *name, const char *bundle_id, int landscape) {
    char *n = quote(name), *b = quote(bundle_id);
    int result = -1;
    if (n && b) {
        size_t cap = strlen(n) + strlen(b) + 128;
        char *json = malloc(cap);
        if (json) {
            snprintf(json, cap, "{\"type\":\"hello\",\"protocol\":%d,\"name\":%s,\"bundleId\":%s,\"landscapePhone\":%s,\"landscapePad\":%s}",
                     PROTOCOL_VERSION, n, b, landscape & SIMLINK_LANDSCAPE_PHONE ? "true" : "false",
                     landscape & SIMLINK_LANDSCAPE_PAD ? "true" : "false");
            result = send_message(l, json, NULL, 0);
            free(json);
        }
    }
    free(n);
    free(b);
    return result;
}

static void decode(simlink *l, const char *json, simlink_event *e) {
    static const struct { const char *name; simlink_event_type type; const char *text; } kinds[] = {
        { "configure", SIMLINK_CONFIGURE, NULL }, { "touch", SIMLINK_TOUCH, NULL },
        { "text", SIMLINK_TEXT, "text" },         { "key", SIMLINK_KEY, "key" },
        { "tree", SIMLINK_TREE, NULL },           { "idle", SIMLINK_IDLE, NULL },
        { "appearance", SIMLINK_APPEARANCE, NULL },
        { "location", SIMLINK_LOCATION, NULL },   { "route", SIMLINK_ROUTE, "points" },
        { "busy", SIMLINK_BUSY, NULL },           { "push", SIMLINK_PUSH, "payload" },
        { "openURL", SIMLINK_OPEN_URL, "url" },   { "turn", SIMLINK_TURN, NULL },
        { "shortcuts", SIMLINK_SHORTCUTS, NULL }, { "shortcut", SIMLINK_SHORTCUT, "request" },
        { "notifications", SIMLINK_NOTIFICATIONS, "request" }, { "nowPlaying", SIMLINK_NOW_PLAYING, "request" },
        { "sound", SIMLINK_SOUND, "event" },
        { "accessibility", SIMLINK_ACCESSIBILITY, "settings" },
    };
    memset(e, 0, sizeof *e);
    e->type = SIMLINK_UNKNOWN;
    e->request_id = (int64_t)number(json, "id");
    free(l->text);
    l->text = NULL;
    for (size_t i = 0; i < sizeof kinds / sizeof *kinds; i++) {
        if (!is(json, "type", kinds[i].name)) continue;
        e->type = kinds[i].type;
        if (kinds[i].text) l->text = copy_text(json, kinds[i].text);
    }
    e->text = l->text ? l->text : "";
    e->width = number(json, "width");
    e->height = number(json, "height");
    e->screen_width = number(json, "screenWidth");
    e->screen_height = number(json, "screenHeight");
    if (e->screen_width <= 0 || e->screen_height <= 0) { e->screen_width = e->width; e->screen_height = e->height; }
    e->scale = number(json, "scale");
    e->safe_top = number(json, "safeTop");
    e->safe_bottom = number(json, "safeBottom");
    e->safe_left = number(json, "safeLeft");
    e->safe_right = number(json, "safeRight");
    e->dark = boolean(json, "dark");
    e->by_app = boolean(json, "byApp");
    e->hinge = number_or_nan(json, "hinge");
    e->phase = is(json, "phase", "began") ? SIMLINK_BEGAN
             : is(json, "phase", "moved") ? SIMLINK_MOVED
             : is(json, "phase", "ended") ? SIMLINK_ENDED : SIMLINK_CANCELLED;
    e->touch_id = (int64_t)number(json, "touchId");
    e->x = number(json, "x");
    e->y = number(json, "y");
    e->time_ms = number(json, "time");
    e->latitude = number_or_nan(json, "latitude");
    e->longitude = number_or_nan(json, "longitude");
    e->altitude = number_or_nan(json, "altitude");
    e->speed = number_or_nan(json, "speed");
    e->course = number_or_nan(json, "course");
    e->heading = number_or_nan(json, "heading");
}

/* 1 when a whole message is buffered, 0 when not, -1 when it is invalid. */
static int buffered(const simlink *l, size_t *json_len, size_t *total) {
    if (l->in_len < 8) return 0;
    uint32_t j = get_u32(l->in), p = get_u32(l->in + 4);
    if (j > MAX_MESSAGE || p > MAX_MESSAGE) return -1;
    *json_len = j;
    *total = 8 + (size_t)j + p;
    return l->in_len >= *total;
}

int simlink_next(simlink *l, simlink_event *event) {
    size_t json_len = 0, total = 0;
    int ready;
    while (!(ready = buffered(l, &json_len, &total))) {
        if (l->closed) return -1;
        if (l->in_cap - l->in_len < 4096) {
            size_t cap = l->in_cap ? l->in_cap * 2 : 16384;
            uint8_t *grown = realloc(l->in, cap);
            if (!grown) return -1;
            l->in = grown;
            l->in_cap = cap;
        }
        ssize_t n = recv(l->fd, l->in + l->in_len, l->in_cap - l->in_len, MSG_DONTWAIT);
        if (n > 0) l->in_len += (size_t)n;
        else if (n < 0 && errno == EINTR) continue;
        else if (n < 0 && (errno == EAGAIN || errno == EWOULDBLOCK)) return 0;
        else l->closed = 1;
    }
    if (ready < 0) { l->closed = 1; l->in_len = 0; return -1; }
    char *json = malloc(json_len + 1);
    if (!json) return -1;
    memcpy(json, l->in + 8, json_len);
    json[json_len] = 0;
    l->in_len -= total;
    memmove(l->in, l->in + total, l->in_len);
    decode(l, json, event);
    free(json);
    return 1;
}

int simlink_ask_to_turn(simlink *l, int landscape) {
    return send_message(l, landscape ? "{\"type\":\"turn\",\"landscape\":true}" : "{\"type\":\"turn\",\"landscape\":false}", NULL, 0);
}

int simlink_reply_ok(simlink *l, int64_t id) {
    char json[80];
    if (!id) return 0;
    snprintf(json, sizeof json, "{\"type\":\"reply\",\"id\":%lld}", (long long)id);
    return send_message(l, json, NULL, 0);
}

static int reply_with(simlink *l, int64_t id, const char *key, const char *value) {
    if (!id) return 0;
    size_t cap = strlen(value) + strlen(key) + 80;
    char *json = malloc(cap);
    if (!json) return -1;
    snprintf(json, cap, "{\"type\":\"reply\",\"id\":%lld,\"%s\":%s}", (long long)id, key, value);
    int result = send_message(l, json, NULL, 0);
    free(json);
    return result;
}

int simlink_reply_error(simlink *l, int64_t id, const char *message) {
    char *quoted = quote(message);
    int result = quoted ? reply_with(l, id, "error", quoted) : -1;
    free(quoted);
    return result;
}

int simlink_reply_tree(simlink *l, int64_t id, const char *tree_json) {
    return reply_with(l, id, "tree", tree_json);
}

/* ---- Frames ----
 *
 * Most frames differ from the last one by a scroll: large parts are the same picture, some rows further up or down.
 * So the screen is cut into BLOCKS columns, and every row of a block is hashed. A row is either as it was, or what
 * was `shift` rows below it, or new. Only the new ones are sent as pixels. */


static int block_start(int width, int block) { return block >= BLOCKS ? width : width / BLOCKS / 2 * 2 * block; }

static inline uint64_t mix(uint64_t h, uint64_t v) {
    h = (h ^ v) * 0x9E3779B97F4A7C15u;
    return h ^ h >> 29;
}

static uint64_t hash_row(const uint32_t *p, int n) {
    uint64_t a = 1, b = 2, c = 3, d = 4, v[4];
    int i = 0;
    for (; i + 8 <= n; i += 8) {
        memcpy(v, p + i, sizeof v);
        a = mix(a, v[0]); b = mix(b, v[1]); c = mix(c, v[2]); d = mix(d, v[3]);
    }
    for (; i < n; i++) a = mix(a, p[i]);
    return mix(mix(mix(a, b), c), d);
}

/* How far most of the changed rows moved, or 0. Rows that occur more than once, such as blank ones, don't count. */
static int find_shift(simlink *l, int h) {
    if (h > TABLE / 2) return 0;
    int *votes = calloc((size_t)h * 2, sizeof *votes), best = 0;
    if (!votes) return 0;
    memset(l->table, 0xFF, sizeof l->table);
    for (int b = 0; b < BLOCKS; b++) {
        const uint64_t *now = l->hashes + (size_t)b * (size_t)h, *old = l->old_hashes + (size_t)b * (size_t)h;
        for (int y = 0; y < h; y++) {
            size_t i = old[y] % TABLE;
            while (l->table[i].block == b && l->table[i].hash != old[y]) i = (i + 1) % TABLE;
            int known = l->table[i].block == b;
            l->table[i].block = b; l->table[i].hash = old[y]; l->table[i].row = known ? -1 : y;
        }
        for (int y = 0; y < h; y++) {
            if (now[y] == old[y]) continue;
            size_t i = now[y] % TABLE;
            while (l->table[i].block == b && l->table[i].hash != now[y]) i = (i + 1) % TABLE;
            if (l->table[i].block != b || l->table[i].row < 0) continue;
            int at = l->table[i].row - y + h;
            if (++votes[at] > votes[best]) best = at;
        }
    }
    int shift = votes[best] >= MIN_VOTES ? best - h : 0;
    free(votes);
    return shift;
}

/* The areas of one block, top to bottom. */
static int split_block(const uint64_t *now, const uint64_t *old, int h, int shift, area *out, int max) {
    int n = 0;
    for (int y = 0; y < h;) {
        int same = y, moved = y;
        while (same < h && now[same] == old[same]) same++;
        if (shift) while (moved < h && moved + shift >= 0 && moved + shift < h && now[moved] == old[moved + shift]) moved++;
        int kind = same >= moved && same > y ? SAME : moved > y ? MOVED : NEW;
        int end = kind == SAME ? same : kind == MOVED ? moved : y + 1;
        /* Between new rows, a few others cost more to describe than to send. */
        if (kind != NEW && end - y < SHORT_RUN && y > 0 && end < h) kind = NEW;
        if (n && out[n - 1].kind == kind) out[n - 1].h += end - y;
        else if (n == max) return -1;
        else out[n++] = (area){ 0, y, 0, end - y, kind };
        y = end;
    }
    return n;
}

/* All areas that are not the same as before, with equal neighbours joined. -1: too many. */
static int split_frame(simlink *l, int w, int h, int shift) {
    area *out = l->areas, *column = l->column;
    int n = 0;
    for (int b = 0; b < BLOCKS; b++) {
        int count = split_block(l->hashes + (size_t)b * (size_t)h, l->old_hashes + (size_t)b * (size_t)h, h, shift, column, MAX_RECTS);
        if (count < 0) return -1;
        int x = block_start(w, b), width = block_start(w, b + 1) - x, before = n;
        for (int i = 0; i < count; i++) {
            if (column[i].kind == SAME) continue;
            int j = 0;
            while (j < before && !(out[j].y == column[i].y && out[j].h == column[i].h && out[j].kind == column[i].kind && out[j].x + out[j].w == x)) j++;
            if (j < before) { out[j].w += width; continue; }
            if (n == MAX_RECTS) return -1;
            out[n] = column[i];
            out[n].x = x;
            out[n++].w = width;
        }
    }
    return n;
}

static int put_areas(char *json, size_t cap, const char *name, const area *areas, int n, int kind) {
    int at = snprintf(json, cap, ",\"%s\":[", name), first = 1;
    for (int i = 0; i < n; i++) {
        if (areas[i].kind != kind) continue;
        at += snprintf(json + at, cap - (size_t)at, "%s[%d,%d,%d,%d]", first ? "" : ",", areas[i].x, areas[i].y, areas[i].w, areas[i].h);
        first = 0;
    }
    at += snprintf(json + at, cap - (size_t)at, "]");
    return at;
}

/* Which of the up to 64 pixels at `a` equal those at `b`, one bit each. */
static inline uint64_t equal_bits(const uint32_t *a, const uint32_t *b, int n) {
    uint64_t bits = 0;
    int i = 0;
#ifdef __SSE2__
    for (; i + 16 <= n; i += 16) {
        __m128i e[4];
        for (int k = 0; k < 4; k++) e[k] = _mm_cmpeq_epi32(_mm_loadu_si128((const __m128i *)(a + i + k * 4)), _mm_loadu_si128((const __m128i *)(b + i + k * 4)));
        __m128i all = _mm_packs_epi16(_mm_packs_epi32(e[0], e[1]), _mm_packs_epi32(e[2], e[3]));
        bits |= (uint64_t)(uint32_t)_mm_movemask_epi8(all) << i;
    }
#endif
    for (; i < n; i++) bits |= (uint64_t)(a[i] == b[i]) << i;
    return bits;
}

/* The first bit from `x` on that is `value`, or `w`. */
static inline int next_bit(const uint64_t *bits, int x, int w, int value) {
    if (x >= w) return w;
    const uint64_t flip = value ? 0 : ~(uint64_t)0;
    int i = x >> 6, last = (w - 1) >> 6;
    uint64_t v = (bits[i] ^ flip) >> (x & 63) << (x & 63);
    while (!v) {
        if (i == last) return w;
        v = bits[++i] ^ flip;
    }
    int at = (i << 6) + __builtin_ctzll(v);
    return at < w ? at : w;
}

static inline uint32_t *put_plain(uint32_t *to, const uint32_t *from, int n) {
    if (n <= 0) return to;
    *to++ = (uint32_t)n << 2;
    memcpy(to, from, (size_t)n * 4);
    return to + n;
}

/* Writes an area in short form. Each row is a list of pieces: a word with how many pixels it covers times 4, plus
 * 0 for pixels that follow as they are, 1 for one color that follows, 2 for the same as in the row above.
 * Screens are mostly plain, so this leaves far less to copy and compress on the way. A photo has hardly any repeats,
 * so whole groups of pixels are compared at once, and the search goes straight to the next eight that repeat.
 * Shorter repeats would make the picture a little smaller, but cost more time on both sides than they save.
 * Returns NULL once it gets past `limit`, which may be NULL.
 * `bits` has room for three sets of one bit for each pixel of a row, and one more word in each. */
static uint32_t *pack_rows(const uint32_t *pixels, int stride, const area *a, uint32_t *to, const uint32_t *limit, uint64_t *bits) {
    const int w = a->w, words = (w + 63) / 64;
    uint64_t *same = bits, *next = bits + words + 1, *start = next + words + 1;
    for (int y = a->y; y < a->y + a->h; y++) {
        const uint32_t *row = pixels + (size_t)y * (size_t)stride + a->x;
        for (int i = 0; i < words; i++) {
            int x = i * 64, n = w - x < 64 ? w - x : 64, pairs = w - 1 - x < 64 ? w - 1 - x : 64;
            same[i] = y > a->y ? equal_bits(row + x, row + x - stride, n) : 0;
            next[i] = equal_bits(row + x, row + x + 1, pairs);
        }
        same[words] = next[words] = 0;
        /* Where eight pixels in a row are as above, or have one color. */
        for (int i = 0; i < words; i++) {
            uint64_t s = same[i], s1 = same[i + 1], n = next[i], n1 = next[i + 1];
            uint64_t s2 = s & (s >> 1 | s1 << 63), s12 = s1 & s1 >> 1, n2 = n & (n >> 1 | n1 << 63), n12 = n1 & n1 >> 1;
            uint64_t s4 = s2 & (s2 >> 2 | s12 << 62), s14 = s12 & s12 >> 2, n4 = n2 & (n2 >> 2 | n12 << 62);
            start[i] = (s4 & (s4 >> 4 | s14 << 60)) | (n4 & (n2 >> 4 | n12 << 60) & (n >> 6 | n1 << 58));
        }
        int plain = 0; /* where pixels start that have no short form */
        for (int x; (x = next_bit(start, plain, w, 1)) < w;) {
            int above = next_bit(same, x, w, 0), run = next_bit(next, x, w, 0) + 1;
            to = put_plain(to, row + plain, x - plain);
            int is_above = above >= run, end = is_above ? above : run;
            *to++ = (uint32_t)(end - x) << 2 | (is_above ? 2 : 1);
            if (!is_above) *to++ = row[x];
            plain = end;
        }
        to = put_plain(to, row + plain, w - plain);
        if (limit && to > limit) return NULL;
    }
    return to;
}

/* ---- Pictures that have no short form, such as photos and shader effects, reach the server through shared memory.
 * It names the file in SIMLINK_FRAMES. The first word there is the number of the last picture it has read. The second
 * is 1 while whole pictures suit it, which is when no viewer is connected: those get the short form over the network.
 *
 * Then the server mostly needs no pixels at all. With LEAVE in the third word, pictures stay where they are, and it reads
 * one only when somebody asks for a screenshot. So each place has a number, 0 while it is drawn into, and the fourth
 * word says how many bytes each has room for. With HALF, a
 * recording runs, which takes a picture of half the size from each. ---- */

enum { PICTURES = 4096, READ = 0, WHOLE = 1, WANTED = 2, ROOM = 3, PLACES = 4 };
enum { LEAVE = 1, HALF = 2 };

static _Atomic uint32_t *word(simlink *l, int i) { return (_Atomic uint32_t *)(void *)l->shared + i; }
/* Three words for the picture at `at`: its number, width and height. */
static _Atomic uint32_t *place(simlink *l, size_t at) { return word(l, PLACES + 3 * (int)((at - PICTURES) / l->picture_size)); }

/* Before the first frame. Without shared memory, all goes through the socket. */
static void share_memory(simlink *l, size_t picture) {
    const char *path = getenv("SIMLINK_FRAMES");
    int fd = path && *path ? open(path, O_RDWR | O_CLOEXEC | O_NOFOLLOW) : -1;
    if (fd < 0) return;
    picture = (picture + 4095) & ~(size_t)4095;
    size_t size = PICTURES + picture * 3 + picture / 4;
    /* Room is taken now, because running out of it later would end the app. */
    uint8_t *at = posix_fallocate(fd, 0, (off_t)size) ? MAP_FAILED : mmap(NULL, size, PROT_READ | PROT_WRITE, MAP_SHARED, fd, 0);
    close(fd);
    if (at == MAP_FAILED) return;
    unlink(path); /* both sides have it open now, and nothing stays behind if one is killed */
    l->shared = at;
    l->shared_size = size;
    l->picture_size = picture;
    atomic_store(word(l, ROOM), (uint32_t)picture);
    l->next.at = PICTURES;
    l->next.pixels = (uint32_t *)(void *)(at + PICTURES);
    l->current.at = PICTURES + picture;
    l->current.pixels = (uint32_t *)(void *)(at + PICTURES + picture);
    l->drawing.at = PICTURES + picture * 2;
    l->drawing.pixels = (uint32_t *)(void *)(at + PICTURES + picture * 2);
}

static int takes_pictures(simlink *l) {
    return l->current.at && atomic_load(word(l, WHOLE)) == 1;
}

/* Until the server has read this one, however long that takes: a picture that is used again too early would arrive with parts of a later one. */
static void wait_for_server(simlink *l, uint32_t number) {
    for (int waited = 1; !l->closed && atomic_load(word(l, READ)) != number; waited++) {
        /* The app may be waiting for this thread, so nobody else would notice that the server is gone. */
        struct pollfd end = { .fd = l->fd };
        if (waited % 1000 == 0 && poll(&end, 1, 0) > 0 && end.revents & (POLLHUP | POLLERR | POLLNVAL)) l->closed = 1;
        usleep(100);
    }
}

/* Sends rows `y0` to `y1` as they are, and waits until the server has read them. */
static void send_picture(simlink *l, int y0, int y1) {
    int w = l->current.width;
    uint32_t number = ++l->number;
    snprintf(l->frame_json, sizeof l->frame_json,
             "{\"type\":\"frame\",\"width\":%d,\"height\":%d,\"rect\":[0,%d,%d,%d],\"shared\":%zu,\"number\":%u}",
             w, l->current.height, y0, w, y1 - y0, l->current.at + (size_t)y0 * (size_t)w * 4, number);
    if (write_message(l, l->frame_json, NULL, 0)) return;
    wait_for_server(l, number);
}

/* Leaves the picture where it is, and says that rows `y0` to `y1` of it are new. */
static void leave_picture(simlink *l, int y0, int y1, int half) {
    int w = l->current.width, h = l->current.height;
    uint32_t number = l->number;
    if (half) l->half = number;
    l->left = 1;
    snprintf(l->frame_json, sizeof l->frame_json, "{\"type\":\"frame\",\"width\":%d,\"height\":%d,\"rect\":[0,%d,%d,%d],\"left\":true,\"number\":%u,\"half\":%zu}",
             w, h, y0, w, y1 - y0, number, half ? PICTURES + l->picture_size * 3 : (size_t)0);
    write_message(l, l->frame_json, NULL, 0);
}

/* Averages 2 x 2 pixels, `n` times, as the server does in halve/halve.c. */
static void halve_rows(const uint32_t *a, const uint32_t *b, uint32_t *to, int n) {
    int x = 0;
#ifdef __SSE2__
    const __m128i two = _mm_set1_epi16(2), zero = _mm_setzero_si128();
    for (; x + 4 <= n; x += 4) {
        __m128 a0 = _mm_loadu_ps((const float *)(const void *)(a + 2 * x)), a1 = _mm_loadu_ps((const float *)(const void *)(a + 2 * x + 4));
        __m128 b0 = _mm_loadu_ps((const float *)(const void *)(b + 2 * x)), b1 = _mm_loadu_ps((const float *)(const void *)(b + 2 * x + 4));
        __m128i p[4] = { _mm_castps_si128(_mm_shuffle_ps(a0, a1, 0x88)), _mm_castps_si128(_mm_shuffle_ps(a0, a1, 0xDD)),
                         _mm_castps_si128(_mm_shuffle_ps(b0, b1, 0x88)), _mm_castps_si128(_mm_shuffle_ps(b0, b1, 0xDD)) };
        __m128i low = two, high = two;
        for (int k = 0; k < 4; k++) low = _mm_add_epi16(low, _mm_unpacklo_epi8(p[k], zero)), high = _mm_add_epi16(high, _mm_unpackhi_epi8(p[k], zero));
        _mm_storeu_si128((__m128i *)(void *)(to + x), _mm_packus_epi16(_mm_srli_epi16(low, 2), _mm_srli_epi16(high, 2)));
    }
#endif
    for (; x < n; x++) {
        uint32_t out = 0;
        for (int s = 0; s < 32; s += 8)
            out |= (((a[2 * x] >> s & 255) + (a[2 * x + 1] >> s & 255) + (b[2 * x] >> s & 255) + (b[2 * x + 1] >> s & 255) + 2) >> 2) << s;
        to[x] = out;
    }
}

static void compare_and_send(simlink *l) {
    area *areas = l->areas;
    char *json = l->frame_json;
    const size_t cap = sizeof l->frame_json;
    uint32_t *pixels = l->current.pixels;
    int w = l->current.width, h = l->current.height, n, shift = 0;
    int fresh = !l->hashes || w != l->width || h != l->height;
    size_t hashes = (size_t)BLOCKS * (size_t)h * sizeof *l->hashes;
    if (fresh) {
        free(l->hashes); free(l->old_hashes); free(l->packed); free(l->bits);
        l->hashes = malloc(hashes);
        l->old_hashes = malloc(hashes);
        /* At worst, every row of every block has one word more than it has pixels. */
        l->packed = malloc(((size_t)w + BLOCKS) * (size_t)h * 4);
        l->bits = malloc(((size_t)w / 64 + 2) * 3 * sizeof *l->bits);
        if (!l->hashes || !l->old_hashes || !l->packed || !l->bits) { l->closed = 1; return; }
        l->width = w;
        l->height = h;
    }
    uint64_t *swap = l->old_hashes;
    l->old_hashes = l->hashes;
    l->hashes = swap;
    const uint32_t wanted = takes_pictures(l) ? atomic_load(word(l, WANTED)) : 0;
    const int leave = wanted & LEAVE, half = leave && wanted & HALF, half_w = w / 4 * 2, half_h = h / 4 * 2; /* video needs even sizes */
    uint32_t *small = half ? (uint32_t *)(void *)(l->shared + PICTURES + l->picture_size * 3) : NULL;
    if (half && l->half) wait_for_server(l, l->half);
    for (int y = 0; y < h; y++) {
        /* Drawing can leave an opaque pixel a step short of it. */
        uint32_t *row = pixels + (size_t)y * (size_t)w, all = ~0u;
        for (int x = 0; x < w; x++) all &= row[x];
        if (all >> 24 != 0xFF) for (int x = 0; x < w; x++) row[x] |= 0xFF000000u;
        for (int b = 0; b < BLOCKS; b++) {
            int x = block_start(w, b);
            l->hashes[(size_t)b * (size_t)h + (size_t)y] = hash_row(row + x, block_start(w, b + 1) - x);
        }
        if (half && y % 2 && y / 2 < half_h) halve_rows(row - w, row, small + (size_t)(y / 2) * (size_t)half_w, half_w);
    }
    if (leave) {
        int first = 0, last = h;
        if (!fresh) {
            const uint64_t *now = l->hashes, *old = l->old_hashes;
            #define SAME_ROW(y) ({ int same = 1; for (int b = 0; b < BLOCKS && same; b++) same = now[(size_t)b * (size_t)h + (size_t)(y)] == old[(size_t)b * (size_t)h + (size_t)(y)]; same; })
            while (first < h && SAME_ROW(first)) first++;
            if (first == h) return;
            while (SAME_ROW(last - 1)) last--;
            #undef SAME_ROW
        }
        leave_picture(l, first, last, half);
        return;
    }
    if (fresh) n = -1;
    else {
        if (!l->left && !memcmp(l->hashes, l->old_hashes, hashes)) return;
        shift = find_shift(l, h);
        n = l->left ? -1 : split_frame(l, w, h, shift);
    }
    l->left = 0;
    if (n < 0) {
        areas[0] = (area){ 0, 0, w, h, NEW };
        n = 1;
        shift = 0;
    }
    int x0 = w, y0 = h, x1 = 0, y1 = 0;
    for (int i = 0; i < n; i++) {
        const area *a = &areas[i];
        if (a->x < x0) x0 = a->x;
        if (a->y < y0) y0 = a->y;
        if (a->x + a->w > x1) x1 = a->x + a->w;
        if (a->y + a->h > y1) y1 = a->y + a->h;
    }
    /* The server reads whole rows from memory about eight times as fast as it takes the short form. */
    uint32_t *to = l->packed;
    const uint32_t *limit = takes_pictures(l) ? l->packed + (size_t)w * (size_t)(y1 - y0) / 8 : NULL;
    for (int i = 0; i < n && to; i++)
        if (areas[i].kind == NEW) to = pack_rows(pixels, w, &areas[i], to, limit, l->bits);
    if (!to) { send_picture(l, y0, y1); return; }
    int at = snprintf(json, cap, "{\"type\":\"frame\",\"width\":%d,\"height\":%d,\"rect\":[%d,%d,%d,%d],\"shift\":%d",
                      w, h, x0, y0, x1 - x0, y1 - y0, shift);
    at += put_areas(json + at, cap - (size_t)at, "moved", areas, n, MOVED);
    at += put_areas(json + at, cap - (size_t)at, "rects", areas, n, NEW);
    snprintf(json + at, cap - (size_t)at, ",\"packed\":true}");
    write_message(l, json, l->packed, (size_t)(to - l->packed) * 4);
}

static void *send_frames(void *link) {
    simlink *l = link;
    pthread_mutex_lock(&l->lock);
    for (;;) {
        while (!l->waiting && !l->ending) pthread_cond_wait(&l->moved, &l->lock);
        if (!l->waiting) break;
        __typeof__(l->next) taken = l->next;
        l->next = l->current;
        l->current = taken;
        if (l->current.at) {
            /* Before the app may draw where the last one is, so there is always a picture for the server to read, also when this one turns out to look the same. */
            _Atomic uint32_t *at = place(l, l->current.at);
            atomic_store(at + 1, (uint32_t)l->current.width);
            atomic_store(at + 2, (uint32_t)l->current.height);
            atomic_store(at, ++l->number);
        }
        l->waiting = 0;
        l->sending = 1;
        pthread_cond_broadcast(&l->moved);
        pthread_mutex_unlock(&l->lock);
        compare_and_send(l);
        pthread_mutex_lock(&l->lock);
        l->sending = 0;
        pthread_cond_broadcast(&l->moved);
    }
    pthread_mutex_unlock(&l->lock);
    return NULL;
}

static void finish_sending(simlink *l) {
    if (!l->has_thread) return;
    pthread_mutex_lock(&l->lock);
    while (l->waiting || l->sending) pthread_cond_wait(&l->moved, &l->lock);
    pthread_mutex_unlock(&l->lock);
}

void *simlink_begin_frame(simlink *l, int w, int h) {
    if (w <= 0 || h <= 0 || l->closed) return NULL;
    size_t size = (size_t)w * (size_t)h * 4;
    if (!l->has_thread) {
        share_memory(l, size);
        if (pthread_create(&l->thread, NULL, send_frames, l)) return NULL;
        l->has_thread = 1;
    }
    /* The thread only knows `next` and `current`. */
    if (!l->drawing.pixels || l->drawing.width != w || l->drawing.height != h) {
        if (!l->drawing.at || size > l->picture_size) {
            if (!l->drawing.at) free(l->drawing.pixels);
            l->drawing.at = 0;
            l->drawing.pixels = malloc(size);
        }
        l->drawing.width = w;
        l->drawing.height = h;
        l->drawing.life = ++l->lives;
    }
    if (l->drawing.at) atomic_store(place(l, l->drawing.at), 0);
    return l->drawing.pixels;
}

uint64_t simlink_frame_life(simlink *l) { return l->drawing.life; }

int simlink_end_frame(simlink *l) {
    if (!l->drawing.pixels || !l->has_thread) return -1;
    /* One frame may be on its way and one may wait. That paces the app to what the server can take. */
    pthread_mutex_lock(&l->lock);
    while (l->waiting) pthread_cond_wait(&l->moved, &l->lock);
    __typeof__(l->next) drawn = l->drawing;
    l->drawing = l->next;
    l->next = drawn;
    l->waiting = 1;
    pthread_cond_broadcast(&l->moved);
    pthread_mutex_unlock(&l->lock);
    return l->closed ? -1 : 0;
}

int simlink_send_frame(simlink *l, const void *pixels, int w, int h, size_t stride,
                       simlink_pixel_format format) {
    if (w <= 0 || h <= 0 || stride < (size_t)w * 4) return -1;
    uint32_t *to = simlink_begin_frame(l, w, h);
    if (!to) return -1;
    for (int y = 0; y < h; y++, to += w) {
        const uint32_t *from = (const uint32_t *)((const uint8_t *)pixels + (size_t)y * stride);
        if (format == SIMLINK_BGRA8)
            for (int x = 0; x < w; x++) to[x] = (from[x] & 0x0000FF00u) | (from[x] & 0x00FF0000u) >> 16 | (from[x] & 0xFFu) << 16 | 0xFF000000u;
        else for (int x = 0; x < w; x++) to[x] = from[x] | 0xFF000000u;
    }
    return simlink_end_frame(l);
}

typedef struct { simlink *link; int64_t id; } answer_to;

/* Unlike the other replies this doesn't wait for frames. */
static void reply_result(simlink *l, int64_t id, const char *result) {
    size_t cap = strlen(result) + 80;
    char *json = malloc(cap);
    if (!json) return;
    snprintf(json, cap, "{\"type\":\"reply\",\"id\":%lld,\"result\":%s}", (long long)id, result);
    write_message(l, json, NULL, 0);
    free(json);
}

const char *simlink_app_waits_for(void) {
    const char *(*loading)(void);
    *(void **)&loading = dlsym(RTLD_DEFAULT, "tapsim_is_loading");
    return loading ? loading() : NULL;
}

/* "latitude,longitude,altitude ...", with "nan" for an altitude that isn't known, and the seconds as a fourth number of each point if there
   is no speed. */
static char *follow_route(const char *text, double speed) {
    char *(*follow)(const double *, const double *, int32_t, double);
    *(void **)&follow = dlsym(RTLD_DEFAULT, "tapsim_follow_route");
    if (!follow) return strdup("the app does not use CoreLocation");
    const size_t each = isnan(speed) ? 4 : 3;
    size_t count = 0, cap = strlen(text) / 2 + 1;
    double *all = malloc(cap * sizeof *all), *points = malloc(cap * sizeof *points), *times = malloc(cap * sizeof *times);
    char *problem = NULL;
    if (all && points && times) {
        for (const char *p = text; count < cap;) {
            char *end;
            while (*p == ',' || *p == ' ') p++;
            all[count] = strtod(p, &end);
            if (end == p) break;
            p = end;
            count++;
        }
        const size_t n = count / each;
        for (size_t i = 0; i < n; i++) {
            memcpy(points + 3 * i, all + each * i, 3 * sizeof *points);
            if (each == 4) times[i] = all[4 * i + 3];
        }
        problem = follow(points, each == 4 ? times : NULL, (int32_t)n, speed);
    }
    free(all);
    free(points);
    free(times);
    return problem;
}

/* Comes from any thread, whenever the shortcut is done. */
static void shortcut_done(void *context, const char *result) {
    answer_to to = *(answer_to *)context;
    free(context);
    reply_result(to.link, to.id, result);
}

int simlink_serve(simlink *l, const simlink_event *e) {
    if (e->type == SIMLINK_SHORTCUTS || e->type == SIMLINK_SHORTCUT) {
        typedef void (*done)(void *, const char *);
        void (*list)(void *, done);
        void (*run)(const char *, void *, done);
        *(void **)&list = dlsym(RTLD_DEFAULT, "tapsim_shortcuts_list");
        *(void **)&run = dlsym(RTLD_DEFAULT, "tapsim_shortcuts_run");
        answer_to *to = malloc(sizeof *to);
        if (!list || !run || !to) {
            free(to);
            simlink_reply_error(l, e->request_id, "the app does not use AppIntents, so it has no shortcuts");
            return 1;
        }
        *to = (answer_to){ l, e->request_id };
        if (e->type == SIMLINK_SHORTCUTS) list(to, shortcut_done);
        else run(e->text, to, shortcut_done);
        return 1;
    }
    if (e->type == SIMLINK_LOCATION) {
        void (*move)(double, double, double, double, double);
        void (*turn)(double);
        *(void **)&move = dlsym(RTLD_DEFAULT, "tapsim_move");
        *(void **)&turn = dlsym(RTLD_DEFAULT, "tapsim_set_heading");
        if (!move || !turn) { simlink_reply_error(l, e->request_id, "the app does not use CoreLocation"); return 1; }
        if (!isnan(e->heading)) turn(e->heading);
        if (!isnan(e->latitude)) move(e->latitude, e->longitude, e->altitude, e->speed, e->course);
        simlink_reply_ok(l, e->request_id);
        return 1;
    }
    if (e->type == SIMLINK_ROUTE) {
        char *problem = follow_route(e->text, e->speed);
        if (problem) simlink_reply_error(l, e->request_id, problem); else simlink_reply_ok(l, e->request_id);
        free(problem);
        return 1;
    }
    if (e->type == SIMLINK_BUSY) {
        const char *what = simlink_app_waits_for();
        char *text = quote(what ? what : "");
        if (text) reply_with(l, e->request_id, "result", text); else simlink_reply_ok(l, e->request_id);
        free(text);
        return 1;
    }
    if (e->type == SIMLINK_PUSH || e->type == SIMLINK_SOUND) {
        int push = e->type == SIMLINK_PUSH;
        char *(*receive)(const char *);
        *(void **)&receive = dlsym(RTLD_DEFAULT, push ? "tapsim_receive_push" : "tapsim_sound_event");
        char *problem = receive ? receive(e->text) : NULL;
        if (!receive) simlink_reply_error(l, e->request_id, push ? "the app does not use UserNotifications" : "the app does not use AVFoundation");
        else if (problem) simlink_reply_error(l, e->request_id, problem);
        else simlink_reply_ok(l, e->request_id);
        free(problem);
        return 1;
    }
    if (e->type == SIMLINK_NOTIFICATIONS || e->type == SIMLINK_NOW_PLAYING) {
        int sound = e->type == SIMLINK_NOW_PLAYING;
        char *(*ask)(const char *);
        *(void **)&ask = dlsym(RTLD_DEFAULT, sound ? "tapsim_now_playing" : "tapsim_notifications");
        char *result = ask ? ask(e->text) : NULL;
        if (result) reply_result(l, e->request_id, result);
        else simlink_reply_error(l, e->request_id, sound ? "the app does not use MediaPlayer, so the lock screen knows nothing about its sound" : "the app does not use UserNotifications");
        free(result);
        return 1;
    }
    return 0;
}
