#!/usr/bin/env python3
"""Fits the values in src/material.cpp to Apple's screenshots of test-apps/material-probe.

Usage: fit-materials.py <reference directory>   prints the table's numbers
       fit-materials.py <reference directory> <simrender_material binary>   compares the engine's drawing instead
Needs Pillow, numpy and scipy.
"""
import subprocess
import sys
import tempfile
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter1d as gauss
from scipy.optimize import least_squares

REF = sys.argv[1]
KINDS = ["ultraThin", "thin", "regular", "thick", "ultraThick", "bar"]
PANES = [(20, 60, 353, 260), (20, 340, 353, 44), (20, 404, 353, 20), (20, 444, 353, 380)]
WHOLE = [(20, 20, 353, 300)] + PANES[1:]
LUMA = np.array([.2126, .7152, .0722])
load = lambda path: np.asarray(Image.open(path).convert("RGB")).astype(float)
ref = lambda name: load(f"{REF}/{name}.png")


def tiles(a):
    at = [(int((i % 6 * 65 + 33.5) * 3), int((i // 6 * 65 + 33.5) * 3)) for i in range(78)]
    return np.array([a[y - 12:y + 12, x - 12:x + 12].reshape(-1, 3).mean(0) for x, y in at])


# The Dynamic Island covers these two.
SEEN = np.array([i not in (2, 3) for i in range(78)])


def tone(p, c):
    l = c @ LUMA
    y = np.interp(l, np.arange(9) * 255 / 8, p[1:])
    return np.clip(y[..., None] + p[0] * (c - l[..., None]), 0, 255)


def blurred(p, scene, pane, sigma):
    x, y, w, h = pane
    c = tone(p, scene[y * 3:(y + h) * 3:3, x * 3:(x + w) * 3:3])
    f = lambda a: gauss(gauss(a, sigma, axis=0, mode="constant"), sigma, axis=1, mode="constant")
    return f(c) / f(np.ones(c.shape[:2]))[..., None]


for mode in ("light", "dark"):
    flat, scene = tiles(ref(f"tiles-none-{mode}"))[SEEN], ref(f"edge-none-{mode}")
    for number, kind in enumerate(KINDS):
        if len(sys.argv) > 2:
            for page in ("tiles", "edge"):
                boxes = WHOLE if page == "edge" else [(i % 6 * 65 + 13.5, i // 6 * 65 + 13.5, 40, 40) for i in range(78)]
                with tempfile.NamedTemporaryFile(suffix=".png") as out:
                    subprocess.run([sys.argv[2], str(number), mode, f"{REF}/{page}-none-{mode}.png", out.name] + [str(v) for b in boxes for v in b], check=True)
                    a, b = load(out.name), ref(f"{page}-{kind}-{mode}")
                if page == "tiles":
                    e = np.abs(tiles(a) - tiles(b))[SEEN]
                else:
                    e = np.concatenate([np.abs(a - b)[y * 3 + 3:(y + h) * 3 - 3, x * 3 + 3:(x + w) * 3 - 3].ravel() for x, y, w, h in PANES])
                print(f"{kind:10} {mode:5} {page:5} mean {e.mean():.2f}  99% {np.percentile(e, 99):.1f}")
            continue
        seen = tiles(ref(f"tiles-{kind}-{mode}"))[SEEN]
        start = np.r_[.4, np.interp(np.arange(9) * 255 / 8, flat[:16, 0], seen[:16].mean(1))]
        p = least_squares(lambda q: (tone(q, flat) - seen).ravel(), start).x
        shot = ref(f"edge-{kind}-{mode}")
        miss = lambda s: np.mean([np.abs(blurred(p, scene, (x, y, w, h), s) - shot[y * 3 + 1:(y + h) * 3:3, x * 3 + 1:(x + w) * 3:3]).mean() for x, y, w, h in PANES])
        sigma = min(np.arange(20, 50, 1.0), key=miss)
        print(f"{kind} {mode}: sigma {sigma}, chroma {p[0]:.3f}, curve {np.round(p[1:] / 255, 4).tolist()}")
