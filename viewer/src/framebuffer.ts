// The last complete screen image, and encoding it for people and agents.
import { promisify } from "node:util";
import { constants, crc32, deflate, deflateRaw } from "node:zlib";
import { unpackRows } from "../web/pixels.js";
import halveCode from "./halve.ts";

const deflateAsync = promisify(deflate) as (b: Buffer, o: object) => Promise<Buffer>;
const deflateRawAsync = promisify(deflateRaw) as (b: Buffer, o: object) => Promise<Buffer>;

type Halve = (from: number, stride: number, to: number, toStride: number, width: number, height: number) => void;
const halver = new WebAssembly.Module(Buffer.from(halveCode, "base64"));

export type Rect = [x: number, y: number, width: number, height: number];

export function union(a: Rect | null, b: Rect): Rect {
  if (!a) return b;
  const x = Math.min(a[0], b[0]);
  const y = Math.min(a[1], b[1]);
  return [x, y, Math.max(a[0] + a[2], b[0] + b[2]) - x, Math.max(a[1] + a[3], b[1] + b[3]) - y];
}

/** What is new in a frame. First, each moved area takes the pixels that were `shift` rows below it. Then come new pixels. */
export interface Change {
  shift: number;
  moved: Rect[];
  rects: Rect[];
  /** The pixels of `rects`, one after the other, as opaque RGBA. */
  data: Buffer;
  /** Whether `data` is in the short form that web/pixels.js reads. */
  packed: boolean;
  /** Rows of the picture at half the size, as wide as in ReducedImage, if the app has made one. Only while the frame arrives. */
  half?: (to: Buffer, y: number, rows: number) => void;
  /** `data` compressed for viewers, once for all of them. */
  parts?: Promise<Buffer[]>;
}

/** Moved areas in the order in which none overwrites what a later one reads. */
export function inOrder(moved: Rect[], shift: number): Rect[] {
  return [...moved].sort((a, b) => shift > 0 ? a[1] - b[1] : b[1] - a[1]);
}

export class Framebuffer {
  width = 0;
  height = 0;
  #pixels: Buffer = Buffer.alloc(0);
  /** Reads the newest picture, which the app has kept so far. */
  #late: ((to: Buffer) => void) | null = null;
  /** Room for a picture of half the size, behind the pixels in the same memory. */
  #half: Buffer = Buffer.alloc(0);
  #halve!: Halve;

  /** Opaque RGBA, tightly packed. */
  get pixels(): Buffer {
    const late = this.#late;
    this.#late = null;
    late?.(this.#pixels);
    return this.#pixels;
  }

  #resize(width: number, height: number): void {
    this.#late = null;
    this.width = width;
    this.height = height;
    const size = width * height * 4;
    const half = (width >> 1) * (height >> 1) * 4;
    const memory = new WebAssembly.Memory({ initial: Math.max(2, Math.ceil((size + half) / 65536)) }); // the module asks for two pages
    this.#pixels = Buffer.from(memory.buffer, 0, size);
    this.#half = Buffer.from(memory.buffer, size, half);
    this.#halve = new WebAssembly.Instance(halver, { env: { memory } }).exports.halve as Halve;
  }

  /** Writes a part of the screen at half the size into `to`, an image that is `stride` pixels wide. The numbers count its pixels. */
  halve([x, y, w, h]: Rect, to: Buffer, stride: number): void {
    if (w <= 0 || h <= 0 || x < 0 || y < 0 || x + w > this.width >> 1 || y + h > this.height >> 1) return;
    this.#halve((y * 2 * this.width + x * 2) * 4, this.width, this.pixels.length, w, w, h);
    if (w === stride) return void this.#half.copy(to, y * stride * 4, 0, w * h * 4);
    for (let row = 0; row < h; row++) this.#half.copy(to, ((y + row) * stride + x) * 4, row * w * 4, (row + 1) * w * 4);
  }

  apply(width: number, height: number, change: Change): void {
    const { shift, moved, rects, data, packed } = change;
    const fits = ([x, y, w, h]: Rect) => [x, y, w, h].every(Number.isInteger) && x >= 0 && y >= 0 && w > 0 && h > 0 && x + w <= width && y + h <= height;
    const whole = rects.length === 1 && fits(rects[0]!) && rects[0]![2] === width && rects[0]![3] === height;
    const valid = [width, height, shift].every(Number.isInteger) && width > 0 && height > 0 && rects.every(fits) &&
      moved.every(([x, y, w, h]) => fits([x, y, w, h]) && fits([x, y + shift, w, h])) &&
      (packed ? data.length % 4 === 0 : data.length === rects.reduce((sum, [, , w, h]) => sum + w * h * 4, 0));
    if (!valid) throw new Error("frame size and payload do not match");
    if (width !== this.width || height !== this.height) {
      if (!whole) throw new Error("the first frame after a size change must cover the screen");
      this.#resize(width, height);
    }
    for (const [x, y, w, h] of inOrder(moved, shift)) {
      // Rows that are still to be read must not be written yet.
      for (let i = 0; i < h; i++) {
        const row = shift > 0 ? y + i : y + h - 1 - i;
        const from = ((row + shift) * width + x) * 4;
        this.pixels.copy(this.pixels, (row * width + x) * 4, from, from + w * 4);
      }
    }
    let from = 0;
    if (packed) {
      const aligned = data.byteOffset % 4 ? Buffer.from(Uint8Array.from(data).buffer) : data;
      const words = new Uint32Array(aligned.buffer, aligned.byteOffset, data.length / 4);
      const out = new Uint32Array(this.pixels.buffer, this.pixels.byteOffset, width * height);
      for (const [x, y, w, h] of rects) from = unpackRows(words, from, out, y * width + x, width, w, h);
      if (from !== words.length) throw new Error("frame size and payload do not match");
      return;
    }
    for (const [x, y, w, h] of rects) {
      for (let row = y; row < y + h; row++, from += w * 4) data.copy(this.pixels, (row * width + x) * 4, from, from + w * 4);
    }
  }

  /** There is a new picture, and `read` gets it once somebody wants to see it. */
  postpone(width: number, height: number, read: (to: Buffer) => void): void {
    if (![width, height].every(Number.isInteger) || width <= 0 || height <= 0) throw new Error("the frame has no size");
    if (width !== this.width || height !== this.height) this.#resize(width, height);
    this.#late = read;
  }

  /** Lets `read` fill whole rows, from `y` on. */
  readRows(width: number, height: number, y: number, h: number, read: (to: Buffer) => void): void {
    if (![width, height, y, h].every(Number.isInteger) || width <= 0 || y < 0 || h <= 0 || y + h > height) throw new Error("the frame does not fit the screen");
    if (width !== this.width || height !== this.height) {
      if (y !== 0 || h !== height) throw new Error("the first frame after a size change must cover the screen");
      this.#resize(width, height);
    }
    read(this.pixels.subarray(y * width * 4, (y + h) * width * 4));
  }

  crop([x, y, w, h]: Rect): Buffer {
    const out = Buffer.allocUnsafe(w * h * 4);
    for (let row = 0; row < h; row++) {
      const start = ((y + row) * this.width + x) * 4;
      this.pixels.copy(out, row * w * 4, start, start + w * 4);
    }
    return out;
  }

  /** `reduce` averages each reduce×reduce block, so 3 turns a 3x screen into 1 pixel per point. */
  async png(reduce = 1): Promise<Buffer> {
    const width = Math.floor(this.width / reduce);
    const height = Math.floor(this.height / reduce);
    const stride = width * 3 + 1; // each row starts with filter type 0
    const rows = Buffer.alloc(stride * height);
    const { pixels } = this;
    const area = reduce * reduce;
    for (let y = 0; y < height; y++) {
      let o = y * stride + 1;
      for (let x = 0; x < width; x++) {
        let r = 0, g = 0, b = 0;
        for (let dy = 0; dy < reduce; dy++) {
          let i = ((y * reduce + dy) * this.width + x * reduce) * 4;
          for (let dx = 0; dx < reduce; dx++, i += 4) {
            r += pixels[i]!;
            g += pixels[i + 1]!;
            b += pixels[i + 2]!;
          }
        }
        rows[o++] = (r / area + 0.5) | 0;
        rows[o++] = (g / area + 0.5) | 0;
        rows[o++] = (b / area + 0.5) | 0;
      }
    }
    const header = Buffer.alloc(13);
    header.writeUInt32BE(width, 0);
    header.writeUInt32BE(height, 4);
    header.set([8, 2, 0, 0, 0], 8); // 8 bits per channel, RGB
    return Buffer.concat([
      Buffer.from("\x89PNG\r\n\x1a\n", "latin1"),
      chunk("IHDR", header),
      chunk("IDAT", await deflateAsync(rows, { level: 6 })),
      chunk("IEND", Buffer.alloc(0)),
    ]);
  }
}

function chunk(type: string, data: Buffer): Buffer {
  const out = Buffer.alloc(data.length + 12);
  out.writeUInt32BE(data.length, 0);
  out.write(type, 4, "latin1");
  data.copy(out, 8);
  out.writeUInt32BE(crc32(out.subarray(4, data.length + 8)), data.length + 8);
  return out;
}

/** Bytes that are compressed as one part. Parts are compressed at the same time, on Node's thread pool. */
const PART = 1 << 20;

function compress(change: Change): Promise<Buffer[]> {
  const parts: Buffer[] = [];
  for (let at = 0; at < change.data.length; at += PART) parts.push(change.data.subarray(at, at + PART));
  return change.parts ??= Promise.all(parts.map((part) => deflateRawAsync(part, { level: constants.Z_BEST_SPEED })));
}

/** One viewer message with some changes, in order. */
export async function encodeForViewer({ width, height }: { width: number; height: number }, changes: Change[]): Promise<Buffer> {
  const parts = await Promise.all(changes.map(compress));
  const steps = changes.map(({ shift, moved, rects, packed }, i) => ({ shift, moved: inOrder(moved, shift), rects, packed, parts: parts[i]!.map((part) => part.length) }));
  return packFrame({ width, height, steps }, parts.flat());
}

/** The length of the JSON header, the header, then the data. */
export function packFrame(description: object, data: Buffer[]): Buffer {
  const header = Buffer.from(JSON.stringify(description));
  const length = Buffer.alloc(4);
  length.writeUInt32LE(header.length);
  return Buffer.concat([length, header, ...data]);
}
