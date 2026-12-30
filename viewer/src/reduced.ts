// A smaller copy of the screen for video, which is kept up to date rect by rect.
import type { Change, Framebuffer, Rect } from "./framebuffer.ts";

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
  update([x, y, w, h]: Rect, half?: Change["half"]): void {
    if (!this.fits) return;
    const n = this.reduce;
    const left = Math.floor(x / n);
    const top = Math.floor(y / n);
    const width = Math.min(this.width, Math.ceil((x + w) / n)) - left;
    const height = Math.min(this.height, Math.ceil((y + h) / n)) - top;
    if (n === 2 && half) return void (height > 0 && half(this.pixels, top, height));
    if (n === 2) return this.#fb.halve([left, top, width, height], this.pixels, this.width);
    for (let row = top; row < top + height; row++) {
      const from = (row * this.#fb.width + left) * 4;
      this.#fb.pixels.copy(this.pixels, (row * this.width + left) * 4, from, from + width * 4);
    }
  }
}
