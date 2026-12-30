// Averages 2 x 2 pixels, sixteen colors at a time. `make halve` compiles this into src/halve.ts.
// `from` is the first pixel to read. Strides count pixels, `w` and `h` count pixels to write.
#include <wasm_simd128.h>
#include <stdint.h>

__attribute__((export_name("halve"))) void halve(const uint32_t *from, int stride, uint32_t *to, int to_stride, int w, int h) {
  const v128_t two = wasm_i16x8_splat(2);
  for (int y = 0; y < h; y++, from += 2 * stride, to += to_stride) {
    const uint32_t *below = from + stride;
    int x = 0;
    for (; x + 4 <= w; x += 4) {
      v128_t a0 = wasm_v128_load(from + 2 * x), a1 = wasm_v128_load(from + 2 * x + 4);
      v128_t b0 = wasm_v128_load(below + 2 * x), b1 = wasm_v128_load(below + 2 * x + 4);
      // Left and right pixels of each block, from the upper and the lower row
      v128_t al = wasm_i32x4_shuffle(a0, a1, 0, 2, 4, 6), ar = wasm_i32x4_shuffle(a0, a1, 1, 3, 5, 7);
      v128_t bl = wasm_i32x4_shuffle(b0, b1, 0, 2, 4, 6), br = wasm_i32x4_shuffle(b0, b1, 1, 3, 5, 7);
#define AVERAGE(part) \
  wasm_u16x8_shr(wasm_i16x8_add(wasm_i16x8_add(wasm_i16x8_add(part(al), part(ar)), wasm_i16x8_add(part(bl), part(br))), two), 2)
      wasm_v128_store(to + x, wasm_u8x16_narrow_i16x8(AVERAGE(wasm_u16x8_extend_low_u8x16), AVERAGE(wasm_u16x8_extend_high_u8x16)));
    }
    for (; x < w; x++) {
      uint32_t out = 0;
      for (int s = 0; s < 32; s += 8)
        out |= (((from[2 * x] >> s & 255) + (from[2 * x + 1] >> s & 255) + (below[2 * x] >> s & 255) + (below[2 * x + 1] >> s & 255) + 2) >> 2) << s;
      to[x] = out;
    }
  }
}
