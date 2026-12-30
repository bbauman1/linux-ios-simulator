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
    SimSymbol symbol = {.match = SIM_SYMBOL_MATCH, .layer_count = 1, .nonzero = true, .impl.steps_on = ALL_ON, .impl.fill = -1, .impl.size = point_size};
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
    SimSymbol symbol = {.impl.steps_on = ALL_ON, .impl.fill = -1, .impl.size = point_size};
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
typedef struct { Polygon at[3]; int count; Point last; } Shape;
#define HALF 64
typedef struct { Point side[2][HALF + 1]; bool from_middle, branched; } Line;  // both edges of an open line, from its start to its end

// Room for shapes on their way, one for each thread that draws. As _Thread_local it would be taken from the stack of every thread of an app,
// also of those that never draw, and a thread that asks for a small stack would not start.
typedef struct {
    Polygon emit_filled_on;
    Polygon visit_edges[2];
    Polygon stretch_of_line_out;
    Polygon move_arrow_out;
    Polygon move_along_shaft_out;
    Polygon sweep_out;
    Shape sim_symbol_line_length_shape;
    Line sim_symbol_line_length_line;
    Shape visit_moving_shape;
    Line visit_moving_line;
    Polygon visit_moving_out;
    Shape sim_symbol_is_cut_front;
    Shape sim_symbol_is_cut_back;
} Kept;
static pthread_key_t kept_key;
static void make_kept_key(void) { pthread_key_create(&kept_key, free); }
static Kept *kept(void) {
    static pthread_once_t once = PTHREAD_ONCE_INIT;
    pthread_once(&once, make_kept_key);
    Kept *kept = pthread_getspecific(kept_key);
    if (!kept) {
        if (!(kept = calloc(1, sizeof *kept))) abort();
        pthread_setspecific(kept_key, kept);
    }
    return kept;
}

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
    Polygon *const on = &kept()->emit_filled_on;
    on->count = 0;
    bool some = value > 0 && value < 1;
    if (some && kind == FILL_UP) part_of_column(&edges[0], value, on);
    else if (some && count == 2) {
        bool turned = fabs(area(&edges[0])) < fabs(area(&edges[1]));
        some = part_of_line(&edges[turned], &edges[!turned], kind == FILL_FROM_SIDE ? 0.2 : 0, value, on);
    }
    if (value >= 1 || (value > 0 && !some)) {
        if (!off) for (int i = 0; i < count; i++) emit_polygon(pen, &edges[i]);
        return;
    }
    if (off) for (int i = 0; i < count; i++) emit_polygon(pen, &edges[i]);
    emit_polygon(pen, on);
}

// Only the parts of one step, or ANY_STEP.
#define ANY_STEP -1
static void visit(const SimSymbol *symbol, int32_t layer, int32_t only, bool screens, bool off, SimSymbolVisitor visitor, void *user) {
    Pen pen = {symbol, visitor, user};
    int32_t shape = symbol->impl.enclosure & 7;
    bool sign = layer == SIM_SYMBOL_BADGE_SIGN;
    if (sign && shape) return;
    Polygon *const edges = kept()->visit_edges;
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

enum { WHOLE_PIECE, ON_PART, OFF_PART };
static void visit_part(const SimSymbol *symbol, bool colored, int32_t index, int part, SimSymbolVisitor visitor, void *user) {
    SimSymbolPiece piece = sim_symbol_piece(symbol, colored, index);
    SimSymbol whole = *symbol;
    if (part == WHOLE_PIECE) { whole.impl.steps_on = ALL_ON; whole.impl.fill = -1; }
    visit(&whole, piece.layer, piece.step, colored, part == OFF_PART, visitor, user);
}
void sim_symbol_visit_piece(const SimSymbol *symbol, bool colored, int32_t index, SimSymbolVisitor visitor, void *user) {
    visit_part(symbol, colored, index, WHOLE_PIECE, visitor, user);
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

// Lines that are drawn or taken away. A piece becomes polygons in points.

static void collect(void *user, int32_t element, const SimSymbolPoint *p) {
    Shape *shape = user;
    if (element == 0) {
        if (shape->count < 4) shape->count++;
        if (shape->count < 4) shape->at[shape->count - 1].count = 0;
    }
    if (shape->count > 3 || element == 4) return;
    Polygon *polygon = &shape->at[shape->count - 1];
    const Point a = shape->last;
    int degree = element, pieces = degree < 2 ? 1 : 12;
    for (int k = 1; k <= pieces; k++) {
        double t = (double)k / pieces, u = 1 - t;
        Point q = {p[0].x, p[0].y};
        if (degree == 2) q = (Point){u * u * a.x + 2 * u * t * p[0].x + t * t * p[1].x, u * u * a.y + 2 * u * t * p[0].y + t * t * p[1].y};
        if (degree == 3) q = (Point){u * u * u * a.x + 3 * u * u * t * p[0].x + 3 * u * t * t * p[1].x + t * t * t * p[2].x,
                                     u * u * u * a.y + 3 * u * u * t * p[0].y + 3 * u * t * t * p[1].y + t * t * t * p[2].y};
        add(polygon, q.x, q.y);
        shape->last = q;
    }
}

static double around(const Polygon *p) {
    double sum = 0;
    for (int i = 0; i < p->count; i++) sum += hypot(p->at[(i + 1) % p->count].x - p->at[i].x, p->at[(i + 1) % p->count].y - p->at[i].y);
    return sum;
}

enum { NOT_A_LINE, OPEN_LINE, BRANCHED, RING };

// Splits the outline of a stroke at its two ends: where the halves of the outline are closest to each other.
static bool find_line(const Polygon *p, Line *line) {
    Point q[2 * HALF];
    double total = around(p), step = total / (2 * HALF), next = 0, here = 0;
    int n = 0;
    if (p->count < 3 || !(total > 0)) return false;
    for (int i = 0; i < p->count && n < 2 * HALF; i++) {
        Point a = p->at[i], b = p->at[(i + 1) % p->count];
        double length = hypot(b.x - a.x, b.y - a.y);
        for (; n < 2 * HALF && next < here + length; next += step, n++) {
            double t = (next - here) / length;
            q[n] = (Point){a.x + t * (b.x - a.x), a.y + t * (b.y - a.y)};
        }
        here += length;
    }
    while (n < 2 * HALF) q[n++] = p->at[0];
    double best = INFINITY;
    int start = 0;
    for (int k = 0; k < HALF; k++) {
        double sum = 0;
        for (int j = 1; j < HALF; j++) {
            Point a = q[(k + j) % (2 * HALF)], b = q[(k - j + 2 * HALF) % (2 * HALF)];
            sum += hypot(a.x - b.x, a.y - b.y);
        }
        if (sum < best) { best = sum; start = k; }
    }
    if (best / HALF > 0.2 * total / 2) return false;
    Point a = q[start], b = q[start + HALF];
    double across = hypot(b.x - a.x, b.y - a.y);
    if (b.x < a.x - 0.01 * across || (b.x < a.x + 0.01 * across && b.y < a.y)) { start += HALF; Point t = a; a = b; b = t; }
    for (int j = 0; j <= HALF; j++) {
        line->side[0][j] = q[(start + j) % (2 * HALF)];
        line->side[1][j] = q[(start - j + 2 * HALF) % (2 * HALF)];
    }
    // A stroke is about as wide everywhere. An arrow is not: its edges run apart along the head.
    double widths[HALF - 1], most = 0;
    for (int j = 1; j < HALF; j++) {
        double w = hypot(line->side[0][j].x - line->side[1][j].x, line->side[0][j].y - line->side[1][j].y);
        int k = j - 1;
        for (; k > 0 && widths[k - 1] > w; k--) widths[k] = widths[k - 1];
        widths[k] = w;
        most = fmax(most, w);
    }
    line->branched = most > 3 * widths[HALF / 2];
    // An arch, as in wifi, is drawn from its middle.
    Point m = line->side[0][HALF / 2];
    line->from_middle = fabs(a.y - b.y) < 0.05 * across && fabs(m.y - (a.y + b.y) / 2) > 0.12 * across;
    return true;
}

static int kind_of(Shape *shape, Line *line) {
    if (shape->count == 1) return !find_line(&shape->at[0], line) ? NOT_A_LINE : line->branched ? BRANCHED : OPEN_LINE;
    if (shape->count != 2) return NOT_A_LINE;
    double outer = fabs(area(&shape->at[0])), inner = fabs(area(&shape->at[1])), length = (around(&shape->at[0]) + around(&shape->at[1])) / 2;
    if (inner > outer) { Polygon t = shape->at[0]; shape->at[0] = shape->at[1]; shape->at[1] = t; double x = inner; inner = outer; outer = x; }
    Point p = shape->at[1].at[0];  // is the inner one inside?
    bool inside = false;
    for (int i = 0; i < shape->at[0].count; i++) {
        Point a = shape->at[0].at[i], b = shape->at[0].at[(i + 1) % shape->at[0].count];
        if ((a.y > p.y) != (b.y > p.y) && p.x < a.x + (p.y - a.y) / (b.y - a.y) * (b.x - a.x)) inside = !inside;
    }
    return inside && length > 0 && (outer - inner) / length < 0.12 * length ? RING : NOT_A_LINE;
}

typedef struct { const SimSymbolMotion *motion; SimSymbolVisitor visit; void *user; } Mover;
static void move(void *user, int32_t element, const SimSymbolPoint *p) {
    static const int counts[5] = {1, 1, 2, 3, 0};
    const Mover *mover = user;
    const SimSymbolMotion *m = mover->motion;
    SimSymbolPoint moved[3];
    for (int i = 0; i < counts[element]; i++)
        moved[i] = (SimSymbolPoint){m->a * p[i].x + m->c * p[i].y + m->x, m->b * p[i].x + m->d * p[i].y + m->y};
    mover->visit(mover->user, element, moved);
}
static void move_polygon(Mover *mover, const Polygon *p, bool mirrored, double middle) {
    for (int i = 0; i < p->count; i++) {
        SimSymbolPoint q = {mirrored ? 2 * middle - p->at[i].x : p->at[i].x, p->at[i].y};
        move(mover, i ? 1 : 0, &q);
    }
    if (p->count) move(mover, 4, NULL);
}

static Point along(const Point *side, double at) {
    int i = at >= HALF ? HALF - 1 : (int)at;
    return (Point){side[i].x + (at - i) * (side[i + 1].x - side[i].x), side[i].y + (at - i) * (side[i + 1].y - side[i].y)};
}
static void stretch_of_line(Mover *mover, const Line *line, double from, double to) {
    Polygon *const out = &kept()->stretch_of_line_out;
    if (to - from < 0.01) return;
    out->count = 0;
    Point a = along(line->side[0], from), b = along(line->side[1], from), c = along(line->side[0], to), d = along(line->side[1], to);
    add(out, a.x, a.y);
    for (int i = (int)floor(from) + 1; i < to; i++) add(out, line->side[0][i].x, line->side[0][i].y);
    add(out, c.x, c.y);
    Point middle = {(a.x + b.x) / 2, (a.y + b.y) / 2}, end = {(c.x + d.x) / 2, (c.y + d.y) / 2};
    // Which way the line runs at its ends.
    Point e = along(line->side[0], fmax(0, to - 2)), f = along(line->side[1], fmax(0, to - 2));
    Point g = along(line->side[0], fmin(HALF, from + 2)), h = along(line->side[1], fmin(HALF, from + 2));
    if (to < HALF) add_cap(out, c, d, (Point){end.x - (e.x + f.x) / 2, end.y - (e.y + f.y) / 2});
    add(out, d.x, d.y);
    for (int i = (int)ceil(to) - 1; i > from; i--) add(out, line->side[1][i].x, line->side[1][i].y);
    add(out, b.x, b.y);
    if (from > 0) add_cap(out, b, a, (Point){middle.x - (g.x + h.x) / 2, middle.y - (g.y + h.y) / 2});
    move_polygon(mover, out, false, 0);
}

static double cross(Point a, Point d, Point p) { return fabs((p.x - a.x) * -d.y + (p.y - a.y) * d.x); }

// Draws an arrow that runs from `a` to `b` with its head at the end of what is there. False if it isn't one.
static bool move_arrow(Mover *mover, const Polygon *p, Point a, Point b, double half, double drawn, bool from_end) {
    Polygon *const out = &kept()->move_arrow_out;
    const double length = hypot(b.x - a.x, b.y - a.y);
    const Point d = {(b.x - a.x) / length, (b.y - a.y) / length};
    double low = INFINITY, high = -INFINITY, head = INFINITY, barb = -INFINITY;
    for (int i = 0; i < p->count; i++) {
        double at = p->at[i].x * d.x + p->at[i].y * d.y;
        low = fmin(low, at); high = fmax(high, at);
        if (cross(a, d, p->at[i]) > 2 * half) { head = fmin(head, at); barb = fmax(barb, at); }
    }
    // It gets narrower from its barbs to its tip. The arm of a plus is as narrow as the shaft at once.
    const double near_tip = barb + (high - barb) * 0.4;
    double wide = 0;
    for (int i = 0; i < p->count; i++) {
        Point s = p->at[i], e = p->at[(i + 1) % p->count];
        double x = s.x * d.x + s.y * d.y - near_tip, y = e.x * d.x + e.y * d.y - near_tip;
        if ((x <= 0) != (y <= 0)) wide = fmax(wide, cross(a, d, (Point){s.x + x / (x - y) * (e.x - s.x), s.y + x / (x - y) * (e.y - s.y)}));
    }
    if (wide < 1.5 * half || head < low + 2 * half) return false;
    const double shift = (1 - drawn) * (head - low);
    out->count = 0;
    for (int i = 0; i < p->count; i++) {
        bool tail = p->at[i].x * d.x + p->at[i].y * d.y < low + 2 * half && cross(a, d, p->at[i]) < 2 * half;
        double by = tail != from_end ? 0 : from_end ? shift : -shift;
        add(out, p->at[i].x + by * d.x, p->at[i].y + by * d.y);
    }
    move_polygon(mover, out, false, 0);
    return true;
}
// The point of an edge that is closest to `p`, near sample `about`.
static double beside(const Point *side, Point p, int about) {
    double best = INFINITY, at = about;
    for (int i = about - 14 < 0 ? 0 : about - 14; i < HALF && i < about + 14; i++) {
        double dx = side[i + 1].x - side[i].x, dy = side[i + 1].y - side[i].y, length = dx * dx + dy * dy;
        double t = length > 0 ? fmin(1, fmax(0, ((p.x - side[i].x) * dx + (p.y - side[i].y) * dy) / length)) : 0;
        double away = hypot(side[i].x + t * dx - p.x, side[i].y + t * dy - p.y);
        if (away < best) { best = away; at = i + t; }
    }
    return at;
}

// Draws an arrow along its shaft, straight or bent. The head travels in front and turns with it. Returns how long the shaft is, and
// 0 if it isn't an arrow. Without a mover it only measures.
static double move_along_shaft(Mover *mover, const Line *line, bool reversed, double drawn, bool from_end) {
    Polygon *const out = &kept()->move_along_shaft_out;
    Point side[2][HALF + 1], middle[HALF + 1];
    double other[HALF + 1];
    for (int j = 0; j <= HALF; j++)
        for (int k = 0; k < 2; k++) side[k][j] = line->side[k][reversed ? HALF - j : j];
    double wide = 0;
    int neck = 0;  // the last place before the edges run apart
    for (int j = 0; j <= HALF; j++) {
        other[j] = beside(side[1], side[0][j], j ? (int)other[j - 1] + 1 : 0);
        Point q = along(side[1], other[j]);
        double w = hypot(q.x - side[0][j].x, q.y - side[0][j].y);
        middle[j] = (Point){(q.x + side[0][j].x) / 2, (q.y + side[0][j].y) / 2};
        if (j == HALF / 8) wide = w;
        if (j > HALF / 8 && w > 1.25 * wide) break;
        neck = j;
    }
    neck--;
    if (neck < HALF / 4 || neck > HALF - 6) return 0;
    // The head ends soon after the neck, and sticks out on both sides. Other branched shapes go on.
    const Point at = middle[neck], before = middle[neck - 2];
    const double length = hypot(at.x - before.x, at.y - before.y);
    if (!(length > 0)) return 0;
    const Point d = {(at.x - before.x) / length, (at.y - before.y) / length};
    double ahead = 0, out_of[2] = {0, 0};
    for (int k = 0; k < 2; k++)
        for (int j = k ? (int)ceil(other[neck]) : neck; j <= HALF; j++) {
            Point p = {side[k][j].x - at.x, side[k][j].y - at.y};
            double off = d.x * p.y - d.y * p.x;
            ahead = fmax(ahead, p.x * d.x + p.y * d.y);
            out_of[0] = fmax(out_of[0], off); out_of[1] = fmax(out_of[1], -off);
        }
    if (ahead > 3.5 * wide || out_of[0] < 1.2 * wide || out_of[1] < 1.2 * wide) return 0;

    double shaft = 0;
    for (int j = 1; j <= neck; j++) shaft += hypot(middle[j].x - middle[j - 1].x, middle[j].y - middle[j - 1].y);
    if (!mover) return shaft;
    out->count = 0;
    if (from_end) {
        const double x = (1 - drawn) * neck;
        const Point a = along(side[0], x), b = along(side[1], beside(side[1], a, (int)other[(int)x])), c = along(middle, x), e = along(middle, fmin(neck, x + 2));
        for (int j = (int)floor(x) + 1; j <= HALF; j++) add(out, side[0][j].x, side[0][j].y);
        for (int j = HALF; j > beside(side[1], a, (int)other[(int)x]); j--) add(out, side[1][j].x, side[1][j].y);
        add(out, b.x, b.y);
        if (x > 0) add_cap(out, b, a, (Point){c.x - e.x, c.y - e.y});
        add(out, a.x, a.y);
        move_polygon(mover, out, false, 0);
        return shaft;
    }
    const double x = fmax(1, drawn * neck), y = beside(side[1], along(side[0], x), (int)other[(int)x]);
    const double round_end = fmin(neck / 2.0, 1 + wide / shaft * neck);
    const Point pen = along(middle, x), last = along(middle, fmax(round_end, x - 2)), next = along(middle, fmin(neck, fmax(x, round_end + 3)));
    // The first samples lie on the rounded end, where the edges don't show a direction.
    const double run = hypot(next.x - last.x, next.y - last.y);
    const Point way = run > 0 ? (Point){(next.x - last.x) / run, (next.y - last.y) / run} : d;
    const double turn = d.x * way.x + d.y * way.y, lean = d.x * way.y - d.y * way.x;
    for (int j = 0; j < x; j++) add(out, side[0][j].x, side[0][j].y);
    for (int k = 0; k < 2; k++)
        for (int j = k ? HALF : neck; k ? j >= other[neck] : j <= HALF; j += k ? -1 : 1) {
            Point p = {side[k][j].x - at.x, side[k][j].y - at.y};
            add(out, pen.x + turn * p.x - lean * p.y, pen.y + lean * p.x + turn * p.y);
        }
    for (int j = (int)ceil(y) - 1; j > 0; j--) add(out, side[1][j].x, side[1][j].y);
    move_polygon(mover, out, false, 0);
    return shaft;
}
// A branched shape on its way. Arrows keep their head; others show up to a cut across the way.
static void sweep(Mover *mover, const Polygon *p, const Line *line, double drawn, bool from_end) {
    Polygon *const out = &kept()->sweep_out;
    Point a = {(line->side[0][1].x + line->side[1][1].x) / 2, (line->side[0][1].y + line->side[1][1].y) / 2};
    Point b = {(line->side[0][HALF - 1].x + line->side[1][HALF - 1].x) / 2, (line->side[0][HALF - 1].y + line->side[1][HALF - 1].y) / 2};
    // The shaft is as wide as the narrower end.
    double wide[2];
    for (int k = 0; k < 2; k++) {
        const Point u = line->side[0][k ? HALF - HALF / 8 : HALF / 8], v = line->side[1][k ? HALF - HALF / 8 : HALF / 8];
        wide[k] = hypot(u.x - v.x, u.y - v.y) / 2;
    }
    const double half = fmin(wide[0], wide[1]);
    if (move_arrow(mover, p, a, b, half, drawn, from_end) || move_arrow(mover, p, b, a, half, drawn, from_end)) return;
    const double way = from_end ? -1 : 1, dx = b.x - a.x, dy = b.y - a.y;
    double low = INFINITY, high = -INFINITY;
    for (int i = 0; i < p->count; i++) { double at = way * (p->at[i].x * dx + p->at[i].y * dy); low = fmin(low, at); high = fmax(high, at); }
    const double cut = low + drawn * (high - low);
    out->count = 0;
    for (int i = 0; i < p->count; i++) {
        Point s = p->at[i], e = p->at[(i + 1) % p->count];
        double x = way * (s.x * dx + s.y * dy) - cut, y = way * (e.x * dx + e.y * dy) - cut;
        if (x <= 0) add(out, s.x, s.y);
        if ((x <= 0) != (y <= 0)) add(out, s.x + x / (x - y) * (e.x - s.x), s.y + x / (x - y) * (e.y - s.y));
    }
    move_polygon(mover, out, false, 0);
}

double sim_symbol_line_length(const SimSymbol *symbol, bool colored, int32_t index) {
    Shape *const shape = &kept()->sim_symbol_line_length_shape;
    Line *const line = &kept()->sim_symbol_line_length_line;
    shape->count = 0;
    if (symbol->nonzero) return 0;
    sim_symbol_visit_piece(symbol, colored, index, collect, shape);
    int kind = kind_of(shape, line);
    double size = symbol->impl.size > 0 ? symbol->impl.size : 1;
    if (kind == RING) return around(&shape->at[0]) / size;
    if (kind == OPEN_LINE || kind == BRANCHED) {
        double shaft = fmax(move_along_shaft(NULL, line, false, 1, false), move_along_shaft(NULL, line, true, 1, false));
        if (shaft > 0) return shaft / size;
    }
    if (kind == BRANCHED) return hypot(line->side[0][HALF].x - line->side[0][0].x, line->side[0][HALF].y - line->side[0][0].y) / size;
    return kind == OPEN_LINE ? around(&shape->at[0]) / 2 / size * (line->from_middle ? 0.5 : 1) : 0;
}

static void visit_moving(const SimSymbol *symbol, bool colored, int32_t index, int part, const SimSymbolMotion *motion, SimSymbolVisitor visitor, void *user) {
    Mover mover = {motion, visitor, user};
    if (motion->drawn <= 0) return;
    Shape *const shape = &kept()->visit_moving_shape;
    Line *const line = &kept()->visit_moving_line;
    int kind = NOT_A_LINE;
    if (motion->drawn < 1 && !symbol->nonzero) {
        shape->count = 0;
        visit_part(symbol, colored, index, part, collect, shape);
        kind = kind_of(shape, line);
    }
    if ((kind == OPEN_LINE || kind == BRANCHED) && (move_along_shaft(&mover, line, false, motion->drawn, motion->from_end) > 0
                                                    || move_along_shaft(&mover, line, true, motion->drawn, motion->from_end) > 0)) return;
    if (kind == OPEN_LINE) {
        double part = motion->drawn * HALF;
        if (line->from_middle && motion->from_end) {
            stretch_of_line(&mover, line, 0, part / 2);
            stretch_of_line(&mover, line, HALF - part / 2, HALF);
        } else if (line->from_middle) stretch_of_line(&mover, line, HALF / 2.0 - part / 2, HALF / 2.0 + part / 2);
        else if (motion->from_end) stretch_of_line(&mover, line, HALF - part, HALF);
        else stretch_of_line(&mover, line, 0, part);
        return;
    }
    if (kind == BRANCHED) {
        sweep(&mover, &shape->at[0], line, motion->drawn, motion->from_end);
        return;
    }
    if (kind == RING) {
        Polygon *const out = &kept()->visit_moving_out;
        double middle = shape->at[0].at[0].x;
        if (motion->from_end)
            for (int k = 0; k < 2; k++)
                for (int i = 0; i < shape->at[k].count; i++) shape->at[k].at[i].x = 2 * middle - shape->at[k].at[i].x;
        if (part_of_line(&shape->at[0], &shape->at[1], 0, motion->drawn, out)) {
            move_polygon(&mover, out, motion->from_end, middle);
            return;
        }
    }
    visit_part(symbol, colored, index, part, move, &mover);
}
void sim_symbol_visit_moving(const SimSymbol *symbol, bool colored, int32_t index, const SimSymbolMotion *motion, SimSymbolVisitor visitor, void *user) {
    // A line that fills evenly by its value is drawn as a whole.
    bool whole = motion->ignores_value || (motion->drawn < 1 && symbol->impl.fill >= 0);
    visit_moving(symbol, colored, index, whole ? WHOLE_PIECE : ON_PART, motion, visitor, user);
}
void sim_symbol_visit_moving_off(const SimSymbol *symbol, bool colored, int32_t index, const SimSymbolMotion *motion, SimSymbolVisitor visitor, void *user) {
    if (motion->ignores_value || (motion->drawn < 1 && symbol->impl.fill >= 0)) return;
    if (symbol->impl.fill >= 0 || symbol->impl.steps_on < symbol->variable_steps) visit_moving(symbol, colored, index, OFF_PART, motion, visitor, user);
}

bool sim_symbol_is_cut(const SimSymbol *symbol) {
    if (symbol->impl.enclosure & 7) return symbol->impl.enclosure & ENCLOSE_FILLED;
    Shape *const front = &kept()->sim_symbol_is_cut_front;
    Shape *const back = &kept()->sim_symbol_is_cut_back;
    int count = sim_symbol_piece_count(symbol, false);
    for (int i = 0; i < count; i++) {
        front->count = 0;
        sim_symbol_visit_piece(symbol, false, i, collect, front);
        for (int j = 0; j < count; j++) {
            if (j == i) continue;
            back->count = 0;
            sim_symbol_visit_piece(symbol, false, j, collect, back);
            for (int c = 0; c < front->count && c < 3; c++) {
                Point p = front->at[c].at[0];
                bool inside = false;
                for (int b = 0; b < back->count && b < 3; b++)
                    for (int k = 0; k < back->at[b].count; k++) {
                        Point u = back->at[b].at[k], v = back->at[b].at[(k + 1) % back->at[b].count];
                        if ((u.y > p.y) != (v.y > p.y) && p.x < u.x + (p.y - u.y) / (v.y - u.y) * (v.x - u.x)) inside = !inside;
                    }
                if (inside) return true;
            }
        }
    }
    return false;
}

typedef struct { double left, right, top, bottom; } Extent;
static void extend(void *user, int32_t element, const SimSymbolPoint *p) {
    static const int counts[5] = {1, 1, 2, 3, 0};
    Extent *e = user;
    if (!counts[element]) return;
    SimSymbolPoint q = p[counts[element] - 1];
    e->left = fmin(e->left, q.x); e->right = fmax(e->right, q.x);
    e->top = fmin(e->top, q.y); e->bottom = fmax(e->bottom, q.y);
}
SimSymbolPoint sim_symbol_piece_middle(const SimSymbol *symbol, bool colored, int32_t index) {
    Extent e = {INFINITY, -INFINITY, INFINITY, -INFINITY};
    sim_symbol_visit_piece(symbol, colored, index, extend, &e);
    return (SimSymbolPoint){(e.left + e.right) / 2, (e.top + e.bottom) / 2};
}
bool sim_symbol_is_stack(const SimSymbol *symbol) {
    if (symbol->variable_steps < 2 || symbol->variable_steps == 100) return false;
    int count = sim_symbol_piece_count(symbol, false), found = 0;
    Extent first = {0};
    for (int i = 0; i < count; i++) {
        if (sim_symbol_piece(symbol, false, i).step == 0) continue;
        Extent e = {INFINITY, -INFINITY, INFINITY, -INFINITY};
        sim_symbol_visit_piece(symbol, false, i, extend, &e);
        if (!found++) { first = e; continue; }
        double room = 0.05 * (first.right - first.left);
        if (fabs(e.left - first.left) > room || fabs(e.right - first.right) > room) return false;
    }
    return found > 1;
}
