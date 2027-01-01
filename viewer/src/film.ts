// Several pictures right after a touch, on one sheet, for effects that are over before a screenshot could be taken.
import { spawn } from "node:child_process";
import { setTimeout as sleep } from "node:timers/promises";
import type { Simulator, Touch } from "./simulator.ts";

const GAP = 8;
/** Larger sheets would be made smaller by most agents that look at them. */
const LARGEST = 2400;

export interface Sheet { image: Buffer; columns: number; /** When each picture was taken, in ms after the first */ times: number[] }

/** Takes `count` pictures, `interval` ms apart. The first is taken when the last finger lifts. */
export class Film {
  readonly #sim: Simulator;
  readonly #count: number;
  readonly #interval: number;
  readonly #pictures: Buffer[] = [];
  readonly #times: number[] = [];
  #size = "";
  #taking: Promise<void> | null = null;
  #stopped = false;
  readonly #down = new Set<number>();

  constructor(sim: Simulator, count: number, interval: number) {
    this.#sim = sim;
    this.#count = count;
    this.#interval = interval;
    sim.on("agentTouch", this.#onTouch);
  }

  readonly #onTouch = ({ phase, touchId }: Touch): void => {
    if (phase === "began") this.#down.add(touchId);
    if (phase !== "ended" || !this.#down.delete(touchId) || this.#down.size) return;
    this.#sim.off("agentTouch", this.#onTouch);
    this.#taking = this.#take();
    this.#taking.catch(() => {}); // sheet() reports it
  };

  async #take(): Promise<void> {
    const start = performance.now();
    for (let i = 0; i < this.#count && !this.#stopped; i++) {
      const wait = start + i * this.#interval - performance.now();
      if (wait > 0) await sleep(wait);
      const { framebuffer } = this.#sim;
      const width = framebuffer.width >> 1, height = framebuffer.height >> 1;
      if (this.#size && this.#size !== `${width}x${height}`) throw new Error("The device was turned while the pictures were taken");
      this.#size = `${width}x${height}`;
      const picture = Buffer.allocUnsafe(width * height * 4);
      this.#times.push(Math.round(performance.now() - start));
      framebuffer.halve([0, 0, width, height], picture, width);
      this.#pictures.push(picture);
    }
  }

  stop(): void {
    this.#stopped = true;
    this.#sim.off("agentTouch", this.#onTouch);
  }

  /** Waits for the last picture. The sheet reads from left to right, then down. */
  async sheet(): Promise<Sheet> {
    await this.#taking;
    if (!this.#pictures.length) throw new Error("Nothing was touched, so there are no pictures");
    const { width, height } = this.#sim.state.device;
    const count = this.#pictures.length;
    const columns = Math.min(count, Math.max(1, Math.round(Math.sqrt(count * height / width))));
    const rows = Math.ceil(count / columns);
    const scale = Math.min(1, (LARGEST - (columns - 1) * GAP) / (columns * width), (LARGEST - (rows - 1) * GAP) / (rows * height));
    const filter = `scale=${Math.round(width * scale)}:${Math.round(height * scale)}:flags=area,tile=${columns}x${rows}:padding=${GAP}:color=gray`;
    const ffmpeg = spawn("ffmpeg", ["-v", "error", "-f", "rawvideo", "-pix_fmt", "rgba", "-s", this.#size, "-i", "-", "-vf", filter, "-frames:v", "1", "-pix_fmt", "rgb24", "-f", "image2pipe", "-c:v", "png", "-"]);
    const out: Buffer[] = [];
    let errors = "";
    ffmpeg.stdout.on("data", (data) => out.push(data));
    ffmpeg.stderr.on("data", (data) => { errors += data; });
    ffmpeg.stdin.on("error", () => {}); // the exit below says why
    const done = new Promise<void>((resolve, reject) => {
      ffmpeg.once("error", (error: NodeJS.ErrnoException) => reject(new Error(error.code === "ENOENT" ? "Several pictures need ffmpeg. Install it with: apt-get install ffmpeg" : error.message)));
      ffmpeg.once("close", (code) => code === 0 ? resolve() : reject(new Error(`ffmpeg failed: ${errors.trim().slice(-2000)}`)));
    });
    for (const picture of this.#pictures) ffmpeg.stdin.write(picture);
    ffmpeg.stdin.end();
    await done;
    return { image: Buffer.concat(out), columns, times: this.#times };
  }
}
