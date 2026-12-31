#import <CoreGraphics/CGDetails.h>

CFStringRef CGColorSpaceCopyName(CGColorSpaceRef s) { return (__bridge_retained CFStringRef)CGColorSpaceGetName(s); }
CFStringRef CGImageGetUTType(CGImageRef i) { return NULL; }
CGColorRenderingIntent CGImageGetRenderingIntent(CGImageRef i) { return kCGRenderingIntentDefault; }
const CGFloat *CGImageGetDecode(CGImageRef i) { return NULL; }
bool CGImageGetShouldInterpolate(CGImageRef i) { return true; }
CGImageByteOrderInfo CGImageGetByteOrderInfo(CGImageRef i) { return CGImageGetBitmapInfo(i) & kCGImageByteOrderMask; }

CGPDFDocumentRef CGPDFDocumentCreateWithProvider(CGDataProviderRef p) { return NULL; }
CGPDFDocumentRef CGPDFDocumentCreateWithURL(CFURLRef u) { return NULL; }
size_t CGPDFDocumentGetNumberOfPages(CGPDFDocumentRef d) { return 0; }
CGPDFPageRef CGPDFDocumentGetPage(CGPDFDocumentRef d, size_t n) { return NULL; }
void CGPDFDocumentRelease(CGPDFDocumentRef d) {}
CGRect CGPDFPageGetBoxRect(CGPDFPageRef p, CGPDFBox b) { return CGRectZero; }
CGAffineTransform CGPDFPageGetDrawingTransform(CGPDFPageRef p, CGPDFBox b, CGRect r, int rotate, bool preserve) { return CGAffineTransformIdentity; }
void CGContextDrawPDFPage(CGContextRef c, CGPDFPageRef p) {}

// ICC profiles made of curves and a matrix, as displays and cameras have. Others, such as tables for print, give NULL.
typedef struct { int table; const uint8_t *at; size_t count; double g, a, b, c, d, e, f; } ICCCurve;
static uint32_t Word(const uint8_t *b) { return (uint32_t)b[0] << 24 | b[1] << 16 | b[2] << 8 | b[3]; }
static double Fixed(const uint8_t *b) { return (int32_t)Word(b) / 65536.0; }
static const uint8_t *Tag(NSData *data, const char *name, size_t need) {
  const uint8_t *b = data.bytes; size_t n = data.length;
  for (uint32_t i = 0, count = Word(b + 128); i < count && i < 200 && 144 + i * 12 <= n; i++) {
    const uint8_t *t = b + 132 + i * 12; size_t at = Word(t + 4);
    if (!memcmp(t, name, 4)) return at <= n && need <= n - at ? b + at : NULL;
  }
  return NULL;
}
static BOOL ReadCurve(NSData *data, const char *name, ICCCurve *c) {
  const uint8_t *t = Tag(data, name, 12); size_t left = t ? data.length - (t - (const uint8_t *)data.bytes) : 0;
  if (!t) return NO;
  *c = (ICCCurve){.g = 1, .a = 1};
  if (!memcmp(t, "curv", 4)) {
    size_t n = Word(t + 8); if (n > 65536 || 12 + n * 2 > left) return NO;
    if (n == 1) c->g = (t[12] << 8 | t[13]) / 256.0;
    if (n > 1) { c->table = 1; c->at = t + 12; c->count = n; }
    return YES;
  }
  static const size_t numbers[] = {1, 3, 4, 5, 7};
  int kind = t[8] << 8 | t[9]; if (memcmp(t, "para", 4) || kind > 4 || 12 + numbers[kind] * 4 > left) return NO;
  double p[7] = {0}; for (size_t i = 0; i < numbers[kind]; i++) p[i] = Fixed(t + 12 + i * 4);
  c->g = p[0]; if (!kind) return YES;
  if (!p[1]) return NO;
  c->a = p[1]; c->b = p[2]; c->d = kind < 3 ? -p[2] / p[1] : p[4];
  if (kind == 2) c->e = c->f = p[3];
  if (kind >= 3) c->c = p[3];
  if (kind == 4) { c->e = p[5]; c->f = p[6]; }
  return YES;
}
static double Light(const ICCCurve *c, double v) {
  v = fmin(fmax(v, 0), 1);
  if (c->table) {
    double x = v * (c->count - 1); size_t i = MIN((size_t)x, c->count - 2); const uint8_t *p = c->at + i * 2;
    double low = p[0] << 8 | p[1], high = p[2] << 8 | p[3]; return (low + (high - low) * (x - i)) / 65535;
  }
  return v >= c->d ? pow(fmax(c->a * v + c->b, 0), c->g) + c->e : c->c * v + c->f;
}
static double SRGB(double v) { double a = fabs(v); return copysign(a <= 0.0031308 ? a * 12.92 : 1.055 * pow(a, 1 / 2.4) - 0.055, v); }
CGColorSpaceRef CGColorSpaceCreateWithICCData(CFTypeRef profile) {
  id given = (__bridge id)profile; if (![given isKindOfClass:[NSData class]] || [given length] < 144) return NULL;
  NSData *data = [given copy]; const uint8_t *b = data.bytes;
  if (memcmp(b + 36, "acsp", 4)) return NULL;
  if (!memcmp(b + 16, "GRAY", 4)) {
    ICCCurve k; if (!ReadCurve(data, "kTRC", &k)) return NULL;
    return SIMColorSpaceCreate(kCGColorSpaceModelMonochrome, 1, nil, data, ^(const CGFloat *in, CGFloat *out) { out[0] = out[1] = out[2] = SRGB(Light(&k, in[0])); });
  }
  if (memcmp(b + 16, "RGB ", 4)) return NULL;
  ICCCurve r, g, l; const uint8_t *x = Tag(data, "rXYZ", 20), *y = Tag(data, "gXYZ", 20), *z = Tag(data, "bXYZ", 20);
  if (!x || !y || !z || !ReadCurve(data, "rTRC", &r) || !ReadCurve(data, "gTRC", &g) || !ReadCurve(data, "bTRC", &l)) return NULL;
  return SIMColorSpaceCreate(kCGColorSpaceModelRGB, 3, nil, data, ^(const CGFloat *in, CGFloat *out) {
    double v[3] = {Light(&r, in[0]), Light(&g, in[1]), Light(&l, in[2])}, w[3];
    for (int i = 0; i < 3; i++) w[i] = Fixed(x + 8 + i * 4) * v[0] + Fixed(y + 8 + i * 4) * v[1] + Fixed(z + 8 + i * 4) * v[2];
    // From the profile's white, D50, to linear sRGB
    out[0] = SRGB(3.1341359 * w[0] - 1.6173863 * w[1] - 0.4906619 * w[2]);
    out[1] = SRGB(-0.9787955 * w[0] + 1.9162544 * w[1] + 0.0334427 * w[2]);
    out[2] = SRGB(0.0719554 * w[0] - 0.2289768 * w[1] + 1.4053860 * w[2]);
  });
}
CGColorSpaceRef CGColorSpaceCreateWithICCProfile(CFDataRef profile) { return CGColorSpaceCreateWithICCData(profile); }
