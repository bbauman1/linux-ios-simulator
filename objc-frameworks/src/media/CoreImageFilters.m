// The Core Image filters that apps written in Objective-C use most, on 8-bit premultiplied sRGB pixels.
// They calculate in linear light, as Core Image does by default.
#import <CoreImage/CoreImage.h>
#import <UIKit/UIKit.h>
#include <math.h>

typedef void (^Draw)(CGContextRef c);
@interface CIImage (SIM)
+ (CIImage *)simImage:(CGRect)extent draw:(Draw)draw;
- (void)simDraw:(CGContextRef)c;
@end

typedef struct { int x, y, w, h; uint8_t *p; } Pixels;  // rows go up, like Core Image's y axis
static Pixels blank(int x, int y, int w, int h) { return (Pixels){x, y, w, h, calloc((size_t)w * h + 1, 4)}; }
static CGContextRef over(Pixels a) {
  CGColorSpaceRef rgb = CGColorSpaceCreateDeviceRGB();
  CGContextRef c = CGBitmapContextCreate(a.p, a.w, a.h, 8, a.w * 4, rgb, (CGBitmapInfo)kCGImageAlphaPremultipliedLast);
  CGColorSpaceRelease(rgb);
  return c;
}
// A bitmap's first row is its top one. Turning the pixels once keeps the arithmetic below simple.
static void turn(Pixels a) {
  size_t n = a.w * 4;
  uint8_t *line = malloc(n + 1);
  for (int y = 0; y < a.h / 2; y++) {
    uint8_t *u = a.p + y * n, *v = a.p + (a.h - 1 - y) * n;
    memcpy(line, u, n), memcpy(u, v, n), memcpy(v, line, n);
  }
  free(line);
}
static Pixels pixelsOf(CIImage *i, int x, int y, int w, int h) {
  Pixels a = blank(x, y, w, h);
  CGContextRef c = i ? over(a) : NULL;
  if (!c) return a;
  CGContextTranslateCTM(c, -x, -y);
  [i simDraw:c];
  CGContextRelease(c);
  turn(a);
  return a;
}
// An image that computes the pixels it is asked for.
static CIImage *computed(CGRect extent, void (^fill)(Pixels out)) {
  return [CIImage simImage:extent draw:^(CGContextRef c) {
    CGRect r = CGRectIntersection(CGContextGetClipBoundingBox(c), extent);
    if (CGRectIsEmpty(r) || CGRectIsInfinite(r)) return;
    r = CGRectIntegral(r);
    Pixels a = blank(r.origin.x, r.origin.y, r.size.width, r.size.height);
    fill(a);
    turn(a);
    CGContextRef from = over(a);
    CGImageRef image = from ? CGBitmapContextCreateImage(from) : NULL;
    if (image) { CGContextClipToRect(c, extent); CGContextSetInterpolationQuality(c, kCGInterpolationNone); CGContextDrawImage(c, r, image); }
    CGImageRelease(image);
    CGContextRelease(from);
    free(a.p);
  }];
}

typedef struct { float r, g, b, a; } Color;  // linear light, premultiplied
static float light[256];
static uint8_t shown[4096];  // from linear light to a byte, fine enough below the first step too
__attribute__((constructor)) static void tables(void) {
  for (int i = 0; i < 256; i++) { float v = i / 255.f; light[i] = v <= 0.04045f ? v / 12.92f : powf((v + 0.055f) / 1.055f, 2.4f); }
  for (int i = 0; i < 4096; i++) { float v = i / 4095.f; shown[i] = 255 * (v <= 0.0031308f ? v * 12.92f : 1.055f * powf(v, 1 / 2.4f) - 0.055f) + 0.5f; }
}
static Color colorAt(const uint8_t *p) {
  if (p[3] == 255) return (Color){light[p[0]], light[p[1]], light[p[2]], 1};
  if (!p[3]) return (Color){0};
  float a = p[3] / 255.f;
#define L(i) (light[MIN(255, (p[i] * 255 + p[3] / 2) / p[3])] * a)
  return (Color){L(0), L(1), L(2), a};
#undef L
}
static void store(uint8_t *p, Color c) {
  float a = fminf(fmaxf(c.a, 0), 1);
  if (a <= 0) { memset(p, 0, 4); return; }
#define S(v) (uint8_t)(shown[(int)(fminf(fmaxf((v) / a, 0), 1) * 4095 + 0.5f)] * a + 0.5f)
  p[0] = S(c.r), p[1] = S(c.g), p[2] = S(c.b), p[3] = a * 255 + 0.5f;
#undef S
}
// `f` gets and returns colors that aren't multiplied by their alpha.
static CIImage *recolored(CIImage *image, Color (^f)(Color)) {
  return computed(image.extent, ^(Pixels out) {
    Pixels in = pixelsOf(image, out.x, out.y, out.w, out.h);
    for (size_t i = 0, n = (size_t)out.w * out.h * 4; i < n; i += 4) {
      Color c = colorAt(in.p + i);
      if (c.a > 0) c.r /= c.a, c.g /= c.a, c.b /= c.a;
      c = f(c);
      float a = fminf(fmaxf(c.a, 0), 1);
      store(out.p + i, (Color){fminf(fmaxf(c.r, 0), 1) * a, fminf(fmaxf(c.g, 0), 1) * a, fminf(fmaxf(c.b, 0), 1) * a, a});
    }
    free(in.p);
  });
}
// `f` gets premultiplied colors: the picture, what is behind it, the mask.
static CIImage *combined(CGRect extent, CIImage *a, CIImage *b, CIImage *m, Color (^f)(Color, Color, Color)) {
  return computed(extent, ^(Pixels out) {
    Pixels p = pixelsOf(a, out.x, out.y, out.w, out.h), q = pixelsOf(b, out.x, out.y, out.w, out.h), r = pixelsOf(m, out.x, out.y, out.w, out.h);
    for (size_t i = 0, n = (size_t)out.w * out.h * 4; i < n; i += 4) store(out.p + i, f(colorAt(p.p + i), colorAt(q.p + i), colorAt(r.p + i)));
    free(p.p), free(q.p), free(r.p);
  });
}
static Color mix(Color a, Color b, float t) { return (Color){a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, a.a + (b.a - a.a) * t}; }
static CGRect grown(CGRect r, CGFloat by) { return CGRectIsInfinite(r) || CGRectIsNull(r) ? r : CGRectInset(r, -by, -by); }

static CIImage *blurred(CIImage *image, double sigma) {
  if (!(sigma > 0)) return image;
  int reach = ceil(sigma * 3);
  return computed(grown(image.extent, reach), ^(Pixels out) {
    float *kernel = malloc((reach + 1) * sizeof(float)), sum = 0;
    for (int i = 0; i <= reach; i++) kernel[i] = expf(-(float)(i * i) / (2 * sigma * sigma)), sum += i ? 2 * kernel[i] : kernel[i];
    for (int i = 0; i <= reach; i++) kernel[i] /= sum;
    int W = out.w + 2 * reach, H = out.h + 2 * reach;
    Pixels in = pixelsOf(image, out.x - reach, out.y - reach, W, H);
    float *lit = malloc((size_t)W * H * sizeof(Color)), *half = malloc((size_t)out.w * H * sizeof(Color));
    dispatch_apply(H, dispatch_get_global_queue(0, 0), ^(size_t y) {
      for (int x = 0; x < W; x++) ((Color *)lit)[y * W + x] = colorAt(in.p + (y * W + x) * 4);
      for (int x = 0; x < out.w; x++) for (int k = 0; k < 4; k++) {
        const float *p = lit + (y * W + x + reach) * 4 + k;
        float v = p[0] * kernel[0];
        for (int i = 1; i <= reach; i++) v += (p[-i * 4] + p[i * 4]) * kernel[i];
        half[(y * out.w + x) * 4 + k] = v;
      }
    });
    size_t row = out.w * 4;
    dispatch_apply(out.h, dispatch_get_global_queue(0, 0), ^(size_t y) {
      const float *mid = half + (y + reach) * row;
      float *line = malloc((row + 1) * sizeof(float));
      for (size_t x = 0; x < row; x++) {
        float v = mid[x] * kernel[0];
        for (int i = 1; i <= reach; i++) v += (mid[(ptrdiff_t)x - i * (ptrdiff_t)row] + mid[x + i * row]) * kernel[i];
        line[x] = v;
      }
      for (int x = 0; x < out.w; x++) store(out.p + y * row + x * 4, ((Color *)line)[x]);
      free(line);
    });
    free(lit), free(half), free(in.p), free(kernel);
  });
}
static CIImage *widest(CIImage *image, int reach) {
  if (reach <= 0) return image;
  return computed(grown(image.extent, reach), ^(Pixels out) {
    int W = out.w + 2 * reach;
    Pixels in = pixelsOf(image, out.x - reach, out.y - reach, W, out.h + 2 * reach);
    for (int y = 0; y < out.h; y++) for (int x = 0; x < out.w; x++) for (int j = 0; j <= 2 * reach; j++) for (int i = 0; i <= 2 * reach; i++) {
      if ((i - reach) * (i - reach) + (j - reach) * (j - reach) > reach * reach) continue;
      const uint8_t *p = in.p + ((size_t)(y + j) * W + x + i) * 4;
      uint8_t *o = out.p + ((size_t)y * out.w + x) * 4;
      for (int k = 0; k < 4; k++) if (p[k] > o[k]) o[k] = p[k];
    }
    free(in.p);
  });
}
// The picture's edge pixels go on for ever.
static CIImage *clamped(CIImage *image) {
  CGRect e = image.extent;
  if (CGRectIsInfinite(e) || CGRectIsEmpty(e)) return image;
  e = CGRectIntegral(e);
  int x0 = e.origin.x, y0 = e.origin.y, w = e.size.width, h = e.size.height;
  return computed(CGRectInfinite, ^(Pixels out) {
    Pixels in = pixelsOf(image, x0, y0, w, h);
    for (int y = 0; y < out.h; y++) for (int x = 0; x < out.w; x++) {
      int sx = MIN(MAX(out.x + x - x0, 0), w - 1), sy = MIN(MAX(out.y + y - y0, 0), h - 1);
      memcpy(out.p + ((size_t)y * out.w + x) * 4, in.p + ((size_t)sy * w + sx) * 4, 4);
    }
    free(in.p);
  });
}

#pragma mark QR codes, as ISO/IEC 18004 describes them. The text goes in as bytes.
static const uint8_t checkBytes[4][40] = {
  {7, 10, 15, 20, 26, 18, 20, 24, 30, 18, 20, 24, 26, 30, 22, 24, 28, 30, 28, 28, 28, 28, 30, 30, 26, 28, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30},
  {10, 16, 26, 18, 24, 16, 18, 22, 22, 26, 30, 22, 22, 24, 24, 28, 28, 26, 26, 26, 26, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28},
  {13, 22, 18, 26, 18, 24, 18, 22, 20, 24, 28, 26, 24, 20, 30, 24, 28, 28, 26, 30, 28, 30, 30, 30, 30, 28, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30},
  {17, 28, 22, 16, 22, 28, 26, 26, 24, 28, 24, 28, 22, 24, 24, 30, 28, 28, 26, 28, 30, 24, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30}};
static const uint8_t blockCounts[4][40] = {
  {1, 1, 1, 1, 1, 2, 2, 2, 2, 4, 4, 4, 4, 4, 6, 6, 6, 6, 7, 8, 8, 9, 9, 10, 12, 12, 12, 13, 14, 15, 16, 17, 18, 19, 19, 20, 21, 22, 24, 25},
  {1, 1, 1, 2, 2, 4, 4, 4, 5, 5, 5, 8, 9, 9, 10, 10, 11, 13, 14, 16, 17, 17, 18, 20, 21, 23, 25, 26, 28, 29, 31, 33, 35, 37, 38, 40, 43, 45, 47, 49},
  {1, 1, 2, 2, 4, 4, 6, 6, 8, 8, 8, 10, 12, 16, 12, 17, 16, 18, 21, 20, 23, 23, 25, 27, 29, 34, 34, 35, 38, 40, 43, 45, 48, 51, 53, 56, 59, 62, 65, 68},
  {1, 1, 2, 4, 4, 4, 5, 6, 8, 8, 11, 11, 16, 16, 18, 16, 19, 21, 25, 25, 25, 34, 30, 32, 35, 37, 40, 42, 45, 48, 51, 54, 57, 60, 63, 66, 70, 74, 77, 81}};
typedef struct { int size; uint8_t dark[177][177], fixed[177][177]; } Code;
static int modules(int v) {
  int n = (16 * v + 128) * v + 64;
  if (v >= 2) { int k = v / 7 + 2; n -= (25 * k - 10) * k - 55; if (v >= 7) n -= 36; }
  return n;
}
static uint8_t times(uint8_t a, uint8_t b) { int z = 0; for (int i = 7; i >= 0; i--) z = (z << 1) ^ ((z >> 7) * 0x11D), z ^= ((b >> i) & 1) * a; return z; }
static BOOL masks(int m, int x, int y) {
  switch (m) {
    case 0: return (x + y) % 2 == 0;
    case 1: return y % 2 == 0;
    case 2: return x % 3 == 0;
    case 3: return (x + y) % 3 == 0;
    case 4: return (x / 3 + y / 2) % 2 == 0;
    case 5: return x * y % 2 + x * y % 3 == 0;
    case 6: return (x * y % 2 + x * y % 3) % 2 == 0;
    default: return ((x + y) % 2 + x * y % 3) % 2 == 0;
  }
}
static void set(Code *q, int x, int y, BOOL on) { if (x >= 0 && y >= 0 && x < q->size && y < q->size) q->dark[y][x] = on, q->fixed[y][x] = 1; }
static void putMask(Code *q, int m) { for (int y = 0; y < q->size; y++) for (int x = 0; x < q->size; x++) if (!q->fixed[y][x] && masks(m, x, y)) q->dark[y][x] ^= 1; }
static void putFormat(Code *q, int row, int m) {
  int value = (int[]){1, 0, 3, 2}[row] << 3 | m, rest = value, n = q->size;
  for (int i = 0; i < 10; i++) rest = (rest << 1) ^ ((rest >> 9) * 0x537);
  int all = (value << 10 | rest) ^ 0x5412;
#define BIT(i) ((all >> (i)) & 1)
  for (int i = 0; i <= 5; i++) set(q, 8, i, BIT(i));
  set(q, 8, 7, BIT(6)), set(q, 8, 8, BIT(7)), set(q, 7, 8, BIT(8));
  for (int i = 9; i < 15; i++) set(q, 14 - i, 8, BIT(i));
  for (int i = 0; i < 8; i++) set(q, n - 1 - i, 8, BIT(i));
  for (int i = 8; i < 15; i++) set(q, 8, n - 15 + i, BIT(i));
#undef BIT
  set(q, 8, n - 8, YES);
}
// How hard it is to read: long runs, squares, things that look like corners, and much more of one color.
static int penalty(const Code *q) {
  int n = q->size, sum = 0, share = 0;
  for (int turned = 0; turned < 2; turned++) for (int i = 0; i < n; i++) {
    uint8_t line[177];
    for (int j = 0; j < n; j++) line[j] = turned ? q->dark[j][i] : q->dark[i][j];
    for (int j = 1, run = 1; j <= n; j++) { if (j < n && line[j] == line[j - 1]) run++; else { if (run >= 5) sum += run - 2; run = 1; } }
    for (int j = 0; j + 7 <= n; j++) {
      if (memcmp(line + j, (uint8_t[]){1, 0, 1, 1, 1, 0, 1}, 7)) continue;
      BOOL before = YES, after = YES;
      for (int k = 1; k <= 4; k++) if (j - k >= 0 && line[j - k]) before = NO;
      for (int k = 7; k <= 10; k++) if (j + k < n && line[j + k]) after = NO;
      if (before || after) sum += 40;
    }
  }
  for (int y = 0; y < n; y++) for (int x = 0; x < n; x++) {
    share += q->dark[y][x];
    if (y + 1 < n && x + 1 < n && q->dark[y][x] == q->dark[y][x + 1] && q->dark[y][x] == q->dark[y + 1][x] && q->dark[y][x] == q->dark[y + 1][x + 1]) sum += 3;
  }
  return sum + abs(share * 20 - n * n * 10) / (n * n) * 10;
}
static Code *makeCode(NSData *text, int row) {
  int version = 1, length = (int)text.length, room = 0;
  for (; version <= 40; version++) {
    room = 8 * (modules(version) / 8 - checkBytes[row][version - 1] * blockCounts[row][version - 1]);
    if (4 + (version < 10 ? 8 : 16) + 8 * (long)length <= room) break;
  }
  if (version > 40) return NULL;
  uint8_t data[3000] = {0};
  __block int at = 0;
  uint8_t *into = data;
  void (^put)(int, int) = ^(int v, int count) { while (count--) { into[at / 8] |= ((v >> count) & 1) << (7 - at % 8); at++; } };
  put(4, 4), put(length, version < 10 ? 8 : 16);
  for (int i = 0; i < length; i++) put(((const uint8_t *)text.bytes)[i], 8);
  put(0, MIN(4, room - at)), put(0, (8 - at % 8) % 8);
  for (int filler = 0xEC; at < room; filler ^= 0xEC ^ 0x11) put(filler, 8);

  // Check bytes after Reed and Solomon
  int degree = checkBytes[row][version - 1], blocks = blockCounts[row][version - 1], total = modules(version) / 8;
  uint8_t divisor[30] = {0}, root = 1, checks[81][30] = {{0}}, words[3800];
  divisor[degree - 1] = 1;
  for (int i = 0; i < degree; i++, root = times(root, 2)) for (int j = 0; j < degree; j++) { divisor[j] = times(divisor[j], root); if (j + 1 < degree) divisor[j] ^= divisor[j + 1]; }
  int few = blocks - total % blocks, each = total / blocks - degree, starts[81], from = 0, count = 0;
  for (int b = 0; b < blocks; b++) {
    int size = each + (b >= few);
    starts[b] = from;
    for (int i = 0; i < size; i++) {
      uint8_t factor = data[from + i] ^ checks[b][0];
      memmove(checks[b], checks[b] + 1, degree - 1), checks[b][degree - 1] = 0;
      for (int j = 0; j < degree; j++) checks[b][j] ^= times(divisor[j], factor);
    }
    from += size;
  }
  for (int i = 0; i <= each; i++) for (int b = 0; b < blocks; b++) if (i < each + (b >= few)) words[count++] = data[starts[b] + i];
  for (int i = 0; i < degree; i++) for (int b = 0; b < blocks; b++) words[count++] = checks[b][i];

  // The square
  Code *q = calloc(1, sizeof *q);
  int n = q->size = version * 4 + 17;
  for (int i = 0; i < n; i++) set(q, 6, i, i % 2 == 0), set(q, i, 6, i % 2 == 0);
  for (int k = 0; k < 3; k++) for (int dy = -4; dy <= 4; dy++) for (int dx = -4; dx <= 4; dx++) { int far = MAX(abs(dx), abs(dy)); set(q, (k == 1 ? n - 4 : 3) + dx, (k == 2 ? n - 4 : 3) + dy, far != 2 && far != 4); }
  if (version > 1) {
    int places[7] = {6}, c = version / 7 + 2, step = (version * 8 + c * 3 + 5) / (c * 4 - 4) * 2;
    for (int i = 1; i < c; i++) places[i] = version * 4 + 10 - (c - 1 - i) * step;
    for (int i = 0; i < c; i++) for (int j = 0; j < c; j++) {
      if ((i == 0 && j == 0) || (i == 0 && j == c - 1) || (i == c - 1 && j == 0)) continue;
      for (int dy = -2; dy <= 2; dy++) for (int dx = -2; dx <= 2; dx++) set(q, places[i] + dx, places[j] + dy, MAX(abs(dx), abs(dy)) != 1);
    }
  }
  putFormat(q, row, 0);
  if (version >= 7) {
    int rest = version;
    for (int i = 0; i < 12; i++) rest = (rest << 1) ^ ((rest >> 11) * 0x1F25);
    int all = version << 12 | rest;
    for (int i = 0; i < 18; i++) { BOOL on = (all >> i) & 1; int a = n - 11 + i % 3, b = i / 3; set(q, a, b, on), set(q, b, a, on); }
  }
  int next = 0;
  for (int step = n - 1; step > 0; step -= 2) {
    int right = step <= 6 ? step - 1 : step;
    for (int v = 0; v < n; v++) for (int j = 0; j < 2; j++) {
      int x = right - j, y = ((right + 1) & 2) == 0 ? n - 1 - v : v;
      if (!q->fixed[y][x] && next < count * 8) q->dark[y][x] = (words[next >> 3] >> (7 - (next & 7))) & 1, next++;
    }
  }
  int best = 0, least = INT_MAX;
  for (int m = 0; m < 8; m++) { putMask(q, m), putFormat(q, row, m); int p = penalty(q); putMask(q, m); if (p < least) least = p, best = m; }
  putMask(q, best), putFormat(q, row, best);
  return q;
}
static CIImage *codeImage(NSData *text, NSString *level) {
  NSUInteger row = [@"LMQH" rangeOfString:level.length ? level : @"M"].location;
  Code *q = [text isKindOfClass:NSData.class] ? makeCode(text, row == NSNotFound ? 1 : (int)row) : NULL;
  if (!q) return nil;
  int n = q->size + 2;  // one white pixel all around, as Core Image leaves it
  NSMutableData *look = [NSMutableData dataWithLength:n * n];
  uint8_t *l = look.mutableBytes;
  for (int y = 0; y < q->size; y++) for (int x = 0; x < q->size; x++) l[(n - 2 - y) * n + x + 1] = q->dark[y][x];
  free(q);
  return computed(CGRectMake(0, 0, n, n), ^(Pixels out) {
    const uint8_t *at = look.bytes;
    for (int y = 0; y < out.h; y++) for (int x = 0; x < out.w; x++) {
      int sx = out.x + x, sy = out.y + y;
      if (sx < 0 || sy < 0 || sx >= n || sy >= n) continue;
      uint8_t *p = out.p + ((size_t)y * out.w + x) * 4;
      p[0] = p[1] = p[2] = at[sy * n + sx] ? 0 : 255, p[3] = 255;
    }
  });
}

#pragma mark By name
CIImage *SIMClampedImage(CIImage *image) { return clamped(image); }
CIImage *SIMBlurredImage(CIImage *image, double sigma) { return blurred(image, sigma); }
// `known` says whether the filter exists at all.
CIImage *SIMFilteredImage(NSString *name, NSDictionary *v, BOOL *known) {
  *known = YES;
  double (^number)(NSString *, double) = ^(NSString *k, double normal) { NSNumber *n = v[k]; return [n respondsToSelector:@selector(doubleValue)] ? n.doubleValue : normal; };
  CIImage *image = v[@"inputImage"], *behind = v[@"inputBackgroundImage"], *mask = v[@"inputMaskImage"];
  if ([name isEqual:@"CIQRCodeGenerator"]) return codeImage(v[@"inputMessage"], v[@"inputCorrectionLevel"]);
  if ([name isEqual:@"CISourceOverCompositing"]) return image && behind ? [image imageByCompositingOverImage:behind] : image ?: behind;
  if ([name isEqual:@"CISourceAtopCompositing"])
    return image && behind ? combined(CGRectUnion(image.extent, behind.extent), image, behind, nil, ^(Color a, Color b, Color m) { return (Color){a.r * b.a + b.r * (1 - a.a), a.g * b.a + b.g * (1 - a.a), a.b * b.a + b.b * (1 - a.a), b.a}; }) : nil;
  BOOL byAlpha = [name isEqual:@"CIBlendWithAlphaMask"];
  if (byAlpha || [name isEqual:@"CIBlendWithMask"]) {
    if (!image || !mask) return image;
    return combined(behind ? CGRectUnion(image.extent, behind.extent) : image.extent, image, behind, mask, ^(Color a, Color b, Color m) { return mix(b, a, byAlpha ? m.a : 0.2126f * m.r + 0.7152f * m.g + 0.0722f * m.b); });
  }
  if ([name isEqual:@"CIGaussianBlur"]) return image ? blurred(image, number(@"inputRadius", 10)) : nil;
  if ([name isEqual:@"CIAffineClamp"]) {
    NSValue *t = v[@"inputTransform"];
    return image ? clamped([t isKindOfClass:NSValue.class] ? [image imageByApplyingTransform:t.CGAffineTransformValue] : image) : nil;
  }
  if ([name isEqual:@"CIMorphologyMaximum"]) return image ? widest(image, number(@"inputRadius", 0)) : nil;
  if ([name isEqual:@"CILanczosScaleTransform"]) {
    double s = number(@"inputScale", 1), ratio = number(@"inputAspectRatio", 1);
    return s > 0 && ratio > 0 ? [image imageByApplyingTransform:CGAffineTransformMakeScale(s * ratio, s)] : nil;
  }
  if ([name isEqual:@"CIColorControls"]) {
    float s = number(@"inputSaturation", 1), b = number(@"inputBrightness", 0), k = number(@"inputContrast", 1);
    return image ? recolored(image, ^(Color c) {
      float grey = 0.2126f * c.r + 0.7152f * c.g + 0.0722f * c.b;
#define P(x) ((grey + (x - grey) * s + b - 0.5f) * k + 0.5f)
      return (Color){P(c.r), P(c.g), P(c.b), c.a};
#undef P
    }) : nil;
  }
  if ([name isEqual:@"CIColorMatrix"]) {
    if (!image) return nil;
    float m[5][4];
    NSArray *keys = @[@"inputRVector", @"inputGVector", @"inputBVector", @"inputAVector", @"inputBiasVector"];
    for (int i = 0; i < 5; i++) { CIVector *row = v[keys[i]]; for (int j = 0; j < 4; j++) m[i][j] = row ? [row valueAtIndex:j] : i == j; }
    NSData *kept = [NSData dataWithBytes:m length:sizeof m];
    return recolored(image, ^(Color c) {
      const float(*t)[4] = kept.bytes;
#define ROW(i) (t[i][0] * c.r + t[i][1] * c.g + t[i][2] * c.b + t[i][3] * c.a + t[4][i])
      return (Color){ROW(0), ROW(1), ROW(2), ROW(3)};
#undef ROW
    });
  }
  *known = NO;
  return image;
}
