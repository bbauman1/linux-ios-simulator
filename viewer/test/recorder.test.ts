// The times that pictures get in a recording.
import assert from "node:assert/strict";
import { test } from "node:test";
import { showTime } from "../src/recorder.ts";

const beat = 1000 / 60;
const shown = (times: number[]) => { let last = -beat; return times.map((time) => last = showTime(time, last)); };

test("pictures that arrive unevenly are shown evenly", () => {
  // One a beat, each up to 9 ms late.
  const late = [0, 9, 2, 7, 0, 5, 8, 1, 9, 3, 0, 6];
  const times = shown(late.map((ms, i) => i * beat + ms));
  // From the second one on, which was the latest, all are one beat apart.
  for (let i = 2; i < times.length; i++) assert.ok(Math.abs(times[i]! - times[i - 1]! - beat) < 1e-6, `${i}: ${times[i]! - times[i - 1]!}`);
});

test("a picture waits for one beat at most, and none passes another", () => {
  const arrived = [0, 1, 2, 3, 4, 100, 100.5, 101, 300];
  const times = shown(arrived);
  times.forEach((time, i) => {
    assert.ok(time >= arrived[i]! && time <= arrived[i]! + beat + 1e-6);
    assert.ok(i === 0 || time > times[i - 1]!);
  });
  assert.equal(times.at(-1), 300, "after a pause it is shown at once");
});
