# What works

The test apps, each built from its Xcode project with `./sim`, played live with real touches, and compared with Apple's iOS 18.0
simulator in light mode.

<!-- results: written by ./sim test --write -->
| App | Result | Details |
| --- | --- | --- |
| `01-hello-swiftui` | works | 0.4% of pixels differ in the middle one of 3 shots, 0.4% in the worst (tapped-once-light) |
| `01-hello-uikit` | works | 0.4% of pixels differ in the middle one of 3 shots, 0.4% in the worst (initial-light) |
| `02-canvas-swiftui` | works | 0.0% of pixels differ in the middle one of 6 shots, 4.2% in the worst (text-light) |
| `02-canvas-uikit` | works | 0.0% of pixels differ in the middle one of 6 shots, 3.8% in the worst (text-light) |
| `03-contacts-swiftui` | works | 1.3% of pixels differ in the middle one of 7 shots, 3.8% in the worst (scrolled-light) |
| `03-contacts-uikit` | works | 0.9% of pixels differ in the middle one of 7 shots, 3.7% in the worst (scrolled-light) |
| `04-settings-swiftui` | works | 1.5% of pixels differ in the middle one of 6 shots, 2.5% in the worst (accessibility-text-size-light) |
| `04-settings-uikit` | works | 1.9% of pixels differ in the middle one of 6 shots, 11.1% in the worst (accessibility-text-size-light) |
| `05-tasks-swiftui` | works | 0.6% of pixels differ in the middle one of 6 shots, 0.7% in the worst (after-relaunch-light) |
| `05-tasks-uikit` | does not build | cannot find type 'UICollectionViewDiffableDataSource' in scope |
| `06-store-swiftui` | works | 0.9% of pixels differ in the middle one of 8 shots, 12.6% in the worst (carousel-scrolled-light) |
| `06-store-uikit` | does not build | type 'UIButton' has no member 'Configuration' |
| `07-mixed-swiftui` | does not build | cannot find type 'Context' in scope |
| `07-mixed-uikit` | does not build | missing argument for parameter 'primaryAction' in call |
| `08-motion-swiftui` | works | 0.3% of pixels differ in the middle one of 8 shots, 0.3% in the worst (transitions-start-light) |
| `08-motion-uikit` | does not build | extra argument 'bounce' in call |
| `09-menus-swiftui` | does not build | missing argument label 'eoFill:' in call |
| `09-menus-uikit` | does not build | cannot find type 'UIContextMenuInteractionDelegate' in scope |
| `10-calendar-swiftui` | works | 1.5% of pixels differ in the middle one of 11 shots, 2.3% in the worst (wheels-moved-light) |
| `10-calendar-uikit` | does not build | 'Decoration' is not a member type of class 'UIKit.UICalendarView' |
| `11-sheets-swiftui` | does not build | cannot find 'PresentationDetent' in scope |
| `11-sheets-uikit` | does not build | cannot find type 'UIPopoverPresentationControllerDelegate' in scope |
| `13-grids-swiftui` | does not build | cannot find 'DisclosureGroup' in scope |
| `13-grids-uikit` | does not build | cannot find type 'UICollectionViewDiffableDataSource' in scope |
<!-- end of results -->

## What is missing

- **UIKit apps from 05 on** need parts of UIKit that Swift cannot reach yet, such as diffable data sources and button
  configurations. [uikit-bridge/README.md](uikit-bridge/README.md) explains how Swift gets to UIKit, and lists the limits.
- **SwiftUI and UIKit in one app**, as in 07.
- **Some SwiftUI features**, such as sheet sizes and disclosure groups. [swiftui/README.md](swiftui/README.md) lists the known gaps.
- **Exact text.** Apple's system font cannot be shared, so similar open fonts are used and text differs slightly.
