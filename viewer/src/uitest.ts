// Lets a program of UI tests start apps and use them:
//   simview uitest [options] -- <program>
// The program finds a Unix socket in SIMVIEW_DRIVER. It is not part of the HTTP API, because it can start any program.
// Each request is one line of JSON with a `do`, and each gets one line back: {"ok": ...} or {"error": "..."}.
import { type ChildProcess, spawn } from "node:child_process";
import { chmodSync, mkdtempSync, rmSync } from "node:fs";
import { createServer, type Server } from "node:net";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { createInterface } from "node:readline";
import { setTimeout as sleep } from "node:timers/promises";
import { z } from "zod";
import { Framebuffer, type Rect } from "./framebuffer.ts";
import type { Simulator, Touch } from "./simulator.ts";

const touch = z.object({ id: z.number().int(), phase: z.enum(["began", "moved", "ended", "cancelled"]), x: z.number(), y: z.number(), at: z.number().min(0) });
const strings = z.record(z.string(), z.string());

const requests = {
  /** Ends the running app and starts this one. Answers once it has drawn. */
  launch: { input: z.object({ command: z.array(z.string()).min(1), environment: strings.default({}) }),
    run: (sim: Simulator, i: any) => sim.launch(i.command, i.environment).then(() => sim.state) },
  terminate: { input: z.object({}), run: (sim: Simulator) => sim.terminate() },
  state: { input: z.object({ lines: z.number().int().min(1).max(2000).default(20) }), run: async (sim: Simulator, i: any) => ({ ...sim.state, output: sim.logs.slice(-i.lines).map((l) => l.text) }) },
  /** The elements, after waiting up to `settle` ms for the app to come to rest. */
  tree: { input: z.object({ settle: z.number().min(0).max(60_000).default(0) }), run: async (sim: Simulator, i: any) => {
    const settled = !i.settle || await sim.settle(i.settle);
    return { tree: await sim.fullTree(), settled };
  } },
  settle: { input: z.object({ timeout: z.number().min(0).max(60_000) }), run: (sim: Simulator, i: any) => sim.settle(i.timeout) },
  /** Plays touches, each `at` ms after the first. */
  touches: { input: z.object({ touches: z.array(touch).max(100_000) }), run: play },
  text: { input: z.object({ text: z.string() }), run: (sim: Simulator, i: any) => sim.request("text", i).then(() => null) },
  key: { input: z.object({ key: z.string() }), run: (sim: Simulator, i: any) => sim.request("key", i).then(() => null) },
  /** A PNG of the screen, or of a part of it given in points. */
  screenshot: { input: z.object({ rect: z.tuple([z.number(), z.number(), z.number(), z.number()]).optional() }), run: async (sim: Simulator, i: any) => {
    const { scale } = sim.state.device;
    return { png: (await part(sim.framebuffer, i.rect, scale).png()).toString("base64"), scale };
  } },
  turn: { input: z.object({ landscape: z.boolean() }), run: (sim: Simulator, i: any) => sim.turn(i.landscape).then(() => sim.state) },
  appearance: { input: z.object({ dark: z.boolean() }), run: (sim: Simulator, i: any) => sim.setDark(i.dark) },
  location: { input: z.object({ latitude: z.number(), longitude: z.number() }), run: (sim: Simulator, i: any) => sim.request("location", i).then(() => null) },
  openURL: { input: z.object({ url: z.string() }), run: (sim: Simulator, i: any) => sim.request("openURL", i).then(() => null) },
} satisfies Record<string, { input: z.ZodType; run(sim: Simulator, input: any): Promise<unknown> }>;

let clock = 0;
/** The app gets the times as they were asked for, however late the touches are really sent. */
async function play(sim: Simulator, { touches }: { touches: { id: number; phase: Touch["phase"]; x: number; y: number; at: number }[] }): Promise<null> {
  const start = clock = Math.max(clock + 16, performance.now());
  for (const { id, phase, x, y, at } of touches) {
    const wait = start + at - performance.now();
    if (wait > 1) await sleep(wait);
    const sent = { phase, touchId: id, x, y, time: start + at };
    clock = Math.max(clock, start + at);
    sim.touch(sent);
    sim.emit("agentTouch", sent);
  }
  return null;
}

function part(whole: Framebuffer, points: Rect | undefined, scale: number): Framebuffer {
  if (!points) return whole;
  const [x, y] = [Math.max(0, Math.round(points[0] * scale)), Math.max(0, Math.round(points[1] * scale))];
  const w = Math.min(whole.width, Math.round((points[0] + points[2]) * scale)) - x, h = Math.min(whole.height, Math.round((points[1] + points[3]) * scale)) - y;
  if (w <= 0 || h <= 0) throw new Error("That part is not on the screen");
  const cut = new Framebuffer();
  cut.readRows(w, h, 0, h, (to) => void whole.crop([x, y, w, h]).copy(to));
  return cut;
}

export async function answer(sim: Simulator, line: string): Promise<{ ok: unknown } | { error: string }> {
  try {
    const message = JSON.parse(line) as { do?: unknown };
    const name = String(message.do);
    if (!Object.hasOwn(requests, name)) throw new Error(`There is no request called ${name}`);
    const { input, run } = requests[name as keyof typeof requests];
    const parsed = input.safeParse(message);
    if (!parsed.success) throw new Error(z.prettifyError(parsed.error));
    return { ok: await (run as (sim: Simulator, input: unknown) => Promise<unknown>)(sim, parsed.data) ?? null };
  } catch (error) {
    return { error: (error as Error).message };
  }
}

/** Listens for test programs until closed. */
export async function listen(sim: Simulator): Promise<{ path: string; close(): void }> {
  const directory = mkdtempSync(join(tmpdir(), "simview-driver-"));
  chmodSync(directory, 0o700);
  const path = join(directory, "driver.sock");
  const server: Server = createServer((socket) => {
    socket.on("error", () => {}); // the program ended
    let turn = Promise.resolve();
    createInterface({ input: socket }).on("line", (line) => {
      turn = turn.then(async () => { const reply = await answer(sim, line); if (socket.writable) socket.write(JSON.stringify(reply) + "\n"); });
    });
  });
  await new Promise<void>((resolve, reject) => { server.once("error", reject).listen(path, resolve); });
  return { path, close: () => { server.close(); rmSync(directory, { recursive: true, force: true }); } };
}

/** Runs the tests and returns their exit code. */
export async function runTests(sim: Simulator, command: string[]): Promise<number> {
  const driver = await listen(sim);
  try {
    const child: ChildProcess = spawn(command[0]!, command.slice(1), { stdio: "inherit", env: { ...process.env, SIMVIEW_DRIVER: driver.path } });
    return await new Promise((resolve, reject) => {
      child.once("error", reject);
      child.once("exit", (code, signal) => resolve(code ?? (signal ? 1 : 0)));
    });
  } finally { driver.close(); }
}
