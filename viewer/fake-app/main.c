/*
 * A stand-in for a real app: a small grocery list drawn with Cairo. It behaves
 * enough like an iOS app (scrolling with momentum, an animated push transition,
 * text input, dark mode, push banners) to exercise the whole link protocol.
 */
#include "../link/simlink.h"
#include "SimSound/simsound.h"

#include <cairo.h>
#include <math.h>
#include <poll.h>
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

#define MAX_ITEMS 200
#define ROW 52.0
#define PI 3.14159265358979

enum { A_NONE, A_FIELD, A_ADD, A_ITEM, A_SETTINGS, A_BACK, A_DARK, A_SPIN, A_CRASH };
typedef struct { double x, y, w, h; int action, index; } Hit;

static simlink *sim;
static double W, H, scale_, top, bottom;
static int dark, configured, dirty = 1;

static char items[MAX_ITEMS][64];
static int done[MAX_ITEMS], item_count;
static char field[64];
static int focused, spinning;
static double scroll_y, velocity;
static double page;        /* 0 = list, 1 = settings, between = sliding */
static int page_target;
static char banner[128], location[64] = "Unknown", last_url[128] = "None";
static double banner_until;

static Hit hits[MAX_ITEMS + 16];
static int hit_count, pressed = -1, dragging;
static int64_t active_touch = -1;
static double start_y, last_y, last_time;

static cairo_t *cr;
static double origin; /* horizontal offset of the page being drawn */

static double now(void) {
    struct timespec t;
    clock_gettime(CLOCK_MONOTONIC, &t);
    return t.tv_sec + t.tv_nsec / 1e9;
}

/* ---- Sound: a second of A above middle C, twice as loud on the left ---- */

static simsound_voice *beeping;
static uint32_t beeped;

static void render(void *context, float *samples, uint32_t frames, int64_t time) {
    (void)context; (void)time;
    for (uint32_t i = 0; i < frames && beeped < SIMSOUND_RATE; i++, beeped++) {
        samples[i * 2] = 0.5f * (float)sin(2 * PI * 440 * beeped / SIMSOUND_RATE);
        samples[i * 2 + 1] = samples[i * 2] / 2;
    }
}

static void beep(void) {
    if (!getenv("FAKE_SOUND")) return;
    simsound_voice_stop(beeping);
    beeped = 0;
    simsound_note("beep.wav");
    beeping = simsound_voice_start(render, NULL);
}

/* ---- Accessibility tree, written while drawing ---- */

static char *tree;
static size_t tree_len, tree_cap;

static void put(const char *format, ...) {
    va_list args;
    for (;;) {
        va_start(args, format);
        int n = vsnprintf(tree + tree_len, tree_cap - tree_len, format, args);
        va_end(args);
        if (tree_len + (size_t)n < tree_cap) { tree_len += (size_t)n; return; }
        tree_cap = tree_cap * 2 + (size_t)n + 1024;
        tree = realloc(tree, tree_cap);
    }
}

static void put_string(const char *s) {
    put("\"");
    for (; *s; s++) {
        if (*s == '"' || *s == '\\') put("\\%c", *s);
        else if ((unsigned char)*s < 32) put(" ");
        else put("%c", *s);
    }
    put("\"");
}

static void ax_open(const char *role, const char *label, const char *id, const char *value,
                    double x, double y, double w, double h) {
    if (tree_len && tree[tree_len - 1] == '}') put(",");
    put("{\"role\":\"%s\",\"label\":", role);
    put_string(label);
    put(",\"identifier\":\"%s\",\"value\":", id);
    put_string(value);
    put(",\"frame\":[%g,%g,%g,%g],\"children\":[", x, y, w, h);
}

static void ax_close(void) { put("]}"); }

static void ax(const char *role, const char *label, const char *id, const char *value,
               double x, double y, double w, double h) {
    ax_open(role, label, id, value, x, y, w, h);
    ax_close();
}

/* ---- Drawing ---- */

typedef enum { BACKGROUND, CARD, TEXT, SECONDARY, LINE, TINT, GREEN, RED, WHITE } Color;

static void color(Color c) {
    static const unsigned light_[] = { 0xF2F2F7, 0xFFFFFF, 0x000000, 0x8A8A8E, 0xD8D8DC, 0x007AFF, 0x34C759, 0xFF3B30, 0xFFFFFF };
    static const unsigned dark_[] = { 0x000000, 0x1C1C1E, 0xFFFFFF, 0x98989F, 0x38383A, 0x0A84FF, 0x30D158, 0xFF453A, 0xFFFFFF };
    unsigned v = (dark ? dark_ : light_)[c];
    cairo_set_source_rgb(cr, (v >> 16) / 255.0, (v >> 8 & 255) / 255.0, (v & 255) / 255.0);
}

static void round_rect(double x, double y, double w, double h, double r, Color c) {
    cairo_new_sub_path(cr);
    cairo_arc(cr, x + w - r, y + r, r, -PI / 2, 0);
    cairo_arc(cr, x + w - r, y + h - r, r, 0, PI / 2);
    cairo_arc(cr, x + r, y + h - r, r, PI / 2, PI);
    cairo_arc(cr, x + r, y + r, r, PI, PI * 1.5);
    cairo_close_path(cr);
    color(c);
    cairo_fill(cr);
}

/* align: 0 left, 0.5 centre, 1 right. y is the vertical centre. */
static double text(const char *s, double x, double y, double size, int bold, double align, Color c) {
    cairo_text_extents_t e;
    cairo_select_font_face(cr, "Inter", CAIRO_FONT_SLANT_NORMAL,
                           bold ? CAIRO_FONT_WEIGHT_BOLD : CAIRO_FONT_WEIGHT_NORMAL);
    cairo_set_font_size(cr, size);
    cairo_text_extents(cr, s, &e);
    color(c);
    cairo_move_to(cr, x - e.x_advance * align, y + size * 0.36);
    cairo_show_text(cr, s);
    return e.x_advance;
}

static void hit(double x, double y, double w, double h, int action, int index) {
    if (page != page_target) return;
    hits[hit_count++] = (Hit){ x + origin, y, w, h, action, index };
}

static double list_top(void) { return top + 116; }
static double max_scroll(void) { return fmax(0, item_count * ROW + bottom + 16 - (H - list_top())); }

static int frames;

static void draw_list(void) {
    double y0 = list_top();
    int remaining = 0;
    for (int i = 0; i < item_count; i++) remaining += !done[i];
    cairo_save(cr);
    cairo_rectangle(cr, 0, y0, W, H - y0);
    cairo_clip(cr);
    ax_open("scrollView", "Items", "item-list", "", origin, y0, W, H - y0);
    for (int i = 0; i < item_count; i++) {
        double y = y0 + i * ROW - round(scroll_y * scale_) / scale_; /* whole pixels, like iOS */
        if (y + ROW <= y0 || y >= H) continue;
        char id[32];
        snprintf(id, sizeof id, "item-%d", i);
        color(CARD);
        cairo_rectangle(cr, 0, y, W, ROW);
        cairo_fill(cr);
        color(LINE);
        cairo_rectangle(cr, 56, y + ROW - 0.33, W - 56, 0.33);
        cairo_fill(cr);
        if (done[i]) {
            round_rect(20, y + 14, 24, 24, 12, GREEN);
            cairo_set_line_width(cr, 2);
            color(WHITE);
            cairo_move_to(cr, 26.5, y + 26.5);
            cairo_line_to(cr, 30.5, y + 30.5);
            cairo_line_to(cr, 37.5, y + 22);
            cairo_stroke(cr);
        } else {
            cairo_arc(cr, 32, y + 26, 11, 0, 2 * PI);
            cairo_set_line_width(cr, 1.5);
            color(SECONDARY);
            cairo_stroke(cr);
        }
        text(items[i], 56, y + ROW / 2, 17, 0, 0, done[i] ? SECONDARY : TEXT);
        ax("genericElement", items[i], id, done[i] ? "done" : "not done", origin, y, W, ROW);
        /* The list scrolls under the header, so only the visible part is tappable. */
        double visible = fmax(y, y0);
        hit(0, visible, W, y + ROW - visible, A_ITEM, i);
    }
    ax_close();
    cairo_restore(cr);

    char left[32];
    snprintf(left, sizeof left, "%d left", remaining);
    text("Groceries", 16, top + 30, 32, 1, 0, TEXT);
    ax("heading", "Groceries", "title", "", origin + 16, top + 10, 200, 40);
    text(left, W - 104, top + 32, 15, 0, 1, SECONDARY);
    ax("staticText", left, "remaining", "", origin + W - 164, top + 18, 60, 28);
    text("Settings", W - 16, top + 32, 17, 0, 1, TINT);
    ax("button", "Settings", "settings-button", "", origin + W - 92, top + 10, 84, 44);
    hit(W - 92, top + 10, 84, 44, A_SETTINGS, 0);

    round_rect(16, top + 60, W - 100, 44, 10, CARD);
    double end = 28;
    if (*field) end += text(field, 28, top + 82, 17, 0, 0, TEXT);
    else text("Add an item", 28, top + 82, 17, 0, 0, SECONDARY);
    if (focused) {
        color(TINT);
        cairo_rectangle(cr, end, top + 71, 2, 22);
        cairo_fill(cr);
    }
    ax("textField", "Add an item", "new-item-field", field, origin + 16, top + 60, W - 100, 44);
    hit(16, top + 60, W - 100, 44, A_FIELD, 0);
    round_rect(W - 76, top + 60, 60, 44, 10, TINT);
    text("Add", W - 46, top + 82, 17, 1, 0.5, WHITE);
    ax("button", "Add", "add-button", "", origin + W - 76, top + 60, 60, 44);
    hit(W - 76, top + 60, 60, 44, A_ADD, 0);
}

static void toggle(double y, const char *label, const char *id, int on, int action) {
    round_rect(16, y, W - 32, ROW, 10, CARD);
    text(label, 32, y + ROW / 2, 17, 0, 0, TEXT);
    round_rect(W - 83, y + 10.5, 51, 31, 15.5, on ? GREEN : LINE);
    round_rect(on ? W - 61 : W - 81, y + 12.5, 27, 27, 13.5, WHITE);
    ax("checkBox", label, id, on ? "1" : "0", origin + 16, y, W - 32, ROW);
    hit(16, y, W - 32, ROW, action, 0);
}

static void info(double y, const char *label, const char *id, const char *value) {
    round_rect(16, y, W - 32, ROW, 10, CARD);
    text(label, 32, y + ROW / 2, 17, 0, 0, TEXT);
    text(value, W - 32, y + ROW / 2, 17, 0, 1, SECONDARY);
    ax("staticText", label, id, value, origin + 16, y, W - 32, ROW);
}

static void draw_settings(void) {
    double y = top + 72;
    color(BACKGROUND);
    cairo_paint(cr);
    text("Back", 16, top + 26, 17, 0, 0, TINT);
    ax("button", "Back", "back-button", "", origin + 8, top + 4, 64, 44);
    hit(8, top + 4, 64, 44, A_BACK, 0);
    text("Settings", W / 2, top + 26, 17, 1, 0.5, TEXT);
    ax("heading", "Settings", "title", "", origin + W / 2 - 50, top + 4, 100, 44);
    toggle(y, "Dark Mode", "dark-switch", dark, A_DARK);
    toggle(y + 64, "Endless spinner", "spinner-switch", spinning, A_SPIN);
    info(y + 128, "Location", "location", location);
    info(y + 192, "Opened URL", "opened-url", last_url);
    round_rect(16, y + 256, W - 32, ROW, 10, CARD);
    text("Crash", W / 2, y + 256 + ROW / 2, 17, 0, 0.5, RED);
    ax("button", "Crash", "crash-button", "", origin + 16, y + 256, W - 32, ROW);
    hit(16, y + 256, W - 32, ROW, A_CRASH, 0);
    if (spinning) {
        double a = now() * 5;
        cairo_set_line_width(cr, 3);
        color(TINT);
        cairo_arc(cr, W / 2, y + 350, 14, a, a + 4.5);
        cairo_stroke(cr);
    }
}

static void draw(cairo_surface_t *surface) {
    hit_count = 0;
    tree_len = 0;
    cairo_save(cr);
    cairo_scale(cr, scale_, scale_);
    color(BACKGROUND);
    cairo_paint(cr);
    ax_open("application", "Groceries", "", "", 0, 0, W, H);
    double eased = page * page * (3 - 2 * page);
    if (page < 1) {
        cairo_save(cr);
        origin = -eased * W * 0.3;
        cairo_translate(cr, origin, 0);
        draw_list();
        cairo_restore(cr);
    }
    if (page > 0) {
        cairo_save(cr);
        origin = (1 - eased) * W;
        cairo_translate(cr, origin, 0);
        cairo_rectangle(cr, 0, 0, W, H);
        cairo_clip(cr);
        draw_settings();
        cairo_restore(cr);
    }
    origin = 0;
    if (*banner) {
        round_rect(10, top + 4, W - 20, 64, 18, LINE);
        text(banner, 30, top + 36, 15, 1, 0, TEXT);
        ax("notification", banner, "push-banner", "", 10, top + 4, W - 20, 64);
    }
    ax_close();
    text("9:41", 60, top / 2 + 6, 16, 1, 0.5, TEXT);
    round_rect(W / 2 - 68, H - 12, 136, 5, 2.5, TEXT);
    cairo_restore(cr);
    cairo_surface_flush(surface);
    if (getenv("FAKE_NOISE")) { /* like a photo that scrolls: no two pixels in a row are the same */
        unsigned char *data = cairo_image_surface_get_data(surface);
        int stride = cairo_image_surface_get_stride(surface), width = cairo_image_surface_get_width(surface), height = cairo_image_surface_get_height(surface);
        for (int y = height / 4; y < height / 4 * 3; y++)
            for (int x = 0; x < width; x++) ((uint32_t *)(void *)(data + (size_t)y * (size_t)stride))[x] = 0xFF000000u | ((uint32_t)(y * 9176 + x * 40503 + frames * 7919) * 2654435761u >> 8);
        frames++;
        cairo_surface_mark_dirty(surface);
    }
    simlink_send_frame(sim, cairo_image_surface_get_data(surface),
                       cairo_image_surface_get_width(surface),
                       cairo_image_surface_get_height(surface),
                       (size_t)cairo_image_surface_get_stride(surface), SIMLINK_BGRA8);
}

/* ---- Behaviour ---- */

static void add_item(void) {
    if (*field && item_count < MAX_ITEMS) {
        memmove(items[1], items[0], sizeof items[0] * (size_t)item_count);
        memmove(done + 1, done, sizeof *done * (size_t)item_count);
        strcpy(items[0], field);
        done[0] = 0;
        item_count++;
        printf("added item: %s\n", field);
    }
    *field = 0;
    scroll_y = 0;
}

static void perform(Hit h) {
    focused = h.action == A_FIELD;
    switch (h.action) {
    case A_ADD: add_item(); break;
    case A_ITEM: done[h.index] = !done[h.index]; beep(); break;
    case A_SETTINGS: page_target = 1; break;
    case A_BACK: page_target = 0; break;
    case A_DARK: dark = !dark; break;
    case A_SPIN: spinning = !spinning; break;
    case A_CRASH: fprintf(stderr, "Fatal error: crash button tapped\n"); abort();
    }
}

static int hit_test(double x, double y) {
    for (int i = hit_count - 1; i >= 0; i--) {
        Hit h = hits[i];
        if (x >= h.x && x < h.x + h.w && y >= h.y && y < h.y + h.h) return i;
    }
    return -1;
}

static void touch(const simlink_event *e) {
    if (e->phase == SIMLINK_BEGAN) {
        if (active_touch >= 0) return;
        active_touch = e->touch_id;
        /* Touching a moving list stops it, and is not a tap. */
        pressed = velocity ? -1 : hit_test(e->x, e->y);
        dragging = 0;
        velocity = 0;
        start_y = last_y = e->y;
        last_time = e->time_ms;
        return;
    }
    if (e->touch_id != active_touch) return;
    if (e->phase == SIMLINK_MOVED) {
        if (fabs(e->y - start_y) > 10) dragging = 1;
        if (dragging && page_target == 0 && start_y >= list_top()) {
            double dt = e->time_ms - last_time;
            scroll_y = fmin(max_scroll(), fmax(0, scroll_y - (e->y - last_y)));
            if (dt > 0) velocity = -(e->y - last_y) / dt * 1000;
        }
        last_y = e->y;
        last_time = e->time_ms;
        return;
    }
    active_touch = -1;
    if (!dragging && e->phase == SIMLINK_ENDED) {
        int i = hit_test(e->x, e->y);
        if (i >= 0 && i == pressed) perform(hits[i]);
        else focused = 0;
    }
    if (e->phase == SIMLINK_CANCELLED || e->time_ms - last_time > 60) velocity = 0;
}

static int animating(void) {
    return page != page_target || (velocity != 0 && active_touch < 0);
}

static void step(double dt) {
    if (page != page_target) {
        double d = dt / 0.35;
        page = page_target ? fmin(1, page + d) : fmax(0, page - d);
        dirty = 1;
    }
    if (velocity && active_touch < 0) {
        scroll_y += velocity * dt;
        velocity *= pow(0.998, dt * 1000);
        if (scroll_y <= 0 || scroll_y >= max_scroll() || fabs(velocity) < 8) velocity = 0;
        scroll_y = fmin(max_scroll(), fmax(0, scroll_y));
        dirty = 1;
    }
    if (*banner && now() > banner_until) { *banner = 0; dirty = 1; }
    if (spinning && page > 0) dirty = 1;
}

/* Good enough for a fixture: the first "body" or "alert" string in the payload. */
static void show_push(const char *json) {
    const char *p = strstr(json, "\"body\":\"");
    if (p) p += 8;
    else if ((p = strstr(json, "\"alert\":\""))) p += 9;
    if (!p) p = "Notification";
    size_t n = strcspn(p, "\"");
    snprintf(banner, sizeof banner, "%.*s", (int)(n < 100 ? n : 100), p);
    banner_until = now() + 4;
}

static void delete_character(void) {
    size_t n = strlen(field);
    while (n && ((unsigned char)field[--n] & 0xC0) == 0x80) {}
    field[n] = 0;
}

static void key(const simlink_event *e) {
    if (!strcmp(e->text, "background") || !strcmp(e->text, "foreground")) {
        printf("Now in the %s\n", e->text);
        fflush(stdout);
        simlink_reply_ok(sim, e->request_id);
        return;
    }
    if (!focused) { simlink_reply_error(sim, e->request_id, "no text field has focus"); return; }
    if (!strcmp(e->text, "return")) add_item();
    else if (!strcmp(e->text, "delete")) delete_character();
    else if (!strcmp(e->text, "escape")) focused = 0;
    simlink_reply_ok(sim, e->request_id);
}

/* What AppIntents has in real apps. simlink_serve looks these up by name. */
void tapsim_shortcuts_list(void *context, void (*done)(void *, const char *)) {
    done(context, "{\"shortcuts\":[{\"intent\":\"AddItem\",\"title\":\"Add Item\",\"phrases\":[\"Add to Groceries\"]}],"
                  "\"intents\":[{\"name\":\"AddItem\",\"title\":\"Add Item\",\"description\":null,"
                  "\"parameters\":[{\"name\":\"title\",\"type\":\"String\",\"required\":true,\"choices\":[]}]}]}");
}

void tapsim_shortcuts_run(const char *request, void *context, void (*done)(void *, const char *)) {
    if (strstr(request, "\"title\":\"2\"")) done(context, "{\"dialog\":\"Added \\\"2\\\"\",\"value\":\"2\"}");
    else done(context, "{\"error\":\"AddItem needs a value for \\\"title\\\" (String)\"}");
}

char *tapsim_now_playing(const char *request) {
    static int playing = 1;
    if (strstr(request, "\"next\"")) return strdup("{\"error\":\"the app doesn't listen to next. It listens to toggle\"}");
    if (strstr(request, "\"toggle\"")) playing = !playing;
    return strdup(playing ? "{\"title\":\"Song\",\"artist\":\"Singer\",\"elapsed\":65,\"duration\":190,\"playing\":true,\"artwork\":false,\"commands\":[\"toggle\"]}"
                          : "{\"title\":\"Song\",\"artist\":\"Singer\",\"elapsed\":65,\"duration\":190,\"playing\":false,\"artwork\":false,\"commands\":[\"toggle\"]}");
}

/* What UserNotifications has in real apps. */
char *tapsim_notifications(const char *request) {
    static int shown;
    if (strstr(request, "nope")) return strdup("{\"error\":\"no waiting notification has the identifier nope\"}");
    if (strstr(request, "\"deliver\":\"tea\"")) { shown = 1; show_push("{\"alert\":{\"body\":\"Tea is ready\"}}"); }
    return strdup(shown ? "{\"waiting\":[],\"shown\":[{\"id\":\"tea\",\"title\":\"Tea\",\"subtitle\":\"\",\"body\":\"Tea is ready\",\"actions\":[\"Stop\"]}]}"
                        : "{\"waiting\":[{\"id\":\"tea\",\"title\":\"Tea\",\"subtitle\":\"\",\"body\":\"Tea is ready\",\"when\":\"2030-01-01T09:00:00Z\",\"repeats\":true}],\"shown\":[]}");
}

int main(void) {
    static const char *names[] = {
        "Apples", "Bananas", "Bread", "Butter", "Carrots", "Cheddar", "Coffee", "Eggs",
        "Flour", "Garlic", "Honey", "Lemons", "Milk", "Mushrooms", "Oats", "Olive oil",
        "Onions", "Oranges", "Pasta", "Peanut butter", "Pepper", "Potatoes", "Rice", "Salmon",
        "Salt", "Spinach", "Sugar", "Tea", "Tomatoes", "Yogurt" };
    item_count = sizeof names / sizeof *names;
    for (int i = 0; i < item_count; i++) strcpy(items[i], names[i]);

    if (!(sim = simlink_connect(NULL))) {
        fprintf(stderr, "Could not connect. Start this app through the viewer: simview run -- %s\n", "fake-app");
        return 1;
    }
    simlink_hello(sim, "Groceries", "dev.linuxsim.fake-groceries",
                  getenv("FAKE_LANDSCAPE") ? SIMLINK_LANDSCAPE_PHONE | SIMLINK_LANDSCAPE_PAD : 0);

    cairo_surface_t *surface = NULL;
    int64_t idle_requests[64];
    int idle_count = 0;
    double last = now();
    for (;;) {
        int busy = animating() || (spinning && page > 0);
        struct pollfd pfd = { simlink_fd(sim), POLLIN, 0 };
        poll(&pfd, 1, busy ? 16 : *banner ? 100 : -1);

        double t = now();
        step(fmin(t - last, 0.05));
        last = t;

        simlink_event e;
        int more;
        while ((more = simlink_next(sim, &e)) == 1) {
            /* Input and tree requests must see everything handled so far. */
            if (dirty && configured) { draw(surface); dirty = 0; }
            if (e.type != SIMLINK_TREE && e.type != SIMLINK_IDLE) dirty = 1;
            switch (e.type) {
            case SIMLINK_TURN:
                if (getenv("FAKE_UPRIGHT") && e.width > e.height) { simlink_reply_error(sim, e.request_id, "this app only runs upright"); break; }
                simlink_reply_ok(sim, e.request_id);
                e.dark = dark;
                /* fall through */
            case SIMLINK_CONFIGURE:
                W = e.width; H = e.height; scale_ = e.scale;
                top = e.safe_top; bottom = e.safe_bottom; dark = e.dark;
                if (surface) { cairo_destroy(cr); cairo_surface_destroy(surface); }
                surface = cairo_image_surface_create(CAIRO_FORMAT_RGB24, (int)lround(W * scale_), (int)lround(H * scale_));
                cr = cairo_create(surface);
                configured = 1;
                printf("configured %gx%g at %gx\n", W, H, scale_);
                if (e.type == SIMLINK_CONFIGURE && getenv("FAKE_ASKS_TO_TURN")) simlink_ask_to_turn(sim, 1);
                break;
            case SIMLINK_TOUCH: touch(&e); break;
            case SIMLINK_TEXT:
                if (!focused) { simlink_reply_error(sim, e.request_id, "no text field has focus"); break; }
                strncat(field, e.text, sizeof field - strlen(field) - 1);
                simlink_reply_ok(sim, e.request_id);
                break;
            case SIMLINK_KEY: key(&e); break;
            case SIMLINK_TREE: simlink_reply_tree(sim, e.request_id, tree); break;
            case SIMLINK_IDLE:
                if (idle_count < 64) idle_requests[idle_count++] = e.request_id;
                break;
            case SIMLINK_APPEARANCE: dark = e.dark; simlink_reply_ok(sim, e.request_id); break;
            case SIMLINK_ACCESSIBILITY: printf("accessibility: %s\n", e.text); fflush(stdout); simlink_reply_ok(sim, e.request_id); break;
            case SIMLINK_LOCATION:
                if (e.latitude == e.latitude) snprintf(location, sizeof location, "%.4f, %.4f", e.latitude, e.longitude);
                else snprintf(location, sizeof location, "facing %.0f", e.heading);
                simlink_reply_ok(sim, e.request_id);
                break;
            case SIMLINK_ROUTE:
                snprintf(location, sizeof location, "%.40s at %.1f", e.text, e.speed);
                simlink_reply_ok(sim, e.request_id);
                break;
            case SIMLINK_BUSY: simlink_serve(sim, &e); break;
            case SIMLINK_PUSH: show_push(e.text); simlink_reply_ok(sim, e.request_id); break;
            case SIMLINK_OPEN_URL:
                snprintf(last_url, sizeof last_url, "%s", e.text);
                simlink_reply_ok(sim, e.request_id);
                break;
            case SIMLINK_SHORTCUTS: case SIMLINK_SHORTCUT: case SIMLINK_NOTIFICATIONS: case SIMLINK_NOW_PLAYING: simlink_serve(sim, &e); break;
            default: simlink_reply_error(sim, e.request_id, "not supported by this app");
            }
        }
        if (more < 0) return 0;
        if (dirty && configured) { draw(surface); dirty = 0; }
        if (!animating() && !(spinning && page > 0)) {
            for (int i = 0; i < idle_count; i++) simlink_reply_ok(sim, idle_requests[i]);
            idle_count = 0;
        }
    }
}
