// Draws a picture seen through a system material, to compare with Apple's:
// simrender_material <kind 0-5> <light|dark> <in.png> <out.png> <x y width height, in points>...
#include "simrender.h"

#include <stdio.h>
#include <stdlib.h>
#include <string.h>

int main(int argc, char **argv) {
    if (argc < 9) return 2;
    FILE *f = fopen(argv[3], "rb");
    size_t cap = 1 << 25, n = 0;
    char *buf = malloc(cap);
    if (f) { n = fread(buf, 1, cap, f); fclose(f); }
    SrImage *i = sr_image_create_encoded(buf, n, 3);
    if (!i) return 1;
    SrSize size = sr_image_size(i);
    SrContext *c = sr_context_create_recording(size);
    sr_context_draw_image(c, i, sr_rect(0, 0, size.width, size.height));
    SrMaterial m = sr_material_system((SrMaterialKind)atoi(argv[1]), !strcmp(argv[2], "dark"));
    for (int a = 5; a + 3 < argc; a += 4) {
        SrPath *p = sr_path_create();
        sr_path_add_rect(p, sr_rect(atof(argv[a]), atof(argv[a + 1]), atof(argv[a + 2]), atof(argv[a + 3])));
        sr_context_fill_material(c, p, false, &m, 1);
        sr_release(p);
    }
    SrPicture *p = sr_context_finish_recording(c);
    SrLayer *l = sr_layer_create(SR_LAYER_PLAIN);
    sr_layer_set_frame(l, sr_rect(0, 0, size.width, size.height));
    sr_layer_set_picture(l, p);
    SrSurface *s = sr_surface_create((int)(size.width + 0.5), (int)(size.height + 0.5), 3);
    sr_surface_render(s, l, 0, sr_rgba(1, 1, 1, 1));
    return sr_surface_write_png(s, argv[4]) ? 0 : 1;
}
