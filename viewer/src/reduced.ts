// A smaller copy of the screen for video, which is kept up to date rect by rect.
import type { Framebuffer, Rect } from "./framebuffer.ts";

export class ReducedImage {
  /** How many screen pixels, each way, become one. */
  readonly reduce: number;
  readonly width: number;
  readonly height: number;
  /** RGB, tightly packed. */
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
    this.pixels = Buffer.alloc(this.width * this.height * 3);
    this.update([0, 0, fb.width, fb.height]);
  }

  /** False once the screen has another size than this image was made for. */
  get fits(): boolean {
    return this.#fb.width === this.#source[0] && this.#fb.height === this.#source[1];
  }

  /** Brings the part of the screen inside `rect` into the reduced image. */
  update([x, y, w, h]: Rect): void {
    if (!this.fits) return;
    const { pixels, width: sourceWidth } = this.#fb;
    const n = this.reduce;
    const right = Math.min(this.width, Math.ceil((x + w) / n));
    const bottom = Math.min(this.height, Math.ceil((y + h) / n));
    const left = Math.floor(x / n);
    for (let row = Math.floor(y / n); row < bottom; row++) {
      let to = (row * this.width + left) * 3;
      let from = (row * n * sourceWidth + left * n) * 4;
      if (n === 1) {
        for (let column = left; column < right; column++, from += 4) {
          this.pixels[to++] = pixels[from]!;
          this.pixels[to++] = pixels[from + 1]!;
          this.pixels[to++] = pixels[from + 2]!;
        }
      } else {
        const below = sourceWidth * 4;
        for (let column = left; column < right; column++, from += 8) {
          for (let c = 0; c < 3; c++) {
            this.pixels[to++] = (pixels[from + c]! + pixels[from + 4 + c]! + pixels[from + below + c]! + pixels[from + below + 4 + c]! + 2) >> 2;
          }
        }
      }
    }
  }
}
