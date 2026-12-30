// Draws SimSymbols icons with the renderer. Header only, so libsimsymbols itself does not link to SimRender.
#ifndef SIMSYMBOLS_SIMRENDER_H
#define SIMSYMBOLS_SIMRENDER_H

#include "simrender.h"
#include "simsymbols.h"

static inline void sim_symbol_add_element_(void *path, int32_t element, const SimSymbolPoint *p) {
    switch (element) {
        case 0: sr_path_move((SrPath *)path, p[0].x, p[0].y); break;
        case 1: sr_path_line((SrPath *)path, p[0].x, p[0].y); break;
        case 2: sr_path_quad((SrPath *)path, p[0].x, p[0].y, p[1].x, p[1].y); break;
        case 3: sr_path_cubic((SrPath *)path, p[0].x, p[0].y, p[1].x, p[1].y, p[2].x, p[2].y); break;
        default: sr_path_close((SrPath *)path); break;
    }
}

// The outline of one layer, or of the whole icon for layer -1. Fill it even-odd, or nonzero if the symbol says so. Returns +1.
static inline SrPath *sim_symbol_create_path(const SimSymbol *symbol, int32_t layer) {
    SrPath *path = sr_path_create();
    sim_symbol_visit(symbol, layer, sim_symbol_add_element_, path);
    return path;
}

static inline void sim_symbol_fill_(SrContext *context, const SimSymbol *symbol, SrPath *path, SrColor color) {
    sr_context_save(context);
    sr_context_set_fill_color(context, color);
    sr_context_draw_path(context, path, symbol->nonzero ? SR_DRAW_FILL : SR_DRAW_FILL | SR_DRAW_EVEN_ODD);
    sr_context_restore(context);
    sr_release(path);
}

// Draws the icon with its top-left at the context's origin. One colour: monochrome.
// More colours: palette, front layer first; the last colour is used for any further layers.
// For hierarchical rendering pass the tint, then the tint at 50% and at 25% opacity.
static inline void sim_symbol_draw(SrContext *context, const SimSymbol *symbol, const SrColor *colors, int32_t color_count) {
    if (color_count < 1) return;
    bool whole = color_count == 1 || symbol->layer_count == 1;
    for (int32_t layer = whole ? -1 : symbol->layer_count - 1; layer >= (whole ? -1 : 0); layer--) {
        SrColor color = colors[whole ? 0 : sim_symbol_layer_level(symbol, layer) < color_count ? sim_symbol_layer_level(symbol, layer) : color_count - 1];
        sim_symbol_fill_(context, symbol, sim_symbol_create_path(symbol, layer), color);
        if (!symbol->variable_steps) continue;
        SrPath *off = sr_path_create();  // what a variable value turned off; empty without one
        sim_symbol_visit_off(symbol, layer, sim_symbol_add_element_, off);
        color.a *= SIM_SYMBOL_OFF_OPACITY;
        sim_symbol_fill_(context, symbol, off, color);
    }
}

// Draws the icon where symbol effects put its pieces: `motions` has one for each piece, counted with `colored` = color_count > 1.
static inline void sim_symbol_draw_moving(SrContext *context, const SimSymbol *symbol, const SrColor *colors, int32_t color_count, const SimSymbolMotion *motions) {
    if (color_count < 1) return;
    const bool colored = color_count > 1;
    const int32_t count = sim_symbol_piece_count(symbol, colored);
    const bool joined = !colored && count > 1 && sim_symbol_is_cut(symbol);
    SrPath *all = joined ? sr_path_create() : NULL;
    SrColor first = colors[0];
    for (int32_t i = 0; i < count; i++) {
        if (motions[i].opacity <= 0 || motions[i].drawn <= 0) continue;
        int32_t level = colored ? sim_symbol_layer_level(symbol, sim_symbol_piece(symbol, colored, i).layer) : 0;
        SrColor color = colors[level < color_count ? level : color_count - 1];
        color.a *= motions[i].opacity;
        if (symbol->variable_steps) {  // what a variable value turned off
            SrPath *off = sr_path_create();
            sim_symbol_visit_moving_off(symbol, colored, i, &motions[i], sim_symbol_add_element_, off);
            SrColor faint = color;
            faint.a *= SIM_SYMBOL_OFF_OPACITY;
            sim_symbol_fill_(context, symbol, off, faint);
        }
        if (joined) {
            sim_symbol_visit_moving(symbol, colored, i, &motions[i], sim_symbol_add_element_, all);
            first.a = colors[0].a * motions[i].opacity;
            continue;
        }
        SrPath *path = sr_path_create();
        sim_symbol_visit_moving(symbol, colored, i, &motions[i], sim_symbol_add_element_, path);
        sim_symbol_fill_(context, symbol, path, color);
    }
    if (joined) sim_symbol_fill_(context, symbol, all, first);
}

#endif  // SIMSYMBOLS_SIMRENDER_H
