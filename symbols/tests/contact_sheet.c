// Draws icons to PNG sheets with the renderer, for checking by eye.
//   contact_sheet <out.png> <columns> <weight> <mode: mono|palette|hierarchical|a variable value, such as 0.5> <name>...   ("-" reads names from stdin)
#include "simsymbols_simrender.h"

#include <stdio.h>
#include <stdlib.h>
#include <string.h>

int main(int argc, char **argv) {
    if (argc < 6) return 2;
    static char storage[4000][80];
    const char *names[4000];
    int count = 0;
    if (!strcmp(argv[5], "-")) {
        while (count < 4000 && scanf("%79s", storage[count]) == 1) { names[count] = storage[count]; count++; }
    } else {
        for (int i = 5; i < argc; i++) names[count++] = argv[i];
    }
    int columns = atoi(argv[2]), rows = (count + columns - 1) / columns;
    const double cell_w = 92, cell_h = 66;
    SrContext *context = sr_context_create_recording(sr_size(columns * cell_w, rows * cell_h));
    for (int i = 0; i < count; i++) {
        double x = (i % columns) * cell_w, y = (i / columns) * cell_h;
        SimSymbol s;
        SimSymbolMatch match = sim_symbol_lookup(names[i], 30, atoi(argv[3]), SIM_SYMBOL_MEDIUM, &s);
        if (getenv("SIM_IOS")) sim_symbols_set_ios_version(atoi(getenv("SIM_IOS")));
        sim_symbol_lookup(names[i], 30, atoi(argv[3]), SIM_SYMBOL_MEDIUM, &s);
        bool valued = argv[4][0] >= '0' && argv[4][0] <= '9';
        if (valued) sim_symbol_set_value(&s, atof(argv[4]));
        SrColor blue = sr_rgba(0, 0.45, 1, 1), ink = sr_rgba(0.1, 0.1, 0.12, 1), red = sr_rgba(0.9, 0.2, 0.2, 1);
        SrColor palette[3] = {sr_rgba(0.95, 0.5, 0, 1), blue, sr_rgba(0.1, 0.6, 0.3, 1)}, faded[3] = {blue, sr_rgba(0, 0.45, 1, 0.5), sr_rgba(0, 0.45, 1, 0.25)};
        const SrColor *colors = argv[4][0] == 'p' ? palette : argv[4][0] == 'h' ? faded : match == SIM_SYMBOL_MISSING ? &red : &ink;
        sr_context_save(context);
        sr_context_translate(context, x + (cell_w - s.width) / 2, y + 26 - s.height / 2);
        sim_symbol_draw(context, &s, colors, argv[4][0] == 'm' || valued ? 1 : 3);
        sr_context_restore(context);

        SrTextAttributes attributes = sr_text_attributes_default();
        SrFont *font = sr_font_create("system", 7, 400, false);
        attributes.font = font;
        attributes.color = match == SIM_SYMBOL_STAND_IN ? sr_rgba(0.8, 0.45, 0, 1) : sr_rgba(0.35, 0.35, 0.4, 1);
        SrText *text = sr_text_create();
        sr_text_append(text, names[i], strlen(names[i]), &attributes);
        SrParagraphStyle paragraph = sr_paragraph_style_default();
        paragraph.max_width = cell_w - 4;
        SrTextLayout *layout = sr_text_layout_create(text, &paragraph);
        sr_context_draw_text(context, layout, sr_point(x + 2, y + 48));
        sr_release(layout);
        sr_release(text);
        sr_release(font);
    }
    SrPicture *picture = sr_context_finish_recording(context);
    SrSurface *surface = sr_surface_create(columns * cell_w, rows * cell_h, 2);
    SrLayer *root = sr_layer_create(SR_LAYER_PLAIN);
    sr_layer_set_frame(root, sr_rect(0, 0, columns * cell_w, rows * cell_h));
    sr_layer_set_picture(root, picture);
    sr_surface_render(surface, root, 0, sr_rgba(1, 1, 1, 1));
    if (!sr_surface_write_png(surface, argv[1])) return 1;
    return 0;
}
