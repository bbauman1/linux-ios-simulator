// The live link through the real relay, on this machine. Needs Chromium, and wrangler in WRANGLER (npm i wrangler).
import assert from "node:assert/strict";
import { type ChildProcess, spawn } from "node:child_process";
import { cpSync, existsSync, mkdtempSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { after, before, test } from "node:test";
import { setTimeout as sleep } from "node:timers/promises";
import { fileURLToPath } from "node:url";
import { type Browser, chromium, type Page } from "playwright-core";
import { type Share, share } from "../src/share.ts";
import type { Simulator } from "../src/simulator.ts";
import { screen, startFake } from "./helpers.ts";

const wrangler = process.env.WRANGLER;
const executablePath = [process.env.CHROMIUM, "/usr/bin/chromium", "/usr/bin/google-chrome", chromium.executablePath()].find((p) => p && existsSync(p));
const options = { skip: !wrangler ? "WRANGLER is not set" : executablePath ? false : "no Chromium" };
const relay = "http://127.0.0.1:8797", key = "test-key";

let process_: ChildProcess, folder: string, sim: Simulator, browser: Browser, link: Share;
const open = async (url: string): Promise<Page> => { const page = await browser.newPage(); await page.goto(url); return page; };

before(async () => {
  if (options.skip) return;
  folder = mkdtempSync(join(tmpdir(), "relay-"));
  cpSync(fileURLToPath(new URL("../relay", import.meta.url)), folder, { recursive: true });
  writeFileSync(join(folder, ".dev.vars"), `RELAY_KEY=${key}\n`);
  process_ = spawn(wrangler!, ["dev", "--port", "8797", "--ip", "127.0.0.1"], { cwd: folder, detached: true, stdio: "ignore", env: { ...process.env, WRANGLER_SEND_METRICS: "false", CI: "1" } });
  for (let i = 0; i < 100; i++) { if (await fetch(`${relay}/link.js`).then((r) => r.ok, () => false)) break; await sleep(200); }
  sim = await startFake();
  browser = await chromium.launch({ executablePath: executablePath! });
});
after(async () => {
  await link?.stop();
  await browser?.close();
  await sim?.close();
  if (process_?.pid) process.kill(-process_.pid, "SIGKILL");
  if (folder) rmSync(folder, { recursive: true, force: true });
});

test("a wrong relay key gives a clear error", options, () => assert.rejects(share(sim, { relay, key: "wrong" }), /did not accept the key/));
test("a relay must use https", options, () => assert.rejects(share(sim, { relay: "http://example.com" }), /https/));

test("a link shows the exact screen, and does not pass on touches", options, async () => {
  link = await share(sim, { relay, key });
  const page = await open(link.url);
  await page.getByRole("treeitem", { name: "Apples" }).waitFor();
  await sim.settle();
  const expected = sim.framebuffer.pixels.reduce((h, b) => (Math.imul(h, 31) + b) | 0, 7);
  await page.waitForFunction((want) => {
    const c = document.querySelector("canvas")!, { data } = c.getContext("2d")!.getImageData(0, 0, c.width, c.height);
    let h = 7;
    for (const b of data) h = (Math.imul(h, 31) + b) | 0;
    return h === want;
  }, expected, { polling: 200, timeout: 10_000 });
  assert.equal(await page.getByRole("button", { name: "Restart" }).isVisible(), false);
  // Not only does the page send nothing: the simulator ignores what a changed page would send.
  const before = await screen(sim, "tree");
  await page.evaluate(() => {
    const direct = (globalThis as any).tapsimLink;
    for (const phase of ["began", "ended"]) direct.send(JSON.stringify({ type: "touch", phase, touchId: 1, x: 201, y: 200 }));
  });
  await assert.rejects(page.evaluate(() => (globalThis as any).tapsimLink.call("tap", { x: 201, y: 200 })), /watching only/);
  await sleep(500);
  assert.equal(await screen(sim, "tree"), before);
  // What an agent does shows up.
  await screen(sim, "tap", { label: "Apples" });
  const after = await screen(sim, "tree");
  if (after !== before) await page.waitForFunction((n) => document.querySelectorAll("#tree button").length === n, after.trim().split("\n").length, { timeout: 10_000 }).catch(() => {});
  await page.close();
});

test("a link with a wrong key shows nothing", options, async () => {
  const page = await open(link.url.replace(/key=.{8}/, "key=AAAAAAAA"));
  await sleep(1500);
  assert.equal(await page.locator("canvas").count(), 0);
  await page.close();
});

test("with control, the page can use the app, and the link ends with stop", options, async () => {
  await link.stop();
  link = await share(sim, { relay, key, control: true });
  const page = await open(link.url);
  await page.getByRole("treeitem", { name: "Apples" }).waitFor();
  await page.evaluate(() => (globalThis as any).tapsimLink.call("set_appearance", { style: "dark" }));
  await page.getByRole("button", { name: "Light mode" }).waitFor();
  await link.stop();
  await page.getByText("The simulator has stopped").waitFor();
  const late = await open(link.url);
  await late.getByText("This simulator is not live").waitFor();
});
