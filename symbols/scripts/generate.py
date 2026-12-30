#!/usr/bin/env python3
"""Builds data/symbols.bin and data/icons.tsv from data/symbols.txt.

  python3 -m venv build/venv && build/venv/bin/pip install -r scripts/requirements.txt
  scripts/fetch-phosphor.sh && build/venv/bin/python scripts/generate.py
"""
import json
import math
import re
import struct
import sys
from pathlib import Path as File

import pathops
from pathops import Path, PathOp, PathVerb

import own_icons as own
import soft_icons as soft

ROOT = File(__file__).resolve().parent.parent
PHOSPHOR = ROOT / "build/phosphor/assets"
PHOSPHOR_STROKES = {"thin": 8, "light": 12, "regular": 16, "bold": 24}  # in 256-unit boxes
STROKES = [5, 8, 12, 16, 18.5, 21.5, 25, 29, 33]  # ultralight to black, as in simsymbols.c
THICKEST = 38  # more would close small holes
# As in simsymbols.c: how the size of an image follows from the measured one, in ems.
CIRCLE_SIZE, MARGIN = 0.996, 0.087
EXTRA = [-0.0551, -0.0428, -0.0232, 0, 0.0091, 0.0197, 0.0324, 0.052, 0.0672]
INNER_FIT, INNER_LONGEST = 0.6, 122
UNITS = 64  # stored coordinates are 1/64 unit

BADGES = {  # name: (icon, on a disc?)
    "plus": ("plus", True), "minus": ("minus", True), "checkmark": ("check", True), "xmark": ("x", True),
    "questionmark": ("question-mark", True), "exclamationmark": ("exclamation-mark", True),
    "ellipsis": ("dots-three", True), "clock": ("clock", False), "key": ("key", False), "moon": ("moon", False),
    "gearshape": ("gear", False), "shield.checkmark": ("shield-check", False), "mic": ("microphone", False),
    "person.crop": ("user", False), ".": (None, True),
}


SHAPES = ["circle", "square", "rectangle", "rectangle.portrait", "app"]  # in the library's order


def parse_svg_path(d):
    path, pos, start, last_control, previous = Path(), (0.0, 0.0), (0.0, 0.0), None, ""
    # Arc flags may be written without separators, so arcs are read character by character below.
    for command, body in re.findall(r"([A-Za-z])([^A-Za-z]*)", d):
        numbers, i = [], 0
        while i < len(body):
            if command in "aA" and len(numbers) % 7 in (3, 4):
                match = re.compile(r"[\s,]*([01])").match(body, i)
            else:
                match = re.compile(r"[\s,]*([-+]?(?:\d+\.?\d*|\.\d+))").match(body, i)
            if not match:
                assert not body[i:].strip(" ,"), (command, body)
                break
            numbers.append(float(match.group(1)))
            i = match.end()
        upper, relative = command.upper(), command.islower()
        size = {"M": 2, "L": 2, "H": 1, "V": 1, "C": 6, "S": 4, "Q": 4, "T": 2, "A": 7, "Z": 0}[upper]
        assert (not numbers) if size == 0 else (numbers and len(numbers) % size == 0), (command, body)
        for n in range(1 if size == 0 else len(numbers) // size):
            a = numbers[n * size:(n + 1) * size]
            ox, oy = pos if relative else (0.0, 0.0)
            if upper == "Z":
                path.close()
                pos = start
            elif upper == "M":
                pos = (a[0] + ox, a[1] + oy)
                (path.lineTo if n else path.moveTo)(*pos)
                start = start if n else pos
            elif upper in "LHV":
                pos = {"L": lambda: (a[0] + ox, a[1] + oy), "H": lambda: (a[0] + ox, pos[1]),
                       "V": lambda: (pos[0], a[0] + oy)}[upper]()
                path.lineTo(*pos)
            elif upper in "CS":
                if upper == "S":
                    first = (2 * pos[0] - last_control[0], 2 * pos[1] - last_control[1]) if previous in "CS" else pos
                    a = [first[0] - ox, first[1] - oy] + a
                p = [(a[k] + ox, a[k + 1] + oy) for k in (0, 2, 4)]
                path.cubicTo(*p[0], *p[1], *p[2])
                last_control, pos = p[1], p[2]
            elif upper in "QT":
                if upper == "T":
                    first = (2 * pos[0] - last_control[0], 2 * pos[1] - last_control[1]) if previous in "QT" else pos
                    a = [first[0] - ox, first[1] - oy] + a
                p = [(a[k] + ox, a[k + 1] + oy) for k in (0, 2)]
                path.quadTo(*p[0], *p[1])
                last_control, pos = p[0], p[1]
            else:
                end = (a[5] + ox, a[6] + oy)
                svg_arc(path, pos, a[0], a[1], a[2], a[3], a[4], end)
                pos = end
            previous = upper
    return path


def svg_arc(path, p0, rx, ry, rotation, large, sweep, p1):
    """SVG 1.1 appendix F.6: endpoint to centre form, then cubics."""
    if p0 == p1:
        return
    if not rx or not ry:
        path.lineTo(*p1)
        return
    phi = math.radians(rotation)
    c, s = math.cos(phi), math.sin(phi)
    dx, dy = (p0[0] - p1[0]) / 2, (p0[1] - p1[1]) / 2
    x, y = c * dx + s * dy, c * dy - s * dx
    grow = (x / rx) ** 2 + (y / ry) ** 2
    if grow > 1:
        rx, ry = rx * math.sqrt(grow), ry * math.sqrt(grow)
    q = max(0.0, (rx * ry) ** 2 / ((rx * y) ** 2 + (ry * x) ** 2) - 1)
    q = math.sqrt(q) * (-1 if large == sweep else 1)
    cx, cy = q * rx * y / ry, -q * ry * x / rx
    mx, my = c * cx - s * cy + (p0[0] + p1[0]) / 2, s * cx + c * cy + (p0[1] + p1[1]) / 2
    start = math.atan2((y - cy) / ry, (x - cx) / rx)
    delta = math.atan2((-y - cy) / ry, (-x - cx) / rx) - start
    if sweep and delta < 0:
        delta += math.tau
    elif not sweep and delta > 0:
        delta -= math.tau
    steps = max(1, math.ceil(abs(delta) / (math.pi / 2) - 1e-9))
    d = delta / steps
    k = 4 / 3 * math.tan(d / 4)
    at = lambda u, v: (mx + c * rx * u - s * ry * v, my + s * rx * u + c * ry * v)
    for n in range(steps):
        a, b = start + n * d, start + (n + 1) * d
        path.cubicTo(*at(math.cos(a) - k * math.sin(a), math.sin(a) + k * math.cos(a)),
                     *at(math.cos(b) + k * math.sin(b), math.sin(b) - k * math.cos(b)),
                     *(p1 if n == steps - 1 else at(math.cos(b), math.sin(b))))


phosphor_cache = {}


def phosphor(name, w, solid):
    """An icon with strokes w wide: the nearest of Phosphor's weights, made thicker or thinner."""
    nearest = min(PHOSPHOR_STROKES, key=lambda k: abs(PHOSPHOR_STROKES[k] - w))
    folder = "fill" if solid else nearest
    key = (name, folder)
    if key not in phosphor_cache:
        file = name if folder == "regular" else f"{name}-{folder}"
        svg = (PHOSPHOR / folder / f"{file}.svg").read_text()
        path = Path()
        for d in re.findall(r'<path d="([^"]+)"', svg):
            path.addPath(parse_svg_path(d))
        path.simplify()  # no overlaps, so even-odd and non-zero filling agree
        phosphor_cache[key] = path
    path = phosphor_cache[key]
    change = 0 if solid else w - PHOSPHOR_STROKES[nearest]
    if abs(change) < 0.4:
        return path
    return (own.union if change > 0 else own.subtract)(path, own.stroke(path, abs(change)))


def placed(icon, place, w):
    """A second icon at "x,y,size", or where it was drawn if `place` is empty. Its strokes end up w wide."""
    draw = lambda w: own.number(int(icon), w) if icon.isdigit() else recipe(icon.replace("^", "|"), w)
    if not place:
        return draw(w)
    x, y, size = map(float, place.split(","))
    stroke = w
    for _ in range(2):
        l, t, r, b = draw(stroke).bounds
        stroke = min(0.95 * w * max(r - l, b - t) / size, THICKEST)
    return fitted(draw(stroke), x, y, size)


def recipe(text, weight):
    """An icon with its changes applied."""
    base, *changes = text.split("|")
    solid = base.endswith("!")
    base = base.rstrip("!")
    if base.startswith("own:"):
        path = getattr(own, base[4:])(weight, solid)
    elif base.startswith("soft:"):
        path = getattr(soft, base[5:])(weight, solid)
    else:
        path = phosphor(base, weight, solid)
    for change in changes:
        key, _, value = change.partition("=")
        if key == "at":
            path = fitted(path, *map(float, value.split(",")))
            continue
        if key in ("over", "front"):
            icon, _, place = value.partition("@")
            # Solid icons get a solid second icon, unless it is marked "-".
            icon = icon[1:] if icon.startswith("-") else icon.replace("^", "!^", 1) if solid and "^" in icon else \
                icon + "!" if solid else icon
            mark = placed(icon, place, weight)
            shape = silhouette(mark)
            path = own.subtract(own.subtract(path, shape), own.stroke(shape, 24))
            path = own.layered(mark, path, sign=icon.startswith(("own:back_badge", "own:warning_badge"))) if key == "front" else own.union(path, mark)
            continue
        if key == "with":
            icon, _, place = value.partition("@")
            mark = placed(icon, place, weight)
            path = (own.subtract if solid else own.union)(path, mark)
            continue
        if key == "half":
            x, y, w, h = {"left": (0, 0, 128, 256), "right": (128, 0, 128, 256),
                          "top": (0, 0, 256, 128), "bottom": (0, 128, 256, 128)}[value]
            half = own.combine(recipe(base + "!", weight), own.round_rect(x, y, w, h, 0.01), PathOp.INTERSECTION)
            path = own.union(path, half)
            continue
        if key == "badge":
            path = badged(path, value, weight)
            continue
        if key == "flipx":
            m = (-1, 0, 0, 1, 256, 0)
        elif key == "flipy":
            m = (1, 0, 0, -1, 0, 256)
        elif key == "scale":
            v = float(value)
            m = (v, 0, 0, v, 128 - 128 * v, 128 - 128 * v)
        elif key == "rot":
            a = math.radians(float(value))
            c, s = math.cos(a), math.sin(a)
            m = (c, s, -s, c, 128 - 128 * c + 128 * s, 128 - 128 * s - 128 * c)
        else:
            sys.exit(f"unknown change {change}")
        path = path.transform(*m)
    return path


def silhouette(path):
    """The icon with its holes filled in."""
    filled = []
    for contour in path.contours:
        outline = Path()
        outline.addPath(contour)
        filled.append(outline)
    return own.union(*filled)


def slashed(path, w):
    l, t, r, b = path.bounds
    x, y, h = (l + r) / 2, (t + b) / 2, 101
    line = own.polyline((x - h, y - h), (x + h, y + h))
    clear = min(0.8 * w, 13)  # the gap on one side of the line
    move = (w + clear) / 2 / math.sqrt(2)
    gap = own.polyline((x - h + move, y - h - move), (x + h + move, y + h - move))
    return own.union(own.subtract(own.subtract(path, own.stroke(line, w)), own.stroke(gap, clear)), own.stroke(line, w))


def fitted(path, cx, cy, size):
    l, t, r, b = path.bounds
    k = size / max(r - l, b - t)
    return path.transform(k, 0, 0, k, cx - k * (l + r) / 2, cy - k * (t + b) / 2)


def badged(path, badge, weight):
    icon, on_disc = BADGES[badge]
    if badge == ".":
        l, t, r, b = path.bounds
        x, y = min(r - 20, 208), max(t + 20, 48)
        return own.layered(own.disc(x, y, 34), own.subtract(path, own.disc(x, y, 50)))
    l, t, r, b = path.bounds
    x, y, radius, gap = r - 14, b - 18, 48, 13
    if on_disc:
        mark = fitted(phosphor(icon, 24 + weight / 2, False), x, y, 48)
        return own.layered(own.subtract(own.disc(x, y, radius), mark), own.subtract(path, own.disc(x, y, radius + gap)), sign=True)
    mark = fitted(soft.person(weight, True) if icon == "user" else phosphor(icon, weight, True), x, y, 88)
    return own.layered(mark, own.subtract(own.subtract(path, mark), own.stroke(mark, 2 * gap)), sign=badge in ("clock", "shield.checkmark"))


def source_of(text):
    base = text.split("|")[0].rstrip("!")
    return ("this project", base.split(":")[1]) if base.startswith(("own:", "soft:")) else ("Phosphor Icons 2.1.1 (MIT)", base)


def read_table():
    """name -> (key, draw(weight), inner key, stand-in?, sources). Keys identify equal drawings."""
    icons, sizes = {}, {}

    def add(name, key, draw, inner, stand_in, sources, listed=False):
        if name in icons and not listed:
            return  # a line of its own wins over a made name
        icons[name] = [key, draw, inner, stand_in, sources]

    rows = []
    for number, line in enumerate((ROOT / "data/symbols.txt").read_text().splitlines(), 1):
        line = line.split(" #")[0].strip()
        if not line or line.startswith("#"):
            continue
        name, text, *flags = line.split()
        row = {"name": name, "text": text, "f": None, "s": False, "b": [], "in": None, "~": False, "size": None}
        for flag in flags:
            key, _, value = flag.partition("=")
            if key == "f":
                base, *changes = text.split("|")
                row["f"] = value or "|".join([base + "!"] + changes)
            elif key == "b":
                row["b"] = value.split(",")
            elif key in ("in", "size"):
                row[key] = value
            elif flag in ("s", "~"):
                row[flag] = True
            else:
                sys.exit(f"symbols.txt:{number}: unknown flag {flag}")
        if any(r["name"] == name for r in rows):
            sys.exit(f"symbols.txt:{number}: {name} is listed twice")
        rows.append(row)

    for row in rows:
        if row["size"]:
            sizes[row["name"]] = sizes[row["name"] + ".fill"] = row["size"]
    simple = lambda text: (lambda weight: recipe(text, weight))
    for row in rows:
        inner = row["in"] or row["f"] or row["text"]
        add(row["name"], row["text"], simple(row["text"]), inner, row["~"], [row["text"]], listed=True)
    for row in rows:
        name, text, solid, stand_in = row["name"], row["text"], row["f"], row["~"]
        if solid:
            add(name + ".fill", solid, simple(solid), solid, stand_in, [solid])
        for variant, art in ((name, text), (name + ".fill", solid)):
            if not art:
                continue
            if row["s"]:
                slash_name = name + (".slash.fill" if variant != name else ".slash")
                key = f"slash({art})"
                add(slash_name, key, lambda w, art=art: slashed(recipe(art, w), w),
                    f"slash({solid})" if solid else key, stand_in, [art, "own:slash"])
            for badge in row["b"]:
                if badge == ".":
                    badge_name = name + (".badge.fill" if variant != name else ".badge")
                else:
                    badge_name = f"{variant}.badge.{badge}"
                    aliases = [f"{name}.badge.{badge}.fill"] if variant != name else []
                if badge == ".":
                    aliases = []
                key = f"badge({art},{badge})"
                extra = [BADGES[badge][0]] if BADGES[badge][0] else []
                for made in (badge_name, *aliases):  # Apple uses both orders
                    add(made, key, lambda w, art=art, badge=badge: badged(recipe(art, w), badge, w), key, stand_in,
                        [art, "own:badge", *extra])
    # Names starting with "=" are only used inside .circle and .square, and for the missing-icon picture.
    for letter in own.LETTERS:
        add("=" + letter, "=" + letter, lambda w, x=letter: own.letter(x, w), "=" + letter, False, ["own:letters"])
    for value in range(51):
        add(f"={value}", f"={value}", lambda w, x=value: own.number(x, w), f"={value}", False, ["own:digits"])
    add("=fallback", "=fallback", lambda w: own.fallback(w, False), "=fallback", False, ["own:fallback"])
    return icons, sizes


def encode(path):
    verbs, points = bytearray(), []
    for verb, args in path:
        code = {PathVerb.MOVE: 0, PathVerb.LINE: 1, PathVerb.QUAD: 2, PathVerb.CUBIC: 3, PathVerb.CLOSE: 4}[verb]
        verbs.append(code)
        for x, y in args:
            points += [round(x * UNITS), round(y * UNITS)]
    assert points, "empty path"
    assert all(-32768 <= v <= 32767 for v in points)
    bounds = [round(v * UNITS) for v in path.bounds]
    raw = struct.pack("<4hHHH", *bounds, len(verbs), len(points), getattr(path, "front", 0) | getattr(path, "sign", False) << 15) + struct.pack(f"<{len(points)}h", *points) + bytes(verbs)
    return raw + b"\0" * (-len(raw) % 2)


def strokes_for(draw, size):
    """The stroke for each weight that is right after the library fits the drawing into the measured size."""
    result = []
    for w, extra in zip(STROKES, EXTRA):
        stroke = w
        for _ in range(2 if size[0] else 0):
            l, t, r, b = draw(stroke).bounds
            standard = CIRCLE_SIZE / 208
            fit = min((size[0] / 100 + extra - 2 * MARGIN) / (r - l), (size[1] / 100 + extra - 2 * MARGIN) / (b - t))
            loose = min((size[0] / 100 + extra) / (r - l), (size[1] / 100 + extra) / (b - t))
            fit = max(fit, min(loose, 0.8 * standard))
            stroke = min(w * standard / fit, THICKEST)
        result.append(round(stroke * 2) / 2)
    return tuple(result)


def strokes_inside(draw):
    """The same for a drawing inside a circle or square."""
    result = []
    for w in STROKES:
        stroke = w / INNER_FIT
        for _ in range(2):
            l, t, r, b = draw(min(stroke, THICKEST)).bounds
            stroke = w / min(INNER_FIT, INNER_LONGEST / max(r - l, b - t))
        result.append(round(min(stroke, THICKEST) * 2) / 2)
    return tuple(result)


def main():
    icons, sizes = read_table()
    glyphs, glyph_ids, blob, offsets = [], {}, bytearray(), {}
    draws, drawn = {}, {}
    for key, draw, *_ in icons.values():
        draws.setdefault(key, draw)

    def drawing(key):
        draw = draws.get(key) or (lambda w: recipe(key, w))
        def cached(w):
            if (key, w) not in drawn:
                drawn[key, w] = draw(w)
            return drawn[key, w]
        return cached

    def glyph(key, strokes):
        if (key, strokes) not in glyph_ids:
            entry = []
            for w in strokes:
                raw = encode(drawing(key)(w))
                if raw not in offsets:
                    offsets[raw] = len(blob)
                    blob.extend(raw)
                entry.append(offsets[raw])
            glyph_ids[key, strokes] = len(glyphs)
            glyphs.append(entry)
        return glyph_ids[key, strokes]

    metrics_file = ROOT / "data/measurements.json"
    measurements = json.loads(metrics_file.read_text()) if metrics_file.exists() else {}
    measured = measurements.get("symbols", {})
    enclosed = set(measurements.get("enclosed", []))
    names, table = bytearray(), bytearray()
    # Leave out names that iOS does not have, so that an app's typing mistakes still show.
    # Some exist only inside a shape (slash.circle, not slash): "=" keeps those for the library's own use.
    missing = set(measurements.get("missing", []))
    for name in missing & icons.keys():
        icon = icons.pop(name)
        if any(f"{name}.{shape}" in enclosed for shape in SHAPES):
            icons["=" + name] = icon
    ordered = sorted(icons.items(), key=lambda item: item[0].encode())
    for name, (key, _, inner, stand_in, _) in ordered:
        # At 100 pt, medium scale, regular weight. Solid and outlined versions have nearly the same size.
        size = measured.get(name) or measured.get(name.removesuffix(".fill")) or measured.get(sizes.get(name)) or (0, 0, 0, 0, 0, 0, 0)
        width, height, baseline, _, left, _, right = size
        # Bit 0: stand-in. Then two bits per shape: does iOS have <name>.<shape>, and with .fill?
        flags = int(stand_in)
        plain = name.removeprefix("=")
        checked = name in measured or name.startswith("=") and enclosed
        for i, shape in enumerate(SHAPES):
            for j, full in enumerate((f"{plain}.{shape}", f"{plain}.{shape}.fill")):
                flags |= (not checked or full in enclosed) << (1 + 2 * i + j)
        outer = glyph(key, strokes_for(drawing(key), size))
        # Names that never appear in a shape need no second drawing.
        inside = glyph(inner, strokes_inside(drawing(inner))) if flags >> 1 else outer
        table += struct.pack("<IHHHHHhhh", len(names), outer, inside, flags, round(width * 100),
                             round(height * 100), round(baseline * 100), round(left * 100), round(right * 100))
        names += name.encode() + b"\0"
    names += b"\0" * (-len(names) % 4)
    glyph_table = b"".join(struct.pack("<9I", *entry) for entry in glyphs)
    header = struct.pack("<4sIII", b"SYM3", len(ordered), len(glyphs), len(names))
    (ROOT / "data/symbols.bin").write_bytes(header + table + glyph_table + names + blob)

    with open(ROOT / "data/icons.tsv", "w") as out:
        out.write("name\tmatch\tartwork\tlicense\n")
        for name, (_, _, _, stand_in, sources) in ordered:
            extra = [i.lstrip("-").split("^")[0] for s in sources for i in re.findall(r"\|(?:with|over|front)=([^|@]+)", s)
                     if not i.isdigit()]
            extra += ["own:digits" for s in sources if re.search(r"\|with=\d", s)]
            extra += [BADGES[b][0] for s in sources for b in re.findall(r"\|badge=([^|]+)", s)]
            seen = list(dict.fromkeys(source_of(s) for s in sources + extra))
            out.write(f"{name}\t{'stand-in' if stand_in else 'match'}\t{', '.join(s[1] for s in seen)}\t"
                      f"{'; '.join(dict.fromkeys(s[0] for s in seen))}\n")
    public = [n for n, _ in ordered if not n.startswith("=")]
    print(f"{len(public)} names ({sum(icons[n][3] for n in public)} stand-ins), {len(glyphs)} drawings, "
          f"{(len(header) + len(table) + len(glyph_table) + len(names) + len(blob)) / 1e6:.2f} MB")


main()
