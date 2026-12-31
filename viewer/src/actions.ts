// Every action an agent can take. HTTP, the command line and MCP all use this table.
import { readFileSync } from "node:fs";
import { setTimeout as sleep } from "node:timers/promises";
import { z } from "zod";
import { Film } from "./film.ts";
import { readGpx, untimed } from "./gpx.ts";
import type { Simulator } from "./simulator.ts";
import {
  describe, describeQuery, type Element, findAll, type Frame, outline, type Query, visibleFrame, walk,
} from "./tree.ts";

/** With both `image` and `text`, the image is a sheet of pictures taken during the action. `image` is a PNG and `video` an MP4. `settled` is false if the app was still busy when we stopped waiting. */
export interface Result { text?: string; image?: Buffer; video?: Buffer; data?: unknown; settled?: boolean }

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
const settleTimeout = z.number().min(0).max(60_000).default(5000)
  .describe("How long to wait for animations to finish, in ms");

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
  if (!all.length) throw new Error(`No element matches ${describeQuery(wanted)}. The screen has:\n${outline(root)}`);
  // A button's title is an element of its own. Naming the title means the button.
  const isPart = (e: Element) => (e.role === "staticText" || e.role === "image") &&
    all.some((other) => other !== e && [...walk(other)].includes(e));
  let visible = all.filter((e) => isVisible(root, e) && !isPart(e));
  // A form row's caption can share the identifier of its control. The control is meant.
  const controls = visible.filter((e) => e.role !== "staticText" && e.role !== "image");
  if (controls.length === 1 && wanted.index === undefined) visible = controls;
  if (!visible.length) {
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
    await sim.settle();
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

type Direction = "up" | "down" | "left" | "right";

/** Moves the finger in `direction` across `fraction` of the area. */
async function swipe(sim: Simulator, area: Frame, direction: Direction, fraction: number, duration: number, hold: boolean): Promise<void> {
  const [x, y, w, h] = area;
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

async function afterwards(sim: Simulator, timeout: number): Promise<Result> {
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

const direction = z.enum(["up", "down", "left", "right"]);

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
      direction, ...query,
      distance: z.number().gt(0).max(1).default(0.6).describe("Share of the element's size to cross"),
      duration: z.number().min(50).max(5000).default(250).describe("ms"),
      ...film, settle_timeout: settleTimeout,
    },
    run: async (sim, input) => {
      const wanted = pickQuery(input);
      if (wanted) await sim.settle();
      const { width, height } = sim.state.device;
      const area: Frame = wanted ? resolve(await sim.tree(), wanted).frame : [0, 0, width, height];
      await swipe(sim, area, input.direction, input.distance, input.duration, false);
      return afterwards(sim, input.settle_timeout);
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
    input: { value: z.string().describe("The text to type"), ...query, submit: z.boolean().default(false).describe("Press return afterwards"), settle_timeout: settleTimeout },
    run: async (sim, input) => {
      if (pickQuery(input)) {
        await press(sim, await locate(sim, input), 50);
        await sim.settle(input.settle_timeout);
      }
      await sim.request("text", { text: input.value });
      if (input.submit) await sim.request("key", { key: "return" });
      return afterwards(sim, input.settle_timeout);
    },
  }),

  press_key: action({
    description: "Press a keyboard key",
    input: {
      key: z.enum(["return", "delete", "tab", "escape", "up", "down", "left", "right"]),
      count: z.number().int().min(1).max(500).default(1),
      settle_timeout: settleTimeout,
    },
    run: async (sim, input) => {
      for (let i = 0; i < input.count; i++) await sim.request("key", { key: input.key });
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
    description: "When the app could be heard lately, how loud, and which files it played",
    input: { seconds: z.number().min(1).max(3600).default(60).describe("How far to look back") },
    readOnly: true,
    run: async (sim, input) => {
      const now = performance.now();
      const seconds = (ms: number) => Math.round(ms / 10) / 100;
      const data = sim.heard.filter((h) => h.end > now - input.seconds * 1000).map(({ start, end, peak, names }) => ({
        startedAgo: seconds(now - start), length: seconds(end - start), decibels: Math.round(20 * Math.log10(peak)), names,
      }));
      return { data, text: data.map((h) => `${h.startedAgo} s ago, for ${h.length} s, up to ${h.decibels} dB${h.names.length ? `: ${h.names.join(", ")}` : ""}`).join("\n")
        || "Nothing was heard" };
    },
  }),

  start_recording: action({
    description: "Start recording a video of the screen, with the app's sound. Touches show as dots, and still periods without sound are cut to one second",
    input: { touches: z.boolean().default(true).describe("Show touches") },
    run: async (sim, input) => {
      await sim.settle();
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

  rotate: action({
    description: "Turn the device on its side or upright. Fails if the app does not turn that way",
    input: { orientation: z.enum(["landscape", "portrait"]), settle_timeout: settleTimeout },
    run: async (sim, input) => {
      await sim.turn(input.orientation === "landscape");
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
      speed: z.number().min(0).optional().describe("Meters a second that the device says it moves with. It stays where it is; use follow_route to move"),
      course: z.number().min(0).max(360).optional().describe("Direction of the movement in degrees, clockwise from north"),
      heading: z.number().min(0).max(360).optional().describe("Where the top of the device points, in degrees. Without it the compass follows the course"),
      settle_timeout: settleTimeout,
    },
    run: async (sim, { settle_timeout, ...place }) => {
      if ((place.latitude === undefined) !== (place.longitude === undefined)) throw new Error("Give latitude and longitude together");
      if (place.latitude === undefined && (place.heading === undefined || place.speed !== undefined || place.course !== undefined)) {
        throw new Error("Give latitude and longitude. Only heading works without them");
      }
      await sim.request("location", place);
      return afterwards(sim, settle_timeout);
    },
  }),

  follow_route: action({
    description: "Move the device along a line, once a second, with speed, course and heading. Answers at once while the device goes on. set_location ends it",
    input: {
      points: z.string().optional().describe('Latitude and longitude of each point: "40.7,-74.0 40.71,-74.01"'),
      gpx: z.string().optional().describe("A GPX file instead of points: its track, route or waypoints"),
      speed: z.number().positive().optional().describe("Meters a second. 1.4 is a walk and the default, 4 a bicycle, 14 a car in town. A GPX file with times keeps its own pace without it"),
      settle_timeout: settleTimeout,
    },
    run: async (sim, input) => {
      if ((input.points === undefined) === (input.gpx === undefined)) throw new Error("Give either points or gpx");
      if (input.points !== undefined && !/^\s*-?[\d.]+\s*,\s*-?[\d.]+([\s;]+-?[\d.]+\s*,\s*-?[\d.]+)+\s*$/.test(input.points)) {
        throw new Error('points needs two or more places, such as "40.7,-74.0 40.71,-74.01"');
      }
      const route = input.gpx !== undefined ? readGpx(readFileSync(input.gpx, "utf8")) : { points: input.points!.replace(/\s*,\s*/g, ",").trim().replace(/[\s;]+/g, " "), timed: false };
      const ownPace = route.timed && input.speed === undefined;
      await sim.request("route", ownPace ? { points: route.points } : { points: untimed(route), speed: input.speed ?? 1.4 });
      return afterwards(sim, input.settle_timeout);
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
    },
    readOnly: true,
    run: async (sim, input) => {
      const lines = sim.logs.filter((l) => l.n > input.after).slice(-input.lines);
      return { data: lines, text: lines.map((l) => `${l.n} ${l.stream}: ${l.text}`).join("\n") || "No output" };
    },
  }),

  restart: action({
    description: "Stop the app and start it again, also after a crash",
    input: { settle_timeout: settleTimeout },
    run: async (sim, input) => {
      await sim.restart();
      return afterwards(sim, input.settle_timeout);
    },
  }),
};

const NEEDS_SCREEN = new Set(["long_press", "swipe", "pinch", "scroll_to", "type_text", "press_key"]);

const queues = new WeakMap<Simulator, Promise<unknown>>();

/** Checks the input and runs the action. Actions that change the app take turns. */
export async function perform(sim: Simulator, name: string, input: unknown): Promise<Result> {
  const chosen = Object.hasOwn(actions, name) ? actions[name] : undefined;
  if (!chosen) throw new InputError(`There is no action called ${name}`);
  const parsed = z.strictObject(chosen.input).safeParse(input ?? {});
  if (!parsed.success) throw new InputError(z.prettifyError(parsed.error));
  if (chosen.readOnly) return chosen.run(sim, parsed.data);
  const filmed = parsed.data as { frames?: number; interval?: number };
  const turn = (queues.get(sim) ?? Promise.resolve()).then(() => {
    if (sim.state.away && NEEDS_SCREEN.has(name)) throw new Error(LEFT);
    return filmed.frames ? withFilm(sim, filmed.frames, filmed.interval!, () => chosen.run(sim, parsed.data)) : chosen.run(sim, parsed.data);
  });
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
