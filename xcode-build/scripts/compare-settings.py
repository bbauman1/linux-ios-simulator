#!/usr/bin/env python3
"""Compares simbuild's settings with Xcode's. Usage: compare-settings.py <folder that contains test-apps>"""
import collections, glob, json, os, re, subprocess, sys, tempfile

SIMBUILD = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../.build/debug/simbuild")
root = os.path.abspath(sys.argv[1])
out = tempfile.mkdtemp()
different = collections.defaultdict(collections.Counter)
missing, same, targets = set(), 0, 0

for path in sorted(glob.glob(root + "/test-apps/reference-data/build-settings/*.json")):
    app = os.path.basename(path)[:-5]
    for target in json.load(open(path)):
        run = subprocess.run([SIMBUILD, "settings", f"{root}/test-apps/{app}", "-t", target["target"], "-o", out],
                             capture_output=True, text=True)
        if run.returncode:
            sys.exit(f"{app}: {run.stderr}")
        ours = dict(re.findall(r"^\s*(\w+)\s*=\s*(.*)$", run.stdout, re.M))
        targets += 1
        for key, theirs in target["buildSettings"].items():
            if key not in ours:
                missing.add(key)
                continue
            mine = ours[key].strip().strip('"').replace(root, "$REPO").replace(out, "$OUT")
            if mine == theirs:
                same += 1
            else:
                different[key][(mine, theirs)] += 1

count = sum(sum(values.values()) for values in different.values())
print(f"{targets} targets: {same} values the same, {count} different. Only Xcode reports {len(missing)} other settings.")
for key, values in sorted(different.items()):
    (mine, theirs), _ = values.most_common(1)[0]
    print(f"{key} ({sum(values.values())}): {mine!r}, Xcode {theirs!r}")
