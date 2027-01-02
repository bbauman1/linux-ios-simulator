"""Audio Toolbox for C and Objective-C, made from the Swift module, whose functions C can't call: a header with the module's constants and functions,
and a Swift file with a C function for each, which turns C's callbacks into closures. What it can't translate it leaves out.
usage: audiotoolbox.py REPOSITORY HEADER SWIFT_FILE   (the types are in objc/AudioToolboxForC.h)
"""
import glob, os, re, sys
here = os.path.dirname(os.path.abspath(__file__))
RAW, MUT = 'UnsafeRawPointer', 'UnsafeMutableRawPointer'
# What arguments of each callback are in Swift, and its result. C hands over plain pointers.
CALLS = {
    'AudioQueueOutputCallback': ('uob', ''), 'AudioQueueInputCallback': ('uobc4c', ''), 'AudioQueuePropertyListenerProc': ('uo4', ''),
    'AudioFileStream_PropertyListenerProc': ('mo4m', ''), 'AudioFileStream_PacketsProc': ('m44cm', ''),
    'AudioFile_ReadProc': ('m84mm', 'OSStatus'), 'AudioFile_WriteProc': ('m84cm', 'OSStatus'), 'AudioFile_GetSizeProc': ('m', 'Int64'), 'AudioFile_SetSizeProc': ('m8', 'OSStatus'),
    'AudioConverterComplexInputDataProc': ('ommmu', 'OSStatus'), 'AudioConverterComplexInputDataProcRealtimeSafe': ('ommmu', 'OSStatus'),
    'AudioUnitPropertyListenerProc': ('mo444', ''), 'AURenderCallback': ('mmc44m', 'OSStatus'), 'MusicSequenceUserCallback': ('uoodcdd', '')}
BLOCKS = {'AudioQueueOutputCallbackBlock': 'ob', 'AudioQueueInputCallbackBlock': 'obc4c'}
KINDS = {'u': MUT + '?', 'm': MUT + '?', 'b': MUT + '?', 'c': RAW + '?', 'o': 'OpaquePointer?', '4': 'UInt32', '8': 'Int64', 'd': 'Double'}
def closure(name, call):
    return '{ ' + ', '.join(f'a{i}' for i in range(len(call))) + f' in {name}(' + ', '.join(f'{MUT}(a{i})' if k in 'umb' else f'{RAW}(a{i})' if k == 'c' else f'a{i}' for i, k in enumerate(call)) + ') }'
def convention(call, result, how='c'): return f'@convention({how}) (' + ', '.join(KINDS[k] for k in call) + f') -> {result or "Void"}'
NUMBERS = {'UInt32', 'Int32', 'Int64', 'UInt64', 'Int16', 'Int8', 'UInt8', 'Float64', 'Float32', 'AUNode', 'MusicTimeStamp', 'AudioUnitParameterValue', 'AudioQueueParameterValue', 'SystemSoundID', 'MIDIEndpointRef'}
IN_C = {'Int32': 'SInt32', 'Int64': 'SInt64', 'Int16': 'SInt16', 'Int8': 'SInt8', 'DarwinBoolean': 'Boolean', 'CChar': 'char'}
OPAQUE = {'AudioQueueRef', 'AudioQueueTimelineRef', 'AudioConverterRef', 'ExtAudioFileRef', 'AudioFileStreamID', 'AudioFileID', 'MusicPlayer', 'MusicSequence', 'MusicTrack', 'MusicEventIterator',
          'AudioUnit', 'AudioComponent', 'AudioComponentInstance', 'AUGraph'}
CHOICES = {'AudioFilePermissions', 'MusicSequenceType', 'MusicSequenceFileTypeID'}
SETS = {'AudioFileFlags', 'AudioConverterOptions', 'AudioFileStreamParseFlags', 'AudioComponentInstantiationOptions', 'MusicSequenceLoadFlags', 'MusicSequenceFileFlags'}

def parameter(t, n):
    """One argument of a Swift function: its type in C, in the C function's Swift, what to check, and how it is passed on."""
    t = t.replace('@escaping ', ''); maybe = t.endswith('?'); t = t.rstrip('?'); need = '' if maybe else f'let {n}'
    if t.startswith('(') and maybe and t[1:-1] in CALLS: t = t[1:-1]
    if t in CALLS:
        call, result = CALLS[t]; one = f'unsafeBitCast({n}, to: ({convention(call, result)}).self)'
        made = f'{{ (call: {convention(call, result)}) -> {t} in {closure("call", call)} }}({one})'
        return f'{t} {n}', RAW + '?', need, f'{n}.map {{ {n} in {made} }}' if maybe else made
    if t in BLOCKS: return f'{t} {n}', f'({convention(BLOCKS[t], "", "block")})?', need, closure(n, BLOCKS[t])
    if t == '(() -> Void)' or t == '() -> Void': return f'void (^{n})(void)', '(@convention(block) () -> Void)?', '', n
    if t == '(AudioComponentInstance?, OSStatus) -> Void': return f'void (^{n})(AudioComponentInstance, OSStatus)', '(@convention(block) (OpaquePointer?, Int32) -> Void)?', need, n
    if t == 'DispatchQueue': return f'dispatch_queue_t {n}', RAW + '?', need, f'Unmanaged<DispatchQueue>.fromOpaque({n}).takeUnretainedValue()'
    if t == 'AudioServicesSystemSoundCompletionProc': return f'{t} {n}', t + '?', need, n
    if t == 'Bool': return f'Boolean {n}', 'UInt8', '', f'{n} != 0'
    if t in OPAQUE: return f'{t} {n}', 'OpaquePointer?', need, n
    if t in CHOICES: return f'{t} {n}', 'Int8' if t == 'AudioFilePermissions' else 'UInt32', f'let {n} = {t}(rawValue: {n})', n
    if t in SETS: return f'{t} {n}', 'UInt32', '', f'{t}(rawValue: {n})'
    if t in NUMBERS or re.fullmatch(r'\w+(PropertyID|ParameterID|FileTypeID|Scope|Element|EventType|InstrumentID)', t): return f'{IN_C.get(t, t)} {n}', t, '', n
    if t == 'AudioQueueBufferRef': return f'{t} {n}', MUT + '?', need, f'{n}.assumingMemoryBound(to: AudioQueueBuffer.self)'
    if t in ('CFURL', 'CFString', 'CFRunLoop', 'CFData', 'CFArray'):
        one = f'runLoop({n})' if t == 'CFRunLoop' else f'Unmanaged<{t}>.fromOpaque({n}).takeUnretainedValue()'; return f'{t}Ref {n}', RAW + '?', need, f'{n}.map {{ {n} in {one} }}' if maybe else one
    if t in (RAW, MUT): return ('const ' if t == RAW else '') + f'void *{n}', t + '?', need, n
    m = re.fullmatch(r'Unsafe(Mutable)?Pointer<(.*)>', t)
    if not m or 'Pointer' in m[2] and m[2] != RAW + '?' or 'FILE' in m[2]: return None
    inner = m[2]; u = re.fullmatch(r'Unmanaged<(\w+)>\?', inner)
    if inner in CHOICES: return None   # Swift keeps these in one byte.
    c = u[1] + 'Ref' if u else 'const void *' if inner == RAW + '?' else IN_C.get(inner.rstrip('?'), inner.rstrip('?'))
    what = f'{n}.assumingMemoryBound(to: ({inner}).self)'
    return ('' if m[1] else 'const ') + f'{c} *{n}', (MUT if m[1] else RAW) + '?', need, f'{n}.map {{ {n} in {what} }}' if maybe else what

def split(s):
    parts, deep, one = [], 0, ''
    for i, ch in enumerate(s):
        deep += (ch in '(<[') - (ch in ')]' or ch == '>' and s[i - 1] != '-')
        if ch == ',' and not deep: parts.append(one); one = ''
        else: one += ch
    return [p.strip() for p in (*parts, one) if p.strip()]

def functions(text, written):
    for m in re.finditer(r'^(?:@discardableResult )?public func (\w+)\((.*?)\)(?: -> ([^{)]+?))? \{', text, re.M | re.S):
        name, result = m[1], m[3] or ''
        if name in written or name.startswith('_') or re.match(r'.*_idle\(\)', text[m.start():text.find('\n', m.end())]): continue
        made = []
        for i, p in enumerate(split(m[2])):
            n, t = p.split(':', 1); made.append(parameter(t.strip(), f'p{i}_' + n.split()[-1]))
        c = {'': 'void', 'OSStatus': 'OSStatus', 'Int32': 'OSStatus', 'UInt32': 'UInt32', 'Int16': 'SInt16', 'AudioComponent?': 'AudioComponent', 'CFDictionary': 'CFDictionaryRef'}.get(result)
        if None in made or not c: yield name, None, None; continue
        fail = {'': '', 'AudioComponent?': 'nil', 'CFDictionary': 'nil', 'UInt32': '0', 'Int16': '0'}.get(result, '-50')
        kind = {'': '', 'AudioComponent?': ' -> OpaquePointer?', 'CFDictionary': f' -> {RAW}?'}.get(result, f' -> {result}')
        needs = [x[2] for x in made if x[2]]; call = f'{name}(' + ', '.join(x[3] for x in made) + ')'
        if result == 'CFDictionary': call = f'{RAW}(Unmanaged.passRetained({call}).toOpaque())'
        names = [re.search(r'(p\d+_\w+)', x[0])[1] for x in made]
        yield (name, f'{c} {name}(' + (', '.join(re.sub(r'\bp\d+_', '', x[0]) for x in made) or 'void') + ')',
               f'@_cdecl("{name}") @_spi(C) public func c_{name}(' + ', '.join(f'_ {n}: {x[1]}' for n, x in zip(names, made)) + f'){kind} {{ '
               + (f'guard {", ".join(needs)} else {{ return {fail} }}; ' if needs else '') + f'return {call} }}'.replace('return (', 'return ('))

def constants(text, known):
    """Numbers and strings of `public let`, also those made of others."""
    values, left = {}, []
    for line in re.findall(r'^public let (.*(?:,\n +.*)*)', text, re.M):
        for part in split(re.sub(r'\s*//.*', '', line)):
            m = re.fullmatch(r'(\w+)(?:: (\w+))? = (.*)', part, re.S)
            if m and m[1] not in known: left.append((m[1], m[2], m[3]))
    while left:
        later = []
        for n, t, v in left:
            if s := re.fullmatch(r'"([^"\\]*)"', v): values[n] = ('String', s[1]); continue
            used = set(re.findall(r'\b[A-Za-z_]\w*', re.sub(r'\b0x[\da-fA-F_]+', '', v)))
            if not used <= set(values): later.append((n, t, v)); continue
            if not re.fullmatch(r'[\w\s|<>()+\-.~&*]+', v): continue
            x = eval(re.sub(r'(?<=[\da-fA-F])_(?=[\da-fA-F])', '', v), {'__builtins__': {}}, {k: w for k, (_, w) in values.items()})
            values[n] = (t or next((values[u][0] for u in used), 'UInt32'), x)
        if len(later) == len(left): break
        left = later
    return values, [n for n, _, _ in left]

def main(root, header, swift):
    F = root + '/frameworks/Sources/'; read = lambda *ds: '\n'.join(open(f).read() for d in ds for f in sorted(glob.glob(F + d + '/*.swift')))
    types = open(here + '/objc/AudioToolboxForC.h').read(); media = open(root + '/objc-frameworks/include/CoreAudio/SIMSoundTypes.h').read(); own = open(here + '/objc/AudioToolboxForC.swift').read()
    known = set(re.findall(r'\bk\w+', types + media)); body, code, out = [], [], []
    values, lost = constants(read('CoreAudioTypes', 'CoreAudio', 'AudioToolbox'), known)
    for n, (t, x) in values.items():
        if t == 'String': body.append(f'#define {n} "{x}"')
        elif isinstance(x, float): body.append(f'static const Float64 {n} = {x!r};')
        elif -2**31 <= x < 2**32: body.append(f'enum : {"SInt32" if x < 0 or t in ("OSStatus", "Int32", "Int") and x < 2**31 else "UInt32"} {{ {n} = {x if x < 2**31 else hex(x)} }};')
    for n, c, s in functions(read('AudioToolbox'), set(re.findall(r'@_cdecl\("(\w+)"\)', own))):
        if c: body.append(f'CF_EXPORT {c};'); code.append(s)
        else: out.append(n)
    body += re.findall(r'^// C: (.*)', own, re.M)
    with open(header, 'w') as f: f.write(types + '\n' + '\n'.join(body) + '\n#ifdef __cplusplus\n}\n#endif\n#pragma clang diagnostic pop\n')
    with open(swift, 'w') as f: f.write(own + '\n' + '\n'.join(code) + '\n')
    return lost, out, len(code), len(values)
if __name__ == '__main__': print(*main(*sys.argv[1:]), sep='\n')
