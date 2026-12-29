"""Icons drawn for this project, for shapes Phosphor lacks. Same 256-unit box and stroke widths as Phosphor.

Each function takes the stroke width and whether the solid version is wanted, and returns a pathops.Path.
They are plain geometry (lines, arcs, rounded rectangles). Nothing here was traced from Apple's artwork.
"""
import math

import pathops
from pathops import LineCap, LineJoin, Path, PathOp

K = 0.5522847498


def stroke(path, width):
    out = Path(path)
    out.stroke(width, LineCap.ROUND_CAP, LineJoin.ROUND_JOIN, 4)
    out.convertConicsToQuads(0.05)
    out.simplify()
    return out


def union(*paths):
    out = Path()
    for path in paths:
        out = pathops.op(out, path, PathOp.UNION)
    return out


def subtract(a, b):
    return pathops.op(a, b, PathOp.DIFFERENCE)


def polyline(*points, closed=False):
    path = Path()
    path.moveTo(*points[0])
    for point in points[1:]:
        path.lineTo(*point)
    if closed:
        path.close()
    return path


def round_rect(x, y, w, h, rx, ry=None):
    ry = rx if ry is None else ry
    cx, cy = rx * (1 - K), ry * (1 - K)
    p = Path()
    p.moveTo(x + rx, y)
    p.lineTo(x + w - rx, y)
    p.cubicTo(x + w - cx, y, x + w, y + cy, x + w, y + ry)
    p.lineTo(x + w, y + h - ry)
    p.cubicTo(x + w, y + h - cy, x + w - cx, y + h, x + w - rx, y + h)
    p.lineTo(x + rx, y + h)
    p.cubicTo(x + cx, y + h, x, y + h - cy, x, y + h - ry)
    p.lineTo(x, y + ry)
    p.cubicTo(x, y + cy, x + cx, y, x + rx, y)
    p.close()
    return p


def disc(cx, cy, r):
    return round_rect(cx - r, cy - r, 2 * r, 2 * r, r)


def outlined(make, w, solid):
    """`make(inset)` returns the shape shrunk by inset. Outline of width w, or solid."""
    return make(0) if solid else subtract(make(0), make(w))


def box(x, y, bw, bh, r):
    return lambda i: round_rect(x + i, y + i, bw - 2 * i, bh - 2 * i, max(r - i, 1))


def arc(path, cx, cy, rx, ry, start, end, move=True):
    """Degrees, clockwise on screen, 0 = right."""
    steps = max(1, math.ceil(abs(end - start) / 90))
    d = math.radians((end - start) / steps)
    k = 4 / 3 * math.tan(d / 4)
    a = math.radians(start)
    point = (cx + rx * math.cos(a), cy + ry * math.sin(a))
    (path.moveTo if move else path.lineTo)(*point)
    for _ in range(steps):
        b = a + d
        path.cubicTo(cx + rx * (math.cos(a) - k * math.sin(a)), cy + ry * (math.sin(a) + k * math.cos(a)),
                     cx + rx * (math.cos(b) + k * math.sin(b)), cy + ry * (math.sin(b) - k * math.cos(b)),
                     cx + rx * math.cos(b), cy + ry * math.sin(b))
        a = b
    return path


def exclamation(cx, w):
    return union(stroke(polyline((cx, 48), (cx, 148)), w), disc(cx, 196, w * 0.75))


def exclamation2(w, solid):
    return union(exclamation(98, w), exclamation(158, w))


def exclamation3(w, solid):
    return union(exclamation(68, w), exclamation(128, w), exclamation(188, w))


def info(w, solid):
    return union(stroke(polyline((104, 108), (128, 108), (128, 200)), w), stroke(polyline((100, 200), (156, 200)), w),
                 disc(126, 60, w * 0.85))


def ellipsis(w, solid):
    r = 8 + w * 0.55
    return union(disc(52, 128, r), disc(128, 128, r), disc(204, 128, r))


def compact(w, solid):
    return stroke(polyline((112, 48), (144, 128), (112, 208)), w)


def play(w, solid):
    path = polyline((76, 44), (212, 128), (76, 212), closed=True)
    outer = union(path, stroke(path, 24))
    return outer if solid else subtract(outer, subtract(path, stroke(path, max(2 * w - 24, 0.5))))


def pause(w, solid):
    return union(outlined(box(56, 40, 56, 176, 14), w, solid), outlined(box(144, 40, 56, 176, 14), w, solid))


def rectangle(w, solid):
    return outlined(box(16, 40, 224, 176, 28), w, solid)


def rectangle_inset(w, solid):
    return union(rectangle(w, False), round_rect(20 + 2 * w, 44 + 2 * w, 216 - 4 * w, 168 - 4 * w, 8))


def play_rectangle(w, solid):
    path = polyline((108, 96), (164, 128), (108, 160), closed=True)
    glyph = union(path, stroke(path, 12))
    return subtract(rectangle(w, True), glyph) if solid else union(rectangle(w, False), glyph)


def capsule(w, solid):
    return outlined(box(8, 64, 240, 128, 64), w, solid)


def oval(w, solid):
    make = lambda i: round_rect(8 + i, 56 + i, 240 - 2 * i, 144 - 2 * i, 120 - i, 72 - i)
    return outlined(make, w, solid)


def app(w, solid):
    return outlined(box(32, 32, 192, 192, 50), w, solid)


def cross(w, solid):
    def make(i):
        arm = lambda x, y, bw, bh: round_rect(x + i, y + i, bw - 2 * i, bh - 2 * i, max(16 - i, 1))
        return union(arm(88, 24, 80, 208), arm(24, 88, 208, 80))
    return outlined(make, w, solid)


def circle_dotted(w, solid):
    dots = [disc(128 + 96 * math.cos(a), 128 + 96 * math.sin(a), w * 0.6)
            for a in (math.tau * i / 16 for i in range(16))]
    return union(*dots)


def small_filled_circle(w, solid):
    if solid:
        return subtract(disc(128, 128, 104), disc(128, 128, 36))
    return union(subtract(disc(128, 128, 104), disc(128, 128, 104 - w)), disc(128, 128, 36))


def lines_decrease2(w, solid):
    return union(stroke(polyline((40, 100), (216, 100)), w), stroke(polyline((88, 156), (168, 156)), w))


def circle_inset(w, solid):
    return union(subtract(disc(128, 128, 104), disc(128, 128, 104 - w)), disc(128, 128, 104 - 2.4 * w))


def skip(w, solid):
    """An open circle with an arrowhead at the top, turning anticlockwise; the number of seconds goes inside."""
    path = arc(Path(), 128, 140, 92, 92, -90, 205)
    head = polyline((152, 16), (120, 48), (152, 80))
    return union(stroke(path, w), stroke(head, w))


def speaker_wave_3(w, solid):
    box_shape = polyline((20, 100), (48, 100), (96, 60), (96, 196), (48, 156), (20, 156), closed=True)
    speaker = union(box_shape, stroke(box_shape, 16))
    if not solid:
        speaker = subtract(speaker, subtract(box_shape, stroke(box_shape, max(2 * w - 16, 0.5))))
    waves = [stroke(arc(Path(), 84, 128, r, r, -a, a), w) for r, a in ((56, 32), (94, 36), (132, 38))]
    return union(speaker, *waves)


def quote(cx, w):
    tail = stroke(arc(Path(), cx - 34, 128, 52, 60, -5, 62), w)
    return union(disc(cx, 120, 24 + w * 0.4), tail)


def quote_close(w, solid):
    return union(quote(88, w), quote(180, w))


def quote_open(w, solid):
    return quote_close(w, solid).transform(-1, 0, 0, -1, 256, 256)


def space(w, solid):
    return stroke(polyline((40, 128), (40, 168), (216, 168), (216, 128)), w)


def fallback(w, solid):
    """Shown for names with no icon: a dashed box with a question mark, so a gap is easy to see."""
    outline = Path()
    r, lo, hi = 32, 32, 224
    for cx, cy, a in ((lo + r, lo + r, 180), (hi - r, lo + r, 270), (hi - r, hi - r, 0), (lo + r, hi - r, 90)):
        arc(outline, cx, cy, r, r, a, a + 90)
    t = 104
    for a, b in (((t, lo), (256 - t, lo)), ((t, hi), (256 - t, hi)), ((lo, t), (lo, 256 - t)), ((hi, t), (hi, 256 - t))):
        outline.moveTo(*a)
        outline.lineTo(*b)
    mark = arc(Path(), 128, 106, 26, 26, 180, 400)
    mark.quadTo(128, 132, 128, 148)
    return union(stroke(outline, w), stroke(mark, w), disc(128, 178, w * 0.75))


# Capital letters and digits for "a.circle", "12.square" and so on: strokes on a grid, 144 units high.
T, M, B = 56, 128, 200


def _letters():
    def lines(*runs):
        def draw():
            p = Path()
            for run in runs:
                p.moveTo(*run[0])
                for q in run[1:]:
                    p.lineTo(*q)
            return p
        return draw

    def bowl(p, x0, x1, top, bottom):
        """A 'D' bowl: from (x0, top) round to (x0, bottom)."""
        r = (bottom - top) / 2
        p.moveTo(x0, top)
        arc(p, x1 - r, top + r, r, r, -90, 90, move=False)
        p.lineTo(x0, bottom)
        return p

    def b():
        p = bowl(Path(), 84, 168, T, 124)
        bowl(p, 84, 176, 124, B)
        p.moveTo(84, T); p.lineTo(84, B)
        return p

    def d():
        p = bowl(Path(), 72, 188, T, B)
        p.moveTo(72, T); p.lineTo(72, B)
        return p

    def p_():
        p = bowl(Path(), 84, 174, T, 136)
        p.moveTo(84, T); p.lineTo(84, B)
        return p

    def r_():
        p = p_()
        p.moveTo(134, 136); p.lineTo(174, B)
        return p

    def g():
        p = arc(Path(), 128, M, 66, 72, -45, -360)
        p.lineTo(140, M)
        return p

    def j():
        p = Path()
        p.moveTo(160, T); p.lineTo(160, 162)
        return arc(p, 124, 164, 36, 36, 0, 170, move=False)

    def q():
        p = arc(Path(), 128, M, 70, 72, 0, 360)
        p.close()
        p.moveTo(148, 160); p.lineTo(194, 206)
        return p

    def o():
        p = arc(Path(), 128, M, 70, 72, 0, 360)
        p.close()
        return p

    def s():
        p = arc(Path(), 128, 91, 44, 35, -25, -270)
        return arc(p, 128, 163, 48, 37, -90, 160, move=False)

    def u():
        p = Path()
        p.moveTo(74, T); p.lineTo(74, 146)
        arc(p, 128, 146, 54, 54, 180, 0, move=False)
        p.lineTo(182, T)
        return p

    return {
        "a": lines([(64, B), (128, T), (192, B)], [(84, 152), (172, 152)]), "b": b,
        "c": lambda: arc(Path(), 128, M, 66, 72, -45, -315), "d": d,
        "e": lines([(170, T), (86, T), (86, B), (170, B)], [(86, M), (160, M)]),
        "f": lines([(170, T), (88, T), (88, B)], [(88, M), (158, M)]), "g": g,
        "h": lines([(74, T), (74, B)], [(182, T), (182, B)], [(74, M), (182, M)]),
        "i": lines([(128, T), (128, B)]), "j": j,
        "k": lines([(82, T), (82, B)], [(174, T), (82, 144)], [(112, 116), (178, B)]),
        "l": lines([(92, T), (92, B), (168, B)]),
        "m": lines([(60, B), (60, T), (128, 156), (196, T), (196, B)]),
        "n": lines([(74, B), (74, T), (182, B), (182, T)]), "o": o, "p": p_, "q": q, "r": r_, "s": s,
        "t": lines([(72, T), (184, T)], [(128, T), (128, B)]), "u": u,
        "v": lines([(68, T), (128, B), (188, T)]),
        "w": lines([(44, T), (84, B), (128, 80), (172, B), (212, T)]),
        "x": lines([(74, T), (182, B)], [(182, T), (74, B)]),
        "y": lines([(68, T), (128, 132), (188, T)], [(128, 132), (128, B)]),
        "z": lines([(74, T), (180, T), (74, B), (182, B)]),
    }


def _digits():
    def d0():
        p = arc(Path(), 128, M, 46, 72, 0, 360)
        p.close()
        return p

    def d2():
        p = arc(Path(), 128, 98, 44, 42, 190, 395)
        p.lineTo(82, B); p.lineTo(176, B)
        return p

    def d3():
        p = arc(Path(), 126, 90, 40, 34, 200, 450)
        return arc(p, 126, 162, 46, 38, -90, 160)

    def d5():
        p = Path()
        p.moveTo(168, T); p.lineTo(98, T); p.lineTo(88, 124)
        return arc(p, 126, 154, 46, 46, 220, 510, move=False)

    def d6():
        p = arc(Path(), 128, 154, 46, 46, 0, 360)
        p.close()
        p.moveTo(156, T)
        p.quadTo(88, 92, 82, 154)
        return p

    def d8():
        p = arc(Path(), 128, 90, 38, 34, 0, 360)
        p.close()
        arc(p, 128, 162, 46, 38, 0, 360)
        p.close()
        return p

    return [d0, lambda: polyline((100, 80), (136, T), (136, B)), d2, d3,
            lambda: polyline((178, 162), (76, 162), (148, T), (148, B)), d5, d6,
            lambda: polyline((80, T), (176, T), (112, B)), d8,
            lambda: d6().transform(-1, 0, 0, -1, 256, 256)]


LETTERS = _letters()
DIGITS = _digits()


def letter(name, w):
    return stroke(LETTERS[name](), w)


def number(value, w):
    text = str(value)
    if len(text) == 1:
        return stroke(DIGITS[value](), w)
    left, right = (stroke(DIGITS[int(c)](), w) for c in text)
    return union(left.transform(1, 0, 0, 1, -62, 0), right.transform(1, 0, 0, 1, 62, 0))
