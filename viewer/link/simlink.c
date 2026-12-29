#include "simlink.h"

#include <errno.h>
#include <poll.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/socket.h>
#include <sys/un.h>
#include <unistd.h>

#define PROTOCOL_VERSION 1
#define MAX_MESSAGE (16u << 20)

struct simlink {
    int fd;
    int closed;
    uint8_t *in;
    size_t in_len, in_cap;
    char *text;         /* storage for simlink_event.text */
    uint32_t *previous; /* last frame sent, as RGBA */
    uint32_t *packed;   /* the changed area being sent */
    int width, height;
};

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

static int send_message(simlink *l, const char *json, const void *payload, size_t payload_len) {
    uint8_t head[8];
    size_t n = strlen(json);
    put_u32(head, (uint32_t)n);
    put_u32(head + 4, (uint32_t)payload_len);
    if (write_all(l, head, 8) || write_all(l, json, n)) return -1;
    return write_all(l, payload, payload_len);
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
    return l;
}

void simlink_close(simlink *l) {
    if (!l) return;
    close(l->fd);
    free(l->in);
    free(l->text);
    free(l->previous);
    free(l->packed);
    free(l);
}

int simlink_fd(const simlink *l) { return l->fd; }

int simlink_hello(simlink *l, const char *name, const char *bundle_id) {
    char *n = quote(name), *b = quote(bundle_id);
    int result = -1;
    if (n && b) {
        size_t cap = strlen(n) + strlen(b) + 96;
        char *json = malloc(cap);
        if (json) {
            snprintf(json, cap, "{\"type\":\"hello\",\"protocol\":%d,\"name\":%s,\"bundleId\":%s}",
                     PROTOCOL_VERSION, n, b);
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
        { "location", SIMLINK_LOCATION, NULL },   { "push", SIMLINK_PUSH, "payload" },
        { "openURL", SIMLINK_OPEN_URL, "url" },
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
    e->scale = number(json, "scale");
    e->safe_top = number(json, "safeTop");
    e->safe_bottom = number(json, "safeBottom");
    e->dark = boolean(json, "dark");
    e->phase = is(json, "phase", "began") ? SIMLINK_BEGAN
             : is(json, "phase", "moved") ? SIMLINK_MOVED
             : is(json, "phase", "ended") ? SIMLINK_ENDED : SIMLINK_CANCELLED;
    e->touch_id = (int64_t)number(json, "touchId");
    e->x = number(json, "x");
    e->y = number(json, "y");
    e->time_ms = number(json, "time");
    e->latitude = number(json, "latitude");
    e->longitude = number(json, "longitude");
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

/* ---- Frames ---- */

static inline uint32_t to_rgba(uint32_t p, simlink_pixel_format f) {
    if (f == SIMLINK_BGRA8) p = (p & 0x0000FF00u) | (p & 0x00FF0000u) >> 16 | (p & 0xFFu) << 16;
    return p | 0xFF000000u;
}

int simlink_send_frame(simlink *l, const void *pixels, int w, int h, size_t stride,
                       simlink_pixel_format format) {
    if (w <= 0 || h <= 0 || stride < (size_t)w * 4) return -1;
    size_t count = (size_t)w * (size_t)h;
    int fresh = !l->previous || w != l->width || h != l->height;
    if (fresh) {
        free(l->previous);
        free(l->packed);
        l->previous = malloc(count * 4);
        l->packed = malloc(count * 4);
        if (!l->previous || !l->packed) {
            free(l->previous);
            free(l->packed);
            l->previous = l->packed = NULL;
            return -1;
        }
        l->width = w;
        l->height = h;
    }
    int x0 = w, x1 = 0, y0 = h, y1 = 0;
    uint32_t *line = l->packed; /* free until the changed area is packed below */
    for (int y = 0; y < h; y++) {
        const uint32_t *src = (const uint32_t *)((const uint8_t *)pixels + (size_t)y * stride);
        uint32_t *old = l->previous + (size_t)y * (size_t)w;
        for (int x = 0; x < w; x++) line[x] = to_rgba(src[x], format);
        if (!fresh && !memcmp(line, old, (size_t)w * 4)) continue;
        int a = 0, b = w;
        if (!fresh) {
            while (line[a] == old[a]) a++;
            while (line[b - 1] == old[b - 1]) b--;
        }
        if (a < x0) x0 = a;
        if (b > x1) x1 = b;
        if (y < y0) y0 = y;
        y1 = y + 1;
        memcpy(old, line, (size_t)w * 4);
    }
    if (y1 == 0) return l->closed ? -1 : 0;
    int dw = x1 - x0, dh = y1 - y0;
    for (int y = 0; y < dh; y++)
        memcpy(l->packed + (size_t)y * (size_t)dw,
               l->previous + (size_t)(y + y0) * (size_t)w + x0, (size_t)dw * 4);
    char json[160];
    snprintf(json, sizeof json,
             "{\"type\":\"frame\",\"width\":%d,\"height\":%d,\"rect\":[%d,%d,%d,%d]}",
             w, h, x0, y0, dw, dh);
    return send_message(l, json, l->packed, (size_t)dw * (size_t)dh * 4);
}
