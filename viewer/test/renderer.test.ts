// The real renderer through the whole link. Skipped until build/render-app is built.
import assert from "node:assert/strict";
import { existsSync } from "node:fs";
import { test } from "node:test";
import { fileURLToPath } from "node:url";
import { inflateSync } from "node:zlib";
import { perform } from "../src/actions.ts";
import { devices } from "../src/devices.ts";
import { Simulator } from "../src/simulator.ts";

const app = fileURLToPath(new URL("../build/render-app", import.meta.url));

test("frames and spring animations from the real renderer", { skip: existsSync(app) ? false : "render-app is not built" }, async () => {
  const sim = new Simulator([app], devices["iphone-17"]!);
  try {
    await sim.start();
    await sim.waitUntilRunning();
    const pixel = async (x: number, y: number) => {
      const { image, settled } = await perform(sim, "screenshot", {});
      assert.equal(settled, true);
      const rows = inflateSync(image!.subarray(41, 41 + image!.readUInt32BE(33)));
      return [...rows.subarray(y * 1207 + 1 + x * 3, y * 1207 + 4 + x * 3)];
    };
    const isCard = ([r, , b]: number[]) => b! > 190 && r! < 110;
    assert.ok(isCard(await pixel(201, 240)));
    let frames = 0;
    sim.on("frame", () => frames++);
    const { text } = await perform(sim, "tap", { identifier: "card" });
    assert.match(text!, /"Moved"/);
    assert.ok(frames > 10, `only ${frames} frames`);
    assert.ok(!isCard(await pixel(201, 240)), "the card left its old place");
    assert.ok(isCard(await pixel(201, 734)), "the card is where the tree says");
  } finally {
    await sim.close();
  }
});
