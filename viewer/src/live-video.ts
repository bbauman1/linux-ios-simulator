// Live VP8 video for viewers whose connection cannot keep up with lossless changes.
import { type ChildProcess, spawn } from "node:child_process";
import type { Framebuffer, Rect } from "./framebuffer.ts";
import { ReducedImage } from "./reduced.ts";

const FILE_HEADER = 32;
const FRAME_HEADER = 12;

/** Every encode() gives one call of `onFrame`, unless ffmpeg cannot run: then `failed` is called once. */
export class LiveVideo {
  readonly image: ReducedImage;
  readonly #ffmpeg: ChildProcess;
  #received = Buffer.alloc(0);
  #started = false;
  #closed = false;

  constructor(fb: Framebuffer, bitsPerSecond: number, onFrame: (data: Buffer, key: boolean) => void, failed: () => void) {
    this.image = new ReducedImage(fb);
    this.#ffmpeg = spawn("ffmpeg", [
      "-v", "error", "-probesize", "32", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", `${this.image.width}x${this.image.height}`, "-r", "30", "-i", "-",
      "-c:v", "libvpx", "-deadline", "realtime", "-cpu-used", "8", "-lag-in-frames", "0", "-error-resilient", "1", "-threads", "4", "-g", "100000",
      "-b:v", String(bitsPerSecond), "-maxrate", String(bitsPerSecond), "-bufsize", String(bitsPerSecond / 2), "-pix_fmt", "yuv420p",
      "-fps_mode", "passthrough", "-flush_packets", "1", "-f", "ivf", "-",
    ], { stdio: ["pipe", "pipe", "ignore"] });
    const fail = () => {
      if (this.#closed) return;
      this.#closed = true;
      failed();
    };
    this.#ffmpeg.once("error", fail).once("close", fail);
    this.#ffmpeg.stdin!.on("error", () => {});
    this.#ffmpeg.stdout!.on("data", (data: Buffer) => {
      this.#received = Buffer.concat([this.#received, data]);
      if (!this.#started) {
        if (this.#received.length < FILE_HEADER) return;
        this.#received = this.#received.subarray(FILE_HEADER);
        this.#started = true;
      }
      while (this.#received.length >= FRAME_HEADER) {
        const end = FRAME_HEADER + this.#received.readUInt32LE();
        if (this.#received.length < end) return;
        const frame = this.#received.subarray(FRAME_HEADER, end);
        this.#received = this.#received.subarray(end);
        if (!this.#closed) onFrame(frame, (frame[0]! & 1) === 0);
      }
    });
  }

  update(rect: Rect): void {
    this.image.update(rect);
  }

  encode(): void {
    this.#ffmpeg.stdin!.write(Buffer.from(this.image.pixels));
  }

  close(): void {
    this.#closed = true;
    this.#ffmpeg.kill("SIGKILL");
  }
}
