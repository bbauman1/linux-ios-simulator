# SimSymbols

Open icons for the SF Symbols names that apps already use. `Image(systemName: "star.fill")` finds a solid star, drawn by
someone other than Apple.

- 2,030 names are listed in [`data/icons.tsv`](data/icons.tsv), each with its artwork and licence.
- `<name>.circle`, `.square`, `.rectangle`, `.rectangle.portrait`, `.app` and their `.fill` are made on demand for every
  listed name, and for `a` to `z` and `0` to `50`.
- One name, `bonjour`, is a stand-in: a related picture, because the real one is a company mark. Lookup reports stand-ins as `SIM_SYMBOL_STAND_IN`.
- Any other name gives a dashed box with a question mark, and `SIM_SYMBOL_MISSING`.

## Using it

[`include/simsymbols.h`](include/simsymbols.h) is plain C with no dependencies; its comments are the reference.
[`include/simsymbols_simrender.h`](include/simsymbols_simrender.h) draws with the renderer.

```c
SimSymbol symbol;
if (sim_symbol_lookup("heart.fill", 17, 4, SIM_SYMBOL_MEDIUM, &symbol) == SIM_SYMBOL_MISSING) { /* log the name */ }
// symbol.width, .height and .baseline are for layout. Then, with a context whose origin is the image's top-left:
sim_symbol_draw(context, &symbol, &tint, 1);
```

Outlines are vectors and take any colour, so draw them at the final size instead of scaling a bitmap.
`sim_symbols_set_ios_version` chooses the iOS to imitate. Before iOS 26, images of the default weight and scale are slightly lower. Since then
a variable value fills circles, hearts and thermometers evenly instead of in steps: circles clockwise from the top, hearts from the right
side, thermometers from the bulb. `scripts/measure-fill.swift` measured where the filling is at a few values.

Many icons have two layers, for palette and hierarchical colours: a badge, slash or mark in front, and the rest. The mark on a solid
icon (`exclamationmark.triangle.fill`) is a layer too, and shows as a hole when one colour is used. `sim_symbol_layer_level` tells
which palette colour a layer takes. The generator splits a drawing where the front part has about the share of the ink that was
measured on iOS (`data/layers.json`), and `WHOLE` in it lists the exceptions. `PICKED` lists
layers chosen by hand. It also marks screens and faces: iOS fills those with a pale colour, but only when an icon has more than one
(`iphone`, `tv`, `face.smiling`).
For multicolour icons `SIM_SYMBOL_BADGE_SIGN` gives the sign on a badge by itself, to fill with white.

For `Image(systemName: "wifi", variableValue: 0.5)` call `sim_symbol_set_value(&symbol, 0.5)` after the lookup. `sim_symbol_draw`
then draws the parts that are off at 30% opacity. Without it, visit them with `sim_symbol_visit_off`. How many steps each name has, and
the 30%, were measured on iOS 27.2 with `scripts/measure-layers.swift`; which parts belong to a step is our choice (`VARIABLE` in `scripts/generate.py`).

## Sizes

An app's layout depends on the size of Apple's images, so those sizes were measured on iOS 27.2 with `scripts/measure.swift`
(`data/measurements.json`: numbers only, no artwork). Each icon is fitted into the size measured for its name; names not
measured get an estimate. Other weights, scales and point sizes follow a formula that is off by 0.2 points on average over 270 measured cases (12 to 100 pt).

`sim_symbol_layout` gives the alignment insets and the drawn rectangle. SwiftUI lays an icon out at
`(width - left - right) x height`, which matched all measured names. When new measurements replace the file, keep the old
`missing` names in it: `measure.swift` only checks names that are listed.
Results are not rounded; Apple's are whole pixels, and rounding to the nearest pixel comes closest.

## Style

- Lines are equally thick in every icon of the same size and weight, however much the icon was scaled to fit. The generator
  redraws each icon with the stroke that comes out right, for all nine weights (`STROKES` in `scripts/generate.py`). Icons shrunk with `at=` are the exception: their lines get thinner.
- Line ends are round, and frames have soft corners. Marks inside a circle or square are as thick as its outline.
- Overlapping parts are separated by a gap. A slash has its gap on one side.
- Small details stay thinner than the rest at heavy weights, so that they don't run together.

## Symbol effects

`src/effects.c` says how each part of an icon moves at a point in time: bounce, wiggle, rotate, breathe, pulse, variable colour, scale,
appear, disappear, draw on and off, and one icon replacing another. Its timing was measured from recordings of
`test-apps/25-effects-*` on iOS 18.0 and 27.2. Per frame, call `sim_symbol_rest`, then `sim_symbol_effect_at` for each running effect
(they add up), then `sim_symbol_draw_moving` or `sim_symbol_visit_moving`. `effect_sheet out.png 1 once:0` draws
an effect as a strip, for checking by eye (`tests/effect_sheet.c`).

## Build and test (Ubuntu 24.04)

```sh
cmake -G Ninja -S . -B build/cmake -DCMAKE_C_COMPILER=clang
ninja -C build/cmake && ctest --test-dir build/cmake --output-on-failure
```

Add `-DSIMRENDER_INCLUDE=<folder with simrender.h> -DSIMRENDER_LIBRARY=<libsimrender.so>` to build `contact_sheet`, which
draws icons to a PNG for checking by eye.

## Adding or changing an icon

Edit [`data/symbols.txt`](data/symbols.txt); its first lines explain the format. Then:

```sh
python3 -m venv build/venv && build/venv/bin/pip install -r scripts/requirements.txt
scripts/fetch-phosphor.sh && build/venv/bin/python scripts/generate.py
```

This rewrites `data/symbols.bin` (built into the library) and `data/icons.tsv`. Both are committed, so other parts of the
project need neither Python nor a download.

## Where the artwork comes from

- [Phosphor Icons](https://github.com/phosphor-icons/core) 2.1.1, MIT, [licence text](licenses/phosphor-icons-MIT.txt).
  It has thin, light, regular and bold outlines and solid versions, close to how SF Symbols is organised.
- Our own drawings: the most used icons in [`scripts/soft_icons.py`](scripts/soft_icons.py), and letters, digits,
  badges and things Phosphor lacks in [`scripts/own_icons.py`](scripts/own_icons.py).
- Combinations of the two (slashes, badges, a mark inside a bubble), made by `scripts/generate.py`.

Rules: do not copy, trace or convert Apple's artwork, or the glyphs of the SF Pro font. Do not take icons from sets that
redraw SF Symbols, such as Framework7 Icons, whatever their licence. Names are used only to look icons up.
Company logos (`apple.logo` and so on) are left out and show the missing icon.

## Known gaps

- The drawings differ from Apple's on purpose. Style and size are close, details are not.
- Solid icons without inner lines look the same at every weight.
- About 920 of the 1,009 names with several palette layers on iOS have them here. The colours of multicolour icons are up to the caller.
- Variable values do nothing for `ellipsis.bubble.fill` and two like it, and for a few charts. `rainbow`, `humidity`,
  `wand.and.rays` and five others have fewer steps than on iOS.
- Sizes and colours follow iOS 27.2. For iOS 18 only the general rules are there (see `sim_symbols_set_ios_version`): about 25 icons
  that Apple redrew in between, such as `gear` and `hammer`, keep their newer size.
- No mirroring for right-to-left languages.
- In effects that draw a symbol, bent arrows such as `arrow.uturn.left` and crossed shapes such as `plus` are uncovered by a straight cut
  instead of following the pen, and Apple's parts of a symbol are sometimes other ones than ours.
- Names were checked against iOS 27.2, including shapes such as `carrot.circle`, which iOS lacks. Those count as missing here too.
  Names that only other iOS versions have are not covered.
