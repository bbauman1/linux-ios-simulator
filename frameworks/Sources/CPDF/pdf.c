#include <zlib.h>
#include "pdf.h"
#include <dlfcn.h>
#include <fpdf_annot.h>
#include <fpdf_doc.h>
#include <fpdf_edit.h>
#include <fpdf_ppo.h>
#include <fpdf_save.h>
#include <fpdf_text.h>
#include <fpdf_transformpage.h>
#include <fpdfview.h>
#include <math.h>
#include <pthread.h>
#include <stdlib.h>
#include <string.h>

// PDFium is 8 MB, so it is only loaded by the first document.
#define ALL(X) X(FPDF_InitLibraryWithConfig) X(FPDF_LoadMemDocument64) X(FPDF_GetLastError) X(FPDF_CloseDocument) X(FPDF_GetPageCount) \
  X(FPDF_GetDocPermissions) X(FPDF_GetSecurityHandlerRevision) X(FPDF_GetFileVersion) X(FPDF_GetMetaText) X(FPDF_SaveAsCopy) \
  X(FPDF_ImportPagesByIndex) X(FPDF_CreateNewDocument) X(FPDFPage_New) X(FPDFPage_Delete) X(FPDF_LoadPage) X(FPDF_ClosePage) \
  X(FPDFPageObj_NewImageObj) X(FPDFImageObj_SetBitmap) X(FPDFImageObj_SetMatrix) X(FPDFPage_InsertObject) X(FPDFPage_GenerateContent) \
  X(FPDFBitmap_CreateEx) X(FPDFBitmap_Destroy) X(FPDF_RenderPageBitmapWithMatrix) X(FPDF_GetPageWidthF) X(FPDF_GetPageHeightF) \
  X(FPDFPage_GetRotation) X(FPDFPage_SetRotation) X(FPDFPage_GetMediaBox) X(FPDFPage_GetCropBox) X(FPDFPage_GetBleedBox) \
  X(FPDFPage_GetTrimBox) X(FPDFPage_GetArtBox) X(FPDFPage_SetMediaBox) X(FPDFPage_SetCropBox) X(FPDFPage_SetBleedBox) \
  X(FPDFPage_SetTrimBox) X(FPDFPage_SetArtBox) X(FPDF_PageToDevice) X(FPDF_GetPageBoundingBox) X(FPDFText_LoadPage) X(FPDFText_ClosePage) X(FPDFText_CountChars) \
  X(FPDFText_GetText) X(FPDFText_GetUnicode) X(FPDFText_GetCharBox) X(FPDFText_GetCharIndexAtPos) X(FPDFLink_LoadWebLinks) \
  X(FPDFLink_CountWebLinks) X(FPDFLink_GetURL) X(FPDFLink_GetTextRange) X(FPDFLink_CloseWebLinks) X(FPDFPage_GetAnnotCount) \
  X(FPDFPage_GetAnnot) X(FPDFPage_CreateAnnot) X(FPDFPage_CloseAnnot) X(FPDFPage_RemoveAnnot) X(FPDFAnnot_GetSubtype) \
  X(FPDFAnnot_GetRect) X(FPDFAnnot_SetRect) X(FPDFAnnot_GetColor) X(FPDFAnnot_SetColor) X(FPDFAnnot_GetStringValue) \
  X(FPDFAnnot_SetStringValue) X(FPDFAnnot_CountAttachmentPoints) X(FPDFAnnot_GetAttachmentPoints) X(FPDFAnnot_AppendAttachmentPoints) \
  X(FPDFAnnot_AddInkStroke) X(FPDFAnnot_GetInkListCount) X(FPDFAnnot_GetInkListPath) X(FPDFAnnot_SetBorder) X(FPDFAnnot_GetBorder) X(FPDFAnnot_GetLink) X(FPDFAnnot_SetURI) X(FPDFLink_GetDest) \
  X(FPDFLink_GetAction) X(FPDFAction_GetURIPath) X(FPDFAction_GetDest) X(FPDFDest_GetDestPageIndex) X(FPDFDest_GetLocationInPage) \
  X(FPDFBookmark_GetFirstChild) X(FPDFBookmark_GetNextSibling) X(FPDFBookmark_GetTitle) X(FPDFBookmark_GetDest) X(FPDFBookmark_GetAction)
static struct {
#define X(name) __typeof__(name) *name;
  ALL(X)
#undef X
} f;
static bool works;
static pthread_mutex_t lock;
static pthread_once_t once = PTHREAD_ONCE_INIT;

static void load(void) {
  pthread_mutexattr_t recursive;
  pthread_mutexattr_init(&recursive); pthread_mutexattr_settype(&recursive, PTHREAD_MUTEX_RECURSIVE); pthread_mutex_init(&lock, &recursive);
  void *library = dlopen("libpdfium.so", RTLD_NOW | RTLD_LOCAL);
  if (!library) return;
#define X(name) if (!(f.name = (__typeof__(name) *)dlsym(library, #name))) return;
  ALL(X)
#undef X
  FPDF_LIBRARY_CONFIG config = {.version = 2};
  f.FPDF_InitLibraryWithConfig(&config);
  works = true;
}
static bool enter(void) { pthread_once(&once, load); pthread_mutex_lock(&lock); return works; }
static void leave(void) { pthread_mutex_unlock(&lock); }
static void unlock(int *unused) { (void)unused; leave(); }
// The rest of the function runs with the lock, and only if PDFium is there.
#define WORK(otherwise) __attribute__((cleanup(unlock))) int guard = 0; (void)guard; if (!enter()) return otherwise

struct sim_pdf { FPDF_DOCUMENT ref; void *bytes; };
struct sim_pdf_page { FPDF_PAGE ref; sim_pdf *document; FPDF_TEXTPAGE text; };
struct sim_pdf_annot { FPDF_ANNOTATION ref; sim_pdf *document; };

// MARK: Documents
sim_pdf *sim_pdf_open(const void *bytes, size_t count, const char *password, int *error) {
  *error = 3;
  WORK(NULL);
  void *copy = malloc(count + 1);
  memcpy(copy, bytes, count);
  FPDF_DOCUMENT ref = f.FPDF_LoadMemDocument64(copy, count, password);
  if (!ref) { *error = (int)f.FPDF_GetLastError(); free(copy); return NULL; }
  *error = 0;
  sim_pdf *d = calloc(1, sizeof *d);
  d->ref = ref; d->bytes = copy;
  return d;
}
sim_pdf *sim_pdf_new(void) {
  WORK(NULL);
  sim_pdf *d = calloc(1, sizeof *d);
  d->ref = f.FPDF_CreateNewDocument();
  return d;
}
void sim_pdf_close(sim_pdf *d) { WORK(); f.FPDF_CloseDocument(d->ref); free(d->bytes); free(d); }
int sim_pdf_count(sim_pdf *d) { WORK(0); return f.FPDF_GetPageCount(d->ref); }
uint32_t sim_pdf_permissions(sim_pdf *d) { WORK(0); return (uint32_t)f.FPDF_GetDocPermissions(d->ref); }
bool sim_pdf_is_encrypted(sim_pdf *d) { WORK(false); return f.FPDF_GetSecurityHandlerRevision(d->ref) != -1; }
int sim_pdf_version(sim_pdf *d) { WORK(0); int v = 0; return f.FPDF_GetFileVersion(d->ref, &v) ? v : 17; }
// PDFium counts bytes, and the zero at the end.
#define TEXT(call) unsigned long bytes = 0; { void *buffer = out; unsigned long size = room * 2; bytes = call; } return bytes < 2 ? 0 : bytes / 2 - 1
size_t sim_pdf_info(sim_pdf *d, const char *key, uint16_t *out, size_t room) { WORK(0); TEXT(f.FPDF_GetMetaText(d->ref, key, buffer, size)); }
struct writer { FPDF_FILEWRITE base; void *context; void (*write)(void *, const void *, size_t); };
static int write_block(struct FPDF_FILEWRITE_ *self, const void *data, unsigned long size) { struct writer *w = (struct writer *)self; w->write(w->context, data, size); return 1; }
bool sim_pdf_save(sim_pdf *d, void *context, void (*write)(void *, const void *, size_t)) {
  WORK(false);
  struct writer w = {{1, write_block}, context, write};
  return f.FPDF_SaveAsCopy(d->ref, &w.base, FPDF_NO_INCREMENTAL);
}
bool sim_pdf_save_plain(sim_pdf *d, void *context, void (*write)(void *, const void *, size_t)) {
  WORK(false);
  struct writer w = {{1, write_block}, context, write};
  return f.FPDF_SaveAsCopy(d->ref, &w.base, 3);  // FPDF_REMOVE_SECURITY
}
size_t sim_pdf_inflate(const uint8_t *bytes, size_t count, uint8_t **out) {
  *out = NULL;
  for (int raw = 0; raw < 2; raw++) {  // some files leave out the two bytes at the front, or have them wrong
    z_stream z = {0};
    const size_t skip = raw && count > 2 ? 2 : 0;
    if (inflateInit2(&z, raw ? -15 : 15) != Z_OK) return 0;
    z.next_in = (Bytef *)bytes + skip; z.avail_in = (uInt)(count - skip);
    size_t room = count * 4 + 256, used = 0;
    uint8_t *all = malloc(room);
    int state = Z_OK;
    while (all && state == Z_OK) {
      if (used == room) { uint8_t *more = room < ((size_t)1 << 30) ? realloc(all, room *= 2) : NULL; if (!more) break; all = more; }
      z.next_out = all + used; z.avail_out = (uInt)(room - used);
      state = inflate(&z, Z_NO_FLUSH);
      used = room - z.avail_out;
      if (state == Z_BUF_ERROR && !z.avail_out) state = Z_OK;
    }
    inflateEnd(&z);
    if (used) { *out = all; return used; }
    free(all);
  }
  return 0;
}
bool sim_pdf_import(sim_pdf *to, sim_pdf *from, int page, int at) { WORK(false); return f.FPDF_ImportPagesByIndex(to->ref, from->ref, &page, 1, at); }
void sim_pdf_remove(sim_pdf *d, int page) { WORK(); f.FPDFPage_Delete(d->ref, page); }

// MARK: Pages
static sim_pdf_page *page_of(sim_pdf *d, FPDF_PAGE ref) {
  if (!ref) return NULL;
  sim_pdf_page *p = calloc(1, sizeof *p);
  p->ref = ref; p->document = d;
  return p;
}
sim_pdf_page *sim_pdf_page_load(sim_pdf *d, int index) { WORK(NULL); return page_of(d, f.FPDF_LoadPage(d->ref, index)); }
sim_pdf_page *sim_pdf_page_new(sim_pdf *d, int at, double width, double height, const uint8_t *pixels, int w, int h) {
  WORK(NULL);
  FPDF_PAGE page = f.FPDFPage_New(d->ref, at, width, height);
  if (page && pixels) {
    FPDF_BITMAP bitmap = f.FPDFBitmap_CreateEx(w, h, FPDFBitmap_BGRA, (void *)pixels, w * 4);
    FPDF_PAGEOBJECT image = f.FPDFPageObj_NewImageObj(d->ref);
    f.FPDFImageObj_SetBitmap(NULL, 0, image, bitmap);
    f.FPDFImageObj_SetMatrix(image, width, 0, 0, height, 0, 0);
    f.FPDFPage_InsertObject(page, image);
    f.FPDFPage_GenerateContent(page);
    f.FPDFBitmap_Destroy(bitmap);
  }
  return page_of(d, page);
}
static void close_text(sim_pdf_page *p) { if (p->text) f.FPDFText_ClosePage(p->text); p->text = NULL; }
void sim_pdf_page_close(sim_pdf_page *p) { WORK(); close_text(p); f.FPDF_ClosePage(p->ref); free(p); }
bool sim_pdf_page_box(sim_pdf_page *p, int kind, double out[4]) {
  WORK(false);
  __typeof__(f.FPDFPage_GetMediaBox) get[] = {f.FPDFPage_GetMediaBox, f.FPDFPage_GetCropBox, f.FPDFPage_GetBleedBox, f.FPDFPage_GetTrimBox, f.FPDFPage_GetArtBox};
  float l, b, r, t;
  if (kind == 5) {
    FS_RECTF box;
    if (!f.FPDF_GetPageBoundingBox(p->ref, &box)) return false;
    out[0] = box.left; out[1] = box.bottom; out[2] = box.right; out[3] = box.top;
    return true;
  }
  if (kind < 0 || kind > 4 || !get[kind](p->ref, &l, &b, &r, &t)) return false;
  out[0] = l; out[1] = b; out[2] = r; out[3] = t;
  return true;
}
void sim_pdf_page_set_box(sim_pdf_page *p, int kind, const double box[4]) {
  WORK();
  __typeof__(f.FPDFPage_SetMediaBox) set[] = {f.FPDFPage_SetMediaBox, f.FPDFPage_SetCropBox, f.FPDFPage_SetBleedBox, f.FPDFPage_SetTrimBox, f.FPDFPage_SetArtBox};
  if (kind >= 0 && kind <= 4) set[kind](p->ref, box[0], box[1], box[2], box[3]);
}
int sim_pdf_page_rotation(sim_pdf_page *p) { WORK(0); return f.FPDFPage_GetRotation(p->ref); }
void sim_pdf_page_set_rotation(sim_pdf_page *p, int turns) { WORK(); f.FPDFPage_SetRotation(p->ref, turns & 3); }
bool sim_pdf_page_draw(sim_pdf_page *p, uint8_t *pixels, int width, int height, int row, sim_pdf_matrix m, bool annotations) {
  WORK(false);
  // PDFium first shows the page upright, as large as it is, and then applies the matrix it is given. So that step is undone:
  // where the page's origin and its unit steps land tells what it does.
  double w = f.FPDF_GetPageWidthF(p->ref), h = f.FPDF_GetPageHeightF(p->ref);
  if (w <= 0 || h <= 0) return false;
  const int fine = 1 << 14;
  int x0, y0, x1, y1, x2, y2;
  f.FPDF_PageToDevice(p->ref, 0, 0, fine, fine, 0, 0, 0, &x0, &y0);
  f.FPDF_PageToDevice(p->ref, 0, 0, fine, fine, 0, 1000, 0, &x1, &y1);
  f.FPDF_PageToDevice(p->ref, 0, 0, fine, fine, 0, 0, 1000, &x2, &y2);
  double sx = w / fine, sy = h / fine;
  // Only quarter turns happen, so the steps are exactly 1 or 0, and only the origin is measured.
  double a = round((x1 - x0) * sx / 1000), b = round((y1 - y0) * sy / 1000), c = round((x2 - x0) * sx / 1000), d = round((y2 - y0) * sy / 1000);
  FS_RECTF box;
  if (!f.FPDF_GetPageBoundingBox(p->ref, &box)) return false;
  double l = box.left, bo = box.bottom, r = box.right, t = box.top;
  // The corner of the visible box that lands on the top left of the upright page
  double tx = -(a * (a > 0 ? l : r) + c * (c > 0 ? bo : t)), ty = -(b * (b > 0 ? l : r) + d * (d > 0 ? bo : t));
  double det = a * d - b * c;
  if (det == 0) return false;
  // inverse of that step, then the wanted matrix
  double ia = d / det, ib = -b / det, ic = -c / det, id = a / det, itx = -(tx * ia + ty * ic), ity = -(tx * ib + ty * id);
  FS_MATRIX full = {ia * m.a + ib * m.c, ia * m.b + ib * m.d, ic * m.a + id * m.c, ic * m.b + id * m.d, itx * m.a + ity * m.c + m.tx, itx * m.b + ity * m.d + m.ty};
  FPDF_BITMAP bitmap = f.FPDFBitmap_CreateEx(width, height, FPDFBitmap_BGRA, pixels, row);
  if (!bitmap) return false;
  FS_RECTF clip = {0, 0, width, height};
  f.FPDF_RenderPageBitmapWithMatrix(bitmap, p->ref, &full, &clip, annotations ? FPDF_ANNOT : 0);
  f.FPDFBitmap_Destroy(bitmap);
  for (int y = 0; y < height; y++) {
    uint8_t *q = pixels + (ptrdiff_t)y * row;
    for (int x = 0; x < width; x++, q += 4) if (q[3] != 255) for (int i = 0; i < 3; i++) q[i] = (uint8_t)((q[i] * q[3] + 127) / 255);
  }
  return true;
}

// MARK: Text
static FPDF_TEXTPAGE text_of(sim_pdf_page *p) { if (!p->text) p->text = f.FPDFText_LoadPage(p->ref); return p->text; }
int sim_pdf_text_count(sim_pdf_page *p) { WORK(0); int n = text_of(p) ? f.FPDFText_CountChars(p->text) : 0; return n < 0 ? 0 : n; }
// One unit for each character, so that numbers of characters and units agree
size_t sim_pdf_text(sim_pdf_page *p, uint16_t *out, size_t room) {
  size_t n = (size_t)sim_pdf_text_count(p);
  WORK(0);
  for (size_t i = 0; i < n && i < room; i++) { unsigned u = f.FPDFText_GetUnicode(p->text, (int)i); out[i] = u == 0 ? ' ' : u == 2 ? '-' : u > 0xffff ? 0xfffd : (uint16_t)u; }
  return n;
}
bool sim_pdf_text_box(sim_pdf_page *p, int index, double out[4]) { WORK(false); return text_of(p) && f.FPDFText_GetCharBox(p->text, index, &out[0], &out[2], &out[1], &out[3]); }
int sim_pdf_text_at(sim_pdf_page *p, double x, double y, double tolerance) { WORK(-1); int i = text_of(p) ? f.FPDFText_GetCharIndexAtPos(p->text, x, y, tolerance, tolerance) : -1; return i < 0 ? -1 : i; }
int sim_pdf_web_links(sim_pdf_page *p, void *context, void (*found)(void *, const uint16_t *, size_t, int, int)) {
  WORK(0);
  FPDF_PAGELINK links = text_of(p) ? f.FPDFLink_LoadWebLinks(p->text) : NULL;
  if (!links) return 0;
  int count = f.FPDFLink_CountWebLinks(links);
  for (int i = 0; i < count; i++) {
    int n = f.FPDFLink_GetURL(links, i, NULL, 0), first = 0, length = 0;
    if (n < 2 || !f.FPDFLink_GetTextRange(links, i, &first, &length)) continue;
    uint16_t *url = calloc((size_t)n + 1, 2);
    f.FPDFLink_GetURL(links, i, url, n);
    found(context, url, (size_t)n - 1, first, length);
    free(url);
  }
  f.FPDFLink_CloseWebLinks(links);
  return count;
}

// MARK: Annotations
static sim_pdf_annot *annot_of(sim_pdf_page *p, FPDF_ANNOTATION ref) {
  if (!ref) return NULL;
  sim_pdf_annot *a = calloc(1, sizeof *a);
  a->ref = ref; a->document = p->document;
  return a;
}
int sim_pdf_annot_count(sim_pdf_page *p) { WORK(0); return f.FPDFPage_GetAnnotCount(p->ref); }
sim_pdf_annot *sim_pdf_annot_get(sim_pdf_page *p, int index) { WORK(NULL); return annot_of(p, f.FPDFPage_GetAnnot(p->ref, index)); }
sim_pdf_annot *sim_pdf_annot_add(sim_pdf_page *p, int kind) { WORK(NULL); return annot_of(p, f.FPDFPage_CreateAnnot(p->ref, kind)); }
void sim_pdf_annot_remove(sim_pdf_page *p, int index) { WORK(); f.FPDFPage_RemoveAnnot(p->ref, index); }
void sim_pdf_annot_close(sim_pdf_annot *a) { WORK(); f.FPDFPage_CloseAnnot(a->ref); free(a); }
int sim_pdf_annot_kind(sim_pdf_annot *a) { WORK(0); return f.FPDFAnnot_GetSubtype(a->ref); }
bool sim_pdf_annot_rect(sim_pdf_annot *a, double out[4]) {
  WORK(false);
  FS_RECTF r;
  if (!f.FPDFAnnot_GetRect(a->ref, &r)) return false;
  out[0] = r.left; out[1] = r.bottom; out[2] = r.right; out[3] = r.top;
  return true;
}
void sim_pdf_annot_set_rect(sim_pdf_annot *a, const double box[4]) { WORK(); FS_RECTF r = {.left = box[0], .top = box[3], .right = box[2], .bottom = box[1]}; f.FPDFAnnot_SetRect(a->ref, &r); }
bool sim_pdf_annot_color(sim_pdf_annot *a, bool interior, uint32_t c[4]) { WORK(false); return f.FPDFAnnot_GetColor(a->ref, interior ? FPDFANNOT_COLORTYPE_InteriorColor : FPDFANNOT_COLORTYPE_Color, &c[0], &c[1], &c[2], &c[3]); }
void sim_pdf_annot_set_color(sim_pdf_annot *a, bool interior, const uint32_t c[4]) { WORK(); f.FPDFAnnot_SetColor(a->ref, interior ? FPDFANNOT_COLORTYPE_InteriorColor : FPDFANNOT_COLORTYPE_Color, c[0], c[1], c[2], c[3]); }
size_t sim_pdf_annot_text(sim_pdf_annot *a, const char *key, uint16_t *out, size_t room) { WORK(0); TEXT(f.FPDFAnnot_GetStringValue(a->ref, key, buffer, size)); }
void sim_pdf_annot_set_text(sim_pdf_annot *a, const char *key, const uint16_t *text) { WORK(); f.FPDFAnnot_SetStringValue(a->ref, key, text); }
int sim_pdf_annot_quads(sim_pdf_annot *a) { WORK(0); return (int)f.FPDFAnnot_CountAttachmentPoints(a->ref); }
bool sim_pdf_annot_quad(sim_pdf_annot *a, int index, double out[8]) {
  WORK(false);
  FS_QUADPOINTSF q;
  if (!f.FPDFAnnot_GetAttachmentPoints(a->ref, (size_t)index, &q)) return false;
  double all[] = {q.x1, q.y1, q.x2, q.y2, q.x3, q.y3, q.x4, q.y4};
  memcpy(out, all, sizeof all);
  return true;
}
void sim_pdf_annot_add_quad(sim_pdf_annot *a, const double p[8]) { WORK(); FS_QUADPOINTSF q = {p[0], p[1], p[2], p[3], p[4], p[5], p[6], p[7]}; f.FPDFAnnot_AppendAttachmentPoints(a->ref, &q); }
void sim_pdf_annot_add_stroke(sim_pdf_annot *a, const double *xy, int points) {
  WORK();
  FS_POINTF *list = calloc((size_t)points + 1, sizeof *list);
  for (int i = 0; i < points; i++) { list[i].x = xy[2 * i]; list[i].y = xy[2 * i + 1]; }
  f.FPDFAnnot_AddInkStroke(a->ref, list, (size_t)points);
  free(list);
}
int sim_pdf_annot_strokes(sim_pdf_annot *a) { WORK(0); return (int)f.FPDFAnnot_GetInkListCount(a->ref); }
int sim_pdf_annot_stroke(sim_pdf_annot *a, int index, double *xy, int room) {
  WORK(0);
  int count = (int)f.FPDFAnnot_GetInkListPath(a->ref, (unsigned long)index, NULL, 0);
  if (!xy || count > room || count <= 0) return count;
  FS_POINTF *list = calloc((size_t)count, sizeof *list);
  f.FPDFAnnot_GetInkListPath(a->ref, (unsigned long)index, list, (unsigned long)count);
  for (int i = 0; i < count; i++) { xy[2 * i] = list[i].x; xy[2 * i + 1] = list[i].y; }
  free(list);
  return count;
}
void sim_pdf_annot_set_width(sim_pdf_annot *a, double width) { WORK(); f.FPDFAnnot_SetBorder(a->ref, 0, 0, width); }
double sim_pdf_annot_width(sim_pdf_annot *a) { WORK(1); float x, y, w; return f.FPDFAnnot_GetBorder(a->ref, &x, &y, &w) ? w : 1; }
size_t sim_pdf_annot_link(sim_pdf_annot *a, int *page, char *out, size_t room) {
  *page = -1;
  WORK(0);
  FPDF_LINK link = f.FPDFAnnot_GetLink(a->ref);
  if (!link) return 0;
  FPDF_DEST to = f.FPDFLink_GetDest(a->document->ref, link);
  FPDF_ACTION action = f.FPDFLink_GetAction(link);
  if (!to && action) to = f.FPDFAction_GetDest(a->document->ref, action);
  if (to) { *page = f.FPDFDest_GetDestPageIndex(a->document->ref, to); return 0; }
  unsigned long n = action ? f.FPDFAction_GetURIPath(a->document->ref, action, out, room) : 0;
  return n ? n - 1 : 0;
}
void sim_pdf_annot_set_link(sim_pdf_annot *a, const char *address) { WORK(); f.FPDFAnnot_SetURI(a->ref, address); }

// MARK: The outline
const void *sim_pdf_outline_child(sim_pdf *d, const void *parent) { WORK(NULL); return f.FPDFBookmark_GetFirstChild(d->ref, (FPDF_BOOKMARK)parent); }
const void *sim_pdf_outline_next(sim_pdf *d, const void *item) { WORK(NULL); return f.FPDFBookmark_GetNextSibling(d->ref, (FPDF_BOOKMARK)item); }
size_t sim_pdf_outline_title(sim_pdf *d, const void *item, uint16_t *out, size_t room) { (void)d; WORK(0); TEXT(f.FPDFBookmark_GetTitle((FPDF_BOOKMARK)item, buffer, size)); }
int sim_pdf_outline_page(sim_pdf *d, const void *item, double point[2]) {
  point[0] = point[1] = NAN;
  WORK(-1);
  FPDF_DEST to = f.FPDFBookmark_GetDest(d->ref, (FPDF_BOOKMARK)item);
  FPDF_ACTION action = to ? NULL : f.FPDFBookmark_GetAction((FPDF_BOOKMARK)item);
  if (action) to = f.FPDFAction_GetDest(d->ref, action);
  if (!to) return -1;
  FPDF_BOOL has_x, has_y, has_zoom; FS_FLOAT x, y, zoom;
  if (f.FPDFDest_GetLocationInPage(to, &has_x, &has_y, &has_zoom, &x, &y, &zoom)) { if (has_x) point[0] = x; if (has_y) point[1] = y; }
  return f.FPDFDest_GetDestPageIndex(d->ref, to);
}
