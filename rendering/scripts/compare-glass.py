#!/usr/bin/env python3
"""Compares our Liquid Glass with Apple's, on the captures in test-apps/glass-probe.

Usage: scripts/compare-glass.py <reference-directory> <output-directory> [--tool build/cmake/tests/simrender_glass]
Writes <page>-<look>.png (Apple on the left, ours on the right) and prints the error inside the glass, 0...255.
Needs Pillow and numpy.
"""
import argparse, pathlib, subprocess
from concurrent.futures import ThreadPoolExecutor
import numpy as np
from PIL import Image

SHAPES = [(41, 70, 320, 62, 31), (41, 170, 44, 44, 22), (121, 160, 62, 62, 31), (221, 170, 120, 44, 22), (101, 260, 200, 160, 34), (31, 460, 340, 300, 40)]
TILES = [(i % 3 * 134 + 27, i // 3 * 145 + 42, 80, 60, 30) for i in range(18)]
MERGE = [[(100, 60 + i * 130, 80, 80, 40), (180 + gap, 60 + i * 130, 80, 80, 40)] for i, gap in enumerate((0, 4, 8, 16, 24, 40))]
LOOKS = {"regular-light": "regular", "regular-dark": "regular-dark", "clear-light": "clear", "tint-light": "tint", "tint-dark": "tint-dark"}


def main():
    a = argparse.ArgumentParser()
    a.add_argument("reference", type=pathlib.Path)
    a.add_argument("output", type=pathlib.Path)
    a.add_argument("--tool", default=str(pathlib.Path(__file__).resolve().parent.parent / "build/cmake/tests/simrender_glass"))
    o = a.parse_args()
    o.output.mkdir(parents=True, exist_ok=True)

    def one(job):
        page, look = job
        groups = MERGE if page == "merge" else [TILES if page == "tiles" else SHAPES]
        flat = [s for g in groups for s in g]
        args = []
        for g in groups:
            args += (["+"] if page == "merge" else []) + [",".join(map(str, s)) for s in g]
        ours = o.output / f"{page}-{look}-ours.png"
        subprocess.run([o.tool, str(o.reference / f"{page}-none-light.png"), str(ours), "3", LOOKS[look], *args], check=True)
        A = np.asarray(Image.open(o.reference / f"{page}-{look}.png").convert("RGB")).astype(float)
        B = np.asarray(Image.open(ours).convert("RGB")).astype(float)
        E = np.abs(A - B)
        per = []
        for x, y, w, h, _ in flat:
            per.append(E[int(y * 3):int((y + h) * 3), int(x * 3):int((x + w) * 3)].mean())
        both = np.concatenate([A, B, np.minimum(E * 4, 255)], 1).astype(np.uint8)
        Image.fromarray(both).save(o.output / f"{page}-{look}.png")
        return page, look, E.mean(), per

    jobs = [(p, l) for p in ("scene", "ramp", "edge", "lines", "tiles", "merge") for l in LOOKS]
    with ThreadPoolExecutor(4) as pool:
        for page, look, whole, per in pool.map(one, jobs):
            print(f"{page:6} {look:14} glass {np.mean(per):5.1f}  worst piece {max(per):5.1f}  whole screen {whole:5.2f}")


if __name__ == "__main__":
    main()
