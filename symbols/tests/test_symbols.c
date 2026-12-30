// Checks lookup rules and that every name has a sane outline. No renderer needed.
#include "simsymbols.h"

#include <math.h>
#include <pthread.h>
#include <stdio.h>
#include <string.h>

static int failures;
#define CHECK(condition) do { if (!(condition)) { printf("line %d: %s\n", __LINE__, #condition); failures++; } } while (0)

typedef struct { double l, t, r, b; int elements, open; } Box;
static void grow(void *user, int32_t element, const SimSymbolPoint *p) {
    static const int counts[] = {1, 1, 2, 3, 0};
    Box *box = user;
    box->elements++;
    if (element == 0) { CHECK(!box->open); box->open = 1; }
    if (element == 4) box->open = 0;
    for (int i = 0; i < counts[element]; i++) {
        box->l = fmin(box->l, p[i].x); box->r = fmax(box->r, p[i].x);
        box->t = fmin(box->t, p[i].y); box->b = fmax(box->b, p[i].y);
    }
}
static Box outline(const SimSymbol *s, int layer) {
    Box box = {1e9, 1e9, -1e9, -1e9, 0, 0};
    sim_symbol_visit(s, layer, grow, &box);
    CHECK(!box.open);
    return box;
}
static int count_off(const SimSymbol *s) {
    Box box = {1e9, 1e9, -1e9, -1e9, 0, 0};
    sim_symbol_visit_off(s, -1, grow, &box);
    return box.elements;
}
static SimSymbolMatch look(const char *name, SimSymbol *s) { return sim_symbol_lookup(name, 17, 4, SIM_SYMBOL_MEDIUM, s); }

static void *draws(void *result) {
    SimSymbol s;
    sim_symbol_lookup("arrow.right", 17, 4, SIM_SYMBOL_MEDIUM, &s);
    *(double *)result = sim_symbol_line_length(&s, false, 0);
    return NULL;
}

int main(int argc, char **argv) {
    SimSymbol s, t;
    int count = 0;
    const char *previous = "";
    for (const char *name; (name = sim_symbol_name_at(count)); count++) {
        CHECK(strcmp(previous, name) < 0);
        previous = name;
        for (int weight = 1; weight <= 9; weight++) {
            CHECK(sim_symbol_lookup(name, 17, weight, SIM_SYMBOL_MEDIUM, &s) != SIM_SYMBOL_MISSING);
            Box box = outline(&s, -1);
            // Control points may lie slightly outside the curve.
            if (box.l < -1 || box.t < -1 || box.r > s.width + 1 || box.b > s.height + 1 || box.r - box.l < 0.3) {
                printf("%s weight %d: outline outside its image\n", name, weight);
                failures++;
            }
            Box pieces = {0};
            pieces.l = pieces.t = 1e9; pieces.r = pieces.b = -1e9;
            int n = sim_symbol_piece_count(&s, false);
            CHECK(n >= 1 && n <= SIM_SYMBOL_MOST_PIECES);
            for (int i = 0; i < n; i++) {
                int before = pieces.elements;
                sim_symbol_visit_piece(&s, false, i, grow, &pieces);
                CHECK(pieces.elements > before);
            }
            CHECK(pieces.elements == box.elements);  // together the whole icon
        }
    }
    CHECK(count > 1000);

    CHECK(look("star.fill", &s) == SIM_SYMBOL_MATCH && s.layer_count == 1);
    CHECK(look("star.circle.fill", &s) == SIM_SYMBOL_MATCH && s.layer_count == 2);
    CHECK(outline(&s, 0).elements + outline(&s, 1).elements == outline(&s, -1).elements);
    // A badge is the front layer.
    static const char *const badged[] = {"bell.badge", "person.crop.circle.badge.plus", "folder.fill.badge.gearshape", "text.badge.star", "calendar.badge.clock"};
    for (size_t i = 0; i < sizeof badged / sizeof *badged; i++) {
        CHECK(look(badged[i], &s) == SIM_SYMBOL_MATCH && s.layer_count == 2);
        CHECK(outline(&s, 0).elements > 0 && outline(&s, 0).elements + outline(&s, 1).elements == outline(&s, -1).elements);
        Box front = outline(&s, 0), back = outline(&s, 1);
        CHECK(front.r - front.l < back.r - back.l);
        // In the corner where iOS has it: only this one is on the left.
        CHECK(i == 1 ? front.l < back.l : front.r > back.r);
    }
    CHECK(look("box.truck", &s) == SIM_SYMBOL_MATCH && look("truck.box", &t) == SIM_SYMBOL_MATCH && fabs(s.width - t.width) < 1e-9);
    CHECK(look("plus.circle", &s) == SIM_SYMBOL_MATCH && look("circle", &t) == SIM_SYMBOL_MATCH);
    CHECK(fabs(s.width - t.width) < 0.05);
    CHECK(look("a.circle", &s) == SIM_SYMBOL_MATCH && look("50.square.fill", &s) == SIM_SYMBOL_MATCH);
    CHECK(look("slash.circle", &s) == SIM_SYMBOL_MATCH && look("slash", &s) == SIM_SYMBOL_MISSING);
    CHECK(look("carrot.circle", &s) == SIM_SYMBOL_MISSING);  // iOS has carrot, but not in a circle
    CHECK(look("51.circle", &s) == SIM_SYMBOL_MISSING);
    CHECK(look("a", &s) == SIM_SYMBOL_MISSING && look("=a", &s) == SIM_SYMBOL_MISSING);
    CHECK(look("wifi.fill", &s) == SIM_SYMBOL_STAND_IN);
    CHECK(look("character.ar", &s) == SIM_SYMBOL_MATCH && look("bonjour", &s) == SIM_SYMBOL_STAND_IN);
    CHECK(look("star.sla", &s) == SIM_SYMBOL_MISSING);  // a prefix is not a match
    CHECK(look("carrot.slash", &s) == SIM_SYMBOL_MISSING);  // never drop a slash: it reverses the meaning
    CHECK(look("", &s) == SIM_SYMBOL_MISSING && look(NULL, &s) == SIM_SYMBOL_MISSING);
    CHECK(outline(&s, -1).elements > 10);

    sim_symbol_lookup("heart", 17, 4, SIM_SYMBOL_MEDIUM, &s);
    sim_symbol_lookup("heart", 34, 4, SIM_SYMBOL_MEDIUM, &t);
    CHECK(fabs(t.width - 2 * s.width) < 1e-9 && fabs(t.baseline - 2 * s.baseline) < 1e-9);
    sim_symbol_lookup("heart", 17, 4, SIM_SYMBOL_LARGE, &t);
    CHECK(t.width > s.width);

    // Apple's sizes at 17 pt (iOS 27.2), to about a pixel.
    static const struct { const char *name; int weight; SimSymbolScale scale; double width, height, baseline; } apple[] = {
        {"circle", 4, 2, 19.67, 19.67, 3.67}, {"star.circle", 9, 3, 27.33, 27.33, 7.67}, {"plus.square", 4, 2, 19.33, 18, 3},
        {"chevron.right", 4, 2, 12.67, 17.33, 2.67}, {"heart", 7, 1, 17, 15, 1.67}, {"square.and.arrow.up", 4, 2, 19, 22.67, 4},
    };
    for (size_t i = 0; i < sizeof apple / sizeof *apple; i++) {
        sim_symbol_lookup(apple[i].name, 17, apple[i].weight, apple[i].scale, &s);
        if (fabs(s.width - apple[i].width) > 0.5 || fabs(s.height - apple[i].height) > 0.5 || fabs(s.baseline - apple[i].baseline) > 0.5) {
            printf("%s: %.2f x %.2f, baseline %.2f\n", apple[i].name, s.width, s.height, s.baseline);
            failures++;
        }
    }
    CHECK(look("ellipsis", &s) && s.baseline < 0);
    CHECK(look("rocket", &s) == SIM_SYMBOL_MISSING);  // not an iOS name
    // Alignment insets and SwiftUI's size at 100 pt.
    sim_symbol_lookup("person.badge.plus", 100, 4, SIM_SYMBOL_MEDIUM, &s);
    SimSymbolLayout layout = sim_symbol_layout(&s, 100);
    CHECK(fabs(layout.right - 18) < 0.1 && layout.left == 0 && fabs(layout.top + 6.33) < 0.5 && fabs(layout.bottom - 17.67) < 0.5);
    CHECK(fabs(s.width - layout.left - layout.right - 110.33) < 0.1);
    // Test app 05: a large circle at 17 pt has an accessibility frame of 21.67 x 21.67, 2 points inside its image.
    sim_symbol_lookup("circle", 17, 4, SIM_SYMBOL_LARGE, &s);
    layout = sim_symbol_layout(&s, 17);
    CHECK(fabs(layout.ink_width - 21.67) < 0.5 && fabs(layout.ink_x - 2) < 0.3 && fabs(layout.ink_y - 2) < 0.3);
    // A symbol file: a square of 64 x 64 points on the baseline, with margins of 8.
    const char *path = argc > 1 ? argv[1] : "/tmp/test-symbol";
    FILE *f = fopen(path, "wb");
    CHECK(f && path[0] == '/');
    fwrite("SYM1", 1, 4, f);
    for (int i = 0; i < 27; i++) fwrite((uint32_t[]){4 + 27 * 8, 80 * 64}, 4, 2, f);
    int16_t left = 8 * 64, right = 72 * 64, top = -64 * 64;
    fwrite((int16_t[]){left, top, right, 0, 5, 8, 0, left, 0, right, 0, right, top, left, top}, 2, 15, f);
    fwrite((uint8_t[]){0, 1, 1, 1, 4}, 1, 5, f);
    fclose(f);
    CHECK(sim_symbol_lookup(path, 50, 4, SIM_SYMBOL_MEDIUM, &s) == SIM_SYMBOL_MATCH && s.nonzero);
    Box box = outline(&s, -1);
    CHECK(fabs(s.width - 40) < 0.01 && fabs(box.l - 4) < 0.01 && fabs(box.r - 36) < 0.01);
    CHECK(fabs(box.b - box.t - 32) < 0.01 && fabs(s.height - s.baseline - box.b) < 0.01);  // stands on the baseline
    layout = sim_symbol_layout(&s, 50);
    CHECK(layout.left == 0 && fabs(layout.ink_x - 4) < 0.01 && fabs(layout.ink_width - 32) < 0.01);
    CHECK(look("/nowhere/at/all", &s) == SIM_SYMBOL_MISSING && !s.nonzero);
    // The sign on a badge: there for a plus, inside the badge, and not for a dot or without a badge.
    const char *signs[] = {"person.badge.plus", "folder.fill.badge.minus", "bell.badge", "person", "plus.circle.fill", "person.badge.key"};
    for (int i = 0; i < 6; i++) {
        sim_symbol_lookup(signs[i], 100, 4, SIM_SYMBOL_MEDIUM, &s);
        Box sign = outline(&s, SIM_SYMBOL_BADGE_SIGN), badge = outline(&s, 0);
        CHECK((sign.elements > 0) == (i < 2));
        if (i < 2) CHECK(sign.l > badge.l && sign.r < badge.r && sign.t > badge.t && sign.b < badge.b);
    }
    // A slash and the icon behind it are two layers, which together are the whole icon.
    look("wifi.slash", &s);
    CHECK(s.layer_count == 2 && outline(&s, 0).elements > 0 && outline(&s, 1).elements > 0);
    CHECK(outline(&s, 0).elements + outline(&s, 1).elements == outline(&s, -1).elements);
    // The mark on a solid icon lies on a shape without a hole, which takes the third colour.
    look("exclamationmark.triangle.fill", &s);
    CHECK(s.layer_count == 2 && sim_symbol_layer_level(&s, 0) == 0 && sim_symbol_layer_level(&s, 1) == 2);
    CHECK(outline(&s, 0).elements + outline(&s, 1).elements == outline(&s, -1).elements);
    CHECK(outline(&s, 0).b - outline(&s, 0).t < outline(&s, 1).b - outline(&s, 1).t);
    look("star.circle.fill", &s);
    CHECK(sim_symbol_layer_level(&s, 1) == 2);
    look("person.3.sequence", &s);  // three layers keep their own colours
    CHECK(s.layer_count == 3 && sim_symbol_layer_level(&s, 1) == 1 && sim_symbol_layer_level(&s, 2) == 2);
    // The screen of a phone shows only in more than one colour, and has the third.
    look("iphone", &s);
    CHECK(s.layer_count == 2 && sim_symbol_layer_level(&s, 1) == 2);
    CHECK(outline(&s, 1).elements > 0 && outline(&s, 0).elements == outline(&s, -1).elements);
    look("cloud.sun.rain", &s);
    CHECK(s.layer_count == 3 && outline(&s, 0).b < outline(&s, 2).b && outline(&s, 1).t < outline(&s, 0).t);
    look("star.circle", &s);
    CHECK(sim_symbol_layer_level(&s, 1) == 1);
    // A variable value turns parts on one by one. The body of the speaker stays, all of the Wi-Fi sign goes.
    const struct { const char *name; int steps; double value; int on; } values[] = {
        {"speaker.wave.3", 3, 0, 0}, {"speaker.wave.3", 3, 0.34, 2}, {"speaker.wave.3", 3, 1, 3}, {"speaker.wave.3", 3, 1.0 / 3, 1},
        {"wifi", 3, 0, 0}, {"wifi", 3, 0.01, 1}, {"wifi", 3, 7, 3}, {"wifi", 3, NAN, 0}, {"gear", 0, 0, 0},
    };
    for (size_t i = 0; i < sizeof values / sizeof *values; i++) {
        look(values[i].name, &s);
        CHECK(s.variable_steps == values[i].steps);
        int all = outline(&s, -1).elements;
        CHECK(count_off(&s) == 0);
        sim_symbol_set_value(&s, values[i].value);
        int on = outline(&s, -1).elements, off = count_off(&s);
        CHECK(on + off == all && (off == 0) == (values[i].on == values[i].steps));
        CHECK((on == 0) == (i == 4 || i == 7));
    }
    for (int w = 1; w <= 9; w++) {  // the disc comes close to the ring at light weights, but stays a layer
        sim_symbol_lookup("record.circle", 100, w, SIM_SYMBOL_MEDIUM, &s);
        CHECK(s.layer_count == 2 && outline(&s, 0).r < outline(&s, 1).r);
    }
    // Since iOS 26 a value fills some icons evenly. What is on and what is off together are the icon.
    look("heart", &s);
    CHECK(s.variable_steps == 0);
    double height = s.height, baseline = s.baseline;
    sim_symbols_set_ios_version(18);
    look("heart", &s);
    CHECK(s.variable_steps == 0 && fabs(height - s.height - 17 / 30.0) < 1e-6 && fabs(baseline - s.baseline - 17 / 60.0) < 1e-6);
    sim_symbol_lookup("heart", 100, 5, SIM_SYMBOL_MEDIUM, &s);
    double bold = s.height;
    look("battery.25", &s);
    CHECK(sim_symbol_layer_level(&s, 0) == 1 && sim_symbol_layer_level(&s, 1) == 0);  // there the level is in front
    sim_symbols_set_ios_version(27);
    sim_symbol_lookup("heart", 100, 5, SIM_SYMBOL_MEDIUM, &s);
    CHECK(s.height == bold);
    look("battery.25", &s);
    CHECK(sim_symbol_layer_level(&s, 0) == 0 && sim_symbol_layer_level(&s, 1) == 1);
    const char *even[] = {"circle", "heart", "bolt.heart", "accessibility", "circle.circle", "circle.inset.filled", "record.circle", "plus.circle",
                          "thermometer", "thermometer.low", "thermometer.high", "thermometer.sun", "thermometer.sun.fill", "thermometer.snowflake"};
    for (int i = 0; i < 14; i++)
        for (int w = 1; w <= 9; w++) {
            sim_symbol_lookup(even[i], 100, w, SIM_SYMBOL_MEDIUM, &s);
            CHECK(s.variable_steps == 100);
            Box whole = outline(&s, -1);
            sim_symbol_set_value(&s, 1);
            CHECK(outline(&s, -1).elements > 0 && count_off(&s) == 0);
            sim_symbol_set_value(&s, 0);  // on iOS a thermometer's bulb is off too
            CHECK(count_off(&s) > 0);
            sim_symbol_set_value(&s, 0.25);
            Box quarter = outline(&s, i < 2 ? -1 : s.layer_count - 1);
            CHECK(quarter.elements > 0 && count_off(&s) > 0 && quarter.l > whole.l - 0.5 && quarter.r < whole.r + 0.5);
            if (i == 0) CHECK(quarter.l > s.width * 0.4 && quarter.b < s.height * 0.62);  // the upper right
        }
    look("plus.circle.fill", &s);
    CHECK(s.variable_steps == 0);
    look("plus.square", &s);
    CHECK(s.variable_steps == 0);

    // Effects: every icon starts and ends at rest, and comes out whole.
    for (int i = 0; i < count; i++) {
        SimSymbolMotion m[SIM_SYMBOL_MOST_PIECES], n[SIM_SYMBOL_MOST_PIECES];
        sim_symbol_lookup(sim_symbol_name_at(i), 100, 4, SIM_SYMBOL_MEDIUM, &s);
        const int pieces = sim_symbol_piece_count(&s, true);
        for (int kind = SIM_EFFECT_BOUNCE; kind <= SIM_EFFECT_WIGGLE; kind++) {
            if (kind == SIM_EFFECT_SCALE) continue;  // it stays scaled
            SimSymbolEffect e = {.kind = kind, .count = 1, .delay = -1};
            sim_symbol_rest(m, pieces);
            CHECK(!sim_symbol_effect_at(&s, true, &e, 60, -1, m));
            for (int k = 0; k < pieces; k++)
                CHECK(fabs(m[k].a - 1) + fabs(m[k].d - 1) + fabs(m[k].b) + fabs(m[k].x) + fabs(m[k].y) < 1e-6 && m[k].opacity == 1 && m[k].drawn == 1);
        }
        SimSymbolEffect on = {.kind = SIM_EFFECT_DRAW_ON, .delay = -1};
        sim_symbol_rest(m, pieces);
        sim_symbol_effect_at(&s, true, &on, 5, -1, m);
        for (int k = 0; k < pieces; k++) CHECK(m[k].drawn <= 0 || m[k].opacity <= 0);
        sim_symbol_rest(m, pieces);
        CHECK(!sim_symbol_effect_at(&s, true, &on, 60, 5, m));
        for (int k = 0; k < pieces; k++) CHECK(m[k].drawn == 1 && m[k].opacity == 1);
        // Slashes and badges that come or go leave the new icon whole.
        char base[128];
        snprintf(base, sizeof base, "%s", sim_symbol_name_at(i));
        char *part = strstr(base, ".slash");
        SimSymbol plain;
        if (!part) continue;
        memmove(part, part + 6, strlen(part + 6) + 1);
        if (sim_symbol_lookup(base, 100, 4, SIM_SYMBOL_MEDIUM, &plain) == SIM_SYMBOL_MISSING) continue;
        const char *off[2] = {sim_symbol_name_at(i), base}, *onto[2] = {base, sim_symbol_name_at(i)};
        CHECK(!sim_symbol_replace_at(&s, &plain, false, off, SIM_REPLACE_DOWN_UP, 1, 60, m, n));
        for (int k = 0; k < sim_symbol_piece_count(&plain, false); k++) CHECK(n[k].opacity == 1 && n[k].drawn == 1);
        for (int k = 0; k < sim_symbol_piece_count(&s, false); k++) CHECK(m[k].opacity == 0);
        CHECK(!sim_symbol_replace_at(&plain, &s, false, onto, SIM_REPLACE_DOWN_UP, 1, 60, m, n));
        for (int k = 0; k < sim_symbol_piece_count(&s, false); k++) CHECK(n[k].opacity == 1 && n[k].drawn == 1);
    }

    {   // A bent arrow is drawn along its shaft, which is longer than the arrow is wide.
        SimSymbol turn, straight;
        sim_symbol_lookup("arrow.uturn.left", 100, 4, 2, &turn);
        sim_symbol_lookup("arrow.right", 100, 4, 2, &straight);
        CHECK(sim_symbol_line_length(&turn, false, 0) > 1.3 * sim_symbol_line_length(&straight, false, 0));
    }
    {   // A bounce leaves off what a variable value left off. Variable color doesn't.
        SimSymbol s;
        SimSymbolMotion m[SIM_SYMBOL_MOST_PIECES];
        for (int k = 0; k < 2; k++) {
            SimSymbolEffect e = {.kind = k ? SIM_EFFECT_VARIABLE_COLOR : SIM_EFFECT_BOUNCE, .count = 1, .delay = -1};
            sim_symbol_lookup("wifi", 100, 4, 2, &s);
            sim_symbol_set_value(&s, 0.4);
            sim_symbol_rest(m, SIM_SYMBOL_MOST_PIECES);
            sim_symbol_effect_at(&s, false, &e, 0.1, -1, m);
            int on = 0, off = 0;
            for (int i = 0; i < sim_symbol_piece_count(&s, false); i++) {
                Box a = {0}, b = {0};
                sim_symbol_visit_moving(&s, false, i, &m[i], grow, &a);
                sim_symbol_visit_moving_off(&s, false, i, &m[i], grow, &b);
                on += a.elements > 0; off += b.elements > 0;
            }
            CHECK(k ? on == 3 && off == 0 : on == 2 && off == 1);
        }
    }
    // The library takes nothing from the stacks of an app's threads, so small ones start.
    pthread_attr_t small;
    pthread_t thread;
    double length = -1;
    pthread_attr_init(&small);
    pthread_attr_setstacksize(&small, 1 << 17);
    bool starts = pthread_create(&thread, &small, draws, &length) == 0;
    CHECK(starts);
    if (starts) pthread_join(thread, NULL);
    CHECK(length > 0);
    printf("%d names, %d failures\n", count, failures);
    return failures != 0;
}
