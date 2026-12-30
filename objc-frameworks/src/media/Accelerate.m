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
