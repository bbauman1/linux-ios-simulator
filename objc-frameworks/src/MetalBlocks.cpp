// Compressed textures are unpacked when an app fills them. BC and ETC use Sergii Kudlai's bcdec and etcdec (third_party/).
// ASTC is written after the Khronos Data Format Specification, section "ASTC Compressed Texture Image Formats".
// PVRTC is written after the same specification, section "PVRTC Compressed Texture Image Formats".
#include "MetalBlocks.h"
#include <algorithm>
#include <cstring>
#define BCDEC_STATIC
#define BCDEC_BC4BC5_PRECISE
#define BCDEC_IMPLEMENTATION
#include "third_party/bcdec.h"
#define ETCDEC_STATIC
#define ETCDEC_IMPLEMENTATION
#include "third_party/etcdec.h"

namespace {
// MTLPixelFormat
enum { RGBA8 = 70, RGBA8sRGB = 71, RG32Float = 105, R32Float = 55, RGBA16Float = 115 };

struct Bits {
  uint8_t b[16];
  uint32_t get(int at, int n) const { uint32_t v = 0; for (int i = 0; i < n; i++) if (at + i < 128) v |= uint32_t(b[(at + i) >> 3] >> ((at + i) & 7) & 1) << i; return v; }
};

// Numbers from 0 up to 2, 3, 4, 5, 6, 8 … 256 choices: bits, and maybe a digit of base 3 or 5 above them
struct Range { uint8_t trits, quints, bits; };
const Range ranges[21] = {{0, 0, 1}, {1, 0, 0}, {0, 0, 2}, {0, 1, 0}, {1, 0, 1}, {0, 0, 3}, {0, 1, 1}, {1, 0, 2}, {0, 0, 4}, {0, 1, 2}, {1, 0, 3},
                          {0, 0, 5}, {0, 1, 3}, {1, 0, 4}, {0, 0, 6}, {0, 1, 4}, {1, 0, 5}, {0, 0, 7}, {0, 1, 5}, {1, 0, 6}, {0, 0, 8}};
int length(const Range &r, int n) { return n * r.bits + (r.trits ? (8 * n + 4) / 5 : 0) + (r.quints ? (7 * n + 2) / 3 : 0); }

struct Number { uint8_t digit, low; };
void sequence(const Bits &bits, int at, const Range &r, int n, Number *out) {
  if (!r.trits && !r.quints) { for (int i = 0; i < n; i++) out[i] = {0, uint8_t(bits.get(at + i * r.bits, r.bits))}; return; }
  const int each = r.trits ? 5 : 3, end = at + length(r, n);
  static const uint8_t threes[5] = {2, 2, 1, 2, 1}, fives[3] = {3, 2, 2};
  for (int start = 0; start < n; start += each) {
    uint32_t packed = 0; uint8_t low[5] = {};
    for (int i = 0, have = 0; i < each; i++) {
      // What a short last group leaves out counts as zero.
      auto take = [&](int count) { uint32_t v = at < end ? bits.get(at, std::min(count, end - at)) : 0; at += count; return v; };
      low[i] = take(r.bits);
      int more = r.trits ? threes[i] : fives[i];
      packed |= take(more) << have; have += more;
    }
    uint8_t d[5] = {};
    auto bit = [&](uint32_t v, int i) { return v >> i & 1; };
    if (r.trits) {
      uint32_t t = packed, c;
      if ((t >> 2 & 7) == 7) c = (t >> 5 & 7) << 2 | (t & 3), d[4] = d[3] = 2;
      else { c = t & 31; if ((t >> 5 & 3) == 3) d[4] = 2, d[3] = bit(t, 7); else d[4] = bit(t, 7), d[3] = t >> 5 & 3; }
      if ((c & 3) == 3) d[2] = 2, d[1] = bit(c, 4), d[0] = bit(c, 3) << 1 | (bit(c, 2) & ~bit(c, 3));
      else if ((c >> 2 & 3) == 3) d[2] = d[1] = 2, d[0] = c & 3;
      else d[2] = bit(c, 4), d[1] = c >> 2 & 3, d[0] = bit(c, 1) << 1 | (bit(c, 0) & ~bit(c, 1));
    } else {
      uint32_t q = packed, c;
      if ((q >> 1 & 3) == 3 && (q >> 5 & 3) == 0) d[2] = bit(q, 0) << 2 | (bit(q, 4) & ~bit(q, 0)) << 1 | (bit(q, 3) & ~bit(q, 0)), d[1] = d[0] = 4;
      else {
        if ((q >> 1 & 3) == 3) d[2] = 4, c = (q >> 3 & 3) << 3 | (~(q >> 5) & 3) << 1 | (q & 1); else d[2] = q >> 5 & 3, c = q & 31;
        if ((c & 7) == 5) d[1] = 4, d[0] = c >> 3 & 3; else d[1] = c >> 3 & 3, d[0] = c & 7;
      }
    }
    for (int i = 0; i < each && start + i < n; i++) out[start + i] = {d[i], low[i]};
  }
}
/// Fills `to` bits by repeating `from` bits
int spread(int v, int from, int to) { int out = 0; for (int left = to; left > 0; left -= from) out |= left >= from ? v << (left - from) : v >> (from - left); return out; }
int color(const Range &r, Number n) {
  if (!r.trits && !r.quints) return spread(n.low, r.bits, 8);
  const int a = n.low & 1 ? 511 : 0, h = n.low >> 1; int b = 0, c = 0;
  if (r.trits) switch (r.bits) {
    case 1: c = 204; break;
    case 2: b = h * 0b100010110; c = 93; break;
    case 3: b = h << 7 | h << 2 | h; c = 44; break;
    case 4: b = h << 6 | h; c = 22; break;
    case 5: b = h << 5 | h >> 2; c = 11; break;
    case 6: b = h << 4 | h >> 4; c = 5; break;
  } else switch (r.bits) {
    case 1: c = 113; break;
    case 2: b = h * 0b100001100; c = 54; break;
    case 3: b = h << 7 | h << 1 | h >> 1; c = 26; break;
    case 4: b = h << 6 | h >> 1; c = 13; break;
    case 5: b = h << 5 | h >> 3; c = 6; break;
  }
  const int t = (n.digit * c + b) ^ a;
  return (a & 0x80) | t >> 2;
}
int weight(const Range &r, Number n) {
  int v;
  if (!r.trits && !r.quints) v = spread(n.low, r.bits, 6);
  else if (r.bits == 0) { static const uint8_t three[3] = {0, 32, 63}, five[5] = {0, 16, 32, 47, 63}; v = r.trits ? three[n.digit % 3] : five[n.digit % 5]; }
  else {
    const int a = n.low & 1 ? 127 : 0, h = n.low >> 1; int b = 0, c = 0;
    if (r.trits) { if (r.bits == 1) c = 50; else if (r.bits == 2) b = h * 0b1000101, c = 23; else b = h << 5 | h, c = 11; }
    else if (r.bits == 1) c = 28; else b = h * 0b1000010, c = 13;
    const int t = (n.digit * c + b) ^ a;
    v = (a & 0x20) | t >> 2;
  }
  return v > 32 ? v + 1 : v;
}

int part(uint32_t seed, int x, int y, int parts, bool small) {
  if (small) x <<= 1, y <<= 1;
  seed += (parts - 1) * 1024;
  uint32_t p = seed;
  p ^= p >> 15; p -= p << 17; p += p << 7; p += p << 4; p ^= p >> 5; p += p << 16; p ^= p >> 7; p ^= p >> 3; p ^= p << 6; p ^= p >> 17;
  uint32_t s[8]; for (int i = 0; i < 8; i++) { s[i] = p >> (4 * i) & 15; s[i] *= s[i]; }
  int first = seed & 1 ? (seed & 2 ? 4 : 5) : (parts == 3 ? 6 : 5), second = seed & 1 ? (parts == 3 ? 6 : 5) : (seed & 2 ? 4 : 5);
  for (int i = 0; i < 8; i++) s[i] >>= i & 1 ? second : first;
  int a = (s[0] * x + s[1] * y + (p >> 14)) & 63, b = (s[2] * x + s[3] * y + (p >> 10)) & 63;
  int c = parts < 3 ? 0 : (s[4] * x + s[5] * y + (p >> 6)) & 63, d = parts < 4 ? 0 : (s[6] * x + s[7] * y + (p >> 2)) & 63;
  return a >= b && a >= c && a >= d ? 0 : b >= c && b >= d ? 1 : c >= d ? 2 : 3;
}

int limit(int v) { return std::clamp(v, 0, 255); }
/// The two colors that a part's pixels lie between. False for modes with high dynamic range.
bool ends(int mode, int *v, int (&a)[4], int (&b)[4]) {
  auto set = [](int (&to)[4], int r, int g, int b, int w) { to[0] = limit(r); to[1] = limit(g); to[2] = limit(b); to[3] = limit(w); };
  auto blue = [&](int (&to)[4], int r, int g, int b, int w) { set(to, (r + b) >> 1, (g + b) >> 1, b, w); };
  auto signs = [&](int i) { int &base = v[i], &step = v[i + 1]; base = base >> 1 | (step & 0x80); step = step >> 1 & 63; if (step & 32) step -= 64; };  // `step` takes one bit less, `base` one more
  switch (mode) {
    case 0: set(a, v[0], v[0], v[0], 255); set(b, v[1], v[1], v[1], 255); return true;
    case 1: { int l = v[0] >> 2 | (v[1] & 0xC0), h = l + (v[1] & 63); set(a, l, l, l, 255); set(b, h, h, h, 255); return true; }
    case 4: set(a, v[0], v[0], v[0], v[2]); set(b, v[1], v[1], v[1], v[3]); return true;
    case 5: signs(0); signs(2); set(a, v[0], v[0], v[0], v[2]); set(b, v[0] + v[1], v[0] + v[1], v[0] + v[1], v[2] + v[3]); return true;
    case 6: case 10: set(a, v[0] * v[3] >> 8, v[1] * v[3] >> 8, v[2] * v[3] >> 8, mode == 6 ? 255 : v[4]); set(b, v[0], v[1], v[2], mode == 6 ? 255 : v[5]); return true;
    case 8: case 12: {
      int p = mode == 8 ? 255 : v[6], q = mode == 8 ? 255 : v[7];
      if (v[1] + v[3] + v[5] >= v[0] + v[2] + v[4]) set(a, v[0], v[2], v[4], p), set(b, v[1], v[3], v[5], q);
      else blue(a, v[1], v[3], v[5], q), blue(b, v[0], v[2], v[4], p);
      return true;
    }
    case 9: case 13: {
      signs(0); signs(2); signs(4); int p = 255, q = 255;
      if (mode == 13) signs(6), p = v[6], q = v[6] + v[7];
      if (v[1] + v[3] + v[5] >= 0) set(a, v[0], v[2], v[4], p), set(b, v[0] + v[1], v[2] + v[3], v[4] + v[5], q);
      else blue(a, v[0] + v[1], v[2] + v[3], v[4] + v[5], q), blue(b, v[0], v[2], v[4], p);
      return true;
    }
    default: return false;
  }
}

void astc(const uint8_t *block, uint8_t *out, size_t stride, int w, int h, bool srgb) {
  Bits bits; memcpy(bits.b, block, 16);
  auto fill = [&](uint8_t r, uint8_t g, uint8_t b, uint8_t a) { for (int y = 0; y < h; y++) for (int x = 0; x < w; x++) { uint8_t *p = out + y * stride + x * 4; p[0] = r; p[1] = g; p[2] = b; p[3] = a; } };
  auto wrong = [&] { fill(255, 0, 255, 255); };
  const uint32_t mode = bits.get(0, 11);
  if ((mode & 0x1FF) == 0x1FC) { if (mode & 0x200) return wrong(); return fill(block[9], block[11], block[13], block[15]); }  // one color

  // The grid of weights
  int level = mode >> 4 & 1, fine = mode >> 9 & 1, two = mode >> 10 & 1, A = mode >> 5 & 3, across, down;
  if (mode & 3) {
    level |= (mode & 3) << 1; int B = mode >> 7 & 3;
    switch (mode >> 2 & 3) {
      case 0: across = B + 4; down = A + 2; break;
      case 1: across = B + 8; down = A + 2; break;
      case 2: across = A + 2; down = B + 8; break;
      default: if (mode & 0x100) across = (B & 1) + 2, down = A + 2; else across = A + 2, down = (B & 1) + 6;
    }
  } else {
    if (!(mode >> 2 & 3)) return wrong();
    level |= (mode >> 2 & 3) << 1; int B = mode >> 9 & 3;
    switch (mode >> 7 & 3) {
      case 0: across = 12; down = A + 2; break;
      case 1: across = A + 2; down = 12; break;
      case 2: across = A + 6; down = B + 6; two = fine = 0; break;
      default: if (A == 0) across = 6, down = 10; else if (A == 1) across = 10, down = 6; else return wrong();
    }
  }
  const int planes = two ? 2 : 1, weights = across * down * planes;
  const Range &wr = ranges[level - 2 + 6 * fine];
  const int weightBits = length(wr, weights), parts = bits.get(11, 2) + 1;
  if (across > w || down > h || weights > 64 || weightBits < 24 || weightBits > 96 || (parts == 4 && two)) return wrong();

  // How each part's colors are written
  int modes[4], below = 128 - weightBits, start = 17;
  if (parts == 1) modes[0] = bits.get(13, 4);
  else {
    start = 29; const uint32_t cem = bits.get(23, 6);
    if (!(cem & 3)) for (int i = 0; i < parts; i++) modes[i] = cem >> 2;
    else {
      const int more = 3 * parts - 4; below -= more;
      const uint32_t all = (cem | bits.get(below, more) << 6) >> 2; const int base = (cem & 3) - 1;
      for (int i = 0; i < parts; i++) modes[i] = ((all >> i & 1) + base) << 2 | (all >> (parts + 2 * i) & 3);
    }
  }
  int alone = -1; if (two) below -= 2, alone = bits.get(below, 2);
  int values = 0; for (int i = 0; i < parts; i++) values += ((modes[i] >> 2) + 1) * 2;
  if (values > 18) return wrong();
  int q = 20; while (q >= 0 && length(ranges[q], values) > below - start) q--;
  if (q < 4) return wrong();
  Number numbers[64]; int v[18];
  sequence(bits, start, ranges[q], values, numbers);
  for (int i = 0; i < values; i++) v[i] = color(ranges[q], numbers[i]);
  int a[4][4], b[4][4]; bool good[4];
  for (int i = 0, at = 0; i < parts; i++) { good[i] = ends(modes[i], v + at, a[i], b[i]); at += ((modes[i] >> 2) + 1) * 2; }

  // Weights are written from the end, backwards.
  Bits back; for (int i = 0; i < 16; i++) { uint8_t x = block[15 - i], r = 0; for (int k = 0; k < 8; k++) r |= (x >> k & 1) << (7 - k); back.b[i] = r; }
  sequence(back, 0, wr, weights, numbers);
  int grid[2][64 + 13 + 1] = {};
  for (int i = 0; i < weights; i++) grid[i % planes][i / planes] = weight(wr, numbers[i]);

  const int dx = (1024 + w / 2) / (w - 1), dy = (1024 + h / 2) / (h - 1);
  for (int y = 0; y < h; y++) for (int x = 0; x < w; x++) {
    const int gx = (dx * x * (across - 1) + 32) >> 6, gy = (dy * y * (down - 1) + 32) >> 6, at = (gx >> 4) + (gy >> 4) * across, fx = gx & 15, fy = gy & 15;
    const int w11 = (fx * fy + 8) >> 4, w10 = fy - w11, w01 = fx - w11, w00 = 16 - fx - fy + w11;
    int by[2]; for (int p = 0; p < planes; p++) by[p] = (grid[p][at] * w00 + grid[p][at + 1] * w01 + grid[p][at + across] * w10 + grid[p][at + across + 1] * w11 + 8) >> 4;
    const int k = parts == 1 ? 0 : part(bits.get(13, 10), x, y, parts, w * h < 31);
    uint8_t *to = out + y * stride + x * 4;
    if (!good[k]) { to[0] = to[2] = to[3] = 255; to[1] = 0; continue; }
    for (int c = 0; c < 4; c++) {
      const int t = by[c == alone], low = srgb ? 0x80 : 0;
      const int c0 = a[k][c] << 8 | (srgb ? low : a[k][c]), c1 = b[k][c] << 8 | (srgb ? low : b[k][c]);
      to[c] = ((c0 * (64 - t) + c1 * t + 32) >> 6) >> 8;
    }
  }
}
/// One channel of EAC with 11 bits, every `step` floats
void eac(const uint8_t *in, uint8_t *out, size_t stride, int step, bool isSigned) {
  static const int8_t steps[16][8] = {
      {-3, -6, -9, -15, 2, 5, 8, 14}, {-3, -7, -10, -13, 2, 6, 9, 12}, {-2, -5, -8, -13, 1, 4, 7, 12}, {-2, -4, -6, -13, 1, 3, 5, 12},
      {-3, -6, -8, -12, 2, 5, 7, 11}, {-3, -7, -9, -11, 2, 6, 8, 10}, {-4, -7, -8, -11, 3, 6, 7, 10}, {-3, -5, -8, -11, 2, 4, 7, 10},
      {-2, -6, -8, -10, 1, 5, 7, 9}, {-2, -5, -8, -10, 1, 4, 7, 9}, {-2, -4, -8, -10, 1, 3, 7, 9}, {-2, -5, -7, -10, 1, 4, 6, 9},
      {-3, -4, -7, -10, 2, 3, 6, 9}, {-1, -2, -3, -10, 0, 1, 2, 9}, {-4, -6, -8, -9, 3, 5, 7, 8}, {-3, -5, -7, -9, 2, 4, 6, 8}};
  uint64_t which = 0; for (int i = 2; i < 8; i++) which = which << 8 | in[i];
  const int base = isSigned ? std::max<int>(int8_t(in[0]), -127) * 8 : in[0] * 8 + 4, scale = in[1] >> 4 ? (in[1] >> 4) * 8 : 1;
  for (int i = 0; i < 16; i++) {  // column after column
    const int v = base + steps[in[1] & 15][which >> (45 - 3 * i) & 7] * scale;
    const float f = isSigned ? std::clamp(v, -1023, 1023) / 1023.f : std::clamp(v, 0, 2047) / 2047.f;
    memcpy(out + (i & 3) * stride + (i >> 2) * step * 4, &f, 4);
  }
}
const uint8_t sizes[14][2] = {{4, 4}, {5, 4}, {5, 5}, {6, 5}, {6, 6}, {0, 0}, {8, 5}, {8, 6}, {8, 8}, {10, 5}, {10, 6}, {10, 8}, {10, 10}, {12, 10}};
const uint8_t *astcSize(uint32_t f) {
  static const uint8_t largest[2] = {12, 12};
  const uint32_t i = f >= 204 ? f - 204 : f - 186;
  if (f < 186 || f > 218 || i > 14 || i == 5) return nullptr;
  return i == 14 ? largest : sizes[i];
}
}  // namespace

int tm_block_format(uint32_t f, uint32_t *w, uint32_t *h, uint32_t *bytes, uint32_t *to) {
  *w = *h = 4; *bytes = 16; *to = RGBA8;
  if (const uint8_t *s = astcSize(f)) { *w = s[0]; *h = s[1]; *to = f < 204 ? RGBA8sRGB : RGBA8; return 1; }
  switch (f) {
    case 130: case 131: *bytes = 8; *to = f & 1 ? RGBA8sRGB : RGBA8; return 1;       // BC1
    case 132: case 133: case 134: case 135: *to = f & 1 ? RGBA8sRGB : RGBA8; return 1;  // BC2, BC3
    case 140: case 141: *bytes = 8; *to = R32Float; return 1;                            // BC4
    case 142: case 143: *to = RG32Float; return 1;                                       // BC5
    case 150: case 151: *to = RGBA16Float; return 1;                                     // BC6H
    case 152: case 153: *to = f & 1 ? RGBA8sRGB : RGBA8; return 1;                       // BC7
    case 170: case 172: *bytes = 8; *to = R32Float; return 1;                            // EAC
    case 174: case 176: *to = RG32Float; return 1;
    case 178: case 179: *to = f & 1 ? RGBA8sRGB : RGBA8; return 1;
    case 180: case 181: case 182: case 183: *bytes = 8; *to = f & 1 ? RGBA8sRGB : RGBA8; return 1;  // ETC2
    case 160: case 161: case 164: case 165: *w = 8; *bytes = 8; *to = f & 1 ? RGBA8sRGB : RGBA8; return 1;  // PVRTC, 2 bits
    case 162: case 163: case 166: case 167: *bytes = 8; *to = f & 1 ? RGBA8sRGB : RGBA8; return 1;           // and 4
    default: return 0;
  }
}

// PVRTC: two small pictures, A and B, one pixel of each per word, drawn large and mixed by a weight per pixel
namespace {
struct Words {
  const uint8_t *data; int across, down, wide;  // in words; pixels of a word
  uint64_t at(int x, int y) const {
    x &= across - 1; y &= down - 1;
    // The bits of x and y in turns, y first; what is left of the longer one goes on top.
    const int least = std::min(std::max(across, 2), std::max(down, 2)); uint32_t place = 0; int shift = 0;
    for (int bit = 1; bit < least; bit <<= 1, shift++) place |= uint32_t((y & bit) | (x & bit) << 1) << shift;
    place |= uint32_t((x | y) >> shift) << (shift * 2);
    uint64_t v = 0; for (int i = 7; i >= 0; i--) v = v << 8 | data[size_t(place) * 8 + i];
    return v;
  }
  /// Red, green and blue with 5 bits, alpha with 4
  static void color(uint64_t word, bool b, int c[4]) {
    const uint32_t v = b ? uint32_t(word >> 48) : uint32_t(word >> 32) & 0xFFFE;
    if (v & 0x8000) { c[0] = v >> 10 & 31; c[1] = v >> 5 & 31; c[2] = v & 31; if (!b) c[2] |= c[2] >> 4; c[3] = 15; return; }
    const int r = v >> 8 & 15, g = v >> 4 & 15, l = v & 15;
    c[0] = r << 1 | r >> 3; c[1] = g << 1 | g >> 3; c[2] = b ? l << 1 | l >> 3 : (l >> 1) << 2 | l >> 2; c[3] = (v >> 12 & 7) << 1;
  }
  /// The weight of B, out of 8, for a pixel that has one of its own in an 8 x 4 word
  int own(int x, int y) const {
    x &= across * 8 - 1; y &= down * 4 - 1;
    const uint64_t word = at(x >> 3, y >> 2); const uint32_t m = uint32_t(word); x &= 7; y &= 3;
    if (!(word >> 32 & 1)) return m >> (y * 8 + x) & 1 ? 8 : 0;
    const int bit = y * 8 + (x >> 1) * 2;
    if (bit == 0 || (bit == 20 && (m & 1))) return m >> (bit + 1) & 1 ? 8 : 0;  // their lower bits are flags
    static const int weights[4] = {0, 3, 5, 8};
    return weights[m >> bit & 3];
  }
  int weight(int x, int y, bool &clear) const {
    const uint64_t word = at(x / wide, y >> 2); const uint32_t m = uint32_t(word); const bool mode = word >> 32 & 1;
    if (wide == 4) {
      static const int weights[2][4] = {{0, 3, 5, 8}, {0, 4, 4, 8}}; const int v = m >> ((y & 3) * 8 + (x & 3) * 2) & 3;
      clear = mode && v == 2; return weights[mode][v];
    }
    if (!mode || !((x ^ y) & 1)) return own(x, y);
    if (!(m & 1)) return (own(x - 1, y) + own(x + 1, y) + own(x, y - 1) + own(x, y + 1) + 2) >> 2;
    return m >> 20 & 1 ? (own(x, y - 1) + own(x, y + 1) + 1) >> 1 : (own(x - 1, y) + own(x + 1, y) + 1) >> 1;
  }
};
}  // namespace
void tm_unpack_pvrtc(uint32_t f, const uint8_t *in, int width, int height, int first, int last, uint8_t *out, size_t stride) {
  const int wide = (f & ~1u) == 160 || (f & ~1u) == 164 ? 8 : 4; const bool opaque = f < 164;
  const Words words = {in, std::max(1, width / wide), std::max(1, height / 4), wide};
  for (int y = first; y < last; y++) {
    const int fromTop = y + 2, row = (fromTop >> 2) - 1, down = fromTop & 3;
    int c[2][2][2][4], have = -2;  // A or B, upper or lower, left or right
    for (int x = 0; x < width; x++) {
      const int fromLeft = x + wide / 2, column = fromLeft / wide - 1, right = fromLeft % wide;
      if (column != have) {
        for (int i = 0; i < 4; i++) { const uint64_t w = words.at(column + (i & 1), row + (i >> 1)); for (int b = 0; b < 2; b++) Words::color(w, b, c[b][i >> 1][i & 1]); }
        have = column;
      }
      bool clear = false; const int weight = words.weight(x, y, clear); uint8_t *p = out + y * stride + x * 4;
      for (int k = 0; k < 4; k++) {
        int two[2];
        for (int b = 0; b < 2; b++) {
          int v = (c[b][0][0][k] * (wide - right) + c[b][0][1][k] * right) * (4 - down) + (c[b][1][0][k] * (wide - right) + c[b][1][1][k] * right) * down;
          if (wide == 4) v *= 2;  // now with 5 bits behind the point for both kinds
          two[b] = k < 3 ? (v >> 2) + (v >> 7) : (v >> 1) + (v >> 5);
        }
        p[k] = uint8_t((two[0] * (8 - weight) + two[1] * weight) >> 3);
      }
      if (clear) p[3] = 0;
      if (opaque) p[3] = 255;
    }
  }
}
void tm_unpack_block(uint32_t f, const uint8_t *in, uint8_t *out, size_t stride) {
  if (const uint8_t *s = astcSize(f)) return astc(in, out, stride, s[0], s[1], f < 204);
  const int row = int(stride);
  switch (f) {
    case 130: case 131: return bcdec_bc1(in, out, row);
    case 132: case 133: return bcdec_bc2(in, out, row);
    case 134: case 135: return bcdec_bc3(in, out, row);
    case 140: case 141: return bcdec_bc4_float(in, out, row / 4, f == 141);
    case 142: case 143: return bcdec_bc5_float(in, out, row / 4, f == 143);
    case 150: case 151: {
      uint16_t rgb[4][12]; bcdec_bc6h_half(in, rgb, 12, f == 150);
      for (int y = 0; y < 4; y++) for (int x = 0; x < 4; x++) { uint16_t p[4] = {rgb[y][x * 3], rgb[y][x * 3 + 1], rgb[y][x * 3 + 2], 0x3C00}; memcpy(out + y * stride + x * 8, p, 8); }
      return;
    }
    case 152: case 153: return bcdec_bc7(in, out, row);
    case 170: case 172: return eac(in, out, stride, 1, f == 172);
    case 174: case 176: eac(in, out, stride, 2, f == 176); return eac(in + 8, out + 4, stride, 2, f == 176);
    case 178: case 179: return etcdec_eac_rgba(in, out, row);
    case 180: case 181: return etcdec_etc_rgb(in, out, row);
    case 182: case 183: return etcdec_etc_rgb_a1(in, out, row);
  }
}
