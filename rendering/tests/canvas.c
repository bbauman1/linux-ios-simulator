// The pages of test-apps/02-canvas-uikit, drawn straight on the engine:
// simrender_canvas <output directory> <Pattern@3x.png>
// scripts/compare-canvas.py checks them against Apple's screenshots.
#include "simrender.h"

#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static const SrColor BLUE = {0.24, 0.39, 0.87, 1}, RED = {0.90, 0.28, 0.30, 1}, GREEN = {0.19, 0.64, 0.42, 1},
                     YELLOW = {1.00, 0.70, 0.14, 1}, WHITE = {1, 1, 1, 1}, CLEAR = {0, 0, 0, 0};
static SrLayer *page;
static int cells;
static SrImage *pattern;

static void place(SrLayer *l) {
    sr_layer_set_rect(l, SR_BOUNDS, sr_rect(0, 0, 100, 100));
    sr_layer_set_point(l, SR_POSITION, 70 + (cells % 3) * 120, 140 + cells / 3 * 120);
    cells++;
    sr_layer_insert(page, l, -1);
    sr_release(l);
}
static SrLayer *box(SrColor c) {
    SrLayer *l = sr_layer_create(SR_LAYER_PLAIN);
    sr_layer_set_color(l, SR_BACKGROUND_COLOR, c);
    sr_layer_set_number(l, SR_EDGE_ANTIALIASING, 0);
    place(l);
    return l;
}
static SrLayer *child(SrLayer *parent, SrRect frame, SrColor c) {
    SrLayer *l = sr_layer_create(SR_LAYER_PLAIN);
    sr_layer_set_frame(l, frame);
    sr_layer_set_color(l, SR_BACKGROUND_COLOR, c);
    sr_layer_set_number(l, SR_EDGE_ANTIALIASING, 0);
    sr_layer_insert(parent, l, -1);
    sr_release(l);
    return l;
}
static void corner(SrLayer *l, double r, int curve) {
    sr_layer_set_number(l, SR_CORNER_RADIUS, r);
    sr_layer_set_number(l, SR_CORNER_CURVE, curve);
}
static SrColor faded(SrColor c, double a) { c.a = a; return c; }

static void shapes(void) {
    box(BLUE);
    corner(box(BLUE), 20, SR_CORNER_UIKIT);
    corner(box(BLUE), 30, SR_CORNER_CONTINUOUS);
    corner(box(BLUE), 50, SR_CORNER_UIKIT);
    SrLayer *l = box(WHITE);
    sr_layer_set_number(l, SR_BORDER_WIDTH, 4);
    sr_layer_set_color(l, SR_BORDER_COLOR, RED);
    l = box(YELLOW);
    corner(l, 20, SR_CORNER_UIKIT);
    sr_layer_set_number(l, SR_BORDER_WIDTH, 1);
    l = box(WHITE);
    sr_layer_set_number(l, SR_SHADOW_OPACITY, 0.3);
    sr_layer_set_number(l, SR_SHADOW_RADIUS, 8);
    sr_layer_set_point(l, SR_SHADOW_OFFSET, 0, 4);
    sr_layer_set_number(box(GREEN), SR_OPACITY, 0.5);
    box(faded(GREEN, 0.5));
    l = box(RED);
    corner(l, 30, SR_CORNER_UIKIT);
    sr_layer_set_number(l, SR_CORNER_MASK, SR_CORNER_TOP_LEFT | SR_CORNER_BOTTOM_RIGHT);
    l = box(YELLOW);
    corner(l, 30, SR_CORNER_UIKIT);
    sr_layer_set_number(l, SR_MASKS_TO_BOUNDS, 1);
    child(l, sr_rect(50, 50, 100, 100), BLUE);
    child(box(YELLOW), sr_rect(60, 60, 50, 50), BLUE);
}

static SrPath *star(void) {
    SrPath *p = sr_path_create();
    for (int i = 0; i < 5; i++) {
        double a = i * 4 * M_PI / 5 - M_PI / 2, x = 50 + 42 * cos(a), y = 52 + 42 * sin(a);
        if (i) sr_path_line(p, x, y); else sr_path_move(p, x, y);
    }
    sr_path_close(p);
    return p;
}
static void paths(void) {
    static const int joins[] = {SR_JOIN_MITER, SR_JOIN_ROUND, SR_JOIN_BEVEL}, caps[] = {SR_CAP_BUTT, SR_CAP_ROUND, SR_CAP_SQUARE};
    for (int i = 0; i < 12; i++) {
        SrContext *c = sr_context_create_recording(sr_size(100, 100));
        SrPath *p = i < 3 ? star() : sr_path_create();
        if (i < 2) { sr_context_set_fill_color(c, RED); sr_context_draw_path(c, p, i ? SR_DRAW_EVEN_ODD : SR_DRAW_FILL); }
        else if (i == 2) { sr_context_set_stroke_color(c, RED); sr_context_set_line_width(c, 2); sr_context_draw_path(c, p, SR_DRAW_STROKE); }
        else if (i < 6) {
            sr_path_move(p, 18, 75); sr_path_line(p, 40, 28); sr_path_line(p, 60, 72); sr_path_line(p, 82, 25);
            sr_context_set_stroke_color(c, BLUE);
            sr_context_set_line_width(c, 12);
            sr_context_set_line_join(c, (SrLineJoin)joins[i - 3]);
            sr_context_set_line_cap(c, (SrLineCap)caps[i - 3]);
            sr_context_draw_path(c, p, SR_DRAW_STROKE);
        } else if (i == 6) {
            const double dash[] = {12, 6};
            sr_context_set_stroke_color(c, GREEN);
            sr_context_set_line_width(c, 4);
            sr_context_set_line_dash(c, 0, dash, 2);
            sr_context_stroke_rect(c, sr_rect(15, 15, 70, 70));
        } else if (i == 7) {
            sr_path_move(p, 10, 80); sr_path_cubic(p, 40, -20, 60, 120, 90, 20);
            sr_context_set_stroke_color(c, GREEN);
            sr_context_set_line_width(c, 5);
            sr_context_draw_path(c, p, SR_DRAW_STROKE);
        } else if (i == 8) {
            sr_path_move(p, 50, 50);
            sr_path_add_arc(p, sr_point(50, 50), 40, 0, 1.5 * M_PI, true);
            sr_path_close(p);
            sr_context_set_fill_color(c, YELLOW);
            sr_context_draw_path(c, p, SR_DRAW_FILL);
        } else if (i == 9) {
            for (int k = 0; k < 10; k++) sr_context_fill_rect(c, sr_rect(10, 8 + k * (9 + 1.0 / 12), 80, 1.0 / 3));
        } else if (i == 10) {
            sr_path_add_ellipse(p, sr_rect(15, 15, 70, 70));
            sr_context_clip_path(c, p, false);
            sr_context_set_fill_color(c, BLUE); sr_context_fill_rect(c, sr_rect(0, 0, 50, 100));
            sr_context_set_fill_color(c, YELLOW); sr_context_fill_rect(c, sr_rect(50, 0, 50, 100));
        } else {
            sr_path_add_corner_rect(p, sr_rect(10, 25, 80, 50), 16, SR_CORNER_ALL, SR_CORNER_BEZIER_PATH);
            sr_context_set_fill_color(c, BLUE);
            sr_context_set_line_width(c, 3);
            sr_context_draw_path(c, p, SR_DRAW_FILL | SR_DRAW_STROKE);
        }
        SrPicture *pic = sr_context_finish_recording(c);
        sr_layer_set_picture(box(sr_rgba(0.95, 0.95, 0.95, 1)), pic);
        sr_release(pic); sr_release(c); sr_release(p);
    }
}

static void gradient(int type, int n, const SrColor *c, const double *loc, double x0, double y0, double x1, double y1) {
    SrLayer *l = sr_layer_create(SR_LAYER_GRADIENT);
    sr_layer_set_number(l, SR_GRADIENT_TYPE, type);
    sr_layer_set(l, SR_GRADIENT_COLORS, &c[0].r, 4 * n);
    if (loc) sr_layer_set(l, SR_GRADIENT_LOCATIONS, loc, n);
    sr_layer_set_point(l, SR_GRADIENT_START, x0, y0);
    sr_layer_set_point(l, SR_GRADIENT_END, x1, y1);
    place(l);
}
static void gradients(void) {
    const SrColor a[] = {BLUE, RED}, b[] = {BLUE, YELLOW, RED}, r[] = {YELLOW, RED}, k[] = {BLUE, RED, BLUE}, f[] = {BLUE, faded(BLUE, 0)};
    const double loc[] = {0, 0.2, 1};
    gradient(SR_GRADIENT_LINEAR, 2, a, NULL, 0.5, 0, 0.5, 1);
    gradient(SR_GRADIENT_LINEAR, 2, a, NULL, 0, 0, 1, 1);
    gradient(SR_GRADIENT_LINEAR, 3, b, loc, 0.5, 0, 0.5, 1);
    gradient(SR_GRADIENT_RADIAL, 2, r, NULL, 0.5, 0.5, 1, 1);
    gradient(SR_GRADIENT_CONIC, 3, k, NULL, 0.5, 0.5, 1, 0.5);
    gradient(SR_GRADIENT_LINEAR, 2, f, NULL, 0.5, 0, 0.5, 1);
}

static SrAffine turn(double a) { SrAffine t = {cos(a), sin(a), -sin(a), cos(a), 0, 0}; return t; }
static void transforms(void) {
    sr_layer_set_affine_transform(box(BLUE), turn(M_PI / 12));
    sr_layer_set_affine_transform(box(BLUE), (SrAffine){0.5, 0, 0, 0.8, 0, 0});
    double k = 0.6 * sqrt(0.5);
    sr_layer_set_affine_transform(box(BLUE), (SrAffine){k, k, -k, k, 10, -10});
    SrLayer *l = child(box(GREEN), sr_rect(20, 10, 70, 40), YELLOW);
    sr_layer_set_point(l, SR_ANCHOR_POINT, 0, 0);
    sr_layer_set_point(l, SR_POSITION, 20, 10);
    sr_layer_set_affine_transform(l, turn(M_PI / 9));
    l = box(CLEAR);
    sr_layer_set_number(l, SR_OPACITY, 0.5);
    child(l, sr_rect(10, 10, 50, 50), RED);
    child(l, sr_rect(40, 40, 50, 50), BLUE);
    double s = sin(M_PI / 4), c = cos(M_PI / 4), m = -1.0 / 300;
    SrTransform3D t = {{c, 0, -s, -s * m, 0, 1, 0, 0, s, 0, c, c * m, 0, 0, 0, 1}};
    sr_layer_set_transform(box(RED), SR_TRANSFORM, t);
}

static SrLayer *image(int gravity) {
    SrLayer *l = box(sr_rgba(0.9, 0.9, 0.9, 1));
    sr_layer_set_image(l, pattern);
    sr_layer_set_number(l, SR_CONTENTS_GRAVITY, gravity);
    sr_layer_set_number(l, SR_MASKS_TO_BOUNDS, 1);
    return l;
}
static void images(void) {
    image(SR_GRAVITY_RESIZE); image(SR_GRAVITY_RESIZE_ASPECT); image(SR_GRAVITY_RESIZE_ASPECT_FILL);
    image(SR_GRAVITY_CENTER); image(SR_GRAVITY_TOP_LEFT); image(SR_GRAVITY_BOTTOM_RIGHT);
    corner(image(SR_GRAVITY_RESIZE_ASPECT_FILL), 50, SR_CORNER_UIKIT);
    sr_layer_set_color(image(SR_GRAVITY_CENTER), SR_CONTENTS_TINT, GREEN);
    SrSize s = sr_image_size(pattern);
    SrLayer *l = image(SR_GRAVITY_RESIZE);
    sr_layer_set_number(l, SR_CONTENTS_TILED, 1);
    sr_layer_set_rect(l, SR_CONTENTS_CENTER,
                      sr_rect(20 / s.width, 8 / s.height, (s.width - 28) / s.width, (s.height - 16) / s.height));
}

typedef struct { const char *text, *family; double size, weight; } Piece;
static void append(SrText *t, const char *s, const char *family, double size, double weight, void (*edit)(SrTextAttributes *)) {
    SrFont *f = sr_font_create(family, size, weight, false);
    SrTextAttributes a = sr_text_attributes_default();
    a.font = f;
    if (edit) edit(&a);
    sr_text_append(t, s, strlen(s), &a);
    sr_release(f);
}
// UILabel: centred vertically, truncating the tail.
static void add(double y, double height, SrText *t, SrTextAlign align, int lines, double spacing) {
    SrParagraphStyle st = sr_paragraph_style_default();
    st.max_width = 350; st.max_height = height; st.max_lines = lines; st.align = align; st.line_spacing = spacing;
    st.line_break = SR_BREAK_TRUNCATE_TAIL;
    SrTextLayout *l = sr_text_layout_create(t, &st);
    double h = ceil(sr_text_layout_size(l).height * 3 - 1e-6) / 3;
    SrContext *c = sr_context_create_recording(sr_size(350, height));
    sr_context_draw_text(c, l, sr_point(0, floor((height - h) / 2 * 3 + 0.5 + 1e-6) / 3));
    SrPicture *p = sr_context_finish_recording(c);
    sr_layer_set_picture(child(page, sr_rect(20, y, 350, height), CLEAR), p);
    sr_release(p); sr_release(c); sr_release(l); sr_release(t);
}
static void plain(double y, double height, const char *s, double size, SrTextAlign align, int lines, double spacing) {
    SrText *t = sr_text_create();
    append(t, s, "system", size, 400, NULL);
    add(y, height, t, align, lines, spacing);
}
static void underline(SrTextAttributes *a) { a->underline = SR_LINE_SINGLE; }
static void strike(SrTextAttributes *a) { a->strikethrough = SR_LINE_SINGLE; }
static void kern(SrTextAttributes *a) { a->kern = 4; }
static void red(SrTextAttributes *a) { a->color = RED; }
static void text(void) {
    const char *lorem = "The quick brown fox jumps over the lazy dog, then turns around and does it all over again.";
    SrText *t = sr_text_create();
    append(t, "Thin ", "system", 17, 200, NULL); append(t, "Regular ", "system", 17, 400, NULL); append(t, "Medium ", "system", 17, 500, NULL);
    append(t, "Bold ", "system", 17, 700, NULL); append(t, "Black", "system", 17, 900, NULL);
    add(80, 24, t, SR_ALIGN_NATURAL, 1, 0);
    t = sr_text_create();
    append(t, "Default ", "system", 17, 400, NULL); append(t, "Serif ", "system-serif", 17, 400, NULL);
    append(t, "Rounded ", "system-rounded", 17, 400, NULL); append(t, "Mono", "system-mono", 17, 400, NULL);
    add(114, 24, t, SR_ALIGN_NATURAL, 1, 0);
    plain(150, 24, "Left aligned", 17, SR_ALIGN_LEFT, 1, 0);
    plain(180, 24, "Centered", 17, SR_ALIGN_CENTER, 1, 0);
    plain(210, 24, "Right aligned", 17, SR_ALIGN_RIGHT, 1, 0);
    plain(245, 66, lorem, 17, SR_ALIGN_NATURAL, 0, 0);
    plain(320, 24, lorem, 17, SR_ALIGN_NATURAL, 1, 0);
    plain(350, 44, lorem, 17, SR_ALIGN_NATURAL, 2, 0);
    plain(405, 90, lorem, 17, SR_ALIGN_NATURAL, 0, 8);
    t = sr_text_create();
    append(t, "Underline", "system", 17, 400, underline); append(t, " ", "system", 17, 400, NULL); append(t, "Strike", "system", 17, 400, strike);
    append(t, " ", "system", 17, 400, NULL); append(t, "Kern", "system", 17, 400, kern); append(t, " ", "system", 17, 400, NULL); append(t, "Color", "system", 17, 400, red);
    add(505, 24, t, SR_ALIGN_NATURAL, 1, 0);
    plain(540, 24, "Ünïcödé  日本語  العربية  हिन्दी", 17, SR_ALIGN_NATURAL, 1, 0);
    plain(570, 28, "Emoji 👋🏽 👩‍👩‍👧 🇯🇵", 17, SR_ALIGN_NATURAL, 1, 0);
    static const int sizes[] = {11, 13, 15, 20, 28};
    for (int i = 0; i < 5; i++) {
        char s[32];
        snprintf(s, sizeof s, "%d point text", sizes[i]);
        plain(610 + i * 32, 36, s, sizes[i], SR_ALIGN_NATURAL, 1, 0);
    }
}

static void write_bytes(void *f, const void *d, size_t n) { fwrite(d, 1, n, (FILE *)f); }
int main(int argc, char **argv) {
    if (argc < 3) return 2;
    FILE *f = fopen(argv[2], "rb");
    static char buf[1 << 20];
    size_t n = f ? fread(buf, 1, sizeof buf, f) : 0;
    if (f) fclose(f);
    pattern = sr_image_create_encoded(buf, n, 3);
    if (!pattern) { fprintf(stderr, "cannot read %s\n", argv[2]); return 1; }
    const struct { const char *name; void (*draw)(void); } pages[] = {{"shapes", shapes}, {"paths", paths}, {"gradients", gradients},
        {"transforms", transforms}, {"images", images}, {"text", text}};
    for (int i = 0; i < 6; i++) {
        page = sr_layer_create(SR_LAYER_PLAIN);
        sr_layer_set_frame(page, sr_rect(0, 0, 402, 874));
        cells = 0;
        pages[i].draw();
        SrSurface *s = sr_surface_create(402, 874, 3);
        sr_surface_render(s, page, 0, WHITE);
        char path[1024];
        snprintf(path, sizeof path, "%s/%s.png", argv[1], pages[i].name);
        SrImage *img = sr_surface_copy_image(s);
        f = fopen(path, "wb");
        if (!f || !sr_image_encode(img, -1, write_bytes, f)) return 1;
        fclose(f);
        sr_release(img); sr_release(s); sr_release(page);
    }
    sr_release(pattern);
    return 0;
}
