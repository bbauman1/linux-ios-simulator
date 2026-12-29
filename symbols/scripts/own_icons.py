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
    return union(*(outlined(box(*r, 16), w, solid) for r in ((12, 48, 124, 160), (152, 48, 92, 72), (152, 136, 92, 72))))


def cells(columns, rows, size, gap, w, solid):
    left, top = 128 - (columns * size + (columns - 1) * gap) / 2, 128 - (rows * size + (rows - 1) * gap) / 2
    return union(*(outlined(box(left + c * (size + gap), top + r * (size + gap), size, size, 10), w, solid)
                   for c in range(columns) for r in range(rows)))


def cells_3x2(w, solid):
    return cells(3, 2, 68, 14, w * 0.9, solid)


def split_3x1(w, solid):
    bars = union(*(round_rect(x, 30, w * 0.9, 196, 1) for x in (88 - w * 0.45, 168 - w * 0.45)))
    return cut_or_add(rectangle(w, solid), pathops.op(bars, round_rect(20, 44, 216, 168, 4), PathOp.INTERSECTION), solid)


def squares_below_lines(w, solid):
    squares = union(*(outlined(box(x, 148, 64, 64, 10), w * 0.9, solid) for x in (20, 96, 172)))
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
    return union(subtract(disc(60, 128, 52), mark), *waves)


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
