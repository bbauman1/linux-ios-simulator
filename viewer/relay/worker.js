// Passes a live view from a machine that only makes outgoing web requests, such as a cloud session, to browsers.
// The simulator POSTs to /host/<room>, and browsers open a WebSocket to /view/<room>. What passes through is
// encrypted with a key that is only in the link, after "#", which browsers never send. Nothing is stored.
import { DurableObject } from "cloudflare:workers";
import page from "./page.html";
import script from "./link.txt";

const MAX_BODY = 32 << 20, MAX_VIEWERS = 8, HOLD = 25_000, HOST_GONE = 60_000;
const OPEN = 0, DATA = 1, CLOSE = 2;

export default {
  async fetch(request, env) {
    const { pathname } = new URL(request.url);
    const [, kind, room = "", rest] = pathname.split("/");
    const headers = { "cache-control": "no-store", "referrer-policy": "no-referrer", "x-content-type-options": "nosniff" };
    if (pathname === "/link.js") return new Response(script, { headers: { ...headers, "content-type": "text/javascript; charset=utf-8" } });
    if (rest !== undefined || !/^[\w-]{22}$/.test(room)) return new Response("Not found", { status: 404, headers });
    if (kind === "live") return new Response(page, { headers: { ...headers, "content-type": "text/html; charset=utf-8",
      // The page itself comes from the simulator, through the encrypted connection, as blobs.
      "content-security-policy": "default-src 'none'; script-src 'self' blob:; style-src blob: 'unsafe-inline'; img-src data: blob:; connect-src 'self'; base-uri 'none'; form-action 'none'; frame-ancestors 'none'" } });
    if (kind === "host") {
      if (!env.RELAY_KEY || !await same(request.headers.get("authorization") ?? "", `Bearer ${env.RELAY_KEY}`)) return new Response("Wrong relay key", { status: 401, headers });
      if (request.method !== "POST") return new Response("Use POST", { status: 405, headers });
      if (Number(request.headers.get("content-length")) > MAX_BODY) return new Response("Too large", { status: 413, headers });
    } else if (kind !== "view" || request.headers.get("upgrade") !== "websocket") return new Response("Not found", { status: 404, headers });
    return env.ROOMS.get(env.ROOMS.idFromName(room)).fetch(request);
  },
};

/** Compares digests, so that the time taken says nothing about the key. */
async function same(a, b) {
  const [x, y] = await Promise.all([a, b].map(async (text) => new Uint8Array(await crypto.subtle.digest("SHA-256", new TextEncoder().encode(text)))));
  return x.every((byte, i) => byte === y[i]);
}

export class Room extends DurableObject {
  viewers = new Map();
  next = 1;
  /** The number that the host's next request must have, or null while there is no host. */
  expected = null;
  early = new Map();
  waiting = null;
  queue = [];
  gone;

  async fetch(request) {
    return request.method === "POST" ? this.host(request) : this.view();
  }

  async host(request) {
    const number = Number(request.headers.get("x-number"));
    const body = new Uint8Array(await request.arrayBuffer());
    if (number === 0) { this.end("The simulator connected again"); this.expected = 0; }
    if (this.expected === null || number < this.expected || number > this.expected + 4) return new Response("Start again", { status: 409 });
    clearTimeout(this.gone);
    this.gone = setTimeout(() => this.end("The simulator is gone"), HOST_GONE);
    // Requests can overtake each other on the way.
    if (number > this.expected) await new Promise((resolve) => this.early.set(number, resolve));
    if (this.expected !== number) return new Response("Start again", { status: 409 });
    this.expected++;
    if (request.headers.get("x-end")) { this.end("The simulator has stopped"); return new Response(null, { status: 204 }); }
    const view = new DataView(body.buffer);
    for (let at = 0; at + 9 <= body.length;) {
      const length = view.getUint32(at + 5), socket = this.viewers.get(view.getUint32(at + 1)), kind = body[at];
      const data = body.subarray(at + 9, at += 9 + length);
      if (kind === DATA) try { socket?.send(data); } catch {}
      if (kind === CLOSE) socket?.close(4000, "Closed by the simulator");
    }
    // One request at a time waits for viewers. A newer one replaces it.
    this.waiting?.();
    const answer = new Promise((resolve) => {
      const done = () => { clearTimeout(timer); if (this.waiting === done) this.waiting = null; resolve(new Response(join(this.queue.splice(0)))); };
      const timer = setTimeout(done, HOLD);
      this.waiting = done;
    });
    if (this.queue.length) this.waiting();
    this.early.get(number + 1)?.(); this.early.delete(number + 1);
    return answer;
  }

  tell(kind, viewer, data = new Uint8Array()) {
    const part = new Uint8Array(9 + data.length), view = new DataView(part.buffer);
    part[0] = kind; view.setUint32(1, viewer); view.setUint32(5, data.length); part.set(data, 9);
    this.queue.push(part);
    this.waiting?.();
  }

  view() {
    const { 0: browser, 1: socket } = new WebSocketPair();
    socket.accept();
    socket.binaryType = "arraybuffer";
    const refuse = this.expected === null ? [4404, "Not live"] : this.viewers.size >= MAX_VIEWERS ? [4429, "Too many viewers"] : null;
    if (refuse) socket.close(...refuse);
    else {
      const viewer = this.next++;
      this.viewers.set(viewer, socket);
      const left = () => { if (this.viewers.get(viewer) === socket) { this.viewers.delete(viewer); this.tell(CLOSE, viewer); } };
      socket.addEventListener("message", ({ data }) => {
        if (typeof data === "string" || data.byteLength > 1 << 20 || this.queue.length > 5000) return socket.close(4400, "Not understood");
        this.tell(DATA, viewer, new Uint8Array(data));
      });
      socket.addEventListener("close", () => { left(); try { socket.close(); } catch {} });
      socket.addEventListener("error", left);
      this.tell(OPEN, viewer);
    }
    return new Response(null, { status: 101, webSocket: browser });
  }

  end(reason) {
    clearTimeout(this.gone);
    const sockets = [...this.viewers.values()];
    this.viewers.clear();
    this.expected = null;
    this.queue = [];
    this.waiting?.();
    for (const resolve of this.early.values()) resolve();
    this.early.clear();
    for (const socket of sockets) try { socket.close(4404, reason); } catch {}
  }
}

function join(parts) {
  const all = new Uint8Array(parts.reduce((sum, part) => sum + part.length, 0));
  let at = 0;
  for (const part of parts) { all.set(part, at); at += part.length; }
  return all;
}
