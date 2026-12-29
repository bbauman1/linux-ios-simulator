# linux-ios-simulator

Run iOS apps on Linux, from source, without a Mac. Your app is built from its Xcode project into a native Linux program,
against clean-room versions of SwiftUI, UIKit and Apple's other frameworks. Use it in a browser, or let a coding agent drive it.

**Early days.** Our own test apps run. Third-party apps don't yet.

<p align="center"><img src="docs/images/demo.gif" width="300" alt="Scrolling a SwiftUI shop app, opening a product and adding it to the cart"></p>

*Recorded with `./sim`. Everything pictured here was drawn on Linux. None of it comes from Apple's simulator.*

**SwiftUI test apps**, built from unmodified source:

![Shop, product page, task list, contacts and a settings alert in dark mode](docs/images/swiftui.png)

**Liquid Glass**, the iOS 26 and later look, in the same SwiftUI shop app:

![A glass tab bar and alert over the shop app, in light and dark mode](docs/images/glass.png)

**UIKit test apps**, also from unmodified Swift source:

![Contacts, a contact page, search in dark mode, settings and an alert in dark mode](docs/images/uikit.png)

**In the browser**, with the element tree that agents use:

![The shop app in the browser viewer, with its element tree beside it](docs/images/viewer.png)

## What works

| | Status |
| --- | --- |
| SwiftUI apps | ✅ Test apps 01 to 06 run, in light and dark, and closely match iOS 18: lists, forms, navigation, tabs, sheets, alerts, saved data |
| UIKit apps in Swift | 🟡 Test apps 01 to 04 run and closely match iOS 18, but [need a manual build](uikit-bridge). `./sim` can't run them yet |
| UIKit apps in Objective-C | ✅ Copies of test apps 01 to 06 run, plus storyboards and XIBs: tables, collection views, tabs, Auto Layout, navigation, controls, menus, alerts |
| Xcode projects | 🟡 Projects, workspaces, Swift packages, asset catalogs and storyboards are read and built. Unit tests run |
| Browser viewer and agent control | ✅ Live screen, taps, typing, element tree, screenshots, videos, logs, through the command line, HTTP or MCP |
| System frameworks | 🟡 SwiftData, StoreKit, UserNotifications, CryptoKit, Security, CoreGraphics and others, [in part](frameworks) |
| SF Symbols | 🟡 About 1,650 names, drawn with [open icons](symbols) |
| Liquid Glass (iOS 26 and later) | 🟡 Tab bars, bar buttons, alerts and `glassEffect` in SwiftUI. Not in search fields, sheets, menus or UIKit yet |
| Third-party apps | ❌ None has run yet |

[STATUS.md](STATUS.md) has the result for each test app. Text uses the open font Inter in place of Apple's San Francisco.
Widths are within 0.3% of Apple's on average.

## Install

### In a Claude cloud session

Start a session with access to this repository (it is private for now) and paste this:

```text
Install the iOS simulator from https://github.com/bbauman1/linux-ios-simulator in this session and show me an app running in it.

1. Clone the repository if it isn't here yet, and run ./sim setup in it. It takes 5 to 10 minutes, so run it in the
   background and wait until it prints "Ready".
2. Run ./sim run test-apps/06-store-swiftui --background
3. Run ./sim start_recording, then use the app: ./sim tree shows what is on screen, ./sim tap label="Cart" taps something,
   and ./sim help lists the rest. Add something to the cart.
4. Run ./sim screenshot out=screen.png and ./sim stop_recording out=demo.mp4, then ./sim stop
5. Send me the screenshot and the video.

If a step fails, show me the error. STATUS.md says what isn't supported yet.
```

To see your own app, ask for its folder, the one with the `.xcodeproj`, instead of `test-apps/06-store-swiftui`.
It has to be SwiftUI only for now. Apps look like iOS 18. Put `SIM_IOS=27` before `./sim run` for Liquid Glass.

### On your own machine

You need Ubuntu 24.04 (x86_64), Node.js 22.18 or later, and about 4 GB of disk space.

```sh
git clone https://github.com/bbauman1/linux-ios-simulator && cd linux-ios-simulator
./sim setup                                # once, about 5 minutes on 4 cores
./sim run test-apps/03-contacts-swiftui    # prints a link to open in your browser
```

Run `./sim setup` again after pulling. It rebuilds only what changed.

## Use

`./sim run <app folder>` stays in the foreground. Add `--background` to get your terminal back, then:

| Command | What it does |
| --- | --- |
| `./sim tree` | Lists what is on screen |
| `./sim tap label="Bea Barnes"` | Taps something |
| `./sim screenshot out=screen.png` | Saves a screenshot |
| `./sim start_recording`, then `./sim stop_recording out=demo.mp4` | Records a video. Touches show as dots |
| `./sim stop` | Stops the app |
| `./sim help` | Lists everything else: typing, swiping, dark mode, links, logs |

Coding agents can also connect over MCP, with `./sim mcp`.

## To do

- [ ] UIKit apps through `./sim`, and the rest of the UIKit test apps
- [ ] SwiftUI and UIKit in the same app
- [ ] Liquid Glass in UIKit and the rest of SwiftUI
- [ ] SwiftUI: pinch and rotate, `matchedGeometryEffect`, string catalogs, swipe buttons
- [ ] UIKit: `UITextView`, copy and paste, Dynamic Type, right-to-left layout
- [ ] On-screen keyboard
- [ ] Core Data
- [ ] A real open source app, start to finish
- [ ] React Native

## Folders

| Folder | Contents |
| --- | --- |
| [`swiftui/`](swiftui), [`uikit/`](uikit) | The two UI frameworks |
| [`rendering/`](rendering), [`symbols/`](symbols) | Drawing, text and animation on Skia, and icons |
| [`uikit-bridge/`](uikit-bridge) | Lets Swift apps use our UIKit with the standard Swift compiler |
| [`xcode-build/`](xcode-build) | `simbuild`, which builds Xcode projects |
| [`frameworks/`](frameworks) | Apple's modules that are not about the screen |
| [`compiler/`](compiler) | A second route for Swift UIKit apps: Swift with Objective-C support |
| [`viewer/`](viewer) | Browser viewer and agent controls |
| [`test-apps/`](test-apps) | Our test apps |
| [`contracts/`](contracts), [`docs/`](docs) | Shared formats, and the plan |

The simulator contains no Apple code, fonts or icons. `test-apps/` also holds screenshots from Apple's simulator, used only for comparison.
