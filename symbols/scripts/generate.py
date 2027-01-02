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
    "gearshape": ("gear", False), "gear": ("gear", False), "shield.checkmark": ("shield-check", False), "mic": ("microphone", False),
    "person.crop": ("user", False), "arrow.up": ("arrow-up", True), "pause": ("pause", True), ".": (None, True),
    "lock": ("lock-simple", False), "hourglass": ("hourglass", False), "magnifyingglass": ("magnifying-glass", False), "sparkles": ("sparkle", False),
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
            icon, _, place = value.rpartition("@") if "@" in value else (value, "", "")
            # Solid icons get a solid second icon, unless it is marked "-".
            icon = icon[1:] if icon.startswith("-") else icon.replace("^", "!^", 1) if solid and "^" in icon else \
                icon + "!" if solid else icon
            mark = placed(icon, place, weight)
            shape = silhouette(mark)
            path = own.subtract(own.subtract(path, shape), own.stroke(shape, 24))
            path = own.layered(mark, path, sign=icon.startswith(("own:back_badge", "own:warning_badge"))) if key == "front" else own.union(path, mark)
            continue
        if key == "with":
            icon, _, place = value.rpartition("@") if "@" in value else (value, "", "")
            mark = placed(icon, place, weight)
            path = (own.subtract if solid else own.union)(path, mark)
            continue
        if key == "round":
            path = own.rounded(path, float(value), weight)
            continue
        if key == "half":
            x, y, w, h = {"left": (0, 0, 128, 256), "right": (128, 0, 128, 256),
                          "top": (0, 0, 256, 128), "bottom": (0, 128, 256, 128)}[value]
            half = own.combine(recipe("|".join([base + "!", *(c for c in changes if c.startswith("round="))]), weight), own.round_rect(x, y, w, h, 0.01), PathOp.INTERSECTION)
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
    return own.layered(own.stroke(line, w), own.subtract(own.subtract(path, own.stroke(line, w)), own.stroke(gap, clear)))


def fitted(path, cx, cy, size):
    l, t, r, b = path.bounds
    k = size / max(r - l, b - t)
    return path.transform(k, 0, 0, k, cx - k * (l + r) / 2, cy - k * (t + b) / 2)


def corner_of(name):
    """Which corner a badge is in on iOS: the alignment insets leave out the side where it sticks out."""
    plain = name.replace(".fill", "")
    _, _, _, top, left, bottom, right = MEASURED.get(plain) or MEASURED.get(plain.replace(".badge", ".fill.badge")) or [0] * 7
    return ("left" if left > right + 1 else "right") + ("top" if right > left + 1 and top > bottom + 3 else "")


def badged(path, badge, weight, corner="right"):
    if corner == "left":  # the badge itself is not mirrored
        whole = badged(path.transform(-1, 0, 0, 1, 256, 0), badge, weight, "low")
        mark, rest = (part.transform(-1, 0, 0, 1, 256, 0) for part, _, _ in whole.parts)
        l, _, rt, _ = mark.bounds
        return own.layered(mark.transform(-1, 0, 0, 1, l + rt, 0), rest, whole.sign)
    icon, on_disc = BADGES[badge]
    if badge == ".":
        l, t, r, b = path.bounds
        x, y = min(r - 20, 208), b - 20 if corner == "low" else max(t + 20, 48)
        return own.layered(own.disc(x, y, 34), own.subtract(path, own.disc(x, y, 50)))
    l, t, r, b = path.bounds
    x, y, radius, gap = r - 14, t + 18 if corner == "righttop" else b - 18, 48, 13
    if on_disc:
        mark = fitted(phosphor(icon, 24 + weight / 2, False), x, y, 48)
        return own.layered(own.subtract(own.disc(x, y, radius), mark), own.subtract(path, own.disc(x, y, radius + gap)), sign=True)
    mark = fitted(soft.person(weight, True) if icon == "user" else phosphor(icon, weight, True), x, y, 88)
    return own.layered(mark, own.subtract(own.subtract(path, mark), own.stroke(mark, 2 * gap)), sign=badge in ("clock", "shield.checkmark"))


def across(b): return b[2] - b[0]
def middle(b): return (b[0] + b[2]) / 2
def height(b): return (b[1] + b[3]) / 2
def beside(b): return abs(middle(b))
def turn(b): return math.atan2(middle(b), -height(b)) % math.tau * 57 // 1  # clockwise from the top
def then(first, key): return lambda b: -999 if first(b) else key(b)
wide = lambda b: across(b) > 180

# Icons that a variable value fills step by step. name -> (key, fixed): the separate shapes of the drawing are ordered by
# key(bounds from the centre), shapes with nearly the same key belong together, and the first `fixed` groups never change.
# The names and the opacity were measured on iOS (measure-layers.swift). Which end starts is our guess.
VARIABLE = {
    "airplayaudio": (lambda b: -b[1], 1), "antenna.radiowaves.left.and.right": (beside, 1),
    "applewatch.radiowaves.left.and.right": (beside, 2), "badge.plus.radiowaves.forward": (middle, 0),
    "badge.plus.radiowaves.right": (middle, 0), "bell.and.waves.left.and.right": (beside, 1),
    "camera.metering.center.weighted": (then(wide, beside), 1), "cellularbars": (middle, 0), "chart.bar": (middle, 0),
    "chart.dots.scatter": (then(wide, middle), 1), "cursorarrow.click.2": (lambda b: abs(middle(b) + height(b)), 1),
    "dot.radiowaves.left.and.right": (beside, 0), "dot.radiowaves.right": (middle, 0), "dot.radiowaves.up.forward": (across, 0),
    "ellipsis": (middle, 0), "ellipsis.bubble": (then(wide, middle), 1), "ellipsis.message": (then(wide, middle), 1),
    "ellipsis.rectangle": (then(wide, middle), 1), "humidity": (lambda b: b[1], 1), "iphone.radiowaves.left.and.right": (beside, 1),
    "livephoto": (lambda b: max(math.hypot(middle(b), height(b)), 0 if math.hypot(middle(b), height(b)) > 5 else across(b) / 2), 0),
    "person.3.sequence": (lambda b: (middle(b) > -40) * 50 + (middle(b) > 80) * 50, 0), "person.wave.2": (lambda b: b[2], 1),
    "rainbow": (across, 0), "rays": (turn, 0), "slowmo": (turn, 0),
    "rectangle.and.pencil.and.ellipsis": (then(lambda b: across(b) > 60, middle), 1), "shareplay": (beside, 1),
    "shower": (then(wide, height), 1), "speaker.3": (lambda b: b[2], 1), "speaker.wave.1": (lambda b: b[2], 1),
    "speaker.wave.2": (lambda b: b[2], 1), "speaker.wave.3": (lambda b: b[2], 1),
    "square.3.layers.3d": (lambda b: -height(b), 0), "square.stack.3d.up": (lambda b: -height(b), 0),
    "square.3.stack.3d": (lambda b: -height(b), 0),
    "square.stack.3d.down.dottedline": (lambda b: -50 * ((middle(b) > 0) + (middle(b) > 50)), 0),
    "square.stack.3d.down.right": (lambda b: -middle(b), 0),
    "square.stack.3d.forward.dottedline": (lambda b: -50 * ((middle(b) > 0) + (middle(b) > 50)), 0),
    "touchid": (lambda b: across(b) * (b[3] - b[1]) / 99, 0), "video.badge.waveform": (middle, 0), "wand.and.rays": (then(wide, middle), 1),
    "water.waves": (lambda b: -height(b), 0), "wave.3.left": (lambda b: b[3] - b[1], 0), "wave.3.right": (lambda b: b[3] - b[1], 0),
    "waveform": (middle, 0), "waveform.badge.mic": (middle, 0), "waveform.badge.plus": (middle, 0),
    "wifi": (lambda b: max(-height(b), -30), 0), "wifi.router": (then(lambda b: height(b) > 40, lambda b: -height(b)), 1),
}
# iOS has fewer steps than our drawing has groups: some turn on together.
STEPS = {"chart.dots.scatter": 4, "slowmo": 12, "touchid": 6}
# The dots are holes in these, and holes can't be dimmed.
NOT_VARIABLE = {"ellipsis.bubble.fill", "ellipsis.message.fill", "ellipsis.rectangle.fill"}


def separate(path):
    """The shapes that don't touch each other, each with its holes."""
    contours = []
    for contour in path.contours:
        shape = own.Path()
        shape.addPath(contour)
        contours.append(shape)
    shapes = []
    for contour in sorted(contours, key=lambda c: -abs(c.area)):
        point = next(iter(contour))[1][0]
        home = [s for s in shapes if s[0].contains(point) and not any(hole.contains(point) for hole in s[1:])]
        home[-1].append(contour) if home else shapes.append([contour])
    return shapes


def varied(path, key, fixed, name):
    parts = list(getattr(path, "parts", None) or [(path, 0, 0)])
    # With a badge, the waves are either the badge itself or everything else.
    at = 0 if name.startswith("video.badge") else len(parts) - 1
    whole, layer, _ = parts[at]
    keyed = sorted(((key([v - 128 for v in s[0].bounds]), i, s) for i, s in enumerate(separate(whole))), key=lambda k: k[:2])
    groups, last = [], None
    for value, _, shape in keyed:
        if last is None or value - last > 6:
            groups.append(own.Path())
        last = value
        for contour in shape:
            groups[-1].addPath(contour)
    share = LAYERS.get(name, [1, 0, 0])
    made = []
    for i, group in enumerate(groups):
        step = max(0, i + 1 - fixed)
        if name in STEPS:
            step = math.ceil(step * STEPS[name] / (len(groups) - fixed))
        made.append((group, layer, step))
    if len(parts) == 1 and share[0] < 1:
        if share[2] and name.startswith("person.3"):
            made = [(g, step - 1, step) for g, _, step in made]
        else:
            # Which of the two is the front layer on iOS: compare how much ink each has.
            ink = lambda p: sum(abs(own.union(q).area) for q in p)
            still = ink(g for g, _, step in made if not step)
            part = still / (still + ink(g for g, _, step in made if step))
            first = abs(part - share[0]) <= abs(1 - part - share[0])
            made = [(g, int(bool(step) == first), step) for g, _, step in made]
    return own.assembled(parts[:at] + made + parts[at + 1:], getattr(path, "sign", False))


def nets(shapes):
    """How much ink each shape has."""
    return [abs(s[0].area) - sum(abs(c.area) for c in s[1:]) for s in shapes]


def split_rule(path, share):
    """How to split a drawing in two layers so that the front one has the share of the ink it has on iOS, or None."""
    if getattr(path, "parts", None):
        return None
    shapes = separate(path)
    ink = nets(shapes)
    if share[2] > share[1]:
        # The mark on a solid shape: its holes, and what is in them.
        marks = sum(abs(c.area) for c in shapes[0][1:])
        whole = sum(ink) + marks
        inner = sum(ink[i] for i in in_holes(shapes))
        return "mark" if marks and abs((marks - inner) / whole - share[0]) < 0.06 else None
    fits = []
    for rule in ("inside", "small", "big"):
        front = front_shapes(shapes, rule)
        if front and len(front) < len(shapes):
            fits.append((abs(sum(ink[i] for i in front) / sum(ink) - share[0]), rule))
    return min(fits)[1] if fits and min(fits)[0] < 0.07 else None


def in_holes(shapes):
    return [i for i, s in enumerate(shapes) if i and any(hole.contains(next(iter(s[0]))[1][0]) for hole in shapes[0][1:])]


def front_shapes(shapes, rule):
    if rule == "big":
        return [0]
    if rule == "small":
        return list(range(1, len(shapes)))
    l, t, rt, b = shapes[0][0].bounds
    return [i for i, s in enumerate(shapes) if i and s[0].bounds[0] >= l - 1 and s[0].bounds[1] >= t - 1
            and s[0].bounds[2] <= rt + 1 and s[0].bounds[3] <= b + 1]


def split_like(path, rule, model):
    """Split at another weight, where another shape can be the biggest: take the front that is where it is in `model`."""
    if rule == "mark":
        return split(path, rule)
    want = model.parts[0][0].bounds
    options = [s for s in (split(path, r) for r in (rule, "inside", "small", "big")) if getattr(s, "parts", None)]
    return min(options, key=lambda s: sum(abs(a - b) for a, b in zip(s.parts[0][0].bounds, want)), default=path)


def split(path, rule):
    shapes = separate(path)
    front, rest = own.Path(), own.Path()
    if rule == "mark":
        chosen = in_holes(shapes)
        for hole in shapes[0][1:]:
            front.addPath(hole)
        shapes[0] = shapes[0][:1]  # solid, with the mark on top; together, even-odd, they are the drawing with its holes
    else:
        chosen = front_shapes(shapes, rule)
    for i, shape in enumerate(shapes):
        for contour in shape:
            (front if i in chosen else rest).addPath(contour)
    if not list(front) or not list(rest):
        return path
    return own.assembled([(front, 0, 0), (rest, 1, 0)])


# Drawings whose layers the rules above can't find. The shapes of the regular weight are numbered by size, the biggest is 0:
# "front" or "front;middle;rest", and the shapes not named are the last layer. "|2" fills the holes of shape 2:
# iOS shows a screen or a face as a pale area, but only when an icon has more than one colour.
# "mark" is what is cut out of the biggest shape.
PICKED = {name: spec for spec, names in (line.split(": ") for line in """
0: dial.high dial.max dial.medium dial.min cloud.rain
0: cloud.drizzle cloud.heavyrain cloud.sleet cloud.sleet.fill cup.and.heat.waves cup.and.heat.waves.fill hand.draw hand.draw.fill
0: hand.point.up.braille hand.rays level light.beacon.max.fill party.popper party.popper.fill book.pages dice banknote banknote.fill
0: balloon.2.fill bubble.left.and.bubble.right bubble.left.and.bubble.right.fill bubble.left.and.exclamationmark.bubble.right.fill
0: bubble.left.and.text.bubble.right.fill car.2.fill cursorarrow.click cursorarrow.rays doc.on.clipboard.fill document.on.clipboard.fill
0: doc.on.doc.fill document.on.document.fill photo.on.rectangle.fill rectangle.fill.on.rectangle.angled.fill square.on.circle.fill
0: rectangle.on.rectangle.angled.fill rectangle.on.rectangle.fill rectangle.portrait.on.rectangle.portrait.angled.fill sun.dust.fill
0: rectangle.portrait.on.rectangle.portrait.fill simcard.2.fill speaker.minus speaker.plus speaker.plus.fill speaker.zzz speaker.zzz.fill
0: square.2.layers.3d square.2.layers.3d.fill square.2.stack.3d square.on.square.fill square.on.square.intersection.dashed
0: text.magnifyingglass list.star theatermasks.fill trapezoid.and.line.horizontal trapezoid.and.line.vertical wand.and.sparkles
0: wand.and.stars wand.and.stars.inverse wrench.and.screwdriver wrench.and.screwdriver.fill hifispeaker.fill
0 1: airpodspro light.beacon.max person.2 person.2.fill person.3 person.3.fill person.and.background.dotted person.fill.viewfinder
0 1: dial.low simcard.2 square.and.line.vertical.and.square.fill wind.snow hifispeaker.2.fill
0 1 2: bubbles.and.sparkles.fill checklist.checked checklist.unchecked
0 1 3: bubbles.and.sparkles
0 1 2 3: person.line.dotted.person person.line.dotted.person.fill barcode.viewfinder
0 1 2 7 8: qrcode.viewfinder
0 2: balloon.2 battery.25 battery.25percent bubble.left.and.exclamationmark.bubble.right photo.on.rectangle play.rectangle.on.rectangle
0 2: plus.rectangle.on.rectangle plus.square.on.square star.square.on.square lightbulb.2.fill
0 2 3 4: hands.sparkles hands.sparkles.fill
0 2 4: lightbulb.2
0 3: battery.50 battery.50percent
0 3 4 5 6 7 8 9 10: sun.haze sun.haze.fill
0 4: battery.75 battery.75percent
0 5 6 7: faceid
1: airplayvideo appletv applewatch.watchface arrow.up.forward.app arrow.up.forward.app.fill barometer bold.underline bolt.car
1: bolt.car.fill bubble.and.pencil character.cursor.ibeam circle.circle.fill circle.grid.cross.left.fill circle.grid.cross.left.filled
1: contextualmenu.and.cursorarrow cross.case decrease.indent increase.indent dock.rectangle heart.text.square
1: gauge.with.dots.needle.33percent gauge.with.dots.needle.67percent inset.filled.bottomthird.rectangle inset.filled.leftthird.rectangle
1: inset.filled.rightthird.rectangle rectangle.bottomthird.inset.fill rectangle.bottomthird.inset.filled rectangle.leftthird.inset.fill
1: rectangle.leftthird.inset.filled rectangle.rightthird.inset.fill rectangle.rightthird.inset.filled lasso.and.sparkles lasso.sparkles
1: lock.desktopcomputer lock.doc lock.doc.fill lock.square.stack pencil.and.list.clipboard phone.arrow.down.left.fill
1: phone.arrow.up.right.fill platter.filled.bottom.iphone platter.filled.top.iphone play.tv record.circle record.circle.fill
1: rectangle.and.hand.point.up.left.fill rectangle.portrait.and.arrow.forward.fill rectangle.portrait.and.arrow.right.fill
1: rotate.left rotate.left.fill rotate.right rotate.right.fill smallcircle.fill.circle square.and.arrow.down square.and.arrow.down.fill
1: square.and.arrow.up.fill square.and.pencil textformat.subscript textformat.superscript triangle.inset.filled underline x.squareroot
1: arrow.down.heart arrow.up.heart bolt.heart chart.line.uptrend.xyaxis chart.line.downtrend.xyaxis chart.xyaxis.line
1 2: crop.rotate gamecontroller phone.connection.fill text.bubble video.bubble.left
1 2 3: note.text
1 2 3 4: apps.ipad apps.ipad.landscape apps.iphone die.face.4
1 2 3 4 5: die.face.5
1 2 3 4 5 6: die.face.6
2: character.text.justify clock.arrow.2.circlepath clock.arrow.trianglehead.2.counterclockwise.rotate.90 cross.vial l.joystick r.joystick
2: laptopcomputer.and.arrow.down person.and.arrow.left.and.arrow.right play.square.stack repeat.1 speedometer
2: square.and.arrow.down.on.square square.and.arrow.up.on.square square.and.arrow.up.on.square.fill textbox tray.and.arrow.up.fill
2 3: exclamationmark.arrow.triangle.2.circlepath text.quote
2 3 4 5 6: calendar.day.timeline.left calendar.day.timeline.right
3 4 5: checklist list.bullet list.bullet.indent list.dash list.triangle
4 5 6 7: text.viewfinder
1: thermometer thermometer.low thermometer.medium thermometer.high
2;1: thermometer.snowflake
1;2 3 4 5 6: thermometer.sun
1;2 3 4 5 6 7 8 9 10: thermometer.sun.fill
0;1 5 6 7 8 9 10: cloud.sun.rain cloud.sun.rain.fill
mark: appletv.fill bolt.shield.fill building.2.crop.circle.fill die.face.5.fill die.face.6.fill face.smiling.fill face.smiling.inverse
mark: smiley.fill lock.shield.fill lock.square.stack.fill person.2.crop.square.stack.fill person.crop.circle.fill
mark: person.crop.rectangle.stack.fill person.crop.square.fill person.icloud.fill rectangle.stack.person.crop.fill
mark: smallcircle.fill.circle.fill square.text.square.fill video.bubble.left.fill
0|0: desktopcomputer display tv sunglasses
0 1|0: ipad ipad.landscape iphone iphone.gen2 iphone.gen3 iphone.landscape laptopcomputer macbook
0 1 2|0: iphone.gen1 ipodtouch laptopcomputer.and.iphone macbook.and.iphone ipad.and.iphone
0 1|0 1: display.2
0|1: pc
1 2 3|0: face.smiling smiley
""".strip().splitlines()) for name in names.split()}


def picked(path, spec, model):
    """The layers of PICKED. Another weight can put the shapes in another order, so compare where they are in `model`."""
    if spec == "mark":
        return split(path, spec)
    spec, _, screens = spec.partition("|")
    groups = [set(map(int, group.split())) for group in spec.split(";")]
    layer_of = lambda i: next((n for n, group in enumerate(groups) if i in group), len(groups))
    places = [shape[0].bounds for shape in separate(model)]
    layers, screen = [own.Path() for _ in range(len(groups) + 1)], own.Path()
    shapes = separate(path)
    pairs = sorted((sum(abs(a - b) for a, b in zip(shape[0].bounds, place)), n, i)
                   for n, shape in enumerate(shapes) for i, place in enumerate(places))
    found = {}  # each shape has a place of its own, as far as there are enough
    for _, n, i in pairs:
        if n not in found and i not in found.values():
            found[n] = i
    for _, n, i in pairs:
        found.setdefault(n, i)
    for n, shape in enumerate(shapes):
        i = found[n]
        for contour in shape:
            layers[layer_of(i)].addPath(contour)
        if str(i) in screens.split():
            for hole in shape[1:]:
                screen.addPath(hole)
    parts = [(layer, n, 0) for n, layer in enumerate(layers) if list(layer)]
    if list(screen):
        parts.append((screen, len(groups) | PART_SCREEN, 0))
    return own.assembled(parts) if len(parts) > 1 else path


# iOS 26 and later fill these evenly by a variable value, see simsymbols.c: from the top, from the side, and up.
FILLED_EVENLY = {
    250: ["accessibility", "circle", "circle.circle", "circle.inset.filled", "largecircle.fill.circle", "record.circle",
          "smallcircle.fill.circle", "smallcircle.filled.circle"],
    251: ["heart", "bolt.heart"],
    252: ["thermometer", "thermometer.low", "thermometer.medium", "thermometer.high", "thermometer.sun", "thermometer.sun.fill",
          "thermometer.snowflake"],
}


def evenly(path, kind):
    parts = list(getattr(path, "parts", None) or [(path, 0, 0)])
    at = 0 if kind == 252 else len(parts) - 1
    part, layer, _ = parts[at]
    if len(list(part.contours)) != (1 if kind == 252 else 2):
        return path  # the parts touch: only at widths that are tried and not used, which the tests check
    parts[at] = (part, layer, kind)
    return own.assembled(parts)


def source_of(text):
    base = text.split("|")[0].rstrip("!")
    return ("this project", base.split(":")[1]) if base.startswith(("own:", "soft:")) else ("Phosphor Icons 2.1.1 (MIT)", base)


PART_SCREEN = 0x40  # only drawn when the layers have colours of their own

# The share of the ink fits, but the parts are the wrong ones.
WHOLE = {"list.dash", "list.triangle", "text.append", "character.text.justify", "person.2", "person.2.fill", "entry.lever.keypad",
         "switch.2", "person.and.background.dotted", "sun.haze.fill", "lightbulb.2", "sunrise", "sunset", "battery.75", "battery.75percent", "play.tv"}
MEASURED = json.loads((ROOT / "data/measurements.json").read_text())["symbols"]
LAYERS = json.loads((ROOT / "data/layers.json").read_text())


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
                corner = corner_of(badge_name)
                key = f"badge({art},{badge},{corner})"
                extra = [BADGES[badge][0]] if BADGES[badge][0] else []
                for made in (badge_name, *aliases):  # Apple uses both orders
                    add(made, key, lambda w, art=art, badge=badge, corner=corner: badged(recipe(art, w), badge, w, corner), key, stand_in,
                        [art, "own:badge", *extra])
    for name, (key, fixed) in VARIABLE.items():
        for full in (name, name + ".fill"):
            if full in icons and full not in NOT_VARIABLE:
                art, draw, *rest = icons[full]
                icons[full] = (f"{art}#{name}", lambda w, draw=draw, key=key, fixed=fixed, full=full: varied(draw(w), key, fixed, full), *rest)
    for name, share in LAYERS.items():
        if name in icons and name in PICKED:
            art, draw, *rest = icons[name]
            icons[name] = (f"{art}/{PICKED[name]}", lambda w, draw=draw, spec=PICKED[name]: picked(draw(w), spec, draw(16)), *rest)
        elif name in icons and name not in WHOLE:
            art, draw, *rest = icons[name]
            rule = split_rule(draw(16), share)
            if rule:
                icons[name] = (f"{art}/{rule}", lambda w, draw=draw, rule=rule, model=split(draw(16), rule): split_like(draw(w), rule, model), *rest)
    for kind, names in FILLED_EVENLY.items():
        for name in names:
            art, draw, *rest = icons[name]
            icons[name] = (f"{art}~{kind}", lambda w, draw=draw, kind=kind: evenly(draw(w), kind), *rest)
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
    parts = getattr(path, "parts", None) or [(path, 0, 0)]
    lengths = [sum(1 for _ in part) for part, _, _ in parts]
    assert sum(lengths) == len(verbs)
    raw = struct.pack("<4hHHH", *bounds, len(verbs), len(points), len(parts) if len(parts) > 1 or parts[0][2] else 0) + struct.pack(f"<{len(points)}h", *points) + bytes(verbs)
    if len(parts) > 1 or parts[0][2]:
        for i, (length, (_, layer, step)) in enumerate(zip(lengths, parts)):
            raw += struct.pack("<HBB", length, layer | (0x80 if i == 0 and path.sign else 0), step)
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
        share = LAYERS.get(name, (1, 0, 0))
        flags |= (share[2] > share[1]) << 15  # the layer behind takes the third colour
        flags |= name.startswith(("battery.25", "battery.50", "battery.75")) << 14  # colours the other way round before iOS 26
        plain = name.removeprefix("=")
        checked = name in measured or name.startswith("=") and enclosed
        for i, shape in enumerate(SHAPES):
            for j, full in enumerate((f"{plain}.{shape}", f"{plain}.{shape}.fill")):
                flags |= (not checked or full in enclosed) << (1 + 2 * i + j)
        outer = glyph(key, strokes_for(drawing(key), size))
        # Names that never appear in a shape need no second drawing.
        inside = glyph(inner, strokes_inside(drawing(inner))) if flags >> 1 & 1023 else outer
        table += struct.pack("<IHHHHHhhh", len(names), outer, inside, flags, round(width * 100),
                             round(height * 100), round(baseline * 100), round(left * 100), round(right * 100))
        names += name.encode() + b"\0"
    names += b"\0" * (-len(names) % 4)
    glyph_table = b"".join(struct.pack("<9I", *entry) for entry in glyphs)
    header = struct.pack("<4sIII", b"SYM4", len(ordered), len(glyphs), len(names))
    (ROOT / "data/symbols.bin").write_bytes(header + table + glyph_table + names + blob)

    with open(ROOT / "data/icons.tsv", "w") as out:
        out.write("name\tmatch\tartwork\tlicense\n")
        for name, (_, _, _, stand_in, sources) in ordered:
            extra = [i.lstrip("-").split("^")[0] for s in sources for i in re.findall(r"\|(?:with|over|front)=([^|@]+)", s)
                     if not i.isdigit()]
            extra += ["own:digits" for s in sources if re.search(r"\|with=\d", s)]
            extra += [BADGES[b][0] for s in sources for b in re.findall(r"\|badge=([^|]+)", s) if BADGES[b][0]]
            seen = list(dict.fromkeys(source_of(s) for s in sources + extra))
            out.write(f"{name}\t{'stand-in' if stand_in else 'match'}\t{', '.join(s[1] for s in seen)}\t"
                      f"{'; '.join(dict.fromkeys(s[0] for s in seen))}\n")
    public = [n for n, _ in ordered if not n.startswith("=")]
    print(f"{len(public)} names ({sum(icons[n][3] for n in public)} stand-ins), {len(glyphs)} drawings, "
          f"{(len(header) + len(table) + len(glyph_table) + len(names) + len(blob)) / 1e6:.2f} MB")


main()
