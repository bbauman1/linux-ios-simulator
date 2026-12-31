// What the app plays, in the list for agents and in recordings. viewer.test.ts listens in the browser.
import assert from "node:assert/strict";
import { spawn } from "node:child_process";
import { test } from "node:test";
import { setTimeout as sleep } from "node:timers/promises";
import { perform } from "../src/actions.ts";
import type { Sound } from "../src/sound.ts";
import { screen, startFake } from "./helpers.ts";

/** Runs a tool with a video as its input. */
async function pipe(tool: string, args: string[], input: Buffer): Promise<Buffer> {
  const child = spawn(tool, args, { stdio: ["pipe", "pipe", "inherit"] });
  child.stdin.on("error", () => {}); // it may have read enough
  child.stdin.end(input);
  const chunks: Buffer[] = [];
  for await (const chunk of child.stdout) chunks.push(chunk as Buffer);
  return Buffer.concat(chunks);
}

test("a sound arrives whole, and is listed with its name", async () => {
  const sim = await startFake("iphone-17", { FAKE_SOUND: "1" });
  try {
    const blocks: Sound[] = [];
    sim.on("sound", (sound) => blocks.push(sound));
    assert.equal(await screen(sim, "sounds"), "Nothing was heard");
    const before = performance.now();
    await perform(sim, "tap", { label: "Apples" });
    await sleep(1200);
    const samples = Buffer.concat(blocks.map((b) => b.samples));
    assert.ok(Math.abs(samples.length / 4 - 48_000) < 500, `${samples.length / 4} samples`);
    assert.ok(blocks[0]!.time > before && blocks[0]!.time < before + 500);
    for (const [i, block] of blocks.entries()) if (i) assert.ok(Math.abs(block.time - blocks[i - 1]!.time - 20) < 0.1);
    for (const at of [100, 20_000, 40_000]) {
      const wanted = Math.sin(2 * Math.PI * 440 * at / 48_000) * 0.5 * 32767;
      assert.ok(Math.abs(samples.readInt16LE(at * 4) - wanted) < 2);
      assert.ok(Math.abs(samples.readInt16LE(at * 4 + 2) - wanted / 2) < 2);
    }
    assert.match(await screen(sim, "sounds"), /^1\.\d+ s ago, for 1 s, up to -6 dB: beep\.wav$/);
    // Two sounds and the silence between them, as a file
    const again = performance.now();
    await perform(sim, "tap", { label: "Bananas" });
    await sleep(1200);
    const { audio } = await perform(sim, "sounds", { save: true });
    const saved = await pipe("ffmpeg", ["-v", "error", "-f", "wav", "-i", "-", "-f", "s16le", "-"], audio!);
    assert.ok(samples.equals(saved.subarray(0, samples.length)), "the first sound, exactly");
    const length = saved.length / 4 / 48_000, wanted = (again - blocks[0]!.time) / 1000 + 1;
    assert.ok(length > wanted && length < wanted + 0.5, `${length} s, not ${wanted}`);
    const part = (await perform(sim, "sounds", { seconds: 1, save: true })).audio!.length / 4 / 48_000;
    assert.ok(part > 0.3 && part < 1, `${part} s of the last one`);
    assert.equal((await perform(sim, "sounds", {})).audio, undefined);
  } finally {
    await sim.close();
  }
});

test("a recording has the sound at its time, also after a still period that was cut", async () => {
  const sim = await startFake("iphone-17", { FAKE_SOUND: "1" });
  try {
    const record = async (use: () => Promise<unknown>) => {
      await sim.startRecording();
      await use();
      const { video, seconds } = await sim.stopRecording();
      const streams = await pipe("ffprobe", ["-v", "error", "-show_entries", "stream=codec_type", "-of", "csv=p=0", "-"], video);
      return { video, seconds, streams: streams.toString().trim().split("\n") };
    };
    assert.deepEqual((await record(() => sleep(300))).streams, ["video"]);

    const { video, streams, seconds } = await record(async () => {
      await sleep(3000); // one second of this stays
      await perform(sim, "tap", { label: "Apples" });
      await sleep(1700);
      await perform(sim, "tap", { label: "Bananas" });
      await sleep(1200);
    });
    assert.deepEqual(streams, ["video", "audio"]);
    const samples = await pipe("ffmpeg", ["-v", "error", "-i", "-", "-f", "s16le", "-ac", "2", "-ar", "48000", "-"], video);
    assert.ok(Math.abs(samples.length / 4 / 48_000 - seconds) < 0.1);
    // In hundredths of a second, where the sound starts and stops
    const edges: number[] = [];
    let loud = false;
    for (let i = 0; i + 1920 <= samples.length; i += 1920) {
      let peak = 0;
      for (let j = i; j < i + 1920; j += 4) peak = Math.max(peak, Math.abs(samples.readInt16LE(j)));
      if (peak > 3000 !== loud) {
        loud = !loud;
        edges.push(i / 1920);
      }
    }
    assert.equal(edges.length, 4, `edges at ${edges}`);
    const [on, off, onAgain, offAgain] = edges as [number, number, number, number];
    assert.ok(on >= 100 && on < 160, `the first sound is at ${on}`);
    assert.ok(Math.abs(off - on - 100) < 4 && Math.abs(offAgain - onAgain - 100) < 4, `edges at ${edges}`);
    assert.ok(onAgain - on > 170 && onAgain - on < 230, `edges at ${edges}`);
  } finally {
    await sim.close();
  }
});
