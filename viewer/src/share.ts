// A live view for browsers elsewhere, from a machine that only makes outgoing web requests, such as a cloud session.
// It goes through a relay (../relay), which passes on what it can't read: see worker.js there.
import { createCipheriv, createDecipheriv, hkdfSync, randomBytes } from "node:crypto";
import { EventEmitter } from "node:events";
import { readFile } from "node:fs/promises";
import * as http from "node:http";
import * as https from "node:https";
import { setTimeout as sleep } from "node:timers/promises";
import { actions, perform } from "./actions.ts";
import { connectViewer, type ViewerClient } from "./server.ts";
import type { Simulator } from "./simulator.ts";

const OPEN = 0, DATA = 1, CLOSE = 2;
/** What the first byte of a decrypted message to a viewer says it is. */
const TEXT = 0, BINARY = 1, CONTROL = 2;
/** Pause between requests, in ms, to spare the relay's daily allowance. */
const PAUSE = 40;

export interface Share { url: string; control: boolean; stop(): Promise<void> }

class Viewer extends EventEmitter implements ViewerClient {
  readonly OPEN = 1;
  readyState = 1;
  private keys: { up: Buffer; down: Buffer } | undefined;
  private received = 0;
  private sent = 0;

  private secret: Buffer;
  private pass: (kind: number, data?: Buffer) => void;

  constructor(secret: Buffer, pass: (kind: number, data?: Buffer) => void) { super(); this.secret = secret; this.pass = pass; }

  send(data: string | Buffer): void {
    this.seal(typeof data === "string" ? TEXT : BINARY, Buffer.from(data as string));
  }
  control(message: object): void { this.seal(CONTROL, Buffer.from(JSON.stringify(message))); }

  private seal(kind: number, data: Buffer): void {
    if (!this.keys || this.readyState !== 1) return;
    const cipher = createCipheriv("aes-256-gcm", this.keys.down, nonce(this.sent++));
    this.pass(DATA, Buffer.concat([cipher.update(Buffer.from([kind])), cipher.update(data), cipher.final(), cipher.getAuthTag()]));
  }

  /** The first message holds the viewer's random number, and later ones are encrypted. */
  receive(data: Buffer): string | null {
    if (!this.keys) {
      if (data.length !== 16) throw new Error("Not a viewer");
      const mine = randomBytes(16), salt = Buffer.concat([data, mine]);
      const key = (info: string) => Buffer.from(hkdfSync("sha256", this.secret, salt, info, 32));
      this.keys = { up: key("tapsim to simulator"), down: key("tapsim to viewer") };
      this.pass(DATA, mine);
      return null;
    }
    const decipher = createDecipheriv("aes-256-gcm", this.keys.up, nonce(this.received++));
    decipher.setAuthTag(data.subarray(-16));
    return Buffer.concat([decipher.update(data.subarray(0, -16)), decipher.final()]).toString();
  }

  terminate(): void {
    if (this.readyState !== 1) return;
    this.pass(CLOSE);
    this.closed();
  }
  closed(): void {
    if (this.readyState !== 1) return;
    this.readyState = 3;
    this.emit("close");
  }
}

function nonce(n: number): Buffer {
  const iv = Buffer.alloc(12);
  iv.writeUInt32BE(n, 8);
  return iv;
}

function checkRelay(relay: string): string {
  let url: URL;
  try { url = new URL(relay); } catch { throw new Error(`The relay's address is not a web address: ${relay}`); }
  const local = ["localhost", "127.0.0.1"].includes(url.hostname);
  if (url.protocol !== "https:" && !(local && url.protocol === "http:")) throw new Error("The relay's address must start with https://");
  return url.origin;
}

/** fetch() only follows the proxy settings of the machine when all of Node does, and then local requests do too. */
function send(url: string, agent: http.Agent, body: Buffer, options: { headers: Record<string, string>; signal: AbortSignal }): Promise<{ status: number; data: Buffer }> {
  return new Promise((resolve, reject) => {
    const request = (url.startsWith("https:") ? https : http).request(url, { method: "POST", agent, signal: options.signal, headers: { ...options.headers, "content-length": body.length } }, (response) => {
      const parts: Buffer[] = [];
      response.on("data", (part: Buffer) => parts.push(part)).on("error", reject)
        .on("end", () => resolve({ status: response.statusCode ?? 0, data: Buffer.concat(parts) }));
    });
    request.on("error", reject).end(body);
  });
}

/** Resolves once the relay has answered, so that a link is only given out if it works. */
export async function share(sim: Simulator, options: { relay: string; key?: string; control?: boolean }): Promise<Share> {
  const origin = checkRelay(options.relay), control = options.control ?? false;
  const room = randomBytes(16).toString("base64url"), secret = randomBytes(32);
  const viewers = new Map<number, Viewer>();
  let outgoing: Buffer[] = [], number = 0, stopped = false, waiting = 0;
  let wake = () => {};
  const abort = new AbortController();
  // proxyEnv: Node 22.21 and later. Older versions connect directly.
  const settings = { keepAlive: true, proxyEnv: process.env } as http.AgentOptions;
  const agent = origin.startsWith("https:") ? new https.Agent(settings) : new http.Agent({ keepAlive: true });

  const pass = (viewer: number) => (kind: number, data: Buffer = Buffer.alloc(0)) => {
    const head = Buffer.alloc(9);
    head[0] = kind; head.writeUInt32BE(viewer, 1); head.writeUInt32BE(data.length, 5);
    outgoing.push(head, data);
    wake();
  };

  const post = async (body: Buffer, last = false): Promise<Buffer> => {
    const { status, data } = await send(`${origin}/host/${room}`, agent, body, {
      headers: { "x-number": String(number++), ...(options.key ? { authorization: `Bearer ${options.key}` } : {}), ...(last ? { "x-end": "1" } : {}) },
      signal: last ? AbortSignal.timeout(3000) : AbortSignal.any([abort.signal, AbortSignal.timeout(45_000)]),
    });
    if (status < 200 || status > 299) throw Object.assign(new Error(`The relay at ${origin} answered ${status}: ${data.toString().slice(0, 200)}`), { status });
    return data;
  };

  const begin = async (viewer: Viewer) => {
    const [html, css, js] = await Promise.all(["index.html", "style.css", "viewer.js"].map((name) => readFile(new URL(`../web/${name}`, import.meta.url), "utf8")));
    viewer.control({ type: "page", control, html, css, js });
    connectViewer(sim, viewer, { control });
  };

  const message = (viewer: Viewer, text: string) => {
    const { type, id, name, input } = JSON.parse(text);
    if (type === "hello") void begin(viewer).catch(() => viewer.terminate());
    else if (type !== "call") viewer.emit("message", text);
    else void (async () => {
      if (!Object.hasOwn(actions, name)) throw new Error("Unknown action");
      if (name !== "tree" && !control) throw new Error("This link is for watching only");
      const { image, video, ...result } = await perform(sim, name, input);
      if (image || video) throw new Error("Files are not sent through a link");
      viewer.control({ type: "result", id, result });
    })().catch((error: Error) => viewer.control({ type: "result", id, error: error.message }));
  };

  const read = (data: Buffer) => {
    for (let at = 0; at + 9 <= data.length;) {
      const kind = data[at], id = data.readUInt32BE(at + 1), length = data.readUInt32BE(at + 5);
      const body = data.subarray(at + 9, at += 9 + length);
      if (kind === OPEN) viewers.set(id, new Viewer(secret, pass(id)));
      const viewer = viewers.get(id);
      if (kind === CLOSE) { viewers.delete(id); viewer?.closed(); }
      if (kind !== DATA || !viewer || viewer.readyState !== 1) continue;
      try {
        const text = viewer.receive(body);
        if (text !== null) message(viewer, text);
      } catch { viewer.terminate(); } // a wrong key, or something changed on the way
    }
  };

  const restart = () => {
    for (const viewer of viewers.values()) viewer.closed();
    viewers.clear(); outgoing = []; number = 0;
  };

  // The first request proves the address and the key. With number 0 it opens the room, and x-end closes it again.
  try { await post(Buffer.alloc(0), true); } catch (error) {
    const { status, message: text } = error as Error & { status?: number };
    if (status === 401) throw new Error("The relay did not accept the key. TAPSIM_RELAY_KEY must be the RELAY_KEY that the relay was set up with");
    throw new Error(status ? text : `Can't reach the relay at ${origin} (${text}). In a cloud session, its address must be in the environment's allowed domains`);
  }
  number = 0;

  // A request carries what is new to the viewers, and its answer waits for something from them. When there is more to
  // send meanwhile, a second request goes out, and the relay answers the first one at once.
  const loop = (async () => {
    let failures = 0;
    const running = new Set<Promise<void>>();
    let failed = false, answered: Promise<void> = Promise.resolve();
    while (!stopped) {
      if (failed) {
        await Promise.allSettled(running);
        restart(); failed = false;
        await sleep(Math.min(500 * 2 ** failures++, 15_000), undefined, { signal: abort.signal }).catch(() => {});
        continue;
      }
      if (waiting === 0 || (outgoing.length && waiting < 2)) {
        waiting++;
        const body = Buffer.concat(outgoing.splice(0));
        // Answers can overtake each other, and are read in the order of their requests.
        const answer = post(body), before = answered;
        answered = answer.then(async (data) => { await before; if (!failed) { failures = 0; read(data); } }).catch(() => { failed = true; });
        const request = answered
          .finally(() => { waiting--; running.delete(request); wake(); });
        running.add(request);
        await sleep(PAUSE);
      } else await new Promise<void>((resolve) => { wake = resolve; });
    }
  })();

  return {
    url: `${origin}/live/${room}#key=${secret.toString("base64url")}`,
    control,
    stop: async () => {
      if (stopped) return;
      stopped = true;
      for (const viewer of viewers.values()) viewer.closed();
      const last = post(Buffer.alloc(0), true).catch(() => {});
      await last;
      abort.abort(); wake();
      await loop;
      agent.destroy();
    },
  };
}
