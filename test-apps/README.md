# Test apps

Small iOS apps in UIKit and SwiftUI pairs. Each pair shows the same content, so the two can be compared.
Every app folder holds the source, a real `.xcodeproj`, a `flow.json` interaction script, and `reference/` output from
Apple's iOS Simulator.

| Level | Apps | What they exercise |
| --- | --- | --- |
| 1 | `01-hello-uikit`, `01-hello-swiftui` | One screen: shape, text, button, state. Closures and frames only; no `@objc`, `#selector`, Auto Layout or SF Symbols |
| 2 | `02-canvas-uikit`, `02-canvas-swiftui` | One page per launch argument `-page`: `shapes`, `paths`, `gradients`, `transforms`, `images`, `text`. Same cell positions in both apps |
| 3 | `03-contacts-uikit`, `03-contacts-swiftui` | Sectioned list, search, push navigation, swipe to delete, Auto Layout detail screen, first use of `#selector` |
| 4 | `04-settings-uikit`, `04-settings-swiftui` | Grouped form with text field, switch, slider, stepper, segments, menu, date picker, progress, alert, large text |
| 5 | `05-tasks-uikit`, `05-tasks-swiftui` | Modal editor, delegate, diffable data source, filter, empty state, JSON saved to Documents and read back after relaunch |
| 6 | `06-store-uikit`, `06-store-swiftui` | Tabs with badge, carousel and grid, async loading, bundled JSON, image assets, currency formatting, Combine or Observation |
| 7 | `07-mixed-uikit`, `07-mixed-swiftui` | SwiftUI inside UIKit (`UIHostingController`) and UIKit inside SwiftUI (`UIViewRepresentable`), sharing state |
| 8 | `08-motion-uikit`, `08-motion-swiftui` | `-page curves`: linear, ease and spring timing. `-page transitions`: views fading, scaling, sliding, turning; a card that grows; a changing number. SwiftUI only: `-page steps`: phases, keyframes, delayed and redirected animations; `-page phases -lane ease`: one phase animator alone; `-page matched`: views that take each other's place; `-page scrolled -row 2.25`: scroll transitions |
| 9 | `09-menus-uikit`, `09-menus-swiftui` | Pull-down menu with sections, submenu, disabled and destructive items; pop-up button; context menu with preview; bar button menu. Clips of each opening and closing |
| 10 | `10-calendar-uikit`, `10-calendar-swiftui` | `-page inline`, `compact`, `wheels` or `multiple`: date pickers and multi-date calendars. Dates are fixed in 2025, so today never shows |
| 11 | `11-sheets-uikit`, `11-sheets-swiftui` | Sheet, sheet with three heights, full screen cover, alert, alert with a text field, action sheet, popover; closing by button and by dragging |
| 12 | `12-text-uikit`, `12-text-swiftui` | Name, email, password and number keyboards, Return moving to the next field, a Done bar above the keyboard, text selection and edit menu, an editor that grows |
| 13 | `13-grids-uikit`, `13-grids-swiftui` | `-page sections`: cards that snap sideways, grids, badges, pinned headers. `-page waterfall`: a custom layout. `-page outline`: a list with folders that open and close |
| 14 | `14-glass-uikit`, `14-glass-swiftui` | iOS 27.2 only. `-page controls`: glass buttons and standard controls. `-page merge`: glass shapes that flow apart. `-page bars`: search tab, accessory, tab bar that shrinks on scroll, grouped bar buttons. In `bars-expanded` a tap on the small Home button has brought the tab bar back; scrolling up did not always do so. `-page search`: search in an ordinary tab and in a search tab. `-page find`: search without a tab bar. `-page expand`: a search tab whose field belongs to the whole tab view (SwiftUI) or that starts the search itself (UIKit). In UIKit the field in a tab shows only after pulling down, as in `search-tab-field`. `-page toolbar`: a bar at the bottom whose items change, in `toolbar-animated` inside `withAnimation` (SwiftUI only). `-page flip`: glass over a flat gray that gets darker and then brighter with each tap, to show where glass turns dark and back; `flip-40-up` is on the way back. `-page turned`: turned, tilted, scaled and faded glass. `-page faded`: glass and buttons at four opacities. `-page accent -accent orange`: tints and controls in another accent (also green, pink, yellow). `-page press`: interactive glass on flat gray, with a finger held on each piece (`press-hold`) or moving away from it (`press-move`). `-page own-views`: an app's own views as bar items (UIKit only). `-page filled`: glass whose content fills it with a material or a color. `-page solid`: solid colors on glass, over a dark and a light half. `-page tinted`: see-through tints, over a green and a gray half. `-page glass-menus`: menus whose button is part of a bar, a card or a panel of glass (SwiftUI only). `-page sheet-colors`: the system's colors on glass, in a popover and on a medium sheet, and `-page menu-places`: menus from buttons at the sides and at the bottom (both SwiftUI only). `find-keyboard` and `expand-keyboard` need the on-screen keyboard, which typing in an earlier scenario hides, so capture them by themselves with `--shot`; the others need it hidden. In `-page expand` a tap turns the tab bar into a search field. SwiftUI does that only with `.tabViewSearchActivation(.searchTabSelection)` after `.searchable` |
| 15 | `15-charts-swiftui` | Swift Charts, `-page 0` to `4`: bars, lines, stacked and grouped bars, sectors, areas, a rule with a note, points, sideways scrolling, selection by touch, a grid of colors, months, percent labels. No UIKit pair, because Swift Charts is SwiftUI only. Captured on iOS 18.0 and 27.2 in a US time zone, where March 10, 2024 has 23 hours, so that day's marks are a little narrower |
| 16 | `16-controls-swiftui` | What the other apps leave out, one `-page` each: `gauges`, `groups` (control groups, color well), `bar`, `bar-single`, `bar-group` and `bar-status` (toolbars at the bottom), `title-menu`, `suggestions` (under a search field). SwiftUI only |
| 17 | `17-notices-uikit` | `-page banner`: a local notification shown over its own app, after the system's permission question. The system draws the banner, so it is in the picture but not in the accessibility tree. `-page prompt` and `prompt-large`: a line of text above the title in the bar (`navigationItem.prompt`). UIKit only, captured on iOS 18.0 |
| 18 | `18-details-swiftui` | Small rules measured one by one, one `-page` each: `wrap` and `wrap-widths` (when a last line gets a second word), `shadows`, `symbols` and `symbols-large` (the room symbols take), `palette`, `disabled`, `apple-buttons` (Sign in with Apple), and content under bars: `inset`, `edge-bar`, `edge-hard`, `edge-top` (the last three need iOS 26). SwiftUI only |
| 19 | `19-states-uikit` | Looks and states that the other apps leave out, one `-page` each: `editing`, `editing-grouped` and `select` (tables being edited), `index` (letters at the edge), `drag` (picking up a row), `refresh`, `refresh-title`, `refresh-40` and `refresh-80` (pull to refresh; the numbers hold the list that many points down), `dots` (page controls), `search` and `tokens`, `empty`, `empty-buttons`, `loading` and `no-results` (pages with nothing on them), `lists` (bullets and numbers in a text view), `controls` (progress, spinners, disabled controls). UIKit only, made for iOS 18.0 |
| 21 | `21-metal-uikit` | Metal, one `-page` each: `cube` (an `MTKView` with textures, light and depth), `layer` (a `CAMetalLayer` of the app's own), `compute` (a kernel fills a texture), `particles` (points that add up). `-time 1.5` stops the clock |
| 22 | `22-metal-swiftui` | Metal inside SwiftUI: `-page waves` (an `MTKView` that follows a slider and a switch, and a color effect from the same shader file) and `ring` (a see-through view that draws only when asked) |
| 23 | `23-metal4-uikit` | A small game that draws and computes with Metal 4 only: argument tables, command allocators, `MTL4Compiler`, barriers. It plays itself until a finger moves the paddle; `-time 12` stops after that many seconds. Needs iOS 26. No reference pictures, because Apple's simulator has no Metal 4 |
| 24 | `24-pad-swiftui`, `24-pad-uikit` | iPad only, one `-page` each: split views with two and three columns, tabs at the top and in a sidebar, sheets of every size, popovers, an inspector, margins, lists, forms and wide bars. The small gray lines say how large each column or card is, what of it is covered and its size classes, so the numbers are in the trees too. The top left button is tapped by position, because its label differs |
| 25 | `25-effects-uikit`, `25-effects-swiftui` | Symbol effects, twelve per `-page`: `once` (bounce, wiggle, rotate, breathe, pulse), `loop` (variable color, scale, repeats), `change` (one symbol replacing another, appearing, disappearing) and `draw` (symbols drawn like a line, iOS 26). The bar at the top turns black when the effects start |
| 26 | `26-saving-uikit`, `26-saving-swiftui` | Settings and a file that must survive stopping: changed just before the app is stopped, and saved as it enters the background. No Apple screenshots; the script fails if something is lost |
| 27 | `27-parts-uikit` | Questions from an app built with tapsim, one `-page` each: `blur` (effect views sized by what is in them), `list`, `list-grouped` and `list-plain` (lists with headers and footers from a section provider), `paging` (cards that scroll sideways), `menus` (small and medium elements, a palette), `buttons` (close buttons), `title` (a title view sized by its content), `fields` (empty fields from right to left). UIKit only, made for iOS 18.0 |
| 28 | `28-space-charts-swiftui` | Charts in space, new in iOS 26. `-page 0`: points with nothing chosen, and the named poses as numbers; `1`, `2`: surfaces in one color, by height, by direction and with a gradient; `3`: colors by name, axis names, cubes; `4`: the four symbols; `5`: rules and a rectangle. `-pose front`, `back`, `left`, `right`, `top` or `bottom` turns them. The way to compare: the same pages in `reference/`, and `turning-light.mp4` for a finger. The rectangle of page `5` is ours: Apple shows hardly anything of it. |
| 29 | `29-used-swiftui` | What 140 open source apps call most and no other test app uses, one `-page` each: row colors, insets and lines, sections, gestures and which of them wins, scrolling by code, color filters, empty states, placeholders, text editors, links, symbol variants, older navigation bar calls, bar colors, sheets, questions, menus, and the order of changes. Pages with a `log` text say there what happened, so compare that text in the tree first. The four `scroll-keyboard` scenarios need the on-screen keyboard. SwiftUI only |
| 30 | `30-core-swiftui` | What SwiftUI does inside, written on the page as text: `-page places` for frames and anchors in moved and scaled views, `updates` for which views run again, `identity` for which keep their state, `scaled` for sizes that follow the text size, `nested` for buttons inside other controls, `wrapped` for the sizes of UIKit views |
| 31 | `31-common-swiftui` | Calls that many open source apps use, one subject per `-page`: `shapes` (gradients, borders, enlarged pixels, masks), `styles` (labels, progress, groups), `toggles`, `access` (what accessibility calls do to the tree), `grouped`, `columns` (a form in columns), `legacy` (the calls of the first years), `title-menu`, `events` (which code runs when, written on the page), `pager`, `moved` (places reported by moved views), `blurs` (opaque blurs, options of canvas filters), `widths` (the system font narrow and wide, with the width of each letter) and `springs` (springs that start with a speed, as numbers) |
| 32 | `32-fold-uikit`, `32-fold-swiftui` | The folding iPhone of iOS 27.1, one `-page` each: sizes and margins as text (`areas`, `areas-title`, `areas-large`), `hinge` (each change as a line), buttons at the side (`bar-1` to `bar-12`, `bar-kinds`, `bar-bottom`, `tabs-3`, `tabs-6`), what opens over the fold (`sheet`, `cover`, `alert`, `dialog`, `popover`, `menu`), split views and arrangements. `scripts/capture.py --duo` runs `flow-duo.json`. No Apple pictures yet |

Swift code avoids syntax newer than Swift 6.3. Apps from level 3 on use SF Symbols by name; Linux needs its own stand-ins.

## Reference output

`<app>/reference/<device>/<shot>-<light|dark>.png` is the screenshot. The `.json` beside it, on one line (`python3 -m json.tool <file>` shows it indented), is the accessibility tree in the
shared format (contract 6 in `docs/plan.md`): `role`, `label`, `identifier`, `value`, `frame` [x, y, w, h] in screen points,
`children`, plus `enabled: false` when disabled. `device.json` records the device, iOS build, Xcode build and fixed settings.

`reference-data/system-font-widths.json` holds measured text widths for Apple's system font, from `scripts/measure_fonts.sh`.
`reference-data/system-font-widths-interface.json` does the same on iOS 18.0 for the strings in `interface-strings.txt`, plus some
monospaced digits (`"design": "monospacedDigit"`), from `scripts/measure_interface_fonts.sh`.
`reference-data/foundation-probe.json` is what Apple's Foundation on macOS 27.2.1 returns for durations, relative dates, units, names,
links, undo and Markdown, from `swift scripts/foundation-probe.swift`. Positional durations with `[.year, .month, .day]`,
`[.year, .weekOfMonth, .day]` or a `DateComponents` value are left out, because Apple raises an exception for them.
`reference-data/build-settings/<app>.json` is what `xcodebuild -showBuildSettings -json` reports for each app (Debug, iOS
Simulator, arm64), from `scripts/dump_build_settings.py`. Personal paths and names are replaced by `$REPO`, `$HOME`, `$TMP`,
`$PATH` and `user`.
`reference-data/symbol-measurements.json` holds measurements of Apple's symbol images on iOS 27.2, from
`symbols/scripts/measure.swift`. It contains no artwork. `symbols` lists width, height, baseline from the bottom and the four
alignment insets of the `UIImage`; `swiftUI` lists width, height and baseline from the top of `Image(systemName:)`.

The devices, two of each kind because iOS 26 and later draw system controls in a different style:

- `iphone17-ios27.2`: 402 x 874 points at 3x
- `iphone16-ios18.0`: 393 x 852 points at 3x
- `ipadpro11-ios27.2` and `ipadpro11-ios18.0`: 834 x 1210 points at 2x, only for apps that ask for `ipad27` and `ipad18` in their `flow.json`

Comparing against Linux output:

- Ignore the home indicator, which the system draws, and what can stand under the clock: a link back to the app that was open before. The status bar counts.
- Text uses Apple's system font, which cannot be shipped on Linux, so compare frames strictly and glyphs loosely.
- Mask the text caret in the `search` shots. It blinks.
- Roles are AXe's names in lower camel case, such as `staticText`, `button` and `genericElement`. The root is `application`.
  AXe reports scroll views as plain groups, so the capture script calls any group with a scroll bar `scrollView`;
  a container whose bars are not exposed stays `group`. The bars themselves are `scrollIndicator`.
- The same design does not give the same pixels in both frameworks. SwiftUI blends gradient colors differently from
  `CAGradientLayer`, and `layer.cornerRadius` corners differ in shape from a SwiftUI `.circular` rounded rectangle.

## Liquid Glass

`glass-probe` is not a test app but a measuring tool: known backdrops with glass shapes on top, on iOS 27.2 only (it needs iOS 26).
`scripts/capture_glass.sh` writes `glass-probe/reference/iphone17-ios27.2/<page>-<glass>-<light|dark>.png` for the pages
`ramp`, `edge`, `lines`, `tiles`, `scene` and `merge` with glass `none`, `regular`, `clear` and `tint`. `none` is the bare backdrop.

- The backdrops do not change between light and dark, and neither does `clear` glass: those pairs are identical files, except
  `tiles-clear`, whose two shots differ by at most 6 of 255 gray levels. The cause is unknown.
- `merge-none` is the same image as `lines-none`, because both pages use the same backdrop.

`06-store-uikit/reference/iphone17-ios27.2/tab-drag-light.mp4` shows the tab bar selection being held for 0.4 seconds and then
dragged from Shop to Cart over 1.5 seconds. The first 6 seconds or so are still. The frame rate varies, so use the frame times.

## Materials

`material-probe` does the same for the blurred materials of iOS 18.0. `scripts/capture_materials.sh` writes
`material-probe/reference/iphone16-ios18.0/<page>-<material>-<light|dark>.png`, and `corners-light.png` for corner shapes.
The home indicator stays faintly visible near the bottom edge, at pixels x 380-800, y 2517-2531; leave it out of any fit.
In dark mode `thick` and `ultraThick` are the same on every page.

`shadow-probe` opens a menu over one flat color, to measure what the menu's shadow and panel do to it on iOS 18.0.
`scripts/capture_shadow.sh` writes `shadow-probe/reference/iphone16-ios18.0/<color>-<light|dark>.png` for each color in
`shadow-probe/colors.txt`. The home indicator is visible here too.

## Text

`shader-probe` is one screen with SwiftUI's shader effects on text and shapes, for iOS 18.0. The last text names a shader that
does not exist, on purpose.

`text-probe` shows right-to-left text, Chinese, Japanese, Korean, emoji, other scripts and paragraph styles on iOS 18.0.
`scripts/capture_text.sh` writes these to `text-probe/reference/iphone16-ios18.0/`:

- `<page>-<part>.png`: screenshots. Files ending in `-ja` ran with Japanese as the app's language.
- `page-<page>.json`: the part and frame of each sample, in points.
- `text-probe.json`: size, line breaks, line widths and baselines of each sample.

`metal-probe` writes down numbers from Metal, Metal Performance Shaders, Core Image, Core Video and Model I/O on iOS 18.0.
`scripts/capture_metal.sh` writes `metal-probe/reference/iphone16-ios18.0/<section>.json`, and names sections that stop the app in
`stopped.txt`. `scripts/compare_metal.py <reference folder> <Documents folder>` compares them with what the app wrote elsewhere.

## Calendars

- `multiple` in SwiftUI opens at the last month of its range (June), not at the selected dates, on both iOS versions.
- `multiple` in UIKit on iOS 18.0 still counts a date in `didDeselectDate`, so the label says 4 with 3 dates selected. iOS 27.2 says 3.

## Motion

Clips (`<name>-light.mp4`) are recorded with `simctl io recordVideo`. Their frame rate varies, so use the frame times.
`08-motion-*` also has exact numbers:

- `curves-0.25s`, `-0.50s` and `-0.75s` show the animation standing still that long after its start (launch argument `-progress`).
  UIKit stops the layer's clock; SwiftUI computes the same positions with `UnitCurve` and `Spring`. The images agree.
- `curves.trace.json` lists `[seconds since the tap, fraction of the distance]` for every frame of the real animation.
- Measured from the UIKit traces, within 0.002: the ease curves are the cubic Beziers (0.42, 0, 1, 1), (0, 0, 0.58, 1) and
  (0.42, 0, 0.58, 1). A spring with `duration` d and `bounce` b is a damped spring with angular frequency 2π/d and damping ratio 1 − b,
  so it is still moving when d has passed. SwiftUI follows the same curves, with coarser frame times.

- `phases-<lane>.trace.json`: on the `plain` lanes a phase animator starts the next phase as soon as the last one has ended. The other lanes rest
  in between, up to twice the phase's duration, because of the page's own animatable modifier that writes the trace.

## Scrolling

`scroll-probe` logs a plain `UIScrollView` on iOS 18.0: every touch, the pan's velocity, the values at release, and
`contentOffset` on every display frame until it stops. `scripts/capture_scroll.sh` makes AXe swipes of 400 points and writes
`scroll-probe/reference/iphone16-ios18.0/<case>-<run>.json`, three runs per case. The `-warm` cases tap once
before the swipe, which makes no clear difference. What the logs show:

- Touches from the first 0.15 seconds or so reach the app together. The pan starts from where the finger is by then, so
  the 0.2, 0.6 and 1.5 second swipes scroll only 100 to 150, 300 and 350 points before release. We don't know the cause.
- The finger rests at the end of an AXe swipe, for about 0.13 seconds in the 0.6 second case. The speed at release is
  still that of the last moves.
- With release speed v in points per second and k = -1000 ln(decelerationRate), the scroll goes on for about (v - 10) / k
  points, as if it stopped at 10 points per second.

## Alignment guides

`alignment-probe` shows whether an explicit alignment guide inside a SwiftUI stack moves the stack's own background and
overlay on iOS 18.0. `scripts/capture_alignment.sh` writes `alignment-probe/reference/iphone16-ios18.0/<case>.png`, and
`<case>-guide.png` and `.txt` with what the stack reports to its parent. The cases are in the Swift file.

- Guides for `VerticalAlignment.center` and `HorizontalAlignment.leading` on a child do not pass up through the stacks: the
  stack reports `nil`, and its background and overlay use its plain center or leading edge (cases A to D).
- A guide for a custom alignment does pass up through the same `HStack` and `VStack`, and moves the overlay (case F).
- A guide directly on the view that has the overlay moves it (case E).

## Shaders

`shader-probe` draws SwiftUI's shader effects and shader fills on iOS 18.0. `scripts/capture_shader.sh` writes
`shader-probe/reference/iphone16-ios18.0/shaders-<light|dark>.png`. A `colorEffect` whose shader doesn't exist leaves the
text "Missing" as it is.

## Paths

`path-probe` records the points of paths that Core Graphics, UIKit and SwiftUI make on iOS 18.0, also trimmed ones. They decide
how dashes fall and what a progress ring shows. `scripts/capture_path.sh` writes
`path-probe/reference/iphone16-ios18.0/path-probe.json`.

## Right to left

`scripts/capture.py --rtl` runs the same flows mirrored, with the launch arguments `-AppleTextDirection YES
-NSForceRightToLeftWritingDirection YES`. The texts stay English. It writes `<app>/reference/<device>-rtl`, in light
appearance and without clips. Fixed positions in `flow.json` are mirrored too.
In `03-contacts-swiftui` the mirrored full swipe stops at the Delete button instead of deleting the row.

## On its side

`scripts/capture.py --landscape` runs the apps that have a `flow-landscape.json`. Turn the simulator on its side first
(Device > Rotate Left) and back afterwards. The apps allow only upright, so the script builds them apart with a setting that
lets them turn. It writes `<app>/reference/<device>-landscape`, in light appearance and without clips.

## On an iPad

`scripts/capture.py --ipad` runs the apps that have a `flow-ipad.json`, a short tour of an app that is mostly about iPhones.
It writes `<app>/reference/ipadpro11-ios18.0` and `-ios27.2`. `./tapsim test --ipad 18` or `--ipad 27` compares with them.

## flow.json

`scenarios` each start from a fresh install, with optional launch `args`. One with its own `devices` runs only on those. An optional `devices` list, such as `["ios27"]`,
limits an app to those simulators. A scenario with `"keyboard": true` needs the on-screen keyboard. Steps run in order:

| Step | Value |
| --- | --- |
| `tap`, `tapLabel` | Accessibility identifier or label. If several match, prefer the control over plain text. A label also matches after a comma, as in `Copies: 1, Increment` |
| `tapAt` | [x, y] in points. Beside it, `tapAt27` has another place for iOS 27, or `[]` for no tap there |
| `doubleTapAt` | [x, y] in points, two quick taps |
| `swipe` | [x0, y0, x1, y1] in points |
| `swipeLeft` | Identifier of a list row; a full swipe that triggers its delete action |
| `type` | Text for the focused field; `\n` presses Return |
| `keys` | Text to tap on the on-screen keyboard; `\n` taps return. The simulator must have its on-screen keyboard showing (I/O > Keyboard > Toggle Software Keyboard). `type` hides it again |
| `wait` | Seconds |
| `longPress` | Identifier, held for 1 second |
| `drag` | [x0, y0, x1, y1] in points, with a rest of 0.2 seconds before moving. A fifth number is a longer rest, to pick something up |
| `hold`, `lift` | A finger that comes down or moves to [x, y] and stays there, until `"lift": true`. Only the SwiftUI runner on Linux has them so far |
| `record`, `stopRecord` | Name of a clip of the steps in between, light appearance only |
| `copyFile` | File in the app's Documents folder to save with the reference output, light appearance only |
| `relaunch` | Quit and start again, keeping saved data |
| `shot` | Name of the screenshot and tree to save |

## Building and capturing on a Mac

Needs Xcode 27.2, [XcodeGen](https://github.com/yonaskolb/XcodeGen) and [AXe](https://github.com/cameroncooke/AXe).

```sh
xcrun simctl create "SimRef iPhone 17 iOS 27.2" com.apple.CoreSimulator.SimDeviceType.iPhone-17 com.apple.CoreSimulator.SimRuntime.iOS-27-2
xcrun simctl create "SimRef iPhone 16 iOS 18.0" com.apple.CoreSimulator.SimDeviceType.iPhone-16 com.apple.CoreSimulator.SimRuntime.iOS-18-0
xcrun simctl create "SimRef iPad Pro 11 iOS 27.2" "iPad Pro 11-inch (M5)" com.apple.CoreSimulator.SimRuntime.iOS-27-2
xcrun simctl create "SimRef iPad Pro 11 iOS 18.0" "iPad Pro 11-inch (M4)" com.apple.CoreSimulator.SimRuntime.iOS-18-0
scripts/capture.py --app 01-hello
```

`project.yml` is the XcodeGen source for each `.xcodeproj`; `scripts/new_app.sh` writes it. Linux only needs the `.xcodeproj`.

`canvas-probe` is one screen of 40 cells: text and icons painted with gradients and a shader, and most of what `Canvas` can draw.
`scripts/capture_canvas.sh` writes `canvas-probe/reference/iphone16-ios18.0/canvas-<light|dark>.png`.
