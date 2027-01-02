#!/usr/bin/env python3
"""Makes the compressed, condensed and expanded system fonts from Inter's variable font.

Usage: make-width-fonts.py <InterVariable.ttf, version 4>
Writes fonts/Tapsim{Compressed,Condensed,Expanded}-*.ttf. Needs fonttools. The simulator itself only needs the results.

Each letter is scaled sideways to the width measured on Apple's simulator (the "widths" page of test-apps/31-common-swiftui).
So that upright strokes don't get thinner or thicker with it, the places across come from a heavier or lighter
weight of Inter, and the heights from the weight that was asked for: the outlines of its weights have the same points.
"""
import json, pathlib, sys, unicodedata
from fontTools import subset
from fontTools.pens.boundsPen import BoundsPen
from fontTools.pens.recordingPen import DecomposingRecordingPen
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.ttLib import TTFont
from fontTools.ttLib.tables import otTables
from fontTools.varLib import instancer

ROOT = pathlib.Path(__file__).resolve().parents[2]
MEASURED = ROOT / 'test-apps/31-common-swiftui/reference/iphone16-ios18.0/widths-light.json'
STYLES = {'Light': 300, 'Regular': 400, 'Medium': 500, 'SemiBold': 600, 'Bold': 700, 'ExtraBold': 800, 'Black': 900}
# Width of upright strokes next to the standard width's, regular and bold, read off Apple's pictures.
STEMS = {'compressed': (.926, .932), 'condensed': (.953, .98), 'expanded': (1.18, 1.274)}
OPSZ, CAP = 20, 1443 / 2048  # the renderer scales capitals to this height

def measured():
    out = {}
    def walk(n):
        label = n.get('label') or ''
        if ': ' in label and len(label) > 200:
            key, numbers = label.split(': ', 1)
            out[tuple(key.split())] = [float(x) for x in numbers.split()]
        for c in n.get('children', []): walk(c)
    d = json.loads(MEASURED.read_text())
    walk(d.get('root', d.get('tree', d)))
    return out

def between(weight, regular, bold, black):
    if weight <= 700: return regular + (bold - regular) * (weight - 400) / 300
    return bold + (black - bold) * (weight - 700) / 200

class Source:
    def __init__(self, path):
        self.path, self.font, self.sets = path, TTFont(path), {}
        self.cmap, self.units = self.font.getBestCmap(), self.font['head'].unitsPerEm
        self.names = {g: c for c, g in sorted(self.cmap.items(), reverse=True)}
    def at(self, weight):
        weight = round(min(900, max(100, weight)))
        if weight not in self.sets: self.sets[weight] = self.font.getGlyphSet(location={'wght': weight, 'opsz': OPSZ})
        return self.sets[weight]
    def advance(self, name, weight): return self.at(weight)[name].width
    def stem(self, weight):
        p = BoundsPen(self.at(weight)); self.at(weight)[self.cmap[ord('l')]].draw(p)
        return p.bounds[2] - p.bounds[0]
    def drawing(self, name, weight):
        p = DecomposingRecordingPen(self.at(weight)); self.at(weight)[name].draw(p)
        return p.value

def base(source, name):
    """The plain character that a glyph is a form of: a for ä, 1 for one.tf."""
    c = source.names.get(name) or source.names.get(name.split('.')[0])
    if c is None: return None
    c = unicodedata.normalize('NFD', chr(c))[0]
    c = {'ı': 'i', 'ȷ': 'j', 'ł': 'l', 'Ł': 'L', 'đ': 'd', 'Đ': 'D', 'ð': 'd', 'ø': 'o', 'Ø': 'O', 'ħ': 'h', 'Ħ': 'H', 'ŧ': 't', 'Ŧ': 'T',
         '’': "'", '‘': "'", '‚': ',', '−': '+', '×': '+', '÷': '+', '•': '*', '€': 'C', '£': 'L', '\u00a0': ' '}.get(c, c)
    return c if ' ' <= c <= '~' else None

def make(source, out, width, style):
    weight, letters = STYLES[style], measured()
    units = source.font['OS/2'].sCapHeight / CAP  # of Inter per em of text as drawn
    def target(c): return between(weight, *(letters[width, w][ord(c) - 32] for w in ('regular', 'bold', 'black'))) / 17 * units
    low, high = STEMS[width]
    stem = source.stem(weight) * (low + (high - low) * min(1, max(0, (weight - 400) / 300)))

    def fit(name, wanted):
        """How much to scale, and the weight whose strokes are right after that."""
        heavy = weight
        for _ in range(12):
            scale = wanted / source.advance(name, heavy)
            a, b = 100, 900
            while b - a > 1:
                m = (a + b) / 2
                if source.stem(m) * scale < stem: a = m
                else: b = m
            if abs(heavy - a) < 1: break
            heavy = (heavy + a) / 2
        heavy = round(heavy)
        return wanted / source.advance(name, heavy), heavy
    plain = {c: fit(source.cmap[ord(c)], target(c)) for c in map(chr, range(33, 127))}
    mean = sum(plain[c][0] for c in 'abcdefghijklmnopqrstuvwxyz') / 26
    usual = fit(source.cmap[ord('n')], target('n'))

    f = instancer.instantiateVariableFont(TTFont(source.path), {'wght': weight, 'opsz': OPSZ}, inplace=True)
    o = subset.Options()
    o.layout_features, o.name_IDs, o.notdef_outline, o.glyph_names, o.hinting = ['kern', 'mark', 'mkmk', 'ccmp', 'locl', 'case', 'tnum'], ['*'], True, True, False
    s = subset.Subsetter(o)
    s.populate(unicodes=[*range(0x20, 0x180), *range(0x2010, 0x2040), 0x20AC, 0x2122, 0x2190, 0x2191, 0x2192, 0x2193, 0x2212, 0x2248, 0x2260, 0x2264, 0x2265])
    s.subset(f)
    glyphs, widths = {}, {}
    for name in f.getGlyphOrder():
        c = base(source, name)
        if c == ' ':
            scale, heavy = target(' ') / source.advance(source.cmap[32], weight), weight
        elif c and c.isdigit() and '.tf' in name: scale, heavy = fit(name, target('0'))
        else: scale, heavy = plain.get(c, usual)
        # Narrow arrows, marks and fractions: scaled as letters usually are.
        pen = TTGlyphPen(None)
        across, up = source.drawing(name, heavy), source.drawing(name, weight)
        assert [(v, len(p)) for v, p in across] == [(v, len(p)) for v, p in up], name
        for (verb, p), (_, q) in zip(across, up):
            getattr(pen, verb)(*((a[0] * scale, b[1]) if a and b else None for a, b in zip(p, q)))
        glyphs[name] = pen.glyph()
        widths[name] = round(source.advance(name, heavy) * scale)
    f['glyf'].glyphs = glyphs
    f['glyf'].glyphOrder = f.getGlyphOrder()
    for name, g in glyphs.items():
        g.recalcBounds(f['glyf'])
        f['hmtx'][name] = (widths[name], getattr(g, 'xMin', 0))

    # Kerning and the places of accents
    seen = set()
    def shrink(x):
        if id(x) in seen: return
        seen.add(id(x))
        if isinstance(x, (list, tuple)):
            for y in x: shrink(y)
        elif isinstance(x, otTables.BaseTable):
            if hasattr(x, 'XCoordinate'): x.XCoordinate = round(x.XCoordinate * mean)
            for y in vars(x).values(): shrink(y)
        elif type(x).__name__ == 'ValueRecord':
            for k in ('XAdvance', 'XPlacement'):
                if hasattr(x, k): setattr(x, k, round(getattr(x, k) * mean))
    if 'GPOS' in f:
        f['GPOS'].ensureDecompiled(recurse=True)
        shrink(f['GPOS'].table)
    for t in ('STAT', 'avar', 'HVAR', 'MVAR', 'gvar', 'fvar'):
        if t in f: del f[t]
    f['post'].formatType = 3.0
    f['OS/2'].usWeightClass = weight
    f['OS/2'].usWidthClass = 5  # a family of its own
    f['OS/2'].fsSelection = f['OS/2'].fsSelection & ~0x21 | 0x40
    f['head'].macStyle = 0
    family = 'Tapsim ' + width.capitalize()
    copyright, license, url = (f['name'].getDebugName(k) for k in (0, 13, 14))
    f['name'].names = []
    ps = family.replace(' ', '') + '-' + style
    for k, v in {0: copyright + f'. Modified for tapsim: {width} letters.', 1: f'{family} {style}', 2: 'Regular', 3: ps, 4: f'{family} {style}',
                 5: 'Version 1.000', 6: ps, 13: license, 14: url, 16: family, 17: style}.items():
        if v: f['name'].setName(v, k, 3, 1, 0x409)
    f.save(out)

if __name__ == '__main__':
    source, to = Source(sys.argv[1]), ROOT / 'rendering/fonts'
    for width in STEMS:
        for style in STYLES: make(source, to / f'Tapsim{width.capitalize()}-{style}.ttf', width, style)
