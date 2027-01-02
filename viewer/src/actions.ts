// Every action an agent can take. HTTP, the command line and MCP all use this table.
import { readFileSync } from "node:fs";
import { setTimeout as sleep } from "node:timers/promises";
import { z } from "zod";
import { Film } from "./film.ts";
import { readGpx, untimed } from "./gpx.ts";
import type { Simulator } from "./simulator.ts";
import {
  BEHIND, changes, intersect, coveredElements, describe, describeQuery, type Element, findAll, type Frame, outline, type Query, visibleFrame, walk,
} from "./tree.ts";

/** With both `image` and `text`, the image is a sheet of pictures taken during the action. `image` is a PNG `video` an MP4 and `audio` a WAV. `settled` is false if the app was still busy when we stopped waiting. */
export interface Result { text?: string; image?: Buffer; video?: Buffer; audio?: Buffer; data?: unknown; settled?: boolean }

export interface Action<S extends z.ZodRawShape = z.ZodRawShape> {
  description: string;
  input: S;
  readOnly?: boolean;
  run(sim: Simulator, input: z.infer<z.ZodObject<S>>): Promise<Result>;
}

const action = <S extends z.ZodRawShape>(a: Action<S>): Action => a as unknown as Action;

const query = {
  identifier: z.string().optional().describe("Exact accessibility identifier. The most reliable choice"),
  label: z.string().optional().describe("Exact accessibility label, or one part of a label like \"Bea Barnes, Boston\""),
  text: z.string().optional().describe("Part of the label or value, ignoring case"),
  role: z.string().optional().describe("Role, such as button or textField. Narrows the other fields"),
  index: z.number().int().min(0).optional().describe("Which match to use, from 0, when several fit"),
};
const point = {
  x: z.number().optional().describe("Screen points from the left. Use with y instead of naming an element"),
  y: z.number().optional().describe("Screen points from the top"),
};
const settleTimeout = z.number().min(0).max(60_000).optional()
  .describe("ms to wait for animations to finish. Without it 5000, or 700 once a screen turned out never to rest");

const film = {
  frames: z.number().int().min(1).max(60).optional().describe("Also take this many pictures, from the moment the finger lifts, and put them on one sheet"),
  interval: z.number().int().min(16).max(5000).default(100).describe("With frames: ms from one picture to the next"),
};

function pickQuery(input: Query): Query | null {
  const { identifier, label, text, role, index } = input;
  if (identifier === undefined && label === undefined && text === undefined && role === undefined) return null;
  return { identifier, label, text, role, index };
}

function isVisible(root: Element, element: Element): boolean {
  return visibleFrame(root, element) !== null;
}

function resolve(root: Element, wanted: Query): { element: Element; frame: Frame } {
  const all = findAll(root, wanted);
  if (!all.length) {
    const scrolls = [...walk(root)].some((e) => e.role === "scrollView");
    throw new Error(`No element matches ${describeQuery(wanted)}.${scrolls ? " If it is further down a list, scroll_to looks for it there." : ""} The screen has:\n${outline(root)}`);
  }
  // A button's title is an element of its own. Naming the title means the button.
  const isPart = (e: Element) => (e.role === "staticText" || e.role === "image") &&
    all.some((other) => other !== e && [...walk(other)].includes(e));
  const behind = coveredElements(root);
  let visible = all.filter((e) => isVisible(root, e) && !isPart(e) && !behind.has(e));
  // A form row's caption can share the identifier of its control. The control is meant.
  const controls = visible.filter((e) => e.role !== "staticText" && e.role !== "image");
  if (controls.length === 1 && wanted.index === undefined) visible = controls;
  if (!visible.length) {
    const covered = all.find((e) => behind.has(e) && isVisible(root, e));
    if (covered) throw new Error(`${describe(covered)} is behind what is open now. Close that first. In front is:\n${outline(root).split(`\n${BEHIND}`)[0]}`);
    throw new Error(`${describe(all[0]!)} is off screen. Use scroll_to first`);
  }
  if (visible.length > 1 && wanted.index === undefined) {
    throw new Error(`${visible.length} elements match ${describeQuery(wanted)}. Add an index or be more exact:\n${
      visible.map((e, i) => `${i}: ${describe(e)}`).join("\n")}`);
  }
  const element = visible[wanted.index ?? 0];
  if (!element) throw new Error(`Only ${visible.length} elements match ${describeQuery(wanted)}`);
  if (element.enabled === false) throw new Error(`${describe(element)} is disabled`);
  return { element, frame: visibleFrame(root, element)! };
}

/** `visible` is the part of the element's frame that can be seen. */
export function tapPoint(element: Element, [x, y, w, h]: Frame): [number, number] {
  const [ax, ay] = element.activationPoint ?? [NaN, NaN];
  if (ax >= x && ay >= y && ax < x + w && ay < y + h) return [ax, ay];
  return [x + w / 2, y + h / 2];
}

async function locate(sim: Simulator, input: Query & { x?: number | undefined; y?: number | undefined }): Promise<[number, number]> {
  const wanted = pickQuery(input);
  if (wanted) {
    if (input.x !== undefined || input.y !== undefined) throw new Error("Give an element or x and y, not both");
    // Coordinates read during an animation would be stale by the time of the tap.
    await sim.rest();
    const { element, frame } = resolve(await sim.tree(), wanted);
    return tapPoint(element, frame);
  }
  if (input.x === undefined || input.y === undefined) {
    throw new Error("Give identifier, label, text or role, or both x and y");
  }
  const { width, height } = sim.state.device;
  if (input.x < 0 || input.y < 0 || input.x >= width || input.y >= height) {
    throw new Error(`(${input.x}, ${input.y}) is outside the ${width} x ${height} screen`);
  }
  return [input.x, input.y];
}

const LEFT = "The app is in the background. Bring it back with foreground";

/** While the app is in the background, only a notification can be tapped, and that opens the app. */
async function openFromBanner(sim: Simulator, [x, y]: [number, number]): Promise<void> {
  const [banner] = findAll(await sim.tree(), { identifier: "NotificationShortLookView" });
  const [left, top, width, height] = banner?.frame ?? [0, 0, 0, 0];
  if (x < left || y < top || x >= left + width || y >= top + height) throw new Error(LEFT);
  await sim.setAway(false);
}

const AGENT_TOUCH = 0;
const STEP = 16;
let clock = 0;

/**
 * Touch times are evenly spaced whatever the real timing, so gestures repeat exactly.
 * Each gesture starts from the clock that the viewer's touches use.
 */
export async function drag(sim: Simulator, points: [number, number][]): Promise<void> {
  clock = Math.max(clock + STEP, performance.now());
  for (const [i, [x, y]] of points.entries()) {
    const phase = i === 0 ? "began" : i === points.length - 1 ? "ended" : "moved";
    const touch = { phase, touchId: AGENT_TOUCH, x, y, time: clock } as const;
    sim.touch(touch);
    sim.emit("agentTouch", touch);
    if (phase !== "ended") {
      clock += STEP;
      await sleep(STEP);
    }
  }
}

type Point = [number, number];
/** A finger that comes down `start` ms after the first, rests for `hold`, moves along `path` for `duration`, rests again for `rest` and lifts. */
interface Finger { path: Point[]; start: number; hold: number; duration: number; rest: number }

/** Where the finger is after `done` (0 to 1) of its way, at an even speed. */
function along(path: Point[], done: number): Point {
  const lengths = path.slice(1).map(([x, y], i) => Math.hypot(x - path[i]![0], y - path[i]![1]));
  let left = done * lengths.reduce((sum, length) => sum + length, 0);
  for (const [i, length] of lengths.entries()) {
    const [from, to] = [path[i]!, path[i + 1]!];
    if (left <= length && length > 0) return [from[0] + (to[0] - from[0]) * left / length, from[1] + (to[1] - from[1]) * left / length];
    left -= length;
  }
  return path.at(-1)!;
}

async function touchWith(sim: Simulator, fingers: Finger[]): Promise<void> {
  clock = Math.max(clock + STEP, performance.now());
  const begin = performance.now(), offset = clock;
  const down = new Map<number, number>(), done = new Set<number>();
  const send = (touchId: number, phase: "began" | "moved" | "ended", [x, y]: Point) => {
    const touch = { phase, touchId, x, y, time: clock } as const;
    sim.touch(touch);
    sim.emit("agentTouch", touch);
  };
  const last = new Map<number, Point>();
  for (let step = 0; done.size < fingers.length; step++) {
    const now = step * STEP;
    clock = offset + now;
    // A busy machine sends touches late, but never faster than they are meant.
    const wait = begin + now - performance.now();
    if (wait > 0) await sleep(wait);
    for (const [i, { path, start, hold, duration, rest }] of fingers.entries()) {
      if (done.has(i) || now < start) continue;
      if (!down.has(i)) {
        down.set(i, now);
        send(AGENT_TOUCH + i, "began", path[0]!);
        last.set(i, path[0]!);
        continue;
      }
      const moving = now - down.get(i)! - hold;
      const at = path.length > 1 ? along(path, duration ? Math.min(1, Math.max(0, moving / duration)) : Number(moving > 0)) : path[0]!;
      if (moving >= (path.length > 1 ? duration : 0) + rest) {
        // It lifts where it is, or a quick move would end short of its target.
        if (last.get(i)!.join() !== at.join()) send(AGENT_TOUCH + i, "moved", at);
        send(AGENT_TOUCH + i, "ended", at);
        done.add(i);
      } else if (last.get(i)!.join() !== at.join()) send(AGENT_TOUCH + i, "moved", at);
      last.set(i, at);
    }
  }
}

/** Places are "x,y" in points, or the identifier or label of an element. */
async function places(sim: Simulator, wanted: (string | Point)[]): Promise<Point[]> {
  const { width, height } = sim.state.device;
  let root: Element | undefined;
  const found: Point[] = [];
  for (const place of wanted) {
    const numbers = typeof place === "string" ? /^\s*(-?[\d.]+)\s*,\s*(-?[\d.]+)\s*$/.exec(place)?.slice(1).map(Number) : place;
    if (numbers) {
      const [x, y] = numbers as Point;
      if (!(x >= 0 && y >= 0 && x < width && y < height)) throw new Error(`(${x}, ${y}) is outside the ${width} x ${height} screen`);
      found.push([x, y]);
      continue;
    }
    if (!root) {
      await sim.rest();
      root = await sim.tree();
    }
    const name = place as string;
    const { element, frame } = resolve(root, findAll(root, { identifier: name }).length ? { identifier: name } : { label: name });
    found.push(tapPoint(element, frame));
  }
  return found;
}

/** Two fingers around a point, which end `scale` times as far apart as they began, and turned by `degrees`. */
export async function pinch(sim: Simulator, [x, y]: [number, number], scale: number, degrees: number, duration: number): Promise<void> {
  const { width, height } = sim.state.device;
  // As far apart as fits on the screen, and not further than two fingers of a hand reach.
  const widest = Math.max(40, Math.min(240, 2 * Math.min(x, width - x, y, height - y) - 20));
  const from = widest / Math.max(1, scale);
  const steps = Math.max(4, Math.round(duration / STEP));
  clock = Math.max(clock + STEP, performance.now());
  for (let i = 0; i <= steps + 1; i++) {
    const done = Math.min(1, i / steps); // the fingers lift where they last moved to
    const angle = (-45 + degrees * done) * Math.PI / 180;
    const half = from * (1 + (scale - 1) * done) / 2;
    for (const [touchId, side] of [[AGENT_TOUCH, 1], [AGENT_TOUCH + 1, -1]] as const) {
      const phase = i === 0 ? "began" : i > steps ? "ended" : "moved";
      const touch = { phase, touchId, x: x + side * half * Math.cos(angle), y: y + side * half * Math.sin(angle), time: clock } as const;
      sim.touch(touch);
      sim.emit("agentTouch", touch);
    }
    if (i > steps) break;
    clock += STEP;
    await sleep(STEP);
  }
}

export async function press(sim: Simulator, [x, y]: [number, number], duration: number): Promise<void> {
  const steps = Math.max(2, Math.round(duration / STEP) + 1);
  await drag(sim, Array.from({ length: steps }, () => [x, y]));
}

const TEXT_SIZES: Record<string, string> = {
  XS: "XS", S: "S", M: "M", L: "L", XL: "XL", XXL: "XXL", XXXL: "XXXL",
  A1: "AccessibilityM", A2: "AccessibilityL", A3: "AccessibilityXL", A4: "AccessibilityXXL", A5: "AccessibilityXXXL",
};

type Direction = "up" | "down" | "left" | "right";

/** Moves the finger in `direction` across `fraction` of the area. */
async function swipe(sim: Simulator, area: Frame, direction: Direction, fraction: number, duration: number, hold: boolean): Promise<void> {
  const { width, height, safeTop, safeBottom } = sim.state.device;
  // A finger that starts at the screen's very edge belongs to the system, not to the app.
  const inside = intersect(area, [1, Math.min(safeTop, 20), width - 2, height - Math.min(safeTop, 20) - Math.max(safeBottom, 2)]) ?? area;
  const [x, y, w, h] = inside;
  const horizontal = direction === "left" || direction === "right";
  const distance = (horizontal ? w : h) * fraction * (direction === "up" || direction === "left" ? -1 : 1);
  const steps = Math.max(3, Math.round(duration / STEP));
  const points = Array.from({ length: steps + 1 }, (_, i): [number, number] => {
    const offset = distance * (i / steps - 0.5);
    return horizontal ? [x + w / 2 + offset, y + h / 2] : [x + w / 2, y + h / 2 + offset];
  });
  // Resting before lifting the finger leaves no speed for momentum scrolling.
  if (hold) for (let i = 0; i < 8; i++) points.push(points.at(-1)!);
  await drag(sim, points);
}

async function afterwards(sim: Simulator, timeout: number | undefined): Promise<Result> {
  const settled = await sim.settle(timeout);
  const tree = await sim.tree();
  return { text: outline(tree), data: tree, settled };
}

/** They may load something first. */
const SHORTCUT_TIMEOUT = 60_000;

type ShortcutList = {
  shortcuts: { intent: string; title: string | null; phrases: string[] }[];
  intents: { name: string; title: string | null; description: string | null; parameters: { name: string; type: string; required: boolean; choices: string[] }[] }[];
};

function describeShortcuts({ shortcuts, intents }: ShortcutList): string {
  if (!shortcuts.length && !intents.length) return "The app has no shortcuts";
  return intents.map(({ name, title, description, parameters }) => [
    [name, title && `"${title}"`, description].filter(Boolean).join("  "),
    ...shortcuts.filter(({ intent }) => intent === name).flatMap(({ phrases }) => phrases.map((phrase) => `  say: ${phrase}`)),
    ...parameters.map((p) => `  ${p.name}: ${p.type}${p.required ? ", needed" : ""}${p.choices.length ? `, one of ${p.choices.join(", ")}` : ""}`),
  ].join("\n")).join("\n");
}

type NowPlaying = { title?: string; artist?: string; album?: string; duration?: number; elapsed?: number; live?: boolean; playing: boolean; artwork: boolean; commands: string[]; error?: string };

function describeNowPlaying({ title, artist, album, duration, elapsed, live, playing, artwork, commands }: NowPlaying): string {
  const clock = (s: number) => `${Math.floor(s / 60)}:${String(Math.floor(s % 60)).padStart(2, "0")}`;
  const what = [title, artist, album].filter(Boolean).join(", ");
  const time = live ? "live" : elapsed !== undefined ? clock(elapsed) + (duration ? ` of ${clock(duration)}` : "") : duration ? clock(duration) : "";
  return [
    what ? [`${playing ? "Playing" : "Paused"}: ${what}`, time, artwork ? "with a picture" : ""].filter(Boolean).join(", ") : "The app has told the lock screen nothing about its sound",
    commands.length ? `Buttons: ${commands.join(", ")}` : "It listens to no buttons",
  ].join("\n");
}

type Notice = { id: string; title: string; subtitle: string; body: string; actions?: string[]; when?: string; repeats?: boolean };
type Notices = { waiting: Notice[]; shown: Notice[]; error?: string };

function describeNotices({ waiting, shown }: Notices): string {
  const line = ({ id, title, subtitle, body, actions, when, repeats }: Notice) => [
    `  ${id}  ${[title, subtitle, body].filter(Boolean).map((text) => JSON.stringify(text)).join(" ")}`,
    actions && `actions: ${actions.join(", ")}`,
  ].filter(Boolean).join("  ") + (repeats === undefined ? "" : `  ${when ? `at ${when}` : "at a place"}${repeats ? ", repeats" : ""}`);
  return [
    waiting.length ? "Waiting:" : "No notification waits", ...waiting.map(line),
    shown.length ? "Shown:" : "None is in the list of those shown", ...shown.map(line),
  ].join("\n");
}

const KEYS = ["return", "delete", "tab", "escape", "space", "up", "down", "left", "right", "keyboard"];
const direction = z.enum(["up", "down", "left", "right"]);
const place = z.string().min(1);
const PLACE = 'x,y in points, or an element\'s identifier or label';
const ms = (fallback: number) => z.number().min(0).max(60_000).default(fallback);

export const actions: Record<string, Action> = {
  status: action({
    description: "The running app, the device (sizes in points) and whether the app has crashed",
    input: {},
    readOnly: true,
    run: async (sim) => ({ data: sim.state }),
  }),

  tree: action({
    description: "The accessibility tree of the current screen: role, label, #identifier, value and [x, y, width, height] in points",
    input: { settle_timeout: settleTimeout },
    readOnly: true,
    run: (sim, input) => afterwards(sim, input.settle_timeout),
  }),

  screenshot: action({
    description: "A PNG of the screen. One pixel is one point, so positions in it can be used for tap",
    input: {
      full_resolution: z.boolean().default(false).describe("Use the device's own pixels instead of one per point"),
      settle_timeout: settleTimeout,
    },
    readOnly: true,
    run: async (sim, input) => {
      const settled = await sim.settle(input.settle_timeout);
      return { image: await sim.framebuffer.png(input.full_resolution ? 1 : sim.state.device.scale), settled };
    },
  }),

  tap: action({
    description: "Tap an element or a point, then return the new screen",
    input: { ...query, ...point, ...film, settle_timeout: settleTimeout },
    run: async (sim, input) => {
      const point = await locate(sim, input);
      if (sim.state.away) await openFromBanner(sim, point);
      await press(sim, point, 50);
      return afterwards(sim, input.settle_timeout);
    },
  }),

  long_press: action({
    description: "Press and hold an element or a point",
    input: { ...query, ...point, duration: z.number().min(100).max(10_000).default(700).describe("ms"), ...film, settle_timeout: settleTimeout },
    run: async (sim, input) => {
      await press(sim, await locate(sim, input), input.duration);
      return afterwards(sim, input.settle_timeout);
    },
  }),

  swipe: action({
    description: "Swipe across an element, or the whole screen. The direction is the finger's: up shows content further down",
    input: {
      direction, ...query, ...point,
      distance: z.number().gt(0).max(1).default(0.6).describe("Share of the element's size to cross. From x and y: of the screen's. On a list row 0.6 is a full swipe, which runs its first action, such as Delete. 0.3 only shows the buttons"),
      duration: z.number().min(50).max(5000).default(250).describe("ms"),
      ...film, settle_timeout: settleTimeout,
    },
    run: async (sim, input) => {
      const wanted = pickQuery(input);
      if (wanted) await sim.rest();
      const { width, height } = sim.state.device;
      if (input.x !== undefined || input.y !== undefined) {
        if (wanted || input.x === undefined || input.y === undefined) throw new InputError("Name an element, or give both x and y where the swipe starts");
        const [x, y] = (await places(sim, [[input.x, input.y]]))[0]!, back = input.direction === "up" || input.direction === "left" ? -1 : 1;
        const sideways = input.direction === "left" || input.direction === "right";
        const end = (from: number, size: number) => Math.min(Math.max(from + back * size * input.distance, 1), size - 1);
        const to: Point = sideways ? [end(x, width), y] : [x, end(y, height)], steps = Math.max(3, Math.round(input.duration / STEP));
        await drag(sim, Array.from({ length: steps + 1 }, (_, i): Point => [x + (to[0] - x) * i / steps, y + (to[1] - y) * i / steps]));
        return afterwards(sim, input.settle_timeout);
      }
      const area: Frame = wanted ? resolve(await sim.tree(), wanted).frame : [0, 0, width, height];
      await swipe(sim, area, input.direction, input.distance, input.duration, false);
      return afterwards(sim, input.settle_timeout);
    },
  }),

  drag: action({
    description: "Drag from one place to another: sliders, reordering, and with hold also drag and drop",
    input: {
      from: place.describe(PLACE), to: place.describe(PLACE),
      hold: ms(0).describe("ms to rest before moving. Drag and drop and moving list rows need about 600"),
      duration: ms(500).describe("ms that the move takes"),
      settle_timeout: settleTimeout, ...film,
    },
    run: async (sim, { from, to, hold, duration, settle_timeout }) => {
      // Resting at the end leaves no momentum, and lets what is below notice the finger.
      await touchWith(sim, [{ path: await places(sim, [from, to]), start: 0, hold, duration, rest: hold ? 300 : 100 }]);
      return afterwards(sim, settle_timeout);
    },
  }),

  draw: action({
    description: "Draw freely with one finger, as for a signature or a sketch",
    input: {
      points: z.string().min(1).describe('Where the finger goes, such as "100,200 140,260 180,200". A semicolon lifts it and starts the next stroke'),
      duration: ms(400).describe("ms for each stroke"),
      settle_timeout: settleTimeout, ...film,
    },
    run: async (sim, { points, duration, settle_timeout }) => {
      const strokes = points.split(";").map((stroke) => stroke.trim().split(/\s+/).filter(Boolean)).filter((stroke) => stroke.length);
      const wrong = strokes.flat().find((point) => !/^[\d.]+,[\d.]+$/.test(point));
      if (wrong || !strokes.length) throw new InputError(`Write points as "x,y x,y", without spaces around the comma${wrong ? `. ${JSON.stringify(wrong)} is none` : ""}`);
      const paths = await Promise.all(strokes.map((stroke) => places(sim, stroke)));
      await touchWith(sim, paths.map((path, i) => ({ path, start: i * (duration + 120), hold: 0, duration, rest: 0 })));
      return afterwards(sim, settle_timeout);
    },
  }),

  touches: action({
    description: "Use several fingers at once: chords, a pad that is held while another is tapped, or two sliders",
    input: {
      fingers: z.array(z.strictObject({
        at: z.union([place, z.tuple([z.number(), z.number()])]).describe(PLACE),
        to: z.union([place, z.tuple([z.number(), z.number()])]).optional().describe("Where it moves to, if it does"),
        start: ms(0).describe("ms after the first finger"),
        hold: ms(100).describe("ms that it stays down, before it moves if it does"),
        duration: ms(500).describe("ms that the move takes"),
      })).min(1).max(10).describe('Such as [{"at":"C4","hold":800},{"at":"E4","start":100,"hold":700},{"at":"200,700","to":"300,700"}]'),
      settle_timeout: settleTimeout, ...film,
    },
    run: async (sim, { fingers, settle_timeout }) => {
      const hands: Finger[] = [];
      for (const { at, to, ...times } of fingers) hands.push({ path: await places(sim, to === undefined ? [at] : [at, to]), rest: 0, ...times });
      const first = Math.min(...hands.map(({ start }) => start));
      await touchWith(sim, hands.map((finger) => ({ ...finger, start: finger.start - first })));
      return afterwards(sim, settle_timeout);
    },
  }),

  pinch: action({
    description: "Pinch with two fingers to zoom, turn, or both, around an element or a point",
    input: {
      ...query, ...point,
      scale: z.number().min(0.1).max(10).default(1).describe("Above 1 the fingers move apart (zoom in), below 1 together"),
      rotation: z.number().min(-360).max(360).default(0).describe("Degrees, clockwise"),
      duration: z.number().min(100).max(5000).default(500).describe("ms"),
      ...film, settle_timeout: settleTimeout,
    },
    run: async (sim, input) => {
      if (input.scale === 1 && !input.rotation) throw new Error("Give scale, rotation or both");
      await pinch(sim, await locate(sim, input), input.scale, input.rotation, input.duration);
      return afterwards(sim, input.settle_timeout);
    },
  }),

  scroll_to: action({
    description: "Scroll until an element is on screen. Also finds list rows that do not exist until they are scrolled to",
    input: {
      ...query,
      direction: direction.default("down").describe("Where the element is, compared with what is on screen now"),
      container: z.string().optional().describe("Identifier of the scroll view. By default the largest one"),
      max_swipes: z.number().int().min(1).max(100).default(30),
      settle_timeout: settleTimeout,
    },
    run: async (sim, input) => {
      const wanted = pickQuery(input);
      if (!wanted) throw new Error("Give identifier, label, text or role");
      const finger = ({ up: "down", down: "up", left: "right", right: "left" } as const)[input.direction];
      await sim.settle(input.settle_timeout);
      let tree = await sim.tree();
      for (let i = 0; ; i++) {
        const match = findAll(tree, wanted)[wanted.index ?? 0];
        const seen = match && visibleFrame(tree, match);
        if (seen && seen[2] * seen[3] >= match.frame[2] * match.frame[3] * 0.6) {
          return { text: outline(tree), data: tree, settled: true };
        }
        if (i === input.max_swipes) throw new Error(`${describeQuery(wanted)} was not found after ${i} swipes`);
        const views = findAll(tree, input.container ? { identifier: input.container } : { role: "scrollView" });
        const area = views.map((v) => visibleFrame(tree, v)).filter((f) => f !== null)
          .sort((a, b) => b[2] * b[3] - a[2] * a[3])[0];
        if (!area) throw new Error("There is no scroll view on screen");
        const before = JSON.stringify(tree);
        await swipe(sim, area, finger, 0.6, 300, true);
        await sim.settle(input.settle_timeout);
        tree = await sim.tree();
        if (JSON.stringify(tree) === before) {
          throw new Error(`Reached the end without finding ${describeQuery(wanted)}. The screen has:\n${outline(tree)}`);
        }
      }
    },
  }),

  type_text: action({
    description: "Type into the focused text field. Name an element to tap it first",
    input: { value: z.string().describe("The text to type"), ...query, replace: z.boolean().default(false).describe("Replace the text that is there, instead of adding to it"), submit: z.boolean().default(false).describe("Press return afterwards"), settle_timeout: settleTimeout },
    run: async (sim, input) => {
      if (pickQuery(input)) {
        await press(sim, await locate(sim, input), 50);
        await sim.settle(input.settle_timeout);
      }
      if (input.replace) {
        await sim.request("key", { key: "command+a" });
        await sim.request("key", { key: "delete" });
      }
      if (input.value) await sim.request("text", { text: input.value });
      if (input.submit) await sim.request("key", { key: "return" });
      return afterwards(sim, input.settle_timeout);
    },
  }),

  press_key: action({
    description: "Press a key of a hardware keyboard, also with modifiers for the app's shortcuts. keyboard shows or hides the one on the screen",
    input: {
      key: z.string().refine((key) => KEYS.includes(key) || [...key].length === 1, `Use one character, or ${KEYS.join(", ")}`)
        .describe(`One character, or ${KEYS.join(", ")}`),
      modifiers: z.string().optional().describe("command, shift, option or control. Several with a plus: command+shift"),
      count: z.number().int().min(1).max(500).default(1),
      settle_timeout: settleTimeout,
    },
    run: async (sim, input) => {
      const held = input.modifiers?.toLowerCase().split(/[+, ]+/).filter(Boolean) ?? [];
      const wrong = held.find((name) => !["command", "shift", "option", "control"].includes(name));
      if (wrong) throw new InputError(`There is no modifier ${wrong}. Use command, shift, option or control`);
      const key = [...held, input.key].join("+");
      for (let i = 0; i < input.count; i++) await sim.request("key", { key });
      return afterwards(sim, input.settle_timeout);
    },
  }),

  wait_for: action({
    description: "Wait until an element is on screen, or with gone, until it is not",
    input: { ...query, gone: z.boolean().default(false), timeout: z.number().min(0).max(120_000).default(10_000).describe("ms") },
    readOnly: true,
    run: async (sim, input) => {
      const wanted = pickQuery(input);
      if (!wanted) throw new Error("Give identifier, label, text or role");
      const deadline = Date.now() + input.timeout;
      for (;;) {
        const tree = await sim.tree();
        const found = findAll(tree, wanted).filter((e) => isVisible(tree, e)).length > (wanted.index ?? 0);
        if (found !== input.gone) return { text: outline(tree), data: tree };
        if (Date.now() >= deadline) {
          throw new Error(`${describeQuery(wanted)} was still ${input.gone ? "there" : "missing"} after ${input.timeout} ms. The screen has:\n${outline(tree)}`);
        }
        await sleep(100);
      }
    },
  }),

  sounds: action({
    description: "When the app could be heard lately, how loud, and which files it played. With save, also the sound itself as a WAV file, from the last 2 minutes at most",
    input: { seconds: z.number().min(1).max(3600).default(60).describe("How far to look back"), save: z.boolean().default(false).describe("Save the sound too") },
    readOnly: true,
    run: async (sim, input) => {
      const now = performance.now();
      const seconds = (ms: number) => Math.round(ms / 10) / 100;
      const data = sim.heard.filter((h) => h.end > now - input.seconds * 1000).map(({ start, end, peak, names }) => ({
        startedAgo: seconds(now - start), length: seconds(end - start), decibels: Math.round(20 * Math.log10(peak)), names,
      }));
      const audio = input.save ? sim.recentSound(input.seconds) : undefined;
      return { data, audio, text: data.map((h) => `${h.startedAgo} s ago, for ${h.length} s, up to ${h.decibels} dB${h.names.length ? `: ${h.names.join(", ")}` : ""}`).join("\n")
        || "Nothing was heard" };
    },
  }),

  data: action({
    description: "The folder on this computer with the app's files: Documents, Library and tmp. Copy files in and out of it",
    input: {},
    readOnly: true,
    run: async (sim) => {
      const folder = sim.dataFolder();
      return { data: { folder }, text: folder };
    },
  }),

  performance: action({
    description: "How smoothly the app runs right now: new pictures a second, the longest pause between two, and the processor time",
    input: { seconds: z.number().min(0.5).max(30).default(3).describe("How long to look. Animations and games can go on meanwhile") },
    readOnly: true,
    run: async (sim, { seconds }) => {
      const times: number[] = [];
      const note = () => { times.push(performance.now()); };
      const before = sim.processorTime(), start = performance.now();
      sim.on("frame", note);
      await sleep(seconds * 1000);
      sim.off("frame", note);
      const length = (performance.now() - start) / 1000, after = sim.processorTime();
      const pauses = times.slice(1).map((time, i) => time - times[i]!);
      const data = {
        picturesPerSecond: Math.round(times.length / length * 10) / 10,
        longestPause: Math.round(Math.max(0, ...pauses)),
        cores: Math.round((after - before) / length * 100) / 100,
      };
      const drawn = times.length > 1 ? `${data.picturesPerSecond} new pictures a second, longest pause ${data.longestPause} ms` : "The screen didn't change";
      return { data, text: `${drawn}. The app used ${data.cores} processor cores` };
    },
  }),

  steps: action({
    description: "Do several actions in one call, without the time between commands. For games, and for touches in quick succession",
    input: {
      steps: z.array(z.union([z.strictObject({ wait: z.number().min(0).max(60_000) }), z.looseObject({ action: z.string() })])).min(1).max(200)
        .describe('Such as [{"action":"tap","label":"Jump"},{"wait":300},{"action":"tap","x":200,"y":700}]. After a step nothing is waited for, unless it has a settle_timeout'),
      settle_timeout: settleTimeout, ...film,
    },
    run: async (sim, { steps, settle_timeout }) => {
      const notes: string[] = [];
      for (const [i, step] of steps.entries()) {
        if (!("action" in step)) { await sleep(step.wait as number); continue; }
        const { action: name, ...given } = step as { action: string };
        const chosen = Object.hasOwn(actions, name) ? actions[name] : undefined;
        try {
          if (!chosen || name === "steps") throw new InputError(`There is no action called ${name} for steps`);
          if (name === "screenshot" || name === "stop_recording") throw new InputError(`${name} returns a file, so call it by itself`);
          const { text } = await run(sim, name, parse(name, { ...("settle_timeout" in chosen.input && { settle_timeout: 0 }), ...(TREES.has(name) && { tree: "none" }), ...given }));
          if (text && text !== "Done") notes.push(`${i + 1}. ${name}: ${text}`);
        } catch (error) {
          throw new Error(`Step ${i + 1} of ${steps.length} failed, and the later ones weren't done. ${(error as Error).message}`);
        }
      }
      const screen = await afterwards(sim, settle_timeout);
      return { ...screen, text: [...notes, screen.text].join("\n") };
    },
  }),

  start_recording: action({
    description: "Start recording a video of the screen, with the app's sound. Touches show as dots, and still periods without sound are cut to one second",
    input: { touches: z.boolean().default(true).describe("Show touches") },
    run: async (sim, input) => {
      await sim.rest();
      await sim.startRecording({ touches: input.touches });
      return { text: "Recording. Use the app, then stop_recording" };
    },
  }),

  stop_recording: action({
    description: "Stop recording and save the video as an MP4 file. Only the first 10 minutes are kept",
    input: { settle_timeout: settleTimeout },
    run: async (sim, input) => {
      const settled = sim.state.status !== "running" || await sim.settle(input.settle_timeout);
      const { video, seconds } = await sim.stopRecording();
      return { video, text: `${seconds.toFixed(1)} seconds`, settled };
    },
  }),

  set_appearance: action({
    description: "Switch between light and dark mode",
    input: { style: z.enum(["light", "dark"]), settle_timeout: settleTimeout },
    run: async (sim, input) => {
      await sim.setDark(input.style === "dark");
      return afterwards(sim, input.settle_timeout);
    },
  }),

  set_accessibility: action({
    description: "Change Settings > Accessibility and the text size while the app runs. The app is told, as on a phone, but the look of iOS's own controls only follows the text size",
    input: {
      text_size: z.enum(Object.keys(TEXT_SIZES) as [string, ...string[]]).optional().describe("L is usual. A1 to A5 are the accessibility sizes"),
      reduce_motion: z.boolean().optional(),
      reduce_transparency: z.boolean().optional(),
      increase_contrast: z.boolean().optional(),
      differentiate_without_color: z.boolean().optional(),
      button_shapes: z.boolean().optional(),
      bold_text: z.boolean().optional().describe("For apps that choose heavier fonts themselves. The system font stays as it is"),
      voice_over: z.boolean().optional().describe("Only says that VoiceOver runs. Nothing is read aloud"),
      settle_timeout: settleTimeout,
    },
    run: async (sim, { text_size, settle_timeout, ...rest }) => {
      const change = Object.fromEntries(Object.entries(rest).filter((entry): entry is [string, boolean] => typeof entry[1] === "boolean"));
      if (!text_size && !Object.keys(change).length) throw new InputError("Say what to change, such as text_size=A3 or reduce_motion=true");
      await sim.setAccessibility(text_size && `UICTContentSizeCategory${TEXT_SIZES[text_size]}`, change);
      return afterwards(sim, settle_timeout);
    },
  }),

  rotate: action({
    description: "Turn the device on its side or upright. Fails if the app does not turn that way",
    input: { orientation: z.enum(["landscape", "portrait"]), settle_timeout: settleTimeout },
    run: async (sim, input) => {
      await sim.turn(input.orientation === "landscape");
      return afterwards(sim, input.settle_timeout);
    },
  }),

  fold: action({
    description: "Open or close a folding iPhone (iphone-duo). Closed it shows the display outside, and from 10 degrees on the one inside",
    input: { angle: z.number().min(0).max(180).describe("Degrees. 0 is closed, 120 half open like a book, 180 flat"), settle_timeout: settleTimeout },
    run: async (sim, input) => {
      await sim.fold(input.angle);
      return afterwards(sim, input.settle_timeout);
    },
  }),

  background: action({
    description: "Leave the app, as with the home gesture. It keeps running, and the screen keeps its last picture until foreground, or until a tap on a notification opens the app",
    input: { settle_timeout: settleTimeout },
    run: async (sim, input) => {
      await sim.setAway(true);
      return { text: "The app is in the background", settled: await sim.settle(input.settle_timeout) };
    },
  }),

  foreground: action({
    description: "Come back to the app after background",
    input: { settle_timeout: settleTimeout },
    run: async (sim, input) => {
      await sim.setAway(false);
      return afterwards(sim, input.settle_timeout);
    },
  }),

  resize_window: action({
    description: "Give the app a narrower window on an iPad, as in Split View. Up to 639 points wide it is compact, as on an iPhone. " +
      "Without a width it gets the whole screen again",
    input: { width: z.number().min(320).optional().describe("Points. Pictures then show only the window"), settle_timeout: settleTimeout },
    run: async (sim, input) => {
      await sim.resizeWindow(input.width);
      return afterwards(sim, input.settle_timeout);
    },
  }),

  set_location: action({
    description: "Set the device's simulated location, or turn its compass, or both. Ends a route",
    input: {
      latitude: z.number().min(-90).max(90).optional(),
      longitude: z.number().min(-180).max(180).optional(),
      altitude: z.number().optional().describe("Meters above the sea"),
      speed: z.number().min(0).optional().describe("Meters a second that the device says it moves with. It stays where it is; use follow_route to move"),
      course: z.number().min(0).max(360).optional().describe("Direction of the movement in degrees, clockwise from north"),
      heading: z.number().min(0).max(360).optional().describe("Where the top of the device points, in degrees. Without it the compass follows the course"),
      settle_timeout: settleTimeout,
    },
    run: async (sim, { settle_timeout, ...place }) => {
      if ((place.latitude === undefined) !== (place.longitude === undefined)) throw new Error("Give latitude and longitude together");
      if (place.latitude === undefined && (place.heading === undefined || place.altitude !== undefined || place.speed !== undefined || place.course !== undefined)) {
        throw new Error("Give latitude and longitude. Only heading works without them");
      }
      await sim.request("location", place);
      return afterwards(sim, settle_timeout);
    },
  }),

  follow_route: action({
    description: "Move the device along a line, once a second, with speed, course and heading. Answers at once while the device goes on. set_location ends it",
    input: {
      points: z.string().optional().describe('Latitude and longitude of each point, and its altitude in meters if wanted: "40.7,-74.0 40.71,-74.01" or "40.7,-74.0,12 40.71,-74.01,30"'),
      gpx: z.string().optional().describe("A GPX file instead of points: its track, route or waypoints, with their altitudes"),
      speed: z.number().positive().optional().describe("Meters a second. 1.4 is a walk and the default, 4 a bicycle, 14 a car in town. A GPX file with times keeps its own pace without it"),
      settle_timeout: settleTimeout,
    },
    run: async (sim, input) => {
      if ((input.points === undefined) === (input.gpx === undefined)) throw new Error("Give either points or gpx");
      if (input.points !== undefined && !/^\s*-?[\d.]+(?:\s*,\s*-?[\d.]+){1,2}([\s;]+-?[\d.]+(?:\s*,\s*-?[\d.]+){1,2})+\s*$/.test(input.points)) {
        throw new Error('points needs two or more places, such as "40.7,-74.0 40.71,-74.01"');
      }
      const route = input.gpx !== undefined ? readGpx(readFileSync(input.gpx, "utf8")) : { points: input.points!.replace(/\s*,\s*/g, ",").trim().split(/[\s;]+/).map((p) => p.split(",").length > 2 ? p : `${p},nan`).join(" "), timed: false };
      const ownPace = route.timed && input.speed === undefined;
      await sim.request("route", ownPace ? { points: route.points } : { points: untimed(route), speed: input.speed ?? 1.4 });
      return afterwards(sim, input.settle_timeout);
    },
  }),

  shake: action({
    description: "Shake the phone once",
    input: { settle_timeout: settleTimeout },
    run: async (sim, input) => {
      await sim.request("key", { key: "shake" });
      return afterwards(sim, input.settle_timeout);
    },
  }),

  background_task: action({
    description: "Start a task that the app scheduled for the background, as iOS would at a time of its own. The app's log says whether it has a handler for it",
    input: { identifier: z.string().min(1).describe("The task's identifier, from BGTaskSchedulerPermittedIdentifiers in Info.plist"), settle_timeout: settleTimeout },
    run: async (sim, input) => {
      await sim.request("key", { key: `background-task:${input.identifier}` });
      return afterwards(sim, input.settle_timeout);
    },
  }),

  tilt: action({
    description: 'Tilt the phone, for apps that use its motion sensors. The app has to be started with them: restart settings="SIM_MOTION=0,-1,0"',
    input: {
      left: z.number().min(-180).max(180).default(0).describe("Degrees that the left edge goes down, from upright. Negative tilts it to the right"),
      back: z.number().min(-180).max(180).default(0).describe("Degrees that the top leans back, from upright. 90 lies on a table, with the screen up"),
      settle_timeout: settleTimeout,
    },
    run: async (sim, { left, back, settle_timeout }) => {
      const [a, b] = [left, back].map((degrees) => degrees * Math.PI / 180) as Point, round = (n: number) => Math.round(n * 1e4) / 1e4;
      sim.tilt(round(-Math.sin(a) * Math.cos(b)), round(-Math.cos(a) * Math.cos(b)), round(-Math.sin(b)));
      await sleep(300); // the time that a hand takes, see CoreMotion's Held.swift
      return afterwards(sim, settle_timeout);
    },
  }),

  send_push: action({
    description: "Deliver a simulated push notification",
    input: {
      payload: z.record(z.string(), z.unknown()).describe('APNs payload, such as {"aps":{"alert":{"title":"Hi","body":"There"}}}'),
      settle_timeout: settleTimeout,
    },
    run: async (sim, input) => {
      await sim.request("push", { payload: input.payload });
      return afterwards(sim, input.settle_timeout);
    },
  }),

  notifications: action({
    description: "The app's own notifications: which wait, for when, and which were shown. deliver shows a waiting one now, open taps one that was shown",
    input: {
      deliver: z.string().min(1).optional().describe("The identifier of one that waits"),
      open: z.string().min(1).optional().describe("The identifier of one that was shown"),
      button: z.string().min(1).optional().describe("With open: which of its actions to choose, instead of tapping the notification"),
      text: z.string().optional().describe("With button: what to type, for an action that asks for text"),
      settle_timeout: settleTimeout,
    },
    run: async (sim, { deliver, open, button, text, settle_timeout }) => {
      if (deliver && open) throw new Error("Use deliver or open, not both");
      if ((button || text !== undefined) && !open) throw new Error("button and text need open, with the notification's identifier");
      if (open) await sim.setAway(false); // iOS opens the app for a tap
      const request = Object.fromEntries(Object.entries({ deliver, open, action: button, text }).filter(([, value]) => value !== undefined));
      const data = (await sim.request("notifications", { request })).result as Notices;
      if (data.error) throw new Error(`${data.error.charAt(0).toUpperCase()}${data.error.slice(1)}\n${describeNotices((await sim.request("notifications", { request: {} })).result as Notices)}`);
      return deliver || open ? afterwards(sim, settle_timeout) : { data, text: describeNotices(data) };
    },
  }),

  audio_event: action({
    description: "Interrupt the app's sound as a phone call does, or plug headphones in and out. A call lasts until call_end",
    input: { event: z.enum(["call_start", "call_end", "headphones_in", "headphones_out"]), settle_timeout: settleTimeout },
    run: async (sim, input) => {
      await sim.request("sound", { event: input.event });
      return afterwards(sim, input.settle_timeout);
    },
  }),

  now_playing: action({
    description: "What the app's sound looks like on the lock screen, and its buttons there: play, pause, next, a place in the song",
    input: {
      command: z.enum(["play", "pause", "toggle", "stop", "next", "previous", "skip_forward", "skip_backward", "position", "rate", "repeat", "shuffle", "rating", "like", "dislike", "bookmark"]).optional()
        .describe("A button to press. toggle is the one on headphones"),
      value: z.number().optional().describe("Seconds for position and the skips, a speed for rate, 0 (off), 1 or 2 for repeat and shuffle"),
      settle_timeout: settleTimeout,
    },
    run: async (sim, { command, value, settle_timeout }) => {
      if (command === "position" && value === undefined) throw new Error("position needs value, in seconds");
      const { error, ...first } = (await sim.request("nowPlaying", { request: { ...(command && { command }), ...(value !== undefined && { value }) } })).result as NowPlaying;
      if (error) throw new Error(error);
      if (!command) return { data: first, text: describeNowPlaying(first) };
      await afterwards(sim, settle_timeout);
      const data = (await sim.request("nowPlaying", { request: {} })).result as NowPlaying;
      return { data, text: describeNowPlaying(data) };
    },
  }),

  open_url: action({
    description: "Open a deep link or universal link in the app",
    input: { url: z.string().min(1), settle_timeout: settleTimeout },
    run: async (sim, input) => {
      await sim.setAway(false); // iOS opens the app for a link
      await sim.request("openURL", { url: input.url });
      return afterwards(sim, input.settle_timeout);
    },
  }),

  shortcuts: action({
    description: "The shortcuts and intents that the app offers to Shortcuts and Siri, and what they need",
    input: {},
    readOnly: true,
    run: async (sim) => {
      const data = (await sim.request("shortcuts", {}, SHORTCUT_TIMEOUT)).result as ShortcutList;
      return { data, text: describeShortcuts(data) };
    },
  }),

  shortcut: action({
    description: "Run one of the app's shortcuts or intents, as Shortcuts or Siri would",
    input: {
      name: z.string().min(1).describe("Its name or title, or something to say, such as one of the phrases in shortcuts"),
      values: z.record(z.string(), z.union([z.string(), z.number(), z.boolean()])).default({})
        .describe('What to fill in, by parameter, such as {"title":"Milk"}'),
      settle_timeout: settleTimeout,
    },
    run: async (sim, input) => {
      const values = Object.fromEntries(Object.entries(input.values).map(([key, value]) => [key, String(value)]));
      const { error, dialog, value } = (await sim.request("shortcut", { request: { name: input.name, values } }, SHORTCUT_TIMEOUT)).result as Record<string, string>;
      if (error) throw new Error(`The shortcut did not run: ${error}`);
      const screen = await afterwards(sim, input.settle_timeout);
      return { ...screen, text: [dialog && `It says: ${dialog}`, value && `It returns: ${value}`, screen.text].filter(Boolean).join("\n") };
    },
  }),

  logs: action({
    description: "The app's recent output, including from before a crash",
    input: {
      lines: z.number().int().min(1).max(5000).default(100),
      after: z.number().int().min(0).default(0).describe("Only lines numbered after this"),
      text: z.string().optional().describe("Only lines with this in them, ignoring case"),
      hide: z.string().optional().describe("Leave out lines with this in them, ignoring case"),
    },
    readOnly: true,
    run: async (sim, input) => {
      const has = (line: string, part: string | undefined) => part !== undefined && line.toLowerCase().includes(part.toLowerCase());
      const lines = sim.logs.filter((l) => l.n > input.after && (input.text === undefined || has(l.text, input.text)) && !has(l.text, input.hide)).slice(-input.lines);
      const shown: string[] = [];
      for (let i = 0; i < lines.length; i++) {
        const { n, stream, text } = lines[i]!, first = i;
        while (lines[i + 1]?.text === text && lines[i + 1]?.stream === stream) i++;
        shown.push(`${n} ${stream}: ${text}${i > first ? ` (${i - first + 1} times)` : ""}`);
      }
      return { data: lines, text: shown.join("\n") || "No output" };
    },
  }),

  restart: action({
    description: "Stop the app and start it again, also after a crash. The device is upright again. What is set here stays until it is set again, or the app is run anew",
    input: {
      language: z.string().regex(/^[A-Za-z]{2,3}([-_][A-Za-z0-9]+)*$/).optional().describe("Such as fr, ar or pt-BR"),
      region: z.string().regex(/^[A-Za-z]{2}$/).optional().describe("Whose dates, numbers and money, such as DE. Usually the language's own"),
      text_size: z.enum(Object.keys(TEXT_SIZES) as [string, ...string[]]).optional().describe("L is usual. A1 to A5 are the accessibility sizes"),
      date: z.string().regex(/^([-+]\d{1,5}[mhdw]|\d{4}-\d\d-\d\d([ T]\d\d:\d\d(:\d\d)?)?|now)$/, 'Write it as 2027-01-01, "2027-01-01 09:00", +3d (or w, h, m), or now').optional()
        .describe('The device\'s date when the app starts: "2027-01-01 09:00", or from now, such as +3d or -2h. "now" takes it back. The clock in the status bar stays at 9:41, and files keep the computer\'s date'),
      settings: z.string().optional().describe('Settings of "help settings", such as "SIM_BIOMETRY=none SIM_LOCATION=deny". NAME= takes one back'),
      fresh: z.boolean().default(false).describe("Start as if just installed: deletes everything the app saved, and the answers to its permission questions"),
      settle_timeout: settleTimeout,
    },
    run: async (sim, input) => {
      const environment: Record<string, string> = {};
      for (const word of input.settings?.trim().match(/[^\s"']*(?:"[^"]*"|'[^']*'|[^\s"'])*/g)?.filter(Boolean) ?? []) {
        const [, name, value] = /^(SIM_[A-Z0-9_]+)=(.*)$/s.exec(word) ?? [];
        if (!name) throw new InputError(`Write settings as SIM_NAME=value, with spaces between them. ${JSON.stringify(word)} is none`);
        environment[name] = value!.replaceAll(/^(["'])(.*)\1$/gs, "$2");
      }
      const { language, region, text_size, date } = input;
      if (date) environment.SIM_DATE = date === "now" ? "" : date;
      if (language) environment.SIM_LANGUAGES = language.replaceAll("_", "-");
      if (language || region) {
        const own = new Intl.Locale(language?.replaceAll("_", "-") ?? "en").maximize();
        environment.SIM_LOCALE = `${own.language}_${region?.toUpperCase() ?? own.region}`;
      }
      const size = text_size && ["-UIPreferredContentSizeCategoryName", `UICTContentSizeCategory${TEXT_SIZES[text_size]}`];
      await sim.restart(input.fresh, environment, size || undefined);
      return afterwards(sim, input.settle_timeout);
    },
  }),
};

const treeOption = z.enum(["full", "changes", "none"]).default("full")
  .describe("What to return: the whole new screen, only the lines that changed, or nothing");
/** Those that change something and then return the new screen. */
const TREES = new Set<string>();
for (const [name, a] of Object.entries(actions)) {
  if (a.readOnly || !("settle_timeout" in a.input) || name === "background" || name === "stop_recording" || name === "now_playing") continue;
  TREES.add(name);
  a.input = { ...a.input, tree: treeOption };
}

/** Runs the action and shortens the screen in its answer. */
async function shortened(sim: Simulator, tree: "changes" | "none", run: () => Promise<Result>): Promise<Result> {
  const before = tree === "changes" && sim.state.status === "running" ? outline(await sim.tree()) : "";
  const result = await run();
  const screen = result.data ? outline(result.data as Element) : "";
  const extra = result.text?.endsWith(screen) ? result.text.slice(0, result.text.length - screen.length) : "";
  if (tree === "none") return { ...result, data: undefined, text: extra.trim() || "Done" };
  return { ...result, data: undefined, text: extra + (before ? changes(before, screen) : screen) };
}

const NEEDS_SCREEN = new Set(["long_press", "swipe", "drag", "draw", "touches", "pinch", "scroll_to", "type_text", "press_key", "shake"]);

const queues = new WeakMap<Simulator, Promise<unknown>>();

function parse(name: string, input: unknown): Record<string, unknown> {
  const { input: shape } = actions[name]!;
  const parsed = z.strictObject(shape).safeParse(input ?? {});
  if (parsed.success) return parsed.data;
  const given = Object.keys(input ?? {}), takes = `It takes: ${Object.keys(shape).join(", ") || "nothing"}`;
  const unknown = given.filter((key) => !Object.hasOwn(shape, key));
  if (unknown.length) throw new InputError(`${name} doesn't take ${unknown.join(", ")}. ${takes}`);
  const missing = Object.keys(shape).filter((key) => !given.includes(key) && parsed.error.issues.some((issue) => issue.path[0] === key));
  if (missing.length) throw new InputError(`${name} needs ${missing.join(" and ")}. ${takes}`);
  throw new InputError(z.prettifyError(parsed.error));
}

async function run(sim: Simulator, name: string, input: Record<string, unknown>): Promise<Result> {
  const chosen = actions[name]!;
  if (sim.state.away && NEEDS_SCREEN.has(name)) throw new Error(LEFT);
  const { tree, frames, interval } = input as { tree?: "full" | "changes" | "none"; frames?: number; interval?: number };
  const act = () => TREES.has(name) && tree && tree !== "full" ? shortened(sim, tree, () => chosen.run(sim, input)) : chosen.run(sim, input);
  return frames ? withFilm(sim, frames, interval!, act) : act();
}

/** Checks the input and runs the action. Actions that change the app take turns. */
export async function perform(sim: Simulator, name: string, input: unknown): Promise<Result> {
  if (!Object.hasOwn(actions, name)) throw new InputError(`There is no action called ${name}`);
  const parsed = parse(name, input);
  if (actions[name]!.readOnly) return actions[name]!.run(sim, parsed);
  const turn = (queues.get(sim) ?? Promise.resolve()).then(() => run(sim, name, parsed));
  queues.set(sim, turn.catch(() => {}));
  return turn;
}

async function withFilm(sim: Simulator, frames: number, interval: number, run: () => Promise<Result>): Promise<Result> {
  const pictures = new Film(sim, frames, interval);
  try {
    const result = await run();
    const { image, columns, times } = await pictures.sheet();
    const about = `${times.length} pictures, ${columns} in a row, taken ${times.join(", ")} ms after the finger lifted`;
    return { ...result, image, text: `${about}\n${result.text}` };
  } finally {
    pictures.stop();
  }
}

export class InputError extends Error {}
