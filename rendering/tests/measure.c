// Reads "size weight text" lines and prints each text's width in the system font.
#include "simrender.h"

#include <stdio.h>
#include <string.h>

int main(void) {
    char line[1024];
    while (fgets(line, sizeof line, stdin)) {
        double size, weight;
        int at = 0;
        line[strcspn(line, "\n")] = 0;
        if (sscanf(line, "%lf %lf %n", &size, &weight, &at) < 2) return 1;
        SrTextAttributes a = sr_text_attributes_default();
        SrFont *f = sr_font_create("system", size, weight, false);
        a.font = f;
        SrText *t = sr_text_create();
        sr_text_append(t, line + at, strlen(line + at), &a);
        SrTextLayout *l = sr_text_layout_create(t, NULL);
        printf("%.6f\n", sr_text_layout_size(l).width);
        sr_release(l); sr_release(t); sr_release(f);
    }
    return 0;
}
