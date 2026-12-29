#!/usr/bin/env python3
"""Compares simrender_canvas pages with Apple's screenshots of 02-canvas-uikit.

Usage: compare-canvas.py <our directory> <reference directory> [side-by-side output directory]
Prints, per 100 x 100 pt cell or text row, the share of pixels differing by more than 8 and 64 of 255. Needs Pillow and numpy.
"""
import sys
import numpy as np
from PIL import Image

ours, ref, out = sys.argv[1], sys.argv[2], sys.argv[3] if len(sys.argv) > 3 else None
CELLS = {"shapes": 12, "paths": 12, "gradients": 6, "transforms": 6, "images": 9}
ROWS = {"weights": (80, 24), "designs": (114, 24), "left": (150, 24), "center": (180, 24), "right": (210, 24), "wrapped": (245, 66), "truncated": (320, 24),
        "twoLines": (350, 44), "spacing": (405, 90), "decorated": (505, 24), "scripts": (540, 24), "emoji": (570, 28), "size11": (610, 36),
        "size13": (642, 36), "size15": (674, 36), "size20": (706, 36), "size28": (738, 36)}
for page in [*CELLS, "text"]:
    a, b = (Image.open(p).convert("RGB") for p in (f"{ref}/{page}-light.png", f"{ours}/{page}.png"))
    diff = np.abs(np.asarray(a).astype(int) - np.asarray(b).astype(int)).max(2)
    areas = {n: (20, y, 350, h) for n, (y, h) in ROWS.items()} if page == "text" else \
            {f"cell{i}": (10 + i % 3 * 120, 80 + i // 3 * 120, 119, 119) for i in range(CELLS[page])}
    for name, (x, y, w, h) in areas.items():
        d = diff[y * 3:(y + h) * 3, x * 3:(x + w) * 3]
        print(f"{page:10} {name:10} >8: {(d > 8).mean() * 100:6.2f}%  >64: {(d > 64).mean() * 100:6.2f}%  max {d.max()}")
    if out:
        crop = (0, 180, 1206, 2340)
        pair = Image.new("RGB", (2412, 2160))
        pair.paste(a.crop(crop), (0, 0)); pair.paste(b.crop(crop), (1206, 0))
        pair.save(f"{out}/{page}-pair.png")
