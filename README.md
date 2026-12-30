# tapsim

Run iOS apps on Linux, from source, without a Mac. Your app is built from its Xcode project into a native Linux program,
against independently written versions of SwiftUI, UIKit and Apple's other frameworks. Use it in a browser, or let a coding agent drive it.

**Early days.** Our own test apps run. Third-party apps don't yet.

<p align="center"><img src="docs/images/demo.gif" width="300" alt="Scrolling a SwiftUI shop app, opening a product and adding it to the cart"></p>

*Our own test app, recorded with `tapsim`. Everything pictured here was drawn on Linux. None of it comes from Apple's simulator.*

## Install and run your app

### In a Claude cloud session

Start a session on your app's repository and paste this:

```text
Build my iOS app and show me what it looks like, using tapsim, an iOS simulator for Linux.

1. Install it: curl -fsSL https://github.com/bbauman1/tapsim/releases/latest/download/install.sh | bash
2. In the folder with my app's .xcodeproj or .xcworkspace, run: tapsim run --background
   If the project has several apps, choose one with --scheme or --target.
3. If the build lists things that tapsim doesn't have, leave them out with #if !TAPSIM, as it explains, and run it again.
   Don't change anything else in my code, and don't commit. Tell me what you left out.
4. Run tapsim start_recording, then use the app like a person would: tapsim tree shows what is on screen,
   tapsim tap label="..." taps something, and tapsim help lists the rest.
5. Run tapsim screenshot out=/tmp/screen.png full_resolution=true and tapsim stop_recording out=/tmp/demo.mp4,
   then tapsim stop
6. Send me the screenshot and the video.
```

### On your own machine

You need Ubuntu 24.04 (x86_64), Node.js 22.18 or later, and about 1 GB of disk space.

```sh
curl -fsSL https://github.com/bbauman1/tapsim/releases/latest/download/install.sh | bash
cd ~/my-app       # the folder with your .xcodeproj
tapsim run        # prints a link to open in your browser
```

The install downloads about 230 MB and usually takes about a minute. Run the same line again to update.

### Will my app run?

Some do. We tried nine open source apps without changing them, and five build and open. A small app that uses common parts of
SwiftUI or UIKit has the best chance. If something is missing, the build lists it, and you can leave that code out for tapsim only.
Apps that mix Swift with Objective-C, or that use WebKit, maps, the camera or prebuilt binary frameworks, don't work.
Widgets and other extensions are skipped. [What works](#what-works) has more.

## Use

`tapsim run <app folder>` stays in the foreground. Add `--background` to get your terminal back, then:

| Command | What it does |
| --- | --- |
| `tapsim tree` | Lists what is on screen |
| `tapsim tap label="Sign in"` | Taps something |
| `tapsim screenshot out=screen.png` | Saves a screenshot. Add `full_resolution=true` for a sharp one |
| `tapsim start_recording`, then `tapsim stop_recording out=demo.mp4` | Records a video. Touches show as dots |
| `tapsim stop` | Stops the app |
| `tapsim help` | Lists everything else: typing, swiping, dark mode, links, logs |

Apps look like iOS 18. Add `--ios 27` to `tapsim run` for Liquid Glass. Coding agents can also connect over MCP, with `tapsim mcp`.

## What works

| | Status |
| --- | --- |
| SwiftUI apps | ✅ 13 of our 14 test apps build and open: lists, forms, navigation, tabs, menus, sheets, popovers, grids, date pickers, animations, saved data |
| UIKit apps | ✅ 12 of our 14 test apps build and open: tables, collection views, tabs, Auto Layout, navigation, controls, menus, sheets, popovers, calendars |
| SwiftUI and UIKit in one app | ✅ Works in both directions |
| Xcode projects | 🟡 Projects, workspaces, Swift packages, CocoaPods, asset catalogs and storyboards are read and built. Unit tests run |
| Browser viewer and agent control | ✅ Live screen, taps, typing, element tree, screenshots, videos, logs, through the command line, HTTP or MCP |
| System frameworks | 🟡 SwiftData, Core Data, StoreKit, UserNotifications, CryptoKit, Security, CoreGraphics and others, [in part](frameworks) |
| SF Symbols | 🟡 About 1,650 names, drawn with [open icons](symbols) |
| Liquid Glass (iOS 26 and later) | 🟡 Tab bars, buttons, controls, alerts, menus, sheets and shapes that merge, in SwiftUI and UIKit. Not in every search field yet |
| Third-party apps | 🟡 Five of the nine open source apps we tried build and open, such as [swift-2048](https://github.com/austinzheng/swift-2048) and [SwiftUI-2048](https://github.com/unixzii/SwiftUI-2048) |

[STATUS.md](STATUS.md) shows how closely each test app matches Apple's simulator, from a slightly older run. Text uses the open font Inter in place of Apple's San Francisco.
Widths are within 0.3% of Apple's on average.

## Pictures

**SwiftUI**, our test apps, built from unmodified source:

![Shop, product page, task list, contacts and a settings alert in dark mode](docs/images/swiftui.png)

**Liquid Glass**, the iOS 26 and later look, in the same SwiftUI shop app:

![A glass tab bar and alert over the shop app, in light and dark mode](docs/images/glass.png)

**UIKit**, our test apps, also from unmodified Swift source:

![Shop, task list, contact page, calendar and settings](docs/images/uikit.png)

**In the browser**, with the element tree that agents use:

![The shop app in the browser viewer, with its element tree beside it](docs/images/viewer.png)

## To do

- [ ] Text editing options, and outline lists in UIKit
- [ ] Liquid Glass: search tabs, and search fields in SwiftUI
- [ ] SwiftUI: pinch and rotate, `matchedGeometryEffect`, swipe buttons
- [ ] UIKit: right-to-left layout
- [ ] More open source apps, and larger ones
- [ ] Apps that mix Swift with Objective-C
- [ ] React Native

## Build from source and contribute

```sh
git clone https://github.com/bbauman1/tapsim && cd tapsim
./tapsim setup      # 7 to 15 minutes the first time, and about 4 GB
```

Run `./tapsim setup` again after pulling, and it rebuilds only what changed. Our own test apps are in [`test-apps/`](test-apps):

```sh
./tapsim run test-apps/06-store-swiftui
./tapsim test       # plays every test app's script and compares it with Apple's simulator
```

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
