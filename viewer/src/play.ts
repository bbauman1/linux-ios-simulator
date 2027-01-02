// Plays the flow.json scripts described in test-apps/README.md with real touches.
import { copyFileSync, mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { basename, join } from "node:path";
import { setTimeout as sleep } from "node:timers/promises";
import { z } from "zod";
import { drag, pinch, press, tapPoint } from "./actions.ts";
import type { Device } from "./devices.ts";
import { Simulator } from "./simulator.ts";
import { type Element, findAll, type Query, visibleFrame } from "./tree.ts";

const step = z.strictObject({
  tap: z.string(),
  tapLabel: z.string(),
  longPress: z.string(),
  tapAt: z.tuple([z.number(), z.number()]),
  /** two quick taps */
  doubleTapAt: z.tuple([z.number(), z.number()]),
  /** instead of `tapAt` with the look of iOS 27; [] for no tap */
  tapAt27: z.array(z.number()).max(2),
  swipe: z.tuple([z.number(), z.number(), z.number(), z.number()]),
  /** The width of an iPad's window after this step. Apple's gets it from the drag, so capture.py doesn't look at it. */
  window: z.number(),
  /** How far a folding iPhone is open after this step, in degrees */
  hinge: z.number().min(0).max(180),
  /** from, to, and how many seconds the finger rests before it moves */
  drag: z.tuple([z.number(), z.number(), z.number(), z.number()]).or(z.tuple([z.number(), z.number(), z.number(), z.number(), z.number()])),
  /** x, y, scale and degrees (clockwise) */
  pinch: z.tuple([z.number(), z.number(), z.number(), z.number()]).or(z.tuple([z.number(), z.number(), z.number()])),
  swipeLeft: z.string(),
  type: z.string(),
  keys: z.string(),
  wait: z.number(),
  relaunch: z.boolean(),
  record: z.string().regex(/^[\w-]+$/),
  stopRecord: z.boolean(),
  copyFile: z.string().refine((name) => name === basename(name)),
  shot: z.string().regex(/^\w[\w.-]*$/),
}).partial();

const flow = z.object({
  scenarios: z.array(z.object({ args: z.array(z.string()).default([]), keyboard: z.boolean().optional(), steps: z.array(step) })),
});

const RTL_ARGS = ["-AppleTextDirection", "YES", "-NSForceRightToLeftWritingDirection", "YES"];

/**
 * "{home}" in the app's command becomes the scenario's own empty folder.
 * With `rtl` the app runs from right to left, and fixed places are mirrored, as test-apps/scripts/capture.py does.
 * With `landscape` the device lies on its side from the start.
 * Returns what went wrong, one line for each failed step. A failed step ends its scenario.
 */
export async function play(file: string, out: string, app: string[], device: Device, dark: boolean, environment: Record<string, string> = {}, rtl = false, landscape = false): Promise<string[]> {
  const parsed = flow.safeParse(JSON.parse(readFileSync(file, "utf8")));
  if (!parsed.success) return [`Cannot read the script: ${z.prettifyError(parsed.error).replaceAll("\n", " ")}`];
  const { scenarios } = parsed.data;
  mkdirSync(out, { recursive: true });
  const failures: string[] = [];
  // Scripts that tap keys need the on-screen keyboard. The others were recorded with a hardware keyboard, which hides it.
  const hasKeys = scenarios.some(({ steps }) => steps.some((s) => s.keys !== undefined));
  for (const [index, { args, steps, keyboard }] of scenarios.entries()) {
    const home = mkdtempSync(join(tmpdir(), "simview-home-"));
    const sim = new Simulator([...app.map((part) => part.replace("{home}", home)), ...(rtl ? RTL_ARGS : []), ...args], device, dark, { SIM_HARDWARE_KEYBOARD: keyboard || hasKeys ? "0" : "1", ...environment, HOME: home, CFFIXED_USER_HOME: home });
    sim.startsSideways = landscape;
    let current = "start";
    let clip = "";
    try {
      await sim.start();
      await sim.waitUntilRunning();
      for (const s of steps) {
        current = JSON.stringify(s);
        await sim.settle();
        await perform(sim, s, join(out, `${s.shot}-${dark ? "dark" : "light"}`), rtl, environment.SIM_IOS === "27");
        if (dark) continue; // the rest is only for light mode
        if (s.record) {
          clip = s.record;
          await sim.startRecording({ touches: false }); // as in clips of Apple's simulator
        }
        if (s.stopRecord) writeFileSync(join(out, `${clip}.mp4`), (await sim.stopRecording()).video);
        if (s.copyFile) copyFileSync(join(home, "data", "Documents", s.copyFile), join(out, s.copyFile));
      }
    } catch (error) {
      failures.push(`Scenario ${index + 1}, ${current}: ${(error as Error).message}`);
    } finally {
      await sim.close();
      rmSync(home, { recursive: true, force: true });
    }
  }
  return failures;
}

async function find(sim: Simulator, query: Query): Promise<{ element: Element; frame: [number, number, number, number] }> {
  const root = await sim.tree();
  const seen = findAll(root, query).flatMap((element) => {
    const frame = visibleFrame(root, element);
    return frame ? [{ element, frame }] : [];
  });
  const best = seen.find(({ element }) => element.role !== "staticText") ?? seen[0];
  if (!best) throw new Error("not on screen");
  return best;
}

function line(from: [number, number], to: [number, number], steps: number): [number, number][] {
  return Array.from({ length: steps + 1 }, (_, i) => [
    from[0] + (to[0] - from[0]) * i / steps,
    from[1] + (to[1] - from[1]) * i / steps,
  ]);
}

/**
 * What an app on Apple's simulator sees of the 0.6 s swipe that recorded the references (test-apps/scroll-probe): the finger
 * rests for 0.14 s, is a quarter of the way at the next touch, and then moves evenly. Lists then scroll as far as Apple's.
 */
function capturedSwipe(from: [number, number], to: [number, number]): [number, number][] {
  const rest = Array.from({ length: 9 }, () => from);
  return [...rest, ...line(from, to, 104).filter((_, i) => i >= 26 && (i - 26) % 3 === 0)];
}

/** Taps one key of the on-screen keyboard, after shift or the key for the other page when it isn't showing. */
async function tapKey(sim: Simulator, character: string): Promise<void> {
  const label = character === " " ? "space" : character === "\n" ? "return" : character;
  const tap = async (query: Query) => {
    const { element, frame } = await find(sim, query);
    await press(sim, tapPoint(element, frame), 50);
    await sim.settle();
  };
  const shows = async (query: Query) => findAll(await sim.tree(), query).length > 0;
  if (character === "\n" && !(await shows({ label }))) return tap({ identifier: "Return" });
  if (!(await shows({ label }))) {
    const letter = character.toLowerCase() !== character.toUpperCase();
    if (letter !== (await shows({ identifier: "shift" }))) await tap({ identifier: "more" });
    if (letter && !(await shows({ label }))) await tap({ identifier: "shift" });
  }
  await tap({ label });
}

async function perform(sim: Simulator, s: z.infer<typeof step>, base: string, rtl: boolean, is27: boolean): Promise<void> {
  const { width, screen } = sim.state.device;
  // Positions are on the screen, and a narrow window is in its middle on Apple's.
  const left = screen ? (screen.width - width) / 2 : 0;
  const at = (x: number, y: number): [number, number] => [rtl ? width - x + left : x - left, y];
  if (s.tap !== undefined || s.tapLabel !== undefined) {
    const { element, frame } = await find(sim, { identifier: s.tap, label: s.tapLabel });
    await press(sim, tapPoint(element, frame), 50);
  }
  if (s.longPress !== undefined) {
    const { element, frame } = await find(sim, { identifier: s.longPress });
    await press(sim, tapPoint(element, frame), 1000);
  }
  const [x, y] = (is27 && s.tapAt27) || s.tapAt || [];
  if (x !== undefined && y !== undefined) await press(sim, at(x, y), 50);
  if (s.doubleTapAt) {
    await press(sim, at(...s.doubleTapAt), 50);
    await sleep(60);
    await press(sim, at(...s.doubleTapAt), 50);
  }
  if (s.swipe) {
    await drag(sim, capturedSwipe(at(s.swipe[0], s.swipe[1]), at(s.swipe[2], s.swipe[3])));
    await sleep(600);  // the capture tool returns about this long after the finger lifts, and lists keep moving meanwhile
  }
  if (s.window) await sim.resizeWindow(s.window < (sim.state.device.screen ?? sim.state.device).width ? s.window : undefined);  // the drag of the window's corner did that on Apple's
  else if (s.drag) {
    const from = at(s.drag[0], s.drag[1]);
    await drag(sim, [...Array.from({ length: Math.round((s.drag[4] ?? 0.2) * 60) }, () => from), ...line(from, at(s.drag[2], s.drag[3]), 62).slice(6),
      // The capture tool rests at the end too, so nothing moves on by itself (test-apps/README.md).
      ...Array.from({ length: 12 }, () => at(s.drag![2], s.drag![3]))]);
  }
  if (s.hinge !== undefined) await sim.fold(s.hinge);
  if (s.pinch) await pinch(sim, at(s.pinch[0], s.pinch[1]), s.pinch[2], s.pinch[3] ?? 0, 500);
  if (s.swipeLeft !== undefined) {
    const { frame: [x, y, w, h] } = await find(sim, { identifier: s.swipeLeft });
    await drag(sim, line([x + w * (rtl ? 0.05 : 0.95), y + h / 2], [x + w * (rtl ? 0.95 : 0.05), y + h / 2], 16));
  }
  if (s.type !== undefined) {
    for (const [i, text] of s.type.split("\n").entries()) {
      if (i) await sim.request("key", { key: "return" });
      if (text) await sim.request("text", { text });
    }
  }
  if (s.keys !== undefined) for (const key of s.keys) await tapKey(sim, key);
  if (s.wait) await sleep(s.wait * 1000);
  if (s.relaunch) await sim.restart();
  if (s.shot !== undefined) {
    writeFileSync(`${base}.json`, JSON.stringify(await sim.tree(), null, 2));
    writeFileSync(`${base}.png`, await sim.framebuffer.png());
  }
}
