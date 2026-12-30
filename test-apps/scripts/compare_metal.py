#!/usr/bin/env python3
"""Compares what metal-probe wrote on two systems. usage: compare_metal.py <reference folder> <Documents folder of the app here>"""
import json, pathlib, sys

reference, ours = map(pathlib.Path, sys.argv[1:3])
for path in sorted(reference.glob("*.json")):
    if not (written := ours / f"metal-probe-{path.stem}.json").exists(): continue
    theirs, mine = json.loads(path.read_text()), json.loads(written.read_text())
    different = []
    for name, a in sorted(theirs.items()):
        b = mine.get(name)
        largest = max([abs(x) for x in a] + [1e-9])
        gap = float("inf") if b is None or len(a) != len(b) else max([abs(x - y) for x, y in zip(a, b)] + [0]) / largest
        if gap > 0.002: different.append((gap, name, a, b))
    print(f"{path.stem}: {len(theirs) - len(different)} of {len(theirs)} the same within 0.2%")
    for gap, name, a, b in sorted(different, key=lambda d: -d[0])[:int(sys.argv[3]) if len(sys.argv) > 3 else 12]:
        show = lambda v: "missing" if v is None else " ".join(f"{x:g}" for x in v[:24]) + (" ..." if len(v) > 24 else "")
        print(f"  {name}: {gap:.1%}\n    reference {show(a)}\n    ours      {show(b)}")
