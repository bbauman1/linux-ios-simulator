#!/usr/bin/env python3
# usage: coregraphics-shared.py OUT_DIR. Writes the parts of frameworks/Sources/CoreGraphics that fit Objective-C's Core Graphics too.
import pathlib, re, sys
here = pathlib.Path(__file__).resolve().parent; source = here / '../../frameworks/Sources/CoreGraphics'; out = pathlib.Path(sys.argv[1])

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
own = (here / 'CoreGraphics.swift').read_text() + ''.join(p.read_text() for p in sorted((here / 'CoreGraphics').glob('*.swift')))
def has(line):  # in a header or in our own Swift files
    m = re.match(r'public (func|let|typealias) (\w+)', line)
    return bool(m and (re.search(r'\b(?:func|let|var|typealias) ' + m[2] + r'\b', own) or m[1] == 'typealias' and re.search(r'\b' + m[2] + r'\b', headers)))
more = [l for l in (source / 'More.swift').read_text().split('\n') if not there(l) and not has(l) and ': _CFTyped {' not in l]
(out / 'SharedMore.swift').write_text('\n'.join(more))
names = [l for l in (source / 'Color.swift').read_text().split('\n') if (m := re.search(r'public static let (\w+): CFString', l)) and m[1] not in taken]
(out / 'SharedSpaceNames.swift').write_text('import Foundation\n\nextension CGColorSpace {\n' + '\n'.join(names) + '\n}\n')
