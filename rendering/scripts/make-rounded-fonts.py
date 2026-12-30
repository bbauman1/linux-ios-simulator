#!/usr/bin/env python3
"""Makes the fonts for the rounded system font: Inter with the ends of its strokes rounded.

Usage: make-rounded-fonts.py <folder with Inter's .otf files, version 4>
Writes fonts/*.ttf. Needs fonttools, skia-pathops and shapely. The simulator itself only needs the results.
"""
import math, sys, pathlib
from fontTools.ttLib import TTFont, newTable
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools import subset
import pathops
from shapely.geometry import Polygon, MultiPoint
from shapely.ops import unary_union
def shape(glyph, gs):
    """The glyph as polygons, fine enough for its curves not to show corners."""
    p = pathops.Path(); glyph.draw(p.getPen(glyphSet=gs)); p.simplify(fix_winding=True)
    rings = []
    for c in p.contours:
        at, pts = None, []
        for verb, q in c.segments:
            if verb in ('moveTo', 'lineTo'): pts.append(q[0]); at = q[0]
            elif verb == 'curveTo':
                a, b, e = q
                for k in range(1, 17):
                    t = k / 16; u = 1 - t
                    pts.append(tuple(u**3*at[d] + 3*u*u*t*a[d] + 3*u*t*t*b[d] + t**3*e[d] for d in (0, 1)))
                at = e
            elif verb == 'qCurveTo':
                a, e = q[-2:]
                for k in range(1, 17):
                    t = k / 16; u = 1 - t
                    pts.append(tuple(u*u*at[d] + 2*u*t*a[d] + t*t*e[d] for d in (0, 1)))
                at = e
        if len(pts) > 2: rings.append(Polygon(pts).buffer(0))
    out = Polygon()
    for r in sorted(rings, key=lambda r: -r.area): out = out.symmetric_difference(r)
    return out
def opened(p, r): return p.buffer(-r, quad_segs=24).buffer(r, quad_segs=24)
def parts(p): return [g for g in getattr(p, 'geoms', [p]) if g.geom_type == 'Polygon' and g.area > 0]
def corners(p):
    """The points where the outline turns sharply around the ink."""
    out = []
    for g in parts(p):
        for ring, inner in [(g.exterior, False)] + [(r, True) for r in g.interiors]:
            q = list(ring.coords)[:-1]
            if ring.is_ccw == inner: q.reverse()  # ink on the left
            for k, b in enumerate(q):
                a, c = q[k - 1], q[(k + 1) % len(q)]
                u, v = (b[0]-a[0], b[1]-a[1]), (c[0]-b[0], c[1]-b[1])
                if math.atan2(u[0]*v[1]-u[1]*v[0], u[0]*v[0]+u[1]*v[1]) > math.radians(30): out.append(b)
    return MultiPoint(out)
def cut(p, r, sharp):
    """Rounds the sharp corners with radius r. Anything else that is too thin for r stays."""
    b = opened(p, r)
    keep = [c.buffer(1).intersection(p) for c in parts(p.difference(b)) if c.area > .55 * r * r or c.distance(sharp) > 1]
    return unary_union([b] + keep)
def rounded(p, thin, thick):
    """Ends as round as the thick strokes allow, without losing the thin ones."""
    if not p.area: return p
    sharp = corners(p)
    if sharp.is_empty: return p
    a = cut(p, thin, sharp)
    b = opened(p, thick)
    # Where the wide radius cuts off only a corner, take that. Elsewhere the narrow one.
    keep = [c.buffer(1).intersection(a) for c in parts(a.difference(b)) if c.area > .55 * thick * thick or c.distance(sharp) > thin]
    return unary_union([b.intersection(a)] + keep)
def draw(p, pen):
    for g in parts(p.simplify(1)):
        for ring, clockwise in [(g.exterior, True)] + [(r, False) for r in g.interiors]:
            pts = list(ring.coords)[:-1]
            if ring.is_ccw == clockwise: pts.reverse()
            pen.moveTo(pts[0])
            for q in pts[1:]: pen.lineTo(q)
            pen.closePath()
def width(gs, name, axis):
    p = pathops.Path(); gs[name].draw(p.getPen(glyphSet=gs))
    return p.bounds[axis + 2] - p.bounds[axis]
def make(src, out, family, style):
    f = TTFont(src)
    o = subset.Options()
    o.layout_features = ['kern', 'mark', 'mkmk', 'ccmp', 'locl', 'calt', 'case', 'tnum']
    o.name_IDs, o.notdef_outline = ['*'], True
    s = subset.Subsetter(o)
    s.populate(unicodes=[*range(0x20, 0x180), *range(0x2010, 0x2040), 0x20AC, 0x2122, 0x2190, 0x2191, 0x2192, 0x2193, 0x2212, 0x2248, 0x2260, 0x2264, 0x2265])
    s.subset(f)
    gs, order, glyphs = f.getGlyphSet(), f.getGlyphOrder(), {}
    thin, thick = .455 * width(gs, 'hyphen', 1), .48 * width(gs, 'l', 0)
    for n in order:
        pen = TTGlyphPen(None)
        draw(rounded(shape(gs[n], gs), thin, thick), pen)
        glyphs[n] = pen.glyph()
    f['loca'], f['glyf'] = newTable('loca'), newTable('glyf')
    f['glyf'].glyphOrder, f['glyf'].glyphs = order, glyphs
    for t in ('CFF ', 'VORG'):
        if t in f: del f[t]
    m = f['maxp']
    m.tableVersion = 0x00010000
    for k in ('TwilightPoints', 'Storage', 'FunctionDefs', 'InstructionDefs', 'StackElements', 'SizeOfInstructions', 'ComponentElements', 'Points',
              'Contours', 'CompositePoints', 'CompositeContours', 'ComponentDepth'): setattr(m, 'max' + k, 0)
    m.maxZones = 1
    f.sfntVersion = '\0\1\0\0'
    f['post'].formatType = 3.0
    for n in order:
        glyphs[n].recalcBounds(f['glyf'])
        f['hmtx'][n] = (f['hmtx'][n][0], getattr(glyphs[n], 'xMin', 0))
    copyright, license, url = (f['name'].getDebugName(k) for k in (0, 13, 14))
    f['name'].names = []
    ps = family.replace(' ', '') + '-' + style
    for k, v in {0: copyright + '. Modified for tapsim: stroke ends rounded.', 1: f'{family} {style}', 2: 'Regular', 3: ps, 4: f'{family} {style}',
                 5: 'Version 1.000', 6: ps, 13: license, 14: url, 16: family, 17: style}.items(): f['name'].setName(v, k, 3, 1, 0x409)
    f.save(out)

if __name__ == '__main__':
    inter, to = pathlib.Path(sys.argv[1]), pathlib.Path(__file__).resolve().parent.parent / 'fonts'
    for file, family in (('Inter', 'Tapsim Rounded'), ('InterDisplay', 'Tapsim Rounded Display')):
        for style in ('Light', 'Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold', 'Black'):
            make(inter / f'{file}-{style}.otf', to / f'{family.replace(" ", "")}-{style}.ttf', family, style)
