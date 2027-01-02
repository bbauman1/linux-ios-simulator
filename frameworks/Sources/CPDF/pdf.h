// PDFium, for CoreGraphics and PDFKit. It isn't safe to use from two threads, so everything here takes one lock.
// Rectangles are left, bottom, right, top in the page's own space, where y goes up. Text is UTF-16. Without
// libpdfium.so next to this library, documents don't open.
#pragma once
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
typedef struct sim_pdf sim_pdf;
typedef struct sim_pdf_page sim_pdf_page;
typedef struct sim_pdf_annot sim_pdf_annot;
typedef struct { double a, b, c, d, tx, ty; } sim_pdf_matrix;

/// The bytes are copied. error: 0 fine, 3 not a PDF, 4 needs a password, others as PDFium numbers them
sim_pdf *sim_pdf_open(const void *bytes, size_t count, const char *password, int *error);
sim_pdf *sim_pdf_new(void);
void sim_pdf_close(sim_pdf *);  // close its pages first
int sim_pdf_count(sim_pdf *);
uint32_t sim_pdf_permissions(sim_pdf *);
bool sim_pdf_is_encrypted(sim_pdf *);
int sim_pdf_version(sim_pdf *);  // 17 for 1.7
size_t sim_pdf_info(sim_pdf *, const char *key, uint16_t *out, size_t room);  // how many units there are
bool sim_pdf_save(sim_pdf *, void *context, void (*write)(void *context, const void *bytes, size_t count));
/// The same without a password, for reading its objects
bool sim_pdf_save_plain(sim_pdf *, void *context, void (*write)(void *context, const void *bytes, size_t count));
size_t sim_pdf_identifier(sim_pdf *, int which, uint8_t *out, size_t room);  // 0 stays, 1 changes with the file
/// What a stream with the Flate filter holds, for free(). NULL if there is nothing to read; as much as there is if it ends too soon.
size_t sim_pdf_inflate(const uint8_t *bytes, size_t count, uint8_t **out);
bool sim_pdf_import(sim_pdf *to, sim_pdf *from, int page, int at);
void sim_pdf_remove(sim_pdf *, int page);

sim_pdf_page *sim_pdf_page_load(sim_pdf *, int index);
/// An empty page, or one that a picture fills: BGRA, not premultiplied
sim_pdf_page *sim_pdf_page_new(sim_pdf *, int at, double width, double height, const uint8_t *pixels, int pixel_width, int pixel_height);
void sim_pdf_page_close(sim_pdf_page *);
/// 0 media, 1 crop, 2 bleed, 3 trim, 4 art: false when the page itself doesn't say. 5 is what a reader shows, always known.
bool sim_pdf_page_box(sim_pdf_page *, int kind, double out[4]);
void sim_pdf_page_set_box(sim_pdf_page *, int kind, const double box[4]);
int sim_pdf_page_rotation(sim_pdf_page *);  // quarter turns clockwise
void sim_pdf_page_set_rotation(sim_pdf_page *, int);
/// Draws into premultiplied BGRA whose first row is the top one. The matrix takes the page's space to pixels, y down.
bool sim_pdf_page_draw(sim_pdf_page *, uint8_t *pixels, int width, int height, int row, sim_pdf_matrix, bool annotations);

int sim_pdf_text_count(sim_pdf_page *);  // characters, which are UTF-16 units here
size_t sim_pdf_text(sim_pdf_page *, uint16_t *out, size_t room);
bool sim_pdf_text_box(sim_pdf_page *, int index, double out[4]);
int sim_pdf_text_at(sim_pdf_page *, double x, double y, double tolerance);  // -1 for none
/// Links that are only written as text
int sim_pdf_web_links(sim_pdf_page *, void *context, void (*found)(void *context, const uint16_t *url, size_t count, int first, int length));

int sim_pdf_annot_count(sim_pdf_page *);
sim_pdf_annot *sim_pdf_annot_get(sim_pdf_page *, int index);
sim_pdf_annot *sim_pdf_annot_add(sim_pdf_page *, int kind);
void sim_pdf_annot_remove(sim_pdf_page *, int index);
void sim_pdf_annot_close(sim_pdf_annot *);
int sim_pdf_annot_kind(sim_pdf_annot *);  // PDFium's FPDF_ANNOT_ numbers
bool sim_pdf_annot_rect(sim_pdf_annot *, double out[4]);
void sim_pdf_annot_set_rect(sim_pdf_annot *, const double[4]);
bool sim_pdf_annot_color(sim_pdf_annot *, bool interior, uint32_t rgba[4]);
void sim_pdf_annot_set_color(sim_pdf_annot *, bool interior, const uint32_t rgba[4]);
size_t sim_pdf_annot_text(sim_pdf_annot *, const char *key, uint16_t *out, size_t room);
void sim_pdf_annot_set_text(sim_pdf_annot *, const char *key, const uint16_t *zero_terminated);
int sim_pdf_annot_quads(sim_pdf_annot *);
bool sim_pdf_annot_quad(sim_pdf_annot *, int index, double out[8]);
void sim_pdf_annot_add_quad(sim_pdf_annot *, const double[8]);
void sim_pdf_annot_add_stroke(sim_pdf_annot *, const double *xy, int points);
int sim_pdf_annot_strokes(sim_pdf_annot *);
int sim_pdf_annot_stroke(sim_pdf_annot *, int index, double *xy, int points);  // how many points there are
void sim_pdf_annot_set_width(sim_pdf_annot *, double);
double sim_pdf_annot_width(sim_pdf_annot *);
/// A link's target: the page, or -1 and an address in UTF-8
size_t sim_pdf_annot_link(sim_pdf_annot *, int *page, char *out, size_t room);
void sim_pdf_annot_set_link(sim_pdf_annot *, const char *address);

/// The outline. NULL as the parent gives the first of the top level.
const void *sim_pdf_outline_child(sim_pdf *, const void *parent);
const void *sim_pdf_outline_next(sim_pdf *, const void *item);
size_t sim_pdf_outline_title(sim_pdf *, const void *item, uint16_t *out, size_t room);
int sim_pdf_outline_page(sim_pdf *, const void *item, double point[2]);  // -1 for none; the point is NaN where it doesn't say
