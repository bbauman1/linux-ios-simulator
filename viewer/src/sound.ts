// What an app plays: samples from its mixer, for viewers and recordings. See PROTOCOL.md, "Sound".
import { spawn } from "node:child_process";
import { closeSync, ftruncateSync, openSync, writeSync } from "node:fs";
import { rename, rm } from "node:fs/promises";
import { createServer, type Server, type Socket } from "node:net";

export const RATE = 48_000;
/** Bytes for one moment: two channels of 16 bits. */
const FRAME = 4;
const HEAD = 16;
const SAMPLES = 0;
const NAME = 1;
/** Sounds with less silence between them, in ms, count as one. */
const GAP = 300;
/** How much sound is kept for saving, in seconds: about 23 MB. */
const KEPT = 120;

/** `time` is when the first sample is heard, on performance.now()'s clock. */
export interface Sound { time: number; samples: Buffer }
/** A stretch of time in which something could be heard. `peak` is from 0 to 1. */
export interface Heard { start: number; end: number; peak: number; names: string[] }

/** Takes what the app's mixer sends. An app that breaks the format only loses its sound. */
export class SoundInput {
  readonly heard: Heard[] = [];
  readonly #server: Server;
  readonly #clients = new Set<Socket>();
  #names: { name: string; time: number }[] = [];
  readonly #kept: Sound[] = [];

  constructor(path: string, onSound: (sound: Sound) => void) {
    this.#server = createServer((socket) => {
      this.#clients.add(socket);
      socket.on("error", () => {}).on("close", () => this.#clients.delete(socket));
      let data: Buffer = Buffer.alloc(0);
      socket.on("data", (chunk: Buffer) => {
        data = data.length ? Buffer.concat([data, chunk]) : chunk;
        while (data.length >= HEAD) {
          const end = HEAD + data.readUInt32LE(8);
          if (end > 1 << 20) { socket.destroy(); return; }
          if (data.length < end) return;
          // The app's clock is Linux's monotonic one, which hrtime reads too.
          const time = Number(data.readBigInt64LE(0) - process.hrtime.bigint()) / 1e6 + performance.now();
          const content = data.subarray(HEAD, end);
          if (data.readUInt32LE(12) === NAME) this.#started(content.toString(), time);
          else if (data.readUInt32LE(12) === SAMPLES && content.length && content.length % FRAME === 0) {
            this.#hear(time, content);
            this.#keep({ time, samples: Buffer.from(content) });
            onSound({ time, samples: content });
          }
          data = data.subarray(end);
        }
      });
    });
    this.#server.on("error", () => {}); // then there is no sound
    this.#server.listen(path);
  }

  close(): void {
    for (const client of this.#clients) client.destroy();
    this.#server.close();
  }

  #keep(sound: Sound): void {
    this.#kept.push(sound);
    // Not for each block, because taking them out at the front moves all others.
    if (this.#kept[0]!.time < sound.time - (KEPT + 10) * 1000) this.#kept.splice(0, this.#kept.findIndex((s) => s.time >= sound.time - KEPT * 1000));
  }

  /** From the first sound of the last seconds to the last one, with the silence between them. */
  wave(seconds: number): Buffer | undefined {
    const from = performance.now() - Math.min(seconds, KEPT) * 1000;
    const sounds = this.#kept.filter((s) => s.time >= from);
    if (!sounds.length) return undefined;
    const start = sounds[0]!.time;
    const last = sounds.at(-1)!;
    const all = Buffer.alloc(44 + Math.round((last.time - start) / 1000 * RATE) * FRAME + last.samples.length + RATE / 100 * FRAME);
    let end = 0;
    for (const { time, samples } of sounds) {
      // Blocks that follow each other are joined exactly.
      const place = Math.round((time - start) / 1000 * RATE) * FRAME;
      if (Math.abs(place - end) > RATE / 1000 * FRAME) end = Math.max(end, place);
      end += samples.copy(all, 44 + end);
    }
    all.write("RIFF", 0); all.writeUInt32LE(36 + end, 4); all.write("WAVEfmt ", 8); all.writeUInt32LE(16, 16);
    all.writeUInt16LE(1, 20); all.writeUInt16LE(2, 22); all.writeUInt32LE(RATE, 24); all.writeUInt32LE(RATE * FRAME, 28); all.writeUInt16LE(FRAME, 32); all.writeUInt16LE(16, 34);
    all.write("data", 36); all.writeUInt32LE(end, 40);
    return all.subarray(0, 44 + end);
  }

  #started(name: string, time: number): void {
    const last = this.heard.at(-1);
    if (last && time <= last.end + GAP) last.names.push(name);
    else this.#names = [...this.#names, { name, time }].slice(-20); // its samples follow
  }

  #hear(time: number, samples: Buffer): void {
    let peak = 0;
    for (let i = 0; i < samples.length; i += 2) peak = Math.max(peak, Math.abs(samples.readInt16LE(i)));
    peak /= 32768;
    const end = time + samples.length / FRAME / RATE * 1000;
    const last = this.heard.at(-1);
    if (last && time <= last.end + GAP) {
      last.end = end;
      last.peak = Math.max(last.peak, peak);
      return;
    }
    // Reading a file can take a moment. Names of sounds that were never heard are left out.
    this.heard.push({ start: time, end, peak, names: this.#names.filter((n) => n.time > time - 2000).map((n) => n.name) });
    this.#names = [];
    if (this.heard.length > 100) this.heard.shift();
  }
}

/** The sound of a recording: a file of samples in which silence is a hole, joined with the video at the end. */
export class SoundTrack {
  readonly #path: string;
  readonly #file: number;
  /** Where the last sound ended, in the file and on the app's clock. */
  #end = 0;
  #until = 0;

  constructor(path: string) {
    this.#path = path;
    this.#file = openSync(path, "w");
  }

  get isEmpty(): boolean { return this.#end === 0; }

  /** `at` is the sound's place in the video, in ms. */
  add({ time, samples }: Sound, at: number): void {
    // Blocks that follow each other are joined exactly.
    const place = Math.abs(time - this.#until) < 1 ? this.#end : Math.max(this.#end, Math.round(Math.max(0, at) / 1000 * RATE) * FRAME);
    writeSync(this.#file, samples, 0, samples.length, place);
    this.#end = place + samples.length;
    this.#until = time + samples.length / FRAME / RATE * 1000;
  }

  /** Puts the sound into the video, which stays as it is if there was none. */
  async join(video: string, seconds: number): Promise<void> {
    if (this.isEmpty) return;
    ftruncateSync(this.#file, Math.round(seconds * RATE) * FRAME);
    const joined = `${video}.sound.mp4`;
    const ffmpeg = spawn("ffmpeg", ["-v", "error", "-i", video, "-f", "s16le", "-ar", String(RATE), "-ac", "2", "-i", this.#path,
      "-map", "0:v", "-map", "1:a", "-c:v", "copy", "-c:a", "aac", "-b:a", "160k", "-movflags", "+faststart", "-y", joined], { stdio: ["ignore", "ignore", "pipe"] });
    let errors = "";
    ffmpeg.stderr.on("data", (data) => { errors = (errors + data).slice(-2000); });
    await new Promise<void>((resolve, reject) => ffmpeg.once("error", reject)
      .once("close", (code) => code === 0 ? resolve() : reject(new Error(`ffmpeg failed: ${errors.trim()}`))));
    await rename(joined, video);
  }

  async close(): Promise<void> {
    closeSync(this.#file);
    await rm(this.#path, { force: true });
  }
}
