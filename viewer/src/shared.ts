// Memory that the app writes whole pictures to. See PROTOCOL.md and send_picture in link/simlink.c.
import { randomUUID } from "node:crypto";
import { closeSync, openSync, readSync, rmSync, writeSync } from "node:fs";

/** Where the pictures begin, after the page of words. */
const PICTURES = 4096;
/** The words, as in link/simlink.c. After them come three for each of the three places: the picture's number, width and height. */
const READ = 0, WHOLE = 1, WANTED = 2, ROOM = 3, PLACES = 4;

export class SharedPictures {
  readonly path = `/dev/shm/simview-${randomUUID()}`;
  readonly #file: number;

  /** Throws where the system has no such memory. */
  constructor() {
    this.#file = openSync(this.path, "wx+", 0o600);
  }

  /** Whether whole pictures are welcome. Viewers on a network do better with the short form. */
  set welcome(value: boolean) {
    this.#write(WHOLE, value ? 1 : 0);
  }

  /** Lets the app leave its pictures where they are, for readNewest. With `half`, it also writes each at half the size, for readHalf. */
  leave(half: boolean): void {
    this.#write(WANTED, half ? 3 : 1);
  }

  /** Fills `to` with the newest picture of this size that is complete. False if there is none. */
  readNewest(width: number, height: number, to: Buffer): boolean {
    const words = () => {
      const bytes = Buffer.alloc((PLACES + 9) * 4);
      readSync(this.#file, bytes, 0, bytes.length, 0);
      return new Uint32Array(bytes.buffer, bytes.byteOffset, PLACES + 9);
    };
    for (let tries = 0; tries < 50; tries++) {
      const now = words();
      const numbers = [0, 1, 2].map((i) => now[PLACES + i * 3 + 1] === width && now[PLACES + i * 3 + 2] === height ? now[PLACES + i * 3]! : 0);
      const number = Math.max(...numbers);
      if (!number) return false;
      const place = numbers.indexOf(number);
      this.#fill(to, PICTURES + place * now[ROOM]!);
      // The app may have begun to draw the next one there.
      if (words()[PLACES + place * 3] === number) return true;
    }
    return false;
  }

  /** Copies the bytes at `at` to `to`. The app writes the next small picture once `done` has its number. */
  readHalf(at: number, to: Buffer): void {
    this.#fill(to, at);
  }

  done(number: number): void {
    this.#write(READ, number);
  }

  /** Copies the bytes at `at` to `to`, and tells the app that it may use their place again. */
  read(at: number, to: Buffer, number: number): void {
    this.#fill(to, at);
    this.done(number);
  }

  #fill(to: Buffer, at: number): void {
    if (!Number.isSafeInteger(at) || at < PICTURES) throw new Error("the shared picture is out of place");
    for (let done = 0; done < to.length;) {
      const count = readSync(this.#file, to, done, to.length - done, at + done);
      if (!count) throw new Error("the shared picture is not complete");
      done += count;
    }
  }

  #write(word: number, value: number): void {
    const bytes = Buffer.alloc(4);
    bytes.writeUInt32LE(value >>> 0);
    writeSync(this.#file, bytes, 0, 4, word * 4);
  }

  /** The app has its own hold on the memory. */
  close(): void {
    closeSync(this.#file);
    rmSync(this.path, { force: true });
  }
}
