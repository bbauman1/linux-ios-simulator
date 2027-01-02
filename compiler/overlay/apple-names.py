#!/usr/bin/env python3
"""Writes objc/NAME.names, the Objective-C names of what Swift calls by another one: apple-names.py NAME INDEX... > objc/NAME.names

INDEX: a framework's index of Apple's public documentation, https://developer.apple.com/tutorials/data/index/<framework>, which lists the symbols of both languages."""
import json, re, sys

def walk(nodes, out):
    for n in nodes:
        if 'path' in n: out.setdefault(n['path'], n.get('title', ''))
        walk(n.get('children', []), out)
    return out
def split(t):
    parts, depth, last = [], 0, ''
    for i, c in enumerate(t):
        if c in '([<': depth += 1
        elif c in ')]' or c == '>' and t[i - 1] != '-': depth -= 1
        if c == ',' and not depth: parts.append(last); last = ''
        else: last += c
    return parts + [last] if last.strip() else parts
def key(title):
    """`func seek(to: CMTime)` is seek(to:), and the types"""
    m = re.match(r'(?:(?:convenience|static|class|override|required|mutating) )*(?:func |var |let |case |(?=init))([^\s(:<]+)(?:<[^(]*>)?[?!]?(\()?', title)
    if not m: return None, None
    if not m[2] or title.startswith('case'): return m[1], None
    i = m.end(); depth = 1; j = i
    while depth and j < len(title): depth += {'(': 1, ')': -1}.get(title[j], 0); j += 1
    ps = split(title[i:j - 1]); labels = [l[1] if (l := re.match(r'\s*(\w+): ', p)) else '_' for p in ps]
    kind = [re.sub(r'^\s*(\w+: )?', '', p).strip().rstrip('?') for p in ps]
    return f'{m[1]}({"".join(l + ":" for l in labels)})', kind

sections = {}; heads = {}
for path in sys.argv[2:]:
    both = json.load(open(path))['interfaceLanguages']; a, b = walk(both['swift'], {}), walk(both['occ'], {})
    for p, title in a.items():
        if p not in b or p.count('/') < 3: continue
        theirs = re.sub(r'^[-+] ', '', b[p]); up = p.rsplit('/', 1)[0]
        if re.fullmatch(r'[A-Z]\w*(\.\w+)*', title):   # a type
            if title != theirs and re.fullmatch(r'\w+', theirs): heads[theirs] = title; sections.setdefault(theirs, {})
            continue
        if up not in a or not re.fullmatch(r'[A-Z]\w*(\.\w+)*', a[up]): continue
        k, kind = key(title); owner = b.get(up, a[up])
        if k and ' async' not in title and not k.startswith('init(rawValue'): sections.setdefault(owner if '.' in a[up] else a[up], {}).setdefault(k, []).append((kind, theirs))
print('# The names that Objective-C has for what Swift calls by another one, from Apple\'s public documentation (apple-names.py).')
for name in sorted(sections):
    lines = []
    for k, found in sorted(sections[name].items()):
        several = len({t for _, t in found}) > 1
        for kinds, theirs in found:
            kind = next((t for t in kinds or [] if re.fullmatch(r'[\w.]+', t) and all(t not in (o or []) for o, n in found if n != theirs)), None)
            if theirs != k and re.fullmatch(r'[\w:]+', theirs): lines.append(f' {k}{"#" + kind if several and kind else ""} {theirs}')
    if lines or name in heads: print(name + (f' = {heads[name]}' if name in heads and '.' in heads[name] else '')); print('\n'.join(lines)) if lines else None
