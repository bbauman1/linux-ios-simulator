#!/usr/bin/env python3
"""Fits the letter spacing that gives Inter San Francisco's measured text widths.

Usage: fit-font-widths.py <system-font-widths.json> <simrender_measure>
Writes src/system_font_spacing.inc. The input is test-apps/reference-data/system-font-widths.json.
"""
import collections, json, os, subprocess, sys

WEIGHTS = {"regular": 400, "medium": 500, "semibold": 600, "bold": 700}
rows = {(r["size"], WEIGHTS[r["weight"]], r["text"]): r["width"] for r in json.load(open(sys.argv[1]))}
lines = "".join(f"{s} {w} {t}\n" for s, w, t in rows)
env = dict(os.environ, SIMRENDER_NO_SPACING="1")
plain = subprocess.run([sys.argv[2]], input=lines, text=True, capture_output=True, check=True, env=env).stdout.split()

groups = collections.defaultdict(list)
for (size, weight, text), got in zip(rows, plain):
    want = rows[size, weight, text]
    digits = sum(c.isdigit() for c in text)
    # Relative error, so that short labels count as much as long sentences.
    groups[size, weight].append((digits, len(text) - digits, want - float(got), want))

table = {}
for (size, weight), g in groups.items():
    a = b = c = p = q = 0.0
    for d, o, miss, want in g:
        k = 1 / want ** 2
        a += k * o * o; b += k * o * d; c += k * d * d; p += k * o * miss; q += k * d * miss
    det = a * c - b * b
    table[size, weight] = ((p * c - q * b) / det / size, (a * q - b * p) / det / size)

out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "src", "system_font_spacing.inc")
with open(out, "w") as f:
    f.write("// Made by scripts/fit-font-widths.py. In ems: size, then {other, digit} for weights 400, 500, 600, 700.\n")
    for size in sorted({s for s, _ in table}):
        f.write("{%g, {%s}},\n" % (size, ", ".join("{%.5f, %.5f}" % table[size, w] for w in WEIGHTS.values())))
