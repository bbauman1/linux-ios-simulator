# Compiler: Swift and Objective-C on Linux

Goal: Swift code can use `@objc`, `#selector`, and subclass Objective-C classes on Linux, against `libobjc2`.

Base (fetched, not vendored):
- OpenSwiftProject/swift `feature/gnu_objc_6.3` at `38cb233d6848882a1764134360cd22ae350cf0e3` (Apache-2.0 with runtime exception)
- gnustep/libobjc2 v2.3 (MIT), GNUstep Base 1.31.1 (LGPL)
- Sources and runtime are set up with `clone-sources.sh` and `build-gnustep-baseline.sh` from OpenSwiftProject/toolchain-docker
- Bootstrap compiler: `/usr` copied out of the `swift:6.3.3-noble` Docker image to `/opt/openswift-bootstrap/usr`

`build-swift-x86_64.sh` builds the compiler, standard library and libdispatch for x86_64. Its paths are for the current cloud machine.

## Status (x86_64 Linux only)
Works, each covered by a test that passes:
- Swift classes that subclass `NSObject` or an app's own Objective-C class, with `@objc`, `dynamic`, `#selector`, target-action, `super` and `override`
- `@objc` protocols with optional methods, categories (`extension NSString { @objc ... }`), generic subclasses
- Bridging of strings, arrays, dictionaries, sets, numbers, closures and errors, both ways
- Key-value observing and coding on Swift properties
- `Task`, actors, `@MainActor` classes and `async` methods on `NSObject` subclasses, which Objective-C sees with a completion handler
- `Data`, `Date`, `URL` and twelve more value types, JSON and property list coding, time zones, locales, `Notification`
- `DispatchQueue`, groups, semaphores, timers and work items
- One app target with both languages: a bridging header one way, the generated `-Swift.h` the other
- `test-apps/01-hello-uikit`, unmodified, on `uikit/`: plays its flow, and 0.45 to 0.47% of pixels differ from Apple's iOS 18.0 screenshots (light mode)

Not tested yet: the other UIKit test apps, Core Data managed classes, prebuilt frameworks, threads under load, arm64.

Known gaps:
- Foundation here is GNUstep's classes with swift-foundation's value types on top. `IndexSet`, `CharacterSet`, `URLRequest`, `Measurement` and
  `PersonNameComponents` aren't there as Swift values yet, and `Combine` is missing.
- Bridging a collection copies it. Apple's doesn't.
- `DispatchQueue` is a Swift wrapper, so it can't be passed to an Objective-C method that takes `dispatch_queue_t`.
- `os(iOS)` and `targetEnvironment(simulator)` are false.
- Printing an `NSObject` subclass's name gives the mangled form.

## Pieces
- `patches/000*.patch`: the Swift fork, on the base above. `patches/libobjc2-swift-subclasses.patch`: libobjc2 v2.3 at the tag. It copies Swift's
  method table into the hidden subclasses used for observing, and fixes a lookup bug in `class_setSuperclass`.
- `overlay/build-essentials.sh SOURCES OUT`: swift-foundation (release/6.3 at `d72ae913dc24`, with `patches/swift-foundation.patch`) and Dispatch. Slow, needed once, runs before `build.sh`.
- `overlay/build.sh OUT`: the Swift modules ObjectiveC, CoreFoundation and Foundation over GNUstep. `overlay/build-uikit.sh OUT` adds CoreGraphics and UIKit.
- `overlay/CoreFoundation/CGFloat.swift` comes from swift-corelibs-foundation (Apache-2.0 with runtime exception).
- `package.sh OUT.tar.xz`: everything above as one archive that runs from any folder. `package-readme.md` says how to install it.
- `tests/run.sh`: the Objective-C side alone. `tests/swift.sh OUT`: Swift, Foundation, value types, Dispatch, async code and the mixed app.
