#!/usr/bin/env python3
"""Compares run-app.sh output with a test app's reference folder.

usage: compare.py <output folder> <reference folder> [--picture side-by-side.png]

Frames are compared for every identifier, and for text and controls by label. Scroll bars and the
parts inside buttons and combined elements are left out. Pixels are compared
outside the status bar and home indicator, which the system draws.
"""
import json, pathlib, sys
from PIL import Image, ImageChops

def leaves(node, out):
    key = (node.get("identifier") if node["role"] != "group" else None) or (node.get("label") if node["role"] not in ("application", "group", "scrollView") else None)
    if node["role"] == "scrollIndicator": return out
    if key: out.setdefault(key, node)
    # Apple also lists the parts of buttons and combined elements. We report those as one element.
    if key and node["role"] in ("button", "radioButton", "staticText", "slider"): return out
    for child in node.get("children") or []: leaves(child, out)
    return out

out, ref = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
pairs = []
for theirs in sorted(ref.glob("*-*.png")):
    mine = out / theirs.name
    if not mine.exists(): continue
    a, b = Image.open(mine).convert("RGB"), Image.open(theirs).convert("RGB")
    if a.size != b.size: print(theirs.stem, "size", a.size, b.size); continue
    box = (0, 62 * 3, a.width, a.height - 34 * 3)
    diff = ImageChops.difference(a.crop(box), b.crop(box)).convert("L")
    counts = diff.histogram(); total = sum(counts)
    off = sum(counts[17:]) / total * 100
    x, y = (leaves(json.loads(p.with_suffix(".json").read_text()), {}) for p in (mine, theirs))
    worst = []
    for key, node in y.items():
        if key not in x: worst.append((999, f"{key}: missing")); continue
        d = max(abs(p - q) for p, q in zip(x[key]["frame"], node["frame"]))
        if d > 0.5: worst.append((d, f"{key}: {[round(v, 1) for v in x[key]['frame']]} Apple {[round(v, 1) for v in node['frame']]}"))
        elif (x[key].get("value") or None) != (node.get("value") or None): worst.append((0.4, f"{key}: value {x[key].get('value')!r} Apple {node.get('value')!r}"))
    print(f"{theirs.stem}: {off:.2f}% of pixels differ by more than 16, {len(y) - len(worst)} of {len(y)} elements match")
    for _, line in sorted(worst, reverse=True)[:12]: print("   ", line)
    pairs.append((a, b))
if "--picture" in sys.argv and pairs:
    w, h = pairs[0][0].size; s = 3
    sheet = Image.new("RGB", (len(pairs) * (2 * w // s + 20), h // s), "gray")
    for i, (a, b) in enumerate(pairs):
        x = i * (2 * w // s + 20)
        sheet.paste(a.resize((w // s, h // s)), (x, 0)); sheet.paste(b.resize((w // s, h // s)), (x + w // s + 4, 0))
    sheet.save(sys.argv[sys.argv.index("--picture") + 1])
