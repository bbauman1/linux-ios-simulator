// The last complete screen image, and encoding it for people and agents.
import { promisify } from "node:util";
import { constants, crc32, deflate, deflateRaw } from "node:zlib";

const deflateAsync = promisify(deflate) as (b: Buffer, o: object) => Promise<Buffer>;
const deflateRawAsync = promisify(deflateRaw) as (b: Buffer, o: object) => Promise<Buffer>;

export type Rect = [x: number, y: number, width: number, height: number];

export function union(a: Rect | null, b: Rect): Rect {
  if (!a) return b;
  const x = Math.min(a[0], b[0]);
  const y = Math.min(a[1], b[1]);
  return [x, y, Math.max(a[0] + a[2], b[0] + b[2]) - x, Math.max(a[1] + a[3], b[1] + b[3]) - y];
}

export class Framebuffer {
  width = 0;
  height = 0;
  /** Opaque RGBA, tightly packed. */
  pixels: Buffer = Buffer.alloc(0);

  apply(width: number, height: number, rect: Rect, payload: Buffer): void {
    const [x, y, w, h] = rect;
    const whole = x === 0 && y === 0 && w === width && h === height;
    const valid = [width, height, x, y, w, h].every(Number.isInteger) &&
      width > 0 && height > 0 && x >= 0 && y >= 0 && w > 0 && h > 0 &&
      x + w <= width && y + h <= height && payload.length === w * h * 4;
    if (!valid) throw new Error("frame size and payload do not match");
    if (width !== this.width || height !== this.height) {
      if (!whole) throw new Error("the first frame after a size change must cover the screen");
      this.width = width;
      this.height = height;
      this.pixels = Buffer.alloc(width * height * 4);
    }
    for (let row = 0; row < h; row++) {
      payload.copy(this.pixels, ((y + row) * width + x) * 4, row * w * 4, (row + 1) * w * 4);
    }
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

const STRIP_ROWS = 256;

/**
 * One viewer message: u32 header length, JSON header, then compressed strips.
 * Strips compress in parallel on Node's thread pool. The copy of each strip is
 * taken before the first await, so all strips show the same moment.
 */
export async function encodeForViewer(fb: Framebuffer, rect: Rect): Promise<Buffer> {
  const [x, top, w, h] = rect;
  const strips: Rect[] = [];
  for (let y = top; y < top + h; y += STRIP_ROWS) {
    strips.push([x, y, w, Math.min(STRIP_ROWS, top + h - y)]);
  }
  const { width, height } = fb;
  const data = await Promise.all(
    strips.map((r) => deflateRawAsync(fb.crop(r), { level: constants.Z_BEST_SPEED })),
  );
  return packFrame({ width, height, strips: strips.map((r, i) => ({ rect: r, bytes: data[i]!.length })) }, data);
}

/** The length of the JSON header, the header, then the data. */
export function packFrame(description: object, data: Buffer[]): Buffer {
  const header = Buffer.from(JSON.stringify(description));
  const length = Buffer.alloc(4);
  length.writeUInt32LE(header.length);
  return Buffer.concat([length, header, ...data]);
}
