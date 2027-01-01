// Where a machine reaches the internet through a proxy, as in cloud sessions, the proxy can refuse an address. The app then only sees a
// failed connection. This passes everything on to that proxy unread, and tells of the addresses that it refuses.
import { createServer, connect, type Server, type Socket } from "node:net";

const LONGEST_HEAD = 64 * 1024;

export class NetworkWatch {
  #server: Server;
  #sockets = new Set<Socket>();
  /** What the app gets as its proxy. */
  readonly address: string;

  private constructor(server: Server, port: number, to: URL) {
    this.#server = server;
    const account = to.username ? `${to.username}${to.password && `:${to.password}`}@` : "";
    this.address = `http://${account}127.0.0.1:${port}`;
  }

  /** `refused` hears of a host and the answer's number. Null for a proxy that isn't plain HTTP, which stays as it is. */
  static async start(proxy: string, refused: (host: string, status: number) => void): Promise<NetworkWatch | null> {
    let to: URL;
    try { to = new URL(proxy.includes("://") ? proxy : `http://${proxy}`); } catch { return null; }
    if (to.protocol !== "http:" || !to.hostname) return null;
    const sockets = new Set<Socket>();
    const keep = (socket: Socket) => { sockets.add(socket); socket.once("close", () => sockets.delete(socket)); };
    const server = createServer({ allowHalfOpen: true }, (app) => {
      const out = connect({ host: to.hostname.replace(/^\[|\]$/g, ""), port: Number(to.port || 80), allowHalfOpen: true });
      keep(app); keep(out);
      const end = () => { app.destroy(); out.destroy(); };
      app.on("error", end); out.on("error", end);
      let asked = Buffer.alloc(0);
      const ask = (data: Buffer) => {
        asked = Buffer.concat([asked, data]);
        if (asked.includes("\r\n\r\n") || asked.length > LONGEST_HEAD) app.off("data", ask);
      };
      app.on("data", ask);
      out.once("data", (data: Buffer) => {
        const host = /^CONNECT (\S+?)(?::\d+)? HTTP/.exec(asked.toString("latin1"))?.[1];
        const status = Number(/^HTTP\/1\.\d (\d{3})/.exec(data.subarray(0, 20).toString("latin1"))?.[1]);
        if (host && status >= 400) refused(host, status);
      });
      app.pipe(out); out.pipe(app);
    });
    await new Promise<void>((resolve, reject) => server.once("error", reject).listen(0, "127.0.0.1", resolve));
    const watch = new NetworkWatch(server, (server.address() as { port: number }).port, to);
    watch.#sockets = sockets;
    return watch;
  }

  close(): void {
    this.#server.close();
    for (const socket of this.#sockets) socket.destroy();
  }
}
