// Records the screen to an MP4 file with ffmpeg.
import { type ChildProcess, spawn } from "node:child_process";
import type { Rect } from "./framebuffer.ts";
import type { Simulator, Touch } from "./simulator.ts";

const FPS = 30;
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
  readonly #reduce: number;
  readonly #width: number;
  readonly #height: number;
  readonly #source: [width: number, height: number];
  /** The screen, reduced, as RGB. */
  readonly #image: Buffer;
  #written = Promise.resolve();
  #busy = false;
  #last = performance.now();
  #changed = true;
  #still = 0;
  #frames = 0;
  #touches = new Map<number, { x: number; y: number; since: number; until: number }>();

  constructor(sim: Simulator, file: string) {
    this.#sim = sim;
    const fb = sim.framebuffer;
    this.#reduce = fb.width > 1000 ? 2 : 1;
    this.#source = [fb.width, fb.height];
    // H.264 needs even sizes.
    this.#width = Math.floor(fb.width / this.#reduce / 2) * 2;
    this.#height = Math.floor(fb.height / this.#reduce / 2) * 2;
    this.#image = Buffer.alloc(this.#width * this.#height * 3);
    this.#copy([0, 0, fb.width, fb.height]);

    const bt709 = ["-colorspace", "bt709", "-color_primaries", "bt709", "-color_trc", "bt709"];
    this.#ffmpeg = spawn("ffmpeg", [
      "-v", "error", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", `${this.#width}x${this.#height}`, "-r", String(FPS), "-i", "-",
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
    const fb = this.#sim.framebuffer;
    if (fb.width !== this.#source[0] || fb.height !== this.#source[1]) return;
    this.#copy(rect);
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
    const frame = Buffer.from(this.#image);
    for (const { x, y } of this.#touches.values()) this.#drawTouch(frame, x, y);
    this.#frames += count;
    const input = this.#ffmpeg.stdin!;
    for (let i = 0; i < count; i++) {
      // The callback also runs, with an error, when ffmpeg is gone.
      await new Promise<void>((resolve) => input.write(frame, () => resolve()));
    }
    this.#busy = false;
  }

  /** Brings the part of the screen inside `rect` into the reduced image. */
  #copy([x, y, w, h]: Rect): void {
    const { pixels, width: sourceWidth } = this.#sim.framebuffer;
    const n = this.#reduce;
    const right = Math.min(this.#width, Math.ceil((x + w) / n));
    const bottom = Math.min(this.#height, Math.ceil((y + h) / n));
    const left = Math.floor(x / n);
    for (let row = Math.floor(y / n); row < bottom; row++) {
      let to = (row * this.#width + left) * 3;
      let from = (row * n * sourceWidth + left * n) * 4;
      if (n === 1) {
        for (let column = left; column < right; column++, from += 4) {
          this.#image[to++] = pixels[from]!;
          this.#image[to++] = pixels[from + 1]!;
          this.#image[to++] = pixels[from + 2]!;
        }
      } else {
        const below = sourceWidth * 4;
        for (let column = left; column < right; column++, from += 8) {
          for (let c = 0; c < 3; c++) {
            this.#image[to++] = (pixels[from + c]! + pixels[from + 4 + c]! + pixels[from + below + c]! + pixels[from + below + 4 + c]! + 2) >> 2;
          }
        }
      }
    }
  }

  #drawTouch(frame: Buffer, x: number, y: number): void {
    const scale = this.#sim.state.device.scale / this.#reduce;
    const [cx, cy, radius] = [x * scale, y * scale, 18 * scale];
    for (let row = Math.max(0, Math.ceil(cy - radius)); row < Math.min(this.#height, cy + radius); row++) {
      for (let column = Math.max(0, Math.ceil(cx - radius)); column < Math.min(this.#width, cx + radius); column++) {
        const distance = Math.hypot(column - cx, row - cy);
        if (distance > radius) continue;
        // Gray with a light rim shows on both light and dark screens.
        const [level, strength] = distance > radius - 2 * scale ? [255, 0.8] : [110, 0.5];
        const at = (row * this.#width + column) * 3;
        for (let c = at; c < at + 3; c++) frame[c] = frame[c]! * (1 - strength) + level * strength;
      }
    }
  }
}
