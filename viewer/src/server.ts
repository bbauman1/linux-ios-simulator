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
import { encodeForViewer, type Rect, union } from "./framebuffer.ts";
import type { LogLine, Simulator, State, Touch } from "./simulator.ts";

const MAX_BODY = 1 << 20;
const FRAMES_IN_FLIGHT = 3;

const files: Record<string, [file: string, type: string]> = {
  "/": ["index.html", "text/html; charset=utf-8"],
  "/viewer.js": ["viewer.js", "text/javascript; charset=utf-8"],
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
  if (media) {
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
  | { type: "ack" }
  | ({ type: "touch" } & Omit<Touch, "time">)
  | { type: "text"; text: string }
  | { type: "key"; key: string };

let nextViewer = 1;

function connectViewer(sim: Simulator, client: WebSocket): void {
  const viewer = nextViewer++;
  const touches = new Map<number, Touch>();
  let changed: Rect | null = null;
  let inFlight = 0;
  let encoding = false;

  const send = (message: object) => client.send(JSON.stringify(message));

  // Changes add up while the viewer is behind, so a slow link skips frames
  // instead of falling further and further back.
  const pump = async () => {
    if (encoding || !changed || inFlight >= FRAMES_IN_FLIGHT || client.readyState !== client.OPEN) return;
    encoding = true;
    const rect = changed;
    changed = null;
    inFlight++;
    try {
      client.send(await encodeForViewer(sim.framebuffer, rect));
    } finally {
      encoding = false;
    }
    void pump();
  };

  const fb = sim.framebuffer;
  let size = [fb.width, fb.height];
  const onFrame = (rect: Rect) => {
    const resized = size[0] !== fb.width || size[1] !== fb.height;
    size = [fb.width, fb.height];
    changed = resized ? [0, 0, fb.width, fb.height] : union(changed, rect);
    void pump();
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
      inFlight = Math.max(0, inFlight - 1);
      void pump();
      return;
    }
    if (sim.state.status !== "running") {
      touches.clear();
      return;
    }
    if (message?.type === "touch") passTouch(message);
    else if (message?.type === "text") sim.request("text", { text: String(message.text) }).catch(() => {});
    else if (message?.type === "key") sim.request("key", { key: String(message.key) }).catch(() => {});
  });
  client.on("error", () => client.terminate());
  client.on("close", () => {
    sim.off("frame", onFrame).off("state", onState).off("log", onLog).off("agentTouch", onAgentTouch);
    // Don't leave a finger down when the tab closes mid-drag.
    if (sim.state.status === "running") {
      for (const touch of touches.values()) sim.touch({ ...touch, phase: "cancelled", time: performance.now() });
    }
  });

  sim.on("frame", onFrame).on("state", onState).on("log", onLog).on("agentTouch", onAgentTouch);
  onState(sim.state);
  send({ type: "log", lines: sim.logs.slice(-500) });
  if (fb.width) {
    changed = [0, 0, fb.width, fb.height];
    void pump();
  }
}
