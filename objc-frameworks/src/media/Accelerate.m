#import <Accelerate/Accelerate.h>
#include <string.h>
#define ROW(b, y) ((uint8_t *)(b)->data + (y) * (b)->rowBytes)
static long clamp(long v, long low, long high) { return v < low ? low : v > high ? high : v; }

// One axis at a time: for each output position, the inputs it covers and their weights.
static void scaleLine(const uint8_t *in, size_t inStep, long n, uint8_t *out, size_t outStep, long m) {
  double ratio = (double)n / m;
  for (long i = 0; i < m; i++) {
    double sum[4] = {0}, total = 0;
    double from = i * ratio, to = from + ratio;
    if (ratio <= 1) {  // enlarging: mix the two nearest
      double c = (i + 0.5) * ratio - 0.5;
      long a = (long)floor(c);
      double t = c - a;
      const uint8_t *p = in + clamp(a, 0, n - 1) * inStep, *q = in + clamp(a + 1, 0, n - 1) * inStep;
      for (int k = 0; k < 4; k++) sum[k] = p[k] * (1 - t) + q[k] * t;
      total = 1;
    } else {
      for (long j = (long)from; j < n && j < to; j++) {
        double w = fmin(j + 1, to) - fmax(j, from);
        const uint8_t *p = in + j * inStep;
        for (int k = 0; k < 4; k++) sum[k] += p[k] * w;
        total += w;
      }
    }
    for (int k = 0; k < 4; k++) out[i * outStep + k] = (uint8_t)clamp(lround(sum[k] / total), 0, 255);
  }
}
vImage_Error vImageScale_ARGB8888(const vImage_Buffer *src, const vImage_Buffer *dst, void *temp, vImage_Flags flags) {
  if (!src || !dst || !src->data || !dst->data) return flags & kvImageGetTempBufferSize ? 0 : kvImageNullPointerArgument;
  if (flags & kvImageGetTempBufferSize) return 0;
  if (!src->width || !src->height || !dst->width || !dst->height) return kvImageInvalidParameter;
  uint8_t *half = malloc(dst->width * 4 * src->height);
  if (!half) return kvImageMemoryAllocationError;
  for (size_t y = 0; y < src->height; y++) scaleLine(ROW(src, y), 4, src->width, half + y * dst->width * 4, 4, dst->width);
  for (size_t x = 0; x < dst->width; x++) scaleLine(half + x * 4, dst->width * 4, src->height, (uint8_t *)dst->data + x * 4, dst->rowBytes, dst->height);
  free(half);
  return kvImageNoError;
}
static void boxLine(const uint8_t *in, size_t step, long n, long first, uint32_t *out, size_t outStep, long m, long radius) {
  uint32_t sum[4] = {0};
  for (long j = first - radius; j <= first + radius; j++)
    for (int k = 0; k < 4; k++) sum[k] += in[clamp(j, 0, n - 1) * step + k];
  for (long i = 0; i < m; i++) {
    for (int k = 0; k < 4; k++) out[i * outStep + k] = sum[k];
    const uint8_t *add = in + clamp(first + i + radius + 1, 0, n - 1) * step, *drop = in + clamp(first + i - radius, 0, n - 1) * step;
    for (int k = 0; k < 4; k++) sum[k] += add[k] - drop[k];
  }
}
vImage_Error vImageBoxConvolve_ARGB8888(const vImage_Buffer *src, const vImage_Buffer *dst, void *temp, vImagePixelCount x0, vImagePixelCount y0, uint32_t kh, uint32_t kw, const Pixel_8888 background, vImage_Flags flags) {
  if (flags & kvImageGetTempBufferSize) return 0;
  if (!src || !dst || !src->data || !dst->data) return kvImageNullPointerArgument;
  if (!(kh & 1) || !(kw & 1)) return kvImageInvalidKernelSize;
  if (x0 + dst->width > src->width || y0 + dst->height > src->height) return kvImageRoiLargerThanInputBuffer;
  long w = dst->width, h = dst->height, n = src->height, r = kh / 2;
  uint32_t *rows = malloc(n * w * 4 * sizeof *rows);
  uint64_t *sum = calloc(w * 4, sizeof *sum);
  if (!rows || !sum) { free(rows); free(sum); return kvImageMemoryAllocationError; }
  for (long y = 0; y < n; y++) boxLine(ROW(src, y), 4, src->width, x0, rows + y * w * 4, 4, w, kw / 2);
#define LINE(y) (rows + clamp(y, 0, n - 1) * w * 4)
  for (long j = (long)y0 - r; j <= (long)y0 + r; j++)
    for (long i = 0; i < w * 4; i++) sum[i] += LINE(j)[i];
  uint64_t area = (uint64_t)kw * kh;
  for (long y = 0; y < h; y++) {
    uint8_t *out = ROW(dst, y);
    const uint32_t *add = LINE((long)y0 + y + r + 1), *drop = LINE((long)y0 + y - r);
    for (long i = 0; i < w * 4; i++) out[i] = (uint8_t)((sum[i] + area / 2) / area), sum[i] += add[i], sum[i] -= drop[i];
  }
  free(rows);
  free(sum);
  return kvImageNoError;
}
vImage_Error vImageMatrixMultiply_ARGB8888(const vImage_Buffer *src, const vImage_Buffer *dst, const int16_t m[16], int32_t divisor, const int16_t *pre, const int32_t *post, vImage_Flags flags) {
  if (!src || !dst || !src->data || !dst->data || !m) return kvImageNullPointerArgument;
  if (!divisor) return kvImageInvalidParameter;
  if (dst->width > src->width || dst->height > src->height) return kvImageRoiLargerThanInputBuffer;
  for (size_t y = 0; y < dst->height; y++) {
    const uint8_t *in = ROW(src, y);
    uint8_t *out = ROW(dst, y);
    for (size_t x = 0; x < dst->width; x++, in += 4, out += 4) {
      int64_t r[4];
      for (int j = 0; j < 4; j++) {
        r[j] = post ? post[j] : 0;
        for (int i = 0; i < 4; i++) r[j] += (int64_t)(in[i] + (pre ? pre[i] : 0)) * m[i * 4 + j];
      }
      for (int j = 0; j < 4; j++) out[j] = (uint8_t)clamp(lround((double)r[j] / divisor), 0, 255);
    }
  }
  return kvImageNoError;
}
vImage_Error vImagePermuteChannels_ARGB8888(const vImage_Buffer *src, const vImage_Buffer *dst, const uint8_t map[4], vImage_Flags flags) {
  if (!src || !dst || !src->data || !dst->data) return kvImageNullPointerArgument;
  if (dst->width > src->width || dst->height > src->height) return kvImageRoiLargerThanInputBuffer;
  for (size_t y = 0; y < dst->height; y++)
    for (size_t x = 0; x < dst->width; x++) {
      uint8_t p[4];
      memcpy(p, ROW(src, y) + x * 4, 4);
      for (int k = 0; k < 4; k++) ROW(dst, y)[x * 4 + k] = p[map[k] & 3];
    }
  return kvImageNoError;
}
static CGContextRef contextFor(const vImage_Buffer *b, const vImage_CGImageFormat *f) CF_RETURNS_RETAINED {
  CGColorSpaceRef space = f->colorSpace ? CGColorSpaceRetain(f->colorSpace) : CGColorSpaceCreateDeviceRGB();
  CGContextRef c = CGBitmapContextCreate(b->data, b->width, b->height, 8, b->rowBytes, space, f->bitmapInfo);
  CGColorSpaceRelease(space);
  return c;
}
vImage_Error vImageBuffer_InitWithCGImage(vImage_Buffer *b, vImage_CGImageFormat *f, const CGFloat *background, CGImageRef image, vImage_Flags flags) {
  if (!b || !f || !image) return kvImageNullPointerArgument;
  if (f->bitsPerComponent != 8 || f->bitsPerPixel != 32) return kvImageInvalidImageFormat;
  b->width = CGImageGetWidth(image), b->height = CGImageGetHeight(image), b->rowBytes = b->width * 4;
  if (!(b->data = calloc(b->height, b->rowBytes))) return kvImageMemoryAllocationError;
  CGContextRef c = contextFor(b, f);
  if (!c) { free(b->data); b->data = NULL; return kvImageInvalidImageFormat; }
  CGContextDrawImage(c, CGRectMake(0, 0, b->width, b->height), image);
  CGContextRelease(c);
  return kvImageNoError;
}
CGImageRef vImageCreateCGImageFromBuffer(const vImage_Buffer *b, const vImage_CGImageFormat *f, void (*callback)(void *, void *), void *info, vImage_Flags flags, vImage_Error *error) {
  CGContextRef c = b && f && b->data && f->bitsPerComponent == 8 && f->bitsPerPixel == 32 ? contextFor(b, f) : NULL;
  CGImageRef image = c ? CGBitmapContextCreateImage(c) : NULL;  // a copy
  if (c) CGContextRelease(c);
  if (error) *error = image ? kvImageNoError : kvImageInvalidImageFormat;
  if (image && flags & kvImageNoAllocate) { if (callback) callback(info, b->data); else free(b->data); }
  return image;
}

// `a` is the place of alpha in each pixel.
static vImage_Error alpha(const vImage_Buffer *src, const vImage_Buffer *dst, int a, BOOL multiply) {
  if (!src || !dst || !src->data || !dst->data) return kvImageNullPointerArgument;
  if (dst->width > src->width || dst->height > src->height) return kvImageRoiLargerThanInputBuffer;
  for (size_t y = 0; y < dst->height; y++) {
    const uint8_t *in = ROW(src, y);
    uint8_t *out = ROW(dst, y);
    for (size_t x = 0; x < dst->width; x++, in += 4, out += 4) {
      int v = in[a];
      for (int k = 0; k < 4; k++) out[k] = k == a ? v : multiply ? (in[k] * v + 127) / 255 : v ? MIN(255, (in[k] * 255 + v / 2) / v) : 0;
    }
  }
  return kvImageNoError;
}
vImage_Error vImagePremultiplyData_ARGB8888(const vImage_Buffer *s, const vImage_Buffer *d, vImage_Flags f) { return alpha(s, d, 0, YES); }
vImage_Error vImageUnpremultiplyData_ARGB8888(const vImage_Buffer *s, const vImage_Buffer *d, vImage_Flags f) { return alpha(s, d, 0, NO); }
vImage_Error vImagePremultiplyData_RGBA8888(const vImage_Buffer *s, const vImage_Buffer *d, vImage_Flags f) { return alpha(s, d, 3, YES); }
vImage_Error vImageUnpremultiplyData_RGBA8888(const vImage_Buffer *s, const vImage_Buffer *d, vImage_Flags f) { return alpha(s, d, 3, NO); }
vImage_Error vImageExtractChannel_ARGB8888(const vImage_Buffer *src, const vImage_Buffer *dst, long channel, vImage_Flags flags) {
  if (!src || !dst || !src->data || !dst->data) return kvImageNullPointerArgument;
  if (channel < 0 || channel > 3) return kvImageInvalidParameter;
  if (dst->width > src->width || dst->height > src->height) return kvImageRoiLargerThanInputBuffer;
  for (size_t y = 0; y < dst->height; y++)
    for (size_t x = 0; x < dst->width; x++) ROW(dst, y)[x] = ROW(src, y)[x * 4 + channel];
  return kvImageNoError;
}
vImage_Error vImageOverwriteChannels_ARGB8888(const vImage_Buffer *channel, const vImage_Buffer *src, const vImage_Buffer *dst, uint8_t mask, vImage_Flags flags) {
  if (!channel || !src || !dst || !channel->data || !src->data || !dst->data) return kvImageNullPointerArgument;
  if (dst->width > src->width || dst->height > src->height || dst->width > channel->width || dst->height > channel->height) return kvImageRoiLargerThanInputBuffer;
  for (size_t y = 0; y < dst->height; y++)
    for (size_t x = 0; x < dst->width; x++)
      for (int k = 0; k < 4; k++) ROW(dst, y)[x * 4 + k] = mask & 8 >> k ? ROW(channel, y)[x] : ROW(src, y)[x * 4 + k];
  return kvImageNoError;
}
vImage_Error vImageScale_Planar8(const vImage_Buffer *src, const vImage_Buffer *dst, void *temp, vImage_Flags flags) {
  if (flags & kvImageGetTempBufferSize) return 0;
  if (!src || !dst || !src->data || !dst->data) return kvImageNullPointerArgument;
  // Goes through the four channel version, with the same value in each.
  vImage_Buffer in = {malloc(src->width * src->height * 4), src->height, src->width, src->width * 4}, out = {malloc(dst->width * dst->height * 4), dst->height, dst->width, dst->width * 4};
  vImage_Error e = in.data && out.data ? kvImageNoError : kvImageMemoryAllocationError;
  if (!e) {
    for (size_t y = 0; y < in.height; y++)
      for (size_t x = 0; x < in.width; x++) memset(ROW(&in, y) + x * 4, ROW(src, y)[x], 4);
    if (!(e = vImageScale_ARGB8888(&in, &out, NULL, flags))) vImageExtractChannel_ARGB8888(&out, dst, 0, 0);
  }
  free(in.data);
  free(out.data);
  return e;
}

// The weights follow from the standards' shares of red and blue in brightness.
#define TO_RGB(r, b) {1, 2 * (1 - r), -2 * (1 - r) * r / (1 - r - b), -2 * (1 - b) * b / (1 - r - b), 2 * (1 - b)}
#define TO_YUV(r, b) {r, 1 - r - b, b, -r / (2 * (1 - b)), -(1 - r - b) / (2 * (1 - b)), 0.5, -(1 - r - b) / (2 * (1 - r)), -b / (2 * (1 - r))}
static const vImage_YpCbCrToARGBMatrix rgb601 = TO_RGB(0.299f, 0.114f), rgb709 = TO_RGB(0.2126f, 0.0722f);
static const vImage_ARGBToYpCbCrMatrix yuv601 = TO_YUV(0.299f, 0.114f), yuv709 = TO_YUV(0.2126f, 0.0722f);
const vImage_YpCbCrToARGBMatrix *const kvImage_YpCbCrToARGBMatrix_ITU_R_601_4 = &rgb601, *const kvImage_YpCbCrToARGBMatrix_ITU_R_709_2 = &rgb709;
const vImage_ARGBToYpCbCrMatrix *const kvImage_ARGBToYpCbCrMatrix_ITU_R_601_4 = &yuv601, *const kvImage_ARGBToYpCbCrMatrix_ITU_R_709_2 = &yuv709;
vImage_Error vImageConvert_YpCbCrToARGB_GenerateConversion(const vImage_YpCbCrToARGBMatrix *m, const vImage_YpCbCrPixelRange *r, vImage_YpCbCrToARGB *out, vImageYpCbCrType in, vImageARGBType to, vImage_Flags f) {
  if (!m || !r || !out) return kvImageNullPointerArgument;
  if (r->YpRangeMax <= r->Yp_bias || r->CbCrRangeMax <= r->CbCr_bias) return kvImageInvalidParameter;
  *out = (vImage_YpCbCrToARGB){*m, *r};
  return kvImageNoError;
}
vImage_Error vImageConvert_ARGBToYpCbCr_GenerateConversion(const vImage_ARGBToYpCbCrMatrix *m, const vImage_YpCbCrPixelRange *r, vImage_ARGBToYpCbCr *out, vImageARGBType in, vImageYpCbCrType to, vImage_Flags f) {
  if (!m || !r || !out) return kvImageNullPointerArgument;
  if (r->YpRangeMax <= r->Yp_bias || r->CbCrRangeMax <= r->CbCr_bias) return kvImageInvalidParameter;
  *out = (vImage_ARGBToYpCbCr){*m, *r};
  return kvImageNoError;
}
static const uint8_t inOrder[4] = {0, 1, 2, 3};
// `step` is how far apart two values of the same color plane are.
static vImage_Error toRGB(const vImage_Buffer *yp, const vImage_Buffer *cb, const vImage_Buffer *cr, int step, int crAt, const vImage_Buffer *dst, const vImage_YpCbCrToARGB *info, const uint8_t *map, uint8_t a) {
  if (!yp || !cb || !cr || !dst || !info || !yp->data || !cb->data || !cr->data || !dst->data) return kvImageNullPointerArgument;
  if (dst->width > yp->width || dst->height > yp->height) return kvImageRoiLargerThanInputBuffer;
  if (!map) map = inOrder;
  const vImage_YpCbCrPixelRange *r = &info->range;
  const vImage_YpCbCrToARGBMatrix *m = &info->matrix;
  float ys = 255.0f / (r->YpRangeMax - r->Yp_bias), cs = 255.0f / (2 * (r->CbCrRangeMax - r->CbCr_bias));
  for (size_t y = 0; y < dst->height; y++) {
    const uint8_t *l = ROW(yp, y), *u = ROW(cb, y / 2), *v = ROW(cr, y / 2) + crAt;
    uint8_t *out = ROW(dst, y);
    for (size_t x = 0; x < dst->width; x++, out += 4) {
      float p = (clamp(l[x], r->YpMin, r->YpMax) - r->Yp_bias) * ys * m->Yp;
      float b = (clamp(u[x / 2 * step], r->CbCrMin, r->CbCrMax) - r->CbCr_bias) * cs, c = (clamp(v[x / 2 * step], r->CbCrMin, r->CbCrMax) - r->CbCr_bias) * cs;
      uint8_t px[4] = {a, clamp(lroundf(p + m->Cr_R * c), 0, 255), clamp(lroundf(p + m->Cr_G * c + m->Cb_G * b), 0, 255), clamp(lroundf(p + m->Cb_B * b), 0, 255)};
      for (int k = 0; k < 4; k++) out[k] = px[map[k] & 3];
    }
  }
  return kvImageNoError;
}
static vImage_Error toYUV(const vImage_Buffer *src, const vImage_Buffer *yp, const vImage_Buffer *cb, const vImage_Buffer *cr, int step, int crAt, const vImage_ARGBToYpCbCr *info, const uint8_t *map) {
  if (!yp || !cb || !cr || !src || !info || !yp->data || !cb->data || !cr->data || !src->data) return kvImageNullPointerArgument;
  if (yp->width > src->width || yp->height > src->height) return kvImageRoiLargerThanInputBuffer;
  if (!map) map = inOrder;
  const vImage_YpCbCrPixelRange *r = &info->range;
  const vImage_ARGBToYpCbCrMatrix *m = &info->matrix;
  float ys = (r->YpRangeMax - r->Yp_bias) / 255.0f, cs = 2 * (r->CbCrRangeMax - r->CbCr_bias) / 255.0f;
  size_t w = yp->width, h = yp->height;
  for (size_t y = 0; y < h; y += 2)
    for (size_t x = 0; x < w; x += 2) {
      float sum[3] = {0};
      int n = 0;
      for (size_t j = y; j < MIN(y + 2, h); j++)
        for (size_t i = x; i < MIN(x + 2, w); i++, n++) {
          const uint8_t *p = ROW(src, j) + i * 4;
          float c[3] = {p[map[1] & 3], p[map[2] & 3], p[map[3] & 3]};
          for (int k = 0; k < 3; k++) sum[k] += c[k];
          ROW(yp, j)[i] = clamp(lroundf((m->R_Yp * c[0] + m->G_Yp * c[1] + m->B_Yp * c[2]) * ys + r->Yp_bias), r->YpMin, r->YpMax);
        }
      for (int k = 0; k < 3; k++) sum[k] /= n;
      ROW(cb, y / 2)[x / 2 * step] = clamp(lroundf((m->R_Cb * sum[0] + m->G_Cb * sum[1] + m->B_Cb_R_Cr * sum[2]) * cs + r->CbCr_bias), r->CbCrMin, r->CbCrMax);
      ROW(cr, y / 2)[x / 2 * step + crAt] = clamp(lroundf((m->B_Cb_R_Cr * sum[0] + m->G_Cr * sum[1] + m->B_Cr * sum[2]) * cs + r->CbCr_bias), r->CbCrMin, r->CbCrMax);
    }
  return kvImageNoError;
}
vImage_Error vImageConvert_420Yp8_CbCr8ToARGB8888(const vImage_Buffer *yp, const vImage_Buffer *c, const vImage_Buffer *d, const vImage_YpCbCrToARGB *i, const uint8_t map[4], uint8_t a, vImage_Flags f) { return toRGB(yp, c, c, 2, 1, d, i, map, a); }
vImage_Error vImageConvert_420Yp8_Cb8_Cr8ToARGB8888(const vImage_Buffer *yp, const vImage_Buffer *b, const vImage_Buffer *r, const vImage_Buffer *d, const vImage_YpCbCrToARGB *i, const uint8_t map[4], uint8_t a, vImage_Flags f) { return toRGB(yp, b, r, 1, 0, d, i, map, a); }
vImage_Error vImageConvert_ARGB8888To420Yp8_CbCr8(const vImage_Buffer *s, const vImage_Buffer *yp, const vImage_Buffer *c, const vImage_ARGBToYpCbCr *i, const uint8_t map[4], vImage_Flags f) { return toYUV(s, yp, c, c, 2, 1, i, map); }
vImage_Error vImageConvert_ARGB8888To420Yp8_Cb8_Cr8(const vImage_Buffer *s, const vImage_Buffer *yp, const vImage_Buffer *b, const vImage_Buffer *r, const vImage_ARGBToYpCbCr *i, const uint8_t map[4], vImage_Flags f) { return toYUV(s, yp, b, r, 1, 0, i, map); }

#pragma mark One channel
#define NEED(...) do { const vImage_Buffer *all[] = {__VA_ARGS__}; for (size_t i = 0; i < sizeof all / sizeof *all; i++) if (!all[i] || !all[i]->data) return kvImageNullPointerArgument; } while (0)
#define FITS(small, big) if ((small)->width > (big)->width || (small)->height > (big)->height) return kvImageRoiLargerThanInputBuffer
vImage_Error vImageBuffer_Init(vImage_Buffer *b, vImagePixelCount h, vImagePixelCount w, uint32_t bits, vImage_Flags flags) {
  if (!b) return kvImageNullPointerArgument;
  *b = (vImage_Buffer){NULL, h, w, ((w * bits + 7) / 8 + 63) & ~63ul};
  if (flags & kvImageNoAllocate) return 64;  // the alignment to use
  return posix_memalign(&b->data, 64, MAX(b->rowBytes * h, 1)) ? kvImageMemoryAllocationError : kvImageNoError;
}
// Runs a filter over the rows, then over the columns of what that gave.
static vImage_Error planar(const vImage_Buffer *src, const vImage_Buffer *dst, vImagePixelCount x0, vImagePixelCount y0, long kh, long kw, vImage_Flags flags, bool max) {
  if (flags & kvImageGetTempBufferSize) return 0;
  NEED(src, dst);
  if (!(kh & 1) || !(kw & 1)) return kvImageInvalidKernelSize;
  if (x0 + dst->width > src->width || y0 + dst->height > src->height) return kvImageRoiLargerThanInputBuffer;
  long w = dst->width, h = dst->height, n = src->height, rx = kw / 2, ry = kh / 2;
  uint32_t *rows = malloc(MAX(n * w, 1) * sizeof *rows);
  if (!rows) return kvImageMemoryAllocationError;
  for (long y = 0; y < n; y++) {
    const uint8_t *in = ROW(src, y);
    uint32_t sum = 0;
    for (long x = 0; x < w; x++) {
      long at = x + (long)x0;
      if (max) { sum = 0; for (long j = at - rx; j <= at + rx; j++) sum = MAX(sum, in[clamp(j, 0, src->width - 1)]); }
      else if (!x) for (long j = at - rx; j <= at + rx; j++) sum += in[clamp(j, 0, src->width - 1)];
      else sum += in[clamp(at + rx, 0, src->width - 1)] - in[clamp(at - rx - 1, 0, src->width - 1)];
      rows[y * w + x] = sum;
    }
  }
  uint64_t area = (uint64_t)kh * kw;
  for (long x = 0; x < w; x++) {
    uint64_t sum = 0;
    for (long y = 0; y < h; y++) {
      long at = y + (long)y0;
      if (max) { sum = 0; for (long j = at - ry; j <= at + ry; j++) sum = MAX(sum, rows[clamp(j, 0, n - 1) * w + x]); }
      else if (!y) for (long j = at - ry; j <= at + ry; j++) sum += rows[clamp(j, 0, n - 1) * w + x];
      else sum += (uint64_t)rows[clamp(at + ry, 0, n - 1) * w + x] - rows[clamp(at - ry - 1, 0, n - 1) * w + x];
      ((uint8_t *)dst->data + y * dst->rowBytes)[x] = max ? sum : (sum + area / 2) / area;
    }
  }
  free(rows);
  return kvImageNoError;
}
vImage_Error vImageBoxConvolve_Planar8(const vImage_Buffer *src, const vImage_Buffer *dst, void *temp, vImagePixelCount x, vImagePixelCount y, uint32_t kh, uint32_t kw, Pixel_8 background, vImage_Flags flags) {
  return planar(src, dst, x, y, kh, kw, flags, false);
}
vImage_Error vImageMax_Planar8(const vImage_Buffer *src, const vImage_Buffer *dst, void *temp, vImagePixelCount x, vImagePixelCount y, vImagePixelCount kh, vImagePixelCount kw, vImage_Flags flags) {
  return planar(src, dst, x, y, kh, kw, flags, true);
}
vImage_Error vImagePremultiplyData_Planar8(const vImage_Buffer *src, const vImage_Buffer *alpha, const vImage_Buffer *dst, vImage_Flags flags) {
  NEED(src, alpha, dst); FITS(dst, src); FITS(dst, alpha);
  for (size_t y = 0; y < dst->height; y++) {
    const uint8_t *s = ROW(src, y), *a = ROW(alpha, y); uint8_t *d = (uint8_t *)dst->data + y * dst->rowBytes;
    for (size_t x = 0; x < dst->width; x++) d[x] = (s[x] * a[x] + 127) / 255;
  }
  return kvImageNoError;
}
vImage_Error vImageConvert_PlanarToChunky8(const vImage_Buffer **planes, void **channels, unsigned count, size_t stride, vImagePixelCount width, vImagePixelCount height, size_t rowBytes, vImage_Flags flags) {
  if (!planes || !channels) return kvImageNullPointerArgument;
  for (unsigned c = 0; c < count; c++) {
    NEED(planes[c]);
    if (!channels[c]) return kvImageNullPointerArgument;
    if (planes[c]->width < width || planes[c]->height < height) return kvImageRoiLargerThanInputBuffer;
    for (size_t y = 0; y < height; y++) {
      const uint8_t *s = ROW(planes[c], y); uint8_t *d = (uint8_t *)channels[c] + y * rowBytes;
      for (size_t x = 0; x < width; x++) d[x * stride] = s[x];
    }
  }
  return kvImageNoError;
}
vImage_Error vImageHistogramCalculation_ARGB8888(const vImage_Buffer *src, vImagePixelCount **histogram, vImage_Flags flags) {
  NEED(src);
  if (!histogram) return kvImageNullPointerArgument;
  for (int c = 0; c < 4; c++) if (histogram[c]) memset(histogram[c], 0, 256 * sizeof **histogram);
  for (size_t y = 0; y < src->height; y++) {
    const uint8_t *s = ROW(src, y);
    for (size_t x = 0; x < src->width; x++) for (int c = 0; c < 4; c++) if (histogram[c]) histogram[c][s[x * 4 + c]]++;
  }
  return kvImageNoError;
}
vImage_Error vImageConvert_BGRA8888toRGB565(const vImage_Buffer *src, const vImage_Buffer *dst, vImage_Flags flags) {
  NEED(src, dst); FITS(dst, src);
  for (size_t y = 0; y < dst->height; y++) {
    const uint8_t *s = ROW(src, y); uint16_t *d = (void *)((uint8_t *)dst->data + y * dst->rowBytes);
    for (size_t x = 0; x < dst->width; x++, s += 4) d[x] = (s[2] * 31 + 127) / 255 << 11 | (s[1] * 63 + 127) / 255 << 5 | (s[0] * 31 + 127) / 255;
  }
  return kvImageNoError;
}
vImage_Error vImageConvert_RGB565toBGRA8888(Pixel_8 alpha, const vImage_Buffer *src, const vImage_Buffer *dst, vImage_Flags flags) {
  NEED(src, dst); FITS(dst, src);
  for (size_t y = 0; y < dst->height; y++) {
    const uint16_t *s = (const void *)ROW(src, y); uint8_t *d = (uint8_t *)dst->data + y * dst->rowBytes;
    for (size_t x = 0; x < dst->width; x++, d += 4) d[0] = ((s[x] & 31) * 255 + 15) / 31, d[1] = ((s[x] >> 5 & 63) * 255 + 31) / 63, d[2] = ((s[x] >> 11) * 255 + 15) / 31, d[3] = alpha;
  }
  return kvImageNoError;
}

#pragma mark Fourier transforms
struct OpaqueFFTSetup { unsigned long log2n; double *cosine, *sine; };  // a full turn in 2^log2n steps
FFTSetup vDSP_create_fftsetup(unsigned long log2n, FFTRadix radix) {
  if (radix != kFFTRadix2 || log2n > 24) return NULL;
  size_t n = 1ul << log2n;
  FFTSetup s = malloc(sizeof *s);
  *s = (struct OpaqueFFTSetup){log2n, malloc(n * sizeof(double)), malloc(n * sizeof(double))};
  for (size_t i = 0; i < n; i++) s->cosine[i] = cos(2 * M_PI * i / n), s->sine[i] = sin(2 * M_PI * i / n);
  return s;
}
void vDSP_destroy_fftsetup(FFTSetup s) { if (s) { free(s->cosine); free(s->sine); free(s); } }
// In place, without scaling. sign is -1 forward and 1 back.
static void fft(FFTSetup s, double *re, double *im, unsigned long log2n, int sign) {
  size_t n = 1ul << log2n;
  for (size_t i = 1, j = 0; i < n; i++) {
    size_t bit = n >> 1;
    for (; j & bit; bit >>= 1) j ^= bit;
    j ^= bit;
    if (i < j) { double t = re[i]; re[i] = re[j]; re[j] = t; t = im[i]; im[i] = im[j]; im[j] = t; }
  }
  for (unsigned long l = 1; l <= log2n; l++) {
    size_t half = 1ul << (l - 1), turn = 1ul << (s->log2n - l);
    for (size_t at = 0; at < n; at += half * 2)
      for (size_t k = 0; k < half; k++) {
        double c = s->cosine[k * turn], d = sign * s->sine[k * turn], *ar = re + at + k, *ai = im + at + k;
        double br = ar[half] * c - ai[half] * d, bi = ar[half] * d + ai[half] * c;
        ar[half] = *ar - br; ai[half] = *ai - bi; *ar += br; *ai += bi;
      }
  }
}
void vDSP_fft_zrip(FFTSetup s, const DSPSplitComplex *c, long stride, unsigned long log2n, FFTDirection direction) {
  if (!s || !c || !log2n || log2n > s->log2n) return;
  size_t n = 1ul << log2n, half = n / 2;
  double *re = calloc(n * 2, sizeof *re), *im = re + n;
  if (direction == kFFTDirection_Forward) {
    for (size_t i = 0; i < half; i++) re[2 * i] = c->realp[i * stride], re[2 * i + 1] = c->imagp[i * stride];
    fft(s, re, im, log2n, -1);
    for (size_t i = 0; i < half; i++) c->realp[i * stride] = 2 * re[i], c->imagp[i * stride] = 2 * im[i];
    c->imagp[0] = 2 * re[half];
  } else {
    re[0] = c->realp[0]; re[half] = c->imagp[0];
    for (size_t i = 1; i < half; i++) re[i] = re[n - i] = c->realp[i * stride], im[i] = c->imagp[i * stride], im[n - i] = -im[i];
    fft(s, re, im, log2n, 1);
    for (size_t i = 0; i < half; i++) c->realp[i * stride] = re[2 * i], c->imagp[i * stride] = re[2 * i + 1];
  }
  free(re);
}
void vDSP_ctoz(const DSPComplex *c, long ic, const DSPSplitComplex *z, long iz, unsigned long n) {
  for (unsigned long i = 0; i < n; i++) z->realp[i * iz] = c[i * ic / 2].real, z->imagp[i * iz] = c[i * ic / 2].imag;
}
void vDSP_ztoc(const DSPSplitComplex *z, long iz, DSPComplex *c, long ic, unsigned long n) {
  for (unsigned long i = 0; i < n; i++) c[i * ic / 2] = (DSPComplex){z->realp[i * iz], z->imagp[i * iz]};
}
void vDSP_zvabs(const DSPSplitComplex *a, long ia, float *c, long ic, unsigned long n) { for (unsigned long i = 0; i < n; i++) c[i * ic] = hypotf(a->realp[i * ia], a->imagp[i * ia]); }
void vDSP_zvmags(const DSPSplitComplex *a, long ia, float *c, long ic, unsigned long n) {
  for (unsigned long i = 0; i < n; i++) { float r = a->realp[i * ia], m = a->imagp[i * ia]; c[i * ic] = r * r + m * m; }
}
void vDSP_hann_window(float *c, unsigned long n, int flags) {
  double scale = flags & vDSP_HANN_NORM ? 0.8165 : 0.5;  // the scale Apple documents for a window that keeps the signal's power
  for (unsigned long i = 0, m = flags & vDSP_HALF_WINDOW ? (n + 1) / 2 : n; i < m; i++) c[i] = scale * (1 - cos(2 * M_PI * i / n));
}

vImage_Error vImageTableLookUp_Planar8(const vImage_Buffer *src, const vImage_Buffer *dst, const Pixel_8 *table, vImage_Flags flags) {
  if (!src || !dst || !src->data || !dst->data || !table) return kvImageNullPointerArgument;
  if (dst->width > src->width || dst->height > src->height) return kvImageRoiLargerThanInputBuffer;
  for (size_t y = 0; y < dst->height; y++) {
    const uint8_t *s = (const uint8_t *)src->data + y * src->rowBytes; uint8_t *d = (uint8_t *)dst->data + y * dst->rowBytes;
    for (size_t x = 0; x < dst->width; x++) d[x] = table[s[x]];
  }
  return kvImageNoError;
}
vImage_Error vImageCopyBuffer(const vImage_Buffer *src, const vImage_Buffer *dst, size_t size, vImage_Flags flags) {
  if (!src || !dst || !src->data || !dst->data) return kvImageNullPointerArgument;
  if (dst->width > src->width || dst->height > src->height) return kvImageRoiLargerThanInputBuffer;
  for (size_t y = 0; y < dst->height; y++) memmove((uint8_t *)dst->data + y * dst->rowBytes, (const uint8_t *)src->data + y * src->rowBytes, dst->width * size);
  return kvImageNoError;
}
vImage_Error vImageConvolve_Planar8(const vImage_Buffer *src, const vImage_Buffer *dst, void *temp, vImagePixelCount x0, vImagePixelCount y0, const int16_t *kernel, uint32_t kh, uint32_t kw, int32_t divisor, Pixel_8 background, vImage_Flags flags) {
  if (!src || !dst || !src->data || !dst->data || !kernel) return kvImageNullPointerArgument;
  if (kh % 2 == 0 || kw % 2 == 0) return kvImageInvalidKernelSize;
  if (x0 + dst->width > src->width || y0 + dst->height > src->height) return kvImageRoiLargerThanInputBuffer;
  if (!divisor) divisor = 1;
  const long w = src->width, h = src->height;
  for (size_t y = 0; y < dst->height; y++) for (size_t x = 0; x < dst->width; x++) {
    int64_t sum = 0;
    for (uint32_t j = 0; j < kh; j++) {
      const long sy = MAX(0, MIN(h - 1, (long)(y + y0 + j) - (long)(kh / 2)));
      const uint8_t *row = (const uint8_t *)src->data + sy * src->rowBytes;
      for (uint32_t i = 0; i < kw; i++) sum += (int64_t)kernel[j * kw + i] * row[MAX(0, MIN(w - 1, (long)(x + x0 + i) - (long)(kw / 2)))];
    }
    sum = (sum + (sum < 0 ? -divisor / 2 : divisor / 2)) / divisor;
    ((uint8_t *)dst->data)[y * dst->rowBytes + x] = (uint8_t)MAX(0, MIN(255, sum));
  }
  return kvImageNoError;
}
vImage_Error vImageFloodFill_Planar8(const vImage_Buffer *b, void *temp, vImagePixelCount seedX, vImagePixelCount seedY, Pixel_8 to, int connectivity, vImage_Flags flags) {
  if (!b || !b->data) return kvImageNullPointerArgument;
  if ((connectivity != 4 && connectivity != 8) || seedX >= b->width || seedY >= b->height) return kvImageInvalidParameter;
  uint8_t *p = b->data; const size_t w = b->width, h = b->height, stride = b->rowBytes; const uint8_t from = p[seedY * stride + seedX];
  if (from == to) return kvImageNoError;
  size_t *stack = malloc(w * h * sizeof(size_t)), n = 0;
  if (!stack) return kvImageMemoryAllocationError;
  p[seedY * stride + seedX] = to; stack[n++] = seedY * w + seedX;
  while (n) {
    const long at = stack[--n], x = at % w, y = at / w;
    for (int dy = -1; dy <= 1; dy++) for (int dx = -1; dx <= 1; dx++) {
      if ((!dx && !dy) || (connectivity == 4 && dx && dy)) continue;
      const long nx = x + dx, ny = y + dy;
      if (nx < 0 || ny < 0 || nx >= (long)w || ny >= (long)h || p[ny * stride + nx] != from) continue;
      p[ny * stride + nx] = to; stack[n++] = ny * w + nx;
    }
  }
  free(stack);
  return kvImageNoError;
}

// Any kind of pixel, one axis at a time, with doubles in between.
static double value(const uint8_t *p, int size) { return size == 1 ? *p : size == 2 ? *(const uint16_t *)p : *(const float *)p; }
static void put(uint8_t *p, int size, double v) {
  if (size == 4) *(float *)p = v;
  else if (size == 2) *(uint16_t *)p = clamp(lround(v), 0, 65535);
  else *p = clamp(lround(v), 0, 255);
}
static void scaleAny(const uint8_t *in, size_t inStep, long n, uint8_t *out, size_t outStep, long m, int size) {
  double ratio = (double)n / m;
  for (long i = 0; i < m; i++) {
    double sum = 0, total = 0;
    if (ratio <= 1) {
      double c = (i + 0.5) * ratio - 0.5, a = floor(c);
      sum = value(in + clamp(a, 0, n - 1) * inStep, size) * (1 - (c - a)) + value(in + clamp(a + 1, 0, n - 1) * inStep, size) * (c - a);
      total = 1;
    } else for (long j = i * ratio; j < n && j < (i + 1) * ratio; j++) {
      double w = fmin(j + 1, (i + 1) * ratio) - fmax(j, i * ratio);
      sum += value(in + j * inStep, size) * w, total += w;
    }
    put(out + i * outStep, size, sum / total);
  }
}
static vImage_Error scale(const vImage_Buffer *src, const vImage_Buffer *dst, vImage_Flags flags, int size, int channels) {
  if (flags & kvImageGetTempBufferSize) return 0;
  if (!src || !dst || !src->data || !dst->data) return kvImageNullPointerArgument;
  if (!src->width || !src->height || !dst->width || !dst->height) return kvImageInvalidParameter;
  size_t pixel = size * channels, row = dst->width * pixel;
  uint8_t *half = malloc(row * src->height);
  if (!half) return kvImageMemoryAllocationError;
  for (int c = 0; c < channels; c++) {
    for (size_t y = 0; y < src->height; y++) scaleAny(ROW(src, y) + c * size, pixel, src->width, half + y * row + c * size, pixel, dst->width, size);
    for (size_t x = 0; x < dst->width; x++) scaleAny(half + x * pixel + c * size, row, src->height, ROW(dst, 0) + x * pixel + c * size, dst->rowBytes, dst->height, size);
  }
  free(half);
  return kvImageNoError;
}
vImage_Error vImageScale_ARGB16U(const vImage_Buffer *s, const vImage_Buffer *d, void *t, vImage_Flags f) { return scale(s, d, f, 2, 4); }
vImage_Error vImageScale_ARGBFFFF(const vImage_Buffer *s, const vImage_Buffer *d, void *t, vImage_Flags f) { return scale(s, d, f, 4, 4); }
vImage_Error vImageScale_Planar16U(const vImage_Buffer *s, const vImage_Buffer *d, void *t, vImage_Flags f) { return scale(s, d, f, 2, 1); }
vImage_Error vImageScale_PlanarF(const vImage_Buffer *s, const vImage_Buffer *d, void *t, vImage_Flags f) { return scale(s, d, f, 4, 1); }
static vImage_Error dropFirst(const vImage_Buffer *src, const vImage_Buffer *dst, int size) {
  if (!src || !dst || !src->data || !dst->data) return kvImageNullPointerArgument;
  if (dst->width > src->width || dst->height > src->height) return kvImageRoiLargerThanInputBuffer;
  for (size_t y = 0; y < dst->height; y++)
    for (size_t x = 0; x < dst->width; x++) memmove(ROW(dst, y) + x * 3 * size, ROW(src, y) + (x * 4 + 1) * size, 3 * size);
  return kvImageNoError;
}
vImage_Error vImageConvert_ARGB8888toRGB888(const vImage_Buffer *s, const vImage_Buffer *d, vImage_Flags f) { return dropFirst(s, d, 1); }
vImage_Error vImageConvert_ARGB16UtoRGB16U(const vImage_Buffer *s, const vImage_Buffer *d, vImage_Flags f) { return dropFirst(s, d, 2); }
vImage_Error vImageConvert_ARGBFFFFtoRGBFFF(const vImage_Buffer *s, const vImage_Buffer *d, vImage_Flags f) { return dropFirst(s, d, 4); }

// Simple vector functions, as in Swift's Vectors.swift.
void vDSP_vadd(const float *a, vDSP_Stride ia, const float *b, vDSP_Stride ib, float *c, vDSP_Stride ic, vDSP_Length n) { for (vDSP_Length i = 0; i < n; i++) c[i * ic] = a[i * ia] + b[i * ib]; }
void vDSP_vsub(const float *b, vDSP_Stride ib, const float *a, vDSP_Stride ia, float *c, vDSP_Stride ic, vDSP_Length n) { for (vDSP_Length i = 0; i < n; i++) c[i * ic] = a[i * ia] - b[i * ib]; }
void vDSP_vmul(const float *a, vDSP_Stride ia, const float *b, vDSP_Stride ib, float *c, vDSP_Stride ic, vDSP_Length n) { for (vDSP_Length i = 0; i < n; i++) c[i * ic] = a[i * ia] * b[i * ib]; }
void vDSP_vdiv(const float *b, vDSP_Stride ib, const float *a, vDSP_Stride ia, float *c, vDSP_Stride ic, vDSP_Length n) { for (vDSP_Length i = 0; i < n; i++) c[i * ic] = a[i * ia] / b[i * ib]; }
void vDSP_vsmul(const float *a, vDSP_Stride ia, const float *b, float *c, vDSP_Stride ic, vDSP_Length n) { const float k = *b; for (vDSP_Length i = 0; i < n; i++) c[i * ic] = a[i * ia] * k; }
void vDSP_vsadd(const float *a, vDSP_Stride ia, const float *b, float *c, vDSP_Stride ic, vDSP_Length n) { const float k = *b; for (vDSP_Length i = 0; i < n; i++) c[i * ic] = a[i * ia] + k; }
void vDSP_vsdiv(const float *a, vDSP_Stride ia, const float *b, float *c, vDSP_Stride ic, vDSP_Length n) { const float k = *b; for (vDSP_Length i = 0; i < n; i++) c[i * ic] = a[i * ia] / k; }
void vDSP_vsma(const float *a, vDSP_Stride ia, const float *b, const float *c, vDSP_Stride ic, float *d, vDSP_Stride id, vDSP_Length n) { const float k = *b; for (vDSP_Length i = 0; i < n; i++) d[i * id] = a[i * ia] * k + c[i * ic]; }
void vDSP_vma(const float *a, vDSP_Stride ia, const float *b, vDSP_Stride ib, const float *c, vDSP_Stride ic, float *d, vDSP_Stride id, vDSP_Length n) { for (vDSP_Length i = 0; i < n; i++) d[i * id] = a[i * ia] * b[i * ib] + c[i * ic]; }
void vDSP_sve(const float *a, vDSP_Stride ia, float *c, vDSP_Length n) { float t = 0; for (vDSP_Length i = 0; i < n; i++) t += a[i * ia]; *c = t; }
void vDSP_svesq(const float *a, vDSP_Stride ia, float *c, vDSP_Length n) { float t = 0; for (vDSP_Length i = 0; i < n; i++) t += a[i * ia] * a[i * ia]; *c = t; }
void vDSP_svemg(const float *a, vDSP_Stride ia, float *c, vDSP_Length n) { float t = 0; for (vDSP_Length i = 0; i < n; i++) t += fabsf(a[i * ia]); *c = t; }
void vDSP_meanv(const float *a, vDSP_Stride ia, float *c, vDSP_Length n) { float t = 0; for (vDSP_Length i = 0; i < n; i++) t += a[i * ia]; *c = t / n; }
void vDSP_measqv(const float *a, vDSP_Stride ia, float *c, vDSP_Length n) { float t = 0; for (vDSP_Length i = 0; i < n; i++) t += a[i * ia] * a[i * ia]; *c = t / n; }
void vDSP_rmsqv(const float *a, vDSP_Stride ia, float *c, vDSP_Length n) { float t = 0; for (vDSP_Length i = 0; i < n; i++) t += a[i * ia] * a[i * ia]; *c = sqrtf(t / n); }
void vDSP_maxv(const float *a, vDSP_Stride ia, float *c, vDSP_Length n) { float t = -INFINITY; for (vDSP_Length i = 0; i < n; i++) t = fmaxf(t, a[i * ia]); *c = t; }
void vDSP_minv(const float *a, vDSP_Stride ia, float *c, vDSP_Length n) { float t = INFINITY; for (vDSP_Length i = 0; i < n; i++) t = fminf(t, a[i * ia]); *c = t; }
void vDSP_maxmgv(const float *a, vDSP_Stride ia, float *c, vDSP_Length n) { float t = 0; for (vDSP_Length i = 0; i < n; i++) t = fmaxf(t, fabsf(a[i * ia])); *c = t; }
void vDSP_minmgv(const float *a, vDSP_Stride ia, float *c, vDSP_Length n) { float t = INFINITY; for (vDSP_Length i = 0; i < n; i++) t = fminf(t, fabsf(a[i * ia])); *c = t; }
void vDSP_dotpr(const float *a, vDSP_Stride ia, const float *b, vDSP_Stride ib, float *c, vDSP_Length n) { float t = 0; for (vDSP_Length i = 0; i < n; i++) t += a[i * ia] * b[i * ib]; *c = t; }
void vDSP_vclr(float *c, vDSP_Stride ic, vDSP_Length n) { for (vDSP_Length i = 0; i < n; i++) c[i * ic] = 0; }
void vDSP_vfill(const float *a, float *c, vDSP_Stride ic, vDSP_Length n) { const float k = *a; for (vDSP_Length i = 0; i < n; i++) c[i * ic] = k; }
void vDSP_vclip(const float *a, vDSP_Stride ia, const float *b, const float *c, float *d, vDSP_Stride id, vDSP_Length n) { const float low = *b, high = *c; for (vDSP_Length i = 0; i < n; i++) d[i * id] = fminf(fmaxf(a[i * ia], low), high); }
void vDSP_vabs(const float *a, vDSP_Stride ia, float *c, vDSP_Stride ic, vDSP_Length n) { for (vDSP_Length i = 0; i < n; i++) c[i * ic] = fabsf(a[i * ia]); }
void vDSP_vneg(const float *a, vDSP_Stride ia, float *c, vDSP_Stride ic, vDSP_Length n) { for (vDSP_Length i = 0; i < n; i++) c[i * ic] = -a[i * ia]; }
void vDSP_vsq(const float *a, vDSP_Stride ia, float *c, vDSP_Stride ic, vDSP_Length n) { for (vDSP_Length i = 0; i < n; i++) c[i * ic] = a[i * ia] * a[i * ia]; }
void vDSP_vramp(const float *a, const float *b, float *c, vDSP_Stride ic, vDSP_Length n) { const float from = *a, step = *b; for (vDSP_Length i = 0; i < n; i++) c[i * ic] = from + i * step; }
void vDSP_vdbcon(const float *a, vDSP_Stride ia, const float *b, float *c, vDSP_Stride ic, vDSP_Length n, unsigned int f) { const float zero = *b; for (vDSP_Length i = 0; i < n; i++) c[i * ic] = log10f(a[i * ia] / zero) * (f ? 20 : 10); }
void vDSP_vflt16(const short *a, vDSP_Stride ia, float *c, vDSP_Stride ic, vDSP_Length n) { for (vDSP_Length i = 0; i < n; i++) c[i * ic] = a[i * ia]; }
void vDSP_vfltu8(const unsigned char *a, vDSP_Stride ia, float *c, vDSP_Stride ic, vDSP_Length n) { for (vDSP_Length i = 0; i < n; i++) c[i * ic] = a[i * ia]; }
void vDSP_vfix16(const float *a, vDSP_Stride ia, short *c, vDSP_Stride ic, vDSP_Length n) { for (vDSP_Length i = 0; i < n; i++) c[i * ic] = fmaxf(-32768, fminf(32767, a[i * ia])); }
void vDSP_vfixu8(const float *a, vDSP_Stride ia, unsigned char *c, vDSP_Stride ic, vDSP_Length n) { for (vDSP_Length i = 0; i < n; i++) c[i * ic] = fmaxf(0, fminf(255, a[i * ia])); }
void vDSP_vswap(float *a, vDSP_Stride ia, float *b, vDSP_Stride ib, vDSP_Length n) { for (vDSP_Length i = 0; i < n; i++) { const float x = a[i * ia]; a[i * ia] = b[i * ib], b[i * ib] = x; } }
void vDSP_mmul(const float *a, vDSP_Stride ia, const float *b, vDSP_Stride ib, float *c, vDSP_Stride ic, vDSP_Length m, vDSP_Length n, vDSP_Length p) {
  for (vDSP_Length y = 0; y < m; y++) for (vDSP_Length x = 0; x < n; x++) {
    float t = 0;
    for (vDSP_Length k = 0; k < p; k++) t += a[(y * p + k) * ia] * b[(k * n + x) * ib];
    c[(y * n + x) * ic] = t;
  }
}
