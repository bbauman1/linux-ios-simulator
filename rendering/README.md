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
  fonts-inter fonts-jetbrains-mono fonts-liberation fonts-dejavu-core fonts-noto-color-emoji \
  fonts-noto-core fonts-noto-cjk
scripts/build-skia.sh           # once, and when it changes; fetches a pinned Skia from GitHub and builds the parts needed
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
// Or on the engine's own thread, while the app prepares the next frame:
if (sr_surface_render_start(screen, root, now, white, done, user)) { ... }  // calls done(user) when the pixels are there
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
  `sr_material_system(kind, dark)`; `SR_MATERIAL_SIDEBAR` is an iPad's sidebar on iOS 26 and later. They need the scene below on the same canvas, so fade them with their own opacity rather
  than inside a group.
- **Corner shape.** In Apple's screenshots (iOS 18.0 and 27.2), a view with only `layer.cornerRadius` set does not have
  circular corners. Use `SR_CORNER_UIKIT` for it. SwiftUI's `.circular`, and a layer whose `cornerCurve` is
  set to `.circular` explicitly, draw true circles (`SR_CORNER_CIRCULAR`),
  and `UIBezierPath(roundedRect:cornerRadius:)` is a third shape (`SR_CORNER_BEZIER_PATH`).

## Liquid Glass

Set `SR_GLASS` on a layer to draw iOS 26 and later's glass over whatever is behind it, with its lens, rim light, outline and
shadow. Nothing else is needed on that layer; contents and sublayers go on top.

| iOS | Here |
|---|---|
| `UIGlassEffect(style: .regular)`, `.glassEffect(.regular)`, bars, buttons, search fields | `SR_GLASS_REGULAR` |
| `.clear` | `SR_GLASS_CLEAR` |
| Alerts, menus, sheets, popovers | `SR_GLASS_FROSTED` |
| Behind the keys of the on-screen keyboard | `SR_GLASS_KEYBOARD` |
| A sheet's rounder bottom corners | `SR_GLASS_BOTTOM_RADIUS` |
| A popover's arrow | `SR_GLASS_ARROW` |
| What the selected tab turns into under a finger | `SR_GLASS_LENS` |
| Right below what lies in that lens, with the same shape, so that it stretches to the rim | `SR_GLASS_LENS_BELOW` |
| `tintColor`, `.tint()` | `SR_GLASS_TINT` |
| Dark appearance | `SR_GLASS_DARK` |
| `UIGlassContainerEffect`, `GlassEffectContainer(spacing:)` | `SR_GLASS_SPACING` on the layer around the pieces |

Code that draws into an `SrContext` instead of layers calls `sr_context_fill_glass`, with a cache object it keeps for each
piece of glass.

In SwiftUI the light along the edge lies over whatever fills the glass, in UIKit below it. For the first, draw the glass with
`SR_GLASS_WITHOUT_LIGHT` in `SrGlassStyle.light`, then the contents, then the same shapes with `SR_GLASS_ONLY_LIGHT`.

Coloured labels on glass, and the capsule that marks the selected tab, let the light behind through. Draw them with
`SR_BLEND_GLASS_TINT_LIGHT`, `SR_BLEND_GLASS_FILL_LIGHT` or their dark counterparts, as a layer's `SR_BLEND_MODE` or in a context.
On iOS 27.2 the system's own colours, such as system red, change like coloured labels wherever they lie on glass, and an app's own
colours don't. `SR_BACKGROUND_BLEND_MODE` does that to a layer's background without its sublayers.

iOS switches small glass between light and dark to suit what is behind it. `sr_layer_glass_luminance` gives that
brightness as of the last frame; UIKit and SwiftUI decide when to switch, and animate it.

`simrender_glass` draws glass over a PNG, and `scripts/compare-glass.py` compares it with the iOS 27.2 captures in
`test-apps/glass-probe`: colours inside the glass are off by 2.5 levels of 255 on average, and by 6.8 for the worst piece.

`simrender_glass --time` gives the speed. For a full iPhone 17 screen with the content behind the glass scrolling, on a
4-core 2.8 GHz cloud machine without a GPU (the frame itself takes 0.8 ms; "all cores" adds up what each of them worked;
everything can take a quarter longer from run to run):

| | Added per frame | All cores |
|---|---|---|
| Tab bar, plain `SR_BACKDROP_BLUR_RADIUS` for comparison | 4.1 ms | 4.3 ms |
| Tab bar, glass | 0.8 ms | 1.9 ms |
| Alert, 300 x 170 points | 1.0 ms | 2.7 ms |
| Six pieces: tab bar, search field, buttons | 3.2 ms | 5.9 ms |
| Tab bar, changing size every frame | 1.2 ms | 3.1 ms |
| Tab bar, nothing behind it moves | 0.2 ms | 0.6 ms |
| Tab bar with the lens being dragged | 2.7 ms | 6.5 ms |
| Sheet, 386 x 420 points | 1.8 ms | 5.0 ms |
| Sheet, changing height every frame | 2.9 ms | 7.9 ms |
| On-screen keyboard, 402 x 328 points | 1.9 ms | 5.6 ms |
| Blur under a title bar, 402 x 116 points | 1.1 ms | 3.0 ms |

A whole frame of a real app, `test-apps/06-store-swiftui`, takes 17 ms while its photos scroll behind a glass tab bar and a
blurred navigation bar, or 15 ms with the iOS 18 bars: 4 ms for views and layout, 10 to 12 for drawing and 1.6 to read the
pixels. To repeat it, run `swiftui/scripts/run-app.sh` with `CONFIGURATION=release SIM_FRAME_TIMES=200`. With
`SIMRENDER_TRACE=16` in an app's environment, every frame that takes 16 ms or more to draw prints what its time went to. An image that is
drawn at the same size again comes from a scaled copy; the copies take at most 64 MB.

The lens is clear in the middle, bends what is near its rim and splits its colours there. It was fitted by eye and by
number to `test-apps/06-store-uikit/reference/iphone17-ios27.2/tab-drag-light.mp4`, so only over that one page.

Not there yet: the stronger shadow over text, and glass on
rotated layers (a plain translucent fill). The neck between merging shapes is slightly thicker than Apple's.

## Fonts

Apple's fonts are not included and must not be added. `"system"` is Inter, scaled to San Francisco's capital height, with
San Francisco's line height, and widths fitted as described under "Text widths".

Letters Inter lacks come from the Noto fonts, sized, spaced and placed to match UIKit's in `test-apps/text-probe`.
`scripts/compare-text.py` compares lines, sizes and pictures; `scripts/fit-scripts.py` works out the table.

Fonts are looked up in `/usr/share/fonts`, or in the directories in `SIMRENDER_FONT_PATH` (separated by colons).
Apps add their own with `sr_fonts_register_*`.

Ubuntu's Chinese, Japanese and Korean fonts have a regular and a bold weight. The build downloads the variable font with the
others (Noto Sans CJK, 33 MB, from a pinned commit) into its own folder; without it those two stand in for every weight.

## Hyphenation

`sr_text_set_hyphenation` works like `NSParagraphStyle.hyphenationFactor`, and soft hyphens always work. The patterns are read
from `/usr/share/hyphen`: install `hyphen-en-us` for English, or another `hyphen-*` package and call `sr_fonts_set_language`.
Only files in UTF-8 are read, and rules that change a word's spelling are ignored.

## Text widths

The system font is Inter, with its letter widths and spacing adjusted so that whole strings come out as wide as iOS makes
them. `scripts/fit-font-widths.py` works the adjustments out from string widths in `test-apps/reference-data`. No Apple font
or glyph data is used. The average error is 0.31%, or about 0.4 to 0.5% on strings that were not part of the fit, and 2.3% at most, so a line that
only just fits can still wrap differently.
The adjusted copy of Inter exists only in memory; asking for "Inter" gives the original.

`"system-rounded"` is Inter with rounded stroke ends. `scripts/make-rounded-fonts.py` makes those files, which are kept in `fonts/`,
and `scripts/fit-font-widths.py` fits their widths to `test-apps/reference-data/system-font-widths-rounded.json` in the same way.

## Glyphs of a layout

`sr_text_layout_visit_glyphs` hands out each line's glyphs with their font, places, widths and characters, for code that
draws or measures them itself. Core Text (`uikit/src/CoreText.m`) is built on it. `sr_text_break_flags` tells where lines
and characters may begin.

## Picker wheels

`sr_wheel_row` gives the transform, position and brightness of one row of a picker wheel, and `sr_wheel_rows_at` turns a tap
back into a row. The drum was fitted to iOS 18.0's wheels, 216 and 172 points high, in `test-apps/10-calendar-uikit`; other heights
are in between or extended from those. iOS cuts rows at the edges of the band while they move through it; that is up to the caller.

## Known gaps

- Chinese text can break a character earlier than Apple's before a quotation mark. The last line of justified
  Arabic or Hebrew sits at the right, where UIKit's sits at the left in an English app.
- An underline and a strikethrough on the same run share one style and colour.
- `plusDarker` blending is approximated.
- Colour is sRGB only; Display P3 has to be converted first.
- No emitter, replicator or 3D transform layers.
- CPU rendering only.

## Third-party code

Nothing is vendored. Skia (BSD-3-Clause) is fetched at the commit in `scripts/build-skia.sh`. Linked from Ubuntu:
HarfBuzz (MIT), FreeType (FTL), ICU (Unicode), libpng, libjpeg-turbo, libwebp, zlib and Expat (all permissive). libheif and libde265 (LGPL) read HEIC and AVIF pictures. They are loaded when the first
one is opened, and aren't needed to build: `apt install libheif1 libheif-plugin-libde265 libheif-plugin-aomdec libheif-plugin-x265 libheif-plugin-aomenc`.
Inter, JetBrains Mono, Liberation, Noto and Noto Color Emoji are under the SIL Open Font License; DejaVu has its own free licence.
The English hyphenation patterns, read when an app runs, are GPL-2+, LGPL-2.1+ or MPL-1.1+.
