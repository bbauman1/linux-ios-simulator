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
