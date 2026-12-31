// Points of a GPX file, for follow_route.

export interface Route { points: string; /** Whether each point has its time as a third number. */ timed: boolean }

/** The first of these that the file has: a track, a route, or waypoints, as Xcode's own files use. */
const KINDS = ["trkpt", "rtept", "wpt"];

export function readGpx(text: string): Route {
  for (const kind of KINDS) {
    const all = [...text.matchAll(new RegExp(`<(?:\\w+:)?${kind}\\b([^>]*?)(?:/>|>([^]*?)</(?:\\w+:)?${kind}>)`, "g"))].map(([, attributes, inside]) => {
      const number = (name: string) => Number(new RegExp(`\\b${name}\\s*=\\s*["']([^"']*)["']`).exec(attributes!)?.[1] ?? NaN);
      const time = /<(?:\w+:)?time>\s*([^<]*?)\s*</.exec(inside ?? "")?.[1];
      return { latitude: number("lat"), longitude: number("lon"), time: time === undefined ? NaN : Date.parse(time) / 1000 };
    });
    if (!all.length) continue;
    if (all.some((p) => !Number.isFinite(p.latitude) || !Number.isFinite(p.longitude))) throw new Error(`A ${kind} of the GPX file has no lat or lon`);
    const start = all[0]!.time, timed = all.length > 1 && all.every((p, i) => Number.isFinite(p.time) && (i === 0 || p.time > all[i - 1]!.time));
    return { points: all.map((p) => `${p.latitude},${p.longitude}${timed ? `,${p.time - start}` : ""}`).join(" "), timed };
  }
  throw new Error("The GPX file has no trkpt, rtept or wpt");
}

/** The same points without their times. */
export const untimed = (route: Route): string => route.timed ? route.points.replace(/([^ ,]+,[^ ,]+),[^ ]+/g, "$1") : route.points;
