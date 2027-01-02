"""Makes a Swift module of frameworks/ one that Objective-C code can share: the same protocols, classes, numbers and structures for both.

Swift's source stays as it is. For the compiler with Objective-C this writes a changed copy and a C header:
- enums, option sets and plain structures go to the header, and Swift takes them from there
- protocols and classes get the names that Objective-C knows them by, from objc/NAME.names
- what Objective-C can't express (ranges, arrays with gaps, tuples) stays Swift's. A range gets a second method with NSRange.
"""
import re

WORD = r'[A-Za-z_]\w*'
def split(text, seps, keep=False):
    """text cut at seps that are outside of brackets, strings and comments."""
    out, depth, i, start = [], 0, 0, 0
    while i < len(text):
        c = text[i]
        if text.startswith('//', i): i = text.find('\n', i); i = len(text) if i < 0 else i; continue
        if (j := skip(text, i)) > i: i = j; continue
        if c == '"':
            i += 1
            while text[i] != '"':
                if text.startswith('\\(', i):
                    d = 0; i += 1
                    while True:
                        d += (text[i] == '(') - (text[i] == ')'); i += 1
                        if not d: break
                    continue
                i += 2 if text[i] == '\\' else 1
        elif c in '([{': depth += 1
        elif c in ')]}': depth -= 1
        elif c == '<' and seps == ',' and i and text[i - 1].isalnum(): depth += 1
        elif c == '>' and seps == ',' and text[i - 1] != '-': depth -= 1
        elif depth == 0 and c in seps: out.append(text[start:i]); start = i + 1
        i += 1
    return out + [text[start:]]
def skip(text, i):
    """Where a comment, a long string or a regular expression that begins at i ends, or i."""
    for start, end in (('/*', '*/'), ('"""', '"""'), ('#"', '"#'), ('#/', '/#')):
        if text.startswith(start, i): return text.index(end, i + len(start)) + len(end)
    return i
def close(text, i):
    """Where the bracket that opens at i closes."""
    depth = 0
    while True:
        if text.startswith('//', i): i = text.index('\n', i); continue
        if (j := skip(text, i)) > i: i = j; continue
        c = text[i]
        if c == '"':
            i += 1
            while text[i] != '"':
                if text.startswith('\\(', i): i = close(text, i + 1) + 1; continue
                i += 2 if text[i] == '\\' else 1
        elif c in '([{': depth += 1
        elif c in ')]}':
            depth -= 1
            if not depth: return i
        i += 1

class Member:
    """One declaration inside a type."""
    def __init__(s, text):
        s.text = text; t = re.sub(r'^\s*(//[^\n]*\n\s*)*', '', text); s.code = re.sub(r'  //[^\n]*$', '', t.strip()); s.kind = s.name = s.key = None; s.params = []; s.type = ''; s.modifiers = []; s.throws = s.isasync = False
        m = re.match(rf'((?:@{WORD}(?:\([^)]*\))?\s+|/\*.*?\*/\s*)*)((?:(?:public|open|final|class|static|override|required|convenience|internal|private|fileprivate|private\(set\)|internal\(set\)|public internal\(set\)|weak|unowned|lazy|mutating|nonisolated|dynamic|unowned\(unsafe\)|nonisolated\(unsafe\))\s+)*)(func|var|let|init|subscript|case|typealias|enum|struct|class|deinit)\b([?!]?)\s*', t)
        if not m: return
        s.attributes, s.modifiers, s.kind = m[1], m[2].split(), m[3]; rest = t[m.end():]; s.at = len(text) - len(t) + m.start(2)
        if s.kind == 'func' and rest.startswith('<'): s.kind = None; return  # an operator
        if s.kind in ('func', 'init', 'subscript'):
            s.name = s.kind if s.kind != 'func' else re.match(r'[^\s(<]+', rest)[0].strip('`'); i = rest.find('('); s.generic = '<' in rest[:i]; j = close(rest, i)
            for p in split(rest[i + 1:j], ','):
                if not p.strip(): continue
                n, ty = p.split(':', 1); n = n.split(); ty = split(ty, '=')[0].strip(); s.params.append((n[0], n[-1], ty))
            tail = rest[j + 1:]; k = re.match(r'\s*(async\b)?\s*(throws\b)?\s*(->\s*)?', tail); s.isasync, s.throws = bool(k[1]), bool(k[2])
            if k[3]: s.type = until(tail[k.end():])
            s.key = f'{s.name}({"".join(p[0] + ":" for p in s.params)})'
        elif s.kind in ('var', 'let'):
            m = re.match(rf'`?({WORD})`?\s*(,|:|=)?', rest); s.name = s.key = m[1] if m else None; s.several = bool(m and len(split(until(rest), ',')) > 1)
            if m and m[2] == ':': s.type = until(split(rest[m.end():], ',')[0])
            s.settable = s.kind == 'var' and '(set)' not in t[:40] and (not re.search(r'\{', rest) or bool(re.search(r'\bset\b|didSet', rest)))
    @property
    def shown(s): return bool({'public', 'open'} & set(s.modifiers))
def until(t):
    """The type at the start of t."""
    depth = 0
    for i, c in enumerate(t):
        if c in '([<': depth += 1
        elif c in ')]' or c == '>' and t[i - 1] != '-': depth -= 1
        elif depth == 0 and c in '{=;\n': return t[:i].strip()
        if depth < 0: return t[:i].strip()
    return t.strip()
def members(body): return [Member(p) for p in split(body, ';\n') if p.strip()]

class Declaration:
    """One thing at the top of a file, with its text."""
    def __init__(s, text):
        s.text = text; s.kind = s.name = None; s.body = ''
        m = re.search(rf'^((?:@[\w.]+(?:\([^)]*\))?\s+)*)((?:public |open |final |private |fileprivate |internal )*)(enum|struct|protocol|class|extension|func|var|let|typealias|import)\s+`?([\w.]+)`?', text, re.M)
        if not m or text[:m.start()].strip() and not all(l.strip().startswith('//') or not l.strip() for l in text[:m.start()].split('\n')): return
        s.lead, s.attributes, s.modifiers, s.kind, s.name = text[:m.start()], m[1], m[2], m[3], m[4]; s.public = 'public' in m[2] or 'open' in m[2]
        if s.kind in ('enum', 'struct', 'protocol', 'class', 'extension'):
            i = text.index('{', m.end()); j = close(text, i); head = text[m.end():i]; s.head = text[m.start():i]; s.body = text[i + 1:j]; s.where = head.split(' where ')[1] if ' where ' in head else ''
            s.parents = [p.strip() for p in head.split(' where ')[0].lstrip(' :').split(',') if p.strip()]; s.members = members(s.body)
def declarations(text): return [Declaration(p) for p in split(text, '\n') if p.strip()]
def apart(text):
    """Text with a declaration of its own for each property of a class, because only one can have an Objective-C name."""
    for d in declarations(text):
        if d.kind not in ('class', 'extension'): continue
        body = d.text
        for m in d.members:
            if m.kind not in ('var', 'let') or not m.shown: continue
            i = m.text.index(m.code); first = re.match(rf'.*?\b{m.kind}\s+(?=`?{m.name}\b)', m.code, re.S)[0]; parts = [p.strip() for p in split(m.code[len(first):], ',')]
            if '{' in parts[0] or len(parts) < 2 or not all(re.match(rf'`?{WORD}`?\s*([:=]|$)', p) for p in parts): continue
            for k in range(len(parts) - 2, -1, -1):
                if re.fullmatch(rf'`?{WORD}`?', parts[k]): parts[k] += ': ' + until(split(parts[k + 1], ':')[1])
            body = body.replace(m.text, m.text[:i] + '\n  '.join(first + p for p in parts) + m.text[i + len(m.code):], 1)
        text = text.replace(d.text, body, 1)
    return text

NUMBERS = {'Int': 'NSInteger', 'UInt': 'NSUInteger', 'Bool': 'BOOL', 'Float': 'float', 'Double': 'double', 'Int8': 'int8_t', 'UInt8': 'uint8_t', 'Int16': 'int16_t', 'UInt16': 'uint16_t',
           'Int32': 'int32_t', 'UInt32': 'uint32_t', 'Int64': 'int64_t', 'UInt64': 'uint64_t', 'CGFloat': 'CGFloat'}
FIELDS = {'Int': 'NSUInteger', 'UInt': 'unsigned long', 'ObjCBool': 'BOOL', 'SIMD2<Float>': 'simd_float2', 'SIMD4<Float>': 'simd_float4'}  # of structures
VALUES = {'NSRange', 'CGAffineTransform', 'CGImagePropertyOrientation', 'CGVector', 'CGSize', 'CGPoint', 'CGRect', 'TimeInterval', 'CFTimeInterval', 'CFAbsoluteTime', 'Void', 'simd_float2', 'simd_float3', 'simd_float4', 'simd_float3x3', 'simd_float4x4', 'simd_quatf'}
OBJECTS = {'String', 'Data', 'URL', 'Error', 'Any', 'AnyObject', 'NSObject', 'NSNumber', 'NSError', 'Date', 'Bundle', 'NSObjectProtocol', 'DispatchQueue', 'IOSurfaceRef', 'NSZone', 'CGImage', 'CGColorSpace', 'UIView', 'UIImage', 'CALayer', 'RunLoop', 'RunLoop.Mode', 'NSCoder', 'AnyHashable', 'AnyClass', 'CGContext', 'CGColor', 'NSValue', 'CGPath', 'UIColor', 'NSAttributedString', 'NSMutableDictionary', 'NSMutableData', 'UITouch', 'UIEvent', 'Selector', 'ObjCBool', 'Self', 'URLRequest', 'UIBezierPath', 'OperationQueue', 'UIViewController', 'UIWindow', 'UIFont', 'CAAnimation', 'CAMediaTimingFunction',
           'UUID', 'TimeZone', 'Locale', 'Calendar', 'DateComponents', 'DateInterval', 'NSPredicate', 'IndexSet', 'IndexPath', 'InputStream', 'OutputStream', 'Progress', 'NSItemProvider', 'NSUserActivity', 'CLLocation', 'CLRegion', 'CNContact', 'CNContactProperty', 'CNContactStore', 'CNGroup', 'CNContainer', 'UIViewController', 'UIWindow', 'UIColor', 'UIFont', 'UNNotification', 'UNNotificationResponse', 'PKPass', 'CLPlacemark', 'NSAttributedString', 'AVAudioSession', 'URLResponse', 'NSSortDescriptor'}
POINTERS = {'UnsafeRawPointer', 'UnsafeMutableRawPointer', 'OpaquePointer'}

class Shared:
    def __init__(s, files, names, given='', others=(), parts=False):
        """files: {path: text}; names: the lines of objc/NAME.names; given: objc/NAME.h; others: the modules that this one builds on.
        parts: Objective-C also gets protocols that it can express only in part. A class of an app's own can't be one of those."""
        s.names = {}; s.cases = {}; s.seen = {}; s.answers = {}; s.codes = set(); s.left = []; s.roots = []; s.tops = {}; table = None; alone = set(); nested = {}
        for l in names.split('\n'):
            if l.startswith('#') or not l.strip(): continue
            if l.startswith('-'): alone.add(l[1:].strip()); continue   # a protocol that stays Swift's
            if not l.startswith(' '):
                name, _, place = l.partition('='); table = s.names.setdefault(name.strip(), {})
                if place and place.strip() == name.strip() + '.Code': s.codes.add(name.strip())   # Swift's structure for the error has the name of the numbers.
                elif place: nested[place.strip()] = name.strip()
            else: k, v = l.split(); table[k] = v
        for a, n in list(nested.items()): nested |= {n + b[len(a):]: m for b, m in nested.items() if b.startswith(a + '.')}   # a type inside one that gets a name of its own
        s.files = {f: declarations(apart(s.lifted(t, nested))) for f, t in files.items()}; s.all = [d for l in s.files.values() for d in l]
        s.bridged = False   # True if refs.py gives C its functions
        s.aliases = {m[1]: m[2].strip() for d in s.all if d.kind == 'typealias' for m in [re.search(r'typealias (\w+) = (.*)', d.text)] if m and '<' not in m[1]}
        s.aliases |= {m[1]: m[2].strip() for d in s.all if d.kind == 'class' for x in d.members if x.kind == 'typealias' for m in [re.search(r'typealias (\w+) = (.*)', x.code)] if m}
        s.aliases |= nested
        s.classes = {d.name: d for d in s.all if d.kind == 'class'}; s.protocols = {d.name: d for d in s.all if d.kind == 'protocol'}
        for o in others:
            for mine, theirs in ((s.aliases, o.aliases), (s.protocols, o.protocols), (s.classes, o.classes)):
                for k, v in theirs.items(): mine.setdefault(k, v)
        values = {p for d in s.all if d.kind in ('struct', 'enum') for p in d.parents}
        for _ in s.protocols: values |= {q for p in values if p in s.protocols for q in s.protocols[p].parents}
        s.choices = {}
        for d in s.protocols.values():   # One that builds on something of Swift's alone, or that structures have, stays Swift's.
            if d.name in values | alone: d.public = False
            if d.name.startswith('_') and d.name not in s.names or set(d.parents) - set(s.protocols) - {'NSObjectProtocol', 'NSCopying', 'Sendable', 'AnyObject', 'UIScrollViewDelegate', 'UITextViewDelegate'}: d.public = False
            # An app's class doesn't have to have all of it, and defaults that Swift gives can't stand in for what Objective-C asks for.
            if d.name.endswith(('DataSource', 'Delegate', 'Listener', 'Observer', 'ContentExtension', 'WidgetProviding')):
                mine = {m.key: m for m in d.members if m.kind}; defaults = [m for e in s.all if e.kind == 'extension' and e.name == d.name for m in e.members if m.key in mine]
                # All of them are optional for Objective-C. Without one that does nothing, has a fixed answer, passes on to an older form of the same method
                # or refuses, a call gives nil, and the module looks at that. What the others do instead goes to a function of the protocol, `_sim_NAME`.
                if defaults and all('{' in m.code for m in defaults):
                    s.choices[d.name] = {m.key for m in defaults}
                    s.answers[d.name] = {m.key for m in defaults if m.kind != 'func' or not re.search(rf'\{{\s*(false|true|nil|\w+\((\[:\]|false)?\)|{m.name}\([^{{}}]*\)|\w+\.fail\(\))?\s*\}}$', m.code)}
                elif defaults: d.public = False
        for d in s.classes.values():
            if d.name.startswith('_') or all(p.split()[-1] in ('Sendable', 'Hashable', 'Equatable', 'Identifiable') or p in s.protocols for p in d.parents) or any('<' in p for p in d.parents[:1]): d.public = False   # Without NSObject above it, or with a generic class, which Objective-C can't have
        s.plain = {k: v for o in others for k, v in o.plain.items()}; s.header = []; s.numbers(); s.words = {k: k for o in others for k in o.words} | {m: m for m in re.findall(r'typedef NSString \*(\w+) NS_TYPED', given)}; s.constants = []; s.keys = set(); s.typed()
        while True:   # A structure can hold others.
            new = [d for d in s.all if d.kind == 'struct' and d.public and d.name not in s.plain and s.structure(d)]
            if not new: break
        while not parts:
            new = [d for d in s.all if d.kind == 'protocol' and d.public and (any(m.kind and not s.keeps(d.name, m) for m in d.members) or any(p in s.protocols and not s.protocols[p].public for p in d.parents))]
            if not new: break
            for d in new: d.public = False

    def lifted(s, text, nested):
        """text, in which enumerations and classes inside classes stand on their own, as Objective-C has them. nested: {Class.Name: its name there}"""
        before = text
        for d in declarations(text) if nested else ():
            for m in d.members if d.kind in ('class', 'extension', 'struct') else ():
                n = re.search(r'\b(?:enum|class|struct) (\w+)', m.code) if m.kind in ('enum', 'class', 'struct') else None; name = n and nested.get(f'{d.name}.{n[1]}')
                if name and not n[0].startswith('enum'): m.code = re.sub(rf'(?<![.\w]){n[1]}\b(?!:)', name, m.code).replace(n[0][:-len(n[1])] + name, n[0], 1)
                if name: text = text.replace(m.text, f'\n  public typealias {n[1]} = {name}\n', 1) + '\n' + re.sub(rf'\b(enum|class|struct) {n[1]}\b', rf'\1 {name}', m.code.strip() if n[1] != 'Code' else re.sub(r'(?<=: )Code\b', name, m.code.strip()), count=1) + '\n'
        return s.lifted(text, nested) if text != before else text

    # MARK: Numbers and structures, for the header
    def numbers(s):
        for d in s.all:
            for m in d.members if d.name in s.codes and d.kind in ('struct', 'extension') else ():
                if m.kind != 'enum' or not (code := re.search(r'\benum Code: (\w+)', m.code)) or code[1] not in NUMBERS: continue
                n, lines = 0, []
                for c in (c for l in re.findall(r'^\s*case (.*)', m.code[m.code.index('{') + 1:], re.M) for c in split(l.split(';')[0], ',')):
                    c, _, v = c.partition('='); c = c.split('//')[0].strip().strip('`} '); n = int(v.strip(' }'), 0) if v.strip() else n
                    lines.append(f'  {s.named(d.name, c)} = {n},'); n += 1
                s.header.append(f'#ifndef __swift__\ntypedef NS_ENUM({NUMBERS[code[1]]}, {d.name}) {{\n' + '\n'.join(lines) + '\n};\n#endif')
            if d.kind == 'enum' and d.public and d.parents and d.parents[0] in NUMBERS and 'Error' not in d.parents:
                n, lines = 0, []
                for m in d.members:
                    if m.kind != 'case': continue
                    for c in split(m.code[4:], ','):
                        c, _, v = c.partition('='); c = c.strip().strip('`'); n = int(v, 0) if v.strip() else n
                        lines.append(f'  {s.named(d.name, c)} NS_SWIFT_NAME({c}) = {n},'); n += 1
                s.cases[d.name] = [re.match(r'\s*(`?\w+`?)', c)[1] for m in d.members if m.kind == 'case' for c in split(m.code[4:], ',')]; s.plain[d.name] = [m for m in d.members if m.kind != 'case']; s.header.append(f'typedef NS_ENUM({NUMBERS[d.parents[0]]}, {d.name}) {{\n' + '\n'.join(lines) + '\n};')
            elif d.kind == 'struct' and d.public and 'OptionSet' in d.parents:
                lines, rest, raw = [], [], 'UInt'
                for m in d.members:
                    if m.name == 'rawValue': raw = m.type; continue
                    if m.key == 'init(rawValue:)': continue
                    values = [re.fullmatch(rf'\s*`?(\w+)`?(?:: Self)? = (?:\[\]|Self\(\[\]\)|(?:Self|\.init|{d.name})\(rawValue: ([\w <.]+)\)|\[((?:\.\w+(?:, )?)+)\])\s*', v) for v in split(m.code.split(' let ', 1)[1], ',')] if 'static' in m.modifiers and m.kind == 'let' else [None]
                    if all(values): lines += [f'  {s.named(d.name, v[1])} NS_SWIFT_NAME({v[1]}) = {(v[2] or '').replace('.max', 'NSUIntegerMax') or (v[3] and ' | '.join(s.named(d.name, o.strip(' .')) for o in v[3].split(','))) or 0},' for v in values]
                    else: rest.append(m)
                s.plain[d.name] = rest; s.header.append(f'typedef NS_OPTIONS({NUMBERS[s.aliases.get(raw, raw)]}, {d.name}) {{\n' + ('' if lines else f'  _{d.name}None NS_SWIFT_UNAVAILABLE("none has a name") = 0') + '\n'.join(lines) + '\n};')
    def typed(s):
        """Keys and kinds that are texts or numbers of their own type, with a name for each one. s.constants: where they are defined."""
        def read(m, type):
            values = [re.fullmatch(rf'\s*`?(\w+)`?(?:: (?:Self|{type}))? = (?:Self|\.init|{type})\((?:rawValue: )?("[^"\\]*"|-?\d+)\)\s*', v) for v in split(m.code.split(' let ', 1)[1], ',')] if 'static' in m.modifiers and m.kind == 'let' else [None]
            return [(s.named(type, v[1]), v[1], v[2]) for v in values] if all(values) else None
        for d in s.all:
            raw = next((m.type for m in d.members if m.name == 'rawValue'), None) if d.kind == 'struct' and d.public and 'RawRepresentable' in d.parents else None
            if raw not in ('String', 'Int32'): continue
            rest, out = [], []; c = 'NSString *' if raw == 'String' else 'int32_t '
            for m in d.members:
                if m.name == 'rawValue' or m.kind == 'init' and m.key == 'init(rawValue:)': continue
                found = read(m, d.name)
                if found: out += found
                elif m.kind: rest.append(m)
            for e in s.all:
                for m in e.members if e.kind == 'extension' and e.name == d.name else []:
                    found = read(m, d.name)
                    if found: out += found; e.text = e.text.replace(m.text, '', 1)
            s.keys.add(d.name); s.plain[d.name] = rest; s.header += [f'typedef {c}{d.name} NS_TYPED_EXTENSIBLE_ENUM;'] + [f'extern {d.name} {"_Nonnull " if raw == "String" else ""}const {n} NS_SWIFT_NAME({d.name}.{k});' for n, k, _ in out]
            s.constants += [f'{c}const {n} = {"@" if raw == "String" else ""}{v};' for n, _, v in out]
            if raw == 'String': s.words[d.name] = d.name
    def named(s, type, case): return s.names.get(type, {}).get(case) or type + case[0].upper() + case[1:]
    def structure(s, d):
        if set(d.parents) - {'Sendable', 'Hashable', 'Equatable'}: return False
        fields, rest = [], []
        for m in d.members:
            if m.kind in ('var', 'let') and 'static' not in m.modifiers and '{' not in m.code:
                if not m.shown: return False
                parts, kind = split(m.code.split(f' {m.kind} ', 1)[1], ','), None
                for p in reversed(parts):
                    n, _, v = p.partition('='); n, _, t = n.partition(':'); v = v.strip()
                    if t.strip(): kind = t.strip()
                    elif v: kind = 'Int' if re.fullmatch(r'\d+', v) else (re.match(r'(\w+(?:<\w+>)?)[.(]', v) or [0, None])[1]
                    if v and not (v in ('0', '.init()', f'{kind}()', f'{kind}.zero', 'ObjCBool(false)') or f' NS_SWIFT_NAME({v.split(".")[-1]}) = 0,' in '\n'.join(h for h in s.header if h.split('{')[0].endswith(f', {kind}) '))): return False
                    c = s.field(kind, n.strip())
                    if not c: return False
                    fields.insert(len(fields) - (len(parts) - 1 - parts.index(p)) if parts.index(p) < len(parts) - 1 else len(fields), (n.strip(), c))
            else: rest.append(m)
        if not fields or len(fields) != len({f[0] for f in fields}): return False
        keep = []
        for m in rest:
            if m.kind == 'init':
                if not m.params or [p[0] for p in m.params] == [f[0] for f in fields] and not any('=' in x for x in split(m.code[:m.code.index(') {')], '\0')): continue
                if 'self.init' not in m.code: i = m.text.index('{', m.text.index(')')); m.text = m.text[:i + 1] + ' self.init();' + m.text[i + 1:]
            keep.append(m)
        s.plain[d.name] = keep; name = d.name
        s.header.append('typedef struct ' + name + ' { ' + ' '.join(c + ';' for _, c in fields) + ' } ' + name + ';'); return True
    def field(s, kind, name):
        if not kind: return None
        m = re.fullmatch(r'\((.*)\)', kind)
        if m:
            k = [x.strip() for x in m[1].split(',')]; f = s.field(k[0], name)
            return f and len(set(k)) == 1 and f'{f}[{len(k)}]' or None
        seen = kind
        while kind in s.aliases: kind = s.aliases[kind]
        return f'{FIELDS.get(kind) or NUMBERS.get(kind) or kind} {name}' if kind in NUMBERS or kind in FIELDS or kind in s.plain else None

    # MARK: What Objective-C can express
    inside = ''
    def object(s, t):
        if ' & ' in t and (m := re.fullmatch(r'\(?any (.*?)\)?', t.strip())): return all(s.object('any ' + p) for p in m[1].split(' & '))
        t = re.sub(r'^any ', '', t.strip().strip('()') if not t.strip().startswith('(any') else t.strip()[1:-1]); t = s.aliases.get(t, t)
        return t in OBJECTS or t in s.words or f'{s.inside}{t}' in s.words or t in s.protocols and s.protocols[t].public or t in s.classes and s.classes[t].public
    def fits(s, t):
        t = re.sub(r'@(escaping|Sendable|autoclosure)\s+|\binout |\bSwift\.', '', t.strip()).strip(); t = s.aliases.get(f'{s.inside}.{t}') or s.aliases.get(t, t); t = re.sub(r'^@Sendable |\bSwift\.', '', t)
        if t in ('', 'Void', '()') or t in NUMBERS or t in VALUES or t in POINTERS or t in s.plain: return True
        if t[-1] in '?!': i = t[:-1]; return i in s.words or not (i in NUMBERS or i in VALUES or i in s.plain) and s.fits(i)
        if t[0] == '(' and close(t, 0) == len(t) - 1: return len(split(t[1:-1], ',')) == 1 and s.fits(t[1:-1])
        m = re.fullmatch(r'\((.*)\)\s*->\s*(.*)', t, re.S)
        if m: return all(s.fits(re.sub(r'^\s*\w+(\s+\w+)?\s*:', '', p)) for p in split(m[1], ',')) and s.fits(m[2])
        if t.startswith('['): return all(s.object(p) for p in split(t[1:-1], ':'))
        if re.fullmatch(r'SIMD[234]<(Float|Double|Int32|UInt32|Int16|UInt16|Int8|UInt8)>', t): return True
        m = re.fullmatch(r'(?:Unsafe(?:Mutable)?Pointer|Set)<(.*)>', t)
        if m: return s.fits(m[1])
        return s.object(t)
    def selector(s, type, m):
        seen, todo = set(), [type]
        while todo:
            n = todo.pop()
            if n in seen: continue
            seen.add(n)
            for k in [m.key + '#' + p[2].replace('any ', '') for p in m.params] + [m.key]:   # Two methods can differ only in a type.
                if k in s.names.get(n, {}): return s.names[n][k]
            d = s.protocols.get(n) or s.classes.get(n)
            if d: todo += d.parents
    def keeps(s, type, m):
        """Whether Objective-C can call the member as it is."""
        if m.name.startswith('_') or m.key == 'zone' or m.isasync or getattr(m, 'generic', False) or not all(s.fits(p[2]) and '...' not in p[2] for p in m.params) or m.kind != 'init' and not s.fits(m.type): return False
        if m.throws and m.type and not (m.type[-1] == ')' or s.object(m.type)): return False
        n = s.selector(type, m); return not n or m.kind in ('var', 'let', 'subscript') or n.count(':') == len(m.params) + m.throws
    def attribute(s, type, m):
        n = s.selector(type, m); return f'@objc({n})' if n and m.kind != 'subscript' else '@objc'
    def shim(s, type, m, call):
        """A method for Objective-C that stands in for one with ranges or lists: its declaration and its body."""
        n = s.selector(type, m); name = '_objc_' + m.name
        if m.key == 'zone' or m.name.startswith('_'): return None   # NSObject has a method of this name.
        if m.kind in ('var', 'let'):
            if m.type == 'Range<Int>':
                return f'@objc({n or m.name}) var {name}: NSRange', (f'get {{ NSRange({call}) }}' + (f' set {{ {call} = newValue.location..<newValue.location + newValue.length }}' if m.settable else ''), m.settable)
            if not n: n = m.name
            return (f'@objc({n}) var {name}: {m.type}', (f'{"@objc(" + m.name + ") " if n != m.name else ""}get {{ {call} }}', m.name if n != m.name else False)) if s.fits(m.type) else None
        if m.kind != 'func' or m.isasync or m.generic or any(p[2].startswith(('inout', '@autoclosure')) or '...' in p[2] for p in m.params) or not s.fits(m.type): return None
        if m.throws and m.type and not (m.type[-1] == ')' or s.object(m.type)): return None
        lists = [p for p in m.params if p[2].startswith('[')]; spans = [p for p in m.params if p[2] == 'Range<Int>']
        if not n and lists and spans: n = ''.join((m.name if i == 0 else 'withRange' if p in spans else p[0]) + ':' for i, p in enumerate(m.params))
        if not n: return None
        parts = n.split(':')[:-1]; out, args, i = [], [], 0; size = f'{spans[0][1]}.length' if spans else 'count'
        if m.throws: parts = parts[:-1]
        for k, part in enumerate(parts):
            if part.lower().endswith('count') and i and m.params[i - 1][2].startswith('[') and len(parts) > len(m.params): out.append(('count', 'Int')); continue
            if i == len(m.params): return None
            label, inner, t = m.params[i]; i += 1; l = '' if label == '_' else label + ': '
            if t.startswith('[') and (spans or len(parts) > len(m.params)): e = t[1:-1].strip(); out.append((inner, f'UnsafePointer<{e if e[-1] == "?" or not s.object(e) else e + "?" if e[0] == "(" else f"({e})?"}>')); args.append(f'{l}Array(UnsafeBufferPointer(start: {inner}, count: {size}))' + ('' if e[-1] == '?' or not s.object(e) else '.compactMap { $0 }'))
            elif t == 'Range<Int>': out.append((inner, 'NSRange')); args.append(f'{l}{inner}.location..<{inner}.location + {inner}.length')
            elif s.fits(t): out.append((inner, t)); args.append(l + inner)
            else: return None
        if i != len(m.params) or not all(s.fits(t) for _, t in out): return None
        sig = ', '.join(f'_ {a}: {t}' for a, t in out); ret = f' -> {m.type}' if m.type else ''
        return f'@objc({n}) func {name}({sig}){" throws" if m.throws else ""}{ret}', (f'{"try " if m.throws else ""}{call}({", ".join(args)})', None)

    # MARK: Classes that Objective-C code makes subclasses of
    def family(s, roots): return {n for n in s.classes if {n, *s.line(s.classes[n])} & set(roots)}
    def opened(s, files, roots):
        """files, in which the members of these classes and of their children are found by their Objective-C names or can't be overridden. A subclass
        written in Objective-C lacks Swift's table of methods, so a call through it would end anywhere."""
        if not roots: return files
        family = s.family(roots); every = {f: declarations(t) for f, t in files.items()}; own = [d for l in every.values() for d in l if d.kind == 'class' and d.name in family]
        over = {m.key for d in own for m in d.members if m.kind and 'override' in m.modifiers}
        return {f: '\n'.join(s.dynamic(d, over) if d in own else d.text for d in l) + '\n' for f, l in every.items()}
    def dynamic(s, d, over):
        s.inside = d.name; text = d.text
        for m in d.members:
            if m.kind not in ('func', 'var', 'init', 'subscript') or {'static', 'final', 'override'} & set(m.modifiers): continue
            head, rest = m.text[:m.at], m.text[m.at:]; closed = '@nonobjc' in head
            if m.kind == 'init':
                if not m.shown or not all(s.fits(p[2]) for p in m.params): continue
                # One that Objective-C makes with a method of the class gets a name that only Swift uses.
                if closed: head = head.replace('@nonobjc ', f'@objc({s.hidden_init(m)}) ')
                new = head + 'dynamic ' + rest
            elif m.key in over and not m.shown: new = head.replace('@nonobjc ', '') + f'@objc(_sim_{m.name}{":" + "".join(p[0] + ":" for p in m.params[1:]) if m.params else ""}) dynamic ' + rest
            elif 'open' in m.modifiers and not closed and (m.kind == 'var' and not m.type or s.keeps(d.name, m)): new = head + 'dynamic ' + rest
            elif m.kind == 'var' and m.several or 'class' in m.modifiers and not m.shown: new = head + 'final ' + rest
            else: new = head + 'final ' + (re.sub(r'\bopen\b', 'public', rest, count=1) if 'open' in m.modifiers else rest)
            text = text.replace(m.text, new, 1)
        return text + ''.join('\n' + t for (c, _), t in s.tops.items() if c == d.name)
    def hidden_init(s, m): return 'initSim' + ''.join('_' + (p[0] if p[0] != '_' else '') + ':' for p in m.params) + ('_error:' if m.throws else '')
    def outside(s, type, d):
        """A type with what the class has in itself named in full"""
        return re.sub(rf'(?<![\w.]){WORD}', lambda m: f'{d.name}.{m[0]}' if re.search(rf'\b(typealias|struct|enum|class) {m[0]}\b', d.body) else m[0], type)

    # MARK: The changed Swift
    def above(s, name):
        """The protocol and the ones it builds on."""
        out = [name] if name in s.protocols else []
        for p in s.protocols[name].parents if out else []: out += s.above(p)
        return out
    def write(s):
        s.extras, s.hidden, s.more, s.used = {}, {}, {}, {}   # for each protocol: shims, what stays Swift's, and defaults that Objective-C sees too
        for d in s.all:
            if d.kind == 'protocol' and d.public or d.kind == 'extension' and d.name in s.protocols and s.protocols[d.name].public and not d.where:
                for m in d.members:
                    if m.kind not in ('func', 'var') or 'static' in m.modifiers or d.kind == 'extension' and not m.shown: continue
                    if d.kind == 'extension' and any(x.key == m.key and s.keeps(d.name, x) for x in s.protocols[d.name].members if x.kind): continue   # the class gets a copy of it
                    keep = d.kind == 'protocol' and s.keeps(d.name, m)
                    if not keep:
                        if d.kind == 'protocol': s.hidden.setdefault(d.name, []).append(m)
                        elif not s.selector(d.name, m) and (m.kind != 'var' or m.name.startswith('_')): continue
                        x = s.shim(d.name, m, 'self.' + m.name)
                        if x and x[0] not in [y[0] for y in s.extras.get(d.name, [])]: s.extras.setdefault(d.name, []).append(x)
                        elif not x and s.selector(d.name, m): s.left.append(f'{d.name}.{m.key}')
        for p, l in s.hidden.items():   # These have Swift's protocol of their own, with their defaults.
            for c in (s.choices, s.answers): c[p] = c.get(p, set()) - {m.key for m in l}
        keys = {k for p, c in s.choices.items() if s.protocols[p].public for k in c}; calls = {k.split('(')[0] for k in keys}
        ask = re.compile(rf'((?:\b(?:\w*[dD]elegate|listener)\??|\bas\? any \w+\)\?|(?:\$0|\bto)(?=\.\w{{12}}))\.)({"|".join(calls)})(?=\()') if calls else None; s.replaced = {k for p, c in s.answers.items() if s.protocols[p].public for k in c}
        return {f: (s.asked(ask, keys, t) if ask else t) for f, l in s.files.items() for t in ['\n'.join(s.changed(d) for d in l) + '\n']}
    def asked(s, ask, keys, text):
        """text, in which calls of a delegate's optional methods have a question mark."""
        def one(m):
            i = m.end(); args = [re.match(r'\s*(\w+):(?!:)', a) for a in split(text[i + 1:close(text, i)], ',') if a.strip()]
            key = f"{m[2]}({''.join((a[1] if a else '_') + ':' for a in args)})"
            return m[1] + (f'_sim_{m[2]}' if key in s.replaced else m[2] + '?' * (key in keys))
        return ask.sub(one, text)
    def answer(s, d, m):
        """The function or property of a protocol that asks an app's object for an optional one, or does what Swift's default does."""
        i = m.code.index('{', m.code.index(')') if m.kind == 'func' else 0)
        if m.kind == 'func':
            j = close(m.code, m.code.index('(')); i = m.code.index('{', j); t = 'try ' if m.throws else ''; ask = f'{t}self.{m.name}?({", ".join(("" if p[0] == "_" else p[0] + ": ") + p[1] for p in m.params)})'
            first = f'if let it = {ask} {{ return it }}' if m.type else f'if {ask} != nil {{ return }}'
            names = '|'.join({k.split('(')[0] for k in s.answers[d.name] if '(' in k})
            last = m.code[i + 1:].strip().rstrip('}').strip(); lone = m.type and '\n' not in last and '; ' not in last and not last.startswith(('return', 'throw'))
            body = ('return ' if lone else '') + s.asked(re.compile(rf'((?<![\w.]))({names})(?=\()'), set(), m.code[i + 1:])
            return f'\nextension {d.name} {{\n  func _sim_{m.name}{m.code[m.code.index("("):i]}{{ {first}\n    {body}\n}}'
        return f'\nextension {d.name} {{\n  var _sim_{m.name}: {m.type} {{ self.{m.name} ?? {{ {m.code[i + 1:]}() }}\n}}'
    def every(s, name): return f'  public static var allCases: [{name}] {{ [' + ', '.join('.' + c for c in s.cases[name]) + '] }'
    def changed(s, d):
        if d.kind in ('enum', 'struct') and d.name in s.plain:
            conform = [p for p in d.parents[d.kind == 'enum':] if p not in ('Sendable', 'OptionSet') and not (d.name in s.keys and p in ('RawRepresentable', 'Hashable', 'Equatable'))]; rest = s.plain[d.name]; texts = [m.text.strip('\n') for m in rest]
            if d.name in s.keys or 'OptionSet' in d.parents: texts = [re.sub(r'\bself\.rawValue = (\w+)', r'self.init(rawValue: \1)', t) for t in texts]   # The C type's own initializer sets it.
            if 'CaseIterable' in conform and not any(m.name == 'allCases' for m in rest): texts.append(s.every(d.name))
            return d.lead + (f'extension {d.name}{": " + ", ".join(conform) if conform else ""} {{\n' + '\n'.join(texts) + '\n}' if rest or conform else '')
        if d.kind == 'extension' and s.aliases.get(d.name) in s.keys: return re.sub(r'\bself\.rawValue = (\w+)', r'self.init(rawValue: \1)', d.text)
        if d.kind == 'extension' and d.name in s.cases and 'CaseIterable' in d.parents and not any(m.name == 'allCases' for m in d.members): return d.text[:d.text.rindex('}')] + '\n' + s.every(d.name) + '\n}'
        if d.kind == 'protocol' and d.public: return s.protocol(d)
        if d.kind == 'class': return s.kind(d)
        if d.kind == 'extension' and d.name in s.choices and s.protocols[d.name].public:
            text = d.text
            mine = [m for m in d.members if m.key in s.choices[d.name]]
            for m in mine: text = text.replace(m.text, '', 1)
            return text + ''.join(s.answer(d, m) for m in mine if m.key in s.answers[d.name])
        if d.kind == 'extension' and d.name in s.classes and s.classes[d.name].public and not d.where:
            shims = []; text = s.renamed(d, d.text, shims); shims += s.copies(s.classes[d.name], [q for p in d.parents for q in s.above(p)]); return text + (f'\nextension {d.name} {{\n' + '\n'.join(shims) + '\n}' if shims else '')
        if d.kind == 'extension' and d.name in s.hidden:   # What a protocol gives to all, for what stays Swift's
            mine = [m for m in d.members if any(m.key == h.key and [p[2] for p in m.params] == [p[2] for p in h.params] and m.isasync == h.isasync for h in s.hidden[d.name])]
            if mine:
                text = d.text
                for m in mine: text = text.replace(m.text, '', 1)
                return text + f'\nextension _Swift{d.name} {{\n' + '\n'.join('  ' + m.code for m in mine) + '\n}'
        if d.kind == 'func' and d.public and not d.name.startswith('_') and not s.bridged:
            m = Member(d.text)
            if not m.generic and not m.throws and not m.isasync and all(p[0] == '_' and s.fits(p[2]) for p in m.params) and s.fits(m.type): return d.text[:m.at] + f'@_cdecl("{m.name}") ' + d.text[m.at:]
        return d.text
    def protocol(s, d):
        lines = []; n = d.name; hidden = s.hidden.get(n, [])
        for m in d.members:
            if m in hidden or not m.kind: continue
            code, a = m.code, s.attribute(n, m)
            if m.key in s.choices.get(n, ()): code = 'optional ' + code
            if m.kind == 'var' and re.match(r'(is|are)[A-Z]', m.name) and a != f'@objc({m.name})': code = re.sub(r'\{\s*get', f'{{ @objc({m.name}) get', code)
            lines.append(f'  {a} {code}')
        for x, (_, sets) in s.extras.get(n, []):
            lines.append('  ' + x.replace(')', ') optional', 1) + (' { get set }' if sets is True else ' { get }' if sets is False else f' {{ @objc({sets}) get }}' if sets else ''))
        out = f'{d.lead}{d.attributes}@objc({n}) public protocol {n}{": " * bool(d.parents)}{", ".join(d.parents)} {{\n' + '\n'.join(lines) + '\n}'
        if hidden:
            out += f'\npublic protocol _Swift{n}: {n} {{\n' + '\n'.join('  ' + m.code for m in hidden) + f'\n}}\nextension {n} {{\n'
            for m in hidden:
                me = f'(self as! any _Swift{n}).{m.name}'
                if m.kind == 'var': out += f'  public var {m.name}: {m.type} {{ get {{ {me} }}' + (f' set {{ let x = self as! any _Swift{n}; x.{m.name} = newValue }}' if 'set' in m.code.split('{')[1] else '') + ' }\n'
                else: out += f'  {m.attributes}public {m.code[len(m.attributes):]} {{ {"try " if m.throws else ""}{"await " if m.isasync else ""}{me}({", ".join(("" if p[0] == "_" else p[0] + ": ") + p[1] for p in m.params)}) }}\n'
            out += '}'
        return out
    def line(s, d):
        """The names of the classes above this one."""
        p = next((p for p in d.parents if p in s.classes), None); return [p] + s.line(s.classes[p]) if p else []
    def nonobjc(s, text, m): return text.replace(m.text, re.sub(r'@objc(\([^)]*\))? ', '', m.text[:m.at]) + '@nonobjc ' + m.text[m.at:], 1)
    def renamed(s, d, text, shims):
        """text, in which the members of a class or of an extension have their Objective-C names. What those need beside them goes to shims."""
        s.inside = d.name; asked = {m.name for c in s.classes.values() if c.name == d.name for q in c.parents for p in s.above(q) for m in s.protocols[p].members if s.protocols[p].public}   # whose getters have their names from there
        used = s.used.setdefault(d.name, set()); asked_as = {s.selector(d.name, m) for m in d.members if m.kind in ('var', 'let')}; vars = {m.name for m in d.members if m.kind == 'var'}
        for m in d.members:
            n = re.match(r'(\w+)', m.code.split('struct ', 1)[-1]) if m.kind == 'struct' else None
            if n and d.name + n[1] in s.words: text = text.replace(m.text, f'\n  public typealias {n[1]} = {d.name}{n[1]}', 1); continue
            # Setters that only the Objective-C runtime looks for. The properties have them here.
            if m.kind == 'func' and '@objc' in m.attributes and m.name[:3] == 'set' and m.name[3:4].lower() + m.name[4:] in vars | {'paused'}: text = text.replace(m.text, '', 1); continue
            # The property's own setter does the same. What only the module sees can have a name like another method's.
            if m.kind == 'func' and '@objc' not in m.text and 'override' not in m.modifiers and (m.shown and m.name[:3] == 'set' and m.name[3:4].lower() + m.name[4:] in vars and [p[0] for p in m.params] == ['_'] or not m.shown and 'private' not in m.modifiers):
                text = s.nonobjc(text, m); continue
            if m.kind == 'init' and not m.shown and not {'override', 'required'} & set(m.modifiers): text = s.nonobjc(text, m)
            if not m.shown or m.kind not in ('func', 'var', 'let', 'init') or 'override' in m.modifiers or '@_implements' in m.text: continue
            if m.kind == 'func' and not m.params and m.name in asked_as - {None} | {'version'}: text = s.nonobjc(text, m); continue   # A property or NSObject has this name there.
            # Methods that only a type tells apart, or that a class above has with other types or as a property, stay Swift's.
            if m.kind == 'func':
                mine = (bool({'class', 'static'} & set(m.modifiers)), m.isasync, m.key); said = re.search(r'@objc\(([^)]+)\)', m.attributes); again = mine in s.seen.setdefault(d.name, set()) and not any(m.key + '#' + p[2].replace('any ', '') in s.names.get(d.name, {}) for p in m.params); s.seen[d.name].add(mine)
                if again or any(x.kind and x.shown and (x.key == m.key and x.isasync == m.isasync and bool({'class', 'static'} & set(x.modifiers)) == mine[0] and x.kind == 'func' or x.kind == 'var' and (not m.params and x.name == m.name or len(m.params) == 1 and (said and said[1] or s.selector(d.name, m) or m.name + ':').lower() == 'set' + x.name.lower() + ':')) for c in s.line(d) for e in s.all if e.kind in ('class', 'extension') and e.name == c for x in e.members):
                    text = s.nonobjc(text, m); continue
            n = s.selector(d.name, m)
            if m.kind == 'init' and n and not n.startswith('init'):   # Objective-C makes it with a method of the class.
                if n not in used and all(s.fits(p[2]) and '...' not in p[2] for p in m.params) and not m.generic and not m.isasync:
                    f = '?' if re.search(r'\binit[?!]', m.code) and not m.throws else ''
                    if d.name in s.family(s.roots) and not m.throws:   # A child of the class gets one of its own kind.
                        p = f'_Make{d.name}{len(s.tops)}'; s.tops.setdefault((d.name, n), f'@objc private protocol {p} {{ @objc({s.hidden_init(m)}) init{f}(' + ', '.join(f'{q[0] + " " if q[0] != q[1] else ""}{q[1]}: {s.outside(q[2], d)}' for q in m.params) + ') }')
                        shims.append(f'  @objc({n}) public class func _objc_{n.replace(":", "_")}(' + ', '.join(f'_ {q[1]}: {q[2]}' for q in m.params) + f') -> Self{f} {{ {"" if f else "unsafeBitCast("}unsafeBitCast(self as AnyClass, to: (any {p}.Type).self).init('
                                     + ', '.join(('' if q[0] == '_' else q[0] + ': ') + q[1] for q in m.params) + f'){".map { unsafeBitCast($0, to: Self.self) }" if f else ", to: Self.self)"} }}'); used.add(n)
                        if 'required' not in m.modifiers: text = s.nonobjc(text, m)
                        continue
                    over = 'override ' if any(n in s.names.get(c, {}).values() for c in s.line(d)) else ''
                    shims.append(f'  @objc({n}) public {over}class func _objc_{n.replace(":", "_")}(' + ', '.join(f'_ {p[1]}: {p[2]}' for p in m.params) + f'){" throws" if m.throws else ""} -> {d.name}{f} {{ {"try " if m.throws else ""}{d.name}('
                                 + ', '.join(('' if p[0] == '_' else p[0] + ': ') + p[1] for p in m.params) + ') }'); used.add(n)
                    if 'required' not in m.modifiers: text = s.nonobjc(text, m)
                else: s.left.append(f'{d.name}.{m.key}')
                continue
            if m.kind == 'init' and [p[0] for p in m.params] == ['_'] and not n and 'required' not in m.modifiers: text = s.nonobjc(text, m); continue   # Apple has those for Swift alone.
            if m.kind == 'init' and m.params and not n: n = 'initWith' + ':'.join([m.params[0][0]] + [p[0] for p in m.params[1:]]) + ':'
            if n and m.kind in ('func', 'init') and s.keeps(d.name, m):
                if n.lower() in used: text = s.nonobjc(text, m); continue
                used.add(n.lower())
            n = s.selector(d.name, m)
            if s.keeps(d.name, m) or m.kind in ('var', 'let') and not m.type:
                if n and n != m.name and not (m.kind in ('var', 'let') and m.several):
                    text = text.replace(m.text, m.text[:m.at].replace('@objc ', '') + f'@objc({n}) ' + m.text[m.at:], 1)
                    if m.kind in ('var', 'let') and re.match(r'(is|are)[A-Z]', m.name) and m.name not in asked: shims.append(f'  @objc({m.name}) public {"class " if {"class", "static"} & set(m.modifiers) else ""}var _objc_{m.name}: Bool {{ {m.name} }}')
                elif n and n != m.name: s.left.append(f'{d.name}.{m.key}')
            else:
                x = s.shim(d.name, m, ('Self.' if {'class', 'static'} & set(m.modifiers) else 'self.') + m.name)
                if x and not {'class', 'static'} & set(m.modifiers): shims.append('  ' + x[0].replace(') ', ') public ', 1) + f' {{ {x[1][0]} }}')
                else: s.left.append(f'{d.name}.{m.key}')
                if m.kind != 'init' and (n or m.isasync or m.key == 'zone' or m.name.startswith('_')): text = s.nonobjc(text, m)
        return text
    def copies(s, d, mine):
        """A method that a protocol gives to all doesn't count for Objective-C, so the class gets its own copy."""
        have = {m.key for c in [d] + [s.classes[c] for c in s.line(d)] for m in c.members} | {m.key for x in s.all if x.kind == 'extension' and x.name in [d.name] + s.line(d) for m in x.members}
        out = []
        for p in mine:
            for m in s.protocols[p].members if s.protocols[p].public else []:
                if not m.key or m.key in have or m in s.hidden.get(p, []) or m.key in s.choices.get(p, ()): continue
                x = next((y for e in s.all if e.kind == 'extension' and (e.name in mine or any(f'Self: {q}' == e.where.strip() for q in mine)) for y in e.members if y.key == m.key), None)
                if x: have.add(m.key); out.append(f'  {s.attribute(p, m)} {x.code}')
        return out
    def kind(s, d):
        mine = [p for q in d.parents for p in s.above(q)]; parent = next((p for p in d.parents if p in s.classes), None); before = set(); text = d.text
        while parent: before |= {p for q in s.classes[parent].parents for p in s.above(q)}; parent = next((p for p in s.classes[parent].parents if p in s.classes), None)
        mine = [p for p in dict.fromkeys(mine) if p not in before]; shims = []; done = set()
        own = {n for c in [d] + [x for x in s.all if x.kind == 'extension' and x.name == d.name] for m in c.members if m.shown and m.kind in ('var', 'let') for n in (s.selector(d.name, m), m.name)} if d.public else set()
        for p in mine:
            for x, (body, sets) in s.extras.get(p, []):
                if x in done or x[x.index('(') + 1:x.index(')')] in own: continue
                done.add(x); shims.append('  ' + (x.replace(') ', ') public ', 1) if d.public else x) + f' {{ {body} }}')
        shims += s.copies(d, mine)
        add = [f'_Swift{p}' for p in mine if p in s.hidden]
        if add: i = d.head.index(':') + 1; first = d.head[i:].split(',')[0]; text = text.replace(d.head, d.head[:i] + first.rstrip() + ', ' + ', '.join(add) + d.head[i + len(first):].rstrip() + (' ' if d.head[i + len(first):].strip() or True else ''), 1)
        below = [p for c in s.classes.values() if d.name in s.line(c) for q in c.parents for p in s.above(q)]   # A parent's methods answer for the protocols of its children.
        for m in d.members if below and not d.public else []:
            p = next((p for p in dict.fromkeys(below) if any(m.key == x.key and x not in s.hidden.get(p, []) for x in s.protocols[p].members if x.kind)), None) if m.kind in ('func', 'var', 'let') and '@objc' not in m.text else None
            if p: text = text.replace(m.text, m.text[:m.at] + s.attribute(p, m) + ' ' + m.text[m.at:], 1)
        if d.public:
            text = s.renamed(d, text, shims)
            text = text.replace(d.head.strip()[:20], f'@objc({d.name}) @objcMembers ' + d.head.strip()[:20], 1)
        return text + (f'\nextension {d.name} {{\n' + '\n'.join(shims) + '\n}' if shims else '')
