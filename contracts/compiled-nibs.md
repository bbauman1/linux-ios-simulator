# Compiled storyboards and XIBs

Written by `xcode-build`, read by UIKit in `uikit/src/SIMNib.m`.

- `Main.storyboard` becomes `Main.storyboardc/storyboard.json`.
- `Cell.xib` becomes `Cell.nib`, which is a JSON file.
- Both stay in the `.lproj` folder of the original, usually `Base.lproj`. Look there after the user's language.

## Documents

A nib has `version`, `objects` (top-level objects, in order) and `placeholders` (by id). A placeholder has `kind`: `owner`,
`firstResponder`, `exit` or `external`. External ones have an `identifier`, and the owner has its connections.

A storyboard has `version`, `initial` (id of a controller), `identifiers` (storyboard identifier to controller id) and `scenes`.
Each scene has `controller` (id), `objects` and `placeholders`. A controller of the class `UIStoryboardReference` stands for
`referencedIdentifier`, or the initial controller, of the storyboard called `storyboardName`.

## Objects

| Key | Meaning |
| --- | --- |
| `id` | What other objects refer to |
| `class`, `customClass`, `customModule` | UIKit's class, and the app's. Swift classes are `customModule.customClass` |
| `create` | Values needed when the object is made: `buttonType`, table and cell `style`, `systemItem`, `blurEffectStyle`, `vibrancyEffectStyle`, a window's `resizesToFullScreen`, and the `nibName` of a controller whose view is in another file |
| `properties` | Set through key paths. Apply in alphabetical order, so that a slider gets its limits before its value |
| `subviews`, `arrangedSubviews` | Objects. One with `existing` configures the view that the cell has under that name |
| `priorities` | `horizontalHugging`, `verticalHugging`, `horizontalResistance`, `verticalResistance` |
| `constraints` | `first` and `second` have an `item` id and an `attribute`. Defaults: `relation` 0, `multiplier` 1, `constant` 0, `priority` 1000 |
| `guides` | Name of a layout guide, such as `safeAreaLayoutGuide`, to its id |
| `variations` | Changes for size classes, below |
| `runtimeAttributes` | User-defined attributes: `keyPath` and `value`. Set them after the properties and before the outlets |
| `outlets`, `outletCollections`, `actions`, `segues` | Connections. `events` is a `UIControlEvents` mask; the destination of an action may be a placeholder |
| `states` | For buttons: `state` and the values to set for it |
| `prototypes`, `sections`, `segments`, `reuseIdentifier`, `rowHeight` | For tables, collections and segmented controls |

Enums are UIKit's raw values. In a variation, `widthClass` and `heightClass` say when it applies, and with neither it always does.
It can have `properties`, `removeSubviews`, `removeConstraints`, `addSubviews` and `addConstraints` (ids). Apply the least specific
first. Constraints have variations too, with `constant` and `priority`.

## Values

Numbers, booleans, strings and null are themselves. Everything else is an object with one of these keys:

| Key | Value |
| --- | --- |
| `string`, `key` | Text to translate: `key` is its name in the `.strings` file that has the storyboard's name |
| `color` | Red, green, blue and alpha. `space` is `display-p3`, or absent for sRGB |
| `systemColor`, `namedColor` | A name, and a `fallback` color |
| `font` | `textStyle`, or `name` and `size`, or `size`, `weight` and `italic` for the system font |
| `image` | A name. `system` is true for symbols |
| `textAttributes` | `foregroundColor` and `font`, for the titles of bars |
| `date`, `locale`, `timeZone` | Seconds since 2001, and the names of the other two |
| `rect`, `size`, `point` | Arrays of numbers |
| `insets`, `directionalInsets` | Top, left or leading, bottom, right or trailing |
| `object` | An object to make |
| `configure` | An object's description, to apply to the one that is already there, such as `navigationItem` or `contentView` |
| `attributedString` | Fragments: `string` and attributes such as `NSFont` |
| `paragraphStyle`, `symbolConfiguration`, `buttonConfiguration`, `listContentConfiguration` | Settings by name |

Two properties have special text values: `spacing` can be `system` and `estimatedItemSize` can be `automatic`.
Ignore keys that you do not know.
