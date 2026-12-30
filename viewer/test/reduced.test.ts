// The half-size copy of the screen that recordings and slow links use.
import assert from "node:assert/strict";
import { test } from "node:test";
import { Framebuffer, type Rect } from "../src/framebuffer.ts";
import { ReducedImage } from "../src/reduced.ts";

const [width, height] = [1207, 301];
let seed = 7;
const random = (below: number) => (seed = Math.imul(seed, 1103515245) + 12345 >>> 0) % below;

/** New noise in a part of the screen. */
function paint(fb: Framebuffer, rect: Rect): void {
  const data = Buffer.alloc(rect[2] * rect[3] * 4);
  for (let i = 0; i < data.length; i++) data[i] = i % 4 === 3 ? 255 : random(65536) >> 8;
  fb.apply(width, height, { shift: 0, moved: [], rects: [rect], data, packed: false });
}

/** Whether every pixel of the image is the rounded average of four pixels on the screen. */
function check(fb: Framebuffer, image: ReducedImage): void {
  for (let y = 0; y < image.height; y++) for (let x = 0; x < image.width; x++) for (let c = 0; c < 4; c++) {
    const at = (dx: number, dy: number) => fb.pixels[((y * 2 + dy) * width + x * 2 + dx) * 4 + c]!;
    const want = at(0, 0) + at(1, 0) + at(0, 1) + at(1, 1) + 2 >> 2;
    if (image.pixels[(y * image.width + x) * 4 + c] !== want) assert.fail(`color ${c} of pixel ${x}, ${y}`);
  }
}

test("the half-size picture follows every changed part of the screen, also at its edges", () => {
  const fb = new Framebuffer();
  paint(fb, [0, 0, width, height]);
  const before = Buffer.from(fb.pixels);
  const image = new ReducedImage(fb);
  assert.deepEqual([image.width, image.height], [602, 150]);
  assert.ok(before.equals(fb.pixels), "halving must not touch the screen");
  check(fb, image);
  for (let i = 0; i < 25; i++) {
    const [x, y] = [random(width), random(height)];
    const rect: Rect = [x, y, 1 + random(width - x), 1 + random(height - y)];
    paint(fb, rect);
    image.update(rect);
    check(fb, image);
  }
});

test("a tiny screen works too", () => {
  const fb = new Framebuffer();
  fb.apply(2, 2, { shift: 0, moved: [], rects: [[0, 0, 2, 2]], data: Buffer.from([1, 2, 3, 255, 3, 4, 5, 255, 5, 6, 7, 255, 7, 8, 9, 255]), packed: false });
  const out = Buffer.alloc(4);
  fb.halve([0, 0, 1, 1], out, 1);
  assert.deepEqual([...out], [4, 5, 6, 255]);
});
