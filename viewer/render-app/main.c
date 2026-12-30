/*
 * The real renderer (rendering/) connected to the viewer: a card that springs
 * to the other side when tapped, with a label. It is also the shortest example
 * of a main loop that joins the two, for UIKit to follow.
 */
#include "../link/simlink.h"
#include "simrender.h"

#include <math.h>
#include <poll.h>
#include <stdio.h>
#include <string.h>
#include <time.h>

static double now(void) {
    struct timespec t;
    clock_gettime(CLOCK_MONOTONIC, &t);
    return t.tv_sec + t.tv_nsec / 1e9;
}

static const double CARD = 160;
static double W, H;
static int moved, dark;
static SrLayer *root, *card, *title;

static SrRect card_frame(void) { return sr_rect(24, moved ? H - CARD - 60 : 160, W - 48, CARD); }

static void set_title(void) {
    SrText *text = sr_text_create();
    SrTextAttributes a = sr_text_attributes_default();
    a.font = sr_font_create("system", 28, 700, false);
    a.color = dark ? sr_rgba(1, 1, 1, 1) : sr_rgba(0, 0, 0, 1);
    const char *s = moved ? "Moved" : "Tap the card";
    sr_text_append(text, s, strlen(s), &a);
    SrParagraphStyle style = sr_paragraph_style_default();
    SrTextLayout *layout = sr_text_layout_create(text, &style);
    SrContext *context = sr_context_create_recording(sr_size(W - 48, 40));
    sr_context_draw_text(context, layout, sr_point(0, 0));
    SrPicture *picture = sr_context_finish_recording(context);
    sr_layer_set_picture(title, picture);
    sr_release(picture);
    sr_release(context);
    sr_release(layout);
    sr_release((void *)a.font);
    sr_release(text);
}

static void build(void) {
    root = sr_layer_create(SR_LAYER_PLAIN);
    sr_layer_set_rect(root, SR_BOUNDS, sr_rect(0, 0, W, H));
    sr_layer_set_point(root, SR_POSITION, W / 2, H / 2);
    title = sr_layer_create(SR_LAYER_PLAIN);
    sr_layer_set_rect(title, SR_BOUNDS, sr_rect(0, 0, W - 48, 40));
    sr_layer_set_point(title, SR_POSITION, W / 2, 100);
    card = sr_layer_create(SR_LAYER_GRADIENT);
    double colors[8] = { 0.35, 0.34, 0.84, 1, 0.0, 0.48, 1, 1 };
    sr_layer_set(card, SR_GRADIENT_COLORS, colors, 8);
    sr_layer_set_number(card, SR_CORNER_RADIUS, 24);
    sr_layer_set_number(card, SR_SHADOW_OPACITY, 0.3);
    sr_layer_set_number(card, SR_SHADOW_RADIUS, 12);
    sr_layer_set_point(card, SR_SHADOW_OFFSET, 0, 6);
    sr_layer_set_rect(card, SR_BOUNDS, sr_rect(0, 0, W - 48, CARD));
    sr_layer_set_point(card, SR_POSITION, W / 2, card_frame().origin.y + CARD / 2);
    sr_layer_insert(root, title, -1);
    sr_layer_insert(root, card, -1);
    set_title();
}

static void move_card(void) {
    double from = card_frame().origin.y + CARD / 2;
    moved = !moved;
    double to = card_frame().origin.y + CARD / 2;
    sr_layer_set_point(card, SR_POSITION, W / 2, to);
    SrAnimation *a = sr_animation_create(SR_KEY_POSITION_Y, sr_spring_settling_duration(1, 200, 20, 0));
    sr_animation_add_keyframe(a, 0, &from, 1);
    sr_animation_add_keyframe(a, 1, &to, 1);
    sr_animation_set_spring(a, 1, 200, 20, 0);
    sr_layer_add_animation(card, a, "move", now());
    sr_release(a);
    set_title();
}

static void reply_tree(simlink *link, int64_t id) {
    char json[600];
    SrRect f = card_frame();
    snprintf(json, sizeof json,
             "{\"role\":\"application\",\"label\":\"Renderer\",\"frame\":[0,0,%g,%g],\"children\":["
             "{\"role\":\"staticText\",\"label\":\"%s\",\"identifier\":\"title\",\"frame\":[24,80,%g,40]},"
             "{\"role\":\"button\",\"label\":\"Card\",\"identifier\":\"card\",\"frame\":[%g,%g,%g,%g]}]}",
             W, H, moved ? "Moved" : "Tap the card", W - 48, f.origin.x, f.origin.y, f.size.width, f.size.height);
    simlink_reply_tree(link, id, json);
}

int main(void) {
    simlink *link = simlink_connect(NULL);
    if (!link) {
        fprintf(stderr, "Could not connect. Start this app through the viewer.\n");
        return 1;
    }
    simlink_hello(link, "Renderer", "dev.linuxsim.renderer", 0);
    SrSurface *surface = NULL;
    SrLayer *pressed = NULL;
    int64_t idle[64];
    int idle_count = 0, animating = 0;

    for (;;) {
        struct pollfd pfd = { simlink_fd(link), POLLIN, 0 };
        poll(&pfd, 1, animating ? 16 : -1);

        simlink_event e;
        int more;
        while ((more = simlink_next(link, &e)) == 1) {
            switch (e.type) {
            case SIMLINK_CONFIGURE:
                W = e.width;
                H = e.height;
                dark = e.dark;
                surface = sr_surface_create(W, H, e.scale);
                build();
                break;
            case SIMLINK_TOUCH: {
                SrLayer *hit = sr_layer_hit_test(root, sr_point(e.x, e.y), now());
                if (e.phase == SIMLINK_BEGAN) pressed = hit;
                else if (e.phase == SIMLINK_ENDED && hit == card && pressed == card) move_card();
                break;
            }
            case SIMLINK_TREE: reply_tree(link, e.request_id); break;
            case SIMLINK_IDLE:
                if (idle_count < 64) idle[idle_count++] = e.request_id;
                break;
            case SIMLINK_APPEARANCE:
                dark = e.dark;
                set_title();
                simlink_reply_ok(link, e.request_id);
                break;
            default: simlink_reply_error(link, e.request_id, "not supported by this app");
            }
        }
        if (more < 0) return 0;
        if (!surface) continue;

        double t = now();
        animating = sr_layer_tick(root, t);
        /* Straight into the memory that the server reads. */
        int width = sr_surface_pixel_width(surface);
        void *pixels = simlink_begin_frame(link, width, sr_surface_pixel_height(surface));
        sr_surface_set_pixels(surface, pixels, (int64_t)width * 4);
        if (sr_surface_render(surface, root, t, dark ? sr_rgba(0, 0, 0, 1) : sr_rgba(0.95, 0.95, 0.97, 1))) simlink_end_frame(link);
        if (!animating) {
            for (int i = 0; i < idle_count; i++) simlink_reply_ok(link, idle[i]);
            idle_count = 0;
        }
    }
}
