import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { after, before, test } from "node:test";
import { inflateSync } from "node:zlib";
import { perform } from "../src/actions.ts";
import type { Simulator } from "../src/simulator.ts";
import { findAll, coveredElements, outline } from "../src/tree.ts";
import { screen, startFake } from "./helpers.ts";

let sim: Simulator;
before(async () => { sim = await startFake(); });
after(() => sim.close());
const go = (action: string, input: object = {}) => screen(sim, action, input);

test("tap changes the app and returns the new screen", async () => {
  assert.match(await go("tap", { identifier: "item-0" }), /"Apples" #item-0 value="done"/);
  assert.match(await go("tap", { x: 200, y: 200 }), /"Apples" #item-0 value="not done"/);
});

test("a tap waits for the page transition it starts", async () => {
  assert.match(await go("tap", { label: "Settings" }), /button "Back" #back-button \[8, /);
  const back = await go("tap", { identifier: "back-button" });
  assert.match(back, /item-list \[0, /);
  assert.doesNotMatch(back, /back-button/);
});

test("frames takes pictures of what a tap starts, on one sheet", async () => {
  const { image, text } = await perform(sim, "tap", { label: "Settings", frames: 5, interval: 40 });
  assert.match(text!, /^5 pictures, 3 in a row, taken 0, .* ms after the finger lifted\n/);
  assert.match(text!, /#back-button/);
  const { width, height } = sim.state.device;
  assert.deepEqual([image!.readUInt32BE(16), image!.readUInt32BE(20)], [3 * width + 16, 2 * height + 8]);
  await go("tap", { identifier: "back-button" });
  assert.equal((await perform(sim, "tap", { identifier: "title" })).image, undefined);
  await assert.rejects(perform(sim, "tap", { identifier: "title", frames: 100 }), /frames/);
});

test("typing keeps accents, quotes and characters outside the basic plane", async () => {
  const value = 'Crème "brûlée" \\ 🍮';
  const text = await go("type_text", { value, identifier: "new-item-field", submit: true });
  assert.ok(text.includes(`${JSON.stringify(value)} #item-0`), text);
  assert.ok((await go("logs")).includes(`stdout: added item: ${value}`), "what an app prints appears at once");
  await go("type_text", { value: "abc", identifier: "new-item-field" });
  assert.match(await go("press_key", { key: "delete", count: 2 }), /#new-item-field value="a"/);
  await go("press_key", { key: "delete" });
});

test("a background task is started by its identifier", async () => {
  assert.match(await go("background_task", { identifier: "org.example.refresh" }), /\S/);
  await assert.rejects(go("background_task", {}), /identifier/);
});

test("typing without a focused field is an error", async () => {
  await go("tap", { identifier: "title" });
  await assert.rejects(go("type_text", { value: "x" }), /no text field has focus/);
});

test("scroll_to reaches rows that did not exist, and reports the end", async () => {
  assert.doesNotMatch(await go("tree"), /Yogurt/);
  assert.match(await go("scroll_to", { label: "Yogurt" }), /"Yogurt"/);
  await go("tap", { label: "Yogurt" });
  await assert.rejects(go("scroll_to", { label: "Unicorn" }), /Reached the end/);
  assert.match(await go("scroll_to", { label: "Apples", direction: "up" }), /"Apples"/);
});

test("the same swipe scrolls the same distance", async () => {
  const offset = async () => {
    await go("scroll_to", { identifier: "item-0", direction: "up" });
    for (let i = 0; i < 3; i++) await go("swipe", { direction: "down" });
    const text = await go("swipe", { direction: "up", distance: 0.2, duration: 400 });
    return Number(/#item-15 .*\[0, ([-\d.]+),/.exec(text)![1]);
  };
  const [a, b] = [await offset(), await offset()];
  assert.ok(Math.abs(a - b) < 12, `${a} and ${b}`);
  await go("scroll_to", { identifier: "item-0", direction: "up" });
});

test("unclear targets explain themselves", async () => {
  await assert.rejects(go("tap", { role: "genericElement" }), /elements match role="genericElement".*\n0: genericElement/);
  await assert.rejects(go("tap", { identifier: "nope" }), /No element matches identifier="nope"/);
  await assert.rejects(go("tap", { x: 500, y: 10 }), /outside the 402 x 874 screen/);
  await assert.rejects(go("tap", { identifer: "typo" }), /doesn't take identifer/);
  await assert.rejects(go("constructor"), /no action called/);
});

test("simulated services reach the app", async () => {
  assert.match(await go("send_push", { payload: { aps: { alert: { body: "Hello" } } } }), /notification "Hello"/);
  await go("tap", { label: "Settings" });
  await go("set_location", { latitude: 51.5, longitude: -0.12 });
  assert.match(await go("open_url", { url: "groceries://item/1" }), /value="51\.5000, -0\.1200"[^]*groceries:\/\/item\/1/);
  assert.match(await go("set_location", { heading: 90 }), /facing 90/);
  assert.match(await go("follow_route", { points: "1,2 1.5, -2" }), /1,2,nan 1\.5,-2,nan at 1\.4/);
  assert.match(await go("follow_route", { points: "1,2,30 1.5, -2, 40", speed: 3 }), /1,2,30 1\.5,-2,40 at 3/);
  await assert.rejects(go("set_location", { latitude: 1 }), /together/);
  await assert.rejects(go("follow_route", { points: "1,2" }), /two or more places/);
  await assert.rejects(go("follow_route", {}), /either points or gpx/);
  assert.equal((await sim.request("busy")).result, "");
  await go("set_appearance", { style: "dark" });
  assert.equal(sim.state.dark, true);
  await go("set_appearance", { style: "light" });
  await go("tap", { label: "Back" });
  await go("wait_for", { identifier: "push-banner", gone: true });
});

test("notifications are listed, delivered early and opened", async () => {
  assert.equal(await go("notifications"), 'Waiting:\n  tea  "Tea" "Tea is ready"  at 2030-01-01T09:00:00Z, repeats\nNone is in the list of those shown');
  await assert.rejects(go("notifications", { deliver: "nope" }), /No waiting notification has the identifier nope\nWaiting:\n {2}tea/);
  await assert.rejects(go("notifications", { button: "Stop" }), /need open/);
  assert.match(await go("notifications", { deliver: "tea" }), /notification "Tea is ready"/);
  assert.match(await go("notifications"), /^No notification waits\nShown:\n {2}tea .*actions: Stop$/);
  await go("wait_for", { identifier: "push-banner", gone: true });
});

test("shortcuts are listed and run", async () => {
  assert.match(await go("shortcuts"), /AddItem {2}"Add Item"\n {2}say: Add to Groceries\n {2}title: String, needed/);
  assert.match(await go("shortcut", { name: "Add Item", values: { title: 2 } }), /^It says: Added "2"\nIt returns: 2\n.*application/);
  await assert.rejects(go("shortcut", { name: "Add Item" }), /needs a value for "title"/);
});

test("the lock screen's buttons reach the app", async () => {
  assert.equal(await go("now_playing"), "Playing: Song, Singer, 1:05 of 3:10\nButtons: toggle");
  assert.match(await go("now_playing", { command: "toggle" }), /^Paused: Song/);
  await assert.rejects(go("now_playing", { command: "next" }), /doesn't listen to next. It listens to toggle/);
  await assert.rejects(go("now_playing", { command: "position" }), /needs value/);
});

test("a screen that is drawn again without a change is still there for a screenshot", async () => {
  const shot = async () => (await perform(sim, "screenshot", {})).image!;
  await go("tap", { label: "Settings" });
  await go("tap", { label: "Back" });
  for (let i = 0; i < 6; i++) await go("set_appearance", { style: "light" });
  const first = await shot();
  assert.ok(first.length > 5000, `${first.length} bytes, so nothing is on it`);
  for (let i = 0; i < 6; i++) await go("set_appearance", { style: "light" });
  assert.ok(first.equals(await shot()));
});

test("screenshots are valid PNGs of the settled screen, one pixel per point", async () => {
  const { image, settled } = await perform(sim, "screenshot", {});
  assert.equal(settled, true);
  assert.deepEqual([image!.readUInt32BE(16), image!.readUInt32BE(20)], [402, 874]);
  const data = image!.subarray(41, 41 + image!.readUInt32BE(33));
  const rows = inflateSync(data);
  assert.equal(rows.length, (402 * 3 + 1) * 874);
  const at = (x: number, y: number) => [...rows.subarray(y * 1207 + 1 + x * 3, y * 1207 + 4 + x * 3)];
  assert.deepEqual(at(5, 5), [0xf2, 0xf2, 0xf7]); // background: also proves red and blue are not swapped
  assert.deepEqual(at(332, 144), [0x00, 0x7a, 0xff]); // Add button
});

test("an app that never settles is reported, not an error", async () => {
  await go("tap", { label: "Settings" });
  const result = await perform(sim, "tap", { identifier: "spinner-switch", settle_timeout: 300 });
  assert.equal(result.settled, false);
  assert.match(result.text!, /#spinner-switch value="1"/);
  await perform(sim, "tap", { x: 200, y: 224 });
  await go("tap", { label: "Back" });
});

test("a crash gives the reason, and restart recovers", async () => {
  await go("tap", { label: "Settings" });
  await assert.rejects(go("tap", { identifier: "crash-button" }), /SIGABRT[^]*Fatal error: crash button tapped/);
  assert.equal(sim.state.status, "exited");
  await assert.rejects(go("tree"), /not running/);
  assert.match(await go("logs"), /stderr: Fatal error/);
  assert.match(await go("restart"), /"Groceries"/);
});

test("other device sizes work", async () => {
  const se = await startFake("iphone-se");
  try {
    assert.match(await screen(se, "tree"), /application "Groceries" \[0, 0, 375, 667\]/);
    assert.equal((await perform(se, "screenshot", { full_resolution: true })).image!.readUInt32BE(16), 750);
  } finally {
    await se.close();
  }
});

test("an app that cannot start says why", async () => {
  const { Simulator } = await import("../src/simulator.ts");
  const broken = new Simulator(["/nonexistent"], sim.state.device);
  await broken.start();
  await assert.rejects(broken.waitUntilRunning(), /could not start.*ENOENT/);
  await broken.close();
});

test("naming a button's title taps the button, and plain groups are left out", async () => {
  const { parseTree, outline } = await import("../src/tree.ts");
  const root = parseTree({
    role: "application", frame: [0, 0, 402, 874], children: [{ role: "group", frame: [0, 0, 402, 874], children: [
      { role: "button", label: "Settings", frame: [310, 72, 84, 44], children: [{ role: "staticText", label: "Settings", frame: [312, 80, 80, 20] }] },
    ] }],
  });
  assert.equal(outline(root), 'application [0, 0, 402, 874]\n  button "Settings" [310, 72, 84, 44]\n    staticText "Settings" [312, 80, 80, 20]');
  const real = sim.tree;
  sim.tree = async () => root;
  try {
    await go("tap", { label: "Settings" });
  } finally {
    sim.tree = real;
  }
  assert.match(await go("tap", { label: "Back" }), /#item-list/);
});

test("an app that only runs sideways gets a turned device", async () => {
  const { Simulator } = await import("../src/simulator.ts");
  const { devices } = await import("../src/devices.ts");
  const { fakeApp } = await import("./helpers.ts");
  const wide = new Simulator([fakeApp], devices["iphone-17"]!, false, { FAKE_LANDSCAPE: "1" });
  try {
    await wide.start();
    await wide.waitUntilRunning();
    const { width, height, safeLeft, safeTop } = wide.state.device;
    assert.deepEqual([width, height, safeLeft, safeTop], [874, 402, 62, 20]);
    assert.deepEqual([wide.framebuffer.width, wide.framebuffer.height], [2622, 1206]);
  } finally {
    await wide.close();
  }
});

test("the device turns while the app runs, also during a recording", async () => {
  const { startFake } = await import("./helpers.ts");
  const turning = await startFake();
  try {
    await turning.startRecording();
    await perform(turning, "rotate", { orientation: "landscape" });
    const { width, height, safeLeft } = turning.state.device;
    assert.deepEqual([width, height, safeLeft], [874, 402, 62]);
    assert.deepEqual([turning.framebuffer.width, turning.framebuffer.height], [2622, 1206]);
    assert.match(await screen(turning, "tree"), /\[0, 0, 874, 402\]/);
    assert.ok((await turning.stopRecording()).video.length > 1000);
    await perform(turning, "rotate", { orientation: "portrait" });
    assert.deepEqual([turning.framebuffer.width, turning.framebuffer.height], [1206, 2622]);
  } finally {
    await turning.close();
  }
});

test("an app can be left and opened again", async () => {
  const { startFake } = await import("./helpers.ts");
  const left = await startFake();
  try {
    await perform(left, "background", {});
    assert.equal(left.state.away, true);
    await assert.rejects(perform(left, "tap", { x: 10, y: 10 }), /in the background/);
    assert.ok((await perform(left, "screenshot", {})).image);
    await perform(left, "foreground", {});
    assert.match((await perform(left, "logs", {})).text!, /Now in the background[^]*Now in the foreground/);
    await perform(left, "background", {});
    await perform(left, "open_url", { url: "fake://item" });
    assert.equal(left.state.away, false);
    await perform(left, "background", {});
    await perform(left, "restart", {});
    assert.equal(left.state.away, false);
  } finally {
    await left.close();
  }
});

test("a folding iPhone opens and closes", async () => {
  const { startFake } = await import("./helpers.ts");
  const duo = await startFake("iphone-duo"), now = () => [duo.state.device.width, duo.state.device.height, duo.state.device.safeRight, duo.state.device.hinge];
  try {
    assert.deepEqual(now(), [951, 669, 84, 180]);
    await perform(duo, "fold", { angle: 120 });
    assert.deepEqual(now(), [951, 669, 84, 120]);
    await perform(duo, "rotate", { orientation: "portrait" });
    assert.deepEqual(now(), [669, 951, 0, 120]);
    await perform(duo, "fold", { angle: 0 });
    assert.deepEqual(now(), [466, 678, 84, 0]);
    assert.deepEqual([duo.framebuffer.width, duo.framebuffer.height], [1398, 2034]);
    await perform(duo, "fold", { angle: 180 });
    assert.deepEqual(now(), [951, 669, 84, 180]);
    await assert.rejects(perform(duo, "resize_window", { width: 400 }), /Only an iPad/);
  } finally {
    await duo.close();
  }
  const phone = await startFake();
  try {
    await assert.rejects(perform(phone, "fold", { angle: 0 }), /Only a folding iPhone/);
  } finally {
    await phone.close();
  }
});

test("an app on an iPad gets a narrower window and the whole screen again", async () => {
  const { startFake } = await import("./helpers.ts");
  const pad = await startFake("ipad-pro-11");
  try {
    await perform(pad, "resize_window", { width: 504 });
    assert.deepEqual([pad.state.device.width, pad.state.device.height, pad.state.device.screen], [504, 1210, { width: 834, height: 1210 }]);
    assert.deepEqual([pad.framebuffer.width, pad.framebuffer.height], [1008, 2420]);
    assert.match(await screen(pad, "tree"), /\[0, 0, 504, 1210\]/);
    await perform(pad, "resize_window", {});
    assert.deepEqual([pad.framebuffer.width, pad.state.device.screen], [1668, undefined]);
    await perform(pad, "resize_window", { width: 504 });
    await perform(pad, "rotate", { orientation: "landscape" });
    assert.deepEqual([pad.state.device.width, pad.state.device.screen], [1210, undefined]);
  } finally {
    await pad.close();
  }
  await assert.rejects(perform(sim, "resize_window", { width: 320 }), /Only an iPad/);
});

test("an app can ask to be turned before it has shown anything", async () => {
  const { startFake } = await import("./helpers.ts");
  const asking = await startFake("iphone-17", { FAKE_ASKS_TO_TURN: "1" });
  try {
    await asking.settle();
    assert.equal(asking.state.device.width, 874);
    assert.deepEqual([asking.framebuffer.width, asking.framebuffer.height], [2622, 1206]);
  } finally {
    await asking.close();
  }
});

test("an app that only runs upright does not turn", async () => {
  const { Simulator } = await import("../src/simulator.ts");
  const { devices } = await import("../src/devices.ts");
  const { fakeApp } = await import("./helpers.ts");
  const upright = new Simulator([fakeApp], devices["iphone-17"]!, false, { FAKE_UPRIGHT: "1" });
  try {
    await upright.start();
    await upright.waitUntilRunning();
    await assert.rejects(perform(upright, "rotate", { orientation: "landscape" }), /only runs upright/);
    assert.equal(upright.state.device.width, 402);
  } finally {
    await upright.close();
  }
});

test("a pinch is two fingers that end as far apart as asked", async () => {
  const fingers: Record<number, [number, number][]> = {};
  const note = ({ touchId, x, y }: { touchId: number; x: number; y: number }) => { (fingers[touchId] ??= []).push([x, y]); };
  sim.on("agentTouch", note);
  await perform(sim, "pinch", { x: 200, y: 400, scale: 2, rotation: 90, duration: 200 });
  sim.off("agentTouch", note);
  const [a, b] = Object.values(fingers) as [[number, number][], [number, number][]];
  const line = (i: number) => [a.at(i)![0] - b.at(i)![0], a.at(i)![1] - b.at(i)![1]] as const;
  const [start, end] = [line(0), line(-1)];
  assert.ok(Math.abs(Math.hypot(...end) / Math.hypot(...start) - 2) < 0.001);
  assert.ok(Math.abs(start[0] * end[0] + start[1] * end[1]) < 0.001, "turned by 90 degrees");
});

type Note = { touchId: number; phase: string; x: number; y: number; time: number };
async function touchesOf(action: string, input: object): Promise<Note[]> {
  const notes: Note[] = [], note = (touch: Note) => { notes.push(touch); };
  sim.on("agentTouch", note);
  try { await perform(sim, action, input); } finally { sim.off("agentTouch", note); }
  return notes;
}

test("drag rests first, moves evenly and ends where it should", async () => {
  const notes = await touchesOf("drag", { from: "100,300", to: "200,500", hold: 200, duration: 160 });
  const at = notes[0]!.time, moved = notes.filter((n) => n.phase === "moved");
  assert.ok(moved[0]!.time - at >= 200);
  assert.deepEqual([notes.at(-1)!.phase, notes.at(-1)!.x, notes.at(-1)!.y], ["ended", 200, 500]);
  assert.ok(notes.at(-1)!.time - at >= 200 + 160 + 300, "it rests before it lifts, for what is below to notice");
  assert.ok(moved.every((n) => Math.abs((n.y - 300) / 2 - (n.x - 100)) < 0.001), "a straight line");
  await assert.rejects(go("drag", { from: "100,300", to: "2000,500" }), /outside the/);
  await assert.rejects(go("drag", { from: "Nothing", to: "1,1" }), /No element matches label="Nothing"/);
});

test("draw lifts the finger between strokes", async () => {
  const notes = await touchesOf("draw", { points: "100,300 150,350 200,300; 100,400 200,400", duration: 100 });
  assert.deepEqual(notes.filter((n) => n.phase !== "moved").map((n) => [n.phase, n.x, n.y]),
    [["began", 100, 300], ["ended", 200, 300], ["began", 100, 400], ["ended", 200, 400]]);
  await assert.rejects(go("draw", { points: "100, 300" }), /without spaces/);
});

test("several fingers are down at the same time", async () => {
  const notes = await touchesOf("touches", { fingers: [{ at: "100,300", hold: 200 }, { at: [200, 300], start: 50, hold: 100 }] });
  assert.deepEqual(notes.filter((n) => n.phase !== "moved").map((n) => [n.touchId, n.phase]), [[0, "began"], [1, "began"], [1, "ended"], [0, "ended"]]);
});

test("answers can be short", async () => {
  await go("tap", { identifier: "title" });
  assert.equal(await go("tap", { identifier: "title", tree: "none" }), "Done");
  assert.equal(await go("tap", { identifier: "title", tree: "changes" }), "Nothing on the screen changed");
  const changed = await go("tap", { identifier: "item-1", tree: "changes" });
  assert.match(changed, /^- .*#item-1 .*$/m);
  assert.match(changed, /^\+ .*#item-1 .*$/m);
  assert.doesNotMatch(changed, /item-0/);
  await go("tap", { identifier: "item-1" });
});

test("steps run in turn and stop at the first that fails", async () => {
  const before = await go("tree");
  assert.equal(await go("steps", { steps: [{ action: "tap", identifier: "item-1" }, { wait: 20 }, { action: "tap", identifier: "item-1" }] }), before);
  await assert.rejects(go("steps", { steps: [{ action: "tap", label: "Nope" }, { action: "tap", identifier: "item-1" }] }), /^Error: Step 1 of 2 failed/);
  await assert.rejects(go("steps", { steps: [{ action: "steps", steps: [] }] }), /no action called steps/);
  assert.equal(await go("tree"), before);
});

test("an unknown input names the ones there are", async () => {
  await assert.rejects(go("wait_for", { label: "x", settle_timeout: 3 }), /wait_for doesn't take settle_timeout. It takes: identifier, label/);
  await assert.rejects(go("press_key", {}), /press_key needs key. It takes: key/);
});

test("restart refuses settings that aren't any", async () => {
  await assert.rejects(go("restart", { settings: "SIM_BIOMETRY=none foo" }), /"foo" is none/);
  await assert.rejects(go("restart", { settings: "PATH=/tmp" }), /"PATH=\/tmp" is none/);
  await assert.rejects(go("restart", { date: "tomorrow" }), /Write it as 2027-01-01/);
});

test("set_accessibility changes what is named and keeps the rest, also after a restart", async () => {
  const told = () => sim.logs.map((line) => line.text).filter((text) => text.startsWith("accessibility: ")).at(-1);
  await assert.rejects(go("set_accessibility", {}), /Say what to change/);
  await go("set_accessibility", { reduce_motion: true, increase_contrast: true });
  assert.equal(told(), "accessibility:  reduce_motion,increase_contrast");
  await go("set_accessibility", { text_size: "A1", increase_contrast: false });
  assert.equal(told(), "accessibility: UICTContentSizeCategoryAccessibilityM reduce_motion");
  await go("restart", {});
  await go("set_accessibility", { voice_over: true });
  assert.equal(told(), "accessibility:  reduce_motion,voice_over");
  await go("set_accessibility", { reduce_motion: false, voice_over: false });
});

test("tilt says how to get motion sensors", async () => {
  await assert.rejects(go("tilt", { left: 20 }), /restart settings="SIM_MOTION=0,-1,0"/);
  await go("restart", { settings: "SIM_MOTION=0,-1,0" });
  await go("tilt", { left: 20 });
});

test("a swipe can start at a point", async () => {
  const before = await go("tree");
  assert.notEqual(await go("swipe", { direction: "up", x: 200, y: 500, distance: 0.2, duration: 300 }), before);
  for (let i = 0; i < 3; i++) await go("swipe", { direction: "down", x: 200, y: 300 });
  await assert.rejects(go("swipe", { direction: "up", x: 200 }), /give both x and y/);
});

test("a wheel says what it shows", () => {
  const e = (role: string, more: object = {}) => ({ role, label: "", identifier: "", value: "", frame: [0, 0, 50, 50] as [number, number, number, number], children: [], ...more });
  const root = { ...e("application"), children: [e("pickerWheel", { value: "11", valueText: "December" })] };
  assert.match(outline(root), /pickerWheel value="11" shows="December"/);
  assert.equal(findAll(root, { text: "decem" }).length, 1);
});

test("a label also finds an empty field by its placeholder", () => {
  const e = (role: string, value: string) => ({ role, label: "", identifier: "", value, frame: [0, 0, 50, 50] as [number, number, number, number], children: [] });
  const root = { ...e("application", ""), children: [e("staticText", "Message"), e("textField", "Message")] };
  assert.deepEqual(findAll(root, { label: "Message" }).map((found) => found.role), ["textField"]);
});

test("what lies behind something open is listed last and can't be tapped", () => {
  const e = (label: string, more: object = {}) => ({ role: "button", label, identifier: "", value: "", frame: [0, 0, 50, 50] as [number, number, number, number], children: [], ...more });
  const root = e("app", { role: "application", children: [e("Page", { covered: true, children: [e("Save")] }), e("Save"), e("Cancel")] });
  assert.equal(outline(root).replace(/ \[.*?\]/g, ""), 'application "app"\n  button "Save"\n  button "Cancel"\nBehind that, out of reach until it is closed:\n  button "Page"\n    button "Save"');
  assert.equal(coveredElements(root).size, 2);
});

test("logs can be filtered, and repeated lines are counted", async () => {
  await go("type_text", { value: "Cocoa", identifier: "new-item-field", submit: true });
  assert.match(await go("logs", { text: "COCOA" }), /^\d+ stdout: added item: Cocoa$/);
  assert.doesNotMatch(await go("logs", { hide: "added item" }), /added item/);
  const line = { stream: "stdout" as const, text: "again" };
  const n = sim.logs.at(-1)!.n;
  sim.logs.push({ n: n + 1, ...line }, { n: n + 2, ...line }, { n: n + 3, ...line });
  assert.equal(await go("logs", { text: "again" }), `${n + 1} stdout: again (3 times)`);
});

test("an app without a folder of its own keeps running when asked to start fresh", async () => {
  await assert.rejects(go("restart", { fresh: true }), /no folder of its own/);
  assert.match(await go("tree"), /item-list/);
});

test("stopping an app that is crashing ends its crash reporter too", async () => {
  const { Simulator } = await import("../src/simulator.ts");
  const crashing = new Simulator(["bash", "-c", "(exec -a /usr/libexec/swift-backtrace sleep 41.7) & wait"], sim.state.device);
  const starting = crashing.start().catch(() => {});
  const reporters = () => spawnSync("pgrep", ["-f", "swift-backtrace 41.7"]).stdout.toString().trim();
  while (!reporters()) await new Promise((resolve) => setTimeout(resolve, 20));
  const before = Date.now();
  await crashing.close();
  await starting;
  assert.ok(Date.now() - before < 1500);
  assert.equal(reporters(), "");
});
