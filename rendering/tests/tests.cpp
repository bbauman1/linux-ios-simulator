// Unit tests. Prints each failure and returns the number of them.
#include "simrender.h"
#include "heic.h"

#include <algorithm>
#include <thread>
#include <utility>
#include <cmath>
#include <fstream>
#include <cstdio>
#include <cstring>
#include <string>
#include <array>
#include <atomic>
#include <vector>

static int failures, checks;
#define CHECK(c) do { checks++; if (!(c)) { failures++; std::printf("%s:%d: %s\n", __FILE__, __LINE__, #c); } } while (0)
#define NEAR(a, b, tol) do { checks++; double a_ = (a), b_ = (b); if (!(std::fabs(a_ - b_) <= (tol))) { failures++; std::printf("%s:%d: %s = %g, expected %g\n", __FILE__, __LINE__, #a, a_, b_); } } while (0)

struct Pixels {
    std::vector<uint8_t> v; int w, h;
    const uint8_t *at(int x, int y) const { return &v[(size_t)(y * w + x) * 4]; }
};
static Pixels read(const SrImage *i) {
    Pixels p{{}, sr_image_pixel_width(i), sr_image_pixel_height(i)};
    p.v.resize((size_t)(p.w * p.h) * 4);
    CHECK(sr_image_read_rgba(i, p.v.data(), p.w * 4, true));
    return p;
}
static Pixels render(SrLayer *root, double w, double h, double scale, double time = 0) {
    SrSurface *s = sr_surface_create(w, h, scale);
    CHECK(sr_surface_render(s, root, time, sr_rgba(1, 1, 1, 1)));
    SrImage *i = sr_surface_copy_image(s);
    Pixels p = read(i);
    sr_release(i); sr_release(s);
    return p;
}
static bool is(const uint8_t *p, int r, int g, int b, int a = 255, int tol = 2) {
    bool ok = std::abs(p[0] - r) <= tol && std::abs(p[1] - g) <= tol && std::abs(p[2] - b) <= tol && std::abs(p[3] - a) <= tol;
    if (!ok) std::printf("  pixel %d %d %d %d\n", p[0], p[1], p[2], p[3]);
    return ok;
}
static SrLayer *box(SrRect f, SrColor c, SrLayer *parent = nullptr) {
    SrLayer *l = sr_layer_create(SR_LAYER_PLAIN);
    sr_layer_set_frame(l, f);
    sr_layer_set_color(l, SR_BACKGROUND_COLOR, c);
    if (parent) { sr_layer_insert(parent, l, -1); sr_release(l); }
    return l;
}
static const SrColor red = {1, 0, 0, 1}, green = {0, 1, 0, 1}, blue = {0, 0, 1, 1}, none = {0, 0, 0, 0};

static void paths() {
    SrPath *p = sr_path_create();
    CHECK(sr_path_is_empty(p));
    sr_path_add_arc(p, sr_point(50, 50), 10, 0, 2 * M_PI, true);
    SrRect b = sr_path_bounds(p);
    NEAR(b.origin.x, 40, 0.01); NEAR(b.size.height, 20, 0.01);
    CHECK(sr_path_contains(p, sr_point(50, 50), false));
    SrPath *q = sr_path_create();
    sr_path_add_arc(q, sr_point(0, 0), 10, 0, M_PI / 2, true);  // clockwise on screen: through the lower right
    b = sr_path_bounds(q);
    NEAR(b.origin.y, 0, 0.01); NEAR(b.size.width, 10, 0.01);
    SrPoint end;
    CHECK(sr_path_current_point(q, &end));
    NEAR(end.y, 10, 0.01);
    SrPath *r = sr_path_create();
    sr_path_add_arc(r, sr_point(0, 0), 10, 0, M_PI / 2, false);  // the long way round
    NEAR(sr_path_bounds(r).origin.y, -10, 0.01);
    SrPath *line = sr_path_create();
    sr_path_move(line, 0, 0); sr_path_line(line, 100, 0);
    SrPath *trim = sr_path_copy_trimmed(line, 0.25, 0.75), *stroke = sr_path_copy_stroked(line, 4, SR_CAP_SQUARE, SR_JOIN_MITER, 10);
    NEAR(sr_path_bounds(trim).origin.x, 25, 0.01); NEAR(sr_path_bounds(trim).size.width, 50, 0.01);
    NEAR(sr_path_bounds(stroke).size.width, 104, 0.01); NEAR(sr_path_bounds(stroke).size.height, 4, 0.01);
    SrPath *a = sr_path_create(), *c = sr_path_create();
    sr_path_add_rect(a, sr_rect(0, 0, 10, 10)); sr_path_add_rect(c, sr_rect(5, 0, 10, 10));
    SrPath *cut = sr_path_copy_op(a, c, SR_OP_SUBTRACT);
    NEAR(sr_path_bounds(cut).size.width, 5, 0.01);
    int counts[5] = {};
    sr_path_visit(a, [](void *u, SrPathElement e, const SrPoint *) { ((int *)u)[e]++; }, counts);
    CHECK(counts[SR_PATH_MOVE] == 1 && counts[SR_PATH_LINE] >= 3 && counts[SR_PATH_CLOSE] == 1);
    // Elements come back as they went in, also through a copy or an addition.
    SrPath *k = sr_path_create(), *k2 = sr_path_create();
    sr_path_move(k, 0, 0); sr_path_cubic(k, 1, 5, 9, 5, 10, 0); sr_path_close(k);
    sr_path_add_path(k2, k, sr_affine_identity());
    for (const SrPath *each : {k, k2}) {
        std::vector<double> seen;
        sr_path_visit(each, [](void *u, SrPathElement e, const SrPoint *at) {
            auto &v = *(std::vector<double> *)u;
            v.push_back(-1 - (double)e);
            for (int i = 0; i < (e == SR_PATH_CUBIC ? 3 : e == SR_PATH_MOVE ? 1 : 0); i++) { v.push_back(at[i].x); v.push_back(at[i].y); }
        }, &seen);
        CHECK((seen == std::vector<double>{-1 - (double)SR_PATH_MOVE, 0, 0, -1 - (double)SR_PATH_CUBIC, 1, 5, 9, 5, 10, 0, -1 - (double)SR_PATH_CLOSE}));
    }
    NEAR(sr_path_control_bounds(k).size.height, 5, 1e-6);
    NEAR(sr_path_bounds(k).size.height, 3.75, 1e-4);
    SrPath *oval = sr_path_create();
    sr_path_add_ellipse(oval, sr_rect(0, 0, 10, 10));
    int parts[5] = {};
    sr_path_visit(oval, [](void *u, SrPathElement e, const SrPoint *) { ((int *)u)[e]++; }, parts);
    CHECK(parts[SR_PATH_MOVE] == 1 && parts[SR_PATH_CUBIC] == 4 && parts[SR_PATH_LINE] == 0 && parts[SR_PATH_CLOSE] == 1);
    sr_release(k); sr_release(k2); sr_release(oval);
    for (void *o : {(void *)p, (void *)q, (void *)r, (void *)line, (void *)trim, (void *)stroke, (void *)a, (void *)c, (void *)cut}) sr_release(o);
}

// How far the left edge is in from the side, in pixels, `row` pixels down.
static double inset(const Pixels &p, int row) {
    double n = 0;
    for (int x = 0; x < p.w / 2; x++) n += (255 - p.at(x, row)[3]) / 255.0;
    return n;
}
static void corners() {
    // Measured from Apple's simulator: radius 24 at 3x.
    const struct { SrCornerCurve curve; double at[5]; } want[] = {
        {SR_CORNER_CIRCULAR, {38.0, 17.9, 7.3, 1.7, 0.0}}, {SR_CORNER_UIKIT, {38.5, 17.9, 7.5, 2.7, 0.6}}};
    const int rows[] = {8, 24, 40, 56, 80};
    for (auto &w : want) {
        SrContext *c = sr_context_create_bitmap(360, 360, 3);
        SrPath *p = sr_path_create();
        sr_path_add_corner_rect(p, sr_rect(0, 0, 120, 120), 24, SR_CORNER_ALL, w.curve);
        sr_context_draw_path(c, p, SR_DRAW_FILL);
        SrImage *i = sr_context_copy_image(c);
        Pixels px = read(i);
        for (int k = 0; k < 5; k++) NEAR(inset(px, rows[k]), w.at[k], 0.35);
        sr_release(i); sr_release(p); sr_release(c);
    }
    // UIBezierPath(roundedRect:cornerRadius:) as iOS 18.0 gave it (test-apps/path-probe): with space for the easing, and without.
    for (double r : {20.0, 40.0}) {
        SrPath *p = sr_path_create();
        sr_path_add_corner_rect(p, sr_rect(10, 20, 200, 100), r, SR_CORNER_ALL, SR_CORNER_BEZIER_PATH);
        std::vector<double> at;
        sr_path_visit(p, [](void *user, SrPathElement e, const SrPoint *q) {
            const int count[] = {1, 1, 2, 3, 0};
            for (int i = 0; i < count[e]; i++) for (double v : {q[i].x, q[i].y}) static_cast<std::vector<double> *>(user)->push_back(v);
        }, &at);
        const std::vector<double> want = r == 20 ? std::vector<double>{40.5733, 20, 179.4267, 20, 188.2301, 20, 192.6319, 20, 197.3701, 21.4982}
                                                 : std::vector<double>{71.1466, 20, 148.8534, 20, 156.5129, 20, 167.5172, 20, 179.3628, 23.7456};
        for (size_t i = 0; i < want.size(); i++) NEAR(i < at.size() ? at[i] : 1e9, want[i], 0.001);
        sr_release(p);
    }
    // A pill stays a pill with any curve, and the bounds always hold.
    for (int curve = 0; curve < 3; curve++) for (double r : {5.0, 18.0, 25.0, 80.0}) {
        SrPath *p = sr_path_create();
        sr_path_add_corner_rect(p, sr_rect(10, 10, 100, 50), r, SR_CORNER_ALL, (SrCornerCurve)curve);
        SrRect b = sr_path_bounds(p);
        NEAR(b.origin.x, 10, 0.05); NEAR(b.size.width, 100, 0.1); NEAR(b.size.height, 50, 0.1);
        sr_release(p);
    }
}

static SrTextLayout *text(const char *s, SrParagraphStyle st, double size = 17, double weight = 400) {
    SrFont *f = sr_font_create("system", size, weight, false);
    SrTextAttributes a = sr_text_attributes_default();
    a.font = f;
    SrText *t = sr_text_create();
    sr_text_append(t, s, std::strlen(s), &a);
    SrTextLayout *l = sr_text_layout_create(t, &st);
    sr_release(t); sr_release(f);
    return l;
}
// Raised and lowered text needs room on its side and keeps what it has on the other.
static void raised_text() {
    double heights[4], baselines[4];
    int k = 0;
    for (double offset : {0., 6., -6., 100.}) {  // at last 6 beside -6
        SrFont *f = sr_font_create("system", 17, 400, false);
        SrTextAttributes a = sr_text_attributes_default();
        a.font = f; a.baseline_offset = offset == 100 ? 6 : offset;
        SrText *t = sr_text_create();
        sr_text_append(t, "Up", 2, &a);
        if (offset == 100) a.baseline_offset = -6, sr_text_append(t, "down", 4, &a);
        const SrParagraphStyle st = sr_paragraph_style_default();
        SrTextLayout *l = sr_text_layout_create(t, &st);
        SrTextLine line;
        CHECK(sr_text_layout_line(l, 0, &line));
        heights[k] = line.ascent + line.descent, baselines[k++] = line.ascent;
        sr_release(l); sr_release(t); sr_release(f);
    }
    NEAR(heights[1], heights[0] + 6, 1e-6); NEAR(heights[2], heights[0] + 6, 1e-6); NEAR(heights[3], heights[0] + 12, 1e-6);
    NEAR(baselines[1], baselines[0] + 6, 1e-6); NEAR(baselines[2], baselines[0], 1e-6);
}
static void paragraph_formats() {
    // A bullet list: a tab to 20 points, and later lines indented to the same place.
    const char *body = "\xE2\x80\xA2\tThe quick brown fox jumps over the lazy dog\nCentred\n\nEnd\n";
    const int64_t n = 2 + 43 + 1;
    SrText *t = sr_text_create();
    sr_text_append(t, body, std::strlen(body), nullptr);
    SrTabStop stops[] = {{20, SR_ALIGN_LEFT}};
    SrParagraphFormat f = sr_paragraph_format_default();
    f.head_indent = 20; f.tabs = stops; f.tab_count = 1; f.paragraph_spacing = 10;
    sr_text_set_paragraph_format(t, {0, n}, &f);
    f = sr_paragraph_format_default();
    f.align = SR_ALIGN_CENTER; f.paragraph_spacing_before = 5; f.min_line_height = 40;
    sr_text_set_paragraph_format(t, {n, 8}, &f);
    SrParagraphStyle st = sr_paragraph_style_default();
    st.max_width = 200;
    SrTextLayout *l = sr_text_layout_create(t, &st);
    int count = sr_text_layout_line_count(l);
    CHECK(count >= 6);
    SrTextLine a, b;
    SrRect r[4];
    CHECK(sr_text_layout_rects(l, {2, 1}, r, 4) == 1);
    NEAR(r[0].origin.x, 20, 0.02);  // "T" at the tab stop
    CHECK(sr_text_layout_line(l, 0, &a) && a.range.location == 0);
    for (int i = 1; i < count; i++) {
        CHECK(sr_text_layout_line(l, i, &b) && b.range.location == a.range.location + a.range.length);
        if (b.range.location < n) { NEAR(b.rect.origin.x, 20, 0.01); NEAR(b.rect.origin.y, a.rect.origin.y + a.rect.size.height, 1e-6); }
        if (b.range.location == n) {
            NEAR(b.rect.origin.y, a.rect.origin.y + a.rect.size.height + 15, 1e-6);
            NEAR(b.rect.origin.x + b.rect.size.width / 2, 100, 0.05);
            NEAR(b.rect.size.height, 40, 1e-9);
        }
        a = b;
    }
    CHECK(a.range.location == sr_text_length(t) && a.range.length == 0);  // the empty last line
    for (int64_t i = 0; i < sr_text_length(t); i++) {
        SrRect c = sr_text_layout_caret(l, i);
        CHECK(sr_text_layout_index_at(l, sr_point(c.origin.x + 0.2, c.origin.y + 5)) == i);
        SrRange w = sr_text_layout_word_at(l, i);
        CHECK(w.location <= i && i < w.location + w.length);
    }
    double whole = sr_text_layout_size(l).height;
    sr_release(l);
    for (int lines = 1; lines < count; lines++) {
        st.max_lines = lines; st.line_break = SR_BREAK_TRUNCATE_TAIL;
        l = sr_text_layout_create(t, &st);
        CHECK(sr_text_layout_line_count(l) == lines && sr_text_layout_is_truncated(l) && sr_text_layout_size(l).height < whole);
        CHECK(sr_text_layout_size(l).width <= 200.03);
        sr_release(l);
    }
    st = sr_paragraph_style_default();  // no width limit
    l = sr_text_layout_create(t, &st);
    CHECK(sr_text_layout_line_count(l) == 5);
    CHECK(sr_text_layout_line(l, 1, &a));
    NEAR(a.rect.origin.x + a.rect.size.width / 2, sr_text_layout_size(l).width / 2, 0.05);
    sr_release(l); sr_release(t);

    // Right and centred stops, the default interval, and a tail indent.
    t = sr_text_create();
    sr_text_append(t, "a\tbcd\tef\tg", 10, nullptr);
    SrTabStop two[] = {{100, SR_ALIGN_RIGHT}, {150, SR_ALIGN_CENTER}};
    f = sr_paragraph_format_default();
    f.tabs = two; f.tab_count = 2;
    sr_text_set_paragraph_format(t, {0, 10}, &f);
    l = sr_text_layout_create(t, nullptr);
    CHECK(sr_text_layout_rects(l, {4, 1}, r, 4) == 1);
    NEAR(r[0].origin.x + r[0].size.width, 100, 0.1);
    CHECK(sr_text_layout_rects(l, {6, 2}, r, 4) >= 1);
    NEAR(r[0].origin.x + r[0].size.width / 2, 150, 0.1);
    CHECK(sr_text_layout_rects(l, {9, 1}, r, 4) == 1);
    NEAR(r[0].origin.x, 168, 0.1);
    sr_release(l); sr_release(t);
    t = sr_text_create();
    sr_text_append(t, "right", 5, nullptr);
    f = sr_paragraph_format_default();
    f.align = SR_ALIGN_RIGHT; f.tail_indent = -30;
    sr_text_set_paragraph_format(t, {0, 5}, &f);
    st.max_width = 200;
    l = sr_text_layout_create(t, &st);
    CHECK(sr_text_layout_line(l, 0, &a));
    NEAR(a.rect.origin.x + a.rect.size.width, 170, 0.05);
    sr_release(l); sr_release(t);
}
static void texts() {
    SrFont *f = sr_font_create("system", 17, 400, false);
    SrFontMetrics m = sr_font_metrics(f);
    NEAR(m.ascent + m.descent, 20.287109375, 1e-9);
    sr_release(f);
    SrParagraphStyle st = sr_paragraph_style_default();
    // Frames in test-apps/01-hello-*/reference, rounded up to a third of a point there. One spacing
    // per size cannot match every string: the mean error over the measured set is 0.6%.
    const struct { const char *s; double size, weight, w; } want[] = {{"Hello, world", 34, 700, 183.667}, {"Tapped 0 times", 17, 400, 117.333}, {"Tap me", 17, 600, 58}};
    for (auto &w : want) {
        SrTextLayout *l = text(w.s, st, w.size, w.weight);
        NEAR(sr_text_layout_size(l).width / w.w, 1, 0.01);
        NEAR(sr_text_layout_size(l).height, w.size * 1.193359375, 1e-6);
        // A measured size must fit itself.
        SrParagraphStyle fit = st;
        fit.max_width = sr_text_layout_size(l).width; fit.max_height = sr_text_layout_size(l).height;
        fit.line_break = SR_BREAK_TRUNCATE_TAIL;
        SrTextLayout *again = text(w.s, fit, w.size, w.weight);
        CHECK(sr_text_layout_line_count(again) == 1 && !sr_text_layout_is_truncated(again));
        sr_release(again); sr_release(l);
    }
    const char *lorem = "The quick brown fox jumps over the lazy dog and runs away";
    st.max_width = 150;
    SrTextLayout *l = text(lorem, st);
    int n = sr_text_layout_line_count(l);
    CHECK(n >= 3);
    NEAR(sr_text_layout_size(l).height, n * 20.287109375, 1e-6);
    CHECK(sr_text_layout_size(l).width <= 150.01);
    CHECK(sr_text_layout_ideal_width(l) > 400 && sr_text_layout_min_width(l) < 60);
    SrTextLine a, b;
    CHECK(sr_text_layout_line(l, 0, &a) && sr_text_layout_line(l, 1, &b));
    CHECK(a.range.location == 0 && b.range.location == a.range.length);
    NEAR(a.baseline, 17 * 1950.0 / 2048, 1e-6);
    // Caret and tap agree.
    for (int64_t i : {(int64_t)0, (int64_t)5, b.range.location + 2, (int64_t)std::strlen(lorem)}) {
        SrRect c = sr_text_layout_caret(l, i);
        CHECK(sr_text_layout_index_at(l, sr_point(c.origin.x + 0.2, c.origin.y + 5)) == i);
    }
    SrRect rects[8];
    CHECK(sr_text_layout_rects(l, {a.range.length - 4, 8}, rects, 8) == 2);
    NEAR(rects[1].origin.y, a.rect.size.height, 1e-6);
    SrRange word = sr_text_layout_word_at(l, 5);
    CHECK(word.location == 4 && word.length == 5);
    sr_release(l);

    // A newline ends its line, also the last one, which has an empty line after it.
    l = text("a\nb\n", st);
    CHECK(sr_text_layout_line_count(l) == 3 && sr_text_layout_line(l, 1, &a) && sr_text_layout_line(l, 2, &b));
    CHECK(a.range.location == 2 && a.range.length == 2 && b.range.location == 4 && b.range.length == 0);
    NEAR(sr_text_layout_caret(l, 3).origin.y, a.rect.origin.y, 1);
    CHECK(sr_text_layout_caret(l, 3).origin.x > 5 && sr_text_layout_caret(l, 4).origin.x == 0 && sr_text_layout_caret(l, 4).origin.y > a.rect.origin.y + 15);
    sr_release(l);

    st.line_spacing = 6; st.line_height_multiple = 1.5;
    l = text(lorem, st);
    NEAR(sr_text_layout_size(l).height, n * 20.287109375 * 1.5 + (n - 1) * 6, 1e-4);
    sr_release(l);

    st = sr_paragraph_style_default();
    st.max_width = 150; st.max_lines = 1;
    for (SrLineBreak mode : {SR_BREAK_TRUNCATE_HEAD, SR_BREAK_TRUNCATE_TAIL, SR_BREAK_TRUNCATE_MIDDLE}) {
        st.line_break = mode;
        l = text(lorem, st);
        CHECK(sr_text_layout_is_truncated(l) && sr_text_layout_line_count(l) == 1);
        double w = sr_text_layout_size(l).width;
        CHECK(w <= 150.02 && w > 125);
        if (mode == SR_BREAK_TRUNCATE_HEAD) CHECK(sr_text_layout_index_at(l, sr_point(149.9, 5)) >= (int64_t)std::strlen(lorem) - 1);
        sr_release(l);
    }
    // The cut comes at the last character that fits, not the last word.
    st = sr_paragraph_style_default();
    st.max_lines = 1; st.line_break = SR_BREAK_TRUNCATE_TAIL;
    for (int i = 0; i < 40; i++) {
        st.max_width = 80 + i * 7.3;
        l = text(lorem, st);
        CHECK(sr_text_layout_line(l, 0, &a));
        std::string next(lorem, (size_t)a.range.length + (lorem[a.range.length] == ' ' ? 2 : 1));  // a space goes with the cut
        next += "\xE2\x80\xA6";
        SrTextLayout *more = text(next.c_str(), sr_paragraph_style_default());
        CHECK(sr_text_layout_size(l).width <= st.max_width + 0.02 && sr_text_layout_size(more).width > st.max_width);
        sr_release(more); sr_release(l);
    }
    // No space beside the dots, wherever the text is cut.
    {
        const std::string fox = "The quick brown fox jumps over the lazy dog", dots = "\xE2\x80\xA6";
        auto width = [&](const std::string &t) { SrTextLayout *x = text(t.c_str(), sr_paragraph_style_default()); double w = sr_text_layout_size(x).width; sr_release(x); return w; };
        std::vector<double> heads, tails, middles;
        for (size_t i = 1; i < fox.size(); i++) {
            if (fox[i] != ' ') heads.push_back(width(dots + fox.substr(i)));
            if (fox[i - 1] != ' ') tails.push_back(width(fox.substr(0, i) + dots));
            for (size_t k = i + 1; k < fox.size(); k++) if (fox[i - 1] != ' ' && fox[k] != ' ') middles.push_back(width(fox.substr(0, i) + dots + fox.substr(k)));
        }
        for (int i = 0; i < 60; i++) for (SrLineBreak mode : {SR_BREAK_TRUNCATE_HEAD, SR_BREAK_TRUNCATE_TAIL, SR_BREAK_TRUNCATE_MIDDLE}) {
            st.max_width = 60 + i * 4.1; st.line_break = mode;
            l = text(fox.c_str(), st);
            const double w = sr_text_layout_size(l).width;
            if (mode == SR_BREAK_TRUNCATE_MIDDLE) CHECK(w <= st.max_width + .02 && std::any_of(middles.begin(), middles.end(), [&](double m) { return std::fabs(m - w) < .01; }));
            else {
                double best = 0;
                for (double m : mode == SR_BREAK_TRUNCATE_HEAD ? heads : tails) if (m <= st.max_width) best = std::max(best, m);
                NEAR(w, best, .02);
            }
            sr_release(l);
        }
        st.line_break = SR_BREAK_TRUNCATE_TAIL;
    }
    st.max_width = 300;
    l = text("first\nsecond", st);
    CHECK(sr_text_layout_line(l, 0, &a) && a.range.length == 5 && sr_text_layout_is_truncated(l));
    sr_release(l);
    // OpenType features.
    {
        SrFont *plain = sr_font_create("system", 40, 400, false);
        auto with = [](const SrFont *f, std::vector<const char *> tags, std::vector<int32_t> values) { return sr_font_copy_with_features(f, tags.data(), values.data(), (int32_t)tags.size()); };
        auto width = [&](const SrFont *f, const char *t) {
            SrTextAttributes at = sr_text_attributes_default();
            at.font = f;
            SrText *x = sr_text_create();
            sr_text_append(x, t, strlen(t), &at);
            SrTextLayout *l = sr_text_layout_create(x, nullptr);
            const double w = sr_text_layout_size(l).width;
            sr_release(l); sr_release(x);
            return w;
        };
        auto advance = [&](const SrFont *f, uint16_t c) { uint16_t g; double w; sr_font_glyphs(f, &c, &g, 1); sr_font_advances(f, &g, &w, 1); return w; };
        SrFont *fraction = with(plain, {"frac"}, {1}), *raised = with(plain, {"sups"}, {1}), *both = with(raised, {"case"}, {1}), *off = with(both, {"case", "sups", "sups"}, {0, 1, 0});
        CHECK(width(fraction, "1/2") < width(plain, "1/2") - 3);
        CHECK(width(raised, "2") < width(plain, "2") - 3 && std::abs(advance(raised, '2') - width(raised, "2")) < 0.01);
        CHECK(width(both, "2") == width(raised, "2"));  // what the font had before stays
        CHECK(width(off, "2") == width(plain, "2") && width(off, "1/2") == width(plain, "1/2"));
        CHECK(std::abs(advance(off, 'a') - advance(plain, 'a')) < 0.01 && advance(raised, ' ') == advance(plain, ' '));
        SrFont *even = sr_font_copy_monospaced_digits(plain), *same = with(plain, {"tnum"}, {1}), *uneven = with(even, {"tnum"}, {0}), *kept = with(even, {"zero"}, {1});
        CHECK(width(same, "1181") == width(even, "1181") && width(uneven, "1181") == width(plain, "1181") && width(kept, "1") == width(even, "1") && width(kept, "0") == width(kept, "1") && width(even, "0") == width(even, "1"));
        SrFont *none = with(plain, {"toolong", nullptr}, {1, 1});
        CHECK(width(none, "1/2") == width(plain, "1/2"));
        for (auto *f : {plain, fraction, raised, both, off, even, same, uneven, kept, none}) sr_release(f);
    }
    // Equal-width digits.
    {
        SrFont *f1 = sr_font_create("system", 48, 700, false), *f2 = sr_font_copy_monospaced_digits(f1);
        uint16_t u[3] = {'1', '8', 'a'}, g[3];
        double w1[3], w2[3];
        sr_font_glyphs(f2, u, g, 3);
        sr_font_advances(f1, g, w1, 3); sr_font_advances(f2, g, w2, 3);
        CHECK(w1[0] < w1[1] - 2 && w2[0] == w2[1] && w1[2] == w2[2]);
        SrTextAttributes at = sr_text_attributes_default();
        at.font = f2;
        double seen = 0;
        for (const char *s : {"1118", "0000", "2345"}) {
            SrText *t = sr_text_create();
            sr_text_append(t, s, 4, &at);
            l = sr_text_layout_create(t, nullptr);
            if (seen) NEAR(sr_text_layout_size(l).width, seen, 0.01);
            seen = sr_text_layout_size(l).width;
            NEAR(seen, w2[0] * 4, 0.05);
            sr_release(l); sr_release(t);
        }
        sr_release(f1); sr_release(f2);
    }
    l = text("\xF0\x9F\x91\x8B", sr_paragraph_style_default(), 28);
    NEAR(sr_text_layout_size(l).width, 32, 0.15);
    sr_release(l);
    l = text("Tap me", sr_paragraph_style_default(), 17, 600);
    NEAR(std::ceil(sr_text_layout_size(l).width * 3 - 1e-6) / 3, 58, 0.34);  // one pixel
    sr_release(l);
    // The space where a line wraps counts only here.
    st = sr_paragraph_style_default();
    st.max_width = 150;
    l = text(lorem, st);
    CHECK(sr_text_layout_width_with_spaces(l) > sr_text_layout_size(l).width + 2 && sr_text_layout_width_with_spaces(l) < sr_text_layout_size(l).width + 8);
    sr_release(l);
    l = text("Tap me", sr_paragraph_style_default());
    NEAR(sr_text_layout_width_with_spaces(l), sr_text_layout_size(l).width, 0.02);
    sr_release(l);
    // Height limits drop lines.
    st = sr_paragraph_style_default();
    st.max_width = 150; st.max_height = 45; st.line_break = SR_BREAK_TRUNCATE_TAIL;
    l = text(lorem, st);
    CHECK(sr_text_layout_line_count(l) == 2 && sr_text_layout_is_truncated(l));
    sr_release(l);

    // Indices are UTF-16; bad UTF-8 does not break anything.
    st = sr_paragraph_style_default();
    l = text("a\xF0\x9F\x8E\x89z\n", st);
    CHECK(sr_text_layout_line_count(l) == 2);
    CHECK(sr_text_layout_caret(l, 3).origin.x > sr_text_layout_caret(l, 1).origin.x + 10);
    NEAR(sr_text_layout_caret(l, 5).origin.y, 20.287, 0.01);  // after the newline
    sr_release(l);
    l = text("\xFF\xC3(\xE2\x82", st);
    CHECK(sr_text_layout_size(l).width > 0);
    sr_release(l);
    l = text("", st);
    CHECK(sr_text_layout_size(l).height == 0);
    NEAR(sr_text_layout_caret(l, 0).size.height, 20.287, 0.01);
    sr_release(l);

    // Right to left by content. Only an explicit direction moves it to the right.
    st.max_width = 300;
    l = text("\xD7\xA9\xD7\x9C\xD7\x95\xD7\x9D", st);
    CHECK(sr_text_layout_line(l, 0, &a) && a.rect.origin.x < 1);
    CHECK(sr_text_layout_caret(l, 0).origin.x > sr_text_layout_caret(l, 4).origin.x);
    sr_release(l);
    st.direction = SR_DIRECTION_RTL;
    l = text("\xD7\xA9\xD7\x9C\xD7\x95\xD7\x9D", st);
    CHECK(sr_text_layout_line(l, 0, &a) && a.rect.origin.x > 200);
    CHECK(sr_text_layout_caret(l, 0).origin.x > sr_text_layout_caret(l, 4).origin.x);
    sr_release(l);

    // An attachment is one character with its own box.
    SrText *t = sr_text_create();
    sr_text_append(t, "ab", 2, nullptr);
    sr_text_append_attachment(t, sr_rect(0, -30, 40, 30), nullptr);
    sr_text_append(t, "c", 1, nullptr);
    CHECK(sr_text_length(t) == 4);
    l = sr_text_layout_create(t, nullptr);
    CHECK(sr_text_layout_rects(l, {2, 1}, rects, 8) == 1);
    NEAR(rects[0].size.width, 40, 0.01); NEAR(rects[0].origin.y, 0, 0.01); NEAR(rects[0].size.height, 30, 0.01);
    NEAR(sr_text_layout_size(l).height, 30 + 17 * 494.0 / 2048, 0.01);
    sr_release(l); sr_release(t);

    // A picture in text takes the tint and is sharp at the scale it is drawn.
    SrContext *rec = sr_context_create_recording({4, 4});
    sr_context_set_fill_color(rec, sr_rgba(0, 1, 0, 1));
    sr_context_fill_rect(rec, sr_rect(0, 0, 2, 4));
    SrPicture *pic = sr_context_finish_recording(rec);
    sr_release(rec);
    SrColor red = sr_rgba(1, 0, 0, 1);
    t = sr_text_create();
    sr_text_append_picture(t, sr_rect(0, -20, 20, 20), pic, {4, 4}, &red);
    l = sr_text_layout_create(t, nullptr);
    SrContext *bc = sr_context_create_bitmap(20, 20, 1);
    sr_context_draw_text(bc, l, {0, 0});
    uint8_t px[20 * 20 * 4];
    SrImage *shot = sr_context_copy_image(bc);
    CHECK(sr_image_read_rgba(shot, px, 80, true));
    sr_release(shot);
    CHECK(px[10 * 80 + 9 * 4] == 255 && px[10 * 80 + 9 * 4 + 1] == 0 && px[10 * 80 + 9 * 4 + 3] == 255 && px[10 * 80 + 10 * 4 + 3] == 0);
    sr_release(bc); sr_release(l); sr_release(t); sr_release(pic);
}

// Display P3 pixels in sRGB, next to the same sum done exactly
static void display_p3() {
    const int w = 300, h = 200;
    std::vector<uint8_t> from(w * h * 4), to(w * h * 4);
    uint32_t seed = 7;
    const auto next = [&](uint32_t up_to) { seed = seed * 1664525 + 1013904223; return (seed >> 8) % (up_to + 1); };
    for (int i = 0; i < w * h; i++) {
        const uint32_t a = i % 3 ? 255 : next(255);
        for (int k = 0; k < 3; k++) from[i * 4 + k] = (uint8_t)next(a);
        if (i % 7 == 0) from[i * 4 + 1] = from[i * 4 + 2] = from[i * 4];
        from[i * 4 + 3] = (uint8_t)a;
    }
    SrImage *p3 = sr_image_create_rgba(from.data(), w, h, w * 4, true, 1), *made = sr_image_copy_from_display_p3(p3);
    CHECK(sr_image_read_rgba(made, to.data(), w * 4, true));
    double most = 0;
    int alphas = 0;
    for (int i = 0; i < w * h; i++) {
        const double a = from[i * 4 + 3];
        double in[3], out[3];
        for (int k = 0; k < 3; k++) { const double v = a > 0 ? from[i * 4 + k] / a : 0; in[k] = v <= 0.04045 ? v / 12.92 : std::pow((v + 0.055) / 1.055, 2.4); }
        out[0] = 1.2249401 * in[0] - 0.2249404 * in[1];
        out[1] = -0.0420569 * in[0] + 1.0420571 * in[1];
        out[2] = -0.0196376 * in[0] - 0.0786361 * in[1] + 1.0982735 * in[2];
        for (int k = 0; k < 3; k++) {
            const double v = std::fmin(1, std::fmax(0, out[k])), want = (v <= 0.0031308 ? v * 12.92 : 1.055 * std::pow(v, 1 / 2.4) - 0.055) * a;
            most = std::fmax(most, std::fabs(want - to[i * 4 + k]));
        }
        alphas += to[i * 4 + 3] != from[i * 4 + 3];
    }
    CHECK(alphas == 0);
    CHECK(most <= 1);
    sr_release(p3), sr_release(made);
}
static void contexts() {
    SrContext *c = sr_context_create_bitmap(40, 40, 2);
    sr_context_set_fill_color(c, red);
    sr_context_save(c);
    sr_context_translate(c, 5, 5);
    NEAR(sr_context_get_ctm(c).tx, 5, 1e-6);
    sr_context_set_fill_color(c, blue);
    sr_context_fill_rect(c, sr_rect(0, 0, 5, 5));
    sr_context_restore(c);
    sr_context_restore(c);  // unbalanced: ignored
    sr_context_fill_rect(c, sr_rect(10, 0, 5, 5));
    sr_context_set_alpha(c, 0.5);
    sr_context_begin_layer(c);
    sr_context_fill_rect(c, sr_rect(0, 12, 6, 6));
    sr_context_set_fill_color(c, green);
    sr_context_fill_rect(c, sr_rect(0, 12, 6, 6));
    sr_context_end_layer(c);
    SrImage *i = sr_context_copy_image(c);
    Pixels p = read(i);
    CHECK(is(p.at(12, 12), 0, 0, 255)); CHECK(is(p.at(24, 4), 255, 0, 0)); CHECK(is(p.at(4, 28), 0, 128, 0, 128)); CHECK(is(p.at(2, 2), 0, 0, 0, 0));
    // PNG round trip.
    std::string png;
    CHECK(sr_image_encode(i, -1, [](void *u, const void *d, size_t n) { ((std::string *)u)->assign((const char *)d, n); }, &png));
    SrImage *back = sr_image_create_encoded(png.data(), png.size(), 2);
    CHECK(back && read(back).v == p.v);
    NEAR(sr_image_size(back).width, 20, 1e-9);
    CHECK(!sr_image_create_encoded("nonsense", 8, 1));
    CHECK(!sr_image_create_encoded_soon("nonsense", 8, 1));
    sr_release(back); sr_release(i); sr_release(c);

    // Unextended gradients stop at their ends.
    c = sr_context_create_bitmap(30, 1, 1);
    const SrColor colors[] = {red, blue};
    sr_context_draw_gradient(c, SR_GRADIENT_LINEAR, colors, nullptr, 2, sr_point(10, 0), 0, sr_point(20, 0), 0, SR_GRADIENT_DRAW_AFTER);
    i = sr_context_copy_image(c);
    p = read(i);
    CHECK(is(p.at(5, 0), 0, 0, 0, 0)); CHECK(is(p.at(10, 0), 242, 0, 13)); CHECK(is(p.at(25, 0), 0, 0, 255));
    sr_release(i); sr_release(c);
    // The ends are the two points, also where the first and last colors lie further in.
    c = sr_context_create_bitmap(30, 1, 1);
    const double inner[] = {0.3, 0.6};
    sr_context_draw_gradient(c, SR_GRADIENT_LINEAR, colors, inner, 2, sr_point(10, 0), 0, sr_point(20, 0), 0, 0);
    i = sr_context_copy_image(c);
    p = read(i);
    CHECK(is(p.at(9, 0), 0, 0, 0, 0)); CHECK(is(p.at(11, 0), 255, 0, 0)); CHECK(is(p.at(18, 0), 0, 0, 255)); CHECK(is(p.at(20, 0), 0, 0, 0, 0));
    sr_release(i); sr_release(c);
}

// Measured from Apple's 02-canvas screenshots.
static void apple_details() {
    // Text lands on the nearest pixel to its baseline at every size.
    for (double size : {11.0, 13.0, 15.0, 17.0, 20.0, 28.0}) {
        SrFont *f = sr_font_create("system", size, 400, false);
        SrTextAttributes at = sr_text_attributes_default();
        at.font = f;
        SrText *t = sr_text_create();
        sr_text_append(t, "H", 1, &at);
        SrParagraphStyle st = sr_paragraph_style_default();
        SrTextLayout *l = sr_text_layout_create(t, &st);
        SrTextLine line;
        CHECK(sr_text_layout_line(l, 0, &line));
        SrContext *c = sr_context_create_bitmap(150, 150, 3);
        sr_context_draw_text(c, l, sr_point(0, 0));
        SrImage *i = sr_context_copy_image(c);
        std::vector<uint8_t> px(150 * 150 * 4);
        sr_image_read_rgba(i, px.data(), 150 * 4, true);
        int bottom = 0;
        for (int y = 0; y < 150; y++) for (int x = 0; x < 150; x++) if (px[(y * 150 + x) * 4 + 3] > 100) bottom = y + 1;
        NEAR(bottom, std::round(line.baseline * 3), 0);
        sr_release(i); sr_release(c); sr_release(l); sr_release(t); sr_release(f);
    }
    // A 4 x 1 image with one-point caps: the middle two pixels repeat.
    const uint8_t strip[] = {255, 0, 0, 255, 0, 255, 0, 255, 0, 0, 255, 255, 0, 0, 0, 255};
    SrImage *i = sr_image_create_rgba(strip, 4, 1, 16, true, 1);
    SrContext *c = sr_context_create_bitmap(8, 1, 1);
    sr_context_set_image_filter(c, SR_FILTER_NONE);
    sr_context_draw_image_nine_tiled(c, i, 0, 1, 0, 1, sr_rect(0, 0, 8, 1));
    SrImage *o = sr_context_copy_image(c);
    uint8_t row[32];
    sr_image_read_rgba(o, row, 32, true);
    CHECK(row[0] == 255 && row[5] == 255 && row[10] == 255 && row[13] == 255 && row[18] == 255 && row[28] == 0 && row[31] == 255);
    sr_release(o); sr_release(c); sr_release(i);
    // CGContextStrokeRect starts its dashes at the top right.
    c = sr_context_create_bitmap(40, 40, 1);
    const double dash[] = {5, 100};
    sr_context_set_line_width(c, 2);
    sr_context_set_line_dash(c, 0, dash, 2);
    sr_context_stroke_rect(c, sr_rect(5, 5, 30, 30));
    o = sr_context_copy_image(c);
    std::vector<uint8_t> px(40 * 40 * 4);
    sr_image_read_rgba(o, px.data(), 160, true);
    CHECK(px[(5 * 40 + 32) * 4 + 3] == 255 && px[(5 * 40 + 7) * 4 + 3] == 0);
    sr_release(o); sr_release(c);
    // Without edge antialiasing a turned layer has no blended pixels.
    for (int aa = 0; aa < 2; aa++) {
        SrLayer *l = sr_layer_create(SR_LAYER_PLAIN);
        sr_layer_set_frame(l, sr_rect(10, 10, 20, 20));
        sr_layer_set_color(l, SR_BACKGROUND_COLOR, sr_rgba(0, 0, 0, 1));
        sr_layer_set_number(l, SR_EDGE_ANTIALIASING, aa);
        sr_layer_set_affine_transform(l, {std::cos(0.3), std::sin(0.3), -std::sin(0.3), std::cos(0.3), 0, 0});
        SrSurface *s = sr_surface_create(40, 40, 1);
        SrLayer *root = sr_layer_create(SR_LAYER_PLAIN);
        sr_layer_set_frame(root, sr_rect(0, 0, 40, 40));
        sr_layer_insert(root, l, -1);
        sr_surface_render(s, root, 0, sr_rgba(1, 1, 1, 1));
        o = sr_surface_copy_image(s);
        sr_image_read_rgba(o, px.data(), 160, true);
        int blended = 0;
        for (size_t k = 0; k < px.size(); k += 4) blended += px[k] != 0 && px[k] != 255;
        CHECK((blended > 0) == (aa == 1));
        sr_release(o); sr_release(s); sr_release(l); sr_release(root);
    }
}

static void materials() {
    // Thicker materials let less of the backdrop through.
    for (bool dark : {false, true}) {
        double before = 1;
        for (int k = SR_MATERIAL_ULTRA_THIN; k <= SR_MATERIAL_THICK; k++) {
            SrMaterial m = sr_material_system((SrMaterialKind)k, dark);
            double range = m.curve[8] - m.curve[0];
            CHECK(range < before && m.chroma > 0 && m.blur_radius > 20);
            before = range;
        }
    }
    // Left half black, right half red, seen through the bar material.
    SrLayer *root = sr_layer_create(SR_LAYER_PLAIN), *red = sr_layer_create(SR_LAYER_PLAIN), *bar = sr_layer_create(SR_LAYER_PLAIN);
    sr_layer_set_frame(root, sr_rect(0, 0, 200, 60));
    sr_layer_set_color(root, SR_BACKGROUND_COLOR, sr_rgba(0, 0, 0, 1));
    sr_layer_set_frame(red, sr_rect(100, 0, 100, 60));
    sr_layer_set_color(red, SR_BACKGROUND_COLOR, sr_rgba(1, 0, 0, 1));
    sr_layer_set_frame(bar, sr_rect(0, 0, 200, 40));
    SrMaterial m = sr_material_system(SR_MATERIAL_BAR, true);
    sr_layer_set(bar, SR_MATERIAL, (const double *)&m, sizeof m / sizeof(double));
    sr_layer_insert(root, red, -1);
    sr_layer_insert(root, bar, -1);
    auto at = [&](int x, int y, double under = 1) {
        SrSurface *s = sr_surface_create(200, 60, 1);
        sr_surface_render(s, root, 0, sr_rgba(0, 0, 0, under));
        SrImage *i = sr_surface_copy_image(s);
        std::vector<uint8_t> px(200 * 60 * 4);
        sr_image_read_rgba(i, px.data(), 800, true);
        sr_release(i); sr_release(s);
        return std::array<int, 4>{px[(y * 200 + x) * 4], px[(y * 200 + x) * 4 + 1], px[(y * 200 + x) * 4 + 2], px[(y * 200 + x) * 4 + 3]};
    };
    auto far = at(0, 20), corner = at(0, 0), middle = at(100, 20), below = at(20, 50);
    NEAR(far[0], m.curve[0] * 255, 3);      // too far away to see any red
    NEAR(corner[0], far[0], 1);             // and no darker at the edges
    CHECK(far[3] == 255 && middle[0] > far[0] + 30 && below[0] == 0);
    // Under the bars of iOS 27 a color also shows far away from where it is.
    m = sr_material_system(SR_MATERIAL_SCROLL_EDGE, true);
    sr_layer_set(bar, SR_MATERIAL, (const double *)&m, sizeof m / sizeof(double));
    auto away = at(70, 20), inside = at(195, 20);
    CHECK(away[0] > m.curve[0] * 255 + 8 && away[0] < inside[0] - 30);
    NEAR(at(5, 20)[0], m.curve[0] * 255, 4);
    // A sidebar is slightly blue, also over gray.
    m = sr_material_system(SR_MATERIAL_SIDEBAR, true);
    sr_layer_set(bar, SR_MATERIAL, (const double *)&m, sizeof m / sizeof(double));
    sr_layer_set_color(red, SR_BACKGROUND_COLOR, sr_rgba(0, 0, 0, 1));
    auto blue = at(100, 20);
    NEAR(blue[0], (m.curve[0] + m.tint[0]) * 255, 1); NEAR(blue[1], m.curve[0] * 255, 1); NEAR(blue[2], (m.curve[0] + m.tint[2]) * 255, 1);
    CHECK(blue[0] < blue[1] && blue[1] < blue[2]);
    sr_layer_set_color(red, SR_BACKGROUND_COLOR, none);  // the same with nothing at all behind it
    CHECK(at(100, 20, 0) == blue);
    sr_layer_set_color(red, SR_BACKGROUND_COLOR, sr_rgba(1, 0, 0, 1));
    m = sr_material_system(SR_MATERIAL_BAR, true);
    sr_layer_set(bar, SR_MATERIAL, (const double *)&m, sizeof m / sizeof(double));
    // Fading shows the scene through, even though the layer has contents of its own.
    sr_layer_set_number(bar, SR_OPACITY, 0.5);
    sr_layer_set_number(bar, SR_BORDER_WIDTH, 1);
    sr_layer_set_color(bar, SR_BORDER_COLOR, sr_rgba(0, 0, 0, 0));
    sr_layer_set_color(bar, SR_BACKGROUND_COLOR, sr_rgba(0, 0, 0, 0.001));
    auto faded = at(100, 20);
    NEAR(faded[0], (middle[0] + 255) / 2, 3);
    sr_release(bar); sr_release(red); sr_release(root);
}

// A photo stored sideways comes out as stored, with its orientation on the side.
static void orientation() {
    std::vector<uint8_t> px(40 * 20 * 4, 255);
    SrImage *i = sr_image_create_rgba(px.data(), 40, 20, 160, true, 1);
    std::string jpeg;
    CHECK(sr_image_encode(i, 0.9, [](void *u, const void *d, size_t n) { ((std::string *)u)->append((const char *)d, n); }, &jpeg));
    CHECK(sr_image_encoded_orientation(jpeg.data(), jpeg.size()) == 1);
    for (char o = 1; o <= 8; o++) {
        // An APP1 segment holding one Exif tag, 0x0112, right after the start marker.
        const char app1[] = {'\xff', '\xe1', 0, 34, 'E', 'x', 'i', 'f', 0, 0, 'M', 'M', 0, 42, 0, 0, 0, 8, 0, 1,
                             1, 0x12, 0, 3, 0, 0, 0, 1, 0, o, 0, 0, 0, 0, 0, 0};
        std::string turned = jpeg.substr(0, 2) + std::string(app1, sizeof app1) + jpeg.substr(2);
        CHECK(sr_image_encoded_orientation(turned.data(), turned.size()) == o);
        SrImage *b = sr_image_create_encoded(turned.data(), turned.size(), 1);
        CHECK(b && sr_image_pixel_width(b) == 40 && sr_image_pixel_height(b) == 20);
        sr_release(b);
    }
    sr_release(i);
}

static void layers() {
    SrLayer *root = box(sr_rect(0, 0, 100, 100), sr_rgba(1, 1, 1, 1));
    SrLayer *a = box(sr_rect(10, 10, 40, 40), red, root), *b = box(sr_rect(20, 20, 40, 40), blue, root);
    SrLayer *c = box(sr_rect(5, 5, 100, 10), green, a);
    CHECK(sr_layer_parent(c) == a && sr_layer_child_count(root) == 2);
    Pixels p = render(root, 100, 100, 1);
    CHECK(is(p.at(12, 12), 255, 0, 0)); CHECK(is(p.at(30, 30), 0, 0, 255)); CHECK(is(p.at(80, 17), 0, 255, 0));
    CHECK(sr_layer_hit_test(root, sr_point(30, 30), NAN) == b);
    CHECK(sr_layer_hit_test(root, sr_point(80, 17), NAN) == c);
    sr_layer_set_number(a, SR_Z_POSITION, 1);
    sr_layer_set_number(a, SR_MASKS_TO_BOUNDS, 1);
    p = render(root, 100, 100, 1);
    CHECK(is(p.at(30, 30), 255, 0, 0)); CHECK(is(p.at(80, 17), 255, 255, 255));
    CHECK(sr_layer_hit_test(root, sr_point(30, 30), NAN) == a);
    CHECK(sr_layer_hit_test(root, sr_point(80, 17), NAN) == root);

    // Scrolling is a change of bounds origin.
    sr_layer_set_rect(a, SR_BOUNDS, sr_rect(0, 5, 40, 40));
    SrPoint q;
    CHECK(sr_layer_convert_point(c, nullptr, sr_point(0, 0), NAN, &q));
    NEAR(q.x, 15, 1e-4); NEAR(q.y, 10, 1e-4);
    // A quarter turn about the anchor.
    sr_layer_set_affine_transform(b, {0, 1, -1, 0, 0, 0});
    CHECK(sr_layer_convert_point(b, root, sr_point(0, 0), NAN, &q));
    NEAR(q.x, 60, 1e-4); NEAR(q.y, 20, 1e-4);

    // Group opacity blends the layer and its sublayers as one.
    sr_layer_remove_from_parent(b);
    CHECK(sr_layer_child_count(root) == 1);
    sr_layer_set_number(a, SR_OPACITY, 0.5);
    p = render(root, 100, 100, 1);
    CHECK(is(p.at(20, 12), 127, 255, 127)); CHECK(is(p.at(20, 40), 255, 127, 127));

    // A mask shows only where it is opaque.
    SrLayer *mask = box(sr_rect(0, 5, 20, 40), sr_rgba(0, 0, 0, 1));
    sr_layer_set_number(a, SR_OPACITY, 1);
    sr_layer_set_mask(a, mask);
    p = render(root, 100, 100, 1);
    CHECK(is(p.at(20, 40), 255, 0, 0)); CHECK(is(p.at(40, 40), 255, 255, 255));
    sr_layer_set_mask(a, nullptr);
    sr_release(mask);

    // A portal draws another layer again, also when that one is faded out: at its corner, or where the source is.
    SrLayer *source = box(sr_rect(60, 60, 20, 20), blue, root), *portal = box(sr_rect(60, 10, 30, 30), none, root);
    sr_layer_set_number(source, SR_OPACITY, 0);
    sr_layer_set_portal(portal, source, 0);
    p = render(root, 100, 100, 1);
    CHECK(is(p.at(65, 15), 0, 0, 255)); CHECK(is(p.at(85, 35), 255, 255, 255)); CHECK(is(p.at(70, 70), 255, 255, 255));
    sr_layer_set_portal(portal, source, SR_PORTAL_MATCHES_POSITION);
    p = render(root, 100, 100, 1);
    CHECK(is(p.at(65, 15), 255, 255, 255)); CHECK(is(p.at(70, 70), 0, 0, 255));
    sr_layer_set_portal(portal, source, SR_PORTAL_MATCHES_OPACITY);
    p = render(root, 100, 100, 1);
    CHECK(is(p.at(65, 15), 255, 255, 255));
    sr_layer_set_number(source, SR_OPACITY, 1);
    sr_layer_set_portal(portal, source, SR_PORTAL_HIDES_SOURCE);
    p = render(root, 100, 100, 1);
    CHECK(is(p.at(65, 15), 0, 0, 255)); CHECK(is(p.at(70, 70), 255, 255, 255));
    sr_layer_set_portal(source, portal, 0);  // each in the other: ends by itself
    render(root, 100, 100, 1);
    sr_layer_set_portal(source, nullptr, 0);
    sr_layer_remove_from_parent(source);  // frees it
    p = render(root, 100, 100, 1);
    CHECK(is(p.at(65, 15), 255, 255, 255));
    sr_layer_remove_from_parent(portal);

    // A layer that cuts its siblings leaves what is further back, and what comes later.
    SrLayer *holder = box(sr_rect(60, 10, 30, 30), none, root), *under = box(sr_rect(0, 0, 30, 30), blue, holder);
    SrLayer *cut = box(sr_rect(0, 0, 15, 30), sr_rgba(0, 0, 0, 1), holder), *over = box(sr_rect(0, 0, 30, 5), blue, holder);
    sr_layer_set_number(cut, SR_BLEND_MODE, SR_BLEND_CUT_SIBLINGS);
    p = render(root, 100, 100, 1);
    CHECK(is(p.at(65, 25), 255, 255, 255)); CHECK(is(p.at(85, 25), 0, 0, 255)); CHECK(is(p.at(65, 12), 0, 0, 255));
    sr_layer_remove_from_parent(cut);
    sr_layer_remove_from_parent(over);
    // Recolours what is behind: red and blue change places.
    SrLayer *swap = box(sr_rect(0, 0, 15, 30), none, holder);
    const double swapped[20] = {0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 1, 0};
    sr_layer_set(swap, SR_BACKDROP_COLOR_MATRIX, swapped, 20);
    p = render(root, 100, 100, 1);
    CHECK(is(p.at(65, 25), 255, 0, 0)); CHECK(is(p.at(85, 25), 0, 0, 255));
    // The same through a white layer, half see-through: its own colour isn't drawn, only the shape counts.
    sr_layer_set(swap, SR_BACKDROP_COLOR_MATRIX, (const double[20]){1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0}, 20);
    sr_layer_set(swap, SR_COLOR_MATRIX, swapped, 20);
    sr_layer_set_number(swap, SR_COLOR_MATRIX_BEHIND, 1);
    p = render(root, 100, 100, 1);
    const Pixels unseen = p;
    CHECK(is(p.at(65, 25), 0, 0, 255));  // an empty layer covers nothing
    sr_layer_set(swap, SR_BACKGROUND_COLOR, (const double[4]){1, 1, 1, 1}, 4);
    p = render(root, 100, 100, 1);
    CHECK(is(p.at(65, 25), 255, 0, 0)); CHECK(is(p.at(85, 25), 0, 0, 255));
    sr_layer_set_number(swap, SR_OPACITY, 0.5);
    p = render(root, 100, 100, 1);
    CHECK(std::abs(p.at(65, 25)[0] - 128) < 3 && p.at(65, 25)[1] < 3 && std::abs(p.at(65, 25)[2] - 128) < 3);
    sr_layer_set(swap, SR_COLOR_MATRIX, (const double[20]){1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0}, 20);
    CHECK(render(root, 100, 100, 1).v == unseen.v);
    sr_layer_remove_from_parent(swap); sr_layer_remove_from_parent(under); sr_layer_remove_from_parent(holder);

    // Border inside the bounds, above the sublayers.
    sr_layer_set_number(a, SR_BORDER_WIDTH, 2);
    p = render(root, 100, 100, 1);
    CHECK(is(p.at(11, 30), 0, 0, 0)); CHECK(is(p.at(13, 30), 255, 0, 0)); CHECK(is(p.at(9, 30), 255, 255, 255));

    // A shadow shows outside; clipping removes it. Both ways of drawing agree.
    sr_layer_set_number(a, SR_BORDER_WIDTH, 0);
    sr_layer_set_number(a, SR_SHADOW_OPACITY, 1);
    sr_layer_set_point(a, SR_SHADOW_OFFSET, 0, 6);
    sr_layer_set_number(a, SR_SHADOW_RADIUS, 2);
    CHECK(is(render(root, 100, 100, 1).at(30, 53), 255, 255, 255));
    sr_layer_set_number(a, SR_MASKS_TO_BOUNDS, 0);
    sr_layer_remove_from_parent(c);
    Pixels fast = render(root, 100, 100, 1);
    CHECK(fast.at(30, 53)[0] < 60);
    sr_layer_set_color(a, SR_BACKGROUND_COLOR, none);
    box(sr_rect(0, 5, 40, 40), red, a);
    Pixels slow = render(root, 100, 100, 1);
    int worst = 0;
    for (size_t k = 0; k < fast.v.size(); k++) worst = std::max(worst, std::abs(fast.v[k] - slow.v[k]));
    CHECK(worst <= 8);  // Skia blurs the two with slightly different approximations

    // No cycles; invalid values are ignored.
    sr_layer_insert(a, root, -1);
    CHECK(sr_layer_parent(root) == nullptr);
    sr_layer_set_number(a, SR_OPACITY, NAN);
    double o;
    CHECK(sr_layer_get(a, SR_OPACITY, &o, 1) == 1 && o == 1);
    std::string json;
    sr_layer_set_name(a, "say \"hi\"");
    sr_layer_write_json(root, NAN, [](void *u, const void *d, size_t n) { ((std::string *)u)->assign((const char *)d, n); }, &json);
    CHECK(json.find("\"name\":\"say \\\"hi\\\"\"") != std::string::npos && json.find("\"frame\":[10,10,40,40]") != std::string::npos);
    sr_release(root);
}

static SrLayer *glass(SrRect f, double radius, int kind, SrLayer *parent) {
    SrLayer *l = box(f, none, parent);
    sr_layer_set_number(l, SR_CORNER_RADIUS, radius);
    sr_layer_set_number(l, SR_GLASS, kind);
    return l;
}
// Over one gray, glass is a little darker along its upper edge and its sides than in the middle, but not along its lower edge.
static void glass_shade() {
    for (bool dark : {false, true}) {
        SrLayer *root = box(sr_rect(0, 0, 400, 300), {0.8, 0.8, 0.8, 1}), *g = glass(sr_rect(40, 40, 320, 200), 34, SR_GLASS_REGULAR, root);
        sr_layer_set_number(g, SR_GLASS_DARK, dark);
        Pixels p = render(root, 400, 300, 2);
        const int middle = p.at(400, 280)[1], top = p.at(400, 98)[1], side = p.at(94, 280)[1], bottom = p.at(400, 460)[1];
        CHECK(top <= middle - 2 && top >= middle - 6 && side <= middle - 2 && side >= middle - 6 && std::abs(bottom - middle) <= 1);
        // Tinted glass is even.
        const SrColor tint = {0, 0.4, 1, 1};
        sr_layer_set_color(g, SR_GLASS_TINT, tint);
        Pixels q = render(root, 400, 300, 2);
        CHECK(std::abs(q.at(400, 98)[1] - q.at(400, 280)[1]) <= 1);
        sr_release(root);
    }
}
// Along its rim, large light glass takes on what is further in where that is brighter, but not where it is darker. Dark glass doesn't.
static void glass_rim() {
    const auto rim = [](bool dark, double inside, double below) {  // the lower rim, compared with the glass 16 points deep
        SrLayer *root = box(sr_rect(0, 0, 400, 300), {inside, inside, inside, 1});
        box(sr_rect(0, 210, 400, 90), {below, below, below, 1}, root);
        SrLayer *g = glass(sr_rect(40, 40, 320, 200), 34, SR_GLASS_REGULAR, root);
        sr_layer_set_number(g, SR_GLASS_DARK, dark);
        Pixels p = render(root, 400, 300, 2);
        sr_release(root);
        const int d = p.at(400, 472)[1] - p.at(400, 448)[1];
        return d;
    };
    CHECK(rim(false, 1, 0) > 25);
    CHECK(rim(false, 0, 1) >= 0);
    CHECK(rim(true, 1, 0) < 10);
}
// The light along the edge on its own, over what lies in the glass.
static void glass_light() {
    for (bool dark : {false, true}) for (bool round : {false, true}) {
        const auto draw = [&](bool apart, bool filled) {
            SrContext *c = sr_context_create_bitmap(400, 300, 2);
            const SrRect all = sr_rect(0, 0, 200, 150);
            sr_context_set_fill_color(c, {0.3, 0.3, 0.3, 1});
            sr_context_fill_rect(c, all);
            if (round) { SrPath *p = sr_path_create(); sr_path_add_ellipse(p, sr_rect(-100, -100, 400, 350)); sr_context_clip_path(c, p, false); sr_release(p); }
            const SrGlassShape shape = {sr_rect(20, 30, 160, 90), 28};
            SrGlassStyle style = {SR_GLASS_REGULAR, dark, {0, 0, 0, 0}, 0, apart ? SR_GLASS_WITHOUT_LIGHT : SR_GLASS_WITH_LIGHT};
            sr_context_fill_glass(c, &shape, 1, &style, 1, nullptr);
            if (filled) { sr_context_set_fill_color(c, {0.5, 0.5, 0.5, 1}); sr_context_fill_rect(c, sr_rect(60, 30, 80, 90)); }
            style.light = SR_GLASS_ONLY_LIGHT;
            if (apart) sr_context_fill_glass(c, &shape, 1, &style, 1, nullptr);
            SrImage *image = sr_context_copy_image(c);
            Pixels p = read(image);
            sr_release(image); sr_release(c);
            return p;
        };
        const Pixels one = draw(false, false), two = draw(true, false), under = draw(false, true), over = draw(true, true);
        for (int y : {59, 60, 61, 62, 64, 68, 150, 236, 238}) CHECK(std::abs(one.at(200, y)[1] - two.at(200, y)[1]) <= 3);
        CHECK(under.at(200, 61)[1] == 128 && over.at(200, 61)[1] > 140 && over.at(200, 150)[1] == 128);
        CHECK(std::memcmp(one.at(200, 40), over.at(200, 40), 4) == 0);
    }
}
// Text far from its surroundings in brightness: it keeps its side of them through regular glass, and doesn't turn inside out.
static void glass_text() {
    for (bool dark : {false, true}) {
        const double paper = dark ? 0 : 1, ink = 1 - paper;
        SrLayer *root = box(sr_rect(0, 0, 200, 200), {paper, paper, paper, 1});
        for (int x = 60; x < 140; x += 16) box(sr_rect(x, 90, 4, 20), {ink, ink, ink, 1}, root);
        SrLayer *g = glass(sr_rect(20, 70, 160, 60), 30, SR_GLASS_REGULAR, root);
        sr_layer_set_number(g, SR_GLASS_DARK, dark);
        Pixels p = render(root, 200, 200, 2);
        const int stroke = p.at(188, 200)[1], beside = p.at(204, 200)[1], edge = p.at(184, 200)[1];
        CHECK(dark ? stroke > beside + 10 : stroke < beside - 5);
        CHECK(dark ? stroke >= edge : stroke <= edge);
        sr_release(root);
    }
}
// Glass over a page where little moves is worked out again only where it has to be. Nobody sees a difference.
static void glass_over_small_changes() {
    const int w = 380, h = 420;
    const SrGlass kinds[] = {SR_GLASS_REGULAR, SR_GLASS_REGULAR, SR_GLASS_CLEAR, SR_GLASS_FROSTED, SR_GLASS_KEYBOARD};
    for (int k = 0; k < 5; k++) {
        const SrGlassShape shapes[] = {{sr_rect(20, 30, 340, 250), 40}, {sr_rect(40, 300, 160, 50), 25}};
        SrGlassStyle style = {kinds[k], k == 1, {0, 0, 0, 0}, 0};
        SrGlassCache *kept = sr_glass_cache_create();
        double times[2] = {};
        int most = 0;
        for (int frame = 0; frame < 24; frame++) {
            Pixels seen[2];
            for (int once = 0; once < 2; once++) {
                SrContext *c = sr_context_create_bitmap(w * 2, h * 2, 2);
                for (int i = 0; i < 6; i++) {
                    sr_context_set_fill_color(c, i % 2 ? SrColor{.9, .92, 1, 1} : SrColor{.3, .5, .9, 1});
                    sr_context_fill_rect(c, sr_rect(0, i * 70, w, 70));
                }
                // Dots that fall, all of them still for a while, and once the whole page changes.
                const int step = frame < 12 ? frame : frame < 16 ? 12 : frame;
                sr_context_set_fill_color(c, frame == 19 ? SrColor{1, .2, .1, 1} : SrColor{0, .1, .2, 1});
                for (int i = 0; i < 3; i++) sr_context_fill_rect(c, sr_rect(50 + i * 110, 40 + i * 60 + step * 5, 9, 9));
                if (frame == 19) sr_context_fill_rect(c, sr_rect(0, 0, w, h));
                const auto from = std::chrono::steady_clock::now();
                sr_context_fill_glass(c, shapes, 2, &style, 1, once ? nullptr : kept);
                SrImage *i = sr_context_copy_image(c);
                if (frame > 4 && frame < 12) times[once] += std::chrono::duration<double, std::milli>(std::chrono::steady_clock::now() - from).count() / 7;
                seen[once] = read(i);
                sr_release(i); sr_release(c);
            }
            for (size_t i = 0; i < seen[0].v.size(); i++) most = std::max(most, std::abs((int)seen[0].v[i] - (int)seen[1].v[i]));
        }
        printf("glass over small changes, kind %d: %d levels off at most, %.2f ms instead of %.2f\n", (int)kinds[k], most, times[0], times[1]);
        CHECK(most <= 2);
        sr_release(kept);
    }
}
// A material in a group that fades has nothing behind it there, so it is one color, also under a mask and in a moved group.
static void plain_material_in_group() {
    for (const bool masked : {false, true}) {
        std::vector<uint8_t> page(720 * 300 * 4), pixels(720 * 300 * 4);
        SrMaterial thin = sr_material_system(SR_MATERIAL_ULTRA_THIN, true);
        for (auto *to : {&page, &pixels}) {
            SrContext *c = sr_context_create_bitmap_on(to->data(), 720, 300, 720 * 4, SR_PIXELS_RGBA, 3);
            for (int i = 0; i < 12; i++) sr_context_set_fill_color(c, sr_rgba(i % 2, i % 3 / 2.0, i % 5 / 4.0, 1)), sr_context_fill_rect(c, sr_rect(i * 20, 0, 20, 100));
            if (to == &pixels) {
                sr_context_translate(c, 10, 10);
                sr_context_set_alpha(c, 0.5);
                sr_context_begin_layer(c);
                sr_context_set_alpha(c, 1);
                if (masked) sr_context_begin_layer(c);
                SrPath *path = sr_path_create();
                sr_path_add_rect(path, sr_rect(10, 10, 200, 60));
                sr_context_fill_material(c, path, false, &thin, 1);
                sr_release(path);
                if (masked) {
                    sr_context_set_blend_mode(c, SR_BLEND_DESTINATION_IN);
                    sr_context_begin_layer(c);
                    sr_context_set_blend_mode(c, SR_BLEND_NORMAL);
                    sr_context_set_fill_color(c, sr_rgba(0, 0, 0, 1)), sr_context_fill_rect(c, sr_rect(-10, -10, 100, 100));
                    sr_context_end_layer(c);
                    sr_context_end_layer(c);
                }
                sr_context_end_layer(c);
            }
            sr_release(c);
        }
        int off = 0;
        for (int y = 0; y < 300; y++) for (int x = 0; x < 720; x++) for (int k = 0; k < 3; k++) {
            const size_t i = (size_t)(y * 720 + x) * 4 + k;
            const bool in = x >= 60 && x < (masked ? 300 : 660) && y >= 60 && y < 240;
            off += std::abs(pixels[i] - (in ? (255 * thin.curve[0] + page[i]) / 2 : page[i])) > 2;
        }
        if (off) printf("plain material%s: %d values differ\n", masked ? ", masked" : "", off);
        CHECK(off == 0);
    }
}
// An app can make a picture of a view while a frame with the same view is drawn. Both come out right.
static void glass_drawn_twice_at_once() {
    SrGlassCache *kept = sr_glass_cache_create();
    const auto draw = [](int size, SrGlassCache *cache) {
        const SrGlassShape shape = {sr_rect(20, 30, 200 + size * 10, 120), 40};
        const SrGlassStyle style = {SR_GLASS_REGULAR, 0, {0, 0, 0, 0}, 0};
        SrContext *c = sr_context_create_bitmap(600, 400, 2);
        sr_context_set_fill_color(c, {.3, .5, .9, 1});
        sr_context_fill_rect(c, sr_rect(0, 0, 300, 200));
        sr_context_fill_glass(c, &shape, 1, &style, 1, cache);
        SrImage *i = sr_context_copy_image(c);
        auto seen = read(i).v;
        sr_release(i); sr_release(c);
        return seen;
    };
    const decltype(draw(0, nullptr)) right[] = {draw(0, nullptr), draw(1, nullptr), draw(2, nullptr)};
    std::atomic<int> wrong = 0;
    const auto many = [&](int first) {
        for (int i = 0; i < 100; i++) {
            const int size = (first + i) % 3;
            const auto seen = draw(size, kept);
            for (size_t k = 0; k < seen.size(); k++) if (std::abs((int)seen[k] - (int)right[size][k]) > 2) { wrong++; break; }
        }
    };
    std::thread other(many, 1);
    many(0);
    other.join();
    CHECK(wrong == 0);
    sr_release(kept);
}
static void glass_layers() {
    const SrColor white = {1, 1, 1, 1}, black = {0, 0, 0, 1};
    // White above, black below: glass across the edge.
    SrLayer *root = box(sr_rect(0, 0, 200, 200), white);
    SrLayer *back = box(sr_rect(0, 100, 200, 100), black, root);
    SrLayer *g = glass(sr_rect(40, 70, 120, 60), 30, SR_GLASS_CLEAR, root);
    Pixels p = render(root, 200, 200, 2);
    CHECK(is(p.at(200, 60), 255, 255, 255) && is(p.at(200, 300), 0, 0, 0));  // clear glass casts no shadow
    CHECK(is(p.at(200, 215), 32, 32, 32, 255, 6));  // 0.1248 of white over black
    sr_layer_set_frame(back, sr_rect(0, 110, 200, 90));
    p = render(root, 200, 200, 2);
    CHECK(p.at(200, 240)[0] < 60 && p.at(200, 256)[0] > 200);  // near the lower rim the lens reads across the edge
    sr_layer_set_frame(back, sr_rect(0, 100, 200, 100));

    sr_layer_set_number(g, SR_GLASS, SR_GLASS_REGULAR);
    p = render(root, 200, 200, 2);
    CHECK(p.at(200, 215)[0] > 120);                 // lighter than clear glass
    sr_layer_set_number(g, SR_GLASS_DARK, 1);
    CHECK(render(root, 200, 200, 2).at(200, 170)[0] < p.at(200, 170)[0] - 30);
    sr_layer_set_number(g, SR_GLASS_DARK, 0);
    sr_layer_set_color(g, SR_GLASS_TINT, blue);
    p = render(root, 200, 200, 2);
    CHECK(p.at(200, 170)[2] > 200 && p.at(200, 170)[0] < 40);
    sr_layer_set_color(g, SR_GLASS_TINT, none);

    // Glass in a faded layer still sees the screen: it fades like glass with the opacity itself.
    {
        auto faded = [&](double outer, double inner) {
            SrLayer *r = box(sr_rect(0, 0, 200, 200), {0.1, 0.25, 0.15, 1}), *view = box(sr_rect(0, 0, 200, 200), none, r);
            SrLayer *piece = glass(sr_rect(40, 70, 120, 60), 30, SR_GLASS_REGULAR, view);
            box(sr_rect(95, 95, 10, 10), white, view);
            sr_layer_set_number(view, SR_OPACITY, outer);
            sr_layer_set_number(piece, SR_OPACITY, inner);
            Pixels q = render(r, 200, 200, 2);
            sr_release(r);
            return q;
        };
        Pixels full = faded(1, 1), half = faded(0.5, 1), same = faded(1, 0.5);
        for (int c = 0; c < 3; c++) {
            const int page = full.at(4, 4)[c];
            CHECK(std::abs(half.at(120, 200)[c] - same.at(120, 200)[c]) <= 1);
            CHECK(std::abs(half.at(120, 200)[c] - (full.at(120, 200)[c] + page) / 2) <= 2);
            CHECK(half.at(200, 200)[c] < full.at(200, 200)[c] - 20);  // what is on it fades too
        }
    }

    // Blends for what sits on glass, over plain grey: d is the grey.
    auto on_grey = [&](double d, SrColor c, int mode) {
        SrLayer *r = box(sr_rect(0, 0, 20, 20), {d, d, d, 1}), *top = box(sr_rect(5, 5, 10, 10), c, r);
        sr_layer_set_number(top, SR_BLEND_MODE, mode);
        Pixels q = render(r, 20, 20, 1);
        CHECK(is(q.at(1, 1), (int)std::lround(d * 255), (int)std::lround(d * 255), (int)std::lround(d * 255)));
        auto px = q.at(10, 10);
        std::array<int, 4> out = {px[0], px[1], px[2], px[3]};
        sr_release(r);
        return out;
    };
    const SrColor accent = {0, 145 / 255.0, 1, 1};
    auto near4 = [](std::array<int, 4> a, int r, int g, int b) { return std::abs(a[0] - r) < 3 && std::abs(a[1] - g) < 3 && std::abs(a[2] - b) < 3 && a[3] == 255; };
    CHECK(near4(on_grey(10 / 255.0, accent, SR_BLEND_GLASS_TINT_DARK), 6, 151, 255));
    CHECK(near4(on_grey(130 / 255.0, accent, SR_BLEND_GLASS_TINT_DARK), 78, 223, 255));
    CHECK(near4(on_grey(235 / 255.0, {0, 136 / 255.0, 1, 1}, SR_BLEND_GLASS_TINT_LIGHT), 0, 130, 249));
    const SrColor system_red = {1, 56 / 255.0, 60 / 255.0, 1}, dark_red = {1, 66 / 255.0, 69 / 255.0, 1}, gray = {142 / 255.0, 142 / 255.0, 147 / 255.0, 1};
    CHECK(near4(on_grey(158 / 255.0, system_red, SR_BLEND_GLASS_TINT_LIGHT), 215, 27, 31));
    CHECK(near4(on_grey(158 / 255.0, gray, SR_BLEND_GLASS_TINT_LIGHT), 93, 93, 99));
    CHECK(near4(on_grey(79 / 255.0, dark_red, SR_BLEND_GLASS_TINT_DARK), 255, 115, 118));
    CHECK(near4(on_grey(79 / 255.0, gray, SR_BLEND_GLASS_TINT_DARK), 183, 183, 188));
    // A layer's background can do that alone. What lies on it, and a layer that fades, keep their colours.
    {
        const double d = 158 / 255.0;
        SrLayer *r = box(sr_rect(0, 0, 60, 60), {d, d, d, 1}), *fill = box(sr_rect(10, 10, 40, 40), system_red, r);
        box(sr_rect(20, 20, 10, 10), dark_red, fill);
        sr_layer_set_number(fill, SR_BACKGROUND_BLEND_MODE, SR_BLEND_GLASS_TINT_LIGHT);
        sr_layer_set_number(fill, SR_CORNER_RADIUS, 8);
        Pixels q = render(r, 60, 60, 1);
        CHECK(is(q.at(5, 5), 158, 158, 158) && is(q.at(35, 35), 255, 66, 69));
        CHECK(std::abs(q.at(45, 30)[0] - 215) < 4 && std::abs(q.at(45, 30)[1] - 27) < 3);
        sr_layer_set_number(fill, SR_OPACITY, 0.5);
        q = render(r, 60, 60, 1);
        CHECK(std::abs(q.at(45, 30)[0] - (255 + 158) / 2) < 3 && std::abs(q.at(45, 30)[1] - (56 + 158) / 2) < 3);
        sr_release(r);
    }
    CHECK(near4(on_grey(253 / 255.0, black, SR_BLEND_GLASS_FILL_LIGHT), 233, 233, 233));
    CHECK(near4(on_grey(32 / 255.0, black, SR_BLEND_GLASS_FILL_DARK), 9, 9, 9));
    CHECK(near4(on_grey(0.5, none, SR_BLEND_GLASS_FILL_DARK), 128, 128, 128));
    // The selection capsule makes the colour behind stronger, not only darker.
    auto on_color = [&](SrColor behind, int mode, SrColor c = {0, 0, 0, 1}) {
        SrLayer *r = box(sr_rect(0, 0, 20, 20), behind), *top = box(sr_rect(5, 5, 10, 10), c, r);
        sr_layer_set_number(top, SR_BLEND_MODE, mode);
        const Pixels all = render(r, 20, 20, 1);
        auto px = all.at(10, 10);
        std::array<int, 4> out = {px[0], px[1], px[2], px[3]};
        sr_release(r);
        return out;
    };
    CHECK(near4(on_color({1, 140 / 255.0, 1, 1}, SR_BLEND_GLASS_FILL_LIGHT), 243, 107, 243));
    CHECK(near4(on_color({231 / 255.0, 65 / 255.0, 1, 1}, SR_BLEND_GLASS_FILL_DARK), 222, 23, 251));
    CHECK(near4(on_color({243 / 255.0, 107 / 255.0, 243 / 255.0, 1}, SR_BLEND_GLASS_TINT_LIGHT, {0, 136 / 255.0, 1, 1}), 0, 122, 237));
    CHECK(near4(on_color({61 / 255.0, 178 / 255.0, 242 / 255.0, 1}, SR_BLEND_GLASS_TINT_LIGHT, {0, 136 / 255.0, 1, 1}), 0, 94, 200));
    CHECK(near4(on_color({0, 116 / 255.0, 247 / 255.0, 1}, SR_BLEND_GLASS_TINT_DARK, accent), 118, 255, 255));
    CHECK(near4(on_color({0, 165 / 255.0, 38 / 255.0, 1}, SR_BLEND_GLASS_TINT_DARK, accent), 50, 195, 255));
    CHECK(near4(on_grey(253 / 255.0, black, SR_BLEND_GLASS_LABEL_LIGHT), 151, 151, 151));
    CHECK(near4(on_grey(43 / 255.0, {1, 1, 1, 1}, SR_BLEND_GLASS_LABEL_DARK), 127, 127, 127));
    // Secondary text, 60% opaque. Measured on page sheet-colors of test app 14 on iOS 27.2.
    CHECK(near4(on_grey(199 / 255.0, {60 / 255.0, 60 / 255.0, 67 / 255.0, 0.6}, SR_BLEND_GLASS_SECOND_LIGHT), 97, 97, 97));
    CHECK(near4(on_grey(100 / 255.0, {235 / 255.0, 235 / 255.0, 235 / 255.0, 0.6}, SR_BLEND_GLASS_SECOND_DARK), 178, 178, 178));

    // The ends of a capsule with continuous corners start to curve earlier. Everything else stays where it was.
    sr_layer_set_number(g, SR_GLASS_DARK, 1);
    Pixels round = render(root, 200, 200, 3);
    sr_layer_set_number(g, SR_CORNER_CURVE, SR_CORNER_CONTINUOUS);
    Pixels eased = render(root, 200, 200, 3);
    sr_layer_set_number(g, SR_CORNER_CURVE, SR_CORNER_CIRCULAR);
    int moved = 0, middle = 0;
    for (int y = 0; y < 600; y++) for (int x = 0; x < 600; x++) {
        auto a = round.at(x, y), b = eased.at(x, y);
        bool differs = std::abs(a[0] - b[0]) + std::abs(a[1] - b[1]) + std::abs(a[2] - b[2]) > 6;
        (x > 294 && x < 306 ? middle : moved) += differs;
    }
    CHECK(moved > 0 && middle == 0);

    // A mark behind shows through regular glass, not through frosted glass. (Light glass hides detail over white.)
    sr_layer_set_number(g, SR_GLASS_DARK, 1);
    SrLayer *mark = box(sr_rect(99, 80, 2, 10), red);
    sr_layer_insert(root, mark, 1);
    auto contrast = [&](int kind) {
        sr_layer_set_number(g, SR_GLASS, kind);
        Pixels q = render(root, 200, 200, 2);
        return std::abs(q.at(200, 170)[1] - q.at(190, 170)[1]);
    };
    CHECK(contrast(SR_GLASS_REGULAR) > 10);
    CHECK(contrast(SR_GLASS_FROSTED) <= 3);
    // Next to the screen, with only the shadow in sight, as while a screen slides in: nothing but the shadow is drawn.
    for (double x : {202., -122.}) {
        SrLayer *r = box(sr_rect(0, 0, 200, 200), white);
        glass(sr_rect(x, 70, 120, 60), 30, SR_GLASS_REGULAR, r);
        Pixels q = render(r, 200, 200, 2);
        CHECK(is(q.at(200, 200), 255, 255, 255) && is(q.at(x > 0 ? 0 : 399, 200), 255, 255, 255) && q.at(x > 0 ? 399 : 0, 200)[0] > 200);
        sr_release(r);
    }
    // The lens is clear in the middle, and bends only what is near its rim.
    sr_layer_set_number(g, SR_GLASS, SR_GLASS_LENS);
    {
        Pixels q = render(root, 200, 200, 2);
        CHECK(is(q.at(200, 170), 255, 0, 0, 255, 3) && is(q.at(200, 240), 0, 0, 0, 255, 3));
        sr_layer_set_frame(mark, sr_rect(99, 71, 2, 3));
        Pixels r = render(root, 200, 200, 2);
        sr_layer_set_number(g, SR_GLASS, SR_GLASS_NONE);
        CHECK(r.v != render(root, 200, 200, 2).v);
        // Contents drawn after SR_GLASS_LENS_BELOW stretch to the rim. Without it, a mark just inside is bent away from it.
        SrLayer *page = box(sr_rect(0, 0, 200, 200), white), *below = glass(sr_rect(40, 70, 120, 60), 30, SR_GLASS_LENS_BELOW, page);
        SrLayer *dot = box(sr_rect(90, 76, 20, 14), red, page), *lens = glass(sr_rect(40, 70, 120, 60), 30, SR_GLASS_LENS, page);
        Pixels with = render(page, 200, 200, 2);
        CHECK(with.at(200, 145)[0] > 200 && with.at(200, 145)[1] < 60);   // 2.5 points from the edge
        CHECK(with.at(200, 170)[1] < 5 && with.at(200, 200)[1] > 250 && with.at(200, 130)[1] > 200);
        sr_layer_set_number(below, SR_HIDDEN, 1);
        CHECK(render(page, 200, 200, 2).at(200, 145)[1] > 200);
        // The mark below the lens draws nothing itself.
        sr_layer_set_number(below, SR_HIDDEN, 0);
        sr_layer_set_number(lens, SR_HIDDEN, 1);
        sr_layer_set_number(dot, SR_HIDDEN, 1);
        CHECK(is(render(page, 200, 200, 2).at(200, 200), 255, 255, 255));
        sr_release(page);
        sr_layer_set_frame(mark, sr_rect(99, 80, 2, 10));
    }
    sr_layer_remove_from_parent(mark);
    sr_release(mark);
    sr_layer_set_number(g, SR_GLASS, SR_GLASS_REGULAR);
    sr_layer_set_number(g, SR_GLASS_DARK, 0);

    // One tree over many frames, with what the glass keeps between them, gives the same pixels as a new tree.
    SrSurface *s = sr_surface_create(200, 200, 2);
    SrLayer *ticker = box(sr_rect(0, 0, 4, 4), red, root);
    for (int i = 0; i < 7; i++) {
        const SrRect tick = sr_rect(i * 4, 0, 4, 4);                                          // elsewhere: the picture is reused
        const SrRect dark = i >= 4 ? sr_rect(0, 90, 200, 110) : sr_rect(0, 100, 200, 100);    // behind the glass
        const SrRect f = i == 6 ? sr_rect(43, 70, 110, 60) : sr_rect(i == 5 ? 43 : 40, 70, 120, 60);
        sr_layer_set_frame(ticker, tick);
        sr_layer_set_frame(back, dark);
        sr_layer_set_frame(g, f);
        CHECK(sr_surface_render(s, root, 0, white));
        SrImage *image = sr_surface_copy_image(s);
        SrLayer *fresh = box(sr_rect(0, 0, 200, 200), white);
        box(dark, black, fresh);
        glass(f, 30, SR_GLASS_REGULAR, fresh);
        box(tick, red, fresh);
        CHECK(read(image).v == render(fresh, 200, 200, 2).v);
        sr_release(image);
        sr_release(fresh);
    }
    sr_surface_render(s, root, 0, white);
    CHECK(!sr_surface_render(s, root, 0, white));
    sr_release(s);
    double light = sr_layer_glass_luminance(g);
    CHECK(light > 0.1 && light < 0.9);

    sr_layer_set_number(g, SR_OPACITY, 0);
    CHECK(is(render(root, 200, 200, 2).at(196, 240), 0, 0, 0));
    sr_layer_set_number(g, SR_OPACITY, 0.5);
    int half = render(root, 200, 200, 2).at(196, 240)[0];
    sr_layer_set_number(g, SR_OPACITY, 1);
    CHECK(half > 20 && std::abs(render(root, 200, 200, 2).at(196, 240)[0] - 2 * half) <= 3);
    // Partly or fully off screen, tiny, empty and huge must not crash.
    for (SrRect f : {sr_rect(-60, 70, 120, 60), sr_rect(150, 170, 120, 60), sr_rect(300, 300, 50, 50), sr_rect(10, 10, 1, 1), sr_rect(10, 10, 0, 20), sr_rect(-500, -500, 1500, 1500), sr_rect(0, 0, 1e7, 1e7)})
        for (int kind : {SR_GLASS_REGULAR, SR_GLASS_CLEAR, SR_GLASS_FROSTED})
            for (double scale : {1.0, 2.0, 3.0}) {
                sr_layer_set_frame(g, f);
                sr_layer_set_number(g, SR_GLASS, kind);
                render(root, 200, 200, scale);
            }
    sr_layer_remove_from_parent(g);
    SrLayer *clip = box(sr_rect(50, 50, 100, 100), none, root);
    sr_layer_set_number(clip, SR_MASKS_TO_BOUNDS, 1);
    sr_layer_set_number(clip, SR_CORNER_RADIUS, 50);
    SrLayer *inside = glass(sr_rect(0, 0, 100, 100), 0, SR_GLASS_REGULAR, clip);
    p = render(root, 200, 200, 2);
    CHECK(is(p.at(104, 296), 0, 0, 0) && p.at(200, 260)[0] > 120);  // cut off by the round clip; there inside it
    const double c = std::cos(0.3), n = std::sin(0.3), turn[16] = {c, n, 0, 0, -n, c, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1};
    sr_layer_set(inside, SR_TRANSFORM, turn, 16);
    CHECK(render(root, 200, 200, 2).at(200, 260)[0] > 120);         // turned: the plain fill
    sr_release(root);

    // Drawn in a context, glass looks the same as on a layer.
    root = box(sr_rect(0, 0, 200, 200), white);
    box(sr_rect(0, 100, 200, 100), black, root);
    glass(sr_rect(40, 70, 120, 60), 30, SR_GLASS_REGULAR, root);
    SrContext *context = sr_context_create_bitmap(400, 400, 2);
    SrGlassCache *cache = sr_glass_cache_create();
    CHECK(sr_glass_cache_luminance(cache) == -1);
    const SrGlassShape shape = {sr_rect(40, 70, 120, 60), 30};
    const SrGlassStyle style = {SR_GLASS_REGULAR, false, none, 0};
    for (SrGlassCache *k : {(SrGlassCache *)nullptr, cache, cache, cache}) {
        sr_context_set_fill_color(context, white);
        sr_context_fill_rect(context, sr_rect(0, 0, 200, 200));
        sr_context_set_fill_color(context, black);
        sr_context_fill_rect(context, sr_rect(0, 100, 200, 100));
        sr_context_fill_glass(context, &shape, 1, &style, 1, k);
        SrImage *image = sr_context_copy_image(context);
        CHECK(read(image).v == render(root, 200, 200, 2).v);
        sr_release(image);
    }
    CHECK(sr_glass_cache_luminance(cache) > 0.1 && sr_glass_cache_luminance(cache) < 0.9);
    // Recorded, also in a group and in a recording within a recording, and drawn somewhere else: the same again.
    for (int way = 0; way < 4; way++) {
        SrContext *inner = sr_context_create_recording({200, 200});
        const SrGlassShape moved = {sr_rect(10, 20, 120, 60), 30};
        if (way == 1) sr_context_begin_layer(inner);
        sr_context_fill_glass(inner, &moved, 1, &style, 1, nullptr);
        if (way == 1) sr_context_end_layer(inner);
        SrPicture *picture = sr_context_finish_recording(inner);
        if (way == 2) {
            SrContext *outer = sr_context_create_recording({200, 200});
            sr_context_draw_picture(outer, picture);
            sr_release(picture); sr_release(inner);
            picture = sr_context_finish_recording(outer);
            inner = outer;
        }
        Pixels p;
        if (way == 3) {
            SrLayer *tree = box(sr_rect(0, 0, 200, 200), white), *holder;
            box(sr_rect(0, 100, 200, 100), black, tree);
            holder = box(sr_rect(30, 50, 170, 150), none, tree);
            sr_layer_set_picture(holder, picture);
            p = render(tree, 200, 200, 2);
            sr_release(tree);
        } else {
            sr_context_set_fill_color(context, white);
            sr_context_fill_rect(context, sr_rect(0, 0, 200, 200));
            sr_context_set_fill_color(context, black);
            sr_context_fill_rect(context, sr_rect(0, 100, 200, 100));
            sr_context_save(context);
            sr_context_translate(context, 30, 50);
            sr_context_draw_picture(context, picture);
            sr_context_restore(context);
            SrImage *image = sr_context_copy_image(context);
            p = read(image);
            sr_release(image);
        }
        if (way == 1) {
            // Glass in a group can't see the screen and is plain, but in its place: x 80 to 320 and y 140 to 260.
            auto plain = [&](int x, int y) { return p.at(x, y)[0] == (y < 200 ? 255 : 0); };
            CHECK(plain(76, 210) && !plain(84, 210) && !plain(316, 210) && plain(324, 210) && !plain(200, 256) && plain(200, 264));
        } else CHECK(p.v == render(root, 200, 200, 2).v);
        sr_release(picture); sr_release(inner);
    }
    sr_context_fill_glass(context, nullptr, 1, &style, 1, cache);
    sr_context_fill_glass(context, &shape, 0, &style, 1, cache);
    sr_release(cache);
    sr_release(context);
    sr_release(root);

    // Two circles 4 points apart flow together in a container and stay apart without one.
    root = box(sr_rect(0, 0, 200, 100), black);
    SrLayer *group = box(sr_rect(0, 0, 200, 100), none, root);
    glass(sr_rect(16, 10, 80, 80), 40, SR_GLASS_REGULAR, group);
    glass(sr_rect(100, 10, 80, 80), 40, SR_GLASS_REGULAR, group);
    CHECK(is(render(root, 200, 100, 2).at(196, 100), 0, 0, 0));
    sr_layer_set_number(group, SR_GLASS_SPACING, 30);
    CHECK(render(root, 200, 100, 2).at(196, 100)[0] > 100);
    sr_release(root);

    // A lens in a container still lies over what is drawn before it there.
    Pixels lens[2];
    for (const int in : {0, 1}) {
        root = box(sr_rect(0, 0, 200, 100), {1, 1, 1, 1});
        group = box(sr_rect(0, 0, 200, 100), none, root);
        if (in) sr_layer_set_number(group, SR_GLASS_SPACING, 30);
        for (int i = 0; i < 10; i++) box({{i * 20., 0}, {10, 100}}, red, group);
        glass(sr_rect(40, 15, 120, 70), 35, SR_GLASS_LENS, group);
        lens[in] = render(root, 200, 100, 2);
        sr_release(root);
    }
    CHECK(lens[0].v == lens[1].v);
}

static double value(SrLayer *l, SrLayerProperty p, double t, int i = 0) {
    double v[20] = {};
    sr_layer_get_presentation(l, p, t, v, 20);
    return v[i];
}
static SrAnimation *number(SrLayerProperty p, double from, double to, double duration) {
    SrAnimation *a = sr_animation_create(p, duration);
    sr_animation_add_keyframe(a, 0, &from, 1);
    sr_animation_add_keyframe(a, 1, &to, 1);
    return a;
}
static void clocks() {
    auto one = [](SrLayer *l, SrLayerProperty p, double v) { sr_layer_set(l, p, &v, 1); };
    SrLayer *root = box(sr_rect(0, 0, 40, 40), blue), *mid = box(sr_rect(0, 0, 40, 40), red), *leaf = box(sr_rect(0, 0, 10, 10), green);
    sr_layer_insert(root, mid, -1); sr_layer_insert(mid, leaf, -1);
    CHECK(value(root, SR_SPEED, NAN) == 1 && sr_layer_convert_time(leaf, 7) == 7);
    // Stopped, then scrubbed: the wall clock does not matter.
    one(mid, SR_SPEED, 0);
    int done = 0;
    SrAnimation *a = number(SR_KEY_POSITION_X, 0, 100, 1);
    sr_animation_set_completion(a, [](void *u, bool f) { *(int *)u += f ? 1 : 100; }, &done);
    sr_layer_add_animation(leaf, a, "x", sr_layer_convert_time(leaf, 500));
    sr_release(a);
    one(mid, SR_TIME_OFFSET, 0.25);
    NEAR(value(leaf, SR_POSITION, 500), 25, 1e-9); NEAR(value(leaf, SR_POSITION, 900), 25, 1e-9);
    CHECK(sr_layer_tick(root, 900) && done == 0);
    SrSurface *s = sr_surface_create(40, 40, 1);
    CHECK(sr_surface_render(s, root, 900, none) && !sr_surface_render(s, root, 901, none));  // nothing moves
    one(mid, SR_TIME_OFFSET, 0.5);
    CHECK(sr_surface_render(s, root, 902, none));
    // Resuming, as Apple's sample code for pausing a layer does.
    one(mid, SR_TIME_OFFSET, 0); one(mid, SR_SPEED, 1); one(mid, SR_BEGIN_TIME, 902 - 0.5);
    NEAR(value(leaf, SR_POSITION, 902), 50, 1e-9); NEAR(value(leaf, SR_POSITION, 902.25), 75, 1e-9);
    // Clocks multiply down the tree.
    one(mid, SR_BEGIN_TIME, 0); one(mid, SR_SPEED, 2); one(leaf, SR_SPEED, 3); one(leaf, SR_BEGIN_TIME, 1); one(leaf, SR_TIME_OFFSET, 5);
    NEAR(sr_layer_convert_time(leaf, 4), (4 * 2 - 1) * 3 + 5, 1e-12);
    one(leaf, SR_SPEED, 1); one(leaf, SR_BEGIN_TIME, 0); one(leaf, SR_TIME_OFFSET, 0);
    CHECK(sr_layer_tick(root, 0.4) && done == 0 && !sr_layer_tick(root, 0.5) && done == 1);
    // A mask follows the layer it masks.
    SrLayer *mask = box(sr_rect(0, 0, 10, 10), red);
    sr_layer_set_mask(mid, mask);
    NEAR(sr_layer_convert_time(mask, 4), 8, 1e-12);
    CHECK(!sr_layer_parent(mask));
    sr_layer_set_mask(mid, nullptr);
    NEAR(sr_layer_convert_time(mask, 4), 4, 1e-12);
    sr_release(mask); sr_release(s); sr_release(leaf); sr_release(mid); sr_release(root);
}
static void animations() {
    SrLayer *l = box(sr_rect(0, 0, 10, 10), red);
    int done = 0;
    SrAnimation *a = number(SR_OPACITY, 0, 1, 2);
    sr_animation_set_completion(a, [](void *u, bool f) { *(int *)u += f ? 1 : 100; }, &done);
    sr_layer_add_animation(l, a, "fade", 10);
    sr_release(a);
    NEAR(value(l, SR_OPACITY, 9), 1, 1e-9);  // not started, no backwards fill
    NEAR(value(l, SR_OPACITY, 11), 0.5, 1e-9);
    NEAR(value(l, SR_OPACITY, NAN), 1, 1e-9);
    CHECK(sr_layer_tick(l, 11) && done == 0);
    CHECK(!sr_layer_tick(l, 12) && done == 1 && !sr_layer_has_animation(l, "fade"));

    a = number(SR_KEY_POSITION_X, 0, 100, 1);  // ease in, ease out
    sr_animation_set_timing(a, -1, 0.42, 0, 0.58, 1);
    sr_layer_add_animation(l, a, "move", 0);
    sr_release(a);
    NEAR(value(l, SR_POSITION, 0.5), 50, 1e-3);
    NEAR(value(l, SR_POSITION, 0.25), 12.9, 0.1);
    NEAR(value(l, SR_POSITION, 0.25, 1), 5, 1e-9);
    a = number(SR_KEY_POSITION_X, 5, 6, 1);
    sr_animation_set_completion(a, [](void *u, bool f) { *(int *)u += f ? 1 : 100; }, &done);
    sr_layer_add_animation(l, a, "move", 0);
    sr_release(a);
    sr_layer_remove_animation(l, "move");
    CHECK(done == 101);

    a = number(SR_KEY_ROTATION_Z, 0, 2 * M_PI, 1);  // a spinner
    sr_animation_set_repeat(a, INFINITY, false);
    sr_layer_add_animation(l, a, "spin", 0);
    sr_release(a);
    NEAR(value(l, SR_TRANSFORM, 7.25, 1), 1, 1e-6);
    CHECK(sr_layer_tick(l, 1e6));
    sr_layer_remove_all_animations(l);

    a = number(SR_OPACITY, 0, 1, 1);  // there and back, one and a half times
    sr_animation_set_repeat(a, 1.5, true);
    sr_animation_set_fill_mode(a, SR_FILL_BOTH, false);
    sr_layer_add_animation(l, a, nullptr, 1);
    sr_release(a);
    NEAR(value(l, SR_OPACITY, 0), 0, 1e-9); NEAR(value(l, SR_OPACITY, 2.75), 0.25, 1e-9); NEAR(value(l, SR_OPACITY, 99), 1, 1e-9);
    CHECK(!sr_layer_tick(l, 99));
    sr_layer_remove_all_animations(l);

    double settle = sr_spring_settling_duration(1, 100, 10, 0);  // overshoots, then rests
    CHECK(settle > 1 && settle < 2);
    a = number(SR_KEY_POSITION_Y, 0, 100, settle);
    sr_animation_set_spring(a, 1, 100, 10, 0);
    sr_layer_add_animation(l, a, "spring", 0);
    sr_release(a);
    NEAR(value(l, SR_POSITION, 0.3628, 1), 116.3, 0.1);
    NEAR(value(l, SR_POSITION, settle - 1e-6, 1), 100, 0.2);
    sr_layer_remove_all_animations(l);

    // Transforms turn rather than shear, in 3D too.
    double from[16] = {1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1}, to[16] = {-1, 0, 0, 0, 0, 1, 0, 0, 0, 0, -1, 1.0 / 500, 0, 0, 0, 1};
    a = sr_animation_create(SR_TRANSFORM, 1);
    sr_animation_add_keyframe(a, 0, from, 16);
    sr_animation_add_keyframe(a, 1, to, 16);  // half a turn about y, with perspective
    sr_layer_add_animation(l, a, "flip", 0);
    sr_release(a);
    NEAR(value(l, SR_TRANSFORM, 0.25, 0), std::cos(M_PI / 4), 1e-6);
    NEAR(value(l, SR_TRANSFORM, 0.25, 5), 1, 1e-6);
    NEAR(value(l, SR_TRANSFORM, 1 - 1e-9, 11), 1.0 / 500, 1e-6);
    sr_layer_remove_all_animations(l);

    // The surface redraws only when something changed.
    SrSurface *s = sr_surface_create(10, 10, 1);
    CHECK(sr_surface_render(s, l, 0, none) && !sr_surface_render(s, l, 1, none));
    sr_layer_set_number(l, SR_OPACITY, 1);
    CHECK(!sr_surface_render(s, l, 1, none));
    sr_layer_set_number(l, SR_OPACITY, 0.5);
    CHECK(sr_surface_render(s, l, 1, none));
    a = number(SR_OPACITY, 0, 1, 1);
    sr_layer_add_animation(l, a, "x", 1);
    sr_release(a);
    CHECK(sr_surface_render(s, l, 1.1, none) && sr_surface_render(s, l, 1.2, none) && !sr_surface_render(s, l, 1.2, none));
    sr_release(s);
    sr_release(l);
}

// From the second time on, an image that keeps its size is drawn from a scaled copy. That must not show.
static void repeated_images() {
    const int n = 300;
    std::vector<uint8_t> photo((size_t)n * n * 4);
    for (int y = 0; y < n; y++) for (int x = 0; x < n; x++) {
        uint8_t *p = &photo[(size_t)(y * n + x) * 4];
        p[0] = (uint8_t)(x * 255 / n), p[1] = (uint8_t)(y * 255 / n), p[2] = (x / 20 + y / 20) % 2 ? 255 : 0, p[3] = 255;
    }
    SrImage *image = sr_image_create_rgba(photo.data(), n, n, n * 4, true, 1);
    const SrRect places[] = {sr_rect(10, 10, 80, 80), sr_rect(10.25, 9.5, 77.3, 61.7), sr_rect(-20, 60, 140, 70)};
    // Straight into a bitmap, inside a group, and in a recording that is enlarged later.
    for (int how = 0; how < 3; how++) for (const SrRect &place : places) for (int round = 0; round < 2; round++) for (double alpha : {1.0, 0.5}) {
        Pixels frames[3];
        for (Pixels &frame : frames) {
            SrContext *bitmap = sr_context_create_bitmap(300, 300, 3), *c = how == 2 ? sr_context_create_recording({100, 100}) : bitmap;
            sr_context_set_fill_color(c, sr_rgba(1, 1, 1, 1));
            sr_context_fill_rect(c, sr_rect(0, 0, 100, 100));
            if (round) {
                SrPath *clip = sr_path_create();
                sr_path_add_rounded_rect(clip, sr_rect(15, 15, 70, 70), 12, 12);
                sr_context_clip_path(c, clip, false);
                sr_release(clip);
            }
            sr_context_set_alpha(c, alpha);
            if (how == 1) sr_context_begin_layer(c);
            sr_context_draw_image(c, image, place);
            if (how == 1) sr_context_end_layer(c);
            if (how == 2) {
                SrPicture *picture = sr_context_finish_recording(c);
                sr_context_draw_picture(bitmap, picture);
                sr_release(picture); sr_release(c);
            }
            SrImage *shot = sr_context_copy_image(bitmap);
            frame = read(shot);
            sr_release(shot); sr_release(bitmap);
        }
        for (int k = 1; k < 3; k++) {
            int most = 0;
            CHECK(frames[k].v.size() == frames[0].v.size());
            for (size_t i = 0; i < frames[0].v.size(); i++) most = std::max(most, std::abs(frames[0].v[i] - frames[k].v[i]));
            CHECK(most <= 2);
        }
    }
    sr_release(image);
}

// Another font's letters keep their own width: Inter's spacing is not added.
// An app's own font, which can also come after texts were laid out in its name
static void own_fonts() {
    std::ifstream file(FONTS "/TapsimRounded-Black.ttf", std::ios::binary);
    std::string data{std::istreambuf_iterator<char>(file), {}};
    CHECK(!data.empty());
    const std::string old("\0T\0a\0p\0s\0i\0m", 12), name("\0T\0e\0s\0t\0e\0r", 12);
    for (size_t at = 0; (at = data.find(old, at)) != std::string::npos; at += name.size()) data.replace(at, name.size(), name);
    auto width = [] {
        SrFont *f = sr_font_create("Tester Rounded", 40, 900, false);
        SrTextAttributes a = sr_text_attributes_default();
        a.font = f;
        SrText *t = sr_text_create();
        sr_text_append(t, "Willow", 6, &a);
        SrTextLayout *l = sr_text_layout_create(t, nullptr);
        const double w = sr_text_layout_size(l).width;
        sr_release(l); sr_release(t); sr_release(f);
        return w;
    };
    CHECK(!sr_font_family_exists("Tester Rounded"));
    const double before = width();
    CHECK(sr_fonts_register_data(data.data(), data.size()) == 1);
    CHECK(sr_font_family_exists("Tester Rounded") && std::fabs(width() - before) > 1);
    CHECK(sr_fonts_register_data("no font", 7) == 0);
}

static void other_scripts() {
    if (!sr_font_family_exists("noto sans cjk jp")) return;
    auto width = [](const char *t, double size) {
        SrText *x = sr_text_create();
        SrTextAttributes a = sr_text_attributes_default();
        a.font = sr_font_create("system", size, 400, false);
        sr_text_append(x, t, strlen(t), &a);
        SrParagraphStyle p = sr_paragraph_style_default();
        SrTextLayout *l = sr_text_layout_create(x, &p);
        double w = sr_text_layout_size(l).width;
        sr_release(l); sr_release(x); sr_release((void *)a.font);
        return w;
    };
    for (double size : {13., 17., 28.}) {
        NEAR(width("日本語", size), 3 * size, size < 20 ? 0.5 : 4.5);
        NEAR(width("A日本語", size), width("A", size) + width("日本語", size), 0.5);
    }
    // San Francisco's double t has a gap, which Inter's lacks.
    CHECK(width("tt", 34) > 2 * width("t", 34));
    // Marks stay with the letters they sit on, which stay joined.
    if (sr_font_family_exists("noto sans arabic")) NEAR(width("بِسْمِ", 22), width("بسم", 22), 0.01);
    // A text sign asked for as text is not an emoji, and is without being asked.
    CHECK(std::fabs(width("✈\uFE0E", 28) - width("✈\uFE0F", 28)) > 1);
    NEAR(width("🌶", 28), 32, 0.1);
    // Chinese characters take the shapes of the app's language.
    auto ink = [&] {
        SrText *x = sr_text_create();
        SrTextAttributes at = sr_text_attributes_default();
        sr_text_append(x, "直", strlen("直"), &at);
        SrTextLayout *l = sr_text_layout_create(x, nullptr);
        SrContext *c = sr_context_create_bitmap(80, 80, 3);
        sr_context_draw_text(c, l, {0, 0});
        SrImage *i = sr_context_copy_image(c);
        Pixels p = read(i);
        sr_release(i); sr_release(c); sr_release(l); sr_release(x);
        return p.v;
    };
    auto simplified = ink();
    sr_fonts_set_language("ja-JP");
    CHECK(ink() != simplified);
    sr_fonts_set_language("en");
    CHECK(ink() == simplified);
    // Breaking between any two characters.
    SrText *x = sr_text_create();
    SrTextAttributes at = sr_text_attributes_default();
    sr_text_append(x, "The quick brown fox jumps", 25, &at);
    SrParagraphStyle p = sr_paragraph_style_default();
    p.max_width = 60; p.line_break = SR_BREAK_CHAR_WRAP;
    SrTextLayout *l = sr_text_layout_create(x, &p);
    SrTextLine a, b;
    CHECK(sr_text_layout_line_count(l) >= 3 && sr_text_layout_line(l, 0, &a) && sr_text_layout_line(l, 1, &b));
    CHECK(a.range.length < 9 && b.range.location == a.range.length && a.rect.size.width <= 60.01);
    CHECK(sr_text_layout_size(l).width <= 60.01);
    sr_release(l);
    p.max_lines = 2;
    l = sr_text_layout_create(x, &p);
    CHECK(sr_text_layout_line_count(l) == 2 && sr_text_layout_is_truncated(l));
    sr_release(l); sr_release(x);
}

// Half-covering black in the menus' shadow mode, against the values in test-apps/shadow-probe carried on to that strength.
static void menu_shadow() {
    struct { SrColor from; int to[3]; } cases[] = {
        {{1, 1, 1, 1}, {236, 236, 236}}, {{128 / 255., 128 / 255., 128 / 255., 1}, {102, 103, 101}}, {{0, 0, 0, 1}, {0, 0, 0}},
        {{1, 0, 0, 1}, {204, 0, 0}}, {{0, 0, 1, 1}, {14, 17, 224}}, {{48 / 255., 176 / 255., 199 / 255., 1}, {34, 149, 168}},
    };
    for (auto &c : cases) {
        SrLayer *root = box(sr_rect(0, 0, 40, 40), c.from), *shade = box(sr_rect(10, 0, 30, 40), {0, 0, 0, 19 / 255.}, root);
        double mode = SR_BLEND_MENU_SHADOW;
        sr_layer_set(shade, SR_BLEND_MODE, &mode, 1);
        Pixels p = render(root, 40, 40, 1);
        CHECK(is(p.at(20, 20), c.to[0], c.to[1], c.to[2]));
        CHECK(is(p.at(5, 20), (int)std::lround(c.from.r * 255), (int)std::lround(c.from.g * 255), (int)std::lround(c.from.b * 255)));
        sr_release(root);
    }
}
// Placing a layout's glyphs one by one gives the same picture as drawing the layout.
static void glyph_runs() {
    SrFont *font = sr_font_create("system", 17, 400, false);
    struct Case { const char *text; double width; SrTextAlign align; } cases[] = {
        {"Hello, World 2048 fi better", 0, SR_ALIGN_LEFT}, {"Wrapping over a few lines, centred in the box", 120, SR_ALIGN_CENTER},
        {"Mixed \u0645\u0631\u062d\u0628\u0627 \u0628\u0643\u0645 text", 0, SR_ALIGN_LEFT}, {"Tab\there \U0001F600 and \u65e5\u672c\u8a9e", 0, SR_ALIGN_LEFT},
        {"\u0bae\u0bc7\u0bae\u0bcd e\u0301 \U0001F468\u200D\U0001F469\u200D\U0001F467 x", 0, SR_ALIGN_LEFT}, {"soft\u00ADware hyphen\u00ADated text here", 90, SR_ALIGN_LEFT},
    };
    for (auto &c : cases) {
        SrText *t = sr_text_create();
        SrTextAttributes a = sr_text_attributes_default();
        a.font = font;
        sr_text_append(t, c.text, strlen(c.text), &a);
        sr_text_append_attachment(t, sr_rect(0, -10, 0, 0), nullptr);
        SrParagraphStyle p = sr_paragraph_style_default();
        p.max_width = c.width; p.align = c.align;
        SrTextLayout *l = sr_text_layout_create(t, &p);
        Pixels shot[2];
        for (int k = 0; k < 2; k++) {
            SrContext *g = sr_context_create_bitmap(780, 300, 3);
            sr_context_set_fill_color(g, a.color);
            if (!k) sr_context_draw_text(g, l, sr_point(10, 5));
            else {
                struct U { SrContext *g; SrTextLayout *l; int64_t seen; double x; int line; } u{g, l, 0, 0, -1};
                sr_text_layout_visit_glyphs(l, [](void *v, const SrGlyphRun *r) {
                    U &u = *(U *)v;
                    SrTextLine line;
                    CHECK(sr_text_layout_line(u.l, r->line, &line));
                    if (r->line != u.line) { u.line = r->line; u.x = r->positions[0].x; }
                    std::vector<SrPoint> at(r->positions, r->positions + r->count);
                    for (int i = 0; i < r->count; i++) {
                        NEAR(at[i].x, u.x, 0.01);
                        u.x += r->advances[i];
                        CHECK(r->indices[i] >= line.range.location && r->indices[i] < line.range.location + line.range.length);
                        if (i) CHECK(r->right_to_left ? r->indices[i] <= r->indices[i - 1] : r->indices[i] >= r->indices[i - 1]);
                        at[i].x += 10; at[i].y += 5 + line.baseline;
                    }
                    if (r->glyphs[0] != SR_NO_GLYPH) sr_context_draw_glyphs(u.g, r->font, r->glyphs, at.data(), r->count);
                    u.seen += r->count;
                }, &u);
                CHECK(u.seen > 5);
            }
            SrImage *i = sr_context_copy_image(g);
            shot[k] = read(i);
            sr_release(i); sr_release(g);
        }
        int off = 0, ink = 0;
        for (size_t i = 3; i < shot[0].v.size(); i += 4) { off += std::abs(shot[0].v[i] - shot[1].v[i]) > 40; ink += shot[0].v[i] > 128; }
        CHECK(ink > 500); CHECK(off < ink / 200);
        if (off >= ink / 200) std::printf("  %d of %d differ in \"%s\"\n", off, ink, c.text);
        sr_release(l); sr_release(t);
    }
    sr_release(font);
    const uint16_t s[] = {'a', ' ', 'b', 'c', '\n', 'd', 'e', 0x301};
    uint8_t f[8];
    sr_text_break_flags(s, 8, f);
    const uint8_t want[] = {4, 4, 5, 4, 4, 7, 4, 0};
    CHECK(!memcmp(f, want, 8));
}
static void hyphenation() {
    auto lay = [](const char *s, double width, double factor, SrTextAlign align = SR_ALIGN_LEFT, int lines = 0, double weight = 400) {
        SrText *x = sr_text_create();
        SrTextAttributes a = sr_text_attributes_default();
        a.font = sr_font_create("system", 17, weight, false);
        sr_text_append(x, s, strlen(s), &a);
        if (factor > 0) sr_text_set_hyphenation(x, {0, sr_text_length(x)}, factor);
        SrParagraphStyle p = sr_paragraph_style_default();
        p.max_width = width; p.align = align; p.max_lines = lines;
        if (lines) p.line_break = SR_BREAK_TRUNCATE_TAIL;
        SrTextLayout *l = sr_text_layout_create(x, &p);
        sr_release(x); sr_release((void *)a.font);
        return l;
    };
    auto lengths = [](SrTextLayout *l) {
        std::vector<int64_t> v;
        SrTextLine n;
        int64_t at = 0;
        for (int i = 0; sr_text_layout_line(l, i, &n); i++) { CHECK(n.range.location == at); at += n.range.length; v.push_back(n.range.length); }
        return v;
    };
    // Soft hyphens need no patterns. One that isn't at the end of a line doesn't show.
    SrTextLayout *l = lay("inter\u00ADnationalization", 130, 0), *plain = lay("internationalization", 0, 0), *soft = lay("inter\u00ADnationalization", 0, 0);
    CHECK(lengths(l) == (std::vector<int64_t>{6, 15}));
    NEAR(sr_text_layout_size(soft).width, sr_text_layout_size(plain).width, 0.6);
    SrTextLayout *shown = lay("inter-", 0, 0);
    SrTextLine a;
    sr_text_layout_line(l, 0, &a);
    NEAR(a.rect.size.width, sr_text_layout_size(shown).width, 0.6);
    for (auto x : {l, plain, soft, shown}) sr_release(x);
    // Every line of justified text reaches both edges but the last, also when each is laid out by itself.
    l = lay("Several short words that fill a few li\u00ADnes of text here", 120, 0, SR_ALIGN_JUSTIFIED);
    const int n = sr_text_layout_line_count(l);
    CHECK(n > 2);
    for (int i = 0; i + 1 < n; i++) { sr_text_layout_line(l, i, &a); NEAR(a.rect.size.width, 120, 0.1); }
    sr_text_layout_line(l, n - 1, &a);
    CHECK(a.rect.size.width < 119);
    sr_release(l);

    if (!std::ifstream("/usr/share/hyphen/hyph_en_US.dic")) { std::printf("no hyphenation patterns; some checks skipped\n"); return; }
    const char *text = "Extraordinarily complicated internationalization";
    l = lay(text, 150, 1);
    CHECK(lengths(l) == (std::vector<int64_t>{16, 17, 15}));  // as on iOS 18: inter-nationalization
    CHECK(sr_text_layout_size(l).width <= 150.01);
    sr_release(l);
    l = lay(text, 150, 0);
    CHECK(lengths(l)[1] == 12);
    sr_release(l);
    l = lay(text, 150, 0.3);  // the lines are fuller than that already
    CHECK(lengths(l)[1] == 12);
    sr_release(l);
    l = lay(text, 150, 1, SR_ALIGN_LEFT, 2);
    CHECK(sr_text_layout_line_count(l) == 2 && sr_text_layout_is_truncated(l));
    sr_release(l);
    l = lay("internationalization", 60, 1);  // wider than the line, so divided anyway
    for (int i = 0; sr_text_layout_line(l, i, &a); i++) CHECK(a.rect.size.width <= 60.01);
    sr_release(l);
}

static void wheels() {
    SrWheelRow r;
    CHECK(sr_wheel_row(0, 32, 216, 50, 1, &r));
    NEAR(r.center.x, 0, 1e-9); NEAR(r.center.y, 0, 1e-9); NEAR(r.opacity, 1, 1e-9);
    for (int i = 0; i < 16; i++) NEAR(r.transform.m[i], i % 5 == 0, 1e-9);
    // Rows as measured on iOS 18.0, in points from the middle.
    const double y[] = {31.4, 58.3, 77.5, 86.3}, fade[] = {0.97, 0.89, 0.49, 0.25};
    double before = 0;
    for (int k = 1; k <= 4; k++) {
        CHECK(sr_wheel_row(k, 32, 216, -60, 0.9, &r));
        NEAR(r.center.y, y[k - 1], 0.7); NEAR(r.opacity, fade[k - 1], 0.03);
        CHECK(r.center.x > before); before = r.center.x;  // toward the middle
        NEAR(sr_wheel_rows_at(r.center.y, 32, 216), k, 1e-6);
        CHECK(sr_wheel_row(-k, 32, 216, -60, 0.9, &r));
        NEAR(r.center.y, -y[k - 1], 0.7);
        NEAR(sr_wheel_rows_at(r.center.y, 32, 216), -k, 1e-6);
    }
    CHECK(!sr_wheel_row(5, 32, 216, 0, 1, &r) && !sr_wheel_row(-40, 32, 216, 0, 1, &r));
    // Drawn, a row is narrower at the edge that is further back.
    SrLayer *root = box(sr_rect(0, 0, 100, 216), none), *row = box(sr_rect(10, 92, 80, 32), red, root);
    CHECK(sr_wheel_row(2, 32, 216, 0, 1, &r));
    sr_layer_set_transform(row, SR_TRANSFORM, r.transform);
    Pixels p = render(root, 100, 216, 3);
    std::vector<int> widths;
    for (int j = 0; j < p.h; j++) { int n = 0; for (int i = 0; i < p.w; i++) n += p.at(i, j)[1] < 128; if (n) widths.push_back(n); }
    CHECK(widths.size() > 65 && widths.size() < 78 && widths.front() > widths.back());
    sr_release(root);
}

// Groups are recorded, then drawn into a layer as large as their contents.
static void groups() {
    SrColor blue = {0, 0, 1, 1}, red = {1, 0, 0, 1};
    auto draw = [&](bool recorded, auto body) {
        SrContext *c = sr_context_create_bitmap(80, 80, 2);
        if (recorded) {
            SrContext *r = sr_context_create_recording({40, 40});
            body(r);
            SrPicture *p = sr_context_finish_recording(r);
            sr_context_draw_picture(c, p);
            sr_release(p); sr_release(r);
        } else body(c);
        SrImage *i = sr_context_copy_image(c);
        Pixels p = read(i);
        sr_release(i); sr_release(c);
        return p;
    };
    for (bool recorded : {false, true}) {
        // The square is outside the clip. Its hard shadow is not.
        Pixels p = draw(recorded, [&](SrContext *c) {
            sr_context_clip_rect(c, sr_rect(0, 0, 20, 40));
            sr_context_set_shadow(c, {-20, 0}, 0, red);
            sr_context_begin_layer(c);
            sr_context_set_fill_color(c, blue);
            sr_context_fill_rect(c, sr_rect(25, 5, 10, 10));
            sr_context_end_layer(c);
        });
        CHECK(is(p.at(20, 20), 255, 0, 0)); CHECK(is(p.at(60, 20), 0, 0, 0, 0)); CHECK(is(p.at(20, 40), 0, 0, 0, 0));
        // Copying a clear colour takes the shape away and leaves its shadow, though the shadow is still set.
        p = draw(recorded, [&](SrContext *c) {
            sr_context_set_shadow(c, {20, 0}, 0, red);
            sr_context_set_fill_color(c, blue);
            sr_context_fill_rect(c, sr_rect(5, 5, 10, 10));
            sr_context_set_blend_mode(c, SR_BLEND_COPY);
            sr_context_set_fill_color(c, none);
            sr_context_fill_rect(c, sr_rect(5, 5, 10, 10));
        });
        CHECK(is(p.at(20, 20), 0, 0, 0, 0)); CHECK(is(p.at(60, 20), 255, 0, 0));
        // Groups in groups, moved, with a mask in the inner one, then drawing after them.
        p = draw(recorded, [&](SrContext *c) {
            sr_context_translate(c, 10, 10);
            sr_context_set_alpha(c, 0.5);
            sr_context_begin_layer(c);
            NEAR(sr_context_get_ctm(c).tx, 10, 1e-6);
            sr_context_scale(c, 2, 2);
            sr_context_begin_layer(c);
            sr_context_set_fill_color(c, blue);
            sr_context_fill_rect(c, sr_rect(0, 0, 10, 10));
            sr_context_save(c);
            sr_context_set_blend_mode(c, SR_BLEND_DESTINATION_IN);
            sr_context_begin_layer(c);
            sr_context_fill_rect(c, sr_rect(0, 0, 5, 10));
            sr_context_end_layer(c);
            sr_context_restore(c);
            sr_context_end_layer(c);
            sr_context_end_layer(c);
            sr_context_set_alpha(c, 1);
            NEAR(sr_context_get_ctm(c).a, 1, 1e-6);
            sr_context_fill_rect(c, sr_rect(0, 25, 5, 5));
        });
        CHECK(is(p.at(30, 30), 0, 0, 128, 128, 2)); CHECK(is(p.at(50, 30), 0, 0, 0, 0)); CHECK(is(p.at(24, 74), 0, 0, 0));
        // An empty group with a mask still clears what it covers.
        p = draw(recorded, [&](SrContext *c) {
            sr_context_set_fill_color(c, blue);
            sr_context_fill_rect(c, sr_rect(0, 0, 40, 40));
            sr_context_set_blend_mode(c, SR_BLEND_DESTINATION_IN);
            sr_context_begin_layer(c);
            sr_context_end_layer(c);
        });
        CHECK(is(p.at(30, 30), 0, 0, 0, 0));
    }
    // Glass in a group sees what the group has drawn before it, and nothing after.
    SrGlassStyle style = {};
    style.kind = SR_GLASS_REGULAR;
    SrGlassShape shape = {sr_rect(5, 5, 30, 30), 15};
    auto glass = [&](SrColor under, bool shadow, bool layer) {
        return draw(false, [&](SrContext *c) {
            if (shadow) sr_context_set_shadow(c, {0, 0}, 4, red);
            sr_context_begin_layer(c);
            sr_context_set_fill_color(c, under);
            sr_context_fill_rect(c, sr_rect(0, 0, 40, 40));
            if (layer) {
                SrLayer *l = sr_layer_create(SR_LAYER_PLAIN);
                double frame[2] = {30, 30}, at[2] = {20, 20}, kind = SR_GLASS_REGULAR, radius = 15;
                double bounds[4] = {0, 0, frame[0], frame[1]};
                sr_layer_set(l, SR_BOUNDS, bounds, 4); sr_layer_set(l, SR_POSITION, at, 2);
                sr_layer_set(l, SR_GLASS, &kind, 1); sr_layer_set(l, SR_CORNER_RADIUS, &radius, 1);
                sr_layer_render(l, c, 0);
                sr_release(l);
            } else {
                SrGlassCache *k = sr_glass_cache_create();
                sr_context_fill_glass(c, &shape, 1, &style, 1, k);
                sr_release(k);  // before the group ends
            }
            sr_context_set_fill_color(c, red);
            sr_context_fill_rect(c, sr_rect(0, 0, 2, 2));
            sr_context_end_layer(c);
        });
    };
    for (bool layer : {false, true}) for (bool shadow : {false, true}) {
        Pixels b = glass(blue, shadow, layer), g = glass({0, 1, 0, 1}, shadow, layer);
        CHECK(b.at(40, 40)[2] > g.at(40, 40)[2] + 10); CHECK(g.at(40, 40)[1] > b.at(40, 40)[1] + 10);
        CHECK(is(b.at(1, 1), 255, 0, 0));
    }
}

static std::string gif(const std::vector<SrImage *> &frames, const std::vector<double> &seconds, int loops) {
    std::string out;
    CHECK(sr_gif_encode(frames.data(), seconds.data(), (int)frames.size(), loops, [](void *u, const void *d, size_t n) { ((std::string *)u)->assign((const char *)d, n); }, &out));
    return out;
}
static void image_files() {
    // Three 4 x 2 frames: red, green with a hole on the left, blue.
    std::vector<SrImage *> in;
    for (int k = 0; k < 3; k++) {
        uint8_t px[32] = {};
        for (int i = 0; i < 8; i++) if (k != 1 || i % 4 > 1) px[i * 4 + k] = px[i * 4 + 3] = 255;
        in.push_back(sr_image_create_rgba(px, 4, 2, 16, true, 1));
    }
    std::string file = gif(in, {0.1, 0.25, 0.02}, 0);
    SrImageFile *f = sr_image_file_open(file.data(), file.size());
    CHECK(sr_image_file_format(f) == SR_IMAGE_GIF && sr_image_file_is_complete(f) && sr_image_file_frame_count(f) == 3);
    CHECK(sr_image_file_width(f) == 4 && sr_image_file_height(f) == 2 && sr_image_file_loop_count(f) == 0 && sr_image_file_has_alpha(f));
    NEAR(sr_image_file_frame_duration(f, 1), 0.25, 1e-9); NEAR(sr_image_file_frame_duration(f, 3), 0, 0);
    for (int k : {2, 1, 0, 1, 2}) {  // in any order
        SrImage *i = sr_image_file_copy_frame(f, k, 0);
        Pixels p = read(i);
        CHECK(is(p.at(3, 1), k == 0 ? 255 : 0, k == 1 ? 255 : 0, k == 2 ? 255 : 0, 255, 0));
        CHECK(p.at(0, 0)[3] == (k == 1 ? 0 : 255));
        sr_release(i);
    }
    CHECK(!sr_image_file_copy_frame(f, 3, 0) && !sr_image_file_copy_frame(f, -1, 0));
    SrImage *small = sr_image_file_copy_frame(f, 0, 2);
    CHECK(sr_image_pixel_width(small) == 2 && sr_image_pixel_height(small) == 1);
    sr_release(small); sr_release(f);
    // Half a file still has its first frames.
    f = sr_image_file_open(file.data(), file.size() * 2 / 3);
    CHECK(f && !sr_image_file_is_complete(f) && sr_image_file_frame_count(f) >= 1 && sr_image_file_frame_count(f) < 3);
    sr_release(f);
    CHECK(!sr_image_file_open(file.data(), 8) && !sr_image_file_open("nonsense", 8) && !sr_image_file_open(nullptr, 0));
    for (SrImage *i : in) sr_release(i);

    // A long frame with many colours, so that codes reach 12 bits and start over.
    std::vector<uint8_t> px(200 * 100 * 4, 255);
    uint32_t r = 1;
    for (size_t i = 0; i < px.size(); i += 4) r = r * 1103515245 + 12345, px[i] = (r >> 16) % 6 * 51, px[i + 1] = (r >> 20) % 6 * 51, px[i + 2] = (r >> 24) % 6 * 51;
    SrImage *noise = sr_image_create_rgba(px.data(), 200, 100, 800, true, 1);
    file = gif({noise}, {0}, -1);
    f = sr_image_file_open(file.data(), file.size());
    SrImage *back = sr_image_file_copy_frame(f, 0, 0);
    CHECK(read(back).v == px && sr_image_file_loop_count(f) == -1 && !sr_image_file_has_alpha(f));
    sr_release(back); sr_release(f);

    std::string jpeg;
    sr_image_encode(noise, 0.9, [](void *u, const void *d, size_t n) { ((std::string *)u)->assign((const char *)d, n); }, &jpeg);
    f = sr_image_file_open(jpeg.data(), jpeg.size());
    CHECK(sr_image_file_format(f) == SR_IMAGE_JPEG && sr_image_file_is_complete(f) && sr_image_file_frame_count(f) == 1 && !sr_image_file_has_alpha(f));
    small = sr_image_file_copy_frame(f, 0, 37);
    CHECK(sr_image_pixel_width(small) == 37 && sr_image_pixel_height(small) == 19);
    sr_release(small); sr_release(f); sr_release(noise);

    // Stored lying on its side (6): the first pixel of the file belongs at the top right.
    const uint8_t side[] = {255, 0, 0, 255, 0, 255, 0, 255};
    SrImage *lying = sr_image_create_rgba(side, 2, 1, 8, true, 1), *up = sr_image_copy_upright(lying, 6);
    Pixels p = read(up);
    CHECK(p.w == 1 && p.h == 2 && is(p.at(0, 0), 255, 0, 0) && is(p.at(0, 1), 0, 255, 0));
    CHECK(!sr_image_copy_upright(lying, 9));
    sr_release(lying); sr_release(up);
}

static void more_image_files() {
    const auto keep = [](void *u, const void *d, size_t n) { ((std::string *)u)->assign((const char *)d, n); };
    // Two pictures with many colours, one see-through in places
    const int w = 37, h = 21;
    std::vector<SrImage *> in;
    std::vector<uint8_t> px[2];
    for (int k = 0; k < 2; k++) {
        px[k].resize(w * h * 4, 255);
        for (int i = 0; i < w * h; i++) {
            px[k][i * 4] = uint8_t(i * 3), px[k][i * 4 + 1] = uint8_t(i / 7 + k * 90), px[k][i * 4 + 2] = uint8_t(k * 200);
            if (!k && i % 5 == 0) memset(&px[k][i * 4], 0, 4);
        }
        in.push_back(sr_image_create_rgba(px[k].data(), w, h, w * 4, true, 1));
    }
    std::string file;
    const double seconds[] = {0.1, 0.25};
    CHECK(sr_apng_encode(in.data(), seconds, 2, 3, keep, &file));
    SrImageFile *f = sr_image_file_open(file.data(), file.size());
    CHECK(sr_image_file_format(f) == SR_IMAGE_PNG && sr_image_file_frame_count(f) == 2 && sr_image_file_loop_count(f) == 3 && sr_image_file_is_complete(f) && sr_image_file_has_alpha(f));
    NEAR(sr_image_file_frame_duration(f, 1), 0.25, 1e-9);
    for (int k : {1, 0, 1}) { SrImage *i = sr_image_file_copy_frame(f, k, 0); CHECK(read(i).v == px[k]); sr_release(i); }
    sr_release(f);
    f = sr_image_file_open(file.data(), file.size() - 40);
    CHECK(f && !sr_image_file_is_complete(f) && sr_image_file_frame_count(f) >= 1);
    sr_release(f);
    SrImage *still = sr_image_create_encoded(file.data(), file.size(), 2);  // others see the first picture
    CHECK(read(still).v == px[0] && sr_image_scale(still) == 2);
    sr_release(still);

    CHECK(sr_tiff_encode(in.data(), 2, 6, keep, &file) && sr_image_encoded_orientation(file.data(), file.size()) == 6);
    f = sr_image_file_open(file.data(), file.size());
    CHECK(sr_image_file_format(f) == SR_IMAGE_TIFF && sr_image_file_frame_count(f) == 2 && sr_image_file_loop_count(f) == -1);
    for (int k : {0, 1}) { SrImage *i = sr_image_file_copy_frame(f, k, 0); CHECK(read(i).v == px[k]); sr_release(i); }
    sr_release(f);

    // Small TIFFs by hand: 4 x 2 pixels in grey, packed as `kind` says, the most significant byte first.
    const auto tiff = [](int kind, std::string data) {
        std::string s("MM\0*\0\0\0\x08", 8);
        const auto put = [&](uint32_t v, int n) { while (n--) s += (char)(v >> n * 8); };
        const std::vector<std::array<uint32_t, 2>> tags = {{256, 4}, {257, 2}, {258, 8}, {259, (uint32_t)kind}, {262, 1}, {273, 8 + 2 + 9 * 12 + 4}, {277, 1}, {278, 2}, {279, (uint32_t)data.size()}};
        put((uint32_t)tags.size(), 2);
        for (auto &t : tags) put(t[0], 2), put(4, 2), put(1, 4), put(t[1], 4);
        put(0, 4);
        return s + data;
    };
    // LZW in codes of nine bits: start, 10, 20, the pair of them (258), 30, the pair again, end
    std::string lzw; uint32_t hold = 0; int bits = 0;
    for (uint32_t c : {256, 10, 20, 258, 30, 258, 10, 257, 0}) for (hold = hold << 9 | c, bits += 9; bits >= 8; bits -= 8) lzw += (char)(hold >> (bits - 8));
    for (const std::string &s : {tiff(1, "\n\x14\n\x14\x1e\n\x14\n"), tiff(32773, "\x07\n\x14\n\x14\x1e\n\x14\n"), tiff(5, lzw)}) {
        SrImage *i = sr_image_create_encoded(s.data(), s.size(), 1);
        CHECK(i && sr_image_pixel_width(i) == 4);
        if (!i) continue;
        const Pixels p = read(i);
        CHECK(is(p.at(0, 0), 10, 10, 10, 255, 0) && is(p.at(3, 0), 20, 20, 20, 255, 0) && is(p.at(0, 1), 30, 30, 30, 255, 0) && is(p.at(2, 1), 20, 20, 20, 255, 0) && is(p.at(3, 1), 10, 10, 10, 255, 0));
        sr_release(i);
    }
    // A bitmap with runs: two rows, the lower one first
    const uint8_t bmp[] = {'B','M', 78,0,0,0, 0,0,0,0, 62,0,0,0, 40,0,0,0, 4,0,0,0, 2,0,0,0, 1,0, 8,0, 1,0,0,0, 16,0,0,0, 0,0,0,0, 0,0,0,0, 2,0,0,0, 0,0,0,0,
                           0,0,255,0, 0,255,0,0, 4,0, 0,0, 1,1, 0,3, 0,1,0,0, 0,0, 0,1, 0,0};
    SrImage *i = sr_image_create_encoded(bmp, sizeof bmp, 1);
    const Pixels p = read(i);
    CHECK(is(p.at(0, 1), 255, 0, 0) && is(p.at(3, 1), 255, 0, 0) && is(p.at(0, 0), 0, 255, 0) && is(p.at(1, 0), 255, 0, 0) && is(p.at(2, 0), 0, 255, 0));
    sr_release(i);

    // Targa, which has no mark at its start: 2 x 2 pixels from below, then from above in packets with alpha, then from a table
    const auto tga = [](std::vector<uint8_t> head, std::vector<uint8_t> body) { head.insert(head.end(), body.begin(), body.end()); return head; };
    const auto below = tga({0,0,2, 0,0,0,0,0, 0,0,0,0, 2,0,2,0, 24,0}, {0,0,255, 0,255,0, 255,0,0, 9,9,9});
    const auto packed = tga({1,0,10, 0,0,0,0,0, 0,0,0,0, 2,0,2,0, 32,40, 77}, {130, 0,0,255,255, 0, 0,255,0,0});
    const auto listed = tga({0,1,1, 0,0,2,0,24, 0,0,0,0, 2,0,2,0, 8,32}, {0,0,255, 255,0,0, 0,1,1,0});
    for (int k = 0; k < 3; k++) {
        const auto &bytes = k == 0 ? below : k == 1 ? packed : listed;
        SrImageFile *file = sr_image_file_open(bytes.data(), bytes.size());
        CHECK(file && sr_image_file_format(file) == SR_IMAGE_TGA && sr_image_file_has_alpha(file) == (k == 1));
        SrImage *image = sr_image_create_encoded(bytes.data(), bytes.size(), 1);
        CHECK(image);
        if (image) {
            const Pixels q = read(image);
            if (k == 0) CHECK(is(q.at(0, 1), 255, 0, 0) && is(q.at(1, 1), 0, 255, 0) && is(q.at(0, 0), 0, 0, 255) && is(q.at(1, 0), 9, 9, 9));
            if (k == 1) CHECK(is(q.at(0, 0), 255, 0, 0) && is(q.at(0, 1), 255, 0, 0) && is(q.at(1, 1), 0, 0, 0, 0, 0));
            if (k == 2) CHECK(is(q.at(0, 0), 255, 0, 0) && is(q.at(1, 0), 0, 0, 255) && is(q.at(0, 1), 0, 0, 255) && is(q.at(1, 1), 255, 0, 0));
        }
        sr_release(image), sr_release(file);
        for (size_t n = 0; n < bytes.size(); n++) sr_release(sr_image_create_encoded(bytes.data(), n, 1));  // cut off anywhere: no crash
    }

    // Photoshop: 2 x 1 pixels, red and half clear blue on white, as they are, then packed
    for (const bool packs : {false, true}) {
        std::vector<uint8_t> bytes = {'8','B','P','S', 0,1, 0,0,0,0,0,0, 0,4, 0,0,0,1, 0,0,0,2, 0,8, 0,3, 0,0,0,0, 0,0,0,0, 0,0,0,6, 0,0,0,2, 255,255, 0,(uint8_t)packs};
        const std::vector<uint8_t> rows[] = {{255, 127}, {0, 127}, {0, 255}, {255, 128}};
        if (packs) for (int c = 0; c < 4; c++) bytes.push_back(0), bytes.push_back(3);
        for (const auto &r : rows) { if (packs) bytes.push_back(1); bytes.insert(bytes.end(), r.begin(), r.end()); }
        SrImageFile *file = sr_image_file_open(bytes.data(), bytes.size());
        CHECK(file && sr_image_file_format(file) == SR_IMAGE_PSD && sr_image_file_has_alpha(file));
        SrImage *image = sr_image_create_encoded(bytes.data(), bytes.size(), 1);
        CHECK(image);
        if (image) { const Pixels q = read(image); CHECK(is(q.at(0, 0), 255, 0, 0) && is(q.at(1, 0), 0, 0, 128, 128, 1)); }
        sr_release(image), sr_release(file);
        for (size_t n = 0; n < bytes.size(); n++) sr_release(sr_image_create_encoded(bytes.data(), n, 1));
    }

    // Xcode's own kind of PNG: red, half clear green, blue, clear
    static const uint8_t apple[] = {137,80,78,71,13,10,26,10,0,0,0,4,67,103,66,73,80,0,32,2,43,213,179,127,0,0,0,13,73,72,68,82,0,0,0,2,0,0,0,2,8,6,0,0,0,114,182,13,36,0,0,0,20,73,68,65,84,99,100,96,248,255,159,161,129,177,145,229,63,3,35,3,99,3,67,3,0,55,98,28,126,0,0,0,0,73,69,78,68,174,66,96,130};
    SrImage *own = sr_image_create_encoded(apple, sizeof apple, 1);
    CHECK(own);
    if (own) { const Pixels q = read(own); CHECK(is(q.at(0, 0), 255, 0, 0, 255, 0) && is(q.at(1, 0), 0, 128, 0, 128, 0) && is(q.at(0, 1), 0, 0, 255, 255, 0) && is(q.at(1, 1), 0, 0, 0, 0, 0)); }
    sr_release(own);
    for (size_t n = 0; n < sizeof apple; n++) sr_release(sr_image_create_encoded(apple, n, 1));  // cut off anywhere, like other PNGs: no crash

    // Needs an encoder that not every machine has
    file.clear();
    for (int i = 0; i < w * h; i++) px[1][i * 4] = i % w < w / 2 ? 250 : 20, px[1][i * 4 + 1] = 90;
    sr_release(in[1]), in[1] = sr_image_create_rgba(px[1].data(), w, h, w * 4, true, 1);
    if (sr_heif_encode(in[1], false, 0.9, 6, keep, &file)) {
        f = sr_image_file_open(file.data(), file.size());
        CHECK(sr_image_file_format(f) == SR_IMAGE_HEIC && sr_image_file_orientation(f) == 6 && sr_image_file_width(f) == w && sr_image_file_height(f) == h && !sr_image_file_has_alpha(f));
        SrImage *back = sr_image_file_copy_frame(f, 0, 0);
        const Pixels q = read(back);
        CHECK(is(q.at(5, 10), 250, 90, 200, 255, 8) && is(q.at(30, 10), 20, 90, 200, 255, 8));
        sr_release(back); sr_release(f);
    } else std::printf("no HEIC encoder here\n");
    for (SrImage *k : in) sr_release(k);
}

static void rounded_rect_order() {
    // Core Graphics starts in the middle of the right side and goes down.
    struct Step { SrPathElement e; SrPoint p; };
    for (double r : {20., 50.}) {
        SrPath *p = sr_path_create();
        sr_path_add_rounded_rect(p, {{0, 0}, {200, 100}}, r, r);
        std::vector<Step> steps;
        sr_path_visit(p, [](void *u, SrPathElement e, const SrPoint *q) { ((std::vector<Step> *)u)->push_back({e, e == SR_PATH_CLOSE ? SrPoint{} : q[e == SR_PATH_CUBIC ? 2 : 0]}); }, &steps);
        CHECK(steps.size() == 10 && steps[0].p.x == 200 && steps[0].p.y == 50 && steps[1].e == SR_PATH_LINE && steps[1].p.y == 100 - r);
        CHECK(steps[2].e == SR_PATH_CUBIC && steps[2].p.x == 200 - r && steps[2].p.y == 100 && steps[8].p.y == r && steps[9].e == SR_PATH_CLOSE);
        sr_release(p);
    }
}
static void two_lines_of_a_run() {
    // Underlined in red and struck through in blue, twice.
    SrText *t = sr_text_create();
    SrTextAttributes a = sr_text_attributes_default();
    a.color = {0, 0, 0, 0.004f};
    a.underline = SR_LINE_SINGLE, a.underline_color = {1, 0, 0, 1};
    a.strikethrough = SR_LINE_DOUBLE, a.strikethrough_color = {0, 0, 1, 1};
    sr_text_append(t, "nnnn", 4, &a);
    const SrParagraphStyle style = sr_paragraph_style_default();
    SrTextLayout *l = sr_text_layout_create(t, &style);
    SrContext *c = sr_context_create_bitmap(400, 100, 4);
    sr_context_draw_text(c, l, {0, 0});
    SrImage *i = sr_context_copy_image(c);
    Pixels p = read(i);
    sr_release(i), sr_release(c);
    auto near = [&](int x, int y, int r, int b) { const uint8_t *q = p.at(x, y); return abs(q[0] - r) < 30 && q[1] < 30 && abs(q[2] - b) < 30 && q[3] > 225; };
    int red = 0, blue = 0, x = 60;
    for (int y = 1; y < 100; y++) red += near(x, y, 255, 0), blue += near(x, y, 0, 255) && !near(x, y - 1, 0, 255);
    CHECK(red > 0 && blue == 2);
    sr_release(l), sr_release(t);
}
static void line_patterns() {
    // Black lines under and through letters that can't be seen, at 4 pixels a point. Lengths of dashes and gaps in points.
    struct { int kind; std::vector<double> lengths; } kinds[] = {{SR_LINE_DOTTED, {3, 3}}, {SR_LINE_DASHED, {10, 5}}, {SR_LINE_DASH_DOT, {10, 3, 3, 3}}, {SR_LINE_DASH_DOT_DOT, {10, 3, 3, 3, 3, 3}}};
    for (auto &k : kinds) for (bool under : {true, false}) {
        SrText *t = sr_text_create();
        SrTextAttributes a = sr_text_attributes_default();
        a.color = {1, 1, 1, 0.004f};
        (under ? a.underline : a.strikethrough) = k.kind, (under ? a.underline_color : a.strikethrough_color) = {0, 0, 0, 1};
        SrFont *f = sr_font_create("system", 17, 400, false);
        a.font = f;
        // The digits have a style of their own, but the pattern goes on.
        sr_text_append(t, "nnnn 1234 nnnn nnnn", 19, &a);
        const SrParagraphStyle style = sr_paragraph_style_default();
        SrTextLayout *l = sr_text_layout_create(t, &style);
        SrContext *c = sr_context_create_bitmap(800, 120, 4);
        sr_context_draw_text(c, l, {0, 0});
        SrImage *i = sr_context_copy_image(c);
        Pixels p = read(i);
        sr_release(i), sr_release(c);
        int row = 0, most = 0;
        for (int y = 0; y < 120; y++) { int n = 0; for (int x = 0; x < 600; x++) n += p.at(x, y)[3] > 200; if (n > most) most = n, row = y; }
        std::vector<int> lengths;
        for (int x = 0, last = 0; x < 600; x++) if (x && (p.at(x, row)[3] > 127) != (p.at(x - 1, row)[3] > 127)) lengths.push_back(x - last), last = x;
        CHECK(lengths.size() > 8);
        double unit = 0;
        for (size_t n = 0; n < std::min<size_t>(8, lengths.size()); n++) {
            const double want = k.lengths[n % k.lengths.size()];
            if (!n) unit = lengths[0] / want;
            CHECK(unit > 2.5 && unit < 5.5 && std::abs(lengths[n] - want * unit) <= 1.5 + 0.1 * want);
        }
        if (getenv("SHOW_LINES")) { std::printf("kind %d row %d:", k.kind, row); for (int n : lengths) std::printf(" %d", n); std::printf("\n"); }
        sr_release(l), sr_release(t), sr_release(f);
    }
}
static void heic_files() {
    auto near = [](const Pixels &p, int x, int y, int r, int g, int b, int a) {
        const uint8_t *c = p.at(x, y);
        return std::abs(c[0] - r) < 4 && std::abs(c[1] - g) < 4 && std::abs(c[2] - b) < 4 && std::abs(c[3] - a) < 4;
    };
    SrImageFile *f = sr_image_file_open(kTurnedHeic, sizeof kTurnedHeic);
    if (!f) { std::printf("Skipped HEIC: libheif isn't installed\n"); return; }
    CHECK(sr_image_file_format(f) == SR_IMAGE_HEIC && sr_image_file_is_complete(f) && sr_image_file_frame_count(f) == 1);
    CHECK(sr_image_file_width(f) == 64 && sr_image_file_height(f) == 48 && sr_image_file_orientation(f) == 6 && !sr_image_file_has_alpha(f));
    SrImage *stored = sr_image_file_copy_frame(f, 0, 0), *upright = sr_image_copy_upright(stored, 6), *small = sr_image_file_copy_frame(f, 0, 32);
    Pixels p = read(stored);
    CHECK(near(p, 16, 12, 255, 0, 0, 255) && near(p, 48, 12, 0, 255, 0, 255) && near(p, 16, 36, 0, 0, 255, 255) && near(p, 48, 36, 255, 255, 0, 255));
    p = read(upright);
    CHECK(sr_image_pixel_width(upright) == 48 && near(p, 12, 16, 0, 0, 255, 255) && near(p, 36, 16, 255, 0, 0, 255) && near(p, 36, 48, 0, 255, 0, 255));
    CHECK(sr_image_pixel_width(small) == 32 && sr_image_pixel_height(small) == 24);
    sr_release(stored), sr_release(upright), sr_release(small), sr_release(f);
    SrImage *clear = sr_image_create_encoded(kClearHeic, sizeof kClearHeic, 2);
    CHECK(clear && sr_image_scale(clear) == 2 && sr_image_encoded_orientation(kTurnedHeic, sizeof kTurnedHeic) == 6);
    if (clear) {
        p = read(clear);
        CHECK(near(p, 48, 36, 128, 128, 0, 128) && near(p, 16, 12, 255, 0, 0, 255));
    }
    sr_release(clear);
    // Cut off or damaged files give nothing, and don't crash.
    for (size_t n = 0; n < sizeof kClearHeic; n += 37) {
        std::vector<uint8_t> bad(kClearHeic, kClearHeic + sizeof kClearHeic);
        bad[n] ^= 0xFF;
        sr_release(sr_image_create_encoded(bad.data(), bad.size(), 1));
        sr_release(sr_image_create_encoded(kClearHeic, n, 1));
    }
}
static void shaders() {
    auto draw = [](double scale, auto body) {
        SrContext *c = sr_context_create_bitmap((int)(40 * scale), (int)(20 * scale), scale);
        body(c);
        SrImage *i = sr_context_copy_image(c);
        Pixels p = read(i);
        sr_release(i); sr_release(c);
        return p;
    };
    auto make = [](const char *name, std::vector<SrShaderArgument> a) { return sr_shader_create(EFFECTS, name, a.data(), (int32_t)a.size()); };
    CHECK(!make("helper", {}) && !make("nothing", {}));
    const float one = 1, whole[4] = {0, 0, 20, 10}, by[2] = {5, 0}, two = 2, five = 5, colors[8] = {1, 0, 0, 1, 0, 0, .5f, .5f};
    auto fill = [](SrContext *c, SrRect r) { sr_context_set_fill_color(c, sr_rgba(1, .2, 0, 1)); sr_context_fill_rect(c, r); };

    SrShader *s = make("swapped", {{SR_SHADER_FLOATS, &one, 1}});
    Pixels p = draw(2, [&](SrContext *c) { sr_context_begin_shader_layer(c, s, SR_SHADER_COLOR, {{0, 0}, {40, 20}}, {0, 0}); fill(c, {{10, 5}, {10, 10}}); sr_context_end_layer(c); });
    CHECK(is(p.at(30, 20), 0, 51, 255) && is(p.at(10, 20), 0, 0, 0, 0));
    // What the view draws outside of its frame is changed too, and isn't cut off.
    p = draw(1, [&](SrContext *c) { sr_context_begin_shader_layer(c, s, SR_SHADER_COLOR, {{10, 5}, {10, 10}}, {0, 0}); fill(c, {{5, 2}, {30, 16}}); sr_context_end_layer(c); });
    CHECK(is(p.at(7, 3), 0, 51, 255) && is(p.at(33, 16), 0, 51, 255) && is(p.at(15, 10), 0, 51, 255) && is(p.at(2, 10), 0, 0, 0, 0) && is(p.at(37, 10), 0, 0, 0, 0));
    // A shader of another kind changes nothing.
    p = draw(1, [&](SrContext *c) { sr_context_begin_shader_layer(c, s, SR_SHADER_LAYER, {{0, 0}, {40, 20}}, {0, 0}); fill(c, {{10, 5}, {10, 10}}); sr_context_end_layer(c); });
    CHECK(is(p.at(15, 10), 255, 51, 0));
    sr_release(s);

    // Positions start at the view's corner, wherever it is, also where nothing is drawn. Alpha applies after.
    s = make("places", {{SR_SHADER_FLOATS, whole, 4}});
    p = draw(2, [&](SrContext *c) {
        sr_context_translate(c, 10, 5); sr_context_set_alpha(c, .5);
        sr_context_begin_shader_layer(c, s, SR_SHADER_COLOR, {{0, 0}, {20, 10}}, {0, 0}); sr_context_end_layer(c);
    });
    CHECK(is(p.at(20, 10), 2, 3, 0, 128) && is(p.at(59, 29), 126, 124, 0, 128) && is(p.at(19, 10), 0, 0, 0, 0) && is(p.at(60, 20), 0, 0, 0, 0));
    sr_release(s);

    // Moving what is drawn to the left by 5, beyond the view's edge as far as allowed
    s = make("shifted", {{SR_SHADER_FLOATS, by, 2}});
    for (int reach = 0; reach < 6; reach += 5) {
        p = draw(1, [&](SrContext *c) { sr_context_begin_shader_layer(c, s, SR_SHADER_DISTORTION, {{10, 5}, {10, 10}}, {(double)reach, 0}); fill(c, {{10, 5}, {10, 10}}); sr_context_end_layer(c); });
        CHECK(is(p.at(6, 10), reach ? 255 : 0, reach ? 51 : 0, 0, reach ? 255 : 0) && is(p.at(14, 10), 255, 51, 0) && is(p.at(16, 10), 0, 0, 0, 0));
    }
    sr_release(s);

    s = make("widest", {{SR_SHADER_FLOATS, &two, 1}});
    p = draw(3, [&](SrContext *c) { sr_context_begin_shader_layer(c, s, SR_SHADER_LAYER, {{10, 5}, {10, 10}}, {2, 2}); fill(c, {{10, 5}, {10, 10}}); sr_context_end_layer(c); });
    CHECK(is(p.at(25, 30), 255, 51, 0) && is(p.at(23, 30), 0, 0, 0, 0) && is(p.at(65, 30), 255, 51, 0) && is(p.at(30, 14), 0, 0, 0, 0));
    sr_release(s);

    // Between the pixels of a layer, and beyond its edges
    auto patches = [](SrContext *c) { for (int i = 0; i < 40; i++) { sr_context_set_fill_color(c, sr_rgba(i % 3 / 2.0, i % 5 / 4.0, i % 7 / 6.0, i % 4 ? 1 : .5)); sr_context_fill_rect(c, {{i * 7 % 35 + .3, i * 5 % 16 + .4}, {4, 3}}); } };
    const Pixels plain = draw(3, patches);
    for (const std::array<float, 4> &m : {std::array<float, 4>{1, 0, 0, 0}, {.8f, .5f, -3, 2}, {-1.3f, .2f, 41, 3}, {.31f, -.4f, 9, 14}, {1, 0, .25f, -.4f}, {1, 0, 300, 0}, {0, 0, 7.1f, 6.3f}}) {
        s = make("turned", {{SR_SHADER_FLOATS, m.data(), 4}});
        p = draw(3, [&](SrContext *c) { sr_context_begin_shader_layer(c, s, SR_SHADER_LAYER, {{0, 0}, {40, 20}}, {400, 400}); patches(c); sr_context_end_layer(c); });
        int wrong = 0;
        for (int y = 0; y < 60; y++) for (int x = 0; x < 120; x++) {
            const float u = (x + .5f) / 3, v = (y + .5f) / 3, px = (u * m[0] - v * m[1] + m[2]) * 3 - .5f, py = (u * m[1] + v * m[0] + m[3]) * 3 - .5f, fx = px - std::floor(px), fy = py - std::floor(py);
            for (int k = 0; k < 4; k++) {
                auto one = [&](int a, int b) { a += (int)std::floor(px), b += (int)std::floor(py); return a < 0 || b < 0 || a >= 120 || b >= 60 ? 0.f : (float)plain.at(a, b)[k]; };
                const float want = (one(0, 0) * (1 - fx) + one(1, 0) * fx) * (1 - fy) + (one(0, 1) * (1 - fx) + one(1, 1) * fx) * fy;
                wrong += std::fabs(want - p.at(x, y)[k]) > 1.2f;
            }
        }
        CHECK(wrong == 0);
        if (wrong) std::printf("  %d of 28800 values of a layer turned by %g, %g\n", wrong, m[0], m[1]);
        sr_release(s);
    }

    // What the clip hides can still be moved into it.
    s = make("shifted", {{SR_SHADER_FLOATS, by, 2}});
    p = draw(1, [&](SrContext *c) {
        sr_context_clip_rect(c, {{0, 0}, {8, 20}});
        sr_context_begin_shader_layer(c, s, SR_SHADER_DISTORTION, {{10, 5}, {10, 10}}, {5, 0}); fill(c, {{10, 5}, {10, 10}}); sr_context_end_layer(c);
    });
    CHECK(is(p.at(6, 10), 255, 51, 0) && is(p.at(8, 10), 0, 0, 0, 0));
    sr_release(s);

    // As a style: inside the clip, with an array of colors
    s = make("stripes", {{SR_SHADER_FLOATS, &five, 1}, {SR_SHADER_COLORS, colors, 2}});
    p = draw(1, [&](SrContext *c) { sr_context_clip_rect(c, {{0, 0}, {12, 20}}); sr_context_fill_shader(c, s); });
    CHECK(is(p.at(4, 10), 255, 0, 0) && is(p.at(5, 10), 0, 0, 128, 128) && is(p.at(11, 10), 255, 0, 0) && is(p.at(12, 10), 0, 0, 0, 0));
    sr_release(s);

    const uint8_t table[8] = {255, 0, 0, 255, 0, 255, 0, 255};
    const float shifts[2] = {0, .75f};
    SrImage *image = sr_image_create_rgba(table, 2, 1, 8, true, 1);
    s = make("looked_up", {{SR_SHADER_IMAGE, image, 0}, {SR_SHADER_FLOATS, shifts, 2}});
    sr_release(image);
    p = draw(1, [&](SrContext *c) { sr_context_begin_shader_layer(c, s, SR_SHADER_COLOR, {{0, 0}, {40, 20}}, {0, 0}); sr_context_end_layer(c); });
    CHECK(is(p.at(20, 10), 0, 255, 0));
    sr_release(s);

    // Pixels are drawn eight at a time. That doesn't show where they part ways, nor at the end of a row.
    s = make("parting", {});
    for (double width : {40., 37., 5.}) {
        p = draw(1, [&](SrContext *c) { sr_context_begin_shader_layer(c, s, SR_SHADER_COLOR, {{0, 0}, {width, 20}}, {0, 0}); sr_context_end_layer(c); });
        bool right = true;
        for (int x = 0; x < 40; x++) right = right && (x < width ? is(p.at(x, 10), 0, x > 20 && x != 30 ? 255 : x % 5 * 51, x < 7 ? 255 : 0, 255) : is(p.at(x, 10), 0, 0, 0, 0));
        CHECK(right);
    }
    sr_release(s);

    // Derivatives count pixels, not points. Missing arguments are zero.
    s = make("steep", {});
    p = draw(2, [&](SrContext *c) { sr_context_begin_shader_layer(c, s, SR_SHADER_COLOR, {{0, 0}, {40, 20}}, {0, 0}); fill(c, {{0, 0}, {40, 20}}); sr_context_end_layer(c); });
    CHECK(is(p.at(7, 7), 255, 51, 0) && is(p.at(8, 8), 255, 51, 0));
    sr_release(s);
    s = make("swapped", {});
    p = draw(1, [&](SrContext *c) { sr_context_rotate(c, .3); sr_context_begin_shader_layer(c, s, SR_SHADER_COLOR, {{0, 0}, {30, 20}}, {0, 0}); fill(c, {{0, 0}, {30, 20}}); sr_context_end_layer(c); });
    CHECK(is(p.at(15, 12), 255, 51, 0));
    sr_release(s);
}

// Of large soft effects, some rows are made from their neighbours. Narrow pieces are always worked out in full.
static void soft_effects() {
    for (const char *name : {"clouds", "ruled", "stars", "sky"}) for (const bool edge : {false, true}) {
        const double scale = name == std::string("sky") ? 3 : 1;
        SrShader *s = sr_shader_create(EFFECTS, name, nullptr, 0);
        Pixels got[2];
        for (int pieces = 0; pieces < 2; pieces++) {
            SrContext *c = sr_context_create_bitmap(600, 700, scale);
            for (int x = 0; x < 600; x += pieces ? 200 : 600) {
                sr_context_save(c);
                sr_context_clip_rect(c, {{(double)x, 0}, {pieces ? 200. : 600., 700}});
                sr_context_begin_shader_layer(c, s, SR_SHADER_COLOR, {{0, 0}, {600, 700}}, {0, 0});
                sr_context_set_fill_color(c, sr_rgba(0, 0, 0, 1));
                sr_context_fill_rect(c, {{0, 0}, {600, edge ? 333. : 700.}});  // what it works on may have an edge
                sr_context_end_layer(c);
                sr_context_restore(c);
            }
            SrImage *i = sr_context_copy_image(c);
            got[pieces] = read(i);
            sr_release(i); sr_release(c);
        }
        int worst = 0;
        for (size_t i = 0; i < got[0].v.size(); i++) worst = std::max(worst, std::abs(got[0].v[i] - got[1].v[i]));
        CHECK(worst <= 1);
        if (worst > 1) std::printf("%s, edge %d: %d apart\n", name, edge, worst);
        sr_release(s);
    }
}

// A shader may read anywhere in the view, however little it says that it reads around itself. That holds for a page in strips too.
static void far_effects() {
    const float size[2] = {600, 700};
    const SrShaderArgument a = {SR_SHADER_FLOATS, size, 2};
    for (const bool layer : {true, false}) for (int around = 0; around < 4; around++) {
        SrShader *s = sr_shader_create(EFFECTS, layer ? "opposite" : "opposite_place", &a, 1);
        SrContext *c = sr_context_create_bitmap(600, 700, 1);
        if (around == 1) sr_context_set_blend_mode(c, SR_BLEND_PLUS_LIGHTER);
        if (around == 2) sr_context_clip_rect(c, {{0, 0}, {600, 100}});
        if (around == 3) { sr_context_set_alpha(c, .5); sr_context_begin_layer(c); }
        sr_context_begin_shader_layer(c, s, layer ? SR_SHADER_LAYER : SR_SHADER_DISTORTION, {{0, 0}, {600, 700}}, {0, 0});
        for (int y = 0; y < 700; y += 10) { sr_context_set_fill_color(c, sr_rgba(y / 700., 1 - y / 700., 0, 1)); sr_context_fill_rect(c, {{0, (double)y}, {600, 10}}); }
        sr_context_end_layer(c);
        if (around == 3) sr_context_end_layer(c);
        SrImage *i = sr_context_copy_image(c);
        const Pixels p = read(i);
        int wrong = 0;
        for (int y = 5; y < (around == 2 ? 100 : 700); y += 10) {
            const double from = (690 - (y - 5)) / 700., part = around == 3 ? .5 : 1;
            if (!is(p.at(300, y), (int)std::lround(from * part * 255), (int)std::lround((1 - from) * part * 255), 0, (int)std::lround(part * 255))) wrong++;
        }
        CHECK(!wrong);
        if (wrong) std::printf("reading from the other end, layer %d, around %d: %d rows wrong\n", layer, around, wrong);
        sr_release(i); sr_release(c); sr_release(s);
    }
}

// A turned layer with a shader is worked out upright in a frame. It looks like the same layer without a frame.
static void turned_effects() {
    const int w = 600, h = 700;
    const float size[2] = {300, 200};
    const SrShaderArgument a = {SR_SHADER_FLOATS, size, 2};
    for (const bool layer : {true, false}) for (int way = 0; way < 4; way++) {
        SrShader *s = sr_shader_create(EFFECTS, layer ? "opposite" : "opposite_place", &a, 1);
        auto draw = [&](SrContext *c) {
            sr_context_set_fill_color(c, sr_rgba(1, 1, 1, 1));
            sr_context_fill_rect(c, {{0, 0}, {w, h}});
            sr_context_translate(c, w / 2., h / 2.);
            sr_context_rotate(c, way == 1 ? -2.2 : .09);
            if (way == 2) sr_context_scale(c, 1.5, .75);
            if (way == 3) sr_context_clip_rect(c, {{-100, -60}, {160, 200}});
            sr_context_translate(c, -150, -100);
            if (way == 1) { sr_context_set_alpha(c, .5); sr_context_begin_layer(c); }
            sr_context_begin_shader_layer(c, s, layer ? SR_SHADER_LAYER : SR_SHADER_DISTORTION, {{0, 0}, {300, 200}}, {0, 0});
            for (int y = 0; y < 200; y += 20) { sr_context_set_fill_color(c, sr_rgba(y / 200., 1 - y / 200., y % 40 / 20., 1)); sr_context_fill_rect(c, {{(double)y, (double)y}, {100, 20}}); }
            sr_context_end_layer(c);
            if (way == 1) sr_context_end_layer(c);
        };
        std::vector<uint8_t> now(w * h * 4), exact(w * h * 4);
        SrContext *c = sr_context_create_later_on(now.data(), w, h, w * 4, 1);
        draw(c);
        sr_context_draw_start(c, nullptr, nullptr);
        sr_release(c);
        sr_drawing_wait();
        c = sr_context_create_bitmap_on(exact.data(), w, h, w * 4, SR_PIXELS_RGBA, 1);
        draw(c);
        sr_context_flush(c);
        sr_release(c);
        sr_release(s);
        int off = 0, painted = 0;
        for (size_t k = 0; k < now.size(); k++) off += std::abs(now[k] - exact[k]) > 24, painted += exact[k] < 250;
        CHECK(painted > 10000 && off < 400);
        if (off >= 400 || painted <= 10000) std::printf("turned effect, layer %d, way %d: %d values are off, %d painted\n", layer, way, off, painted);
    }
}

// A gradient on turned letters, in a layer with a shadow. What comes before and after the gradient in its layer stays whole.
static void turned_gradient() {
    std::vector<uint8_t> now(600 * 700 * 4);
    SrContext *c = sr_context_create_later_on(now.data(), 600, 700, 600 * 4, 1);
    sr_context_set_fill_color(c, sr_rgba(1, 1, 1, 1));
    sr_context_fill_rect(c, {{0, 0}, {600, 700}});
    sr_context_translate(c, 300, 350);
    sr_context_rotate(c, .1);
    sr_context_set_shadow(c, {0, 0}, 6, sr_rgba(0, 0, 0, .5));
    sr_context_begin_layer(c);
    sr_context_begin_layer(c);
    sr_context_set_fill_color(c, sr_rgba(0, 0, 0, 1));
    sr_context_fill_rect(c, {{-200, -20}, {400, 40}});
    sr_context_save(c);
    sr_context_set_blend_mode(c, SR_BLEND_SOURCE_IN);
    sr_context_begin_layer(c);
    const SrColor colors[] = {sr_rgba(1, 0, 0, 1), sr_rgba(0, 0, 1, 1)};
    sr_context_draw_gradient(c, SR_GRADIENT_LINEAR, colors, nullptr, 2, {-10, 0}, 0, {10, 0}, 0, 3);
    sr_context_end_layer(c);
    sr_context_restore(c);
    sr_context_set_fill_color(c, sr_rgba(0, 1, 0, 1));
    sr_context_fill_rect(c, {{-20, 200}, {40, 40}});
    sr_context_end_layer(c);
    sr_context_end_layer(c);
    sr_context_draw_start(c, nullptr, nullptr);
    sr_release(c);
    sr_drawing_wait();
    auto at = [&](double x, double y, int r, int g, int b, bool is = true) {
        const uint8_t *p = &now[((size_t)std::lround(350 + x * std::sin(.1) + y * std::cos(.1)) * 600 + (size_t)std::lround(300 + x * std::cos(.1) - y * std::sin(.1))) * 4];
        const int off = std::min(std::abs(p[0] - r) + std::abs(p[1] - g) + std::abs(p[2] - b), std::abs(p[2] - r) + std::abs(p[1] - g) + std::abs(p[0] - b));
        if ((off <= 6) != is) std::printf("turned gradient at %g, %g: %d %d %d\n", x, y, p[0], p[1], p[2]);
        return (off <= 6) == is;
    };
    CHECK(at(-150, 0, 255, 0, 0) && at(150, 0, 0, 0, 255) && at(-190, 15, 255, 0, 0) && at(190, -15, 0, 0, 255));
    CHECK(at(0, 220, 0, 255, 0) && at(0, -100, 255, 255, 255) && at(0, 100, 255, 255, 255) && at(150, 220, 255, 255, 255));
    CHECK(at(0, 24, 255, 255, 255, false));  // the shadow
}

// A material in a view's picture, in a recorded page: it sees the page as one that is drawn there at once does.
static void recorded_materials() {
    const SrMaterial thin = sr_material_system(SR_MATERIAL_THIN, false);
    SrPath *panel = sr_path_create();
    sr_path_add_rounded_rect(panel, {{40, 60}, {400, 300}}, 30, 30);
    auto draw = [&](int way) {
        std::vector<uint8_t> pixels(600 * 700 * 4);
        SrContext *c = sr_context_create_later_on(pixels.data(), 600, 700, 600 * 4, 1);
        for (int y = 0; y < 700; y += 50) { sr_context_set_fill_color(c, sr_rgba(y / 700., y % 100 / 50., 1 - y / 700., 1)); sr_context_fill_rect(c, {{0, (double)y}, {600, 50}}); }
        if (way == 0) sr_context_fill_material(c, panel, false, &thin, 1);
        else {
            SrContext *r = sr_context_create_recording({600, 700});
            SrLayer *l = sr_layer_create(SR_LAYER_PLAIN);
            sr_layer_set_frame(l, {{0, 0}, {600, 700}});
            SrPicture *inner = nullptr;
            if (way == 1) {
                SrContext *view = sr_context_create_recording({600, 700});
                sr_context_fill_material(view, panel, false, &thin, 1);
                inner = sr_context_finish_recording(view);
                sr_release(view);
                sr_layer_set_picture(l, inner);
            } else {
                SrLayer *under = sr_layer_create(SR_LAYER_PLAIN);
                sr_layer_set_frame(under, {{40, 60}, {400, 300}});
                sr_layer_set_number(under, SR_CORNER_RADIUS, 30);
                sr_layer_set(under, SR_MATERIAL, (const double *)&thin, sizeof thin / sizeof(double));
                sr_layer_insert(l, under, -1);
                sr_release(under);
            }
            sr_layer_render(l, r, 0);
            SrPicture *page = sr_context_finish_recording(r);
            sr_context_draw_picture(c, page);
            sr_release(page); sr_release(inner); sr_release(l); sr_release(r);
        }
        sr_context_draw_start(c, nullptr, nullptr);
        sr_release(c);
        sr_drawing_wait();
        return pixels;
    };
    const auto right = draw(0);
    for (int way = 1; way < 3; way++) {
        const auto now = draw(way);
        int off = 0;
        for (size_t k = 0; k < now.size(); k++) off += std::abs(now[k] - right[k]) > 3;
        CHECK(off < 200);
        if (off >= 200) std::printf("recorded material, way %d: %d values are off\n", way, off);
    }
    sr_release(panel);
}

// Photo croppers scale a dark cover with a hole until only the hole and a part of the cover are on the screen.
static void huge_materials() {
    const SrMaterial dark = sr_material_system(SR_MATERIAL_THIN, true);
    for (int kind = 0; kind < 3; kind++) for (bool later : {true, false}) {
        auto draw = [&](double scale) {
            std::vector<uint8_t> pixels(600 * 700 * 4);
            SrContext *c = later ? sr_context_create_later_on(pixels.data(), 600, 700, 600 * 4, 1) : sr_context_create_bitmap_on(pixels.data(), 600, 700, 600 * 4, SR_PIXELS_RGBA, 1);
            for (int y = 0; y < 700; y += 50) { sr_context_set_fill_color(c, sr_rgba(y / 700., y % 100 / 50., 1 - y / 700., 1)); sr_context_fill_rect(c, {{0, (double)y}, {600, 50}}); }
            SrLayer *l = sr_layer_create(SR_LAYER_PLAIN);
            sr_layer_set_frame(l, {{300 - 500 * scale, 350 - 500 * scale}, {1000 * scale, 1000 * scale}});
            if (kind == 0) sr_layer_set(l, SR_MATERIAL, (const double *)&dark, sizeof dark / sizeof(double));
            else sr_layer_set_number(l, SR_BACKDROP_BLUR_RADIUS, 20);
            if (kind == 2) sr_layer_set_number(l, SR_BACKDROP_SATURATION, 0.2);
            sr_layer_render(l, c, 0);
            if (later) sr_context_draw_start(c, nullptr, nullptr); else sr_context_flush(c);
            sr_release(c);
            if (later) sr_drawing_wait();
            sr_release(l);
            return pixels;
        };
        const auto right = draw(1.5);
        for (double scale : {10., 30., 75., 400.}) {
            const auto now = draw(scale);
            int off = 0;
            for (size_t k = 0; k < now.size(); k++) off += std::abs(now[k] - right[k]) > 3;
            CHECK(off == 0);
            if (off) std::printf("huge material, kind %d, later %d, scale %g: %d values are off\n", kind, later, scale, off);
        }
    }
}

// A shader changes from frame to frame while what it works on stays, moves or changes. That is drawn once and used again.
// Images whose pixels are worked out on another core are the same, whoever asks first and how many there are.
static void images_for_later() {
    const int w = 300, h = 200;
    std::vector<uint8_t> px(w * h * 4), a(px.size()), b(px.size());
    for (int i = 0; i < w * h; i++) px[i * 4] = (uint8_t)(i * 7), px[i * 4 + 1] = (uint8_t)(i / w), px[i * 4 + 2] = (uint8_t)(i * i), px[i * 4 + 3] = 255;
    SrImage *from = sr_image_create_rgba(px.data(), w, h, w * 4, true, 2);
    std::string png;
    sr_image_encode(from, -1, [](void *u, const void *d, size_t n) { ((std::string *)u)->append((const char *)d, n); }, &png);
    SrImage *now = sr_image_create_encoded(png.data(), png.size(), 2);
    CHECK(sr_image_read_rgba(now, a.data(), w * 4, true));
    std::vector<SrImage *> all;
    for (int i = 0; i < 40; i++) all.push_back(sr_image_create_encoded_soon(png.data(), png.size(), 2));
    int wrong = 0;
    for (int i = 39; i >= 0; i--) {  // the last ones first, which nobody has begun
        if (sr_image_pixel_width(all[i]) != w || sr_image_size(all[i]).height != h / 2) wrong++;
        if (i % 5 == 1) { sr_release(all[i]); continue; }  // never looked at
        SrImage *other = sr_image_copy_with_scale(all[i], 1);
        std::fill(b.begin(), b.end(), 0);
        if (!sr_image_read_rgba(other, b.data(), w * 4, true) || a != b || sr_image_scale(other) != 1) wrong++;
        sr_release(other), sr_release(all[i]);
    }
    CHECK(wrong == 0);
    sr_release(now), sr_release(from);
}
static void kept_effects() {
    std::vector<uint8_t> now(600 * 700 * 4), exact(600 * 700 * 4);
    int off = 0;
    for (int frame = 0; frame < 12; frame++) {
        const float size[2] = {500.f - frame * 7, 400.f + frame * 3};
        const SrShaderArgument a = {SR_SHADER_FLOATS, size, 2};
        SrShader *s = sr_shader_create(EFFECTS, "opposite", &a, 1);
        auto draw = [&](SrContext *c) {
            sr_context_set_fill_color(c, sr_rgba(1, 1, 1, 1));
            sr_context_fill_rect(c, {{0, 0}, {600, 700}});
            sr_context_translate(c, 30, 40 + (frame > 4 ? (std::min(frame, 9) - 4) * 9 : 0));
            sr_context_begin_shader_layer(c, s, SR_SHADER_LAYER, {{0, 0}, {500, 400}}, {20, 20});
            for (int y = 0; y < 400; y += 40) { sr_context_set_fill_color(c, sr_rgba(y / 400., frame > 9 ? 1 : 0, y % 80 / 40., 1)); sr_context_fill_rect(c, {{y / 2., (double)y}, {200, 40}}); }
            sr_context_end_layer(c);
        };
        SrContext *c = sr_context_create_later_on(now.data(), 600, 700, 600 * 4, 1);
        draw(c);
        sr_context_draw_start(c, nullptr, nullptr);
        sr_release(c);
        sr_drawing_wait();
        c = sr_context_create_bitmap_on(exact.data(), 600, 700, 600 * 4, SR_PIXELS_RGBA, 1);
        draw(c);
        sr_context_flush(c);
        sr_release(c);
        sr_release(s);
        for (size_t k = 0; k < now.size(); k++) off += std::abs(now[k] - exact[k]) > 4;
    }
    CHECK(off < 100);
    if (off >= 100) std::printf("kept effects: %d values are off\n", off);
}

// Clips that cut nothing off where a strip is, and blurs of something small in a large layer.
static void wide_clips() {
    constexpr int w = 200, h = 1000;
    auto draw = [&](auto &&with) {
        SrContext *c = sr_context_create_bitmap(w, h, 1);
        sr_context_set_fill_color(c, {1, 1, 1, 1});
        sr_context_fill_rect(c, {{0, 0}, {w, h}});
        with(c);
        SrImage *i = sr_context_copy_image(c);
        Pixels p = read(i);
        sr_release(i); sr_release(c);
        return p;
    };
    auto fade = [](SrContext *c) {
        sr_context_set_alpha(c, .5);
        sr_context_begin_layer(c);
        sr_context_set_fill_color(c, blue);
        sr_context_fill_rect(c, {{0, 0}, {w, h}});
        sr_context_end_layer(c);
    };
    SrPath *page = sr_path_create(), *ring = sr_path_create();
    sr_path_add_rounded_rect(page, {{0, 0}, {w, h}}, 40, 40);
    sr_path_add_rect(ring, {{0, 0}, {w, h}});
    sr_path_add_rounded_rect(ring, {{-10, 150}, {w + 20, 700}}, 5, 5);
    Pixels p = draw([&](SrContext *c) { sr_context_clip_path(c, page, false); fade(c); });
    for (int y : {100, 500, 900}) for (int x : {0, 100, 199}) CHECK(is(p.at(x, y), 128, 128, 255));
    for (int y : {1, 998}) { CHECK(is(p.at(1, y), 255, 255, 255)); CHECK(is(p.at(100, y), 128, 128, 255)); }
    p = draw([&](SrContext *c) { sr_context_clip_path(c, ring, true); fade(c); });
    for (int x : {0, 100, 199}) { CHECK(is(p.at(x, 500), 255, 255, 255)); CHECK(is(p.at(x, 80), 128, 128, 255)); CHECK(is(p.at(x, 940), 128, 128, 255)); }
    p = draw([&](SrContext *c) {  // the parts outside are clipped away one after the other
        sr_context_clip_path(c, page, false); sr_context_clip_rect(c, {{20, 0}, {100, h}}); sr_context_clip_path(c, ring, true); fade(c);
    });
    CHECK(is(p.at(10, 80), 255, 255, 255)); CHECK(is(p.at(60, 80), 128, 128, 255)); CHECK(is(p.at(60, 500), 255, 255, 255)); CHECK(is(p.at(130, 80), 255, 255, 255));

    auto dot = [](SrContext *c) {
        sr_context_begin_filter_layer(c, 7, nullptr);
        sr_context_set_fill_color(c, red);
        sr_context_fill_rect(c, {{83, 461}, {31, 23}});
        sr_context_end_layer(c);
    };
    const Pixels far = draw(dot), close = draw([&](SrContext *c) { sr_context_clip_rect(c, {{55, 430}, {90, 90}}); dot(c); });
    int most = 0;
    for (int y = 430; y < 520; y++) for (int x = 55; x < 145; x++) for (int k = 0; k < 3; k++) most = std::max(most, std::abs(far.at(x, y)[k] - close.at(x, y)[k]));
    CHECK(most <= 1);
    CHECK(far.at(98, 472)[1] < 150); CHECK(is(far.at(98, 600), 255, 255, 255));
    CHECK(is(draw([](SrContext *c) { sr_context_begin_filter_layer(c, 7, nullptr); sr_context_end_layer(c); }).at(98, 472), 255, 255, 255));
    sr_release(page); sr_release(ring);
}

// Blurs leave out the clear parts of large, mostly empty pictures. With a hint of a color all over, nothing is clear, and it has to look the same.
static void mostly_clear_blurs() {
    constexpr int n = 900;
    auto ring = [](SrContext *c, SrRect r) { SrPath *p = sr_path_create(); sr_path_add_ellipse(p, r); sr_context_draw_path(c, p, SR_DRAW_STROKE); sr_release(p); };
    for (const double radius : {1., 2.5, 6., 20., 70.}) for (const bool shadow : {false, true}) {
        auto draw = [&](bool hint) {
            SrContext *c = sr_context_create_bitmap(n, n, 1);
            sr_context_set_fill_color(c, {1, 1, 1, 1});
            sr_context_fill_rect(c, {{0, 0}, {n, n}});
            if (shadow) {
                sr_context_set_shadow(c, {9, 30}, radius, {0, 0, 0, 1});
                sr_context_begin_layer(c);
            } else sr_context_begin_filter_layer(c, radius, nullptr);
            if (hint) { sr_context_set_fill_color(c, {0, 0, 0, 1 / 255.}); sr_context_fill_rect(c, {{0, 0}, {n, n}}); }
            sr_context_set_line_width(c, 5);
            sr_context_set_stroke_color(c, red);
            ring(c, {{40, 60}, {800, 780}});
            sr_context_set_stroke_color(c, blue);
            ring(c, {{430, 300}, {130, 200}});
            sr_context_set_fill_color(c, blue);
            sr_context_fill_rect(c, {{700, 420}, {3, 40}});
            sr_context_end_layer(c);
            SrImage *i = sr_context_copy_image(c);
            Pixels p = read(i);
            sr_release(i); sr_release(c);
            return p;
        };
        const Pixels clear = draw(false), full = draw(true);
        int most = 0;
        for (size_t i = 0; i < clear.v.size(); i++) most = std::max(most, std::abs(clear.v[i] - full.v[i]));
        std::printf("mostly clear, blur %g, shadow %d: %d\n", radius, shadow, most);
        CHECK(most <= 3);
        CHECK(is(clear.at(300, 700), 255, 255, 255) || radius > 20);
    }
}

// What a layer's drawing clears or replaces is its own, not what is behind it.
static void erasing() {
    for (int how = 0; how < 3; how++) {
        SrContext *c = sr_context_create_recording({20, 20});
        if (how == 0) sr_context_clear_rect(c, sr_rect(0, 0, 20, 20));
        else {
            sr_context_set_blend_mode(c, SR_BLEND_COPY);
            sr_context_set_fill_color(c, sr_rgba(0, 0, 0, 0));
            sr_context_fill_rect(c, sr_rect(0, 0, 20, 20));
            sr_context_set_blend_mode(c, SR_BLEND_NORMAL);
        }
        sr_context_set_fill_color(c, sr_rgba(0, 0, 1, 1));
        sr_context_fill_rect(c, sr_rect(0, 0, 5, 5));
        SrPicture *p = sr_context_finish_recording(c);
        sr_release(c);
        if (how == 2) {  // within another drawing
            c = sr_context_create_recording({20, 20});
            sr_context_draw_picture(c, p);
            sr_release(p);
            p = sr_context_finish_recording(c);
            sr_release(c);
        }
        SrLayer *root = box(sr_rect(0, 0, 20, 20), sr_rgba(1, 0, 0, 1)), *l = box(sr_rect(0, 0, 20, 20), sr_rgba(0, 0, 0, 0), root);
        sr_layer_set_picture(l, p);
        Pixels out = render(root, 20, 20, 1);
        CHECK(is(out.at(2, 2), 0, 0, 255) && is(out.at(12, 12), 255, 0, 0));
        sr_release(p); sr_release(root);
    }
}

// A large picture is drawn in strips on several cores. It has the pixels of one drawn at once, up to rounding: layers are
// put together in other steps.
static void strips() {
    constexpr int side = 640;  // the strips are 192 rows high
    std::vector<uint8_t> pixels[2];
    SrLayer *root = box({{0, 0}, {320, 320}}, {.9, .95, 1, 1});
    for (int i = 0; i < 12; i++) {
        SrLayer *card = box({{10. + i % 3 * 100, 5. + i / 3 * 78}, {90, 70}}, {i / 12., .4, 1 - i / 12., 1}, root);
        sr_layer_set_number(card, SR_CORNER_RADIUS, 14);
        sr_layer_set_number(card, SR_SHADOW_OPACITY, .4);
        sr_layer_set_number(card, SR_SHADOW_RADIUS, i % 4 == 3 ? 45 : 8);
        if (i % 5 == 1) sr_layer_set_number(card, SR_OPACITY, .6);
    }
    glass({{30, 60}, {200, 70}}, 30, SR_GLASS_REGULAR, root);
    SrPath *oval = sr_path_create();
    sr_path_add_ellipse(oval, {{20, 20}, {270, 250}});
    for (int whole = 0; whole < 2; whole++) {
        pixels[whole].resize(side * side * 4);
        SrContext *c = whole ? sr_context_create_bitmap_on(pixels[1].data(), side, side, side * 4, SR_PIXELS_RGBA, 2) : sr_context_create_bitmap(side, side, 2);
        sr_layer_render(root, c, 0);
        sr_context_save(c);
        sr_context_clip_path(c, oval, false);
        SrMaterial thin = sr_material_system(SR_MATERIAL_THIN, false);
        SrPath *panel = sr_path_create();
        sr_path_add_rect(panel, {{60, 80}, {200, 130}});
        sr_context_fill_material(c, panel, false, &thin, 1);
        sr_context_begin_filter_layer(c, 6, nullptr);
        sr_context_set_fill_color(c, red);
        sr_context_draw_path(c, oval, SR_DRAW_FILL);
        sr_context_begin_layer(c);
        sr_context_fill_material(c, panel, false, &thin, 1);
        sr_context_end_layer(c);
        sr_context_end_layer(c);
        sr_context_restore(c);
        sr_context_rotate(c, .1);
        sr_context_set_shadow(c, {3, 4}, 20, {0, 0, 0, .5});
        sr_context_set_fill_color(c, green);
        sr_context_fill_rect(c, {{120, 40}, {40, 220}});
        sr_release(panel);
        if (!whole) {
            SrImage *i = sr_context_copy_image(c);
            CHECK(sr_image_read_rgba(i, pixels[0].data(), side * 4, true));
            sr_release(i);
        }
        sr_release(c);
    }
    int most = 0, other = 0, drawn = 0;
    for (size_t i = 0; i < pixels[0].size(); i++) {
        const int d = std::abs(pixels[0][i] - pixels[1][i]);
        most = std::max(most, d), other += d > 0, drawn += pixels[0][i] != pixels[0][i % 4];
    }
    std::printf("strips: %d of %zu values differ, by at most %d\n", other, pixels[0].size(), most);
    CHECK(most <= 3 && drawn > side * side);
    sr_release(oval);
    sr_release(root);

    // Glass in a group sees what the group holds, also in a large picture and a masked one with a shadow.
    std::vector<uint8_t> seen[2];
    for (int grouped = 0; grouped < 2; grouped++) {
        SrContext *c = sr_context_create_bitmap(side, side, 2);
        if (grouped) {
            sr_context_set_shadow(c, {0, 0}, 40, {0, 0, 0, .3});
            sr_context_begin_layer(c);
            sr_context_set_shadow(c, {0, 0}, 0, none);
            sr_context_begin_layer(c);
        }
        for (int i = 0; i < 8; i++) {
            sr_context_set_fill_color(c, i % 2 ? SrColor{1, 1, 1, 1} : SrColor{.1, .2, .8, 1});
            sr_context_fill_rect(c, {{0, i * 40.}, {320, 40}});
        }
        SrGlassShape shape = {};
        shape.rect = {{40, 60}, {220, 180}}, shape.corner_radius = 40;
        SrGlassStyle style = {};
        style.kind = SR_GLASS_REGULAR;
        SrGlassCache *cache = sr_glass_cache_create();
        sr_context_fill_glass(c, &shape, 1, &style, 1, cache);
        if (grouped) { sr_context_end_layer(c); sr_context_end_layer(c); }
        SrImage *i = sr_context_copy_image(c);
        seen[grouped].resize(side * side * 4);
        CHECK(sr_image_read_rgba(i, seen[grouped].data(), side * 4, true));
        sr_release(i); sr_release(c); sr_release(cache);
    }
    most = 0;
    for (size_t i = 0; i < seen[0].size(); i++) most = std::max(most, std::abs(seen[0][i] - seen[1][i]));
    NEAR(most, 0, 2);

    const SrColor white = {1, 1, 1, 1};
    // The same with layers, in a group that starts away from the corner of the screen.
    for (int grouped = 0; grouped < 2; grouped++) {
        root = box(sr_rect(0, 0, 640, 640), white);
        SrLayer *group = box(sr_rect(180, 220, 400, 400), none, root);
        for (int i = 0; i < 10; i++) box(sr_rect(0, i * 40, 400, 40), i % 2 ? white : blue, group);
        glass(sr_rect(60, 80, 220, 180), 40, SR_GLASS_REGULAR, group);
        if (grouped) sr_layer_set_number(group, SR_OPACITY, .999);
        SrSurface *s = sr_surface_create(640, 640, 2);
        CHECK(sr_surface_render(s, root, 0, white));
        int64_t stride = 0;
        const uint8_t *p = (const uint8_t *)sr_surface_pixels(s, &stride);
        seen[grouped].clear();
        for (int y = 0; y < 1280; y++) seen[grouped].insert(seen[grouped].end(), p + y * stride, p + y * stride + 1280 * 4);
        sr_release(s);
        sr_release(root);
    }
    most = 0;
    for (size_t i = 0; i < seen[0].size(); i++) most = std::max(most, std::abs(seen[0][i] - seen[1][i]));
    NEAR(most, 0, 3);
}

static void backdrop_places() {
    // A backdrop filter away from the corner, at 3x: a frame has to draw what a plain canvas does.
    std::vector<uint8_t> pixels[2];
    SrLayer *root = box({{0, 0}, {200, 200}}, {1, 1, 1, 1});
    for (int i = 0; i < 10; i++) box({{i * 20., 0}, {10, 200}}, {0, 0, 0, 1}, root);
    SrLayer *bar = box({{70, 90}, {100, 60}}, {0, 0, 0, 0}, root);
    sr_layer_set_number(bar, SR_BACKDROP_BLUR_RADIUS, 12);
    for (int whole = 0; whole < 2; whole++) {
        pixels[whole].resize(600 * 600 * 4);
        SrContext *c = whole ? sr_context_create_bitmap_on(pixels[1].data(), 600, 600, 2400, SR_PIXELS_RGBA, 3) : sr_context_create_bitmap(600, 600, 3);
        sr_layer_render(root, c, 0);
        if (!whole) {
            SrImage *i = sr_context_copy_image(c);
            CHECK(sr_image_read_rgba(i, pixels[0].data(), 2400, true));
            sr_release(i);
        }
        sr_release(c);
    }
    int worst = 0;
    for (size_t i = 0; i < pixels[0].size(); i++) worst = std::max(worst, std::abs(pixels[0][i] - pixels[1][i]));
    CHECK(worst <= 2);
    auto at = [&](int x, int y) { return (int)pixels[0][(y * 3 * 600 + x * 3) * 4]; };
    CHECK(at(125, 120) > 90 && at(125, 120) < 165);  // blurred
    CHECK(at(25, 120) == 0 || at(25, 120) == 255); CHECK(at(125, 40) == 0 || at(125, 40) == 255);
    sr_release(root);
}
// A page slides with its wallpaper, a small picture stretched over the screen, which also shows in other parts of the page. One copy
// of it serves all frames, on whole pixels, so every frame shows the same wallpaper.
static void sliding_wallpaper() {
    std::vector<uint8_t> rgba(18 * 40 * 4);
    for (int y = 0; y < 40; y++) for (int x = 0; x < 18; x++) {
        uint8_t *p = &rgba[(y * 18 + x) * 4];
        p[0] = (uint8_t)(x * 14), p[1] = (uint8_t)(y * 6), p[2] = (uint8_t)((x * 7 + y * 5) % 256), p[3] = 255;
    }
    SrImage *i = sr_image_create_rgba(rgba.data(), 18, 40, 18 * 4, true, 1);
    SrLayer *root = box({{0, 0}, {400, 800}}, {1, 1, 1, 1}), *page = box({{0, 0}, {400, 800}}, none, root);
    for (int k = 0; k < 2; k++) {
        SrLayer *part = box({{0, k * 400.}, {400, 400}}, none, page), *l = box({{0, k * -400.}, {400, 800}}, none, part);
        sr_layer_set_number(part, SR_MASKS_TO_BOUNDS, 1);
        sr_layer_set_image(l, i);
    }
    SrSurface *s = sr_surface_create(400, 800, 2);
    // The offset in pixels of a frame is never a whole number. The picture must be that of the nearest one.
    auto frame = [&](int k, double pixels) {
        const double at[2] = {200 + pixels / 2, 400};
        sr_layer_set(page, SR_POSITION, at, 2);
        sr_surface_render(s, root, k, {1, 1, 1, 1});
        SrImage *copy = sr_surface_copy_image(s);
        Pixels p = read(copy);
        sr_release(copy);
        return p;
    };
    for (int k = 0; k < 4; k++) frame(k, 90.3 - k * 10.17);
    const Pixels a = frame(4, 40.31), b = frame(5, 20.27);
    int off = 0;
    for (int y = 0; y < 1600; y += 7) for (int x = 60; x < 700; x += 3) for (int c = 0; c < 3; c++) off += a.at(x + 20, y)[c] != b.at(x, y)[c];
    CHECK(off == 0);
    sr_release(s); sr_release(root); sr_release(i);
}
static void moving_photos() {
    // While a photo moves, copies at quarters of a pixel are drawn. Once it rests, it looks as if it had never moved.
    std::vector<uint8_t> rgba(512 * 512 * 4);
    for (int y = 0; y < 512; y++) for (int x = 0; x < 512; x++) {
        uint8_t *p = &rgba[(y * 512 + x) * 4];
        p[0] = (uint8_t)(x / 2), p[1] = (uint8_t)(y / 2), p[2] = (uint8_t)(127 + 120 * std::sin(x * .05) * std::sin(y * .05)), p[3] = 255;
    }
    auto photo = [&] { return sr_image_create_rgba(rgba.data(), 512, 512, 512 * 4, true, 1); };
    auto shot = [&](SrImage *i, bool move) {
        SrLayer *root = box({{0, 0}, {120, 120}}, {1, 1, 1, 1}), *l = box({{10, 10}, {90, 90}}, none, root);
        sr_layer_set_image(l, i);
        SrSurface *s = sr_surface_create(120, 120, 2);
        double y = 40.37;
        for (int k = move ? 0 : 20; k < 25; k++) {
            y = k < 20 ? 60.37 - k * 1.013 : 40.37;
            const double at[2] = {55, y};
            sr_layer_set(l, SR_POSITION, at, 2);
            sr_layer_set_number(root, SR_CORNER_RADIUS, k % 2 * .001);  // so that each frame is drawn
            sr_surface_render(s, root, k, {1, 1, 1, 1});
        }
        SrImage *copy = sr_surface_copy_image(s);
        Pixels p = read(copy);
        sr_release(copy); sr_release(s); sr_release(root);
        return p;
    };
    // A stretchable picture without fixed edges is a plain one, and also uses the copies.
    {
        SrImage *i = photo();
        SrContext *c = sr_context_create_bitmap(200, 200, 2);
        const uint64_t before = sr_moved_picture_count();
        for (int k = 0; k < 8; k++) sr_context_draw_image_nine(c, i, 0, 0, 0, 0, {{5, 5.3 + k * 1.15}, {90, 90}});
        CHECK(sr_moved_picture_count() > before);
        sr_release(c); sr_release(i);
    }
    // Pictures in a recorded page use the copies too, also inside a group, for small and for very large ones.
    for (const double size : {90., 1100.}) for (const bool group : {false, true}) {
        Pixels got[2];
        for (int fresh = 0; fresh < 2; fresh++) {
            SrImage *i = photo();
            SrContext *c = sr_context_create_recording({120, 120});
            if (group) { sr_context_set_shadow(c, {0, 2}, 6, {0, 0, 0, .5}); sr_context_begin_layer(c); sr_context_set_shadow(c, {0, 0}, 0, none); }
            sr_context_clip_rect(c, {{10, 10}, {100, 100}});
            sr_context_draw_image(c, i, {{(120 - size) / 2, (120 - size) / 2}, {size, size}});
            if (group) sr_context_end_layer(c);
            SrPicture *page = sr_context_finish_recording(c);
            SrLayer *root = box({{0, 0}, {120, 120}}, {1, 1, 1, 1}), *l = box({{0, 0}, {120, 120}}, none, root);
            sr_layer_set_picture(l, page);
            SrSurface *s = sr_surface_create(120, 120, 2);
            const uint64_t before = sr_moved_picture_count();
            for (int k = fresh ? 19 : 0; k < 20; k++) {
                const double at[2] = {60.3, 80.05 - k * 1.15};
                sr_layer_set(l, SR_POSITION, at, 2);
                sr_surface_render(s, root, k, {1, 1, 1, 1});
            }
            if (!fresh) CHECK(sr_moved_picture_count() > before);
            for (int k = 0; k < 3; k++) sr_surface_render(s, root, 20 + k, {1, 1, 1, 1});
            SrImage *copy = sr_surface_copy_image(s);
            got[fresh] = read(copy);
            sr_release(copy); sr_release(s); sr_release(root); sr_release(page); sr_release(c); sr_release(i);
        }
        int worst = 0;
        for (size_t i = 0; i < got[0].v.size(); i++) worst = std::max(worst, std::abs(got[0].v[i] - got[1].v[i]));
        CHECK(worst <= 1);
    }
    // The same when nothing else is drawn afterwards: the surface draws the last frame once more, and then stops.
    {
        SrImage *a = photo(), *b = photo();
        Pixels got[2];
        for (int fresh = 0; fresh < 2; fresh++) {
            SrLayer *root = box({{0, 0}, {120, 120}}, {1, 1, 1, 1}), *l = box({{10, 10}, {90, 90}}, none, root);
            sr_layer_set_image(l, fresh ? b : a);
            SrSurface *s = sr_surface_create(120, 120, 2);
            for (int k = fresh ? 19 : 0; k < 20; k++) {
                const double at[2] = {55, 60.05 - k * 1.15};
                sr_layer_set(l, SR_POSITION, at, 2);
                CHECK(sr_surface_render(s, root, k, {1, 1, 1, 1}));
            }
            CHECK(sr_surface_render(s, root, 20, {1, 1, 1, 1}) == !fresh);
            CHECK(!sr_surface_render(s, root, 21, {1, 1, 1, 1}));
            SrImage *copy = sr_surface_copy_image(s);
            got[fresh] = read(copy);
            sr_release(copy); sr_release(s); sr_release(root);
        }
        int worst = 0;
        for (size_t i = 0; i < got[0].v.size(); i++) worst = std::max(worst, std::abs(got[0].v[i] - got[1].v[i]));
        CHECK(worst <= 1);
        sr_release(a); sr_release(b);
    }
    SrImage *a = photo(), *b = photo();
    Pixels moved = shot(a, true), still = shot(b, false);
    int worst = 0;
    for (size_t i = 0; i < moved.v.size(); i++) worst = std::max(worst, std::abs(moved.v[i] - still.v[i]));
    CHECK(worst <= 1);
    sr_release(a); sr_release(b);

    // One far larger than the screen, of which only a part is kept: at rest, moving slowly, and far away from what was kept.
    for (const double step : {0., .33, 40.}) {
        SrImage *big[2] = {photo(), photo()};
        const double places = step ? 12 : 4;
        Pixels last[2];
        for (int fresh = 0; fresh < 2; fresh++) {
            SrLayer *root = box({{0, 0}, {300, 300}}, {1, 1, 1, 1}), *l = box({{-500, -400}, {1500.5, 1300}}, none, root);
            sr_layer_set_image(l, big[fresh]);
            sr_layer_set_number(l, SR_CONTENTS_GRAVITY, SR_GRAVITY_RESIZE);
            SrSurface *s = sr_surface_create(300, 300, 2);
            for (int k = fresh ? (int)places - 1 : 0; k < places; k++) {
                const double at[2] = {250.2 + k * step, 250 - k * step};
                sr_layer_set(l, SR_POSITION, at, 2);
                sr_layer_set_number(root, SR_CORNER_RADIUS, k % 2 * .001);
                sr_surface_render(s, root, k, {1, 1, 1, 1});
            }
            SrImage *copy = sr_surface_copy_image(s);
            last[fresh] = read(copy);
            sr_release(copy); sr_release(s); sr_release(root);
        }
        worst = 0;
        for (size_t i = 0; i < last[0].v.size(); i++) worst = std::max(worst, std::abs(last[0].v[i] - last[1].v[i]));
        std::printf("large photo, step %g: at most %d apart\n", step, worst);
        CHECK(worst <= (step ? 6 : 1));
        sr_release(big[0]); sr_release(big[1]);
    }
}
static void still_gradients() {
    // Large gradients that stay as they are get kept from the third frame on, and must look the same.
    const SrColor from = {1, .4, .2, .35}, to = {.1, .5, 1, 0};
    const SrColor colors[2] = {from, to};
    for (const auto type : {SR_GRADIENT_RADIAL, SR_GRADIENT_LINEAR, SR_GRADIENT_CONIC}) for (const bool group : {false, true}) {
        SrLayer *root = box({{0, 0}, {400, 420}}, {.1, .1, .1, 1}), *l = box({{0, 0}, {400, 400}}, none, root), *dot = box({{0, 0}, {10, 10}}, {1, 1, 1, 1}, root);
        SrContext *c = sr_context_create_recording({400, 400});
        if (group) { sr_context_set_shadow(c, {0, 2}, 6, {0, 0, 0, .5}); sr_context_begin_layer(c); sr_context_set_shadow(c, {0, 0}, 0, none); }
        sr_context_clip_rect(c, {{3.4, 5.2}, {390, 380}});
        sr_context_draw_gradient(c, type, colors, nullptr, 2, {30.3, 20}, type == SR_GRADIENT_CONIC ? 20 : 0, type == SR_GRADIENT_RADIAL ? SrPoint{30.3, 20} : SrPoint{300, 350}, 380, SR_GRADIENT_DRAW_BEFORE | SR_GRADIENT_DRAW_AFTER);
        if (group) sr_context_end_layer(c);
        SrPicture *page = sr_context_finish_recording(c);
        sr_layer_set_picture(l, page);
        SrSurface *s = sr_surface_create(400, 420, 2);
        Pixels first, last;
        for (int k = 0; k < 6; k++) {
            // From the fourth frame on, everything has moved by three whole pixels.
            const double at[2] = {200, k < 4 ? 200 : 201.5};
            sr_layer_set(l, SR_POSITION, at, 2);
            sr_layer_set_number(dot, SR_OPACITY, k % 2 ? .5 : .6);  // so that each frame is drawn
            sr_surface_render(s, root, k, {0, 0, 0, 1});
            SrImage *copy = sr_surface_copy_image(s);
            (k ? last : first) = read(copy);
            sr_release(copy);
            const int down = k < 4 ? 0 : 3;
            int worst = 0;
            if (k) for (int y = 24; y < 800; y++) for (int x = 0; x < 800 * 4; x++)
                worst = std::max(worst, std::abs(first.v[(size_t)y * 3200 + x] - last.v[(size_t)(y + down) * 3200 + x]));
            CHECK(worst <= 1);
        }
        sr_release(s); sr_release(page); sr_release(c); sr_release(root);
    }
}
static void rounded_font() {
    // Widths on iOS 18.0, from test-apps/reference-data/system-font-widths-rounded.json.
    auto width = [](const char *family, double size, double weight, const char *text) {
        SrTextAttributes a = sr_text_attributes_default();
        SrFont *f = sr_font_create(family, size, weight, false);
        a.font = f;
        SrText *t = sr_text_create();
        sr_text_append(t, text, std::strlen(text), &a);
        SrTextLayout *l = sr_text_layout_create(t, nullptr);
        const double w = sr_text_layout_size(l).width;
        sr_release(l); sr_release(t); sr_release(f);
        return w;
    };
    NEAR(width("system-rounded", 11, 400, "Privacy & Security") / 93.26, 1, .015);
    NEAR(width("system-rounded", 15, 500, "Airplane Mode") / 99.58, 1, .015);
    NEAR(width("system-rounded", 17, 600, "Control Center") / 115.26, 1, .015);
    NEAR(width("system-rounded", 28, 700, "Notifications") / 167.80, 1, .015);
    NEAR(width("system-rounded", 34, 800, "Personal Hotspot") / 285.63, 1, .015);
    CHECK(std::fabs(width("system-rounded", 11, 400, "Privacy & Security") - width("system", 11, 400, "Privacy & Security")) > .5);  // a font of its own
}
// A picture one point wide with a cap of one point leaves no middle: the pixel at the cap stretches.
static void caps_without_middle() {
    std::vector<uint8_t> px;
    for (int y = 0; y < 8; y++) for (uint8_t v : y == 0 || y == 7 ? std::initializer_list<uint8_t>{0, 0, 255, 255} : std::initializer_list<uint8_t>{255, 0, 0, 255}) px.push_back(v);
    SrImage *i = sr_image_create_rgba(px.data(), 1, 8, 4, true, 1);
    SrLayer *l = box({{0, 0}, {40, 20}}, none);
    sr_layer_set_image(l, i);
    for (double left : {1.0, 1.49}) {
        sr_layer_set_rect(l, SR_CONTENTS_CENTER, sr_rect(left, 4.0 / 8, 1 - 2 * left + 1, 1.0 / 8));
        Pixels p = render(l, 40, 20, 1);
        CHECK(is(p.at(2, 10), 255, 0, 0) && is(p.at(20, 10), 255, 0, 0) && is(p.at(38, 10), 255, 0, 0) && is(p.at(20, 0), 0, 0, 255) && is(p.at(20, 19), 0, 0, 255));
    }
    SrContext *c = sr_context_create_bitmap(40, 20, 1);
    sr_context_draw_image_nine(c, i, 4, 1, 3, 0, sr_rect(0, 0, 40, 20));
    SrImage *drawn = sr_context_copy_image(c);
    Pixels p = read(drawn);
    CHECK(is(p.at(20, 10), 255, 0, 0) && is(p.at(39, 10), 255, 0, 0) && is(p.at(20, 19), 0, 0, 255));
    sr_release(drawn); sr_release(c); sr_release(l); sr_release(i);
}
static void copies_of_layers() {
    SrLayer *root = box({{0, 0}, {100, 100}}, {1, 1, 1, 1});
    SrLayer *many = box({{0, 0}, {100, 100}}, {0, 0, 0, 0}, root);
    SrLayer *dot = box({{45, 5}, {10, 10}}, {1, 1, 1, 1}, many);
    // Four copies, each a quarter turn on around the centre.
    const double turn[16] = {0, 1, 0, 0, -1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1};
    const double first[4] = {1, 0, 0, 1}, more[4] = {-.25, .25, 0, 0};
    sr_layer_set_number(many, SR_INSTANCE_COUNT, 4);
    sr_layer_set(many, SR_INSTANCE_TRANSFORM, turn, 16);
    sr_layer_set(many, SR_INSTANCE_COLOR, first, 4);
    sr_layer_set(many, SR_INSTANCE_COLOR_OFFSETS, more, 4);
    Pixels p = render(root, 100, 100, 1);
    CHECK(is(p.at(50, 10), 255, 0, 0)); CHECK(is(p.at(90, 50), 191, 64, 0)); CHECK(is(p.at(50, 90), 128, 128, 0)); CHECK(is(p.at(10, 50), 64, 191, 0));
    CHECK(is(p.at(50, 50), 255, 255, 255));
    CHECK(sr_layer_hit_test(root, sr_point(50, 10), NAN) == dot); CHECK(sr_layer_hit_test(root, sr_point(90, 50), NAN) == many);
    // A shadow falls behind every copy, and fading is for all of them at once.
    sr_layer_set_number(many, SR_OPACITY, .5);
    p = render(root, 100, 100, 1);
    CHECK(is(p.at(50, 10), 255, 127, 127)); CHECK(is(p.at(10, 50), 159, 223, 127));
    sr_layer_set_number(many, SR_OPACITY, 1);
    sr_layer_set_number(many, SR_SHADOW_OPACITY, 1); sr_layer_set_number(many, SR_SHADOW_RADIUS, 0);
    const double down[2] = {0, 12};
    sr_layer_set(many, SR_SHADOW_OFFSET, down, 2);
    p = render(root, 100, 100, 1);
    CHECK(is(p.at(50, 22), 0, 0, 0)); CHECK(is(p.at(90, 62), 0, 0, 0)); CHECK(is(p.at(10, 62), 0, 0, 0));
    sr_layer_set_number(many, SR_SHADOW_OPACITY, 0);
    sr_layer_set_number(many, SR_INSTANCE_COUNT, 0);
    p = render(root, 100, 100, 1);
    CHECK(is(p.at(50, 10), 255, 255, 255));
    // Later copies run behind.
    const double white[4] = {1, 1, 1, 1}, none[4] = {0, 0, 0, 0}, right[16] = {1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 20, 0, 0, 1};
    sr_layer_set_number(many, SR_INSTANCE_COUNT, 3);
    sr_layer_set_number(many, SR_INSTANCE_DELAY, .25);
    sr_layer_set(many, SR_INSTANCE_TRANSFORM, right, 16);
    sr_layer_set(many, SR_INSTANCE_COLOR, white, 4);
    sr_layer_set(many, SR_INSTANCE_COLOR_OFFSETS, none, 4);
    sr_layer_set_rect(dot, SR_BOUNDS, sr_rect(0, 0, 10, 10));
    const double at[2] = {10, 10}, black[4] = {0, 0, 0, 1};
    sr_layer_set(dot, SR_POSITION, at, 2);
    sr_layer_set(dot, SR_BACKGROUND_COLOR, black, 4);
    SrAnimation *fade = number(SR_OPACITY, 0, 1, 1);
    sr_layer_add_animation(dot, fade, "fade", 0);
    sr_release(fade);
    p = render(root, 100, 100, 1, .5);
    CHECK(is(p.at(10, 10), 128, 128, 128)); CHECK(is(p.at(30, 10), 191, 191, 191)); CHECK(is(p.at(50, 10), 255, 255, 255));
    sr_release(root);
}
static void plus_darker() {
    SrLayer *root = box({{0, 0}, {40, 40}}, {1, 59 / 255., 48 / 255., 1});
    SrLayer *over = box({{10, 0}, {10, 40}}, {142 / 255., 142 / 255., 147 / 255., 1}, root), *half = box({{20, 0}, {10, 40}}, {0, 1, 1, .5}, root);
    sr_layer_set_number(over, SR_BLEND_MODE, SR_BLEND_PLUS_DARKER);
    sr_layer_set_number(half, SR_BLEND_MODE, SR_BLEND_PLUS_DARKER);
    Pixels p = render(root, 40, 40, 1);
    CHECK(is(p.at(15, 20), 142, 0, 0)); CHECK(is(p.at(25, 20), 127, 59, 48)); CHECK(is(p.at(5, 20), 255, 59, 48));
    sr_release(root);
}
static void smaller_pictures() {
    // iOS shows a layer's contents a quarter as large by looking at the four middle pixels of each 4 x 4, and not at all of them.
    std::vector<uint8_t> px(200 * 200 * 4, 255);
    for (int y = 0; y < 200; y++) for (int x = 0; x < 200; x++) if (x % 4 == 1 || x % 4 == 2) std::fill_n(&px[(size_t)(y * 200 + x) * 4], 3, 0);
    SrImage *image = sr_image_create_rgba(px.data(), 200, 200, 800, true, 1);
    for (const int filter : {SR_FILTER_LINEAR, SR_FILTER_HIGH}) {
        SrLayer *root = box({{0, 0}, {50, 50}}, {1, 1, 1, 1}), *l = box({{0, 0}, {50, 50}}, none, root);
        sr_layer_set_image(l, image);
        sr_layer_set_number(l, SR_CONTENTS_FILTER, filter);
        SrSurface *s = sr_surface_create(50, 50, 1);
        for (int k = 0; k < 3; k++) sr_layer_set_number(root, SR_CORNER_RADIUS, k * .001), sr_surface_render(s, root, k, {1, 1, 1, 1});  // later ones use a kept copy
        SrImage *copy = sr_surface_copy_image(s);
        const Pixels p = read(copy);
        CHECK(filter == SR_FILTER_LINEAR ? p.at(20, 20)[0] < 3 : std::abs(p.at(20, 20)[0] - 128) < 4);
        sr_release(copy); sr_release(s); sr_release(root);
    }
    sr_release(image);
}
static void faint_groups() {
    // The opacity of a group with one drawing goes into that drawing. A second one that shows nothing makes it a layer again.
    for (int kind = 0; kind < 4; kind++) {
        Pixels got[2];
        for (int more = 0; more < 2; more++) {
            SrContext *c = sr_context_create_bitmap(200, 200, 1);
            sr_context_set_fill_color(c, {.9, .8, .3, 1});
            sr_context_fill_rect(c, {{0, 50}, {200, 90}});
            SrPath *p = sr_path_create();
            sr_path_add_ellipse(p, {{20.3, 30.6}, {130, 140}});
            sr_context_set_alpha(c, .37);
            sr_context_begin_layer(c);
            if (kind == 1) sr_context_clip_path(c, p, false);
            sr_context_set_fill_color(c, {.1, .3, .9, kind == 2 ? .5 : 1});
            if (kind == 3) {
                const uint8_t dots[] = {255, 0, 0, 255, 0, 255, 0, 255, 0, 0, 255, 255, 0, 0, 0, 0};
                SrImage *image = sr_image_create_rgba(dots, 2, 2, 8, true, 1);
                sr_context_draw_image(c, image, {{10.5, 20}, {150, 150}});
                sr_release(image);
            } else if (kind == 1) {
                sr_context_fill_rect(c, {{10, 10}, {170, 100}});
            } else {
                sr_context_draw_path(c, p, SR_DRAW_FILL);
            }
            if (more) sr_context_set_fill_color(c, {1, 1, 1, .001}), sr_context_fill_rect(c, {{190, 190}, {2, 2}});
            sr_context_end_layer(c);
            SrImage *copy = sr_context_copy_image(c);
            got[more] = read(copy);
            sr_release(copy); sr_release(p); sr_release(c);
        }
        int worst = 0;
        for (size_t i = 0; i < got[0].v.size(); i++) worst = std::max(worst, std::abs(got[0].v[i] - got[1].v[i]));
        if (worst > 2) printf("faint_groups kind %d: %d\n", kind, worst);
        CHECK(worst <= 2 && got[0].at(100, 90)[3] > 90);
    }
}
static void faint_parts_anywhere() {
    // The same drawing with opacity, directly and in recordings that lie elsewhere, and moved. All look the same.
    // `nested` 1: inside another faint layer, 2: faint through a mask that is one rectangle, 3: which is in a
    // recording of its own.
    for (int nested = 0; nested < 4; nested++) {
        Pixels got[5];
        for (int kind = 0; kind < 5; kind++) {
            SrContext *c = sr_context_create_bitmap(200, 200, 1), *to = c;
            sr_context_set_fill_color(c, {.2, .2, .2, 1});
            sr_context_fill_rect(c, {{0, 0}, {200, 200}});
            const double x = kind == 1 ? 120 : kind == 2 ? -20 : kind == 3 ? -300 : 0;  // where the recording has it
            if (kind) to = sr_context_create_recording_rect({{x, x}, {40, 40}});
            if (nested == 1) sr_context_set_alpha(to, .8), sr_context_begin_layer(to);
            if (nested < 2) sr_context_set_alpha(to, .5);
            sr_context_begin_layer(to);
            sr_context_set_fill_color(to, {1, 1, 1, 1});
            SrPath *p = sr_path_create();
            const double at = kind ? x : 120;
            sr_path_add_ellipse(p, {{at, at}, {40, 40}});
            sr_context_draw_path(to, p, SR_DRAW_FILL);
            sr_release(p);
            if (nested >= 2) {
                sr_context_set_blend_mode(to, SR_BLEND_DESTINATION_IN);
                sr_context_begin_layer(to);
                SrContext *mask = nested == 3 ? sr_context_create_recording_rect({{at - 200, at - 200}, {500, 500}}) : to;
                sr_context_save(mask);
                sr_context_translate(mask, 5, 5);
                sr_context_set_fill_color(mask, {0, 0, 0, .5});
                sr_context_fill_rect(mask, {{at - 200, at - 200}, {500, 500}});
                sr_context_restore(mask);
                if (nested == 3) {
                    SrPicture *r = sr_context_finish_recording(mask);
                    sr_context_draw_picture(to, r);
                    sr_release(r); sr_release(mask);
                }
                sr_context_end_layer(to);
            }
            sr_context_end_layer(to);
            if (nested == 1) sr_context_end_layer(to);
            if (kind) {
                SrPicture *r = sr_context_finish_recording(to);
                sr_context_translate(c, 120 - x, 120 - x);
                sr_context_draw_picture(c, r);
                sr_release(r); sr_release(to);
            }
            SrImage *copy = sr_context_copy_image(c);
            got[kind] = read(copy);
            sr_release(copy); sr_release(c);
        }
        for (int kind = 0; kind < 5; kind++) {
            int worst = 0;
            for (size_t i = 0; i < got[0].v.size(); i++) worst = std::max(worst, std::abs(got[0].v[i] - got[kind].v[i]));
            if (worst > 12) printf("faint_parts_anywhere %d %d: %d\n", nested, kind, worst);  // a smoothed edge may differ a little
            CHECK(worst <= 12 && got[kind].at(140, 140)[0] > 100 && got[kind].at(140, 140)[0] < 200);
        }
    }
}
static void direct_shadows() {
    // A soft shadow or blur goes straight into the picture's pixels. Under a round clip it goes through a layer. Both look the same.
    // `kind` 0: a solid card, 1: a frame, 2: a half clear card, 3: a blurred layer. All of them cross strips and the screen's edge.
    for (int kind = 0; kind < 4; kind++) for (int clear = 0; clear < 2; clear++) {
        Pixels got[2];
        for (int round = 0; round < 2; round++) {
            SrLayer *root = box({{0, 0}, {300, 500}}, none), *group = box({{0, 0}, {300, 500}}, clear ? none : SrColor{.8, .9, 1, 1}, root);
            if (round) sr_layer_set_number(group, SR_CORNER_RADIUS, 12), sr_layer_set_number(group, SR_MASKS_TO_BOUNDS, 1);
            for (int i = 0; i < 5; i++) box({{0, i * 100.}, {300, 30}}, {i / 5., .3, 1 - i / 5., .7}, group);
            SrLayer *card = box({{-30, 60}, {250, 400}}, kind == 1 ? none : SrColor{.9, .5, .2, kind == 2 ? .5 : 1}, group);
            sr_layer_set_number(card, SR_CORNER_RADIUS, 30);
            if (kind == 1) sr_layer_set_number(card, SR_BORDER_WIDTH, 2);
            if (kind == 3) sr_layer_set_number(card, SR_BLUR_RADIUS, 14);
            else sr_layer_set_number(card, SR_SHADOW_OPACITY, .6), sr_layer_set_number(card, SR_SHADOW_RADIUS, 18);
            box({{40, 40}, {60, 200}}, {.1, .6, .3, 1}, card);
            SrSurface *s = sr_surface_create(300, 500, 3);
            sr_surface_render(s, root, 0, none);
            SrImage *copy = sr_surface_copy_image(s);
            got[round] = read(copy);
            sr_release(copy); sr_release(s); sr_release(root);
        }
        int worst = 0, apart = 0;  // on the card's round corners, a few smoothed pixels differ more
        for (int y = 0; y < got[0].h; y++) for (int x = 0; x < got[0].w; x++) {
            const int dx = std::min(x, got[0].w - 1 - x), dy = std::min(y, got[0].h - 1 - y);
            if (dx < 40 && dy < 40) continue;  // the clip's corners
            int most = 0;
            for (int c = 0; c < 4; c++) most = std::max(most, std::abs(got[0].at(x, y)[c] - got[1].at(x, y)[c]));
            worst = std::max(worst, most), apart += most > 2;
        }
        if (worst > 8 || apart > 20) printf("direct_shadows kind %d clear %d: %d, %d pixels\n", kind, clear, worst, apart);
        CHECK(worst <= 8 && apart <= 20);
    }
}
static void kept_layers() {
    // A page with glass, a material and a shadow slides: its finished picture is moved along. Once the page rests, it looks like
    // one that has never moved. `kind` 0: solid, 1: only a frame, 2: a recorded page with a masked material.
    for (int kind = 0; kind < 3; kind++) for (const double end : {30.37, 60.}) {
        Pixels got[2];
        for (int fresh = 0; fresh < 2; fresh++) {
            SrLayer *root = box({{0, 0}, {300, 500}}, {.8, .9, 1, 1}), *page = box({{0, 0}, {300, 500}}, none, root);
            for (int i = 0; i < 6; i++) box({{0, i * 90.}, {300, 30}}, {i / 6., .3, 1 - i / 6., 1}, root), sr_layer_set_number(page, SR_Z_POSITION, 1);
            sr_layer_set_number(page, SR_SHADOW_OPACITY, .5);
            sr_layer_set_number(page, SR_SHADOW_RADIUS, 20);
            if (kind == 1) {
                sr_layer_set_number(page, SR_BORDER_WIDTH, 1);
                sr_layer_set_number(page, SR_CORNER_RADIUS, 40);
            } else {
                SrLayer *paper = box({{0, 0}, {300, 500}}, {1, 1, 1, 1}, page);
                sr_layer_set_number(paper, SR_CORNER_RADIUS, 40);
                sr_layer_set_number(paper, SR_MASKS_TO_BOUNDS, 1);
                for (int i = 0; i < 5; i++) box({{10. + i * 58, 60}, {40, 300}}, {.2, i / 5., .6, 1}, paper);
                glass({{20, 100}, {220, 60}}, 30, SR_GLASS_REGULAR, paper);
            }
            SrPicture *drawn = nullptr;
            if (kind == 2) {
                SrContext *c = sr_context_create_recording({300, 500});
                SrMaterial thin = sr_material_system(SR_MATERIAL_THIN, false);
                SrPath *bar = sr_path_create();
                sr_path_add_rect(bar, {{0, 200}, {300, 90}});
                sr_context_begin_layer(c);
                sr_context_set_fill_color(c, {.9, .4, .1, 1});
                sr_context_fill_rect(c, {{30, 180}, {200, 60}});
                sr_context_fill_material(c, bar, false, &thin, 1);
                sr_context_end_layer(c);
                drawn = sr_context_finish_recording(c);
                sr_layer_set_picture(box({{0, 0}, {300, 500}}, none, page), drawn);
                sr_release(c); sr_release(bar);
            }
            SrSurface *s = sr_surface_create(300, 500, 2);
            const uint64_t before = sr_moved_picture_count();
            for (int k = fresh ? 12 : 0; k < 15; k++) {
                const double at[2] = {150 + (k < 12 ? 290 - (290 - end) * k / 12 + .19 : end), 250};
                sr_layer_set(page, SR_POSITION, at, 2);
                sr_layer_set_number(root, SR_CORNER_RADIUS, k % 2 * .001);  // so that each frame is drawn
                sr_surface_render(s, root, k, {1, 1, 1, 1});
            }
            if (!fresh) CHECK(sr_moved_picture_count() > before);
            SrImage *copy = sr_surface_copy_image(s);
            got[fresh] = read(copy);
            sr_release(copy); sr_release(s); sr_release(root);
            if (drawn) sr_release(drawn);
        }
        int worst = 0;
        for (size_t i = 0; i < got[0].v.size(); i++) worst = std::max(worst, std::abs(got[0].v[i] - got[1].v[i]));
        if (worst > 1) printf("kept_layers kind %d end %g: %d\n", kind, end, worst);
        CHECK(worst <= 1);
    }
}
// A large photo that turns is drawn from a smaller copy, and exactly once it rests.
static void turned_photos() {
    constexpr int kWide = 1600, kHigh = 1200;
    std::vector<uint8_t> rgba(kWide * kHigh * 4);
    for (int y = 0; y < kHigh; y++) for (int x = 0; x < kWide; x++) {
        uint8_t *p = &rgba[(size_t)(y * kWide + x) * 4];
        p[0] = (uint8_t)(x / 7), p[1] = (uint8_t)(y / 5), p[2] = (uint8_t)(127 + 120 * std::sin(x * .3) * std::sin(y * .3)), p[3] = 255;
    }
    Pixels got[3];  // after turning, still from the start, and while turning
    for (int fresh = 0; fresh < 3; fresh++) {
        SrImage *i = sr_image_create_rgba(rgba.data(), kWide, kHigh, kWide * 4, true, 1);
        SrLayer *root = box({{0, 0}, {240, 200}}, {1, 1, 1, 1}), *l = box({{20, 25}, {200, 150}}, none, root);
        sr_layer_set_image(l, i);
        SrSurface *s = sr_surface_create(240, 200, 2);
        const uint64_t before = sr_moved_picture_count();
        for (int k = fresh == 1 ? 20 : 0; k < (fresh == 2 ? 21 : 26); k++) {
            const double a = .4 - .01 * std::min(k, 20), turn[16] = {std::cos(a), std::sin(a), 0, 0, -std::sin(a), std::cos(a), 0, 0, 0, 0, 1, 0, 0, 0, 0, 1};
            sr_layer_set(l, SR_TRANSFORM, turn, 16);
            sr_layer_set_number(root, SR_CORNER_RADIUS, k % 2 * .001);  // so that each frame is drawn
            sr_surface_render(s, root, k, {1, 1, 1, 1});
        }
        if (fresh != 1) CHECK(sr_moved_picture_count() > before);
        SrImage *copy = sr_surface_copy_image(s);
        got[fresh] = read(copy);
        sr_release(copy); sr_release(s); sr_release(root); sr_release(i);
    }
    int worst = 0;
    double apart = 0;
    for (size_t i = 0; i < got[0].v.size(); i++) worst = std::max(worst, std::abs(got[0].v[i] - got[1].v[i])), apart += std::abs(got[2].v[i] - got[1].v[i]);
    CHECK(worst <= 1);
    CHECK(apart / (double)got[0].v.size() < 8);
}
static void pinned_layers() {
    // A page with a shadow scrolls while its header with glass stays in place. The header's picture is kept, and every frame looks
    // like one drawn from nothing: also when the header changes, and when something comes in from outside, first with its shadow.
    constexpr int kFrames = 40;
    std::vector<Pixels> got[2];
    SrSurface *s = sr_surface_create(300, 400, 2);
    for (int fresh = 0; fresh < 2; fresh++) for (int k = 0; k < kFrames; k++) {
        const double up = k * 13;
        SrLayer *root = box({{0, 0}, {300, 400}}, {.8, .9, 1, 1}), *page = box({{0, -up}, {300, 1200}}, none, root);
        for (int i = 0; i < 6; i++) box({{0, i * 70.}, {300, 30}}, {i / 6., .3, 1 - i / 6., 1}, root), sr_layer_set_number(page, SR_Z_POSITION, 1);
        sr_layer_set_number(page, SR_SHADOW_OPACITY, .5);
        sr_layer_set_number(page, SR_SHADOW_RADIUS, 6);
        box({{40, 20}, {100, 60}}, {.9, .2, .3, 1}, page);  // leaves at the top
        box({{0, up + 340}, {300, 60}}, {1, .9, .7, 1}, page);
        SrLayer *late = box({{60, 760}, {120, 50}}, none, page);
        box({{0, 0}, {60, 50}}, {.1, .6, .3, 1}, late), box({{70, 0}, {50, 50}}, {.1, .2, .3, 1}, late);
        sr_layer_set_number(late, SR_SHADOW_OPACITY, .8);
        sr_layer_set_number(late, SR_SHADOW_RADIUS, 12);
        const double above[2] = {0, -60};
        sr_layer_set(late, SR_SHADOW_OFFSET, above, 2);
        SrLayer *head = box({{0, up}, {300, 90}}, {1, 1, k > 10 && k < 14 ? 0. : 1., .5}, page);
        box({{30, 30}, {90, 20}}, {.2, .2, .8, 1}, head);
        glass({{20, 20}, {220, 50}}, 25, SR_GLASS_REGULAR, head);
        if (fresh) {
            // After a few other frames, nothing is kept
            for (int i = 0; i < 10; i++) {
                SrLayer *plain = box({{0, 0}, {20, 20}}, {i / 10., 0, 0, 1});
                SrSurface *small = sr_surface_create(20, 20, 1);
                sr_surface_render(small, plain, i, {1, 1, 1, 1});
                sr_release(small); sr_release(plain);
            }
            sr_release(s);
            s = sr_surface_create(300, 400, 2);
        }
        sr_surface_render(s, root, k, {1, 1, 1, 1});
        SrImage *copy = sr_surface_copy_image(s);
        got[fresh].push_back(read(copy));
        sr_release(copy); sr_release(root);
    }
    for (int k = 0; k < kFrames; k++) {
        int most = 0;
        for (size_t i = 0; i < got[0][k].v.size(); i++) most = std::max(most, std::abs(got[0][k].v[i] - got[1][k].v[i]));
        if (most > 3) printf("pinned_layers frame %d: %d\n", k, most);
        CHECK(most <= 3);  // the small shadow's own kept picture is off by up to 3
    }
    sr_release(s);
}
static void steady_shadows() {
    // A see-through page with a faint shadow of its own holds a wide shadow and a bar. As it slides, the shadow stays the same next to the bar.
    for (const double scale : {1., 1.5, 3.}) for (const double fade : {.8, 1.}) for (int solid = 0; solid < 2; solid++) for (const double from : {4., 260.}) {
        SrLayer *root = box({{0, 0}, {800, 852}}, {1, 1, 1, 1}), *page = box({{0, 0}, {393, 852}}, none, root), *cast = box({{0, 0}, {393, 852}}, none, page);
        SrSurface *s = sr_surface_create(from < 100 ? 393 : 800, 852, scale);
        sr_layer_set_number(page, SR_OPACITY, fade);
        sr_layer_set_number(page, SR_SHADOW_OPACITY, .18), sr_layer_set_number(page, SR_SHADOW_RADIUS, 3), sr_layer_set_point(page, SR_SHADOW_OFFSET, 0, 1);
        sr_layer_set_number(cast, SR_SHADOW_OPACITY, .19), sr_layer_set_number(cast, SR_SHADOW_RADIUS, 25), sr_layer_set_point(cast, SR_SHADOW_OFFSET, 0, 0);
        SrPath *all = sr_path_create();
        sr_path_add_rect(all, {{0, 0}, {393, 852}});
        sr_layer_set_shadow_path(cast, all);
        box({{0, 0}, {393, solid ? 852. : 44.}}, {1, 1, 1, 1}, page);
        int low = 255, high = 0;
        for (int k = 0; k < 40; k++) {
            const double x = from + (from < 100 ? k : 39 - k) * 3.1;
            sr_layer_set_point(page, SR_POSITION, x + 196.5, 426);

            sr_surface_render(s, root, k / 60., {1, 1, 1, 1});
            SrImage *copy = sr_surface_copy_image(s);
            Pixels p = read(copy);
            const int X = (int)((x - 4) * scale);
            low = std::min<int>(low, *p.at(X, (int)(20 * scale))), high = std::max<int>(high, *p.at(X, (int)(20 * scale)));
            sr_release(copy);
        }
        if (high - low > 5) printf("steady_shadows %g %g %d from %g: %d to %d\n", scale, fade, solid, from, low, high);
        CHECK(high - low <= 5 && high < 245);
        sr_release(all); sr_release(s); sr_release(root);
    }
}
static void blur_masks() {
    // Blurs that follow a mask's alpha, of a layer and of what is behind one, on a plain canvas and in a frame.
    auto even = [](int from, int to, bool rounded = false) {
        std::vector<uint8_t> px(4 * 256 * 4);
        for (int y = 0; y < 256; y++) for (int x = 0; x < 4; x++) px[(y * 4 + x) * 4 + 3] = (uint8_t)(from + (to - from) * y / 255 + (rounded && x > 1 && y % 50 == 40));
        return sr_image_create_rgba(px.data(), 4, 256, 16, false, 1);
    };
    SrImage *full = even(255, 255), *zero = even(0, 0), *half = even(128, 128), *fade = even(0, 255), *rounded = even(0, 255, true);
    for (const bool behind : {false, true}) {
        SrLayer *root = box({{0, 0}, {200, 300}}, {1, 1, 1, 1}), *page = box({{0, 0}, {200, 300}}, none, root);
        for (int i = 0; i < 10; i++) box({{i * 20. + 4, 0}, {10, 300}}, {i / 10., 0, 1 - i / 10., 1}, page);
        for (int i = 0; i < 4; i++) box({{0, i * 80.}, {200, 12}}, {0, .6, 0, 1}, page);
        SrLayer *l = behind ? box({{0, 0}, {200, 256}}, none, root) : page;
        const double middle[2] = {100, 128};
        if (!behind) sr_layer_set_rect(page, SR_BOUNDS, sr_rect(0, 0, 200, 256)), sr_layer_set(page, SR_POSITION, middle, 2);
        const int prop = behind ? SR_BACKDROP_BLUR_RADIUS : SR_BLUR_RADIUS;
        auto shot = [&](SrImage *mask, double radius, bool frame) {
            sr_layer_set_blur_mask(l, mask);
            sr_layer_set_number(l, (SrLayerProperty)prop, radius);
            if (frame) return render(root, 200, 300, 2);
            SrContext *c = sr_context_create_bitmap(400, 600, 2);
            sr_layer_render(root, c, 0);
            SrImage *i = sr_context_copy_image(c);
            Pixels p = read(i);
            sr_release(i); sr_release(c);
            return p;
        };
        auto worst = [](const Pixels &a, const Pixels &b, int from, int to) {
            int w = 0;
            for (int y = from; y < to; y++) for (int x = 0; x < 400 * 4; x++) w = std::max(w, std::abs(a.v[(y * 400) * 4 + x] - b.v[(y * 400) * 4 + x]));
            return w;
        };
        const Pixels sharp = shot(nullptr, 0, true), wide = shot(nullptr, 16, true), less = shot(nullptr, 16 * 128 / 255., true);
        const Pixels soft = shot(fade, 16, true);
        const int d[] = {worst(shot(zero, 16, true), sharp, 0, 512), worst(shot(full, 16, true), wide, 0, 512), worst(shot(half, 16, true), less, 0, 512),
                         worst(soft, shot(fade, 16, false), 0, 600), worst(soft, sharp, 0, 6), worst(soft, wide, 504, 512), worst(soft, less, 254, 258)};
        CHECK(worst(soft, shot(rounded, 16, true), 0, 600) <= 2);  // a row that differs by a rounding
        printf("blur masks, behind %d:", behind);
        for (int x : d) printf(" %d", x);
        printf("\n");
        CHECK(wide.at(0, 100)[3] == 255 && wide.at(399, 100)[3] == 255);  // solid up to the edge of the screen
        CHECK(d[0] == 0); CHECK(d[1] <= 4); CHECK(d[2] <= 8); CHECK(d[3] <= 3); CHECK(d[4] <= 8); CHECK(d[5] <= 6); CHECK(d[6] <= 8);
        sr_release(root);
    }
    sr_release(full); sr_release(zero); sr_release(half); sr_release(fade); sr_release(rounded);
}
// An even blur of what is behind, next to a Gaussian with the picture's mirror image at its edges.
static void even_backdrop_blur() {
    const int w = 390, h = 300;
    for (const bool upright : {true, false}) for (const double blur : {1., 2., 3.5, 6., 10., 18., 30.}) {
        SrLayer *root = box({{0, 0}, {w / 3., h / 3.}}, {1, 1, 1, 1});
        const int n = upright ? w : h;
        std::vector<double> bars(n, 255);
        for (const auto &[from, to] : {std::pair{0, 21}, {60, 63}, {90, 180}, {240, 270}}) {
            const double a = from / 3., b = (to - from) / 3.;
            box(upright ? SrRect{{a, 0}, {b, h / 3.}} : SrRect{{0, a}, {w / 3., b}}, {0, 0, 0, 1}, root);
            std::fill(bars.begin() + from, bars.begin() + to, 0);
        }
        sr_layer_set_number(box({{0, 0}, {w / 3., h / 3.}}, none, root), SR_BACKDROP_BLUR_RADIUS, blur);
        const Pixels p = render(root, w / 3., h / 3., 3);
        const double sigma = blur * 3;
        int worst = 0;
        for (int i = 0; i < n; i++) {
            double sum = 0, total = 0;
            for (int k = -(int)(4 * sigma); k <= 4 * sigma; k++) {
                int j = ((i + k) % (2 * n) + 2 * n) % (2 * n);
                const double g = std::exp(-.5 * k * k / (sigma * sigma));
                sum += g * bars[j < n ? j : 2 * n - 1 - j], total += g;
            }
            worst = std::max(worst, std::abs((upright ? p.at(i, h / 2) : p.at(w / 2, i))[1] - (int)std::lround(sum / total)));
        }
        printf("even blur behind, %g points, %s: %d\n", blur, upright ? "across" : "down", worst);
        CHECK(worst <= 5);
        sr_release(root);
    }
}
// What is behind a layer, through a saturation and a matrix, held between 0 and 1 after each, with and without a blur.
static void recolored_backdrop() {
    const double none[20] = {1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0}, m[20] = {.5, .5, 0, 0, .1, 0, 2, 0, 0, 0, 0, 0, -1, 0, .9, 0, 0, 0, 1, 0};
    const double color[3] = {.8, .4, .2};
    for (const double opacity : {1., .5}) for (const double blur : {0., 3., 20.}) for (const double sat : {1., 3.}) for (const bool matrix : {false, true}) for (const double radius : {0., 10.}) for (const bool frame : {false, true}) {
        SrLayer *root = box({{0, 0}, {100, 100}}, {color[0], color[1], color[2], 1}), *l = box({{10.5, 20}, {60, 50}}, {0, 0, 0, 0}, root);
        sr_layer_set_number(l, SR_OPACITY, opacity);
        sr_layer_set_number(l, SR_BACKDROP_BLUR_RADIUS, blur);
        sr_layer_set_number(l, SR_BACKDROP_SATURATION, sat);
        sr_layer_set_number(l, SR_CORNER_RADIUS, radius);
        sr_layer_set_number(l, SR_MASKS_TO_BOUNDS, 1);
        if (matrix) sr_layer_set(l, SR_BACKDROP_COLOR_MATRIX, m, 20);
        Pixels p;
        if (frame) p = render(root, 100, 100, 2);
        else {
            SrContext *c = sr_context_create_bitmap(200, 200, 2);
            sr_layer_render(root, c, 0);
            SrImage *i = sr_context_copy_image(c);
            p = read(i);
            sr_release(i); sr_release(c);
        }
        auto held = [](double v) { return std::min(std::max(v, 0.), 1.); };
        const double gray = .2126 * color[0] + .7152 * color[1] + .0722 * color[2], *f = matrix ? m : none;
        double c[3], to[3];
        for (int k = 0; k < 3; k++) c[k] = held(gray + sat * (color[k] - gray));
        for (int k = 0; k < 3; k++) to[k] = held(f[k * 5] * c[0] + f[k * 5 + 1] * c[1] + f[k * 5 + 2] * c[2] + f[k * 5 + 4]);
        int worst = 0, outside = 0;
        for (int k = 0; k < 3; k++) {
            worst = std::max(worst, std::abs(p.at(80, 90)[k] - (int)std::lround(255 * (color[k] + opacity * (to[k] - color[k])))));
            outside = std::max(outside, std::abs(p.at(10, 90)[k] - (int)std::lround(255 * color[k])));
        }
        CHECK(worst <= 3); CHECK(outside == 0); CHECK(p.at(80, 90)[3] == 255);
        if (radius) CHECK(p.at(22, 41)[0] == (int)std::lround(255 * color[0]));
        sr_release(root);
    }
}
// Content that gets blurrier and fainter towards one side, next to the same content with the blur and strength of one row everywhere.
// The surroundings of a solid picture get its shadow once, also in a frame, where they are drawn in pieces around its middle.
static void faded_blur() {
    for (const double opacity : {1., .25}) {
        SrLayer *root = box({{0, 0}, {200, 200}}, {1, 1, 1, 1}), *l = box({{50, 50}, {100, 100}}, {0, 0, 0, 1}, root);
        sr_layer_set_number(l, SR_BLUR_RADIUS, 4);
        sr_layer_set_number(l, SR_OPACITY, opacity);
        SrContext *c = sr_context_create_bitmap(400, 400, 2);
        sr_layer_render(root, c, 0);
        SrImage *i = sr_context_copy_image(c);
        const Pixels plain = read(i), frame = render(root, 200, 200, 2);
        const int want = (int)std::lround(255 * (1 - opacity)), at = (200 * 400 + 200) * 4;
        CHECK(std::abs(plain.v[at] - want) <= 1);
        CHECK(std::abs(frame.v[at] - want) <= 1);
        sr_release(i); sr_release(c); sr_release(root);
    }
}
static void shadow_around_solid() {
    auto draw = [](SrContext *c, double turn, int around) {
        sr_context_set_fill_color(c, {1, 1, 1, 1}); sr_context_fill_rect(c, {{0, 0}, {300, 400}});
        if (around == 1) { sr_context_set_alpha(c, .999); sr_context_begin_layer(c); }
        if (around == 2) sr_context_begin_filter_layer(c, .2, nullptr);
        sr_context_save(c);
        sr_context_concat(c, {turn, 0, 0, turn, 150 * (1 - turn), 200 * (1 - turn)});
        sr_context_set_shadow(c, {0, 0}, 40, {0, 0, 0, .3});
        sr_context_begin_layer(c);
        sr_context_save(c);
        SrPath *path = sr_path_create();
        sr_path_add_rounded_rect(path, {{50, 140}, {200, 120}}, 20, 20);
        sr_context_clip_path(c, path, false);
        sr_context_set_fill_color(c, {0, .7, .8, 1}); sr_context_fill_rect(c, {{40, 130}, {220, 140}});
        sr_context_restore(c);
        sr_context_end_layer(c);
        sr_context_restore(c);
        if (around) sr_context_end_layer(c);
        sr_release(path);
    };
    for (const double turn : {1., 1.13}) {
        std::vector<Pixels> all;
        for (const int around : {0, 1, 2}) {
            SrContext *c = sr_context_create_bitmap(900, 1200, 3), *r = sr_context_create_recording({300, 400});
            draw(c, turn, around), draw(r, turn, around);
            SrPicture *p = sr_context_finish_recording(r);
            SrLayer *root = box({{0, 0}, {300, 400}}, none);
            sr_layer_set_picture(root, p);
            SrImage *i = sr_context_copy_image(c);
            all.push_back(read(i)), all.push_back(render(root, 300, 400, 3));
            sr_release(i); sr_release(root); sr_release(p); sr_release(r); sr_release(c);
        }
        for (const Pixels &one : all) {
            // Half of the shadow falls on the outside of the edge.
            const int edge = (int)(450 - 300 * turn);
            NEAR(one.at(edge - 3, 600)[1], 255 * (1 - .3 * .48), 4);
            for (const int x : {20, 60, 100}) NEAR(one.at(x, 600)[1], all[2].at(x, 600)[1], 2);
        }
    }
}
static void soft_edges() {
    auto content = [](SrContext *c) {
        for (int i = 0; i < 12; i++) { sr_context_set_fill_color(c, {i / 12., .5, 1 - i / 12., 1}); sr_context_fill_rect(c, {{i * 18. + 3, -20}, {9, 340}}); }
        for (int i = 0; i < 9; i++) { sr_context_set_fill_color(c, {0, .3, 0, .8}); sr_context_fill_rect(c, {{0, i * 37. - 9}, {200, 11}}); }
    };
    auto shot = [](bool frame, double scale, auto draw) {
        const int w = (int)(200 * scale), h = (int)(300 * scale);
        SrContext *c = sr_context_create_bitmap(w, h, scale), *r = frame ? sr_context_create_recording({200, 300}) : c;
        draw(r);
        if (frame) {
            SrPicture *p = sr_context_finish_recording(r);
            SrLayer *root = box({{0, 0}, {200, 300}}, none);
            sr_layer_set_picture(root, p);
            const Pixels got = render(root, 200, 300, scale);
            sr_release(root); sr_release(p); sr_release(r); sr_release(c);
            return got;
        }
        SrImage *i = sr_context_copy_image(c);
        const Pixels got = read(i);
        sr_release(i); sr_release(c);
        return got;
    };
    auto white = [](SrContext *c) { sr_context_set_fill_color(c, {1, 1, 1, 1}); sr_context_fill_rect(c, {{0, 0}, {200, 300}}); };
    for (const double scale : {1., 2., 3.}) for (const double wide : {3.5, 30.}) for (const bool down : {true, false}) {
        const SrRect area = {{0, down ? 100. : 0}, {200, 200}};
        const double blurs[] = {0, wide / 2, wide}, strengths[] = {1, .8, .4};
        auto edge = [&](SrContext *c) {
            white(c);
            sr_context_save(c);
            sr_context_clip_rect(c, area);
            sr_context_begin_edge_layer(c, area, down, 120, blurs, strengths, nullptr, 0, 3);
            content(c);
            sr_context_end_layer(c);
            sr_context_restore(c);
        };
        auto even = [&](double blur, double strength) { return shot(false, scale, [&](SrContext *c) {
            white(c);
            sr_context_set_alpha(c, strength);
            sr_context_begin_layer(c);
            sr_context_begin_filter_layer(c, blur, nullptr);
            content(c);
            sr_context_end_layer(c);
            sr_context_end_layer(c);
        }); };
        const Pixels plain = shot(false, scale, edge), framed = shot(true, scale, edge), sharp = even(0, 1), middle = even(wide / 2, .8), full = even(wide, .4);
        const int n = (int)(200 * scale);
        auto worst = [&](const Pixels &a, const Pixels &b, double from, double to) {  // points from the inner side
            int most = 0;
            for (int i = (int)(from * scale); i < (int)(to * scale); i++) {
                const int y = down ? (int)(100 * scale) + i : (int)(200 * scale) - 1 - i;
                for (int x = 0; x < n * 4; x++) most = std::max(most, std::abs(a.v[y * n * 4 + x] - b.v[y * n * 4 + x]));
            }
            return most;
        };
        const int d[] = {worst(plain, framed, -100, 200), worst(plain, shot(false, scale, white), -100, 0), worst(plain, sharp, 0, 1 / scale), worst(plain, middle, 60, 61), worst(plain, full, 121, 200)};
        std::printf("soft edges at %g, blur %g, down %d: %d %d %d %d %d\n", scale, wide, down, d[0], d[1], d[2], d[3], d[4]);
        CHECK(d[0] <= (scale < 3 ? 13 : 2));  // the cells have other places there
        CHECK(d[1] == 0); CHECK(d[2] <= 8); CHECK(d[3] <= 8); CHECK(d[4] <= 4);
    }
    // Nothing in it, and a scaled canvas that is turned over
    const double blur[] = {2}, one[] = {.5};
    // Sideways: sharp at one side, and as wide as an even blur far from it.
    for (const bool right : {true, false}) {
        auto side = [&](SrContext *c) { white(c); sr_context_begin_side_blur_layer(c, {{0, 0}, {200, 300}}, right, 60, 8); content(c); sr_context_end_layer(c); };
        auto even = [&](double blur) { return shot(false, 2, [&](SrContext *c) { white(c); sr_context_begin_filter_layer(c, blur, nullptr); content(c); sr_context_end_layer(c); }); };
        const Pixels got = shot(false, 2, side), sharp = even(0), wide = even(8);
        int most[2] = {0, 0};
        for (int y = 0; y < 600; y++) for (int i = 0; i < 400; i++) for (int k = 0; k < 4; k++) {
            const int x = right ? i : 399 - i, at = (y * 400 + x) * 4 + k;
            if (i < 1) most[0] = std::max(most[0], std::abs(got.v[at] - sharp.v[at]));
            if (i > 122) most[1] = std::max(most[1], std::abs(got.v[at] - wide.v[at]));
        }
        std::printf("blur sideways, right %d: %d %d\n", right, most[0], most[1]);
        CHECK(most[0] <= 3 && most[1] <= 3);
    }
    const Pixels empty = shot(false, 2, [&](SrContext *c) { white(c); sr_context_begin_edge_layer(c, {{0, 0}, {200, 300}}, true, 0, blur, one, nullptr, 0, 1); sr_context_end_layer(c); });
    CHECK(is(empty.at(100, 100), 255, 255, 255));
    const double glow[] = {.3};
    for (const bool glows : {false, true}) for (const bool frame : {false, true}) for (const bool down : {true, false}) {
        const Pixels even = shot(frame, 2, [&](SrContext *c) {
            white(c); sr_context_begin_edge_layer(c, {{0, 0}, {200, 300}}, down, 0, blur, one, glows ? glow : nullptr, 25, 1);
            sr_context_set_fill_color(c, blue); sr_context_fill_rect(c, {{-60, -60}, {320, 420}}); sr_context_end_layer(c);
        });
        const int left = glows ? 51 : 128;
        CHECK(is(even.at(200, 300), left, left, 255)); CHECK(is(even.at(0, 0), left, left, 255)); CHECK(is(even.at(399, 599), left, left, 255));
    }
    // Glass that lies half in the edge looks the same on both sides of the line where the edge begins.
    for (const bool frame : {false, true}) for (const bool down : {true, false}) {
        const SrRect whole = {{0, 0}, {200, 300}}, sharp = {{0, down ? 0. : 150}, {200, 150}}, soft = {{0, down ? 150. : 0}, {200, 150}};
        const double blurs[] = {0, 3}, strengths[] = {1, .5}, glows[] = {0, .3};
        auto pane = [&](SrContext *c) {
            const SrGlassShape shape = {sr_rect(20, 60, 160, 180), 24};
            const SrGlassStyle style = {SR_GLASS_REGULAR, true, none, 0};
            sr_context_fill_glass(c, &shape, 1, &style, 1, nullptr);
        };
        const Pixels got = shot(frame, 2, [&](SrContext *c) {
            sr_context_set_fill_color(c, {.3, .3, .3, 1}); sr_context_fill_rect(c, whole);
            sr_context_save(c); sr_context_clip_rect(c, sharp); pane(c); sr_context_restore(c);
            sr_context_save(c); sr_context_clip_rect(c, soft);
            sr_context_begin_edge_layer(c, soft, down, 100, blurs, strengths, glows, 25, 2); pane(c); sr_context_end_layer(c);
            sr_context_restore(c);
        });
        const int above = got.at(200, 296)[0], below = got.at(200, 303)[0];
        std::printf("glass across a soft edge, frame %d, down %d: %d %d\n", frame, down, above, below);
        CHECK(std::abs(above - below) <= 1); CHECK(above > 85);
        CHECK(is(got.at(10, down ? 590 : 10), 77, 77, 77, 255, 1));  // the page itself stays
        // Over a page that isn't plain, only the page kept from before goes on across the line.
        auto uneven = [&](bool keeps) {
            const Pixels p = shot(frame, 2, [&](SrContext *c) {
                sr_context_set_fill_color(c, {.2, .2, .2, 1}); sr_context_fill_rect(c, whole);
                sr_context_set_fill_color(c, {.6, .6, .6, 1}); sr_context_fill_rect(c, {{0, down ? 150. : 75}, {200, 75}});
                if (keeps) sr_context_keep_page(c, soft, down);
                sr_context_save(c); sr_context_clip_rect(c, sharp); pane(c); sr_context_restore(c);
                sr_context_save(c); sr_context_clip_rect(c, soft);
                sr_context_begin_edge_layer(c, soft, down, 100, blurs, strengths, glows, 25, 2); pane(c); sr_context_end_layer(c);
                sr_context_restore(c);
            });
            const Pixels one = shot(frame, 2, [&](SrContext *c) {
                sr_context_set_fill_color(c, {.2, .2, .2, 1}); sr_context_fill_rect(c, whole);
                sr_context_set_fill_color(c, {.6, .6, .6, 1}); sr_context_fill_rect(c, {{0, down ? 150. : 75}, {200, 75}});
                pane(c);
            });
            int most = 0;
            for (int y = 294; y < 306; y++) most = std::max(most, std::abs(p.at(200, y)[0] - one.at(200, y)[0]));
            return most;
        };
        // What reaches into the edge before it begins is gone, and a material over the glass goes on across the line.
        const Pixels both = shot(frame, 2, [&](SrContext *c) {
            sr_context_set_fill_color(c, {.2, .2, .2, 1}); sr_context_fill_rect(c, whole);
            sr_context_keep_page(c, soft, down);
            const SrRect more = {{0, down ? 0. : 90}, {200, 210}};
            const SrMaterial thin = sr_material_system(SR_MATERIAL_ULTRA_THIN, true);
            SrPath *shape = sr_path_create();
            sr_path_add_rounded_rect(shape, {{20, 60}, {160, 180}}, 24, 24);
            auto card = [&] { pane(c); sr_context_fill_material(c, shape, false, &thin, 1); };
            sr_context_save(c); sr_context_clip_rect(c, more); card(); sr_context_set_fill_color(c, red); sr_context_fill_rect(c, {{0, down ? 155. : 100}, {15, 45}}); sr_context_restore(c);
            sr_context_save(c); sr_context_clip_rect(c, soft);
            sr_context_begin_edge_layer(c, soft, down, 100, blurs, strengths, glows, 25, 2); card(); sr_context_end_layer(c);
            sr_context_restore(c);
            sr_release(shape);
        });
        std::printf("a material on it: %d %d\n", both.at(200, 296)[0], both.at(200, 303)[0]);
        CHECK(std::abs(both.at(200, 296)[0] - both.at(200, 303)[0]) <= 1);
        CHECK(is(both.at(10, down ? 380 : 220), 51, 51, 51, 255, 1));
        const int mirrored = uneven(false), kept = uneven(true);
        std::printf("the same over an uneven page: off by %d, with the page kept %d\n", mirrored, kept);
        CHECK(kept <= 6); CHECK(kept < mirrored);
    }
    // A bar that is pushed out of the picture on one side: the page goes on there, so it has no dark strip.
    for (const double x : {-70., 0., 70.}) for (const double y : {-20., 0., 210.}) for (const bool frame : {false, true}) {
        const Pixels aside = shot(frame, 2, [&](SrContext *c) {
            sr_context_set_fill_color(c, {.8, .8, .8, 1}); sr_context_fill_rect(c, {{0, 0}, {200, 300}});
            SrPath *bar = sr_path_create();
            sr_path_add_rect(bar, {{x, y}, {200, 100}});
            const SrMaterial edge = sr_material_system(SR_MATERIAL_SCROLL_EDGE, false);
            sr_context_fill_material(c, bar, false, &edge, 1);
            sr_release(bar);
        });
        const int left = std::max(0, (int)x * 2), right = std::min(399, 399 + (int)x * 2), top = std::max(0, (int)y * 2), bottom = std::min(599, 199 + (int)y * 2);
        const uint8_t *inside = aside.at((left + right) / 2, (top + bottom) / 2);
        for (int px : {left, right}) for (int py : {top, bottom}) CHECK(is(aside.at(px, py), inside[0], inside[1], inside[2], 255, 1));
    }
    // A glow of the upper half: half as strong at its end, and nothing far away
    const Pixels far = shot(true, 2, [&](SrContext *c) {
        const double none_of_it[] = {0};
        white(c); sr_context_begin_edge_layer(c, {{0, 0}, {200, 300}}, true, 0, blur, none_of_it, one, 20, 1);
        sr_context_set_fill_color(c, blue); sr_context_fill_rect(c, {{0, 0}, {200, 150}}); sr_context_end_layer(c);
    });
    CHECK(is(far.at(200, 100), 128, 128, 255)); CHECK(is(far.at(200, 300), 191, 191, 255, 255, 4)); CHECK(is(far.at(200, 500), 255, 255, 255));
}
// A faint layer with one shape and one text: both fade.
static void faint_text() {
    for (const bool with_line : {false, true}) {
        SrFont *f = sr_font_create("system", 80, 700, false);
        SrTextAttributes a = sr_text_attributes_default();
        a.font = f; a.color = {0, 0, 0, 1};
        SrText *t = sr_text_create();
        sr_text_append(t, "II", 2, &a);
        SrParagraphStyle style = sr_paragraph_style_default();
        SrTextLayout *l = sr_text_layout_create(t, &style);
        SrContext *c = sr_context_create_bitmap(120, 120, 1);
        sr_context_set_fill_color(c, {1, 1, 1, 1}); sr_context_fill_rect(c, {{0, 0}, {120, 120}});
        sr_context_set_alpha(c, .25);
        sr_context_begin_layer(c);
        if (with_line) sr_context_set_fill_color(c, {.2, .2, .2, .12}), sr_context_fill_rect(c, {{110, 0}, {2, 120}});
        sr_context_draw_text(c, l, {5, 5});
        sr_context_end_layer(c);
        SrImage *i = sr_context_copy_image(c);
        const Pixels p = read(i);
        int darkest = 255;
        for (int y = 0; y < 120; y++) for (int x = 0; x < 105; x++) darkest = std::min<int>(darkest, p.at(x, y)[0]);
        NEAR(darkest, 191, 2);
        sr_release(i), sr_release(c), sr_release(l), sr_release(t), sr_release(f);
    }
}
static void outlined_text() {
    auto shot = [](double width, SrSize *size) {
        SrFont *f = sr_font_create("system", 80, 700, false);
        SrTextAttributes a = sr_text_attributes_default();
        a.font = f; a.color = red; a.stroke_width = width; a.stroke_color = blue;
        SrText *t = sr_text_create();
        sr_text_append(t, "II", 2, &a);
        SrParagraphStyle style = sr_paragraph_style_default();
        SrTextLayout *l = sr_text_layout_create(t, &style);
        *size = sr_text_layout_size(l);
        SrContext *c = sr_context_create_bitmap(120, 120, 1);
        sr_context_draw_text(c, l, {5, 5});
        SrImage *i = sr_context_copy_image(c);
        Pixels p = read(i);
        sr_release(i); sr_release(c); sr_release(l); sr_release(t); sr_release(f);
        return p;
    };
    auto count = [](const Pixels &p, int channel) { int n = 0; for (size_t i = 0; i < p.v.size(); i += 4) n += p.v[i + 3] > 200 && p.v[i + channel] > 200; return n; };
    SrSize plain, only, both;
    const Pixels a = shot(0, &plain), b = shot(4, &only), c = shot(-4, &both);
    CHECK(plain.width == only.width && plain.width == both.width && plain.height == only.height);
    CHECK(count(a, 0) > 300 && count(a, 2) == 0);
    CHECK(count(b, 0) == 0 && count(b, 2) > 100);
    CHECK(count(c, 0) > 100 && count(c, 0) < count(a, 0) && count(c, 2) == count(b, 2));
}
// A long text is laid out paragraph by paragraph, and the ones that stay the same are used again. Each has to look as if it were alone.
static void long_texts() {
    uint32_t seed = 11;
    auto next = [&](int n) { seed = seed * 1664525 + 1013904223; return (int)((seed >> 8) % (uint32_t)n); };
    SrFont *fonts[] = {sr_font_create("system", 17, 400, false), sr_font_create("system", 17, 700, false), sr_font_create("system", 24, 400, true)};
    struct Part { std::string s; SrTextAttributes a; };
    auto part = [&] {
        static const char *words[] = {"walk ", "orchard ", "a sandwich, ", "12:45 ", "\xF0\x9F\x98\x80 ", "better ", "\xCE\xB1\xCE\xB2\xCE\xB3 ", "\xD9\x85\xD8\xB1 ", "extraordinarily "};
        Part p{{}, sr_text_attributes_default()};
        for (int k = next(14); k >= 0; k--) p.s += words[next(9)];
        p.a.font = fonts[next(5) ? next(2) : 2];
        if (!next(4)) p.a.color = blue;
        if (!next(5)) p.a.underline = SR_LINE_SINGLE;
        if (!next(6)) p.a.baseline_offset = 5;
        if (!next(6)) p.a.background = {1, 1, 0, 1};
        if (!next(9)) p.a.stroke_width = 3;
        return p;
    };
    using Paragraph = std::vector<Part>;
    auto paragraph = [&] { Paragraph p; if (next(6)) for (int k = next(5); k >= 0; k--) p.push_back(part()); return p; };
    std::vector<Paragraph> all;
    for (int i = 0; i < 60; i++) all.push_back(paragraph());
    auto lay = [&](size_t from, size_t to, int limit = 0) {
        SrText *t = sr_text_create();
        for (size_t i = from; i < to; i++) {
            for (auto &p : all[i]) sr_text_append(t, p.s.data(), p.s.size(), &p.a);
            SrTextAttributes plain = sr_text_attributes_default();
            plain.font = all[i].empty() ? fonts[0] : all[i].back().a.font;
            if (i + 1 < all.size()) sr_text_append(t, "\n", 1, &plain);
        }
        SrParagraphStyle style = sr_paragraph_style_default();
        style.max_width = 300;
        style.max_lines = limit;
        SrTextLayout *l = sr_text_layout_create(t, &style);
        sr_release(t);
        return l;
    };
    for (int round = 0; round < 6; round++) {
        SrTextLayout *whole = lay(0, all.size());
        {   // a limit that the text just keeps to changes nothing, and one line less cuts it off
            const int lines = sr_text_layout_line_count(whole);
            SrTextLayout *fits = lay(0, all.size(), lines), *cut = lay(0, all.size(), lines - 1);
            const SrSize a = sr_text_layout_size(whole), b = sr_text_layout_size(fits);
            CHECK(sr_text_layout_line_count(fits) == lines && !sr_text_layout_is_truncated(fits) && a.width == b.width && a.height == b.height);
            CHECK(sr_text_layout_line_count(cut) == lines - 1 && sr_text_layout_is_truncated(cut));
            sr_release(fits), sr_release(cut);
        }
        std::vector<SrTextLayout *> alone;
        std::vector<double> tops;
        int line = 0, wrong = 0;
        int64_t start = 0;
        for (size_t i = 0; i < all.size(); i++) {
            SrTextLayout *l = lay(i, i + 1);
            SrTextLine a, b;
            int64_t end = start;
            const int count = sr_text_layout_line_count(l) - (i + 1 < all.size());  // without the empty line after the newline
            for (int k = 0; k < count; k++) {
                if (!sr_text_layout_line(l, k, &a) || !sr_text_layout_line(whole, line++, &b)) { wrong++; continue; }
                if (!k) tops.push_back(b.rect.origin.y);
                wrong += a.range.location + start != b.range.location || a.range.length != b.range.length || std::fabs(a.rect.size.width - b.rect.size.width) > 1e-3 || std::fabs(a.rect.origin.x - b.rect.origin.x) > 1e-3 ||
                         std::fabs(a.rect.size.height - b.rect.size.height) > 1e-6 || std::fabs(a.rect.origin.y + tops.back() - b.rect.origin.y) > 1e-6 || std::fabs(a.baseline + tops.back() - b.baseline) > 1e-6;
                end = start + a.range.location + a.range.length;
            }
            if (count < 1) tops.push_back(0);
            start = end;
            alone.push_back(l);
        }
        CHECK(!wrong);
        CHECK(line == sr_text_layout_line_count(whole));
        auto shot = [&](const auto &draw) { SrContext *c = sr_context_create_bitmap(320, 1500, 2); sr_context_set_fill_color(c, {1, 1, 1, 1}); sr_context_fill_rect(c, {{0, 0}, {320, 1500}}); sr_context_translate(c, 5, -300 * round); draw(c); SrImage *i = sr_context_copy_image(c); Pixels p = read(i); sr_release(i); sr_release(c); return p; };
        const Pixels one = shot([&](SrContext *c) { sr_context_draw_text(c, whole, {0, 0}); });
        const Pixels many = shot([&](SrContext *c) { for (size_t i = 0; i < alone.size(); i++) sr_context_draw_text(c, alone[i], {0, tops[i]}); });
        int most = 0;
        for (size_t i = 0; i < one.v.size(); i++) most = std::max(most, std::abs(one.v[i] - many.v[i]));
        CHECK(most <= 1);  // edges of backgrounds between two pixels
        for (auto *l : alone) sr_release(l);
        sr_release(whole);
        // Somebody types, deletes a paragraph and adds one.
        all[(size_t)next(60)] = paragraph();
        if (auto &p = all[(size_t)next(60)]; !p.empty()) p[0].s += "e";
        std::swap(all[(size_t)next(60)], all[(size_t)next(60)]);
    }
    for (auto *f : fonts) sr_release(f);
}
static void far_corners() {
    // Strokes with corners far outside the picture look like the same lines cut off near it.
    uint32_t seed = 7;
    auto next = [&] { seed = seed * 1664525 + 1013904223; return (seed >> 8) / 16777216.; };
    for (const double far : {3000., 7000., 9000., 11000., 14000., 40000.}) for (int round = 0; round < 12; round++) {
        SrPath *whole = sr_path_create(), *cut = sr_path_create();
        SrPoint before{};
        for (int i = 0; i < 12; i++) {
            const double a = next() * 2 * M_PI, r = i % 3 ? far * (.8 + .2 * next()) : 100 * next();
            const SrPoint p = {150 + r * std::cos(a), 150 + r * std::sin(a)};
            if (!i) sr_path_move(whole, p.x, p.y); else sr_path_line(whole, p.x, p.y);
            if (i) {
                const double d[2] = {p.x - before.x, p.y - before.y}, s[2] = {before.x, before.y};
                double from = 0, to = 1;
                for (int k = 0; k < 2; k++) {
                    const double t0 = (-500 - s[k]) / d[k], t1 = (800 - s[k]) / d[k];
                    from = std::max(from, std::min(t0, t1)), to = std::min(to, std::max(t0, t1));
                }
                if (from < to) sr_path_move(cut, s[0] + from * d[0], s[1] + from * d[1]), sr_path_line(cut, s[0] + to * d[0], s[1] + to * d[1]);
            }
            before = p;
        }
        Pixels got[2];
        for (int k = 0; k < 2; k++) {
            SrContext *c = sr_context_create_bitmap(300, 300, 1);
            sr_context_set_line_width(c, 4);
            sr_context_draw_path(c, k ? cut : whole, SR_DRAW_STROKE);
            SrImage *i = sr_context_copy_image(c);
            got[k] = read(i);
            sr_release(i); sr_release(c);
        }
        int wrong = 0;
        for (size_t i = 3; i < got[0].v.size(); i += 4) wrong += std::abs(got[0].v[i] - got[1].v[i]) > 128;
        CHECK(wrong < 100);  // the corners in sight differ, because only one line has them
        sr_release(whole); sr_release(cut);
    }
}
static void anchors_in_front() {
    SrLayer *root = box({{0, 0}, {200, 100}}, none), *l = box({{50, 0}, {100, 100}}, red, root);
    const double quarter[16] = {0, 0, -1, 0, 0, 1, 0, 0, 1, 0, 0, 0, 0, 0, 0, 1};  // around the vertical axis
    sr_layer_set(l, SR_TRANSFORM, quarter, 16);
    SrPoint q;
    CHECK(sr_layer_convert_point(l, root, {50, 50}, NAN, &q)); NEAR(q.x, 100, 1e-3);
    sr_layer_set_number(l, SR_ANCHOR_Z, 30);
    CHECK(sr_layer_convert_point(l, root, {50, 50}, NAN, &q)); NEAR(q.x, 70, 1e-3); NEAR(q.y, 50, 1e-3);
    sr_release(root);
}
// Apps ask for iOS's own fonts by name and expect to get one.
// SF Mono never joins two signs into one, as our stand-in would: the first of "!=" looks like that of "!x".
static void mono_signs() {
    SrFont *f = sr_font_create("system-mono", 20, 400, false);
    SrTextAttributes a = sr_text_attributes_default();
    a.font = f;
    SrContext *c[2];
    double cell = 0;
    for (int i = 0; i < 2; i++) {
        SrText *t = sr_text_create();
        sr_text_append(t, i ? "!x" : "!=", 2, &a);
        SrParagraphStyle st = sr_paragraph_style_default();
        SrTextLayout *l = sr_text_layout_create(t, &st);
        cell = sr_text_layout_size(l).width / 2;
        c[i] = sr_context_create_bitmap(40, 40, 2);
        sr_context_draw_text(c[i], l, SrPoint{0, 0});
        sr_release(l); sr_release(t);
    }
    bool same = true;
    std::vector<uint8_t> px[2];
    for (int i = 0; i < 2; i++) { px[i].resize(80 * 80 * 4); SrImage *o = sr_context_copy_image(c[i]); sr_image_read_rgba(o, px[i].data(), 320, true); sr_release(o); }
    for (int y = 0; y < 80; y++) same = same && !std::memcmp(&px[0][y * 320], &px[1][y * 320], ((size_t)(cell * 2) - 1) * 4);
    CHECK(same);
    sr_release(c[0]); sr_release(c[1]); sr_release(f);
}
static void ios_font_names() {
    auto check = [](const char *name, double weight, bool italic) {
        SrFont *f = sr_font_create_postscript(name, 12);
        CHECK(f && sr_font_weight(f) == weight && sr_font_is_italic(f) == italic);
        if (f) sr_release(f);
    };
    check("AvenirNext-Regular", 400, false); check("HelveticaNeue", 400, false); check("HelveticaNeue-CondensedBold", 700, false);
    check("HelveticaNeue-UltraLightItalic", 100, true); check("AvenirNext-DemiBoldItalic", 600, true); check("Arial-BoldItalicMT", 700, true);
    check("TimesNewRomanPSMT", 400, false); check("ArialRoundedMTBold", 700, false); check("Menlo-Regular", 400, false);
    check("Damascus", 400, false); check("DamascusBold", 700, false); check("HiraMinProN-W6", 600, false); check("KohinoorBangla-Semibold", 600, false);
    // Weights inside one variable font go by the names that the file gives them.
    if (SrFont *thin = sr_font_create_postscript("NotoSansCJKjp-Thin", 12)) {
        SrFont *bold = sr_font_create_postscript("NotoSansCJKjp-Bold", 12);
        CHECK(bold && sr_font_weight(bold) > sr_font_weight(thin));
        sr_release(bold); sr_release(thin);
    }
    CHECK(!sr_font_create_postscript("HelveticaNeue-Bouncy", 12) && !sr_font_create_postscript("Lobster-Regular", 12) && !sr_font_create_postscript("System", 12));
}
// Pages over pages: what something solid hides isn't drawn, and a page in a round clip isn't copied. Neither may show.
static void covered() {
    const int w = 600, h = 900;
    uint32_t seed = 7;
    auto any = [&](double from, double to) { seed = seed * 1664525 + 1013904223; return from + (to - from) * (seed >> 8) / 16777216.; };
    int most = 0;
    for (int scene = 0; scene < 60; scene++) {
        std::vector<uint8_t> pixels[2];
        const uint32_t start = seed = 7919 * (scene + 1);
        for (int direct = 0; direct < 2; direct++) {
            seed = start;
            pixels[direct].resize(w * h * 4);
            SrContext *c = direct ? sr_context_create_bitmap_on(pixels[1].data(), w, h, w * 4, SR_PIXELS_RGBA, 2) : sr_context_create_bitmap(w, h, 2);
            auto color = [&](double solid) { return sr_rgba(any(0, 1), any(0, 1), any(0, 1), any(0, 1) < solid ? 1 : .5); };
            auto place = [&] {  // often the whole width or height, sometimes between pixels
                const double x = any(0, 1) < .4 ? 0 : any(-40, 200), y = any(0, 1) < .4 ? 0 : any(-40, 300);
                const SrRect r = sr_rect(x, y, any(0, 1) < .4 ? 400 : any(80, 300), any(0, 1) < .4 ? 500 : any(100, 450));
                return any(0, 1) < .5 ? sr_rect(std::round(r.origin.x), std::round(r.origin.y), std::round(r.size.width), std::round(r.size.height)) : r;
            };
            for (int step = 0; step < 7; step++) {
                sr_context_save(c);
                if (any(0, 1) < .2) sr_context_clip_rect(c, place());
                const SrRect r = place();
                const int kind = (int)any(0, 5);
                SrPath *round = sr_path_create(), *plain = sr_path_create();
                const double corner = any(5, 60);
                sr_path_add_rounded_rect(round, r, corner, corner);
                sr_path_add_rect(plain, r);
                sr_context_set_fill_color(c, color(.7));
                if (kind == 0) sr_context_fill_rect(c, r);
                if (kind == 1) sr_context_set_blend_mode(c, any(0, 1) < .3 ? SR_BLEND_COPY : SR_BLEND_NORMAL), sr_context_draw_path(c, plain, SR_DRAW_FILL);
                if (kind == 2) {  // an outline, blurred
                    sr_context_begin_filter_layer(c, any(1, 9), nullptr);
                    sr_context_set_stroke_color(c, color(1));
                    sr_context_draw_path(c, round, SR_DRAW_STROKE);
                    sr_context_end_layer(c);
                }
                if (kind >= 3) {  // a page with round corners and a shadow, with a bar that blurs what is behind it
                    sr_context_set_shadow(c, {any(-9, 9), any(-9, 9)}, any(2, 30), {0, 0, 0, .5});
                    sr_context_begin_layer(c);
                    sr_context_set_shadow(c, {0, 0}, 0, {0, 0, 0, 0});
                    sr_context_clip_path(c, round, false);
                    if (kind == 4) sr_context_begin_layer(c);
                    sr_context_fill_rect(c, r);
                    SrMaterial thin = sr_material_system(SR_MATERIAL_THIN, false);
                    SrPath *bar = sr_path_create();
                    sr_path_add_rect(bar, sr_rect(0, any(0, 300), 300, 60));
                    sr_context_fill_material(c, bar, false, &thin, 1);
                    sr_release(bar);
                    sr_context_set_fill_color(c, color(.7));
                    sr_context_fill_rect(c, place());
                    if (kind == 4) sr_context_end_layer(c);
                    sr_context_end_layer(c);
                }
                sr_release(round);
                sr_release(plain);
                sr_context_restore(c);
            }
            if (!direct) {
                SrImage *i = sr_context_copy_image(c);
                sr_image_read_rgba(i, pixels[0].data(), w * 4, true);
                sr_release(i);
            }
            sr_release(c);
        }
        // A few pixels of a smoothed corner over a shadow come out differently, since the direct way draws both in one go.
        int other = 0;
        for (size_t i = 0; i < pixels[0].size(); i++) other += std::abs(pixels[0][i] - pixels[1][i]) > 4;
        most = std::max(most, other);
        if (other > 500) std::printf("covered: scene %d has %d other values\n", scene, other);
        CHECK(other <= 500);
    }
    std::printf("covered: at most %d of %d values differ by more than 4\n", most, w * h * 4);
}
// Pictures between two rows of pixels, and stretched parts with one color per row: frames work out whole rows at once.
static void pictures_by_rows() {
    const int w = 600, h = 500;  // large enough for strips
    uint32_t seed = 11;
    auto any = [&](double from, double to) { seed = seed * 1664525 + 1013904223; return from + (to - from) * (seed >> 8) / 16777216.; };
    int most = 0;
    for (int scene = 0; scene < 120; scene++) {
        std::vector<uint8_t> px, pixels[2];
        seed = 104729 * (scene + 1);
        const bool clear = scene % 3 != 0;
        for (int i = 0; i < 24 * 30; i++) {
            const int a = clear ? (int)any(0, 256) : 255;
            for (int k = 0; k < 3; k++) px.push_back((uint8_t)any(0, a));
            px.push_back((uint8_t)a);
        }
        for (int y = 0; y < 30; y++) for (int x = 10; x < 13; x++) std::memcpy(&px[(size_t)(y * 24 + x) * 4], &px[(size_t)(y * 24 + 10) * 4], 4);  // the part that stretches
        if (scene % 4 == 1) for (int y = 9; y < 12; y++) std::memset(&px[(size_t)(y * 24 + 10) * 4], 0, 12);  // nothing in the middle, as in an outline
        SrImage *i = sr_image_create_rgba(px.data(), 24, 30, 24 * 4, true, 1);
        std::vector<uint8_t> other(px.size());
        if (scene % 5 == 2) {  // red and blue the other way round
            SrContext *c = sr_context_create_bitmap_on(other.data(), 24, 30, 24 * 4, SR_PIXELS_BGRA, 1);
            sr_context_draw_image(c, i, sr_rect(0, 0, 24, 30));
            sr_release(i);
            i = sr_context_copy_image(c);
            sr_release(c);
        }
        const bool anywhere = scene >= 60;  // between columns too, stretched, and tinted
        const uint32_t start = seed;
        for (int direct = 0; direct < 2; direct++) {
            seed = start;
            pixels[direct].resize(w * h * 4);
            SrContext *c = direct ? sr_context_create_bitmap_on(pixels[1].data(), w, h, w * 4, SR_PIXELS_RGBA, 1) : sr_context_create_bitmap(w, h, 1);
            sr_context_set_fill_color(c, sr_rgba(.9, .8, .3, 1));
            sr_context_fill_rect(c, sr_rect(0, 0, w, h));
            for (int step = 0; step < 16; step++) {
                sr_context_save(c);
                if (any(0, 1) < .3) {
                    SrPath *round = sr_path_create();
                    sr_path_add_rounded_rect(round, sr_rect(any(0, 200), any(0, 200), 300, 250), 30, 30);
                    sr_context_clip_path(c, round, false);
                    sr_release(round);
                }
                if (any(0, 1) < .3) sr_context_set_alpha(c, any(.2, 1));
                const double x = anywhere ? any(-20, 450) : std::floor(any(-20, 450)), y = any(-20, 450);
                if (anywhere) {
                    const double kind = any(0, 1), across = any(24, 90), down = any(30, 130);
                    const SrRect r = kind < .3 ? sr_rect(x, y, 24, 30) : kind < .4 ? sr_rect(std::floor(x), std::floor(y), 24, 30) : sr_rect(x, y, across, down);
                    if (step % 3) sr_context_draw_image(c, i, r);
                    else sr_context_draw_image_tinted(c, i, r, sr_rgba(any(0, 1), any(0, 1), any(0, 1), any(.3, 1)));
                } else if (any(0, 1) < .4) sr_context_draw_image(c, i, sr_rect(x, y, 24, 30));
                else sr_context_draw_image_nine(c, i, 12, 10, 15, 11, sr_rect(x, y, std::floor(any(30, 200)), any(35, 120)));
                sr_context_restore(c);
            }
            if (!direct) {
                SrImage *made = sr_context_copy_image(c);
                sr_image_read_rgba(made, pixels[0].data(), w * 4, true);
                sr_release(made);
            }
            sr_release(c);
        }
        sr_release(i);
        int far = 0;
        for (size_t k = 0; k < pixels[0].size(); k++) far = std::max(far, std::abs(pixels[0][k] - pixels[1][k]));
        most = std::max(most, far);
    }
    std::printf("pictures by rows: at most %d levels from the usual way\n", most);
    CHECK(most <= 4);
}
// Frames on memory that the caller gives, with rows that are longer than the picture and rubbish in it from before.
// Frames drawn on the engine's thread, while the layers already change for the next ones.
static void drawn_later() {
    const SrColor white = sr_rgba(1, 1, 1, 1);
    const int w = 600, h = 800, n = 24;
    SrPath *dot = sr_path_create();
    sr_path_add_ellipse(dot, sr_rect(0, 0, 90, 60));
    struct Scene { SrLayer *root, *card, *lens; } a, b;
    for (Scene *s : {&a, &b}) {
        s->root = box(sr_rect(0, 0, 300, 400), white);
        for (int i = 0; i < 8; i++) box(sr_rect(0, i * 50, 300, 25), sr_rgba(i / 8.0, 0.4, 1 - i / 8.0, 1), s->root);
        s->card = box(sr_rect(20, 30, 100, 80), sr_rgba(1, 0, 0, 0.5), s->root);
        sr_layer_set_number(s->card, SR_SHADOW_OPACITY, 0.5), sr_layer_set_number(s->card, SR_SHADOW_RADIUS, 12);
        s->lens = glass(sr_rect(60, 90, 200, 80), 30, SR_GLASS_REGULAR, s->root);
    }
    auto change = [&](Scene &s, int i) {
        sr_layer_set_frame(s.card, sr_rect(20 + i * 5, 30 + i * 3, 100 + i, 80));
        sr_layer_set_number(s.lens, SR_OPACITY, 1 - i * 0.02);
        SrLayer *extra = box(sr_rect(i * 9, 200, 40, 40), sr_rgba(0, 0, 0, 0.3), s.root);  // gone before it is drawn
        return extra;
    };
    static std::atomic<int> done;
    done = 0;
    SrSurface *later = sr_surface_create(300, 400, 2), *plain = sr_surface_create(300, 400, 2);
    std::vector<std::vector<uint8_t>> memory(n, std::vector<uint8_t>(w * h * 4)), of_context = memory;
    for (int i = 0; i < n; i++) {
        SrLayer *extra = change(a, i);
        CHECK(sr_surface_set_pixels(later, memory[i].data(), w * 4));
        CHECK(sr_surface_render_start(later, a.root, 0, white, [](void *user) { ((std::atomic<int> *)user)->fetch_add(1); }, &done));
        CHECK(sr_layer_glass_luminance(a.root) == -1);
        sr_layer_glass_luminance(a.lens);
        sr_layer_remove_from_parent(extra);
        // A context that is released before its pixels are there
        SrContext *c = sr_context_create_later_on(of_context[i].data(), w, h, w * 4, 2);
        sr_context_set_fill_color(c, sr_rgba(0, 0.5, 0, 1));
        sr_context_set_alpha(c, 0.5);
        sr_context_begin_layer(c);
        sr_context_translate(c, i, 0);
        sr_context_draw_path(c, dot, SR_DRAW_FILL);
        sr_context_draw_start(c, [](void *user) { ((std::atomic<int> *)user)->fetch_add(1); }, &done);
        sr_context_draw_path(c, dot, SR_DRAW_FILL);  // too late, so it does nothing
        sr_release(c);
    }
    sr_drawing_wait();
    CHECK(done == 2 * n);
    for (int i = 0; i < n; i++) {
        SrLayer *extra = change(b, i);
        CHECK(sr_surface_render(plain, b.root, 0, white));
        SrImage *image = sr_surface_copy_image(plain);
        CHECK(read(image).v == memory[i]);
        sr_release(image);
        sr_layer_remove_from_parent(extra);
        std::vector<uint8_t> now(w * h * 4);
        SrContext *c = sr_context_create_frame_on(now.data(), w, h, w * 4, 2);
        sr_context_set_fill_color(c, sr_rgba(0, 0.5, 0, 1));
        sr_context_set_alpha(c, 0.5);
        sr_context_begin_layer(c);
        sr_context_translate(c, i, 0);
        sr_context_draw_path(c, dot, SR_DRAW_FILL);
        sr_context_end_layer(c);
        sr_context_flush(c);
        CHECK(now == of_context[i]);
        sr_release(c);
    }
    CHECK(sr_layer_glass_luminance(a.lens) == sr_layer_glass_luminance(b.lens));
    // The last pixels can be read right away, and once nothing changes, there is nothing to start.
    sr_surface_render_start(later, a.root, 0, white, nullptr, nullptr);
    sr_surface_render(plain, b.root, 0, white);
    SrImage *x = sr_surface_copy_image(later), *y = sr_surface_copy_image(plain);
    CHECK(read(x).v == read(y).v);
    int more = 0;
    while (more < 5 && sr_surface_render_start(later, a.root, 0, white, nullptr, nullptr)) more++;
    CHECK(more < 2);
    CHECK(!sr_context_create_later_on(nullptr, w, h, w * 4, 2));
    for (void *o : {(void *)x, (void *)y, (void *)later, (void *)plain, (void *)a.root, (void *)b.root, (void *)dot}) sr_release(o);
}
// Frames that go into the same few buffers again draw only the rows that changed. They have to look like whole ones.
// A card with a shadow that changes its size a little in every frame is drawn from one picture, and exactly once it rests.
static void cards_that_shrink() {
    const int w = 500, h = 500;
    auto draw = [&](SrContext *c, double scale, double y) {
        sr_context_set_fill_color(c, sr_rgba(.9, .9, 1, 1));
        sr_context_fill_rect(c, sr_rect(0, 0, w, h));
        sr_context_translate(c, w / 2., y);
        sr_context_scale(c, scale, scale);
        sr_context_set_view_shadow(c, {0, 6}, 20, sr_rgba(0, 0, 0, .4));
        sr_context_begin_layer(c);
        SrPath *round = sr_path_create();
        sr_path_add_rounded_rect(round, sr_rect(-200, -130, 400, 260), 24, 24);
        sr_context_clip_path(c, round, false);
        const SrColor colors[] = {sr_rgba(.1, .2, .4, 1), sr_rgba(.4, .7, .9, 1)};
        sr_context_draw_gradient(c, SR_GRADIENT_LINEAR, colors, nullptr, 2, {-200, 0}, 0, {200, 0}, 0, 3);
        sr_context_set_fill_color(c, sr_rgba(1, 1, 1, 1));
        sr_context_fill_rect(c, sr_rect(-200, 20, 400, 110));
        sr_context_set_fill_color(c, sr_rgba(.8, .1, .1, 1));
        SrPath *dot = sr_path_create();
        sr_path_add_ellipse(dot, sr_rect(60, -90, 80, 80));
        sr_context_draw_path(c, dot, SR_DRAW_FILL);
        sr_release(dot);
        sr_release(round);
        sr_context_end_layer(c);
    };
    std::vector<uint8_t> now(w * h * 4), exact(w * h * 4);
    double most = 0;
    int rest = 0;
    for (int i = 0; i < 24; i++) {
        const int step = std::min(i, 18);  // then it rests
        const double scale = 1 - step * .012, y = 250.3 - step * 1.7;
        SrContext *c = sr_context_create_later_on(now.data(), w, h, w * 4, 1);
        draw(c, scale, y);
        sr_context_draw_start(c, nullptr, nullptr);
        sr_release(c);
        sr_drawing_wait();
        // at the same place without a frame, so that nothing is kept
        c = sr_context_create_bitmap_on(exact.data(), w, h, w * 4, SR_PIXELS_RGBA, 1);
        draw(c, scale, y);
        sr_context_flush(c);
        sr_release(c);
        double sum = 0;
        int worst = 0;
        for (size_t k = 0; k < now.size(); k++) { const int d = std::abs(now[k] - exact[k]); sum += d, worst = std::max(worst, d); }
        most = std::max(most, sum / (double)now.size());
        if (i >= 21) rest = std::max(rest, worst);
    }
    std::printf("cards that shrink: %.2f of 255 from the exact picture on average, at rest at most %d\n", most, rest);
    CHECK(most < .6);
    CHECK(rest <= 4);
}
static void only_what_changed() {
    const int w = 400, h = 1500, buffers = 3;
    const SrColor white = sr_rgba(1, 1, 1, 1);
    struct Thing { int kind; double x, y, w, h, tone; SrGlassCache *cache[2]; };
    SrImage *photo;
    {
        SrContext *c = sr_context_create_bitmap(90, 70, 1);
        for (int i = 0; i < 9; i++) sr_context_set_fill_color(c, sr_rgba(i / 9., .4, 1 - i / 9., 1)), sr_context_fill_rect(c, sr_rect(i * 10, i * 3, 10, 50));
        photo = sr_context_copy_image(c);
        sr_release(c);
    }
    SrFont *font = sr_font_create("system", 17, 400, false);
    SrTextAttributes look = sr_text_attributes_default();
    look.font = font;
    SrText *text = sr_text_create();
    sr_text_append(text, "What changed?", 13, &look);
    SrTextLayout *line = sr_text_layout_create(text, nullptr);
    uint32_t seed = 11;
    auto any = [&](double from, double to) { seed = seed * 1664525 + 1013904223; return from + (to - from) * (seed >> 8) / 16777216.; };
    constexpr int kinds = 14;
    auto draw = [&](SrContext *c, const std::vector<Thing> &things, int which) {
        sr_context_set_fill_color(c, white);
        sr_context_fill_rect(c, sr_rect(0, 0, w / 2., h / 2.));
        for (const Thing &t : things) {
            const SrRect r = sr_rect(t.x, t.y, t.w, t.h);
            SrPath *round = sr_path_create();
            sr_path_add_rounded_rect(round, r, 9, 9);
            sr_context_save(c);
            sr_context_set_fill_color(c, sr_rgba(t.tone, .5, 1 - t.tone, 1));
            auto two = [&] {
                sr_context_fill_rect(c, r);
                sr_context_set_fill_color(c, sr_rgba(0, t.tone, 0, .7));
                sr_context_fill_rect(c, sr_rect(t.x + 10, t.y + 5, t.w, t.h));
            };
            switch (t.kind) {
            case 0: sr_context_fill_rect(c, r); break;
            case 1: sr_context_set_shadow(c, {0, 40 * t.tone}, 30, sr_rgba(0, 0, 0, .5)); sr_context_draw_path(c, round, SR_DRAW_FILL); break;
            case 2: sr_context_draw_text(c, line, {std::floor(t.x), std::floor(t.y)}); break;
            case 3: sr_context_draw_image(c, photo, sr_rect(std::floor(t.x), std::floor(t.y), 45, 35)); break;
            case 4: sr_context_set_alpha(c, .5); sr_context_begin_layer(c); two(); sr_context_end_layer(c); break;
            case 5: sr_context_clip_path(c, round, false); two(); break;
            case 6: case 7: {
                const SrGlassShape shape = {r, 14, 0, 0, 0, 0, SR_CORNER_CIRCULAR};
                const SrGlassStyle style = {t.kind == 6 ? SR_GLASS_REGULAR : SR_GLASS_CLEAR, false, sr_rgba(0, 0, 0, 0), 0, SR_GLASS_WITH_LIGHT};
                sr_context_fill_glass(c, &shape, 1, &style, 1, t.cache[which]);
                break;
            }
            case 8: { const SrMaterial m = sr_material_system(SR_MATERIAL_THIN, false); sr_context_fill_material(c, round, false, &m, 1); break; }
            case 9: sr_context_begin_filter_layer(c, 12, nullptr); two(); sr_context_end_layer(c); break;
            case 10: {
                const double blurs[] = {0, 5}, strengths[] = {1, .5};
                sr_context_clip_rect(c, r);
                sr_context_begin_edge_layer(c, r, true, 40, blurs, strengths, nullptr, 0, 2); two(); sr_context_end_layer(c);
                break;
            }
            case 11: sr_context_set_blend_mode(c, SR_BLEND_MULTIPLY); sr_context_begin_layer(c); two(); sr_context_end_layer(c); break;
            case 12: {
                const SrColor colors[] = {sr_rgba(1, t.tone, 0, 1), sr_rgba(0, 0, 1, .2)};
                sr_context_translate(c, t.x, t.y); sr_context_rotate(c, t.tone); sr_context_clip_rect(c, sr_rect(0, 0, t.w, t.h));
                sr_context_draw_gradient(c, SR_GRADIENT_LINEAR, colors, nullptr, 2, {0, 0}, 0, {t.w, t.h}, 0, 3);
                break;
            }
            case 13: {  // a shader effect with the same numbers, or others
                const float amount = (float)t.tone;
                const SrShaderArgument a = {SR_SHADER_FLOATS, &amount, 1};
                SrShader *s = sr_shader_create(EFFECTS, "swapped", &a, 1);
                sr_context_begin_shader_layer(c, s, SR_SHADER_COLOR, r, {0, 0}); two(); sr_context_end_layer(c);
                sr_release(s);
                break;
            }
            }
            sr_context_restore(c);
            sr_release(round);
        }
    };
    int worst = 0;
    for (int page = 0; page < 30; page++) {
        std::vector<Thing> things;
        auto thing = [&] { return Thing{(int)any(0, kinds - .01), any(-20, 150), any(-30, 740), any(20, 150), any(10, 90), any(0, 1), {sr_glass_cache_create(), sr_glass_cache_create()}}; };
        for (int i = 0; i < 14; i++) things.push_back(thing());
        std::vector<std::vector<uint8_t>> memory(buffers, std::vector<uint8_t>(w * h * 4, 77));
        std::vector<uint8_t> whole(w * h * 4);
        for (int frame = 0; frame < 24; frame++) {
            Thing &t = things[(size_t)any(0, (double)things.size() - .01)];
            switch ((int)any(0, 6)) {
            case 0: break;
            case 1: t.y += any(-30, 30); break;
            case 2: t.tone = any(0, 1); break;
            case 3: { Thing n = thing(); std::swap(n, t); sr_release(n.cache[0]), sr_release(n.cache[1]); break; }
            case 4: std::swap(t, things[0]); break;
            case 5: t.h = any(10, 90); break;
            }
            uint8_t *to = memory[(size_t)(frame % buffers)].data();
            sr_pixels_stay(to, (uint64_t)(page + 1));
            SrContext *c = sr_context_create_later_on(to, w, h, w * 4, 2);
            draw(c, things, 0);
            sr_context_draw_start(c, nullptr, nullptr);
            sr_release(c);
            sr_drawing_wait();
            c = sr_context_create_frame_on(whole.data(), w, h, w * 4, 2);
            draw(c, things, 1);
            sr_context_flush(c);
            sr_release(c);
            int most = 0;
            size_t at = 0;
            for (size_t i = 0; i < whole.size(); i++) if (const int d = std::abs(whole[i] - to[i]); d > most) most = d, at = i;
            if (most > 3) std::printf("only what changed: page %d, frame %d: %d at %d %d\n", page, frame, most, (int)(at / 4 % w), (int)(at / 4 / w));
            worst = std::max(worst, most);
        }
        for (Thing &t : things) sr_release(t.cache[0]), sr_release(t.cache[1]);
        for (auto &m : memory) sr_pixels_stay(m.data(), 0);
    }
    CHECK(worst <= 3);
    // Rows that don't change aren't touched, and those that were drawn for another buffer are copied from it.
    std::vector<std::vector<uint8_t>> memory(2, std::vector<uint8_t>(w * h * 4));
    auto shot = [&](int i, double x, bool stays) {
        if (stays) sr_pixels_stay(memory[i].data(), 1);
        SrContext *c = sr_context_create_later_on(memory[i].data(), w, h, w * 4, 2);
        draw(c, {{0, x, 200, 30, 30, .5, {}}, {2, 10, 600, 0, 0, 0, {}}}, 0);
        sr_context_draw_start(c, nullptr, nullptr);
        sr_release(c);
        sr_drawing_wait();
    };
    auto first = [&](int i, int y) -> uint8_t & { return memory[(size_t)i][(size_t)y * w * 4]; };
    shot(0, 10, true), shot(1, 20, true);
    first(0, 0) = first(0, 420) = first(1, 0) = first(1, 420) = 9;
    shot(0, 30, true);  // the marks show that nothing was drawn at the top, but where the square moved
    CHECK(first(0, 0) == 9); CHECK(first(0, 420) == 255);
    first(1, 1400) = 9;
    shot(1, 30, true);
    CHECK(first(1, 0) == 9); CHECK(first(1, 1400) == 9); CHECK(memory[1][420 * w * 4 + 70 * 4] == memory[0][420 * w * 4 + 70 * 4]);
    shot(0, 30, true);
    sr_pixels_stay(memory[1].data(), 2);  // new memory: all is copied from the other
    shot(1, 30, false);
    CHECK(first(1, 1400) == 255); CHECK(first(1, 0) == 9);
    sr_pixels_stay(memory[0].data(), 0), sr_pixels_stay(memory[1].data(), 0);
    shot(1, 30, false);
    CHECK(first(1, 0) == 255);
    for (void *o : {(void *)photo, (void *)line, (void *)text, (void *)font}) sr_release(o);
}
// Large soft shadows count as unchanged too, or a page with one card would be drawn again as long as anything moves.
static void shadows_that_stay() {
    const int w = 600, h = 1400;
    SrLayer *root = box({{0, 0}, {300, 700}}, {1, 1, 1, 1}), *cards[3];
    for (int i = 0; i < 3; i++) {
        cards[i] = box({{40, 30. + i * 230}, {220, 150}}, {.3 * i, .5, .8, 1}, root);
        sr_layer_set_number(cards[i], SR_CORNER_RADIUS, 20);
        sr_layer_set_number(cards[i], SR_SHADOW_OPACITY, .5);
        sr_layer_set_number(cards[i], SR_SHADOW_RADIUS, 12);
        sr_layer_set_point(cards[i], SR_SHADOW_OFFSET, 0, 8);
    }
    SrSurface *s = sr_surface_create(300, 700, 2), *fresh = sr_surface_create(300, 700, 2);
    std::vector<uint8_t> memory(w * h * 4);
    int worst = 0;
    auto draw = [&](int number) {
        sr_pixels_stay(memory.data(), 7);
        CHECK(sr_surface_set_pixels(s, memory.data(), w * 4));
        sr_surface_render_start(s, root, number, sr_rgba(1, 1, 1, 1), nullptr, nullptr);
        sr_drawing_wait();
    };
    // Each change of the last card's shadow shows, and the first card isn't drawn again.
    for (int i = 0; i < 12; i++) {
        if (i % 4 == 1) sr_layer_set_number(cards[2], SR_SHADOW_OPACITY, .2 + i * .05);
        if (i % 4 == 2) sr_layer_set_point(cards[2], SR_SHADOW_OFFSET, i, 8);
        if (i % 4 == 3) sr_layer_set_number(cards[2], SR_SHADOW_RADIUS, 10 + i);
        if (i % 4 == 0) sr_layer_set_color(cards[2], SR_SHADOW_COLOR, sr_rgba(i / 12., 0, 0, 1));
        draw(i);
        sr_surface_set_pixels(fresh, nullptr, 0);
        sr_surface_render(fresh, root, i, sr_rgba(1, 1, 1, 1));
        int64_t row = 0;
        auto *exact = (const uint8_t *)sr_surface_pixels(fresh, &row);
        for (int y = 0; y < h; y++) for (int x = 0; x < w * 4; x++) worst = std::max(worst, std::abs(exact[y * row + x] - memory[(size_t)(y * w * 4 + x)]));
    }
    CHECK(worst <= 3);
    memory[50 * w * 4] = 9;
    sr_layer_set_number(cards[2], SR_SHADOW_OPACITY, .9);
    draw(20);
    CHECK(memory[50 * w * 4] == 9);
    // What moves in a hidden layer needs no new pictures.
    SrLayer *inside = box({{0, 0}, {10, 10}}, {1, 0, 0, 1}, cards[1]);
    const double from = 0, to = 1;
    SrAnimation *blink = sr_animation_create(SR_OPACITY, 1);
    sr_animation_add_keyframe(blink, 0, &from, 1), sr_animation_add_keyframe(blink, 1, &to, 1);
    sr_animation_set_repeat(blink, INFINITY, false);
    sr_layer_add_animation(inside, blink, "blink", 0);
    auto drew = [&](double t) { sr_surface_set_pixels(fresh, nullptr, 0); return sr_surface_render(fresh, root, t, sr_rgba(1, 1, 1, 1)); };
    drew(30);
    CHECK(drew(30.1)); CHECK(drew(30.2));
    sr_layer_set_number(cards[1], SR_HIDDEN, 1);
    CHECK(drew(30.3));
    for (double t : {30.4, 30.5, 30.6}) drew(t);
    CHECK(!drew(30.7));
    sr_layer_set_number(cards[1], SR_HIDDEN, 0);
    CHECK(drew(30.8)); CHECK(drew(30.9));
    sr_release(blink);
    sr_pixels_stay(memory.data(), 0);
    sr_release(s), sr_release(fresh), sr_release(root);
}
// Strips leave out the lines of a shape that are far from them, and begin long lines late. That may not move an edge.
static void long_shapes() {
    const int w = 500, h = 1500;
    uint32_t seed = 5;
    auto any = [&](double from, double to) { seed = seed * 1664525 + 1013904223; return from + (to - from) * (seed >> 8) / 16777216.; };
    int far = 0, drawn = 0;
    for (int scene = 0; scene < 24; scene++) {
        SrPath *path = sr_path_create();
        const int many = scene % 3 == 0 ? 3 : scene % 3 == 1 ? 60 : 1500;
        const double step = many == 1500 ? 60 : 900;
        double x = any(0, 500), y = any(0, 1500);
        for (int i = 0; i < many; i++) {
            if (i % 50 == 0) sr_path_move(path, x, y);
            const double nx = std::clamp(x + any(-step, step), -50., 550.), ny = std::clamp(y + any(-step, step), -200., 1700.);
            if (scene % 2 && i % 4 == 3) sr_path_quad(path, any(0, 500), any(ny, y), nx, ny); else sr_path_line(path, nx, ny);
            if (i % 50 == 49 && scene % 4 < 2) sr_path_close(path);
            x = nx, y = ny;
        }
        std::vector<uint8_t> pixels[2];
        for (int direct = 0; direct < 2; direct++) {
            pixels[direct].resize(w * h * 4);
            SrContext *c = direct ? sr_context_create_bitmap_on(pixels[1].data(), w, h, w * 4, SR_PIXELS_RGBA, 1) : sr_context_create_frame_on(pixels[0].data(), w, h, w * 4, 1);
            sr_context_set_fill_color(c, sr_rgba(0, 0, 1, 1));
            sr_context_set_stroke_color(c, sr_rgba(1, 0, 0, 0.5));
            sr_context_set_line_width(c, 1 + scene % 5);
            sr_context_draw_path(c, path, scene % 6 == 5 && many < 1500 ? SR_DRAW_FILL | SR_DRAW_EVEN_ODD : scene % 6 == 4 ? SR_DRAW_FILL : SR_DRAW_STROKE);
            sr_context_flush(c);
            sr_release(c);
        }
        for (size_t i = 0; i < pixels[0].size(); i++) far += std::abs(pixels[0][i] - pixels[1][i]) > 8, drawn += pixels[1][i] > 0;
        sr_release(path);
    }
    std::printf("long shapes: %d of 72 million values are more than 8 levels from the usual way\n", far);
    CHECK(far < 2000 && drawn > 1000000);  // Skia has two ways, for shapes with few and with many edges per row
}
// Glass and materials that don't need each other's pixels are drawn at the same time. Drawn one by one, they have to look the same.
// Glass and materials on a page with round corners look the same in a frame, on several cores, as drawn straight into a bitmap.
static void reading_in_round_clips() {
    const int w = 600, h = 900;
    for (int slanted = 0; slanted < 2; slanted++) {
        std::vector<uint8_t> pixels[2];
        for (int frame = 0; frame < 2; frame++) {
            pixels[frame].resize(w * h * 4);
            SrContext *c = frame ? sr_context_create_frame_on(pixels[1].data(), w, h, w * 4, 1) : sr_context_create_bitmap_on(pixels[0].data(), w, h, w * 4, SR_PIXELS_RGBA, 1);
            sr_context_set_fill_color(c, sr_rgba(1, 1, 0.9, 1));
            sr_context_fill_rect(c, sr_rect(0, 0, w, h));
            for (int i = 0; i < 24; i++) sr_context_set_fill_color(c, sr_rgba(i % 3 / 2.0, i % 4 / 3.0, i % 5 / 4.0, 1)), sr_context_fill_rect(c, sr_rect(i * 97 % w, i * 61 % h, 90, 70));
            SrPath *page = sr_path_create();
            sr_path_add_rounded_rect(page, sr_rect(20, 20, 560, 860), 60, 60);
            if (slanted) sr_path_move(page, 300, 890), sr_path_line(page, 340, 860), sr_path_line(page, 260, 860), sr_path_close(page);
            if (slanted) sr_context_clip_rect(c, sr_rect(0, 0, 100, 100)), sr_context_reset_clip(c);
            sr_context_clip_path(c, page, false);
            sr_release(page);
            const auto glass = [&](SrRect r, double alpha) {
                const SrGlassShape shape = {r, 30};
                const SrGlassStyle style = {SR_GLASS_REGULAR, false, {0, 0, 0, 0}, 0};
                sr_context_fill_glass(c, &shape, 1, &style, alpha, nullptr);
            };
            glass(sr_rect(120, 200, 360, 300), 1);  // all of it stays
            glass(sr_rect(10, 10, 300, 160), 0.7);  // over a corner
            glass(sr_rect(380, 560, 300, 300), 1);  // over a side
            SrMaterial m = sr_material_system(SR_MATERIAL_REGULAR, false);
            for (SrRect r : {sr_rect(150, 540, 200, 180), sr_rect(0, 760, 500, 140)}) {
                SrPath *path = sr_path_create();
                sr_path_add_rect(path, r);
                sr_context_fill_material(c, path, false, &m, 0.6);
                sr_release(path);
            }
            sr_context_flush(c);
            sr_release(c);
        }
        int most = 0, many = 0;
        for (size_t i = 0; i < pixels[0].size(); i++) { const int d = std::abs(pixels[0][i] - pixels[1][i]); most = std::max(most, d); many += d > 2; }
        CHECK(most <= 8 && many < 200);
    }
}

// A hole drawn the same way round as what is around it is only one by the even-odd rule. Tiny shapes keep theirs as well.
static void holes_by_rule() {
    for (const double size : {100.0, 1.0}) {
        SrPath *both = sr_path_create(), *none = sr_path_create();
        for (const double r : {0.5, 0.2}) for (int i = 0; i <= 400; i++) {
            const double a = i * std::acos(-1) / 200, x = r * std::cos(a) * size, y = r * std::sin(a) * size;
            if (i == 400) sr_path_close(both); else if (i) sr_path_line(both, x, y); else sr_path_move(both, x, y);
        }
        SrPath *ring = sr_path_copy_op_rule(both, none, SR_OP_UNION, true), *disc = sr_path_copy_op(both, none, SR_OP_UNION);
        for (const bool rule : {false, true}) {
            CHECK(!sr_path_contains(ring, {0, 0}, rule) && sr_path_contains(ring, {0.35 * size, 0}, rule));
            CHECK(sr_path_contains(disc, {0, 0}, rule) && !sr_path_contains(disc, {0.55 * size, 0}, rule));
        }
        NEAR(sr_path_bounds(ring).size.width, size, size / 1000);
        sr_release(both), sr_release(none), sr_release(ring), sr_release(disc);
    }
}
// Glass in any other shape: a capsule given as an outline looks like the one the renderer knows, and turned glass bends as well.
static void glass_outline() {
    const int w = 720, h = 420;
    const double pi = std::acos(-1);
    const auto draw = [&](const SrGlassShape &shape, double angle, SrGlass kind, SrGlassCache *cache, std::vector<uint8_t> &pixels, double x = 0, double blur = 0) {
        pixels.assign(w * h * 4, 0);
        SrContext *c = sr_context_create_bitmap_on(pixels.data(), w, h, w * 4, SR_PIXELS_RGBA, 3);
        for (int i = 0; i < 12; i++) sr_context_set_fill_color(c, sr_rgba(i % 2, i % 3 / 2.0, i % 5 / 4.0, 1)), sr_context_fill_rect(c, sr_rect(i * 20, 0, 20, 140));
        sr_context_translate(c, 120 + x, 70);
        sr_context_rotate(c, angle);
        const SrGlassStyle style = {kind, false, {0, 0, 0, 0}, 0, SR_GLASS_WITH_LIGHT, blur};
        sr_context_fill_glass(c, &shape, 1, &style, 1, cache);
        sr_release(c);
    };
    const auto compare = [&](const std::vector<uint8_t> &a, const std::vector<uint8_t> &b) {
        double sum = 0;
        int far = 0, changed = 0;
        for (size_t i = 0; i < a.size(); i++) { const int d = std::abs(a[i] - b[i]); sum += d, changed += d > 0, far += d > 24; }
        return std::pair{sum / std::max(changed, 1), far};
    };
    // The same capsule, drawn by hand so that nothing tells what it is.
    SrPath *capsule = sr_path_create();
    for (int i = 0; i <= 240; i++) {
        const double a = i * pi / 120 - pi / 2, x = (i <= 120 ? 50 : -50) + 30 * std::cos(a), y = 30 * std::sin(a);
        if (i) sr_path_line(capsule, x, y); else sr_path_move(capsule, x, y);
    }
    sr_path_close(capsule);
    const SrGlassShape known = {sr_rect(-80, -30, 160, 60), 30};
    SrGlassShape own = {};
    own.outline = capsule;
    std::vector<uint8_t> a, b;
    for (const SrGlass kind : {SR_GLASS_REGULAR, SR_GLASS_CLEAR}) {
        draw(known, 0, kind, nullptr, a), draw(own, 0, kind, nullptr, b);
        const auto [mean, far] = compare(a, b);
        std::printf("glass as an outline: %.2f levels off where it differs, %d values by more than 24\n", mean, far);
        CHECK(mean < 4.5 && far < 200);
    }
    // Half a turn is the same capsule. So is a cache that has seen it at another place.
    draw(known, pi, SR_GLASS_REGULAR, nullptr, b);
    draw(known, 0, SR_GLASS_REGULAR, nullptr, a);
    CHECK(compare(a, b).second < 500);
    SrGlassCache *cache = sr_glass_cache_create();
    draw(own, 0, SR_GLASS_REGULAR, cache, b, 7), draw(own, 0, SR_GLASS_REGULAR, cache, b), draw(own, 0, SR_GLASS_REGULAR, nullptr, a);
    CHECK(compare(a, b).first < 1.5 && compare(a, b).second == 0);
    // The stripes bend in the rim of glass that is turned.
    draw(known, pi / 2, SR_GLASS_CLEAR, nullptr, a);
    const auto at = [&](int x, int y) { return a[(size_t)((y * w + x) * 4)]; };
    int bent = 0;
    for (int x = 0; x < 20; x++) bent += std::abs(at(360 - 88 + x, 210) - at(360 - 88 + x, 10)) > 60;
    CHECK(bent > 3);
    // Out of focus: softer at the edge, the same in the middle, and the page around it stays sharp.
    draw(known, 0, SR_GLASS_REGULAR, nullptr, a), draw(known, 0, SR_GLASS_REGULAR, nullptr, b, 0, 4);
    const auto level = [&](const std::vector<uint8_t> &v, int x, int y) { return (int)v[(size_t)((y * w + x) * 4)]; };
    CHECK(std::abs(level(a, 360, 210) - level(b, 360, 210)) < 25);
    CHECK(level(a, 120, 30) == level(b, 120, 30) && level(a, 350, 114) != level(b, 350, 114));
    sr_release(cache), sr_release(capsule);
}

// A layer of glass that is turned by a quarter looks like one that was made so, and a tilted one bends the page as well.
static void turned_glass_layers() {
    const auto page = [] {
        SrLayer *root = box(sr_rect(0, 0, 240, 200), {1, 1, 1, 1});
        for (int i = 0; i < 12; i++) box(sr_rect(i * 20, 0, 20, 200), {i % 2 * 1.0, i % 3 / 2.0, i % 5 / 4.0, 1}, root);
        return root;
    };
    for (const bool group : {false, true}) {
        SrLayer *roots[] = {page(), page()};
        for (int turned = 0; turned < 2; turned++) {
            SrLayer *parent = roots[turned];
            if (group) parent = box(sr_rect(0, 0, 240, 200), none, parent), sr_layer_set_number(parent, SR_GLASS_SPACING, 10);
            SrLayer *g = glass(turned ? sr_rect(50, 80, 140, 40) : sr_rect(100, 30, 40, 140), 20, SR_GLASS_CLEAR, parent);
            const double quarter[16] = {0, 1, 0, 0, -1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1};
            if (turned) sr_layer_set(g, SR_TRANSFORM, quarter, 16);
        }
        Pixels a = render(roots[0], 240, 200, 3), b = render(roots[1], 240, 200, 3);
        int far = 0, bent = 0;
        for (int y = 0; y < 600; y += 2) for (int x = 0; x < 720; x += 2) far += std::abs(a.at(x, y)[1] - b.at(x, y)[1]) > 32;
        for (int x = 300; x < 420; x++) bent += std::abs(b.at(x, 300)[1] - b.at(x, 10)[1]) > 60;
        if (far >= 100 || bent <= 5) printf("turned layer of glass: %d values far off, %d bent\n", far, bent);
        CHECK(far < 100 && bent > 5);
        sr_release(roots[0]), sr_release(roots[1]);
    }
    SrLayer *root = page(), *g = glass(sr_rect(40, 40, 160, 120), 20, SR_GLASS_CLEAR, root);
    const double c = std::cos(0.8), s = std::sin(0.8), tilt[16] = {c, 0, -s, s / 500, 0, 1, 0, 0, s, 0, c, -c / 500, 0, 0, 0, 1};
    sr_layer_set(g, SR_TRANSFORM, tilt, 16);
    Pixels p = render(root, 240, 200, 3);
    // The stripes can be told apart in its middle, and nothing is left where it was before it was tilted.
    CHECK(std::abs(p.at(330, 300)[2] - p.at(390, 300)[2]) > 40);
    CHECK(std::abs(p.at(135, 300)[1] - p.at(135, 10)[1]) < 30);
    sr_release(root);
}

// The same with layers.
static void masked_glass_layers() {
    Pixels shown[2];
    for (const bool masked : {false, true}) {
        SrLayer *root = box(sr_rect(0, 0, 240, 100), {1, 1, 1, 1});
        for (int i = 0; i < 12; i++) box(sr_rect(i * 20, 0, 20, 100), {i % 2 * 1.0, i % 3 / 2.0, i % 5 / 4.0, 1}, root);
        SrLayer *group = box(sr_rect(0, 0, 240, 100), {0, 0, 0, 0}, root);
        glass(sr_rect(20, 20, 200, 60), 30, SR_GLASS_CLEAR, group);
        if (masked) {
            SrLayer *mask = box(sr_rect(0, 0, 240, 100), {0, 0, 0, 0});
            box(sr_rect(0, 0, 160, 100), {0, 0, 0, 1}, mask);
            sr_layer_set_mask(group, mask);
            sr_release(mask);
        }
        shown[masked] = render(root, 240, 100, 3);
        sr_release(root);
    }
    int off = 0;
    for (int y = 0; y < 300; y++) for (int x = 0; x < 480; x++) off += std::abs(shown[0].at(x, y)[1] - shown[1].at(x, y)[1]) > 2;
    if (off) printf("masked layer of glass: %d values differ\n", off);
    CHECK(off == 0);
}

// Blurred things in layers in layers, as of a live wallpaper: drawn in strips at once, and the same as one after the other.
static void blurs_in_layers() {
    constexpr int W = 600, H = 900;
    std::vector<uint8_t> pixels[2];
    const double warm[20] = {1.05, 0, 0, 0, 0, 0, .9, 0, 0, 0, 0, 0, .8, 0, .05, 0, 0, 0, 1, 0};
    for (int at_once = 0; at_once < 2; at_once++) {
        pixels[at_once].assign(W * H * 4, 0);
        SrContext *c = at_once ? sr_context_create_frame_on(pixels[1].data(), W, H, W * 4, 3) : sr_context_create_bitmap_on(pixels[0].data(), W, H, W * 4, SR_PIXELS_RGBA, 3);
        const auto stripes = [&](double shift) { for (int i = 0; i < 10; i++) sr_context_set_fill_color(c, sr_rgba(i % 2, i % 3 / 2.0, i % 5 / 4.0, 1)), sr_context_fill_rect(c, sr_rect(0, i * 30 + shift, 200, 30)); };
        sr_context_begin_filter_layer(c, 0, warm);
        stripes(0);
        sr_context_begin_layer(c);  // with a mask
        sr_context_begin_filter_layer(c, 20, nullptr);
        stripes(15);
        sr_context_end_layer(c);
        sr_context_save(c);
        sr_context_set_blend_mode(c, SR_BLEND_DESTINATION_IN);
        sr_context_begin_layer(c);
        sr_context_set_fill_color(c, sr_rgba(0, 0, 0, .7));
        sr_context_fill_rect(c, sr_rect(0, 100, 200, 120));
        sr_context_end_layer(c);
        sr_context_restore(c);
        sr_context_end_layer(c);
        sr_context_begin_filter_layer(c, 4, nullptr);
        sr_context_set_fill_color(c, sr_rgba(1, 1, 1, .8));
        sr_context_fill_rect(c, sr_rect(60, 200, 50, 50));
        sr_context_end_layer(c);
        sr_context_end_layer(c);
        sr_context_flush(c);
        sr_release(c);
    }
    int off = 0, most = 0;
    for (size_t i = 0; i < pixels[0].size(); i++) { const int by = std::abs(pixels[0][i] - pixels[1][i]); off += by > 4, most = std::max(most, by); }
    if (off) printf("blurs in layers: %d values differ, by up to %d\n", off, most);
    CHECK(off == 0);
}

// The same file again and again, as when a view loads its photo whenever it is worked out.
static void same_file() {
    std::vector<uint8_t> noise(200 * 100 * 4);
    uint32_t seed = 1;
    for (size_t i = 0; i < noise.size(); i++) noise[i] = i % 4 == 3 ? 255 : (uint8_t)((seed = seed * 1664525 + 1013904223) >> 24);
    SrImage *image = sr_image_create_rgba(noise.data(), 200, 100, 800, false, 1);
    std::string png;
    CHECK(sr_image_encode(image, -1, [](void *u, const void *d, size_t n) { ((std::string *)u)->assign((const char *)d, n); }, &png));
    for (int i = 0; i < 4; i++) {
        SrImage *back = sr_image_create_encoded(png.data(), png.size(), 1 + i);
        CHECK(back && read(back).v == noise);
        NEAR(sr_image_size(back).width, 200.0 / (1 + i), 1e-9);
        sr_release(back);
        if (i == 2) noise[400] ^= 255, sr_release(image), image = sr_image_create_rgba(noise.data(), 200, 100, 800, false, 1), sr_image_encode(image, -1, [](void *u, const void *d, size_t n) { ((std::string *)u)->assign((const char *)d, n); }, &png);
    }
    sr_release(image);
}

// Glass and materials in a masked layer see the page below it, and fade with the mask.
static void masked_glass() {
    enum { PAGE, PLAIN, MASKED };
    for (const bool material : {false, true}) {
        std::vector<uint8_t> pixels[3];
        for (int what = PAGE; what <= MASKED; what++) {
            pixels[what].resize(720 * 300 * 4);
            SrContext *c = sr_context_create_bitmap_on(pixels[what].data(), 720, 300, 720 * 4, SR_PIXELS_RGBA, 3);
            for (int i = 0; i < 12; i++) sr_context_set_fill_color(c, sr_rgba(i % 2, i % 3 / 2.0, i % 5 / 4.0, 1)), sr_context_fill_rect(c, sr_rect(i * 20, 0, 20, 100));
            if (what == MASKED) sr_context_begin_layer(c);
            const SrGlassShape shape = {sr_rect(20, 20, 200, 60), 30};
            const SrGlassStyle style = {SR_GLASS_CLEAR, false, {0, 0, 0, 0}, 0, SR_GLASS_WITH_LIGHT, 0};
            if (what != PAGE && material) {
                const SrMaterial thin = sr_material_system(SR_MATERIAL_ULTRA_THIN, false);
                SrPath *path = sr_path_create();
                sr_path_add_rect(path, shape.rect);
                sr_context_fill_material(c, path, false, &thin, 1);
                sr_release(path);
            } else if (what != PAGE) {
                sr_context_fill_glass(c, &shape, 1, &style, 1, nullptr);
            }
            if (what == MASKED) {
                sr_context_set_blend_mode(c, SR_BLEND_DESTINATION_IN);
                sr_context_begin_layer(c);
                sr_context_set_fill_color(c, sr_rgba(0, 0, 0, 1)), sr_context_fill_rect(c, sr_rect(0, 0, 100, 100));
                sr_context_set_fill_color(c, sr_rgba(0, 0, 0, 0.5)), sr_context_fill_rect(c, sr_rect(100, 0, 60, 100));
                sr_context_end_layer(c);
                sr_context_end_layer(c);
            }
            sr_release(c);
        }
        int off = 0, changed = 0;
        for (int y = 0; y < 300; y++) for (int x = 0; x < 720; x++) for (int k = 0; k < 3; k++) {
            const size_t i = (size_t)(y * 720 + x) * 4 + k;
            const double part = x < 300 ? 1 : x < 480 ? 0.5 : 0;
            off += std::abs(pixels[MASKED][i] - (pixels[PLAIN][i] * part + pixels[PAGE][i] * (1 - part))) > 2;
            changed += std::abs(pixels[PLAIN][i] - pixels[PAGE][i]) > 20;
        }
        if (off) printf("masked %s: %d values differ\n", material ? "material" : "glass", off);
        CHECK(off == 0 && changed > 1000);
    }
}

// A small piece that lies on a larger one of its group, near its rim, doesn't dent the rim. The bar of iOS 27 that shrinks
// keeps its search button there.
static void glass_on_glass() {
    const SrGlassShape pieces[] = {{sr_rect(20, 20, 300, 62), 31}, {sr_rect(265, 27, 48, 48), 24}};
    std::vector<uint8_t> pixels[2];
    for (int both = 0; both < 2; both++) {
        pixels[both].resize(1020 * 300 * 4);
        SrContext *c = sr_context_create_bitmap_on(pixels[both].data(), 1020, 300, 1020 * 4, SR_PIXELS_RGBA, 3);
        sr_context_set_fill_color(c, sr_rgba(0, 0, 0, 1)), sr_context_fill_rect(c, sr_rect(0, 0, 340, 100));
        const SrGlassStyle style = {SR_GLASS_REGULAR, true, {0, 0, 0, 0}, 8, SR_GLASS_WITH_LIGHT, 0};
        sr_context_fill_glass(c, pieces, 1 + both, &style, 1, nullptr);
        sr_release(c);
    }
    int most = 0;
    for (size_t i = 0; i < pixels[0].size(); i++) most = std::max(most, std::abs(pixels[0][i] - pixels[1][i]));
    if (most > 8) printf("glass on glass: up to %d levels from the larger piece alone\n", most);
    CHECK(most <= 8);
}

// Pieces of one group at the ends of a screen look as they do alone.
static void scattered_glass() {
    const int w = 1200, h = 900;
    const SrGlassShape pieces[] = {{sr_rect(20, 20, 90, 50), 25}, {sr_rect(40, 220, 60, 60), 12}, {sr_rect(300, 40, 70, 70), 35}, {sr_rect(290, 210, 90, 60), 30}, {sr_rect(330, 130, 40, 70), 20}};
    std::vector<uint8_t> pixels[2];
    for (int alone = 0; alone < 2; alone++) {
        pixels[alone].resize(w * h * 4);
        SrContext *c = sr_context_create_bitmap_on(pixels[alone].data(), w, h, w * 4, SR_PIXELS_RGBA, 3);
        for (int i = 0; i < 20; i++) sr_context_set_fill_color(c, sr_rgba(i % 2, i % 3 / 2.0, i % 5 / 4.0, 1)), sr_context_fill_rect(c, sr_rect(i * 20, 0, 20, 300));
        const SrGlassStyle style = {SR_GLASS_CLEAR, false, {0, 0, 0, 0}, 30, SR_GLASS_WITH_LIGHT, 0};
        if (!alone) sr_context_fill_glass(c, pieces, 5, &style, 1, nullptr);
        else for (int i = 0; i < 2; i++) sr_context_fill_glass(c, pieces + i, 1, &style, 1, nullptr);
        if (alone) sr_context_fill_glass(c, pieces + 2, 3, &style, 1, nullptr);
        sr_release(c);
    }
    int most = 0, changed = 0;
    for (size_t i = 0; i < pixels[0].size(); i++) most = std::max(most, std::abs(pixels[0][i] - pixels[1][i]));
    for (int y = 0; y < h; y++) changed += std::memcmp(&pixels[0][(size_t)((y * w + 1050) * 4)], &pixels[0][1050 * 4], 4) != 0;
    if (most > 2 || changed <= 100) printf("scattered glass: %d levels off, %d rows with glass\n", most, changed);
    CHECK(most <= 2 && changed > 100);
}

// Glass far larger than the screen looks as it does where all of it can be seen.
static void glass_past_the_screen() {
    std::vector<uint8_t> pixels[2];
    const int sizes[] = {1600, 400};
    for (int i = 0; i < 2; i++) {
        const int n = sizes[i];
        pixels[i].resize((size_t)n * n * 4);
        SrContext *c = sr_context_create_bitmap_on(pixels[i].data(), n, n, n * 4, SR_PIXELS_RGBA, 1);
        sr_context_translate(c, (400 - n) / -2.0 - 600, (400 - n) / -2.0 - 600);
        for (int y = 0; y < 40; y++) sr_context_set_fill_color(c, sr_rgba(y % 2, y % 3 / 2.0, y % 5 / 4.0, 1)), sr_context_fill_rect(c, sr_rect(0, y * 40, 1600, 40));
        SrPath *p = sr_path_create();
        sr_path_add_ellipse(p, sr_rect(20, 700, 1500, 700));
        SrGlassShape shape = {};
        shape.rect = sr_rect(20, 700, 1500, 700), shape.outline = p;
        const SrGlassStyle style = {SR_GLASS_CLEAR, false, {0, 0, 0, 0}, 0, SR_GLASS_WITH_LIGHT, 0};
        sr_context_fill_glass(c, &shape, 1, &style, 1, nullptr);
        sr_release(p);
        sr_release(c);
    }
    int most = 0;
    for (int y = 20; y < 380; y++) for (int x = 20 * 4; x < 380 * 4; x++)
        most = std::max(most, std::abs(pixels[1][(size_t)(y * 1600 + x)] - pixels[0][(size_t)((y + 600) * 6400 + 2400 + x)]));
    if (most > 3) printf("glass past the screen: %d levels off\n", most);
    CHECK(most <= 3);
}

static void reading_together() {
    const int w = 600, h = 900;
    int differ = 0;
    for (int scene = 0; scene < (std::getenv("SCENES") ? std::atoi(std::getenv("SCENES")) : 25); scene++) {
        std::vector<uint8_t> pixels[2];
        bool groups = false;
        for (int one_by_one = 0; one_by_one < 2; one_by_one++) {
            uint32_t seed = 100 + (uint32_t)scene;
            auto any = [&](int n) { seed = seed * 1664525 + 1013904223; return (int)((seed >> 8) % (uint32_t)n); };
            pixels[one_by_one].resize(w * h * 4);
            SrGlassCache *caches[3] = {sr_glass_cache_create(), sr_glass_cache_create(), sr_glass_cache_create()};
            for (int frame = 0; frame < 2; frame++) {
                SrContext *c = sr_context_create_frame_on(pixels[one_by_one].data(), w, h, w * 4, 1);
                auto fill = [&](SrRect r, double alpha) {
                    SrPath *path = sr_path_create();
                    sr_path_add_rect(path, r);  // the edge of a curve depends a little on how the recording is divided
                    sr_context_set_fill_color(c, sr_rgba(any(5) / 4.0, any(5) / 4.0, any(5) / 4.0, alpha));
                    sr_context_draw_path(c, path, SR_DRAW_FILL);
                    sr_release(path);
                };
                sr_context_set_fill_color(c, sr_rgba(1, 1, 0.9, 1));
                SrPath *all = sr_path_create();
                sr_path_add_rect(all, sr_rect(0, 0, w, h));
                sr_context_draw_path(c, all, SR_DRAW_FILL);
                sr_release(all);
                for (int i = 0; i < 30; i++) fill(sr_rect(any(w), any(h), 10 + any(80), 10 + any(80)), 1);
                int layers = 0;
                for (int step = 0; step < 40; step++) {
                    const SrRect r = sr_rect(any(w) - 20, any(h) - 20, 20 + any(120), 20 + any(60));
                    switch (any(11)) {
                        case 10: {  // a group with a picture of its own, and in it a material that reads that
                            SrMaterial m = sr_material_system(SR_MATERIAL_REGULAR, any(2));
                            groups = true;
                            sr_context_save(c);
                            sr_context_set_alpha(c, any(2) ? 1 : 0.6);
                            sr_context_begin_layer(c);
                            for (int i = 0; i < 4; i++) fill(sr_rect(r.origin.x + any(60), r.origin.y + any(60), 10 + any(60), 10 + any(60)), any(2) ? 1 : 0.4);
                            SrPath *path = sr_path_create();
                            sr_path_add_rect(path, r);
                            sr_context_fill_material(c, path, false, &m, 1);
                            sr_release(path);
                            fill(sr_rect(r.origin.x + any(60), r.origin.y + any(60), 20, 20), 1);
                            sr_context_end_layer(c);
                            sr_context_restore(c);
                            break;
                        }
                        case 0: case 1: case 2: case 3: {
                            const SrGlassShape shape = {r, 10 + any(12) + 0.5 * any(2)};
                            const SrGlassStyle style = {any(3) ? SR_GLASS_REGULAR : SR_GLASS_CLEAR, any(3) == 0, {1, 0, 0, any(4) ? 0 : 0.5}, 0};
                            sr_context_fill_glass(c, &shape, 1, &style, any(4) ? 1 : 0.5, any(2) ? caches[any(3)] : nullptr);
                            break;
                        }
                        case 4: {
                            SrMaterial m = sr_material_system(SR_MATERIAL_REGULAR, any(2));
                            SrPath *path = sr_path_create();
                            sr_path_add_rect(path, r);
                            sr_context_fill_material(c, path, false, &m, 1);
                            sr_release(path);
                            break;
                        }
                        case 5: fill(sr_rect(any(w) - 200, any(h) - 200, 500, 500), 1); break;  // hides much of what was there
                        case 6:
                            if (layers < 2) sr_context_save(c), sr_context_clip_rect(c, sr_rect(any(200), any(200), 400, 600)), sr_context_translate(c, any(20) + 0.5, any(20)), layers++;
                            else while (layers) sr_context_restore(c), layers--;
                            break;
                        default: fill(r, any(2) ? 1 : 0.4);
                    }
                    if (one_by_one) sr_context_flush(c);
                }
                while (layers--) sr_context_restore(c);
                sr_context_flush(c);
                sr_release(c);
            }
            for (auto *k : caches) sr_release(k);
        }
        if (pixels[0] != pixels[1]) {
            int most = 0, many = 0;
            for (size_t i = 0; i < pixels[0].size(); i++) if (int d = std::abs(pixels[0][i] - pixels[1][i])) most = std::max(most, d), many++;
            if (groups && most <= 8) continue;  // a group's picture, and the cells of blurs in it, begin elsewhere
            std::printf("reading together: scene %d differs in %d values, by up to %d\n", scene, many, most);
            differ++;
        }
    }
    CHECK(differ == 0);
}
// A surface that can carry on draws from its own copy of the layers. Whatever happens to them, it has to look like a surface that draws
// the layers themselves.
static void carried_on() {
    const SrColor white = sr_rgba(1, 1, 1, 1);
    uint32_t seed = 11;
    auto any = [&](int n) { seed = seed * 1664525 + 1013904223; return (int)((seed >> 8) % (uint32_t)n); };
    auto same = [](SrSurface *a, SrSurface *b) {
        SrImage *x = sr_surface_copy_image(a), *y = sr_surface_copy_image(b);
        const bool ok = read(x).v == read(y).v;
        sr_release(x), sr_release(y);
        return ok;
    };
    int differ = 0, still = 0, carried = 0;
    for (int scene = 0; scene < (std::getenv("SCENES") ? std::atoi(std::getenv("SCENES")) : 12); scene++) {
        SrLayer *root = box(sr_rect(0, 0, 200, 300), white);
        std::vector<SrLayer *> all = {root};
        SrSurface *own = sr_surface_create(200, 300, 1), *plain = sr_surface_create(200, 300, 1), *part = sr_surface_create(200, 300, 1);
        CHECK(!sr_surface_carry_on(own, 0, nullptr, nullptr));
        double time = 1;
        for (int step = 0; step < 60; step++, time += 0.02) {
            for (int k = any(6); k >= 0; k--) {
                SrLayer *l = all[(size_t)any((int)all.size())], *other = all[(size_t)any((int)all.size())];
                switch (any(12)) {
                    case 0: case 1: case 2: {
                        SrLayer *made = box(sr_rect(any(150), any(250), 20 + any(90), 20 + any(90)), sr_rgba(any(5) / 4.0, any(5) / 4.0, any(5) / 4.0, 0.8));
                        sr_layer_insert(l, made, any(3) - 1);
                        all.push_back(made);
                        break;
                    }
                    case 3: if (l != root) sr_layer_insert(other, l, any(3) - 1); break;
                    case 4:
                        if (l != root) {
                            sr_layer_remove_from_parent(l);
                            if (any(2)) { sr_release(l); all.erase(std::find(all.begin(), all.end(), l)); }
                        }
                        break;
                    case 5: sr_layer_set_number(l, SR_OPACITY, 0.3 + any(8) / 10.0); break;
                    case 6: sr_layer_set_frame(l, l == root ? sr_rect(0, 0, 200, 300) : sr_rect(any(150), any(250), 20 + any(90), 20 + any(90))); break;
                    case 7: {
                        SrLayer *mask = any(3) ? box(sr_rect(0, 0, 40 + any(60), 40 + any(60)), sr_rgba(0, 0, 0, 1)) : nullptr;
                        if (l != root) sr_layer_set_mask(l, mask);
                        if (mask) { sr_layer_set_number(mask, SR_CORNER_RADIUS, 12); sr_release(mask); }
                        break;
                    }
                    case 8: sr_layer_set_portal(l, any(3) ? other : nullptr, any(4)); break;
                    case 9: {
                        SrPath *path = sr_path_create();
                        sr_path_add_ellipse(path, sr_rect(0, 0, 30 + any(50), 30));
                        sr_layer_set_shadow_path(l, path);
                        sr_layer_set_number(l, SR_SHADOW_OPACITY, 0.6);
                        sr_release(path);
                        break;
                    }
                    case 10: {
                        SrAnimation *move = sr_animation_create(SR_KEY_POSITION_X, 0.1 + any(5) / 10.0);
                        const double from[] = {(double)any(200)}, to[] = {(double)any(200)};
                        sr_animation_add_keyframe(move, 0, from, 1), sr_animation_add_keyframe(move, 1, to, 1);
                        sr_layer_add_animation(l, move, any(2) ? "x" : "y", time);
                        sr_release(move);
                        break;
                    }
                    case 11: if (any(2)) sr_layer_remove_all_animations(l); else sr_layer_remove_animation(l, "x"); break;
                }
            }
            if (!any(4)) sr_surface_render_start(part, all.back(), time, white, nullptr, nullptr);
            sr_surface_render_start(own, root, time, white, nullptr, nullptr);
            sr_surface_render_start(plain, root, time, white, nullptr, nullptr);
            differ += !same(own, plain);
            if (any(3)) continue;
            // The app is busy for a while. What it does in that time doesn't show.
            std::thread other([&] {
                for (int i = 0; i < 6; i++) {
                    const bool drew = sr_surface_carry_on(own, time + i * 0.05, nullptr, nullptr), really = sr_surface_render_start(plain, root, time + i * 0.05, white, nullptr, nullptr);
                    carried += drew, still += !drew;
                    (void)really;
                    differ += !same(own, plain);
                }
            });
            other.join();
            time += 0.3;
            sr_layer_tick(root, time);
        }
        for (void *o : {(void *)own, (void *)plain, (void *)part}) sr_release(o);
        for (auto *l : all) sr_release(l);
    }
    CHECK(!differ);
    CHECK(carried > 50 && still > 50);
    // Both at once
    SrLayer *root = box(sr_rect(0, 0, 200, 300), white), *slide = box(sr_rect(0, 100, 50, 50), sr_rgba(1, 0, 0, 1), root);
    SrLayer *lens = glass(sr_rect(20, 200, 120, 60), 30, SR_GLASS_REGULAR, root);
    sr_layer_set_number(slide, SR_SHADOW_OPACITY, 0.5);
    SrAnimation *move = sr_animation_create(SR_KEY_POSITION_X, 1);
    const double from[] = {25}, to[] = {175};
    sr_animation_add_keyframe(move, 0, from, 1), sr_animation_add_keyframe(move, 1, to, 1);
    sr_layer_add_animation(slide, move, "x", 0);
    SrSurface *s = sr_surface_create(200, 300, 1);
    sr_surface_carry_on(s, 0, nullptr, nullptr);
    CHECK(sr_surface_render_start(s, root, 0, white, nullptr, nullptr));
    std::atomic<bool> busy = true;
    std::thread app([&] {
        std::vector<SrLayer *> made;
        while (busy) {
            made.push_back(box(sr_rect(0, 0, 200, 90), sr_rgba(0, 0, 1, 1), root));
            sr_layer_set_number(slide, SR_OPACITY, (made.size() % 10) / 10.0);
            sr_layer_set_number(lens, SR_CORNER_RADIUS, (double)(made.size() % 20));
            sr_layer_set_portal(made.back(), made.size() % 2 ? slide : lens, 0);
            SrPath *path = sr_path_create();
            sr_path_add_ellipse(path, sr_rect(0, 0, 30 + (double)(made.size() % 20), 30));
            sr_layer_set_shadow_path(slide, path), sr_layer_set_shadow_path(made.back(), path);
            sr_release(path);
            (void)sr_layer_glass_luminance(lens);
            sr_layer_add_animation(slide, move, "x", 50 + (double)made.size());  // the same one, begun again
            if (made.size() > 20) for (auto *l : std::exchange(made, {})) sr_layer_remove_from_parent(l);
        }
    });
    for (int i = 1; i <= 100; i++) CHECK(sr_surface_carry_on(s, i / 100.0, nullptr, nullptr));  // the last picture is the one at rest
    CHECK(!sr_surface_carry_on(s, 1.5, nullptr, nullptr) || !sr_surface_carry_on(s, 1.6, nullptr, nullptr));
    busy = false;
    app.join();
    SrImage *image = sr_surface_copy_image(s);
    auto v = read(image).v;
    auto at = [&](int x, int y) { return &v[(size_t)(y * 200 + x) * 4]; };
    CHECK(at(100, 20)[0] == 255 && at(100, 20)[2] == 255);  // no blue yet
    CHECK(at(20, 125)[1] == 0 && at(20, 125)[0] == 255);    // back at the layer's own place, and solid
    for (void *o : {(void *)image, (void *)s, (void *)move, (void *)root}) sr_release(o);
    // An animation that the app takes off and adds again goes on as it was until the next frame.
    SrLayer *page = box(sr_rect(0, 0, 200, 300), white), *dot = box(sr_rect(0, 100, 50, 50), sr_rgba(1, 0, 0, 1), page);
    SrAnimation *along = sr_animation_create(SR_KEY_POSITION_X, 1);
    sr_animation_add_keyframe(along, 0, from, 1), sr_animation_add_keyframe(along, 1, to, 1);
    sr_layer_add_animation(dot, along, "x", 0);
    s = sr_surface_create(200, 300, 1);
    sr_surface_carry_on(s, 0, nullptr, nullptr);
    CHECK(sr_surface_render(s, page, 0, white));
    sr_layer_add_animation(dot, along, "x", 50);
    CHECK(sr_surface_carry_on(s, 0.5, nullptr, nullptr));
    image = sr_surface_copy_image(s);
    v = read(image).v;
    CHECK(at(100, 125)[1] == 0 && at(20, 125)[1] == 255);
    for (void *o : {(void *)image, (void *)s, (void *)along, (void *)page}) sr_release(o);
}
// Gradients that run straight down are drawn row by row, and a mask that is only one of them goes on without a layer.
static void gradient_rows() {
    const int w = 600, h = 800;
    uint32_t seed = 3;
    auto any = [&](double from, double to) { seed = seed * 1664525 + 1013904223; return from + (to - from) * (seed >> 8) / 16777216.; };
    for (int scene = 0; scene < 40; scene++) {
        std::vector<uint8_t> pixels[2];
        for (int direct = 0; direct < 2; direct++) {
            seed = 104729 * (scene + 1);
            pixels[direct].resize(w * h * 4);
            SrContext *c = direct ? sr_context_create_bitmap_on(pixels[1].data(), w, h, w * 4, SR_PIXELS_RGBA, 2) : sr_context_create_frame_on(pixels[0].data(), w, h, w * 4, 2);
            SrPath *round = sr_path_create();
            sr_path_add_rounded_rect(round, sr_rect(20, 20, 260, 360), 50, 50);
            sr_context_set_fill_color(c, sr_rgba(any(0, 1), any(0, 1), any(0, 1), 1));
            sr_context_fill_rect(c, sr_rect(0, any(0, 200), 300, 200));
            if (scene % 4 == 1) sr_context_clip_path(c, round, false);
            sr_context_translate(c, any(-20, 20), any(-20, 20));
            if (scene % 5 == 2) sr_context_rotate(c, 0.3);
            const SrColor colors[3] = {sr_rgba(any(0, 1), any(0, 1), any(0, 1), any(0, 1)), sr_rgba(any(0, 1), any(0, 1), any(0, 1), 1), sr_rgba(any(0, 1), any(0, 1), any(0, 1), scene % 2 ? 1 : 0)};
            const double at[3] = {0, any(.1, .9), 1};
            auto gradient = [&](double x) { sr_context_draw_gradient(c, SR_GRADIENT_LINEAR, colors, at, 3, sr_point(100, any(0, 100)), 0, sr_point(100 + x, any(200, 400)), 0, SR_GRADIENT_DRAW_BEFORE | SR_GRADIENT_DRAW_AFTER); };
            sr_context_begin_layer(c);
            sr_context_clip_rect(c, sr_rect(any(0, 40), any(0, 40), 250, 330));
            if (scene % 3) {
                sr_context_fill_rect(c, sr_rect(10, 10, 280, 360));
                sr_context_set_blend_mode(c, SR_BLEND_DESTINATION_IN);
                sr_context_begin_layer(c);
                sr_context_set_blend_mode(c, SR_BLEND_NORMAL);
                if (scene % 7 == 3) sr_context_clip_rect(c, sr_rect(60, 60, 150, 200));  // the mask doesn't fill everything then
                gradient(scene % 8 == 5 ? 30 : 0);
                if (scene % 7 == 4) sr_context_fill_rect(c, sr_rect(100, 100, 50, 50));
                sr_context_end_layer(c);
            } else {
                gradient(0);
            }
            sr_context_end_layer(c);
            sr_context_flush(c);
            sr_release(round);
            sr_release(c);
        }
        int most = 0, far = 0, drawn = 0;
        for (size_t i = 0; i < pixels[0].size(); i++) {
            const int d = std::abs(pixels[0][i] - pixels[1][i]);
            most = std::max(most, d), far += d > 3, drawn += pixels[1][i] > 0;
        }
        if (far > 20) std::printf("gradient rows: scene %d has %d other values, by up to %d\n", scene, far, most);
        CHECK(far <= 20 && drawn > 1000);
    }
}
// Glass on a page that slides goes from pixel to pixel, and rests at its exact place.
static void sliding_glass() {
    const SrColor white = sr_rgba(1, 1, 1, 1);
    SrLayer *root[2], *bar[2];
    for (int k = 0; k < 2; k++) {
        root[k] = box(sr_rect(0, 0, 300, 300), white);
        for (int i = 0; i < 6; i++) box(sr_rect(i * 50, 0, 25, 300), sr_rgba(i / 6.0, 0.4, 1 - i / 6.0, 1), root[k]);
        bar[k] = glass(sr_rect(30, 90, 200, 60), 30, SR_GLASS_REGULAR, root[k]);
    }
    SrSurface *slides = sr_surface_create(300, 300, 3), *rests = sr_surface_create(300, 300, 3);
    double x = 30;
    for (int i = 0; i < 6; i++) {
        sr_layer_set_frame(bar[0], sr_rect(x += 3.37, 90, 200, 60));
        const uint64_t moved = sr_moved_picture_count();
        CHECK(sr_surface_render(slides, root[0], 0, white));
        CHECK(i == 0 || sr_moved_picture_count() > moved);
    }
    CHECK(sr_surface_render(slides, root[0], 0, white));  // to its exact place
    CHECK(!sr_surface_render(slides, root[0], 0, white));
    sr_layer_set_frame(bar[1], sr_rect(x, 90, 200, 60));
    sr_surface_render(rests, root[1], 0, white);
    SrImage *a = sr_surface_copy_image(slides), *b = sr_surface_copy_image(rests);
    CHECK(read(a).v == read(b).v);
    for (void *o : {(void *)a, (void *)b, (void *)slides, (void *)rests, (void *)root[0], (void *)root[1]}) sr_release(o);
}
// Views that each show the part of a small stretched picture that is behind them look like one picture through holes, also in a list
// that is turned by half and its rows turned back. A pattern in soft light over it all looks the same from a copy.
static void shared_backgrounds() {
    const SrColor white = sr_rgba(1, 1, 1, 1);
    std::vector<uint8_t> small(12 * 20 * 4), dots(200 * 260 * 4);
    for (int i = 0; i < 12 * 20; i++) small[i * 4] = i % 12 * 20, small[i * 4 + 1] = i / 12 * 12, small[i * 4 + 2] = 90, small[i * 4 + 3] = 255;
    for (int i = 0; i < 200 * 260; i++) dots[i * 4 + 3] = i % 7 < 3 && i / 200 % 9 < 4 ? 130 : 0;
    SrImage *back = sr_image_create_rgba(small.data(), 12, 20, 48, true, 1), *pattern = sr_image_create_rgba(dots.data(), 200, 260, 800, true, 1);
    const double w = 240, h = 400;
    SrLayer *root[2], *list = nullptr, *rows[5], *holes[5], *behind[5];
    const SrAffine half = {std::cos(M_PI), std::sin(M_PI), -std::sin(M_PI), std::cos(M_PI), 0, 0};
    for (int k = 0; k < 2; k++) {
        root[k] = box(sr_rect(0, 0, w, h), white);
        SrLayer *in = root[k];
        if (k == 0) list = in = box(sr_rect(0, 0, w, h), sr_rgba(0, 0, 0, 0), in), sr_layer_set_affine_transform(list, half);
        for (int i = 0; i < 5; i++) {
            SrLayer *l = box(sr_rect(0, 0, 100, 50), sr_rgba(0, 0, 0, 0), in);
            sr_layer_set_number(l, SR_EDGE_ANTIALIASING, 0);
            if (k == 0) sr_layer_set_affine_transform(l, half), sr_layer_set_image(l, back), rows[i] = l;
            else {
                sr_layer_set_number(l, SR_MASKS_TO_BOUNDS, 1);
                behind[i] = box(sr_rect(0, 0, w, h), white, holes[i] = l);
                sr_layer_set_image(behind[i], back);
            }
        }
        SrLayer *over = box(sr_rect(0, 0, w, h), sr_rgba(0, 0, 0, 0), root[k]);
        sr_layer_set_image(over, pattern);
        sr_layer_set_number(over, SR_BLEND_MODE, SR_BLEND_SOFT_LIGHT);
    }
    SrSurface *s[2] = {sr_surface_create(w, h, 3), sr_surface_create(w, h, 3)};
    for (int f = 0; f < 5; f++) {
        for (int i = 0; i < 5; i++) {
            const double x = 10 + i * 25, y = 20 + i * 70 + f * 4, part[4] = {x / w, y / h, 100 / w, 50 / h};
            sr_layer_set_point(rows[i], SR_POSITION, w - x - 50, h - y - 25);
            sr_layer_set(rows[i], SR_CONTENTS_RECT, part, 4);
            sr_layer_set_frame(holes[i], sr_rect(x, y, 100, 50));
            sr_layer_set_frame(behind[i], sr_rect(-x, -y, w, h));
        }
        SrImage *a[2];
        for (int k = 0; k < 2; k++) sr_surface_render(s[k], root[k], 0, white), a[k] = sr_surface_copy_image(s[k]);
        const auto p = read(a[0]).v, q = read(a[1]).v;
        int most = 0;
        for (size_t i = 0; i < p.size(); i++) most = std::max(most, std::abs(p[i] - q[i]));
        CHECK(most <= 2);
        if (most > 2) std::printf("shared_backgrounds: frame %d differs by %d\n", f, most);
        sr_release(a[0]), sr_release(a[1]);
    }
    for (void *o : {(void *)s[0], (void *)s[1], (void *)root[0], (void *)root[1], (void *)back, (void *)pattern}) sr_release(o);
}
// Simple masks are drawn without a layer. A mask with an empty layer in it isn't simple, and looks the same.
static void simple_masks() {
    const SrColor white = sr_rgba(1, 1, 1, 1), black = sr_rgba(0, 0, 0, 1);
    std::vector<uint8_t> v(40 * 30 * 4);
    for (int i = 0; i < 40 * 30; i++) v[i * 4 + 3] = (i % 40) * 6;
    SrImage *soft = sr_image_create_rgba(v.data(), 40, 30, 160, true, 1);
    for (int kind = 0; kind < 6; kind++) for (int turned = 0; turned < 2; turned++) for (int single = 0; single < 2; single++) for (double fade : {1.0, 0.5}) {
        SrImage *a[2];
        for (int k = 0; k < 2; k++) {
            SrLayer *root = box(sr_rect(0, 0, 200, 200), white), *card = box(sr_rect(20, 30, 150, 120), red, root);
            if (!single) box(sr_rect(0, 0, 60, 200), blue, card), box(sr_rect(50, 50, 120, 20), sr_rgba(0, 1, 0, .5), card);
            sr_layer_set_number(card, SR_OPACITY, fade);
            SrLayer *mask;
            if (kind == 2 || kind == 3) {
                mask = sr_layer_create(SR_LAYER_SHAPE);
                sr_layer_set_frame(mask, sr_rect(10, 0, 100, 100));
                SrPath *p = sr_path_create();
                sr_path_add_ellipse(p, sr_rect(0, 0, 100, 100)), sr_path_add_rect(p, sr_rect(40, 40, 90, 30));
                sr_layer_set_path(mask, p);
                sr_layer_set_number(mask, SR_FILL_EVEN_ODD, kind == 3);
                sr_release(p);
            } else if (kind == 4) {
                mask = sr_layer_create(SR_LAYER_GRADIENT);
                sr_layer_set_frame(mask, sr_rect(0, 10, 140, 90));
                const double c[8] = {0, 0, 0, 1, 0, 0, 0, 0};
                sr_layer_set(mask, SR_GRADIENT_COLORS, c, 8);
            } else if (kind == 5) mask = box(sr_rect(10, 10, 120, 90), none), sr_layer_set_image(mask, soft);
            else mask = box(kind ? sr_rect(10.4, 5.2, 90, 80) : sr_rect(10, 5, 90, 80.5), black), sr_layer_set_number(mask, SR_CORNER_RADIUS, kind * 20);
            if (turned) sr_layer_set_affine_transform(mask, {std::cos(.3), std::sin(.3), -std::sin(.3), std::cos(.3), 0, 0});
            if (k) box(sr_rect(0, 0, 0, 0), none, mask);
            sr_layer_set_mask(card, mask);
            SrSurface *s = sr_surface_create(200, 200, 2);
            sr_surface_render(s, root, 0, white);
            a[k] = sr_surface_copy_image(s);
            for (void *o : {(void *)mask, (void *)root, (void *)s}) sr_release(o);
        }
        const auto p = read(a[0]).v, q = read(a[1]).v;
        int most = 0;
        size_t off = 0;
        for (size_t i = 0; i < p.size(); i++) { const int d = std::abs(p[i] - q[i]); most = std::max(most, d); off += d > 8; }
        const bool clips = single && kind >= 1 && kind <= 3;  // a clip rounds the coverage of its edges a little differently
        CHECK(clips ? off < 40 && most <= 50 : most <= 3);
        if (!clips && most > 3) std::printf("simple_masks: kind %d turned %d single %d fade %g: %d\n", kind, turned, single, fade, most);
        sr_release(a[0]), sr_release(a[1]);
    }
    sr_release(soft);
}
// Pictures in soft light, and as masks, against the formulas. In a layer that isn't solid, Skia itself draws.
static void blended_rows() {
    const int w = 131, h = 60;
    std::vector<uint8_t> below(w * h * 4), above(w * h * 4);
    uint32_t seed = 5;
    auto any = [&](int n) { seed = seed * 1664525 + 1013904223; return (int)((seed >> 8) % n); };
    std::vector<int> modes = {SR_BLEND_SOFT_LIGHT, SR_BLEND_DESTINATION_IN};
    for (int i = SR_BLEND_GLASS_TINT_LIGHT; i <= SR_BLEND_GLASS_SECOND_DARK; i++) modes.push_back(i);
    for (int i = SR_BLEND_MATERIAL_FIRST_LIGHT; i <= SR_BLEND_MATERIAL_TEXT_LAST; i++) modes.push_back(i);
    for (int solid = 0; solid < 2; solid++) for (int mode : modes) for (double alpha : {1.0, 0.6}) {
        for (int i = 0; i < w * h; i++) {
            const int a = any(3) ? any(256) : any(2) * 255, b = solid || i / w % 3 ? 255 : any(256);
            for (int k = 0; k < 3; k++) above[i * 4 + k] = any(a + 1), below[i * 4 + k] = any(b + 1);
            above[i * 4 + 3] = a, below[i * 4 + 3] = b;
        }
        if (mode != SR_BLEND_DESTINATION_IN) std::fill_n(above.begin(), w * 20 * 4, 0);
        SrImage *images[2] = {sr_image_create_rgba(below.data(), w, h, w * 4, true, 1), sr_image_create_rgba(above.data(), w, h, w * 4, true, 1)};
        SrContext *c = sr_context_create_bitmap(w, h, 1);
        sr_context_draw_image(c, images[0], sr_rect(0, 0, w, h));
        sr_context_set_blend_mode(c, (SrBlendMode)mode);
        sr_context_set_alpha(c, alpha);
        sr_context_draw_image(c, images[1], sr_rect(0, 0, w, h));
        SrImage *got = sr_context_copy_image(c);
        std::vector<uint8_t> v(w * h * 4);
        sr_image_read_rgba(got, v.data(), w * 4, true);
        double most = 0;
        for (int i = 0; i < w * h; i++) for (int k = 0; k < 4; k++) {
            const double sa = above[i * 4 + 3] / 255. * alpha, s = above[i * 4 + k] / 255. * alpha, da = below[i * 4 + 3] / 255., d = below[i * 4 + k] / 255.;
            double want = d * sa;
            if (mode == SR_BLEND_SOFT_LIGHT) {
                const double m = da > 0 ? d / da : 0, up = 2 * s - sa, light = 4 * d <= da ? (16 * m * m + 4 * m) * (m - 1) + 7 * m : std::sqrt(m) - m;
                want = k == 3 ? sa + da * (1 - sa) : s * (1 - da) + d * (1 - sa) + (up <= 0 ? d * (sa + up * (1 - m)) : d * sa + da * up * light);
            }
            if (mode >= SR_BLEND_GLASS_TINT_LIGHT) {
                static const double sums[26][4] = {{0, -0.194, 0.191, -0.074}, {0, -0.196, 0.068, -0.328}, {0, 0, 0.4, 0}, {0.33, 0, 0, 0}, {0, 0, 0.67, 0}, {0.55, 0, 0, 0},
                    {0, -0.961, -0.033, -1.559}, {0, -0.713, -0.497, -1.206}, {0, -0.385, 0.011, -0.524}, {0, -0.381, -0.177, -0.556}, {0, -0.244, 0.088, -0.232}, {0, -0.096, -0.119, -0.126},
                    {0, -0.144, -0.061, -0.865}, {0, 0.024, -0.881, -0.907}, {0, -1.605, 0.033, -2.323}, {0, -0.761, -0.917, -1.721}, {0, 0.017, -0.046, -0.823},
                    {0, -0.628, -1.029, -1.690}, {0, -2.235, 0.080, -3.009}, {0, -2.200, -0.975, -3.199}, {0, -2.140, 0.059, -2.911}, {0, -2.393, -1.103, -3.476},
                    {0, -0.142, -0.040, -0.839}, {0, 0.027, -0.875, -0.876}, {0, 0.026, -0.033, -0.800}, {0, -0.603, -1.022, -1.631}};
                static const double alone[6] = {0.45, 0.497, 0.145, 0.177, 0.08, 0.119};
                const double a = sa * (mode < SR_BLEND_MATERIAL_FIRST_LIGHT || mode >= SR_BLEND_MATERIAL_TEXT_LIGHT ? 1 : std::lerp(alone[mode - SR_BLEND_MATERIAL_FIRST_LIGHT], 1, da)) + da * (1 - sa);
                auto one = [&](const std::vector<uint8_t> &from, int k) { return from[i * 4 + k] / 255.; };
                auto luma = [](double r, double g, double b) { return 0.2126 * r + 0.7152 * g + 0.0722 * b; };
                if (k == 3) want = a;
                else if (mode >= SR_BLEND_GLASS_FILL_LIGHT) {
                    const double *u = sums[mode >= SR_BLEND_MATERIAL_FIRST_LIGHT ? 6 + mode - SR_BLEND_MATERIAL_FIRST_LIGHT : mode - SR_BLEND_GLASS_FILL_LIGHT];
                    want = std::clamp(s * u[0] + d * (1 - u[1] * sa) + (u[3] * luma(one(below, 0), one(below, 1), one(below, 2)) - u[2]) * sa, 0., a);
                } else {
                    const bool dark = mode == SR_BLEND_GLASS_TINT_DARK;
                    double c[3], x[3], o[3], sum = 0, own = 0;
                    for (int j = 0; j < 3; j++) c[j] = one(above, j) * alpha / std::max(sa, 0.001), o[j] = one(below, j) / std::max(da, 0.001);
                    for (int j = 0; j < 3; j++) x[j] = dark ? o[j] : 1 - o[j], sum += dark ? c[j] : 1 - c[j], own += (dark ? c[j] : 1 - c[j]) * x[j];
                    own /= std::max(sum, 0.001);
                    const double strong = std::max({c[0], c[1], c[2]}) - std::min({c[0], c[1], c[2]}), all = luma(x[0], x[1], x[2]);
                    const double t = dark ? c[k] + (0.483 + 0.113 * strong + 0.059 * c[0]) * (own + (all - own) * 0.285 * c[0]) : c[k] - (0.442 - 0.234 * strong + 0.128 * c[k]) * own;
                    want = std::clamp(std::clamp(c[k] + (t - c[k]) * da, 0., 1.) * sa + d * (1 - sa), 0., a);
                }
            }
            most = std::max(most, std::abs(want * 255 - v[i * 4 + k]));
        }
        CHECK(most <= 1.7);
        if (most > 1.7) std::printf("blended_rows: mode %d solid %d alpha %g: %g\n", mode, solid, alpha, most);
        for (void *o : {(void *)images[0], (void *)images[1], (void *)got, (void *)c}) sr_release(o);
    }
}
// A layer with one drawing blends without a layer around it. One with an empty sublayer goes the long way, and looks the same.
static void empty_masked_layers() {
    SrLayer *root = box(sr_rect(0, 0, 40, 40), none), *held = box(sr_rect(0, 0, 40, 40), none, root), *inner = box(sr_rect(0, 0, 40, 40), red, held), *mask = box(sr_rect(0, 0, 20, 40), blue);
    sr_layer_set_mask(held, mask);
    CHECK(is(render(root, 40, 40, 1).at(10, 10), 255, 0, 0) && is(render(root, 40, 40, 1).at(30, 10), 255, 255, 255));
    sr_layer_set_number(inner, SR_HIDDEN, 1);
    CHECK(is(render(root, 40, 40, 1).at(10, 10), 255, 255, 255));
    SrLayer *deep = box(sr_rect(5, 5, 10, 10), green, box(sr_rect(0, 0, 20, 20), none, held));  // seen again as soon as anything further in draws
    CHECK(is(render(root, 40, 40, 1).at(10, 10), 0, 255, 0));
    // A shadow with a path of its own, as menus have it, needs nothing else in the layer.
    sr_layer_set_number(deep, SR_HIDDEN, 1);
    CHECK(is(render(root, 40, 40, 1).at(10, 10), 255, 255, 255));
    SrPath *cast = sr_path_create();
    sr_path_add_rect(cast, sr_rect(0, 0, 40, 40));
    for (SrLayer *l : {held, inner}) {
        sr_layer_set_number(l, SR_HIDDEN, 0), sr_layer_set_color(l, SR_BACKGROUND_COLOR, none);
        sr_layer_set_shadow_path(l, cast), sr_layer_set_color(l, SR_SHADOW_COLOR, blue);
        sr_layer_set_number(l, SR_SHADOW_RADIUS, 0), sr_layer_set_point(l, SR_SHADOW_OFFSET, 0, 0), sr_layer_set_number(l, SR_SHADOW_OPACITY, 1);
        CHECK(is(render(root, 40, 40, 1).at(10, 10), 0, 0, 255) && is(render(root, 40, 40, 1).at(30, 10), 255, 255, 255));
        sr_layer_set_number(l, SR_SHADOW_OPACITY, 0);
        CHECK(is(render(root, 40, 40, 1).at(10, 10), 255, 255, 255));
    }
    sr_release(cast); sr_release(mask); sr_release(root);
}
static void blending_layers() {
    std::vector<uint8_t> v(40 * 30 * 4);
    for (int i = 0; i < 40 * 30; i++) v[i * 4 + 3] = (i % 40) * 6, v[i * 4] = v[i * 4 + 3] / 2, v[i * 4 + 1] = v[i * 4 + 3] * (i / 40) / 30;
    SrImage *soft = sr_image_create_rgba(v.data(), 40, 30, 160, true, 1);
    for (int mode = SR_BLEND_MULTIPLY; mode <= SR_BLEND_EXCLUSION; mode++) for (int kind = 0; kind < 3; kind++) for (double fade : {1.0, 0.4}) {
        SrImage *a[2];
        for (int k = 0; k < 2; k++) {
            SrLayer *root = box(sr_rect(0, 0, 120, 100), sr_rgba(.9, .7, .2, 1));
            for (int i = 0; i < 6; i++) box(sr_rect(i * 20, 10, 20, 60), sr_rgba(i / 5., .3, 1 - i / 5., 1), root);
            SrLayer *l = sr_layer_create(kind == 2 ? SR_LAYER_GRADIENT : SR_LAYER_PLAIN);
            sr_layer_set_frame(l, sr_rect(10.3, 5.6, 90, 80));
            sr_layer_set_number(l, SR_BLEND_MODE, mode), sr_layer_set_number(l, SR_OPACITY, fade), sr_layer_set_number(l, SR_CORNER_RADIUS, 12);
            const double c[8] = {.2, .8, .4, 1, .9, .1, .5, .3};
            if (kind == 0) sr_layer_set_color(l, SR_BACKGROUND_COLOR, sr_rgba(.3, .8, .6, .7));
            if (kind == 1) sr_layer_set_image(l, soft);
            if (kind == 2) sr_layer_set(l, SR_GRADIENT_COLORS, c, 8);
            if (k) box(sr_rect(0, 0, 0, 0), none, l);
            sr_layer_insert(root, l, -1);
            SrSurface *s = sr_surface_create(120, 100, 2);
            sr_surface_render(s, root, 0, sr_rgba(1, 1, 1, 1));
            a[k] = sr_surface_copy_image(s);
            for (void *o : {(void *)l, (void *)root, (void *)s}) sr_release(o);
        }
        const auto p = read(a[0]).v, q = read(a[1]).v;
        int most = 0;
        for (size_t i = 0; i < p.size(); i++) most = std::max(most, std::abs(p[i] - q[i]));
        CHECK(most <= 4);
        if (most > 4) std::printf("blending_layers: mode %d kind %d fade %g: %d\n", mode, kind, fade, most);
        sr_release(a[0]), sr_release(a[1]);
    }
    sr_release(soft);
}
static void own_memory() {
    const SrColor white = sr_rgba(1, 1, 1, 1);
    const int w = 600, h = 800, stride = w * 4 + 64;
    std::vector<uint8_t> memory[2] = {std::vector<uint8_t>(stride * h, 0x5a), std::vector<uint8_t>(stride * h, 0xa5)};
    auto same = [&](const std::vector<uint8_t> &m, SrImage *image) {
        auto p = read(image).v;
        bool ok = p.size() == (size_t)w * h * 4;
        for (int y = 0; ok && y < h; y++) ok = !memcmp(m.data() + y * stride, p.data() + y * w * 4, w * 4) && m[y * stride + w * 4] == m[h * stride - 1];
        sr_release(image);
        return ok;
    };
    SrLayer *root = box(sr_rect(0, 0, 300, 400), white), *card = box(sr_rect(20, 30, 100, 80), sr_rgba(1, 0, 0, 0.5), root);
    glass(sr_rect(60, 90, 200, 80), 30, SR_GLASS_REGULAR, root);
    SrSurface *ours = sr_surface_create(300, 400, 2), *own = sr_surface_create(300, 400, 2);
    CHECK(!sr_surface_set_pixels(ours, memory[0].data(), w * 4 - 4));
    for (int i = 0; i < 4; i++) {
        sr_layer_set_frame(card, sr_rect(20 + i * 7, 30, 100, 80));
        CHECK(sr_surface_set_pixels(ours, memory[i % 2].data(), stride));
        int64_t row = 0;
        CHECK(sr_surface_render(ours, root, 0, white) && sr_surface_pixels(ours, &row) == memory[i % 2].data() && row == stride);
        sr_surface_render(own, root, 0, white);
        CHECK(same(memory[i % 2], sr_surface_copy_image(own)));
    }
    // Nothing new: the last frame stays the last frame, and the memory waits for the next.
    while (sr_surface_render(ours, root, 0, white)) {}
    const void *last = sr_surface_pixels(ours, nullptr);
    std::fill(memory[0].begin(), memory[0].end(), 1);
    std::fill(memory[1].begin(), memory[1].end(), 1);
    CHECK(sr_surface_set_pixels(ours, memory[0].data(), stride) && !sr_surface_render(ours, root, 0, white));
    CHECK(sr_surface_pixels(ours, nullptr) == last && memory[0][0] == 1);
    sr_layer_set_frame(card, sr_rect(20, 60, 100, 80));
    CHECK(sr_surface_render(ours, root, 0, white) && sr_surface_pixels(ours, nullptr) == memory[0].data());
    CHECK(sr_surface_set_pixels(ours, nullptr, 0));
    sr_layer_set_frame(card, sr_rect(20, 90, 100, 80));
    CHECK(sr_surface_render(ours, root, 0, white) && sr_surface_pixels(ours, nullptr) != memory[0].data());
    sr_release(ours);
    sr_release(own);
    // The same for a context.
    SrContext *on = sr_context_create_frame_on(memory[1].data(), w, h, stride, 2), *plain = sr_context_create_bitmap(w, h, 2);
    for (SrContext *c : {on, plain}) sr_layer_render(root, c, 0);
    sr_context_flush(on);
    CHECK(same(memory[1], sr_context_copy_image(plain)));
    CHECK(!sr_context_create_frame_on(nullptr, w, h, stride, 2));
    sr_release(on);
    sr_release(plain);
    sr_release(root);
}
// Soft circles in groups that fade and blend: the blur's layer does that itself, with the same pixels as a picture of it that is blended afterwards.
static void blended_blurs() {
    const int w = 500, h = 1300;
    auto circle = [](SrContext *c, int i) {
        sr_context_begin_filter_layer(c, 24, nullptr);
        sr_context_set_fill_color(c, {i % 2 ? 1. : .1, .3 * (i % 3), i % 2 ? .2 : 1, i % 4 ? 1 : .6});
        SrPath *path = sr_path_create();
        sr_path_add_ellipse(path, {{-60. + 90 * (i % 4), -40. + 110 * i}, {260, 260}});
        sr_context_draw_path(c, path, SR_DRAW_FILL);
        sr_release(path);
        sr_context_end_layer(c);
    };
    const SrBlendMode modes[] = {SR_BLEND_SCREEN, SR_BLEND_PLUS_LIGHTER, SR_BLEND_MULTIPLY, SR_BLEND_NORMAL};
    int most = 0;
    for (const SrBlendMode mode : modes) for (const double alpha : {1., .4}) {
        std::vector<uint8_t> pixels[2] = {std::vector<uint8_t>(w * h * 4), std::vector<uint8_t>(w * h * 4)};
        for (int way = 0; way < 2; way++) {
            SrContext *c = sr_context_create_bitmap(w, h, 1);
            sr_context_set_fill_color(c, {.2, .5, .3, 1});
            sr_context_fill_rect(c, {{0, 0}, {w, h * .7}});
            for (int i = 0; i < 10; i++) {
                sr_context_save(c);
                sr_context_set_blend_mode(c, mode);
                sr_context_set_alpha(c, alpha);
                if (way) {
                    SrContext *own = sr_context_create_bitmap(w, h, 1);
                    circle(own, i);
                    SrImage *image = sr_context_copy_image(own);
                    sr_context_draw_image(c, image, {{0, 0}, {w, h}});
                    sr_release(image), sr_release(own);
                } else {
                    sr_context_begin_layer(c);
                    circle(c, i);
                    sr_context_end_layer(c);
                }
                sr_context_restore(c);
            }
            SrImage *image = sr_context_copy_image(c);
            sr_image_read_rgba(image, pixels[way].data(), w * 4, true);
            sr_release(image), sr_release(c);
        }
        for (size_t i = 0; i < pixels[0].size(); i++) most = std::max(most, std::abs(pixels[0][i] - pixels[1][i]));
    }
    CHECK(most <= 5);
    if (most > 5) std::printf("%d\n", most);
}
// A gradient that fills what a group holds, also where recordings begin left of 0: the shape's edges stay, and what is around it does too.
static void filled_with_gradient() {
    for (const double fade : {1., .5}) for (const bool recorded : {false, true}) {
        SrContext *c = recorded ? sr_context_create_recording_rect({{-5, -5}, {130, 130}}) : sr_context_create_bitmap(120, 120, 1);
        sr_context_set_fill_color(c, {0, 0, 1, 1});
        sr_context_fill_rect(c, {{-5, -5}, {130, 130}});
        sr_context_begin_layer(c);
        sr_context_set_fill_color(c, {0, 0, 0, 1});
        sr_context_fill_rect(c, {{20.5, 20}, {40, 60}});
        sr_context_save(c);
        sr_context_set_blend_mode(c, SR_BLEND_SOURCE_IN);
        sr_context_begin_layer(c);
        const SrColor colors[2] = {{1, 0, 0, fade}, {0, 1, 0, fade}};
        const double at[2] = {0, 1};
        sr_context_draw_gradient(c, SR_GRADIENT_LINEAR, colors, at, 2, {0, 0}, 0, {0, 100}, 0, SR_GRADIENT_DRAW_BEFORE | SR_GRADIENT_DRAW_AFTER);
        sr_context_end_layer(c);
        sr_context_restore(c);
        sr_context_end_layer(c);
        if (recorded) {
            SrPicture *picture = sr_context_finish_recording(c);
            sr_release(c);
            c = sr_context_create_bitmap(120, 120, 1);
            sr_context_draw_picture(c, picture);
            sr_release(picture);
        }
        std::vector<uint8_t> p(120 * 120 * 4);
        SrImage *image = sr_context_copy_image(c);
        sr_image_read_rgba(image, p.data(), 480, true);
        sr_release(image), sr_release(c);
        auto near = [&](int x, int y, double r, double g, double b) {
            const uint8_t *v = &p[(size_t)(y * 120 + x) * 4];
            return std::abs(v[0] - r * 255) < 3 && std::abs(v[1] - g * 255) < 3 && std::abs(v[2] - b * 255) < 3 && v[3] == 255;
        };
        CHECK(near(5, 50, 0, 0, 1) && near(40, 100, 0, 0, 1) && near(19, 50, 0, 0, 1));
        CHECK(near(40, 50, .495 * fade, .505 * fade, 1 - fade) && near(20, 50, .2475 * fade, .2525 * fade, 1 - fade / 2));
    }
}
// Small things with shadows are worked out together, each on a core of its own. One by one, the cores share each. The pixels are the same.
static void shadows_together() {
    const int w = 1200, h = 1300;
    std::vector<uint8_t> pixels[2] = {std::vector<uint8_t>(w * h * 4), std::vector<uint8_t>(w * h * 4)};
    for (int way = 0; way < 2; way++) {
        SrContext *c = sr_context_create_bitmap(w, h, 2);
        sr_context_set_fill_color(c, {.9, .95, 1, 1});
        sr_context_fill_rect(c, {{0, 0}, {600, 500}});
        for (int i = 0; i < 14; i++) {
            sr_context_save(c);
            sr_context_translate(c, 90 + 135 * (i % 4), 80 + 150 * (i / 4));
            sr_context_rotate(c, .1 * i);
            sr_context_set_alpha(c, i % 5 ? 1 : .6);
            if (i % 3) sr_context_set_shadow(c, {4, 6}, 6 + 3 * i, {0, 0, .3, .6});
            if (i % 3) sr_context_begin_layer(c); else sr_context_begin_filter_layer(c, 3 + i, nullptr);
            sr_context_set_fill_color(c, {.1 * i, 1 - .05 * i, .4, i % 4 ? 1 : .7});
            sr_context_fill_rect(c, {{-50, -60}, {i == 7 ? 420. : 100., 120}});
            sr_context_set_fill_color(c, {1, 1, 1, .5});
            sr_context_fill_rect(c, {{-20, -20}, {30, 90}});
            sr_context_end_layer(c);
            sr_context_restore(c);
            if (way) sr_release(sr_context_copy_image(c));
        }
        SrImage *image = sr_context_copy_image(c);
        sr_image_read_rgba(image, pixels[way].data(), w * 4, true);
        sr_release(image), sr_release(c);
    }
    int most = 0;
    for (size_t i = 0; i < pixels[0].size(); i++) most = std::max(most, std::abs(pixels[0][i] - pixels[1][i]));
    CHECK(most <= 2);
    if (most > 2) std::printf("%d\n", most);
}
// Mesh gradients, as in SwiftUI
static void mesh() {
    // Straight lines between the crossings, which `bend` moves
    auto draw = [](int side, double low, double high, double bend, const std::vector<float> &colors, const float *back, bool perceptual) {
        std::vector<float> points;
        const double step = (high - low) / (side - 1);
        for (int i = 0; i < side * side; i++) {
            const int x = i % side, y = i / side;
            const bool inner = x > 0 && x < side - 1 && y > 0 && y < side - 1;
            const double px = low + step * x + (inner ? bend * std::sin(i * 2.) : 0), py = low + step * y + (inner ? bend * std::cos(i * 3.) : 0);
            for (double v : {px, py, px - step / 3, py, px, py - step / 3, px + step / 3, py, px, py + step / 3}) points.push_back((float)v);
        }
        std::vector<uint8_t> pixels(101 * 101 * 4);
        SrImage *image = sr_image_create_mesh(side, side, points.data(), colors.data(), back, true, perceptual, 101, 101);
        CHECK(image && sr_image_read_rgba(image, pixels.data(), 404, true));
        sr_release(image);
        return pixels;
    };
    const float clear[4] = {}, blue[4] = {0, 0, 1, 1};
    const std::vector<float> across = {0, 0, 0, 1, 1, 1, 1, 1, 0, 0, 0, 1, 1, 1, 1, 1}, half(16, .5f), oklab = {0, 0, 0, 1, 1, 0, 0, 1, 0, 0, 0, 1, 1, 0, 0, 1};
    auto a = draw(2, 0, 1, 0, across, clear, false);
    bool right = true;
    for (int y = 0; y < 101; y++) for (int x = 0; x < 101; x++) for (int c = 0; c < 4; c++) right &= std::abs(a[(size_t)(y * 101 + x) * 4 + (size_t)c] - (c == 3 ? 255 : (3 - (x + .5) / 50.5) * std::pow((x + .5) / 101, 2) * 255)) < 1.6;
    CHECK(right);
    {
        // Two columns of a blue that gets thinner and then turns to white. These are how much of the blue is left on white, measured on an iPhone.
        const float rows[7][4] = {{.0667f, .1882f, .6078f, 1}, {.0333f, .0941f, .3039f, .5f}, {.01674f, .04723f, .15254f, .25096f}, {1, 1, 1, 1}, {1, 1, 1, 1}, {1, 1, 1, 1}, {1, 1, 1, 1}};
        std::vector<float> points, colors;
        for (int i = 0; i < 14; i++) {
            const float px = (float)(i % 2), py = (float)(i / 2) / 6;
            for (float v : {px, py, px - 1 / 3.f, py, px, py - 1 / 18.f, px + 1 / 3.f, py, px, py + 1 / 18.f}) points.push_back(v);
            colors.insert(colors.end(), rows[i / 2], rows[i / 2] + 4);
        }
        std::vector<uint8_t> pixels(2 * 600 * 4);
        SrImage *image = sr_image_create_mesh(2, 7, points.data(), colors.data(), clear, true, false, 2, 600);
        CHECK(image && sr_image_read_rgba(image, pixels.data(), 8, true));
        sr_release(image);
        const struct { double at, left; } seen[] = {{.126, .987}, {.377, .876}, {.628, .71}, {.879, .556}, {1.13, .453}, {1.381, .368}, {1.632, .295}, {1.883, .258}, {2.134, .239}, {2.385, .166}, {2.636, .077}, {2.887, .007}};
        for (auto s : seen) {
            const uint8_t *p = &pixels[(size_t)(s.at * 100) * 8];
            const double left = (p[3] - p[0]) / 255. / (1 - .0667);
            if (std::fabs(left - s.left) > .015) printf("mesh at %.3f: %.3f, not %.3f\n", s.at, left, s.left);
            CHECK(std::fabs(left - s.left) <= .015);
        }
    }
    a = draw(2, .3, .7, 0, half, clear, false);
    CHECK(a[(10 * 101 + 10) * 4 + 3] == 0 && a[(50 * 101 + 50) * 4] == 128 && a[(50 * 101 + 50) * 4 + 3] == 128);
    a = draw(2, .3, .7, 0, half, blue, false);
    CHECK(a[(10 * 101 + 10) * 4] == 0 && a[(10 * 101 + 10) * 4 + 2] == 255 && a[(10 * 101 + 10) * 4 + 3] == 255);
    // Half of Oklab's lightness is an eighth of the light, a gray of 99.
    a = draw(2, 0, 1, 0, oklab, clear, true);
    CHECK(std::abs(a[(50 * 101 + 50) * 4] - 99) < 2 && a[(50 * 101 + 100) * 4] > 250 && std::abs(a[(50 * 101 + 50) * 4 + 2] - 99) < 2);
    // No pixel falls between two pieces, however the lines bend.
    a = draw(5, 0, 1, .12, std::vector<float>(100, 1), clear, false);
    right = true;
    for (uint8_t v : a) right &= v == 255;
    CHECK(right);
    CHECK(!sr_image_create_mesh(1, 2, across.data(), across.data(), clear, true, false, 10, 10));
}
// A soft mask over the whole of a page that is mostly empty: only what is there gets masked, copied and cleared.
static void masked_parts() {
    const int w = 600, h = 1600;
    int most = 0, drawn = 0;
    for (int step = 0; step < 12; step++) {  // the buffers of one step hold what the last one left
        std::vector<uint8_t> pixels[2] = {std::vector<uint8_t>(w * h * 4), std::vector<uint8_t>(w * h * 4)};
        SrLayer *root = box({{0, 0}, {300, 800}}, {1, 1, 1, 1}), *page = box({{0, 0}, {300, 800}}, none, root);
        box({{10, 60. * step}, {120, 90}}, {.1, .4, .8, 1}, page);
        SrLayer *bar = box({{40, 60. * step + 20}, {200, 40}}, none, page);
        sr_layer_set_number(bar, SR_BACKDROP_BLUR_RADIUS, 8);
        if (step % 4 == 3) box({{200, 700}, {60, 80}}, {.8, .4, .1, .5}, page);
        SrLayer *mask = sr_layer_create(SR_LAYER_GRADIENT);
        sr_layer_set_frame(mask, {{0, 0}, {300, 800}});
        const double colors[12] = {0, 0, 0, .2, 0, 0, 0, 1, 0, 0, 0, .3};
        sr_layer_set(mask, SR_GRADIENT_COLORS, colors, 12);
        box({{0, 0}, {0, 0}}, none, mask);  // or it would need no layer
        sr_layer_set_mask(page, mask);
        if (step % 2) sr_layer_set_number(page, SR_OPACITY, .7);
        for (int direct = 0; direct < 2; direct++) {
            SrContext *c = direct ? sr_context_create_bitmap_on(pixels[1].data(), w, h, w * 4, SR_PIXELS_RGBA, 2) : sr_context_create_frame_on(pixels[0].data(), w, h, w * 4, 2);
            sr_layer_render(root, c, 0);
            sr_context_flush(c);
            sr_release(c);
        }
        for (size_t i = 0; i < pixels[0].size(); i++) most = std::max(most, std::abs(pixels[0][i] - pixels[1][i])), drawn += pixels[0][i] < 200;
        sr_release(mask), sr_release(root);
    }
    if (most > 2) std::printf("masked parts: %d\n", most);
    CHECK(most <= 2);
    CHECK(drawn > 100000);
}
// The straight sides of a tall frame are worked out once and repeated. A short one, where they aren't, has the same corners.
static void tall_frames() {
    uint32_t seed = 11;
    auto any = [&](double from, double to) { seed = seed * 1664525 + 1013904223; return from + (to - from) * (seed >> 8) / 16777216.; };
    int wrong = 0, empty = 0;
    for (int scene = 0; scene < 60; scene++) {
        const int w = 200, h = 1300, more = 1 + (int)any(100, 1100), low = 62;
        const double x = any(-20, 60), y = any(0, 4), width = any(40, 180), height = any(50, 57), corner = any(3, 20), line = any(1.5, 6), solid = any(0, 1) < .5 ? 1 : .6;
        std::vector<uint8_t> pixels[2] = {std::vector<uint8_t>(w * h * 4), std::vector<uint8_t>(w * h * 4)};
        for (int tall = 0; tall < 2; tall++) {
            SrContext *c = scene % 2 ? sr_context_create_frame_on(pixels[tall].data(), w, h, w * 4, 1) : sr_context_create_bitmap_on(pixels[tall].data(), w, h, w * 4, SR_PIXELS_RGBA, 1);
            SrPath *p = sr_path_create();
            const SrRect r = sr_rect(x, y, width, height + (tall ? more : 0));
            sr_path_add_rounded_rect(p, r, corner, corner);
            sr_context_set_fill_color(c, sr_rgba(.8, .3, .1, solid));
            sr_context_set_stroke_color(c, sr_rgba(.1, .3, .8, solid));
            sr_context_set_line_width(c, line);
            if (scene % 3 == 0) sr_context_draw_path(c, p, SR_DRAW_STROKE);
            else {
                sr_path_add_rounded_rect(p, sr_rect(x + line, y + line, width - 2 * line, r.size.height - 2 * line), corner / 2, corner / 2);
                if (scene % 3 == 1) sr_context_draw_path(c, p, SR_DRAW_EVEN_ODD);
                else sr_context_clip_path(c, p, true), sr_context_fill_rect(c, sr_rect(0, 0, w, h));
            }
            sr_context_flush(c);
            sr_release(c);
            sr_release(p);
        }
        // Down to the middle of the short one, its middle row again and again, and the rest
        bool any_pixel = false;
        for (int i = 0; i < low + more; i++) {
            const uint8_t *a = &pixels[1][i * w * 4], *b = &pixels[0][(i < 27 ? i : i < 27 + more ? 27 : i - more) * w * 4];
            for (int k = 0; k < w * 4; k++) wrong += std::abs(a[k] - b[k]) > 4, any_pixel |= b[k] != 0;
        }
        empty += !any_pixel;
    }
    // Skia itself is off in a pixel here and there.
    if (wrong > 30) std::printf("tall frames: %d wrong\n", wrong);
    CHECK(wrong <= 30);
    CHECK(empty == 0);
}
// What is blurred or recolored behind a layer, inside something that fades: half of it, mixed with what is there.
static void backdrop_in_a_fade() {
    const double grey[20] = {0, 0, 0, 0, .5, 0, 0, 0, 0, .5, 0, 0, 0, 0, .5, 0, 0, 0, 1, 0};
    for (const bool blurs : {false, true}) for (const double opacity : {.25, .5, 1.}) for (const bool direct : {false, true}) {
        SrLayer *root = box({{0, 0}, {300, 400}}, {1, 0, 0, 1}), *group = box({{20, 20}, {260, 360}}, none, root), *l = box({{30, 30}, {200, 300}}, none, group);
        box({{0, 0}, {20, 20}}, {0, 0, 1, 1}, group);
        sr_layer_set_number(group, SR_OPACITY, opacity);
        sr_layer_set(l, SR_BACKDROP_COLOR_MATRIX, grey, 20);
        if (blurs) sr_layer_set_number(l, SR_BACKDROP_BLUR_RADIUS, 10);
        std::vector<uint8_t> pixels(600 * 800 * 4);
        SrContext *c = direct ? sr_context_create_bitmap_on(pixels.data(), 600, 800, 2400, SR_PIXELS_RGBA, 2) : sr_context_create_bitmap(600, 800, 2);
        sr_layer_render(root, c, 0);
        SrImage *i = sr_context_copy_image(c);
        const Pixels p = read(i);
        auto near = [&](int x, int y, double r, double g, double b) {
            const uint8_t *q = &p.v[(y * 600 + x) * 4];
            CHECK(std::abs(q[0] - r) < 3 && std::abs(q[1] - g) < 3 && std::abs(q[2] - b) < 3 && q[3] == 255);
        };
        near(300, 400, 255 - 127.5 * opacity, 127.5 * opacity, 127.5 * opacity);  // in the middle of the backdrop
        near(60, 60, 255 * (1 - opacity), 0, 255 * opacity);                       // the group's own square
        near(80, 700, 255, 0, 0);                                                  // the group, where it is empty
        near(10, 10, 255, 0, 0);
        sr_release(i); sr_release(c); sr_release(root);
    }
}
// The same behind a mask: it says how much of the blurred or recolored page shows.
static void backdrop_in_a_mask() {
    const double grey[20] = {0, 0, 0, 0, .5, 0, 0, 0, 0, .5, 0, 0, 0, 0, .5, 0, 0, 0, 1, 0}, half[8] = {0, 0, 0, .5, 0, 0, 0, .5};
    for (const bool blurs : {false, true}) for (const bool gradient : {false, true}) for (const bool inside : {false, true}) {
        SrLayer *root = box({{0, 0}, {300, 400}}, red), *outer = box({{20, 20}, {260, 360}}, none, root), *l = inside ? box({{0, 0}, {260, 360}}, none, outer) : outer;
        SrLayer *mask = sr_layer_create(gradient ? SR_LAYER_GRADIENT : SR_LAYER_PLAIN);
        sr_layer_set_frame(mask, {{0, 0}, {260, 180}});
        if (gradient) sr_layer_set(mask, SR_GRADIENT_COLORS, half, 8); else sr_layer_set_color(mask, SR_BACKGROUND_COLOR, {0, 0, 0, .5});
        sr_layer_set_mask(outer, mask);
        sr_layer_set(l, SR_BACKDROP_COLOR_MATRIX, grey, 20);
        if (blurs) sr_layer_set_number(l, SR_BACKDROP_BLUR_RADIUS, 10);
        SrContext *c = sr_context_create_bitmap(600, 800, 2);
        sr_layer_render(root, c, 0);
        SrImage *i = sr_context_copy_image(c);
        const Pixels p = read(i);
        auto near = [&](int x, int y, double r, double g) {
            const uint8_t *q = &p.v[(y * 600 + x) * 4];
            CHECK(std::abs(q[0] - r) < 3 && std::abs(q[1] - g) < 3 && std::abs(q[2] - g) < 3 && q[3] == 255);
        };
        near(300, 200, 191, 64);
        near(300, 600, 255, 0);  // where the mask ends
        near(10, 10, 255, 0);
        sr_release(i); sr_release(c); sr_release(mask); sr_release(root);
    }
}
// A recording of a layer in perspective knows where it draws, on both sides of the screen's middle.
static void tilted_layers() {
    const int w = 1200;
    for (int axis = 0; axis < 2; axis++) for (double degrees : {20.0, -20.0, 60.0, 150.0}) {
        const double a = degrees * M_PI / 180, c = std::cos(a), s = std::sin(a), d = 60;
        const double x[16] = {1, 0, 0, 0, 0, c, s, -s / d, 0, -s, c, -c / d, 0, 0, 0, 1}, y[16] = {c, 0, -s, s / d, 0, 1, 0, 0, s, 0, c, -c / d, 0, 0, 0, 1};
        SrContext *r = sr_context_create_recording_rect(sr_rect(0, 0, 60, 60));
        sr_context_set_fill_color(r, sr_rgba(1, 0, 0, 1));
        sr_context_fill_rect(r, sr_rect(10, 10, 40, 40));
        SrPicture *p = sr_context_finish_recording(r);
        SrLayer *layer = sr_layer_create(SR_LAYER_PLAIN), *box = sr_layer_create(SR_LAYER_PLAIN);
        const double bounds[4] = {0, 0, 60, 60}, middle[2] = {30, 30};
        sr_layer_set(box, SR_BOUNDS, bounds, 4), sr_layer_set(layer, SR_BOUNDS, bounds, 4);
        sr_layer_set(layer, SR_POSITION, middle, 2), sr_layer_set(layer, SR_TRANSFORM, axis ? y : x, 16);
        sr_layer_set_picture(layer, p), sr_layer_insert(box, layer, -1);
        std::vector<uint32_t> pixels(w * w);
        SrContext *f = sr_context_create_frame_on(pixels.data(), w, w, w * 4, 3);
        sr_context_translate(f, 200, 200);
        sr_layer_render(box, f, 0);
        sr_context_flush(f);
        CHECK(pixels[690 * w + 690] != 0);
        for (void *o : {(void *)f, (void *)r, (void *)p, (void *)layer, (void *)box}) sr_release(o);
    }
}

// A card with a shadow and a round clip that turns: frames draw it flat first, which has to come out as if drawn in place.
static void tilted_cards() {
    const int w = 900, h = 900;
    for (double degrees : {-55.0, -12.0, 30.0}) for (int close = 0; close < 2; close++) {
        const double a = degrees * M_PI / 180, c = std::cos(a), s = std::sin(a), d = close ? 420 : 1500;
        const double turn[16] = {c, 0, -s, s / d, 0, 1, 0, 0, s, 0, c, -c / d, 0, 0, 0, 1};
        SrContext *r = sr_context_create_recording_rect(sr_rect(-100, -100, 500, 500));
        sr_context_save(r);
        sr_context_set_shadow(r, {0, 6}, 12, sr_rgba(0, 0, 0, 0.5));
        sr_context_begin_layer(r);
        SrPath *card = sr_path_create();
        sr_path_add_rounded_rect(card, sr_rect(20, 20, 260, 260), 30, 30);
        sr_context_clip_path(r, card, false);
        for (int i = 0; i < 40; i++) sr_context_set_fill_color(r, sr_rgba(i % 3 / 2.0, i % 4 / 3.0, i % 5 / 4.0, 1)), sr_context_fill_rect(r, sr_rect(i * 37 % 300, i * 61 % 300, 80, 60));
        sr_context_end_layer(r);
        sr_context_restore(r);
        SrPicture *p = sr_context_finish_recording(r);
        SrLayer *layer = sr_layer_create(SR_LAYER_PLAIN), *box = sr_layer_create(SR_LAYER_PLAIN);
        const double bounds[4] = {0, 0, 300, 300}, inside[4] = {-100, -100, 500, 500}, middle[2] = {150, 150};
        sr_layer_set(box, SR_BOUNDS, bounds, 4), sr_layer_set(layer, SR_BOUNDS, inside, 4);
        sr_layer_set(layer, SR_POSITION, middle, 2), sr_layer_set(layer, SR_TRANSFORM, turn, 16);
        sr_layer_set_picture(layer, p), sr_layer_insert(box, layer, -1);
        std::vector<uint8_t> pixels[2];
        for (int frame = 0; frame < 2; frame++) {
            pixels[frame].resize(w * h * 4);
            SrContext *f = frame ? sr_context_create_frame_on(pixels[1].data(), w, h, w * 4, 3) : sr_context_create_bitmap_on(pixels[0].data(), w, h, w * 4, SR_PIXELS_RGBA, 3);
            sr_context_set_fill_color(f, sr_rgba(1, 1, 0.9, 1));
            sr_context_fill_rect(f, sr_rect(0, 0, w, h));
            sr_layer_render(box, f, 0);
            sr_context_flush(f);
            sr_release(f);
        }
        long sum = 0, many = 0, drawn = 0;
        for (size_t i = 0; i < pixels[0].size(); i++) { const int e = std::abs(pixels[0][i] - pixels[1][i]); sum += e, many += e > 40; if (i % 4 == 2) drawn += pixels[1][i] != 230; }
        CHECK(drawn > 100000 && sum < (long)pixels[0].size() && many < 12000);
        for (void *o : {(void *)r, (void *)p, (void *)card, (void *)layer, (void *)box}) sr_release(o);
    }
}

// The same card for several frames, in which it turns, shrinks and at last changes color. Its flat picture is kept, and must fit each time.
// An app that writes into the pixels below a context gets them in each new image, and older images stay as they were.
static void written_pixels() {
    for (int f = 0; f < 12; f++) {
        const int format = f % 6, size = format < SR_PIXELS_ALPHA ? 4 : 1;
        const bool p3 = f >= 6, swap = format == SR_PIXELS_BGRA || format == SR_PIXELS_BGRX, solid = format == SR_PIXELS_RGBX || format == SR_PIXELS_BGRX;
        if (p3 && (size == 1 || solid)) continue;
        std::vector<uint8_t> px(20 * 10 * 4);
        SrContext *c = sr_context_create_bitmap_on(px.data(), 20, 10, 80, (SrPixelFormat)(format | (p3 ? SR_PIXELS_DISPLAY_P3 : 0)), 1);
        sr_context_shares_pixels(c);
        SrImage *made[3];
        const uint8_t levels[3] = {100, 7, 200};
        for (int k = 0; k < 3; k++) {
            for (int y = 0; y < 10; y++) for (int x = 0; x < 20; x++) std::memset(px.data() + y * 80 + x * size, levels[k], (size_t)size);  // gray, so it is the same in Display P3
            if (size == 4) px[swap ? 2 : 0] = 0;  // no red in the first one
            made[k] = sr_context_copy_image(c);
        }
        for (int k = 0; k < 3; k++) {
            uint8_t out[800];
            CHECK(sr_image_read_rgba(made[k], out, 80, true));
            const int v = format == SR_PIXELS_ALPHA ? 0 : levels[k], a = solid || format == SR_PIXELS_GRAY ? 255 : levels[k];
            CHECK(std::abs(out[796] - v) < 2 && std::abs(out[797] - v) < 2 && std::abs(out[798] - v) < 2 && out[799] == a);
            if (size == 4 && !p3) CHECK(out[0] == 0 && out[1] == v && out[2] == v);
            sr_release(made[k]);
        }
        sr_release(c);
    }
}
// A large picture drawn pixel for pixel into a bitmap goes there in strips. Its place, the clip, its alpha and earlier pictures have to hold.
static void large_pictures_in_bitmaps() {
    const int w = 700, h = 500;
    std::vector<uint8_t> in((size_t)(w * h * 4)), out(in.size());
    for (int y = 0; y < h; y++) for (int x = 0; x < w; x++) {
        uint8_t *p = in.data() + (y * w + x) * 4;
        p[3] = (uint8_t)(y % 256), p[0] = (uint8_t)(x % (p[3] + 1)), p[1] = (uint8_t)(y * 7 % (p[3] + 1)), p[2] = 0;
    }
    SrImage *i = sr_image_create_pixels(in.data(), w, h, w * 4, SR_PIXELS_RGBA, 1);
    for (double alpha : {1.0, 0.5}) {
        SrContext *c = sr_context_create_bitmap(w, h, 1);
        sr_context_set_fill_color(c, SrColor{0, 0, 1, 1});
        sr_context_fill_rect(c, sr_rect(0, 0, w, h));
        SrImage *before = sr_context_copy_image(c);
        sr_context_clip_rect(c, sr_rect(10, 20, 600, 470));
        sr_context_set_alpha(c, alpha);
        sr_context_draw_image(c, i, sr_rect(-30, 5, w, h));
        SrImage *after = sr_context_copy_image(c);
        CHECK(sr_image_read_rgba(before, out.data(), w * 4, true));
        int wrong = 0;
        for (int k = 0; k < w * h; k++) wrong += out[(size_t)k * 4] != 0 || out[(size_t)k * 4 + 2] != 255;
        CHECK(wrong == 0);
        CHECK(sr_image_read_rgba(after, out.data(), w * 4, true));
        wrong = 0;
        for (int y = 0; y < h; y++) for (int x = 0; x < w; x++) {
            const uint8_t *q = out.data() + (y * w + x) * 4;
            double want[4] = {0, 0, 255, 255};
            if (x >= 10 && x < 610 && y >= 20 && y < 490) {
                const uint8_t *p = in.data() + ((y - 5) * w + x + 30) * 4;
                for (int k = 0; k < 4; k++) want[k] = p[k] * alpha + want[k] * (1 - p[3] * alpha / 255);
            }
            for (int k = 0; k < 4; k++) wrong += std::abs(q[k] - want[k]) > 2;
        }
        CHECK(wrong == 0);
        sr_release(before); sr_release(after); sr_release(c);
    }
    sr_release(i);
}
// Pixels that an app made, in each order, and triangles in space.
static void pixels_and_triangles() {
    const int w = 37, h = 300, stride = w * 4 + 12;
    std::vector<uint8_t> in((size_t)(stride * h)), out((size_t)(w * h * 4));
    for (size_t i = 0; i < in.size(); i++) in[i] = (uint8_t)(i * 37 + i / 251);
    for (SrPixelFormat f : {SR_PIXELS_RGBA, SR_PIXELS_RGBX, SR_PIXELS_BGRA, SR_PIXELS_BGRX, SR_PIXELS_ALPHA, SR_PIXELS_GRAY}) {
        SrImage *i = sr_image_create_pixels(in.data(), w, h, stride, f, 1);
        CHECK(i && sr_image_read_rgba(i, out.data(), w * 4, true));
        int wrong = 0;
        for (int y = 0; y < h; y++) for (int x = 0; x < w; x++) {
            const uint8_t *p = in.data() + y * stride + x * (f < SR_PIXELS_ALPHA ? 4 : 1), *q = out.data() + (y * w + x) * 4;
            const bool swap = f == SR_PIXELS_BGRA || f == SR_PIXELS_BGRX, solid = f == SR_PIXELS_RGBX || f == SR_PIXELS_BGRX;
            uint8_t want[4] = {p[swap ? 2 : 0], p[1], p[swap ? 0 : 2], solid ? (uint8_t)255 : p[3]};
            if (f == SR_PIXELS_ALPHA) want[0] = want[1] = want[2] = 0, want[3] = p[0];
            if (f == SR_PIXELS_GRAY) want[0] = want[1] = want[2] = p[0], want[3] = 255;
            wrong += std::memcmp(q, want, 4) != 0;
        }
        CHECK(wrong == 0);
        sr_release(i);
    }
    CHECK(!sr_image_create_pixels(in.data(), w, h, w * 4 - 1, SR_PIXELS_BGRA, 1));
    // A red triangle over the upper left half, a blue one nearer over the lower left half, and a half clear green one between them over all of it
    const auto corner = [](float x, float y, float depth, float r, float g, float b, float a) { return SrCorner{x, y, depth, 0, {r, g, b, a}}; };
    const SrCorner all[] = {
        corner(0, 0, 2, 0, .5f, 0, .5f), corner(400, 0, 2, 0, .5f, 0, .5f), corner(0, 400, 2, 0, .5f, 0, .5f),
        corner(0, 0, 1, 1, 0, 0, 1), corner(200, 0, 1, 1, 0, 0, 1), corner(0, 200, 1, 1, 0, 0, 1),
        corner(0, 0, 3, 0, 0, 1, 1), corner(0, 200, 3, 0, 0, 1, 1), corner(200, 200, 3, 0, 0, 1, 1)};
    SrImage *i = sr_image_create_triangles(all, 9, 100, 110, 1);
    std::vector<uint8_t> px(100 * 110 * 4);
    CHECK(i && sr_image_read_rgba(i, px.data(), 400, true));
    const auto is = [&](int x, int y, int r, int g, int b, int a) {
        const uint8_t *p = px.data() + y * 400 + x * 4;
        return std::abs(p[0] - r) < 2 && std::abs(p[1] - g) < 2 && std::abs(p[2] - b) < 2 && std::abs(p[3] - a) < 2;
    };
    CHECK(is(50, 10, 128, 128, 0, 255));
    CHECK(is(10, 50, 0, 0, 255, 255));
    CHECK(is(90, 50, 0, 128, 0, 128));
    CHECK(is(50, 105, 0, 128, 0, 128));
    CHECK(px[40 * 400 + 160 + 3] == 255);  // where the two solid ones meet
    CHECK(is(99, 109, 0, 0, 0, 0));
    sr_release(i);
    i = sr_image_create_triangles(nullptr, 0, 5, 5, 1);
    CHECK(i && sr_image_read_rgba(i, px.data(), 20, true) && px[0] == 0 && px[99] == 0);
    sr_release(i);
}
static void tilted_cards_go_on() {
    const int w = 900, h = 900;
    long worst = 0;
    for (int frame = 0; frame < 14; frame++) {
        const double a = (-40 + frame * 6) * M_PI / 180, c = std::cos(a), s = std::sin(a), d = 1500, size = 1 - frame * 0.012;
        const double turn[16] = {c, 0, -s, s / d, 0, 1, 0, 0, s, 0, c, -c / d, 0, 0, 0, 1};
        SrContext *r = sr_context_create_recording_rect(sr_rect(-100, -100, 500, 500));
        sr_context_translate(r, 150 + frame * 2, 150), sr_context_scale(r, size, size), sr_context_translate(r, -150, -150);
        sr_context_save(r);
        sr_context_set_view_shadow(r, {0, 6}, 12, sr_rgba(0, 0, 0, 0.5));
        sr_context_begin_layer(r);
        SrPath *card = sr_path_create();
        sr_path_add_rounded_rect(card, sr_rect(20, 20, 260, 260), 30, 30);
        sr_context_clip_path(r, card, false);
        for (int i = 0; i < 40; i++) sr_context_set_fill_color(r, sr_rgba(frame < 11 ? i % 3 / 2.0 : 0.5, i % 4 / 3.0, i % 5 / 4.0, 1)), sr_context_fill_rect(r, sr_rect(i * 37 % 300, i * 61 % 300, 80, 60));
        sr_context_end_layer(r);
        sr_context_restore(r);
        SrPicture *p = sr_context_finish_recording(r);
        SrLayer *layer = sr_layer_create(SR_LAYER_PLAIN), *box = sr_layer_create(SR_LAYER_PLAIN);
        const double bounds[4] = {0, 0, 300, 300}, inside[4] = {-100, -100, 500, 500}, middle[2] = {150, 150};
        sr_layer_set(box, SR_BOUNDS, bounds, 4), sr_layer_set(layer, SR_BOUNDS, inside, 4);
        sr_layer_set(layer, SR_POSITION, middle, 2), sr_layer_set(layer, SR_TRANSFORM, turn, 16);
        sr_layer_set_picture(layer, p), sr_layer_insert(box, layer, -1);
        std::vector<uint8_t> pixels[2];
        for (int way = 0; way < 2; way++) {
            pixels[way].resize(w * h * 4);
            SrContext *f = way ? sr_context_create_frame_on(pixels[1].data(), w, h, w * 4, 3) : sr_context_create_bitmap_on(pixels[0].data(), w, h, w * 4, SR_PIXELS_RGBA, 3);
            sr_context_set_fill_color(f, sr_rgba(1, 1, 0.9, 1));
            sr_context_fill_rect(f, sr_rect(0, 0, w, h));
            sr_layer_render(box, f, 0);
            sr_context_flush(f);
            sr_release(f);
        }
        long sum = 0, many = 0;
        for (size_t i = 0; i < pixels[0].size(); i++) { const int e = std::abs(pixels[0][i] - pixels[1][i]); sum += e, many += e > 40; }
        if (std::getenv("SHOW")) std::printf("card in frame %d: %.3f of 255 on average, %ld far off\n", frame, (double)sum / pixels[0].size(), many);
        worst = std::max(worst, sum);
        CHECK(sum < (long)pixels[0].size() && many < 12000);
        for (void *o : {(void *)r, (void *)p, (void *)card, (void *)layer, (void *)box}) sr_release(o);
    }
}

// The large soft shadow of a solid card, turned and straight, next to the one that is worked out from all that the card draws.
static void coarse_shadows() {
    const int w = 1000, h = 1000;
    for (double degrees : {0.0, -23.0, 71.0}) for (double radius : {6.0, 20.0}) {
        const double a = degrees * M_PI / 180, c = 0.9 * std::cos(a), s = 0.9 * std::sin(a), turn[16] = {c, s, 0, 0, -s, c, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1};
        std::vector<uint8_t> pixels[2];
        for (int way = 0; way < 2; way++) {
            SrLayer *card = sr_layer_create(SR_LAYER_PLAIN), *box = sr_layer_create(SR_LAYER_PLAIN);
            const double page[4] = {0, 0, 333, 333}, bounds[4] = {0, 0, 180, 240}, middle[2] = {166, 160}, solid[4] = {1, 1, 1, way ? 1 : 0.999}, round = 24, shown = 0.5, offset[2] = {4, 9};
            sr_layer_set(box, SR_BOUNDS, page, 4), sr_layer_set(card, SR_BOUNDS, bounds, 4), sr_layer_set(card, SR_POSITION, middle, 2), sr_layer_set(card, SR_TRANSFORM, turn, 16);
            sr_layer_set(card, SR_BACKGROUND_COLOR, solid, 4), sr_layer_set(card, SR_CORNER_RADIUS, &round, 1);
            sr_layer_set(card, SR_SHADOW_OPACITY, &shown, 1), sr_layer_set(card, SR_SHADOW_RADIUS, &radius, 1), sr_layer_set(card, SR_SHADOW_OFFSET, offset, 2);
            sr_layer_insert(box, card, -1);
            pixels[way].resize(w * h * 4);
            SrContext *f = sr_context_create_frame_on(pixels[way].data(), w, h, w * 4, 3);
            sr_context_set_fill_color(f, sr_rgba(0.9, 0.9, 0.8, 1));
            sr_context_fill_rect(f, sr_rect(0, 0, w, h));
            sr_layer_render(box, f, 0);
            sr_context_flush(f);
            for (void *o : {(void *)f, (void *)card, (void *)box}) sr_release(o);
        }
        int worst = 0;
        long sum = 0;
        for (size_t i = 0; i < pixels[0].size(); i++) { const int e = std::abs(pixels[0][i] - pixels[1][i]); worst = std::max(worst, e), sum += e; }
        if (std::getenv("SHOW")) std::printf("shadow of %g, turned %g: at most %d, %.3f on average\n", radius, degrees, worst, (double)sum / pixels[0].size());
        CHECK(worst <= 4 && sum < (long)pixels[0].size() / 2);
    }
}

// One pixel of 23, 52, 200. A gamma of 1 / 2.2 with the primaries of sRGB means sRGB, as on iOS. Another gamma counts.
static void old_png_gamma() {
    static const uint8_t usual[] = {137, 80, 78, 71, 13, 10, 26, 10, 0, 0, 0, 13, 73, 72, 68, 82, 0, 0, 0, 1, 0, 0, 0, 1, 8, 2, 0, 0, 0, 144, 119, 83, 222, 0, 0, 0, 4, 103, 65, 77, 65, 0, 0, 177, 143, 11, 252, 97, 5, 0, 0, 0, 32, 99, 72, 82, 77, 0, 0, 122, 38, 0, 0, 128, 132, 0, 0, 250, 0, 0, 0, 128, 232, 0, 0, 117, 48, 0, 0, 234, 96, 0, 0, 58, 152, 0, 0, 23, 112, 156, 186, 81, 60, 0, 0, 0, 12, 73, 68, 65, 84, 120, 156, 99, 16, 55, 57, 1, 0, 1, 121, 1, 20, 180, 21, 55, 82, 0, 0, 0, 0, 73, 69, 78, 68, 174, 66, 96, 130};
    static const uint8_t linear[] = {137, 80, 78, 71, 13, 10, 26, 10, 0, 0, 0, 13, 73, 72, 68, 82, 0, 0, 0, 1, 0, 0, 0, 1, 8, 2, 0, 0, 0, 144, 119, 83, 222, 0, 0, 0, 4, 103, 65, 77, 65, 0, 1, 134, 160, 49, 232, 150, 95, 0, 0, 0, 12, 73, 68, 65, 84, 120, 156, 99, 16, 55, 57, 1, 0, 1, 121, 1, 20, 180, 21, 55, 82, 0, 0, 0, 0, 73, 69, 78, 68, 174, 66, 96, 130};
    uint8_t p[4] = {};
    SrImage *i = sr_image_create_encoded(usual, sizeof usual, 1);
    CHECK(sr_image_read_rgba(i, p, 4, false) && p[0] == 23 && p[1] == 52 && p[2] == 200);
    sr_release(i);
    i = sr_image_create_encoded(linear, sizeof linear, 1);
    CHECK(sr_image_read_rgba(i, p, 4, false) && p[0] > 80 && p[1] > 110);
    sr_release(i);
}

// Contexts with pixels of their own in the app's format: an image keeps what it shows, whatever is drawn or written afterwards.
static void own_pixels() {
    for (auto format : {SR_PIXELS_BGRA, SR_PIXELS_BGRX, SR_PIXELS_RGBA, (SrPixelFormat)(SR_PIXELS_BGRA | SR_PIXELS_DISPLAY_P3)}) {
        SrContext *c = sr_context_create_bitmap_on(nullptr, 40, 30, 192, format, 1);
        auto fill = [&](double r, double b) { sr_context_set_fill_color(c, sr_rgba(r, 0, b, 1)); sr_context_fill_rect(c, sr_rect(0, 0, 40, 30)); };
        auto shows = [](SrImage *i, int r, int b) {
            std::vector<uint8_t> px(40 * 30 * 4);
            return sr_image_read_rgba(i, px.data(), 160, true) && std::abs(px[4000] - r) < 3 && std::abs(px[4002] - b) < 3 && px[4003] == 255;
        };
        fill(1, 0);
        SrImage *first = sr_context_copy_image(c);
        fill(0, 1);
        SrImage *second = sr_context_copy_image(c);
        CHECK(shows(first, 255, 0) && shows(second, 0, 255));
        auto *px = (uint8_t *)sr_context_pixels(c);
        CHECK(px && (px[192 * 20 + 8] > 230) == (format != SR_PIXELS_RGBA));
        for (int y = 0; y < 30; y++) for (int x = 0; x < 40; x++) for (int k = 0; k < 3; k++) px[y * 192 + x * 4 + k] = 0;  // the app's own writing
        SrImage *third = sr_context_copy_image(c);
        fill(1, 0);
        CHECK(px == sr_context_pixels(c) && px[192 * 20 + 8 + (format == SR_PIXELS_RGBA ? 0 : 2)] > 220);  // the pixels stay in place
        SrImage *fourth = sr_context_copy_image(c);
        sr_release(c);
        CHECK(shows(first, 255, 0) && shows(second, 0, 255) && shows(third, 0, 0) && shows(fourth, 255, 0));
        for (auto *i : {first, second, third, fourth}) sr_release(i);
    }
}

int main() {
    sr_fonts_prepare();  // the first tests with text wait for it
    old_png_gamma();
    ios_font_names();
    mono_signs();
    display_p3();
    paths();
    corners();
    texts();
    contexts();
    groups();
    other_scripts();
    own_fonts();
    hyphenation();
    glyph_runs();
    menu_shadow();
    image_files();
    more_image_files();
    heic_files();
    rounded_rect_order();
    two_lines_of_a_run();
    line_patterns();
    wheels();
    raised_text();
    paragraph_formats();
    apple_details();
    materials();
    orientation();
    layers();
    glass_layers();
    glass_over_small_changes();
    glass_drawn_twice_at_once();
    plain_material_in_group();
    glass_text();
    glass_shade();
    glass_rim();
    glass_light();
    animations();
    clocks();
    repeated_images();
    shaders();
    turned_effects();
    kept_effects();
    images_for_later();
    own_pixels();
    huge_materials();
    recorded_materials();
    turned_gradient();
    soft_effects();
    far_effects();
    strips();
    mostly_clear_blurs();
    wide_clips();
    erasing();
    backdrop_places();
    moving_photos();
    sliding_wallpaper();
    rounded_font();
    still_gradients();
    copies_of_layers();
    caps_without_middle();
    tall_frames();
    masked_parts();
    mesh();
    blended_blurs();
    filled_with_gradient();
    shadows_together();
    plus_darker();
    smaller_pictures();
    faint_groups();
    faint_parts_anywhere();
    direct_shadows();
    kept_layers();
    turned_photos();
    pinned_layers();
    steady_shadows();
    blur_masks();
    even_backdrop_blur();
    recolored_backdrop();
    faded_blur();
    shadow_around_solid();
    soft_edges();
    faint_text();
    outlined_text();
    long_texts();
    far_corners();
    anchors_in_front();
    own_memory();
    covered();
    pictures_by_rows();
    backdrop_in_a_fade();
    backdrop_in_a_mask();
    drawn_later();
    only_what_changed();
    shadows_that_stay();
    cards_that_shrink();
    reading_together();
    reading_in_round_clips();
    holes_by_rule();
    glass_outline();
    turned_glass_layers();
    masked_glass();
    masked_glass_layers();
    blurs_in_layers();
    same_file();
    glass_on_glass();
    scattered_glass();
    glass_past_the_screen();
    carried_on();
    long_shapes();
    gradient_rows();
    sliding_glass();
    shared_backgrounds();
    simple_masks();
    blended_rows();
    blending_layers();
    empty_masked_layers();
    tilted_layers();
    tilted_cards();
    pixels_and_triangles();
    written_pixels();
    large_pictures_in_bitmaps();
    tilted_cards_go_on();
    coarse_shadows();
    sr_release(nullptr);
    std::printf("%d checks, %d failed\n", checks, failures);
    return failures ? 1 : 0;
}
