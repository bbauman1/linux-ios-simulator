"""Headers of Objective-C frameworks that Swift has in a module of its own, for the headers of apps that Swift reads.

MetalPetal's headers import Core Media, for example. Swift must understand them, but the names have to stay apart from
those of Swift's Core Media, or `CMTime` is ambiguous. So each declaration gets swift_private: Swift calls it __CMTime.
AVFoundation's classes are Swift's own ones instead: objc/AVFoundation.h."""
import os, re

HEADERS = ['CoreMedia/CoreMedia.h', 'AVFoundation/AVFAudio.h', 'VideoToolbox/VideoToolbox.h', 'AVKit/AVKit.h']
START = re.compile(r'(typedef|static|extern(?! "C")|const|struct|CF_EXPORT|FOUNDATION_EXPORT|AVF_EXPORT|AVKIT_EXTERN|VT_EXPORT|@interface \w+ *(?:<[^>]*> *)?:|@protocol \w+ *(?:<[^;]*)?$)')

def private(text, known=()):
    """`known`: structures that a C module shares with Swift already."""
    out = []; block = False
    for l in re.sub(r' ?\b[NC][SF]_SWIFT_NAME\((?:[^()]|\([^()]*\))*\)', '', text).split('\n'):
        m = re.match(r'typedef (?:const )?struct (\w+) \{.*\} \1;', l)
        if m and m[1] in known: continue
        m = re.match(r'typedef (?:NS|CF)_(?:ENUM|OPTIONS)\(\w+, *(\w+)\).*\};$', l)
        if m and m[1] in known: continue
        if re.match(r'enum \{', l): block = True
        if block:
            l = re.sub(r'(?<=[{,])(\s*)(\w+)(?= *=)|^(\s+)(\w+)(?= *=)', lambda m: f'{m[1] or m[3] or ""}{m[2] or m[4]} SIM_C', l)
            if '}' in l: block = False
        l = re.sub(r'^typedef (?:NS|CF)_(?:CLOSED_)?(ENUM|OPTIONS)\((\w+), *(\w+)\)', lambda m: f'enum SIM_C {m[3]} : {m[2]};\nSIM_C typedef enum {m[3]} {m[3]};\nenum SIM_C {"__attribute__((flag_enum)) " if m[1] == "OPTIONS" else ""}{m[3]} : {m[2]}', l)
        l = re.sub(r'^typedef struct (\w+) \{', r'typedef struct SIM_C \1 {', l)
        if START.match(l): l = 'SIM_C ' + l
        out.append(l)
    return '\n'.join(out)

def write(source, inc, types):
    """Puts a header for Swift in front of each one in `source`. `types`: the header of CoreAudioCTypes."""
    c = open(types).read(); known = set(re.findall(r'typedef struct (\w+) \{', c) + re.findall(r'_CA_FLAGS\((\w+)\)', c) + re.findall(r'typedef enum .*?(\w+) : uint32_t', c))
    for h in HEADERS:
        text = open(f'{source}/{h}').read().replace('#pragma once', ''); os.makedirs(os.path.dirname(f'{inc}/{h}'), exist_ok=True)
        new = f'''// Made by private.py from objc-frameworks.
#ifdef __swift__
#pragma once
{'#include <CoreAudioCTypes/CoreAudioCTypes.h>' if h.startswith('CoreMedia') else ''}
#pragma push_macro("SIM_C")
#define SIM_C __attribute__((swift_private))
{private(text, known if h.startswith('CoreMedia') else ())}
#pragma pop_macro("SIM_C")
#else
#include_next <{h}>
#endif
'''
        if not os.path.exists(f'{inc}/{h}') or open(f'{inc}/{h}').read() != new: open(f'{inc}/{h}', 'w').write(new)
