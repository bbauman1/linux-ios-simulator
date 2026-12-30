#!/usr/bin/env python3
# usage: coregraphics-shared.py OUT_DIR. Writes the parts of frameworks/Sources/CoreGraphics that fit Objective-C's Core Graphics too.
import pathlib, re, sys
here = pathlib.Path(__file__).resolve().parent; source = here / '../../frameworks/Sources/CoreGraphics'; out = pathlib.Path(sys.argv[1])
def cut(text, start, end=None):
    a = text.index(start); return text[:a] + (text[text.index(end, a):] if end else '')

# Its writer needs the insides of the other route's CGContext.
(out / 'DataConsumer.swift').write_text(cut((source / 'PDFWriting.swift').read_text(), '/// A PDF that a context writes.').replace('@_implementationOnly import CPDF\n@_implementationOnly import SimRender\n', ''))

# Only an extension of a protocol can add an initializer to one of Core Graphics' types, and it can't hold constants.
s = (source / 'Spaces.swift').read_text(); a = s.index('extension CGColorSpace {\n  var definition'); b = s.index('/// Colors of one space in another')
own = s[a:b]; lines = own.split('\n'); constants = [l for l in lines if 'public static let' in l]
own = '\n'.join(l for l in lines if 'public static let' not in l and '  var definition:' not in l).replace('extension CGColorSpace {', 'extension _CGColorSpaceMaking where Self: CGColorSpace {', 1).replace('convenience ', '')
own = own.replace('(iccData as? CGDataProvider)?.data', '(NSStringFromClass(type(of: iccData)) == "SIMCGDataProvider" ? (iccData as! CGDataProvider).data : nil)')
taken = set(re.findall(r'public static var (\w+)', (here / 'CoreGraphics.swift').read_text()))
assert not [n for n in re.findall(r'(\w+): CFString =', '\n'.join(constants)) if n in taken]
(out / 'SharedSpaces.swift').write_text(s[:a] + own + 'extension CGColorSpace {\n' + '\n'.join(constants) + '\n}\n' + s[b:])

# Without what the headers of uikit/ or CoreGraphics.swift have
headers = ''.join(p.read_text() for p in sorted((here / '../../uikit/include').rglob('*.h')))
def there(line):
    m = re.match(r'(?:nonisolated\(unsafe\) )?public (?:let|func) (\w+)', line)
    return bool(m and re.search(r'\b' + m[1] + r'\b', headers)) or 'func resetClip()' in line
for file, name in [('Rest', 'SharedNames'), ('HighRange', 'SharedHighRange')]:
    (out / (name + '.swift')).write_text('\n'.join(l for l in (source / (file + '.swift')).read_text().split('\n') if not there(l)))
more = (source / 'More.swift').read_text(); a = more.index('public final class CGColorConversionInfo')
(out / 'SharedConversion.swift').write_text('import Foundation\n\n' + more[a:])
