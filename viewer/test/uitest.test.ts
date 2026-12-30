import assert from "node:assert/strict";
import { after, before, test } from "node:test";
import { devices } from "../src/devices.ts";
import { Simulator } from "../src/simulator.ts";
import { answer, runTests } from "../src/uitest.ts";
import { fakeApp } from "./helpers.ts";

let sim: Simulator;
before(() => { sim = new Simulator([], devices["iphone-17"]!, false); });
after(() => sim.close());
async function ask(name: string, fields: object = {}): Promise<any> {
  const reply = await answer(sim, JSON.stringify({ do: name, ...fields }));
  if ("error" in reply) throw new Error(reply.error);
  return reply.ok;
}
const labels = (node: any): string[] => [node.label, ...(node.children ?? []).flatMap(labels)];

test("a test starts the app, touches it and reads its elements", async () => {
  assert.equal((await ask("launch", { command: [fakeApp], environment: {} })).status, "running");
  assert.ok(labels((await ask("tree", { settle: 2000 })).tree).includes("Apples"));
  const [x, y, width, height] = find((await ask("tree")).tree, "item-0").frame;
  const point = { id: 1, x: x + width / 2, y: y + height / 2 };
  await ask("touches", { touches: [{ ...point, phase: "began", at: 0 }, { ...point, phase: "ended", at: 50 }] });
  await ask("settle", { timeout: 2000 });
  assert.equal(find((await ask("tree")).tree, "item-0").value, "done");
});

test("starting it again gives a fresh app, and ending it is no failure", async () => {
  await ask("launch", { command: [fakeApp] });
  assert.notEqual(find((await ask("tree")).tree, "item-0").value, "done");
  await ask("terminate");
  assert.notEqual((await ask("state")).status, "running");
  await assert.rejects(ask("tree"));
  await ask("launch", { command: [fakeApp] });
});

test("a screenshot of a part has that part's size", async () => {
  const { png, scale } = await ask("screenshot", { rect: [10, 20, 100, 50] });
  const data = Buffer.from(png, "base64");
  assert.deepEqual([data.readUInt32BE(16), data.readUInt32BE(20)], [100 * scale, 50 * scale]);
  await assert.rejects(ask("screenshot", { rect: [5000, 0, 10, 10] }), /not on the screen/);
});

test("wrong requests get an answer that says so", async () => {
  await assert.rejects(ask("toString"), /no request called/);
  await assert.rejects(ask("settle"), /timeout/);
  assert.ok("error" in await answer(sim, "not JSON"));
});

test("the program finds the socket, and its exit code comes back", async () => {
  const program = `const s = require("net").connect(process.env.SIMVIEW_DRIVER);
    s.write('{"do":"state"}\\n'); s.on("data", (d) => process.exit(JSON.parse(d).ok.status === "running" ? 7 : 1));`;
  assert.equal(await runTests(sim, [process.execPath, "-e", program]), 7);
});

function find(node: any, identifier: string): any {
  if (node.identifier === identifier) return node;
  for (const child of node.children ?? []) { const found = find(child, identifier); if (found) return found; }
}
