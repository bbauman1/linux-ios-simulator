import assert from "node:assert/strict";
import { test } from "node:test";
import { readGpx, untimed } from "../src/gpx.ts";

test("a track with times keeps its pace", () => {
  const route = readGpx(`<gpx><wpt lat="9" lon="9"/><trk><trkseg>
    <trkpt lat="1.5" lon="-2"><ele>3</ele><time>2026-01-01T10:00:00Z</time></trkpt>
    <trkpt lon='-2.1' lat='1.6'><time>2026-01-01T10:00:20.5Z</time></trkpt></trkseg></trk></gpx>`);
  assert.deepEqual(route, { points: "1.5,-2,3,0 1.6,-2.1,nan,20.5", timed: true });
  assert.equal(untimed(route), "1.5,-2,3 1.6,-2.1,nan");
});
test("waypoints without times, and files without points", () => {
  assert.deepEqual(readGpx(`<gpx><wpt lat="1" lon="2"><name>A</name></wpt><wpt lat="3" lon="4"/></gpx>`), { points: "1,2,nan 3,4,nan", timed: false });
  assert.throws(() => readGpx("<gpx/>"), /no trkpt/);
  assert.throws(() => readGpx(`<gpx><wpt lat="1"/></gpx>`), /no lat or lon/);
});
