// Memory that the app writes whole pictures to. See PROTOCOL.md and send_picture in link/simlink.c.
import { randomUUID } from "node:crypto";
import { closeSync, openSync, readSync, rmSync, writeSync } from "node:fs";

/** Where the pictures begin, after the page with the two words. */
const PICTURES = 4096;

export class SharedPictures {
  readonly path = `/dev/shm/simview-${randomUUID()}`;
  readonly #file: number;

  /** Throws where the system has no such memory. */
  constructor() {
    this.#file = openSync(this.path, "wx+", 0o600);
  }

  /** Whether whole pictures are welcome. Viewers on a network do better with the short form. */
  set welcome(value: boolean) {
    this.#write(1, value ? 1 : 0);
  }

  /** Copies the bytes at `at` to `to`, and tells the app that it may use their place again. */
  read(at: number, to: Buffer, number: number): void {
    if (!Number.isSafeInteger(at) || at < PICTURES) throw new Error("the shared picture is out of place");
    for (let done = 0; done < to.length;) {
      const count = readSync(this.#file, to, done, to.length - done, at + done);
      if (!count) throw new Error("the shared picture is not complete");
      done += count;
    }
    this.#write(0, number);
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
