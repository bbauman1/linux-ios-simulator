# What works

The test apps, each built from its Xcode project with `./tapsim`, played live with real touches, and compared with Apple's iOS 18.0
simulator in light mode.

<!-- results: written by ./tapsim test --write -->
| App | Result | Details |
| --- | --- | --- |
| `01-hello-swiftui` | works | 0.4% of pixels differ in the middle one of 3 shots, 0.4% in the worst (tapped-once-light) |
| `01-hello-uikit` | works | 0.4% of pixels differ in the middle one of 3 shots, 0.4% in the worst (initial-light) |
| `02-canvas-swiftui` | works | 0.0% of pixels differ in the middle one of 6 shots, 4.1% in the worst (text-light) |
| `02-canvas-uikit` | works | 0.0% of pixels differ in the middle one of 6 shots, 3.8% in the worst (text-light) |
| `03-contacts-swiftui` | works | 1.3% of pixels differ in the middle one of 7 shots, 3.8% in the worst (scrolled-light) |
| `03-contacts-uikit` | works | 0.9% of pixels differ in the middle one of 7 shots, 3.7% in the worst (scrolled-light) |
| `04-settings-swiftui` | works | 1.5% of pixels differ in the middle one of 6 shots, 2.5% in the worst (accessibility-text-size-light) |
| `04-settings-uikit` | works | 1.3% of pixels differ in the middle one of 6 shots, 2.0% in the worst (accessibility-text-size-light) |
| `05-tasks-swiftui` | works | 0.6% of pixels differ in the middle one of 6 shots, 0.7% in the worst (after-relaunch-light) |
| `05-tasks-uikit` | works | 0.5% of pixels differ in the middle one of 6 shots, 0.6% in the worst (after-relaunch-light) |
| `06-store-swiftui` | works | 0.9% of pixels differ in the middle one of 8 shots, 12.6% in the worst (carousel-scrolled-light) |
| `06-store-uikit` | works | 0.8% of pixels differ in the middle one of 8 shots, 1.1% in the worst (product-light) |
| `07-mixed-swiftui` | works | 0.4% of pixels differ in the middle one of 2 shots, 0.4% in the worst (initial-light) |
| `07-mixed-uikit` | works | 0.4% of pixels differ in the middle one of 2 shots, 0.4% in the worst (three-taps-light) |
| `08-motion-swiftui` | works | 0.3% of pixels differ in the middle one of 8 shots, 0.3% in the worst (transitions-start-light) |
| `08-motion-uikit` | works | 0.3% of pixels differ in the middle one of 8 shots, 0.4% in the worst (transitions-start-light) |
| `09-menus-swiftui` | works | 0.5% of pixels differ in the middle one of 10 shots, 1.4% in the worst (submenu-light) |
| `09-menus-uikit` | does not build | cannot find type 'UIContextMenuInteractionDelegate' in scope |
| `10-calendar-swiftui` | works | 1.5% of pixels differ in the middle one of 11 shots, 2.3% in the worst (wheels-moved-light) |
| `10-calendar-uikit` | works | 1.3% of pixels differ in the middle one of 11 shots, 2.0% in the worst (wheels-moved-light) |
| `11-sheets-swiftui` | does not build | cannot find 'PresentationDetent' in scope |
| `11-sheets-uikit` | does not build | cannot find type 'UIPopoverPresentationControllerDelegate' in scope |
| `12-text-swiftui` | does not build | value of type 'TextField<Text>' has no member 'keyboardType' |
| `12-text-uikit` | does not build | type 'UITextContentType?' has no member 'oneTimeCode' |
| `13-grids-swiftui` | does not build | cannot find 'DisclosureGroup' in scope |
| `13-grids-uikit` | does not build | value of type 'NSCollectionLayoutSection' has no member 'supplementaryContentInsetsReference' |
| `14-glass-swiftui` | does not build | type annotation missing in pattern |
| `14-glass-uikit` | does not build | value of type 'UIVisualEffectView' has no member 'cornerConfiguration' |
<!-- end of results -->

## What is missing

- **Some of SwiftUI and UIKit**, which the apps marked "does not build" need: resizable sheets and popovers, context menus in
  UIKit, text editing options, disclosure groups, and the Liquid Glass calls that apps make themselves.
  [swiftui/README.md](swiftui/README.md) and [uikit/README.md](uikit/README.md) list the known gaps.
- **Objective-C mixed with Swift** in one app. [uikit-bridge/README.md](uikit-bridge/README.md) explains why, and lists the other limits.
- **Exact text.** Apple's system font cannot be shared, so similar open fonts are used and text differs slightly.
