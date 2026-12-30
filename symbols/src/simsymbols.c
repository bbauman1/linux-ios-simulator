#include "simsymbols.h"

#define _GNU_SOURCE
#include <math.h>
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

// data/symbols.bin, written by scripts/generate.py. Little-endian, 4-byte aligned up to the outlines.
__asm__(".section .rodata\n.balign 8\n.hidden sim_symbols_data\n.globl sim_symbols_data\n"
        "sim_symbols_data:\n.incbin \"" SIM_SYMBOLS_BIN "\"\n.previous\n");
extern const char sim_symbols_data[] __attribute__((visibility("hidden")));

typedef struct { char magic[4]; uint32_t name_count, glyph_count, name_bytes; } Header;
typedef struct {
    uint32_t name;
    uint16_t glyph, inner;            // inner: the drawing used inside a circle or square
    uint16_t flags;                   // 1: stand-in; then for each enclosure, 2 bits: iOS has it, and has its .fill.
                                      // Bit 15: the layer behind takes the third colour.
                                      // Bit 14: before iOS 26 the two layers have each other's colours
    // Hundredths of a point at 100 pt, regular, medium. Width is 0 if not measured.
    uint16_t width, height;
    int16_t baseline, inset_left, inset_right;
} Entry;
typedef struct { uint32_t outline[9]; } Glyph;  // ultralight to black; byte offsets
typedef struct { int16_t left, top, right, bottom; uint16_t verb_count, value_count, part_count; } Outline;
// followed by int16 values[value_count], uint8 verbs[verb_count], and the parts, which cover the verbs in order.
// Without parts, as in an app's own symbol (contracts/compiled-assets.md), it is all one layer.
typedef struct {
    uint8_t count[2];                 // verbs, little-endian
    uint8_t layer;                    // 0 is in front
    uint8_t step;                     // which step of a variable value turns it on, from 1; 0 for what is always on
} Part;
#define ALL_ON 255
// Other values of `step`: parts that a variable value fills evenly.
#define FILL_FROM_TOP 250             // a ring, clockwise from the top
#define FILL_FROM_SIDE 251            // a heart's outline, clockwise from the right side
#define FILL_UP 252                   // the column of a thermometer, from the bulb
#define PART_SCREEN 0x40              // only drawn when the layers have colours of their own
#define PART_LAYER 0x3f
#define PART_SIGN 0x80                // in `layer`: the holes are a sign, such as the plus of a badge

enum { ENCLOSE_NONE = 0, ENCLOSE_CIRCLE, ENCLOSE_SQUARE, ENCLOSE_RECTANGLE, ENCLOSE_PORTRAIT, ENCLOSE_APP, ENCLOSE_FILLED = 8, FROM_FILE = 16 };
static const char *const kEnclosureNames[6] = {"", "circle", "square", "rectangle", "rectangle.portrait", "app"};
typedef struct { double half_width, half_height, radius; } Enclosure;
static const Enclosure kEnclosures[6] = {{0, 0, 0}, {104, 104, 104}, {96, 96, 46}, {128, 94, 42}, {94, 109, 40}, {96, 96, 54}};

#define UNIT (1.0 / 64)      // stored coordinates to the 256-unit box
// San Francisco's, in ems. Icons are centred on the capitals; alignment rectangles are the height of a line.
#define CAP_HEIGHT 0.7045
#define ASCENT 0.952148
#define DESCENT 0.241211
static const double kStroke[9] = {5, 8, 12, 16, 18.5, 21.5, 25, 29, 33};  // ultralight to black

// Sizes, in ems, fitted to the image sizes in data/measurements.json (UIKit, iOS 27.2).
// An image side is measured * kScale + kWeight: heavier strokes add the same amount whatever the scale.
#define CIRCLE_SIZE 0.996    // diameter of "circle" at medium scale: its image less the margins
#define MARGIN 0.087         // empty edge around the ink
static const double kScale[4] = {1, 0.788, 1, 1.299};
static const double kWeight[10] = {0, -0.0551, -0.0428, -0.0232, 0, 0.0091, 0.0197, 0.0324, 0.052, 0.0672};

static int32_t ios_version;
void sim_symbols_set_ios_version(int32_t major) { ios_version = major; }
static bool fills_evenly(void) { return ios_version >= 26; }

static const Header *header(void) { return (const Header *)sim_symbols_data; }
static const Entry *entries(void) { return (const Entry *)(header() + 1); }
static const Glyph *glyphs(void) { return (const Glyph *)(entries() + header()->name_count); }
static const char *names(void) { return (const char *)(glyphs() + header()->glyph_count); }
static const Outline *outline(uint32_t glyph, int weight) {
    return (const Outline *)(names() + header()->name_bytes + glyphs()[glyph].outline[weight]);
}

static const int kCounts[5] = {2, 2, 4, 6, 0};  // values of each verb
static const uint8_t *verbs_of(const Outline *o) { return (const uint8_t *)((const int16_t *)(o + 1) + o->value_count); }
static const Part *parts_of(const Outline *o) { return (const Part *)(verbs_of(o) + o->verb_count); }

static const Entry *find(const char *name, size_t length) {
    size_t low = 0, high = header()->name_count;
    while (low < high) {
        size_t middle = (low + high) / 2;
        const char *candidate = names() + entries()[middle].name;
        int order = strncmp(candidate, name, length);
        if (order == 0 && candidate[length] != 0) order = 1;
        if (order == 0) return &entries()[middle];
        if (order < 0) low = middle + 1; else high = middle;
    }
    return NULL;
}

static bool strip(const char *name, size_t *length, const char *suffix) {
    size_t n = strlen(suffix);
    if (*length <= n || memcmp(name + *length - n, suffix, n) != 0) return false;
    *length -= n;
    return true;
}

// Finds a drawing for name[0..<length]; sets the enclosure and lowers `match` when the picture is only close.
static const Entry *resolve(const char *name, size_t length, int32_t *enclosure, SimSymbolMatch *match) {
    static const char *const languages[] = {".ar", ".he", ".hi", ".ja", ".ko", ".th", ".zh", ".rtl", ".km", ".my",
                                            ".bn", ".gu", ".kn", ".ml", ".mr", ".or", ".pa", ".si", ".ta", ".te", ".mni", ".sat", ".el", ".ru"};
    *enclosure = ENCLOSE_NONE;
    *match = SIM_SYMBOL_MATCH;
    const Entry *entry = name[0] == '=' ? NULL : find(name, length);
    if (entry) return entry;

    size_t rest = length;
    int32_t filled = strip(name, &rest, ".fill") ? ENCLOSE_FILLED : 0;
    size_t before = rest;
    int32_t shape = strip(name, &rest, ".circle") ? ENCLOSE_CIRCLE
                  : strip(name, &rest, ".square") ? ENCLOSE_SQUARE
                  : strip(name, &rest, ".rectangle.portrait") ? ENCLOSE_PORTRAIT
                  : strip(name, &rest, ".rectangle") ? ENCLOSE_RECTANGLE
                  : strip(name, &rest, ".app") ? ENCLOSE_APP : ENCLOSE_NONE;
    if (shape) {
        char hidden[80] = "=";  // a letter, a number, or a name that exists only inside a shape
        if (rest < sizeof hidden - 1) {
            memcpy(hidden + 1, name, rest);
            entry = find(hidden, rest + 1);
        }
        if (!entry) entry = find(name, rest);
        // Leave out combinations that iOS does not have.
        if (entry && entry->flags >> (2 * shape - 1 + (filled ? 1 : 0)) & 1) { *enclosure = shape | filled; return entry; }
    }
    for (size_t i = 0; i < sizeof languages / sizeof *languages; i++) {
        size_t base = length;
        if (strip(name, &base, languages[i])) return resolve(name, base, enclosure, match);
    }
    if (filled && (entry = find(name, before))) {
        *match = SIM_SYMBOL_STAND_IN;
        return entry;
    }
    *match = SIM_SYMBOL_MISSING;
    return find("=fallback", 9);
}

// An app's own symbol: "SYM1", then small, medium and large with nine weights each, then outlines whose
// coordinates are points at 100 pt, from the left margin and the baseline.
typedef struct { char magic[4]; struct { uint32_t outline; int32_t width; } variants[27]; } File;
typedef struct Loaded { struct Loaded *next; File *file; char path[]; } Loaded;  // file is NULL if there is none

static File *read_file(const char *path) {
    FILE *f = fopen(path, "rb");
    if (!f) return NULL;
    long size = fseek(f, 0, SEEK_END) == 0 ? ftell(f) : -1;
    char *bytes = size >= (long)sizeof(File) && size < 1 << 26 ? malloc((size_t)size) : NULL;
    bool good = bytes && fseek(f, 0, SEEK_SET) == 0 && fread(bytes, 1, (size_t)size, f) == (size_t)size && memcmp(bytes, "SYM1", 4) == 0;
    fclose(f);
    for (int i = 0; good && i < 27; i++) {
        size_t at = ((File *)bytes)->variants[i].outline;
        good = at % 4 == 0 && at + sizeof(Outline) <= (size_t)size;
        if (!good) break;
        const Outline *o = (const Outline *)(bytes + at);
        size_t end = at + sizeof *o + 2 * (size_t)o->value_count + o->verb_count, values = 0;
        good = end <= (size_t)size && !o->part_count;
        const uint8_t *verbs = verbs_of(o);
        for (int v = 0; good && v < o->verb_count; v++) { good = verbs[v] < 5; if (good) values += (size_t)kCounts[verbs[v]]; }
        good = good && values <= o->value_count;
    }
    if (!good) { free(bytes); return NULL; }
    return (File *)bytes;
}

static const File *file_at(const char *path) {
    static pthread_mutex_t lock = PTHREAD_MUTEX_INITIALIZER;
    static Loaded *all;
    pthread_mutex_lock(&lock);
    Loaded *l = all;
    while (l && strcmp(l->path, path) != 0) l = l->next;
    if (!l) {
        size_t n = strlen(path) + 1;
        l = malloc(sizeof *l + n);
        if (l) { memcpy(l->path, path, n); l->file = read_file(path); l->next = all; all = l; }
    }
    const File *file = l ? l->file : NULL;
    pthread_mutex_unlock(&lock);
    return file;
}

static SimSymbolMatch from_file(const File *file, double point_size, int w, SimSymbolScale scale, SimSymbol *out) {
    int s = scale >= 1 && scale <= 3 ? scale - 1 : 1;
    const Outline *g = (const Outline *)((const char *)file + file->variants[9 * s + w].outline);
    double k = point_size / 100, margin = MARGIN * kScale[s + 1] * point_size;
    SimSymbol symbol = {.match = SIM_SYMBOL_MATCH, .layer_count = 1, .nonzero = true, .impl.steps_on = ALL_ON};
    symbol.width = file->variants[9 * s + w].width * UNIT * k;
    symbol.height = (g->bottom - g->top) * UNIT * k + 2 * margin;
    symbol.baseline = g->bottom * UNIT * k + margin;
    symbol.impl.glyph = g;
    symbol.impl.glyph_scale = 1;
    symbol.impl.scale = k;
    symbol.impl.y = margin - g->top * UNIT * k;
    symbol.impl.enclosure = FROM_FILE;
    *out = symbol;
    return symbol.match;
}

SimSymbolMatch sim_symbol_lookup(const char *name, double point_size, int32_t weight, SimSymbolScale scale, SimSymbol *out) {
    int w = weight < 1 || weight > 9 ? 3 : weight - 1;
    if (name && name[0] == '/') {
        const File *file = file_at(name);
        if (file) return from_file(file, point_size, w, scale, out);
    }
    SimSymbol symbol = {.impl.steps_on = ALL_ON, .impl.fill = -1};
    const Entry *entry = resolve(name ? name : "", name ? strlen(name) : 0, &symbol.impl.enclosure, &symbol.match);
    symbol.impl.swapped = !(symbol.impl.enclosure & 7) && entry->flags >> 14 & 1 && ios_version && ios_version < 26;
    symbol.impl.third = symbol.impl.enclosure & 7 ? (symbol.impl.enclosure & ENCLOSE_FILLED) != 0 : entry->flags >> 15;
    if ((entry->flags & 1) && symbol.match == SIM_SYMBOL_MATCH) symbol.match = SIM_SYMBOL_STAND_IN;

    double left, top, right, bottom;  // of the ink, in box units
    double stroke = kStroke[w];
    int32_t shape = symbol.impl.enclosure & 7;
    const Outline *glyph;
    if (shape) {
        symbol.layer_count = 2;
        if (shape == ENCLOSE_CIRCLE && !(symbol.impl.enclosure & ENCLOSE_FILLED) && fills_evenly()) symbol.variable_steps = 100;
        glyph = outline(entry->inner, w);  // drawn thicker, to make up for the shrinking
        double gl = glyph->left * UNIT, gt = glyph->top * UNIT, gr = glyph->right * UNIT, gb = glyph->bottom * UNIT;
        double width = gr - gl, height = gb - gt, longest = width > height ? width : height;
        double fit = 0.6;
        if (longest * fit > 122) fit = 122 / longest;
        symbol.impl.glyph_scale = fit;
        symbol.impl.glyph_x = 128 - fit * (gl + gr) / 2;
        symbol.impl.glyph_y = 128 - fit * (gt + gb) / 2;
        const Enclosure e = kEnclosures[shape];
        left = 128 - e.half_width; right = 128 + e.half_width;
        top = 128 - e.half_height; bottom = 128 + e.half_height;
    } else {
        glyph = outline(entry->glyph, w);
        const Part *parts = parts_of(glyph);
        symbol.layer_count = 1;
        for (int i = 0; i < glyph->part_count; i++) {
            int layer = parts[i].layer & PART_LAYER;
            if (layer >= symbol.layer_count) symbol.layer_count = layer + 1;
            if (parts[i].step >= FILL_FROM_TOP) symbol.variable_steps = fills_evenly() ? 100 : 0;
            else if (parts[i].step > symbol.variable_steps) symbol.variable_steps = parts[i].step;
        }
        symbol.impl.glyph_scale = 1;
        left = glyph->left * UNIT; top = glyph->top * UNIT;
        right = glyph->right * UNIT; bottom = glyph->bottom * UNIT;
    }
    symbol.impl.glyph = glyph;
    symbol.impl.stroke = stroke;

    double factor = kScale[scale >= 1 && scale <= 3 ? scale : 0], extra = kWeight[weight < 0 || weight > 9 ? 0 : weight];
    double margin = MARGIN * factor, k = CIRCLE_SIZE * factor / 208;  // in ems from here on
    // Every icon in a circle has the size of "circle", and so on.
    const Entry *sized = shape ? find(kEnclosureNames[shape], strlen(kEnclosureNames[shape])) : entry;
    double ink_width = right - left, ink_height = bottom - top, width, height, off_center;
    if (sized->width) {
        width = sized->width / 1e4 * factor + extra;
        height = sized->height / 1e4 * factor + extra;
        off_center = (sized->baseline - sized->height / 2.0) / 1e4 + CAP_HEIGHT / 2;
        double fit_x = (width - 2 * margin) / ink_width, fit_y = (height - 2 * margin) / ink_height;
        double fit = fit_x < fit_y ? fit_x : fit_y;
        // Where our picture has other proportions than Apple's, let it use the margins before it gets too small.
        double loose_x = width / ink_width, loose_y = height / ink_height;
        double loose = loose_x < loose_y ? loose_x : loose_y;
        if (fit < 0.8 * k) fit = loose < 0.8 * k ? loose : 0.8 * k;
        k = fit;
    } else {
        k += extra / 208;
        width = ink_width * k + 2 * margin;
        height = ink_height * k + 2 * margin;
        off_center = ((bottom + top) / 2 - 128) * k / factor;
    }
    symbol.width = width * point_size;
    symbol.height = height * point_size;
    symbol.baseline = (height / 2 - CAP_HEIGHT / 2 + off_center * factor) * point_size;
    if (ios_version && ios_version < 26 && w == 3 && factor == 1) {
        symbol.height -= point_size / 30;
        symbol.baseline -= point_size / 60;
    }
    k *= point_size;
    symbol.impl.scale = k;
    symbol.impl.enclosure |= (int32_t)(sized - entries()) << 8;
    symbol.impl.x = symbol.width / 2 - k * (left + right) / 2;
    symbol.impl.y = symbol.height / 2 - k * (top + bottom) / 2;
    *out = symbol;
    return symbol.match;
}

SimSymbolLayout sim_symbol_layout(const SimSymbol *symbol, double point_size) {
    const Entry *sized = &entries()[symbol->impl.enclosure >> 8];
    SimSymbolLayout layout = {0};
    if (sized->width && !(symbol->impl.enclosure & FROM_FILE)) {
        layout.left = symbol->width * sized->inset_left / sized->width;
        layout.right = symbol->width * sized->inset_right / sized->width;
    }
    layout.top = symbol->height - symbol->baseline - ASCENT * point_size;
    layout.bottom = symbol->baseline - DESCENT * point_size;

    double k = symbol->impl.scale;
    const Enclosure e = kEnclosures[symbol->impl.enclosure & 7];
    const Outline *g = symbol->impl.glyph;
    double left = e.radius ? 128 - e.half_width : g->left * UNIT, right = e.radius ? 128 + e.half_width : g->right * UNIT;
    double top = e.radius ? 128 - e.half_height : g->top * UNIT, bottom = e.radius ? 128 + e.half_height : g->bottom * UNIT;
    layout.ink_x = symbol->impl.x + k * left;
    layout.ink_y = symbol->impl.y + k * top;
    layout.ink_width = k * (right - left);
    layout.ink_height = k * (bottom - top);
    return layout;
}

typedef struct { const SimSymbol *symbol; SimSymbolVisitor visit; void *user; } Pen;

static void emit(Pen pen, int32_t element, const double *xy) {
    static const int counts[5] = {1, 1, 2, 3, 0};
    SimSymbolPoint points[3];
    for (int i = 0; i < counts[element]; i++) {
        points[i].x = pen.symbol->impl.x + pen.symbol->impl.scale * xy[2 * i];
        points[i].y = pen.symbol->impl.y + pen.symbol->impl.scale * xy[2 * i + 1];
    }
    pen.visit(pen.user, element, points);
}

static void emit_round_rect(Pen pen, double half_width, double half_height, double r) {
    double l = 128 - half_width, t = 128 - half_height, R = 128 + half_width, b = 128 + half_height;
    double c = r * (1 - 0.5522847498);
    emit(pen, 0, (double[]){l + r, t});
    emit(pen, 1, (double[]){R - r, t});
    emit(pen, 3, (double[]){R - c, t, R, t + c, R, t + r});
    emit(pen, 1, (double[]){R, b - r});
    emit(pen, 3, (double[]){R, b - c, R - c, b, R - r, b});
    emit(pen, 1, (double[]){l + r, b});
    emit(pen, 3, (double[]){l + c, b, l, b - c, l, b - r});
    emit(pen, 1, (double[]){l, t + r});
    emit(pen, 3, (double[]){l, t + c, l + c, t, l + r, t});
    emit(pen, 4, NULL);
}

void sim_symbol_set_value(SimSymbol *symbol, double value) {
    if (!(value > 0)) value = 0;
    if (symbol->variable_steps == 100) { symbol->impl.fill = value; return; }
    int on = 0;
    while (on < symbol->variable_steps && value > (double)on / symbol->variable_steps) on++;
    symbol->impl.steps_on = symbol->variable_steps ? on : ALL_ON;
}

int32_t sim_symbol_layer_level(const SimSymbol *symbol, int32_t layer) {
    if (symbol->impl.swapped) return layer == 0;
    return layer == 1 && symbol->layer_count == 2 && symbol->impl.third ? 2 : layer < 0 ? 0 : layer;
}

// The first and last verb of the widest contour among verbs[start..<end]: the outside of a badge.
static void find_outside(const int16_t *values, const uint8_t *verbs, int start, int end, int *from, int *to) {
    int widest = -1, low = 0, high = 0;
    for (int i = start; i < end; i++) {
        if (verbs[i] == 0) { start = i; low = INT16_MAX; high = INT16_MIN; }
        for (int j = 0; j < kCounts[verbs[i]]; j += 2) {
            if (values[j] < low) low = values[j];
            if (values[j] > high) high = values[j];
        }
        values += kCounts[verbs[i]];
        if ((i + 1 == end || verbs[i + 1] == 0) && high - low > widest) { widest = high - low; *from = start; *to = i; }
    }
}

// Filling evenly. A contour becomes a polygon, in box units.
typedef struct { double x, y; } Point;
typedef struct { Point at[800]; int count; } Polygon;

static void add(Polygon *p, double x, double y) {
    if (p->count < 800) p->at[p->count++] = (Point){x, y};
}

static double area(const Polygon *p) {  // positive if it runs clockwise on the screen
    double sum = 0;
    for (int i = 0; i < p->count; i++) {
        Point a = p->at[i], b = p->at[(i + 1) % p->count];
        sum += a.x * b.y - b.x * a.y;
    }
    return sum / 2;
}

static int flatten(const int16_t *values, const uint8_t *verbs, int start, int end, Polygon *out, int most) {
    int n = -1;
    for (int i = start; i < end; values += kCounts[verbs[i++]]) {
        double v[8] = {0};
        for (int j = 0; j < kCounts[verbs[i]]; j++) v[j + 2] = values[j] * UNIT;
        if (verbs[i] == 0) {
            if (++n == most) return most;
            out[n].count = 0;
            add(&out[n], v[2], v[3]);
        } else if (verbs[i] < 4) {
            const Point last = out[n].at[out[n].count - 1];
            v[0] = last.x; v[1] = last.y;
            int degree = verbs[i], pieces = degree == 1 ? 1 : 12;
            for (int k = 1; k <= pieces; k++) {
                double t = (double)k / pieces, b[8];
                memcpy(b, v, sizeof b);
                for (int d = degree; d > 0; d--)
                    for (int j = 0; j < 2 * d; j++) b[j] += t * (b[j + 2] - b[j]);
                add(&out[n], b[0], b[1]);
            }
        }
    }
    return n + 1;
}

static void emit_polygon(Pen pen, const Polygon *p) {
    for (int i = 0; i < p->count; i++) emit(pen, i ? 1 : 0, (double[]){p->at[i].x, p->at[i].y});
    if (p->count) emit(pen, 4, NULL);
}

static Point between(const Polygon *p, double at) {
    int i = (int)floor(at);
    Point a = p->at[i % p->count], b = p->at[(i + 1) % p->count];
    return (Point){a.x + (at - i) * (b.x - a.x), a.y + (at - i) * (b.y - a.y)};
}

// Where the polygon is nearest to a point, as an index with a fraction.
static double nearest(const Polygon *p, Point q) {
    double best = INFINITY, at = 0;
    for (int i = 0; i < p->count; i++) {
        Point a = p->at[i], b = p->at[(i + 1) % p->count];
        double dx = b.x - a.x, dy = b.y - a.y, length = dx * dx + dy * dy;
        double t = length > 0 ? fmin(1, fmax(0, ((q.x - a.x) * dx + (q.y - a.y) * dy) / length)) : 0;
        double ex = a.x + t * dx - q.x, ey = a.y + t * dy - q.y, d = ex * ex + ey * ey;
        if (d < best) { best = d; at = i + t; }
    }
    return at;
}

// Half a circle from a to b, on the side of `ahead`.
static void add_cap(Polygon *out, Point a, Point b, Point ahead) {
    double x = (a.x + b.x) / 2, y = (a.y + b.y) / 2, ux = a.x - x, uy = a.y - y, fx = -uy, fy = ux;
    if (fx * ahead.x + fy * ahead.y < 0) { fx = -fx; fy = -fy; }
    for (int i = 1; i < 12; i++) {
        double t = i * M_PI / 12;
        add(out, x + ux * cos(t) + fx * sin(t), y + uy * cos(t) + fy * sin(t));
    }
}

// The first part of a closed line, given its two edges, clockwise from `turn` (0 is up, 0.25 is right). False if it is all of it.
static bool part_of_line(Polygon *outer, Polygon *inner, double turn, double value, Polygon *out) {
    for (int k = 0; k < 2; k++) {
        Polygon *p = k ? inner : outer;
        if (area(p) < 0)
            for (int i = 0, j = p->count - 1; i < j; i++, j--) { Point t = p->at[i]; p->at[i] = p->at[j]; p->at[j] = t; }
    }
    double left = INFINITY, right = -INFINITY, top = INFINITY, bottom = -INFINITY, total = 0;
    for (int i = 0; i < outer->count; i++) {
        Point a = outer->at[i], b = outer->at[(i + 1) % outer->count];
        left = fmin(left, a.x); right = fmax(right, a.x); top = fmin(top, a.y); bottom = fmax(bottom, a.y);
        total += hypot(b.x - a.x, b.y - a.y);
    }
    // Start where a ray from the middle leaves the outer edge.
    double cx = (left + right) / 2, cy = (top + bottom) / 2, dx = sin(turn * 2 * M_PI), dy = -cos(turn * 2 * M_PI), far = 0, start = 0;
    for (int i = 0; i < outer->count; i++) {
        Point a = outer->at[i], b = outer->at[(i + 1) % outer->count];
        double sa = (a.x - cx) * dy - (a.y - cy) * dx, sb = (b.x - cx) * dy - (b.y - cy) * dx;
        if ((sa <= 0) == (sb <= 0)) continue;
        double t = sa / (sa - sb), along = (a.x + t * (b.x - a.x) - cx) * dx + (a.y + t * (b.y - a.y) - cy) * dy;
        if (along > far) { far = along; start = i + t; }
    }
    Point first = between(outer, start), inside = between(inner, nearest(inner, first));
    double width = hypot(first.x - inside.x, first.y - inside.y);
    if ((1 - value) * total <= width) return false;  // the round ends meet
    out->count = 0;
    add(out, first.x, first.y);
    double rest = value * total, at = start;
    Point here = first;
    for (;;) {
        double next = floor(at) + 1;
        Point p = between(outer, next);
        double step = hypot(p.x - here.x, p.y - here.y);
        if (step >= rest) {
            at += step > 0 ? (next - at) * rest / step : 0;
            here = between(outer, at);
            add(out, here.x, here.y);
            break;
        }
        rest -= step; at = next; here = p;
        add(out, p.x, p.y);
    }
    double from = nearest(inner, first), to = nearest(inner, here);
    if (to < from && value > 0.02) to += inner->count;
    Point end = between(inner, to);
    // Clockwise along the outer edge, the middle is to the right.
    add_cap(out, here, end, (Point){end.y - here.y, here.x - end.x});
    add(out, end.x, end.y);
    for (double i = ceil(to) - 1; i > from; i--) { Point p = between(inner, i); add(out, p.x, p.y); }
    add(out, inside.x, inside.y);
    add_cap(out, inside, first, (Point){-(inside.y - first.y), inside.x - first.x});
    return true;
}

// What is below the level of a thermometer's column. The bulb, as high as it is wide, is always full.
static void part_of_column(const Polygon *column, double value, Polygon *out) {
    double left = INFINITY, right = -INFINITY, top = INFINITY, bottom = -INFINITY;
    for (int i = 0; i < column->count; i++) {
        Point a = column->at[i];
        left = fmin(left, a.x); right = fmax(right, a.x); top = fmin(top, a.y); bottom = fmax(bottom, a.y);
    }
    double bulb = bottom - (right - left), level = bulb + value * (top - bulb);
    out->count = 0;
    for (int i = 0; i < column->count; i++) {
        Point a = column->at[i], b = column->at[(i + 1) % column->count];
        if (a.y >= level) add(out, a.x, a.y);
        if ((a.y >= level) != (b.y >= level)) add(out, a.x + (level - a.y) / (b.y - a.y) * (b.x - a.x), level);
    }
}

// Emits the part that is on; or, if `off`, everything and that part again, which leaves the rest (even-odd).
static void emit_filled(Pen pen, Polygon *edges, int count, int kind, double value, bool off) {
    static _Thread_local Polygon on;
    on.count = 0;
    bool some = value > 0 && value < 1;
    if (some && kind == FILL_UP) part_of_column(&edges[0], value, &on);
    else if (some && count == 2) {
        bool turned = fabs(area(&edges[0])) < fabs(area(&edges[1]));
        some = part_of_line(&edges[turned], &edges[!turned], kind == FILL_FROM_SIDE ? 0.2 : 0, value, &on);
    }
    if (value >= 1 || (value > 0 && !some)) {
        if (!off) for (int i = 0; i < count; i++) emit_polygon(pen, &edges[i]);
        return;
    }
    if (off) for (int i = 0; i < count; i++) emit_polygon(pen, &edges[i]);
    emit_polygon(pen, &on);
}

// Only the parts of one step, or ANY_STEP.
#define ANY_STEP -1
static void visit(const SimSymbol *symbol, int32_t layer, int32_t only, bool screens, bool off, SimSymbolVisitor visitor, void *user) {
    Pen pen = {symbol, visitor, user};
    int32_t shape = symbol->impl.enclosure & 7;
    bool sign = layer == SIM_SYMBOL_BADGE_SIGN;
    if (sign && shape) return;
    static _Thread_local Polygon edges[2];
    if (shape && layer != 0 && symbol->impl.fill >= 0) {
        for (int k = 0; k < 2; k++) {
            double r = kEnclosures[shape].radius - k * symbol->impl.stroke;
            edges[k].count = 0;
            for (int i = 0; i < 180; i++) add(&edges[k], 128 + r * sin(i * M_PI / 90), 128 - r * cos(i * M_PI / 90));
        }
        emit_filled(pen, edges, 2, FILL_FROM_TOP, symbol->impl.fill, off);
    } else if (shape && layer != 0 && !off) {
        const Enclosure e = kEnclosures[shape];
        double s = symbol->impl.stroke;
        emit_round_rect(pen, e.half_width, e.half_height, e.radius);
        if (!(symbol->impl.enclosure & ENCLOSE_FILLED))
            emit_round_rect(pen, e.half_width - s, e.half_height - s, e.radius - s);
    }
    if (shape && layer > 0) return;
    const Outline *glyph = symbol->impl.glyph;
    const int16_t *values = (const int16_t *)(glyph + 1);
    const uint8_t *verbs = verbs_of(glyph);
    const Part whole = {{glyph->verb_count & 255, (uint8_t)(glyph->verb_count >> 8)}, 0, 0}, *parts = parts_of(glyph);
    int count = glyph->part_count;
    if (shape || !count) { count = 1; parts = &whole; }  // in a circle or square the whole drawing is the front layer
    for (int p = 0, start = 0; p < count; p++) {
        int end = start + parts[p].count[0] + 256 * parts[p].count[1], from = 0, to = -1;
        int step = parts[p].step >= FILL_FROM_TOP ? 0 : parts[p].step;
        bool shown = off == (step > symbol->impl.steps_on), fills = parts[p].step >= FILL_FROM_TOP && symbol->impl.fill >= 0 && !sign && !shape;
        if (fills) shown = true;
        if (only != ANY_STEP && step != only) shown = false;
        if (sign) {
            shown = shown && (parts[p].layer & PART_SIGN);
            if (shown) find_outside(values, verbs, start, end, &from, &to);
        } else {
            shown = shown && (screens || !(parts[p].layer & PART_SCREEN)) && (layer < 0 || layer == (parts[p].layer & PART_LAYER));
        }
        if (fills && shown) {
            int contours = flatten(values, verbs, start, end, edges, 2);
            emit_filled(pen, edges, contours, parts[p].step, symbol->impl.fill, off);
            shown = false;
        }
        for (int i = start; i < end; values += kCounts[verbs[i++]]) {
            if (!shown || (i >= from && i <= to)) continue;
            double xy[6];
            for (int j = 0; j < kCounts[verbs[i]]; j++)
                xy[j] = values[j] * UNIT * symbol->impl.glyph_scale + (j % 2 ? symbol->impl.glyph_y : symbol->impl.glyph_x);
            emit(pen, verbs[i], xy);
        }
        start = end;
    }
}

void sim_symbol_visit(const SimSymbol *symbol, int32_t layer, SimSymbolVisitor visitor, void *user) {
    visit(symbol, layer, ANY_STEP, layer >= 0, false, visitor, user);
}

void sim_symbol_visit_off(const SimSymbol *symbol, int32_t layer, SimSymbolVisitor visitor, void *user) {
    visit(symbol, layer, ANY_STEP, layer >= 0, true, visitor, user);
}

// The pieces of a drawing: every pair of a layer and a step. Those of a variable value go in its order, the others from the back
// to the front.
static int pieces(const SimSymbol *symbol, bool colored, int32_t layer[], int32_t step[]) {
    int found = 0;
    if (symbol->impl.enclosure & 7) {
        for (int l = 1; l >= 0; l--) { layer[found] = l; step[found++] = 0; }
        return found;
    }
    const Outline *glyph = symbol->impl.glyph;
    const Part *parts = parts_of(glyph);
    for (int s = 0; s < FILL_FROM_TOP; s++) {
        for (int l = symbol->layer_count - 1; l >= 0; l--) {
            bool here = false;
            for (int p = 0; p < glyph->part_count; p++) {
                int of = parts[p].step >= FILL_FROM_TOP ? 0 : parts[p].step;
                here |= of == s && (parts[p].layer & PART_LAYER) == l && (colored || !(parts[p].layer & PART_SCREEN));
            }
            if (here && found < SIM_SYMBOL_MOST_PIECES) { layer[found] = l; step[found++] = s; }
        }
        if (s >= symbol->variable_steps || symbol->variable_steps == 100) break;
    }
    if (!found) { layer[0] = 0; step[0] = 0; found = 1; }
    return found;
}

int32_t sim_symbol_piece_count(const SimSymbol *symbol, bool colored) {
    int32_t layer[SIM_SYMBOL_MOST_PIECES], step[SIM_SYMBOL_MOST_PIECES];
    return pieces(symbol, colored, layer, step);
}

SimSymbolPiece sim_symbol_piece(const SimSymbol *symbol, bool colored, int32_t index) {
    int32_t layer[SIM_SYMBOL_MOST_PIECES], step[SIM_SYMBOL_MOST_PIECES], count = pieces(symbol, colored, layer, step);
    if (index < 0 || index >= count) return (SimSymbolPiece){0};
    return (SimSymbolPiece){.layer = layer[index], .step = step[index]};
}

void sim_symbol_visit_piece(const SimSymbol *symbol, bool colored, int32_t index, SimSymbolVisitor visitor, void *user) {
    SimSymbolPiece piece = sim_symbol_piece(symbol, colored, index);
    SimSymbol whole = *symbol;  // an effect decides what is off, not a value
    whole.impl.steps_on = ALL_ON;
    whole.impl.fill = -1;
    visit(&whole, piece.layer, piece.step, colored, false, visitor, user);
}

const char *sim_symbol_name_at(int32_t index) {
    // Names starting with '=' are internal and sort together.
    const uint32_t count = header()->name_count;
    if (index < 0) return NULL;
    uint32_t hidden_start = (uint32_t)(find("=0", 2) - entries()), hidden_end = hidden_start;
    while (hidden_end < count && names()[entries()[hidden_end].name] == '=') hidden_end++;
    uint32_t i = (uint32_t)index < hidden_start ? (uint32_t)index : (uint32_t)index + (hidden_end - hidden_start);
    return i < count ? names() + entries()[i].name : NULL;
}
