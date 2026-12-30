// Records the screen to an MP4 file with ffmpeg.
import { type ChildProcess, spawn } from "node:child_process";
import { freemem } from "node:os";
import type { Change, Rect } from "./framebuffer.ts";
import { ReducedImage } from "./reduced.ts";
import { type Sound, SoundTrack } from "./sound.ts";
import type { Simulator, Touch } from "./simulator.ts";

/** Longer still periods are cut, because agents think for a while between two actions. In ms, like all times here. */
const MAX_STILL = 1000;
/** Quick taps stay visible at least this long. */
const TOUCH_SHOWN = 250;
const MAX_LENGTH = 10 * 60 * 1000;
/** Screens show 60 pictures a second. */
const BEAT = 1000 / 60;
/** Encoding slows an app that is drawing, so pictures wait until nothing has moved for this long, or until there are too many. */
const REST = 100;
/** Bytes for pictures that wait: some 90 of them for an iPhone. */
const MAX_WAITING = 300e6;

export class Recorder {
  readonly #sim: Simulator;
  readonly #ffmpeg: ChildProcess;
  readonly #finished: Promise<void>;
  readonly #file: string;
  readonly #sound: SoundTrack;
  readonly #timer: NodeJS.Timeout;
  /** The video keeps the size it starts with. */
  readonly #size: [width: number, height: number];
  #image: ReducedImage;
  /** Pictures that ffmpeg has not taken yet, and buffers for the next ones. */
  readonly #waiting: { time: number; frame: Buffer }[] = [];
  readonly #spare: Buffer[] = [];
  readonly #limit: number;
  #writing: Promise<void> | null = null;
  #stopping = false;
  #changed = true;
  /** When the screen last changed. */
  #moved = 0;
  /** The video's own clock: it stands still while nothing has changed for long. */
  #time = 0;
  #now = performance.now();
  /** When the last picture was written, on the video's clock. */
  #shown = -BEAT;
  /** When the last sound ended, on the video's clock. The clock doesn't stop during a sound. */
  #heard = 0;
  #touches = new Map<number, { x: number; y: number; since: number; until: number }>();

  constructor(sim: Simulator, file: string, touches: boolean) {
    this.#sim = sim;
    this.#file = file;
    this.#sound = new SoundTrack(`${file}.pcm`);
    this.#image = new ReducedImage(sim.framebuffer);
    this.#size = [this.#image.width, this.#image.height];
    this.#limit = Math.max(1, Math.floor(Math.min(MAX_WAITING, freemem() / 8) / (this.#size[0] * this.#size[1] * 4)));

    const bt709 = ["-colorspace", "bt709", "-color_primaries", "bt709", "-color_trc", "bt709"];
    this.#ffmpeg = spawn("ffmpeg", [
      "-v", "error", "-f", "matroska", "-i", "-", "-fps_mode", "passthrough", "-enc_time_base", "1:1000",
      "-vf", "scale=out_color_matrix=bt709:out_range=tv",
      // Recording shares the processor with the app, so half the work is worth a larger file (about 4 Mbit/s in motion).
      "-c:v", "libx264", "-preset", "ultrafast", "-x264-params", "cabac=1", "-crf", "20",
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

    this.#ffmpeg.stdin!.write(matroskaHeader(this.#size));
    sim.on("frame", this.#onFrame).on("sound", this.#onSound);
    if (touches) sim.on("touch", this.#onTouch);
    this.#timer = setInterval(() => this.#tick(), BEAT);
    this.#tick();
  }

  /** Fails if ffmpeg cannot run. */
  async started(): Promise<void> {
    if (this.#ffmpeg.pid === undefined) await this.#finished;
  }

  /** Resolves with the video's length in seconds when the file is complete. */
  async stop(): Promise<number> {
    this.#detach();
    this.#advance();
    this.#stopping = true;
    if (this.#changed) this.#take();
    // End on the final screen for a moment, so that it can be seen.
    this.#time = Math.max(this.#time, this.#shown + MAX_STILL);
    this.#take();
    await this.#writing;
    await this.#write();
    this.#ffmpeg.stdin!.end();
    try {
      await this.#finished;
      await this.#sound.join(this.#file, this.#time / 1000);
    } finally {
      await this.#sound.close();
    }
    return this.#time / 1000;
  }

  cancel(): void {
    this.#detach();
    this.#ffmpeg.kill("SIGKILL");
    void this.#sound.close();
  }

  #detach(): void {
    clearInterval(this.#timer);
    this.#sim.off("frame", this.#onFrame).off("sound", this.#onSound).off("touch", this.#onTouch);
  }

  readonly #onFrame = (rect: Rect, { half }: Change) => {
    if (this.#image.fits) this.#image.update(rect, half);
    else this.#image = new ReducedImage(this.#sim.framebuffer); // the device was turned
    this.#changed = true;
    this.#moved = performance.now();
    this.#tick();
  };

  readonly #onSound = (sound: Sound) => {
    this.#advance();
    if (this.#time > MAX_LENGTH) return;
    const at = this.#time + sound.time - this.#now;
    this.#sound.add(sound, at);
    this.#heard = this.#time;
  };

  readonly #onTouch = ({ phase, touchId, x, y }: Touch) => {
    const now = performance.now();
    const since = phase === "began" ? now : this.#touches.get(touchId)?.since ?? now;
    const until = phase === "ended" || phase === "cancelled" ? Math.max(now, since + TOUCH_SHOWN) : Infinity;
    this.#touches.set(touchId, { x, y, since, until });
    this.#changed = true;
  };

  #advance(): void {
    const now = performance.now();
    this.#time = Math.min(this.#time + now - this.#now, Math.max(this.#time, Math.max(this.#shown, this.#heard) + MAX_STILL));
    this.#now = now;
    for (const [id, touch] of this.#touches) {
      if (touch.until > now) continue;
      this.#touches.delete(id);
      this.#changed = true;
    }
  }

  #tick(): void {
    this.#advance();
    // While ffmpeg is far behind, pictures are left out. The others keep their times.
    if (this.#changed && this.#waiting.length < this.#limit && this.#time <= MAX_LENGTH) this.#take();
    this.#writing ??= this.#write().finally(() => { this.#writing = null; });
  }

  /** Keeps the screen as it is now for the video. */
  #take(): void {
    this.#changed = false;
    this.#shown = showTime(this.#time, this.#shown);
    const { pixels, width, height } = this.#image;
    let frame: Buffer = this.#spare.pop() ?? Buffer.allocUnsafeSlow(pixels.length);
    if (frame.length !== pixels.length) frame = Buffer.allocUnsafeSlow(pixels.length); // the device was turned
    pixels.copy(frame);
    for (const { x, y } of this.#touches.values()) this.#drawTouch(frame, x, y);
    if (width !== this.#size[0] || height !== this.#size[1]) frame = fit(frame, this.#image, this.#size);
    this.#waiting.push({ time: this.#shown, frame });
  }

  /** Hands pictures to ffmpeg for as long as the app rests or too many wait. */
  async #write(): Promise<void> {
    const input = this.#ffmpeg.stdin!;
    while (this.#waiting.length && (this.#stopping || this.#waiting.length >= this.#limit || performance.now() - this.#moved >= REST)) {
      const { time, frame } = this.#waiting.shift()!;
      input.write(matroskaCluster(time, frame.length));
      // The callback also runs, with an error, when ffmpeg is gone.
      await new Promise<void>((resolve) => input.write(frame, () => resolve()));
      this.#spare.push(frame);
    }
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

/**
 * When a picture is shown that is ready at `time`, after one shown at `last`. Apps draw 60 pictures a second, but some take longer
 * than others, so they arrive unevenly. As on a device, each waits for the next beat of the screen, at most one long. Without that,
 * two fall into one beat when the video plays, and the first is never seen.
 */
export function showTime(time: number, last: number): number {
  return Math.max(time, Math.min(last, time) + BEAT);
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

// Matroska is the simplest container that ffmpeg reads from a pipe and that gives each raw picture its own time.

/** An element: its id, its size in 8 bytes, its content. Without content, the size is given or stays open. */
function element(id: number, content?: Buffer | Buffer[] | number, size?: number): Buffer {
  const name = Buffer.from(id.toString(16).padStart(id > 0xffffff ? 8 : id > 0xffff ? 6 : id > 0xff ? 4 : 2, "0"), "hex");
  const length = Buffer.alloc(8);
  let data = Buffer.alloc(0);
  if (typeof content === "number") { data = Buffer.alloc(8); data.writeBigUInt64BE(BigInt(content)); } else if (content) data = Buffer.concat([content].flat());
  length.writeBigUInt64BE(1n << 56n | (content === undefined && size === undefined ? (1n << 56n) - 1n : BigInt(size ?? data.length)));
  return Buffer.concat([name, length, data]);
}

function matroskaHeader([width, height]: [number, number]): Buffer {
  const text = (value: string) => Buffer.from(value, "latin1");
  const video = element(0xe0, [element(0xb0, width), element(0xba, height), element(0x2eb524, text("RGBA"))]);
  return Buffer.concat([
    element(0x1a45dfa3, [element(0x4282, text("matroska")), element(0x4287, 4), element(0x4285, 2)]),
    element(0x18538067), // the segment, open to the end
    element(0x1549a966, [element(0x2ad7b1, 1_000_000)]), // times are in ms
    element(0x1654ae6b, [element(0xae, [element(0xd7, 1), element(0x73c5, 1), element(0x83, 1), element(0x86, text("V_UNCOMPRESSED")), video])]),
  ]);
}

/** What comes before the pixels of a picture. */
function matroskaCluster(time: number, length: number): Buffer {
  const block = Buffer.from([0x81, 0, 0, 0x80]); // track 1, at the cluster's time, a key frame
  const inside = Buffer.concat([element(0xe7, Math.round(time)), element(0xa3, undefined, block.length + length), block]);
  return Buffer.concat([element(0x1f43b675, undefined, inside.length + length), inside]);
}
