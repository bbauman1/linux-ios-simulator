import assert from "node:assert/strict";
import { mkdtempSync, readFileSync, rmSync, statSync } from "node:fs";
import { connect } from "node:net";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { once } from "node:events";
import { after, before, test } from "node:test";
import { promisify } from "node:util";
import { execFile } from "node:child_process";
import { fileURLToPath } from "node:url";
import { Client } from "@modelcontextprotocol/sdk/client/index.js";
import { StdioClientTransport } from "@modelcontextprotocol/sdk/client/stdio.js";
import { WebSocket } from "ws";
import { devices } from "../src/devices.ts";
import { type RunningServer, serve } from "../src/server.ts";
import { Simulator } from "../src/simulator.ts";
import { fakeApp, startFake } from "./helpers.ts";

const run = promisify(execFile);
let sim: Simulator;
let server: RunningServer;
before(async () => {
  sim = await startFake();
  server = await serve(sim);
});
after(async () => {
  await sim.close();
  await server.close();
});

const post = (action: string, body: string, token = server.token) =>
  fetch(`${server.url}/api/${action}`, { method: "POST", body, headers: { authorization: `Bearer ${token}` } });

test("the API needs the token", async () => {
  assert.equal((await post("tree", "{}", "wrong")).status, 401);
  assert.equal((await fetch(`${server.url}/api/tree`, { method: "POST" })).status, 401);
  const socket = new WebSocket(`${server.url.replace("http", "ws")}/live?token=wrong`);
  const [error] = await once(socket, "error");
  assert.match(error.message, /401/);
});

test("bad requests and failed actions have different statuses", async () => {
  assert.equal((await post("tree", "{")).status, 400);
  assert.equal((await post("tap", '{"nope":1}')).status, 400);
  assert.equal((await post("tap", '{"label":"Nope"}')).status, 409);
  assert.equal((await post("tree", "{}")).status, 200);
});

test("the server only serves the viewer's own files", async () => {
  assert.equal((await fetch(`${server.url}/`)).status, 200);
  assert.equal((await fetch(`${server.url}/../package.json`)).status, 404);
});

test("bad data from an app stops it, not the server", async () => {
  const waiting = new Simulator([], devices["iphone-se"]!);
  await waiting.start();
  const app = connect(waiting.socketPath);
  await once(app, "connect");
  app.write(Buffer.from([4, 0, 0, 0, 0, 0, 0, 0, 1, 2, 3, 4]));
  await once(app, "close");
  await assert.rejects(waiting.waitUntilRunning(), /disconnected/);
  await waiting.close();
});

test("the command line runs an app in the background and records it", async () => {
  const home = mkdtempSync(join(tmpdir(), "simview-test-"));
  const simview = (...args: string[]) => run(process.execPath, [fileURLToPath(new URL("../bin/simview", import.meta.url)), ...args],
    { env: { ...process.env, SIMVIEW_HOME: home } });
  try {
    assert.match((await simview("run", "--background", "--", fakeApp)).stdout, /Viewer: http/);
    await assert.rejects(simview("run", "--background", "--", fakeApp, "another-app"), /already running another app/);
    await simview("run", "--background", "--session", "ids", "--id", "one", "--", fakeApp, "first");
    assert.match((await simview("run", "--background", "--session", "ids", "--id", "one", "--", fakeApp, "second")).stdout, /Viewer: http/);
    await assert.rejects(simview("run", "--background", "--session", "ids", "--id", "two", "--", fakeApp), /already running another app/);
    await simview("stop", "--session", "ids");
    await assert.rejects(simview("stop_recording"), /start_recording first/);
    const sheet = join(home, "sheet.png");
    assert.match((await simview("tap", "x=5", "y=5", "frames=2", "interval=20", `out=${sheet}`)).stdout, /sheet.png\n2 pictures, /);
    assert.equal(readFileSync(sheet).toString("latin1", 1, 4), "PNG");
    await simview("start_recording");
    await simview("tap", "label=Settings");
    const file = join(home, "demo.mp4");
    assert.equal((await simview("stop_recording", `out=${file}`)).stdout.trim(), file);
    const { stdout } = await run("ffprobe", ["-v", "error", "-count_frames", "-show_entries", "stream=width,height,codec_name,nb_read_frames", "-of", "json", file]);
    const [video] = JSON.parse(stdout).streams;
    assert.deepEqual([video.codec_name, video.width, video.height], ["h264", 602, 1310]);
    // Only new pictures, those of the page sliding in.
    assert.ok(Number(video.nb_read_frames) > 8, `${video.nb_read_frames} frames`);
    assert.match((await simview("help", "tap")).stdout, /identifier=<string>/);
    assert.match((await simview("stop")).stdout, /Stopped/);
    await assert.rejects(simview("tree"), /No app is running/);
    await assert.rejects(simview("run", "--background", "--", "/bin/false"), /exited with code 1/);
    await assert.rejects(simview("tree"), /No app is running/);
  } finally {
    await simview("stop").catch(() => {});
    rmSync(home, { recursive: true, force: true });
  }
});

test("MCP tools start and drive an app", async () => {
  const home = mkdtempSync(join(tmpdir(), "simview-test-"));
  const client = new Client({ name: "test", version: "1" });
  try {
    await client.connect(new StdioClientTransport({
      command: process.execPath,
      args: [fileURLToPath(new URL("../bin/simview", import.meta.url)), "mcp", "--", fakeApp],
      env: { ...process.env as Record<string, string>, SIMVIEW_HOME: home },
    }));
    assert.equal(statSync(join(home, "default.json")).mode & 0o777, 0o600);
    const { tools } = await client.listTools();
    assert.ok(tools.some((t) => t.name === "tap" && t.inputSchema.properties?.identifier));
    const content = async (name: string, args: Record<string, unknown> = {}) =>
      (await client.callTool({ name, arguments: args })) as { isError?: boolean; content: any[] };
    assert.match((await content("tap", { label: "Bread" })).content[0].text, /"Bread" #item-2 value="done"/);
    assert.equal((await content("screenshot")).content[0].type, "image");
    assert.match((await content("status")).content[0].text, /"viewer":"http/);
    const failed = await content("tap", { label: "Nope" });
    assert.equal(failed.isError, true);
    assert.match(failed.content[0].text, /No element matches/);
  } finally {
    await client.close();
    rmSync(home, { recursive: true, force: true });
  }
});
