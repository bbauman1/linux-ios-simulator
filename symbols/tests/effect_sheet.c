// Draws symbol effects as strips, one row for each effect and one column for each time: effect_sheet out.png <seconds> <row>...
// Rows: once, loop, change or draw, as in test-apps/25-effects-swiftui, then the number of the cell: once:0
#include "simsymbols_simrender.h"

#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static SimSymbolEffect of(SimSymbolEffectKind kind, int32_t count) { return (SimSymbolEffect){.kind = kind, .count = count, .delay = -1}; }

int main(int argc, char **argv) {
    if (argc < 4) return 2;
    enum { COLUMNS = 12, W = 74, H = 74 };
    const double last = atof(argv[2]);
    SrContext *context = sr_context_create_recording(sr_size(COLUMNS * W, (argc - 3) * H));
    for (int row = 3; row < argc; row++) {
        const char page = argv[row][0];
        const int cell = atoi(strchr(argv[row], ':') + 1);
        const char *name = "square.fill", *next = NULL;
        SimSymbolEffect e = of(SIM_EFFECT_BOUNCE, 1);
        SimSymbolReplaceStyle style = SIM_REPLACE_DOWN_UP;
        if (page == 'o') {
            static const SimSymbolEffectKind kinds[] = {2, 2, 2, 2, 7, 7, 7, 7, 5, 5, 3, 4};
            e.kind = kinds[cell];
            if (cell == 2 || cell == 3) name = "square.stack.3d.up.fill";
            if (cell == 3) e.scope = SIM_EFFECT_WHOLE_SYMBOL;
            if (cell == 1) e.direction = SIM_EFFECT_DOWN;
            if (cell == 5) e.direction = SIM_EFFECT_LEFT;
            if (cell == 6) e.direction = SIM_EFFECT_CLOCKWISE;
            if (cell == 7) { e.direction = SIM_EFFECT_ANGLE; e.angle = 30; }
            if (cell == 9) e.direction = SIM_EFFECT_COUNTERCLOCKWISE;
        } else if (page == 'l') {
            static const SimSymbolEffectKind kinds[] = {8, 8, 8, 8, 4, 3, 3, 5, 6, 6, 2, 7};
            e = of(kinds[cell], cell >= 10 ? 2 : 0);
            if (cell < 4) name = "wifi";
            e.cumulative = cell == 1 || cell == 3; e.reverses = cell == 2; e.hides_inactive = cell == 3;
            e.plain = cell == 6;
            if (cell == 9) e.direction = SIM_EFFECT_DOWN;
            if (cell == 10) e.delay = 0.5;
        } else if (page == 'c') {
            static const char *const pairs[12][2] = {{"square.fill", "circle.fill"}, {"square.fill", "circle.fill"}, {"square.fill", "circle.fill"},
                {"play.fill", "pause.fill"}, {"bell", "bell.slash"}, {"person.badge.minus", "person.badge.plus"}, {"square.fill"}, {"square.fill"},
                {"square.stack.3d.up.fill"}, {"square.fill"}, {"square.stack.3d.up.fill"}, {"bell.slash", "bell"}};
            name = pairs[cell][0]; next = pairs[cell][1];
            style = cell == 1 ? SIM_REPLACE_UP_UP : cell == 2 ? SIM_REPLACE_OFF_UP : SIM_REPLACE_DOWN_UP;
            e.kind = cell >= 9 ? SIM_EFFECT_APPEAR : SIM_EFFECT_DISAPPEAR;
            if (cell == 7) e.direction = SIM_EFFECT_UP;
            if (cell == 8) e.scope = SIM_EFFECT_WHOLE_SYMBOL;
        } else {
            static const char *const names[] = {"square", "wifi", "wifi", "wifi", "square", "square", "wifi", "wifi", "checkmark.circle", "arrow.right", "heart.fill", "wifi", "plus", "arrow.up", "arrow.up.right", "chevron.right", "arrow.left", "arrow.down.left", "arrow.uturn.left", "arrow.clockwise", "arrow.counterclockwise", "arrow.turn.down.right", "arrow.uturn.right.circle", "arrow.triangle.turn.up.right.diamond", "arrowshape.turn.up.left", "arrow.2.circlepath", "arrow.up.to.line", "arrow.right.circle", "checkmark", "xmark", "return", "arrow.up.left.and.arrow.down.right", "lasso", "scribble"};
            name = names[cell];
            e.kind = cell < 4 || (cell > 7 && cell != 11) ? SIM_EFFECT_DRAW_ON : SIM_EFFECT_DRAW_OFF;
            e.scope = cell == 2 || cell == 11 ? SIM_EFFECT_ONE_BY_ONE : cell == 3 || cell == 7 ? SIM_EFFECT_WHOLE_SYMBOL : SIM_EFFECT_BY_LAYER;
            e.reverses = cell == 5;
        }
        SimSymbol s, n;
        const SrColor black = {0, 0, 0, 1};
        if (sim_symbol_lookup(name, 52, 4, SIM_SYMBOL_MEDIUM, &s) == SIM_SYMBOL_MISSING) printf("no %s\n", name);
        if (next) sim_symbol_lookup(next, 52, 4, SIM_SYMBOL_MEDIUM, &n);
        for (int column = 0; column < COLUMNS; column++) {
            const double t = last * column / (COLUMNS - 1);
            SimSymbolMotion a[SIM_SYMBOL_MOST_PIECES], b[SIM_SYMBOL_MOST_PIECES];
            sim_symbol_rest(a, SIM_SYMBOL_MOST_PIECES);
            sr_context_save(context);
            sr_context_translate(context, column * W + W / 2.0, (row - 3) * H + H / 2.0);
            if (next) {
                const char *const both[2] = {name, next};
                sim_symbol_replace_at(&s, &n, false, both, style, 1, t, a, b);
                sr_context_translate(context, -n.width / 2, -n.height / 2);
                sim_symbol_draw_moving(context, &n, &black, 1, b);
                sr_context_translate(context, (n.width - s.width) / 2, (n.height - s.height) / 2);
            } else {
                sim_symbol_effect_at(&s, false, &e, e.kind == SIM_EFFECT_DRAW_ON ? 10 + t : t, e.kind == SIM_EFFECT_DRAW_ON ? 10 : -1, a);
                sr_context_translate(context, -s.width / 2, -s.height / 2);
            }
            sim_symbol_draw_moving(context, &s, &black, 1, a);
            sr_context_restore(context);
        }
    }
    SrPicture *picture = sr_context_finish_recording(context);
    SrSurface *surface = sr_surface_create(COLUMNS * W, (argc - 3) * H, 2);
    SrLayer *root = sr_layer_create(SR_LAYER_PLAIN);
    sr_layer_set_frame(root, sr_rect(0, 0, COLUMNS * W, (argc - 3) * H));
    sr_layer_set_picture(root, picture);
    sr_surface_render(surface, root, 0, sr_rgba(1, 1, 1, 1));
    return sr_surface_write_png(surface, argv[1]) ? 0 : 1;
}
