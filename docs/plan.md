# Linux iOS simulator: parallel plan

Updated 2026-12-29 by the "Plan the Linux iOS simulator" thread, which owns this file. Other threads: read it, and ask that thread for changes.
Background: `/mnt/project-files/linux-ios-simulator-brief.md`.

## Goals from Brett
- A tool for Brett's own apps and an experiment; will probably be open sourced.
- UIKit and SwiftUI matter equally. React Native comes last.
- Linux work runs on the cloud machine, Mac-only work on Brett's Mac. We write our own test apps.

## Tracks

| Track | Thread | Needs the custom compiler? | State | Waits for |
| --- | --- | --- | --- | --- |
| A. Swift/Objective-C compiler | Plan the Linux iOS simulator | It makes it | Works on x86_64: `@objc`, `#selector`, observing Swift properties, and apps mixing Swift and Objective-C. Test app 01 runs unmodified and matches Apple to 0.5%. Next: Core Data managed classes, prebuilt frameworks, Swift's Foundation value types, a prebuilt package | - |
| B. Rendering engine | Build the simulator's rendering engine | No | In progress | - |
| C. SwiftUI core | Build SwiftUI support for Linux | No, until UIKit hosting | In progress | A and E for UIHostingController / UIViewRepresentable |
| D. Xcode project building | Build Xcode projects on Linux | For Swift UIKit apps | `simbuild` builds an Objective-C UIKit app from its project | A |
| E. UIKit core | Build UIKit for Linux | Only for Swift apps to use it | Objective-C hello app runs in the viewer; Auto Layout and stack views done | A |
| F. Test apps and references | Create iOS test apps | No | In progress | Brett's Mac |
| G. Agent API and browser viewer | Build browser viewer and agent controls | No | First version done | - |
| H. Icons | Build open replacements for SF Symbols | No | Started. Phosphor Icons (MIT) and our own drawings, used by UIKit and SwiftUI | - |
| I. Apple non-UI modules | Add Apple's system frameworks on Linux | No | Started. `os`, CommonCrypto, CryptoKit, Darwin and similar, first with stock Swift 6.3.3 | A for modules with `@objc` API |
| J. Liquid Glass | Render Liquid Glass efficiently on Linux | No | Prototype under way | B |
| K. Backup route for Swift UIKit apps | Run Swift UIKit apps without the custom compiler | No | Test apps 01 to 06 and 08 build with stock Swift and play their flows (PR 65, `uikit-bridge/`), so pure Swift test apps no longer wait for A | E |

## Why UIKit can start now
Write UIKit in Objective-C / Objective-C++, with stock clang and `libobjc2`. Checked on 2026-12-29: subclassing `NSObject`, target-action, KVO, blocks and ARC all ran on Linux with GNUstep Foundation. Swift apps then see UIKit through its headers. The custom compiler is needed only when a Swift app subclasses or calls it.

## Proposed contracts between tracks
These keep the tracks independent. Raise objections with the planning thread.
1. **Rendering (B)** exposes a plain C API: no Objective-C or Swift types. UIKit's `CALayer` and SwiftUI both sit on it.
2. **SwiftUI (C)** draws and measures through a small backend protocol, with a recording backend for tests. No direct UIKit or renderer imports in the core.
3. **UIKit (E)** public headers use Apple's documented names and signatures, written from public documentation, never copied from an SDK.
4. **Project builder (D)** outputs a build plan as JSON (sources, flags, modules, resources) and takes the compiler path as a setting.
5. **Test apps (F)** live in one folder per app, start with UIKit and SwiftUI in equal number, and store reference PNGs and accessibility trees as JSON beside them.
6. **Accessibility tree JSON** is shared by E, C, F and G: `role`, `label`, `identifier`, `value`, `enabled`, `frame` [x, y, w, h], `children`.
   - Only `role` and `frame` are required. Unknown extra fields are allowed and passed through.
   - `frame` is in points, in screen coordinates, never relative to the parent. Mac reference trees use the same.
   - The root's role is `application`. Scrolling containers have role `scrollView`.
7. **App link protocol** (how a running app talks to the agent API and viewer): defined in `viewer/PROTOCOL.md` on branch `viewer/agent-api`. It moves to `contracts/` once UIKit agrees with it.

Versions: Swift 6.3 (stock `swift:6.3.3-noble` Docker image for pure Swift), clang 18, `libobjc2` 2.3, Ubuntu 24.04 x86_64.

## What the compiler track owes the others
In this order:
1. A `swiftc` that compiles `@objc` classes, for `simbuild`'s toolchain file (`objcInterop: true`).
2. `test-apps/01-hello-uikit` compiled in Swift against `uikit/`. This is the first full proof.
3. `os(iOS)` and `targetEnvironment(simulator)` true, if cheap. Until then `simbuild` rewrites them in copied sources.

The Swift half of UIKit (`UIApplicationDelegate.main()`, renames, closure conveniences) lives in `uikit/overlay/`. The UIKit thread writes it and the compiler thread compiles it.

Open: Swift Foundation 6.3.3 crashed on a `.stringsdict` plural lookup in `simbuild`'s test. The frameworks thread is looking for the cause, read-only. Which Foundation we use is decided after proof 2; until then nobody patches one.

The `Darwin` module moved to the frameworks thread (track I).

## Order of joining up
1. B draws a static layer tree to PNG.
2. E shows a label, button and scroll view on B, driven from Objective-C. C draws the same screen on B.
3. A compiles a small Swift UIKit app against E. This is the first full proof.
4. D builds that app from its Xcode project. F compares it with the Mac. G shows it in a browser.
5. C and E join through UIHostingController and UIViewRepresentable.
6. Widen coverage by what the test apps need. React Native last.

## The combined setup
The viewer thread (G) owns one setup that brings the pieces together on a clean cloud machine: fetch `main`, install, build a test app, open it in the browser. It starts with what already works (SwiftUI apps on stock Swift, Objective-C UIKit apps). Swift UIKit apps join when the compiler does. The compiler thread will supply a prebuilt toolchain so that a fresh machine doesn't spend hours compiling one.

## Main risks
- **Compiler (A):** the fork's README says `#selector` and Swift classes that subclass Objective-C classes do not work yet. If A fails, B, C, D, F and G and an Objective-C UIKit still stand; only Swift apps using UIKit are blocked.
- **Licensing:** GNUstep Foundation is LGPL. It is a separate shared library for now; decide before open sourcing whether to keep it.

## Where code lives
Repository: https://github.com/bbauman1/linux-ios-simulator (private). One top-level folder per track; each thread edits only its own folder, plus `contracts/` by agreement.

| Folder | Track | Contents |
| --- | --- | --- |
| `compiler/` | A | Patches to the Swift fork and libobjc2, build scripts, interop tests. No vendored compiler source. |
| `rendering/` | B | Skia-based engine, C headers, image tests |
| `swiftui/` | C | SwiftUI core as a Swift package, recording backend, tests |
| `xcode-build/` | D | Project parser, asset and data model compilers, `sim build` |
| `uikit/` | E | Objective-C UIKit, public headers, tests |
| `test-apps/` | F | One folder per app, with `reference/` screenshots and accessibility trees |
| `symbols/` | H | Open icon set that replaces SF Symbols |
| `frameworks/` | I | Clean-room versions of Apple's non-UI modules |
| `viewer/` | G | Agent API server and browser viewer |
| `contracts/` | shared | Renderer C header, build plan schema, accessibility tree schema |
| `docs/` | plan | This plan and design notes |

Working rules:
- Branch per track (`compiler/...`, `rendering/...`), small commits, push often: cloud machine disks are temporary.
- **How work lands (Brett, 2026-12-29):** when a step is finished and tested, bring the latest `main` into your branch, open a pull request, and merge it right away. Nobody reviews it; the pull request is the paper trail, so say in it what was tested and what wasn't. Don't assign Brett, request their review or @mention them, because each of those sends an email. Never force-push `main`.
- `main` is where tracks pick up each other's work. Don't build on another track's unmerged branch.
- Don't commit build output, downloaded toolchains, or anything from Apple's SDK, fonts or SF Symbols.
- Each folder has a README with how to build and test it on Ubuntu 24.04.
- Third-party code is fetched by script at a pinned commit, with its license noted in the folder README.
