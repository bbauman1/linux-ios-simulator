#!/usr/bin/env python3
"""Writes objc/NAME.names, the names that Objective-C has for what Swift calls by another one, from the index of Apple's public documentation.

usage: make-names.py EventKit [CallKit ...]    (run with python3 -I; needs developer.apple.com)
A file that is there already is left alone: names that the documentation lacks are added by hand."""
import json, os, re, sys, urllib.request
here = os.path.dirname(os.path.abspath(__file__))

def entries(nodes, out):
    for n in nodes:
        if n.get('path'): out.setdefault(n['path'], (n.get('type'), n['title']))
        entries(n.get('children', []), out)
    return out
def owner(path, all):
    """The type that a name belongs to. The index also lists types below others that they only go with."""
    above = path.rsplit('/', 1)[0]; return above if all.get(above, ('',))[0] in TYPES else None
TYPES = ('class', 'protocol', 'enum', 'struct')
def swift_name(path, title):
    """func add(a: Int, _: String) as add(a:_:) and its parameters' types, a variable or case as its name"""
    m = re.match(r'(?:(?:static|class|mutating|convenience|required|override|final|nonisolated|dynamic) )*(?:func |)(init\??|[^\s(]+)(?:<[^(]*>)?\((.*)', title) if not re.match(r'(?:static |class )*(?:var|let|case) ', title) else None
    if m and '(' in path.rsplit('/', 1)[1]:
        labels, depth, text = [], 0, m[2]; start = 0
        for i, c in enumerate(text):
            if c == ')' and depth == 0: labels.append(text[start:i]); break
            if c in '([{<': depth += 1
            elif c in ')]}' or c == '>' and text[i - 1] != '-': depth -= 1
            elif c == ',' and depth == 0: labels.append(text[start:i]); start = i + 1
        labels = [re.match(r'(?:(\w+): )?(.*)', l.strip()).groups() for l in labels if l.strip()]
        return m[1].rstrip('?') + '(' + ''.join((l or '_') + ':' for l, _ in labels) + ')', [t for _, t in labels]
    m = re.match(r'(?:(?:static|class) )*(?:var|let|case) (\w+)', title); return (m[1], []) if m else (None, [])
def names(module):
    with urllib.request.urlopen(f'https://developer.apple.com/tutorials/data/index/{module.lower()}', timeout=60) as f: languages = json.load(f)['interfaceLanguages']
    swift, objc = (entries(languages.get(l, []), {}) for l in ('swift', 'occ'))
    groups = {p: [] for p in swift if swift[p][0] in TYPES and p in objc}
    for path, (kind, title) in swift.items():
        above = owner(path, swift)
        if path not in objc or kind in TYPES or above not in groups: continue
        name, types = swift_name(path, title); other = re.sub(r'^[-+] ', '', objc[path][1])
        if name and name != other and name != other + '()' and re.fullmatch(r'[\w:]+', other): groups[above].append((name, other, types))
    out = []
    for path, members in sorted(groups.items()):
        parts, p = [], path
        while p: parts.insert(0, swift[p][1].split('.')[-1]); p = owner(p, swift)
        full = '.'.join(parts); its = objc[path][1]; head = f'{its} = {full}' if full != its else its
        same = {}   # Two methods can differ only in a type: NAME#TYPE
        for name, other, types in members: same.setdefault(name, []).append((other, types))
        members = []
        for name, all in same.items():
            for other, types in all:
                own = next((t for i, t in enumerate(types) if all[1:] and len({tuple(o[1])[i:i + 1] for o in all}) == len(all)), None)
                members.append((name + ('#' + re.sub(r'^any ', '', own) if own else ''), other))
        if swift[path][0] in ('enum', 'struct'): members = [(a, b) for a, b in members if b != its + a[0].upper() + a[1:]]   # only what isn't TYPE + Case
        if members or ' = ' in head: out += [head] + [f' {a} {b}' for a, b in sorted(set(members))]
    return out

for module in sys.argv[1:]:
    file = f'{here}/objc/{module}.names'
    if os.path.exists(file): print(f'{module}: is there already'); continue
    lines = names(module)
    with open(file, 'w') as f: f.write("# The names that Objective-C has for what Swift calls by another one, from Apple's public documentation (the two languages of each page).\n" + '\n'.join(lines) + '\n')
    print(f'{module}: {len(lines)} lines')
