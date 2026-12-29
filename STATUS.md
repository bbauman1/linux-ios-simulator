# What works

The test apps, each built from its Xcode project with `./sim`, played live with real touches, and compared with Apple's iOS 18.0
simulator in light mode.

<!-- results: written by ./sim test --write -->
| App | Result | Details |
| --- | --- | --- |
| `01-hello-swiftui` | works | 0.5% of pixels differ in the middle one of 3 shots, 0.5% in the worst (tapped-once-light) |
| `01-hello-uikit` | does not build | no such module 'UIKit' |
| `02-canvas-swiftui` | works | 0.0% of pixels differ in the middle one of 6 shots, 5.8% in the worst (text-light) |
| `02-canvas-uikit` | does not build | no such module 'UIKit' |
| `03-contacts-swiftui` | works | 1.4% of pixels differ in the middle one of 7 shots, 3.8% in the worst (scrolled-light) |
| `03-contacts-uikit` | does not build | no such module 'UIKit' |
| `04-settings-swiftui` | works | 1.5% of pixels differ in the middle one of 6 shots, 2.6% in the worst (accessibility-text-size-light) |
| `04-settings-uikit` | does not build | no such module 'UIKit' |
| `05-tasks-swiftui` | works | 0.7% of pixels differ in the middle one of 6 shots, 0.8% in the worst (after-relaunch-light) |
| `05-tasks-uikit` | does not build | no such module 'UIKit' |
| `06-store-swiftui` | works | 1.0% of pixels differ in the middle one of 8 shots, 12.7% in the worst (carousel-scrolled-light) |
| `06-store-uikit` | does not build | no such module 'UIKit' |
| `07-mixed-swiftui` | does not build | no such module 'UIKit' |
| `07-mixed-uikit` | does not build | no such module 'UIKit' |
| `08-motion-swiftui` | does not build | type 'AnyTransition' has no member 'modifier' |
| `08-motion-uikit` | does not build | no such module 'UIKit' |
<!-- end of results -->

## What is missing

- **UIKit apps written in Swift.** Stock Swift on Linux cannot import our UIKit, which is written in Objective-C. This also stops
  the two apps that mix SwiftUI and UIKit.
- **Some SwiftUI features**, such as custom transitions, which `08-motion-swiftui` uses. [swiftui/README.md](swiftui/README.md)
  lists the known gaps.
- **Exact text.** Apple's system font cannot be shared, so similar open fonts are used and text differs slightly.
