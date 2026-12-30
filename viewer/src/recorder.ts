// Records the screen to an MP4 file with ffmpeg.
import { type ChildProcess, spawn } from "node:child_process";
import type { Rect } from "./framebuffer.ts";
import { ReducedImage } from "./reduced.ts";
import type { Simulator, Touch } from "./simulator.ts";

const FPS = 60;
/** Longer still periods are cut, because agents think for a while between two actions. */
const MAX_STILL = FPS;
/** Quick taps stay visible at least this long. */
const TOUCH_SHOWN = 250;
const MAX_FRAMES = 10 * 60 * FPS;

export class Recorder {
  readonly #sim: Simulator;
  readonly #ffmpeg: ChildProcess;
  readonly #finished: Promise<void>;
  readonly #timer: NodeJS.Timeout;
  /** The video keeps the size it starts with. */
  readonly #size: [width: number, height: number];
  #image: ReducedImage;
  #written = Promise.resolve();
  #busy = false;
  #last = performance.now();
  #changed = true;
  #still = 0;
  #frames = 0;
  #touches = new Map<number, { x: number; y: number; since: number; until: number }>();

  constructor(sim: Simulator, file: string) {
    this.#sim = sim;
    this.#image = new ReducedImage(sim.framebuffer);
    this.#size = [this.#image.width, this.#image.height];

    const bt709 = ["-colorspace", "bt709", "-color_primaries", "bt709", "-color_trc", "bt709"];
    this.#ffmpeg = spawn("ffmpeg", [
      "-v", "error", "-f", "rawvideo", "-pix_fmt", "rgb0", "-s", `${this.#image.width}x${this.#image.height}`, "-r", String(FPS), "-i", "-",
      "-vf", "scale=out_color_matrix=bt709:out_range=tv", "-c:v", "libx264", "-preset", "veryfast", "-crf", "20",
      "-pix_fmt", "yuv420p", ...bt709, "-movflags", "+faststart", "-y", file,
    ], { stdio: ["pipe", "ignore", "pipe"] });
    let errors = "";
    this.#ffmpeg.stderr!.on("data", (data) => { errors = (errors + data).slice(-2000); });
    this.#ffmpeg.stdin!.on("error", () => {}); // the exit below says why
    this.#finished = new Promise((resolve, reject) => {
      this.#ffmpeg.once("error", (error: NodeJS.ErrnoException) => reject(new Error(
        error.code === "ENOENT" ? "Recording needs ffmpeg. Install it with: apt-get install ffmpeg" : error.message)));
      this.#ffmpeg.once("close", (code) => code === 0 ? resolve() : reject(new Error(`ffmpeg failed: ${errors.trim()}`)));
    });
    this.#finished.catch(() => {}); // reported by started() and stop()

    sim.on("frame", this.#onFrame).on("touch", this.#onTouch);
    this.#timer = setInterval(() => this.#tick(), 1000 / FPS);
  }

  /** Fails if ffmpeg cannot run. */
  async started(): Promise<void> {
    if (this.#ffmpeg.pid === undefined) await this.#finished;
  }

  /** Resolves with the video's length in seconds when the file is complete. */
  async stop(): Promise<number> {
    this.#detach();
    await this.#written;
    // End on the final screen for a moment, so that it can be seen.
    await this.#write(Math.max(1, FPS - this.#still));
    this.#ffmpeg.stdin!.end();
    await this.#finished;
    return this.#frames / FPS;
  }

  cancel(): void {
    this.#detach();
    this.#ffmpeg.kill("SIGKILL");
  }

  #detach(): void {
    clearInterval(this.#timer);
    this.#sim.off("frame", this.#onFrame).off("touch", this.#onTouch);
  }

  readonly #onFrame = (rect: Rect) => {
    if (this.#image.fits) this.#image.update(rect);
    else this.#image = new ReducedImage(this.#sim.framebuffer); // the device was turned
    this.#changed = true;
  };

  readonly #onTouch = ({ phase, touchId, x, y }: Touch) => {
    const now = performance.now();
    const since = phase === "began" ? now : this.#touches.get(touchId)?.since ?? now;
    const until = phase === "ended" || phase === "cancelled" ? Math.max(now, since + TOUCH_SHOWN) : Infinity;
    this.#touches.set(touchId, { x, y, since, until });
    this.#changed = true;
  };

  #tick(): void {
    // While ffmpeg is behind, time adds up and is made good by repeating a frame.
    if (this.#busy) return;
    const now = performance.now();
    const due = Math.floor((now - this.#last) * FPS / 1000);
    if (!due) return;
    this.#last += due * 1000 / FPS;
    for (const [id, touch] of this.#touches) {
      if (touch.until > now) continue;
      this.#touches.delete(id);
      this.#changed = true;
    }
    if (this.#changed) this.#still = 0;
    const count = Math.min(due, MAX_STILL - this.#still, MAX_FRAMES - this.#frames);
    this.#changed = false;
    if (count <= 0) return;
    this.#still += count;
    this.#written = this.#write(count);
  }

  async #write(count: number): Promise<void> {
    this.#busy = true;
    let frame: Buffer = Buffer.from(this.#image.pixels);
    for (const { x, y } of this.#touches.values()) this.#drawTouch(frame, x, y);
    if (this.#image.width !== this.#size[0] || this.#image.height !== this.#size[1]) frame = fit(frame, this.#image, this.#size);
    this.#frames += count;
    const input = this.#ffmpeg.stdin!;
    for (let i = 0; i < count; i++) {
      // The callback also runs, with an error, when ffmpeg is gone.
      await new Promise<void>((resolve) => input.write(frame, () => resolve()));
    }
    this.#busy = false;
  }

  #drawTouch(frame: Buffer, x: number, y: number): void {
    const scale = this.#sim.state.device.scale / this.#image.reduce;
    const { width, height } = this.#image;
    const [cx, cy, radius] = [x * scale, y * scale, 18 * scale];
    for (let row = Math.max(0, Math.ceil(cy - radius)); row < Math.min(height, cy + radius); row++) {
      for (let column = Math.max(0, Math.ceil(cx - radius)); column < Math.min(width, cx + radius); column++) {
        const distance = Math.hypot(column - cx, row - cy);
        if (distance > radius) continue;
        // Gray with a light rim shows on both light and dark screens.
        const [level, strength] = distance > radius - 2 * scale ? [255, 0.8] : [110, 0.5];
        const at = (row * width + column) * 4;
        for (let c = at; c < at + 3; c++) frame[c] = frame[c]! * (1 - strength) + level * strength;
      }
    }
  }
}

/** The picture in the middle of one of another size, as large as fits, on black. */
function fit(pixels: Buffer, { width, height }: { width: number; height: number }, [outWidth, outHeight]: [number, number]): Buffer {
  const out = Buffer.alloc(outWidth * outHeight * 4);
  const scale = Math.max(width / outWidth, height / outHeight);
  const [w, h] = [Math.floor(width / scale), Math.floor(height / scale)];
  const [left, top] = [(outWidth - w) >> 1, (outHeight - h) >> 1];
  // Each pixel is the average of four places in its part of the original.
  const place = (i: number, end: number) => Math.min(end - 1, Math.floor(i * scale));
  for (let y = 0; y < h; y++) {
    const rows = [place(y + 0.25, height) * width, place(y + 0.75, height) * width];
    for (let x = 0; x < w; x++) {
      const [a, b] = [place(x + 0.25, width), place(x + 0.75, width)];
      const from = [(rows[0]! + a) * 4, (rows[0]! + b) * 4, (rows[1]! + a) * 4, (rows[1]! + b) * 4];
      const to = ((y + top) * outWidth + x + left) * 4;
      for (let c = 0; c < 3; c++) out[to + c] = (pixels[from[0]! + c]! + pixels[from[1]! + c]! + pixels[from[2]! + c]! + pixels[from[3]! + c]! + 2) >> 2;
    }
  }
  return out;
}
