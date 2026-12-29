// Lays out and draws text samples for scripts/compare-text.py. Reads one sample per line, as tab-separated key=value
// fields with \n and \t escaped, and prints its size and lines. Usage: simrender_text <png> < samples
#include "simrender.h"

#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static void unescape(char *s) {
    char *o = s;
    for (; *s; s++) {
        if (*s == '\\' && s[1]) { s++; *o++ = *s == 'n' ? '\n' : *s == 't' ? '\t' : *s; }
        else *o++ = *s;
    }
    *o = 0;
}
static void write_bytes(void *f, const void *d, size_t n) { fwrite(d, 1, n, (FILE *)f); }
static bool to_file(SrImage *i, const char *path) {
    FILE *f = fopen(path, "wb");
    bool ok = f && sr_image_encode(i, -1, write_bytes, f);
    if (f) fclose(f);
    return ok;
}

int main(int argc, char **argv) {
    static char line[16384];
    SrContext *c = argc > 1 ? sr_context_create_bitmap(1179, 2556, 3) : NULL;
    sr_context_set_fill_color(c, (SrColor){1, 1, 1, 1});
    sr_context_fill_rect(c, sr_rect(0, 0, 393, 852));
    while (fgets(line, sizeof line, stdin)) {
        line[strcspn(line, "\n")] = 0;
        double size = 17, weight = 400, hyphens = 0;
        const char *text = "", *name = "";
        SrParagraphStyle p = sr_paragraph_style_default();
        SrParagraphFormat f = sr_paragraph_format_default();
        SrTabStop tabs[16];
        SrRect at = {{0, 0}, {-1, 0}};
        p.align = SR_ALIGN_NATURAL;
        f.align = SR_ALIGN_NATURAL;
        for (char *save, *k = strtok_r(line, "\t", &save); k; k = strtok_r(NULL, "\t", &save)) {
            char *v = strchr(k, '=');
            if (!v) return 1;
            *v++ = 0;
            double n = atof(v);
#define KEY(x) (!strcmp(k, x))
            if KEY("name") name = v;
            else if KEY("text") { unescape(v); text = v; }
            else if KEY("size") size = n;
            else if KEY("weight") weight = n;
            else if KEY("width") p.max_width = n;
            else if KEY("lines") p.max_lines = (int)n;
            else if KEY("break") p.line_break = (SrLineBreak)n;
            else if KEY("align") f.align = (SrTextAlign)n;
            else if KEY("direction") f.direction = (SrTextDirection)n;
            else if KEY("first") f.first_line_indent = n;
            else if KEY("head") f.head_indent = n;
            else if KEY("tail") f.tail_indent = n;
            else if KEY("spacing") f.line_spacing = n;
            else if KEY("multiple") f.line_height_multiple = n;
            else if KEY("min") f.min_line_height = n;
            else if KEY("max") f.max_line_height = n;
            else if KEY("after") f.paragraph_spacing = n;
            else if KEY("before") f.paragraph_spacing_before = n;
            else if KEY("hyphens") hyphens = n;
            else if KEY("tab") { if (f.tab_count < 16) tabs[f.tab_count++] = (SrTabStop){n, strchr(v, 'r') ? SR_ALIGN_RIGHT : SR_ALIGN_LEFT}; }
            else if KEY("at") sscanf(v, "%lf,%lf,%lf,%lf", &at.origin.x, &at.origin.y, &at.size.width, &at.size.height);
            else return 1;
        }
        f.tabs = tabs;
        SrTextAttributes a = sr_text_attributes_default();
        SrFont *font = sr_font_create("system", size, weight, false);
        a.font = font;
        SrText *t = sr_text_create();
        sr_text_append(t, text, strlen(text), &a);
        sr_text_set_paragraph_format(t, (SrRange){0, sr_text_length(t)}, &f);
        if (hyphens > 0) sr_text_set_hyphenation(t, (SrRange){0, sr_text_length(t)}, hyphens);
        SrTextLayout *l = sr_text_layout_create(t, &p);
        SrSize z = sr_text_layout_size(l);
        // Like a label, count the space at which a line wraps.
        double wide = sr_text_layout_width_with_spaces(l);
        printf("%s\t%.3f\t%.3f", name, p.max_width > 0 && wide > p.max_width ? p.max_width : wide, z.height);
        SrTextLine n;
        for (int i = 0; sr_text_layout_line(l, i, &n); i++)
            printf("\t%lld,%lld,%.3f,%.3f,%.3f,%.3f,%.3f", (long long)n.range.location, (long long)n.range.length, n.rect.origin.x, n.rect.origin.y, n.rect.size.width, n.rect.size.height, n.baseline);
        printf("\n");
        if (c && at.size.width >= 0) {
            sr_context_set_fill_color(c, (SrColor){0.94, 0.94, 0.94, 1});
            sr_context_fill_rect(c, at);
            sr_context_draw_text(c, l, at.origin);
        }
        sr_release(l); sr_release(t); sr_release(font);
    }
    if (!c) return 0;
    SrImage *i = sr_context_copy_image(c);
    bool ok = to_file(i, argv[1]);
    sr_release(i); sr_release(c);
    return ok ? 0 : 1;
}
