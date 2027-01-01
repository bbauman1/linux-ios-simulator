// HTTP and WebSocket access to one simulator.
//   POST /api/<action>   JSON in, JSON out (PNG for screenshot, MP4 for stop_recording)
//   GET  /               the browser viewer
//   GET  /live           WebSocket used by the viewer
import { randomBytes, timingSafeEqual } from "node:crypto";
import { readFile } from "node:fs/promises";
import { createServer, type IncomingMessage, type ServerResponse } from "node:http";
import type { AddressInfo } from "node:net";
import { type WebSocket, WebSocketServer } from "ws";
import { InputError, perform } from "./actions.ts";
import { type Change, encodeForViewer, packFrame, type Rect, union } from "./framebuffer.ts";
import { LiveVideo } from "./live-video.ts";
import { RATE, type Sound } from "./sound.ts";
import type { LogLine, Simulator, State, Touch } from "./simulator.ts";

const MAX_BODY = 1 << 20;
const FRAMES_IN_FLIGHT = 3;
/** A connection that needs this long, in ms, to take a frame gets video while the screen moves. */
const SLOW = 150;
/** Without changes for this long, in ms, the exact screen replaces the video. */
const STILL = 200;
/** Bytes that wait for a slow connection before sound is left out. */
const MAX_SOUND_WAITING = 150_000;

const files: Record<string, [file: string, type: string]> = {
  "/": ["index.html", "text/html; charset=utf-8"],
  "/viewer.js": ["viewer.js", "text/javascript; charset=utf-8"],
  "/pixels.js": ["pixels.js", "text/javascript; charset=utf-8"],
  "/style.css": ["style.css", "text/css; charset=utf-8"],
};

export interface RunningServer { url: string; token: string; viewerUrl: string; close(): Promise<void> }

export async function serve(sim: Simulator, options: { host?: string; port?: number } = {}): Promise<RunningServer> {
  const token = randomBytes(24).toString("base64url");
  const allowed = (given: string | null | undefined) => {
    const a = Buffer.from(given ?? "");
    const b = Buffer.from(token);
    return a.length === b.length && timingSafeEqual(a, b);
  };

  const http = createServer((request, response) => {
    handle(sim, allowed, request, response).catch((error: Error) => {
      if (response.headersSent) response.destroy();
      else sendJson(response, error instanceof InputError ? 400 : 409, { error: error.message });
    });
  });
  const live = new WebSocketServer({ noServer: true, maxPayload: MAX_BODY });
  http.on("upgrade", (request, socket, head) => {
    const url = new URL(request.url ?? "/", "http://localhost");
    if (url.pathname !== "/live" || !allowed(url.searchParams.get("token"))) {
      socket.end("HTTP/1.1 401 Unauthorized\r\nConnection: close\r\n\r\n");
      return;
    }
    live.handleUpgrade(request, socket, head, (client) => connectViewer(sim, client));
  });

  const host = options.host ?? "127.0.0.1";
  await new Promise<void>((resolve, reject) => {
    http.once("error", reject).listen(options.port ?? 0, host, resolve);
  });
  const { port } = http.address() as AddressInfo;
  const shown = host === "0.0.0.0" || host === "::" ? "127.0.0.1" : host.includes(":") ? `[${host}]` : host;
  const url = `http://${shown}:${port}`;
  return {
    url,
    token,
    // After "#" the browser keeps the token to itself, out of server and proxy logs.
    viewerUrl: `${url}/#token=${token}`,
    close: async () => {
      for (const client of live.clients) client.terminate();
      http.closeAllConnections();
      await new Promise((resolve) => http.close(resolve));
    },
  };
}

function sendJson(response: ServerResponse, status: number, body: unknown): void {
  response.writeHead(status, { "content-type": "application/json", "cache-control": "no-store" });
  response.end(JSON.stringify(body));
}

async function readBody(request: IncomingMessage): Promise<unknown> {
  const chunks: Buffer[] = [];
  let size = 0;
  for await (const chunk of request as AsyncIterable<Buffer>) {
    size += chunk.length;
    if (size > MAX_BODY) throw new InputError("The request body is too large");
    chunks.push(chunk);
  }
  if (!size) return {};
  try {
    return JSON.parse(Buffer.concat(chunks).toString());
  } catch {
    throw new InputError("The request body is not valid JSON");
  }
}

async function handle(
  sim: Simulator,
  allowed: (token: string | undefined) => boolean,
  request: IncomingMessage,
  response: ServerResponse,
): Promise<void> {
  const { pathname } = new URL(request.url ?? "/", "http://localhost");
  const file = files[pathname];
  if (file && request.method === "GET") {
    const body = await readFile(new URL(`../web/${file[0]}`, import.meta.url));
    response.writeHead(200, {
      "content-type": file[1],
      "cache-control": "no-cache",
      "x-content-type-options": "nosniff",
      "referrer-policy": "no-referrer",
      "content-security-policy": "default-src 'self'; connect-src 'self' ws: wss:; img-src 'self' data: blob:",
    });
    response.end(body);
    return;
  }
  if (!pathname.startsWith("/api/")) return sendJson(response, 404, { error: "Not found" });
  if (!allowed(request.headers.authorization?.replace(/^Bearer /, ""))) {
    return sendJson(response, 401, { error: "Missing or wrong token" });
  }
  if (request.method !== "POST") return sendJson(response, 405, { error: "Use POST" });

  const result = await perform(sim, pathname.slice("/api/".length), await readBody(request));
  const media = result.image ?? result.video;
  if (result.image && result.text !== undefined) {
    sendJson(response, 200, { ...result, image: result.image.toString("base64") });
  } else if (result.audio) {
    sendJson(response, 200, { ...result, audio: result.audio.toString("base64") });
  } else if (media) {
    response.writeHead(200, {
      "content-type": result.image ? "image/png" : "video/mp4",
      "cache-control": "no-store",
      "x-settled": String(result.settled),
    });
    response.end(media);
  } else {
    sendJson(response, 200, result);
  }
}

type FromViewer =
  | { type: "ack"; took?: number } // in milliseconds, how long the page itself needed
  /** Sent once by a browser that can decode VP8. */
  | { type: "canPlayVideo" }
  | ({ type: "touch" } & Omit<Touch, "time">)
  | { type: "text"; text: string }
  | { type: "key"; key: string };

let nextViewer = 1;

function connectViewer(sim: Simulator, client: WebSocket): void {
  const viewer = nextViewer++;
  const touches = new Map<number, Touch>();
  /** What the viewer does not have yet. When that becomes too much, `changed` says where to send the screen as it is. */
  let changes: Change[] = [];
  let changed: Rect | null = null;
  let encoding = false;
  const sent: { at: number; bytes: number }[] = []; // frames that the viewer has not drawn yet

  let canPlayVideo = false;
  let slow = false;
  /** Average time that a frame is on its way. What a busy browser needs to unpack it doesn't count, as video would only add to that. */
  let delay = 0;
  /** The first frame doesn't count for that: the page is still starting, which says nothing about the connection. */
  let first = true;
  /** Bytes per second, from the last large frame. */
  let speed = 0;
  let video: LiveVideo | null = null;
  /** What has only been sent as video, and still has to follow exactly. */
  let inexact: Rect | null = null;
  let still: NodeJS.Timeout | undefined;

  const send = (message: object) => client.send(JSON.stringify(message));
  const sendFrame = (data: Buffer) => {
    sent.push({ at: performance.now(), bytes: data.length });
    client.send(data);
  };

  /** Gives up on sending each change, and sends what the screen shows there by then. */
  const flatten = () => {
    for (const { moved, rects } of changes) for (const rect of [...moved, ...rects]) changed = union(changed, rect);
    changes = [];
  };

  // Changes add up while the viewer is behind, so a slow link skips frames
  // instead of falling further and further back.
  const pump = async () => {
    if (encoding || (!changed && !changes.length) || client.readyState !== client.OPEN) return;
    if (slow && canPlayVideo) return pumpVideo();
    if (sent.length >= FRAMES_IN_FLIGHT) return;
    encoding = true;
    const next = changed ? [{ shift: 0, moved: [], rects: [changed], packed: false, data: fb.crop(changed) }] : changes;
    changed = null;
    changes = [];
    try {
      sendFrame(await encodeForViewer(fb, next));
    } finally {
      encoding = false;
    }
    void pump();
  };

  const pumpVideo = () => {
    // The last exact frame may be large, so video waits until it has arrived.
    if (sent.length >= 2) return;
    flatten();
    if (!changed) return;
    if (!video?.image.fits) {
      video?.close();
      const bitsPerSecond = Math.round(Math.min(Math.max(speed * 8 * 0.6, 500_000), 6_000_000));
      video = new LiveVideo(sim.framebuffer, bitsPerSecond, (data, key) => {
        encoding = false;
        const { width, height } = sim.framebuffer;
        sendFrame(packFrame({ kind: "video", key, width, height }, [data]));
        void pump();
      }, () => {
        canPlayVideo = false; // no ffmpeg here
        encoding = false;
        void sendExact();
      });
    }
    encoding = true;
    video.encode();
    inexact = union(inexact, changed);
    changed = null;
  };

  const sendExact = () => {
    clearTimeout(still);
    if (!inexact) return pump();
    if (encoding || sent.length) {
      still = setTimeout(() => void sendExact(), 50);
      return;
    }
    // Scaling blurs the whole screen, not just what changed.
    changed = [0, 0, sim.framebuffer.width, sim.framebuffer.height];
    changes = [];
    inexact = null;
    const wasSlow = slow;
    slow = false;
    const done = pump();
    slow = wasSlow;
    return done;
  };

  const drawn = (took: number) => {
    const frame = sent.shift();
    if (!frame) return;
    const time = Math.max(performance.now() - frame.at - took, 1);
    if (frame.bytes > 50_000) speed = frame.bytes / (time / 1000);
    if (first) first = false;
    else if (!slow) {
      delay = delay * 0.7 + time * 0.3;
      if (delay > SLOW) slow = true;
    } else if (frame.bytes > 50_000 && time < SLOW / 3) {
      slow = false;
      delay = 0;
    }
  };

  const fb = sim.framebuffer;
  let size = [fb.width, fb.height];
  const onFrame = (rect: Rect, change: Change) => {
    const resized = size[0] !== fb.width || size[1] !== fb.height;
    size = [fb.width, fb.height];
    if (resized) { changed = [0, 0, fb.width, fb.height]; changes = []; }
    else {
      changes.push(change);
      if (changed || changes.reduce((sum, { data }) => sum + data.length, 0) > fb.pixels.length) flatten();
    }
    if (resized) inexact = null;
    video?.update(rect);
    clearTimeout(still);
    still = setTimeout(() => void sendExact(), STILL);
    void pump();
  };
  // A viewer that is far behind misses some sound, so that the rest comes in time.
  const onSound = ({ time, samples }: Sound) => {
    if (client.bufferedAmount < MAX_SOUND_WAITING) client.send(packFrame({ kind: "sound", time, rate: RATE }, [samples]));
  };
  const onState = (state: State) => send({ type: "state", state });
  const onLog = (line: LogLine) => send({ type: "log", lines: [line] });
  const onAgentTouch = (touch: Touch) => send({ type: "agentTouch", ...touch });

  const passTouch = (message: Omit<Touch, "time">) => {
    const x = Number(message.x);
    const y = Number(message.y);
    if (!["began", "moved", "ended", "cancelled"].includes(message.phase) || !Number.isFinite(x) || !Number.isFinite(y)) return;
    // Agents use touch 0, and each viewer gets its own range.
    const touchId = viewer * 1000 + (Math.abs(Math.trunc(Number(message.touchId))) % 1000 || 0);
    const touch: Touch = { phase: message.phase, touchId, x, y, time: performance.now() };
    if (touch.phase === "began" ? touches.has(touchId) : !touches.has(touchId)) return;
    sim.touch(touch);
    if (touch.phase === "ended" || touch.phase === "cancelled") touches.delete(touchId);
    else touches.set(touchId, touch);
  };

  client.on("message", (raw) => {
    let message: FromViewer;
    try {
      message = JSON.parse(String(raw)) as FromViewer;
    } catch {
      return;
    }
    if (message?.type === "ack") {
      drawn(Number.isFinite(message.took) ? Math.max(Number(message.took), 0) : 0);
      void pump();
      return;
    }
    if (message?.type === "canPlayVideo") {
      canPlayVideo = true;
      return;
    }
    if (sim.state.status !== "running" || sim.state.away) {
      touches.clear();
      return;
    }
    if (message?.type === "touch") passTouch(message);
    else if (message?.type === "text") sim.request("text", { text: String(message.text) }).catch(() => {});
    else if (message?.type === "key") sim.request("key", { key: String(message.key) }).catch(() => {});
  });
  client.on("error", () => client.terminate());
  client.on("close", () => {
    clearTimeout(still);
    video?.close();
    sim.viewersChanged(-1);
    sim.off("frame", onFrame).off("sound", onSound).off("state", onState).off("log", onLog).off("agentTouch", onAgentTouch);
    // Don't leave a finger down when the tab closes mid-drag.
    if (sim.state.status === "running") {
      for (const touch of touches.values()) sim.touch({ ...touch, phase: "cancelled", time: performance.now() });
    }
  });

  sim.viewersChanged(1);
  sim.on("frame", onFrame).on("sound", onSound).on("state", onState).on("log", onLog).on("agentTouch", onAgentTouch);
  onState(sim.state);
  send({ type: "log", lines: sim.logs.slice(-500) });
  if (fb.width) {
    changed = [0, 0, fb.width, fb.height];
    void pump();
  }
}
