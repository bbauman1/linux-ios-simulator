// A smaller copy of the screen for video, which is kept up to date rect by rect.
import type { Framebuffer, Rect } from "./framebuffer.ts";

export class ReducedImage {
  /** How many screen pixels, each way, become one. */
  readonly reduce: number;
  readonly width: number;
  readonly height: number;
  /** Opaque RGBA, tightly packed. */
  readonly pixels: Buffer;
  readonly #fb: Framebuffer;
  readonly #source: [width: number, height: number];

  constructor(fb: Framebuffer) {
    this.#fb = fb;
    this.#source = [fb.width, fb.height];
    this.reduce = fb.width > 1000 ? 2 : 1;
    // Video codecs need even sizes.
    this.width = Math.floor(fb.width / this.reduce / 2) * 2;
    this.height = Math.floor(fb.height / this.reduce / 2) * 2;
    this.pixels = Buffer.alloc(this.width * this.height * 4);
    this.update([0, 0, fb.width, fb.height]);
  }

  /** False once the screen has another size than this image was made for. */
  get fits(): boolean {
    return this.#fb.width === this.#source[0] && this.#fb.height === this.#source[1];
  }

  /** Brings the part of the screen inside `rect` into the reduced image. */
  update([x, y, w, h]: Rect): void {
    if (!this.fits) return;
    const { pixels, width: stride } = this.#fb;
    // Whole pixels at a time are several times faster than single bytes.
    const from = new Uint32Array(pixels.buffer, pixels.byteOffset, pixels.length / 4);
    const to = new Uint32Array(this.pixels.buffer, this.pixels.byteOffset, this.width * this.height);
    const n = this.reduce;
    const right = Math.min(this.width, Math.ceil((x + w) / n));
    const bottom = Math.min(this.height, Math.ceil((y + h) / n));
    const left = Math.floor(x / n);
    for (let row = Math.floor(y / n); row < bottom; row++) {
      let out = row * this.width + left;
      let at = row * n * stride + left * n;
      const end = row * this.width + right;
      if (n === 1) {
        to.set(from.subarray(at, at + right - left), out);
        continue;
      }
      for (; out < end; out++, at += 2) {
        const a = from[at]!, b = from[at + 1]!, c = from[at + stride]!, d = from[at + stride + 1]!;
        if (a === b && a === c && a === d) { to[out] = a; continue; }
        // Red and blue are added together, with room between them for the sum.
        const rb = (a & 0xff00ff) + (b & 0xff00ff) + (c & 0xff00ff) + (d & 0xff00ff) + 0x20002;
        const g = (a >>> 8 & 0xff) + (b >>> 8 & 0xff) + (c >>> 8 & 0xff) + (d >>> 8 & 0xff) + 2;
        to[out] = rb >>> 2 & 0xff00ff | g << 6 & 0xff00 | 0xff000000;
      }
    }
  }
}
