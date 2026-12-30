// Drives the real page in Chromium. Skipped when there is no Chromium.
// Set CHROMIUM to its path if it is not found.
import assert from "node:assert/strict";
import { existsSync } from "node:fs";
import { connect, createServer } from "node:net";
import { after, before, test } from "node:test";
import { type Browser, chromium, type Page } from "playwright-core";
import { perform } from "../src/actions.ts";
import { type RunningServer, serve } from "../src/server.ts";
import type { Simulator } from "../src/simulator.ts";
import { screen, startFake } from "./helpers.ts";

const executablePath = [process.env.CHROMIUM, "/usr/bin/chromium", "/usr/bin/google-chrome", chromium.executablePath()]
  .find((p) => p && existsSync(p));
const options = { skip: executablePath ? false : "no Chromium" };

let sim: Simulator;
let server: RunningServer;
let browser: Browser;
let page: Page;
const problems: string[] = [];

before(async () => {
  if (!executablePath) return;
  sim = await startFake("iphone-17", { FAKE_SOUND: "1" });
  server = await serve(sim);
  browser = await chromium.launch({ executablePath });
  page = await browser.newPage({ viewport: { width: 1200, height: 860 } });
  page.on("pageerror", (e) => problems.push(e.message));
  page.on("console", (m) => { if (m.type() === "error") problems.push(m.text()); });
  await page.goto(server.viewerUrl);
  await page.getByRole("treeitem", { name: "Apples" }).waitFor();
});
after(async () => {
  await browser?.close();
  await sim?.close();
  await server?.close();
});

/** Device points to page pixels. */
async function at(x: number, y: number): Promise<[number, number]> {
  const box = (await page.locator("#screen").boundingBox())!;
  return [box.x + x / 402 * box.width, box.y + y / 874 * box.height];
}

/** The canvas must end up identical to the server's own framebuffer. */
async function assertSamePixels(on = page): Promise<void> {
  await sim.settle();
  const expected = sim.framebuffer.pixels.reduce((h, b) => (Math.imul(h, 31) + b) | 0, 7);
  await on.waitForFunction((want) => {
    const c = document.querySelector("canvas")!;
    const { data } = c.getContext("2d")!.getImageData(0, 0, c.width, c.height);
    let h = 7;
    for (const b of data) h = (Math.imul(h, 31) + b) | 0;
    return h === want;
  }, expected, { polling: 200, timeout: 10_000 });
}

test("shows the exact screen", options, () => assertSamePixels());

test("records a video", options, async () => {
  await page.getByRole("button", { name: "Record" }).click();
  await page.getByRole("button", { name: "Stop recording" }).waitFor();
  const [video] = await Promise.all([
    page.waitForEvent("download"),
    page.getByRole("button", { name: "Stop recording" }).click(),
  ]);
  assert.match(video.suggestedFilename(), /\.mp4$/);
  await page.getByRole("button", { name: "Record", exact: true }).waitFor();
});

test("a click is a touch", options, async () => {
  await page.mouse.click(...await at(200, 200));
  await perform(sim, "wait_for", { label: "29 left" });
  await assertSamePixels();
});

test("sound is heard, without gaps, until it is muted", options, async () => {
  // Notes what the page plays, and when.
  const listener = await browser.newPage();
  listener.on("pageerror", (e) => problems.push(e.message));
  await listener.addInitScript(() => {
    const played: object[] = (globalThis as any).played = [];
    const start = AudioBufferSourceNode.prototype.start;
    AudioBufferSourceNode.prototype.start = function (at = 0) {
      const samples = this.buffer!.getChannelData(0);
      played.push({ at, late: at < this.context.currentTime, length: samples.length, first: samples[0], last: samples.at(-1) });
      start.call(this, at);
    };
    const createGain = AudioContext.prototype.createGain;
    AudioContext.prototype.createGain = function () { return (globalThis as any).volume = createGain.call(this); };
  });
  await listener.goto(server.viewerUrl);
  await listener.getByRole("treeitem", { name: "Apples" }).waitFor();
  await listener.locator("#app-name").click();
  await perform(sim, "tap", { label: "Coffee" }); // starts the page's sound
  await listener.waitForTimeout(1300);
  await listener.evaluate(() => { (globalThis as any).played.length = 0; });
  await perform(sim, "tap", { label: "Coffee" });
  await listener.waitForTimeout(1300);
  type Block = { at: number; late: boolean; length: number; first: number; last: number };
  const played: Block[] = await listener.evaluate(() => (globalThis as any).played);
  assert.ok(Math.abs(played.reduce((sum, { length }) => sum + length, 0) - 48_000) < 1000);
  for (const [i, block] of played.entries()) {
    assert.ok(!block.late, `block ${i} came too late`);
    const before = played[i - 1];
    if (!before) continue;
    assert.ok(Math.abs(before.at + before.length / 48_000 - block.at) < 1e-6, `there is a gap before block ${i}`);
    assert.ok(Math.abs(before.last - block.first) < 0.03); // as far as this tone moves in one step
  }
  const volume = () => listener.evaluate(() => (globalThis as any).volume.gain.value);
  assert.equal(await volume(), 1);
  await listener.getByRole("button", { name: "Mute" }).click();
  await listener.getByRole("button", { name: "Unmute" }).waitFor();
  await listener.waitForTimeout(100);
  assert.equal(await volume(), 0);
  await listener.close();
});

test("typing goes to the app, including fast typing", options, async () => {
  await page.mouse.click(...await at(100, 144));
  await page.keyboard.type("Dark chocolatee");
  await page.keyboard.press("Backspace");
  await page.keyboard.press("Enter");
  await perform(sim, "wait_for", { label: "Dark chocolate" });
});

test("the wheel scrolls", options, async () => {
  await page.mouse.move(...await at(200, 600));
  for (let i = 0; i < 12; i++) await page.mouse.wheel(0, 100);
  await perform(sim, "wait_for", { label: "Yogurt" });
  await page.waitForTimeout(200);
  await assertSamePixels();
  assert.match(await screen(sim, "scroll_to", { identifier: "item-0", direction: "up" }), /item-0/);
});

test("inspecting selects an element without touching it", options, async () => {
  const before = await screen(sim, "tree");
  await page.getByRole("button", { name: "Inspect" }).click();
  await page.mouse.click(...await at(200, 260));
  await page.locator("#details dd", { hasText: "item-1" }).waitFor();
  assert.equal(await screen(sim, "tree"), before);
  await page.getByRole("button", { name: "Inspect" }).click();
});

/** Passes connections on at `bitsPerSecond`, counted from the server to the browser. */
async function slowProxy(port: number, bitsPerSecond: number) {
  const proxy = createServer((browser) => {
    const upstream = connect(port, "127.0.0.1");
    browser.pipe(upstream);
    browser.on("error", () => upstream.destroy()).on("close", () => upstream.destroy());
    upstream.on("error", () => browser.destroy()).on("close", () => browser.destroy());
    upstream.on("data", (data) => {
      browser.write(data);
      upstream.pause();
      setTimeout(() => upstream.resume(), data.length * 8000 / bitsPerSecond);
    });
  });
  await new Promise<void>((resolve) => proxy.listen(0, "127.0.0.1", resolve));
  return proxy;
}

test("a pinch shows two fingers", options, async () => {
  const pinch = perform(sim, "pinch", { x: 200, y: 300, scale: 1.2, duration: 800 });
  await page.waitForFunction(() => document.querySelectorAll(".finger:not([hidden])").length === 2);
  await pinch;
});

test("scrolling sends what is new, and moves the rest", options, async () => {
  const fast = await browser.newPage();
  const steps: { moved: unknown[]; rects: number[][] }[] = [];
  fast.on("websocket", (socket) => socket.on("framereceived", ({ payload }) => {
    if (typeof payload !== "string") steps.push(...(JSON.parse(payload.subarray(4, 4 + payload.readUInt32LE()).toString()).steps ?? []));
  }));
  try {
    await fast.goto(server.viewerUrl);
    await fast.getByRole("treeitem", { name: "Apples" }).waitFor();
    steps.length = 0;
    for (const direction of ["up", "down", "down"]) await perform(sim, "swipe", { direction, duration: 500 });
    await assertSamePixels(fast);
    const moves = steps.filter((step) => step.moved.length);
    // How many there are depends on how busy the machine is.
    assert.ok(moves.length >= 3 && moves.length > steps.length / 2, `${moves.length} of ${steps.length} frames moved something`);
    const sent = moves.map((step) => step.rects.reduce((sum, [, , w, h]) => sum + w! * h!, 0)).sort((a, b) => a - b)[moves.length >> 1]!;
    assert.ok(sent < sim.framebuffer.width * sim.framebuffer.height / 4, `${sent} pixels were sent`);
  } finally {
    await fast.close();
    await perform(sim, "scroll_to", { label: "Apples", direction: "up" }); // for the next test
  }
});

test("a slow connection gets video while the screen moves, then the exact screen", options, async () => {
  const link = new URL(server.viewerUrl);
  const proxy = await slowProxy(Number(link.port), 2_000_000);
  link.port = String((proxy.address() as { port: number }).port);
  const slow = await browser.newPage();
  const kinds: string[] = [];
  slow.on("pageerror", (e) => problems.push(e.message));
  slow.on("websocket", (socket) => socket.on("framereceived", ({ payload }) => {
    if (typeof payload === "string") return;
    kinds.push(JSON.parse(payload.subarray(4, 4 + payload.readUInt32LE()).toString()).kind ?? "exact");
  }));
  try {
    await slow.goto(link.href);
    await slow.getByRole("treeitem", { name: "Apples" }).waitFor();
    for (const direction of ["up", "down", "up", "down"]) await perform(sim, "swipe", { direction, duration: 800 });
    await assertSamePixels(slow);
    // How many there are depends on how busy the machine is.
    const moving = kinds.slice(kinds.indexOf("video"), kinds.lastIndexOf("video") + 1);
    const videos = moving.filter((k) => k === "video").length;
    assert.ok(videos >= 5 && videos > moving.length / 2, kinds.join(" "));
    assert.equal(kinds.at(-1), "exact");
  } finally {
    await slow.close();
    proxy.close();
  }
});

test("simulated services work from the page", options, async () => {
  await page.getByRole("button", { name: "Simulate" }).click();
  await page.getByRole("button", { name: "Send" }).click();
  await page.getByRole("treeitem", { name: "Your order has shipped" }).waitFor();
  await page.getByRole("button", { name: "Simulate" }).click();
  await page.getByRole("button", { name: "Dark mode" }).click();
  await page.getByRole("button", { name: "Light mode" }).waitFor();
  await assertSamePixels();
});

test("a crash is shown, and the app can be restarted from the page", options, async () => {
  await perform(sim, "tap", { label: "Settings" });
  await perform(sim, "tap", { identifier: "crash-button" }).catch(() => {});
  await page.getByText("Fatal error: crash button tapped").waitFor();
  await page.getByRole("button", { name: "Restart app" }).click();
  await page.getByRole("treeitem", { name: "Apples" }).waitFor();
  // The page may ask for the elements just as the app stops. The server's answer to that is 409, which the browser logs.
  assert.deepEqual(problems.filter((problem) => !problem.includes("409 (Conflict)")), []);
});
