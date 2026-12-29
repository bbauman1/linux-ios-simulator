# tapsim

Run iOS apps on Linux, from source, without a Mac. Your app is built from its Xcode project into a native Linux program,
against independently written versions of SwiftUI, UIKit and Apple's other frameworks. Use it in a browser, or let a coding agent drive it.

**Early days.** Our own test apps run. Third-party apps don't yet.

<p align="center"><img src="docs/images/demo.gif" width="300" alt="Scrolling a SwiftUI shop app, opening a product and adding it to the cart"></p>

*Recorded with `./tapsim`. Everything pictured here was drawn on Linux. None of it comes from Apple's simulator.*

**SwiftUI test apps**, built from unmodified source:

![Shop, product page, task list, contacts and a settings alert in dark mode](docs/images/swiftui.png)

**Liquid Glass**, the iOS 26 and later look, in the same SwiftUI shop app:

![A glass tab bar and alert over the shop app, in light and dark mode](docs/images/glass.png)

**UIKit test apps**, also from unmodified Swift source:

![Shop, task list, contact page, calendar and settings](docs/images/uikit.png)

**In the browser**, with the element tree that agents use:

![The shop app in the browser viewer, with its element tree beside it](docs/images/viewer.png)

## What works

| | Status |
| --- | --- |
| SwiftUI apps | ✅ 10 of our 14 test apps run and closely match iOS 18: lists, forms, navigation, tabs, menus, alerts, date pickers, animations, saved data |
| UIKit apps | ✅ 9 of our 14 test apps run from their Swift source and closely match iOS 18: tables, collection views, tabs, Auto Layout, navigation, controls, alerts, calendars |
| SwiftUI and UIKit in one app | ✅ Works in both directions |
| Xcode projects | 🟡 Projects, workspaces, Swift packages, CocoaPods, asset catalogs and storyboards are read and built. Unit tests run |
| Browser viewer and agent control | ✅ Live screen, taps, typing, element tree, screenshots, videos, logs, through the command line, HTTP or MCP |
| System frameworks | 🟡 SwiftData, StoreKit, UserNotifications, CryptoKit, Security, CoreGraphics and others, [in part](frameworks) |
| SF Symbols | 🟡 About 1,650 names, drawn with [open icons](symbols) |
| Liquid Glass (iOS 26 and later) | 🟡 Tab bars, bar buttons, alerts and glass views, in SwiftUI and UIKit. Not in sheets or menus yet |
| Third-party apps | ❌ None has run yet |

[STATUS.md](STATUS.md) has the result for each test app. Text uses the open font Inter in place of Apple's San Francisco.
Widths are within 0.3% of Apple's on average.

## Install

### In a Claude cloud session

Start a session and paste this:

```text
Install the iOS simulator from https://github.com/bbauman1/linux-ios-simulator in this session and show me an app running in it.

1. Clone the repository if it isn't here yet, and run ./tapsim setup in it. It takes 7 to 15 minutes, so run it in the
   background and wait until it prints "Ready".
2. Run ./tapsim run test-apps/06-store-swiftui --background
3. Run ./tapsim start_recording, then use the app: ./tapsim tree shows what is on screen, ./tapsim tap label="Cart" taps something,
   and ./tapsim help lists the rest. Add something to the cart.
4. Run ./tapsim screenshot out=screen.png and ./tapsim stop_recording out=demo.mp4, then ./tapsim stop
5. Send me the screenshot and the video.

If a step fails, show me the error. STATUS.md says what isn't supported yet.
```

To see your own app, ask for its folder, the one with the `.xcodeproj`, instead of `test-apps/06-store-swiftui`.
Apps look like iOS 18. Add `--ios 27` to `./tapsim run` for Liquid Glass.

### On your own machine

You need Ubuntu 24.04 (x86_64), Node.js 22.18 or later, and about 4 GB of disk space.

```sh
git clone https://github.com/bbauman1/linux-ios-simulator && cd linux-ios-simulator
./tapsim setup                                # once, about 7 minutes on 4 cores
./tapsim run test-apps/03-contacts-swiftui    # prints a link to open in your browser
```

Run `./tapsim setup` again after pulling. It rebuilds only what changed.

## Use

`./tapsim run <app folder>` stays in the foreground. Add `--background` to get your terminal back, then:

| Command | What it does |
| --- | --- |
| `./tapsim tree` | Lists what is on screen |
| `./tapsim tap label="Bea Barnes"` | Taps something |
| `./tapsim screenshot out=screen.png` | Saves a screenshot. Add `full_resolution=true` for a sharp one |
| `./tapsim start_recording`, then `./tapsim stop_recording out=demo.mp4` | Records a video. Touches show as dots |
| `./tapsim stop` | Stops the app |
| `./tapsim help` | Lists everything else: typing, swiping, dark mode, links, logs |

Coding agents can also connect over MCP, with `./tapsim mcp`.

## To do

- [ ] Sheet sizes, popovers and UIKit context menus
- [ ] Liquid Glass sheets and menus
- [ ] SwiftUI: pinch and rotate, `matchedGeometryEffect`, string catalogs, swipe buttons
- [ ] UIKit: table editing, right-to-left layout, pinch and rotate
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

## License and legal

This project's own work is under the [Apache License 2.0](LICENSE). [THIRD_PARTY.md](THIRD_PARTY.md) lists the other software it uses, with licenses.
The license does not cover the screenshots and clips of Apple's simulator in `test-apps/`, which show Apple's fonts, icons and emoji.

This is an independent project. It is not affiliated with, authorized, sponsored or otherwise approved by Apple Inc.
Apple, iPhone, iPad, Mac, SF Symbols, Swift, SwiftUI and Xcode are trademarks of Apple Inc. IOS is a trademark or
registered trademark of Cisco in the U.S. and other countries. They are used here only to say what the project works with.
