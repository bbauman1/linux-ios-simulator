// Draws sample screens to PNG files: simrender_scenes <output directory>
#include "simrender.h"

#include <math.h>
#include <stdio.h>
#include <string.h>

static SrColor grey(double w) { return sr_rgba(w, w, w, 1); }
static const SrColor kWhite = {1, 1, 1, 1}, kBlack = {0, 0, 0, 1}, kBlue = {0.20, 0.40, 0.90, 1};

static SrTextLayout *layout(const char *s, double size, double weight, SrColor color, SrParagraphStyle style) {
    SrFont *font = sr_font_create("system", size, weight, false);
    SrTextAttributes a = sr_text_attributes_default();
    a.font = font;
    a.color = color;
    SrText *t = sr_text_create();
    sr_text_append(t, s, strlen(s), &a);
    SrTextLayout *l = sr_text_layout_create(t, &style);
    sr_release(t);
    sr_release(font);
    return l;
}
static void add(SrLayer *parent, SrLayer *child) { sr_layer_insert(parent, child, -1); sr_release(child); }
static SrLayer *box(SrLayer *parent, SrRect frame, SrColor color, double radius) {
    SrLayer *l = sr_layer_create(SR_LAYER_PLAIN);
    sr_layer_set_frame(l, frame);
    sr_layer_set_color(l, SR_BACKGROUND_COLOR, color);
    sr_layer_set_number(l, SR_CORNER_RADIUS, radius);
    add(parent, l);
    return l;
}
// What UILabel does: one line, centred vertically in its frame.
static SrLayer *label(SrLayer *parent, SrRect frame, const char *s, double size, double weight, SrColor color, SrTextAlign align, int lines) {
    SrParagraphStyle st = sr_paragraph_style_default();
    st.align = align;
    st.max_width = frame.size.width;
    st.max_height = frame.size.height;
    st.max_lines = lines;
    st.line_break = SR_BREAK_TRUNCATE_TAIL;
    SrTextLayout *t = layout(s, size, weight, color, st);
    SrContext *c = sr_context_create_recording(frame.size);
    sr_context_draw_text(c, t, sr_point(0, (frame.size.height - sr_text_layout_size(t).height) / 2));
    SrPicture *p = sr_context_finish_recording(c);
    SrLayer *l = sr_layer_create(SR_LAYER_PLAIN);
    sr_layer_set_frame(l, frame);
    sr_layer_set_picture(l, p);
    sr_layer_set_name(l, s);
    add(parent, l);
    sr_release(p);
    sr_release(c);
    sr_release(t);
    return l;
}
static SrLayer *screen(double w, double h, SrColor color) {
    SrLayer *root = sr_layer_create(SR_LAYER_PLAIN);
    sr_layer_set_frame(root, sr_rect(0, 0, w, h));
    sr_layer_set_color(root, SR_BACKGROUND_COLOR, color);
    return root;
}
static int save(SrLayer *root, double w, double h, double time, const char *dir, const char *name) {
    char path[1024];
    snprintf(path, sizeof path, "%s/%s.png", dir, name);
    SrSurface *s = sr_surface_create(w, h, 3);
    int ok = sr_surface_render(s, root, time, kWhite) && sr_surface_write_png(s, path);
    sr_release(s);
    sr_release(root);
    if (!ok) fprintf(stderr, "could not write %s\n", path);
    return !ok;
}

// The same screen as test-apps/01-hello-uikit.
static int hello(const char *dir, double w, double h, const char *name) {
    SrLayer *root = screen(w, h, kWhite);
    SrLayer *square = box(root, sr_rect((w - 120) / 2, 200, 120, 120), kBlue, 24);
    sr_layer_set_number(square, SR_CORNER_CURVE, SR_CORNER_UIKIT);
    label(root, sr_rect(20, 352, w - 40, 41), "Hello, world", 34, 700, kBlack, SR_ALIGN_CENTER, 1);
    label(root, sr_rect(20, 405, w - 40, 21), "Tapped 0 times", 17, 400, grey(0.4), SR_ALIGN_CENTER, 1);
    SrLayer *button = box(root, sr_rect((w - 200) / 2, 458, 200, 50), kBlue, 12);
    sr_layer_set_number(button, SR_CORNER_CURVE, SR_CORNER_UIKIT);
    label(button, sr_rect(0, 0, 200, 50), "Tap me", 17, 600, kWhite, SR_ALIGN_CENTER, 1);
    return save(root, w, h, 0, dir, name);
}

static int gallery(const char *dir) {
    const double W = 390, H = 844;
    SrLayer *root = screen(W, H, grey(0.95));
    label(root, sr_rect(16, 12, 300, 41), "Gallery", 34, 700, kBlack, SR_ALIGN_LEFT, 1);

    // Gradients.
    for (int i = 0; i < 3; i++) {
        SrLayer *g = sr_layer_create(SR_LAYER_GRADIENT);
        const double colors[] = {1, 0.45, 0.2, 1, 0.9, 0.2, 0.5, 1, 0.35, 0.2, 0.9, 1};
        sr_layer_set_frame(g, sr_rect(16 + i * 122, 64, 114, 80));
        sr_layer_set(g, SR_GRADIENT_COLORS, colors, 12);
        sr_layer_set_number(g, SR_GRADIENT_TYPE, i);
        sr_layer_set_number(g, SR_CORNER_RADIUS, 16);
        sr_layer_set_number(g, SR_CORNER_CURVE, SR_CORNER_CONTINUOUS);
        if (i == 0) { sr_layer_set_point(g, SR_GRADIENT_START, 0, 0); sr_layer_set_point(g, SR_GRADIENT_END, 1, 1); }
        else { sr_layer_set_point(g, SR_GRADIENT_START, 0.5, 0.5); sr_layer_set_point(g, SR_GRADIENT_END, 1, i == 1 ? 1 : 0.5); }
        add(root, g);
    }

    // Shadow, border, masked corners, group opacity.
    SrLayer *card = box(root, sr_rect(16, 160, 114, 80), kWhite, 16);
    sr_layer_set_number(card, SR_SHADOW_OPACITY, 0.25);
    sr_layer_set_number(card, SR_SHADOW_RADIUS, 8);
    sr_layer_set_point(card, SR_SHADOW_OFFSET, 0, 4);
    label(card, sr_rect(0, 0, 114, 80), "Shadow", 15, 500, kBlack, SR_ALIGN_CENTER, 1);
    SrLayer *border = box(root, sr_rect(138, 160, 114, 80), sr_rgba(0.85, 0.92, 1, 1), 24);
    sr_layer_set_number(border, SR_BORDER_WIDTH, 3);
    sr_layer_set_color(border, SR_BORDER_COLOR, kBlue);
    sr_layer_set_number(border, SR_CORNER_MASK, SR_CORNER_TOP_LEFT | SR_CORNER_BOTTOM_RIGHT);
    SrLayer *half = box(root, sr_rect(260, 160, 114, 80), kBlue, 16);
    sr_layer_set_number(half, SR_OPACITY, 0.5);
    box(half, sr_rect(20, 20, 50, 40), sr_rgba(1, 0.3, 0.2, 1), 8);

    // Shapes: a progress ring, a dashed star, a clipped child.
    SrLayer *ring = sr_layer_create(SR_LAYER_SHAPE);
    SrPath *p = sr_path_create();
    sr_path_add_arc(p, sr_point(40, 40), 32, -M_PI / 2, 1.5 * M_PI, true);
    sr_layer_set_frame(ring, sr_rect(33, 256, 80, 80));
    sr_layer_set_path(ring, p);
    sr_layer_set_color(ring, SR_FILL_COLOR, sr_rgba(0, 0, 0, 0));
    sr_layer_set_color(ring, SR_STROKE_COLOR, sr_rgba(0.2, 0.75, 0.35, 1));
    sr_layer_set_number(ring, SR_LINE_WIDTH, 10);
    sr_layer_set_number(ring, SR_LINE_CAP, SR_CAP_ROUND);
    sr_layer_set_number(ring, SR_STROKE_END, 0.7);
    add(root, ring);
    sr_release(p);
    SrLayer *star = sr_layer_create(SR_LAYER_SHAPE);
    p = sr_path_create();
    for (int i = 0; i < 5; i++) {
        double a = -M_PI / 2 + i * 4 * M_PI / 5, x = 57 + 38 * cos(a), y = 42 + 38 * sin(a);
        if (i) sr_path_line(p, x, y); else sr_path_move(p, x, y);
    }
    sr_path_close(p);
    const double dash[] = {5, 3};
    sr_layer_set_frame(star, sr_rect(138, 256, 114, 80));
    sr_layer_set_path(star, p);
    sr_layer_set_number(star, SR_FILL_EVEN_ODD, 1);
    sr_layer_set_color(star, SR_FILL_COLOR, sr_rgba(1, 0.8, 0.1, 1));
    sr_layer_set_color(star, SR_STROKE_COLOR, kBlack);
    sr_layer_set(star, SR_LINE_DASH_PATTERN, dash, 2);
    add(root, star);
    sr_release(p);
    SrLayer *clip = box(root, sr_rect(260, 256, 114, 80), kWhite, 16);
    sr_layer_set_number(clip, SR_MASKS_TO_BOUNDS, 1);
    SrLayer *turned = box(clip, sr_rect(50, 10, 90, 90), sr_rgba(0.6, 0.3, 0.8, 1), 0);
    sr_layer_set_affine_transform(turned, (SrAffine){cos(0.4), sin(0.4), -sin(0.4), cos(0.4), 0, 0});

    // Text.
    label(root, sr_rect(16, 350, 358, 66), "Long text wraps by word, then is cut short with an ellipsis when it runs out of the lines it is allowed to use on the screen, as this does here.", 17, 400, kBlack, SR_ALIGN_LEFT, 3);
    label(root, sr_rect(16, 420, 358, 22), "Emoji \xF0\x9F\x8E\x89\xF0\x9F\x91\xA9\xE2\x80\x8D\xF0\x9F\x92\xBB and \xE6\x97\xA5\xE6\x9C\xAC\xE8\xAA\x9E and \xD7\xA9\xD7\x9C\xD7\x95\xD7\x9D", 17, 400, kBlack, SR_ALIGN_LEFT, 1);
    SrFont *serif = sr_font_create("Georgia", 20, 400, true), *mono = sr_font_create("system-mono", 15, 400, false);
    SrText *t = sr_text_create();
    SrTextAttributes a = sr_text_attributes_default();
    a.font = serif; a.color = sr_rgba(0.7, 0.1, 0.1, 1);
    sr_text_append(t, "Serif italic, ", 14, &a);
    a = sr_text_attributes_default();
    a.font = mono; a.background = sr_rgba(1, 0.95, 0.5, 1);
    sr_text_append(t, "code()", 6, &a);
    a = sr_text_attributes_default();
    sr_text_append(t, " and ", 5, &a);
    a.underline = SR_LINE_SINGLE; a.color = kBlue;
    sr_text_append(t, "typography", 10, &a);
    a = sr_text_attributes_default();
    a.strikethrough = SR_LINE_SINGLE;
    sr_text_append(t, " gone", 5, &a);
    SrParagraphStyle st = sr_paragraph_style_default();
    st.max_width = 358;
    SrTextLayout *rich = sr_text_layout_create(t, &st);
    SrContext *c = sr_context_create_recording(sr_size(358, 60));
    sr_context_draw_text(c, rich, sr_point(0, 0));
    SrPicture *pic = sr_context_finish_recording(c);
    SrLayer *l = sr_layer_create(SR_LAYER_PLAIN);
    sr_layer_set_frame(l, sr_rect(16, 448, 358, 60));
    sr_layer_set_picture(l, pic);
    add(root, l);
    sr_release(pic); sr_release(c); sr_release(rich); sr_release(t); sr_release(serif); sr_release(mono);

    // Perspective, blur, colour matrix, then a frosted bar over everything.
    SrLayer *flip = box(root, sr_rect(16, 520, 114, 80), kBlue, 12);
    SrTransform3D m = {{cos(0.8), 0, -sin(0.8), -sin(0.8) * -1.0 / 300, 0, 1, 0, 0, sin(0.8), 0, cos(0.8), cos(0.8) * -1.0 / 300, 0, 0, 0, 1}};
    sr_layer_set_transform(flip, SR_TRANSFORM, m);
    label(flip, sr_rect(0, 0, 114, 80), "3D", 28, 700, kWhite, SR_ALIGN_CENTER, 1);
    SrLayer *blur = box(root, sr_rect(138, 520, 114, 80), kWhite, 12);
    label(blur, sr_rect(0, 0, 114, 80), "Blur", 28, 700, kBlack, SR_ALIGN_CENTER, 1);
    sr_layer_set_number(blur, SR_BLUR_RADIUS, 2);
    SrLayer *grey_card = box(root, sr_rect(260, 520, 114, 80), sr_rgba(1, 0.4, 0.1, 1), 12);
    const double mono_matrix[] = {.2126, .7152, .0722, 0, 0, .2126, .7152, .0722, 0, 0, .2126, .7152, .0722, 0, 0, 0, 0, 0, 1, 0};
    sr_layer_set(grey_card, SR_COLOR_MATRIX, mono_matrix, 20);
    label(grey_card, sr_rect(0, 0, 114, 80), "Grey", 28, 700, kWhite, SR_ALIGN_CENTER, 1);
    for (int i = 0; i < 8; i++) box(root, sr_rect(16 + i * 46, 640, 36, 90), sr_rgba(i / 7.0, 0.5, 1 - i / 7.0, 1), 18);
    SrLayer *bar = box(root, sr_rect(0, 690, W, 90), sr_rgba(1, 1, 1, 0.55), 0);
    sr_layer_set_number(bar, SR_BACKDROP_BLUR_RADIUS, 12);
    sr_layer_set_number(bar, SR_BACKDROP_SATURATION, 1.8);
    label(bar, sr_rect(0, 0, W, 90), "Frosted bar", 17, 600, kBlack, SR_ALIGN_CENTER, 1);

    // A mask: a gradient that fades the text out.
    SrLayer *fade = label(root, sr_rect(16, 790, 358, 41), "Fades to nothing at the end", 28, 700, kBlack, SR_ALIGN_LEFT, 1);
    SrLayer *mask = sr_layer_create(SR_LAYER_GRADIENT);
    const double ramp[] = {0, 0, 0, 1, 0, 0, 0, 0};
    sr_layer_set_frame(mask, sr_rect(0, 0, 358, 41));
    sr_layer_set(mask, SR_GRADIENT_COLORS, ramp, 8);
    sr_layer_set_point(mask, SR_GRADIENT_START, 0.3, 0.5);
    sr_layer_set_point(mask, SR_GRADIENT_END, 1, 0.5);
    sr_layer_set_mask(fade, mask);
    sr_release(mask);
    return save(root, W, H, 0, dir, "gallery");
}

int main(int argc, char **argv) {
    const char *dir = argc > 1 ? argv[1] : ".";
    return hello(dir, 393, 852, "hello-iphone16") | hello(dir, 402, 874, "hello-iphone17") | gallery(dir);
}
