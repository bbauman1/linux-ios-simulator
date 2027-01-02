"""The C side of a framework whose objects are classes in Swift: Core Video and IOSurface.

Swift's classes become ones that Objective-C knows too, and NAMERef is a pointer to such an object. Each public function gets a second one with C's types,
which hands over objects by Core Foundation's rules: Create and Copy give the caller one to release, and so does a place for a result.
"""
import re
import share

# Each module's classes, and the first name of each where it has several
CLASSES = {
    'IOSurface': {'IOSurface': 'IOSurfaceRef'},
    'CoreMedia': {c: c + 'Ref' for c in ('CMBlockBuffer', 'CMSampleBuffer', 'CMFormatDescription', 'CMClock', 'CMTimebase', 'CMBufferQueue', 'CMSimpleQueue', 'CMMemoryPool', 'MTAudioProcessingTap')},
    'CoreVideo': {**{c: c + 'Ref' for c in ('CVBuffer', 'CVImageBuffer', 'CVPixelBuffer', 'CVMetalTexture', 'CVMetalBuffer', 'CVPixelBufferPool', 'CVMetalTextureCache', 'CVMetalBufferCache', 'CVOpenGLBufferPool')}},
}
SAME = {'IOSurfaceRef': 'IOSurface', **dict.fromkeys(('CVImageBuffer', 'CVPixelBuffer', 'CVMetalTexture', 'CVMetalBuffer'), 'CVBuffer')}
REFS = {**{c: c + 'Ref' for c in ('CFString', 'CFDictionary', 'CFArray', 'CFAllocator', 'CGColorSpace')}, 'CFTypeRef': 'CFTypeRef', 'IOSurfaceRef': 'IOSurfaceRef', **{k: v for c in CLASSES.values() for k, v in c.items()}}
PLAIN = {'Int': 'size_t', 'UInt': 'size_t', 'Int32': 'int32_t', 'UInt32': 'uint32_t', 'UInt16': 'uint16_t', 'DarwinBoolean': 'Boolean', 'UInt8': 'uint8_t', 'CChar': 'char', 'CGFloat': 'CGFloat', 'CFIndex': 'CFIndex', 'CFRange': 'CFRange', 'CFComparisonResult': 'CFComparisonResult', 'CMBufferQueueTriggerCondition': 'CMBufferQueueTriggerCondition', 'UInt64': 'uint64_t', 'Int64': 'int64_t', 'Double': 'double', 'Float': 'float', 'Bool': 'BOOL', 'CGSize': 'CGSize', 'CGRect': 'CGRect',
         'CFTypeID': 'CFTypeID', 'OSType': 'OSType', 'OSStatus': 'OSStatus', 'Float64': 'double', 'FourCharCode': 'FourCharCode', **{k: k for k in ('CMItemCount', 'CMItemIndex', 'CMBlockBufferFlags', 'CMAttachmentMode', 'CMMediaType', 'CMVideoCodecType', 'MTAudioProcessingTapFlags', 'MTAudioProcessingTapCreationFlags', 'CMBufferQueueTriggerToken', 'CMPixelFormatType', 'CMTimeValue', 'CMTimeScale', 'CMTimeEpoch', 'CMPersistentTrackID')},
         'CVReturn': 'CVReturn', 'CVOptionFlags': 'CVOptionFlags', 'IOSurfaceID': 'IOSurfaceID', 'MTLPixelFormat': 'MTLPixelFormat'}
CALLBACKS = {'CVPixelBufferReleaseBytesCallback': '(UnsafeMutableRawPointer?, UnsafeRawPointer?)',
             'CVPixelBufferReleasePlanarBytesCallback': '(UnsafeMutableRawPointer?, UnsafeRawPointer?, Int, Int, UnsafeMutablePointer<UnsafeRawPointer?>?)'}

# Other names of these: one class under several names, and any object
REFS.update({f'CM{k}FormatDescription': f'CM{k}FormatDescriptionRef' for k in ('Video', 'Audio', 'Text', 'Metadata')})
ANY = {'CFTypeRef': 'CFTypeRef', 'CMBuffer': 'CMBufferRef', 'CMAttachmentBearer': 'CMAttachmentBearerRef', 'CMClockOrTimebase': 'CMClockOrTimebaseRef', 'CFRunLoopTimer': 'CFRunLoopTimerRef', 'CFData': 'CFDataRef', 'CFRunLoop': 'CFRunLoopRef'}
REFS.update(ANY)
# Structures that both languages take from C headers
STRUCTS = {'AudioStreamBasicDescription', 'AudioStreamPacketDescription', 'AudioBufferList', 'AudioChannelLayout', 'AudioFormatListItem', 'CFRange', 'CGPoint'}
def pointer(t, number):
    """C's word for a pointer to numbers, structures or other pointers, or None."""
    maybe = t.endswith('?'); b = t[:-1] if maybe else t; u = re.fullmatch(r'Unsafe(Mutable)?Pointer<(.*)>', b); null = '_Nullable' if maybe else '_Nonnull'
    if b in ('UnsafeMutableRawPointer', 'UnsafeRawPointer'): return ('const ' if b == 'UnsafeRawPointer' else '') + f'void *{null}'
    if not u: return None
    if u[2] == 'CMBufferQueueTriggerToken?': return f'CMBufferQueueTriggerToken _Nullable *{null}'
    inner = pointer(u[2], number) if 'Pointer' in u[2] else number(u[2]) or (u[2] if u[2] in STRUCTS else None)
    return inner and (f'{inner}{"" if u[1] else " const"} *{null}' if 'Pointer' in u[2] else f'{"" if u[1] else "const "}{inner} *{null}')
def callback(t, aliases, number):
    """A function or block that C code hands over: its type for Swift, a closure that calls it with Swift's objects, and its words in C."""
    m = re.fullmatch(r'(?:@\w+ )*\((.*)\) -> (.+)', re.sub(r'^@Sendable ', '', aliases.get(t, t)))
    if not m: return None
    takes, gives, c = [], [], []
    for i, a in enumerate(share.split(m[1], ',')):
        a = a.strip(); maybe = a.endswith('?'); b = a[:-1] if maybe else a
        if b in REFS: takes.append('UnsafeMutableRawPointer' + '?' * maybe); o = 'Unmanaged.passUnretained({} as AnyObject).toOpaque()'; gives.append(f'${i}.map {{ {o.format("$0")} }}' if maybe else o.format(f'${i}')); c.append(f'{REFS[b]} {"_Nullable" if maybe else "_Nonnull"}')
        elif number(b) or pointer(a, number): takes.append(a); gives.append(f'${i}'); c.append(number(b) or pointer(a, number))
        else: return None
    r = m[2].strip(); back = 'void' if r == 'Void' else number(r)
    return back and (f'({", ".join(takes)}) -> {r}', ', '.join(gives), back, ', '.join(c) or 'void')

# Kinds that Swift has inside of a class and C doesn't
NESTED = {'SceneKit': {'SCNGeometrySource.Semantic': 'SCNGeometrySourceSemantic', 'SCNMaterial.LightingModel': 'SCNLightingModel', 'SCNLight.LightType': 'SCNLightType', 'SCNParticleSystem.ParticleProperty': 'SCNParticleProperty',
                       'SCNPhysicsShape.Option': 'SCNPhysicsShapeOption', 'SCNPhysicsShape.ShapeType': 'SCNPhysicsShapeType', 'SCNPhysicsWorld.TestOption': 'SCNPhysicsTestOption', 'SCNPhysicsWorld.TestSearchMode': 'SCNPhysicsTestSearchMode',
                       'SCNScene.LoadingOption': 'SCNSceneSourceLoadingOption', 'SCNSceneSource.LoadingOption': 'SCNSceneSourceLoadingOption', 'SCNSceneSource.AnimationImportPolicy': 'SCNSceneSourceAnimationImportPolicy', 'SCNScene.Attribute': 'SCNSceneAttribute', 'SCNView.Option': 'SCNViewOption'}}
def outside(n, text):
    """Puts them next to the class, which keeps its own name for each."""
    for full, c in NESTED.get(n, {}).items():
        name = full.split('.')[1]; m = re.search(rf'^  public struct {name}: RawRepresentable.*?^  \}}\n', text, re.M | re.S)
        if m:
            owner = re.findall(r'^(?:public|open)? ?(?:final )?(?:class|extension) (\w+)', text[:m.start()], re.M)[-1]
            if owner == full.split('.')[0]:
                mine = re.sub('^  ', '', m[0], flags=re.M).replace(f'struct {name}:', f'struct {c}:').replace(f' {name}(rawValue', ' Self(rawValue')
                rest = re.sub(rf'(?<![\w.]){name}\b(?!:)', c, text[:m.start()] + '\0' + text[m.end():])
                text = rest.replace('\0', f'  public typealias {name} = {c}\n') + '\n' + mine
        text = re.sub(rf'\b{re.escape(full)}\b', c, text)
    return text
def prepare(n, text):
    """Classes that are Swift's alone get NSObject above them, which compares and hashes by itself."""
    for c in CLASSES.get(n, {}):
        text = re.sub(rf'^(public (?:final )?class {c}: )(?!NSObject)(?:Hashable, )?', r'\1NSObject, ', text, flags=re.M)
    if n == 'CoreMedia':
        text = re.sub(r'^  public static func == \(a: CM(?:\w*Buffer|Clock|Timebase), .*\n  public func hash\(into.*\n', '', text, flags=re.M)
        text = text.replace('  public static func == (a: CMFormatDescription, b: CMFormatDescription) -> Bool {', '  override public func isEqual(_ o: Any?) -> Bool { (o as? CMFormatDescription).map { Self.same(self, $0) } ?? false }\n  override public var hash: Int { Int(truncatingIfNeeded: mediaSubType.rawValue) }\n  private static func same(_ a: CMFormatDescription, _ b: CMFormatDescription) -> Bool {')
        text = re.sub(r'^  public func hash\(into h: inout Hasher\) \{ h.combine\(mediaType\).*\n', '', text, flags=re.M)
    if n == 'CoreVideo':
        text = re.sub(r'^  public static func == \(a: CVBuffer.*\n  public func hash\(into.*\n', '', text, flags=re.M)
    if n == 'AVFoundation': text = re.sub(r'(?!@objc (?:private )?func tick\()(?:/\*)?@(?:non)?objc\w*(?:\([\w:]*\))?(?:\*/)? ?', '', text)   # Marks from when Objective-C had classes of its own
    if n == 'AVFoundation':   # Objective-C leaves methods out instead of inheriting them, so the older one is asked where the photo is handed over.
        old = 'photoOutput(output, didFinishProcessingPhoto: error == nil ? photo.sample : nil, previewPhoto: nil, resolvedSettings: photo.resolvedSettings, bracketSettings: nil, error: error)'
        text = text.replace(' {\n    ' + old + '\n  }', ' {}')
        text = text.replace('    delegate.photoOutput(self, didFinishProcessingPhoto: photo, error: error)', '    if delegate.photoOutput?(self, didFinishProcessingPhoto: photo, error: error) == nil { delegate.' + old.replace('photoOutput(output', 'photoOutput?(self') + ' }')
    text = outside(n, text)
    if n == 'CoreImage':   # An app's own filter keeps its inputs in properties.
        own = 'recipe == nil && key.first.map { responds(to: Selector(%s)) } == true'
        text = text.replace('forKey key: String) { values[key] = value }', 'forKey key: String) { if ' + own % '"set" + $0.uppercased() + key.dropFirst() + ":"' + ' { super.setValue(value, forKey: key) } else { values[key] = value } }')
        text = text.replace('key == kCIOutputImageKey ? outputImage : values[key] }', 'key == kCIOutputImageKey ? outputImage : ' + own % '"\\($0)" + key.dropFirst()' + ' ? super.value(forKey: key) : values[key] }')
    return text

def functions(n, files, plain, aliases={}):
    """Swift's file with the second functions, and their declarations for C. plain: names of numbers and structures in the module's header."""
    swift, c, left, made_before = [], [], [], set(); wrong = {'CoreMedia': '-12731'}.get(n, '-6661')
    def number(t): return PLAIN.get(t) or (t if t in plain else None)
    for d in [d for text in files for d in share.declarations(text) if d.kind == 'func' and d.public and not d.name.startswith('_')]:
        m = share.Member(d.text[len(d.lead):]); mine, theirs, before, call, after = [], [], [], [], []; r = m.type or 'Void'; fail = None
        made = bool(re.search('Create|Copy', m.name)); own = lambda e: f'UnsafeMutableRawPointer(Unmanaged.passRetained({e}){"" if made else ".autorelease()"}.toOpaque())'
        if r == 'Void': back, body = 'void', '{}'; fail = ''
        elif number(r): back, body = number(r), 'return {}'; fail = wrong if r in ('CVReturn', 'OSStatus') else '.zero' if r[:2] == 'CG' else '.invalid' if r in ('CMTime', 'CMTimeRange') else 'CMVideoDimensions()' if r == 'CMVideoDimensions' else 'false' if r == 'Bool' else '0'; out = r
        elif r in REFS: back, body, out, fail = REFS[r], f'return {own("{}" + (" as AnyObject" if r == "CFTypeRef" else ""))}', 'UnsafeMutableRawPointer?', 'nil'
        elif r[:-1] in REFS and r[-1] == '?': back, body, out, fail = REFS[r[:-1]] + ' _Nullable', f'return {{}}.map {{{{ {own("$0")} }}}}', 'UnsafeMutableRawPointer?', 'nil'
        elif (u := re.fullmatch(r'Unmanaged<(\w+)>\?', r)) and u[1] in REFS: back, body, out, fail = REFS[u[1]] + ' _Nullable', 'return {}?.toOpaque()', 'UnsafeMutableRawPointer?', 'nil'
        elif r in ('UnsafeMutableRawPointer?', 'UnsafeMutableRawPointer'): back, body, out, fail = 'void *_Nullable', 'return {}', 'UnsafeMutableRawPointer?', 'nil'
        elif u := re.fullmatch(r'\(any (\w+)\)\?', r): back, body, out, fail = f'id<{u[1]}> _Nullable', 'return {}', r, 'nil'
        elif q := pointer(r, number): back, body, out, fail = q.rsplit(' ', 1)[0] + ' ' + q.rsplit(' ', 1)[1], 'return {}', r if r[-1] == '?' else r + '?', 'nil'
        for i, (label, name, t) in enumerate(m.params):
            a = f'a{i}'; maybe = t.endswith('?'); b = t[:-1] if maybe else t.removeprefix('@escaping '); null = '_Nullable' if maybe else '_Nonnull'; l = '' if label == '_' else label + ': '; u = re.fullmatch(r'UnsafeMutablePointer<(.*?)(\?)?>', b)
            if b in REFS:
                k = 'AnyObject' if b in ANY and b[:2] == 'CM' or b == 'CFTypeRef' else b; get = f'Unmanaged<{k}>.fromOpaque({a if not maybe else "$0"}).takeUnretainedValue()'
                mine.append(f'_ {a}: UnsafeRawPointer?'); theirs.append(f'{REFS[b]} {null} {name}'); call.append(l + (f'{a}.map {{ {get} }}' if maybe else get))
                if not maybe: before.append(f'guard let {a} else {{ return {fail} }}')
            elif b == 'CFRange':   # Swift's own structure. Two numbers in a row arrive in the same places, and a count before them leaves room.
                assert i < 5; mine.append(f'_ {a}: Int, _ {a}n: Int'); theirs.append(f'CFRange {name}'); call.append(f'{l}CFRange(location: {a}, length: {a}n)')
            elif u and u[1] == 'DarwinBoolean':
                mine.append(f'_ {a}: UnsafeMutablePointer<UInt8>?'); theirs.append(f'Boolean *{null} {name}'); get = f'{a}.map {{ UnsafeMutableRawPointer($0).assumingMemoryBound(to: DarwinBoolean.self) }}'; call.append(l + (get if maybe else f'({get})!'))
            elif number(b): mine.append(f'_ {a}: {b}'); theirs.append(f'{number(b)} {name}'); call.append(l + a)
            elif b in ('UnsafeMutableRawPointer', 'UnsafeRawPointer'): mine.append(f'_ {a}: {t}'); theirs.append(f'{"const " if b == "UnsafeRawPointer" else ""}void *{null} {name}'); call.append(l + a)
            elif b in CALLBACKS: n_ = CALLBACKS[b].count(',') + 1; mine.append(f'_ {a}: (@convention(c) {CALLBACKS[b]} -> Void)?'); theirs.append(f'{b} {null} {name}'); call.append(f'{l}{a}.map {{ f in {{ f({", ".join(f"${k}" for k in range(n_))}) }} }}')
            elif b.startswith('any '): mine.append(f'_ {a}: {b}'); theirs.append(f'id<{b[4:]}> {name}'); call.append(l + a)
            elif u and u[2] and u[1] in REFS:   # A result. What was in that place before means nothing.
                mine.append(f'_ {a}: UnsafeMutableRawPointer?'); theirs.append(f'CF_RETURNS_RETAINED {REFS[u[1]]} _Nullable *{null} {name}'); before.append(f'var b{i}: {u[1]}?'); call.append(f'{l}&b{i}')
                after.append(f'{a}?.storeBytes(of: b{i}.map {{ UnsafeMutableRawPointer(Unmanaged.passRetained($0).toOpaque()) }}, as: UnsafeMutableRawPointer?.self)')
            elif u and (v := re.fullmatch(r'Unmanaged<(\w+)>', u[1])) and v[1] in REFS: mine.append(f'_ {a}: UnsafeMutableRawPointer'); theirs.append(f'CF_RETURNS_RETAINED {REFS[v[1]]} _Nullable *{null} {name}'); call.append(f'{l}{a}.assumingMemoryBound(to: {u[1]}?.self)')
            elif u and not u[2] and number(u[1]): mine.append(f'_ {a}: {t}'); theirs.append(f'{number(u[1])} *{null} {name}'); call.append(l + a)
            elif u and u[1] == 'UnsafeMutableRawPointer' and u[2]: mine.append(f'_ {a}: {t}'); theirs.append(f'void *_Nullable *{null} {name}'); call.append(l + a)
            elif q := pointer(t, number): mine.append(f'_ {a}: {t}'); theirs.append(f'{q} {name}'); call.append(l + a)
            elif u and u[2] and maybe and u[1] in REFS:
                mine.append(f'_ {a}: UnsafeMutableRawPointer?'); theirs.append(f'CF_RETURNS_RETAINED {REFS[u[1]]} _Nullable *_Nullable {name}'); before.append(f'var b{i}: {u[1]}?'); call.append(f'{l}&b{i}')
                after.append(f'{a}?.storeBytes(of: b{i}.map {{ UnsafeMutableRawPointer(Unmanaged.passRetained($0).toOpaque()) }}, as: UnsafeMutableRawPointer?.self)')
            elif k := callback(b, aliases, number):
                block = b not in aliases or b.endswith('Handler'); kind = 'block' if block else 'c'
                mine.append(f'_ {a}: {"" if maybe else "@escaping "}{"(" if maybe else ""}@convention({kind}) {k[0]}{")?" if maybe else ""}'); theirs.append(f'{b} {null} {name}' if b in aliases else f'{k[2]} (^{null} {name})({k[3]})')
                call.append(f'{l}{a}.map {{ f in {{ f({k[1]}) }} }}' if maybe else f'{l}{{ {a}({k[1]}) }}')
            else: fail = None; d.why = t; break
        if fail is None: left.append(f'{d.name}[{getattr(d, "why", r)}]'); continue
        if m.name in made_before: continue   # the same function with other labels
        made_before.add(m.name); e = f'{m.name}({", ".join(call)})'
        if after: run = [f'let r = {e}', *after, 'return r'] if r != 'Void' else [e, *after]
        else: run = [body.format(e)]
        swift.append(f'@_cdecl("{m.name}") public func _c_{m.name}({", ".join(mine)}){"" if r == "Void" else f" -> {out}"} {{\n  ' + '\n  '.join(before + run) + '\n}')
        c.append(f'CF_EXPORT {back} {m.name}({", ".join(theirs) or "void"}){" CF_RETURNS_RETAINED" if made and "Ref" in back else ""};')
    return swift, c, left

def typedefs(aliases, plain):
    """The names of callbacks and handlers, for C."""
    number = lambda t: PLAIN.get(t) or (t if t in plain else None); out = []
    for name in aliases:
        if k := callback(name, aliases, number): out.append(f'typedef {k[2]} ({"^" if name.endswith("Handler") else "*"}{name})({k[3]});')
    return out

def constants(files, known='', every=False):
    """every: numbers of any kind, not only codes. known: the header, whose names come first."""
    head, body, numbers = [], [], {}
    for text in files:
        for line in re.findall(r'^(?:nonisolated\(unsafe\) )?public (?:nonisolated\(unsafe\) )?let (.*)', text, re.M):
            for p in share.split(line, ','):
                m = re.match(r'\s*(k\w+)(?:: (\w+))? = (.*?)(?: as CFString)?\s*(?://.*)?$', p)
                if not m: continue
                if re.fullmatch(r'"[^"\\]*"', m[3]): head.append(f'extern const CFStringRef {m[1]};'); body.append(f'const void *const {m[1]} = (const void *)@{m[3]};')
                elif k := re.fullmatch(r'code\("(.{4})"\)', m[3]): numbers.setdefault('OSType', []).append(f'{m[1]} SIM_C = {int.from_bytes(k[1].encode("latin-1"), "big")}u')
                elif re.search(rf'\b{m[1]}\b', known): pass
                elif (m[2] in ('OSType', 'CVReturn') or every and m[2] in PLAIN) and re.fullmatch(r'-?(0x)?[\da-fA-F]+', m[3]): numbers.setdefault(m[2], []).append(f'{m[1]} SIM_C = {int(m[3], 0)}')
    return head, [f'enum : {PLAIN.get(t, t)} {{ {", ".join(v)} }};' for t, v in numbers.items()], body
