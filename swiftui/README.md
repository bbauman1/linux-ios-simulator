# SwiftUI for Linux

A clean-room SwiftUI that runs app sources unchanged on the stock Swift 6.3 toolchain for Linux. It covers state, view
updates, layout, controls, lists, navigation and presentation. The core has no dependencies beyond Foundation and does not
draw by itself.

## Build and test (Ubuntu 24.04)

With Swift 6.3.3 installed, or inside the Docker image `swift:6.3.3-noble`:

```sh
swift build
swift test
```

To draw, you also need the rendering engine (`rendering/`) and the icon library (`symbols/`), each as a folder with `include/`
and `lib/`. The script builds a test app from its sources and plays its `flow.json`:

```sh
export SIMRENDER_DIR=... SIMSYMBOLS_DIR=...
scripts/run-app.sh ../test-apps/02-canvas-swiftui out/canvas light iphone17
scripts/compare.py out/canvas ../test-apps/02-canvas-swiftui/reference/iphone17-ios27.2 --picture side-by-side.png
```

`run-app.sh` needs `python3`; `compare.py` needs Pillow.

`scripts/build-module.sh <folder>` builds `libSwiftUI.so` and its module for tools that call `swiftc` directly. An app linked
to it prints its accessibility tree, or draws when `SWIFTUI_HOST` names the `libSimRenderHost.so` from the same script.

## Status

Test apps 01 to 06 build from unmodified sources and play their scripts to the end. They have been compared
with Apple's iOS 18.0 screenshots (iPhone 16) in light and dark and match closely, apart from the gaps below. App 07 needs UIKit.

## Liquid Glass and the iOS 27 look

Set `SIM_IOS=27` when running an app to get glass tab bars, bar buttons, alerts, menus and sheets, and the iOS 26 system colors. Without it
apps look like iOS 18. `glassEffect(_:in:)`, `GlassEffectContainer` and the `.glass` and `.glassProminent` button styles work
in either look. Glass buttons and `interactive()` glass grow and light up under a finger. The glass itself is drawn by SimRender, described in `rendering/README.md`.

Measured on test apps 06 and 14 against iOS 27.2 in light and dark. In a tab bar, the selection lifts
into a lens that follows the finger, and so do the handles of sliders, switches and segmented controls. Pieces of glass in a
`GlassEffectContainer` flow out of their neighbours and back into them (`GlassContainerItem`; `RenderNode.collectingGlass` joins
the panes after each step of an animation). `ToolbarSpacer` splits bar buttons, also in the bar at the bottom of a page (`.bottomBar`), and `tabBarMinimizeBehavior`,
`tabViewBottomAccessory` and `Tab(role: .search)` give the tab bar that shrinks. With `tabViewSearchActivation(.searchTabSelection)`, the search tab gets its own button and the tab bar turns into the field. Not done yet: the effects of `glassEffectID` beyond a view's own identity.

On `glassEffect`, fills, text and symbols in one of the system's colors, such as `.red`, change with what is behind the glass, as on
iOS 27.2 (page `solid` of test app 14). An app's own colors, tints, gradients and colors with another opacity don't.

Menus, context menus, sheets, detents, confirmation dialogs, popovers and alert text fields are measured on test apps 09 and 11:
at most 2% of a screen's pixels differ visibly from iOS 27.2. Lists and forms have the roomier rows and sentence-case headers of iOS 26, and `searchable` a glass field:
at the bottom of the screen or above the keyboard, or under the title in a tab, where it is gray until someone searches and folds away on scrolling;
in test apps 03, 04 and 05 at most 4% of a screen's pixels differ. Presentations take the look from the host's environment, not from
`.environment` on a view inside. Their animation frames, with layout and drawing at iPhone 17 size on a 4-core cloud machine
without a GPU, take 7 to 11 ms for menus, 17 for submenus, 21 to 24 for context menus, 15 for sheets, 25 to 31 for sheets that
change height, and 16 to 28 for alerts and dialogs (medians). To repeat it, run `scripts/run-app.sh` with
`CONFIGURATION=release SIM_RECORD=60 SIM_ANIMATION_TIMES=1 SIM_IOS=27`.

On an iPad (`--device ipad-pro-11`), split views with their floating columns, inspectors, sheets, popovers, the row of tabs at the
top, menus in bars, lists and forms are fitted to Apple's iOS 18.0 pictures of test app 24, upright and light: usually 0.2 to 0.8% of
a page's pixels differ visibly. Not compared yet: landscape, the sidebar of tabs, split screen sizes and the iOS 27 look.

## How it is put together

| Folder in `Sources/` | Contents |
| --- | --- |
| `Combine` | OpenCombine as one module, with its Dispatch and Foundation parts (`scripts/import-opencombine.py`) |
| `SwiftUI/Runtime` | The node tree. A node keeps identity and state while view values come and go |
| `SwiftUI/Data` | `@State`, `@Binding`, `@Environment` and the other property wrappers, animation values |
| `SwiftUI/Layout` | Size proposals, stacks, grids, the `Layout` protocol |
| `SwiftUI/Views`, `Modifiers`, `Style` | The public API |
| `SwiftUI/Host` | `ViewHost` and the boundary to the outside |
| `SimRenderHost` | Text measuring, drawing and the `flow.json` player on the rendering engine. Built only when it is available |
| `SimRenderHost/LiveHost.swift` | Runs an app live in the viewer when `SIMLINK_SOCKET` is set. `SimLink` is a link to `viewer/link` |
| `HostAutostart` | Installs that host before an app's `main` |

An update goes: a state change marks the nodes that read it, `ViewHost.render()` re-runs their bodies, layout items are
rebuilt where something changed, and the result is a tree of `RenderNode` values.

### The boundary

Everything a platform needs is marked `@_spi(Host)`. A host creates a `ViewHost` with a size, safe area, a `TextEngine` that
measures text, and functions that give image and symbol sizes. It then calls `render()` when `onNeedsUpdate` fires, draws
the `RenderNode` tree, and passes in taps, scrolling and typing. `UIHostingController` can use the same interface.
`accessibilityTree()` gives the project's shared accessibility JSON.

Raw touches go in through `touchBegan`, `touchMoved`, `touchEnded` and `advance(to:)` (`Host/Touches.swift`). They become taps,
long presses, drags and scrolling that slows down. Call `advance` before each frame while `isAdvancing` is true.

Changes are animated by passing each tree to `Animator.update(_:animation:at:)` and drawing `Animator.frame(at:)` while
`isAnimating` is true. Views and modifiers with their own `animatableData` run their body for every frame instead: set
`playsAnimatedValues`, call `advance(to:)` before each frame and `render(at:)` with the same clock. Input and accessibility always use the final state. `scripts/run-app.sh` takes its screenshots
without playing animations; with `SIM_RECORD=60` it also saves every frame at 60 frames per second.

## Macros

`@Entry`, `#Preview` and `@Previewable` are in `Sources/SwiftUIMacros`. `scripts/build-module.sh` builds them into `plugins/` of its
output, and code that uses them needs `-plugin-path` with that folder. `#Preview` expands to nothing.

## Core Graphics types

With `SIMFRAMEWORKS_DIR` set to the output of `frameworks/scripts/build.sh`, SwiftUI uses and re-exports the `CoreGraphics`
module from there. That adds `Path.cgPath`, path operations, images from a `CGImage` and `GraphicsContext.withCGContext`
(`Style/CoreGraphics.swift`). Without it the core still builds and tests, with only `CGLineCap` and `CGLineJoin` of its own.
Tests with it need the renderer's `lib` folder in `LD_LIBRARY_PATH`.

## Text editing and the keyboard

`TextEditing` (`Host/TextEditing.swift`) holds the cursor, the selection and the clipboard. A tap places the cursor, a double tap
selects a word, and the edit menu cuts, copies and pastes. Keys come from a hardware keyboard through `ViewHost.type`, or from the
keyboard drawn by `Views/Keyboard.swift` when `ViewHost.showsKeyboard` is on: in live runs until someone types on a
hardware keyboard (the key `keyboard` or `SIM_HARDWARE_KEYBOARD=1` switches), and in a `flow.json` scenario with a `keys` step. The page makes room for `ViewHost.keyboardFrame`.
An iPad has keys of its own (`Views/PadKeyboard.swift`; measured; the pages of numbers and signs are from memory), and without the on-screen keyboard a small bar at the
bottom, as Apple's simulator shows with a hardware keyboard (measured).

## Clean-room rule

Written from Apple's public documentation, published measurements and the reference captures in `test-apps/`. No Apple SDK
headers, private interfaces, fonts or symbols. OpenSwiftUI was considered as a base and not used: its sources refer to
Apple's private implementation, and it has no lists, forms, navigation stack, scroll view or tabs.

`Sources/Combine` is [OpenCombine](https://github.com/OpenCombine/OpenCombine) (MIT, license beside the sources), which
its authors wrote from Combine's public interface and tested behavior. Only `Locks.swift` and `Merge.swift` are ours. 1,485 of its 1,486
portable tests pass here; the other one checks how a key path is printed.

Right-to-left layouts can be checked with `SIM_RTL=1 scripts/run-app.sh`, which mirrors the app and the positions in its script, against the
`-rtl` folders beside the reference pictures. An app also runs mirrored in a right-to-left language that it is translated to.

## Known gaps

- `menuOrder` only works in the iOS 27 look, where menus open upwards from low buttons.
- These compile and change nothing: pointer and hover effects, `fontWidth` and `writingDirection` (`Modifiers/Hints.swift`). So do
  accessibility focus, headings, rotors and custom content (`Modifiers/Accessibility.swift`, `AccessibilityRotors.swift`).
- Names in `Modifiers/LaterNames.swift` that have no effect say so in their comment. `Host/NotYet.swift` tells an app's log once when it asks for a look that it doesn't get.
- `focusedValue` and `focusedObject` have a value only in commands and menus whose shortcut is pressed. Tabs in sections show in one row, and what `tabViewCustomization` allows is not offered.
- Lines under and through text know solid, dotted and dashed. The two mixed patterns are drawn as dashes.
- `ConcentricRectangle` follows shapes that the app names with `containerShape` and, with the iOS 27 look, the corners of the screen. Sheets don't count.
- `fileImporter`, `fileExporter` and `fileMover` show a folder: the one in `SIM_FILES`, otherwise the app's Documents
  (`Views/FilePickers.swift`).
- An app with several windows opens the first one.
- Menu `commands` are never shown. Their keyboard shortcuts work, and so do those in closed menus, but not in `contextMenu`.
- `TextRenderer` draws each slice as a text of its own, so letters that join, as in Arabic, come out in their separate forms when drawn one by one.
- `Canvas` mixes colors as sRGB in every mode. Shadows are always below the drawing, tiled images use the whole image, `backdrop` draws nothing, `alphaThreshold` has no upper limit, and a `palette` draws with its first shading.
- The share sheet shows what is shared, and can copy texts and links or save files, since there are no other apps. The log says where the shared files are. The measures of the color panel are guesses, and it has no
  eyedropper, hex field or saved colors.
- Shaders (`Modifiers/Shaders.swift`) need a `default.metallib` made by `objc-frameworks/metal/metalc`. In one `visualEffect`, a shader runs before blur and color changes, whatever the order.
- Symbol effects and `.contentTransition(.symbolEffect)` move the parts of a symbol (`Host/SymbolPlay.swift`; the motion is in
  `symbols/src/effects.c`, measured on iOS 18.0 and 27.2). `.appear` with `isActive` is a guess. So are the sizes in `ContentUnavailableView`.
- In test runs, how far a flick carries is one factor fitted to test app 03. Live scrolling uses Apple's measured slowdown.
- Animations play through `Animator`, which also handles transitions. Views with the same `matchedGeometryEffect` turn into each
  other if they hold the same kind of content, and otherwise scale and fade across. Phase animations wait on the system clock, so
  each step can start a frame late. Titles and buttons of a bar move
  on their own while a page comes or goes, as recorded on iOS 18.0 and 27.2. Pushes, sheets, covers,
  alerts, choices, menus and the keyboard are timed after recordings of iOS.
- Symbols without a label have the names that Apple's simulator gives them only where that was measured (`Host/SpokenSymbols.swift`). Others go by their symbol name.
- While a menu is open, the accessibility tree has only the menu. Apple's also lists what is behind it.
- Lists and lazy stacks and grids build only the rows near the screen when a `ForEach` has more than 20 (`Layout/LazyRows.swift`). They build all of them if a row turns out to be several views, or none. `LazyHStack` builds all when it aligns baselines, and sideways ones do from right to left.
- How strong the blocks of `redacted` are, and the look of lists in edit mode, are guesses.
- Popovers point at the whole view, whatever attachment anchor they ask for.
- In right-to-left layouts, only the arrow symbols turn around, not others such as lists and text symbols. The keyboard stays English.
- When a lone last word takes another one along is an estimate that fits about 40 measured cases.
- The choice of `searchScopes` appears with the first letter, as Apple documents, but its place and distances are estimates.
- A `Table` shows its first column on a phone, as on iOS. The look of its columns and headers on wide screens is a guess.
- Pinned headers and footers only stay in view when scrolling up and down, not sideways. That a pinned footer never covers its header is a guess.
- The own preview of a `contextMenu` is a still picture, taken when the menu opens.
- The bars of scroll views have the size, color and times of our `UIScrollView`. They show while a finger scrolls, not when the app does.
- The Sign in with Apple button leaves the logo's place empty, because the logo is Apple's.
- Swipe buttons on rows work, but their widths, the distance for a full swipe and the gray without a tint are estimates.
- The keyboard, which is glass on iOS 27, is US English, suggests only the word as typed, and has no emoji page or dictation.
- `UIViewRepresentable` and `UIHostingController` come from `uikit-bridge/`.
- A text selection that an app reads or sets is one range. Selections in attributed text are missing.
- An app's own symbols (`.symbolset`) have one layer, so palette and hierarchical colors draw them in the first color.
- Symbols have at most two layers for palette and hierarchical colors, for shapes such as `.circle`. A badge has the color of the symbol it sits on, and `.multicolor` knows only a few symbols. A gesture mask can turn off only the gesture it comes with.
- Previews compile but never run.
- Tap, long press and drag gestures work, also next to each other and to scrolling (`simultaneousGesture`), and a drag can follow a long press. Several fingers at once each belong to the view below them. Two on the same view, or on a view with a magnify or rotate gesture above both, are a pinch; scripts have a `pinch` step too (x, y, scale, degrees). How far a swipe
  back from the edge has to go is a guess.
- `reorderable` and `reorderContainer` (iOS 27) move items by dragging, also between collections. The item takes the place of the one under the finger when it is let go;
  nothing makes room before that, and an empty collection takes no items yet.
- `TextEditor` edits an `AttributedString` with an `AttributedTextSelection`. The menu for bold and italic is missing.
- The start screen of apps for documents (`DocumentGroup`) is a guess, shows only the app's own folder, and has no renaming. `DocumentGroup` for SwiftData models only compiles so far: nobody has run an app with it.
- A form with the columns style doesn't line up its titles, a cross fade between screens is drawn as the usual push, and `inlineLarge` titles as large ones. Behaviors of an app's own for the end of a scroll
  get a speed worked out from the distance. Pencils, find in text, background tasks and the order in which symbols draw their values are accepted without effect.
- A context menu can show a preview of its own. `sectionIndexLabel` puts letters at the side of a list that jump to its sections by tap or drag; their size is that of UIKit on iOS 18, not measured in SwiftUI yet. A lazy container outside of a list has none.
- HDR colors are kept with their headroom and drawn as the brightest color that a normal screen has.
- `chartXSelection(range:)` takes two fingers, as on iOS. The place of the arrow in a `Table` with rows that open is a guess.
- Drag and drop works inside the app, once the finger has rested for 0.35 seconds. The look of the carried copy is a guess, rows show a line
  instead of making room, a row can be dropped only on another row, and nothing comes from or goes to other apps.
- Text is looked up in `Localizable.strings` and plural tables, and Markdown in it is drawn. Links open on a tap, which here
  prints where they lead unless the app sets its own `openURL`. How high the background of a text run is follows the line, which is a guess.
- How `MeshGradient` blends from row to row was measured on an iPhone with iOS 26. Its bent lines and the perceptual color space have not been compared with iOS.
- Lists are not UIKit tables, so packages that look for a `UITableView` behind them, such as Introspect, find nothing.
- Text in a gradient uses its first color.
- Named colors are read only from a compiled `Assets.simassets`, not from an `.xcassets` folder. This has not been run with a
  real compiled catalog yet.

## Inside other interfaces

`EmbeddedHost` in `SimRenderHost` (`@_spi(Host)`) draws SwiftUI views into a renderer context that someone else owns, at any
place, and `ViewHost.sizeThatFits` gives their size. `scripts/embedded-check.sh` tries both.
