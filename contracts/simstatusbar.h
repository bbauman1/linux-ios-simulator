// The status bar that iOS draws over an app: time, signal, Wi-Fi and battery. It also has the home indicator. Shared by the hosts of UIKit and SwiftUI
// apps, which draw it last, above everything else. Needs only simrender.h.
//
// The shapes are our own, fitted to screenshots of iOS 18.0 (iPhone 16) and iOS 27.2 (iPhone 17): 9:41, full signal and
// Wi-Fi, and a full, charging battery. Other screen sizes are guesses. It takes no part in accessibility trees.
#pragma once
#include <math.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <simrender.h>

/// Whether the bar's contents should be light, for an app that leaves that to the system. iOS then goes by the page under
/// the bar, not by dark mode: a white page in dark mode has black contents. `pixels` is the finished frame, four bytes a
/// pixel in any order of red, green and blue with alpha last. Looks beside the contents, so it doesn't matter if they are
/// already in the picture. Measured in glass apps on iOS 27.2:
/// it turns light at gray 0.3 (and over a violet of 0.364) on the way down, is still light at 0.6 on the way up and dark at 0.8 (and over systemYellow, 0.65). There the time and the
/// icons at the right each go by the page near them, but only if one side is much darker than the other: 0.2 and 0.9 give two looks, 0.2 and 0.7
/// one, by the middle of both (test app 14, pages solid, gradients, grays-on-materials and tinted). iOS 18 isn't measured, and gets one look for both.
/// For the first frame `was` is -1, or -2 in dark mode. iOS 27.2 then starts from dark contents, or light ones in dark mode: over a green of 0.46
/// and a gray of 0.5 they stay so, and over 0.57 in dark mode too (test apps 14, pages tinted, press and turned).
typedef enum { SIM_BAR_DARK = 0, SIM_BAR_TIME_LIGHT = 1, SIM_BAR_ICONS_LIGHT = 2, SIM_BAR_LIGHT = 3, SIM_BAR_WINDOWS = 4 /* on an iPad, when drawing only: the app can be beside others, so it has the dots */ } SimBarLook;
static inline int sim_status_bar_wants_light(const void *pixels, int64_t bytes_per_row, double scale, double width, double safe_top, int ios, int was) {
    const double spots[8] = {0.03, 0.08, 0.28, 0.33, 0.62, 0.67, 0.975, 0.985};  // at both sides of the time and of the icons
    double sum[2] = {0, 0};
    for (int i = 0; i < 8; i++) for (int k = 1; k <= 3; k++) {
        const uint8_t *p = (const uint8_t *)pixels + (int64_t)(safe_top * k / 4 * scale) * bytes_per_row + (int64_t)(spots[i] * width * scale) * 4;
        sum[i > 3] += (p[0] + 2 * p[1] + p[2]) / 1020.0;
    }
    if (ios < 26) { sum[0] = (sum[0] + sum[1]) / 24; return sum[0] < (was < 0 ? 0.5 : 0.35) ? SIM_BAR_LIGHT : sum[0] > 0.63 || was < 0 ? SIM_BAR_DARK : was; }
    if (was < 0) was = was == -2 ? SIM_BAR_LIGHT : SIM_BAR_DARK;
    int look = 0;
    for (int side = 0; side < 2; side++) {
        double tone = fabs(sum[0] - sum[1]) < 0.6 * 12 ? (sum[0] + sum[1]) / 24 : sum[side] / 12;
        look |= tone < 0.375 ? 1 << side : tone > 0.63 ? 0 : was & 1 << side;
    }
    return look;
}

static inline void sim__fill(SrContext *c, SrPath *p) { sr_context_draw_path(c, p, SR_DRAW_FILL); sr_release(p); }
// A piece of a ring around (x, y), opening upwards, `half` radians to each side.
static inline SrPath *sim__fan(double x, double y, double inner, double outer, double half) {
    SrPath *p = sr_path_create();
    const int n = 16;
    for (int i = 0; i <= n; i++) {
        double a = -half + 2 * half * i / n, px = x + outer * sin(a), py = y - outer * cos(a);
        if (i) sr_path_line(p, px, py); else sr_path_move(p, px, py);
    }
    if (inner <= 0) sr_path_line(p, x, y);
    else for (int i = n; i >= 0; i--) { double a = -half + 2 * half * i / n; sr_path_line(p, x + inner * sin(a), y - inner * cos(a)); }
    sr_path_close(p);
    return p;
}
static inline SrPath *sim__rounded(SrPath *p, double join) {  // p grown by join / 2, with round corners
    SrPath *edge = sr_path_copy_stroked(p, join, SR_CAP_ROUND, SR_JOIN_ROUND, 10), *sum = sr_path_copy_op(p, edge, SR_OP_UNION);
    sr_release(p); sr_release(edge);
    return sum;
}
static inline SrPath *sim__box(double x, double y, double w, double h, double r) {
    SrPath *p = sr_path_create();
    sr_path_add_corner_rect(p, sr_rect(x, y, w, h), r, SR_CORNER_ALL, SR_CORNER_CONTINUOUS);
    return p;
}

/// An iPad's bar, from iOS 18.0 on an 11-inch iPad Pro: time and date at the left, upright the dots for several windows in the middle. Apple leaves them out for apps that don't support all four orientations.
static inline bool sim_status_bar_is_pad(double safe_top) { return safe_top > 20 && safe_top < 40; }
static inline double sim__status_text(SrContext *c, SrFont *font, SrColor ink, const char *text, double x, double foot) {
    SrTextAttributes a = sr_text_attributes_default();
    a.font = font; a.color = ink;
    SrText *t = sr_text_create();
    sr_text_append(t, text, (int64_t)strlen(text), &a);
    SrParagraphStyle style = sr_paragraph_style_default();
    SrTextLayout *l = sr_text_layout_create(t, &style);
    SrTextLine line;
    if (sr_text_layout_line(l, 0, &line)) sr_context_draw_text(c, l, sr_point(x, foot - line.baseline));
    double wide = sr_text_layout_size(l).width;
    sr_release(l); sr_release(t);
    return wide;
}
static inline void sim__status_bar_draw_pad(SrContext *c, double width, int look) {
    double v = look & SIM_BAR_ICONS_LIGHT ? 1 : 0, w = look & SIM_BAR_TIME_LIGHT ? 1 : 0;
    SrColor ink = sr_rgba(v, v, v, 1), left_ink = sr_rgba(w, w, w, 1);
    sr_context_save(c);
    char day[32] = "";
    time_t now = time(NULL);
    struct tm parts;
    if (localtime_r(&now, &parts)) strftime(day, sizeof day, "%a %b %e", &parts);
    char *gap = strstr(day, "  ");  // %e fills days below 10 with a space
    if (gap) memmove(gap, gap + 1, strlen(gap));
    SrFont *font = sr_font_create(NULL, 12, 600, false);
    sim__status_text(c, font, left_ink, "9:41", 25, 16);
    sim__status_text(c, font, left_ink, "AM", 51.2, 16);
    sim__status_text(c, font, left_ink, day, 81, 16);
    sr_release(font);

    sr_context_set_fill_color(c, sr_rgba(v, v, v, 0.4));
    // Sideways there are no dots. The widest iPad is 1032 points wide upright.
    if (look & SIM_BAR_WINDOWS && width < 1040) for (int i = -1; i <= 1; i++) sim__fill(c, sim__box(width / 2 + 8 * i - 2.5, 9.5, 5, 5, 2.5));

    sr_context_set_fill_color(c, ink);
    const double bars[4] = {4.5, 6, 8, 10};
    for (int i = 0; i < 4; i++) sim__fill(c, sim__box(width - 91 + 4.5 * i, 17 - bars[i], 3, bars[i], 0.7));
    const double rings[3][2] = {{8.1, 10.1}, {4.65, 6.6}, {0, 3.1}};
    for (int i = 0; i < 3; i++) sim__fill(c, sim__fan(width - 63.5, 17, rings[i][0], rings[i][1], 0.768));

    double left = width - 52.5, top = 6;
    SrPath *ring = sim__box(left, top, 24, 12, 3.8), *hole = sim__box(left + 1, top + 1, 22, 10, 2.8);
    sr_context_set_fill_color(c, sr_rgba(v, v, v, 0.4));
    sim__fill(c, sr_path_copy_op(ring, hole, SR_OP_SUBTRACT));
    sr_release(ring); sr_release(hole);
    SrPath *tip = sr_path_create();
    sr_path_move(tip, left + 25, top + 4);
    sr_path_cubic(tip, left + 26.6, top + 4.7, left + 26.6, top + 7.3, left + 25, top + 8);
    sr_path_close(tip);
    sr_context_set_fill_color(c, sr_rgba(v, v, v, 0.5));
    sim__fill(c, tip);
    sr_context_set_fill_color(c, ink);
    sim__fill(c, sim__box(left + 2, top + 2, 20, 8, 2));
    sr_context_restore(c);
}

/// The same on iOS 27.2: higher, with the app's name after the date, and without dots. Apple's shows a full battery as charging
/// on a computer with a power cord, in green; ours is plain.
static inline void sim__status_bar_draw_glass_pad(SrContext *c, double width, int look, const char *name) {
    double v = look & SIM_BAR_ICONS_LIGHT ? 1 : 0, w = look & SIM_BAR_TIME_LIGHT ? 1 : 0;
    SrColor ink = sr_rgba(v, v, v, 1), left_ink = sr_rgba(w, w, w, 1);
    sr_context_save(c);
    char day[32] = "";
    time_t now = time(NULL);
    struct tm parts;
    if (localtime_r(&now, &parts)) strftime(day, sizeof day, "%a %b %e", &parts);
    char *gap = strstr(day, "  ");
    if (gap) memmove(gap, gap + 1, strlen(gap));
    SrFont *font = sr_font_create(NULL, 14, 500, false);
    sim__status_text(c, font, left_ink, "9:41", 25, 21.25);
    sim__status_text(c, font, left_ink, "AM", 55.7, 21.25);
    double end = 87.7 + sim__status_text(c, font, left_ink, day, 87.7, 21.25);
    sr_release(font);
    if (name && *name) {
        font = sr_font_create(NULL, 14, 700, false);
        sim__status_text(c, font, left_ink, name, end + 11.5, 21.25);
        sr_release(font);
    }
    sr_context_set_fill_color(c, ink);
    const double bars[4] = {5.7, 7.5, 9.5, 11.5};
    for (int i = 0; i < 4; i++) sim__fill(c, sim__box(width - 95 + 4.5 * i, 21.8 - bars[i], 3, bars[i], 1.2));
    const double rings[3][2] = {{8.7, 10.7}, {5, 7}, {0, 3.3}};
    for (int i = 0; i < 3; i++) sim__fill(c, sim__rounded(sim__fan(width - 66.5, 20.6, rings[i][0], rings[i][1], 0.76), 0.5));
    sim__fill(c, sim__box(width - 53, 10, 24, 12, 4.5));
    SrPath *tip = sr_path_create();
    sr_path_move(tip, width - 28, 13.8);
    sr_path_cubic(tip, width - 25.4, 14.4, width - 25.4, 17.6, width - 28, 18.2);
    sr_path_close(tip);
    sim__fill(c, tip);
    sr_context_restore(c);
}

/// Draws the bar across the top of a screen `width` points wide. `safe_top` is the height of the safe area at the top, and
/// `ios` the major version, `look` a SimBarLook. On its side, a phone shows no status bar, so don't call this then.
/// `name` is the app's, which an iPad shows on iOS 27.
static inline void sim_status_bar_draw(SrContext *c, double width, double safe_top, int ios, int look, const char *name) {
    if (ios >= 26 && sim_status_bar_is_pad(safe_top)) { sim__status_bar_draw_glass_pad(c, width, look, name); return; }
    if (sim_status_bar_is_pad(safe_top)) { sim__status_bar_draw_pad(c, width, look); return; }
    bool glass = ios >= 26, light = look & SIM_BAR_ICONS_LIGHT;
    double v = light ? 1 : 0, time = look & SIM_BAR_TIME_LIGHT ? 1 : 0;
    SrColor ink = sr_rgba(v, v, v, 1);
    // The baseline of the time, which is also the foot of the signal bars.
    double foot = safe_top >= 62 ? 38.67 : safe_top >= 59 ? 35.33 : safe_top >= 40 ? safe_top * 0.6 : safe_top * 0.5 + 6;
    double middle = foot - 6.1, right = width - (safe_top >= 62 ? 35.33 : safe_top >= 40 ? 32.67 : 8);
    double clock = safe_top >= 62 ? width * 0.1808 : safe_top >= 40 ? width * 0.1789 : width / 2;
    sr_context_save(c);

    SrFont *font = sr_font_create(NULL, safe_top >= 40 ? 17 : 12, 600, false);
    SrTextAttributes a = sr_text_attributes_default();
    a.font = font; a.color = sr_rgba(time, time, time, 1);
    SrText *t = sr_text_create();
    sr_text_append(t, "9:41", 4, &a);
    SrParagraphStyle style = sr_paragraph_style_default();
    SrTextLayout *l = sr_text_layout_create(t, &style);
    SrTextLine line;
    if (sr_text_layout_line(l, 0, &line)) sr_context_draw_text(c, l, sr_point(clock + 0.45 - sr_text_layout_size(l).width / 2, foot - line.baseline));
    sr_release(l); sr_release(t); sr_release(font);

    sr_context_set_fill_color(c, ink);
    const double old_bars[4] = {4.67, 7, 9.67, 12.33}, new_bars[4] = {6.33, 8.33, 10.67, 13};
    for (int i = 0; i < 4; i++) {
        double h = glass ? new_bars[i] : old_bars[i];
        sim__fill(c, sim__box(right - (glass ? 78.67 : 78.33) + 16.0 / 3 * i, foot - h, 10.0 / 3, h, glass ? 1.2 : 0.8));
    }

    double x = right - (glass ? 43.83 : 43.17);
    if (glass) {
        double y = foot + 0.63, half = 0.69;
        for (int i = 0; i < 2; i++) sim__fill(c, sim__rounded(sim__fan(x, y, (i ? 7.55 : 12.1) - 0.05, (i ? 7.55 : 12.1) + 0.05, i ? half - 0.03 : half), 2.55));
        sim__fill(c, sim__rounded(sim__fan(x, foot - 0.12, 0, 2.95, 0.79), 1));
    } else {
        const double rings[3][2] = {{9.85, 12.3}, {5.65, 8}, {0, 3.8}};
        for (int i = 0; i < 3; i++) sim__fill(c, sim__fan(x, foot, rings[i][0], rings[i][1], 0.768));
    }

    double top = middle - 6.5 + (glass ? 0.27 : -0.06), left = right - (glass ? 27.67 : 27.33);
    if (glass) {
        // A bolt with some space around it.
        const double bolt[6][2] = {{14.2, 0.5}, {8.3, 7.6}, {12.3, 7.6}, {10.9, 12.9}, {16.5, 5.8}, {12.6, 5.8}};
        SrPath *mark = sr_path_create(), *body = sim__box(left, top, 25, 13, 4.2);
        for (int i = 0; i < 6; i++) if (i) sr_path_line(mark, left + bolt[i][0], top + bolt[i][1]); else sr_path_move(mark, left + bolt[i][0], top + bolt[i][1]);
        sr_path_close(mark);
        mark = sim__rounded(mark, 0.5);
        SrPath *room = sim__rounded(sr_path_copy(mark), 2.2);
        sr_context_set_fill_color(c, sr_rgba(52 / 255.0, 199 / 255.0, 89 / 255.0, 1));
        sim__fill(c, sr_path_copy_op(body, room, SR_OP_SUBTRACT));
        SrPath *tip = sr_path_create();
        sr_path_move(tip, left + 25.67, top + 4.2);
        sr_path_cubic(tip, left + 28.33, top + 5, left + 28.33, top + 8.8, left + 25.67, top + 9.4);
        sr_path_close(tip);
        sim__fill(c, tip);
        sr_context_set_fill_color(c, sr_rgba(v, v, v, light ? 0.5 : 0.3));
        sim__fill(c, mark);
        sr_release(body); sr_release(room);
    } else {
        SrPath *ring = sim__box(left, top, 25, 13, 4.3), *hole = sim__box(left + 1, top + 1, 23, 11, 3.3);
        sr_context_set_fill_color(c, sr_rgba(v, v, v, 0.4));
        sim__fill(c, sr_path_copy_op(ring, hole, SR_OP_SUBTRACT));
        sr_release(ring); sr_release(hole);
        SrPath *tip = sr_path_create();
        sr_path_move(tip, left + 26, top + 4.4);
        sr_path_cubic(tip, left + 27.77, top + 5.2, left + 27.77, top + 7.8, left + 26, top + 8.6);
        sr_path_close(tip);
        sr_context_set_fill_color(c, sr_rgba(v, v, v, 0.5));
        sim__fill(c, tip);
        sr_context_set_fill_color(c, ink);
        sim__fill(c, sim__box(left + 2, top + 2, 21, 9, 2.4));
    }
    sr_context_restore(c);
}

/// A folding iPhone with its bars at the side has the time and the signals one below the other at the top of that bar, 84 points wide: a ring for the
/// battery with the Wi-Fi sign in it and four dots for the signal. Fitted to pictures of a catalog app by others (iPhone-Duo-by-Examples), not measured
/// on Apple's simulator yet. Outside (`closed`) it stands lower, below the camera in the corner.
static inline double sim__side_foot(double width, double height, bool closed) { return closed && height > width ? 98.67 : 46; }
static inline SrRect sim_status_side_place(double width, double height, bool closed) { return sr_rect(width - 84, 0, 84, sim__side_foot(width, height, closed) + 56); }
static inline SrPath *sim__arc(double x, double y, double radius, double from, double to, double thick) {
    SrPath *p = sr_path_create();
    for (int i = 0; i <= 32; i++) {
        double a = from + (to - from) * i / 32, px = x + radius * sin(a), py = y - radius * cos(a);
        if (i) sr_path_line(p, px, py); else sr_path_move(p, px, py);
    }
    SrPath *line = sr_path_copy_stroked(p, thick, SR_CAP_ROUND, SR_JOIN_ROUND, 10);
    sr_release(p);
    return line;
}
static inline void sim_status_side_draw(SrContext *c, double width, double height, bool closed, bool light) {
    const double foot = sim__side_foot(width, height, closed), x = width - 48.33, y = foot + 31.8, v = light ? 1 : 0;
    const SrColor ink = sr_rgba(v, v, v, 1);
    sr_context_save(c);
    SrFont *font = sr_font_create(NULL, 17, 600, false);
    SrTextAttributes a = sr_text_attributes_default();
    a.font = font; a.color = ink;
    SrText *t = sr_text_create();
    sr_text_append(t, "9:41", 4, &a);
    SrParagraphStyle style = sr_paragraph_style_default();
    SrTextLayout *l = sr_text_layout_create(t, &style);
    SrTextLine line;
    if (sr_text_layout_line(l, 0, &line)) sr_context_draw_text(c, l, sr_point(x - sr_text_layout_size(l).width / 2, foot - line.baseline));
    sr_release(l); sr_release(t); sr_release(font);
    sr_context_set_fill_color(c, sr_rgba(52 / 255.0, 199 / 255.0, 89 / 255.0, 1));
    for (int i = -1; i <= 1; i += 2) sim__fill(c, sim__arc(x, y, 18.9, i * 0.3, i * 2.08, 3.3));
    // The bolt of a battery that is charging, in the gap of the ring.
    const double bolt[6][2] = {{0.9, -5}, {-2.9, 0.7}, {-0.3, 0.7}, {-0.9, 5}, {2.9, -0.7}, {0.3, -0.7}};
    SrPath *mark = sr_path_create();
    for (int i = 0; i < 6; i++) if (i) sr_path_line(mark, x + bolt[i][0], y - 18.2 + bolt[i][1]); else sr_path_move(mark, x + bolt[i][0], y - 18.2 + bolt[i][1]);
    sr_path_close(mark);
    sr_context_set_fill_color(c, sr_rgba(v, v, v, 0.5));
    sim__fill(c, sim__rounded(mark, 0.4));
    sr_context_set_fill_color(c, ink);
    const double floor = y + 6.5;
    for (int i = 0; i < 2; i++) sim__fill(c, sim__rounded(sim__fan(x, floor + 0.63, (i ? 7.55 : 12.1) - 0.05, (i ? 7.55 : 12.1) + 0.05, i ? 0.66 : 0.69), 2.55));
    sim__fill(c, sim__rounded(sim__fan(x, floor - 0.12, 0, 2.95, 0.79), 1));
    for (int i = -3; i <= 3; i += 2) {
        double turn = i * 0.183, r = 19;
        sim__fill(c, sim__box(x + r * sin(turn) - 2, y + r * cos(turn) - 2, 4, 4, 2));
    }
    sr_context_restore(c);
}
/// Its colour goes by the page beside the time and the ring, with the limits of `sim_status_bar_wants_light`. How Apple's decides isn't measured.
static inline bool sim_status_side_wants_light(const void *pixels, int64_t bytes_per_row, double scale, double width, double height, bool closed, bool was_light) {
    const double foot = sim__side_foot(width, height, closed);
    double sum = 0;
    for (int i = 0; i < 2; i++) for (int k = 0; k < 4; k++) {
        const uint8_t *p = (const uint8_t *)pixels + (int64_t)((foot - 8 + 16 * k) * scale) * bytes_per_row + (int64_t)((width - (i ? 76 : 18)) * scale) * 4;
        sum += (p[0] + 2 * p[1] + p[2]) / 1020.0;
    }
    return sum / 8 < 0.375 || (sum / 8 <= 0.63 && was_light);
}

/// iOS 27.2: in place of the status bar, a window that is narrower than the iPad's screen has three dots on a piece of glass, before
/// the buttons of its first bar. Measured in a window 504 points wide.
static inline SrRect sim_window_buttons_place(void) { return sr_rect(20.5, 42.625, 42, 22.75); }
static inline SrRect sim_window_button(int i, SrColor *color) {
    static const double all[3][3] = {{224, 115, 102}, {238, 194, 97}, {122, 195, 97}};
    *color = sr_rgba(all[i][0] / 255, all[i][1] / 255, all[i][2] / 255, 1);
    return sr_rect(28.15 + 10.25 * i, 50.9, 6.2, 6.2);
}
static inline void sim_window_buttons_draw(SrContext *c, bool dark) {
    SrGlassShape shape = {sim_window_buttons_place(), 11.375, 11.375, 0, 0, 0, SR_CORNER_CIRCULAR};
    SrGlassStyle style = {SR_GLASS_REGULAR, dark, {0, 0, 0, 0}, 0, SR_GLASS_WITH_LIGHT};
    sr_context_fill_glass(c, &shape, 1, &style, 1, NULL);
    sr_context_save(c);
    for (int i = 0; i < 3; i++) {
        SrColor color;
        SrRect r = sim_window_button(i, &color);
        sr_context_set_fill_color(c, color);
        sim__fill(c, sim__box(r.origin.x, r.origin.y, r.size.width, r.size.height, r.size.width / 2));
    }
    sr_context_restore(c);
}

/// The curved handle in the lower right corner of an iPad with iOS 27, for the window's size.
static inline void sim_pad_handle_draw(SrContext *c, double width, double height, bool light) {
    SrPath *line = sr_path_create();
    double v = light ? 1 : 0;
    for (int i = 0; i <= 24; i++) {
        double a = 0.175 + (1.41 - 0.175) * i / 24, px = width - 30 + 24 * cos(a), py = height - 30 + 24 * sin(a);
        if (i) sr_path_line(line, px, py); else sr_path_move(line, px, py);
    }
    sr_context_save(c);
    sr_context_set_fill_color(c, sr_rgba(v, v, v, 0.5));
    sim__fill(c, sr_path_copy_stroked(line, 3, SR_CAP_ROUND, SR_JOIN_ROUND, 10));
    sr_context_restore(c);
    sr_release(line);
}
/// The bar at the bottom for swiping home, on iOS 18 as it rests: it is fainter than right after a new page comes up, when
/// Apple's is black or white. iOS 27.2 shows none on iPhones in the captures, and on an iPad also a handle for the window's size. Draw it above everything, like the status bar.
/// `light` is for a dark page. Devices with a home button have a `safe_bottom` of 0, and no such bar.
/// The Dynamic Island, black over everything. Apple's simulator leaves it out of screenshots and shows it in recordings, so
/// hosts draw it only with SIM_ISLAND=1. Measured on iOS 27.2 (iPhone 17); on other phones it is a guess.
static inline bool sim_island_shows(double width, double height, double safe_top) {
    static int on = -1;
    if (on < 0) { const char *e = getenv("SIM_ISLAND"); on = e && atoi(e) != 0; }
    return on && safe_top >= 59 && height > width;
}
static inline SrRect sim_island_place(double width, double safe_top) { return sr_rect((width - 376 / 3.0) / 2, safe_top - 48, 376 / 3.0, 110 / 3.0); }
static inline void sim_island_draw(SrContext *c, double width, double height, double safe_top) {
    if (!sim_island_shows(width, height, safe_top)) return;
    SrRect r = sim_island_place(width, safe_top);
    SrPath *p = sr_path_create();
    sr_path_add_corner_rect(p, r, r.size.height / 2, SR_CORNER_ALL, SR_CORNER_CIRCULAR);
    sr_context_save(c);
    sr_context_set_fill_color(c, sr_rgba(0, 0, 0, 1));
    sim__fill(c, p);
    sr_context_restore(c);
}
static inline void sim_home_indicator_draw(SrContext *c, double width, double height, double safe_bottom, int ios, bool light) {
    bool pad = height >= 700 && safe_bottom < 30;  // also in a narrow window; phones have 34 upright, and are lower on their side
    if ((ios >= 27 && !pad) || safe_bottom <= 0) return;
    // Apple's bar fades out some seconds after the app opens. Nearly all captures show only the handle beside it.
    if (pad && ios >= 26) { sim_pad_handle_draw(c, width, height, light); return; }
    if (pad) {  // Measured on an 11-inch iPad Pro, where it stays black.
        double v = light ? 1 : 0, long_side = floor(width * (width > height ? 0.26 : 0.3275));
        SrPath *bar = sr_path_create();
        sr_path_add_corner_rect(bar, sr_rect((width - long_side) / 2, height - 13, long_side, 5.5), 2.75, SR_CORNER_ALL, SR_CORNER_CIRCULAR);
        sr_context_save(c);
        sr_context_set_fill_color(c, sr_rgba(v, v, v, 1));
        sim__fill(c, bar);
        sr_context_restore(c);
        return;
    }
    double w = width > height ? 219 : 140, top = height - 13;
    const double ends[2] = {0, 1};
    // Over white it goes from gray 0.31 to 0.48, over black from 0.2 to 0.155.
    const SrColor dark[2] = {sr_rgba(0, 0, 0, 0.694), sr_rgba(0, 0, 0, 0.518)}, pale[2] = {sr_rgba(0.324, 0.324, 0.324, 0.63), sr_rgba(0.245, 0.245, 0.245, 0.63)};
    SrPath *p = sr_path_create();
    sr_path_add_corner_rect(p, sr_rect(ceil((width - w) * 1.5) / 3, top, w, 5), 2.5, SR_CORNER_ALL, SR_CORNER_CIRCULAR);
    sr_context_save(c);
    sr_context_clip_path(c, p, false);
    sr_context_draw_gradient(c, SR_GRADIENT_LINEAR, light ? pale : dark, ends, 2, sr_point(0, top), 0, sr_point(0, top + 5), 0, 3);
    sr_context_restore(c);
    sr_release(p);
}
/// Its colour, like `sim_status_bar_wants_light`, from the page to both sides of it.
static inline bool sim_home_indicator_wants_light(const void *pixels, int64_t bytes_per_row, double scale, double width, double height, bool was_light) {
    double sum = 0;
    for (int i = 0; i < 8; i++) {
        double x = i < 4 ? width * (0.06 + 0.05 * i) : width * (0.79 + 0.05 * (i - 4));
        const uint8_t *p = (const uint8_t *)pixels + (int64_t)((height - 10.5) * scale) * bytes_per_row + (int64_t)(x * scale) * 4;
        sum += (p[0] + 2 * p[1] + p[2]) / 1020.0;
    }
    return sum / 8 < 0.35 ? true : sum / 8 > 0.7 ? false : was_light;
}
