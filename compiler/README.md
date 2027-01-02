# Compiler: Swift and Objective-C on Linux

Goal: Swift code can use `@objc`, `#selector`, and subclass Objective-C classes on Linux, against `libobjc2`.

Base (fetched, not vendored):
- Swift 6.4.4 at `92e53ed5986fdf5c873876b5fb2ea6e0e4143eda` (Apache-2.0 with runtime exception). `patches/0001` holds our changes, and those of OpenSwiftProject/swift `feature/gnu_objc_6.3` carried over
- gnustep/libobjc2 v2.3 (MIT), GNUstep Base 1.31.1 (LGPL)
- Sources and runtime are set up with `clone-sources.sh` and `build-gnustep-baseline.sh` from OpenSwiftProject/toolchain-docker
- Bootstrap compiler: `/usr` copied out of the `swift:6.4.4-noble` Docker image (`scripts/fetch-swift.py`)

`build-swift-x86_64.sh` builds the compiler, standard library and libdispatch for x86_64. Its paths are for the current cloud machine.

## Status (x86_64 Linux only)
Works, each covered by a test that passes:
- Swift classes that subclass `NSObject` or an app's own Objective-C class, with `@objc`, `dynamic`, `#selector`, target-action, `super` and `override`
- Objective-C classes with a superclass written in Swift, as apps need for system classes that are in Swift here (`tests/heirs`). What they override or reach has to be `dynamic` or `final`, and a Swift class below them isn't possible.
- `@objc` protocols with optional methods, categories (`extension NSString { @objc ... }`), generic subclasses
- Bridging of strings, arrays, dictionaries, sets, numbers, closures and errors, both ways
- Key-value observing and coding on Swift properties
- `Task`, actors, `@MainActor` classes and `async` methods on `NSObject` subclasses, which Objective-C sees with a completion handler
- `Data`, `Date`, `URL` and twelve more value types, JSON and property list coding, time zones, locales, `Notification`
- `DispatchQueue`, groups, semaphores, timers and work items, also as Objective-C properties, arguments and block results
- One app target with both languages: a bridging header one way, the generated `-Swift.h` the other
- `URLSession` and `URLRequest`, attributed strings with typed keys, regular expressions, measurements, index sets and localized strings
- Core Data from `../frameworks`, with the compiler's own `@NSManaged` for properties and relationship functions, also from Objective-C
- CoreLocation, CoreSpotlight, DeviceCheck, SafariServices, StoreKit, UserNotifications and WebKit from Objective-C (`OBJC` in `overlay/build-frameworks.py`, `overlay/objc`)
- Metal, MetalKit, Model I/O and `CAMetalLayer` from Objective-C, with the same objects as Swift's (`SHARED` in `overlay/build-frameworks.py`, `tests/metal`). They are the
  Swift modules of `../frameworks`; `overlay/share.py` writes their headers, and `overlay/objc/NAME.names` has Objective-C's names for their members. A member that isn't there
  is missing in Objective-C only.
- Many threads at once: messages, new classes, associated objects, observers, network requests, Core Data, drawing and measuring texts
- `NSMapTable`, `weak` in Objective-C and associated objects with Swift classes that aren't `NSObject`s
- The test apps, UIKit and SwiftUI, unmodified, each playing every step of its flow. SwiftUI is the source in `../swiftui`, on `uikit/`.

Frameworks built separately with library evolution work, from their `.swiftinterface` alone and after an upgrade of the binary.

- The modules of `../frameworks`, 249 of them, from the same sources that stock Swift builds (`overlay/build-frameworks.py`). Their test programs
  pass (`tests/frameworks.sh`), but for one that needs Apple's music service and one whose check fails with stock Swift too. `tests/swift.sh` runs Core Data's.
- Stand-ins for libraries that exist only as binaries for Apple's systems (`overlay/build-stand-ins.sh`). So far that is Firebase Analytics. They lie
  in a folder of their own, so only apps that import them see them.

The runtime finds methods by name alone, as Apple's does. `tests/tools/clash.m` lists methods that hide another one of the same name but other types.

Not tested yet: frameworks built by other people, arm64. Known gap: fields that need 32-byte alignment in Objective-C classes only get 16.

Known gaps:
- Foundation here is GNUstep's classes with swift-foundation's value types on top. `PersonNameComponents` isn't there as a Swift value yet.
- Core Foundation has its most used functions (`overlay/Foundation/CF*.swift`), run loops, sockets, streams and collections included. Mach ports and plug-ins are missing.
- Bridging a collection copies it. Apple's doesn't.
- Key-value observing or associated objects on a dispatch queue would break it. Dispatch sources for processes and Mach ports don't exist.
- `os(iOS)` and `targetEnvironment(simulator)` are true only with `-Xfrontend -simulate-ios`. `os(Linux)` is false then.
- `-Xfrontend -simulate-ios-version -Xfrontend 17.0` beside it takes away what is marked unavailable on iOS, or obsoleted up to that version. Pass each module's own minimum version. What a later iOS brings is always there.

## Pieces
- `patches/00*.patch`: the Swift fork, on the base above. `patches/libobjc2-swift-subclasses.patch`: libobjc2 v2.3 at the tag. It copies Swift's
  method table into the hidden subclasses used for observing, fixes a lookup bug in
  `class_setSuperclass`, finds the methods of classes that no message was sent to yet, tells Swift's objects when it keeps weak references to them,
  and warns about method signatures only when the call would go wrong.
  `patches/libdispatch-objc-objects.patch`: swift-corelibs-libdispatch at `ffcd1b8`, with queues, groups and so on as Objective-C objects. It needs the GNUstep Base patch, and
  goes into the same prefix as GNUstep.
  `patches/gnustep-base-home-and-run-loop.patch`: GNUstep Base with those objects' classes, secure coding, protocols that are `NSObject`s, JSON written as Apple writes it, `Module.Class` names for Swift classes, Apple's function names in expressions, an app's home folder taken from `HOME`, and timers in the common run loop
  modes. Configure GNUstep Base with libcurl, or `URLSession` is missing.
- `overlay/build-essentials.sh SOURCES OUT`: swift-foundation (Swift 6.4.4's, at `3b2296d9ed86`, with `patches/swift-foundation.patch` and `../frameworks/patches/swift-foundation-locale.patch`). Slow, needed once, runs before `build.sh`.
- `overlay/build.sh OUT`: the Swift modules ObjectiveC, Dispatch, CoreFoundation, Foundation, os and Darwin over GNUstep. `overlay/build-uikit.sh OUT` adds CoreGraphics and UIKit,
  and `overlay/build-coredata.sh OUT` adds Core Data.
  With `C_CORE_FOUNDATION=1`, both leave out the Swift names of Core Foundation's types (`CFData` and the like), for apps built with a Core Foundation in C, such as `../objc-frameworks`.
- `overlay/CoreFoundation/CGFloat.swift` comes from swift-corelibs-foundation (Apache-2.0 with runtime exception).
- `package.sh OUT.tar.xz`: everything above as one archive that runs from any folder. `package-readme.md` says how to install it.
- `build-from-source.sh WORK sources|gnustep|swift|package`: the package from nothing but pinned sources, about four hours on four cores.
  `.github/workflows/compiler.yml` runs it and publishes the result under the tag named in `RELEASE`, whenever that file changes on main.
  `../scripts/get-objc-compiler.sh` downloads it from there when an app needs it.
- `tests/run.sh`: the Objective-C side alone. `tests/swift.sh OUT`: Swift, Foundation, value types, Dispatch, async code, lifetimes, the mixed app, Core Data in both languages
  and, with `OBJC_FRAMEWORKS` set to where `../objc-frameworks` was built, the Swift frameworks from Objective-C.
