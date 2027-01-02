#!/usr/bin/env python3
"""Counts which of Apple's SwiftUI names that exist on iOS are here too.

usage: swiftui/scripts/coverage.py [--missing] [--quiet] [--cache <folder>]     after ./tapsim setup

The names and the platforms of each come from Apple's public documentation: its index, and one small page per name.
The first run fetches about 7,100 pages, which takes a few minutes, and keeps them in the cache (.sim/coverage).

A name counts as existing on iOS if one of its pages lists iOS or iPadOS there, not deprecated. Initializers that differ only in
their types are one name. A name counts as here if the compiled modules show it. These count as well:
 - names Apple shows under SwiftUI which another module of ours brings, such as widgets and UIHostingController
 - builders that take any number of parts with one function, and calls whose extra parameters have defaults
 - what UIHostingController inherits
 - what the compiler writes for a type: $name of a binding, == and hash(into:)
 - @State, which is a macro in Apple's newest SDK and a property wrapper here
 - what a modified view can do again: Apple lists accessibility modifiers under View and under ModifiedContent
It says that code compiles, not that it works. Modifiers that only give back what they were called on have no effect here. They are
counted too, and listed with --quiet. Many of them are for things that a simulator lacks, such as a pointer or haptics.
"""
import argparse, collections, concurrent.futures, glob, hashlib, json, os, re, shutil, subprocess, sys, time, urllib.parse, urllib.request

root = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
site = 'https://developer.apple.com/tutorials/data'
kinds = {'class', 'struct', 'protocol', 'enum', 'typealias', 'associatedtype', 'method', 'property', 'init', 'case', 'func', 'subscript', 'macro', 'op'}
# Modules whose own names Apple shows under SwiftUI. Of all others only what they add to SwiftUI's types counts.
owners = {'SwiftUI', '_SwiftUI_UIKit', 'WidgetKit', '_WidgetKit_SwiftUI', '_CoreData_SwiftUI', '_SwiftData_SwiftUI', 'DeveloperToolsSupport'}


def fetch(path, file):
    if os.path.exists(file): return
    for attempt in range(4):
        try:
            data = urllib.request.urlopen(urllib.request.Request(site + urllib.parse.quote(path, safe="/():_,-.~!*'") + '.json', headers={'User-Agent': 'curl/8'}), timeout=30).read()
            json.loads(data)
            with open(file + '.part', 'wb') as f: f.write(data)
            os.rename(file + '.part', file)
            return
        except Exception as error:
            if attempt == 3: sys.exit(f"Couldn't read {path}: {error}. Run this again to go on from here.")
            time.sleep(1 + attempt * 2)


def apple(cache):
    """Name -> its pages, as (exists on iOS, deprecated there)."""
    os.makedirs(cache + '/pages', exist_ok=True)
    fetch('/index/swiftui', cache + '/index.json')
    paths = set()
    def walk(node):
        if node.get('type') in kinds and node.get('path', '').startswith('/documentation/swiftui/'): paths.add(node['path'])
        for child in node.get('children') or []: walk(child)
    for node in json.load(open(cache + '/index.json'))['interfaceLanguages']['swift']: walk(node)
    file = lambda path: f'{cache}/pages/{hashlib.md5(path.encode()).hexdigest()}.json'
    with concurrent.futures.ThreadPoolExecutor(16) as pool: list(pool.map(lambda path: fetch(path, file(path)), paths))
    names = collections.defaultdict(list)
    for path in sorted(paths):
        platforms = {p.get('name'): p for p in json.load(open(file(path)))['metadata'].get('platforms') or []}
        ios = platforms.get('iOS') or platforms.get('iPadOS')
        # Pages that share a name end in a code or in the kind of name.
        name = '/'.join(re.sub(r'-(?=[0-9a-z]*[0-9])[0-9a-z]{2,7}$|-swift\.[a-z.]+$', '', part) for part in path.split('/')[3:])
        names[name].append((bool(ios), bool(ios and (ios.get('deprecated') or ios.get('deprecatedAt')))))
    return names


def ours(cache):
    """Name -> its declarations, from the modules that ./tapsim setup built."""
    out, sim = cache + '/symbols', root + '/.sim'
    shutil.rmtree(out, ignore_errors=True)
    folders, modules = set(), set()
    # Not modules/frameworks: modules/uikit holds the same modules, built with UIKit.
    for top in ('swiftui', 'uikit'):
        for folder, _, files in os.walk(f'{sim}/modules/{top}'):
            swift = [f[:-12] for f in files if f.endswith('.swiftmodule')]
            modules.update(swift)
            if swift or 'module.modulemap' in files: folders.add(folder)
    flags = [x for folder in sorted(folders) for x in ('-I', folder)]
    # The modules that add to SwiftUI come along with the framework they belong to.
    wanted = {'SwiftUI', '_SwiftUI_UIKit', 'DeveloperToolsSupport', 'Charts', 'WidgetKit', 'UIKit', 'CoreTransferable'} | {m[1:-8] for m in modules if re.fullmatch(r'_\w+_SwiftUI', m)}
    linked = subprocess.run(['grep', '-rlE', r'^(@_exported )?import SwiftUI\b', root + '/frameworks/Sources', '--include=*.swift'], capture_output=True, text=True).stdout.split()
    wanted |= {os.path.relpath(f, root + '/frameworks/Sources').split('/')[0] for f in linked}
    def extract(module):
        os.makedirs(f'{out}/{module}')
        more = [] if module == 'SwiftUI' else ['-skip-synthesized-members']
        done = subprocess.run([sim + '/swift/usr/bin/swift-symbolgraph-extract', '-module-name', module, *flags, '-Xcc', '-w', '-target', os.uname().machine + '-unknown-linux-gnu', '-output-dir', f'{out}/{module}', '-minimum-access-level', 'public', *more], capture_output=True, text=True)
        if done.returncode: sys.exit(f'{module}: {done.stderr[-600:]}')
    with concurrent.futures.ThreadPoolExecutor(4) as pool: list(pool.map(extract, sorted(wanted & modules)))
    names, inherited, hashable = collections.defaultdict(list), set(), set()
    for file in glob.glob(out + '/*/*.symbols.json'):
        parts = os.path.basename(file)[:-13].split('@')
        uikit = parts == ['UIKit']
        if not uikit and parts[0] not in owners and parts[1:] != ['SwiftUI']: continue
        graph, ids = json.load(open(file)), {}
        for symbol in graph['symbols']:
            path = [p.lower().replace(' ', '-') for p in symbol['pathComponents']]
            ids[symbol['identifier']['precise']] = '/'.join(path)
            if uikit:
                if path[0] in ('uiviewcontroller', 'uiresponder'): inherited.add('/'.join(['uihostingcontroller'] + path[1:]))
            else: names['/'.join(path)].append(''.join(f['spelling'] for f in symbol.get('declarationFragments', [])))
        hashable |= {ids.get(r['source']) for r in graph['relationships'] if r['target'] == 's:SH'}
    # Apple writes < and > as _ in its addresses.
    for name in [n for n in names if re.search('[<>]', n)]: names[re.sub('[<>]', '_', name)] += names[name]
    return names, inherited, hashable


def parameters(declaration):
    """The label of each parameter, and whether it has a default."""
    start, depth, part, parts = declaration.find('('), 0, '', []
    if start < 0: return []
    for i in range(start, len(declaration)):
        c = declaration[i]
        if c in '([{<': depth += 1
        if c in ')]}' or c == '>' and declaration[i - 1] != '-': depth -= 1
        if depth == 0: parts.append(part); break
        if c == ',' and depth == 1: parts.append(part); part = ''
        elif not (depth == 1 and c == '('): part += c
    found = [(re.match(r'\s*(?:@\w+(?:\([^)]*\))?\s+)*(\w+)', p), ' = ' in p) for p in parts]
    return [(m.group(1).lower(), default) for m, default in found if m]


def within(small, large):
    rest = iter(large)
    return all(x in rest for x in small)


def written_differently(name, here, siblings, hashable):
    parent, _, last = name.rpartition('/')
    base, _, labels = last.partition('(')
    if parent.endswith('builder') and base == 'buildblock' and (siblings[parent, 'buildblock'] or siblings[parent, 'buildpartialblock']): return True
    if parent == 'modifiedcontent' and 'view/' + last in here: return True
    if last[0] == '$' and f'{parent}/{last[1:]}' in here: return True
    if last in ('==(_:_:)', 'hash(into:)') and parent in hashable: return True
    if not parent and base == 'state': return 'state/init' + name[5:] in here
    if not labels: return False
    labels = labels.rstrip(')').split(':')[:-1]
    for other in siblings[parent, base]:
        for declaration in here[other]:
            all_of_them = parameters(declaration)
            if within(labels, [l for l, _ in all_of_them]) and within([l for l, default in all_of_them if not default], labels): return True
    return False


def quiet(names):
    """Those that have modifiers whose every form does nothing."""
    does, idle = set(), set()
    for folder in 'swiftui', 'frameworks', 'uikit-bridge':
        for file in glob.glob(f'{root}/{folder}/Sources/**/*.swift', recursive=True):
            for line in open(file, encoding='utf-8'):
                found = re.search(r'\bpublic (?:static )?func (\w+)', line)
                if not found: continue
                name, body = found.group(1), line.rstrip()
                if re.search(r'\{ *self *\}$', body): idle.add(name.lower())
                elif not re.search(r'\{ *' + name + r'\(', body): does.add(name.lower())  # more than handing on to another form
    return sorted(n for n in names if (m := re.match(r'(?:view|scene|\w*content|widgetconfiguration)/(\w+)\(', n)) and m.group(1) in idle - does)


def main():
    options = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    options.add_argument('--missing', action='store_true', help='also list what is missing')
    options.add_argument('--quiet', action='store_true', help='also list what is accepted without an effect')
    options.add_argument('--cache', default=root + '/.sim/coverage')
    options = options.parse_args()
    names = apple(options.cache)
    here, inherited, hashable = ours(options.cache)
    siblings = collections.defaultdict(list)
    for name in here: siblings[name.rpartition('/')[0], name.rpartition('/')[2].split('(')[0]].append(name)
    elsewhere = {n for n, pages in names.items() if not any(ios for ios, _ in pages)}
    current = {n for n, pages in names.items() if any(ios and not old for ios, old in pages)}
    missing = sorted(n for n in current if n not in here and n not in inherited and not written_differently(n, here, siblings, hashable))
    print(f'{len(current) - len(missing):,} of {len(current):,} names ({(len(current) - len(missing)) / len(current):.0%})')
    print(f"Left out: {len(elsewhere):,} names that don't exist on iOS, {len(names) - len(elsewhere) - len(current):,} deprecated there")
    idle = quiet(current - set(missing))
    print(f'Accepted without an effect: {len(idle):,}')
    if options.missing: print(*missing, sep='\n')
    if options.quiet: print(*idle, sep='\n')


if __name__ == '__main__': main()
