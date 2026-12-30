// SimSymbols: open icons, looked up by the SF Symbols names apps already use.
//
// Plain C, no dependencies. It answers three questions: is there an icon for this name, how big is the
// image Apple's API would return, and what is its outline. simsymbols_simrender.h turns the outline into
// an SrPath.
//
//  * Units are points; y points down; (0, 0) is the top-left of the image, whose size is width x height.
//  * Fill outlines with the even-odd rule, unless `nonzero` is set.
//  * A name that starts with "/" is the path of a symbol file that simbuild made from an app's own symbol
//    (contracts/compiled-assets.md). Files are read once and kept.
//  * Safe to call from any thread. Nothing needs freeing.
#ifndef SIMSYMBOLS_H
#define SIMSYMBOLS_H

#include <stdbool.h>
#include <stdint.h>

#if defined(__cplusplus)
extern "C" {
#endif
#define SIM_SYMBOL_API __attribute__((visibility("default")))

typedef enum {
    SIM_SYMBOL_MISSING = 0,   // no icon: the outline is a dashed box with a question mark
    SIM_SYMBOL_STAND_IN = 1,  // a related picture, not what the name says
    SIM_SYMBOL_MATCH = 2      // the right picture, in this project's style
} SimSymbolMatch;

typedef enum {  // = UIImageSymbolScale; 0 and -1 (unspecified, default) mean medium
    SIM_SYMBOL_SMALL = 1, SIM_SYMBOL_MEDIUM = 2, SIM_SYMBOL_LARGE = 3
} SimSymbolScale;

typedef struct {
    double width, height;    // UIImage.size, before rounding to whole pixels
    double baseline;         // from the bottom edge up to the text baseline; UIImage.baselineOffsetFromBottom
    SimSymbolMatch match;
    int32_t layer_count;     // 2 for names ending in .circle, .square and so on (the shape is behind), for names with a badge
                             // or a slash (in front), and for most icons with a mark or several parts. A few have 3, others 1
    int32_t variable_steps;  // how many parts a variable value turns on one by one, or 0 if it changes nothing.
                             // 100: it fills a circle, a heart or a thermometer evenly (iOS 26 and later)
    bool nonzero;            // fill with the nonzero rule: an app's own symbol
    struct {                 // private
        const void *glyph;
        double glyph_scale, glyph_x, glyph_y;
        double scale, x, y, stroke;
        int32_t enclosure, steps_on, third, swapped;
        double fill;         // a value that fills a line or column evenly, or -1
        double size;         // the point size
    } impl;
} SimSymbol;

// The major version of iOS to imitate, for the whole process; call it before the first lookup. Images of regular weight and
// medium scale are a thirtieth of the point size lower before iOS 26, and only since then does a variable value fill
// circles, hearts and thermometers. Without a call: the sizes of iOS 27, and no such filling.
SIM_SYMBOL_API void sim_symbols_set_ios_version(int32_t major);

// `weight` is UIImageSymbolWeight: 1 ultra light ... 4 regular ... 6 semibold, 7 bold ... 9 black; 0 means regular.
// Always fills in `out` with something to draw. Compare the result with SIM_SYMBOL_MISSING to log the name;
// a name that Apple does not have either is also reported as missing.
SIM_SYMBOL_API SimSymbolMatch sim_symbol_lookup(const char *name, double point_size, int32_t weight,
                                                SimSymbolScale scale, SimSymbol *out);

typedef struct { double x, y; } SimSymbolPoint;  // same layout as CGPoint and SrPoint
// `element` is CGPathElementType: 0 move, 1 line, 2 quad, 3 cubic, 4 close, with 1, 1, 2, 3, 0 points.
typedef void (*SimSymbolVisitor)(void *user, int32_t element, const SimSymbolPoint *points);

// Layer -1 is the whole icon, for drawing in one colour.
// For hierarchical and palette colours draw layer_count - 1 (the back) first, down to 0 (the primary, in front).
// SIM_SYMBOL_BADGE_SIGN is only the sign on a badge, such as the plus: a hole in layer 0, which multicolour icons fill
// with white. Nothing is visited for a badge without a sign, such as a dot or a key, or without a badge.
enum { SIM_SYMBOL_BADGE_SIGN = -2 };
// A screen (`iphone`, `tv`) is only in its layer, not in the whole icon (layer -1).
SIM_SYMBOL_API void sim_symbol_visit(const SimSymbol *, int32_t layer, SimSymbolVisitor, void *user);

// A variable value from 0 to 1, as in Image(systemName: "wifi", variableValue: 0.5). Afterwards sim_symbol_visit leaves out the
// parts that are off, and sim_symbol_visit_off visits only those: draw them in the same colour at SIM_SYMBOL_OFF_OPACITY.
#define SIM_SYMBOL_OFF_OPACITY 0.3
SIM_SYMBOL_API void sim_symbol_set_value(SimSymbol *, double value);
SIM_SYMBOL_API void sim_symbol_visit_off(const SimSymbol *, int32_t layer, SimSymbolVisitor, void *user);

// Which palette colour a layer takes: 0, 1 or 2 for the first, second or third. With two colours the third is the second.
// Hierarchical rendering uses the tint at 100%, 50% and 25%. A solid shape behind a mark takes the third.
SIM_SYMBOL_API int32_t sim_symbol_layer_level(const SimSymbol *, int32_t layer);

typedef struct {
    // UIImage.alignmentRectInsets, before rounding. The rectangle is one text line high, so top and bottom are often negative.
    // Left and right are nonzero where a badge sticks out.
    double top, left, bottom, right;
    // The drawn part, inside the image. Apple's accessibility frame for an image in SwiftUI is about this rectangle.
    double ink_x, ink_y, ink_width, ink_height;
} SimSymbolLayout;
// SwiftUI's size for Image(systemName:) is (width - left - right) x height, measured on iOS 27.2. The image is drawn
// `left` points before that rectangle's leading edge, and its text baseline is height - baseline below the top.
// `point_size` is the one given to sim_symbol_lookup.
SIM_SYMBOL_API SimSymbolLayout sim_symbol_layout(const SimSymbol *, double point_size);

// The pieces that symbol effects move one by one: the layers, and in them the parts that a variable value turns on.
// Drawn in this order, or together in one even-odd path if they share a colour, they make the whole icon.
// `colored`: the layers have colours of their own, so screens (`iphone`, `tv`) are drawn too.
#define SIM_SYMBOL_MOST_PIECES 16
typedef struct { int32_t layer, step; } SimSymbolPiece;  // step: as in variable_steps, from 1; 0 for a piece that is always on
SIM_SYMBOL_API int32_t sim_symbol_piece_count(const SimSymbol *, bool colored);
SIM_SYMBOL_API SimSymbolPiece sim_symbol_piece(const SimSymbol *, bool colored, int32_t index);
SIM_SYMBOL_API void sim_symbol_visit_piece(const SimSymbol *, bool colored, int32_t index, SimSymbolVisitor, void *user);

// Symbol effects (.symbolEffect, addSymbolEffect). Timing, sizes and fading are measured from clips of Apple's simulator, which
// are the same on iOS 18.0 and 27.2. An effect says where each piece is at a time; how that gets on the screen is up to the caller.
typedef enum {
    SIM_EFFECT_APPEAR, SIM_EFFECT_DISAPPEAR, SIM_EFFECT_BOUNCE, SIM_EFFECT_BREATHE, SIM_EFFECT_PULSE, SIM_EFFECT_ROTATE,
    SIM_EFFECT_SCALE, SIM_EFFECT_WIGGLE, SIM_EFFECT_VARIABLE_COLOR, SIM_EFFECT_DRAW_ON, SIM_EFFECT_DRAW_OFF
} SimSymbolEffectKind;
typedef enum {
    SIM_EFFECT_ANY_WAY, SIM_EFFECT_UP, SIM_EFFECT_DOWN, SIM_EFFECT_LEFT, SIM_EFFECT_RIGHT, SIM_EFFECT_CLOCKWISE,
    SIM_EFFECT_COUNTERCLOCKWISE, SIM_EFFECT_ANGLE
} SimSymbolEffectDirection;
typedef enum { SIM_EFFECT_BY_LAYER, SIM_EFFECT_WHOLE_SYMBOL, SIM_EFFECT_ONE_BY_ONE } SimSymbolEffectScope;
typedef struct {
    SimSymbolEffectKind kind;
    SimSymbolEffectDirection direction;
    SimSymbolEffectScope scope;
    double angle;        // in degrees, for SIM_EFFECT_ANGLE
    double speed;        // 1 is normal, and so is 0
    int32_t count;       // how often it plays; 0: until it is stopped
    double delay;        // seconds between two plays; negative for the effect's own
    bool plain;          // breathe: without fading
    bool cumulative, reverses, hides_inactive;  // variable color
} SimSymbolEffect;
typedef struct {
    double a, b, c, d, x, y;  // as in CGAffineTransform, in the points of the image
    double opacity;
    double drawn;        // how much of its line is there, from 0 to 1. Pieces that aren't lines fade and grow instead
    bool from_end;       // which end of the line is there
    bool ignores_value;  // variable color decides which parts are lit, and not the symbol's variable value
} SimSymbolMotion;
SIM_SYMBOL_API void sim_symbol_rest(SimSymbolMotion *motions, int32_t count);
// Adds what an effect does `time` seconds after its start to `motions`, one for each piece. `stopped` is the time at which it was
// switched off, or negative. Returns whether anything will still change by itself. Effects that hold a look, such as
// disappear and scale, keep it until they are stopped. While draw on is active, the symbol waits hidden, and stopping draws it.
SIM_SYMBOL_API bool sim_symbol_effect_at(const SimSymbol *, bool colored, const SimSymbolEffect *, double time, double stopped, SimSymbolMotion *motions);

typedef enum { SIM_REPLACE_DOWN_UP, SIM_REPLACE_UP_UP, SIM_REPLACE_OFF_UP } SimSymbolReplaceStyle;
// One symbol replacing another: both have to be drawn, the old one first. `names`: the old and the new name; symbols that differ only
// in a badge or a slash keep the rest in place, unless `names` is NULL. Returns false once only the new one is left, at rest.
SIM_SYMBOL_API bool sim_symbol_replace_at(const SimSymbol *old, const SimSymbol *new_, bool colored, const char *const names[2],
                                          SimSymbolReplaceStyle, double speed, double time, SimSymbolMotion *old_motions, SimSymbolMotion *new_motions);

// A piece where a motion puts it, without its opacity.
SIM_SYMBOL_API void sim_symbol_visit_moving(const SimSymbol *, bool colored, int32_t index, const SimSymbolMotion *, SimSymbolVisitor, void *user);
// What the variable value leaves off in that piece. Draw it in the same colour at SIM_SYMBOL_OFF_OPACITY.
SIM_SYMBOL_API void sim_symbol_visit_moving_off(const SimSymbol *, bool colored, int32_t index, const SimSymbolMotion *, SimSymbolVisitor, void *user);
// The middle of what a piece draws, at rest.
SIM_SYMBOL_API SimSymbolPoint sim_symbol_piece_middle(const SimSymbol *, bool colored, int32_t index);
// How long the line is that a piece consists of, in ems and in the direction it is drawn, or 0 if it isn't a line.
SIM_SYMBOL_API double sim_symbol_line_length(const SimSymbol *, bool colored, int32_t index);
// Whether pieces are cut out of others, as the sign in `plus.circle.fill`: in one colour they have to be in one even-odd path.
SIM_SYMBOL_API bool sim_symbol_is_cut(const SimSymbol *);
// Whether the parts that a value fills are sheets of the same width above each other, as in `square.stack.3d.up`.
SIM_SYMBOL_API bool sim_symbol_is_stack(const SimSymbol *);

// Every listed name, in byte order; NULL past the end. Names ending in .circle and so on also work without being listed.
SIM_SYMBOL_API const char *sim_symbol_name_at(int32_t index);

#if defined(__cplusplus)
}
#endif
#endif  // SIMSYMBOLS_H
