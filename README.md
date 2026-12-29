# linux-ios-simulator

Run iOS apps on Linux, from source, without a Mac. Your app is built from its Xcode project into a native Linux program,
against clean-room versions of SwiftUI, UIKit and Apple's other frameworks. Use it in a browser, or let a coding agent drive it.

**Early days.** Our own SwiftUI test apps run. UIKit apps written in Swift don't yet.

![A SwiftUI shop app running in the browser viewer, with its element tree beside it](docs/images/viewer.png)

*Everything pictured here was drawn on Linux. None of it comes from Apple's simulator.*

**SwiftUI test apps**, built from unmodified source:

![Shop, product page, task list, contacts and a settings alert in dark mode](docs/images/swiftui.png)

**UIKit test apps**, as Objective-C copies of the Swift originals:

![Contacts list, detail page, swipe to delete, settings menu and dark mode settings](docs/images/uikit.png)

## What works

| | Status |
| --- | --- |
| SwiftUI apps | ✅ Six of our eight test apps run, in light and dark, and closely match iOS 18: lists, forms, navigation, tabs, sheets, alerts, saved data |
| UIKit apps in Objective-C | ✅ Five test apps run, plus storyboards and XIBs: tables, collection views, Auto Layout, navigation, controls, menus, alerts |
| UIKit apps in Swift | ❌ Needs a Swift compiler that understands Objective-C on Linux, which is being built |
| Xcode projects | 🟡 Projects, workspaces, Swift packages, asset catalogs and storyboards are read and built. Unit tests run |
| Browser viewer and agent control | ✅ Live screen, taps, typing, element tree, screenshots, logs, through the command line, HTTP or MCP |
| System frameworks | 🟡 CryptoKit, CommonCrypto, Security, CoreGraphics, ImageIO and others, [in part](frameworks) |
| SF Symbols | 🟡 About 1,650 names, drawn with [open icons](symbols) |
| Third-party apps | ❌ None has run yet |

Text uses the open font Inter in place of Apple's San Francisco, so some lines wrap differently.

## Install

**One-command install is not ready.** `./sim setup` and `./sim run <app>` are written but not merged or proven on a clean
machine. A prompt to paste into a Claude cloud session will be here once it is.

Until then, each part builds on its own on Ubuntu 24.04. To run a SwiftUI test app, build [`rendering/`](rendering) and
[`symbols/`](symbols), then follow [`swiftui/`](swiftui).

## To do

- [ ] One-command install, and recording a video of an app
- [ ] UIKit apps written in Swift
- [ ] SwiftUI and UIKit in the same app
- [ ] Liquid Glass, the iOS 26 and later look
- [ ] SwiftUI: pinch and rotate, `matchedGeometryEffect`, string catalogs, swipe buttons
- [ ] UIKit: `UITextView`, copy and paste, Dynamic Type, right-to-left layout
- [ ] On-screen keyboard
- [ ] Core Data, StoreKit and other services
- [ ] A real open source app, start to finish
- [ ] React Native

## Folders

| Folder | Contents |
| --- | --- |
| [`swiftui/`](swiftui), [`uikit/`](uikit) | The two UI frameworks |
| [`rendering/`](rendering), [`symbols/`](symbols) | Drawing, text and animation on Skia, and icons |
| [`xcode-build/`](xcode-build) | `simbuild`, which builds Xcode projects |
| [`frameworks/`](frameworks) | Apple's modules that are not about the screen |
| [`compiler/`](compiler) | Swift with Objective-C support for Linux |
| [`viewer/`](viewer) | Browser viewer and agent controls |
| [`test-apps/`](test-apps) | Our test apps |
| [`contracts/`](contracts), [`docs/`](docs) | Shared formats, and the plan |

The simulator contains no Apple code, fonts or icons. `test-apps/` also holds screenshots from Apple's simulator, used only for comparison.
