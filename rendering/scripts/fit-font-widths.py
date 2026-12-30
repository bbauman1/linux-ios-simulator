#!/usr/bin/env python3
"""Fits the spacing of Inter, and of our rounded version of it, to the text widths iOS gives, and reports how well it does on texts left out of the fit.

Usage: fit-font-widths.py <simrender_measure>
Reads the whole-string widths in test-apps/reference-data and writes src/system_*.inc and src/rounded_*.inc. Rebuild afterwards.
Needs numpy.
"""
import json, os, pathlib, subprocess, sys
import numpy as np

here = pathlib.Path(__file__).resolve().parent.parent
data = here.parent / "test-apps" / "reference-data"
WEIGHTS = {"regular": 400, "medium": 500, "semibold": 600, "bold": 700}
ROUNDED = {**WEIGHTS, "heavy": 800}
SMOOTH = 1.0  # keeps the change to each letter small unless many strings ask for it

rows, equal = {}, {}
for name in ("system-font-widths.json", "system-font-widths-interface.json"):
    for r in json.load(open(data / name)):
        key = (r["size"], WEIGHTS[r["weight"]], r["text"])
        if r.get("design"):
            if r["text"] == "0": equal[key[:2]] = r["width"]
        elif r["text"].isascii(): rows[key] = r["width"]
def fit(rows, family, weights):
    print(family)
    keys = list(rows)
    want = np.array([rows[k] for k in keys])
    plain = np.array(subprocess.run([sys.argv[1], family], input="".join(f"{s} {w} {t}\n" for s, w, t in keys), text=True, capture_output=True,
                                    check=True, env=dict(os.environ, SIMRENDER_NO_SPACING="1")).stdout.split(), float)
    size = np.array([k[0] for k in keys])

    letters, spacing = {}, {}
    for cut, chosen in ((0, size < 20), (1, size >= 20)):  # the text and display cuts
        at = np.where(chosen)[0]
        chars = sorted({c for i in at for c in keys[i][2]})
        groups = sorted({keys[i][:2] for i in at})
        n, m = len(chars), len(groups)
        X = np.zeros((len(at), n + 2 * m))  # letters, then {other, digit} spacing for each size and weight
        for row, i in enumerate(at):
            g = groups.index(keys[i][:2])
            for c in keys[i][2]:
                X[row, chars.index(c)] += 1
                X[row, n + 2 * g + c.isdigit()] += 1
        y = (want[at] - plain[at]) / size[at]
        relative = size[at] / want[at]  # short labels count as much as long sentences
        def solve(train):
            A = X[train] * relative[train, None]
            return np.linalg.solve(A.T @ A + np.diag([SMOOTH] * n + [1e-6] * 2 * m), A.T @ (y[train] * relative[train]))
        texts = np.array([keys[i][2] for i in at])
        unique = np.unique(texts)
        np.random.default_rng(2).shuffle(unique)
        held = np.zeros(len(at))
        for fold in range(10):
            test = np.isin(texts, unique[fold::10])
            held[test] = (X[test] @ solve(~test) - y[test]) * relative[test]
        b = solve(np.ones(len(at), bool))
        error = (X @ b - y) * relative
        print(("text", "display")[cut], "cut: mean error %.2f%%, on texts left out of the fit %.2f%%, worst %.1f%%" %
              (np.abs(error).mean() * 100, np.abs(held).mean() * 100, np.abs(error).max() * 100))
        for c, v in zip(chars, b): letters.setdefault(c, [0, 0])[cut] = round(v * 1000)
        for g, key in enumerate(groups): spacing[key] = b[n + 2 * g:n + 2 * g + 2]
    return letters, spacing

def table(name, note, lines):
    (here / "src" / name).write_text("// Made by scripts/fit-font-widths.py. " + note + "\n" + "".join(lines))
sizes = lambda t: sorted({s for s, _ in t})
def write(name, letters, spacing, weights):
    table(name + "_font_spacing.inc", "In ems: size, then {other, digit} for weights %s." % ", ".join(map(str, weights)),
          ["{%g, {%s}},\n" % (s, ", ".join("{%.5f, %.5f}" % tuple(spacing[s, w]) for w in weights)) for s in sizes(spacing)])
    table(name + "_letter_widths.inc", "Thousandths of an em for the text and display cuts.",
          ["{u'%s', {%d, %d}},\n" % (("\\" if c in "'\\" else "") + c, *v) for c, v in sorted(letters.items()) if any(v)])
write("system", *fit(rows, "system", WEIGHTS), WEIGHTS.values())
table("system_equal_digits.inc", "Width of an equal-width digit in ems: size, then weights 400, 500, 600, 700.",
      ["{%g, {%s}},\n" % (s, ", ".join("%.5f" % (equal[s, w] / s) for w in WEIGHTS.values())) for s in sizes(equal)])

texts = [t for t in (data / "interface-strings.txt").read_text().split("\n") if t]
rows = {}
for r in json.load(open(data / "system-font-widths-rounded.json")):
    assert len(r["widths"]) == len(texts)
    rows.update({(r["size"], ROUNDED[r["weight"]], t): w for t, w in zip(texts, r["widths"]) if t.isascii()})
write("rounded", *fit(rows, "system-rounded", ROUNDED), ROUNDED.values())
