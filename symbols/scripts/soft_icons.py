"""The most used icons, drawn for this project in one style: even strokes, round line ends, soft corners.

Each function takes the stroke width and whether the solid version is wanted, like those in own_icons.py. Coordinates
have their origin in the middle of the 256-unit box, and drawings may reach past the box. Proportions follow the image
sizes in data/measurements.json. The shapes are our own geometry: nothing here was traced from or compared with the
outlines of Apple's artwork.
"""
import math

from pathops import Path, PathOp

import own_icons as own
from own_icons import arc, subtract, union

GAP = 13  # between overlapping parts


def rect(x, y, w, h, r):
    return own.round_rect(128 + x, 128 + y, w, h, min(r, w / 2, h / 2))


def disc(x, y, r):
    return own.disc(128 + x, 128 + y, r)


def line(w, *points):
    return own.stroke(own.polyline(*((128 + x, 128 + y) for x, y in points)), w)


def curve(w, x, y, rx, ry, start, end):
    return own.stroke(arc(Path(), 128 + x, 128 + y, rx, ry, start, end), w)


def polygon(*corners):
    """A polygon with a radius for each corner: (x, y, radius)."""
    path = Path()
    n = len(corners)
    for i, (x, y, r) in enumerate(corners):
        ends = []
        (px, py, _), (qx, qy, _) = corners[i - 1], corners[(i + 1) % n]
        a, b = (px - x, py - y), (qx - x, qy - y)
        la, lb = math.hypot(*a), math.hypot(*b)
        angle = math.acos(max(-1, min(1, (a[0] * b[0] + a[1] * b[1]) / (la * lb))))
        cut = min(r / math.tan(angle / 2), la / 2, lb / 2)
        for (dx, dy), length in ((a, la), (b, lb)):
            ends.append((128 + x + dx * cut / length, 128 + y + dy * cut / length))
        (path.lineTo if i else path.moveTo)(*ends[0])
        real = cut * math.tan(angle / 2)
        k = 4 / 3 * math.tan((math.pi - angle) / 4) * real / cut
        c = (128 + x, 128 + y)
        c1, c2 = (tuple(e[j] + (c[j] - e[j]) * k for j in (0, 1)) for e in ends)
        path.cubicTo(*c1, *c2, *ends[1])
    path.close()
    return path


def inset(shape, by):
    return subtract(shape, own.stroke(shape, 2 * by))


def shell(shape, w, solid):
    return shape if solid else subtract(shape, inset(shape, w))


def grown(shape, by=GAP):
    return union(shape, own.stroke(shape, 2 * by))


def clip(a, b):
    return own.combine(a, b, PathOp.INTERSECTION)


def detail(base, marks, solid):
    return subtract(base, marks) if solid else union(base, marks)


def fine(w, most=20):
    """The stroke for small details, which would run together at heavy weights."""
    return min(w, most)


# Lines and arrows

def chevron(w, solid):
    return line(w, (-42, -80), (42, 0), (-42, 80))


def chevron_wide(w, solid):
    return line(w, (-88, -42), (0, 42), (88, -42))


def chevrons_up_down(w, solid):
    return union(line(w, (-64, -36), (0, -90), (64, -36)), line(w, (-64, 36), (0, 90), (64, 36)))


def checkmark(w, solid):
    return line(w, (-87, 16), (-30, 79), (87, -79))


def ellipsis(w, solid):
    r = 11.5 + w / 2
    return union(disc(-76, 0, r), disc(0, 0, r), disc(76, 0, r))


def three_lines(w, solid):
    return union(*(line(w, (-103, y), (103, y)) for y in (-44, 0, 44)))


def bullets(w, solid):
    return union(*(union(disc(-97, y, 6 + w * 0.5), line(w, (-50, y), (102, y))) for y in (-64, 0, 64)))


def _box_with_arrow(w, solid, up):
    top, bottom, shaft = -36, 122, 34
    body = rect(-98, top, 196, bottom - top, 42)
    opening = rect(-46, top - 20, 92, 20 + (w + 6 if not solid else 0), 0.01)
    ends = (-114, shaft) if up else (shaft + 16, -114)
    tip, turn = ends if up else (ends[0], ends[0])
    head = line(w, (-42, -72), (0, -114), (42, -72)) if up else line(w, (-42, 8), (0, 50), (42, 8))
    arrow = union(line(w, (0, -114), (0, shaft if up else 50)), head)
    if solid:
        return union(subtract(body, grown(line(w, (0, top), (0, shaft if up else 50)))) if up else subtract(body, grown(arrow)), arrow)
    frame = subtract(shell(body, w, False), opening)
    return union(frame, line(w, (-52, top + w / 2), (-46, top + w / 2)), line(w, (46, top + w / 2), (52, top + w / 2)), arrow)


def box_arrow_up(w, solid):
    return _box_with_arrow(w, solid, True)


def box_arrow_down(w, solid):
    return _box_with_arrow(w, solid, False)


def door_arrow(w, solid):
    body = rect(-126, -109, 170, 218, 40)
    arrow = union(line(w, (-40, 0), (118, 0)), line(w, (80, -38), (118, 0), (80, 38)))
    return union(subtract(shell(body, w, solid), grown(line(w, (-40, 0), (118, 0)), 18)), arrow)


# Frames

def square(w, solid):
    return shell(rect(-96, -96, 192, 192, 46), w, solid)


def rectangle(w, solid):
    return shell(rect(-128, -94, 256, 188, 42), w, solid)


def portrait(w, solid):
    return shell(rect(-94, -109, 188, 218, 40), w, solid)


def two_squares(w, solid):
    front = rect(-41, -49, 156, 156, 38)
    back = subtract(shell(rect(-115, -107, 156, 156, 38), w, solid), grown(front))
    return union(back, shell(front, w, solid))


def grid_2x2(w, solid):
    return union(*(shell(rect(x, y, 84, 84, 22), w, solid) for x in (-94, 10) for y in (-94, 10)))


def rect_stack(w, solid):
    return union(shell(rect(-115, -46, 230, 167, 38), w, solid), line(w, (-84, -78), (84, -78)), line(w, (-56, -112), (56, -112)))


def square_stack(w, solid):
    return union(shell(rect(-97, -58, 194, 184, 44), w, solid), line(w, (-72, -88), (72, -88)), line(w, (-50, -118), (50, -118)))


def sidebar(w, solid):
    marks = union(line(w, (-42, -88), (-42, 88)), *(line(fine(w * 0.8, 14), (-98, y), (-72, y)) for y in (-50, -20, 10)))
    return clip(union(rectangle(w, False), marks), rect(-128, -94, 256, 188, 42))


def photo(w, solid):
    frame = rect(-128, -94, 256, 188, 42)
    hills = line(w, (-134, 66), (-62, 2), (-16, 44), (42, -20), (134, 62))
    marks = union(clip(hills, inset(frame, w * 0.5)), disc(-62, -38, 21))
    return detail(shell(frame, w, solid), marks, solid)


def film(w, solid):
    w = fine(w, 21)
    frame = rect(-128, -94, 256, 188, 36)
    holes = union(*(rect(s * 101 - 11, y - 11, 22, 22, 7) for s in (-1, 1) for y in (-54, -18, 18, 54)))
    if solid:
        return subtract(frame, union(holes, line(w * 0.8, (-68, 0), (68, 0))))
    return union(shell(frame, w, False), holes, line(w, (-72, -86), (-72, 86)), line(w, (72, -86), (72, 86)), line(w, (-72, 0), (72, 0)))


def camera(w, solid):
    body = union(rect(-133, -66, 266, 163, 40), polygon((-74, -40, 8), (-46, -98, 20), (46, -98, 20), (74, -40, 8)))
    lens = subtract(disc(0, 14, 52), disc(0, 14, 52 - w))
    return detail(shell(body, w, solid), union(lens, disc(112 - w, w - 50, 4 + fine(w, 18) * 0.45)), solid)


def video(w, solid):
    body = rect(-130, -84, 184, 168, 42)
    lens = polygon((70, -18, 8), (118, -56, 14), (131, -50, 14), (131, 50, 14), (118, 56, 14), (70, 18, 8))
    return union(shell(body, w, solid), shell(lens, w, solid))


def credit_card(w, solid):
    frame = rect(-128, -88, 256, 176, 36)
    stripe, chip = rect(-140, -50, 280, 34, 0.01), rect(-98, 22, 52, 32, 9)
    if solid:
        return subtract(frame, union(stripe, chip))
    return union(shell(frame, w, False), clip(stripe, frame), chip)


def person_card(w, solid):
    frame = rect(-128, -94, 256, 188, 42)
    bust = union(disc(-56, -24, 25), clip(own.round_rect(128 - 104, 128 + 12, 96, 96, 48, 40), rect(-110, 0, 110, 50, 12)))
    return detail(shell(frame, w, solid), union(bust, line(fine(w, 19), (24, -30), (84, -30)), line(fine(w, 19), (24, 4), (84, 4)), line(fine(w, 19), (24, 38), (60, 38))), solid)


def server(w, solid):
    out = Path()
    for y in (-94, 10):
        marks = union(disc(88, y + 42, 9), line(fine(w), (-88, y + 42), (-24, y + 42)))
        out = union(out, detail(shell(rect(-128, y, 256, 84, 28), fine(w, 26), solid), marks, solid))
    return out


# Paper

def _page(w, solid, x=-94, y=-109, pw=188, ph=218, r=36, fold=66):
    page = polygon((x, y, r), (x + pw - fold, y, 14), (x + pw, y + fold, 14), (x + pw, y + ph, r), (x, y + ph, r))
    a, b = x + pw - fold - 4, y + fold + 4
    crease = line(w, (a, y + w / 2 + 4), (a, b - 12), (a + 3, b - 3), (a + 12, b), (x + pw - w / 2 - 4, b))
    return page, detail(shell(page, w, solid), crease, solid)


def doc(w, solid):
    return _page(w, solid)[1]


def doc_text(w, solid):
    return detail(doc(w, solid), union(line(fine(w, 22), (-44, 16), (44, 16)), line(fine(w, 22), (-44, 56), (44, 56))), solid)


def page(w, solid):
    return portrait(w, solid)


def page_text(w, solid):
    return detail(portrait(w, solid), union(*(line(fine(w, 23), (-48, y), (b, y)) for y, b in ((-50, 48), (-10, 48), (30, 10)))), solid)


def page_rich(w, solid):
    return detail(portrait(w, solid), union(rect(-52, -66, 104, 58, 12), line(w, (-46, 26), (46, 26)), line(w, (-46, 62), (46, 62))), solid)


def two_docs(w, solid):
    front, front_drawn = _page(w, solid, -112, -52, 152, 181, 32, 54)
    _, back = _page(w, solid, -40, -129, 152, 181, 32, 54)
    return union(subtract(back, grown(front)), front_drawn)


def clipboard(w, solid):
    board, clasp = rect(-94, -104, 188, 233, 40), rect(-48, -129, 96, 52, 20)
    return union(subtract(shell(board, w, solid), grown(clasp, 11)), clasp)


def clipboard_text(w, solid):
    return detail(clipboard(w, solid), union(*(line(fine(w, 23), (-46, y), (46, y)) for y in (-26, 18, 62))), solid)


def note(w, solid):
    frame = polygon((-109, -94, 40), (109, -94, 40), (109, 30, 16), (46, 94, 16), (-109, 94, 40))
    crease = line(w, (102, 28), (56, 28), (46, 31), (43, 41), (43, 86))
    return detail(shell(frame, w, solid), clip(crease, frame), solid)


def writing_pad(w, solid):
    frame = rect(-100, -104, 200, 208, 42)
    lines = union(line(fine(w), (-52, 6), (52, 6)), line(fine(w), (-52, 52), (18, 52)))
    return union(shell(frame, w, False), clip(frame, rect(-100, -104, 200, 58, 0.01)), lines)


def newspaper(w, solid):
    front = rect(-124, -109, 200, 218, 36)
    back = polygon((40, -62, 1), (124, -62, 32), (124, 109, 42), (30, 109, 1))
    sheet = union(front, rect(-60, 60, 136, 49, 0.01))
    side = subtract(shell(back, w, solid), sheet) if not solid else subtract(back, grown(sheet, 9))
    marks = union(rect(-86, -70, 124, 52, 10), line(fine(w), (-80, 20), (32, 20)), line(fine(w), (-80, 58), (32, 58)))
    return union(side, detail(shell(front, w, solid), marks, solid))


def calendar(w, solid):
    frame = rect(-109, -94, 218, 188, 40)
    head = clip(frame, rect(-109, -94, 218, 54, 0.01))
    column, row = (109 - w) / 4, (134 - w) / 6  # half of the space for each dot
    r = min(5 + w * 0.38, row * 0.62, column * 0.62)
    dots = [(x * column, y * row - 40) for y in (1.1, 3, 4.9) for x in (-3, -1, 1, 3) if (x, y) not in ((-3, 1.1), (3, 4.9))]
    return union(shell(frame, w, False), head, *(disc(x, y, r) for x, y in dots))


def bookmark(w, solid):
    return shell(polygon((-88, -110, 36), (88, -110, 36), (88, 112, 13), (0, 40, 9), (-88, 112, 13)), w, solid)


def envelope(w, solid):
    frame = rect(-131, -88, 262, 176, 38)
    flap = line(w, (-120, -72), (-14, 20), (0, 25), (14, 20), (120, -72))
    return detail(shell(frame, w, solid), clip(flap, inset(frame, w * 0.5) if not solid else frame), solid)


# Containers

def folder(w, solid):
    outline = polygon((-124, -94, 34), (-44, -94, 20), (-18, -70, 20), (124, -70, 36), (124, 94, 36), (-124, 94, 36))
    return detail(shell(outline, w, solid), line(w, (-124 + w / 2, 1.6 * w - 58), (124 - w / 2, 1.6 * w - 58)), solid)


def _tray(w, solid):
    body = polygon((-92, -88, 34), (92, -88, 34), (128, 14, 24), (128, 88, 36), (-128, 88, 36), (-128, 14, 24))
    shelf = own.stroke(_shelf(), w)
    return body, detail(shell(body, w, solid), clip(shelf, body), solid)


def _shelf():
    path = Path()
    path.moveTo(4, 142)
    path.lineTo(74, 142)
    path.cubicTo(88, 142, 84, 176, 108, 176)
    path.lineTo(148, 176)
    path.cubicTo(172, 176, 168, 142, 182, 142)
    path.lineTo(252, 142)
    return path


def tray(w, solid):
    return _tray(w, solid)[1]


def tray_full(w, solid):
    return detail(tray(w, solid), union(line(w, (-58, -48), (58, -48)), line(w, (-70, -14), (70, -14))), solid)


def _tray_arrow(w, solid, head):
    shaft = line(w, (0, -120), (0, 8))
    arrow = union(shaft, line(w, *head))
    return union(subtract(tray(w, solid).transform(1, 0, 0, 1, 0, 28), grown(shaft, 22)), arrow)


def tray_arrow_down(w, solid):
    return _tray_arrow(w, solid, ((-36, -28), (0, 8), (36, -28)))


def tray_arrow_up(w, solid):
    return _tray_arrow(w, solid, ((-36, -84), (0, -120), (36, -84)))


def archive_box(w, solid):
    lid = rect(-110, -94, 220, 58, 20)
    body = polygon((-96, -60, 1), (96, -60, 1), (96, 94, 38), (-96, 94, 38))
    body = subtract(shell(body, w, solid), grown(lid, 10) if solid else inset(lid, 1))
    return union(shell(lid, w, solid), detail(body, line(w, (-34, 0), (34, 0)), solid))


def trash(w, solid):
    can = polygon((-82, -82, 1), (82, -82, 1), (70, 114, 34), (-70, 114, 34))
    lid = line(w, (-90, -82), (90, -82))
    handle = shell(rect(-40, -114, 80, 60, 22), w, False)
    d = fine(w * 0.9, 15)
    ribs = union(line(d, (0, -40), (0, 72)), line(d, (-35, -40), (-31, 72)), line(d, (35, -40), (31, 72)))
    body = subtract(can, grown(lid, 9)) if solid else shell(can, w, False)
    return union(detail(body, ribs, solid), lid, subtract(handle, rect(-60, -82, 120, 40, 0.01)))


def bag(w, solid):
    body = polygon((-88, -58, 28), (88, -58, 28), (98, 102, 38), (-98, 102, 38))
    handle = union(curve(w, 0, -50, 42, 45, 180, 360), line(w, (-42, -50), (-42, -26)), line(w, (42, -50), (42, -26)))
    if solid:
        return union(subtract(body, clip(handle, body)), subtract(handle, body))
    return union(shell(body, w, False), handle)


def briefcase(w, solid):
    body = rect(-126, -58, 252, 156, 36)
    handle = subtract(shell(rect(-52, -98, 104, 90, 26), w, False), body)
    seam = union(line(w, (-120, 14), (120, 14)), line(w, (0, 2), (0, 28)))
    return union(handle, detail(shell(body, w, solid), clip(seam, body), solid))


def suitcase(w, solid):
    body = rect(-126, -58, 252, 156, 36)
    handle = subtract(shell(rect(-52, -98, 104, 90, 26), w, False), body)
    straps = union(line(w, (-70, -54), (-70, 94)), line(w, (70, -54), (70, 94)))
    return union(handle, detail(shell(body, w, solid), clip(straps, body), solid))


def _padlock(w, solid, x):
    body = rect(-80, -18, 160, 118, 32)
    arch = union(curve(w, x, -46, 48, 46, 180, 360), line(w, (x - 48, -46), (x - 48, -14 if x == 0 else -52)),
                 line(w, (x + 48, -46), (x + 48, -14 if x == 0 else -30)))
    if x:
        arch = union(curve(w, x, -46, 48, 46, 180, 360), line(w, (x - 48, -46), (x - 48, -14)), line(w, (x + 48, -46), (x + 48, -28)))
    return union(subtract(arch, body), shell(body, w, solid))


def lock(w, solid):
    return _padlock(w, solid, 0)


def lock_open(w, solid):
    return _padlock(w, solid, 92)


# Places and things

def house(w, solid):
    roof = line(w * 1.05, (-120, -2), (0, -98), (120, -2))
    walls = polygon((-88, -22, 1), (0, -92, 1), (88, -22, 1), (88, 107, 32), (-88, 107, 32))
    door = union(rect(-30, 28, 60, 90, 16), rect(-30, 80, 60, 30, 0.01))
    if solid:
        return union(subtract(walls, union(door, grown(roof, 9))), roof)
    below_roof = polygon((0, -98, 1), (150, 22, 1), (150, 130, 1), (-150, 130, 1), (-150, 22, 1))
    frame = clip(shell(rect(-88, -200, 176, 307, 32), w, False), below_roof)
    return union(frame, roof, clip(subtract(grown(door, fine(w * 0.9, 17)), door), inset(walls, w * 0.5)))


def chart_bars(w, solid):
    return union(*(shell(rect(x, 96 - h, 77, h, 22), w, solid) for x, h in ((-138, 84), (-38.5, 138), (61, 192))))


def laptop(w, solid):
    screen = rect(-116, -84, 232, 146, 28)
    return union(shell(screen, w, solid), line(w * 1.2, (-146, 73), (146, 73)))


def display(w, solid):
    return union(shell(rect(-130, -103, 260, 170, 34), w, solid), line(w, (-46, 94), (46, 94)), rect(-24, 60, 48, 36, 1))


def desktop(w, solid):
    screen = rect(-130, -103, 260, 170, 34)
    chin = clip(screen, rect(-130, 28, 260, 60, 0.01))
    return union(shell(screen, w, solid), chin, line(w, (-46, 94), (46, 94)), rect(-24, 60, 48, 36, 1))


def keyboard(w, solid):
    keys = [disc(x, y, 3 + fine(w) * 0.42) for y in (-36, 0) for x in (-90, -54, -18, 18, 54, 90)]
    return detail(shell(rect(-136, -80, 272, 160, 38), w, solid), union(*keys, line(w, (-54, 38), (54, 38)), disc(-90, 38, 3 + fine(w) * 0.42), disc(90, 38, 3 + fine(w) * 0.42)), solid)


def _cone(w, solid, x, k=1.0):
    shape = polygon((-70, -42, 18), (-26, -42, 8), (44, -88, 14), (62, -84, 14), (62, 84, 14), (44, 88, 14), (-26, 42, 8), (-70, 42, 18))
    return shell(shape.transform(k, 0, 0, k, 128 - 128 * k + x, 128 - 128 * k), w, solid)


def speaker(w, solid):
    return _cone(w, solid, 0)


def _speaker_waves(w, solid, n, x):
    return union(_cone(w, solid, x, 0.95), *(curve(fine(w, 23), x - 4, 0, r, r, -a, a) for r, a in ((98, 27), (134, 33), (170, 36))[:n]))


def speaker_1(w, solid):
    return _speaker_waves(w, solid, 1, -16)


def speaker_2(w, solid):
    return _speaker_waves(w, solid, 2, -34)


def speaker_3(w, solid):
    return _speaker_waves(w, solid, 3, -52)


def pencil(w, solid):
    """Lying along x, tip at the left, then turned."""
    shape = polygon((-118, 0, 5), (-76, -27, 7), (96, -27, 15), (118, -14, 13), (118, 14, 13), (96, 27, 15), (-76, 27, 7))
    band = line(w * 0.8, (72, -30), (72, 30))
    path = detail(shell(shape, w, solid), clip(band, shape), solid)
    return _turn(path, -45)


def _turn(path, degrees, x=0, y=0, k=1.0):
    a = math.radians(degrees)
    c, s = k * math.cos(a), k * math.sin(a)
    return path.transform(c, s, -s, c, 128 + x - 128 * c + 128 * s, 128 + y - 128 * s - 128 * c)


def square_pencil(w, solid):
    frame = rect(-109, -84, 193, 193, 44)
    bar = polygon((-86, 0, 5), (-54, -17, 6), (84, -17, 13), (84, 17, 13), (-54, 17, 6))
    mark = _turn(bar, -45, 42, -42)
    return union(subtract(shell(frame, w, False), grown(mark, 16)), mark)


# Speech bubbles

def _bubble(x, y, bw, bh, r, tail, at=0.3):
    body = rect(x, y, bw, bh, r)
    foot = x + bw * at
    low = y + bh
    return union(body, polygon((foot - tail * 0.5, low - 20, 1), (foot + tail * 1.5, low - 20, 1), (foot - tail * 0.45, low + tail * 0.95, 8)))


def bubble(w, solid):
    return shell(_bubble(-120, -106, 240, 174, 56, 40), w, solid)


def bubble_middle(w, solid):
    body = union(rect(-120, -106, 240, 174, 56), polygon((-40, 60, 1), (40, 60, 1), (0, 108, 9)))
    return shell(body, w, solid)


def message(w, solid):
    body = own.round_rect(128 - 119, 128 - 100, 238, 178, 118, 89)
    tail = polygon((-70, 30, 1), (30, 64, 1), (-84, 100, 9))
    return shell(union(body, tail), w, solid)


def two_bubbles(w, solid):
    left = _bubble(-154, -117, 210, 148, 48, 34)
    right = _bubble(-154, -42, 192, 130, 44, 30).transform(-1, 0, 0, 1, 256, 0)
    return union(shell(left, w, solid), subtract(shell(right, w, solid), grown(left)))


# People

def _figure(x=0, y=0, k=1.0):
    head = disc(0, -48, 47)
    body = clip(own.round_rect(128 - 97, 128 + 14, 194, 150, 97, 72), polygon((-97, 0, 1), (97, 0, 1), (97, 95, 24), (-97, 95, 24)))
    return [p.transform(k, 0, 0, k, 128 - 128 * k + x, 128 - 128 * k + y) for p in (head, body)]


def person(w, solid):
    return union(*(shell(p, w, solid) for p in _figure()))


def two_people(w, solid):
    front, back = _figure(-52, 0, 1.03), _figure(62, 6, 0.86)
    cover = union(*(grown(p) for p in front))
    return union(*(shell(p, w, solid) for p in front), *(subtract(shell(p, w, solid), cover) for p in back))


def three_people(w, solid):
    front = _figure(0, 0, 1.05)
    cover = union(*(grown(p) for p in front))
    sides = [p for x in (-126, 126) for p in _figure(x, 10, 0.8)]
    return union(*(shell(p, w, solid) for p in front), *(subtract(shell(p, w, solid), cover) for p in sides))


def _bust_in(frame, w, solid, k=1.0):
    bust = union(disc(0, -26 * k, 37 * k), own.round_rect(128 - 72 * k, 128 + 26 * k, 144 * k, 130 * k, 72 * k, 56 * k))
    if solid:
        return subtract(frame, clip(bust, inset(frame, 9)))
    return union(shell(frame, w, False), clip(bust, inset(frame, w + 7)))


def person_circle(w, solid):
    return _bust_in(own.disc(128, 128, 104), w, solid)


def person_square(w, solid):
    return _bust_in(rect(-96, -96, 192, 192, 46), w, solid)


def person_rectangle(w, solid):
    return _bust_in(rect(-128, -94, 256, 188, 42), w, solid)


def drive(w, solid):
    return detail(shell(rect(-128, -52, 256, 104, 34), w, solid), union(disc(86, 0, 5 + w * 0.4), line(w, (-84, 0), (20, 0))), solid)


def two_trays(w, solid):
    small = tray(w / 0.8, solid).transform(0.8, 0, 0, 0.8, 25.6, 25.6 - 59)
    # The lower tray shows only its front: the shelf and what is below it.
    body = polygon((-128, 26, 12), (-58, 26, 14), (-38, 52, 14), (38, 52, 14), (58, 26, 14), (128, 26, 12), (128, 116, 36), (-128, 116, 36))
    return union(subtract(small, grown(body)), shell(body, w, solid))


def court(w, solid):
    frame = rect(-128, -88, 256, 176, 36)
    marks = union(line(w, (0, -90), (0, 90)), curve(w, 0, 0, 34, 34, 0, 360), curve(w, -132, 0, 48, 48, -90, 90), curve(w, 132, 0, 48, 48, 90, 270))
    return detail(shell(frame, w, solid), clip(marks, frame), solid)


def splits(w, solid, frame, xs, ys):
    """A frame divided by lines at the given places."""
    l, t, r, b = frame.bounds
    lines = union(*(line(w, (x, t - 128), (x, b - 128)) for x in xs), *(line(w, (l - 128, y), (r - 128, y)) for y in ys))
    return clip(detail(shell(frame, w, solid), lines, solid), frame)


def square_split_x(w, solid):
    return splits(w, solid, rect(-96, -96, 192, 192, 46), [0], [])


def square_split_y(w, solid):
    return splits(w, solid, rect(-96, -96, 192, 192, 46), [], [0])


def square_split_xy(w, solid):
    return splits(w, solid, rect(-96, -96, 192, 192, 46), [0], [0])


def rectangle_split_x(w, solid):
    return splits(w, solid, rect(-128, -94, 256, 188, 42), [0], [])


def rectangle_split_y(w, solid):
    return splits(w, solid, rect(-128, -94, 256, 188, 42), [], [0])


def rectangle_split_xy(w, solid):
    return splits(w, solid, rect(-128, -94, 256, 188, 42), [0], [0])


def rectangle_split_3(w, solid):
    return splits(w, solid, rect(-128, -94, 256, 188, 42), [-43, 43], [])


def two_photos(w, solid):
    front = rect(-98, -70, 232, 174, 40)
    picture = photo(w, solid).transform(232 / 256, 0, 0, 174 / 188, 128 - 128 * 232 / 256 + 18, 128 - 128 * 174 / 188 + 17)
    back = subtract(shell(rect(-134, -104, 232, 174, 40), w, solid), grown(front))
    return union(back, picture)


def wallet(w, solid):
    frame = rect(-120, -94, 240, 188, 40)
    pocket = clip(rect(38, -26, 100, 56, 24), frame)
    if solid:
        return subtract(frame, subtract(grown(pocket, 7), inset(pocket, 1)))
    return union(shell(frame, w, False), shell(pocket, w, False))


def _box_arrow_on_square(w, solid, up):
    k, x, y = 0.8, 41, -29  # the front drawing's size and place
    place = lambda path: path.transform(k, 0, 0, k, 128 - 128 * k + x, 128 - 128 * k + y)
    front = place(_box_with_arrow(w / k, solid, up))
    cover = place(union(rect(-98, -36, 196, 158, 42), line(w / k, (0, -114), (0, 0))))
    back = shell(rect(-119, -26, 160, 158, 38), w, solid)
    return union(subtract(back, grown(cover)), front)


def box_arrow_up_2(w, solid):
    return _box_arrow_on_square(w, solid, True)


def box_arrow_down_2(w, solid):
    return _box_arrow_on_square(w, solid, False)


def triangles_to_line(w, solid):
    left = polygon((-126, -62, 16), (-26, 0, 11), (-126, 62, 16))
    left = shell(left, w, solid)
    return union(left, left.transform(-1, 0, 0, 1, 256, 0), line(w, (0, -92), (0, 92)))


def bullets_below_rectangle(w, solid):
    r = 6 + w * 0.45
    return union(shell(rect(-108, -104, 216, 104, 32), w, solid),
                 *(union(disc(-94, y, r), line(w, (-52, y), (100, y))) for y in (44, 92)))


def people_in_line(w, solid):
    """Three people behind each other, the first at the left."""
    drawing, cover = Path(), Path()
    for x, y, k in ((-88, 0, 1.05), (22, 6, 0.93), (122, 12, 0.81)):
        for part in _figure(x, y, k):
            shape = shell(part, w, solid)
            drawing = union(drawing, subtract(shape, cover) if x > -88 else shape)
        cover = union(cover, *(grown(p) for p in _figure(x, y, k)))
    return drawing


def _head(x, y, degrees, w, size=34):
    """An arrow head with its tip at (x, y), pointing to `degrees` (0 is right, 90 is down)."""
    ends = [math.radians(degrees + 180 + turn) for turn in (-45, 45)]
    a, b = ((x + size * math.cos(e), y + size * math.sin(e)) for e in ends)
    return line(w, a, (x, y), b)


def _ring_arrow(w, r, start, end, size=34):
    """Part of a circle with an arrow head at its end, clockwise for end > start."""
    e = math.radians(end)
    way = 1 if end > start else -1
    # The head leans inwards a little, so that it looks straight on the curve.
    return union(curve(w, 0, 0, r, r, start, end), _head(r * math.cos(e), r * math.sin(e), end + way * 78, w, size))


def circle_arrow(w, solid):
    return _ring_arrow(w, 100, -20, 290, 40)


def leaf_in_circle_arrow(w, solid):
    t = fine(w)
    blade = polygon((-46, 40, 34), (-46, -30, 58), (48, -46, 10), (40, 40, 58))
    vein = line(t * 0.8, (-58, 54), (6, -8))
    leaf = union(subtract(blade, grown(vein, 7)), vein) if solid else union(shell(blade, t, False), vein)
    return union(_ring_arrow(w, 112, -20, 290, 38), leaf)


def memories(w, solid):
    dots = [disc(100 * math.cos(math.radians(a)), 100 * math.sin(math.radians(a)), w * 0.55) for a in (112, 135, 158, 181, 204, 227, 250)]
    return union(curve(w, 0, 0, 100, 100, -90, 90), *dots, polygon((-28, -46, 10), (50, 0, 10), (-28, 46, 10)))


def fireworks(w, solid):
    """A large burst with a small one beside it, and the trail of the large one."""
    t = fine(w, 24)
    marks = []
    for x, y, a, b, n, turn in ((-22, -30, 34, 82, 10, 18), (84, 66, 17, 42, 8, 0)):
        for i in range(n):
            angle = math.radians(turn + 360 / n * i)
            if x < 0 and i == 2:
                continue  # room for the trail
            c, s = math.cos(angle), math.sin(angle)
            marks.append(line(t if x < 0 else t * 0.8, (x + a * c, y + a * s), (x + b * c, y + b * s)))
    return union(*marks, line(t, (-22, 6), (-22, 116)))


def rain(w, solid):
    return union(*(line(w, (x + 10, -17), (x - 10, 17)) for x in (-62, 0, 62)))


def crop_rotate(w, solid):
    frame = union(line(w, (-48, -78), (-48, 48), (78, 48)), line(w, (-78, -48), (48, -48), (48, 78)))
    return union(frame, _ring_arrow(w, 122, -72, -14, 30), _ring_arrow(w, 122, 108, 166, 30))


def fax(w, solid):
    t = fine(w)
    handset = rect(-134, -52, 58, 158, 26)
    body = rect(-62, -52, 196, 158, 30)
    paper = subtract(shell(rect(-34, -118, 140, 110, 18), w, False), rect(-60, -52 + (0 if solid else w * 0.5), 200, 100, 0.01))
    if solid:
        paper = subtract(paper, grown(body, 0.5))
    keys = [disc(x, y, 5 + t * 0.4) for y in (22, 62) for x in (24, 60, 96)]
    return union(paper, detail(shell(body, w, solid), union(*keys, line(t, (-28, 22), (-28, 62))), solid), shell(handset, w, solid))


def square_in_text(w, solid):
    """A page with a small picture and lines of text."""
    t = fine(w)
    marks = union(rect(-68, -66, 56, 56, 14), line(t, (16, -56), (62, -56)), line(t, (16, -20), (62, -20)),
                  line(t, (-62, 20), (62, 20)), line(t, (-62, 56), (30, 56)))
    k = 1 if solid else min(1, 1 - (w - 18.5) / 80)  # heavy frames leave less room
    return detail(square(w, solid), marks.transform(k, 0, 0, k, 128 - 128 * k, 128 - 128 * k), solid)


def small_widget(w, solid):
    """A home screen with one small widget in its corner."""
    frame = rect(-108, -108, 216, 216, 58)
    tile = rect(-66, -66, 74, 74, 22)
    return detail(shell(frame, w, solid), tile, solid)


def squares_dashed_overlap(w, solid):
    a, b = rect(-112, -112, 156, 156, 38), rect(-44, -44, 156, 156, 38)
    shared = clip(a, b)
    outline = shell(union(a, b), w, False)
    # Three dashes along each inner side of the shared part, clear of the outline.
    t = fine(w, 22)
    dashes = [line(t, *ends) for ends in (((-34, -8), (-34, 6)), ((-6, -34), (8, -34)), ((34, -6), (34, 8)), ((-8, 34), (6, 34)))]
    return union(outline, *dashes)


def selection_pins(w, solid):
    """The two handles of a text selection, with arrows that move them apart."""
    r = 9 + w * 0.6
    pins = [line(w, (-44, -70), (-44, 96)), disc(-44, -84, r), line(w, (44, -96), (44, 70)), disc(44, 84, r)]
    arrows = [line(w, (-122, 0), (-78, 0)), _head(-126, 0, 180, w, 32), line(w, (122, 0), (78, 0)), _head(126, 0, 0, w, 32)]
    return union(*pins, *arrows)


def flowchart(w, solid):
    """One step that leads to two others."""
    boxes = [rect(-44, -100, 88, 62, 20), rect(-122, 38, 88, 62, 20), rect(34, 38, 88, 62, 20)]
    t = fine(w, 21)
    links = union(line(t, (0, -38), (0, 0)), line(t, (-78, 38), (-78, 0), (78, 0), (78, 38)))
    return union(subtract(links, union(*boxes)), *(shell(box, t, solid) for box in boxes))


def skip_to_end(w, solid):
    """Two triangles and a bar."""
    first = polygon((-122, -66, 16), (-14, 0, 12), (-122, 66, 16))
    second = polygon((-20, -66, 16), (88, 0, 12), (-20, 66, 16))
    t = fine(w, 23)
    behind = shell(first, t, solid)
    bar = line(w, (112, -56), (112, 56))
    return union(subtract(behind, grown(second)), shell(second, t, solid), bar)


def _polar(r, degrees, x=0, y=0):
    a = math.radians(degrees)
    return x + r * math.cos(a), y + r * math.sin(a)


def _burst(w, inner, outer, angles, x=0, y=0):
    return union(*(line(w, _polar(inner, a, x, y), _polar(outer, a, x, y)) for a in angles))


def rays(w, solid):
    return _burst(w, 52, 100, range(0, 360, 45))


def slow_motion(w, solid):
    """A ring of ticks, long and close on one half and short on the other."""
    t = fine(w, 22)
    return union(_burst(t, 58, 100, range(-90, 91, 20)), _burst(t, 82, 100, range(112, 250, 20)))


def checklist_open(w, solid):
    t = fine(w, 23)
    return union(*(union(own.ring(128 - 84, 128 + y, 21 + t / 2, t), line(w, (-30, y), (104, y))) for y in (-72, 0, 72)))


def checklist_done(w, solid):
    marks = []
    for y in (-72, 0, 72):
        check = line(fine(w * 0.75, 15), (-96, y + 1), (-87, y + 10), (-71, y - 9))
        marks += [subtract(disc(-84, y, 31), check), line(w, (-30, y), (104, y))]
    return union(*marks)


def side_waves(w, solid):
    """Two waves on each side of an icon."""
    t = fine(w, 25)
    right = [curve(t, -20, 0, r, r, -a, a) for r, a in ((96, 30), (134, 32))]
    return union(*right, *(p.transform(-1, 0, 0, 1, 256, 0) for p in right))


def blinds(w, solid):
    t = fine(w, 22)
    slats = [line(t, (-86, y + 9), (86, y - 9)) for y in (-52, -12, 28, 68)]
    return union(line(w, (-108, -96), (108, -96)), *slats, line(t, (-56, -96), (-56, 96)), line(t, (56, -96), (56, 96)))


def _letter_c(w, bars):
    return union(curve(w, 4, 0, 62, 66, 48, 312), *bars)


def cent(w, solid):
    return _letter_c(w, [line(w, (8, -98), (8, 98))])


def colon_currency(w, solid):
    t = fine(w, 22)
    return _letter_c(w, [line(t, (x + 22, -98), (x - 22, 98)) for x in (-12, 28)])


def _letter_of_height(w, height):
    """The letter A and the scale that gives it this height, with strokes that are w wide after scaling."""
    k = 1
    for _ in range(3):
        a = own.letter_a(min(w / k, 40), False)
        k = height / (a.bounds[3] - a.bounds[1])
    return a, k


def letter_and_text(w, solid):
    """A letter with justified lines beside and below it."""
    t = fine(w, 26)
    a, k = _letter_of_height(w, 92)
    l, top, _, _ = a.bounds
    a = a.transform(k, 0, 0, k, 128 - 104 - k * l, 128 - 100 - k * top)
    return union(a, line(t, (20, -82), (104, -82)), line(t, (20, -26), (104, -26)), line(t, (-104, 30), (104, 30)), line(t, (-104, 84), (104, 84)))


def circle_on_line(w, solid):
    ball = disc(0, 0, 66)
    bar = line(w, (-122, 0), (122, 0))
    return union(subtract(bar, grown(ball)), shell(ball, w, solid))


def _cross(w, solid, filled):
    spots = {"left": (-66, 0), "top": (0, -66), "right": (66, 0), "bottom": (0, 66)}
    return union(*(shell(disc(x, y, 36), min(w, 24), solid or side == filled) for side, (x, y) in spots.items()))


def circles_cross(w, solid):
    return _cross(w, solid, None)


def circles_cross_left(w, solid):
    return _cross(w, solid, "left")


def clear_key(w, solid):
    """A leaning key with a cross."""
    body = polygon((-62, -76, 30), (126, -76, 30), (62, 76, 30), (-126, 76, 30))
    return detail(shell(body, w, solid), union(line(fine(w), (-30, -30), (30, 30)), line(fine(w), (-30, 30), (30, -30))), solid)


def skewed(w, solid):
    return shell(polygon((-62, -72, 24), (122, -72, 24), (62, 72, 24), (-122, 72, 24)), w, solid)


def jump_rope(w, solid):
    t = fine(w, 24)
    rope = curve(fine(w, 16), 0, -4, 98, 116, -200, 20)
    body = union(disc(0, -70, 21), line(t, (0, -30), (0, 26)), line(t, (0, 26), (-22, 58), (-14, 98)), line(t, (0, 26), (22, 58), (14, 98)),
                 line(t, (0, -24), (-46, 10), (-88, 34)), line(t, (0, -24), (46, 10), (88, 34)))
    return union(rope, body)


def flower_ornament(w, solid):
    """A leaf shaped like a heart, on a curled stem."""
    leaf = union(disc(-34, -34, 42), disc(-34, 34, 42), polygon((-46, -76, 24), (-10, -70, 30), (70, 0, 14), (-10, 70, 30), (-46, 76, 24)))
    stem = union(line(w, (-70, 0), (-6, 0)), curve(w, -70, 42, 42, 42, 170, 270))
    inside = line(fine(w), (-70, 0), (6, 0))
    leaf = subtract(leaf, grown(inside, 6)) if solid else shell(leaf, w, False)
    return union(leaf, stem if not solid else union(inside, curve(w, -70, 42, 42, 42, 170, 270)))


def rays_above(w, solid):
    """Rays in the upper half, for a hand below them."""
    return _burst(fine(w, 24), 92, 126, (-160, -125, -90, -55, -20))


def laptop_download(w, solid):
    t = fine(w, 25)
    base = subtract(laptop(w, solid), grown(union(line(t, (0, -120), (0, 34)), line(t, (-32, 2), (0, 34), (32, 2)))))
    return union(base, line(t, (0, -116), (0, 32)), line(t, (-32, 2), (0, 34), (32, 2)))


def top_third(w, solid):
    frame = rect(-130, -94, 260, 188, 42)
    inner = inset(frame, w + 11)
    return union(shell(frame, w, False), clip(inner, rect(-130, -94, 260, 68, 0.01)))


def top_left_quarter(w, solid):
    frame = rect(-130, -94, 260, 188, 42)
    return union(shell(frame, w, False), clip(inset(frame, w + 11), rect(-130, -94, 128, 92, 0.01)))


def kitchen_weight(w, solid):
    body = polygon((-62, -44, 26), (62, -44, 26), (100, 100, 28), (-100, 100, 28))
    knob = own.ring(128, 128 - 72, 34, fine(w, 24))
    return union(subtract(knob, body), shell(body, w, solid))


def _sheets(w, tops, heights=(-52, 0, 52)):
    """Flat sheets above each other. tops: which of them are solid, from the top."""
    path, cover = Path(), Path()
    for y, full in zip(heights, tops):
        sheet = polygon((0, y - 52, 14), (112, y, 12), (0, y + 52, 14), (-112, y, 12))
        path = union(path, subtract(shell(sheet, w, full), cover))
        cover = union(cover, grown(sheet, 10))
    return path


def sheets_top(w, solid):
    return _sheets(fine(w, 22), (True, False, False))


def sheets_bottom(w, solid):
    return _sheets(fine(w, 22), (False, False, True))


def two_sheets_top(w, solid):
    return _sheets(fine(w, 22), (True, False), (-28, 28))


def two_sheets_bottom(w, solid):
    return _sheets(fine(w, 22), (False, True), (-28, 28))


def sheets_dotted(w, solid):
    """A card in front of two that are only dotted."""
    front = polygon((-100, -52, 20), (-24, -104, 20), (-24, 58, 20), (-100, 110, 20))
    path = shell(front, w, solid)
    for x in (32, 92):
        dots = [(x, y) for y in (-100, -62, -24, 14, 52)] + [(x - 26, -82), (x - 26, 74)]
        path = union(path, *(disc(a, b, 5 + w * 0.3) for a, b in dots))
    return path


def _sized_letter(w, up):
    a, k = _letter_of_height(w, 150)
    l, top, _, _ = a.bounds
    a = a.transform(k, 0, 0, k, 128 - 118 - k * l, 128 - 72 - k * top)
    y = 1 if up else -1
    t = fine(w, 27)
    return union(a, line(t, (62, -30 + 14 * y), (90, -30 - 14 * y), (118, -30 + 14 * y)))


def letter_larger(w, solid):
    return _sized_letter(w, True)


def letter_smaller(w, solid):
    return _sized_letter(w, False)


def _trapezoid(w, solid, degrees):
    shape = polygon((-52, -62, 20), (52, -62, 20), (92, 62, 20), (-92, 62, 20))
    bar = line(w, *((-128, 0), (128, 0)) if degrees else ((0, -108), (0, 108)))
    return union(subtract(bar, grown(shape)), shell(shape, w, solid))


def trapezoid_across(w, solid):
    return _trapezoid(w, solid, 90)


def trapezoid_upright(w, solid):
    return _trapezoid(w, solid, 0)


def rear_wiper(w, solid):
    t = fine(w, 24)
    glass = polygon((-88, -80, 34), (88, -80, 34), (120, 56, 34), (-120, 56, 34))
    arm = union(line(t, (0, 96), (-34, 6)), line(t, (-70, 22), (4, -12)), disc(0, 96, 8 + t * 0.55))
    return union(subtract(shell(glass, w, solid), grown(arm)), arm)


def _heat(t, xs, top, bottom):
    """Warm air rising, as S-shaped lines."""
    h = (bottom - top) / 2
    r, out = h * 0.778, h * 0.596  # two arcs of 80 degrees that meet in the middle
    return union(*(union(curve(t, x + out, top + h / 2, r, r, 140, 220), curve(t, x - out, top + h * 1.5, r, r, -40, 40)) for x in xs))


def _windshield(w, solid):
    """Glass that is wider at the bottom"""
    return shell(polygon((-88, -84, 34), (88, -84, 34), (120, 40, 34), (-120, 40, 34)), w, solid)


def front_heat(w, solid):
    t = fine(w, 24)
    return union(_windshield(w, solid), _heat(t, (-52, 0, 52), 58, 122))


def rear_heat(w, solid):
    t = fine(w, 24)
    heat = _heat(t, (-44, 0, 44), -56, 14)
    return union(detail(_windshield(w, solid), heat, solid), line(t, (-60, 84), (60, 84)))


def front_wiper(w, solid):
    t = fine(w, 24)
    arms = union(line(t, (-20, 92), (-76, -12)), line(t, (62, 92), (6, -12)), disc(-20, 92, 6 + t * 0.5), disc(62, 92, 6 + t * 0.5))
    return union(subtract(_windshield(w, solid), grown(arms)), arms)


def heat_lines(w, solid):
    return _heat(fine(w, 26), (-56, 0, 56), -70, 70)


def wrong_way(w, solid):
    return detail(shell(disc(0, 0, 104), w, solid), rect(-60, -19, 120, 38, 12), solid)


def braille(w, solid):
    r = 9 + fine(w, 24) * 0.3
    return union(*(disc(x, y, r) for x in (-20, 20) for y in (-40, 0, 40)))


def handles(w, solid):
    """Two outlines with a handle at each corner, one over the other."""
    t = fine(w, 17)
    def frame(x, y, s):
        corners = [(x, y), (x + s, y), (x, y + s), (x + s, y + s)]
        dots = [rect(a - 15, b - 15, 30, 30, 9) for a, b in corners]
        edge = shell(rect(x - t / 2, y - t / 2, s + t, s + t, 4), t, False)
        cover = union(rect(x - t / 2, y - t / 2, s + t, s + t, 4), *dots)
        return union(subtract(edge, union(*dots)), *(shell(d, min(t, 10), solid) for d in dots)), cover
    front, cover = frame(-34, -34, 130)
    back, _ = frame(-96, -96, 130)
    return union(subtract(back, grown(cover, 10)), front)


def half_inverse(w, solid):
    """A circle in a circle, each solid on the side where the other is not."""
    big, small = disc(0, 0, 104), disc(0, 0, 54)
    left, right = rect(-128, -128, 128, 256, 0.01), rect(0, -128, 128, 256, 0.01)
    return union(shell(big, w, False), clip(subtract(big, small), left), clip(small, right))


def damp(w, solid):
    """Drops above waves."""
    t = fine(w, 24)
    def drop(x, y, k):
        return polygon((x, y - 62 * k, 5), (x + 40 * k, y + 8 * k, 26 * k), (x + 22 * k, y + 44 * k, 24 * k), (x - 22 * k, y + 44 * k, 24 * k), (x - 40 * k, y + 8 * k, 26 * k))
    drops = [shell(drop(x, y, k), t, solid) for x, y, k in ((-48, -48, 1), (48, -48, 1))]
    def wave(y):
        return union(*(curve(t, x, y, 26, 14, *((180, 360) if i % 2 else (0, 180))) for i, x in enumerate((-78, -26, 26, 78))))
    return union(*drops, wave(40), wave(88))


def nose_side(w, solid):
    if solid:
        return union(polygon((10, -112, 14), (30, -112, 14), (52, 24, 20), (52, 92, 20), (-20, 92, 20), (-60, 44, 24)), disc(-28, 54, 40), disc(40, 56, 38))
    outline = union(line(w, (14, -100), (-46, 30)), curve(w, -26, 52, 32, 30, 80, 230), line(w, (-20, 82), (10, 72)), curve(w, 36, 54, 32, 30, -80, 150))
    return outline


def pencil_and_line(w, solid):
    t = fine(w, 26)
    tool = _turn(pencil(w / 0.82, solid), 0, 26, -22, 0.82)
    trail = union(line(t, (-118, 100), (60, 100)))
    return union(subtract(trail, grown(tool)), tool)


def photo_over_text(w, solid):
    frame = rect(-104, -112, 208, 128, 32)
    hill = clip(polygon((-104, 6, 1), (-30, -52, 16), (24, -14, 12), (52, -34, 12), (104, 6, 1), (104, 40, 1), (-104, 40, 1)), frame)
    t = fine(w, 25)
    picture = subtract(frame, union(disc(46, -72, 14), subtract(grown(hill, 9), hill))) if solid else \
        union(shell(frame, w, False), hill)
    return union(picture, line(t, (-92, 56), (92, 56)), line(t, (-92, 102), (30, 102)))


def magazine(w, solid):
    """A cover with a title, a picture and a spine."""
    t = fine(w, 22)
    cover = rect(-86, -110, 172, 220, 32)
    marks = union(line(t, (-34, -68), (52, -68)), rect(-36, -36, 90, 76, 16), line(t, (-34, 72), (26, 72)))
    spine = line(t, (-62, -84), (-62, 84))
    if solid:
        return subtract(cover, union(marks, line(fine(w, 14), (-62, -112), (-62, 112))))
    return union(shell(cover, w, False), marks) if w > 26 else union(shell(cover, w, False), marks, clip(spine, cover))


def swirl_crossed(w, solid):
    """A swirl in a circle, crossed by three lines."""
    t = fine(w, 20)
    swirl = own.stroke(own.smooth([(128 + (8 + a * 0.085) * math.cos(math.radians(a)), 128 + (8 + a * 0.085) * math.sin(math.radians(a))) for a in range(0, 631, 30)]), t)
    lines = [line(t, (-46 + d, 46 + d), (46 + d, -46 + d)) for d in (-30, 0, 30)]
    return union(shell(disc(0, 0, 104), w, False), subtract(swirl, grown(union(*lines), 11)), *lines)


def lever_keypad(w, solid):
    """A door plate with keys above a lever."""
    t = fine(w, 24)
    plate = shell(rect(-104, -112, 112, 224, 34), w, False)
    keys = [disc(x, y, 5 + t * 0.35) for y in (-74, -42, -10) for x in (-76, -48, -20)]
    lever = union(disc(-48, 58, 10 + t * 0.6), line(w, (-48, 58), (104, 58)))
    return union(subtract(plate, grown(lever, 11)), *keys, lever)


def globe_asia(w, solid):
    """A globe with rough outlines of Asia, the islands south of it and Australia."""
    ball = disc(0, 0, 104)
    inner = disc(0, 0, 104 - (10 if solid else w * 0.5))
    asia = polygon((-120, -60, 4), (-60, -110, 4), (30, -110, 10), (62, -62, 14), (34, -40, 10), (40, -14, 12), (12, 4, 10), (2, 34, 9), (-14, 6, 8), (-34, 0, 8), (-46, 32, 10), (-66, -6, 10), (-110, -14, 4))
    australia = polygon((14, 56, 12), (44, 42, 10), (74, 50, 14), (66, 82, 16), (30, 78, 12))
    land = union(clip(asia, inner), clip(australia, inner), disc(30, 24, 8), disc(56, 14, 7), disc(68, -30, 6))
    return subtract(ball, land) if solid else union(shell(ball, w, False), land)


def pollen(w, solid):
    """A grain with spikes, and small ones around it."""
    t = fine(w, 23)
    body = disc(-18, 14, 56)
    spikes = _burst(t, 52, 82, range(0, 360, 45), -18, 14)
    dots = [disc(-36, 0, 9), disc(2, 6, 9), disc(-20, 38, 9)]
    grains = [disc(84, -78, 9 + t * 0.55), disc(34, -100, 6 + t * 0.4), disc(102, -28, 6 + t * 0.4)]
    grain = union(shell(body, w, solid), subtract(spikes, body))
    return union(subtract(grain, union(*dots)) if solid else union(grain, *(dots if w < 27 else [])), *grains)


def television(w, solid):
    """A set with two aerials."""
    t = fine(w, 26)
    body = rect(-118, -62, 236, 164, 38)
    aerials = line(t, (-44, -108), (0, -64), (44, -108))
    return union(subtract(aerials, body), shell(body, w, solid))


def phone(w, solid):
    return detail(shell(rect(-60, -108, 120, 216, 34), w, solid), line(fine(w * 0.8, 15), (-16, -76 + w * 0.3), (16, -76 + w * 0.3)), solid)


def phone_button(w, solid):
    return union(shell(rect(-60, -108, 120, 216, 28), w, False), disc(0, 70 - w * 0.3, 8 + fine(w) * 0.25), line(fine(w * 0.7, 13), (-12, -76 + w * 0.3), (12, -76 + w * 0.3)))


def tablet(w, solid):
    return union(shell(rect(-84, -108, 168, 216, 34), w, False), line(fine(w * 0.7, 13), (-26, 78 - w * 0.4), (26, 78 - w * 0.4)))


def cellular(w, solid):
    """Four bars, each taller than the one before."""
    t = min(w * 1.5, 34)
    return union(*(line(t, (x, 84), (x, 84 - rise)) for x, rise in ((-84, 22), (-28, 66), (28, 112), (84, 160))))


# Frames with one part filled, a gap away from the edge: soft:part_left and so on.

def _part(x, y, pw, ph, frame=rectangle, r=12):
    """x, y, pw and ph are shares of the space inside."""
    def draw(w, solid):
        outer = frame(w, True)
        l, t, rt, b = inset(outer, w + 11).bounds
        area = own.round_rect(l + x * (rt - l), t + y * (b - t), pw * (rt - l), ph * (b - t), r)
        return union(shell(outer, w, False), clip(inset(outer, w + 11), area))
    return draw


part_left, part_right = _part(0, 0, 0.48, 1), _part(0.52, 0, 0.48, 1)
part_top, part_bottom = _part(0, 0, 1, 0.48), _part(0, 0.52, 1, 0.48)
part_left_third, part_right_third, part_bottom_third = _part(0, 0, 0.34, 1), _part(0.66, 0, 0.34, 1), _part(0, 0.62, 1, 0.38)
part_center = _part(0.22, 0.2, 0.56, 0.6)
part_top_right, part_bottom_left, part_bottom_right = _part(0.52, 0, 0.48, 0.48), _part(0, 0.52, 0.48, 0.48), _part(0.52, 0.52, 0.48, 0.48)


def split_3x3(w, solid, frame=rect(-104, -104, 208, 208, 42), step=33):
    t = fine(w, 22)
    lines = union(*(union(line(t, (-140, a), (140, a)), line(t, (a, -140), (a, 140))) for a in (-step, step)))
    return subtract(frame, lines) if solid else union(shell(frame, w, False), clip(lines, inset(frame, w * 0.5)))


def rectangle_split_3x3(w, solid):
    t = fine(w, 20)
    frame = rect(-128, -94, 256, 188, 42)
    lines = union(*(union(line(t, (-140, a * 30), (140, a * 30)), line(t, (a * 42, -140), (a * 42, 140))) for a in (-1, 1)))
    return subtract(frame, lines) if solid else union(shell(frame, w, False), clip(lines, inset(frame, w * 0.5)))


# Devices

def two_displays(w, solid):
    front = rect(-92, -38, 212, 124, 28)
    back = shell(rect(-128, -92, 212, 124, 28), w, solid)
    return union(subtract(back, grown(front)), shell(front, w, solid), line(w, (-22, 112), (50, 112)), rect(-4, 82, 36, 30, 1))


def small_computer(w, solid):
    return detail(shell(rect(-124, -40, 248, 80, 30), w, solid), disc(82, 0, 5 + fine(w) * 0.35), solid)


def set_top_box(w, solid):
    return detail(shell(rect(-120, -48, 240, 96, 36), w, solid), line(fine(w, 18), (62, 0), (80, 0)), solid)


def tower(w, solid):
    t = fine(w, 22)
    marks = union(line(t, (-26, -66), (26, -66)), line(t, (-26, -30), (26, -30)), disc(0, 66, 6 + t * 0.4))
    return detail(shell(rect(-66, -112, 132, 224, 30), w, solid), marks, solid)


def monitor_old(w, solid):
    """A deep screen on a foot, for a PC."""
    screen = rect(-108, -104, 216, 160, 30)
    glass = shell(rect(-78, -76, 156, 104, 14), fine(w, 14), False)
    return union(detail(shell(screen, w, solid), glass, solid), line(w, (-60, 96), (60, 96)), rect(-26, 50, 52, 46, 1))


def round_speaker(w, solid):
    body = polygon((-64, -96, 40), (64, -96, 40), (88, 100, 62), (-88, 100, 62))
    top = curve(fine(w, 20), 0, -84, 46, 20, 20, 160)
    return detail(shell(body, w, solid), clip(top, body), solid)


def two_round_speakers(w, solid):
    one = round_speaker(w / 0.8, solid).transform(0.8, 0, 0, 0.8, 128 - 102.4 - 62, 25.6)
    return union(one, one.transform(1, 0, 0, 1, 156, 0))


def two_box_speakers(w, solid):
    def one(x):
        marks = union(shell(disc(x, 40, 28), fine(w, 16), False), disc(x, -48, 9 + fine(w) * 0.2))
        return detail(shell(rect(x - 58, -104, 116, 208, 26), w, solid), marks, solid)
    return union(one(-70), one(70))


def music_player(w, solid):
    marks = union(shell(rect(-38, -82, 76, 60, 10), fine(w, 14), False) if not solid else rect(-38, -82, 76, 60, 10), own.ring(128, 128 + 46, 34, fine(w, 16)))
    return detail(shell(rect(-68, -114, 136, 228, 28), w, solid), marks, solid)


def _bud(w, side, tip):
    """One earphone: a head with a stem, `side` -1 for the left."""
    head = disc(side * 52, -46, 36)
    stem = line(30, (side * 40, -40), (side * 34, 78))
    shape = union(head, stem)
    return union(shape, disc(side * 92, -56, 17)) if tip else shape


def earbuds_with_tips(w, solid):
    return union(*(union(_bud(w, s, False), subtract(disc(s * 98, -50, 20), grown(disc(s * 52, -46, 36), 9))) for s in (-1, 1)))


def earphones_wired(w, solid):
    t = fine(w, 20)
    wires = union(*(union(line(t, (s * 52, -20), (s * 52, 26)), curve(t, s * 26, 26, 26, 34, 0 if s > 0 else 90, 90 if s > 0 else 180)) for s in (-1, 1)))
    return union(*(disc(s * 60, -66, 32) for s in (-1, 1)), wires, line(t, (-26, 60), (26, 60)), line(t, (0, 60), (0, 108)))


def headset_round(w, solid):
    cups = [shell(rect(s * 84 - 28, -14, 56, 112, 26), w, solid) for s in (-1, 1)]
    band = curve(w, 0, -14, 84, 88, 180, 360)
    return union(subtract(band, union(*(rect(s * 84 - 28, -14, 56, 112, 26) for s in (-1, 1)))), *cups)


def dot_printer(w, solid):
    t = fine(w, 22)
    body = rect(-118, -34, 236, 104, 28)
    paper = shell(rect(-74, -108, 148, 90, 12), w, False)
    dots = union(*(disc(x, 8, 4 + t * 0.4) for x in (-60, -20, 20, 60)))
    return union(subtract(paper, body), detail(shell(body, w, solid), dots, solid), line(w, (-74, 102), (74, 102)))


def direction_pad(w, solid):
    a, b = 36, 106
    plus = polygon((-a, -b, 20), (a, -b, 20), (a, -a, 6), (b, -a, 20), (b, a, 20), (a, a, 6), (a, b, 20), (-a, b, 20), (-a, a, 6), (-b, a, 20), (-b, -a, 20), (-a, -a, 6))
    return shell(plus, w, solid)


def tape(w, solid):
    return union(own.ring(128 - 62, 128, 56, w), own.ring(128 + 62, 128, 56, w), line(w, (-62, 56 - w / 2), (62, 56 - w / 2)))


def joystick_pressed(side):
    def draw(w, solid):
        mark = own.letter(side, 20).transform(0.42, 0, 0, 0.42, 128 - 54, 128 - 54)
        return detail(shell(disc(0, 0, 104), w, solid), union(own.ring(128, 128, 66, fine(w, 14)), mark), solid)
    return draw


# Power and controls

def power_on(w, solid):
    return line(w, (0, -84), (0, 84))


def power_off(w, solid):
    return own.ring(128, 128, 88, w)


def power_toggle(w, solid):
    return union(own.ring(128, 128, 100, w), line(w, (0, -44), (0, 44)))


def moon_power(w, solid):
    """A crescent, for sleep."""
    return shell(subtract(disc(0, 0, 100), disc(46, -34, 84)), w, solid)


def sun_half(w, solid):
    return union(curve(w, 0, 40, 48, 48, 180, 360), line(w, (-112, 40), (112, 40)), *(line(w, _polar(80, a, 0, 40), _polar(104, a, 0, 40)) for a in (-150, -120, -90, -60, -30)))


# Marks

def magnify_letter(w, solid):
    return union(own.ring(128 - 20, 128 - 20, 82, w), line(w, (40, 40), (100, 100)),
                 own.letter("a", min(w, 24) / 0.42).transform(0.42, 0, 0, 0.42, 128 - 20 - 54, 128 - 24 - 54))


def letters_upper(w, solid):
    a = own.letter("a", w / 0.6).transform(0.6, 0, 0, 0.6, 0, 0)
    return union(*(own.letter(c, w / 0.62).transform(0.62, 0, 0, 0.62, 128 - 79 + dx, 128 - 79) for c, dx in (("a", -58), ("b", 62))))


def digits_123(w, solid):
    return union(*(own.number(n, w / 0.52).transform(0.52, 0, 0, 0.52, 128 - 66 + dx, 128 - 66) for n, dx in ((1, -72), (2, -8), (3, 70))))


def letter_cursor_box(w, solid):
    t = fine(w, 24)
    a = own.letter("a", t / 0.46).transform(0.46, 0, 0, 0.46, 128 - 59 - 40, 128 - 59)
    return detail(rectangle(w, solid), union(a, line(t, (50, -44), (50, 44))), solid)


def text_box(w, solid):
    t = fine(w, 24)
    a = own.letter("a", t / 0.46).transform(0.46, 0, 0, 0.46, 128 - 59 - 62, 128 - 59)
    return detail(rectangle(w, solid), union(a, line(t, (8, -24), (76, -24)), line(t, (8, 24), (76, 24))), solid)


def f_cursive(w, solid):
    return union(line(w, (-20, 96), (24, -72)), curve(w, 56, -64, 33, 34, 195, 300),
                 curve(w, -52, 88, 33, 26, 15, 120), line(w, (-34, -20), (52, -20)))


def line_weights(w, solid):
    return union(*(line(t, (-100, y), (100, y)) for y, t in ((-78, 7 + w * 0.2), (-34, 12 + w * 0.4), (18, 18 + w * 0.7), (80, 26 + w))))


def bold_underline(w, solid):
    b = own.letter("b", w * 1.5 / 0.74).transform(0.74, 0, 0, 0.74, 128 - 95, 128 - 95 - 30)
    return union(b, line(w, (-68, 100), (68, 100)))


def arrow_to_line(w, solid):
    """An arrow to the right that ends just before a line."""
    return union(line(w, (-100, 0), (46, 0)), line(w, (-10, -54), (46, 0), (-10, 54)), line(w, (96, -70), (96, 70)))


def arrow_branching(w, solid):
    return union(line(w, (0, 104), (0, -100)), _head(0, -100, -90, w, 44), line(w, (0, 60), (0, 40), (72, -28)), _head(76, -32, -45, w, 40))


def arrow_merging(w, solid):
    return union(line(w, (0, 30), (0, -100)), _head(0, -100, -90, w, 46), line(w, (-76, 100), (0, 26), (76, 100)))


joystick_left, joystick_right = joystick_pressed("l"), joystick_pressed("r")


def line_with_hands(w, solid):
    """Pointers on both sides of a line, pointing away from it."""
    return union(line(w, (0, -100), (0, 100)), *(polygon((s * 34, -46, 10), (s * 34, 46, 10), (s * 116, 0, 12)) for s in (-1, 1)))


def wheel(w, solid):
    """A ship's wheel."""
    spokes = [line(w, _polar(26, a), _polar(116, a)) for a in range(0, 360, 60)]
    return union(own.ring(128, 128, 82, w), own.ring(128, 128, 30, w), *(subtract(s, disc(0, 0, 26)) for s in spokes))


def gyro(w, solid):
    t = fine(w, 22)
    tilted = own.stroke(own.arc(Path(), 0, 0, 104, 38, 0, 360), t).transform(math.cos(0.7), math.sin(0.7), -math.sin(0.7), math.cos(0.7), 128, 128)
    return union(own.ring(128, 128, 108, w), tilted, disc(0, 0, 12 + w * 0.3))


def pressure(w, solid):
    t = fine(w, 22)
    marks = [line(t, _polar(72, a), _polar(78, a)) for a in (-210, -170, -130, -90, -50, -10, 30)]
    return union(own.ring(128, 128, 108, w), *marks, line(t, (0, 14), (34, -34)), own.ring(128, 128 + 26, 14 + t * 0.5, t))


def fork(w, solid):
    """A tuning fork."""
    return union(line(w, (-40, -108), (-40, 0)), line(w, (40, -108), (40, 0)), curve(w, 0, 0, 40, 40, 0, 180), line(w, (0, 40), (0, 108)))


def moustache(w, solid):
    half = polygon((0, -26, 8), (40, -48, 26), (78, -22, 30), (124, -34, 6), (106, 34, 40), (46, 44, 40), (0, 14, 14))
    left = half.transform(-1, 0, 0, 1, 256, 0)
    return shell(union(half, left), w, solid)


def brow(w, solid):
    return polygon((-112, 26, 10), (-30, -34, 60), (112, 6, 6), (20, 2, 60), (-104, 46, 10))


def comb_teeth(w, solid):
    t = fine(w, 14)
    return union(shell(rect(-120, -64, 240, 52, 22), w, solid) if solid else shell(rect(-120, -64, 240, 52, 22), min(w, 22), False),
                 *(line(t, (x, -20), (x, 62)) for x in range(-108, 109, 27)))


def storm(w, solid):
    """Two arms round an eye."""
    return union(own.ring(128, 128, 46, w), curve(w, 22, 0, 84, 84, 180, 275), curve(w, -22, 0, 84, 84, 0, 95))


def sun_dots(w, solid):
    t = fine(w, 24)
    return union(shell(disc(0, 0, 52), w, solid), *(disc(*_polar(r, a + (15 if r > 90 else 0)), 5 + t * 0.35) for r in (84, 112) for a in range(0, 360, 30)))


def wind_flakes(w, solid):
    t = fine(w, 18)
    def flake(x, y, s):
        return union(*(line(t, (x + s * math.cos(a), y + s * math.sin(a)), (x - s * math.cos(a), y - s * math.sin(a))) for a in (0, math.pi / 3, 2 * math.pi / 3)))
    gust = union(line(w, (-112, -30), (10, -30)), curve(w, 10, -62, 32, 32, 90, -160), line(w, (-112, 24), (64, 24)), curve(w, 64, 56, 32, 32, -90, 160))
    return union(gust, flake(88, -66, 26), flake(-60, 78, 26), flake(-84, -80, 22))


def hail(w, solid):
    t = fine(w, 24)
    return union(*(disc(x, y, 7 + t * 0.4) for x, y in ((-60, -30), (0, -30), (60, -30), (-30, 20), (30, 20))))


def sleet(w, solid):
    t = fine(w, 24)
    return union(*(line(t, (x + 8, -36), (x - 6, -8)) for x in (-54, 54)), disc(0, -22, 7 + t * 0.4), *(disc(x, 28, 7 + t * 0.4) for x in (-66, 40)), line(t, (-6, 14), (-20, 42)))


# Solids

def drum(w, solid):
    body = union(rect(-84, -78, 168, 156, 0.01), own.arc(Path(), 128, 128 - 78, 84, 32, 0, 360), own.arc(Path(), 128, 128 + 78, 84, 32, 0, 360))
    rim = curve(w, 0, -78, 84 - w / 2, 32 - min(w, 24) / 2, 0, 180)
    return subtract(body, curve(fine(w, 14), 0, -66, 84, 32, 0, 180)) if solid else union(shell(body, w, False), clip(rim, body))


def drum_split(w, solid):
    body = union(rect(-84, -78, 168, 156, 0.01), own.arc(Path(), 128, 128 - 78, 84, 32, 0, 360), own.arc(Path(), 128, 128 + 78, 84, 32, 0, 360))
    middle = curve(fine(w, 22), 0, 6, 84, 32, 0, 180)
    return subtract(drum(w, True), middle) if solid else union(drum(w, False), clip(middle, body))


def solid_cone(w, solid):
    body = union(polygon((0, -112, 14), (92, 74, 1), (-92, 74, 1)), own.arc(Path(), 128, 128 + 74, 92, 32, 0, 360))
    return shell(body, w, solid) if solid else union(shell(body, w, False), clip(curve(fine(w, 20), 0, 74, 88, 30, 180, 360), body))


def solid_pyramid(w, solid):
    body = polygon((0, -104, 12), (116, 56, 14), (6, 108, 14), (-116, 56, 14))
    edge = line(fine(w, 22), (0, -92), (6, 100))
    return subtract(body, edge) if solid else union(shell(body, w, False), clip(edge, body))


def right_triangle(w, solid):
    return shell(polygon((94, -96, 22), (94, 92, 26), (-112, 92, 20)), w, solid)


def shape_square(w, solid):
    """A square with straight corners."""
    return shell(rect(-94, -94, 188, 188, 8), w, solid)


def shape_split_2x2(w, solid):
    t = fine(w, 24)
    cross = union(line(t, (-128, 0), (128, 0)), line(t, (0, -128), (0, 128)))
    frame = rect(-94, -94, 188, 188, 8)
    return subtract(frame, cross) if solid else union(shell(frame, w, False), clip(cross, frame))


def shape_split_3x3(w, solid):
    return split_3x3(w, solid, rect(-94, -94, 188, 188, 8), 31)


def sheets_three(w, solid):
    return union(*(shell(rect(-84 + d, -30 - d, 118, 118, 28), w, solid) if i == 0 else
                   subtract(shell(rect(-84 + d, -30 - d, 118, 118, 28), w, solid), grown(rect(-84 + d - 34, -30 - d + 34, 118, 118, 28)))
                   for i, d in enumerate((0, 34, 68))))


def view_flat(w, solid):
    return union(*(own.letter(c, w / 0.62) .transform(0.62, 0, 0, 0.62, 128 - 79 + 58, 128 - 79) for c in "d"),
                 own.number(2, w / 0.62).transform(0.62, 0, 0, 0.62, 128 - 79 - 58, 128 - 79))


def axes_arrows(w, solid):
    """Arrows along three axes."""
    ends = ((0, -108, -90), (-98, 70, 145), (98, 70, 35))
    return union(*(union(line(w, (0, 10), (x, y)), _head(x, y, a, w, 38)) for x, y, a in ends))


def axes_boxes(w, solid):
    ends = ((0, -92), (-86, 64), (86, 64))
    boxes = [rect(x - 20, y - 20, 40, 40, 10) for x, y in ends]
    return union(subtract(union(*(line(w, (0, 10), e) for e in ends)), union(*boxes)), *(shell(b, fine(w, 14), solid) for b in boxes))


def panorama(w, solid):
    """A wide picture that bends in."""
    path = Path()
    path.moveTo(128 - 124, 128 - 74)
    path.cubicTo(128 - 50, 128 - 46, 128 + 50, 128 - 46, 128 + 124, 128 - 74)
    path.lineTo(128 + 124, 128 + 74)
    path.cubicTo(128 + 50, 128 + 46, 128 - 50, 128 + 46, 128 - 124, 128 + 74)
    path.close()
    body = union(path, own.stroke(path, 20))
    marks = union(line(fine(w, 22), (-96, 48), (-34, -4), (8, 28), (44, -4), (104, 46)))
    return union(shell(body, w, solid), clip(marks, inset(body, w * 0.5))) if not solid else subtract(body, clip(marks, inset(body, 14)))


def reader(w, solid):
    """A person behind a desk."""
    desk = union(line(w, (-120, 34), (120, 34)), line(w, (-96, 34), (-96, 108)), line(w, (96, 34), (96, 108)))
    bust = clip(polygon((-62, 60, 1), (-62, -14, 50), (62, -14, 50), (62, 60, 1)), rect(-128, -128, 256, 148, 0.01))
    return union(desk, shell(disc(0, -72, 36), w, solid), bust if solid else subtract(shell(polygon((-62, 60, 1), (-62, -14, 50), (62, -14, 50), (62, 60, 1)), w, False), rect(-128, 20, 256, 90, 0.01)))


def eject_dock(w, solid):
    """An arrow head over a drive."""
    return union(shell(polygon((0, -104, 14), (88, -8, 16), (-88, -8, 16)), w, solid), detail(shell(rect(-104, 34, 208, 66, 24), w, solid), disc(68, 67, 4 + fine(w) * 0.35), solid))


def old_phone(w, solid):
    """A telephone with its receiver on top."""
    grip = polygon((-120, -84, 40), (120, -84, 40), (120, -28, 14), (66, -28, 14), (62, -48, 8), (-62, -48, 8), (-66, -28, 14), (-120, -28, 14))
    body = polygon((-48, -20, 10), (48, -20, 10), (100, 92, 26), (-100, 92, 26))
    return union(grip, detail(shell(body, w, solid), own.ring(128, 128 + 38, 26, fine(w, 16)), solid))


def candy_bar(w, solid):
    t = fine(w, 15)
    keys = [disc(x, y, 3 + t * 0.45) for y in (22, 50, 78) for x in (-28, 0, 28)]
    return detail(shell(rect(-60, -114, 120, 228, 34), w, solid), union(shell(rect(-34, -84, 68, 74, 8), t, False), *keys), solid)


def grid_cross_split(w, solid):
    """Two squares on both sides of a line."""
    return union(line(w, (0, -100), (0, 100)), *(shell(rect(-37 + s * 78, -38, 74, 76, 20), w, solid) for s in (-1, 1)))


def screen_dock(w, solid):
    return detail(rectangle(w, solid), line(fine(w, 26), (-66, 56), (66, 56)), solid)


def screen_menu(w, solid):
    return detail(rectangle(w, solid), line(fine(w, 24), (-80, -54), (80, -54)), solid)


def screen_menu_dock(w, solid):
    return detail(rectangle(w, solid), union(line(fine(w, 20), (-84, -56), (84, -56)), line(fine(w, 24), (-60, 56), (60, 56))), solid)


def smoke_drift(w, solid):
    """Uneven puffs drifting to the right."""
    puff = union(disc(-74, 38, 40), disc(-28, -14, 50), disc(40, -40, 44), disc(84, 12, 36), disc(28, 38, 48))
    return shell(puff, w, solid)


def live_photo_play(w, solid):
    t = fine(w, 14)
    dots = union(*(disc(*_polar(108, a), 3 + t * 0.35) for a in range(0, 360, 12)))
    return union(dots, own.ring(128, 128, 82, w), polygon((-22, -36, 9), (40, 0, 9), (-22, 36, 9)))


def wifi_warning(w, solid):
    """Waves with an exclamation mark in front of their middle."""
    mark = union(line(w * 1.1, (0, -22), (0, 38)), disc(0, 80, 6 + w * 0.62))
    waves = union(*(curve(w, 0, 80, r, r, -90 - a, -90 + a) for r, a in ((68, 42), (118, 44), (168, 44))))
    room = union(own.stroke(own.polyline((128, 128 - 30), (128, 128 + 90)), w * 1.1 + 34), disc(0, 80, 26 + w * 0.5))
    return own.layered(mark, subtract(waves, room))


def desktop_download(w, solid):
    t = fine(w, 25)
    base = subtract(desktop(w, solid), grown(union(line(t, (0, -140), (0, 14)), line(t, (-32, -18), (0, 14), (32, -18)))))
    return union(base, line(t, (0, -136), (0, 12)), line(t, (-32, -20), (0, 12), (32, -20)))


portrait_center = _part(0.2, 0.22, 0.6, 0.56, frame=portrait)


def tablet_button(w, solid):
    return union(shell(rect(-84, -108, 168, 216, 28), w, False), disc(0, 80 - w * 0.4, 7 + fine(w) * 0.2))
