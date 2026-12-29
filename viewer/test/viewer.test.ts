// Drives the real page in Chromium. Skipped when there is no Chromium.
// Set CHROMIUM to its path if it is not found.
import assert from "node:assert/strict";
import { existsSync } from "node:fs";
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
  sim = await startFake();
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
async function assertSamePixels(): Promise<void> {
  await sim.settle();
  const expected = sim.framebuffer.pixels.reduce((h, b) => (Math.imul(h, 31) + b) | 0, 7);
  await page.waitForFunction((want) => {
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
  assert.deepEqual(problems, []);
});
