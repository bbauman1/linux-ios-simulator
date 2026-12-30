#!/usr/bin/env python3
"""Makes Sources/_MapData/world.bin, the world map that is built in, and places.bin, the cities that searches know.

usage: python3 -I scripts/make-world.py <folder with Natural Earth's .geojson files> <GeoNames cities15000.json, as in the geonamescache package> <output folder>

Natural Earth (public domain): https://github.com/nvkelso/natural-earth-vector, folder geojson.
GeoNames (CC BY 4.0): https://www.geonames.org, through https://pypi.org/project/geonamescache.
The format is the one of Sources/_MapData/Tile.swift. The numbers of the kinds are the ones of `Kind` there.
"""
import collections, json, math, os, struct, sys, zlib

natural, geonames, out = sys.argv[1:4]
LAND, URBAN, ICE, WATER = 1, 2, 9, 17
RIVER, SECONDARY, PRIMARY, TRUNK, MOTORWAY, STATE_LINE, COUNTRY_LINE = 40, 49, 50, 51, 52, 53, 54
COUNTRY, STATE, OCEAN, COUNTRY_AREA = 80, 81, 86, 100
EXTENT = 8192


def load(name):
    with open(os.path.join(natural, name + ".geojson")) as f:
        return [(x["properties"], x["geometry"]) for x in json.load(f)["features"] if x["geometry"]]


def project(p):  # to 0...1, as map points
    s = math.sin(math.radians(min(max(p[1], -85.0511), 85.0511)))
    return ((p[0] + 180) / 360, 0.5 - math.log((1 + s) / (1 - s)) / (4 * math.pi))


def parts(geometry):  # every ring or line, projected; a list for each polygon or line
    kind, c = geometry["type"], geometry["coordinates"]
    if kind == "Polygon": c = [c]
    elif kind == "LineString": c = [[c]]
    elif kind == "MultiLineString": c = [[line] for line in c]
    return [[[project(p) for p in ring] for ring in shape if ring] for shape in c]


def shapes(geometry): return [geometry["coordinates"]] if geometry["type"] == "Polygon" else geometry["coordinates"]


# English names, where Natural Earth has others
REGIONS = {"Lombardia": "Lombardy", "Piemonte": "Piedmont", "Sardegna": "Sardinia", "Toscana": "Tuscany", "Valle d'Aosta": "Aosta Valley", "Trentino-Alto Adige": "Trentino-South Tyrol",
           "Andalucía": "Andalusia", "Canary Is.": "Canary Islands", "Castilla y León": "Castile and León", "Cataluña": "Catalonia", "Foral de Navarra": "Navarre", "Islas Baleares": "Balearic Islands",
           "País Vasco": "Basque Country", "Valenciana": "Valencian Community", "Bretagne": "Brittany", "Normandie": "Normandy", "Corse": "Corsica", "Guyane française": "French Guiana",
           "Provence-Alpes-Côte-d'Azur": "Provence-Alpes-Côte d'Azur", "Capital Region": "Brussels", "Flemish": "Flanders", "Walloon": "Wallonia"}


def region_at(lon, lat, code):  # the region around a place, or the nearest one of the country, for towns on the coast
    best, near = ("", ""), 0.5
    for country, name, short, rings in regions.get((math.floor(lon), math.floor(lat)), []):
        if country != code and country != "-1": continue
        inside = False
        for ring in rings:
            for (ax, ay), (bx, by) in zip(ring, ring[1:]):
                if (ay > lat) != (by > lat) and lon < (bx - ax) * (lat - ay) / (by - ay) + ax: inside = not inside
        if inside: return name, short
        d = min(math.hypot(x - lon, y - lat) for ring in rings for x, y in ring)
        if d < near: best, near = (name, short), d
    return best


def simplify(points, tolerance):  # Douglas-Peucker
    if len(points) < 3: return points
    keep, stack = [False] * len(points), [(0, len(points) - 1)]
    keep[0] = keep[-1] = True
    while stack:
        a, b = stack.pop()
        (ax, ay), (bx, by) = points[a], points[b]
        dx, dy = bx - ax, by - ay
        length, worst, at = math.hypot(dx, dy), 0, 0
        for i in range(a + 1, b):
            px, py = points[i][0] - ax, points[i][1] - ay
            d = abs(px * dy - py * dx) / length if length > 1e-12 else math.hypot(px, py)
            if d > worst: worst, at = d, i
        if worst > tolerance:
            keep[at] = True
            stack += [(a, at), (at, b)]
    return [p for p, k in zip(points, keep) if k]


def cut(points, axis, limit, above):  # Sutherland-Hodgman against one side
    result = []
    inside = (lambda p: p[axis] >= limit) if above else (lambda p: p[axis] <= limit)
    for i, b in enumerate(points):
        a = points[i - 1]
        if inside(a) != inside(b):
            t = (limit - a[axis]) / (b[axis] - a[axis])
            result.append((a[0] + t * (b[0] - a[0]), a[1] + t * (b[1] - a[1])))
        if inside(b): result.append(b)
    return result


def clip_line(points, box):  # Liang-Barsky, segment by segment
    lines, line = [], []
    for a, b in zip(points, points[1:]):
        t0, t1, dx, dy = 0.0, 1.0, b[0] - a[0], b[1] - a[1]
        for p, q in ((-dx, a[0] - box[0]), (dx, box[2] - a[0]), (-dy, a[1] - box[1]), (dy, box[3] - a[1])):
            if p == 0:
                if q < 0: t0 = 2
            elif p < 0: t0 = max(t0, q / p)
            else: t1 = min(t1, q / p)
        if t0 > t1:
            if line: lines.append(line)
            line = []
            continue
        start, end = (a[0] + t0 * dx, a[1] + t0 * dy), (a[0] + t1 * dx, a[1] + t1 * dy)
        if not line: line = [start]
        line.append(end)
        if t1 < 1: lines.append(line); line = []
    if line: lines.append(line)
    return lines


def varint(n):
    out = bytearray()
    while n > 127: out.append(n & 127 | 128); n >>= 7
    out.append(n)
    return bytes(out)


zigzag = lambda n: varint(n << 1 if n >= 0 else (-n << 1) - 1)


class Level:
    """Every feature, cut into the tiles of one zoom level."""
    def __init__(self, zoom):
        self.zoom, self.tiles = zoom, collections.defaultdict(list)

    def boxes(self, points):
        n, edge = 1 << self.zoom, 1 / 128
        xs, ys = [p[0] * n for p in points], [p[1] * n for p in points]
        for x in range(max(0, math.floor(min(xs) - edge)), min(n - 1, math.floor(max(xs) + edge)) + 1):
            for y in range(max(0, math.floor(min(ys) - edge)), min(n - 1, math.floor(max(ys) + edge)) + 1):
                yield x, y, ((x - edge) / n, (y - edge) / n, (x + 1 + edge) / n, (y + 1 + edge) / n)

    def add(self, kind, shape, rank=0, name="", extra="", area=False, tolerance=None):
        tolerance = (1.3 / EXTENT / (1 << self.zoom)) if tolerance is None else tolerance
        found = collections.defaultdict(list)
        for ring in shape:
            ring = simplify(ring, tolerance)
            if len(ring) < (4 if area else 2): continue
            for x, y, box in self.boxes(ring):
                if area:
                    cell = ring[:-1]
                    for axis, limit, above in ((0, box[0], True), (0, box[2], False), (1, box[1], True), (1, box[3], False)): cell = cut(cell, axis, limit, above)
                    if len(cell) > 2: found[x, y].append(cell)
                else: found[x, y] += clip_line(ring, box)
        for key, rings in found.items(): self.tiles[key].append((kind, rank, name, extra, rings))

    def point(self, kind, place, rank, name, extra=""):
        n = 1 << self.zoom
        self.tiles[min(n - 1, int(place[0] * n)), min(n - 1, int(place[1] * n))].append((kind, rank, name, extra, [[place]]))

    def encoded(self):
        for (x, y), features in sorted(self.tiles.items()):
            yield self.zoom, x, y, encode(features, self.zoom, x, y)


def encode(features, zoom, x, y):
    names, order, body, n = {"": 0}, [""], bytearray(), (1 << zoom) * EXTENT
    def index(text):
        if text not in names: names[text] = len(order); order.append(text)
        return names[text]
    count = 0
    for kind, rank, name, extra, rings in sorted(features, key=lambda f: f[:2]):
        lines = []
        for ring in rings:
            points = []
            for px, py in ring:
                q = (round(px * n) - x * EXTENT, round(py * n) - y * EXTENT)
                if not points or points[-1] != q: points.append(q)
            if len(points) >= (3 if kind < 40 or kind == COUNTRY_AREA else 1 if kind >= 80 else 2): lines.append(points)
        if not lines: continue
        count += 1
        body += bytes((kind, rank, 0)) + varint(index(name)) + varint(index(extra)) + varint(0) + varint(0) + varint(len(lines))
        cx = cy = 0
        for points in lines:
            body += varint(len(points))
            for px, py in points: body += zigzag(px - cx) + zigzag(py - cy); cx, cy = px, py
    head = b"TMT2" + varint(EXTENT) + varint(len(order)) + b"".join(varint(len(t.encode())) + t.encode() for t in order)
    return zlib.compress(head + varint(count) + bytes(body), 9)


low, high, countries = Level(2), Level(5), Level(0)
for level, scale in ((low, "50m"), (high, "10m")):
    for _, g in load(f"ne_{scale}_land"):
        for shape in parts(g): level.add(LAND, shape, area=True)
    for p, g in load(f"ne_{scale}_lakes"):
        for shape in parts(g): level.add(WATER, shape, rank=int(p.get("min_zoom") or p["scalerank"]), area=True)
    for p, g in load(f"ne_{scale}_admin_0_boundary_lines_land"):
        if (p.get("TYPE") or "") in ("Water Indicator",): continue
        disputed = "isput" in p["FEATURECLA"] or "ndefinite" in p["FEATURECLA"] or "ontrol" in p["FEATURECLA"]
        for shape in parts(g): level.add(COUNTRY_LINE, shape, rank=int(p["MIN_ZOOM"] or 0), extra="disputed" if disputed else "")
    for p, g in load("ne_50m_admin_1_states_provinces_lines"):
        for shape in parts(g): level.add(STATE_LINE, shape, rank=int(p["MIN_ZOOM"] or 3))
    for p, g in load("ne_50m_rivers_lake_centerlines"):
        for shape in parts(g): level.add(RIVER, shape, rank=int(p.get("min_zoom") or p["scalerank"]))
    for _, g in load("ne_50m_glaciated_areas"):
        for shape in parts(g): level.add(ICE, shape, area=True)
    for p, g in load("ne_50m_urban_areas"):
        for shape in parts(g): level.add(URBAN, shape, rank=int(p["min_zoom"]), area=True)
roads = {"Major Highway": MOTORWAY, "Beltway": MOTORWAY, "Secondary Highway": TRUNK}
for p, g in load("ne_10m_roads"):
    if p["type"] in roads and p["scalerank"] <= 7:
        name = p["name"] or ""
        for shape in parts(g): high.add(roads[p["type"]], shape, rank=p["scalerank"], extra=name if len(name) < 6 else "", tolerance=2e-6)

ranks = {}
for p, g in load("ne_10m_populated_places"):
    x, y = g["coordinates"][:2]
    ranks.setdefault((round(x), round(y)), []).append((x, y, p["NAMEASCII"], p["SCALERANK"], p["ADM0CAP"], p["FEATURECLA"]))
names, regions, isos = {}, {}, {}
for p, g in load("ne_50m_admin_0_countries"):
    code = p["ISO_A2_EH"] if p["ISO_A2_EH"] != "-99" else p["ISO_A2"]
    if code == "-99": code = {"Kosovo": "XK"}.get(p["NAME"], "")
    if code: names.setdefault(code, p["NAME_LONG"])
    place = project((p["LABEL_X"], p["LABEL_Y"]))
    for level in (low, high): level.point(COUNTRY, place, min(9, int(p["MIN_LABEL"])), p["NAME_EN"] if len(p["NAME_EN"]) < 26 else p["NAME"], code)
    for shape in parts(g): countries.add(COUNTRY_AREA, shape, name=code, area=True, tolerance=2e-5)
for p, g in load("ne_10m_admin_1_states_provinces"):
    # Some countries are cut into smaller parts than the ones in addresses.
    name = (p["region"] or "").strip() if p["iso_a2"] in ("FR", "IT", "ES", "BE", "PH") else p["geonunit"] if p["iso_a2"] == "GB" else p["name_en"] or p["name"]
    if name and p["iso_a2"] != "SG":
        rings = [ring for shape in shapes(g) for ring in shape]
        xs, ys = [q[0] for ring in rings for q in ring], [q[1] for ring in rings for q in ring]
        name = {("DK", "Denmark"): "Capital Region of Denmark", ("MX", "Mexico"): "Mexico City", ("AU", "Lord Howe Island"): "New South Wales"}.get((p["iso_a2"], name), name)
        region = (p["iso_a2"], REGIONS.get(name, name), p["postal"] or "", rings)
        for x in range(math.floor(min(xs)) - 1, math.floor(max(xs)) + 2):
            for y in range(math.floor(min(ys)) - 1, math.floor(max(ys)) + 2): regions.setdefault((x, y), []).append(region)
    if p["iso_a2"] in ("US", "CA", "AU", "BR", "MX", "IN", "CN", "RU") and p["name"]:
        for level in (low, high): level.point(STATE, project((p["longitude"], p["latitude"])), int(p["min_label"]), p["name_en"] or p["name"], p["postal"] or "")
for p, g in load("ne_50m_geography_marine_polys"):
    if not p["name_en"] and not p["name"]: continue
    shape = max(parts(g), key=lambda s: len(s[0]))[0]
    area = cx = cy = 0
    for a, b in zip(shape, shape[1:]):
        c = a[0] * b[1] - b[0] * a[1]
        area += c; cx += (a[0] + b[0]) * c; cy += (a[1] + b[1]) * c
    if area:
        for level in (low, high): level.point(OCEAN, (cx / 3 / area, cy / 3 / area), int(p["scalerank"]) + 1, (p["name_en"] or p["name"]))

with open(geonames) as f: cities = list(json.load(f).values())
lines, zones, zone_index = [], [], {}
for c in sorted(cities, key=lambda c: -c["population"]):
    lat, lon, pop, code = c["latitude"], c["longitude"], c["population"], c["countrycode"]
    rank, capital = 5 if pop > 1e6 else 6 if pop > 5e5 else 7 if pop > 2e5 else 8 if pop > 1e5 else 9 if pop > 5e4 else 10, ""
    near = [r for dx in (-1, 0, 1) for dy in (-1, 0, 1) for r in ranks.get((round(lon) + dx, round(lat) + dy), []) if math.hypot(r[0] - lon, r[1] - lat) < 0.35]
    alternatives = {c["name"].lower(), *(a.lower() for a in c["alternatenames"])}
    for r in near:
        if r[2].lower() in alternatives:
            rank = min(rank, r[3]); capital = "capital" if r[4] else "region" if "Admin-1" in r[5] else capital
            break
    name = "New York" if c["name"] == "New York City" else c["name"]
    place = project((lon, lat))
    region, short = region_at(lon, lat, code)
    if c["timezone"] not in zone_index: zone_index[c["timezone"]] = len(zones); zones.append(c["timezone"])
    english = {"München": "Munich", "Köln": "Cologne", "Wien": "Vienna", "Praha": "Prague", "Firenze": "Florence"}.get(c["name"], "")
    lines.append("\t".join((name, english, code, region, short if code in ("US", "CA", "AU") else "", f"{lat:.4f}", f"{lon:.4f}", str(pop), str(zone_index[c["timezone"]]), str(rank), capital[:1])))
# Famous places and airports: name, other names, kind, latitude, longitude. The file by hand is next to this one.
famous = []
with open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "landmarks.txt")) as f:
    for line in f:
        if line.strip() and line[0] != "#": famous.append("\t".join(line.rstrip("\n").split("|")))
for p, g in load("ne_10m_airports"):
    name, (lon, lat) = p["name_en"] or p["name"], g["coordinates"][:2]
    if p["type"].startswith("military") or p["type"] == "spaceport" or not p["iata_code"]: continue
    famous.append("\t".join((name, p["iata_code"], "Airport", f"{lat:.4f}", f"{lon:.4f}")))

text = "\n".join(("\t".join(zones), "\t".join(f"{k}={v}" for k, v in sorted(names.items())), *lines, *famous))

entries = [e for level in (countries, low, high) for e in level.encoded()]
offset, index, blob = 8 + 14 * len(entries), b"", b""
for z, x, y, data in entries:
    index += struct.pack("<BBHHII", z, 0, x, y, offset + len(blob), len(data)); blob += data
with open(os.path.join(out, "world.bin"), "wb") as f: f.write(b"TMW1" + struct.pack("<I", len(entries)) + index + blob)
with open(os.path.join(out, "places.bin"), "wb") as f: f.write(zlib.compress(text.encode(), 9))
for level, name in ((countries, "countries"), (low, "low"), (high, "high")): print(name, len(level.tiles), "tiles", sum(len(e[3]) for e in level.encoded()))
