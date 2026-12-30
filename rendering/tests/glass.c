// simrender_glass <backdrop.png> <out.png> <scale> <appearance> [shape...]
//   appearance: regular, regular-dark, clear, tint, tint-dark, frosted, frosted-dark, keyboard, keyboard-dark, lens, sidebar, sidebar-dark (a material)
//   shape: x,y,width,height,radius[,bottom radius] in points; "+" starts a container (spacing 30) for the shapes after it.
// simrender_glass --time [part of a name]: speed of a frame with an iPhone tab bar, with the content behind it moving.
#include "simrender.h"
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

// Of all cores together. It barely depends on what else the machine is doing.
static double cpu_ms(void) { struct timespec t; clock_gettime(CLOCK_PROCESS_CPUTIME_ID, &t); return (double)t.tv_sec * 1e3 + (double)t.tv_nsec / 1e6; }
static double now_ms(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return (double)t.tv_sec * 1e3 + (double)t.tv_nsec / 1e6; }

static SrImage *read_image(const char *path, double scale) {
    FILE *f = fopen(path, "rb");
    if (!f) return NULL;
    fseek(f, 0, SEEK_END);
    long n = ftell(f);
    rewind(f);
    void *data = malloc((size_t)n + 1);
    SrImage *i = data && fread(data, 1, (size_t)n, f) == (size_t)n ? sr_image_create_encoded(data, (size_t)n, scale) : NULL;
    free(data);
    fclose(f);
    return i;
}

static SrLayer *glass(SrLayer *parent, SrRect frame, double radius, const char *look) {
    SrLayer *l = sr_layer_create(SR_LAYER_PLAIN);
    sr_layer_set_frame(l, frame);
    sr_layer_set_number(l, SR_CORNER_RADIUS, radius);
    sr_layer_set_number(l, SR_CORNER_CURVE, SR_CORNER_CONTINUOUS);
    if (!strncmp(look, "sidebar", 7)) {
        SrMaterial m = sr_material_system(SR_MATERIAL_SIDEBAR, look[7]);
        sr_layer_set(l, SR_MATERIAL, (const double *)&m, sizeof m / sizeof(double));
        sr_layer_insert(parent, l, -1);
        sr_release(l);
        return l;
    }
    sr_layer_set_number(l, SR_GLASS, !strcmp(look, "clear") ? SR_GLASS_CLEAR : !strncmp(look, "frosted", 7) ? SR_GLASS_FROSTED : !strncmp(look, "keyboard", 8) ? SR_GLASS_KEYBOARD : !strcmp(look, "lens") ? SR_GLASS_LENS : SR_GLASS_REGULAR);
    sr_layer_set_number(l, SR_GLASS_DARK, strstr(look, "dark") != NULL);
    if (!strcmp(look, "tint")) sr_layer_set_color(l, SR_GLASS_TINT, sr_rgba(0, 136 / 255.0, 1, 1));
    if (!strcmp(look, "tint-dark")) sr_layer_set_color(l, SR_GLASS_TINT, sr_rgba(0, 145 / 255.0, 1, 1));
    sr_layer_insert(parent, l, -1);
    sr_release(l);
    return l;
}

// A scrolling grid of cards, like a shop.
static SrLayer *content(SrLayer *root) {
    SrLayer *list = sr_layer_create(SR_LAYER_PLAIN);
    sr_layer_set_frame(list, sr_rect(0, 0, 402, 874));
    sr_layer_insert(root, list, -1);
    for (int i = 0; i < 40; i++) {
        SrLayer *card = sr_layer_create(SR_LAYER_PLAIN), *dot = sr_layer_create(SR_LAYER_PLAIN);
        sr_layer_set_frame(card, sr_rect(16 + (i % 2) * 193, (i / 2) * 200, 177, 188));
        sr_layer_set_number(card, SR_CORNER_RADIUS, 12);
        sr_layer_set_color(card, SR_BACKGROUND_COLOR, sr_rgba(0.7 + 0.05 * (i % 6), 0.95 - 0.04 * (i % 5), 0.75 + 0.06 * (i % 4), 1));
        sr_layer_set_frame(dot, sr_rect(40, 44, 100, 100));
        sr_layer_set_number(dot, SR_CORNER_RADIUS, 50);
        sr_layer_set_color(dot, SR_BACKGROUND_COLOR, sr_rgba(0.15 * (i % 6), 0.5, 0.2 * (i % 5), 1));
        sr_layer_insert(card, dot, -1);
        sr_layer_insert(list, card, -1);
        sr_release(card);
        sr_release(dot);
    }
    sr_release(list);
    return list;
}
static int by_value(const void *a, const void *b) { double d = *(const double *)a - *(const double *)b; return (d > 0) - (d < 0); }

enum { NOTHING, OLD_BLUR, GLASS, GLASS_CLEAR, GLASS_ALERT, GLASS_SIX, GLASS_RESIZED, GLASS_STILL, GLASS_LENS, GLASS_CAPSULE, GLASS_SHEET, GLASS_SHEET_RESIZED, GLASS_KEYBOARD, TITLE_BLUR, CASES };
static void timing(const char *only) {
    static const char *names[CASES] = {"no bar", "tab bar, plain backdrop blur", "tab bar, regular glass", "tab bar, clear glass",
                                       "alert-sized glass (300 x 170)", "six glass pieces (bars, buttons, search)",
                                       "tab bar, glass changing size every frame", "tab bar, only content elsewhere moves", "tab bar with the lens being dragged", "tab bar with the selection capsule", "sheet (386 x 420)", "sheet changing height every frame", "on-screen keyboard (402 x 328)", "blur under a title bar (402 x 116)"};
    double base = 0, base_cpu = 0;
    for (int c = 0; c < CASES; c++) {
        if (c != NOTHING && only && !strstr(names[c], only)) continue;
        SrLayer *root = sr_layer_create(SR_LAYER_PLAIN);
        sr_layer_set_frame(root, sr_rect(0, 0, 402, 874));
        SrLayer *list = content(root), *bar = NULL, *lens = NULL, *below = NULL, *ticker = sr_layer_create(SR_LAYER_PLAIN);
        sr_layer_set_frame(ticker, sr_rect(20, 100, 40, 40));
        sr_layer_set_color(ticker, SR_BACKGROUND_COLOR, sr_rgba(1, 0, 0, 1));
        sr_layer_insert(root, ticker, -1);
        const SrRect tab = sr_rect(106.667, 791, 188.667, 62);
        if (c == OLD_BLUR) {
            bar = glass(root, tab, 31, "regular");
            sr_layer_set_number(bar, SR_GLASS, 0);
            sr_layer_set_number(bar, SR_BACKDROP_BLUR_RADIUS, 15);
        } else if (c == GLASS_ALERT) {
            glass(root, sr_rect(51, 352, 300, 170), 34, "frosted");
        } else if (c == GLASS_SHEET || c == GLASS_SHEET_RESIZED) {
            bar = glass(root, sr_rect(8, 446, 386, 420), 38, "frosted");
            sr_layer_set_number(bar, SR_GLASS_BOTTOM_RADIUS, 54);
        } else if (c == GLASS_KEYBOARD) {
            bar = glass(root, sr_rect(0, 546, 402, 328), 28, "keyboard");
            sr_layer_set_number(bar, SR_GLASS_BOTTOM_RADIUS, 54);
        } else if (c == TITLE_BLUR) {
            bar = sr_layer_create(SR_LAYER_PLAIN);
            sr_layer_set_frame(bar, sr_rect(0, 0, 402, 116));
            SrMaterial m = sr_material_system(SR_MATERIAL_SCROLL_EDGE, false);
            sr_layer_set(bar, SR_MATERIAL, (const double *)&m, sizeof m / sizeof(double));
            sr_layer_insert(root, bar, -1);
            sr_release(bar);
        } else if (c != NOTHING) {
            bar = glass(root, tab, 31, c == GLASS_CLEAR ? "clear" : "regular");
            if (c == GLASS_CAPSULE) {
                SrLayer *pill = sr_layer_create(SR_LAYER_PLAIN);
                sr_layer_set_frame(pill, sr_rect(4, 4, 94, 54));
                sr_layer_set_number(pill, SR_CORNER_RADIUS, 27);
                sr_layer_set_color(pill, SR_BACKGROUND_COLOR, sr_rgba(0, 0, 0, 1));
                sr_layer_set_number(pill, SR_BLEND_MODE, SR_BLEND_GLASS_FILL_LIGHT);
                sr_layer_insert(bar, pill, -1);
                sr_release(pill);
            }
            if (c == GLASS_LENS) {
                below = glass(root, sr_rect(100, 783, 119.3, 77), 38.5, "lens");
                sr_layer_set_number(below, SR_GLASS, SR_GLASS_LENS_BELOW);
                lens = glass(root, sr_rect(100, 783, 119.3, 77), 38.5, "lens");
            }
            if (c == GLASS_SIX) {
                glass(root, sr_rect(16, 62, 44, 44), 22, "regular");
                glass(root, sr_rect(342, 62, 44, 44), 22, "regular");
                glass(root, sr_rect(290, 62, 44, 44), 22, "regular");
                glass(root, sr_rect(324, 791, 62, 62), 31, "regular");
                glass(root, sr_rect(16, 731, 370, 48), 24, "regular");
            }
        }
        SrSurface *s = sr_surface_create(402, 874, 3);
        double t[120], cpu = 0;
        for (int f = 0; f < 120; f++) {
            if (c == GLASS_STILL) sr_layer_set_point(ticker, SR_POSITION, 40 + f, 120);
            else sr_layer_set_rect(list, SR_BOUNDS, sr_rect(0, 5 * f, 402, 874));
            if (c == GLASS_RESIZED) sr_layer_set_frame(bar, sr_rect(106.667 - f * 0.2, 791, 188.667 + f * 0.4, 62));
            if (c == GLASS_SHEET_RESIZED) sr_layer_set_frame(bar, sr_rect(8, 446 - f * 2.3, 386, 420 + f * 2.3));
            if (lens) sr_layer_set_frame(lens, sr_rect(100 + f * 0.7, 783, 119.3, 77)), sr_layer_set_frame(below, sr_rect(100 + f * 0.7, 783, 119.3, 77));
            double a = now_ms(), b = cpu_ms();
            sr_surface_render(s, root, f / 60.0, sr_rgba(1, 1, 1, 1));
            t[f] = now_ms() - a;
            cpu += (cpu_ms() - b) / 120;
        }
        qsort(t, 120, sizeof t[0], by_value);
        if (c == NOTHING) base = t[60], base_cpu = cpu;
        printf("%-46s median %6.2f ms, 95%% %6.2f ms, added %6.2f ms, on all cores together %6.2f ms\n", names[c], t[60], t[114], t[60] - base, cpu - base_cpu);
        sr_release(ticker);
        sr_release(s);
        sr_release(root);
    }
}

int main(int argc, char **argv) {
    if (argc >= 2 && !strcmp(argv[1], "--time")) { timing(argc > 2 ? argv[2] : NULL); return 0; }
    if (argc < 6) { fprintf(stderr, "see the top of glass.c\n"); return 2; }
    double scale = atof(argv[3]);
    SrImage *back = read_image(argv[1], scale);
    if (!back) { fprintf(stderr, "cannot read %s\n", argv[1]); return 1; }
    SrSize size = sr_image_size(back);
    SrLayer *root = sr_layer_create(SR_LAYER_PLAIN), *into = root;
    sr_layer_set_frame(root, sr_rect(0, 0, size.width, size.height));
    sr_layer_set_image(root, back);
    for (int i = 5; i < argc; i++) {
        int n; double v[6];
        if (!strcmp(argv[i], "+")) {
            into = sr_layer_create(SR_LAYER_PLAIN);
            sr_layer_set_frame(into, sr_rect(0, 0, size.width, size.height));
            sr_layer_set_number(into, SR_GLASS_SPACING, 30);
            sr_layer_insert(root, into, -1);
            sr_release(into);
        } else if ((n = sscanf(argv[i], "%lf,%lf,%lf,%lf,%lf,%lf", v, v + 1, v + 2, v + 3, v + 4, v + 5)) >= 5) {
            SrLayer *l = glass(into, sr_rect(v[0], v[1], v[2], v[3]), v[4], argv[4]);
            if (n == 6) sr_layer_set_number(l, SR_GLASS_BOTTOM_RADIUS, v[5]);
        }
    }
    SrSurface *s = sr_surface_create(size.width, size.height, scale);
    sr_surface_render(s, root, 0, sr_rgba(1, 1, 1, 1));
    bool ok = sr_surface_write_png(s, argv[2]);
    sr_release(s);
    sr_release(root);
    sr_release(back);
    return !ok;
}
