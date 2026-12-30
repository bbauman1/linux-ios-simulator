// Frames without a short form, such as photos: through shared memory, or through the socket while a viewer is connected.
import assert from "node:assert/strict";
import { execFile, spawn } from "node:child_process";
import { once } from "node:events";
import { mkdtemp, rm, writeFile } from "node:fs/promises";
import { createServer, type Socket } from "node:net";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { test } from "node:test";
import { setTimeout } from "node:timers/promises";
import { promisify } from "node:util";
import { perform } from "../src/actions.ts";
import type { Change, Rect } from "../src/framebuffer.ts";
import { ReducedImage } from "../src/reduced.ts";
import { SharedPictures } from "../src/shared.ts";
import type { Simulator } from "../src/simulator.ts";
import { fakeApp, screen, startFake } from "./helpers.ts";

/** The number of the frame whose noise is on the screen. Fails if any pixel of it is from another frame. */
function noiseFrame({ framebuffer: { width, height, pixels } }: Simulator): number {
  const quarter = Math.floor(height / 4);
  const value = (x: number, y: number, frame: number) => Math.imul(y * 9176 + x * 40503 + frame * 7919, 2654435761) >>> 8;
  const at = (x: number, y: number) => pixels.readUIntBE((y * width + x) * 4, 3);
  let frame = 0;
  while (value(0, quarter, frame) !== at(0, quarter)) if (++frame > 5000) assert.fail("no such noise");
  for (let y = quarter; y < quarter * 3; y++) for (let x = 0; x < width; x++) if (at(x, y) !== value(x, y, frame)) assert.fail(`the pixel at ${x}, ${y} is not from frame ${frame}`);
  return frame;
}

for (const viewer of [false, true]) test(`photos arrive whole ${viewer ? "with" : "without"} a viewer`, async () => {
  const sim = await startFake("iphone-17", { FAKE_NOISE: "1" });
  try {
    if (viewer) sim.viewersChanged(1);
    await sim.settle();
    const before = noiseFrame(sim);
    let packed = 0, whole = 0;
    const count = (_: unknown, change: Change) => {
      if (change.packed) packed++; else whole++;
      noiseFrame(sim);
    };
    sim.on("frame", count);
    await perform(sim, "swipe", { direction: "up" });
    await perform(sim, "tap", { label: "Settings" });
    sim.off("frame", count);
    assert.ok(noiseFrame(sim) > before + 5);
    assert.ok(viewer ? packed > 5 && !whole : whole > 5, `${packed} packed, ${whole} whole`);
    // What the page or a script asks for is this picture too.
    assert.match(await screen(sim, "tree"), /back-button/);
  } finally {
    await sim.close();
  }
});

test("a picture read from shared memory is the frame's own, and a restart gets new memory", async () => {
  const sim = await startFake("iphone-17", { FAKE_NOISE: "1" });
  try {
    await sim.settle();
    const seen = new Promise<Change>((resolve) => sim.once("frame", (_, change) => { void change.data; resolve(change); }));
    await perform(sim, "tap", { label: "Settings" });
    const { data, rects: [rect] } = await seen;
    assert.equal(data.length, rect![2] * rect![3] * 4);
    assert.notDeepEqual(data, sim.framebuffer.crop(rect!));
    await sim.restart();
    await sim.settle();
    noiseFrame(sim);
    await perform(sim, "tap", { label: "Settings" });
    noiseFrame(sim);
  } finally {
    await sim.close();
  }
});

test("a recording keeps every picture of a motion, in order and at its time", async () => {
  const sim = await startFake("iphone-17", { FAKE_NOISE: "1" });
  const folder = await mkdtemp(join(tmpdir(), "simview-test-"));
  try {
    await sim.settle();
    await sim.startRecording({ touches: false });
    const times: number[] = [];
    const note = () => { times.push(performance.now()); };
    sim.on("frame", note);
    await perform(sim, "swipe", { direction: "up" });
    await perform(sim, "tap", { label: "Settings" });
    await sim.settle();
    const { video } = await sim.stopRecording();
    sim.off("frame", note);
    await writeFile(join(folder, "video.mp4"), video);
    const run = promisify(execFile);
    const { stdout } = await run("ffprobe", ["-v", "error", "-show_entries", "packet=pts_time", "-of", "csv=p=0", join(folder, "video.mp4")]);
    const shown = stdout.trim().split("\n").map(parseFloat).sort((a, b) => a - b);
    // The first picture is from before the motion, and the last one is there twice.
    assert.equal(shown.length, times.length + 2);
    const steps = (list: number[], unit: number) => list.slice(1).map((time, i) => (time - list[i]!) * unit);
    const [seen, recorded] = [steps(times, 1), steps(shown.slice(1, -1), 1000)];
    seen.forEach((step, i) => assert.ok(Math.abs(step - recorded[i]!) < 12 || step > 900, `picture ${i}: ${step} and ${recorded[i]} ms`));
  } finally {
    await sim.close();
    await rm(folder, { recursive: true });
  }
});

test("the app's small pictures are those the server would make, and only a recording asks for them", async () => {
  const sim = await startFake("iphone-17", { FAKE_NOISE: "1" });
  try {
    await sim.settle();
    let small = 0, none = 0;
    const image = new ReducedImage(sim.framebuffer);
    const note = (rect: Rect, { half }: Change) => { image.update(rect, half); if (half) small++; else none++; };
    sim.on("frame", note);
    await perform(sim, "swipe", { direction: "up" });
    await sim.settle();
    assert.ok(none > 5 && !small, `${none} without, ${small} small`);
    await sim.startRecording({ touches: false });
    await perform(sim, "swipe", { direction: "down" });
    await perform(sim, "tap", { label: "Settings" });
    await sim.settle();
    assert.ok(small > 5, `${small} small`);
    assert.ok(image.pixels.equals(new ReducedImage(sim.framebuffer).pixels));
    await sim.stopRecording();
  } finally {
    await sim.close();
  }
});

test("pictures that the app kept are there for a viewer who comes later, and after the app has ended", async () => {
  const sim = await startFake("iphone-17", { FAKE_NOISE: "1" });
  try {
    await perform(sim, "swipe", { direction: "up" });
    await sim.settle();
    // Nobody has looked at the last pictures yet.
    sim.viewersChanged(1);
    const changes: Change[] = [];
    const count = (_: unknown, change: Change) => { changes.push(change); noiseFrame(sim); };
    sim.on("frame", count);
    await perform(sim, "tap", { label: "Settings" });
    await sim.settle();
    sim.off("frame", count);
    assert.ok(changes.length > 5 && changes.every((change) => change.packed));
    sim.viewersChanged(-1);
    await perform(sim, "tap", { identifier: "back-button" });
    await sim.settle();
    const last = noiseFrame(sim);
    await perform(sim, "tap", { label: "Settings" });
    await sim.settle();
    await sim.terminate();
    assert.ok(noiseFrame(sim) > last);
  } finally {
    await sim.close();
  }
});

test("a picture that the app draws several times is still there for whoever looks later", async () => {
  const sim = await startFake("iphone-17", { FAKE_REPEAT: "6" });
  try {
    await sim.settle();
    const { width, height, pixels } = sim.framebuffer;
    assert.ok(width > 0 && pixels.length === width * height * 4 && pixels.some((byte, i) => i % 4 !== 3 && byte !== 0), "the picture is not black");
  } finally {
    await sim.close();
  }
});

test("an app ends when the server disappears while it waits for a picture to be read", async () => {
  // A server that takes the app's messages and never reads a picture.
  const folder = await mkdtemp(join(tmpdir(), "simview-test-"));
  const shared = new SharedPictures();
  shared.welcome = true;
  const connected = Promise.withResolvers<Socket>();
  const server = createServer(connected.resolve).listen(join(folder, "socket"));
  const app = spawn(fakeApp, { env: { ...process.env, FAKE_NOISE: "1", SIMLINK_SOCKET: join(folder, "socket"), SIMLINK_FRAMES: shared.path }, stdio: "ignore" });
  try {
    const socket = await connected.promise;
    socket.on("error", () => {}).resume();
    const send = (message: object) => {
      const json = Buffer.from(JSON.stringify(message));
      const head = Buffer.alloc(8);
      head.writeUInt32LE(json.length);
      socket.write(Buffer.concat([head, json]));
    };
    send({ type: "configure", width: 402, height: 874, scale: 3, safeTop: 62, safeBottom: 34, safeLeft: 0, safeRight: 0, dark: false });
    // Two frames can be on their way. With the third one, the app's main thread waits too.
    for (let i = 0; i < 6; i++) send({ type: "appearance", dark: i % 2 === 0 });
    await setTimeout(1000);
    assert.equal(app.exitCode, null, "the app waits");
    const ended = once(app, "exit");
    socket.destroy();
    await Promise.race([ended, setTimeout(3000).then(() => assert.fail("the app still runs"))]);
  } finally {
    app.kill("SIGKILL");
    server.close();
    shared.close();
    await rm(folder, { recursive: true });
  }
});
