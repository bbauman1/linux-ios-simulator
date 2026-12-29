# SimRender

Drawing, text and the layer tree for the simulator: what Core Graphics, Core Text and Core Animation do on iOS.
It is a C library, `libsimrender.so`, built on Skia. It renders on the CPU, without a display or GPU, and the same input
gives the same pixels every time.

The interface is [`include/simrender.h`](include/simrender.h); its comments are the reference.
`include/module.modulemap` lets Swift import it as `SimRender`.

## Build and test (Ubuntu 24.04)

```sh
sudo apt-get install clang cmake ninja-build generate-ninja pkg-config git python3 \
  libharfbuzz-dev libicu-dev libfreetype-dev libpng-dev libjpeg-turbo8-dev libwebp-dev libexpat1-dev zlib1g-dev \
  fonts-inter fonts-jetbrains-mono fonts-liberation fonts-dejavu-core fonts-noto-color-emoji
scripts/build-skia.sh           # once; fetches a pinned Skia from GitHub and builds the parts needed
cmake -G Ninja -B build/cmake -DCMAKE_C_COMPILER=clang -DCMAKE_CXX_COMPILER=clang++
ninja -C build/cmake
ctest --test-dir build/cmake --output-on-failure
```

`build/cmake/tests/simrender_scenes <directory>` draws sample screens to PNG files.
`simrender_canvas` draws the pages of `test-apps/02-canvas-uikit`, and `scripts/compare-canvas.py` compares them with
Apple's screenshots. Fills, gradients, images, shadows and opacity match to within 2 levels of 255. Curved edges are at
most about a quarter of a pixel off. Text sits on the same baselines but uses a different font.
`simrender_material` draws a picture as seen through a bar or another system material, and `scripts/fit-materials.py`
compares it with `test-apps/material-probe`: every material is within 1 level of 255 on average, light and dark.

## How a frame is made

```c
SrLayer *root = sr_layer_create(SR_LAYER_PLAIN);
sr_layer_set_frame(root, sr_rect(0, 0, 402, 874));
SrSurface *screen = sr_surface_create(402, 874, 3);
// each frame:
sr_layer_tick(root, now);                                  // ends animations, runs completions
if (sr_surface_render(screen, root, now, white)) { ... }   // false: nothing changed
sr_surface_write_png(screen, "frame.png");                 // or sr_surface_pixels() for streaming
```

## What the layers above have to do

- **Implicit animations and transactions.** The engine only runs animations it is given.
- **Pixel rounding.** Text sizes are exact. UILabel rounds them up to whole pixels.
- **`setNeedsDisplay`.** Record a new picture and set it on the layer.
- **Layer edges.** UIKit leaves the edges of rotated square-cornered layers jagged; set `SR_EDGE_ANTIALIASING` to 0 for
  that. SwiftUI smooths them, which is the default here.
- **Resizable images.** UIKit tiles the middle by default: set `SR_CONTENTS_TILED` along with `SR_CONTENTS_CENTER`.
- **Bars, menus and sheets.** Use `sr_context_fill_material` or the `SR_MATERIAL` layer property with
  `sr_material_system(kind, dark)`. They need the scene below on the same canvas, so fade them with their own opacity rather
  than inside a group.
- **Corner shape.** In Apple's screenshots (iOS 18.0 and 27.2), a view with only `layer.cornerRadius` set does not have
  circular corners. Use `SR_CORNER_UIKIT` for it. SwiftUI's `.circular`, and a layer whose `cornerCurve` is
  set to `.circular` explicitly, draw true circles (`SR_CORNER_CIRCULAR`),
  and `UIBezierPath(roundedRect:cornerRadius:)` is a third shape (`SR_CORNER_BEZIER_PATH`).

## Fonts

Apple's fonts are not included and must not be added. `"system"` is Inter, scaled to San Francisco's capital height, with
San Francisco's line height, and letter spacing per size and weight fitted to `test-apps/reference-data/system-font-widths.json`
(12 sizes from 11 to 48 pt, 4 weights, 7 strings). Over that set widths are off by 0.6% on average and 2.1% at most, so a
line can still wrap differently from iOS when it only just fits. `scripts/fit-font-widths.py` redoes the fit.

Fonts are looked up in `/usr/share/fonts`, or in the directories in `SIMRENDER_FONT_PATH` (separated by colons).
Apps add their own with `sr_fonts_register_*`.

## Known gaps

- One paragraph style per layout: no indents or tab stops, and no breaking by character.
- An underline and a strikethrough on the same run share one style and colour.
- `plusDarker` blending is approximated.
- Colour is sRGB only; Display P3 has to be converted first.
- No SF Symbols replacement, no emitter, replicator or 3D transform layers.
- CPU rendering only.

## Third-party code

Nothing is vendored. Skia (BSD-3-Clause) is fetched at the commit in `scripts/build-skia.sh`. Linked from Ubuntu:
HarfBuzz (MIT), FreeType (FTL), ICU (Unicode), libpng, libjpeg-turbo, libwebp, zlib and Expat (all permissive).
Inter, JetBrains Mono, Liberation and Noto Color Emoji are under the SIL Open Font License; DejaVu has its own free licence.
