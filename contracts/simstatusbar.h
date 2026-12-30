// The status bar that iOS draws over an app: time, signal, Wi-Fi and battery. It also has the home indicator. Shared by the hosts of UIKit and SwiftUI
// apps, which draw it last, above everything else. Needs only simrender.h.
//
// The shapes are our own, fitted to screenshots of iOS 18.0 (iPhone 16) and iOS 27.2 (iPhone 17): 9:41, full signal and
// Wi-Fi, and a full, charging battery. Other screen sizes are guesses. It takes no part in accessibility trees.
#pragma once
#include <math.h>
#include <stdbool.h>
#include <stdint.h>
#include <simrender.h>

/// Whether the bar's contents should be light, for an app that leaves that to the system. iOS then goes by the page under
/// the bar, not by dark mode: a white page in dark mode has black contents. `pixels` is the finished frame, four bytes a
/// pixel in any order of red, green and blue with alpha last. Looks beside the contents, so it doesn't matter if they are
/// already in the picture. Measured in glass apps on iOS 27.2:
/// it turns light at gray 0.3 on the way down, is still light at 0.6 on the way up and dark at 0.8. There the time and the
/// icons at the right each go by the page near them. iOS 18 isn't measured, and gets one look for both.
typedef enum { SIM_BAR_DARK = 0, SIM_BAR_TIME_LIGHT = 1, SIM_BAR_ICONS_LIGHT = 2, SIM_BAR_LIGHT = 3 } SimBarLook;
static inline int sim_status_bar_wants_light(const void *pixels, int64_t bytes_per_row, double scale, double width, double safe_top, int ios, int was) {
    const double spots[6] = {0.03, 0.08, 0.28, 0.33, 0.62, 0.67};
    double sum[2] = {0, 0};
    for (int i = 0; i < 6; i++) for (int k = 1; k <= 3; k++) {
        const uint8_t *p = (const uint8_t *)pixels + (int64_t)(safe_top * k / 4 * scale) * bytes_per_row + (int64_t)(spots[i] * width * scale) * 4;
        sum[i > 3] += (p[0] + 2 * p[1] + p[2]) / 1020.0;
    }
    if (ios < 26) { sum[0] = (sum[0] + sum[1]) / 18; return sum[0] < 0.35 ? SIM_BAR_LIGHT : sum[0] > 0.7 ? SIM_BAR_DARK : was; }
    int look = 0;
    for (int side = 0; side < 2; side++) {
        double tone = sum[side] / (side ? 6 : 12);
        look |= tone < 0.35 ? 1 << side : tone > 0.7 ? 0 : was & 1 << side;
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

/// Draws the bar across the top of a screen `width` points wide. `safe_top` is the height of the safe area at the top, and
/// `ios` the major version, `look` a SimBarLook. On its side, a phone shows no status bar, so don't call this then.
static inline void sim_status_bar_draw(SrContext *c, double width, double safe_top, int ios, int look) {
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

/// The bar at the bottom for swiping home, on iOS 18 as it rests: it is fainter than right after a new page comes up, when
/// Apple's is black or white. iOS 27.2 shows none in the captures. Draw it above everything, like the status bar.
/// `light` is for a dark page. Devices with a home button have a `safe_bottom` of 0, and no such bar.
static inline void sim_home_indicator_draw(SrContext *c, double width, double height, double safe_bottom, int ios, bool light) {
    if (ios >= 27 || safe_bottom <= 0) return;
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
