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


def combine(a, b, operation):
    # Edges that almost coincide can make the operation fail. Moving one shape by a hair helps.
    for shift in (0, 0.013, -0.017, 0.031, -0.043):
        try:
            return pathops.op(a, b.transform(1, 0, 0, 1, shift, shift * 0.7) if shift else b, operation)
        except pathops.PathOpsError:
            pass
    raise pathops.PathOpsError("cannot combine these shapes")


def union(*paths):
    out = Path()
    for path in paths:
        out = combine(out, path, PathOp.UNION)
    return out


def subtract(a, b):
    return combine(a, b, PathOp.DIFFERENCE)


class Layered(Path):
    """A drawing made of parts that must not overlap. parts: (path, layer, step), see layered() and generate.py's VARIABLE.
    `sign`: the holes in the front layer are a sign, such as a plus on a disc."""
    parts, sign = (), False

    def transform(self, *matrix):
        return assembled([(path.transform(*matrix), layer, step) for path, layer, step in self.parts], self.sign)


def assembled(parts, sign=False):
    path = Layered()
    path.parts, path.sign = parts, sign
    for part, _, _ in parts:
        path.addPath(part)
    return path


def layered(front, rest, sign=False):
    """Two colour layers: a badge or slash, and the rest."""
    return assembled([(front, 0, 0), (rest, 1, 0)], sign)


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
    return union(outlined(box(56, 40, 56, 176, 20), w, solid), outlined(box(144, 40, 56, 176, 20), w, solid))


def rectangle(w, solid):
    return outlined(box(16, 40, 224, 176, 38), w, solid)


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


def lines(w, *runs):
    """Horizontal lines, each (x0, x1, y)."""
    return union(*(stroke(polyline((a, y), (b, y)), w) for a, b, y in runs))


def ring(cx, cy, r, w, solid=False):
    return disc(cx, cy, r) if solid else subtract(disc(cx, cy, r), disc(cx, cy, r - w))


def smooth(points):
    """A curve through turning points: flat at each one."""
    path = Path()
    path.moveTo(*points[0])
    for (x0, y0), (x1, y1) in zip(points, points[1:]):
        middle = (x0 + x1) / 2
        path.cubicTo(middle, y0, middle, y1, x1, y1)
    return path


def cut_or_add(base, detail, solid):
    return subtract(base, detail) if solid else union(base, detail)


def page(w, solid):
    return outlined(box(44, 24, 168, 208, 24), w, solid)


def page_text(w, solid):
    return cut_or_add(page(w, solid), lines(w, (88, 168, 84), (88, 168, 124), (88, 136, 164)), solid)


def page_rich(w, solid):
    picture = round_rect(84, 64, 88, 56, 8)
    return cut_or_add(page(w, solid), union(picture, lines(w, (88, 168, 152), (88, 168, 188))), solid)


def rect_stack(w, solid):
    return union(outlined(box(20, 92, 216, 140, 24), w, solid), lines(w, (48, 208, 60), (76, 180, 28)))


def square_stack(w, solid):
    return union(outlined(box(40, 84, 176, 152, 28), w, solid), lines(w, (64, 192, 54), (84, 172, 24)))


def rects3(w, solid):
    return union(*(outlined(box(*r, 26), w, solid) for r in ((12, 48, 124, 160), (152, 48, 92, 72), (152, 136, 92, 72))))


def cells(columns, rows, size, gap, w, solid):
    left, top = 128 - (columns * size + (columns - 1) * gap) / 2, 128 - (rows * size + (rows - 1) * gap) / 2
    return union(*(outlined(box(left + c * (size + gap), top + r * (size + gap), size, size, 17), w, solid)
                   for c in range(columns) for r in range(rows)))


def cells_3x2(w, solid):
    return cells(3, 2, 68, 14, w * 0.9, solid)


def cells_4x3(w, solid):
    return cells(4, 3, 50, 12, w * 0.85, solid)


def split_3x1(w, solid):
    bars = union(*(round_rect(x, 30, w * 0.9, 196, 1) for x in (88 - w * 0.45, 168 - w * 0.45)))
    return cut_or_add(rectangle(w, solid), pathops.op(bars, round_rect(20, 44, 216, 168, 4), PathOp.INTERSECTION), solid)


def squares_below_lines(w, solid):
    squares = union(*(outlined(box(x, 148, 64, 64, 17), w * 0.9, solid) for x in (20, 96, 172)))
    return union(squares, lines(w, (28, 228, 52), (28, 228, 100)))


def wave_path(w, solid):
    return stroke(smooth([(20, 128), (52, 92), (84, 176), (120, 36), (156, 220), (188, 84), (214, 144), (236, 124)]), w)


def tortoise(w, solid):
    shell = arc(Path(), 112, 168, 84, 96, 180, 360)
    shell.close()
    body = union(shell, stroke(shell, 16))
    if not solid:
        body = subtract(body, subtract(shell, stroke(shell, max(2 * w - 16, 1))))
        body = union(body, stroke(polyline((84, 80), (100, 128), (72, 164)), w), stroke(polyline((140, 80), (124, 128), (152, 164)), w),
                     stroke(polyline((100, 128), (124, 128)), w))
    else:
        body = subtract(body, union(stroke(polyline((84, 64), (100, 128), (72, 184)), 9), stroke(polyline((140, 64), (124, 128), (152, 184)), 9),
                                    stroke(polyline((100, 128), (124, 128)), 9)))
    head = outlined(lambda i: round_rect(196 + i, 104 + i, 52 - 2 * i, 60 - 2 * i, 25 - i), w, solid)
    legs = union(stroke(polyline((60, 176), (52, 204), (80, 204)), w), stroke(polyline((164, 176), (156, 204), (184, 204)), w))
    return union(subtract(head, shell), body, legs)


def plus_minus(w, solid):
    return union(stroke(polyline((128, 36), (128, 148)), w), lines(w, (72, 184, 92), (72, 184, 208)))


def two_sizes(w, solid):
    small = letter("a", w * 1.8).transform(0.55, 0, 0, 0.55, -4, 90)
    return union(small, letter("a", w).transform(1, 0, 0, 1, 52, 0))


def letters_abc(w, solid):
    return union(*(letter(c, w * 1.7).transform(0.6, 0, 0, 0.6, 128 - 76.8 + (i - 1) * 86, 51) for i, c in enumerate("abc")))


def letter_a(w, solid):
    return letter("a", w)


def letter_cursor(w, solid):
    bar = stroke(polyline((200, 40), (200, 216)), w)
    return union(letter("a", w).transform(1, 0, 0, 1, -44, 0), bar)


def clock_hands(w, solid):
    return stroke(polyline((128, 72), (128, 136), (176, 160)), w)


def two_lines(w, solid):
    return lines(w, (40, 216, 100), (40, 216, 156))


def caption_lines(w, solid):
    return lines(w, (40, 108, 104), (148, 216, 104), (40, 76, 152), (116, 216, 152))


def zzz(w, solid):
    z = letter("z", w * 1.5)
    return union(z.transform(0.75, 0, 0, 0.75, 70, -20), z.transform(0.5, 0, 0, 0.5, 0, 110))


def dot(w, solid):
    return disc(128, 128, 60)


def slash(w, solid):
    return stroke(polyline((56, 200), (200, 56)), w)


def outlet_b(w, solid):
    slots = union(stroke(polyline((96, 88), (96, 124)), w), stroke(polyline((160, 88), (160, 124)), w))
    ground = arc(Path(), 128, 168, 16, 16, 180, 360)
    ground.lineTo(144, 180)
    ground.lineTo(112, 180)
    ground.close()
    return cut_or_add(app(w, solid), union(slots, ground, stroke(ground, 6)), solid)


def bubbles(w, solid):
    return union(ring(92, 96, 64, w, solid), ring(196, 72, 32, w, solid), ring(172, 172, 44, w, solid), ring(88, 208, 22, w, solid))


def triangle_inset(w, solid):
    path = polyline((128, 40), (228, 212), (28, 212), closed=True)
    outer = union(path, stroke(path, 24))
    hollow = subtract(outer, subtract(path, stroke(path, max(2 * w - 24, 0.5))))
    inner = polyline((128, 104), (176, 186), (80, 186), closed=True)
    return union(hollow, inner, stroke(inner, 10))


def phone_platter(w, solid):
    return union(outlined(box(60, 16, 136, 224, 28), w, False), round_rect(66 + 1.6 * w, 156, 124 - 3.2 * w, 76 - 1.6 * w, 12))


def phone_platter_top(w, solid):
    return phone_platter(w, False).transform(1, 0, 0, -1, 0, 256)


def switches(w, solid):
    def one(y, right):
        outer = box(28, y, 200, 88, 44)
        knob = disc(184 if right else 72, y + 44, 24)
        return cut_or_add(outlined(outer, w, solid), knob, solid)
    return union(one(28, False), one(140, True))


def level(w, solid):
    marks = union(*(stroke(polyline((x, 84), (x, 172)), w * 0.8) for x in (92, 164)))
    return cut_or_add(outlined(box(8, 72, 240, 112, 56), w, solid), union(marks, disc(128, 128, 20)), solid)


def dial(w, solid, angle):
    """A knob with marks around it, pointing at `angle`."""
    a = math.radians(angle)
    pointer = stroke(polyline((128 + 18 * math.cos(a), 140 + 18 * math.sin(a)), (128 + 44 * math.cos(a), 140 + 44 * math.sin(a))), w)
    marks = union(*(disc(128 + 100 * math.cos(t), 140 + 100 * math.sin(t), w * 0.62)
                    for t in (math.radians(135 + 270 * i / 10) for i in range(11))))
    return union(cut_or_add(ring(128, 140, 68, w, solid), pointer, solid), marks)


def dial_min(w, solid):
    return dial(w, solid, 135)


def dial_low(w, solid):
    return dial(w, solid, 190)


def dial_medium(w, solid):
    return dial(w, solid, -90)


def dial_high(w, solid):
    return dial(w, solid, 45)


def needle(w, solid, percent):
    a = math.radians(135 + 270 * percent / 100)
    marks = union(*(disc(128 + 72 * math.cos(t), 128 + 72 * math.sin(t), w * 0.6)
                    for t in (math.radians(135 + 270 * i / 8) for i in range(9)) if abs(t - a) > 0.1))
    hand = stroke(polyline((128, 128), (128 + 66 * math.cos(a), 128 + 66 * math.sin(a))), w)
    return cut_or_add(circle_of(w, solid), union(marks, hand, disc(128, 128, w * 1.1)), solid)


def circle_of(w, solid):
    return ring(128, 128, 104, w, solid)


def needle_0(w, solid):
    return needle(w, solid, 0)


def needle_33(w, solid):
    return needle(w, solid, 33)


def needle_50(w, solid):
    return needle(w, solid, 50)


def needle_67(w, solid):
    return needle(w, solid, 67)


def needle_100(w, solid):
    return needle(w, solid, 100)


def corners(w, solid):
    path = Path()
    r, lo, hi, leg = 28, 32, 224, 28
    for cx, cy, a, before, after in (
            (lo + r, lo + r, 180, (lo, lo + r + leg), (lo + r + leg, lo)), (hi - r, lo + r, 270, (hi - r - leg, lo), (hi, lo + r + leg)),
            (hi - r, hi - r, 0, (hi, hi - r - leg), (hi - r - leg, hi)), (lo + r, hi - r, 90, (lo + r + leg, hi), (lo, hi - r - leg))):
        path.moveTo(*before)
        arc(path, cx, cy, r, r, a, a + 90, move=False)
        path.lineTo(*after)
    return stroke(path, w)


def bars(w, solid):
    k = w / 16
    return union(*(round_rect(x, 48, b * (0.6 + 0.4 * k), 160, 3) for x, b in
                   ((24, 18), (54, 8), (74, 8), (96, 20), (130, 8), (150, 18), (182, 8), (202, 8), (220, 14))))


def waves3(w, solid):
    return union(*(stroke(arc(Path(), -8, 128, r, r, -a, a), w) for r, a in ((72, 34), (124, 38), (176, 40))))


def plus_waves(w, solid):
    mark = union(stroke(polyline((60, 104), (60, 152)), 14), stroke(polyline((36, 128), (84, 128)), 14))
    waves = [stroke(arc(Path(), 44, 128, r, r, -a, a), w) for r, a in ((96, 36), (144, 38), (192, 38))]
    return layered(subtract(disc(60, 128, 52), mark), union(*waves), sign=True)


def router(w, solid):
    light = disc(188, 192, 9)
    waves = [stroke(arc(Path(), 128, 140, r, r, -90 - a, -90 + a), w) for r, a in ((44, 45), (84, 45), (124, 42))]
    return union(cut_or_add(outlined(box(24, 156, 208, 72, 20), w, solid), light, solid), *waves)


def share_waves(w, solid):
    return union(*(stroke(arc(Path(), 128, 116, r, r, a, b), w) for r in (68, 104) for a, b in ((130, 230), (-50, 50))))


def airplay_audio(w, solid):
    path = polyline((128, 164), (180, 224), (76, 224), closed=True)
    arcs = [stroke(arc(Path(), 128, 128, r, r, 140, 400), w) for r in (100, 64, 28)]
    return union(path, stroke(path, 14), *arcs)


def text_quote(w, solid):
    mark = quote_open(24, False).transform(0.6, 0, 0, 0.6, -4, 0)
    return union(mark, lines(w, (144, 224, 76), (36, 224, 128), (36, 224, 180)))


def list_triangles(w, solid):
    marks = [play(w, True).transform(0.24, 0, 0, 0.24, 10, y - 31) for y in (64, 128, 192)]
    return union(*marks, lines(w, (88, 224, 64), (88, 224, 128), (88, 224, 192)))


def list_indent(w, solid):
    return union(disc(36, 64, w * 0.75), disc(76, 128, w * 0.75), disc(76, 192, w * 0.75),
                 lines(w, (76, 224, 64), (116, 224, 128), (116, 224, 192)))


def floor_lamp(w, solid):
    path = polyline((104, 28), (152, 28), (188, 96), (68, 96), closed=True)
    outer = union(path, stroke(path, 16))
    shade = outer if solid else subtract(outer, subtract(path, stroke(path, max(2 * w - 16, 0.5))))
    return union(shade, stroke(polyline((128, 96), (128, 228)), w), lines(w, (88, 168, 228)))


def live_photo(w, solid):
    dots = union(*(disc(128 + 100 * math.cos(a), 128 + 100 * math.sin(a), w * 0.36)
                   for a in (math.tau * i / 40 for i in range(40))))
    return union(dots, ring(128, 128, 72, w), disc(128, 128, 32))


def hexagon_grid(w, solid):
    r = 34
    return union(ring(128, 128, r, w * 0.85, solid), *(ring(128 + 80 * math.cos(a), 128 + 80 * math.sin(a), r, w * 0.85, solid)
                                                       for a in (math.tau * i / 6 for i in range(6))))


def sd_card(w, solid):
    path = polyline((100, 36), (196, 36), (196, 220), (60, 220), (60, 76), closed=True)
    outer = union(path, stroke(path, 24))
    card = outer if solid else subtract(outer, subtract(path, stroke(path, max(2 * w - 24, 0.5))))
    pins = union(*(stroke(polyline((x, 72), (x, 104)), w) for x in (108, 138, 168)))
    return cut_or_add(card, pins, solid)


def escape(w, solid):
    path = arc(Path(), 136, 136, 88, 88, -85, 175)
    return union(stroke(path, w), stroke(polyline((144, 144), (52, 52)), w), stroke(polyline((52, 108), (52, 52), (108, 52)), w))


def app_dashed(w, solid):
    outline = Path()
    r, lo, hi = 50, 32, 224
    for cx, cy, a in ((lo + r, lo + r, 180), (hi - r, lo + r, 270), (hi - r, hi - r, 0), (lo + r, hi - r, 90)):
        arc(outline, cx, cy, r, r, a + 8, a + 82)
    for a, b in (((112, lo), (144, lo)), ((112, hi), (144, hi)), ((lo, 112), (lo, 144)), ((hi, 112), (hi, 144))):
        outline.moveTo(*a)
        outline.lineTo(*b)
    return stroke(outline, w)


def face(w, solid):
    return union(disc(96, 108, 13), disc(160, 108, 13), stroke(arc(Path(), 128, 128, 48, 44, 25, 155), w))


def art_frame(w, solid):
    return union(outlined(box(20, 20, 216, 216, 16), w, False), outlined(box(20 + 2.2 * w, 20 + 2.2 * w, 216 - 4.4 * w, 216 - 4.4 * w, 6), w * 0.7, False))


def rain(w, count, length):
    left = 128 - (count - 1) * 20
    return union(*(stroke(polyline((left + 40 * i + length * 0.25, 196 - length / 2), (left + 40 * i - length * 0.25, 196 + length / 2)), w)
                   for i in range(count)))


def drizzle(w, solid):
    return union(rain(w, 4, 14), rain(w, 3, 14).transform(1, 0, 0, 1, 0, 36))


def heavy_rain(w, solid):
    return rain(w, 4, 64)


def rain_beside_bolt(w, solid):
    return union(stroke(polyline((76, 184), (60, 220)), w), stroke(polyline((196, 184), (180, 220)), w))


def small_circle(w, solid):
    return ring(128, 128, 56, w, solid)


def skateboard(w, solid):
    deck = stroke(polyline((16, 96), (44, 128), (212, 128), (240, 96)), w * (1.6 if solid else 1))
    return union(deck, ring(72, 164, 24, w, solid), ring(184, 164, 24, w, solid))


def slider_below(w, solid):
    line = subtract(lines(w, (28, 228, 204)), disc(96, 204, 34))
    return union(outlined(box(20, 32, 216, 124, 24), w, solid), line, ring(96, 204, 24, w, solid))


def fridge(w, solid):
    detail = union(round_rect(64, 100 - w / 2, 128, w, 1), stroke(polyline((88, 60), (88, 76)), w), stroke(polyline((88, 128), (88, 160)), w))
    return cut_or_add(outlined(box(56, 20, 144, 216, 24), w, solid), detail, solid)


def warning_badge(w, solid):
    path = polyline((128, 48), (224, 212), (32, 212), closed=True)
    return subtract(union(path, stroke(path, 32)), union(stroke(polyline((128, 104), (128, 148)), 22), disc(128, 184, 14)))


def scribble_line(w, solid):
    return stroke(smooth([(24, 100), (72, 40), (112, 100), (152, 40), (224, 72)]), w)


def poly(points, w, solid, round_by=12):
    """A closed shape with rounded corners, outlined inside its edge."""
    path = polyline(*points, closed=True)
    outer = union(path, stroke(path, round_by))
    return outer if solid else subtract(outer, subtract(path, stroke(path, max(2 * w - round_by, 0.5))))


def person_figure(w, head, *limbs, r=24):
    return union(ring(*head, r, w), *(stroke(polyline(*limb), w) for limb in limbs))


def figure_wave(w, solid):
    return person_figure(w, (120, 44), [(120, 84), (120, 156)], [(120, 156), (92, 232)], [(120, 156), (148, 232)],
                         [(120, 92), (76, 112), (68, 160)], [(120, 92), (168, 92), (188, 36)])


def figure_yoga(w, solid):
    return person_figure(w, (128, 60), [(128, 96), (128, 232)], [(128, 100), (80, 72), (120, 16)],
                         [(128, 100), (176, 72), (136, 16)], [(128, 160), (184, 172), (132, 196)])


def figure_lotus(w, solid):
    return person_figure(w, (128, 48), [(128, 88), (128, 168)], [(128, 96), (84, 128), (56, 176)], [(128, 96), (172, 128), (200, 176)],
                         [(128, 168), (40, 208), (152, 224)], [(128, 168), (216, 208), (104, 224)])


def figure_cooldown(w, solid):
    return person_figure(w, (120, 44), [(120, 84), (120, 232)], [(120, 150), (140, 208), (188, 176)], [(120, 92), (164, 128), (188, 176)],
                         [(120, 92), (68, 116)])


def figure_barbell(w, solid):
    bar = union(lines(w, (28, 228, 40)), *(stroke(polyline((x, 16), (x, 64)), w * 1.5) for x in (52, 204)))
    return union(bar, person_figure(w, (128, 84), [(128, 124), (128, 172)], [(128, 172), (96, 236)], [(128, 172), (160, 236)],
                                    [(128, 128), (84, 104), (88, 44)], [(128, 128), (172, 104), (168, 44)], r=22))


def figure_stairs(w, solid):
    steps = stroke(polyline((28, 232), (84, 232), (84, 196), (140, 196), (140, 160), (196, 160), (196, 124), (232, 124)), w)
    return union(steps, person_figure(w, (112, 32), [(108, 68), (96, 124)], [(96, 124), (128, 132), (124, 168)], [(96, 124), (80, 160), (48, 196)],
                                      [(108, 72), (140, 96), (168, 84)], [(108, 72), (72, 100)], r=20))


def figure_bowling(w, solid):
    return union(disc(212, 196, 24), person_figure(w, (152, 48), [(136, 80), (92, 136)], [(92, 136), (140, 164), (132, 228)],
                                                   [(92, 136), (72, 188), (24, 212)], [(136, 84), (168, 132), (188, 164)], [(136, 84), (88, 84), (60, 52)]))


def adults_and_child(w, xs):
    small = person_figure(w / 0.6, (128, 44), [(128, 84), (128, 156)], [(128, 156), (100, 232)], [(128, 156), (156, 232)], r=28)
    child = small.transform(0.6, 0, 0, 0.6, 128 - 76.8, 232 - 139.2)
    shapes = [child]
    for x in xs:
        d = 1 if x < 128 else -1
        shapes.append(person_figure(w, (x, 40), [(x, 80), (x, 152)], [(x, 152), (x - 20, 232)], [(x, 152), (x + 20, 232)],
                                    [(x, 88), (x + d * 28, 124), (128 - d * 6, 152)], [(x, 88), (x - d * 28, 148)]))
    return union(*shapes)


def family_3(w, solid):
    return adults_and_child(w, (48, 208))


def family_2(w, solid):
    return adults_and_child(w, (56,))


def lips(w, solid):
    path = Path()
    path.moveTo(16, 124)
    path.cubicTo(56, 108, 76, 68, 104, 68)
    path.cubicTo(116, 68, 120, 78, 128, 78)
    path.cubicTo(136, 78, 140, 68, 152, 68)
    path.cubicTo(180, 68, 200, 108, 240, 124)
    path.cubicTo(208, 168, 172, 192, 128, 192)
    path.cubicTo(84, 192, 48, 168, 16, 124)
    path.close()
    shape = outlined(lambda i: union(path, stroke(path, 8)) if not i else subtract(path, stroke(path, 2 * i - 8)), w, solid)
    return cut_or_add(shape, stroke(smooth([(48, 124), (128, 132), (208, 124)]), w), solid)


def earbuds(w, solid):
    def bud():
        return union(round_rect(44, 32, 68, 76, 34), round_rect(84, 60, 28, 164, 14))
    left = bud()
    if not solid:
        left = subtract(left, subtract(left, stroke(left, 2 * w)))
    return union(left, left.transform(-1, 0, 0, 1, 256, 0))


def metering(w, solid):
    side = [stroke(arc(Path(), 128, 128, 52, 52, a, b), w) for a, b in ((130, 230), (-50, 50))]
    return union(rectangle(w, False), disc(128, 128, 22), *side)


def clock_feet(w, solid):
    return union(stroke(polyline((72, 212), (52, 236)), w), stroke(polyline((184, 212), (204, 236)), w))


def ant(w, solid):
    body = union(*(outlined((lambda cy, rx, ry: lambda i: round_rect(128 - rx + i, cy - ry + i, 2 * (rx - i), 2 * (ry - i), rx - i, ry - i))(*p), w, solid)
                   for p in ((64, 28, 24), (116, 22, 28), (192, 34, 46))))
    legs = [stroke(polyline((128 + d * 22, y0), (128 + d * 64, y1), (128 + d * 80, y2)), w)
            for d in (-1, 1) for y0, y1, y2 in ((104, 84, 48), (120, 124, 148), (134, 160, 208))]
    feelers = [stroke(polyline((128 + d * 14, 44), (128 + d * 36, 16)), w) for d in (-1, 1)]
    return union(body, *legs, *feelers)


def lodge(w, solid):
    roof = stroke(polyline((12, 128), (128, 60), (244, 128)), w)
    walls = poly([(44, 124), (128, 76), (212, 124), (212, 196), (44, 196)], w, solid)
    return union(roof, cut_or_add(walls, round_rect(110, 140, 36, 62, 3), solid))


def desk_lamp(w, solid):
    shade = poly([(132, 36), (184, 72), (176, 120), (104, 72)], w, solid)
    return union(shade, stroke(polyline((112, 56), (48, 116), (96, 220)), w), lines(w, (48, 168, 224)))


def sink(w, solid):
    basin = poly([(28, 140), (228, 140), (204, 212), (52, 212)], w, solid, 20)
    return union(basin, stroke(arc(polyline((92, 136), (92, 68)), 122, 68, 30, 30, 180, 360, move=False), w),
                 stroke(polyline((152, 68), (152, 92)), w))


def pan(w, solid):
    body = ring(96, 128, 80, w, solid)
    inner = ring(96, 128, 48, w)
    return union(cut_or_add(body, inner, solid), stroke(polyline((184, 128), (244, 128)), w * 1.8))


def burners(w, solid):
    marks = union(*(ring(x, y, 24, w * 0.9) for x in (80, 176) for y in (92, 164)))
    return cut_or_add(rectangle(w, solid), marks, solid)


def hearth(w, solid):
    frame = union(lines(w * 1.6, (20, 236, 44)), stroke(polyline((40, 48), (40, 220), (80, 220), (80, 96), (176, 96), (176, 220), (216, 220), (216, 48)), w))
    fill = subtract(round_rect(32, 44, 192, 184, 6), round_rect(80, 96, 96, 140, 4))
    return union(frame, fill) if solid else frame


def mug(w, solid):
    handle = subtract(round_rect(150, 84, 86, 96, 36), round_rect(150 - w, 84 + w, 86, 96 - 2 * w, 36 - w))
    return union(subtract(handle, round_rect(36, 48, 140, 164, 28)), outlined(box(36, 48, 140, 164, 28), w, solid))


def water_bottle(w, solid):
    body = outlined(box(76, 84, 104, 152, 24), w, solid)
    return union(cut_or_add(body, round_rect(76, 140, 104, w, 1), solid), outlined(box(92, 48, 72, 40, 8), w, solid), stroke(polyline((112, 24), (144, 24)), w))


def bus_2(w, solid):
    detail = union(round_rect(52, 72, 152, w, 1), round_rect(52, 128, 152, w, 1), disc(84, 184, 11), disc(172, 184, 11))
    wheels = union(round_rect(64, 212, 28, 32, 6), round_rect(164, 212, 28, 32, 6))
    return union(cut_or_add(outlined(box(48, 16, 160, 208, 26), w, solid), detail, solid), wheels)


def train_side(w, solid):
    path = Path()
    path.moveTo(8, 72)
    path.lineTo(136, 72)
    path.cubicTo(188, 72, 244, 120, 244, 156)
    path.cubicTo(244, 172, 232, 180, 216, 180)
    path.lineTo(8, 180)
    body = stroke(path, w)
    if solid:
        path.close()
        body = union(body, path)
    windows = union(*(round_rect(x, 100, 36, 32, 6) for x in (28, 80)), polyline((136, 100), (156, 100), (200, 132), (136, 132), closed=True))
    return union(cut_or_add(body, windows, solid), lines(w, (8, 244, 212)))


def pickup(w, solid):
    body = poly([(16, 116), (108, 116), (108, 76), (160, 76), (192, 116), (240, 124), (240, 172), (16, 172)], w, solid)
    window = polyline((124, 92), (152, 92), (172, 116), (124, 116), closed=True)
    wheels = [disc(72, 176, 34), disc(192, 176, 34)]
    body = subtract(subtract(subtract(body, window) if solid else body, wheels[0]), wheels[1])
    return union(body, ring(72, 176, 24, w, solid), ring(192, 176, 24, w, solid))


def thermometer(w, level):
    """A glass tube with a column inside. Thick lines grow outwards, so that the column stays apart."""
    line, more = min(w, 20), max(0, w - 20)
    def body(d):  # d inside the outline of the tube
        return union(round_rect(94 + d, 12 + d, 68 - 2 * d, 172, 34 - d), disc(128, 190, 54 - d))
    room = line + 9
    column = union(stroke(polyline((128, level), (128, 190)), max(9, 68 - 2 * room)), disc(128, 190, 54 - room))
    return union(subtract(body(-more), body(line)), column)


def thermometer_low(w, solid):
    return thermometer(w, 136)


def thermometer_medium(w, solid):
    return thermometer(w, 96)


def thermometer_high(w, solid):
    return thermometer(w, 56)


def laurel(w, solid):
    stem = arc(Path(), 208, 116, 132, 116, 100, 205)
    leaves = []
    for a, size in ((112, 30), (136, 32), (160, 32), (184, 30), (208, 26)):
        t = math.radians(a)
        x, y = 208 + 132 * math.cos(t), 116 + 116 * math.sin(t)
        for side in (-26, 26):
            u = t + math.radians(35 if side > 0 else 60)
            cx, cy = x + side * math.cos(t), y + side * math.sin(t)
            c, d = math.cos(u), math.sin(u)
            leaves.append(round_rect(-size * 0.8, -size * 0.36, size * 1.6, size * 0.72, size * 0.8, size * 0.36).transform(c, d, -d, c, cx, cy))
    return union(stroke(stem, w * 0.7), *leaves)


def back_badge(w, solid):
    return subtract(disc(128, 128, 46), stroke(polyline((140, 104), (116, 128), (140, 152)), 14))


def vial(w, solid):
    mark = union(round_rect(120, 120, 16, 64, 2), round_rect(96, 144, 64, 16, 2))
    return union(outlined(box(56, 16, 144, 48, 12), w, solid), cut_or_add(outlined(box(68, 72, 120, 168, 24), w, solid), mark, solid))


def lungs(w, solid):
    path = Path()
    path.moveTo(104, 112)
    path.cubicTo(100, 76, 88, 60, 76, 64)
    path.cubicTo(44, 76, 12, 144, 16, 192)
    path.cubicTo(18, 220, 40, 216, 60, 208)
    path.cubicTo(84, 198, 104, 196, 104, 172)
    path.close()
    outer = union(path, stroke(path, 8))
    lobe = outer if solid else subtract(outer, subtract(path, stroke(path, 2 * w - 8)))
    pipe = union(stroke(polyline((128, 28), (128, 96), (112, 116)), w), stroke(polyline((128, 96), (144, 116)), w))
    pair = union(lobe, lobe.transform(-1, 0, 0, 1, 256, 0))
    return union(subtract(pair, stroke(polyline((128, 28), (128, 96)), 2.6 * w)), pipe)


def puck(w, solid):
    top = lambda i: round_rect(16 + i, 68 + i, 224 - 2 * i, 72 - 2 * i, 112 - i, 36 - i)
    side = union(round_rect(16, 116, 224, 72, 112, 36), round_rect(16, 104, 224, 48, 0.5))
    if solid:
        return union(top(0), subtract(side, union(top(0), stroke(top(0), 20))))
    inner = union(round_rect(16 + w, 116 + w, 224 - 2 * w, 72 - 2 * w, 112 - w, 36 - w), round_rect(16 + w, 104, 224 - 2 * w, 48, 0.5))
    return union(subtract(subtract(side, inner), top(0)), subtract(top(0), top(w)))


def disc_drive(w, solid):
    slot = union(stroke(polyline((60, 156), (196, 156)), w), disc(196, 188, 8))
    drive = cut_or_add(outlined(box(20, 128, 216, 88, 20), w, solid), slot, solid)
    disk = subtract(union(ring(128, 112, 84, w, solid)), disc(128, 112, 16))
    return union(subtract(disk, round_rect(0, 128 - w * 0.9, 256, 200, 1)), drive)


def crossed_flags(w, solid):
    def flag():
        cloth = poly([(150, 40), (232, 60), (216, 140), (134, 120)], w, solid, 10)
        return union(cloth, stroke(polyline((152, 36), (108, 232)), w))
    one = flag()
    other = one.transform(-1, 0, 0, 1, 256, 0)
    return union(subtract(other, stroke(polyline((152, 36), (108, 232)), 2.4 * w)), one)


def flat_scanner(w, solid):
    return union(outlined(box(20, 132, 216, 76, 18), w, solid) if not solid else subtract(round_rect(20, 132, 216, 76, 18), stroke(polyline((52, 176), (100, 176)), w)),
                 stroke(polyline((40, 108), (212, 52)), w), *([] if solid else [stroke(polyline((60, 172), (100, 172)), w)]))


def haze_lines(w, solid):
    return lines(w, (28, 228, 176), (60, 196, 216))


def day_timeline(w, solid):
    ticks = union(*(stroke(polyline((20, y), (44, y)), w) for y in (52, 90, 128, 166, 204)))
    return union(ticks, outlined(box(72, 44, 168, 72, 18), w, False), outlined(box(72, 140, 168, 72, 18), w, False))


def quote_level(w, solid):
    bars = union(stroke(polyline((36, 44), (36, 212)), w), stroke(polyline((80, 44), (80, 212)), w))
    return union(bars, lines(w, (124, 224, 72), (124, 224, 128), (124, 184, 184)))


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
    first = -62 * (len(text) - 1)
    return union(*(stroke(DIGITS[int(c)](), w).transform(1, 0, 0, 1, first + 124 * i, 0) for i, c in enumerate(text)))


def rounded(path, radius, w):
    """The icon with softer corners: frames, solid shapes and the holes in them lose their sharp corners, lines stay."""
    shapes = []
    for contour in path.contours:
        shape = Path()
        shape.addPath(contour)
        shapes.append((abs(shape.area), shape))
    shapes.sort(key=lambda pair: -pair[0])
    out, outer = Path(), []
    for area, shape in shapes:
        l, t, r, b = shape.bounds
        middle = ((l + r) / 2, (t + b) / 2)
        hole = sum(big[0] <= middle[0] <= big[2] and big[1] <= middle[1] <= big[3] and
                   combine(shape, solid, PathOp.DIFFERENCE).area ** 2 < 1 for big, solid in outer) % 2
        # A hole is a line's width inside the frame, so its corners are that much tighter.
        for size in (radius - w * hole, (radius - w * hole) / 2):
            if size < 2 or min(r - l, b - t) < 2.2 * size:
                continue
            core = subtract(shape, stroke(shape, 2 * size))
            soft = union(core, stroke(core, 2 * size)) if abs(core.area) > 1 else core
            filled = []  # the wide line can leave a small ring inside a dot
            for contour in soft.contours:
                filled.append(Path())
                filled[-1].addPath(contour)
            soft = union(*filled) if len(filled) > 1 else soft
            if abs(soft.area) > 0.93 * area:
                shape = soft
                break
        outer.append(((l, t, r, b), shape))
        out = combine(out, shape, PathOp.XOR)
    return out


def chart_axes(w, solid):
    return stroke(polyline((36, 40), (36, 212), (224, 212)), w)


def trend_up(w, solid):
    return union(stroke(polyline((60, 168), (108, 116), (140, 144), (208, 72)), w), stroke(polyline((160, 68), (212, 68), (212, 120)), w))


def trend_flat(w, solid):
    return stroke(polyline((20, 128), (236, 128)), w)


def trend_down(w, solid):
    return trend_up(w, solid).transform(1, 0, 0, -1, 0, 236)


def zigzag(w, solid):
    return stroke(polyline((56, 160), (100, 100), (150, 144), (212, 72)), w)


def three_points(w, solid):
    """Three dots, with dotted lines between them."""
    dots = ((128, 60), (48, 196), (208, 196))
    path = union(*(disc(x, y, 30) for x, y in dots))
    for (x, y), (u, v) in zip(dots, dots[1:] + dots[:1]):
        path = union(path, *(disc(x + (u - x) * t, y + (v - y) * t, w * 0.6) for t in (0.36, 0.5, 0.64)))
    return path


def menu_choice(w, solid):
    """An open menu with its second line chosen."""
    lines = [stroke(polyline((72, y), (152, y)), w) for y in (84, 172)]
    return union(outlined(box(24, 40, 208, 176, 26), w, False), round_rect(48, 108, 160, 40, 10), *lines)


def motion_lines(w, solid):
    return union(*(stroke(polyline((x, y), (end, y)), w) for x, end, y in ((36, 72, 84), (20, 80, 128), (44, 92, 172))))


def curved_route(w, solid):
    """A line that leaves one point downwards and reaches the other from below."""
    path = Path()
    path.moveTo(56, 84)
    path.cubicTo(56, 230, 200, 26, 200, 172)
    return union(ring(56, 56, 28, w, False), ring(200, 200, 28, w, False), stroke(path, w))


def curved_route_end(w, solid):
    return union(curved_route(w, solid), disc(200, 200, 28))


def back_route(w, solid):
    """A winding way from the top right to the bottom left, with an arrowhead on it that points backwards."""
    path = Path()
    path.moveTo(166, 52)
    path.lineTo(84, 52)
    path.cubicTo(28, 52, 28, 128, 84, 128)
    path.lineTo(172, 128)
    path.cubicTo(228, 128, 228, 204, 172, 204)
    path.lineTo(90, 204)
    head = Path()
    for x, y in ((92, 128), (148, 92), (148, 164)):
        head.lineTo(x, y) if len(list(head.segments)) else head.moveTo(x, y)
    head.close()
    return union(ring(194, 52, 28, w, solid), ring(62, 204, 28, w, solid), stroke(path, w), head)


def back_route_start(w, solid):
    return union(back_route(w, False), disc(194, 52, 28))


def moon_phase(w, lit):
    """A thin circle around the lit part, which is on the right. lit: its width at the middle, from 0 to 1."""
    r = 104 - 2 * w
    bright = Path()
    bright.moveTo(128, 128 - r)
    arc(bright, 128, 128, r, r, -90, 90, move=False)
    across = r * (1 - 2 * lit)  # where the shadow's edge crosses the middle
    arc(bright, 128, 128, abs(across), r, 90, -90 if across > 0 else 270, move=False)
    bright.close()
    return union(ring(128, 128, 104, w, False), bright)


def moon_full(w, solid):
    return union(ring(128, 128, 104, w, False), disc(128, 128, 104 - 2 * w))


def moon_crescent(w, solid):
    return moon_phase(w, 0.22)


def moon_gibbous(w, solid):
    return moon_phase(w, 0.78)


def dotted_underline(w, solid):
    return union(*(disc(x, 206, w * 0.62) for x in range(40, 217, 29)))


def grid_circle(w, solid):
    """A disc with a grid cut out of it, or a circle around the grid."""
    bars = [polyline((d, 72), (d, 184)) for d in (104, 152)] + [polyline((72, d), (184, d)) for d in (104, 152)]
    return cut_or_add(circle_of(w, solid), union(*(stroke(bar, w * 0.8) for bar in bars)), solid)


def two_dots_across(w, solid):
    return union(ring(72, 128, 40, w, solid), ring(184, 128, 40, w, solid))


def rows3(w, solid):
    return union(*(outlined(box(36, y, 184, 48, 12), w, solid) for y in (36, 104, 172)))


def hexagon_path(w, solid):
    """Six circles in a ring, joined to each other."""
    spots = [(128 + 78 * math.cos(math.radians(a)), 128 + 78 * math.sin(math.radians(a))) for a in range(-90, 270, 60)]
    discs = union(*(disc(x, y, 27) for x, y in spots))
    links = subtract(stroke(polyline(*spots, closed=True), w), discs)
    return union(links, discs if solid else subtract(discs, union(*(disc(x, y, 27 - w) for x, y in spots))))


def circle_in_hexagon_path(w, solid):
    return union(hexagon_path(w, solid), ring(128, 128, 27, w, solid))


def wire_plugs(w, solid):
    """Two plugs, one up and one down, joined by a bent cable."""
    def plug(x, y, way):
        prongs = [polyline((x + d, y - 32 * way), (x + d, y - 58 * way)) for d in (-14, 14)]
        return union(outlined(box(x - 32, y - 32, 64, 64, 14), w, False), *(stroke(prong, w) for prong in prongs))
    cable = Path()
    cable.moveTo(68, 122)
    cable.lineTo(68, 180)
    arc(cable, 98, 180, 30, 30, 180, 0, move=False)
    cable.lineTo(128, 76)
    arc(cable, 158, 76, 30, 30, 180, 360, move=False)
    cable.lineTo(188, 134)
    return union(plug(68, 90, 1), plug(188, 166, -1), stroke(cable, w))


def wire_across(w, solid):
    body = outlined(box(84, 92, 88, 72, 16), w, solid)
    ends = [polyline((20, 128), (84, 128)), polyline((172, 112), (204, 112)), polyline((172, 144), (204, 144))]
    return union(body, *(stroke(end, w) for end in ends))


def button_pressed(w, solid):
    """A wide button seen from the front, with an arrow that presses it."""
    arrow = union(stroke(polyline((128, 28), (128, 108)), w), stroke(polyline((96, 78), (128, 110), (160, 78)), w))
    return union(arrow, outlined(box(24, 144, 208, 80, 30), w, solid))


def dots_sensor(w, solid):
    """A small round part that sends waves to all sides."""
    waves = [stroke(arc(Path(), 128, 128, r, r, a - 38, a + 38), w) for r in (62, 98) for a in (0, 180)]
    return union(disc(128, 128, 24), *waves)


def cast_shadow(w, solid):
    """Half of the disc is dark, with lines for the fading side."""
    half = Path()
    arc(half, 128, 128, 104, 104, 90, 270)
    half.close()
    stripes = []
    for y in range(56, 201, 36):
        reach = math.sqrt(104 ** 2 - (y - 128) ** 2) - w
        stripes.append(stroke(polyline((128, y), (128 + reach, y)), w * 0.7))
    return union(ring(128, 128, 104, w, False), half, *stripes)


def two_heads_shared(w, solid):
    """Two people beside each other in a bubble."""
    people = [union(disc(x, 104, 20), subtract(disc(x, 172, 38), round_rect(x - 60, 160, 120, 80, 1))) for x in (92, 164)]
    return cut_or_add(outlined(box(20, 36, 216, 160, 56), w, solid), union(*people), solid)


def text_insert_line(w, solid):
    """Lines of text, and an arrow to a place between them."""
    head = polyline((24, 100), (52, 128), (24, 156))
    return union(lines(w, (24, 232, 56), (100, 232, 128), (24, 232, 200)), stroke(head, w))


def text_first_line(w, solid):
    mark = polyline((180, 40), (228, 68), (180, 96), closed=True)
    return union(lines(w, (24, 148, 68), (24, 232, 128), (24, 232, 188)), union(mark, stroke(mark, 10)))


def text_last_line(w, solid):
    mark = polyline((180, 160), (228, 188), (180, 216), closed=True)
    return union(lines(w, (24, 232, 68), (24, 232, 128), (24, 148, 188)), union(mark, stroke(mark, 10)))


def word_gap(w, solid):
    """Two words, and a double arrow for the room between them."""
    words = union(stroke(polyline((20, 72), (92, 72)), w * 1.6), stroke(polyline((164, 72), (236, 72)), w * 1.6))
    arrow = [polyline((60, 172), (196, 172)), polyline((88, 144), (60, 172), (88, 200)), polyline((168, 144), (196, 172), (168, 200))]
    return union(words, *(stroke(part, w) for part in arrow))


def text_between_arrows(w, solid):
    arrow = [polyline((128, 28), (128, 228)), polyline((100, 56), (128, 28), (156, 56)), polyline((100, 200), (128, 228), (156, 200))]
    return union(lines(w, (20, 84, 88), (20, 84, 128), (20, 84, 168), (172, 236, 88), (172, 236, 128), (172, 236, 168)),
                 *(stroke(part, w) for part in arrow))


def wide_widget(w, solid):
    """A home screen with a widget as wide as the screen."""
    return cut_or_add(outlined(box(20, 20, 216, 216, 58), w, solid), round_rect(58, 62, 140, 66, 20), solid)


def film_pile(w, solid):
    """A film frame with the edges of two more behind it."""
    frame = outlined(box(28, 84, 200, 140, 24), w, solid)
    holes = union(*(round_rect(x, y, 16, 18, 5) for x in (46, 194) for y in (102, 145, 188)))
    return union(cut_or_add(frame, holes, solid), stroke(polyline((52, 56), (204, 56)), w), stroke(polyline((76, 28), (180, 28)), w))


def most_light(w, solid):
    return union(ring(128, 128, 44, w, solid), *(stroke(polyline(
        (128 + 70 * math.cos(math.radians(a)), 128 + 70 * math.sin(math.radians(a))),
        (128 + 108 * math.cos(math.radians(a)), 128 + 108 * math.sin(math.radians(a)))), w) for a in range(0, 360, 30)))


def needle_from_below(w, solid):
    """A gauge open at the bottom, its needle straight up from there."""
    marks = union(*(disc(128 + 72 * math.cos(t), 144 + 72 * math.sin(t), w * 0.6) for t in (math.radians(a) for a in (180, 216, 324, 360))))
    hand = stroke(polyline((128, 160), (128, 84)), w)
    return cut_or_add(circle_of(w, solid), union(marks, hand, disc(128, 168, w * 1.1)), solid)


def dashes_below(w, solid):
    return union(*(stroke(polyline((x, 228), (x + 20, 228)), w) for x in (28, 88, 148, 208)))


def open_gauge_33(w, solid):
    """A half open gauge with lines around it and a needle to the left of the middle."""
    def out(degrees, near, far):
        t = math.radians(degrees)
        return stroke(polyline((128 + near * math.cos(t), 148 + near * math.sin(t)), (128 + far * math.cos(t), 148 + far * math.sin(t))), w)
    return union(*(out(a, 88, 112) for a in (135, 172, 208, 288, 332, 368, 405)), out(247, 0, 104), disc(128, 148, w * 1.3))


def spinner(w, solid):
    """The eight lines of a progress indicator."""
    def out(degrees):
        t = math.radians(degrees)
        return stroke(polyline((128 + 48 * math.cos(t), 128 + 48 * math.sin(t)), (128 + 96 * math.cos(t), 128 + 96 * math.sin(t))), w * 1.2)
    return union(*(out(a) for a in range(0, 360, 45)))


def square_dotted(w, solid):
    places = [44 + 168 * i / 5 for i in range(6)]
    return union(*(disc(x, y, w * 0.6) for x in places for y in places if x in (places[0], places[-1]) or y in (places[0], places[-1])))


def moon_half_inverse(w, solid):
    """A solid half to the right of a thin circle's empty half, on a solid disc."""
    dark = subtract(disc(128, 128, 104 - 2 * w), round_rect(128, 0, 128, 256, 1))
    return subtract(disc(128, 128, 104), dark)


def phone_platters(w, solid):
    """A phone with two solid cards."""
    x, wide = 66 + 1.6 * w, 124 - 3.2 * w
    return union(outlined(box(60, 16, 136, 224, 28), w, False), *(round_rect(x, y, wide, 82 - 1.6 * w, 12) for y in (22 + 1.6 * w, 134)))


def tv_remote(w, solid):
    """A slim remote with a round pad and two rows of buttons."""
    body = outlined(box(84, 16, 88, 224, 30), w, solid)
    marks = union(ring(128, 72, 20, w * 0.8, False), *(disc(x, y, 9) for x in (110, 146) for y in (128, 160)))
    return cut_or_add(body, marks, solid)


def two_signs(w, solid):
    """A post with a sign to the right, and one to the left below it."""
    def sign(points, y):
        line = polyline(*((x, y + dy) for x, dy in points), closed=True)
        return union(line, stroke(line, w)) if solid else stroke(line, w)
    right = [(44, -28), (180, -28), (212, 0), (180, 28), (44, 28)]
    left = [(256 - x, dy) for x, dy in right]
    post = union(*(stroke(polyline((128, a), (128, b)), w) for a, b in ((20, 40), (112, 128), (200, 240))))
    return union(sign(right, 76), sign(left, 164), post)


def projector(w, solid):
    """A box on two feet with a lens to the right and a button to the left."""
    body = outlined(box(20, 76, 216, 96, 26), w, solid)
    marks = union(ring(176, 124, 28, w, False), disc(68, 124, 10))
    return union(cut_or_add(body, marks, solid), *(stroke(polyline((x, 182), (x + 20, 182)), w * 1.2) for x in (54, 182)))


def screen_filled(w, solid):
    """A television whose picture is solid."""
    return union(rectangle(w, False), round_rect(20 + 2 * w, 44 + 2 * w, 216 - 4 * w, 168 - 4 * w, 8), stroke(polyline((92, 236), (164, 236)), w))


def four_marks(w, solid):
    """A cross, a triangle, a circle and a square, two by two."""
    def shape(path):
        return union(path, stroke(path, w)) if solid else stroke(path, w)
    cross = union(stroke(polyline((44, 44), (100, 100)), w), stroke(polyline((100, 44), (44, 100)), w))
    return union(cross, shape(polyline((184, 40), (218, 100), (150, 100), closed=True)), ring(72, 184, 38, w, solid), shape(round_rect(152, 152, 64, 64, 6)))


def two_marks_left(w, solid):
    return union(disc(72, 128, 48), ring(184, 128, 48, w, False))


def dial_warning(w, solid):
    """A half open gauge with lines around it, a needle far to the right, and an exclamation mark below."""
    def out(degrees, near, far):
        t = math.radians(degrees)
        return stroke(polyline((128 + near * math.cos(t), 148 + near * math.sin(t)), (128 + far * math.cos(t), 148 + far * math.sin(t))), w)
    marks = union(*(out(a, 88, 112) for a in (180, 212, 244, 276, 340, 368)))
    return union(marks, out(308, 26, 104), stroke(polyline((128, 140), (128, 176)), w), disc(128, 206, w * 0.75))


def measured_lines(w, solid):
    """A length between two ends, over a scale."""
    scale = [stroke(polyline((x, 224), (x, 176 if i % 2 == 0 else 196)), w) for i, x in enumerate(range(32, 225, 32))]
    return union(stroke(polyline((32, 88), (224, 88)), w), stroke(polyline((32, 48), (32, 128)), w), stroke(polyline((224, 48), (224, 128)), w), *scale)


def bank_euro(w, solid):
    """A roof over two columns with a euro sign between them."""
    roof = polyline((128, 28), (228, 88), (28, 88), closed=True)
    sign = Path()
    arc(sign, 136, 144, 30, 34, 50, 310)
    parts = [stroke(polyline((x, 112), (x, 184)), w) for x in (52, 204)]
    return union(roof, stroke(roof, w), stroke(sign, w * 0.9), stroke(polyline((92, 136), (134, 136)), w * 0.7), stroke(polyline((92, 154), (130, 154)), w * 0.7),
                 stroke(polyline((28, 212), (228, 212)), w), *parts)


def portrait_turned(w, solid):
    """An upright page between two arrows that turn around it."""
    page = outlined(box(76, 60, 104, 136, 18), w, solid)
    top, bottom = Path(), Path()
    arc(top, 128, 128, 112, 112, 280, 335)
    arc(bottom, 128, 128, 112, 112, 100, 155)
    return union(page, stroke(top, w), stroke(bottom, w), stroke(polyline((192, 72), (230, 82), (240, 44)), w), stroke(polyline((64, 184), (26, 174), (16, 212)), w))


def shapes_dashed(w, solid):
    """A rounded square in front of a dashed one."""
    front = outlined(box(28, 28, 136, 136, 44), w, solid)
    back = Path()
    for x, y, a, b in ((184, 136, 280, 355), (184, 184, 5, 85), (136, 184, 95, 170)):
        arc(back, x, y, 44, 44, a, b)
    for a, b in (((228, 148), (228, 172)), ((148, 228), (172, 228))):
        back.moveTo(*a)
        back.lineTo(*b)
    return union(front, stroke(back, w))


def figure_mixed(w, solid):
    """Somebody in the middle of a jump, one knee up and both arms raised."""
    return person_figure(w, (132, 36), [(128, 76), (124, 144)], [(124, 144), (176, 156), (172, 204)], [(124, 144), (96, 184), (52, 204)],
                         [(128, 84), (172, 104), (212, 72)], [(128, 84), (84, 100), (52, 64)], r=22)


def variable_mark(w, solid):
    """A plus over a minus, for a value that goes up and down."""
    return union(stroke(polyline((24, 88), (88, 88)), w), stroke(polyline((56, 56), (56, 120)), w), stroke(polyline((24, 176), (88, 176)), w))


def figure_kick(w, solid):
    """A player with one leg stretched forward."""
    limbs = [polyline((116, 88), (112, 148)), polyline((112, 148), (92, 188), (60, 220)), polyline((112, 148), (156, 176), (196, 168)),
             polyline((116, 92), (72, 104), (48, 84)), polyline((116, 92), (156, 112), (188, 92))]
    return union(disc(128, 44, 22), *(stroke(limb, w * 1.4) for limb in limbs))


def figure_boxing(w, solid):
    """A boxer: one fist forward, the other at the chin."""
    limbs = [polyline((100, 88), (100, 152)), polyline((100, 152), (132, 188), (124, 232)), polyline((100, 152), (76, 192), (44, 228)),
             polyline((104, 92), (148, 104), (204, 92)), polyline((100, 92), (100, 128), (140, 72))]
    return union(disc(104, 40, 22), disc(212, 90, 18), disc(144, 66, 16), *(stroke(limb, w * 1.4) for limb in limbs))


def figure_golf(w, solid):
    """A player at the end of a swing, the club over the shoulder."""
    limbs = [polyline((120, 92), (128, 152)), polyline((128, 152), (112, 192), (108, 232)), polyline((128, 152), (156, 188), (164, 232)),
             polyline((120, 94), (156, 88), (172, 52)), polyline((120, 94), (148, 72), (172, 52))]
    return union(disc(112, 44, 22), stroke(polyline((172, 52), (104, 12), (72, 16)), w), *(stroke(limb, w * 1.4) for limb in limbs))


def kicked_ball(w, solid):
    return disc(214, 212, 20)


def short_rays(w, solid):
    ends = [(a, 128 + 100 * math.cos(math.radians(a)), 128 + 100 * math.sin(math.radians(a))) for a in (-150, -120, -90, -60, -30)]
    return union(*(stroke(polyline((x, y), (x + 20 * math.cos(math.radians(a)), y + 20 * math.sin(math.radians(a)))), w) for a, x, y in ends))


def low_haze(w, solid):
    return lines(w, (32, 224, 200), (72, 184, 236))


def two_sliders(w, solid):
    return union(*(union(lines(w, (28, 228, y)), disc(x, y, 30)) for x, y in ((88, 84), (168, 172))))


def zero_one(w, solid):
    return union(stroke(DIGITS[0](), w).transform(1, 0, 0, 1, -62, 0), stroke(DIGITS[1](), w).transform(1, 0, 0, 1, 62, 0))


def short_bar(w, solid):
    return stroke(polyline((128, 114), (128, 142)), w)


def line_below(w, solid):
    """A stand and a line under a device."""
    return union(stroke(polyline((128, 156), (128, 208)), w), stroke(polyline((24, 208), (232, 208)), w))


def metering_frame(w, solid):
    frame = rectangle(w, False)
    for x, y, bw, bh in ((114, 0, 28, 256), (0, 116, 256, 24)):
        frame = subtract(frame, round_rect(x, y, bw, bh, 1))
    return layered(stroke(polyline((104, 128), (152, 128)), w), frame)


def three_sliders(w, solid):
    knobs = [(96, 60), (164, 128), (116, 196)]
    lines = union(*(stroke(polyline((24, y), (232, y)), w) for _, y in knobs))
    for x, y in knobs:
        lines = union(subtract(lines, disc(x, y, 22)), ring(x, y, 22, w))
    return lines


def battery_block(w, solid):
    """A car's battery: a box with two poles."""
    poles = union(round_rect(48, 44, 48, 30, 8), round_rect(160, 44, 48, 30, 8))
    return union(subtract(poles, box(16, 62, 224, 146, 30)(0)), outlined(box(16, 62, 224, 146, 30), w, solid))


def metering_matrix(w, solid):
    dots = [disc(x, y, 9) for x in (76, 128, 180) for y in (92, 128, 164)]
    return union(rectangle(w, False), *dots)


def capsule_inset(w, solid):
    return union(capsule(w, False), round_rect(12 + 2 * w, 68 + 2 * w, 232 - 4 * w, 120 - 4 * w, 60 - 2 * w))


def half_striped(w, solid):
    """Lines across the left half of a circle."""
    half = combine(disc(128, 128, 104), round_rect(0, 0, 128, 256, 1), PathOp.INTERSECTION)
    stripes = union(*(round_rect(0, y, 128, 10, 2) for y in range(40, 220, 22)))
    return union(ring(128, 128, 104, w), stroke(polyline((128, 30), (128, 226)), w), combine(half, stripes, PathOp.INTERSECTION))


def waveform_low(w, solid):
    heights = (10, 30, 56, 34, 70, 44, 24, 10)
    return union(*(stroke(polyline((30 + 28 * i, 128 - h), (30 + 28 * i, 128 + h)), w) for i, h in enumerate(heights)))


def window_closed(w, solid):
    """A tall window with two panes that can slide, on its sill."""
    frame = outlined(box(48, 24, 160, 192, 22), w, False)
    return union(frame, stroke(polyline((52, 120), (204, 120)), w), stroke(polyline((32, 224), (224, 224)), w))


def side_table(w, solid):
    top = outlined(box(16, 72, 224, 36, 14), w, solid)
    return union(top, *(stroke(polyline((x, 112), (x, 196)), w * 1.2) for x in (44, 212)))


def timeline_selection(w, solid):
    """A chosen stretch between two marks."""
    marks = union(*(stroke(polyline((x, 48), (x, 208)), w) for x in (72, 184)))
    return union(marks, round_rect(92, 104, 72, 48, 10), round_rect(16, 104, 36, 48, 10), round_rect(204, 104, 36, 48, 10))


def top_third(w, solid):
    frame = outlined(box(32, 32, 192, 192, 40), w, False)
    return union(frame, round_rect(32 + 1.8 * w, 32 + 1.8 * w, 192 - 3.6 * w, 52, 14))


def burst(w, solid):
    """Nine long points around a small middle, as on a price tag that shouts."""
    def star(i):
        # Moves the outline inwards by i, which takes more from a point than from a notch.
        return polyline(*((128 + r * math.cos(math.radians(20 * k - 90)), 128 + r * math.sin(math.radians(20 * k - 90)))
                          for k in range(18) for r in [(108 - 2.6 * i) if k % 2 == 0 else (62 - 1.05 * i)]), closed=True)
    return outlined(star, w, solid)


# People doing sports and exercises: the head, the arms, legs and back as lines, and what they use as (kind, places).
SPORTS = {
    "functional": ((92, 40), [[(100, 76), (124, 140)], [(124, 140), (92, 180), (100, 232)], [(124, 140), (164, 172), (156, 232)], [(102, 80), (140, 100), (180, 72)], [(102, 80), (72, 112), (92, 140)]], [("disc", 200, 56, 20)]),
    "intervals": ((128, 40), [[(128, 80), (128, 148)], [(128, 148), (84, 184), (56, 232)], [(128, 148), (172, 184), (200, 232)], [(128, 88), (84, 72), (60, 24)], [(128, 88), (172, 72), (196, 24)]], []),
    "flexibility": ((60, 116), [[(84, 140), (108, 196)], [(108, 200), (228, 200)], [(88, 146), (140, 152), (204, 172)]], [("line", (32, 228), (228, 228))]),
    "core": ((56, 128), [[(84, 148), (140, 200)], [(140, 200), (184, 148), (212, 200)], [(88, 150), (124, 132), (152, 148)]], [("line", (32, 228), (228, 228))]),
    "rower": ((92, 56), [[(92, 96), (76, 164)], [(76, 164), (140, 136), (180, 172)], [(92, 100), (132, 120), (180, 104)]], [("line", (28, 188), (228, 188)), ("line", (180, 104), (220, 104))]),
    "elliptical": ((116, 36), [[(116, 72), (112, 140)], [(112, 140), (144, 168), (136, 212)], [(112, 140), (84, 172), (60, 200)], [(116, 78), (148, 104), (184, 88)]], [("line", (184, 48), (184, 216)), ("line", (48, 224), (208, 224))]),
    "stationary": ((104, 40), [[(112, 76), (88, 136)], [(88, 136), (140, 148), (124, 196)], [(112, 80), (144, 108), (180, 104)]], [("line", (184, 92), (172, 200)), ("line", (92, 156), (100, 220)), ("line", (56, 224), (208, 224))]),
    "basketball": ((120, 48), [[(116, 84), (108, 148)], [(108, 148), (140, 184), (132, 232)], [(108, 148), (80, 188), (48, 216)], [(118, 88), (156, 72), (176, 36)], [(116, 88), (76, 104), (60, 136)]], [("disc", 196, 28, 20)]),
    "tennis": ((108, 44), [[(108, 80), (112, 148)], [(112, 148), (84, 188), (60, 228)], [(112, 148), (152, 180), (164, 228)], [(108, 88), (152, 100), (176, 76)], [(108, 88), (72, 116), (48, 100)]], [("ring", 204, 44, 28)]),
    "dance": ((132, 40), [[(128, 76), (116, 144)], [(116, 144), (124, 188), (116, 236)], [(116, 144), (72, 152), (84, 204)], [(128, 84), (172, 72), (196, 28)], [(128, 84), (92, 100), (52, 76)]], []),
    "climbing": ((116, 64), [[(120, 100), (116, 160)], [(116, 160), (156, 168), (168, 208)], [(116, 160), (92, 200), (112, 240)], [(120, 104), (156, 88), (172, 44)], [(120, 104), (156, 124), (184, 112)]], [("line", (204, 16), (188, 72), (212, 128), (196, 184), (212, 240))]),
    "step": ((108, 36), [[(108, 72), (104, 140)], [(104, 140), (148, 148), (148, 188)], [(104, 140), (92, 184), (76, 228)], [(108, 78), (140, 108), (168, 88)], [(108, 78), (76, 112)]], [("line", (124, 192), (212, 192), (212, 228))]),
    "pilates": ((52, 148), [[(80, 164), (124, 200)], [(124, 200), (212, 116)], [(84, 164), (120, 148), (160, 136)]], [("line", (32, 228), (228, 228))]),
    "cross": ((132, 36), [[(128, 72), (112, 136)], [(112, 136), (152, 160), (144, 212)], [(112, 136), (88, 180), (44, 192)], [(128, 78), (164, 108), (196, 84)], [(128, 78), (88, 84), (68, 120)]], [("line", (40, 232), (216, 232))]),
    "throw": ((132, 48), [[(128, 84), (120, 148)], [(120, 148), (156, 184), (152, 232)], [(120, 148), (92, 188), (56, 224)], [(128, 90), (88, 72), (92, 32)], [(128, 90), (172, 104), (208, 84)]], [("disc", 88, 20, 14)]),
    "hockey": ((92, 48), [[(100, 84), (88, 148)], [(88, 148), (128, 172), (116, 220)], [(88, 148), (64, 188), (32, 212)], [(100, 88), (136, 116), (160, 144)]], [("line", (132, 104), (188, 216), (228, 216))]),
    "fall": ((172, 60), [[(148, 92), (108, 148)], [(108, 148), (60, 132), (28, 164)], [(108, 148), (100, 200), (60, 224)], [(148, 94), (184, 128), (224, 124)], [(148, 94), (120, 60), (128, 20)]], []),
    "skating": ((156, 48), [[(140, 80), (100, 132)], [(100, 132), (144, 156), (136, 212)], [(100, 132), (68, 176), (24, 168)], [(140, 84), (172, 124), (208, 128)], [(140, 84), (100, 72), (68, 92)]], [("line", (108, 220), (168, 220))]),
}


def sport(name):
    head, limbs, things = SPORTS[name]

    def draw(w, solid):
        path = union(disc(*head, 22), *(stroke(polyline(*limb), w * 1.4) for limb in limbs))
        for kind, *at in things:
            path = union(path, disc(*at) if kind == "disc" else ring(*at, w, False) if kind == "ring" else stroke(polyline(*at), w))
        return path

    return draw


globals().update({f"sport_{name}": sport(name) for name in SPORTS})


def figure_kicking(w, solid):
    """One leg stretched out high, the fists in front of the chest."""
    limbs = [polyline((92, 92), (80, 152)), polyline((80, 152), (88, 192), (72, 234)), polyline((80, 152), (148, 136), (222, 76)),
             polyline((92, 94), (128, 116), (142, 76)), polyline((92, 94), (52, 116), (64, 78))]
    return union(disc(96, 42, 22), *(stroke(limb, w * 1.4) for limb in limbs))


def figure_dress(w, solid):
    dress = polyline((120, 84), (136, 84), (172, 172), (84, 172), closed=True)
    limbs = [polyline((112, 92), (78, 146)), polyline((144, 92), (178, 146)), polyline((112, 176), (112, 232)), polyline((144, 176), (144, 232))]
    return union(disc(128, 36, 22), dress, stroke(dress, 12), *(stroke(limb, w * 1.2) for limb in limbs))


def treadmill(w, solid):
    """What a runner stands on: a belt and a post with a handle."""
    return union(stroke(polyline((24, 236), (212, 236)), w), stroke(polyline((212, 236), (232, 116), (200, 116)), w))


def moon_half(w, solid):
    return moon_phase(w, 0.5)


def moon_new(w, solid):
    return ring(128, 128, 104, w, False)


def air_dots(level):
    """Particles in the air, more and larger ones the worse it is."""
    places = [(128, 128), (76, 92), (184, 100), (88, 176), (172, 180), (128, 52), (36, 136), (224, 148), (128, 224), (44, 44), (212, 44), (36, 212), (220, 216)]

    def draw(w, solid):
        return union(*(disc(x, y, w * size) for (x, y), size in zip(places, [1.3, 1, 1, 1, 1] + [0.8] * 4 + [0.65] * 4) if level > 0 or (x, y) not in places[9:]))

    def spread(w, solid):
        inner, outer = (5, 9) if level == 1 else (9, 13)
        return union(*(disc(x, y, w * (1.3 if i < inner else 0.9 if i < outer else 0.6)) for i, (x, y) in enumerate(places)))

    return spread if level else draw


air_low, air_medium, air_high = air_dots(0), air_dots(1), air_dots(2)


def curved_road(w, solid):
    """Three lanes that bend to the right."""
    def lane(x, dx):
        path = Path()
        path.moveTo(x, 224)
        path.cubicTo(x, 140, x + dx * 0.3, 84, x + dx, 32)
        return path

    return union(stroke(lane(32, 76), w), stroke(lane(200, 32), w), *(stroke(polyline(*p), w) for p in [((118, 224), (119, 196)), ((124, 152), (131, 124)), ((144, 84), (158, 56))]))


def measured_height(w, solid):
    """Lines of different lengths between two ends, standing up."""
    return union(*(stroke(polyline((40, y), (40 + length, y)), w) for y, length in [(32, 176), (80, 80), (128, 120), (176, 80), (224, 176)]))


def angled_button(w, solid):
    """A wide button whose lower right corner is cut off."""
    shape = polyline((52, 80), (204, 80), (224, 100), (224, 136), (184, 176), (52, 176), (32, 156), (32, 100), closed=True)
    return union(shape, stroke(shape, w)) if solid else stroke(shape, w)


def line_and_two_squares(w, solid):
    """A line down the middle with an empty square on the left and a solid one on the right."""
    left = polyline((28, 92), (92, 92), (92, 164), (28, 164), closed=True)
    right = polyline((164, 92), (228, 92), (228, 164), (164, 164), closed=True)
    return union(stroke(polyline((128, 40), (128, 216)), w), stroke(left, w), right, stroke(right, w))


def fencer(w, solid):
    """A lunge with a long thin blade."""
    limbs = [polyline((96, 92), (88, 152)), polyline((88, 152), (140, 168), (144, 224)), polyline((88, 152), (56, 196), (20, 220)), polyline((98, 96), (136, 108), (168, 96)), polyline((96, 94), (56, 92), (44, 56))]
    return union(disc(108, 48, 22), *(stroke(limb, w * 1.4) for limb in limbs), stroke(polyline((168, 96), (240, 72)), w * 0.8), stroke(polyline((164, 80), (174, 112)), w * 0.8))


def co2(w, solid):
    """The letters C and O with a small 2."""
    c = Path()
    c.moveTo(92, 96)
    c.cubicTo(60, 64, 20, 84, 20, 128)
    c.cubicTo(20, 172, 60, 192, 92, 160)
    two = polyline((212, 176), (240, 172), (244, 188), (212, 220), (246, 220))
    return union(stroke(c, w), ring(152, 128, 44, w, False), stroke(two, w))
