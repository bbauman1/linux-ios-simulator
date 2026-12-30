# Compiled assets

Written by `xcode-build`, read by UIKit (`UIImage(named:)`, `UIColor(named:)`, `NSDataAsset`) and SwiftUI (`Image`, `Color`).

Each app, framework or package resource bundle that has asset catalogs contains one folder, `Assets.simassets`, in place of
Apple's `Assets.car`. It holds `index.json` and a `files` folder. Paths in the index are relative to `Assets.simassets`.
PNG, JPEG and other bitmap files are copied unchanged. PDF and SVG images are drawn as PNG files at 3 pixels per point, so
readers never have to open them. Where the catalog says to preserve vector data, `vector` names the original file.

```json
{
  "version": 1,
  "images": {
    "logo": {
      "rendering": "template",
      "preservesVector": false,
      "renditions": [
        { "file": "files/1f-logo@2x.png", "scale": 2, "traits": {} },
        { "file": "files/2a-logo-dark@2x.png", "scale": 2, "traits": { "luminosity": "dark" } }
      ]
    }
  },
  "colors": {
    "Accent": [
      { "space": "srgb", "components": [0.5, 0.2, 1, 1], "traits": {} },
      { "system": "systemBlueColor", "traits": { "luminosity": "dark" } }
    ]
  },
  "data": { "seed": [{ "file": "files/3c-seed.json", "type": "public.json", "traits": {} }] },
  "textures": { "brush": [{ "levels": [{ "file": "files/4d-brush.png", "level": 0 }], "traits": {} }] },
  "symbols": {},
  "appIcons": {},
  "appIcon": "AppIcon",
  "accentColor": "Accent"
}
```

- Absent keys mean "any" or "not set". Readers must ignore keys that they do not know.
- Names in a folder that provides a namespace include it: `Icons/star`.
- `vector`: beside `file`, the PDF or SVG that it was made from. App icons and symbols keep their source files as `file`.
- `appIcons` also holds Icon Composer files (`AppIcon.icon`), drawn flat as one picture of 1024 pixels.
- `rendering`: `original`, `template` or absent for automatic.
- `symbols`: `file` is the SVG template, and `outline` the same drawing prepared for `symbols/include/simsymbols.h`, which
  draws it when given its path as the name. The outline file has "SYM1", then 27 pairs (small, medium and large, each from ultralight to black) of the
  outline's offset in the file and the width with margins, then the outlines: the left, top, right and bottom edges, the
  number of commands and of coordinates, a zero, the coordinates, and the commands (0 move, 1 line, 2 quad, 3 cubic, 4 close).
  Offsets and widths have 32 bits, commands 8, the rest 16, all little-endian. Lengths are 64ths of a point at a font size of
  100, from the left margin and the baseline, with y down. Fill it with the nonzero rule.
- `renditions`: `scale` is absent for a single-scale file. App icons have `size` in points. Stretchable images have
  `capInsets` (`left`, `right`, `top`, `bottom`, in pixels) and `centerMode`.
- `components`: red, green, blue and alpha. `space` is the name in the catalog, such as `srgb`, `display-p3` or
  `extended-linear-srgb`. The numbers are in that space.
- `system`: the name of a system colour, given instead of components.
- `textures`: texture sets and cube texture sets, read by MTKTextureLoader. An entry is one picture with its `levels` (0 is the
  full size, 1 half of it). `mipmaps` says which smaller copies are made from the full size: `all` (also when absent), `fixed`
  (up to the largest level given) or `none`. `face` is the side of a cube, from `x+` to `z-`. `format`, `interpretation` and
  `origin` are the catalog's words.
- `traits`: `idiom` (`iphone`, `ipad`), `luminosity` (`dark`, `light`), `highContrast`, `gamut`, `widthClass`, `heightClass`,
  `direction`, `locale`, `subtype`.

To choose a variant, drop those with a trait that contradicts the environment, prefer the one that matches the most traits,
then the scale nearest to the screen's from above.
