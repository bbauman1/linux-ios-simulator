# UIKit

A clean-room UIKit in Objective-C, for Swift and Objective-C apps. Names and signatures come from Apple's public
documentation; no SDK header was read or copied.

- `include/UIKit`, `include/QuartzCore`, `include/CoreGraphics`: public headers, with a module map for Swift
- `include/SIMHost.h`: the simulator's side. Launch an app headlessly, send touches, step time, take a screenshot, read
  the accessibility tree
- `src/`: `CALayer` sits on the renderer's layer tree (`simrender.h`, owned by the rendering track); everything else sits on `CALayer`
- `examples/hello.m`: `test-apps/01-hello-uikit` in Objective-C, as an ordinary app
- `tests/main.m`: runs headlessly with a simulated clock, so results are repeatable

## Build and test (Ubuntu 24.04)

```sh
sudo scripts/setup-runtime.sh   # once: libobjc2, libdispatch and GNUstep Foundation in /opt/openswift/gnustep
cmake -G Ninja -S . -B build -DCMAKE_C_COMPILER=/usr/bin/clang -DCMAKE_OBJC_COMPILER=/usr/bin/clang \
  -DSIMRENDER_INCLUDE=<folder with simrender.h> -DSIMRENDER_LIBRARY=<built renderer library>
ninja -C build && ctest --test-dir build --output-on-failure
```

The renderer comes from `rendering/`. Add `-DSIMLINK_DIR=<viewer/link>` to connect apps to the viewer, then run one with
`simview run -- build/hello_uikit`.

`-DSIMSYMBOLS_DIR=<folder with SimSymbols' include and lib>` adds `UIImage(systemName:)`.

Swift and `@import UIKit` need the module maps for Foundation in `compiler/overlay/include`.

## What works

Each of these has a test in `tests/main.m`:

- Views, layers, windows, scenes, view controllers and appearance callbacks, hit testing, safe area, autoresizing masks
- Auto Layout: anchors, priorities, intrinsic sizes, wrapping labels, baselines, layout guides, scroll view content,
  `systemLayoutSizeFitting`, and `UIStackView` (fill and fill equally are tested; the other distributions are not)
- `UIView` animations with curves and springs (by damping, or by duration and bounce), keyframes, transitions, animated
  constraint changes, and `UIViewPropertyAnimator` with pausing, scrubbing and reversing. Cross-dissolve, push, move in, reveal
  and flip are drawn; page curls fall back to a cross-dissolve. The depth of flips is a guess
- Core Animation: basic, keyframe, path, spring and group animations, `CATransition`, delegates, fill modes, layer clocks
  (`speed`, `timeOffset`, `beginTime`), `CATransaction`, implicit animations on layers without a view, `CADisplayLink`.
  Cumulative repeats, value functions and custom animatable properties are missing
- The visual format language, `topLayoutGuide`, and appearance proxies. A proxy's value replaces one set on a view before it
  joined a window, where Apple's keeps the view's own
- Tap, double tap, long press and pan recognizers, and `UIControl` target-action and `UIAction`
- Light and dark mode: trait collections, overrides, dynamic and system colours, changes while running
- `CGPath`, `CGContext`, `UIBezierPath`, `CAGradientLayer`, `CAShapeLayer` (the shape layer has no test yet)
- `UIImage` from files, data, compiled asset catalogs and system symbols, resizable and template images, `UIImageView`,
  `UIGraphicsImageRenderer`; colours by name
- Attributed text: fonts, designs, colours, kerning, underlines, paragraph style (one per text)
- `UINavigationController` with large titles, bar buttons, edge swipe and search; `UITableView` with sections, self-sizing
  cells, content configurations, reuse, batch updates and swipe actions
- `UITextField` with delegate, caret, selection, clear button and secure entry, typed into from the viewer
- `UISwitch`, `UISlider`, `UIStepper`, `UISegmentedControl`, `UIProgressView`, `UIDatePicker` (compact with
  its pop-ups, calendar in place, wheels, count-down), `UIPickerView`, `UICalendarView` with selections and decorations,
  `UIActivityIndicatorView`
- Table editing (delete, insert and reorder controls, picking several rows, swipe actions on both sides) and navigation controller
  toolbars. Their iOS 18 look is from memory of iOS, not measured against Apple's simulator
- `UITextInput` with tokenizer, selection rectangles and directions, and `NSParagraphStyle.hyphenationFactor`. Smart quotes, dashes and
  spacing settings are kept but do nothing
- `UIDocumentPickerViewController` shows the folder that `SIM_FILES` names, or the app's own Documents: `src/UIDocumentPickerViewController.m`. `UIDocumentInteractionController` exists, but shows nothing
- Presenting, measured against test app 11 on iOS 18.0: full screen, sheets with detents, a grabber and an undimmed height, popovers
  with an arrow, `UIAlertController` as alert and action sheet, and the delegate calls when someone drags a sheet away. Apps can bring
  their own `UIPresentationController` and `UIViewControllerAnimatedTransitioning`, and `transitionCoordinator` works for these and
  for pushes. How long sheets and alerts take is an estimate, since the recordings drop frames. Interactive transitions and custom push
  animations work too. Sheets rise with the keyboard.
- Menus, measured against test app 09 on iOS 18.0: `UIMenu` on buttons and bar buttons with sections, inline groups, states,
  destructive and disabled rows, submenus that open over their parent, deferred elements and pop-up buttons that keep the choice;
  `UIContextMenuInteraction` with previews on any view, and the table and collection view delegate methods for it.
  Palettes show as plain rows, subtitles and the order of a menu above its button are guesses.
- `UICollectionView`: flow and compositional layouts (scrolling either way), lists with swipe actions, accessories and self-sizing cells, batch
  updates and moves, spacing around items' edges, headers of the whole layout, `visibleItemsInvalidationHandler`; `UICollectionViewDiffableDataSource` its snapshots and section snapshots with outline disclosure. Grouped lists and
  `UITableViewDiffableDataSource` are written but have no test yet
- Tables: the letters down the side, prefetching, header and footer display calls, older row actions, moving whole sections,
  filling a row again in place. The index bar and the editing look are measured on iOS 18.
- Collection views: prefetching, dragging an item to another place, invalidation contexts and update items for custom layouts, editing.
  Lists can be edited: delete, insert, select, info and drag handle accessories, and `reorderingHandlers`
- Images: palette and hierarchical symbol colours, `UIImageAsset` with a light and a dark picture, flipping, thumbnails. Display P3 colours
  become the nearest sRGB ones, and font widths are ignored
- Storyboards and XIBs in the format of `contracts/compiled-nibs.md`: outlets, actions, segues (show, present, embed,
  relationship, unwind), prototype and static cells, and launching from `UISceneStoryboardFile` or `UIMainStoryboardFile`.
  `tests/Board.app` is written by hand; embed segues and `UIMainStoryboardFile` have no test here
- `UITabBarController` with badges, `hidesBottomBarWhenPushed` and a second tap that goes back to the first page. There is no
  "More" tab, and storyboards with tabs have no test
- `UIButton` with titles and images per state, or a `UIButtonConfiguration`. The looks of regular and large bordered buttons
  are measured, those of small, tinted, pressed and disabled ones are not
- `UIVisualEffectView` with `UIGlassEffect`, `UIGlassContainerEffect` and `UIBlurEffect`. `UIVibrancyEffect` colours the
  content like the label or fill it stands for, without mixing it with what is behind. `interactive` glass and
  glass buttons grow and light up under a finger, but don't stretch towards a finger that moves away
- On glass, a background, label text or image tint in one of the system's colours, such as `systemRedColor`, changes with what is
  behind, as on iOS 27.2. `systemGray2Color` to `systemGray6Color` don't: how they look there isn't measured
- The iOS 27 look, measured on 27.2 and the default on the iPhone 17. `SIM_IOS=18` or `SIM_IOS=27` chooses for any device.
  - Glass tab bar with the lens that lifts under a finger, `UITab`, `UISearchTab`, `bottomAccessory` and `tabBarMinimizeBehavior`
  - Bar buttons that share a piece of glass, alerts, and the search field: under the title above a tab bar, otherwise at the bottom of the screen or above the keyboard
  - Glass button configurations; switches, sliders and segmented controls whose handles turn into a lens
  - Menus that grow out of their button, submenus, context menus, sheets that float until they reach full height, action sheets
    that open as a popover from their button, popovers and alert text fields, measured against test apps 09 and 11. Menus open a
    little faster than Apple's, and large glass does not pick up colour from as far around it
  - `cornerConfiguration` on every view. Concentric corners follow the nearest rounded view around it, or the display. Corners that
    differ get the largest radius of the four or none
  - Toolbars at the bottom of a page, whose pieces of glass flow into the next ones in `setToolbarItems:animated:`. Without the blur Apple adds on the way
  - A search tab with `automaticallyActivatesSearch` gets its own round button, and the tab bar turns into the search field
- Traits: overriding, combining and registering for all of them, an app's own traits, and the smallest and largest text size of a view
- `preferredTransition`, with the zoom of iOS 18 for pushed and presented pages, which can be pulled back into the view they came
  from. Its motion is from memory of iOS, not measured, and `dimmingVisualEffect` is not shown
- The "More" tab for a sixth page, tab groups, hidden tabs and `compactTabIdentifiers`. Tabs can't be rearranged. On an iPad the tabs are a row at the top
  that can become a sidebar, over an upright page and beside one on its side. Its Edit button does nothing
- On an iPad: split views with two or three columns, beside or over the page, in the classic and the column styles, sidebar lists, sheets,
  popovers, toolbars and the search field in the bar. Fitted to Apple's iOS 18.0 pictures of `24-pad-uikit`, upright and light: usually less than
  1% of a page's pixels differ visibly. Landscape and the iOS 27 look are not compared yet
- `UIFindInteraction` with find and replace in text views, `UIPasteControl`, `UIFontPickerViewController` (with this machine's fonts)
  and letters beside a collection view. The looks are from memory of iOS
- Printed pages: `UIPrintPageRenderer` with formatters for HTML, text and views lays out and draws pages, which is how apps turn
  them into PDF files. There is no printer: the print panel shows the first page, and Print writes a PDF file into the folder that
  `SIM_PRINTER` names, or into the app's temporary files. The log says where
- Cells and headers that follow their state (`configurationState`, `configurationUpdateHandler`), and `UIBackgroundConfiguration`
- Highlighted text (`NSTextHighlightStyle`); its colours are from memory of iOS
- PDF files: `UIGraphicsPDFRenderer` and the `UIGraphicsBeginPDFContext…` functions, with links and document info. Text
  stays text, shapes stay shapes, and so do layers drawn with `render(in:)`. Only blurs and the like become pictures
- TextKit 2 (`NSTextLayoutManager`, `NSTextContentStorage`, viewport layout, selection navigation) on top of the TextKit 1 layout, all
  text at once. Text views use TextKit 1, so their `textLayoutManager` is nil; attachments shown by a view work in both
- Right-to-left layout, for a language that is read that way or with the launch arguments `-AppleTextDirection YES
  -NSForceRightToLeftWritingDirection YES`: leading and trailing constraints, `semanticContentAttribute`, lists, bars, controls, page
  moves and swipes, compositional layouts, and arrows such as `chevron.forward`. Compared with Apple's iOS 18
  simulator in nine test apps (`simview play --rtl`). The iOS 27 tab bar's lens is mirrored but untested
- `UITextInteraction` and `UITextSelectionDisplayInteraction` for views that lay out their own text, without a loupe,
  and `UIDocumentBrowserViewController` as a list with opening animations, importing, renaming and an app's own actions, without folders, sharing and tags. Hover styles, Scribble, canvas feedback and scene activation conditions are kept and do nothing
- `UISearchToken`, `UIInputViewController` as an app's own keyboard, `NSDataAsset`, `UIUpdateLink`, `UIStatusBarManager`,
  `UIPageControlProgress`, `UIImageReader`, unwinding through containers. The looks are guesses. Dictionary, spelling and Pencil classes say that there is no such service
- Symbol effects on image views, in Swift and with `NSSymbolEffect` in Objective-C: all of iOS 26, moving the parts of a symbol, and
  `setSymbolImage` with its replace transitions (`SIMSymbolMotions.m`; the motion itself is in `symbols/src/effects.c`)
- Drag and drop within the app: `UIDragInteraction`, `UIDropInteraction`, and the drag and drop delegates of tables and collection
  views, with rows making way for one that moves inside its list. A line shows where something from elsewhere would go, where iOS
  opens a gap. A carried row looks as on iOS 18 (size, shadows, see-through); the rest is from memory of iOS. A second finger adds
  items to a running drag, and placeholders (`UITableViewDropPlaceholder`, `UICollectionViewDropPlaceholder`) wait for the data, except
  with diffable data sources. Not yet: dragging between UIKit and SwiftUI views
- Dragging selected text in text fields and text views, with `UITextDragDelegate` and `UITextDropDelegate`, and spring loading for
  buttons and `UISpringLoadedInteraction`. Looks and times are from memory of iOS. `UIActivityItemsConfiguration`,
  `UIScreenshotService` and `UIEventAttribution` exist, but nothing outside the app asks for them
- Menus and taps for links, attachments and tagged text (`UITextItem`), and list separators that the app sets per row
- `updateProperties`, alignment rectangles, baselines of an app's own views, `anchorWithOffset(to:)`, stack views that space from line to
  line, layout transitions and decoration animations of an app's own collection layouts, pasteboards with several items, pictures behind
  text fields. Kept only: `preferredElementSize` and `displayPreferences` of menus (every item is a full row), title adjustments of bar
  buttons, pointer and orientation lock, restoration activities
- The old `beginAnimations` and `commitAnimations`, with delegates, repeats and flips (page curls fade), and constraints with the
  system spacing of 8 points
- Undo: every window has an undo manager, typing is undoable, and Command-Z works. `UIDocument` opens, saves and reverts files and
  folders and saves changes by itself (after 5 seconds, a guess). There is no `UIManagedDocument`, and shaking does nothing
- Keys: `UIPress.key`, key commands with modifiers, and the standard editing commands. The host sends them as `cmd+shift+z`
- Badges on bar buttons and ticks on sliders. Their looks are from memory of iOS
- `CATextLayer`, `CAScrollLayer`, and `CATiledLayer`, which draws only the tiles in view and draws them on the main thread
- Phones on their side: bars, rows, inset groups and compositional layouts stay clear of the sides. Compared with
  Apple's iOS 18
- Menus on page titles, with renaming in place, and `UIDocumentProperties`. The title can't be dragged
- `registerForPreviewing` opens on a hold, since there is no pressure
- One window: asking for another reports an error. No program reads the tables of
  `UIAccessibilityContainerDataTable`
- The home indicator of iOS 18, as it rests; Apple's iOS 27.2 fades it out about a second after an app opens, so it isn't drawn there at all. `prefersHomeIndicatorAutoHidden` hides it.
- The status bar, drawn by `contracts/simstatusbar.h`, which SwiftUI's host can share: 9:41, full signal and battery. It follows the page's colour, `preferredStatusBarStyle`, `prefersStatusBarHidden`, the child controllers and the older `UIApplication` way. Hidden inside an animation, it fades or slides away as the page asks.
- Notification banners over the app, for `UserNotifications`: tap to answer, swipe up to dismiss, gone after six seconds.
  Holding one or pulling it down opens its picture and its actions; those looks are from memory of iOS, and typing an answer uses an alert.
  The rest is compared with Apple's iOS 18. The first request for permission shows iOS's question; `SIM_NOTIFICATIONS=allow` or `deny` answers it unseen
- `prompt` above a page's title, compared with Apple's iOS 18, and popover bubbles that apps draw with `UIPopoverBackgroundView`
- Titles with subtitles in navigation bars, small and large. Their sizes are not measured against Apple's yet.
- Switches between tabs that an app animates itself, also under a finger, with the same animators as pushes.
- Traits that an app defines, in Swift with both compilers.
- Menus and key commands ask the responders to validate them, and are gray where nobody handles them.
- Text fields and text views tell their delegates about several ranges at once (iOS 26), and change attributed text by range.
- Popovers that turn into sheets ask their delegate to set the sheet up, and text storages post their notes about edits.
- Long presses after taps and with several fingers, `shouldReceive(_:)`, window notifications, the main action of table rows, and what lists hear about their menus.
- Bullets and numbers of `NSTextList` in text views, with indents from memory of iOS. Return doesn't start a new item by itself.
  The names for focus and state restoration exist so that apps
  build; nothing ever has focus, and no state is restored
- Phone apps without a launch screen (no `UILaunchScreen`, `UILaunchScreens` or `UILaunchStoryboardName` in Info.plist) get a window of
  320 x 480 points on iOS 18, scaled to the screen's width with black around it, as measured. On iOS 27 they get the whole screen. Trees and
  touches use the device's points in both. Their size on a phone that lies on its side is a guess.
- Turning the running device, without an animation: the orientations in Info.plist, the app delegate and the front view controller decide,
  and `requestGeometryUpdate`, `setNeedsUpdateOfSupportedInterfaceOrientations` and full-screen pages can ask for a turn
- Physics (`UIDynamicAnimator`): gravity, collisions, rods, ropes, springs, pins, snapping, pushes and fields, for views and layout
  attributes. Checked against the formulas, not against Apple's simulator. Snap speed, noise fields and the scale of
  `frictionTorque` are guesses
- Margins that follow the safe area and the superview, or not, and a readable width of at most 672 points on wide views (664 on an 11-inch iPad, measured)
- Whole weeks in `UICalendarView`
- `UIActionSheet` and `UIUserNotificationSettings` for older apps. The settings are granted without a question. Tool tips and pointer
  accessories are kept but never shown
- `UILabel` and `UIScrollView` (drag, momentum, bounce, paging, indicators)

`01-hello-uikit` and `02-canvas-uikit` are compared with Apple's simulator on both reference devices, light and dark. Every
element of the accessibility trees agrees, except that the title of the "Tap me" button is 58.33 points wide and not 58,
because the open font is not Apple's. Outside text, at most 0.11% of a page's pixels differ visibly.
Scroll physics follow published constants and have not been measured against Apple's simulator.

`03-contacts-uikit` runs whole: navigation, large titles, table, search, detail page, swipe to delete. Its layout follows
Apple's iOS 18.0 reference, and in the iOS 27 look its layout matches the 27.2 one by eye, with the search field in glass at the bottom.
Swipe buttons and push timing are not measured yet.

`04-settings-uikit` runs whole, except for its very large text setting. On iOS 18.0 its layout agrees with Apple's to within a
pixel, apart from text widths, and 1.2 to 1.7% of a page's pixels differ visibly, mostly in text. iOS 27 is close.

`05-tasks-uikit` runs whole: list, filter, add sheet, swipe to delete, tasks kept across launches. On iOS 18.0 at most 0.8%
of a page's pixels differ visibly, in light and dark, mostly in text.

Text: `UITextView` with editing, selection, links, attachments and `UITextInput` positions; TextKit 1 (`NSTextStorage`,
`NSLayoutManager`, one `NSTextContainer`, a glyph for each UTF-16 unit); paragraph styles with indents, tab stops and
spacing; `NSShadow`; `NSString` drawing and measuring; `UIPasteboard`. All 15 paragraph samples of `test-apps/text-probe` except the
hyphenated one break at the same characters as on iOS 18. Editing itself has no Apple recording to compare with.

`10-calendar-uikit` runs whole. On iOS 18 its element tree matches Apple's to within half a point and 0.3% to 1.5% of pixels
differ visibly, mostly in digits. The month's slide and the pop-up's opening are not compared with Apple's recordings, and on
iOS 27 the calendar still has its iOS 18 look.

`08-motion-uikit` runs whole. In `tests/main.m` all six curves stay within 0.1% of the distance from the positions recorded in
Apple's iOS 18.0 simulator, after allowing for the same 3 ms start in each. Stills differ in at most 0.35% of a page's pixels.
What a view looks like halfway through a transition has not been compared.

On-screen keyboard: letters, numbers and symbols, email, URL, web search and number pads, shift and caps lock, held delete,
accessory and input views, `UIToolbar`, the keyboard notifications and `keyboardLayoutGuide`. In the Objective-C copy of
`12-text-uikit` about 1% of a page's pixels differ visibly from iOS 18.0. Text has the edit menu, selection
handles that drag, and holding to place the caret; the menu leaves out Apple's AutoFill, Look Up and Translate, and there is no
magnifier. The emoji and dictation keys do nothing, the suggestion
bar suggests nothing (`SIM_PREDICTIVE_TEXT=0` takes it away, as Predictive Text in Settings does), and a held letter shows larger above its key. On iOS 27 it is a piece of glass; a held key was measured there in light mode only. Typing on a hardware keyboard
hides it, as in Apple's simulator, and the host key `keyboard` or `SIM_HARDWARE_KEYBOARD=1` switches. An iPad has keys of its own, measured
except for the pages of numbers and signs, and shows a small bar while a hardware keyboard is used.

`06-store-uikit` runs whole: tabs, carousel, grid, product page, cart. On iOS 18.0 at most 1.6% of a page's pixels differ
visibly, mostly in text and in the tab icons, which are not Apple's drawings.

Text sizes (Dynamic Type): fonts for text styles, `UIFontMetrics`, `adjustsFontForContentSizeCategory` and the traits follow the
setting, before launch (`-UIPreferredContentSizeCategoryName UICTContentSizeCategoryAccessibilityL`) or while running
(`SIMHostSetContentSizeCategory`). Lists stack side-by-side text at the accessibility sizes. Only the second accessibility size is
compared with Apple; spacing at the other four is scaled from it, and iOS 27 is unmeasured.

Also covered: search results pages, scope buttons and a search field that folds away, pull to refresh, `UIPageViewController` (its page curl slides), "nothing here" pages (`UIContentUnavailableConfiguration`),
bar appearances, `viewIsAppearing`, appearance flags and forwarding, and `registerForTraitChanges`. The sizes of the search, refresh,
page control and "nothing here" parts are measured on iOS 18, and so is how the spinner grows and turns. Search suggestions work too; their list's look is from memory of iOS.

Attributed text can be read from and written to HTML and RTF (`NSAttributedStringDocuments`): fonts, colours, paragraphs, lists and links,
but not tables or pictures. Outlined text draws with `.strokeWidth` and `.strokeColor`.

Leaving and coming back: when `tapsim stop` or a relaunch ends an app, the app first goes to the background, with its delegate, scene
and notifications told as on iOS, and gets up to a second to finish background tasks. The host keys `background` and `foreground` do
the same without ending it. Nothing on the screen changes meanwhile.

Lists pick many rows with two fingers, or with one over the circles while editing. Held near the top or bottom, they scroll the list.
Controls that an app makes itself open their menu on touch down with `showsMenuAsPrimaryAction`, at `menuAttachmentPoint(for:)`.

## Not yet

Saving and restoring a scene's state (`stateRestorationActivity(for:)` is not called), looks for the preferred placement of search
bars, title alignment and sheets on an iPad (these properties are only kept). Reading PDF and SVG files while an app runs (those in asset catalogs are turned into pictures when it is built),
`UITextFormattingViewController`, `UIManagedDocument`, `UICloudSharingController` and `UIVideoEditorController`. The text caret
doesn't blink, so that pictures of a page stay the same.

## Licences of what it links

libobjc2 is MIT, libdispatch is Apache 2.0, GNUstep Base (Foundation) is LGPL 2.1 and is linked as a separate shared library.
