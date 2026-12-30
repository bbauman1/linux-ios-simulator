# What works

The test apps, each built from its Xcode project with `./tapsim`, played live with real touches, and compared with Apple's iOS 18.0
simulator in light mode.

<!-- results: written by ./tapsim test --write -->
| App | Result | Details |
| --- | --- | --- |
| `01-hello-swiftui` | works | 0.4% of pixels differ in the middle one of 3 shots, 0.4% in the worst (tapped-once-light) |
| `01-hello-uikit` | works | 0.5% of pixels differ in the middle one of 3 shots, 0.5% in the worst (initial-light) |
| `02-canvas-swiftui` | works | 0.1% of pixels differ in the middle one of 6 shots, 3.9% in the worst (text-light) |
| `02-canvas-uikit` | works | 0.0% of pixels differ in the middle one of 6 shots, 3.5% in the worst (text-light) |
| `03-contacts-swiftui` | works | 1.3% of pixels differ in the middle one of 7 shots, 3.5% in the worst (scrolled-light) |
| `03-contacts-uikit` | works | 0.8% of pixels differ in the middle one of 7 shots, 3.5% in the worst (scrolled-light) |
| `04-settings-swiftui` | works | 1.3% of pixels differ in the middle one of 6 shots, 2.5% in the worst (accessibility-text-size-light) |
| `04-settings-uikit` | works | 1.2% of pixels differ in the middle one of 6 shots, 1.8% in the worst (accessibility-text-size-light) |
| `05-tasks-swiftui` | works | 0.6% of pixels differ in the middle one of 6 shots, 0.7% in the worst (after-relaunch-light) |
| `05-tasks-uikit` | works | 0.5% of pixels differ in the middle one of 6 shots, 0.6% in the worst (after-relaunch-light) |
| `06-store-swiftui` | works | 0.9% of pixels differ in the middle one of 8 shots, 1.1% in the worst (order-placed-light) |
| `06-store-uikit` | works | 0.8% of pixels differ in the middle one of 8 shots, 1.1% in the worst (product-light) |
| `07-mixed-swiftui` | works | 0.4% of pixels differ in the middle one of 2 shots, 0.4% in the worst (initial-light) |
| `07-mixed-uikit` | works | 0.4% of pixels differ in the middle one of 2 shots, 0.4% in the worst (three-taps-light) |
| `08-motion-swiftui` | works | 0.3% of pixels differ in the middle one of 8 shots, 0.3% in the worst (transitions-start-light) |
| `08-motion-uikit` | works | 0.3% of pixels differ in the middle one of 8 shots, 0.4% in the worst (transitions-start-light) |
| `09-menus-swiftui` | works | 0.4% of pixels differ in the middle one of 10 shots, 1.1% in the worst (submenu-light) |
| `09-menus-uikit` | works | 0.4% of pixels differ in the middle one of 10 shots, 1.0% in the worst (submenu-light) |
| `10-calendar-swiftui` | works | 1.2% of pixels differ in the middle one of 11 shots, 1.9% in the worst (wheels-moved-light) |
| `10-calendar-uikit` | works | 1.1% of pixels differ in the middle one of 11 shots, 1.8% in the worst (wheels-moved-light) |
| `11-sheets-swiftui` | works | 0.6% of pixels differ in the middle one of 14 shots, 1.1% in the worst (prompt-light) |
| `11-sheets-uikit` | works | 0.5% of pixels differ in the middle one of 14 shots, 0.6% in the worst (detent-small-light) |
| `12-text-swiftui` | works | 1.3% of pixels differ in the middle one of 10 shots, 1.6% in the worst (selected-light) |
| `12-text-uikit` | works | 1.2% of pixels differ in the middle one of 10 shots, 2.4% in the worst (selected-light) |
| `13-grids-swiftui` | works | 0.5% of pixels differ in the middle one of 8 shots, 36.7% in the worst (sections-pinned-header-light) |
| `13-grids-uikit` | works | 0.4% of pixels differ in the middle one of 8 shots, 6.8% in the worst (sections-pinned-header-light) |
| `14-glass-swiftui` | works | 1.1% of pixels differ in the middle one of 45 shots, 40.1% in the worst (expand-keyboard-light) |
| `14-glass-uikit` | works | 1.5% of pixels differ in the middle one of 46 shots, 97.4% in the worst (toolbar-scrolled-light) |
| `15-charts-swiftui` | works | 1.1% of pixels differ in the middle one of 6 shots, 1.5% in the worst (bars-and-lines-light) |
| `16-controls-swiftui` | works | 0.6% of pixels differ in the middle one of 12 shots, 0.8% in the worst (bar-group-light) |
| `17-notices-uikit` | works | 0.9% of pixels differ in the middle one of 8 shots, 5.4% in the worst (prompt-scrolled-light) |
| `18-details-swiftui` | works | 3.0% of pixels differ in the middle one of 26 shots, 73.1% in the worst (inset-scrolled-light) |
| `19-states-uikit` | works | 0.7% of pixels differ in the middle one of 24 shots, 1.3% in the worst (empty-buttons-light) |
| `21-metal-uikit` | works | 0.2% of pixels differ in the middle one of 4 shots, 0.2% in the worst (particles-light) |
| `22-metal-swiftui` | works | 0.5% of pixels differ in the middle one of 4 shots, 0.7% in the worst (waves-warm-light) |
| `23-metal4-uikit` | runs | No Apple screenshots to compare with |
| `24-metal-video` | runs | No Apple screenshots yet |
<!-- end of results -->

## What is missing

- **Some of SwiftUI and UIKit.** [swiftui/README.md](swiftui/README.md) and [uikit/README.md](uikit/README.md) list the known gaps.
- **Objective-C mixed with Swift** in one app. [uikit-bridge/README.md](uikit-bridge/README.md) explains why, and lists the other limits.
- **Exact text.** Apple's system font cannot be shared, so similar open fonts are used and text differs slightly.
