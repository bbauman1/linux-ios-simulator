// Runs one app process and gives it input. Everything else is built on this.
import { type ChildProcess, spawn } from "node:child_process";
import { EventEmitter } from "node:events";
import { mkdtempSync, readdirSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { readFile, rm } from "node:fs/promises";
import { createServer, type Server, type Socket } from "node:net";
import { tmpdir } from "node:os";
import { basename, dirname, join } from "node:path";
import { createInterface } from "node:readline";
import { explain } from "./crash.ts";
import { type Device, folded, isOpen, isPad, turned, windowed } from "./devices.ts";
import { type Change, Framebuffer, type Rect } from "./framebuffer.ts";
import { encodeMessage, type LinkMessage, readMessages } from "./link.ts";
import { SharedPictures } from "./shared.ts";
import { NetworkWatch } from "./network.ts";
import { Recorder } from "./recorder.ts";
import { type Heard, type Sound, SoundInput } from "./sound.ts";
import { type Element, parseTree } from "./tree.ts";

const PROTOCOL_VERSION = 1;
const MAX_LOG_LINES = 5000;
const REQUEST_TIMEOUT = 10_000;

export type Phase = "began" | "moved" | "ended" | "cancelled";
export interface Touch { phase: Phase; touchId: number; x: number; y: number; time: number }
export interface LogLine { n: number; stream: "stdout" | "stderr" | "simulator"; text: string }

export interface State {
  status: "stopped" | "starting" | "running" | "exited";
  app: { name: string; bundleId: string } | null;
  device: Device;
  dark: boolean;
  /** Whether someone left the app. It goes on running, and its last picture stays. */
  away: boolean;
  recording: boolean;
  /** Why the app is not running, when it exited. */
  exit: string | null;
}

interface Pending { resolve: (reply: LinkMessage) => void; reject: (e: Error) => void; timer: NodeJS.Timeout }

interface Events {
  state: [State];
  frame: [rect: Rect, change: Change];
  /** Comes only while the app can be heard. */
  sound: [Sound];
  log: [LogLine];
  touch: [Touch];
  /** Touches made through the agent API, so a viewer can show them. */
  agentTouch: [Touch];
}

export class Simulator extends EventEmitter<Events> {
  readonly framebuffer = new Framebuffer();
  readonly logs: LogLine[] = [];
  readonly socketPath: string;
  state: State;

  #command: string[];
  readonly #directory: string;
  readonly #environment: Record<string, string>;
  /** Of the app that a test started. Nothing else is passed on to it. */
  #appEnvironment: Record<string, string> | null = null;
  #server: Server | null = null;
  #child: ChildProcess | null = null;
  #socket: Socket | null = null;
  #pending = new Map<number, Pending>();
  #recorder: Recorder | null = null;
  #nextId = 1;
  #nextLog = 1;
  /** The first line of the app that runs now, or ran last. */
  #firstLog = 0;
  #pictures: SharedPictures | null = null;
  #sound: SoundInput | null = null;
  #viewers = 0;

  #upright: Device;
  /** A folding iPhone as it is closed. */
  readonly #closed: Device;

  /** With an empty command the app is started by someone else, such as a debugger. */
  constructor(command: string[], device: Device, dark = false, environment: Record<string, string> = {}) {
    super();
    this.#command = command;
    this.#closed = device;
    this.#upright = device.hinge === undefined ? device : folded(device, device.hinge);
    this.#environment = environment;
    this.#directory = mkdtempSync(join(tmpdir(), "simview-"));
    this.socketPath = join(this.#directory, "app.sock");
    this.state = { status: "stopped", app: null, device, dark, away: false, recording: false, exit: null };
  }

  /** Resolves when the app has drawn its first frame. */
  async start(): Promise<void> {
    this.#restless = 0;
    if (!this.#server) {
      this.#server = createServer((socket) => this.#accept(socket));
      await new Promise<void>((resolve, reject) => {
        this.#server!.once("error", reject).listen(this.socketPath, resolve);
      });
    }
    this.#sound ??= new SoundInput(join(this.#directory, "sound.sock"), (sound) => this.emit("sound", sound));
    this.#wantedTurn = undefined;
    this.#update({ status: "starting", app: null, away: false, exit: null });
    if (this.#command.length) {
      await this.#watchNetwork();
      this.#spawn();
    }
  }

  #network: NetworkWatch | null = null;
  #refused = new Set<string>();
  async #watchNetwork(): Promise<void> {
    this.#refused.clear();
    const given = { ...(this.#appEnvironment ?? process.env), ...this.#environment };
    const proxy = given.https_proxy || given.HTTPS_PROXY;
    if (this.#network || !proxy) return;
    this.#network = await NetworkWatch.start(proxy, (host, status) => {
      if (this.#refused.has(host)) return;
      this.#refused.add(host);
      this.#log("simulator", status === 403
        ? `This machine's network does not allow ${host}, which the app asked for. In a cloud session, the environment's network settings decide that`
        : `The app could not reach ${host}: this machine's proxy answered ${status}`);
    }).catch(() => null); // the app then uses the proxy directly
  }

  async waitUntilRunning(timeout = 30_000): Promise<void> {
    const check = (state: State) => {
      if (state.status === "exited" || state.status === "stopped") throw new Error(this.#notRunning());
      return state.status === "running";
    };
    if (check(this.state)) return;
    await new Promise<void>((resolve, reject) => {
      const finish = (error?: Error) => {
        clearTimeout(timer);
        this.off("state", listener);
        if (error) reject(error);
        else resolve();
      };
      const listener = (state: State) => {
        try { if (check(state)) finish(); } catch (error) { finish(error as Error); }
      };
      const timer = setTimeout(() => finish(new Error(`The app did not draw a frame in ${Math.round(timeout / 1000)} seconds. If it was still being built, run it again`)), timeout);
      this.on("state", listener);
    });
  }

  /** `environment` and `size` (the text size, two arguments) replace what an earlier restart set, and stay for later ones. */
  async restart(fresh = false, environment: Record<string, string> = {}, size?: string[]): Promise<void> {
    if (!this.#command.length) throw new Error("This app was not started by simview, so it cannot restart it");
    const folder = fresh ? this.dataFolder() : "";
    await this.#stopApp();
    // Only a folder that simbuild made for this app: <build folder>/Data/<bundle id>.
    if (fresh) {
      if (basename(dirname(folder)) !== "Data") throw new Error(`${folder} doesn't look like an app's own folder, so nothing was deleted`);
      rmSync(folder, { recursive: true, force: true });
    }
    this.#chosen = { ...this.#chosen, ...environment };
    if (size) this.#size = size;
    await this.start();
    await this.waitUntilRunning();
  }
  /** Settings > Accessibility, while the app runs. What isn't named stays as it is, also after a restart. */
  async setAccessibility(size: string | undefined, change: Record<string, boolean>): Promise<void> {
    const now = this.#chosen.SIM_ACCESSIBILITY ?? this.#environment.SIM_ACCESSIBILITY ?? (this.#appEnvironment ?? process.env).SIM_ACCESSIBILITY ?? "";
    const on = new Set(now.split(",").filter(Boolean));
    for (const [name, value] of Object.entries(change)) value ? on.add(name) : on.delete(name);
    const settings = [...on].join(",");
    await this.request("accessibility", { settings: `${size ?? ""} ${settings}` });
    this.#chosen.SIM_ACCESSIBILITY = settings;
    if (size) this.#size = ["-UIPreferredContentSizeCategoryName", size];
  }

  /** Holds the phone differently. The numbers say which way is down, seen from the phone. */
  tilt(x: number, y: number, z: number): void {
    this.#requireRunning();
    if (!this.#tilts) throw new Error('The app runs without motion sensors, as in Apple\'s simulator. Start it again with them: restart settings="SIM_MOTION=0,-1,0"');
    writeFileSync(this.#motionFile, `${x},${y},${z}`);
  }
  #tilts = false;
  get #motionFile(): string { return join(this.#directory, "motion"); }

  #chosen: Record<string, string> = {};
  #size: string[] = [];

  /** Ends the app that is running, if any, and starts this one in its place. Recording goes on. */
  async launch(command: string[], environment: Record<string, string>): Promise<void> {
    await this.#stopApp();
    this.#command = command;
    this.#appEnvironment = environment;
    await this.start();
    await this.waitUntilRunning();
  }

  /** Where the app keeps its files, also after a crash. simbuild gives each app a home folder of its own. */
  dataFolder(): string {
    if (this.#child?.pid && this.state.status === "running") this.#noteDataFolder(this.#child.pid);
    if (!this.#dataFolder) throw new Error("This app has no folder of its own");
    return this.#dataFolder;
  }
  #dataFolder = "";
  #noteDataFolder(pid: number): void {
    try {
      const home = readFileSync(`/proc/${pid}/environ`, "utf8").split("\0").find((line) => line.startsWith("CFFIXED_USER_HOME="));
      this.#dataFolder = home ? home.slice(home.indexOf("=") + 1) : "";
    } catch { /* it has just ended, and the folder is the one from before */ }
  }

  /** Seconds of processor time that the app has used, on all cores. */
  processorTime(): number {
    const pid = this.state.status === "running" ? this.#child?.pid : undefined;
    if (!pid) throw new Error(this.#notRunning());
    // The name in the second field can hold spaces and brackets.
    const fields = readFileSync(`/proc/${pid}/stat`, "utf8").replace(/^.*\) /s, "").split(" ");
    return (Number(fields[11]) + Number(fields[12])) / 100;
  }

  /** Before looking for an element, so that it isn't read on its way. On a screen that never rests, that can't be avoided. */
  async rest(): Promise<void> {
    if (this.#restless) { await this.settle(100); return; }
    const start = performance.now();
    await this.settle();
    // The action before this one has waited already, and yet something moves. So it is a game or a clock, which never rests or only
    // by chance. Waiting as long again around each action would only cost time.
    if (performance.now() - start > 1500) this.#restless = 3;
  }

  async terminate(): Promise<void> { await this.#stopApp(); }

  /** Recording goes on when the app restarts. */
  async startRecording(options: { touches?: boolean } = {}): Promise<void> {
    if (this.#recorder) throw new Error("Already recording. Use stop_recording to get the video");
    this.#requireRunning();
    const recorder = this.#recorder = new Recorder(this, join(this.#directory, "recording.mp4"), options.touches ?? true);
    this.#tellApp();
    try {
      await recorder.started();
    } catch (error) {
      recorder.cancel();
      this.#recorder = null;
      this.#tellApp();
      throw error;
    }
    this.#update({ recording: true });
  }

  /** The MP4 file, and its length in seconds. */
  async stopRecording(): Promise<{ video: Buffer; seconds: number }> {
    const recorder = this.#recorder;
    if (!recorder) throw new Error("Nothing is being recorded. Use start_recording first");
    this.#recorder = null;
    this.#tellApp();
    const file = join(this.#directory, "recording.mp4");
    try {
      const seconds = await recorder.stop();
      return { video: await readFile(file), seconds };
    } finally {
      await rm(file, { force: true });
      this.#update({ recording: false });
    }
  }

  async close(): Promise<void> {
    this.#recorder?.cancel();
    this.#recorder = null;
    await this.#stopApp();
    this.#server?.close();
    this.#network?.close();
    this.#network = null;
    this.#server = null;
    this.#sound?.close();
    this.#sound = null;
    rmSync(this.#directory, { recursive: true, force: true });
  }

  /** When the app could be heard, oldest first. */
  get heard(): readonly Heard[] { return this.#sound?.heard ?? []; }

  /** What was heard lately as a WAV file, with the silence between sounds. Undefined if there was nothing. */
  recentSound(seconds: number): Buffer | undefined { return this.#sound?.wave(seconds); }

  touch(touch: Touch): void {
    this.#requireRunning().write(encodeMessage({ type: "touch", ...touch }));
    this.emit("touch", touch);
  }

  async request(type: string, fields: Record<string, unknown> = {}, timeout = REQUEST_TIMEOUT, done?: () => void): Promise<LinkMessage> {
    const socket = this.#requireRunning();
    const id = this.#nextId++;
    const reply = await new Promise<LinkMessage>((resolve, reject) => {
      const timer = setTimeout(() => {
        this.#pending.delete(id);
        reject(new TimeoutError(`The app did not answer "${type}" within ${timeout} ms`));
      }, timeout);
      this.#pending.set(id, { resolve: (message) => { if (message.error === undefined) done?.(); resolve(message); }, reject, timer });
      socket.write(encodeMessage({ ...fields, type, id }));
    });
    if (reply.error !== undefined) throw new Error(`The app refused "${type}": ${reply.error}`);
    return reply;
  }

  async tree(): Promise<Element> {
    return parseTree((await this.request("tree")).tree);
  }

  /** Everything a UI test can ask for, as the app wrote it. See PROTOCOL.md. */
  async fullTree(): Promise<unknown> { return (await this.request("tree")).tree; }

  /** How many times in a row the app has to come to rest until we wait for it as long as usual again. */
  #restless = 0;
  /** False when the app was still busy at the timeout, for example showing a spinner. */
  async settle(timeout?: number): Promise<boolean> {
    const limit = timeout ?? (this.#restless ? 700 : 5000);
    try {
      await this.request("idle", {}, limit);
      if (this.#restless) this.#restless--;
      return true;
    } catch (error) {
      if (error instanceof TimeoutError) {
        if (limit >= 5000 || this.#restless && limit > 100) this.#restless = 3;
        return false;
      }
      throw error;
    }
  }

  /** Turns the device on its side or upright. Fails if the app does not turn that way. */
  async turn(landscape: boolean, byApp = false): Promise<void> {
    const device = landscape ? turned(this.#upright) : this.#upright;
    // The state changes with the reply, because the frames after it have the new size.
    await this.request("turn", { ...geometry(device), byApp }, REQUEST_TIMEOUT, () => this.#update({ device }));
  }

  /** Opens or closes a folding iPhone. 0 is closed, 180 is flat. The display inside comes up on its side, the one outside upright. */
  async fold(hinge: number): Promise<void> {
    const was = this.state.device.hinge;
    if (was === undefined) throw new Error("Only a folding iPhone has a hinge. Start the app with --device iphone-duo");
    const upright = folded(this.#closed, hinge), { width, height } = this.state.device;
    const sideways = isOpen(was) === isOpen(hinge) ? width > height : isOpen(hinge);
    const device = sideways ? turned(upright) : upright;
    await this.request("turn", { ...geometry(device), byApp: true }, REQUEST_TIMEOUT, () => { this.#upright = upright; this.#update({ device }); });
  }

  /** Gives the app a narrower window on an iPad, or the whole screen again without a width. Turning the device does that too. */
  async resizeWindow(width?: number): Promise<void> {
    if (!isPad(this.#upright)) throw new Error("Only an iPad has windows of other sizes. Start the app with --device ipad-pro-11");
    const { device } = this.state, { width: w, height: h } = device.screen ?? device;
    const whole = w > h ? turned(this.#upright) : this.#upright;
    const next = width === undefined ? whole : windowed(whole, width);
    await this.request("turn", { ...geometry(next), byApp: true }, REQUEST_TIMEOUT, () => this.#update({ device: next }));
  }

  /** Whether the device lies on its side when the app starts, even for an app that also runs upright. */
  startsSideways = false;
  #wantedTurn: boolean | undefined;
  #turnForApp(landscape: boolean): void {
    this.turn(landscape, true).catch((error: Error) => this.#log("simulator", error.message));
  }

  async setDark(dark: boolean): Promise<void> {
    await this.request("appearance", { dark });
    this.#update({ dark });
  }

  /** Sends the app to the background, as the home gesture does, or brings it back. */
  async setAway(away: boolean): Promise<void> {
    if (away === this.state.away) return;
    await this.request("key", { key: away ? "background" : "foreground" }, REQUEST_TIMEOUT, () => this.#update({ away }));
  }

  #update(change: Partial<State>): void {
    this.state = { ...this.state, ...change };
    this.emit("state", this.state);
  }

  #log(stream: LogLine["stream"], text: string): void {
    const line = { n: this.#nextLog++, stream, text };
    this.logs.push(line);
    if (this.logs.length > MAX_LOG_LINES) this.logs.shift();
    this.emit("log", line);
  }

  #explained = -1;
  #notRunning(): string {
    const { status, exit } = this.state;
    if (status === "starting") return "The app is still starting";
    const errors = explain(this.logs.filter((l) => l.stream === "stderr" && l.n >= this.#firstLog).map((l) => l.text), 5);
    const said = `The app is not running${exit ? `: it ${exit}` : ""}`;
    // The whole stack once is enough. The log keeps it.
    if (this.#explained === this.#firstLog) return [said, ...errors.filter((line) => /fatal|error|crashed/i.test(line)).slice(0, 1)].join("\n");
    this.#explained = this.#firstLog;
    return [said, ...errors].join("\n");
  }

  #requireRunning(): Socket {
    if (!this.#socket || this.state.status !== "running") throw new Error(this.#notRunning());
    return this.#socket;
  }

  #spawn(): void {
    this.#firstLog = this.#nextLog;
    const [file, ...args] = this.#command as [string, ...string[]];
    try {
      this.#pictures = new SharedPictures();
      this.#tellApp();
    } catch {} // all frames come through the socket then
    // simbuild passes on what comes after a --
    const bar = this.#size.length && args.includes("--toolchain") && !args.includes("--") ? ["--"] : [];
    // The three numbers go through a file, which tilt() can change while the app runs.
    const held = this.#chosen.SIM_MOTION ?? this.#environment.SIM_MOTION ?? (this.#appEnvironment ?? process.env).SIM_MOTION;
    this.#tilts = /^[-\d., ]+$/.test(held ?? "");
    if (this.#tilts) writeFileSync(this.#motionFile, held!);
    const chosen = Object.fromEntries(Object.entries(this.#chosen).map(([name, value]) => [name, value || undefined])); // empty takes it back
    const child = spawn(file, [...args, ...bar, ...this.#size], {
      env: { SIMULATOR_MODEL_IDENTIFIER: this.#upright.model, SIMULATOR_DEVICE_NAME: this.#upright.name, ...(this.#appEnvironment ?? process.env), ...this.#environment, ...(this.#network ? { https_proxy: this.#network.address, HTTPS_PROXY: this.#network.address } : {}), ...chosen, ...(this.#tilts ? { SIM_MOTION: this.#motionFile } : {}), SIMLINK_SOCKET: this.socketPath, SIMLINK_FRAMES: this.#pictures?.path ?? "", SIMLINK_SOUND: join(this.#directory, "sound.sock") },
      stdio: ["ignore", "pipe", "pipe"],
    });
    this.#child = child;
    createInterface({ input: child.stdout! }).on("line", (line) => this.#log("stdout", line));
    createInterface({ input: child.stderr! }).on("line", (line) => this.#log("stderr", line));
    child.once("error", (error) => {
      if (this.#child === child) this.#exited(`could not start: ${error.message}`);
    });
    // "close" comes after all output, so the last error lines are in the log by then.
    child.once("close", (code, signal) => {
      if (this.#child === child) this.#exited(signal ? `was ended by ${signal}` : `exited with code ${code}`);
    });
  }

  #exited(reason: string): void {
    this.#child = null;
    void this.framebuffer.pixels; // reads the last picture, which stays on the screen
    this.#pictures?.close();
    this.#pictures = null;
    this.#socket?.destroy();
    this.#socket = null;
    if (this.state.status === "exited") return;
    this.#log("simulator", `The app ${reason}`);
    this.#update({ status: "exited", exit: reason });
    for (const { reject, timer } of this.#pending.values()) {
      clearTimeout(timer);
      reject(new Error(this.#notRunning()));
    }
    this.#pending.clear();
  }

  async #stopApp(): Promise<void> {
    const child = this.#child;
    if (!child) {
      if (this.#socket) this.#exited("was stopped");
      return;
    }
    const closed = new Promise((resolve) => child.once("close", resolve));
    endCrashReporters(child.pid!);
    child.kill("SIGTERM");
    const force = setTimeout(() => {
      endCrashReporters(child.pid!);
      child.kill("SIGKILL");
    }, 2000);
    await closed;
    clearTimeout(force);
  }

  #accept(socket: Socket): void {
    if (this.#socket || (this.#command.length && !this.#child)) {
      socket.destroy();
      return;
    }
    this.#socket = socket;
    if (!this.#command.length) this.#update({ status: "starting", app: null, away: false, exit: null });
    socket.on("error", (error: NodeJS.ErrnoException) => {
      // A crash also resets the connection. The exit reason says it better.
      if (error.code !== "ECONNRESET" && error.code !== "EPIPE") this.#log("simulator", error.message);
    });
    socket.on("close", () => {
      if (this.#socket !== socket) return;
      this.#socket = null;
      // A crashing process closes its socket just before it exits. Prefer that reason.
      if (this.#child) {
        const child = this.#child;
        setTimeout(() => {
          if (this.#child === child) child.kill("SIGKILL");
        }, 1000).unref();
      } else this.#exited("disconnected");
    });
    readMessages(socket, (message, payload) => {
      if (this.#socket === socket) this.#receive(socket, message, payload);
    });
  }

  /** The app runs once it has drawn something. */
  #shown(): void {
    if (this.state.status !== "starting") return;
    if (this.#child?.pid) this.#noteDataFolder(this.#child.pid);
    this.#update({ status: "running" });
    const wanted = this.#wantedTurn;
    this.#wantedTurn = undefined;
    if (wanted !== undefined) this.#turnForApp(wanted);
  }

  /** A frame whose rows are in shared memory. */
  #receivePicture(message: LinkMessage, rect: Rect): void {
    const [width, height] = [message.width as number, message.height as number];
    const pictures = this.#pictures;
    if (!pictures || rect[0] !== 0 || rect[2] !== width) throw new Error("this frame cannot come through shared memory");
    const { framebuffer } = this;
    if (message.left) framebuffer.postpone(width, height, (to) => { pictures.readNewest(width, height, to); });
    else framebuffer.readRows(width, height, rect[1], rect[3], (to) => pictures.read(message.shared as number, to, message.number as number));
    this.#shown();
    let data: Buffer | undefined;
    // Only viewers need a copy, and only right now is it this frame's.
    const row = Math.floor(width / 4) * 8;
    const half = message.half ? (to: Buffer, y: number, rows: number) => pictures.readHalf(message.half as number + y * row, to.subarray(y * row, (y + rows) * row)) : undefined;
    this.emit("frame", rect, { shift: 0, moved: [], rects: [rect], packed: false, half, get data() { return data ??= framebuffer.crop(rect); } });
    if (half) pictures.done(message.number as number);
  }

  /** Counts the pages that show this simulator. */
  viewersChanged(by: 1 | -1): void {
    this.#viewers += by;
    this.#tellApp();
  }

  /** How pictures should come. */
  #tellApp(): void {
    if (!this.#pictures) return;
    this.#pictures.welcome = !this.#viewers;
    this.#pictures.leave(this.#recorder !== null && this.framebuffer.width > 1000); // as in ReducedImage
  }

  #receive(socket: Socket, message: LinkMessage, payload: Buffer): void {
    if (message.type === "hello") {
      if (message.protocol !== PROTOCOL_VERSION) {
        throw new Error(`the app uses link protocol ${message.protocol}, this server uses ${PROTOCOL_VERSION}`);
      }
      const sideways = this.startsSideways || isOpen(this.#upright.hinge) || (isPad(this.#upright) ? message.landscapePad : message.landscapePhone);
      const device = sideways === true ? turned(this.#upright) : this.#upright;
      this.#update({ app: { name: String(message.name), bundleId: String(message.bundleId) }, device });
      socket.write(encodeMessage({ type: "configure", ...geometry(device), dark: this.state.dark }));
      return;
    }
    if (!this.state.app) throw new Error("the first message must be hello");
    if (message.type === "frame") {
      const rect = message.rect as Rect;
      if (message.shared !== undefined || message.left) return this.#receivePicture(message, rect);
      // Without `rects`, the payload is all of `rect`.
      const change: Change = { shift: (message.shift ?? 0) as number, moved: (message.moved ?? []) as Rect[], rects: (message.rects ?? [rect]) as Rect[], packed: message.packed === true, data: payload };
      this.framebuffer.apply(message.width as number, message.height as number, change);
      this.#shown();
      this.emit("frame", rect, change);
    } else if (message.type === "turn") {
      // An app may ask while it starts. It is turned once it has shown something.
      if (this.state.status === "running") this.#turnForApp(message.landscape === true);
      else this.#wantedTurn = message.landscape === true;
    } else if (message.type === "reply") {
      const pending = this.#pending.get(message.id as number);
      if (!pending) return; // answered after its timeout
      this.#pending.delete(message.id as number);
      clearTimeout(pending.timer);
      pending.resolve(message);
    }
  }
}

/** What an app is told about the device's screen. */
function geometry({ width, height, scale, safeTop, safeBottom, safeLeft = 0, safeRight = 0, screen, hinge }: Device) {
  return { ...(hinge !== undefined && { hinge }), ...(screen && { screenWidth: screen.width, screenHeight: screen.height }), width, height, scale, safeTop, safeBottom, safeLeft, safeRight };
}

export class TimeoutError extends Error {}

/** A crashing app starts Swift's crash reporter. It outlives an app that is killed, and holds the app's output and connections open. */
function endCrashReporters(app: number): void {
  const read = (path: string) => { try { return readFileSync(path, "utf8"); } catch { return ""; } };
  let threads: string[] = [];
  try { threads = readdirSync(`/proc/${app}/task`); } catch { /* the app is gone */ }
  for (const thread of threads) {
    for (const child of read(`/proc/${app}/task/${thread}/children`).split(" ").map(Number).filter(Boolean)) {
      if (!read(`/proc/${child}/cmdline`).split("\0")[0]!.includes("swift-backtrace")) continue;
      try { process.kill(child, "SIGKILL"); } catch { /* it has just ended */ }
    }
  }
}
