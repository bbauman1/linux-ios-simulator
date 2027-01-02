import assert from "node:assert/strict";
import { connect, createServer, type AddressInfo } from "node:net";
import { test } from "node:test";
import { NetworkWatch } from "../src/network.ts";

test("passes connections on to the proxy, and tells which address it refuses", async () => {
  const heads: string[] = [];
  const proxy = createServer((socket) => socket.once("data", (data) => {
    heads.push(data.toString());
    if (data.toString().startsWith("CONNECT no.test")) return socket.end("HTTP/1.1 403 Forbidden\r\n\r\n");
    socket.write("HTTP/1.1 200 OK\r\n\r\n");
    socket.on("data", (more) => socket.end(`echo ${more}`));
  }));
  await new Promise<void>((resolve) => proxy.listen(0, "127.0.0.1", resolve));
  const refused: string[] = [];
  const watch = (await NetworkWatch.start(`http://me:secret@127.0.0.1:${(proxy.address() as AddressInfo).port}`, (host, status) => refused.push(`${host} ${status}`)))!;
  assert.match(watch.address, /^http:\/\/me:secret@127\.0\.0\.1:\d+$/);
  const ask = (host: string) => new Promise<string>((resolve, reject) => {
    const socket = connect(Number(new URL(watch.address).port), "127.0.0.1"); let got = "", said = false;
    socket.write(`CONNECT ${host}:443 HTTP/1.1\r\n\r\n`);
    socket.on("data", (data) => { got += data; if (!said && got.includes(" 200 ")) { said = true; socket.write("HTTP/1.1 403 is the app's own text"); } });
    socket.on("end", () => { socket.end(); resolve(got); }).on("error", reject);
  });
  assert.equal(await ask("yes.test"), "HTTP/1.1 200 OK\r\n\r\necho HTTP/1.1 403 is the app's own text");
  assert.match(await ask("no.test"), / 403 /);
  assert.deepEqual(refused, ["no.test 403"]);
  assert.equal(heads[0], "CONNECT yes.test:443 HTTP/1.1\r\n\r\n");
  watch.close(); proxy.close();
});

test("leaves other kinds of proxies alone", async () => {
  assert.equal(await NetworkWatch.start("socks5://127.0.0.1:1", () => {}), null);
});
