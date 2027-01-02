# tapsim

**Run iOS apps on Linux. No Mac, no Xcode, no graphics card.**

tapsim builds your app from its Xcode project into a native Linux program, on top of our own versions of SwiftUI, UIKit and dozens of
Apple's other frameworks. Use the app in your browser, or let a coding agent tap through it and send you screenshots and videos.

![Telegram's chat list, a chat and its settings, each in Apple's simulator and in tapsim on Linux, looking nearly the same](docs/images/telegram.png)

*[Telegram's open source iOS app](https://github.com/TelegramMessenger/Telegram-iOS), in Apple's simulator and in tapsim on Linux, with made-up chats.*

- **It runs Telegram.** That is 772 Swift modules plus a lot of Objective-C. Across 39 screenshots next to Apple's simulator, typically about 1% of the pixels clearly differ.
- **47 open source apps open without a single change**, among them Ice Cubes and Apple's Food Truck and Backyard Birds samples. So do all the sample projects of Hacking with Swift.
- **It keeps up with a Mac.** On a 4-core cloud machine, our shop app and lists of 5,000 rows scroll more smoothly than in Apple's simulator on an M1 Max. A one-line change to a small app builds in 0.5 seconds, against 1.9 on the Mac. A full-screen shader runs at 60 frames a second, without a graphics card.
- **It goes deep.** iOS 18 and Liquid Glass, Swift Charts, SwiftData, maps, web views, Metal, SpriteKit, SceneKit and sound.
- **It runs your tests.** `tapsim test` plays your app's own unit tests and Xcode UI tests, and keeps a screenshot of each UI test that fails.

It isn't finished. Many large apps don't build yet, Objective-C works only in part, and Telegram runs only in our own setup so far. [Will my app run?](#will-my-app-run)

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
6. Send me the screenshot and the video. If screens stay empty or keep loading, this session's network settings may block
   the app's server. Then tell me which address to allow.
```

### On your own machine

You need Ubuntu 24.04 (x86_64), Node.js 22.18 or later, and about 2 GB of disk space.

```sh
curl -fsSL https://github.com/bbauman1/tapsim/releases/latest/download/install.sh | bash
cd ~/my-app       # the folder with your .xcodeproj
tapsim run        # prints a link to open in your browser
```

No app yet? `tapsim new MyApp` makes one, with an Xcode project that you can go on with on a Mac.

The install downloads about 250 MB and usually takes about a minute. Run the same line again to update.

### Will my app run?

If it is written in Swift with SwiftUI or UIKit, there is a good chance, and the smaller it is, the better. These are some of the 47 open source apps that open unchanged:
Apple's [Food Truck](https://github.com/apple/sample-food-truck) and [Backyard Birds](https://github.com/apple/sample-backyard-birds) samples, [Ice Cubes](https://github.com/Dimillian/IceCubesApp), a large Mastodon app, [MovieSwiftUI](https://github.com/Dimillian/MovieSwiftUI), [SwiftUI-Kit](https://github.com/jordansinger/SwiftUI-Kit), [PetNote](https://github.com/XunMengWinter/PetNote-oss),
[Unwrap](https://github.com/twostraws/Unwrap), [Foqos](https://github.com/foqos-community/foqos), [Open GPX Tracker](https://github.com/merlos/iOS-Open-GPX-Tracker), [Swift Charts Examples](https://github.com/jordibruin/Swift-Charts-Examples),
[ExpenseTracker](https://github.com/alfianlosari/SwiftUICDExpenseTrackerCompleted), [clean-architecture-swiftui](https://github.com/nalexn/clean-architecture-swiftui) and
[swift-2048](https://github.com/austinzheng/swift-2048). All the sample projects of [Hacking with Swift](https://github.com/twostraws/HackingWithSwift) open too, games included.
So do the demo apps of fourteen libraries, such as [Alamofire](https://github.com/Alamofire/Alamofire), [Kingfisher](https://github.com/onevcat/Kingfisher), [Lottie](https://github.com/airbnb/lottie-ios), [SnapKit](https://github.com/SnapKit/SnapKit) and [ScrollKit](https://github.com/danielsaidi/ScrollKit).
We checked most of them only on their first screen, many of them offline, and Ice Cubes without signing in. The weather and sign-in in Food Truck are stand-ins.

If something is missing, the build lists it, and you can leave that code out for tapsim only.

**These work only in part:**

- **Objective-C.** Small apps with some Objective-C, and apps that use RxSwift or Firebase, build and open. Some others don't build yet. The first one downloads another 160 MB, and a first build with Firebase takes several minutes
- **Libraries that come only as prebuilt binaries.** Some can be converted, and the rest have to be left out
- **Widgets and other extensions.** `tapsim widgets` shows an app's widgets and Live Activities beside it, and `tapsim run --target <name>` opens a share extension by itself. Others are skipped

**These don't work yet:**

- Most large apps
- ARKit, whose views stay black
- React Native
- Linux on ARM

Web views need Chromium on your machine. Maps have a world map built in and load closer views from open map servers, which see
the area you look at. Place search, addresses and directions are worked out on your machine from the same map. [How to change that](frameworks/README.md#maps).

The install gives you the latest release, and this page describes that one.

## Use

<p align="center"><img src="docs/images/demo.gif" width="300" alt="Scrolling a SwiftUI shop app, opening a product and adding it to the cart"></p>

*Our own test app, recorded with `tapsim`.*

`tapsim run <app folder>` stays in the foreground. Add `--background` to get your terminal back, then:

| Command | What it does |
| --- | --- |
| `tapsim tree` | Lists what is on screen |
| `tapsim tap label="Sign in"` | Taps something. Add `frames=8` for pictures of what happens next, on one sheet |
| `tapsim drag from=200,700 to=200,300` | Drags. `draw` and `touches` are for drawing and for several fingers |
| `tapsim screenshot out=screen.png` | Saves a screenshot. Add `full_resolution=true` for a sharp one |
| `tapsim start_recording`, then `tapsim stop_recording out=demo.mp4` | Records a video with the app's sound. Touches show as dots |
| `tapsim set_location latitude=40.7 longitude=-74.0` | Moves the device. `altitude`, `speed`, `course` and `heading` are optional |
| `tapsim follow_route gpx=walk.gpx` | Moves it along a GPX file, or along `points` |
| `tapsim rotate orientation=landscape` | Turns the device on its side, or back with `portrait` |
| `tapsim fold angle=120` | Opens or closes the folding iPhone of `--device iphone-duo`. 0 is closed, 180 is flat |
| `tapsim background`, then `tapsim foreground` | Leaves the app and comes back to it |
| `tapsim send_push payload='{"aps":{"alert":"Hello"}}'` | Sends the app a push |
| `tapsim notifications` | Lists the app's own notifications. It can also show or open one |
| `tapsim restart language=ja date="2027-01-01 09:00"` | Starts the app again in another language, or on another day. `fresh=true` deletes what it saved |
| `tapsim set_accessibility text_size=XXL` | Changes the text size and other accessibility settings |
| `tapsim sounds` | Lists what the app played lately |
| `tapsim now_playing` | What the app shows on the lock screen about its sound. `command=pause` or `next` presses its buttons there |
| `tapsim widgets <app folder>` | Shows the app's widgets and Live Activities beside it. Add `--session widgets` to `tapsim screenshot` for a picture of them |
| `tapsim stop` | Stops the app |
| `tapsim help` | Lists everything else: typing, swiping, dark mode, links, logs. `tapsim help tap` explains one command |

Apps run on an iPhone and look like iOS 18, or 27 if they need iOS 26 or newer. Add `--device ipad-11` to `tapsim run` for an iPad, `--device iphone-duo` for the folding iPhone, or `--ios 27` for Liquid Glass. Coding agents can also connect over MCP, with `tapsim mcp`.
What an app saves stays when you stop it, build it again or update tapsim.

A setting before the command stands in for what a phone has and your computer doesn't. This gives the app a camera that sees a picture or a video:

```sh
SIM_CAMERA=qr-code.png tapsim run --background
```

`tapsim help settings` lists the others: photos, contacts, location, Face ID, motion, weather and more.

### Your app's tests

```sh
tapsim test ~/my-app                       # its unit tests and UI tests
tapsim test ~/my-app --filter LoginTests   # only some of them
```

UI tests run from their unmodified XCTest source, and you get a report of what passed and failed. In open source apps, some tests still fail here.
It can also go the other way: a few elements are listed differently than in Apple's simulator, so a test that passes here can fail there.
Tests in Objective-C and the Home button don't work yet.

## What works

| | Status |
| --- | --- |
| SwiftUI apps | ✅ 18 test apps play their whole script: lists, forms, navigation, tabs, menus, sheets, grids, text editing, date pickers, gauges, charts, animations, saved data |
| UIKit apps | ✅ 18 test apps play their whole script: tables, collection views, tabs, Auto Layout, navigation, controls, menus, sheets, text editing, calendars, notifications |
| How much of SwiftUI | ✅ 98% of its names for iOS. About 140 of them are accepted but don't do anything, such as haptics |
| SwiftUI and UIKit in one app | ✅ Works in both directions |
| Xcode projects | 🟡 Projects, workspaces, Swift Playgrounds apps, Swift packages, CocoaPods, asset catalogs and storyboards are read and built. [Unit tests and UI tests](#your-apps-tests) run |
| Browser viewer and agent control | ✅ Live screen, taps, typing, element tree, screenshots, videos, logs, through the command line, HTTP or MCP |
| System frameworks | 🟡 Swift Charts (3D charts too), SwiftData, Core Data, StoreKit, PDFKit, WebKit, MapKit, AVFoundation, CloudKit, HealthKit, EventKit and dozens more, [in part](frameworks). CloudKit, HealthKit and EventKit keep their data on your machine |
| SF Symbols | 🟡 About 1,650 names, drawn with [open icons](symbols) |
| Liquid Glass (iOS 26 and later) | 🟡 Tab bars, toolbars, buttons, controls, alerts, menus, sheets, search, the keyboard and date pickers, in SwiftUI and UIKit. Glass reacts to a finger |
| Networking | 🟡 HTTPS, WebSockets, and TCP, UDP and TLS connections. No Bonjour |
| Camera | 🟡 None by default, as in Apple's simulator. `SIM_CAMERA` gives the app one, for photos, video and QR codes |
| iPad | 🟡 Split views, sidebars, popovers and turning the device, with the iOS 18 or 27 look. Checked less than iPhone |
| Objective-C | 🟡 Small apps and some packages, Firebase and RxSwift among them. [More above](#will-my-app-run) |
| Sound | 🟡 Audio and video players, `AVAudioEngine`, system sounds, games and web pages are heard in the browser and in recordings. Speech is English only. MusicKit and MediaPlayer players are silent |
| Games | 🟡 SpriteKit and SceneKit, with physics and sound |
| Metal | 🟡 Shaders, `MTKView`, `CAMetalLayer`, compute, Metal 4, Metal Performance Shaders (filters, matrices, trained networks) and Model I/O, in Swift and Objective-C, all on the processor. Heavy scenes are slow. No ray tracing, tessellation or mesh shaders |
| Third-party apps | 🟡 47 open source apps open, [see above](#will-my-app-run). Most are small. Many large apps don't build yet. Telegram runs in our own setup, [see below](#telegram) |
| Speed | 🟡 After a one-line change, MovieSwiftUI (about 100 Swift files) builds in 1 second on a 4-core cloud machine. Our shop app scrolls there at 43 to 52 new pictures a second, against 39 to 40 in Apple's simulator on an M1 Max. A full-screen shader runs at 60 frames a second on both |

### Telegram

Telegram doesn't build with the normal install yet, only in our own setup. Its source is unchanged except for small stand-ins.
Calls, the wallet, voice dictation and the extensions are left out. Songs, voice messages and videos have sound. It ran offline with a made-up account, so nobody has signed in.

### How close it looks

[STATUS.md](STATUS.md) shows how closely each test app matches Apple's simulator.
Text uses the open font Inter in place of Apple's San Francisco.
Widths are within 0.3% of Apple's on average.

## Pictures

Everything below was drawn by tapsim on Linux.

**SwiftUI**, our test apps, built from unmodified source:

![Shop, product page, task list, contacts and a settings alert in dark mode](docs/images/swiftui.png)

**Liquid Glass**, the iOS 26 and later look, in the same SwiftUI shop app:

![A glass tab bar and alert over the shop app, in light and dark mode](docs/images/glass.png)

**UIKit**, our test apps, also from unmodified Swift source:

![Shop, task list, contact page, calendar and settings](docs/images/uikit.png)

**Swift Charts**, in a SwiftUI test app:

![Bar, line, point, area and ring charts](docs/images/charts.png)

**Maps, Metal and SceneKit**, in small apps of ours:

![A map with coffee shops and a walking route, a cube, waves and particles drawn with Metal, and a SceneKit cube](docs/images/metal-maps.png)

**In the browser**, with the element tree that agents use:

![The shop app in the browser viewer, with its element tree beside it](docs/images/viewer.png)

## To do

- [ ] Larger open source apps
- [ ] More apps with Objective-C
- [ ] Speed: heavy Metal scenes
- [ ] React Native

## Build from source and contribute

```sh
git clone https://github.com/bbauman1/tapsim && cd tapsim
./tapsim setup      # about 30 minutes the first time on 4 cores, and about 4 GB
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
The license does not cover the screenshots and clips of Apple's simulator in `test-apps/` and `docs/images/telegram.png`, which show Apple's fonts, icons and emoji.
It doesn't cover Telegram's design in that picture either. Telegram's app has its own license, and this project is not affiliated with Telegram.

This is an independent project. It is not affiliated with, authorized, sponsored or otherwise approved by Apple Inc.
Apple, iPhone, iPad, Mac, SF Symbols, Swift, SwiftUI and Xcode are trademarks of Apple Inc. IOS is a trademark or
registered trademark of Cisco in the U.S. and other countries. They are used here only to say what the project works with.
